-- Les modèles sculptés dans Blender (outils/sculpture). Leurs données sont dans ReplicatedStorage.Modeles et le jeu
-- fabrique lui-même les maillages (EditableMesh) : rien à importer sur le compte, donc aucun droit d'accès à régler.
-- Roblox ne laisse que quelques EditableMesh ouverts à la fois (8 mesurés) : chacun est figé puis détruit aussitôt.
-- Si Roblox refuse, tout le jeu garde ses formes simples et Maillages.erreur dit pourquoi.
-- Jeu publié : activer « Allow Mesh / Image APIs » dans Experience Settings > Security.
--!native
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maillages = { erreur = nil :: string?, avancee = 0 }

export type Gabarit = { nom: string, piece: BasePart, cadre: CFrame }
local modeles: { [string]: { Gabarit } } = {}
local repeints: { [string]: { BasePart } } = {}
local comptes = { fige = 0, fixe = 0 }
local refus: { [string]: string } = {} -- première erreur de chaque méthode

---------------------------------------------------------------- lecture (format écrit par outils/sculpture/format.py)
local CODE = {}
for i = 1, 64 do
	CODE[("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"):byte(i)] = i - 1
end
local function decoder(texte: string): buffer
	local n = #texte // 4 * 3
	local b = buffer.create(n)
	for i = 0, #texte // 4 - 1 do
		local a, c, d, e = texte:byte(i * 4 + 1, i * 4 + 4)
		local x = CODE[a] * 262144 + CODE[c] * 4096 + (CODE[d] or 0) * 64 + (CODE[e] or 0)
		buffer.writeu8(b, i * 3, x // 65536)
		buffer.writeu8(b, i * 3 + 1, x // 256 % 256)
		buffer.writeu8(b, i * 3 + 2, x % 256)
	end
	return b
end

type Brut = { nom: string, matiere: string, couleur: Color3, centre: Vector3, taille: Vector3, sommets: { Vector3 }, teintes: { Color3 }, faces: { number }, coins: { number }? }
local function lire(nom: string, miroir: boolean?): { Brut }
	local source = ReplicatedStorage:WaitForChild("Modeles", 5)
	local valeur = source and source:FindFirstChild(nom) :: StringValue?
	if not valeur then
		error(`modèle absent : {nom}`)
	end
	local b, o = decoder(valeur.Value), 0
	local function u8(): number
		o += 1
		return buffer.readu8(b, o - 1)
	end
	local function u16(): number
		o += 2
		return buffer.readu16(b, o - 2)
	end
	local function v3(): Vector3
		o += 12
		return Vector3.new(buffer.readf32(b, o - 12), buffer.readf32(b, o - 8), buffer.readf32(b, o - 4))
	end
	local function mot(): string
		local n = u8()
		o += n
		return buffer.readstring(b, o - n, n)
	end
	local function nombres(n: number): { number } -- sous 4096 : deux nombres sur trois octets
		local l = table.create(n + 1)
		for i = 1, n, 2 do
			local x = buffer.readu8(b, o) + buffer.readu16(b, o + 1) * 256
			l[i], l[i + 1] = x % 4096, x // 4096
			o += 3
		end
		return l
	end
	local r = {}
	for _ = 1, u16() do
		local m = { nom = mot(), matiere = mot(), couleur = Color3.fromRGB(u8(), u8(), u8()), centre = v3(), taille = v3(), sommets = {}, teintes = {}, faces = {} }
		local n, f = u16(), u16()
		local uni = false
		local palette = n == 0 -- village : { 0, sommets, triangles, couleurs }, une couleur de la palette par coin
		if palette then
			n, f = f, u16()
			local nb = u16()
			uni = nb >= 32768 -- faces unies : une seule couleur par triangle
			for i = 1, nb % 32768 do
				m.teintes[i] = Color3.fromRGB(u8(), u8(), u8())
			end
		end
		local p = nombres(n * 3)
		for i = 1, n do
			m.sommets[i] = Vector3.new(p[i * 3 - 2] / 4095 - 0.5, p[i * 3 - 1] / 4095 - 0.5, p[i * 3] / 4095 - 0.5) * m.taille
		end
		for i = 1, if palette then 0 else n do
			m.teintes[i] = Color3.fromRGB(u8(), u8(), u8())
		end
		local t = if n > 4096 then nil else nombres(f * 3)
		for i = 1, f * 3 do
			m.faces[i] = (if t then t[i] else u16()) + 1
		end
		if palette then
			local coins = table.create(f * 3)
			for i = 1, if uni then f else f * 3 do
				local c = u8() + 1
				if uni then
					coins[i * 3 - 2], coins[i * 3 - 1], coins[i * 3] = c, c, c
				else
					coins[i] = c
				end
			end
			m.coins = coins
		end
		if miroir then -- gant gauche : même modèle retourné, et ses faces avec lui
			m.centre *= Vector3.new(-1, 1, 1)
			for i, v in m.sommets do
				m.sommets[i] = v * Vector3.new(-1, 1, 1)
			end
			for i = 1, #m.faces, 3 do
				m.faces[i], m.faces[i + 1] = m.faces[i + 1], m.faces[i]
			end
		end
		table.insert(r, m)
	end
	return r
end

---------------------------------------------------------------- fabrication
-- teinte : couleur d'un sommet (rang, position). La couleur de la pièce est multipliée par celle des sommets.
local COLLISION = { CollisionFidelity = Enum.CollisionFidelity.Box }
local function piece(maille: EditableMesh): MeshPart
	if not refus.fige then -- contenu figé : ne compte plus dans la mémoire des maillages modifiables
		local ok, p = pcall(function()
			local resultat, contenu = (AssetService :: any):CreateDataModelContentAsync(Content.fromObject(maille))
			assert(resultat == (Enum :: any).CreateContentResult.Success, tostring(resultat))
			return AssetService:CreateMeshPartAsync(contenu, COLLISION)
		end)
		if ok then
			comptes.fige += 1
			return p
		end
		refus.fige = tostring(p)
	end
	-- sinon une copie de taille fixe, qui ne réserve que la place utile
	local fixe = AssetService:CreateEditableMeshAsync(Content.fromObject(maille), { FixedSize = true })
	assert(fixe, "mémoire des maillages épuisée (copie)")
	local p = AssetService:CreateMeshPartAsync(Content.fromObject(fixe), COLLISION)
	comptes.fixe += 1
	return p
end

-- Normale de chaque coin : adoucie avec les faces voisines presque dans le même plan, vive au-delà de 40 degrés (murs, poutres, tuiles).
local function aretes(m: Brut): { Vector3 }
	local s, f = m.sommets, m.faces
	local normales, voisins = table.create(#f // 3), table.create(#s)
	for i = 1, #f, 3 do
		local n = (s[f[i + 1]] - s[f[i]]):Cross(s[f[i + 2]] - s[f[i]])
		normales[(i + 2) // 3] = if n.Magnitude > 1e-9 then n.Unit else Vector3.yAxis
		for k = i, i + 2 do
			local v = voisins[f[k]]
			if v then
				table.insert(v, (i + 2) // 3)
			else
				voisins[f[k]] = { (i + 2) // 3 }
			end
		end
	end
	local r = table.create(#f)
	for i, sommet in f do
		local n = normales[(i + 2) // 3]
		local total = Vector3.zero
		for _, k in voisins[sommet] do
			if normales[k]:Dot(n) > 0.76 then
				total += normales[k]
			end
		end
		r[i] = total.Unit
	end
	return r
end

local function fabriquer(m: Brut, teinte: ((number) -> Color3)?): MeshPart
	local maille = AssetService:CreateEditableMesh()
	assert(maille, "mémoire des maillages épuisée")
	local points, couleurs = table.create(#m.sommets), table.create(#m.sommets)
	for i, v in m.sommets do
		points[i] = maille:AddVertex(v)
	end
	for i, c in m.teintes do
		couleurs[i] = maille:AddColor(if teinte then teinte(i) else c, 1)
	end
	local coins = m.coins or m.faces
	local plans = if m.coins then aretes(m) else nil
	for i = 1, #m.faces, 3 do
		local face = maille:AddTriangle(points[m.faces[i]], points[m.faces[i + 1]], points[m.faces[i + 2]])
		maille:SetFaceColors(face, { couleurs[coins[i]], couleurs[coins[i + 1]], couleurs[coins[i + 2]] })
		if plans then
			maille:SetFaceNormals(face, { maille:AddNormal(plans[i]), maille:AddNormal(plans[i + 1]), maille:AddNormal(plans[i + 2]) })
		end
	end
	local ok, p = pcall(piece, maille)
	maille:Destroy() -- libère la place pour le suivant
	assert(ok, p)
	p.Name = m.nom
	p.Size = m.taille
	p.Color = if teinte then Color3.new(1, 1, 1) else m.couleur -- blanc : toutes les couleurs sont sur les sommets
	p.Material = (Enum.Material :: any)[m.matiere]
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	if m.matiere == "Neon" then
		p.CastShadow = false
	end
	return p
end

local function preparer(nom: string, miroir: boolean?)
	local r = {}
	for i, m in lire(nom, miroir) do
		if miroir ~= nil then
			task.wait() -- gant : une pièce par image, le joueur est déjà en train de jouer
		end
		r[i] = { nom = m.nom, piece = fabriquer(m), cadre = CFrame.new(m.centre) }
	end
	modeles[if miroir then nom .. "/gauche" else nom] = r
end

---------------------------------------------------------------- gants : fabriqués à la demande, un par un, pour ne pas allonger le chargement
type Commande = { nom: string, miroir: boolean, prets: { () -> () } }
local file: { Commande } = {}
local commandes: { [string]: Commande } = {}
local actif, rates, gantsFaits, raison = false, 0, 0, "aucune erreur"
local function travailler()
	actif = true
	while #file > 0 do
		local c = table.remove(file, 1) :: Commande
		local ok, e = pcall(preparer, c.nom, c.miroir)
		if ok then
			gantsFaits += 1
			for _, f in c.prets do
				task.spawn(f)
			end
		else
			rates += 1
			raison = `{c.nom} : {e}`
			if rates >= 3 then
				table.clear(file) -- Roblox refuse : les gants gardent leurs formes simples
			end
		end
		task.wait()
	end
	actif = false
	print(`[PoingFinal] gants : {gantsFaits} fabriqués, {rates} refusés | {raison}`)
end

-- Le modèle s'il est prêt ; sinon il est commandé, et pret() est appelé quand il arrive.
function Maillages.gant(id: string, gauche: boolean, pret: (() -> ())?): { Gabarit }?
	local nom = "gant-" .. id
	local cle = if gauche then nom .. "/gauche" else nom
	if modeles[cle] or Maillages.erreur or rates >= 3 then
		return modeles[cle]
	end
	local c = commandes[cle]
	if not c then
		c = { nom = nom, miroir = gauche, prets = {} }
		commandes[cle] = c
		table.insert(file, if gauche then 1 else #file + 1, c) -- un gant porté passe avant les vitrines
	end
	if pret then
		table.insert(c.prets, pret)
	end
	if not actif then
		task.defer(function()
			if not actif then
				travailler()
			end
		end)
	end
	return nil
end

-- Fabrique tous les modèles, un peu à chaque image. Rend la main quand tout est prêt, ou au bout de `limite` secondes.
function Maillages.preparerTout(limite: number)
	local dossier = ReplicatedStorage:FindFirstChild("Modeles")
	local noms = {}
	for _, v in if dossier then dossier:GetChildren() else {} do
		if v.Name:sub(1, 5) ~= "gant-" then
			table.insert(noms, v.Name)
		end
	end
	table.sort(noms)
	local faits, fini, manques, depart = 0, false, 0, os.clock()
	task.spawn(function()
		local debut = os.clock()
		for i, nom in noms do
			local ok, e = pcall(preparer, nom)
			if not ok then
				Maillages.erreur = Maillages.erreur or `{nom} : {e}`
				manques += 1
				if manques >= 3 then
					break -- Roblox refuse : inutile d'insister
				end
			else
				faits += 1
			end
			Maillages.avancee = i / #noms
			if os.clock() - debut > 0.012 then
				task.wait()
				debut = os.clock()
			end
		end
		fini = true
		print(`[PoingFinal] sculptures : {faits}/{#noms} modèles, {comptes.fige} pièces figées, {comptes.fixe} fixes, {math.floor((os.clock() - depart) * 10) / 10} s, refus : {refus.fige or "aucun"} | {Maillages.erreur or "aucune erreur"}`)
	end)
	local t = os.clock()
	while not fini and os.clock() - t < limite do
		task.wait()
	end
end

---------------------------------------------------------------- utilisation
function Maillages.modele(nom: string): { Gabarit }?
	return modeles[nom]
end

-- Pose un modèle dans p.parent. taille : étirement ; habits : { nom de pièce = { couleur, matière } }.
function Maillages.poser(p: { parent: Instance, origine: CFrame, pieces: { BasePart } }, nom: string, cf: CFrame, taille: Vector3, habits: { [string]: { any } }?): boolean
	local modele = modeles[nom]
	if not modele then
		return false
	end
	for _, g in modele do
		local o = g.piece:Clone()
		o.Size = g.piece.Size * taille
		o.CFrame = p.origine * cf * CFrame.new(g.cadre.Position * taille)
		local h = habits and habits[g.nom]
		if h then
			o.Color, o.Material = h[1], h[2]
		end
		o.Parent = p.parent
		table.insert(p.pieces, o)
	end
	return true
end

-- Repeint un modèle posé, sommet par sommet, dès que son maillage spécial est fait. peindre(couleur, position) : la
-- nouvelle couleur, ou nil pour garder celle-ci.
function Maillages.repeindre(nom: string, genre: string, pieces: { BasePart }, peindre: (Color3, Vector3) -> Color3?)
	task.spawn(function()
		local cle = `{nom}/{genre}`
		local liste = repeints[cle]
		if not liste then
			liste = {}
			local ok = pcall(function()
				for i, m in lire(nom) do
					if m.matiere ~= "Neon" then
						local ou = m.sommets -- où est chaque couleur
						if m.coins then -- palette : on donne à chaque triangle sa propre couleur, prise en son milieu
							local teintes, coins, f = {}, {}, m.faces
							ou = {}
							for k = 1, #f, 3 do
								local n = (k + 2) // 3
								teintes[n] = m.teintes[m.coins[k]]
								ou[n] = (m.sommets[f[k]] + m.sommets[f[k + 1]] + m.sommets[f[k + 2]]) / 3
								coins[k], coins[k + 1], coins[k + 2] = n, n, n
							end
							m.teintes, m.coins = teintes, coins
						end
						liste[i] = fabriquer(m, function(k)
							local b, t = m.couleur, m.teintes[k]
							local avant = Color3.new(b.R * t.R, b.G * t.G, b.B * t.B)
							return peindre(avant, ou[k] + m.centre) or avant
						end) :: any
					end
				end
			end)
			if not ok then
				return
			end
			repeints[cle] = liste
		end
		for i, g in liste :: { [number]: BasePart } do
			local o = pieces[i] :: MeshPart
			if o and o.Parent then
				local taille = o.Size
				o:ApplyMesh(g :: MeshPart)
				o.Size, o.Color = taille, Color3.new(1, 1, 1)
			end
		end
	end)
end

return Maillages
