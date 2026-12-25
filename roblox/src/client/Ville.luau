-- La ville japonaise et le paysage autour. Chaque objet est sculpté dans Blender (src/modeles/v-*, voir Maillages) ;
-- si Roblox refuse les sculptures, OBJETS le dessine en pièces simples. Rien à télécharger, donc toujours visible.
-- Repère d'un objet : posé au sol, la façade vers +z. Placement : Partage/Plan.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Config = require(Partage.Config)
local Plan = require(Partage.Plan)
local Bestiaire = require(script.Parent.Bestiaire)
local Fluidite = require(script.Parent.Fluidite)
local Lumiere = require(script.Parent.Lumiere)
local Maillages = require(script.Parent.Maillages)
local Plaques = require(script.Parent.Plaques)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local M = Enum.Material
local PI = math.pi
local NOIR, BLANC = rgb(26, 16, 30), Color3.new(1, 1, 1)
local LAQUE, LAQUE2, OR = rgb(206, 50, 40), rgb(140, 34, 40), rgb(240, 176, 62)
local BOIS, BOIS2, BOIS3 = rgb(150, 92, 58), rgb(104, 62, 46), rgb(66, 40, 44)
local PLATRE, TUILE, TUILE2 = rgb(238, 200, 152), rgb(74, 62, 122), rgb(178, 62, 48)
local LUEUR, PIERRE, PIERRE2 = rgb(255, 200, 104), rgb(176, 140, 136), rgb(132, 104, 116)
local TERRE, HERBE, HERBE2 = rgb(214, 190, 152), rgb(122, 172, 98), rgb(96, 148, 86)
local ROSES = { rgb(248, 156, 196), rgb(255, 190, 214), rgb(226, 122, 178), rgb(206, 124, 204) }

local Ville = { cascades = {} :: { Vector3 } } -- cascades : où se trouve le bruit de l'eau

type Pinceau = { parent: Instance, origine: CFrame, pieces: { BasePart }, e: number }

local function hasard(graine: number): () -> number
	local r = Random.new(graine)
	return function()
		return r:NextNumber()
	end
end

-- forme : "bloc" (par défaut), "rond", "tube" (axe y), "coin" (pente qui descend vers -z)
local function poser(q: Pinceau, taille: Vector3, cf: CFrame, couleur: Color3, mat: Enum.Material?, forme: string?): Part
	local e = q.e
	local o = Bestiaire.piece(q, taille * e, CF(cf.Position * e) * cf.Rotation, if mat == M.Neon then Maillages.neon(couleur) else couleur, if forme == "rond" then nil elseif forme == "tube" then "tube" else "bloc", mat == M.Neon)
	if forme == "coin" then
		o.Shape = Enum.PartType.Wedge
	end
	o.Material = if mat == M.Neon then M.Neon else M.SmoothPlastic -- tout est en briques lisses ; mat ne sert plus qu'à dire ce qui brille
	if mat == M.Neon then
		o.CastShadow = false
	end
	return o
end

local function eclairer(o: BasePart, portee: number, force: number)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = rgb(255, 190, 126), portee * 0.8, force * 0.2, false
	l.Parent = o
	Maillages.lampe(l, o, 120)
end

-- Texte peint sur la face avant (+z) d'une pièce.
local function peindre(o: BasePart, contenu: string, couleur: Color3, face: Enum.NormalId?)
	local g = Instance.new("SurfaceGui")
	g.Face = face or Enum.NormalId.Back
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 1
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text, t.TextColor3, t.TextScaled = contenu, couleur, true
	t.Parent = g
	g.Parent = o
end

---------------------------------------------------------------- morceaux communs
-- Toit à deux pentes, faîtage sur l'axe x. Deux pentes superposées donnent la courbe des toits japonais.
local function toit(q, l: number, p: number, y: number, h: number, couleur: Color3, bord: Color3?)
	local d = p / 2
	for _, s in { 1, -1 } do
		local tour = if s > 0 then A(0, PI, 0) else A(0, 0, 0)
		poser(q, V(l, h, d * 0.66), CF(0, y + h / 2, s * d * 0.33) * tour, couleur, M.ClayRoofTiles, "coin")
		poser(q, V(l + 1, h * 0.42, d), CF(0, y + h * 0.21, s * d / 2) * tour, couleur, M.ClayRoofTiles, "coin")
		poser(q, V(l + 1.2, 0.5, 0.6), CF(0, y - 0.1, s * (d - 0.2)), couleur:Lerp(NOIR, 0.35))
		local a = d * 0.66
		for _, x in { -1, 1 } do -- planches de rive
			poser(q, V(0.5, 0.9, math.sqrt(a * a + h * h) + 0.6), CF(x * (l / 2 + 0.35), y + h / 2 + 0.2, s * a / 2) * A(s * math.atan2(h, a), 0, 0), bord or LAQUE, M.Wood)
		end
	end
	poser(q, V(l + 1.8, 0.9, 1.1), CF(0, y + h + 0.1, 0), couleur:Lerp(NOIR, 0.3), M.SmoothPlastic)
	for _, x in { -1, 1 } do
		poser(q, V(0.9, 1.9, 1.3), CF(x * (l / 2 + 0.9), y + h + 0.7, 0) * A(0, 0, -x * 0.35), OR, M.SmoothPlastic)
	end
end

-- Toit à quatre pentes : marches qui rétrécissent selon une courbe, cornes relevées aux coins.
local function toitCarre(q, l: number, p: number, y: number, h: number, haut: number, couleur: Color3, mat: Enum.Material?)
	local n = 5
	for i = 0, n - 1 do
		local u = i / n
		local f = haut + (1 - haut) * (1 - u) ^ 1.7
		poser(q, V(l * f, h / n + 0.12, p * f), CF(0, y + (i + 0.5) * h / n, 0), couleur:Lerp(NOIR, i % 2 * 0.12), mat or M.ClayRoofTiles)
	end
	for i = 0, 3 do
		local x, z = if i < 2 then 1 else -1, if i % 2 == 0 then 1 else -1
		poser(q, V(0.5, 0.5, l * 0.16), CF(x * l * 0.5, y + h * 0.16, z * p * 0.5) * A(0, math.atan2(x, z), 0) * A(-0.5, 0, 0), OR)
	end
end

-- Fenêtre éclairée avec ses croisillons. cf : centre, la vitre regarde +z.
local function fenetre(q, cf: CFrame, l: number, h: number, n: number)
	poser(q, V(l + 0.5, h + 0.5, 0.2), cf, BOIS3, M.Wood)
	poser(q, V(l, h, 0.3), cf * CF(0, 0, 0.02), LUEUR, M.Neon)
	for i = 1, n - 1 do
		poser(q, V(0.14, h, 0.4), cf * CF(-l / 2 + i * l / n, 0, 0.03), BOIS3)
	end
	poser(q, V(l, 0.14, 0.4), cf * CF(0, h * 0.12, 0.03), BOIS3)
end

local function rambarde(q, cf: CFrame, l: number, h: number, couleur: Color3)
	for _, y in { h, h * 0.55 } do
		poser(q, V(l, 0.24, 0.24), cf * CF(0, y, 0), couleur, M.Wood)
	end
	local n = math.max(2, math.floor(l / 3))
	for i = 0, n do
		poser(q, V(0.34, h + 0.4, 0.34), cf * CF(-l / 2 + i * l / n, (h + 0.4) / 2, 0), couleur, M.Wood)
	end
end

-- Lampion de papier ; cf : centre.
local function lampion(q, cf: CFrame, l: number, h: number, couleur: Color3, eclaire: boolean?)
	local c = poser(q, V(l, h, l), cf, couleur, M.Neon, "rond")
	for _, s in { -1, 1 } do
		poser(q, V(l * 0.5, h * 0.12, l * 0.5), cf * CF(0, s * h * 0.47, 0), BOIS3, nil, "tube")
	end
	poser(q, V(l * 0.12, h * 0.4, l * 0.12), cf * CF(0, -h * 0.7, 0), LAQUE)
	if eclaire then
		eclairer(c, 20, 1.3)
	end
	return c
end

local function pilier(q, cf: CFrame, d: number, h: number, couleur: Color3)
	poser(q, V(d, h, d), cf * CF(0, h / 2, 0), couleur, M.Wood, "tube")
	poser(q, V(d * 1.35, h * 0.09, d * 1.35), cf * CF(0, h * 0.045, 0), NOIR, nil, "tube")
end

---------------------------------------------------------------- bâtiments
local OBJETS: { [string]: (Pinceau, () -> number, number) -> () } = {}

