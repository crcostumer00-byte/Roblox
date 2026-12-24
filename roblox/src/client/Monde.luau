-- Le couloir des biomes derrière le torii du joueur, construit chez lui seulement (les autres ont le leur).
-- Repère : base du torii, le couloir part vers -z. Dix biomes à la suite, entre deux falaises.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Biomes = require(Partage.Biomes)
local Config = require(Partage.Config)
local Bestiaire = require(script.Parent.Bestiaire)
local piece = Bestiaire.piece

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local NOIR, BLANC = rgb(18, 12, 24), Color3.new(1, 1, 1)
local L, LARG = Config.LONGUEUR_BIOME, Config.LARGEUR_COULOIR
local BORD = LARG / 2
local SOL = 0.2 -- dessus du sol des biomes, au-dessus du sol du village

local Monde = {}

---------------------------------------------------------------- végétation. Chaque dessin est posé sur cf, taille e.
local PLANTES = {}
type Pinceau = { parent: Instance, origine: CFrame, pieces: { BasePart } }

local feuillage = Enum.Material.SmoothPlastic -- celui du biome en cours de dessin
local function boules(p: Pinceau, cf: CFrame, e: number, liste, a: Color3, b: Color3, neon: boolean?)
	for i, q in liste do
		local o = piece(p, V(q[4], q[5] or q[4] * 0.8, q[4]) * e, cf * CF(V(q[1], q[2], q[3]) * e), if i % 2 == 0 then b else a, nil, neon)
		if not neon and o.Size.X > 2 then
			o.Material = feuillage
		end
	end
end
local FEUILLAGE = { { 0, 9.6, 0, 8.4, 5.4 }, { 3, 8.2, 0.8, 5.6, 4 }, { -3.2, 8.4, 0.6, 5.8, 4.2 }, { 0.6, 8, 3, 5.2, 3.8 }, { 0.2, 8.2, -3, 5.4, 3.8 }, { 1.2, 11.6, 0.4, 5, 3.4 } }

function PLANTES.cerisiers(p, cf, e, b, a)
	piece(p, V(1.5, 8, 1.5) * e, cf * CF(0, 3.6 * e, 0) * A(0, 0, 0.12), b.tronc)
	piece(p, V(0.8, 4.4, 0.8) * e, cf * CF(1.3 * e, 6 * e, 0) * A(0, 0, -0.75), b.tronc)
	piece(p, V(2.6, 1.2, 2.6) * e, cf * CF(0, 0.3 * e, 0), b.tronc)
	boules(p, cf, e, FEUILLAGE, b.plante, b.plante2)
end
function PLANTES.savane(p, cf, e, b, a)
	if a() < 0.6 then -- acacia plat
		piece(p, V(1, 7.6, 1) * e, cf * CF(0, 3.4 * e, 0) * A(0, 0, 0.18), b.tronc)
		piece(p, V(0.6, 4, 0.6) * e, cf * CF(1 * e, 5.8 * e, 0) * A(0, 0, -0.8), b.tronc)
		boules(p, cf, e, { { -0.6, 7.7, 0, 10, 2.2 }, { 1.6, 9, 0.4, 7.4, 2 }, { -2.6, 9.2, -0.4, 5, 1.6 } }, b.plante, b.plante2)
	else -- hautes herbes
		for i = 0, 8 do
			local t = i * 2.4
			piece(p, V(0.36, 3 + a() * 1.6, 0.36) * e, cf * CF(math.cos(t) * i * 0.17 * e, 1.4 * e, math.sin(t) * i * 0.17 * e) * A(math.sin(t) * 0.3, 0, -math.cos(t) * 0.3), if i % 2 == 0 then b.plante2 else b.sol2)
		end
	end
