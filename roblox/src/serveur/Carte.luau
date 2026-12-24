-- Ce que le serveur sait du village : le sol, les limites et les collisions, d'après Partage.Plan. Chaque joueur le dessine (client/Ville).
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Config = require(Partage.Config)
local Plan = require(Partage.Plan)

local TERRE = Color3.fromRGB(176, 104, 66)
local SOL = 0.5 -- hauteur du dessus du sol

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
	invisible(parent, "Sol", CFrame.new(0, SOL - 2, -100), Vector3.new(800, 4, 880))
	for _, m in { { 352, -83, 2, 680 }, { -352, -83, 2, 680 }, { 0, Config.Z_TORII - 42, 706, 2 }, { 0, 256, 706, 2 } } do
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
	local murets = Instance.new("Folder")
	murets.Name = "Collisions"
	soleil()
	limites(murets)

	collisions(murets)
	murets.Parent = carte
	carte:SetAttribute("Prete", true)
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
