-- Mesure la fluidité et allège le décor quand l'appareil peine, par petites marches. Dans Studio, un relevé s'écrit dans la console.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local Appareil = require(script.Parent.Appareil)
local Maillages = require(script.Parent.Maillages)

local Fluidite = { niveau = 0 }

local FENETRE = 6 -- secondes par mesure
-- Images par seconde en dessous desquelles on allège, marche après marche : le détail se resserre autour du joueur, puis les
-- petites plantes disparaissent, puis les ombres.
local SEUILS = { 50, 44, 36, 28 }
local details: { Instance } = {}
function Fluidite.detail(o: Instance)
	table.insert(details, o)
end

local function alleger()
	Fluidite.niveau += 1
	if Fluidite.niveau <= 2 then
		Maillages.portee = if Fluidite.niveau == 1 then 0.75 else 0.55
	elseif Fluidite.niveau == 3 then
		for _, o in details do
			o.Parent = nil
		end
	else
		Lighting.GlobalShadows = false
	end
	print(`[PoingFinal] fluidité : décor allégé (niveau {Fluidite.niveau})`)
end

if Appareil.leger then -- un téléphone part déjà de la deuxième marche
	Fluidite.niveau, Maillages.portee = 2, 0.55
end

-- moment() : ce que fait le joueur, pour savoir où ça ralentit.
function Fluidite.demarrer(moment: () -> string)
	local temps, images, pire, lentes, releves, suite = 0, 0, 0, 0, 0, 0
	RunService.Heartbeat:Connect(function(dt)
		temps += dt
		images += 1
		pire = math.max(pire, dt)
		lentes += if dt > 0.034 then 1 else 0
		if temps < FENETRE then
			return
		end
		local ips = images / temps
		if RunService:IsStudio() and releves < 60 then
			releves += 1
			print(string.format("[PoingFinal] fluidité : %d images/s, pire image %d ms, %d images lentes, %s", math.round(ips), math.round(pire * 1000), lentes, moment()))
		end
		suite = if ips < (SEUILS[Fluidite.niveau + 1] or 0) then suite + 1 else 0
		if suite >= 2 then
			suite = 0
			alleger()
		end
		temps, images, pire, lentes = 0, 0, 0, 0
	end)
end

return Fluidite