end
function PLANTES.jungle(p, cf, e, b, a)
	if a() < 0.55 then -- palmier
		for i = 0, 4 do
			piece(p, V(1.15 - i * 0.1, 2.4, 1.15 - i * 0.1) * e, cf * CF((i * i * 0.09) * e, (1 + i * 1.9) * e, 0) * A(0, 0, -0.07 * i), b.tronc)
		end
		for i = 0, 6 do
			local f = cf * CF(1.5 * e, 9.6 * e, 0) * A(0, i / 7 * math.pi * 2, 0)
			piece(p, V(1.7, 0.4, 5) * e, f * CF(0, 0.3 * e, 2 * e) * A(0.2, 0, 0), if i % 2 == 0 then b.plante else b.plante2)
			piece(p, V(1.2, 0.36, 2.8) * e, f * CF(0, -0.8 * e, 4.4 * e) * A(0.75, 0, 0), if i % 2 == 0 then b.plante else b.plante2)
		end
		boules(p, cf, e, { { 1.1, 9, 0.7, 1.1, 1.1 }, { 1.9, 8.9, 0.4, 1.1, 1.1 }, { 1.5, 8.9, -0.6, 1.1, 1.1 } }, rgb(255, 150, 60), rgb(255, 190, 70))
	else -- grosses feuilles et fleur
		for i = 0, 6 do
			piece(p, V(1.9, 0.4, 4) * e, cf * A(0, i / 7 * math.pi * 2, 0) * CF(0, 1.4 * e, 1.5 * e) * A(-0.7, 0, 0), if i % 2 == 0 then b.plante2 else b.plante)
		end
		piece(p, V(1.6, 1.6, 1.6) * e, cf * CF(0, 2.6 * e, 0), rgb(255, 84, 140))
		piece(p, V(0.9, 0.9, 0.9) * e, cf * CF(0, 3.3 * e, 0), rgb(255, 220, 90))
	end
end
function PLANTES.desert(p, cf, e, b, a)
	if a() < 0.6 then -- cactus fleuri
		piece(p, V(2, 7.6, 2) * e, cf * CF(0, 3.6 * e, 0), b.plante)
		for _, s in { -1, 1 } do
			local y = 3.2 + s * 0.6
			piece(p, V(2.2, 1.1, 1.1) * e, cf * CF(s * 1.4 * e, y * e, 0), b.plante)
			piece(p, V(1.1, 2.8, 1.1) * e, cf * CF(s * 2.2 * e, (y + 1.1) * e, 0), b.plante2)
			piece(p, V(0.8, 0.7, 0.8) * e, cf * CF(s * 2.2 * e, (y + 2.6) * e, 0), rgb(255, 120, 170))
		end
		piece(p, V(1.3, 1, 1.3) * e, cf * CF(0, 7.4 * e, 0), rgb(255, 210, 80))
	else -- cheminée de fée
		for i, q in { { 4.4, 2.6 }, { 3.4, 2.6 }, { 2.7, 2.6 }, { 4.2, 1.8 } } do
			piece(p, V(q[1], q[2], q[1]) * e, cf * CF(0, (1 + (i - 1) * 2) * e, 0) * A(0, i * 0.7, 0), if i % 2 == 0 then b.mousse else b.roche, "tube")
		end
	end
end
function PLANTES.neige(p, cf, e, b, a)
	piece(p, V(1.2, 3, 1.2) * e, cf * CF(0, 1.2 * e, 0), b.tronc, "tube")
	for i = 0, 3 do
		local t = 7 - i * 1.55
		piece(p, V(t, 2.6, t) * e, cf * CF(0, (3 + i * 1.75) * e, 0), b.plante)
		piece(p, V(t * 0.86, 1.5, t * 0.86) * e, cf * CF(0, (3.75 + i * 1.75) * e, 0), b.plante2)
	end
