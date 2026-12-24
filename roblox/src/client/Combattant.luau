-- Le combattant sculpté dans Blender, posé sur le corps R15 du joueur : chaque membre porte ses pièces, donc toutes les
-- animations restent les mêmes. Si les maillages manquent, le joueur garde son avatar.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Partage").Config)
local Maillages = require(script.Parent.Maillages)

local V = Vector3.new
-- tailles des membres pour lesquelles le combattant est sculpté (outils/sculpture/combattant.py)
local TAILLES: { [string]: Vector3 } = { UpperTorso = V(2, 1.6, 1), LowerTorso = V(2, 0.4, 1), Head = V(1.2, 1.2, 1.2) }
for _, cote in { "Right", "Left" } do
	TAILLES[cote .. "UpperArm"], TAILLES[cote .. "LowerArm"], TAILLES[cote .. "Hand"] = V(1, 1.169, 1), V(1, 1.052, 1), V(1, 0.3, 1)
	TAILLES[cote .. "UpperLeg"], TAILLES[cote .. "LowerLeg"], TAILLES[cote .. "Foot"] = V(1, 1.217, 1), V(1, 1.193, 1), V(1, 0.3, 1)
end

local Combattant = {}

-- Pose les pièces sur des membres déjà placés. pose(piece, membre, decalage) règle la position. Renvoie false sans maillage.
function Combattant.construire(membres: { [string]: BasePart }, parent: Instance, pose: (BasePart, BasePart, CFrame) -> ()): boolean
	local modele = Maillages.modele("combattant")
	if not modele then
		return false
	end
	for _, g in modele do
		local membre = membres[g.nom]
		if membre then
			local e = membre.Size / TAILLES[g.nom]
			if g.nom == "Head" then -- une tête reste ronde
				local m = (e.X + e.Y + e.Z) / 3
				e = V(m, m, m)
			end
			local p = g.piece:Clone()
			p.Size = g.piece.Size * e
			p.Massless = true
			pose(p, membre, CFrame.new(g.cadre.Position * e))
			p.Parent = parent
		end
	end
	return true
end

local function habiller(personnage: Model)
	local ancien = personnage:FindFirstChild("Combattant")
	if ancien then
		ancien:Destroy()
	end
	local membres = {}
	for nom in TAILLES do
		local m = personnage:FindFirstChild(nom)
		if m and m:IsA("BasePart") then
			membres[nom] = m
		end
	end
	local dossier = Instance.new("Model")
	dossier.Name = "Combattant"
	local fait = Combattant.construire(membres, dossier, function(p, membre, decalage)
		p.Anchored = false
		p.CFrame = membre.CFrame * decalage
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0 = membre, p, decalage
		w.Parent = p
	end)
	if not fait then
		return
	end
	dossier.Parent = personnage
	for _, o in personnage:GetDescendants() do -- l'avatar d'origine (corps, visage, accessoires) devient invisible
		if o:IsDescendantOf(dossier) or o:FindFirstAncestor("Gants") then
			continue
		elseif o:IsA("BasePart") or o:IsA("Decal") then
			o.Transparency = 1
		end
	end
end

function Combattant.demarrer()
	if not Config.COMBATTANT or not Maillages.modele("combattant") then
		return
	end
	local function suivre(joueur: Player)
		local prevu = false
		local function maj()
			if prevu then
				return
			end
			prevu = true -- plusieurs pièces arrivent ensemble : un seul habillage
			task.defer(function()
				prevu = false
				if joueur.Character then
					habiller(joueur.Character)
				end
			end)
		end
		joueur.CharacterAppearanceLoaded:Connect(maj)
		joueur.CharacterAdded:Connect(function(p)
			p:WaitForChild("Head", 10)
			maj()
			p.ChildAdded:Connect(function(o)
				if o:IsA("Accessory") then
					maj()
				end
			end)
		end)
		maj()
	end
	Players.PlayerAdded:Connect(suivre)
	for _, j in Players:GetPlayers() do
		suivre(j)
	end
end

return Combattant
