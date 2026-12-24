-- Cosmétiques de la boutique Robux, visibles par tout le monde : aura autour du corps, couronne VIP, style de l'onde.
-- Rien ici ne change les règles du jeu. Le serveur écrit ce que chacun possède et porte dans les attributs du joueur.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Premium = require(ReplicatedStorage:WaitForChild("Partage").Premium)
local EffetsGants = require(script.Parent.EffetsGants)
local Interface = require(script.Parent.Interface)
local creer = Interface.creer

local Cosmetiques = {}

-- Couleur et style de l'onde d'un joueur. defaut : couleur du gant ou de l'attaque.
function Cosmetiques.onde(joueur, defaut: Color3): (Color3, any)
	local o = Premium.equipe(joueur, "onde")
	if not o then
		return defaut, nil
	end
	return if o.arc then EffetsGants.teinte(1) else o.couleur, o
end

---------------------------------------------------------------- aura
local vivants: { { piece: BasePart, emetteurs: { ParticleEmitter }, lumiere: PointLight } } = {} -- auras arc-en-ciel

local function allumerAura(personnage: Model, o)
	local ancienne = personnage:FindFirstChild("AuraAchetee")
	if ancienne then
		ancienne:Destroy()
	end
	local racine = personnage:FindFirstChild("HumanoidRootPart")
	if not o or not racine or not racine:IsA("BasePart") then
		return
	end
	-- volume invisible autour du corps : les particules y naissent partout
	local m = creer("Model", { Name = "AuraAchetee" }, personnage)
	local p = creer("Part", { Name = "Volume", Size = Vector3.new(3.4, 5, 3.4), Transparency = 1, Massless = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, CFrame = racine.CFrame * CFrame.new(0, -0.4, 0) }, m)
	creer("Weld", { Part0 = racine, Part1 = p, C0 = CFrame.new(0, -0.4, 0) }, p)
	local teintes = { id = o.id, accent = o.accent, couleur = o.couleur }
	local emetteurs = {}
	for i, nom in o.effets do
		emetteurs[i] = EffetsGants.emetteur(nom, teintes, p, 1.9)
	end
	local l = creer("PointLight", { Color = o.accent, Range = 11, Brightness = 1.1, Shadows = false }, p)
	if o.arc then
		table.insert(vivants, { piece = p, emetteurs = emetteurs, lumiere = l })
	end
end
RunService.Heartbeat:Connect(function()
	for i = #vivants, 1, -1 do
		local v = vivants[i]
		if not v.piece.Parent then
			table.remove(vivants, i)
			continue
		end
		v.lumiere.Color = EffetsGants.teinte(1)
		for k, e in v.emetteurs do
			e.Color = ColorSequence.new(EffetsGants.teinte(k * 2, 0.7), EffetsGants.teinte(k * 2 + 3))
		end
	end
end)

---------------------------------------------------------------- couronne VIP au-dessus de la tête
local function couronner(personnage: Model, oui: boolean)
	local ancienne = personnage:FindFirstChild("CouronneVIP")
	if ancienne then
		ancienne:Destroy()
	end
	local tete = personnage:FindFirstChild("Head")
	if oui and tete then
		local g = creer("BillboardGui", { Name = "CouronneVIP", Size = UDim2.fromScale(2.2, 1.5), StudsOffsetWorldSpace = Vector3.new(0, 3, 0), MaxDistance = 90, LightInfluence = 0, Adornee = tete }, personnage)
		Interface.icone("couronne", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.68, 1) }, g)
	end
end

function Cosmetiques.demarrer()
	local function suivre(joueur: Player)
		local porte, vip, corps = nil, false, nil
		local function maj()
			local p = joueur.Character
			if not p then
				return
			end
			local o, v = Premium.equipe(joueur, "aura"), Premium.lire(joueur:GetAttribute("Passes")).vip == true
			if o ~= porte or p ~= corps then
				porte = o
				allumerAura(p, o)
			end
			if v ~= vip or p ~= corps then
				vip = v
				couronner(p, v)
			end
			corps = p
		end
		for _, a in { "Aura", "Passes", "Acquis" } do
			joueur:GetAttributeChangedSignal(a):Connect(maj)
		end
		joueur.CharacterAdded:Connect(function(p)
			p:WaitForChild("HumanoidRootPart", 10)
			p:WaitForChild("Head", 10)
			corps = nil
			maj()
		end)
		maj()
	end
	Players.PlayerAdded:Connect(suivre)
	for _, j in Players:GetPlayers() do
		task.spawn(suivre, j)
	end
end

return Cosmetiques