end
function PLANTES.marais(p, cf, e, b, a)
	if a() < 0.65 then -- champignon géant
		piece(p, V(1.7, 7, 1.7) * e, cf * CF(0, 3.2 * e, 0) * A(0, 0, 0.08), b.tronc)
		piece(p, V(8.4, 4, 8.4) * e, cf * CF(-0.4 * e, 7 * e, 0), b.plante)
		piece(p, V(7.6, 1.1, 7.6) * e, cf * CF(-0.4 * e, 6.1 * e, 0), b.tronc)
		for i = 0, 5 do
			piece(p, V(1.5, 0.7, 1.5) * e, cf * CF(-0.4 * e, 7 * e, 0) * A(0, i * 1.05, 0) * A(0.8, 0, 0) * CF(0, 2.7 * e, 0), b.plante2, nil, true)
		end
	else -- roseaux lumineux
		for i = 0, 5 do
			local t = i * 2.4
			local h = 3 + a() * 2.5
			piece(p, V(0.3, h, 0.3) * e, cf * CF(math.cos(t) * i * 0.24 * e, h / 2 * e, math.sin(t) * i * 0.24 * e), b.roche)
			piece(p, V(0.7, 1.3, 0.7) * e, cf * CF(math.cos(t) * i * 0.24 * e, h * e, math.sin(t) * i * 0.24 * e), b.plante2, nil, true)
		end
	end
end
function PLANTES.mer(p, cf, e, b, a)
	local g = a()
	if g < 0.5 then -- corail en branches
		local c = if g < 0.25 then b.plante else b.plante2
		piece(p, V(1.3, 4.4, 1.3) * e, cf * CF(0, 2 * e, 0), c)
		for i = 0, 4 do
			local f = cf * CF(0, (2 + i * 0.5) * e, 0) * A(0, i * 2.2, 0)
			piece(p, V(0.9, 0.9, 2.6) * e, f * CF(0, 0.5 * e, 1.1 * e) * A(-0.6, 0, 0), c)
			piece(p, V(0.8, 2.4, 0.8) * e, f * CF(0, 2 * e, 2.1 * e), c)
			piece(p, V(1.1, 0.8, 1.1) * e, f * CF(0, 3.2 * e, 2.1 * e), c:Lerp(BLANC, 0.45))
		end
	elseif g < 0.75 then -- algues
		for i = 0, 4 do
			for k = 0, 4 do
				piece(p, V(0.8, 2.2, 0.3) * e, cf * CF((i - 2) * 0.8 * e + math.sin(k * 1.3 + i) * 0.4 * e, (0.8 + k * 1.6) * e, math.cos(i * 2) * 0.8 * e) * A(0, i, math.sin(k * 1.3 + i) * 0.35), if k % 2 == 0 then rgb(48, 170, 110) else rgb(80, 206, 126))
			end
		end
	else -- coquillage perlé
		piece(p, V(5, 1.4, 4) * e, cf * CF(0, 0.5 * e, 0), rgb(255, 196, 210))
		piece(p, V(5, 1.2, 4) * e, cf * CF(0, 2.4 * e, 1.2 * e) * A(-0.9, 0, 0), rgb(255, 170, 196))
		piece(p, V(1.6, 1.6, 1.6) * e, cf * CF(0, 1.6 * e, -0.2 * e), rgb(255, 250, 240), nil, true)
	end
end
function PLANTES.volcan(p, cf, e, b, a)
	if a() < 0.55 then -- piton fumant
		for i, q in { { 7, 3 }, { 5.2, 3 }, { 3.6, 3 } } do
			piece(p, V(q[1], q[2], q[1]) * e, cf * CF(0, (0.8 + (i - 1) * 1.9) * e, 0), if i % 2 == 0 then b.sol else b.roche)
		end
		piece(p, V(2.6, 1, 2.6) * e, cf * CF(0, 6 * e, 0), b.mousse, nil, true)
		for i = 0, 2 do
			local t = i * 2.1
			piece(p, V(0.7, 4.4, 0.7) * e, cf * A(0, t, 0) * CF(0, 3.6 * e, 1.9 * e) * A(0.42, 0, 0), if i == 1 then b.plante2 else b.mousse, nil, true)
		end
	else -- arbre brûlé
		piece(p, V(1.2, 6.4, 1.2) * e, cf * CF(0, 3 * e, 0) * A(0, 0, 0.1), b.tronc)
		for i, q in { { 1.3, 5, -0.8 }, { -1.4, 5.8, 0.9 }, { 0.2, 7, 0.1 } } do
			piece(p, V(0.6, 3.4, 0.6) * e, cf * CF(q[1] * e, q[2] * e, 0) * A(0, 0, q[3]), b.tronc)
			piece(p, V(0.9, 0.9, 0.9) * e, cf * CF(q[1] * 2 * e, (q[2] + 1.2) * e, 0), if i == 2 then b.plante2 else b.plante, nil, true)
		end
	end
