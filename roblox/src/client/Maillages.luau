-- Les modèles sculptés dans Blender (outils/sculpture). Leurs données sont dans ReplicatedStorage.Modeles et le jeu
-- fabrique lui-même les maillages (EditableMesh) : rien à importer sur le compte, donc aucun droit d'accès à régler.
-- Roblox ne laisse que quelques EditableMesh ouverts à la fois (8 mesurés) : chacun est figé puis détruit aussitôt.
-- Si Roblox refuse, tout le jeu garde ses formes simples et Maillages.erreur dit pourquoi.
-- Jeu publié : activer « Allow Mesh / Image APIs » dans Experience Settings > Security.
--!native
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Appareil = require(script.Parent.Appareil)

local Maillages = { erreur = nil :: string?, avancee = 0, fini = false }

export type Gabarit = { nom: string, piece: BasePart, cadre: CFrame, relief: number? }
local modeles: { [string]: { Gabarit } } = {}
local repeints: { [string]: { BasePart } } = {}
local comptes = { fige = 0, fixe = 0 }
local refus: { [string]: string } = {} -- première erreur de chaque méthode

---------------------------------------------------------------- lecture (format écrit par outils/sculpture/format.py)
local CODE = {}
for i = 1, 64 do
	CODE[("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"):byte(i)] = i - 1
end
-- Pendant la partie, la fabrication rend la main toutes les 3 ms de travail : on ne la sent pas.
local douces: { [thread]: number } = {}
local function souffler()
	local t = douces[coroutine.running()]
	if t and os.clock() - t > 0.003 then
		task.wait()
		douces[coroutine.running()] = os.clock()
	end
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
		if i % 1024 == 0 then
			souffler()
		end
	end
	return b
end

type Brut = { nom: string, matiere: string, couleur: Color3, centre: Vector3, taille: Vector3, sommets: { Vector3 }, teintes: { Color3 }, faces: { number }, coins: { number }?, plots: boolean? }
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
	-- Plots de brique : le fichier ne donne que leur place, leur sens et leur couleur ; le cylindre à huit côtés est dessiné ici.
	local function plots(m, nombre: number)
		o += 8
		local rayon, hauteur = buffer.readf32(b, o - 8), buffer.readf32(b, o - 4)
		local nbSens, nbTeintes = u16(), u16()
		local anneaux, normales = table.create(nbSens), table.create(nbSens)
		for i = 1, nbSens do
			local w, u = v3(), v3()
			local x, anneau = w:Cross(u), table.create(8)
			for c = 1, 8 do
				local a = (c - 0.5) / 8 * math.pi * 2
				anneau[c] = (u * math.cos(a) + x * math.sin(a)) * rayon
			end
			anneaux[i], normales[i] = anneau, w * hauteur
		end
		for i = 1, nbTeintes do -- côté dans l'ombre, dessus dans la lumière
			local c = Color3.fromRGB(u8(), u8(), u8())
			m.teintes[i * 2 - 1] = Color3.new(c.R * 0.8, c.G * 0.8, c.B * 0.8)
			m.teintes[i * 2] = Color3.new(math.min(1, c.R * 1.05 + 0.012), math.min(1, c.G * 1.05 + 0.012), math.min(1, c.B * 1.05 + 0.012))
		end
		local p, sens, teintes = nombres(nombre * 3), o, o + nombre
		o += nombre * 2
		local s, f, k = m.sommets, m.faces, {}
		for i = 1, nombre do
			local centre = Vector3.new(p[i * 3 - 2] / 4095 - 0.5, p[i * 3 - 1] / 4095 - 0.5, p[i * 3] / 4095 - 0.5) * m.taille
			local q, t = buffer.readu8(b, sens + i - 1) + 1, buffer.readu8(b, teintes + i - 1) * 2
			local n = #s
			for c = 1, 8 do
				s[n + c] = centre + anneaux[q][c]
				s[n + c + 8] = centre + anneaux[q][c] + normales[q]
			end
			local function triangle(x: number, y: number, z: number, c: number)
				local d = #f
				f[d + 1], f[d + 2], f[d + 3] = n + x, n + y, n + z
				k[d + 1], k[d + 2], k[d + 3] = c, c, c
			end
			for c = 1, 8 do
				local d = c % 8 + 1
				triangle(c, d, d + 8, t + 1)
				triangle(c, d + 8, c + 8, t + 1)
			end
			for c = 2, 7 do
				triangle(9, c + 8, c + 9, t + 2)
			end
		end
		m.coins, m.plots, m.relief = k, true, hauteur
		local bas, haut = s[1], s[1] -- la pièce prend la taille exacte de ses sommets : la boîte du fichier est un peu plus large
		for _, x in s do
			bas, haut = bas:Min(x), haut:Max(x)
		end
		local milieu = (bas + haut) / 2
		for i, x in s do
			s[i] = x - milieu
		end
		m.centre += milieu
		m.taille = (haut - bas):Max(Vector3.one * 0.05)
	end
	local function retourner(m) -- gant gauche : même modèle retourné, et ses faces avec lui
		if not miroir then
			return
		end
		m.centre *= Vector3.new(-1, 1, 1)
		for i, v in m.sommets do
			m.sommets[i] = v * Vector3.new(-1, 1, 1)
		end
		for i = 1, #m.faces, 3 do
			m.faces[i], m.faces[i + 1] = m.faces[i + 1], m.faces[i]
		end
	end
	local r = {}
	for _ = 1, u16() do
		local m = { nom = mot(), matiere = mot(), couleur = Color3.fromRGB(u8(), u8(), u8()), centre = v3(), taille = v3(), sommets = {}, teintes = {}, faces = {} }
		local n, f = u16(), u16()
		local uni = false
		local palette = n == 0 -- village : { 0, sommets, triangles, couleurs }, une couleur de la palette par coin
		if palette then
			n, f = f, u16()
			if n == 0 then
				plots(m, f)
				retourner(m)
				table.insert(r, m)
				continue
			end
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
		retourner(m)
		table.insert(r, m)
		souffler()
	end
	return r
