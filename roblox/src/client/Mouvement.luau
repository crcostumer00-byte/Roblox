-- Déplacement du joueur : il prend de l'élan, freine en glissant un peu, et la caméra suit avec du retard.
-- Roblox passe d'un coup de 0 à la vitesse maximale ; ici la vitesse est un élan qui monte et qui descend.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Partage").Config)
local Effets = require(script.Parent.Effets)

local Mouvement = {}
local moi = Players.LocalPlayer
local DEMARRE, FREINE, TOURNE = 7.5, 9, 11 -- plus c'est grand, plus c'est sec
local vitesse, bloque = Vector3.zero, false

-- Pendant un coup ou l'entraînement, le joueur ne bouge pas.
function Mouvement.bloquer(oui: boolean)
	bloque = oui
	vitesse = Vector3.zero
end

local function commandes(): any
	local ok, c = pcall(function()
		local module = moi:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 10)
		return (require(module) :: any):GetControls()
	end)
	return if ok then c else nil
end

function Mouvement.demarrer()
	local controles = commandes()
	local retard, elan = Vector3.zero, Vector3.zero -- de la caméra
	local enLair, chute = false, 0
	RunService:BindToRenderStep("Mouvement", Enum.RenderPriority.Input.Value + 5, function(dt)
		dt = math.min(dt, 0.05)
		local personnage = moi.Character
		local h = personnage and personnage:FindFirstChildOfClass("Humanoid")
		local racine = personnage and personnage:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not h or not racine or h.Health <= 0 then
			vitesse = Vector3.zero
			return
		end
		if controles and not bloque then
			local m = controles:GetMoveVector()
			local voulu = Vector3.zero
			if m.Magnitude > 0.05 then
				local _, cap = workspace.CurrentCamera.CFrame:ToEulerAnglesYXZ()
				voulu = CFrame.Angles(0, cap, 0) * m
				voulu = Vector3.new(voulu.X, 0, voulu.Z)
				voulu = (if voulu.Magnitude > 1 then voulu.Unit else voulu) * Config.VITESSE
			end
			local vif = if voulu.Magnitude < 0.1 then FREINE elseif vitesse.Magnitude > 4 and voulu.Unit:Dot(vitesse.Unit) < 0.7 then TOURNE else DEMARRE
			vitesse += (voulu - vitesse) * (1 - math.exp(-dt * vif))
			if vitesse.Magnitude < 0.8 and voulu.Magnitude < 0.1 then
				vitesse = Vector3.zero
			end
			local allure = vitesse.Magnitude
			h.WalkSpeed = if allure > 0 then math.max(allure, 2) else Config.VITESSE
			h:Move(if allure > 0 then vitesse.Unit else Vector3.zero, false)
		end
		-- la caméra reste un peu en arrière au démarrage, rattrape à l'arrêt, et plie quand on retombe
		local v = racine.AssemblyLinearVelocity
		local air = h:GetState() == Enum.HumanoidStateType.Freefall
		if air then
			chute = math.min(chute, v.Y)
		elseif enLair then
			elan += Vector3.new(0, math.clamp(chute * 0.16, -9, 0), 0)
			chute = 0
		end
		enLair = air
		local plat = if bloque then Vector3.zero else Vector3.new(v.X, 0, v.Z)
		if plat.Magnitude > 60 then -- déplacé d'un coup
			plat = Vector3.zero
		end
		local but = plat * -0.034
		elan += ((but - retard) * 70 - elan * 13) * dt
		retard += elan * dt
		h.CameraOffset = if Effets.calme() then Vector3.zero else racine.CFrame:VectorToObjectSpace(retard)
		Effets.champLibre = 70 + 5 * math.clamp(plat.Magnitude / Config.VITESSE, 0, 1)
	end)
end

return Mouvement