end
function PLANTES.neon(p, cf, e, b, a)
	local h = 8 + a() * 9
	local c = if a() < 0.5 then b.plante else b.plante2
	piece(p, V(5.4, h, 5.4) * e, cf * CF(0, h / 2 * e, 0), b.roche, "bloc")
	piece(p, V(5.7, 0.35, 5.7) * e, cf * CF(0, h * e, 0), c, "bloc", true)
	piece(p, V(5.7, 0.35, 5.7) * e, cf * CF(0, h * 0.3 * e, 0), c, "bloc", true)
	for i = 0, math.floor(h / 2) - 2 do
		for x = -1, 1 do
			if a() < 0.75 then
				piece(p, V(0.9, 0.9, 5.6) * e, cf * CF(x * 1.5 * e, (i * 2 + 2) * e, 0), if a() < 0.7 then rgb(255, 226, 130) else c, "bloc", true)
			end
		end
	end
	piece(p, V(0.3, 3, 0.3) * e, cf * CF(1.4 * e, (h + 1.5) * e, 1 * e), b.tronc, "bloc")
	piece(p, V(0.8, 0.8, 0.8) * e, cf * CF(1.4 * e, (h + 3) * e, 1 * e), rgb(255, 70, 90), nil, true)
end
function PLANTES.planete(p, cf, e, b, a)
	if a() < 0.6 then -- arbre à bulles
		piece(p, V(1.2, 7, 1.2) * e, cf * CF(0, 3.2 * e, 0) * A(0, 0, -0.16), b.tronc)
		boules(p, cf, e, { { 0.6, 7.6, 0, 6.6, 3 }, { -1.4, 9, 0.6, 4.4, 2.4 }, { 2.2, 9.4, -0.4, 3.6, 2.2 } }, b.plante, b.plante2)
		for i = 0, 3 do
			piece(p, V(0.8, 0.8, 0.8) * e, cf * CF(0.6 * e, 5.6 * e, 0) * A(0, i * 1.57, 0) * CF(0, 0, 2 * e), rgb(255, 120, 220), nil, true)
		end
	else -- cristaux
		for i, q in { { 0, 5.4, 0 }, { 1.4, 3.6, 0.35 }, { -1.3, 3.2, -0.35 }, { 0.3, 2.6, 0 } } do
			piece(p, V(1.5, q[2], 1.5) * e, cf * CF(q[1] * e, q[2] * 0.42 * e, (i - 2) * 0.5 * e) * A(0, 0.7 * i, -q[3]), if i % 2 == 0 then b.mousse else rgb(200, 130, 255), "bloc", i % 2 == 0)
		end
	end
end

-- Petits détails au sol, par biome : { couleur, taille, néon }
local SEMIS = {
	cerisiers = { rgb(255, 190, 214), V(1.1, 0.3, 1.1) }, savane = { rgb(250, 214, 120), V(0.5, 2, 0.5) }, jungle = { rgb(120, 220, 90), V(1.4, 1.1, 1.4) },
	desert = { rgb(196, 90, 60), V(2, 1.2, 1.7) }, neige = { rgb(255, 255, 255), V(3.4, 1.3, 3) }, marais = { rgb(150, 240, 110), V(0.7, 0.7, 0.7), true },
	mer = { rgb(255, 214, 130), V(1.3, 0.5, 1.3) }, volcan = { rgb(255, 110, 36), V(2.6, 0.24, 1), true }, neon = { rgb(255, 64, 180), V(0.4, 0.3, 6), true }, planete = { rgb(130, 255, 190), V(1, 0.9, 1), true },
}

