-- Pose le village. Les 5 kits importés dans Studio (jeu/kits/*.glb) peuvent être n'importe où dans
-- Workspace, ReplicatedStorage ou ServerStorage : on les retrouve par le nom de leurs maillages, on remet
-- chaque morceau à sa place dans son modèle, puis on copie les modèles selon Partage.Plan.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Catalogue = require(Partage.Catalogue)
local Plan = require(Partage.Plan)

local ENCRE = Color3.fromRGB(26, 16, 30)
local TERRE = Color3.fromRGB(176, 104, 66)
local SOL = 0.5 -- hauteur du dessus du sol

-- Lanternes et feux qui éclairent vraiment : { portée, force }
local LUMIERES = {
	LanternePapier = { 22, 1.6 },
	LanternePierre = { 16, 1.2 },
	Guirlande = { 30, 1.3 },
	LustreLanternes = { 32, 1.4 },
	Brasero = { 24, 2 },
	Comptoir = { 22, 1.4 },
	EtalA = { 14, 1 },
	EtalB = { 14, 1 },
	EtalC = { 14, 1 },
}

-- Bâtiments où l'on entre : boîtes { x, y, z, largeur, hauteur, profondeur } dans le repère du modèle.
local VISITABLES = {
	Boutique = {
		{ 0, 0.35, 0, 30.6, 0.7, 20.8 },
		{ 0, 0.18, 11.2, 19.6, 0.36, 1.7 },
		{ 0, 6.4, -9.5, 29, 11.4, 0.8 },
		{ -14.5, 6.4, 0, 0.8, 11.4, 19 },
		{ 14.5, 6.4, -4, 0.8, 11.4, 11 },
		{ -11.9, 6.4, 9.5, 5.2, 11.4, 0.8 },
		{ 11.9, 6.4, 9.5, 5.2, 11.4, 0.8 },
		{ 0, 12.3, 0, 29, 0.6, 19 },
	},
	PavillonVIP = {
		{ 0, 1, 0, 54.8, 2, 42.8 },
		{ 0, 10, -18, 48, 16, 0.8 },
		{ -24, 10, 0, 0.8, 16, 36 },
		{ 24, 10, 0, 0.8, 16, 36 },
		{ -15, 10, 18, 18, 16, 0.8 },
		{ 15, 10, 18, 18, 16, 0.8 },
		{ 0, 16, 18, 12, 4, 0.8 },
		{ 0, 20, 0, 48, 0.6, 36 },
		-- estrade du trône et sa marche
		{ 0, 2.78, -11.8, 47.2, 1.56, 11.6 },
		{ 0, 2.35, -5, 12.2, 0.7, 2 },
		-- garde-corps de la terrasse
		{ -18, 3.6, 21, 17.6, 3.2, 0.5 },
		{ 18, 3.6, 21, 17.6, 3.2, 0.5 },
		{ -27, 3.6, 0, 0.5, 3.2, 42 },
		{ 27, 3.6, 0, 0.5, 3.2, 42 },
		{ 0, 3.6, -21, 54, 3.2, 0.5 },
		-- colonnes
		{ -13, 10, 7, 2.2, 16, 2.2 },
		{ 13, 10, 7, 2.2, 16, 2.2 },
		{ -13, 10, -4.4, 2.2, 16, 2.2 },
		{ 13, 10, -4.4, 2.2, 16, 2.2 },
	},
}

local Carte = {}

local function invisible(parent: Instance, nom: string, cf: CFrame, taille: Vector3, classe: string?): BasePart
	local p = Instance.new(classe or "Part") :: BasePart
	p.Name = nom
	p.Size = taille
	p.CFrame = cf
	p.Transparency = 1
	p.Anchored = true
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = parent
	return p
end

local function nomCatalogue(p: Instance): string?
	for _, n in { p.Name, p.Parent and p.Parent.Name or "" } do
		for _, essai in { n, (n:gsub("_Node$", "")), (n:gsub("[%._]?%d%d%d$", "")) } do
			if Catalogue[essai] then
				return essai
			end
		end
	end
	return nil
end

-- Retrouve l'échelle et le sens dans lesquels Studio a importé un kit, à partir des centres attendus.
-- morceaux : { { piece = MeshPart, attendu = Vector3 } }. Renvoie échelle, rotation, écart moyen.
function Carte.caler(morceaux): (number, CFrame, number)
	local a, b, loin = morceaux[1], nil, 0
	for _, m in morceaux do
		local d = (m.attendu - a.attendu).Magnitude
		if d > loin then
			b, loin = m, d
		end
	end
	if not b then
		return 1, CFrame.identity, 0
	end
	local echelle = (b.piece.CFrame.Position - a.piece.CFrame.Position).Magnitude / loin
	local meilleure, ecart = CFrame.identity, math.huge
	for k = 0, 3 do
		local r = CFrame.Angles(0, k * math.pi / 2, 0)
		local somme = 0
		for _, m in morceaux do
			local vu = m.piece.CFrame.Position - a.piece.CFrame.Position
			somme += (vu - r:VectorToWorldSpace(m.attendu - a.attendu) * echelle).Magnitude
		end
		somme /= #morceaux
		if somme < ecart then
			meilleure, ecart = r, somme
		end
	end
	return echelle, meilleure, ecart / math.max(echelle, 1e-6)
end

local function habiller(p: MeshPart, nom: string, modele: string, couleur: Color3?)
	local contour, lueur = nom:find("_Contour") ~= nil, nom:find("_Lueur") ~= nil
	p.Name = nom
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = not (contour or lueur or modele == "SolTerre" or modele:find("^Petales") ~= nil or modele:find("^Nuage") ~= nil or modele:find("^Fx_") ~= nil)
	if contour or lueur then -- couleur unie : l'import ne la reprend pas (gris), et une texture vide la cacherait
		p.TextureID = ""
		for _, s in p:GetChildren() do
			if s:IsA("SurfaceAppearance") then
				s:Destroy()
			end
		end
	end
	p.Material = if lueur then Enum.Material.Neon else Enum.Material.SmoothPlastic
	if contour then
		p.Color = ENCRE
		CollectionService:AddTag(p, "Contour")
	elseif couleur then
		p.Color = couleur
	end
	if nom == "Bassin_Eau" then
		p.Reflectance = 0.12
	end
	local l = lueur and LUMIERES[modele]
	if l and not p:FindFirstChildOfClass("PointLight") and nom == modele .. "_Lueur" then
		local lampe = Instance.new("PointLight")
		lampe.Color = Color3.fromRGB(255, 158, 84)
		lampe.Range = l[1]
		lampe.Brightness = l[2]
		lampe.Shadows = false
		lampe.Parent = p
	end
end

-- Sort les maillages des kits et renvoie { [nom du modèle] = Model posé à l'origine }.
local function fabriquerModeles(): ({ [string]: Model }, number)
	-- Un groupe par fichier importé, même si tout a été copié ou regroupé ailleurs.
	local kits, vus, doubles, enveloppes = {}, {}, {}, {}
	for _, lieu in { workspace, ReplicatedStorage, ServerStorage } do
		for _, p in lieu:GetDescendants() do
			local nom = p:IsA("MeshPart") and nomCatalogue(p)
			if nom then
				p.Anchored = true -- l'import laisse les morceaux libres : ils tomberaient
				local kit = p
				while kit.Parent ~= lieu do
					kit = kit.Parent
				end
				enveloppes[kit] = true
				if vus[nom] then
					table.insert(doubles, p)
				else
					vus[nom] = true
					local c = Catalogue[nom]
					kits[kit] = kits[kit] or {}
					kits[kit][c.kit] = kits[kit][c.kit] or {}
					table.insert(kits[kit][c.kit], { piece = p, nom = nom, attendu = Vector3.new(c[8], c[9], c[10]) })
				end
			end
		end
	end
	for _, p in doubles do -- fichier importé deux fois
		p:Destroy()
	end
	local groupes = {}
	for _, parFichier in kits do
		for fichier, morceaux in parFichier do
			table.insert(groupes, { fichier = fichier, morceaux = morceaux })
		end
	end
	local modeles, n = {}, 0
	for _, g in groupes do
		local morceaux = g.morceaux
		local echelle, sens, ecart = Carte.caler(morceaux)
		if ecart > 1 then
			warn(`[Carte] kit {g.fichier} : les morceaux ne sont pas à la place prévue (écart moyen {math.floor(ecart)} studs). Réimporte ce fichier avec les réglages par défaut.`)
		end
		for _, m in morceaux do
			local c = Catalogue[m.nom]
			local p = m.piece
			local taille = p.Size / echelle
			local rotation = sens:Inverse() * p.CFrame.Rotation
			habiller(p, m.nom, c[1], c[11] and Color3.fromRGB(c[11], c[12], c[13]))
			p.Size = taille
			p.CFrame = CFrame.new(c[2], c[3], c[4]) * rotation
			local modele = modeles[c[1]]
			if not modele then
				modele = Instance.new("Model")
				modele.Name = c[1]
				modeles[c[1]] = modele
			end
			p.Parent = modele
			n += 1
		end
	end
	for kit in enveloppes do
		if kit:IsA("Model") and not kit:FindFirstChildWhichIsA("BasePart", true) then
			kit:Destroy() -- enveloppe vide laissée par l'import
		end
	end
	for _, m in modeles do
		m.WorldPivot = CFrame.identity
	end
	return modeles, n
end

local function repere(o): CFrame
	return CFrame.new(o[2], o[3], o[4]) * CFrame.Angles(0, math.rad(o[5]), 0)
end

local function boites(parent: Instance, nom: string, base: CFrame, echelle: number, liste)
	for _, b in liste do
		invisible(parent, nom, base * CFrame.new(Vector3.new(b[1], b[2], b[3]) * echelle), Vector3.new(b[4], b[5], b[6]) * echelle)
	end
end

local function collisions(parent: Instance)
	for _, o in Plan.objets do
		local liste = Plan.collisions[o[1]] or VISITABLES[o[1]]
		if liste then
			boites(parent, o[1], repere(o), o[6], liste)
		end
		if o[1] == "PavillonVIP" then
			local base = repere(o)
			-- rampe sur l'escalier ; la partie basse du coin regarde vers l'extérieur
			invisible(parent, "Escalier", base * CFrame.new(0, 1, 23) * CFrame.Angles(0, math.pi, 0), Vector3.new(15.2, 2, 3.4), "WedgePart")
			local porte = invisible(parent, "PorteVIP", base * CFrame.new(0, 8, 18), Vector3.new(12, 12, 1))
			porte.CollisionGroup = "PorteVIP"
			porte.CanTouch = true
		end
	end
	-- les trois marches rondes de la place
	for _, m in { { 44.6, 0.61 }, { 38, 1.28 }, { 31, 1.95 } } do
		local p = invisible(parent, "Place", CFrame.new(0, SOL + m[2] / 2, 0) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(m[2], m[1] * 2, m[1] * 2)) :: Part
		p.Shape = Enum.PartType.Cylinder
	end
end

local function limites(parent: Instance)
	local terre = invisible(parent, "Terre", CFrame.new(0, SOL - 2.2, 0), Vector3.new(2000, 4, 2000))
	terre.Transparency = 0
	terre.Color = TERRE
	terre.Material = Enum.Material.Ground
	invisible(parent, "Sol", CFrame.new(0, SOL - 2, 25), Vector3.new(420, 4, 540))
	for _, m in { { 178, 25, 2, 470 }, { -178, 25, 2, 470 }, { 0, -208, 360, 2 }, { 0, 256, 360, 2 } } do
		invisible(parent, "Limite", CFrame.new(m[1], 40, m[2]), Vector3.new(m[3], 80, m[4])).CanQuery = false
	end
end

-- Le soleil doit être bas et venir de l'ouest (là où le dessine le décor), quel que soit le sens du ciel de Roblox.
local function soleil()
	if Lighting:GetSunDirection().X > 0 then
		Lighting.ClockTime = 24 - Lighting.ClockTime
	end
end

function Carte.construire()
	local carte = workspace:WaitForChild("Carte")
	local decor = Instance.new("Folder")
	decor.Name = "Decor"
	local murets = Instance.new("Folder")
	murets.Name = "Collisions"
	soleil()
	limites(murets)

	local modeles, n = fabriquerModeles()
	local attendus = 0
	for _ in Catalogue do
		attendus += 1
	end
	if n < attendus then
		warn(`[Carte] {n} morceaux trouvés sur {attendus}. Importe les 5 fichiers du dossier kits (File > Import).`)
	end
	carte:SetAttribute("Manquants", attendus - n)
	if not modeles.Ciel then -- le ciel peint est dans le kit 2_Nature ; sans lui, couchant de Roblox
		Lighting.ClockTime = if Lighting.ClockTime > 12 then 17.8 else 6.2
	end
	local reserve = Instance.new("Folder") -- murs, débris et effets : copiés par les clients
	reserve.Name = "Modeles"
	if next(modeles) then
		collisions(murets)
	end
	for _, o in Plan.objets do
		local source = modeles[o[1]]
		if source then
			local copie = source:Clone()
			if o[6] ~= 1 then
				copie:ScaleTo(o[6])
			end
			copie:PivotTo(repere(o))
			copie.Parent = decor
		end
	end
	for nom, m in modeles do
		if nom:find("^Mur_") or nom:find("^Fx_") then
			m.Parent = reserve
		else
			m:Destroy()
		end
	end
	reserve.Parent = ReplicatedStorage
	murets.Parent = carte
	decor.Parent = carte
	carte:SetAttribute("Prete", true)
	return modeles
end

-- Où se trouve un objet du plan (le premier de ce nom).
function Carte.position(nom: string): CFrame?
	for _, o in Plan.objets do
		if o[1] == nom then
			return repere(o)
		end
	end
	return nil
end

return Carte