end

---------------------------------------------------------------- fabrication
-- teinte : couleur d'un sommet (rang, position). La couleur de la pièce est multipliée par celle des sommets.
-- Le néon de Roblox pousse les couleurs : une teinte moyenne sort brûlée, une teinte sombre sort noire. Mesuré dans Studio :
-- affiché = 7 x couleur ^ 2,8 par canal. On inverse, et la couleur demandée est celle qu'on voit.
local function juste(x: number): number
	return (x / 7) ^ (1 / 2.8)
end
function Maillages.neon(c: Color3): Color3
	return Color3.new(juste(c.R), juste(c.G), juste(c.B))
end
Maillages.neonDoux = Maillages.neon -- pour le ciel : la teinte voulue à l'écran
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

-- Normale de chaque coin (les grandes faces comptent plus : une dalle reste plate malgré ses bords ronds) : adoucie avec les faces voisines presque dans le même plan, vive au-delà de 46 degrés (murs, poutres, tuiles ; un plot à huit côtés reste rond).
local function aretes(m: Brut): { Vector3 }
	local s, f = m.sommets, m.faces
	local normales, aires, voisins = table.create(#f // 3), table.create(#f // 3), table.create(#s)
	for i = 1, #f, 3 do
		local n = (s[f[i + 1]] - s[f[i]]):Cross(s[f[i + 2]] - s[f[i]])
		aires[(i + 2) // 3] = math.max(n.Magnitude, 1e-6)
		normales[(i + 2) // 3] = if n.Magnitude > 1e-9 then n.Unit else Vector3.yAxis
		for k = i, i + 2 do
			local v = voisins[f[k]]
			if v then
				table.insert(v, (i + 2) // 3)
			else
				voisins[f[k]] = { (i + 2) // 3 }
			end
		end
		if i % 768 == 1 then
			souffler()
		end
	end
	local r = table.create(#f)
	for i, sommet in f do
		local n = normales[(i + 2) // 3]
		local total = Vector3.zero
		for _, k in voisins[sommet] do
			if normales[k]:Dot(n) > 0.69 then
				total += normales[k] * aires[k]
			end
		end
		r[i] = total.Unit
		if i % 512 == 0 then
			souffler()
		end
	end
	return r
end

local function fabriquer(m: Brut, teinte: ((number) -> Color3)?): MeshPart
	local maille = AssetService:CreateEditableMesh()
	assert(maille, "mémoire des maillages épuisée")
	local points, couleurs = table.create(#m.sommets), table.create(#m.sommets)
	for i, v in m.sommets do
		points[i] = maille:AddVertex(v)
		if i % 256 == 0 then
			souffler()
		end
	end
	for i, c in m.teintes do
		couleurs[i] = maille:AddColor(if teinte then teinte(i) else c, 1)
	end
	local coins = m.coins or m.faces
	local plans = if m.coins then aretes(m) else nil
	-- Roblox refuse un maillage qui a trop de normales : les coins de même direction partagent la leur
	local connues: { [number]: number } = {}
	local function normale(n: Vector3): number
		local cle = (math.round(n.X * 200) + 200) * 160801 + (math.round(n.Y * 200) + 200) * 401 + math.round(n.Z * 200) + 200
		local r = connues[cle]
		if not r then
			r = maille:AddNormal(n)
			connues[cle] = r
		end
		return r
	end
	for i = 1, #m.faces, 3 do
		local face = maille:AddTriangle(points[m.faces[i]], points[m.faces[i + 1]], points[m.faces[i + 2]])
		maille:SetFaceColors(face, { couleurs[coins[i]], couleurs[coins[i + 1]], couleurs[coins[i + 2]] })
		if plans then
			maille:SetFaceNormals(face, { normale(plans[i]), normale(plans[i + 1]), normale(plans[i + 2]) })
		end
		if i % 384 == 1 then
			souffler()
		end
	end
	local ok, p = pcall(piece, maille)
	maille:Destroy() -- libère la place pour le suivant
	assert(ok, p)
	p.Name = m.nom
	p.Size = m.taille
	p.Color = if teinte then Color3.new(1, 1, 1) elseif m.matiere == "Neon" then Maillages.neon(m.couleur) else m.couleur -- blanc : toutes les couleurs sont sur les sommets
	p.Material = if m.matiere == "Neon" or m.matiere == "Metal" or m.matiere == "Foil" then (Enum.Material :: any)[m.matiere] else Enum.Material.SmoothPlastic -- tout est en plastique lisse
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	if m.matiere == "Neon" or m.plots then
		p.CastShadow = false
	end
	return p
end

local function preparer(nom: string, miroir: boolean?)
	local r = {}
	for _, m in lire(nom, miroir) do
		if nom == "heros" and miroir and not m.nom:match("Arm") and not m.nom:match("Hand") and not m.nom:match("Leg") and not m.nom:match("Foot") then
			continue -- la tête et le torse n'ont pas de côté gauche
		end
		if miroir ~= nil then
			task.wait() -- gant : une pièce par image, le joueur est déjà en train de jouer
		end
		r[#r + 1] = { nom = m.nom, piece = fabriquer(m), cadre = CFrame.new(m.centre), relief = (m :: any).relief }
	end
	modeles[if miroir then nom .. "/gauche" else nom] = r
end

---------------------------------------------------------------- gants et monstres : fabriqués à la demande, un par un, pour ne pas allonger le chargement
type Commande = { nom: string, miroir: boolean, fond: boolean, prets: { () -> () } }
local file: { Commande } = {}
local commandes: { [string]: Commande } = {}
local refuses: { [string]: boolean } = {}
local actif, raison = false, "aucune erreur"
local GANT, MONSTRE = 1, 2
local rates, faitsPar = { 0, 0 }, { 0, 0 } -- une sorte refusée trois fois garde ses formes simples, sans gêner l'autre
local function sorte(nom: string): number
	return if nom:sub(1, 5) == "gant-" then GANT else MONSTRE
end
-- Les monstres géants (LEGENDARIO et DIVINO, « 3d », « 10e »…).
local function geant(nom: string): boolean
	return nom:match("^%d+[de]$") ~= nil
end
local function travailler()
	actif = true
	douces[coroutine.running()] = os.clock()
	while #file > 0 do
		local c = table.remove(file, 1) :: Commande
		local s = sorte(c.nom)
		if rates[s] < 3 then
			local ok, e = pcall(preparer, c.nom, c.miroir)
			if ok then
				faitsPar[s] += 1
			else
				rates[s] += 1
				refuses[if c.miroir then c.nom .. "/gauche" else c.nom] = true
				raison = `{c.nom} : {e}`
			end
		end
		commandes[if c.miroir then c.nom .. "/gauche" else c.nom] = nil
		for _, f in c.prets do
			task.spawn(f)
		end
		task.wait()
	end
	actif = false
	douces[coroutine.running()] = nil
	print(`[PoingFinal] gants : {faitsPar[GANT]} fabriqués, {rates[GANT]} refusés ; monstres : {faitsPar[MONSTRE]} fabriqués, {rates[MONSTRE]} refusés | {raison}`)
end

-- Vrai si le modèle ne viendra jamais : formes simples.
local function abandonne(cle: string, nom: string): boolean
	return refuses[cle] or Maillages.erreur ~= nil or rates[sorte(nom)] >= 3
end
-- fond : personne ne l'attend, il passe après tout ce qui est demandé.
local function commander(nom: string, gauche: boolean, urgent: boolean, pret: (() -> ())?, fond: boolean?)
	local cle = if gauche then nom .. "/gauche" else nom
	local c = commandes[cle]
	if not c then
		c = { nom = nom, miroir = gauche, fond = fond == true, prets = {} }
		local place = if urgent then 1 else #file + 1
		while not urgent and not c.fond and place > 1 and file[place - 1].fond do
			place -= 1
		end
		commandes[cle] = c
		table.insert(file, place, c)
	elseif urgent then
		c.fond = false
		local i = table.find(file, c)
		if i then
			table.remove(file, i)
			table.insert(file, 1, c)
		end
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
end

-- Le modèle s'il est prêt ; sinon il est commandé, et pret() est appelé quand il arrive.
function Maillages.gant(id: string, gauche: boolean, pret: (() -> ())?): { Gabarit }?
	local nom = "gant-" .. id
	local cle = if gauche then nom .. "/gauche" else nom
	if not modeles[cle] and not abandonne(cle, nom) then
		commander(nom, gauche, gauche, pret) -- un gant porté passe avant les vitrines
	end
	return modeles[cle]
end

-- Le corps sculpté du joueur (côté droit et milieu, ou côté gauche). Même règle que les gants.
function Maillages.heros(gauche: boolean, pret: (() -> ())?): { Gabarit }?
	local cle = if gauche then "heros/gauche" else "heros"
	if not modeles[cle] and not abandonne(cle, "heros") then
		commander("heros", gauche, true, pret)
	end
	return modeles[cle]
end

-- Vrai si ce monstre peut être dessiné tout de suite ; sinon il est commandé en priorité, et pret() est appelé quand il arrive.
function Maillages.monstre(id: string, pret: (() -> ())?): boolean
	if modeles[id] or abandonne(id, id) then
		return true
	end
	commander(id, false, true, pret)
	return false
end

-- Sur un téléphone, les plus gros décors ne sont pas sculptés : leur version de loin (vingt fois moins de triangles) sert aussi
-- de près. Moitié moins à fabriquer, donc chargement plus court et mémoire épargnée.
local LEGERS = { "v-PavillonVIPHaut", "v-PavillonVIP", "v-Pagode", "v-Boutique", "v-MaisonA", "v-MaisonB", "v-GrandArbre", "v-TasPiecesC", "v-TasPiecesB", "v-Dragon", "v-Fuji", "v-ToriiGeant" }
-- Ceux que montre l'écran de chargement.
Maillages.PREMIERS = { "v-NuageA", "v-NuageB", "v-Torii", "v-SakuraA", "v-SakuraB", "poing", "v-LanternePierre", "v-LionA", "v-LionB", "v-Pin" }
-- Fabrique tous les modèles, un peu à chaque image. Rend la main quand tout est prêt, ou au bout de `limite` secondes.
function Maillages.preparerTout(limite: number)
	local dossier = ReplicatedStorage:FindFirstChild("Modeles")
	local noms = {}
	for _, v in if dossier then dossier:GetChildren() else {} do
		if v.Name:sub(1, 5) == "gant-" or v.Name == "heros" or geant(v.Name) or Appareil.leger and table.find(LEGERS, v.Name) then
			continue
		end
		table.insert(noms, v.Name)
	end
	table.sort(noms, function(a, b)
		local function rang(n: string): number -- les géants du paysage en dernier : le joueur est déjà en train de jouer
			return table.find(Maillages.PREMIERS, n) or if n:sub(1, 6) == "geant-" then 100 else 99
		end
		local i, j = rang(a), rang(b)
		return if i ~= j then i < j else a < b
	end)
	local faits, fini, manques, depart = 0, false, 0, os.clock()
	local attendus = 0 -- ce qu'il faut pour commencer à jouer
	for _, n in noms do
		attendus += if n:sub(1, 6) == "geant-" then 0 else 1
	end
	Maillages.preparerBriques()
	local suivant, ouvriers = 0, 3 -- trois modèles à la fois : Roblox travaille pendant que le jeu lit le suivant
	local function ouvrier()
		local debut = os.clock()
		while suivant < #noms do
			suivant += 1
			local nom = noms[suivant]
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
			Maillages.avancee = math.max(Maillages.avancee, math.min(1, (faits + manques) / attendus))
			if os.clock() - debut > 0.012 then
				task.wait()
				debut = os.clock()
			end
		end
		ouvriers -= 1
		if ouvriers > 0 then
			return
		end
		fini = true
		Maillages.fini = true
		print(`[PoingFinal] sculptures : {faits}/{#noms} modèles, {comptes.fige} pièces figées, {comptes.fixe} fixes, {math.floor((os.clock() - depart) * 10) / 10} s, refus : {refus.fige or "aucun"} | {Maillages.erreur or "aucune erreur"}`)
		for _, v in if dossier and not Maillages.erreur then dossier:GetChildren() else {} do -- les monstres se fabriquent pendant que le joueur joue
			if geant(v.Name) then
				commander(v.Name, false, false, nil, true)
			end
		end
	end
	for _ = 1, ouvriers do
		task.spawn(ouvrier)
	end
	local t = os.clock()
	while not fini and faits + manques < attendus and os.clock() - t < limite do
		task.wait()
	end
	for _, n in if Appareil.leger then LEGERS else {} do
		modeles[n] = modeles[n] or modeles["loin-" .. n]
	end
end

---------------------------------------------------------------- le ciel
-- Une demi-sphère vue de l'intérieur, en dégradé continu. teinte(h, dos) : h de 0 (horizon) à 1 (zénith), dos : 0 côté soleil
-- (vers -z), 1 à l'opposé. nil si Roblox refuse les maillages.
function Maillages.dome(teinte: (number, number) -> Color3): BasePart?
	local RAYON, N, ETAGES = 960, 36, { -0.09, -0.02, 0.03, 0.08, 0.14, 0.2, 0.27, 0.34, 0.42, 0.5, 0.58, 0.66, 0.74, 0.82, 0.89, 0.95, 0.985 }
	local m = { nom = "Dome", matiere = "Neon", couleur = Color3.new(1, 1, 1), centre = Vector3.zero, taille = Vector3.zero, sommets = {}, teintes = {}, faces = {} }
	for _, y in ETAGES do
		local r = math.sqrt(1 - y * y) * RAYON
		for k = 0, N - 1 do
			local a = k / N * math.pi * 2
			local c = teinte(math.clamp(y, 0, 1), (1 - math.cos(a)) / 2)
			table.insert(m.sommets, Vector3.new(math.sin(a) * r, y * RAYON, -math.cos(a) * r))
			table.insert(m.teintes, Maillages.neonDoux(c)) -- le néon sort plus clair que sa couleur
		end
	end
	table.insert(m.sommets, Vector3.new(0, RAYON, 0))
	local haut = teinte(1, 0.5)
	table.insert(m.teintes, Maillages.neonDoux(haut))
	local function face(a: number, b: number, c: number)
		local d = #m.faces
		m.faces[d + 1], m.faces[d + 2], m.faces[d + 3] = a, b, c
	end
	for e = 0, #ETAGES - 2 do
		for k = 0, N - 1 do
			local a, b = e * N + k + 1, e * N + (k + 1) % N + 1
			face(a, b, b + N)
			face(a, b + N, a + N)
		end
	end
	local d, sommet = (#ETAGES - 1) * N, #m.sommets
	for k = 0, N - 1 do
		face(d + k + 1, d + (k + 1) % N + 1, sommet)
	end
	local bas, fin = m.sommets[1], m.sommets[1]
	for _, v in m.sommets do
		bas, fin = bas:Min(v), fin:Max(v)
	end
	m.taille = fin - bas
	for i, v in m.sommets do
		m.sommets[i] = v - (bas + fin) / 2
	end
	local ok, p = pcall(fabriquer, m :: any)
	if not ok then
		return nil
	end
	p.Color, p.CastShadow = Color3.new(1, 1, 1), false
	p:SetAttribute("Taille", m.taille)
	return p
end

---------------------------------------------------------------- briques blanches, à teinter avec Color
-- nx x nz plots espacés de pas ; haut : hauteur de la brique sous les plots (0 : plots seuls) ; plot : hauteur d'un plot.
local function moule(nx: number, nz: number, pas: number, haut: number, plot: number, cotes: number, dessus: boolean?): BasePart
	local m = { nom = "Brique", matiere = "SmoothPlastic", couleur = Color3.new(1, 1, 1), centre = Vector3.zero, taille = Vector3.zero, sommets = {}, teintes = if haut == 0 then { Color3.new(0.97, 0.97, 0.97), Color3.new(1, 1, 1), Color3.new(1, 1, 1) } else { Color3.new(0.86, 0.86, 0.86), Color3.new(1, 1, 1), Color3.new(0.95, 0.95, 0.95) }, faces = {}, coins = {}, plots = haut == 0 }
	local bas, r = -(haut + plot) / 2, pas * 0.31
	local function triangle(b: number, x: number, y: number, z: number, t: number)
		for _, v in { x, y, z } do
			table.insert(m.faces, b + v)
			table.insert(m.coins, t)
		end
	end
	if haut > 0 then
		local x, z, y = nx * pas / 2, nz * pas / 2, bas + haut
		for _, v in { { -x, bas, -z }, { x, bas, -z }, { x, bas, z }, { -x, bas, z }, { -x, y, -z }, { x, y, -z }, { x, y, z }, { -x, y, z } } do
			table.insert(m.sommets, Vector3.new(v[1], v[2], v[3]))
		end
		for _, q in { { 1, 5, 6, 2 }, { 2, 6, 7, 3 }, { 3, 7, 8, 4 }, { 4, 8, 5, 1 }, { 5, 8, 7, 6 }, { 1, 2, 3, 4 } } do
			triangle(0, q[1], q[2], q[3], 3)
			triangle(0, q[1], q[3], q[4], 3)
		end
	end
	for i = 0, nx * nz - 1 do
		local c, b = Vector3.new((i % nx + 0.5 - nx / 2) * pas, bas + haut, (i // nx + 0.5 - nz / 2) * pas), #m.sommets
		for e = 0, 1 do
			for k = 1, cotes do
				local a = k / cotes * math.pi * 2
				table.insert(m.sommets, c + Vector3.new(math.cos(a) * r, e * plot, math.sin(a) * r))
			end
		end
		for k = 1, if dessus and i > 0 then 0 else cotes do -- le premier plot garde ses côtés : le carreau a la bonne épaisseur
			local d = k % cotes + 1
			triangle(b, k, d + cotes, d, 1)
			triangle(b, k, k + cotes, d + cotes, 1)
		end
		for k = 2, cotes - 1 do
			triangle(b, cotes + 1, k + cotes + 1, k + cotes, 2)
		end
	end
	local coin, fin = m.sommets[1], m.sommets[1]
	for _, v in m.sommets do
		coin, fin = coin:Min(v), fin:Max(v)
	end
	m.taille = fin - coin
	return fabriquer(m :: any)
end

-- Un carreau de sol : les plots seuls. loin : le dessus des plots seulement, cinq fois moins de triangles.
function Maillages.tapis(n: number, pas: number, loin: boolean?): BasePart?
	local ok, p = pcall(moule, n, n, pas, 0, pas * 0.085, if loin then 6 else 8, loin)
	return if ok then p else nil
end

local moules: { [string]: BasePart } = {}
local FORMES = { { 1, 1 }, { 1, 2 }, { 2, 2 }, { 2, 3 }, { 2, 4 }, { 4, 4 }, { 8, 8 } }
function Maillages.preparerBriques()
	for _, f in FORMES do
		local ok, p = pcall(moule, f[1], f[2], 1, 1, 0.2, 8)
		if not ok then
			return -- Roblox refuse les maillages : les briques seront de simples blocs
		end
		p.CastShadow = false
		moules[f[1] .. "x" .. f[2]] = p
	end
end

-- Une brique nx x nz (voir FORMES), plots compris dans la taille. Ne fait jamais attendre.
function Maillages.brique(nx: number, nz: number, taille: Vector3, couleur: Color3): BasePart
	local m = moules[nx .. "x" .. nz]
	local o: BasePart
	if m then
		o = m:Clone()
	else
		o = Instance.new("Part")
		o.Material = Enum.Material.SmoothPlastic
		o.Anchored, o.CanCollide, o.CanTouch, o.CanQuery, o.CastShadow = true, false, false, false, false
	end
	o.Size, o.Color = taille, couleur
	return o
end

---------------------------------------------------------------- utilisation
function Maillages.modele(nom: string): { Gabarit }?
	return modeles[nom]
end

-- Ce qui est loin coûte peu : le décor a deux dessins (le vrai de près, une version légère de loin : outils/sculpture/loin.py),
-- les plots et les petits objets s'effacent quand ils ne feraient plus que quelques pixels, et les lampes lointaines s'éteignent.
type Suivi = { o: BasePart, de: number, a: number, cache: boolean, place: Vector3?, rayon: number, lampe: Light? }
local suivis: { Suivi } = {}
local caches: { [BasePart]: boolean } = setmetatable({}, { __mode = "k" }) :: any
Maillages.caches = caches -- pièces effacées par la distance
local tour = 0
Maillages.portee = 1 -- appareil en peine : tout s'allège plus près (client/Fluidite)
local function suivre(o: BasePart, de: number, a: number, place: Vector3?, lampe: Light?)
	table.insert(suivis, { o = o, de = de, a = a, cache = false, place = place, rayon = o.Size.Magnitude / 2, lampe = lampe })
end
-- Une lampe du décor : elle n'éclaire que de près.
function Maillages.lampe(l: Light, o: BasePart, portee: number)
	suivre(o, 0, portee, o.CFrame.Position, l)
end
game:GetService("RunService").Heartbeat:Connect(function()
	local camera, n, k = workspace.CurrentCamera.CFrame.Position, #suivis, Maillages.portee
	for _ = 1, math.min(n, math.ceil(n / 14)) do -- un quatorzième par image
		tour = if tour <= 1 then #suivis else tour - 1
		local q = suivis[tour]
		if not q then
			break
		elseif q.o.Parent == nil then -- objet détruit, ou décor rangé pour l'instant
			if q.place then
				continue
			end
			suivis[tour] = suivis[#suivis]
			suivis[#suivis] = nil
			continue
		end
		local d = if q.place then (q.place - camera).Magnitude else (q.o.CFrame.Position - camera).Magnitude - q.rayon
		local marge = if q.cache then 0 else 3 -- pas d'hésitation à la limite
		local cache = d < q.de * k - marge or d >= q.a * k + marge
		if q.cache ~= cache then
			q.cache = cache
			if q.lampe then
				q.lampe.Enabled = not cache
			else
				q.o.LocalTransparencyModifier = if cache then 1 else 0
				caches[q.o] = if cache then true else nil
			end
		end
	end
end)

-- Demi-taille d'un modèle, pour savoir jusqu'où il se voit.
local rayons: { [string]: number } = {}
local function rayonDe(nom: string): number
	if not rayons[nom] then
		local r = 0
		for _, g in modeles[nom] do
			r = math.max(r, g.cadre.Position.Magnitude * 0.6 + g.piece.Size.Magnitude * 0.42)
		end
		rayons[nom] = r
	end
	return rayons[nom]
end

-- Pose un modèle dans p.parent. taille : étirement ; habits : { nom de pièce = { couleur } }.
-- decor : objet immobile du décor, avec sa version légère de loin.
function Maillages.poser(p: { parent: Instance, origine: CFrame, pieces: { BasePart } }, nom: string, cf: CFrame, taille: Vector3, habits: { [string]: { any } }?, decor: boolean?): boolean
	local modele = modeles[nom]
	if not modele then
		return false
	end
	local rayon = rayonDe(nom) * math.max(taille.X, taille.Y, taille.Z)
	local lieu = if decor then (p.origine * cf).Position else nil
	local leger = if decor and not habits then modeles["loin-" .. nom] else nil
	if leger == modele then -- sur un téléphone, une seule version sert partout
		leger = nil
	end
	local limite = if leger then math.clamp(rayon * 4, 40, 105) + rayon else 1e9 -- à partir d'où la version légère suffit
	local fin = if decor and rayon < 5 then rayon * 34 + 24 else 1e9 -- les petites choses disparaissent
	local function mettre(g: Gabarit, de: number, a: number, ombre: boolean)
		local o = g.piece:Clone()
		o.Size = g.piece.Size * taille
		o.CFrame = p.origine * cf * CFrame.new(g.cadre.Position * taille)
		local h = habits and habits[g.nom]
		if h then
			o.Color = h[1]
		end
		if not ombre then
			o.CastShadow = false
		end
		if g.relief then
			a = math.min(a, (if lieu then rayon else 0) + math.max(48, g.relief * taille.Y * 230))
		end
		if de > 0 then
			o.LocalTransparencyModifier = 1
		end
		o.Parent = p.parent
		if de > 0 or a < 1e8 then
			suivre(o, de, a, lieu)
			suivis[#suivis].cache = de > 0
			caches[o] = if de > 0 then true else nil
		end
		table.insert(p.pieces, o)
	end
	for _, g in modele do
		mettre(g, 0, math.min(limite, fin), not decor or rayon > (if Appareil.leger then 6 else 1.9))
	end
	if leger and limite < fin then
		for _, g in leger do
			mettre(g, limite, fin, rayon > 8)
		end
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