---------------------------------------------------------------- un biome
local function hasard(graine: number): () -> number
	local r = Random.new(graine)
	return function()
		return r:NextNumber()
	end
end

-- entree : milieu du bord sud du biome. Renvoie le dossier.
function Monde.biome(n: number, entree: CFrame): Folder
	local b = Biomes.liste[n]
	local a = hasard(n * 97)
	feuillage = b.matieres[4]
	local dossier = Instance.new("Folder")
	dossier.Name = "Biome" .. n
	local relief = Instance.new("Model") -- tout ce qui porte un contour noir
	relief.Name = "Relief"
	relief.Parent = dossier
	local sol = { parent = dossier, origine = entree, pieces = {} }
	local p = { parent = relief, origine = entree, pieces = {} }

	-- sol en damier
	local pas = LARG / 4
	local rangees = 8
	local long = L / rangees
	for i = 0, 3 do
		for k = 0, rangees - 1 do
			piece(sol, V(pas, 2, long), CF(-BORD + (i + 0.5) * pas, SOL - 1, -(k + 0.5) * long), if (i + k) % 2 == 0 then b.sol else b.sol2, "bloc").Material = b.matieres[1]
		end
	end
	-- falaises : blocs de hauteurs différentes, coiffés, avec deux grottes
	for _, s in { -1, 1 } do
		local z = 0
		local i = 0
		while z < L - 1 do
			local l = math.min(L - z, 20 + a() * 12)
			if L - z - l < 10 then
				l = L - z
			end
			local h = 20 + a() * 12
			local x = s * (BORD + 7 + a() * 2.5)
			piece(p, V(17, h, l), CF(x, h / 2 - 1, -(z + l / 2)), b.roche:Lerp(NOIR, a() * 0.14), "bloc").Material = b.matieres[2]
			piece(p, V(17.8, h * 0.34, l * 0.7), CF(x - s * 1.6, h * 0.17 - 1, -(z + l * 0.42)), b.roche:Lerp(BLANC, 0.1), "bloc").Material = b.matieres[2] -- pied de falaise
			piece(p, V(18.4, 2.6, l + 0.8), CF(x, h - 0.4, -(z + l / 2)), b.mousse, "bloc").Material = b.matieres[3]
			for k = 0, 2 do -- mousse qui coule sur la paroi
				piece(p, V(2.2, 3 + a() * 5, l * 0.24), CF(x - s * 8.5, h - 2.4, -(z + l * (0.2 + k * 0.3))), b.mousse).Material = b.matieres[3]
			end
			piece(p, V(6, 5 + a() * 5, 9), CF(x - s * 8, 1, -(z + l * a())), b.roche:Lerp(BLANC, 0.08)).Material = b.matieres[2]
			if i % 3 == 1 and l > 16 then -- grotte d'où sortent les créatures
				local g = CF(x - s * 8.6, 0, -(z + l / 2))
				piece(p, V(1.4, 15, 11), g * CF(0, 1.6, 0), NOIR)
				for k = 0, 6 do
					local t = k / 6 * math.pi
					piece(p, V(2.6, 3.4, 3.4), g * CF(-s * 0.4, 1.4 + math.sin(t) * 7.6, math.cos(t) * 5.9), b.roche:Lerp(BLANC, 0.22))
				end
			end
			PLANTES[b.decor](p, CF(x + s * 2, h + 0.6, -(z + l / 2)) * A(0, a() * 6, 0), 0.75 + a() * 0.35, b, a)
			z += l
			i += 1
		end
	end
	-- végétation le long des bords : le milieu reste libre pour l'onde et les créatures
	for i = 1, 8 do
		local s = if i % 2 == 0 then 1 else -1
		PLANTES[b.decor](p, CF(s * (BORD - 4.5 - a() * 8), SOL, -(i - 0.3 - a() * 0.4) * L / 8) * A(0, a() * 6, 0), 0.8 + a() * 0.4, b, a)
	end
	local g = SEMIS[b.decor]
	for _ = 1, 16 do
		piece(sol, g[2] * (0.7 + a() * 0.7), CF((a() * 2 - 1) * (BORD - 4), SOL + 0.05, -a() * L) * A(0, a() * 6, 0), g[1], nil, g[3])
	end
	local h = Instance.new("Highlight")
	h.Name = "Encre"
	h.FillTransparency = 1
	h.OutlineColor = NOIR
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = relief
	return dossier
