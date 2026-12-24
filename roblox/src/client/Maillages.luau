-- Les modèles sculptés dans Blender (outils/sculpture). Leurs données sont dans ReplicatedStorage.Modeles et le jeu
-- fabrique lui-même les maillages (EditableMesh) : rien à importer sur le compte, donc aucun droit d'accès à régler.
-- Si Roblox refuse, tout le jeu garde ses formes simples et Maillages.erreur dit pourquoi.
-- Jeu publié : activer « Allow Mesh / Image APIs » dans Experience Settings > Security.
--!native
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maillages = { erreur = nil :: string?, avancee = 0 }

export type Gabarit = { nom: string, piece: BasePart, cadre: CFrame }
local modeles: { [string]: { Gabarit } } = {}
local arcs: { [string]: { BasePart } } = {}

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

type Brut = { nom: string, matiere: string, couleur: Color3, centre: Vector3, taille: Vector3, sommets: { Vector3 }, teintes: { Color3 }, faces: { number } }
local function lire(nom: string): { Brut }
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
	local r = {}
	for _ = 1, u16() do
		local m = { nom = mot(), matiere = mot(), couleur = Color3.fromRGB(u8(), u8(), u8()), centre = v3(), taille = v3(), sommets = {}, teintes = {}, faces = {} }
		local n, f = u16(), u16()
		for i = 1, n do
			m.sommets[i] = Vector3.new(u16() / 65535 - 0.5, u16() / 65535 - 0.5, u16() / 65535 - 0.5) * m.taille
		end
		for i = 1, n do
			m.teintes[i] = Color3.fromRGB(u8(), u8(), u8())
		end
		for i = 1, f * 3 do
			m.faces[i] = u16() + 1
		end
		table.insert(r, m)
	end
	return r
end

---------------------------------------------------------------- fabrication
-- teinte : couleur d'un sommet (rang, position). La couleur de la pièce est multipliée par celle des sommets.
local function fabriquer(m: Brut, teinte: ((number) -> Color3)?): MeshPart
	local maille = AssetService:CreateEditableMesh()
	assert(maille, "mémoire des maillages épuisée")
	local points, couleurs = table.create(#m.sommets), table.create(#m.sommets)
	for i, v in m.sommets do
		points[i] = maille:AddVertex(v)
		couleurs[i] = maille:AddColor(if teinte then teinte(i) else m.teintes[i], 1)
	end
	for i = 1, #m.faces, 3 do
		local a, b, c = m.faces[i], m.faces[i + 1], m.faces[i + 2]
		maille:SetFaceColors(maille:AddTriangle(points[a], points[b], points[c]), { couleurs[a], couleurs[b], couleurs[c] })
	end
	local p = AssetService:CreateMeshPartAsync(Content.fromObject(maille), { CollisionFidelity = Enum.CollisionFidelity.Box })
	p.Name = m.nom
	p.Size = m.taille
	p.Color = if teinte then Color3.new(1, 1, 1) else m.couleur
	p.Material = (Enum.Material :: any)[m.matiere]
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	if m.matiere == "Neon" then
		p.CastShadow = false
	end
	return p
end

local bruts: { [string]: { Brut } } = {}
local function preparer(nom: string)
	local r = {}
	for i, m in lire(nom) do
		r[i] = { nom = m.nom, piece = fabriquer(m), cadre = CFrame.new(m.centre) }
	end
	modeles[nom] = r
end

-- Fabrique tous les modèles, un peu à chaque image. Rend la main quand tout est prêt, ou au bout de `limite` secondes.
function Maillages.preparerTout(limite: number)
	local dossier = ReplicatedStorage:FindFirstChild("Modeles")
	local noms = {}
	for _, v in if dossier then dossier:GetChildren() else {} do
		table.insert(noms, v.Name)
	end
	table.sort(noms, function(a, b) -- les plus visibles d'abord
		local x, y = a:find("^combattant") ~= nil, b:find("^combattant") ~= nil
		if x ~= y then
			return x
		end
		return a < b
	end)
	local faits, fini = 0, false
	task.spawn(function()
		local debut = os.clock()
		for _, nom in noms do
			local ok, e = pcall(preparer, nom)
			if not ok then
				Maillages.erreur = Maillages.erreur or `{nom} : {e}`
				if faits == 0 then
					break -- Roblox refuse : inutile d'insister
				end
			end
			faits += 1
			Maillages.avancee = faits / #noms
			if os.clock() - debut > 0.012 then
				task.wait()
				debut = os.clock()
			end
		end
		fini = true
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

-- Repeint une créature en arc-en-ciel, sommet par sommet, dès que son maillage spécial est fait.
function Maillages.arcEnCiel(nom: string, pieces: { BasePart })
	task.spawn(function()
		local liste = arcs[nom]
		if not liste then
			liste = {}
			local ok = pcall(function()
				bruts[nom] = bruts[nom] or lire(nom)
				for i, m in bruts[nom] do
					local _, _, clair = m.couleur:ToHSV()
					if clair >= 0.16 and m.matiere ~= "Neon" then
						liste[i] = fabriquer(m, function(k)
							local v, t = m.sommets[k] + m.centre, m.teintes[k]
							local c = Color3.fromHSV((v.Y * 0.16 + v.Z * 0.11 + 5) % 1, 0.6, 1)
							return Color3.new(c.R * t.R, c.G * t.G, c.B * t.B)
						end) :: any
					end
				end
			end)
			bruts[nom] = nil
			if not ok then
				return
			end
			arcs[nom] = liste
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
