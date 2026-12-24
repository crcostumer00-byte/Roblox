-- Mesure la fluidité et allège le décor quand l'appareil peine. Dans Studio, un relevé s'écrit dans la console.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local Fluidite = { niveau = 0 }

local FENETRE = 6 -- secondes par mesure
local SEUIL = 27 -- images par seconde en dessous desquelles on allège
-- Ce qu'on retire, dans l'ordre : petites plantes, puis ombres.
local details: { Instance } = {}
function Fluidite.detail(o: Instance)
	table.insert(details, o)
end

local function alleger()
	Fluidite.niveau += 1
	if Fluidite.niveau == 1 then
		for _, o in details do
			o.Parent = nil
		end
	else
		Lighting.GlobalShadows = false
	end
	print(`[PoingFinal] fluidité : décor allégé (niveau {Fluidite.niveau})`)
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
		suite = if ips < SEUIL then suite + 1 else 0
		if suite >= 2 and Fluidite.niveau < 2 then
			suite = 0
			alleger()
		end
		temps, images, pire, lentes = 0, 0, 0, 0
	end)
end

return Fluidite