end

---------------------------------------------------------------- le couloir du joueur
local couloir: { base: CFrame, biomes: { any }, dossier: Folder }? = nil

-- Milieu de l'endroit où s'arrête une onde (biome n, avancée 0 à 1), dans le repère du torii.
function Monde.profondeur(n: number, avancee: number): number
	return Config.DEPART_COULOIR + (n - 1) * L + (0.18 + 0.64 * avancee) * L
end

function Monde.numero(z: number): number -- biome à cette profondeur
	return math.clamp(math.floor((z - Config.DEPART_COULOIR) / L) + 1, 1, #Biomes.liste)
end

-- Fuji, montagnes, arbres et rochers du village qui se trouvent sur le passage. (Chez ce joueur seulement.)
local ciel: Model? = nil
function Monde.surCiel(m: Model)
	ciel = m
end
local function degager(base: CFrame)
	local decor = workspace.Carte:FindFirstChild("Decor")
	for _, m in if decor then decor:GetChildren() else {} do
		if m.Name == "Ciel" then
			ciel = m
		elseif m:IsA("Model") and m.Name ~= "SolTerre" and m.Name ~= "Torii" and m.Name ~= "Socle" and not m.Name:find("^Nuage") then
			local cf, taille = m:GetBoundingBox()
			local l = base:PointToObjectSpace(cf.Position)
			local rayon = math.max(taille.X, taille.Z) * 0.45
			if m.Name == "Soleil" then
				m:PivotTo(base * CF(0, 40, -Config.DEPART_COULOIR - #Biomes.liste * L - 60)) -- au bout du chemin
			elseif l.Z < -6 and math.abs(l.X) - rayon < BORD + 18 then
				m:Destroy()
			end
		end
	end
end

function Monde.construire(base: CFrame)
	if couloir then
		couloir.dossier:Destroy()
	end
	degager(base)
	local dossier = Instance.new("Folder")
	dossier.Name = "Couloir"
	dossier.Parent = workspace
	couloir = { base = base, biomes = {}, dossier = dossier }
	-- seuil de bois sous le torii
	local p = { parent = dossier, origine = base, pieces = {} }
	for i = 0, 5 do
		piece(p, V(LARG, 0.7, 1.9), CF(0, SOL - 0.3, 1.6 - i * 2), if i % 2 == 0 then rgb(150, 92, 60) else rgb(132, 78, 52), "bloc")
	end
	-- entrée : les deux falaises vues du village finissent en rochers et en mousse, pas en mur plat
	local b, a = Biomes.liste[1], hasard(11)
	for _, s in { -1, 1 } do
		for i = 0, 9 do
			local h = 3 + (i % 5) * 5 + a() * 3
			piece(p, V(9 + a() * 5, 8 + a() * 4, 5), CF(s * (BORD + 1 + (i // 5) * 9 + a() * 3), h - 2, -Config.DEPART_COULOIR - 0.6), b.roche:Lerp(BLANC, a() * 0.12)).Material = b.matieres[2]
		end
		for i = 0, 5 do
			piece(p, V(4, 5 + a() * 7, 2.4), CF(s * (BORD + i * 3.2), 19 - a() * 2, -Config.DEPART_COULOIR + 1), b.mousse:Lerp(BLANC, i % 2 * 0.15)).Material = b.matieres[3]
		end
		PLANTES.cerisiers(p, CF(s * (BORD + 7), SOL, -Config.DEPART_COULOIR + 7), 1.1, b, a)
	end
	for n in Biomes.liste do
		local entree = base * CF(0, 0, -Config.DEPART_COULOIR - (n - 1) * L)
		table.insert(couloir.biomes, { dossier = Monde.biome(n, entree), centre = (entree * CF(0, 0, -L / 2)).Position, entree = entree, betes = {} })
		task.wait() -- un biome par image : pas de gel au chargement
	end
	-- fond du monde
	local fin = base * CF(0, 0, -Config.DEPART_COULOIR - #Biomes.liste * L)
	piece({ parent = couloir.biomes[#couloir.biomes].dossier, origine = fin, pieces = {} }, V(LARG + 40, 26, 8), CF(0, 12, -3), Biomes.liste[#Biomes.liste].roche, "bloc")
	for n, v in couloir.biomes do
		local a = hasard(n * 31 + 5)
		for i = 1, 4 do
			local m = Instance.new("Model")
			local pieces, places = Bestiaire.construire({ id = Biomes.liste[n].creatures[if i == 4 then 4 else i].id, taille = 1, teinte = 1 }, CF(0, -500, 0), m)
			table.insert(v.betes, { modele = m, pieces = pieces, places = places, x = (a() * 2 - 1) * 17, z = -(i - 0.5) * L / 4, cap = a() * 6, phase = a() * 10, vitesse = 2.5 + a() * 3 })
			m.Parent = v.dossier
		end
		task.wait()
	end
end

-- Montre les biomes proches ; tout le couloir pendant la visée et le voyage de l'onde.
local entier = false
function Monde.toutMontrer(oui: boolean)
	entier = oui
end

local visibles, dernierTri = {}, 0
local cielPose: CFrame? = nil
local function trier(camera: Vector3)
	local change = false
	for n, v in (couloir :: any).biomes do
		local d = (v.centre - camera).Magnitude
		local voulu = d < (if entier then 900 else 330)
		if voulu ~= (visibles[n] == true) and not change then -- un biome à la fois : pas de saccade
			change = true
			visibles[n] = voulu
			v.dossier.Parent = if voulu then (couloir :: any).dossier else nil
		end
		v.proche = d < 260
	end
end

-- Position au sol dans le couloir (repère du torii) -> monde.
function Monde.point(x: number, y: number, z: number): CFrame
	return (couloir :: any).base * CF(x, SOL + y, -z)
end

function Monde.pret(): boolean
	return couloir ~= nil and #couloir.biomes == #Biomes.liste
end

-- Fait fuir les créatures devant l'onde.
local onde: Vector3? = nil
function Monde.passage(position: Vector3?)
	onde = position
end

RunService.Heartbeat:Connect(function(dt)
	if not couloir then
		return
	end
	local camera = workspace.CurrentCamera.CFrame.Position
	local t = os.clock()
	if t - dernierTri > 0.05 then
		dernierTri = t
		trier(camera)
	end
	-- le ciel peint suit la caméra : on ne sort jamais du décor
	if ciel then
		local loin = couloir.base:PointToObjectSpace(camera).Z < -20
		local voulu = if entier or loin then CF(couloir.base.X, 0, math.floor((camera.Z - 520) / 12) * 12) else CFrame.identity
		if voulu ~= cielPose then
			cielPose = voulu
			ciel:PivotTo(voulu)
		end
	end
	for _, v in couloir.biomes do
		if not v.proche then
			continue
		end
		for _, b in v.betes do
			local cap = b.cap + math.sin(t * 0.35 + b.phase) * 1.4
			local vite = b.vitesse
			local ici = v.entree * CF(b.x, SOL, b.z)
			if onde and (ici.Position - onde).Magnitude < 38 then
				vite = 26
				cap = if b.x > 0 then -math.pi / 2 else math.pi / 2
			end
			b.x = math.clamp(b.x - math.sin(cap) * vite * dt, -21, 21)
			b.z = math.clamp(b.z - math.cos(cap) * vite * dt, -L + 6, -6)
			local saut = math.abs(math.sin(t * vite * 1.3 + b.phase)) * 0.35
			local cf = v.entree * CF(b.x, SOL + saut, b.z) * A(0, cap, 0)
			local cadres = {}
			for i, l in b.places do
				cadres[i] = cf * l
			end
			workspace:BulkMoveTo(b.pieces, cadres, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
end)

return Monde