local ENSEIGNES = { "酒", "茶", "麺", "拳", "祭", "武", "湯", "魚" }
local function maison(q, a, n: number, l: number, p: number, grande: boolean)
	local h1, h2 = 8.4, 6.6
	local mur = if n % 3 == 0 then rgb(226, 178, 130) elseif n % 3 == 1 then PLATRE else rgb(206, 150, 112)
	local tuile = if n % 4 == 3 then TUILE2 elseif n % 4 == 1 then rgb(60, 84, 116) else TUILE
	poser(q, V(l + 1.4, 1, p + 1.4), CF(0, 0.5, 0), PIERRE, M.Cobblestone)
	poser(q, V(l, h1, p), CF(0, 1 + h1 / 2, 0), mur, M.Plaster)
	poser(q, V(l + 0.3, 2.4, p + 0.3), CF(0, 2.2, 0), BOIS2, M.WoodPlanks)
	for _, y in { 1.2, 0.8 + h1 } do
		poser(q, V(l + 0.5, 0.7, p + 0.5), CF(0, y, 0), BOIS3, M.Wood)
	end
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			poser(q, V(0.9, h1, 0.9), CF(x * l / 2, 1 + h1 / 2, z * p / 2), BOIS3, M.Wood)
		end
		fenetre(q, CF(x * (l / 2 + 0.1), 5.8, 0) * A(0, x * PI / 2, 0), p * 0.5, 3, 4)
	end
	-- façade : porte coulissante, tissu, fenêtres
	local f = p / 2 + 0.12
	fenetre(q, CF(0, 4.4, f), 5.6, 6, 4)
	for i = -1, 1 do
		poser(q, V(1.8, 1.9, 0.14), CF(i * 1.95, 6.9, f + 0.4), if n % 2 == 0 then rgb(70, 62, 130) else LAQUE, M.Fabric)
	end
	for _, x in { -1, 1 } do
		fenetre(q, CF(x * l * 0.33, 5.6, f), l * 0.2, 3.4, 3)
		lampion(q, CF(x * 4.4, 7, f + 1.5), 1.5, 2, rgb(255, 120, 70))
	end
	-- auvent
	poser(q, V(l + 3, 1.7, 4.2), CF(0, h1 + 1.2, p / 2 + 1.7) * A(0, PI, 0), tuile, M.ClayRoofTiles, "coin")
	poser(q, V(l + 3.2, 0.4, 0.5), CF(0, h1 + 0.5, p / 2 + 3.7), tuile:Lerp(NOIR, 0.35))
	poser(q, V(l + 3, 1.7, 3), CF(0, h1 + 1.2, -p / 2 - 1.2), tuile, M.ClayRoofTiles, "coin")
	-- étage en retrait, balcon rouge
	local l2, p2, y2 = l - 2.4, p - 3, 1 + h1
	poser(q, V(l2, h2, p2), CF(0, y2 + h2 / 2, 0), mur, M.Plaster)
	for _, x in { -1, -0.34, 0.34, 1 } do
		poser(q, V(0.7, h2, p2 + 0.3), CF(x * l2 / 2, y2 + h2 / 2, 0), BOIS3, M.Wood)
	end
	poser(q, V(l2 + 0.4, 0.6, p2 + 0.4), CF(0, y2 + h2 - 0.3, 0), BOIS3, M.Wood)
	for i = -1, 1 do
		fenetre(q, CF(i * l2 * 0.33, y2 + 3.7, p2 / 2 + 0.12), l2 * 0.2, 3.4, 3)
	end
	rambarde(q, CF(0, y2 + 1, p / 2 + 0.7), l2, 2, LAQUE)
	local haut = y2 + h2
	if grande then -- lucarne sous le grand pignon
		poser(q, V(l2 * 0.5, 4, p2 * 0.5), CF(0, haut + 2, p2 * 0.16), mur, M.Plaster)
		fenetre(q, CF(0, haut + 1.8, p2 * 0.41 + 0.1), l2 * 0.3, 2.4, 4)
	end
	toit(q, l + 2.4, p + 3.4, haut, if grande then 10 else 8.4, tuile)
	-- enseigne verticale
	local s = poser(q, V(1.7, 5, 0.4), CF(l / 2 - 1.2, 9.6, p / 2 + 4.1), if n % 2 == 0 then LAQUE2 else rgb(48, 40, 84), M.Wood)
	peindre(s, ENSEIGNES[n % #ENSEIGNES + 1], rgb(255, 224, 160))
end
function OBJETS.MaisonA(q, a, n) maison(q, a, n, 25, 17, false) end
function OBJETS.MaisonB(q, a, n) maison(q, a, n + 1, 23.4, 21, true) end

function OBJETS.Pagode(q)
	poser(q, V(32, 2, 32), CF(0, 1, 0), PIERRE, M.Cobblestone)
	local y = 2
	for i = 0, 4 do
		local l, h = 23 - i * 2.9, 8.4 - i * 0.55
		poser(q, V(l, h, l), CF(0, y + h / 2, 0), LAQUE, M.Wood)
		for k = 0, 3 do
			local c = A(0, k * PI / 2, 0)
			fenetre(q, c * CF(0, y + h * 0.52, l / 2 + 0.12), l * 0.56, h * 0.5, 5)
			rambarde(q, c * CF(0, y, l / 2 + 1.5), l + 2.4, 1.7, LAQUE2)
			poser(q, V(1, h, 1), c * CF(l / 2, y + h / 2, l / 2), OR, M.Wood)
			if i < 3 then
				lampion(q, c * CF(l / 2 + 4, y + h - 1.8, l / 2 + 4), 1.3, 1.7, LUEUR)
			end
		end
		toitCarre(q, l + 13, l + 13, y + h - 0.4, 4.6, 0.5, TUILE)
		y += h + 3.4
	end
	poser(q, V(1.4, 13, 1.4), CF(0, y + 6, 0), OR, M.Metal, "tube")
	for i = 0, 5 do
		poser(q, V(3.6 - i * 0.4, 0.5, 3.6 - i * 0.4), CF(0, y + 3 + i * 1.4, 0), OR, M.Metal, "tube")
	end
end

local function torii(q, l: number, h: number, d: number, signe: string)
	for _, s in { -1, 1 } do
		pilier(q, CF(s * l, 0, 0) * A(0, 0, s * 0.03), d, h * 0.86, LAQUE)
		poser(q, V(d * 1.8, h * 0.05, d * 1.8), CF(s * l, h * 0.025, 0), PIERRE2, M.Cobblestone, "tube")
		poser(q, V(l * 0.5, h * 0.055, d * 1.3), CF(s * l * 1.25, h * 0.955, 0) * A(0, 0, s * 0.13), TUILE, M.ClayRoofTiles)
		poser(q, V(l * 0.5, h * 0.05, d * 1.05), CF(s * l * 1.22, h * 0.895, 0) * A(0, 0, s * 0.13), LAQUE, M.Wood)
	end
	poser(q, V(l * 2.1, h * 0.055, d * 1.3), CF(0, h * 0.925, 0), TUILE, M.ClayRoofTiles)
	poser(q, V(l * 2.1, h * 0.055, d * 1.05), CF(0, h * 0.87, 0), LAQUE, M.Wood)
	poser(q, V(l * 2.45, h * 0.05, d * 0.7), CF(0, h * 0.72, 0), LAQUE, M.Wood)
	local p = poser(q, V(d * 1.7, h * 0.13, d * 0.8), CF(0, h * 0.795, 0), BOIS3, M.Wood)
	peindre(p, signe, OR)
	peindre(p, signe, OR, Enum.NormalId.Front)
	-- corde tressée et papiers
	for i = -5, 5 do
		local x = i / 5 * (l - d * 0.5)
		poser(q, V(l * 0.24, d * 0.42, d * 0.42), CF(x, h * (0.63 + 0.035 * (i / 5) ^ 2), d * 0.5) * A(0, 0, i * 0.02 + 0.12), rgb(226, 184, 110), M.Fabric, "rond")
		if i % 3 == 0 then
			poser(q, V(d * 0.3, h * 0.07, 0.1), CF(x, h * 0.57, d * 0.5) * A(0, 0, 0.12), rgb(255, 244, 226), M.Fabric)
		end
	end
end
function OBJETS.Torii(q) torii(q, 12.6, 25.7, 2, "拳") end
function OBJETS.ToriiGeant(q)
	torii(q, 18.8, 42, 4, "武")
	for _, x in { -8, 8 } do
		eclairer(lampion(q, CF(x, 23, 1.6), 3, 4, LUEUR), 26, 1.4)
	end
end
function OBJETS.Socle(q)
	poser(q, V(26, 0.55, 6), CF(0, 0.28, 0), PIERRE, M.Cobblestone)
end
function OBJETS.Tatami(q)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			poser(q, V(11.8, 0.4, 11.8), CF(x * 6, 0.2, z * 6), if x == z then rgb(204, 190, 104) else rgb(190, 176, 92), M.Fabric)
		end
		poser(q, V(0.5, 0.46, 24), CF(x * 11.8, 0.22, 0), rgb(70, 62, 120), M.Fabric)
	end
end

function OBJETS.Boutique(q)
	poser(q, V(31, 0.7, 21), CF(0, 0.35, 0), BOIS, M.WoodPlanks)
	poser(q, V(20, 0.36, 2), CF(0, 0.18, 11.2), PIERRE, M.Cobblestone)
	poser(q, V(29, 11.6, 0.8), CF(0, 6.4, -9.5), PLATRE, M.Plaster)
	for _, s in { -1, 1 } do
		poser(q, V(0.8, 11.6, 19), CF(s * 14.5, 6.4, 0), PLATRE, M.Plaster)
		poser(q, V(5.2, 11.6, 0.8), CF(s * 11.9, 6.4, 9.5), PLATRE, M.Plaster)
		fenetre(q, CF(s * 11.9, 6.6, 10), 3.4, 5, 3)
		pilier(q, CF(s * 9, 0.6, 10), 1, 11.4, LAQUE)
		pilier(q, CF(s * 15, 0.6, 10), 1, 11.4, LAQUE)
		eclairer(lampion(q, CF(s * 7.4, 9, 11.6), 2, 2.8, rgb(255, 120, 64)), 18, 1.2)
		poser(q, V(2.4, 7, 1.2), CF(s * 12, 4.2, -8.4), BOIS2, M.WoodPlanks)
	end
	for i = -3, 3 do
		poser(q, V(2.3, 2.6, 0.16), CF(i * 2.5, 10.6, 10.4), if i % 2 == 0 then LAQUE else rgb(255, 224, 170), M.Fabric)
	end
	poser(q, V(30, 0.8, 20), CF(0, 12.4, 0), BOIS2, M.WoodPlanks)
	local s = poser(q, V(11, 3.2, 0.6), CF(0, 14.4, 11.6), BOIS3, M.Wood)
	peindre(s, "BOUTIQUE", OR)
	toit(q, 33, 25, 12.8, 10, TUILE2, OR)
	toit(q, 14, 14, 20, 7, TUILE2, OR)
end
function OBJETS.Comptoir(q)
	poser(q, V(12, 4.2, 3), CF(0, 2.1, 0), BOIS, M.WoodPlanks)
	poser(q, V(12.6, 0.5, 3.6), CF(0, 4.4, 0), BOIS2, M.Wood)
	poser(q, V(11.4, 2, 0.2), CF(0, 2.2, 1.55), LAQUE, M.Fabric)
	eclairer(lampion(q, CF(-4.6, 5.8, 0), 1.4, 1.9, LUEUR), 16, 1.2)
end
function OBJETS.PavillonVIP(q)
	poser(q, V(54.8, 2, 42.8), CF(0, 1, 0), PIERRE, M.Marble)
	poser(q, V(50, 0.2, 38), CF(0, 2.05, 0), BOIS2, M.WoodPlanks)
	for i = 0, 2 do
		poser(q, V(15.2, 0.7, 1.3), CF(0, 0.35 + i * 0.66, 24.2 - i * 1.2), PIERRE, M.Marble)
	end
	poser(q, V(48, 16, 0.8), CF(0, 10, -18), LAQUE2, M.Wood)
	for _, s in { -1, 1 } do
		poser(q, V(0.8, 16, 36), CF(s * 24, 10, 0), LAQUE2, M.Wood)
		poser(q, V(18, 16, 0.8), CF(s * 15, 10, 18), LAQUE2, M.Wood)
		for i = 0, 1 do
			fenetre(q, CF(s * (10.6 + i * 8.4), 10, 18.5), 5.4, 8, 4)
			fenetre(q, CF(s * 24.5, 10, -8 + i * 16) * A(0, s * PI / 2, 0), 9, 8, 6)
		end
		for _, z in { 7, -4.4 } do
			pilier(q, CF(s * 13, 2, z), 2, 16.5, OR)
		end
		for _, x in { 7, 25.6 } do
			pilier(q, CF(s * x, 2, 19.4), 1.6, 16.5, LAQUE)
		end
		rambarde(q, CF(s * 18, 2, 21), 17.6, 3, OR)
		rambarde(q, CF(s * 27, 2, 0) * A(0, PI / 2, 0), 42, 3, OR)
	end
	poser(q, V(12, 4, 0.8), CF(0, 16, 18), LAQUE2, M.Wood)
	poser(q, V(47.2, 1.5, 11.6), CF(0, 2.8, -11.8), BOIS, M.WoodPlanks)
	poser(q, V(50, 0.8, 38), CF(0, 18.4, 0), BOIS3, M.Wood)
	toitCarre(q, 62, 50, 18.6, 9, 0.5, TUILE)
	poser(q, V(27, 7, 21), CF(0, 29, 0), LAQUE, M.Wood)
	for i = -1, 1 do
		fenetre(q, CF(i * 7.6, 29.2, 10.7), 5, 4.6, 4)
	end
	toit(q, 37, 32, 32, 12, TUILE, OR)
end

local function etal(q, a, c1: Color3, c2: Color3, signe: string)
	poser(q, V(10.4, 3.2, 3.6), CF(0, 1.6, 0.6), BOIS, M.WoodPlanks)
	local f = poser(q, V(10.2, 2.2, 0.16), CF(0, 1.7, 2.5), c1, M.Fabric)
	peindre(f, signe, rgb(255, 230, 180))
	poser(q, V(11, 0.35, 4.2), CF(0, 3.3, 0.6), BOIS2, M.Wood)
	for _, x in { -5.6, 5.6 } do
		for _, z in { -2.6, 2.6 } do
			poser(q, V(0.42, 8.4, 0.42), CF(x, 4.2, z), rgb(170, 150, 74), M.Wood, "tube")
		end
	end
	for i = 0, 6 do -- toile rayée
		poser(q, V(1.82, 0.24, 7.4), CF(-5.46 + i * 1.82, 8.4, 0.3) * A(0.24, 0, 0), if i % 2 == 0 then c1 else c2, M.Fabric)
		poser(q, V(1.7, 1, 0.2), CF(-5.46 + i * 1.82, 7, 3.9), if i % 2 == 0 then c1 else c2, M.Fabric)
	end
	for i = 0, 7 do -- marchandises
		poser(q, V(0.9, 0.9 + a() * 0.5, 0.9), CF(-4.4 + i * 1.25, 3.9, 0.3 + i % 2 * 1.1), ({ rgb(255, 128, 90), rgb(255, 214, 90), rgb(140, 206, 110), rgb(250, 160, 196) })[i % 4 + 1], nil, "rond")
	end
	eclairer(lampion(q, CF(-4.6, 6.2, 3.4), 1.3, 1.8, LUEUR), 14, 1)
	lampion(q, CF(4.6, 6.2, 3.4), 1.3, 1.8, LUEUR)
end
function OBJETS.EtalA(q, a) etal(q, a, LAQUE, rgb(255, 232, 200), "饅頭") end
function OBJETS.EtalB(q, a) etal(q, a, rgb(96, 74, 150), rgb(70, 52, 120), "祭") end
function OBJETS.EtalC(q, a) etal(q, a, rgb(46, 120, 130), rgb(255, 226, 180), "団子") end

---------------------------------------------------------------- petits objets
function OBJETS.LanternePapier(q)
	poser(q, V(2.4, 0.9, 2.4), CF(0, 0.45, 0), PIERRE, M.Cobblestone, "tube")
	poser(q, V(0.6, 8.6, 0.6), CF(0, 4.6, 0), BOIS3, M.Wood, "tube")
	poser(q, V(3.2, 0.4, 0.4), CF(1.3, 8.7, 0), BOIS3, M.Wood)
	eclairer(lampion(q, CF(2.4, 5.8, 0), 2.9, 3.4, rgb(255, 128, 70)), 22, 1.5)
end
function OBJETS.LanternePierre(q)
	poser(q, V(3.2, 0.6, 3.2), CF(0, 0.3, 0), PIERRE2, M.Slate, "tube")
	poser(q, V(1.3, 2.2, 1.3), CF(0, 1.6, 0), PIERRE, M.Slate, "tube")
	poser(q, V(2.6, 0.4, 2.6), CF(0, 2.7, 0), PIERRE2, M.Slate)
	eclairer(poser(q, V(1.7, 1.3, 1.7), CF(0, 3.5, 0), LUEUR, M.Neon), 14, 1)
	for i = 0, 3 do
		poser(q, V(0.3, 1.3, 0.3), A(0, i * PI / 2, 0) * CF(0.85, 3.5, 0.85), PIERRE2, M.Slate)
	end
	toitCarre(q, 3.9, 3.9, 4.1, 1.2, 0.2, PIERRE2, M.Slate)
	poser(q, V(0.6, 0.8, 0.6), CF(0, 5.4, 0), PIERRE, nil, "rond")
end
function OBJETS.LanterneCiel(q)
	poser(q, V(1.9, 2.3, 1.9), CF(0, 1.2, 0), LUEUR, M.Neon, "rond")
	poser(q, V(1.3, 0.24, 1.3), CF(0, 0.2, 0), LAQUE, nil, "tube")
end
function OBJETS.Banniere(q, a, n)
	poser(q, V(0.32, 13, 0.32), CF(-1.9, 6.5, 0), BOIS2, M.Wood, "tube")
	poser(q, V(4, 0.24, 0.24), CF(0, 12.2, 0), BOIS2, M.Wood)
	local t = poser(q, V(3.4, 9, 0.14), CF(0.1, 7.6, 0), if n % 2 == 0 then LAQUE else rgb(74, 62, 130), M.Fabric)
	peindre(t, ENSEIGNES[(n + 3) % #ENSEIGNES + 1], rgb(255, 232, 190))
	peindre(t, ENSEIGNES[(n + 3) % #ENSEIGNES + 1], rgb(255, 232, 190), Enum.NormalId.Front)
end
function OBJETS.Barriere(q) rambarde(q, CF(0, 0, 0), 10, 2.4, LAQUE) end
function OBJETS.Guirlande(q)
	for i = -4, 4 do
		local u = i / 4.4
		local y = -5 * (1 - u * u)
		if i < 4 then
			local u2 = (i + 1) / 4.4
			local y2 = -5 * (1 - u2 * u2)
			local x, x2 = u * 19.5, u2 * 19.5
			poser(q, V(math.sqrt((x2 - x) ^ 2 + (y2 - y) ^ 2) + 0.1, 0.16, 0.16), CF((x + x2) / 2, (y + y2) / 2, 0) * A(0, 0, math.atan2(y2 - y, x2 - x)), BOIS3)
		end
		local l = poser(q, V(1.6, 2, 1.6), CF(u * 19.5, y - 1.3, 0), if i % 2 == 0 then rgb(255, 110, 66) else LUEUR, M.Neon, "rond")
		if i == 0 then
			eclairer(l, 30, 1.2)
		end
	end
end
function OBJETS.Banc(q)
	poser(q, V(6.4, 0.4, 2.4), CF(0, 2.1, 0), BOIS, M.WoodPlanks)
	poser(q, V(3.6, 0.1, 2.5), CF(0, 2.34, 0), LAQUE, M.Fabric)
	for _, x in { -2.6, 2.6 } do
		poser(q, V(0.5, 2, 2), CF(x, 1, 0), BOIS2, M.Wood)
	end
end
function OBJETS.Tonneau(q)
	poser(q, V(3.6, 4.4, 3.6), CF(0, 2.2, 0), BOIS, M.WoodPlanks, "tube")
	for _, y in { 0.7, 2.2, 3.7 } do
		poser(q, V(3.8, 0.3, 3.8), CF(0, y, 0), BOIS3, nil, "tube")
	end
end
function OBJETS.Caisse(q)
	poser(q, V(3.6, 3, 2.7), CF(0, 1.5, 0), BOIS, M.WoodPlanks)
	for i = 0, 5 do
		poser(q, V(1, 1, 1), CF(-1.1 + i % 3 * 1.1, 3.1, -0.6 + i // 3 * 1.2), rgb(255, 140, 60), nil, "rond")
	end
end
function OBJETS.SacRiz(q)
	for i, c in { CF(-0.9, 1, 0), CF(0.9, 1, 0.3), CF(0, 2.7, 0.1) } do
		poser(q, V(1.9, 3.6, 1.9), c * A(PI / 2, 0, 0), rgb(226, 194, 126), M.Fabric, "rond")
	end
end
function OBJETS.Jarre(q)
	poser(q, V(3.4, 3.8, 3.4), CF(0, 1.9, 0), rgb(150, 74, 50), M.Slate, "rond")
	poser(q, V(1.8, 0.8, 1.8), CF(0, 3.9, 0), rgb(110, 54, 44), nil, "tube")
end
function OBJETS.Coffre(q)
	poser(q, V(5, 2.4, 3.2), CF(0, 1.2, 0), BOIS, M.WoodPlanks)
	poser(q, V(3.2, 5.1, 3.2), CF(0, 2.4, 0) * A(0, 0, PI / 2), BOIS2, M.WoodPlanks, "tube")
	poser(q, V(0.9, 1.2, 0.4), CF(0, 2.3, 1.7), OR, M.Metal)
	for _, x in { -1.8, 1.8 } do
		poser(q, V(0.5, 2.6, 3.4), CF(x, 1.2, 0), OR, M.Metal)
	end
end
local function pieces(n: number, r: number, h: number)
	return function(q, a)
		for i = 1, n do
			local t, u = a() * 6.3, a()
			poser(q, V(1.3, 0.28, 1.3), CF(math.cos(t) * r * u, 0.2 + (1 - u) * h * a(), math.sin(t) * r * u) * A(a() - 0.5, a() * 6, a() - 0.5), OR, M.Metal, "tube")
		end
		poser(q, V(r * 1.5, h * 1.5, r * 1.5), CF(0, 0, 0), OR:Lerp(NOIR, 0.12), M.Metal, "rond")
	end
end
OBJETS.TasPiecesA, OBJETS.TasPiecesB, OBJETS.TasPiecesC = pieces(8, 1.6, 1.4), pieces(16, 2.8, 3), pieces(24, 4.6, 6)
function OBJETS.ChatFortune(q)
	poser(q, V(7, 0.8, 6), CF(0, 0.4, 0), LAQUE, M.Wood)
	poser(q, V(5.6, 5.4, 4.8), CF(0, 3.2, 0), rgb(255, 240, 220), nil, "rond")
	poser(q, V(5, 4.2, 4.2), CF(0, 6.6, 0.3), rgb(255, 240, 220), nil, "rond")
	for _, s in { -1, 1 } do
		poser(q, V(1.2, 2, 0.8), CF(s * 1.6, 8.5, 0.2) * A(0, 0, -s * 0.4), rgb(255, 240, 220), nil, "rond")
		poser(q, V(0.7, 0.3, 0.3), CF(s * 1, 6.9, 2.3), NOIR, nil, "rond")
	end
	poser(q, V(1.3, 3.4, 1.3), CF(-2.7, 6.6, 1) * A(0, 0, 0.2), rgb(255, 240, 220), nil, "rond")
	poser(q, V(4, 0.6, 3.6), CF(0, 4.9, 0.2), LAQUE, nil, "tube")
	poser(q, V(1.8, 2.6, 0.4), CF(0.8, 3, 2.4), OR, M.Metal, "rond")
end
local function lion(q)
	poser(q, V(3.6, 1.6, 4.4), CF(0, 0.8, 0), PIERRE2, M.Slate)
	poser(q, V(2.4, 3.4, 3), CF(0, 3, -0.4) * A(0.35, 0, 0), PIERRE, M.Slate, "rond")
	poser(q, V(3, 2.8, 2.8), CF(0, 5.2, 0.6), PIERRE, M.Slate, "rond")
	for _, s in { -1, 1 } do
		poser(q, V(0.8, 2.6, 0.9), CF(s * 0.8, 2.6, 1.3), PIERRE, M.Slate, "rond")
		poser(q, V(0.9, 0.9, 0.7), CF(s * 1.1, 6.3, 0.2), PIERRE2, M.Slate, "rond")
		poser(q, V(0.4, 0.4, 0.3), CF(s * 0.6, 5.6, 1.9), LUEUR, M.Neon, "rond")
	end
	poser(q, V(1.4, 0.9, 1), CF(0, 4.7, 1.9), PIERRE2, M.Slate, "rond")
end
OBJETS.LionA, OBJETS.LionB = lion, lion
function OBJETS.Brasero(q)
	for i = 0, 2 do
		poser(q, V(0.4, 4.2, 0.4), A(0, i * 2.1, 0) * CF(0, 2, 1) * A(0.25, 0, 0), NOIR, M.Metal)
	end
	poser(q, V(4.2, 1.2, 4.2), CF(0, 4.2, 0), NOIR, M.Metal, "tube")
	local f = poser(q, V(2.6, 2.6, 2.6), CF(0, 5.2, 0), rgb(255, 120, 40), M.Neon, "rond")
	eclairer(f, 24, 1.8)
	local feu = Instance.new("Fire")
	feu.Size, feu.Heat = 6, 8
	feu.Parent = f
end
function OBJETS.PanneauVIP(q)
	local p = poser(q, V(9.4, 5.4, 0.8), CF(0, 3.4, 0), BOIS3, M.Wood)
	peindre(p, "VIP", OR)
	poser(q, V(10.4, 0.7, 1.1), CF(0, 6.4, 0), OR, M.Metal)
	poser(q, V(10.4, 0.7, 1.1), CF(0, 0.5, 0), OR, M.Metal)
end
function OBJETS.TapisVIP(q)
	poser(q, V(24, 0.14, 14), CF(0, 0.07, 0), LAQUE, M.Fabric)
	poser(q, V(22.4, 0.16, 12.4), CF(0, 0.08, 0), rgb(120, 26, 44), M.Fabric)
end
function OBJETS.Trone(q)
	poser(q, V(9.6, 1.2, 6.4), CF(0, 0.6, 0), OR, M.Metal)
	poser(q, V(6, 1.8, 5), CF(0, 2.1, 0.2), LAQUE, M.Fabric)
	poser(q, V(7.4, 8, 1), CF(0, 6, -2.4), OR, M.Metal)
	poser(q, V(5.6, 6.2, 1.1), CF(0, 6, -2.3), LAQUE, M.Fabric)
	for _, s in { -1, 1 } do
		poser(q, V(1.1, 3.4, 5), CF(s * 3.6, 2.9, 0.2), OR, M.Metal)
		poser(q, V(1.4, 1.4, 1.4), CF(s * 3.6, 10.2, -2.4), OR, M.Metal, "rond")
	end
end
function OBJETS.Dragon(q)
	for i = 0, 22 do -- corps qui ondule le long du plafond
		local u = i / 22
		poser(q, V(1.8 - u * 0.9, 1.8 - u * 0.9, 1.9), CF(12 - u * 24, 3.6 + math.sin(u * 11) * 1.8, math.cos(u * 9) * 3), if i % 2 == 0 then OR else rgb(226, 140, 50), nil, "rond")
	end
	poser(q, V(3, 2.4, 2.4), CF(13, 4, 3), OR, nil, "rond")
end
function OBJETS.LustreLanternes(q)
	poser(q, V(9, 0.4, 0.4), CF(0, 8, 0), BOIS3, M.Wood)
	poser(q, V(0.4, 0.4, 9), CF(0, 8, 0), BOIS3, M.Wood)
	for i = 0, 3 do
		lampion(q, A(0, i * PI / 2, 0) * CF(4, 6, 0), 1.8, 2.4, LUEUR)
	end
	eclairer(lampion(q, CF(0, 5, 0), 2.6, 3.4, rgb(255, 128, 70)), 30, 1.3)
end
function OBJETS.TableBasse(q)
	poser(q, V(8, 0.5, 4.6), CF(0, 2, 0), BOIS2, M.Wood)
	for _, x in { -3.4, 3.4 } do
		poser(q, V(0.6, 1.8, 3.6), CF(x, 0.9, 0), BOIS3, M.Wood)
	end
	for i = 0, 3 do
		poser(q, V(2.8, 0.6, 2.8), CF(-3.2 + i % 2 * 6.4, 0.3, if i < 2 then -4 else 4), LAQUE, M.Fabric)
	end
	poser(q, V(1.4, 1.4, 1.4), CF(0, 2.8, 0), rgb(70, 120, 130), nil, "rond")
end
function OBJETS.Paravent(q)
	for i = 0, 3 do
		local s = if i % 2 == 0 then 1 else -1
		poser(q, V(4.6, 8.2, 0.3), CF(-6.6 + i * 4.4, 4.2, 0) * A(0, s * 0.25, 0), rgb(246, 206, 128), M.Fabric)
		poser(q, V(4.6, 0.4, 0.5), CF(-6.6 + i * 4.4, 8.3, 0) * A(0, s * 0.25, 0), LAQUE2, M.Wood)
		poser(q, V(2.4, 2.4, 0.4), CF(-6.6 + i * 4.4, 3.4 + i, 0) * A(0, s * 0.25, 0), LAQUE, nil, "rond")
	end
end
function OBJETS.PorteArmes(q)
	for _, x in { -3.2, 3.2 } do
		poser(q, V(0.5, 6, 1), CF(x, 3, 0), BOIS3, M.Wood)
	end
	for i = 0, 2 do
		poser(q, V(7.4, 0.3, 0.4), CF(0, 2 + i * 1.6, 0.4) * A(0, 0, 0.03), ({ LAQUE, rgb(60, 56, 110), NOIR })[i + 1], M.Metal)
		poser(q, V(1.6, 0.36, 0.5), CF(-3, 2 + i * 1.6 - 0.1, 0.4), OR, M.Fabric)
	end
end

---------------------------------------------------------------- modèles sculptés
-- Lanternes et feux qui éclairent : portée, force.
local LUMIERES = {
	LanternePapier = { 22, 1.6 }, LanternePierre = { 16, 1.2 }, Guirlande = { 30, 1.3 }, LustreLanternes = { 32, 1.4 }, Brasero = { 24, 2 }, Comptoir = { 22, 1.4 },
	EtalA = { 14, 1 }, EtalB = { 14, 1 }, EtalC = { 14, 1 }, ToriiGeant = { 30, 1.4 }, Boutique = { 26, 1.2 }, PavillonVIP = { 34, 1.2 }, AbriEtable = { 26, 1.1 }, AbriPortail = { 20, 1.2 },
}
-- Nuances : deux voisins n'ont pas tout à fait la même teinte.
local NUANCES = {
	MaisonA = { BLANC, rgb(255, 226, 214), rgb(226, 238, 255) }, MaisonB = { BLANC, rgb(255, 232, 206), rgb(238, 226, 255) },
	SakuraA = { BLANC, rgb(255, 222, 236) }, SakuraB = { BLANC, rgb(255, 214, 230) }, SakuraC = { BLANC, rgb(240, 226, 255) },
	Pin = { BLANC, rgb(255, 250, 206), rgb(222, 244, 255) }, Erable = { BLANC, rgb(255, 214, 196) }, MontagneA = { BLANC, rgb(236, 226, 255) }, MontagneB = { BLANC, rgb(255, 232, 226) },
}
local mobile = false -- objet porté par un géant : il bouge
local function sculpter(q: Pinceau, nom: string, cf: CFrame, taille: Vector3, n: number): boolean
	local premiere = #q.pieces + 1
	if not Maillages.poser(q, "v-" .. nom, cf, taille, nil, not mobile) then
		return false
	end
	if nom == "PavillonVIP" then
		Maillages.poser(q, "v-PavillonVIPHaut", cf, taille, nil, true)
	end
	local nuances, lumiere = NUANCES[nom], LUMIERES[nom]
	for i = premiere, #q.pieces do
		local o = q.pieces[i]
		if o.Material == M.Neon then
			if lumiere then
				eclairer(o, lumiere[1] * taille.Y, lumiere[2])
				lumiere = nil
			end
		elseif nuances then
			o.Color = nuances[n % #nuances + 1]
		end
		if nom:find("^Petales") or nom:find("^Nuage") then
			o.CastShadow = false
		end
	end
	return true
end

---------------------------------------------------------------- nature
local function boules(q, liste, couleurs, mat)
	for i, b in liste do
		poser(q, V(b[4], b[5], b[4]), CF(b[1], b[2], b[3]), couleurs[(i - 1) % #couleurs + 1], mat, "rond")
	end
end
local TRONC = rgb(98, 60, 56)
local function branche(q, a: Vector3, b: Vector3, d: number, couleur: Color3?)
	poser(q, V(d, d, (b - a).Magnitude + d * 0.4), CFrame.lookAt((a + b) / 2, b), couleur or TRONC, M.Wood)
end
local function sakura(h: number, l: number, decale: number)
	return function(q, a)
		local c = V(decale, h * 0.62, 0)
		branche(q, V(0, -0.5, 0), V(decale * 0.5, h * 0.34, 0.2), h * 0.1)
		branche(q, V(decale * 0.5, h * 0.32, 0.2), c, h * 0.075)
		for _, s in { -1, 1 } do
			branche(q, V(decale * 0.5, h * 0.36, 0), V(decale + s * l * 0.3, h * 0.6, s * l * 0.1), h * 0.045)
		end
		boules(q, {
			{ decale, h * 0.78, 0, l * 0.62, h * 0.4 }, { decale - l * 0.33, h * 0.63, l * 0.08, l * 0.46, h * 0.3 }, { decale + l * 0.34, h * 0.65, -l * 0.06, l * 0.46, h * 0.31 },
			{ decale + l * 0.08, h * 0.64, l * 0.24, l * 0.42, h * 0.28 }, { decale - l * 0.06, h * 0.66, -l * 0.24, l * 0.44, h * 0.28 }, { decale + l * 0.12, h * 0.9, 0, l * 0.36, h * 0.24 },
		}, { ROSES[1], ROSES[3], ROSES[2], ROSES[1], ROSES[4] }, M.LeafyGrass)
	end
end
OBJETS.SakuraA, OBJETS.SakuraB, OBJETS.SakuraC = sakura(21, 21, 0.3), sakura(15.5, 16, 1.6), sakura(14, 14, 0.2)
function OBJETS.GrandArbre(q)
	branche(q, V(0, -1, 0), V(1.5, 14, 0.5), 7.5)
	poser(q, V(13, 3.4, 12), CF(0, 0.4, 0), TRONC, M.Wood, "rond")
	for i, b in { { -17, 30, 4 }, { 18, 31, 3 }, { 3, 36, -10 }, { 0, 40, 3 }, { -9, 34, 12 }, { 10, 33, 12 } } do
		branche(q, V(1.2, 12, 0.4), V(b[1], b[2], b[3]) * V(0.55, 0.72, 0.55), 3.4)
		branche(q, V(b[1], b[2], b[3]) * V(0.52, 0.7, 0.52), V(b[1], b[2], b[3]), 2)
	end
	boules(q, {
		{ 0, 43, 0, 34, 19 }, { -20, 34, 3, 28, 17 }, { 21, 35, 2, 28, 17 }, { 2, 38, -13, 30, 16 }, { -9, 37, 14, 25, 14 }, { 11, 37, 13, 25, 14 },
		{ -30, 30, 0, 16, 10 }, { 31, 31, -2, 16, 10 }, { -13, 45, -4, 20, 13 }, { 14, 46, -2, 20, 13 }, { -22, 28, 11, 14, 8 }, { 23, 28, 10, 14, 8 },
	}, { ROSES[1], ROSES[3], ROSES[2], ROSES[4], ROSES[1], ROSES[2] }, M.LeafyGrass)
end
function OBJETS.Bambous(q, a)
	for i = 0, 8 do
		local h = 11 + a() * 6
		local c = CF(-6 + i * 1.5, 0, (a() - 0.5) * 5) * A((a() - 0.5) * 0.16, 0, (a() - 0.5) * 0.16)
		poser(q, V(0.6, h, 0.6), c * CF(0, h / 2, 0), if i % 2 == 0 then rgb(124, 172, 78) else rgb(98, 150, 74), nil, "tube")
		for k = 0, 2 do
			poser(q, V(3.6, 0.5, 1.4), c * CF(0, h * (0.62 + k * 0.17), 0) * A(0, a() * 6, 0.3), rgb(112, 174, 80), M.LeafyGrass, "rond")
		end
	end
end
function OBJETS.Bassin(q, a)
	poser(q, V(31, 0.7, 20), CF(0.6, 0.3, 0.8), rgb(72, 164, 190), M.Glass, "rond").Transparency = 0.12
	for i = 0, 17 do
		local t = i / 18 * PI * 2
		poser(q, V(3.6 + a(), 1.8 + a() * 1.2, 3), CF(0.6 + math.cos(t) * 16, 0.6, 0.8 + math.sin(t) * 10.4) * A(0, a() * 6, 0), PIERRE2:Lerp(PIERRE, a()), M.Slate, "rond")
	end
	for i = 0, 4 do
		poser(q, V(2.4, 0.14, 2.4), CF(-8 + i * 4, 0.72, -3 + i % 3 * 3.4), rgb(92, 166, 84), nil, "tube")
	end
end
local function touffe(n: number, h: number, couleur: Color3)
	return function(q, a)
		for i = 1, n do
			poser(q, V(0.34, h * (0.6 + a() * 0.5), 0.34), CF((a() - 0.5) * 3.4, h * 0.35, (a() - 0.5) * 3.4) * A((a() - 0.5) * 0.7, 0, (a() - 0.5) * 0.7), couleur:Lerp(rgb(200, 200, 90), a() * 0.3))
		end
	end
end
OBJETS.HerbeTouffe, OBJETS.Roseaux = touffe(9, 3, HERBE), touffe(12, 8, rgb(134, 160, 74))
function OBJETS.Buisson(q)
	boules(q, { { 0, 1.2, 0, 4, 3 }, { 1.6, 0.9, 0.6, 2.6, 2 }, { -1.5, 0.9, -0.4, 2.8, 2.2 } }, { HERBE2, HERBE }, M.LeafyGrass)
end
local function rocher(l: number, h: number)
	return function(q, a)
		poser(q, V(l, h, l * 0.72), CF(0, h * 0.4, 0) * A(0.1, a() * 6, 0.1), PIERRE2, M.Slate, "rond")
		poser(q, V(l * 0.7, h * 0.7, l * 0.6), CF(l * 0.34, h * 0.26, l * 0.16) * A(0, a() * 6, 0.2), PIERRE, M.Slate, "rond")
		poser(q, V(l * 0.6, h * 0.16, l * 0.44), CF(-l * 0.05, h * 0.84, 0), HERBE, M.Grass, "rond")
	end
end
OBJETS.RocherA, OBJETS.RocherB, OBJETS.RocherC = rocher(7, 7), rocher(7, 3.6), rocher(3, 2)
local function petales(q, a)
	for i = 1, 9 do
		poser(q, V(0.9 + a() * 0.7, 0.06, 0.7 + a() * 0.5), CF((a() - 0.5) * 7, 0.05, (a() - 0.5) * 5) * A(0, a() * 6, 0), ROSES[i % 4 + 1])
	end
end
OBJETS.PetalesSolA, OBJETS.PetalesSolB, OBJETS.PetalesSolC, OBJETS.PetalesSolD = petales, petales, petales, petales
function OBJETS.Bonsai(q)
	poser(q, V(6, 1.6, 3.6), CF(0, 0.8, 0), rgb(70, 100, 140), M.Slate)
	branche(q, V(0, 1.4, 0), V(-1.4, 4.4, 0), 0.9)
	branche(q, V(-1.4, 4.2, 0), V(1.4, 6, 0), 0.7)
	boules(q, { { 1.4, 6.6, 0, 4, 1.8 }, { -2, 4.8, 0, 3.4, 1.6 }, { -0.4, 7.6, 0, 3, 1.4 } }, { rgb(80, 140, 84), rgb(110, 166, 92) }, M.LeafyGrass)
end
local function nuage(q, a)
	for i = -3, 3 do
		poser(q, V(13 - math.abs(i) * 2, 6 - math.abs(i) * 1.2, 5), CF(i * 6, 3 + (3 - math.abs(i)) * 1.1, 0), if i % 2 == 0 then rgb(255, 176, 150) else rgb(250, 150, 142), nil, "rond").CastShadow = false
	end
end
OBJETS.NuageA, OBJETS.NuageB, OBJETS.NuageC = nuage, nuage, nuage

---------------------------------------------------------------- montagnes, forêts, cascades
-- Montagne : arêtes triangulaires qui se croisent au sommet, pics plus petits autour, forêt au pied.
local ROCHE, ROCHE2 = rgb(128, 92, 126), rgb(198, 130, 128)
local function pic(q, a, x: number, z: number, l: number, h: number, neige: boolean?)
	local depart = a() * PI
	for i = 0, 3 do
		local c = CF(x, 0, z) * A(0, depart + i * PI / 4 + (a() - 0.5) * 0.2, 0)
		local p, hh, e = l * (0.42 + a() * 0.12), h * (1 - i * 0.035), l * (0.2 + a() * 0.06)
		local teinte = ROCHE:Lerp(ROCHE2, i / 4 + a() * 0.2)
		for _, s in { 0, PI } do
			poser(q, V(e, hh, p), c * A(0, s, 0) * CF(0, hh / 2 - 3, -p / 2), teinte, M.Rock, "coin")
			if neige then
				local u = 0.3
				poser(q, V(e + 0.6, hh * u + 0.8, p * u + 0.5), c * A(0, s, 0) * CF(0, hh * (1 - u / 2) - 2.7, -p * u / 2), rgb(255, 238, 236), M.Snow, "coin")
			end
		end
	end
end
local function piton(q, a, l: number, h: number, neige: boolean?)
	pic(q, a, 0, 0, l * 1.5, h, neige)
	for i = 0, 2 do
		local t = i * 2.1 + a()
		pic(q, a, math.cos(t) * l * 0.5, math.sin(t) * l * 0.5, l * (0.75 + a() * 0.3), h * (0.4 + a() * 0.24))
	end
	for i = 0, 4 do -- pins sur les pentes basses
		local t, r = i * 1.26 + a(), l * (0.62 + a() * 0.2)
		local p = CF(math.cos(t) * r, 0, math.sin(t) * r)
		poser(q, V(9, 15, 9), p * CF(0, 6, 0), rgb(58, 108, 78), M.LeafyGrass, "rond")
		poser(q, V(14, 7, 12), p * CF(3, 1.6, 0), HERBE2, M.LeafyGrass, "rond")
	end
end
function OBJETS.MontagneA(q, a) piton(q, a, 46, 92 + a() * 26) end
function OBJETS.MontagneB(q, a) piton(q, a, 56, 108 + a() * 24, true) end
function OBJETS.Fuji(q)
	local n = 14
	for i = 0, n - 1 do
		local u = i / n
		local r = 250 * ((1 - u) ^ 1.45 * 0.86 + 0.14)
		poser(q, V(r, 124 / n + 0.6, r), CF(0, (i + 0.5) * 124 / n, 0), if u > 0.68 then rgb(255, 232, 226) else rgb(126, 88, 146):Lerp(rgb(214, 132, 150), u), if u > 0.68 then M.Snow else M.Rock, "tube").CastShadow = false
	end
end
function OBJETS.Soleil(q)
	for i, r in { 196, 176 } do
		poser(q, V(r, 1.4, r), CF(0, 100, i * 0.8) * A(PI / 2, 0, 0), if i == 1 then rgb(238, 104, 24) else rgb(246, 170, 42), M.Neon, "tube")
	end
end

local BANDES = { -- hauteur, rayon
	{ -46.252, 949 }, { -29.15, 949.74 }, { 2.732, 949.97 }, { 46.616, 949.41 }, { 101.192, 946.14 }, { 165.616, 938.46 }, { 239.275, 924.405 },
	{ 321.693, 901.615 }, { 412.487, 867.13 }, { 511.337, 816.91 }, { 617.97, 744.86 }, { 732.149, 640.11 }, { 853.666, 476.817 }, { 917.07, 347.315 },
}
-- Couchant peint : jaune à l'horizon, orange, rouge, puis violet. { hauteur, face au soleil, dos au soleil }
-- Couleurs vues à l'écran : poser les assombrit, car le néon clair devient blanc dans Roblox.
local COUCHANT = {
	{ 60, rgb(230, 162, 94), rgb(218, 140, 98) },
	{ 170, rgb(226, 148, 90), rgb(210, 126, 100) },
	{ 270, rgb(218, 136, 94), rgb(192, 112, 112) },
	{ 390, rgb(194, 108, 104), rgb(158, 96, 128) },
	{ 520, rgb(158, 94, 126), rgb(124, 88, 140) },
	{ 680, rgb(118, 84, 138), rgb(98, 80, 138) },
	{ 940, rgb(84, 72, 128), rgb(84, 72, 128) },
}
local function teinteCiel(y: number, dos: number): Color3
	for i = 1, #COUCHANT - 1 do
		local a, b = COUCHANT[i], COUCHANT[i + 1]
		if y < b[1] then
			local u = math.clamp((y - a[1]) / (b[1] - a[1]), 0, 1)
			return a[2]:Lerp(b[2], u):Lerp(a[3]:Lerp(b[3], u), dos)
		end
	end
	return COUCHANT[#COUCHANT][2]
end
-- Anneaux du ciel peint : panneaux lumineux, trois par bande pour un dégradé doux.
local function ciel(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "Ciel"
	local q = { parent = m, origine = CFrame.identity, pieces = {}, e = 1 }
	local N = 24
	for i = 1, #BANDES - 1 do
		local b, c = BANDES[i], BANDES[i + 1]
		local n = if b[1] < 0 then 1 else 3
		for j = 0, n - 1 do
			local u1, u2 = j / n, (j + 1) / n
			local r1, r2 = b[2] + (c[2] - b[2]) * u1, b[2] + (c[2] - b[2]) * u2
			local y1, y2 = b[1] + (c[1] - b[1]) * u1, b[1] + (c[1] - b[1]) * u2
			local long = math.sqrt((r1 - r2) ^ 2 + (y2 - y1) ^ 2)
			for k = 0, N - 1 do
				local t = k / N * PI * 2 -- 0 : côté du soleil
				local o = poser(q, V(2 * r1 * math.tan(PI / N) + 3, long + 4, 1), A(0, t, 0) * CF(0, (y1 + y2) / 2, -(r1 + r2) / 2) * A(math.atan2(r1 - r2, y2 - y1), 0, 0), teinteCiel((y1 + y2) / 2, (1 - math.cos(t)) / 2), M.Neon)
				o.CastShadow = false
			end
		end
	end
	local toit2 = poser(q, V(720, 2, 720), CF(0, 940, 0), COUCHANT[#COUCHANT][2], M.Neon)
	toit2.CastShadow = false
	m.WorldPivot = CFrame.identity
	m.Parent = parent
	return m
end

-- Cascades : falaise, nappes d'eau, écume qui descend, bassin et brume. Façade vers +z.
local chutes = {}
local function cascade(q, a, l: number, h: number)
	local e = q.e
	for i = -2, 2 do
		local hh = h * (1.06 - math.abs(i) * 0.1 + a() * 0.12)
		if i ~= 0 then
			local roc = CF((V(i * l * 0.56, -3, -12 + a() * 4)) * e) * A(0, (a() - 0.5) * 0.3 + (if i > 0 then PI else 0), 0)
			if not sculpter(q, "RocherA", roc, V(l * 0.115, hh / 6.4, 6.4 + a()) * e, i) then
				poser(q, V(l * 0.62, hh, 26 + a() * 8), CF(i * l * 0.56, hh / 2 - 3, -12 + a() * 4) * A(0, (a() - 0.5) * 0.3, 0), rgb(132, 96, 118):Lerp(rgb(190, 132, 124), a() * 0.6), M.Rock)
				poser(q, V(l * 0.66, 2.4, 28), CF(i * l * 0.56, hh - 2.6, -12), HERBE:Lerp(HERBE2, a()), M.Grass)
			end
			for k = 0, 1 do
				local p = { parent = q.parent, origine = q.origine * CF(V(i * l * 0.56 + (k - 0.5) * l * 0.3, hh - 2, -8 - k * 8) * e), pieces = q.pieces, e = e }
				local arbre = if (i + k) % 2 == 0 then "SakuraC" else "Pin"
				if not sculpter(p, arbre, CF(), Vector3.one * e, k) then
					OBJETS[arbre](p, a, 1)
				end
			end
		end
	end
	local derriere = { parent = q.parent, origine = q.origine * CF(0, 0, -40 * e), pieces = q.pieces, e = e }
	for _, m in { { "MontagneB", -l * 0.7, 0, 62, 1.7 }, { "MontagneA", l * 0.9, -6, 56, 1.45 } } do
		if not sculpter(derriere, m[1], CF(V(m[2], -4, m[3]) * e), V(m[4] / 62, h * m[5] / 96, m[4] / 50) * e, 1) then
			pic(derriere, a, m[2], m[3], m[4], h * m[5], m[1] == "MontagneB")
		end
	end
	poser(q, V(l * 0.7, h, 20), CF(0, h / 2 - 3, -14), rgb(96, 76, 104), M.Rock)
	-- trois ressauts : l'eau tombe en marches
	for i = 0, 2 do
		local y, z = h * (1 - i / 3) - 3, -3.6 + i * 3
		poser(q, V(l * 0.5, h / 3 + 0.6, 1.4), CF(0, y - h / 6, z), rgb(120, 208, 236), M.Glass).Transparency = 0.1
		poser(q, V(l * 0.5, 0.8, 4), CF(0, y, z - 1.4), rgb(226, 244, 250), M.Glass)
		poser(q, V(l * 0.6, 3, 4), CF(0, y - h / 3 - 0.8, z + 1), rgb(112, 86, 110), M.Rock)
	end
	poser(q, V(l * 1.5, 1.2, 30), CF(0, 0.1, 16), rgb(74, 176, 204), M.Glass, "rond").Transparency = 0.1
	for i = 0, 11 do
		local t = -0.25 + i / 11 * (PI + 0.5)
		local bord = CF(math.cos(t) * l * 0.76, -0.4, 15 + math.sin(t) * 15) * A(0, a() * 6, 0)
		if not sculpter(q, "RocherB", CF(bord.Position * e) * bord.Rotation, V(0.9 + a() * 0.5, 1.2 + a() * 0.7, 1.2) * e, i) then
			poser(q, V(5 + a() * 3, 3.4 + a() * 2, 4.6), bord + V(0, 0.9, 0), PIERRE2:Lerp(PIERRE, a()), M.Slate, "rond")
		end
	end
	for i = -2, 2 do
		local b = poser(q, V(l * 0.24, 4, 5), CF(i * l * 0.11, 1.4, 5), rgb(236, 250, 255), nil, "rond")
		b.Transparency, b.CastShadow = 0.25, false
	end
	local chute = { origine = q.origine, h = h * e, l = l * 0.46 * e, e = e, pieces = {}, cadres = {}, phase = {} }
	for i = 1, 16 do -- filets d'écume
		local o = Bestiaire.piece({ parent = q.parent, origine = q.origine, pieces = chute.pieces }, V(0.6 + a(), 7 + a() * 6, 0.5) * e, CF(0, 0, 0), rgb(238, 248, 252), "bloc")
		o.CastShadow, o.Transparency = false, 0.15
		chute.phase[i] = { x = (a() - 0.5) * chute.l, t = a(), v = 0.34 + a() * 0.2 }
	end
	table.insert(chutes, chute)
	local brume = Instance.new("ParticleEmitter")
	brume.Texture = "rbxasset://textures/particles/smoke_main.dds"
	brume.Color = ColorSequence.new(rgb(236, 248, 255))
	brume.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 6 * e), NumberSequenceKeypoint.new(1, 15 * e) })
	brume.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.72), NumberSequenceKeypoint.new(1, 1) })
	brume.Lifetime, brume.Rate, brume.Speed = NumberRange.new(2.5, 4), 7, NumberRange.new(2, 6)
	brume.SpreadAngle, brume.LightEmission = Vector2.new(60, 60), 0.3
	brume.Parent = poser(q, V(l * 0.5, 1, 4), CF(0, 1, 7), rgb(74, 176, 204), M.Glass)
end

-- abris des créatures, formes de secours
function OBJETS.AbriEtable(q)
	poser(q, V(38, 0.5, 9), CF(0, 0.25, 0), rgb(222, 178, 108), M.Ground)
	poser(q, V(38, 9.4, 0.5), CF(0, 5, -4.2), BOIS, M.WoodPlanks)
	for i = 0, 5 do
		poser(q, V(0.9, 9, 0.9), CF(-18.5 + i * 7.4, 4.9, 4.2), LAQUE, M.Wood, "tube")
		poser(q, V(0.4, 2.8, 8), CF(-18.5 + i * 7.4, 1.9, 0), BOIS2, M.WoodPlanks)
	end
	toit(q, 40, 14.8, 9.7, 4.6, TUILE)
end
function OBJETS.AbriPortail(q)
	for _, s in { -1, 1 } do
		poser(q, V(1.4, 10, 1.4), CF(s * 5.9, 5, 0), LAQUE, M.Wood, "tube")
	end
	poser(q, V(15.6, 0.9, 0.9), CF(0, 9.8, 0), LAQUE, M.Wood)
	toit(q, 18.8, 7.8, 10.3, 3.1, TUILE)
end
function OBJETS.AbriMur(q)
	poser(q, V(8, 1.1, 1.3), CF(0, 0.55, 0), PIERRE2, M.Slate)
	poser(q, V(8, 2.2, 0.9), CF(0, 2.2, 0), PLATRE)
	toit(q, 7, 2.5, 3.3, 0.9, TUILE)
end
function OBJETS.AbriSocle(q)
	poser(q, V(7.4, 0.7, 7.4), CF(0, 0.35, 0), PIERRE, M.Slate, "tube")
	poser(q, V(6, 0.84, 6), CF(0, 0.42, 0), HERBE, M.Grass, "tube")
end
function OBJETS.AbriFoin(q)
	for i, p in { { -2.6, 0.8, -1.4 }, { 1, 0.8, -1.5 }, { -0.8, 2.4, -1.5 } } do
		poser(q, V(3.4, 1.6, 2), CF(p[1], p[2], p[3]) * A(0, i * 0.1, 0), rgb(226, 178, 96), M.Grass)
	end
	poser(q, V(4.6, 1, 1.6), CF(2.2, 1.1, 1.9), BOIS, M.WoodPlanks)
end
function OBJETS.Pont(q)
	poser(q, V(24, 0.4, 7.4), CF(0, 2.6, 0), BOIS, M.WoodPlanks)
	for _, s in { -1, 1 } do
		rambarde(q, CF(0, 2.8, s * 3.6), 24, 2.4, LAQUE)
	end
end

function OBJETS.Pin(q, a)
	local h = 15 + a() * 6
	poser(q, V(1.3, h * 0.6, 1.3), CF(0, h * 0.28, 0), TRONC, M.Wood, "tube")
	for i = 0, 3 do
		poser(q, V(11 - i * 2.5, h * 0.3, 11 - i * 2.5), CF(0, h * (0.36 + i * 0.18), 0), rgb(58, 110, 78):Lerp(rgb(104, 152, 84), i / 3), M.LeafyGrass, "rond")
	end
end
function OBJETS.Erable(q, a)
	local h = 14 + a() * 5
	branche(q, V(0, -0.5, 0), V(0.4, h * 0.55, 0), 1.3)
	boules(q, { { 0, h * 0.8, 0, h * 0.62, h * 0.44 }, { h * 0.26, h * 0.62, 0.6, h * 0.44, h * 0.32 }, { -h * 0.26, h * 0.64, -0.6, h * 0.44, h * 0.32 }, { 0, h * 0.62, h * 0.24, h * 0.4, h * 0.28 } },
		{ rgb(232, 104, 58), rgb(246, 150, 66), rgb(212, 76, 60) }, M.LeafyGrass)
end

RunService.Heartbeat:Connect(function()
	local t = os.clock()
	local camera = workspace.CurrentCamera.CFrame.Position
	for _, c in chutes do
		if (c.origine.Position - camera).Magnitude > 640 then
			continue
		end
		for i, f in c.phase do
			local u = (t * f.v + f.t) % 1
			local marche = math.min(2, math.floor(u * 3)) -- suit les trois ressauts
			c.cadres[i] = c.origine * CF(f.x, c.h * (1 - u) - 3 * c.e, (-2.6 + marche * 3) * c.e)
		end
		workspace:BulkMoveTo(c.pieces, c.cadres, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)

---------------------------------------------------------------- pose
-- Rend la main au moteur toutes les 40 ms de travail : pas de gel, et le village se pose vite derrière l'écran de chargement.
local dernierSouffle = os.clock()
local function souffler()
	if os.clock() - dernierSouffle > 0.04 then
		task.wait()
		dernierSouffle = os.clock()
	end
end
local dossier = Instance.new("Folder")
dossier.Name = "Ville"
local compte = 0
local function objet(nom: string, cf: CFrame, e: number, parent: Instance?, loin: boolean?) -- loin : sans ses plots, trop petits pour être vus
	local f = OBJETS[nom]
	local sculpte = Maillages.modele("v-" .. nom)
	if not f and not sculpte then
		return nil
	end
	compte += 1
	local m = Instance.new("Model")
	m.Name = nom
	local q = { parent = m, origine = cf, pieces = {}, e = e }
	if sculpte then
		sculpter(q, nom, CF(), Vector3.one * e, compte)
	else
		f(q, hasard(compte * 7 + 3), compte)
	end
	if loin then
		for _, o in q.pieces do
			if o.Name == "plots" then
				o:Destroy()
			end
		end
	end
	m.Parent = parent or dossier
	if compte % 6 == 0 then
		souffler()
	end
	return m
end
Ville.objet = objet
function Ville.mobile(nom: string, e: number, parent: Instance): Instance?
	mobile = true
	local m = objet(nom, CFrame.identity, e, parent, true)
	mobile = false
	return m
end

-- Rue pavée : carrés de pierres raccordés et bordures. r : { x1, z1, x2, z2 } dans le repère base ; passages : rues qui coupent les bordures.
function Ville.paver(parent: Instance, base: CFrame, r: { number }, passages: { { number } }, carreau: number?)
	local T = carreau or 12
	local q = { parent = parent, origine = base, pieces = {}, e = 1 }
	local l, p = r[3] - r[1], r[4] - r[2]
	local long = l > p -- la rue va le long de x
	local travers = math.max(1, math.round(math.min(l, p) / T))
	local pas = math.min(l, p) / travers
	local nx, nz = if long then math.round(l / pas) else travers, if long then travers else math.round(p / pas)
	for i = 0, nx - 1 do
		for k = 0, nz - 1 do
			local cf, t = CF(r[1] + (i + 0.5) * l / nx, 0, r[2] + (k + 0.5) * p / nz), V(l / nx / 12, 1, p / nz / 12)
			if not sculpter(q, ({ "PaveA", "PaveB", "PaveC" })[(i * 5 + k * 7 + i // 3) % 3 + 1], cf, t, i) then
				poser(q, V(l / nx, 0.2, p / nz), cf, if (i + k) % 2 == 0 then rgb(204, 190, 170) else rgb(192, 176, 162), M.Cobblestone)
			end
		end
	end
	for _, s in { 1, 2 } do -- les deux longs côtés, sauf là où une autre rue arrive
		local fixe = if long then r[s * 2] else r[s * 2 - 1]
		local bouts = { { if long then r[1] else r[2], if long then r[3] else r[4] } }
		for _, o in passages do
			local a, b = if long then o[2] else o[1], if long then o[4] else o[3]
			if o ~= r and a - 0.6 < fixe and fixe < b + 0.6 then
				local d, f = if long then o[1] else o[2], if long then o[3] else o[4]
				local reste = {}
				for _, t in bouts do
					if f <= t[1] or d >= t[2] then
						table.insert(reste, t)
					else
						if d - t[1] > 1 then
							table.insert(reste, { t[1], d })
						end
						if t[2] - f > 1 then
							table.insert(reste, { f, t[2] })
						end
					end
				end
				bouts = reste
			end
		end
		for _, t in bouts do
			local n = math.max(1, math.round((t[2] - t[1]) / T))
			local e = (t[2] - t[1]) / n
			for i = 0, n - 1 do
				local c = t[1] + (i + 0.5) * e
				local cf = if long then CF(c, 0, fixe) else CF(fixe, 0, c) * A(0, PI / 2, 0)
				if not sculpter(q, "Bordure", cf, V(e / 12, T / 12, T / 12), i) then
					poser(q, V(e, 0.6, 0.9), cf, PIERRE, M.Slate)
				end
			end
		end
	end
	for _, o in q.pieces do
		o.CastShadow = false
	end
end

-- Sol : herbe partout, terre claire sous les rues.
local function sols(parent: Instance)
	local terre = workspace.Carte:FindFirstChild("Terre", true)
	if terre then
		terre.Transparency = 1
	end
	local q = { parent = parent, origine = CFrame.identity, pieces = {}, e = 1 }
	for _, z in { -1700, 0, 1000 } do
		poser(q, V(2000, 2, if z == 0 then 1000 else if z < 0 then 2400 else 1000), CF(0, -0.75, z), HERBE, M.Grass)
	end
	Plaques.fond(0.25, HERBE)
	local function rue(x: number, z: number, l: number, p: number, couleur: Color3?, mat: Enum.Material?, y: number?)
		local h = (y or 0.5) - 0.2 -- la terre reste sous les pavés : on marche à 0,5, au ras des pavés
		Plaques.zone(x - l / 2, z - p / 2, x + l / 2, z + p / 2, h, couleur or TERRE)
		poser(q, V(l, 0.5, p), CF(x, h - 0.25, z), couleur or TERRE, mat or M.Ground)
	end
	rue(0, 146, 46, 220)
	rue(0, -160, 26, 230)
	local R = Config.Z_TORII -- tout ce qui touche à la ligne de lancement se place par rapport aux toriis
	rue(0, R + 29, 700, 62, nil, nil, 0.48)
	rue(0, -103, 700, 26, nil, nil, 0.47)
	rue(0, 4, 160, 26, nil, nil, 0.49)
	poser(q, V(112, 0.5, 112), CF(0, 0.05, 0), TERRE, M.Ground, "tube")
	Plaques.zone(-56, -56, 56, 56, 0.3, TERRE, true)
	Plaques.zone(-45, -45, 45, 45, 0.5, nil, true)
	-- place ronde à trois marches
	local creux = if Maillages.modele("v-PlaceRonde") then 0.22 else 0 -- sous les dalles sculptées
	for i, m in { { 44.6, 0.61 }, { 38, 1.28 }, { 31, 1.95 } } do
		poser(q, V((m[1] - creux) * 2, m[2], (m[1] - creux) * 2), CF(0, 0.5 + m[2] / 2 - creux, 0), if i % 2 == 1 then PIERRE else rgb(196, 156, 144), M.Cobblestone, "tube")
	end
	poser(q, V(17, 0.5, 17), CF(0, 2.5 + creux, 0), rgb(120, 74, 58), M.Ground, "tube")
	-- rues pavées : { x1, z1, x2, z2 }
	local rues = {
		{ -11, 46, 11, 250 }, -- grand-rue du marché
		{ -7, -92, 7, -45 }, { -7, R + 59, 7, -114 }, -- place, puis toriis
		{ -345, -114, 345, -92 }, -- devant les portails des abris
		{ -62, -1, -44, 13 }, { 44, -3, 63, 11 }, -- boutique, salle VIP
	}
	local TX, T = Config.TORIIS, 12.7 * Config.ECHELLE_BASE -- entre les tatamis des toriis
	for i = 0, #TX do
		table.insert(rues, { if i == 0 then -345 else TX[i] + T, R + 41, if i == #TX then 345 else TX[i + 1] - T, R + 59 })
	end
	for _, x in TX do -- le chemin guidé, de l'enclos à la ligne de lancement (portes et flèches : client/Enclos)
		table.insert(rues, { x - 8, R + 62, x + 8, R + Config.CHEMIN + 2 })
	end
	local passages = table.clone(rues)
	for _, x in TX do -- les allées des abris coupent les bordures
		table.insert(passages, { x - 9, R + Config.CHEMIN - 2, x + 9, -113 })
		table.insert(passages, { x - 26, R + 40, x + 26, R + 60 })
	end
	for _, x in TX do -- sous les tatamis et les toriis : rien
		Plaques.zone(x - 25, R + 6, x + 25, R + 56, 0.5, nil)
		Plaques.zone(x - 29, R - 8, x + 29, R + 7, 0.5, nil)
	end
	for _, r in rues do
		Plaques.zone(r[1] - 0.5, r[2] - 0.5, r[3] + 0.5, r[4] + 0.5, 0.5, nil)
		Ville.paver(parent, CF(0, 0.32, 0), r, passages, if r[2] < -90 then 16 else 12)
	end
end

-- La zone de lancer : une avenue de cérémonie entre le torii du joueur et le premier biome.
-- Du milieu vers les bords : dalles, pelouse fleurie et cerisiers, canal, maisons, puis pagodes et bois.
local FLEURS = { rgb(255, 120, 160), rgb(255, 200, 70), rgb(214, 110, 240), rgb(255, 140, 60), rgb(120, 170, 255) }
local LARGE = 15 -- demi-largeur des dalles
local function zoneDeLancer(base: CFrame, parent: Instance)
	local L, y = Config.DEPART_COULOIR, -0.4
	local a = hasard(77)
	local q = { parent = parent, origine = base, pieces = {}, e = 1 }
	local function pose(nom: string, x: number, z: number, cap: number, e: number, ombre: boolean?)
		local m = objet(nom, base * CF(x, y, z) * A(0, cap, 0), e, parent)
		if m and ombre == false then
			for _, o in m:GetDescendants() do
				if o:IsA("BasePart") then
					o.CastShadow = false
				end
			end
			Fluidite.detail(m)
		end
	end
	poser(q, V(LARGE * 2 + 5, 1, L), CF(0, y - 0.4, -L / 2 - 2), TERRE, M.Ground)
	local function lisse(x: number, l: number, z1: number, z2: number, haut: number?, couleur: Color3?)
		Plaques.zone(base.X + x - l / 2, base.Z + z1, base.X + x + l / 2, base.Z + z2, base.Y + (haut or 0), couleur)
	end
	lisse(0, LARGE * 2 + 5, -L - 2, 0)
	lisse(0, 62, -28, -2)
	Ville.paver(parent, base * CF(0, y + 0.1, 0), { -LARGE, -L - 2, LARGE, -14 }, {}, 15)
	-- esplanade de départ : estrade de pierre, liseré rouge, lions et braseros
	poser(q, V(62, 0.5, 26), CF(0, y - 0.05, -15), PIERRE2, M.Slate)
	poser(q, V(60, 0.16, 24), CF(0, y + 0.26, -15), PIERRE, M.Cobblestone)
	poser(q, V(60, 0.1, 1.1), CF(0, y + 0.36, -26), LAQUE, M.Wood)
	poser(q, V(LARGE * 2, 0.1, 0.5), CF(0, y + 0.36, -24.4), rgb(246, 190, 70), M.Wood)
	for _, s in { -1, 1 } do
		pose(if s < 0 then "LionA" else "LionB", s * 24, -20, 0, 2.2)
		pose("Brasero", s * 17.5, -23, 0, 1.7)
		pose("Banniere", s * 30, -8, 0, 1.9)
		pose("Bonsai", s * 28, -31, s, 1.5)
	end
	for _, s in { -1, 1 } do
		-- canal : berges de pierre, eau, roseaux, nénuphars
		local canal, l = s * 41, 11
		lisse(canal, l + 3, -L + 3, -31)
		poser(q, V(l, 0.5, L - 34), CF(canal, y - 0.12, -L / 2 - 14), rgb(58, 158, 192), M.Glass).Transparency = 0.06
		for _, t in { -1, 1 } do
			poser(q, V(1.7, 1, L - 34), CF(canal + t * (l / 2 + 0.6), y + 0.15, -L / 2 - 14), PIERRE:Lerp(PIERRE2, 0.4), M.Slate)
		end
		for i = 0, 13 do
			local z = -40 - i * (L - 52) / 14 - a() * 8
			pose("Roseaux", canal + (if i % 2 == 0 then 4.6 else -4.6), z, a() * 6, 0.8 + a() * 0.4, false)
			if i % 2 == 0 then
				for k = 0, 2 do
					local f = CF(canal + (a() - 0.5) * 7, y + 0.18, z - 6 - k * 3)
					poser(q, V(2.2 + a(), 0.12, 2.2 + a()), f, rgb(84, 160, 84), nil, "tube").CastShadow = false
					if k == 1 then
						poser(q, V(0.9, 0.6, 0.9), f + V(0.3, 0.3, 0), FLEURS[1], nil, "rond").CastShadow = false
					end
				end
			end
		end
		-- pelouse : cerisiers et érables, lanternes, haies, massifs de fleurs
		local n = math.floor((L - 50) / 30)
		for i = 0, n - 1 do
			local z = -48 - i * 30
			pose(({ "SakuraA", "Erable", "SakuraC" })[(i + (if s > 0 then 1 else 0)) % 3 + 1], s * 28, z, a() * 6, ({ 0.95, 1.1, 1.35 })[(i + (if s > 0 then 1 else 0)) % 3 + 1])
			pose("LanternePierre", s * 19, z - 15, 0, 1.5)
			if i % 2 == 0 then
				pose("Banniere", s * 18.4, z, 0, 1.6)
			end
			for k = 0, 2 do
				pose("Buisson", s * (32.5 - k % 2 * 1.4), z - 9 - k * 5, a() * 6, 1.1 + a() * 0.4, false)
			end
			pose("HerbeTouffe", s * (22 + a() * 5), z - 6, a() * 6, 1.1, false)
			pose("HerbeTouffe", s * (22 + a() * 9), z - 21, a() * 6, 1.3, false)
			pose("RocherC", s * (24 + a() * 4), z - 12, a() * 6, 1.4, false)
			for k = 0, 9 do -- fleurs le long des dalles
				local h = 0.7 + a() * 0.7
				local f = CF(s * (17.6 + a() * 3), y, z + 11 - k * 2.6 + a())
				poser(q, V(0.16, h, 0.16), f * CF(0, h / 2, 0), HERBE2, M.Grass).CastShadow = false
				local tete, c = f * CF(0, h, 0) * A(0, a() * 3, 0), FLEURS[(i + k // 4) % #FLEURS + 1]
				poser(q, V(0.5, 0.3, 0.5), tete, c:Lerp(NOIR, 0.2), nil).CastShadow = false -- tulipe
				poser(q, V(0.78, 0.5, 0.78), tete * CF(0, 0.38, 0), c, nil).CastShadow = false
			end
		end
		for i = 0, 2 do -- petits ponts rouges sur le canal
			pose("Pont", s * 41, -78 - i * 74, 0, 0.78)
		end
		-- maisons derrière le canal, avec leurs lampions et leurs étals
		local m = math.floor((L - 60) / 40)
		for i = 0, m - 1 do
			local z = -58 - i * 40
			pose(if (i + (if s > 0 then 1 else 0)) % 2 == 0 then "MaisonB" else "MaisonA", s * 68, z, -s * PI / 2, 1.4)
			pose("LanternePapier", s * 50.5, z + 19, if s > 0 then PI else 0, 1.4)
			if i % 2 == 0 then
				pose(({ "EtalA", "EtalB", "EtalC" })[i // 2 % 3 + 1], s * 51.5, z - 20, -s * PI / 2, 1)
			else
				pose("Bambous", s * 53, z - 20, PI / 2, 1.1)
			end
			pose(({ "SakuraA", "Pin", "Erable", "SakuraB" })[i % 4 + 1], s * (90 + a() * 8), z - 19, a() * 6, 1.7 + a() * 0.5)
			pose("Pin", s * (104 + a() * 12), z + a() * 12, a() * 6, 2 + a() * 0.7)
		end
		pose("Pagode", s * 104, -L + 62, 0.4 * s, 1.5)
		pose("Pagode", s * 118, -L * 0.36, -0.3 * s, 1.15)
		-- le bout de l'avenue : la nature reprend la place
		for i = 0, 5 do
			pose(({ "RocherA", "RocherB", "Buisson" })[i % 3 + 1], s * (20 + i * 6.5), -L + 9 + a() * 8, a() * 6, 1.4 + a() * 0.7)
			pose("SakuraA", s * (26 + i * 13), -L + 22 + a() * 6, a() * 6, if i == 0 then 1.1 else 1.5 + a() * 0.4)
		end
	end
	for i = 0, math.floor((L - 40) / 34) - 1 do -- guirlandes tendues d'un arbre à l'autre
		local z = -46 - i * 34 -- hautes, entre deux mâts : le poing géant et la caméra passent dessous
		objet("Guirlande", base * CF(0, 37, z), 1.6, parent)
		for _, s in { -1, 1 } do
			poser(q, V(1.1, 38.5, 1.1), CF(s * 31.4, y + 19, z), LAQUE, M.Wood, "tube")
			poser(q, V(1.7, 1.3, 1.7), CF(s * 31.4, y + 38.6, z), rgb(240, 184, 78), M.Wood, "rond")
			poser(q, V(1.9, 2.4, 1.9), CF(s * 31.4, y + 1.2, z), BOIS3, M.Wood, "tube")
		end
	end
	-- distances peintes sur les dalles : la première borne du voyage
	for i = 1, math.floor(L / 50) do
		local z = -i * 50
		poser(q, V(LARGE * 2, 0.08, 0.8), CF(0, y + 0.42, z), rgb(246, 190, 70), nil).CastShadow = false
		for _, s in { -1, 1 } do
			local borne = poser(q, V(2.4, 5, 2.4), CF(s * (LARGE + 1.4), y + 2.5, z), LAQUE, M.Wood)
			poser(q, V(3, 0.6, 3), CF(s * (LARGE + 1.4), y + 5.2, z), rgb(246, 190, 70), M.Wood)
			local g = Instance.new("SurfaceGui")
			g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.MaxDistance = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 30, 0.3, 200
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency, t.Size, t.Font, t.TextScaled = 1, UDim2.fromScale(1, 1), Enum.Font.FredokaOne, true
			t.Text, t.TextColor3 = `{i * 50}\nM`, rgb(255, 214, 90)
			t.Parent = g
			g.Parent = borne
		end
	end
	objet("ToriiGeant", base * CF(0, y, -L + 14), 2, parent)
end

-- Relief autour de tout : pitons, montagnes enneigées, cascades, forêt, rivière.
local function relief(base: CFrame, parent: Instance)
	local bx = base.X
	local a = hasard(41)
	local debut = base.Z - Config.DEPART_COULOIR -- premier biome
	local BORD = Config.LARGEUR_COULOIR / 2
	local function geants(x: number, z: number, marge: number): boolean -- la place de l'oni et de la tortue (client/Geants)
		return math.abs(x) > 408 - marge and math.abs(x) < 610 + marge and z > -350 - marge and z < 10 + marge
	end
	local function libre(x: number, z: number, marge: number): boolean -- ni dans le village, ni dans la zone de lancer, ni dans le couloir
		return not geants(x, z, marge) and not (math.abs(x) < 362 + marge and z > Config.Z_TORII - 46 - marge and z < 266 + marge) and not (z < Config.Z_TORII + 10 and math.abs(x - bx) < 128 + marge)
	end
	-- cascades : deux de part et d'autre de la zone de lancer, les autres face au village
	for _, c in { { bx - 186, debut + 40, 0.34, 2.7 }, { bx + 186, debut + 40, -0.34, 2.7 }, { -452, 110, PI / 2, 2 }, { 452, 150, -PI / 2, 2 }, { -120, 372, PI, 1.7 }, { 150, 380, PI, 1.4 }, { bx - 168, debut - 560, PI / 2, 1.8 }, { bx + 168, debut - 1050, -PI / 2, 1.8 } } do
		local m = Instance.new("Model")
		m.Name = "Cascade"
		table.insert(Ville.cascades, V(c[1], 12, c[2]))
		cascade({ parent = m, origine = CF(c[1], 0.4, c[2]) * A(0, c[3], 0), pieces = {}, e = c[4] }, a, 34, 62)
		m.Parent = parent
		souffler()
	end
	-- rivières qui longent le village
	local q = { parent = parent, origine = CFrame.identity, pieces = {}, e = 1 }
	for _, s in { -1, 1 } do
		for i = -2, 9 do
			local z = -280 + i * 62
			local x = s * (386 + math.sin(i * 1.3) * 8)
			poser(q, V(27, 0.8, 66), CF(x, 0.3, z) * A(0, s * math.cos(i * 1.3) * 0.16, 0), rgb(74, 176, 204), M.Glass).Transparency = 0.08
			for _, t in { -1, 1 } do
				local bord = CF(x + t * 15, 0, z + (a() - 0.5) * 44) * A(0, a() * 6, 0)
				if not sculpter(q, "RocherC", bord, V(2.6, 2.2, 2.9), i) then
					poser(q, V(7, 3.4, 7), bord + V(0, 0.5, 0), PIERRE2, M.Slate, "rond")
				end
			end
		end
	end
	-- montagnes : une couronne proche, une seconde plus haute derrière, et de chaque côté du couloir
	local places = {}
	for i = -1, 6 do
		for _, s in { -1, 1 } do
			table.insert(places, { s * (520 + i % 2 * 50), -270 + i * 112, 1.6 + a() * 0.7 })
		end
	end
	for i = -4, 4 do
		table.insert(places, { i * 126, 480 + math.abs(i) % 2 * 44, 1.4 + a() * 0.7 })
		table.insert(places, { bx + (if i < 0 then -1 else 1) * (290 + math.abs(i) * 92), debut - 20 - math.abs(i) % 2 * 90, 1.6 + a() * 0.7 })
	end
	for i = 0, 14 do
		for _, s in { -1, 1 } do
			table.insert(places, { bx + s * (212 + i % 2 * 36), debut - 150 - i * 122, 1.3 + a() * 0.8 })
		end
	end
	for i, p in places do
		if geants(p[1], p[2], 14) then
			p[1] += math.sign(p[1]) * 170 -- la montagne recule derrière le géant
		end
		if libre(p[1], p[2], 36) then
			objet(if i % 4 == 0 then "MontagneB" else "MontagneA", CF(p[1], 0, p[2]) * A(0, a() * 6, 0), p[3], parent)
		end
	end
	-- forêt autour du village
	local nb = 0
	local genres = { "Pin", "SakuraA", "Erable", "Pin", "SakuraC", "SakuraB", "Erable" }
	for _ = 1, 900 do
		if nb >= 150 then
			break
		end
		local x, z = (a() - 0.5) * 1000, 420 - a() * 1060
		if libre(x, z, 8) and math.abs(math.abs(x) - 386) > 26 and math.abs(x - bx) > 150 then
			nb += 1
			objet(genres[nb % #genres + 1], CF(x, 0.2, z) * A(0, a() * 6, 0), 1.6 + a() * 1.1, parent, true)
		end
	end
	-- bosquets dans les prés du village, loin des bâtiments ; leurs troncs arrêtent le joueur
	local nb2 = 0
	local occupes = {}
	for _, o in Plan.objets do
		if o[1] ~= "SolTerre" and o[1] ~= "Ciel" and o[3] < 20 then
			table.insert(occupes, V(o[2], 0, o[4]))
		end
	end
	for _ = 1, 900 do
		if nb2 >= 130 then
			break
		end
		local p = V((a() - 0.5) * 684, 0, -76 + a() * 320)
		local gene = math.abs(p.X) < 40 or (math.abs(p.X) < 90 and math.abs(p.Z - 4) < 24)
		for _, o in occupes do
			if gene then
				break
			end
			gene = (o - p).Magnitude < 24
		end
		if not gene then
			nb2 += 1
			table.insert(occupes, p + V(0, 0, 9)) -- le suivant ne pousse pas dedans
			local m = objet(genres[nb2 % #genres + 1], CF(p.X, 0.3, p.Z) * A(0, a() * 6, 0), 1.15 + a() * 0.75, parent)
			local tronc = m and m:FindFirstChildWhichIsA("BasePart")
			if tronc then
				tronc.CanCollide = true
			end
			for k = 1, 3 do
				local t = k * 2.1 + a()
				local petit = objet(({ "Buisson", "HerbeTouffe", "RocherC", "Buisson", "Roseaux" })[(nb2 + k) % 5 + 1], CF(p.X + math.cos(t) * (6 + a() * 5), 0.3, p.Z + math.sin(t) * (6 + a() * 5)) * A(0, t, 0), 1.2 + a() * 0.7, parent)
				if petit then
					Fluidite.detail(petit)
				end
				for _, o in if petit then petit:GetChildren() else {} do
					if o:IsA("BasePart") then
						o.CastShadow = false
					end
				end
			end
		end
	end
	for i = 0, 51 do -- lisière en haut des falaises du couloir
		local s = if i % 2 == 0 then 1 else -1
		objet(genres[i % #genres + 1], CF(bx + s * (BORD + 38 + a() * 34), 0.2, debut - 30 - i * 34) * A(0, a() * 6, 0), 2.4 + a() * 1.4, parent)
	end
end

-- base : torii du joueur. surCiel : reçoit le ciel à faire suivre, s'il est dessiné ici.
function Ville.construire(base: CFrame, surCiel: (Model) -> ())
	dossier.Parent = workspace
	local rue = Instance.new("Model")
	rue.Name = "ZoneDeLancer"
	rue.Parent = dossier
	zoneDeLancer(base, rue)
	sols(dossier)
	if not Lumiere.ciel(dossier) then
		surCiel(ciel(dossier))
	end
	local village = Instance.new("Model")
	village.Name = "Village"
	village.Parent = dossier
	for _, o in Plan.objets do
		local cf = CF(o[2], o[3], o[4]) * A(0, math.rad(o[5]), 0)
		local l = base:PointToObjectSpace(cf.Position)
		if o[1] == "Soleil" then
			objet("Soleil", base * CF(-60, 0, -Config.DEPART_COULOIR - Config.LONGUEUR_BIOME * 10 - 60), 1)
		elseif not (l.Z < -6 and math.abs(l.X) < 150) or o[1] == "Torii" or o[1] == "Socle" or o[1]:find("^Nuage") then
			if o[1]:find("^Petales") and o[3] < 1 then
				cf += V(0, 0.14, 0) -- au-dessus des pavés
			end
			objet(o[1], cf, o[6], if o[1]:find("^Montagne") or o[1]:find("^Nuage") or o[1] == "Fuji" then dossier else village)
		end
	end
	relief(base, dossier)
	Ville.finie = true
end

return Ville
