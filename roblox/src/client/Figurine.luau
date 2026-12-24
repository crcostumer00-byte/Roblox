-- Petit combattant R15 pour les vitrines de la boutique : il rejoue les vraies attaques (Partage/Attaques).
-- Mêmes attaches que outils/attaques/squelette.py.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Attaques = require(Partage.Attaques)
local C = require(Partage.Config).COULEURS
local Combattant = require(script.Parent.Combattant)
local Gants = require(script.Parent.Gants)

local V = Vector3.new
local PEAU, VESTE, KIMONO = Color3.fromRGB(240, 180, 138), Color3.fromRGB(255, 250, 240), Color3.fromRGB(75, 74, 168)

local ATTACHES: { [string]: { any } } = {
	Root = { "HumanoidRootPart", "LowerTorso", V(0, -1, 0), V(0, -0.2, 0) },
	Waist = { "LowerTorso", "UpperTorso", V(0, 0.2, 0), V(0, -0.8, 0) },
	Neck = { "UpperTorso", "Head", V(0, 0.8, 0), V(0, -0.6, 0) },
}
local PIECES: { [string]: { any } } = {
	UpperTorso = { V(2, 1.6, 1), VESTE }, LowerTorso = { V(2, 0.4, 1), C.rouge }, Head = { V(1.2, 1.2, 1.2), PEAU },
}
for cote, s in { Right = 1, Left = -1 } do
	ATTACHES[cote .. "Shoulder"] = { "UpperTorso", cote .. "UpperArm", V(s, 0.563, 0), V(-0.5 * s, 0.394, 0) }
	ATTACHES[cote .. "Elbow"] = { cote .. "UpperArm", cote .. "LowerArm", V(0, -0.334, 0), V(0, 0.259, 0) }
	ATTACHES[cote .. "Wrist"] = { cote .. "LowerArm", cote .. "Hand", V(0, -0.526, 0), V(0, 0.15, 0) }
	ATTACHES[cote .. "Hip"] = { "LowerTorso", cote .. "UpperLeg", V(0.5 * s, -0.2, 0), V(0, 0.421, 0) }
	ATTACHES[cote .. "Knee"] = { cote .. "UpperLeg", cote .. "LowerLeg", V(0, -0.401, 0), V(0, 0.379, 0) }
	ATTACHES[cote .. "Ankle"] = { cote .. "LowerLeg", cote .. "Foot", V(0, -0.596, 0), V(0, 0.102, 0) }
	PIECES[cote .. "UpperArm"] = { V(1, 1.169, 1), VESTE }
	PIECES[cote .. "LowerArm"] = { V(1, 1.052, 1), PEAU }
	PIECES[cote .. "Hand"] = { V(1, 0.3, 1), PEAU }
	PIECES[cote .. "UpperLeg"] = { V(1, 1.217, 1), KIMONO }
	PIECES[cote .. "LowerLeg"] = { V(1, 1.193, 1), KIMONO }
	PIECES[cote .. "Foot"] = { V(1, 0.3, 1), C.encre }
end

local Figurine = {}

local function piece(taille: Vector3, couleur: Color3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Size, p.Color, p.Material, p.Anchored = taille, couleur, Enum.Material.SmoothPlastic, true
	p.Parent = parent
	return p
end

function Figurine.nouvelle(vitrine: ViewportFrame)
	local corps = {}
	for nom, d in PIECES do
		corps[nom] = piece(d[1], d[2], vitrine)
		corps[nom].Name = nom
	end
	local bandeau, cheveux = piece(V(1.26, 0.2, 1.26), C.rouge, vitrine), piece(V(1.3, 0.5, 1.3), C.encre, vitrine)
	local habits = {}
	if Combattant.construire(corps, vitrine, function(p, membre, decalage)
		table.insert(habits, { piece = p, membre = membre.Name, decalage = decalage })
	end) then
		bandeau.Transparency, cheveux.Transparency = 1, 1
		for _, p in corps do
			p.Transparency = 1
		end
	end
	local f = { vitrine = vitrine, gants = {}, habits = habits, corps = corps, bandeau = bandeau, cheveux = cheveux }
	return setmetatable(f, { __index = Figurine })
end

-- La figurine porte les mêmes gants que le joueur (nil : mains nues).
function Figurine.habiller(self, gant)
	for _, g in self.gants do
		g.piece:Destroy()
	end
	table.clear(self.gants)
	if gant then
		for _, cote in { "Right", "Left" } do
			Gants.construire(gant, self.corps[cote .. "Hand"], self.corps[cote .. "LowerArm"], self.vitrine, function(p, membre, decalage)
				p.Anchored = true
				table.insert(self.gants, { piece = p, membre = membre.Name, decalage = decalage })
			end)
		end
	end
end

-- Place le corps comme à l'instant t de l'attaque. Renvoie la position du bassin (pour la caméra).
function Figurine.poser(self, nom: string, t: number): Vector3
	local images = Attaques.attaques[nom].images
	local x = math.clamp(t * Attaques.ips, 0, #images - 1)
	local i = math.floor(x)
	local a, b = images[i + 1], images[math.min(i + 2, #images)]
	local cadres: { [string]: CFrame } = { HumanoidRootPart = CFrame.new(0, 3, 0) }
	for k, articulation in Attaques.articulations do
		local o = 3 + (k - 1) * 4
		local rotation = CFrame.new(0, 0, 0, a[o + 1], a[o + 2], a[o + 3], a[o + 4]):Lerp(CFrame.new(0, 0, 0, b[o + 1], b[o + 2], b[o + 3], b[o + 4]), x - i)
		if articulation == "Root" then
			rotation = CFrame.new(V(a[1], a[2], a[3]):Lerp(V(b[1], b[2], b[3]), x - i)) * rotation
		end
		local d = ATTACHES[articulation]
		cadres[d[2]] = cadres[d[1]] * CFrame.new(d[3]) * rotation * CFrame.new(-d[4])
	end
	for n, p in self.corps do
		p.CFrame = cadres[n]
	end
	self.bandeau.CFrame = cadres.Head * CFrame.new(0, 0.26, 0)
	self.cheveux.CFrame = cadres.Head * CFrame.new(0, 0.56, 0.04)
	for _, h in self.habits do
		h.piece.CFrame = cadres[h.membre] * h.decalage
	end
	for _, g in self.gants do
		g.piece.CFrame = cadres[g.membre] * g.decalage
	end
	return cadres.LowerTorso.Position
end

return Figurine
