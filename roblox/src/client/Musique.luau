-- Musique et ambiance, du catalogue gratuit de Roblox (APM, AXS) : electro douce et lo-fi au village, tambours en vol.
-- niveau : force moyenne mesurée dans Studio, pour que tous les morceaux sortent à la même hauteur ; debut : là où le morceau est lancé.
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")

local Sons = require(script.Parent.Sons)

type Air = { id: number, niveau: number, debut: number }
local function air(id: number, niveau: number, debut: number): Air
	return { id = id, niveau = niveau, debut = debut }
end
-- force : niveau voulu ; fondu : secondes ; suite : le moment reprend où il en était
local MOMENTS: { [string]: any } = {
	village = { force = 0.065, fondu = 2.2, suite = true, airs = { -- vingt minutes sans se répéter, un genre puis l'autre
		air(1836105254, 0.3, 0), -- Cheerful Tropical House
		air(9047104571, 0.27, 0), -- Home Town Easy
		air(1836105188, 0.33, 0), -- Dreamy Tropical House
		air(9047104411, 0.27, 0), -- Beach Cushions
		air(1836160504, 0.3, 0), -- Playful Electro Funk
		air(9047105702, 0.26, 0), -- Light Dreamer
		air(1836105470, 0.29, 0), -- Playful Tropical House
		air(9043887091, 0.25, 0), -- Lo-fi Chill
	} },
	entrainement = { force = 0.1, fondu = 0.8, suite = true, airs = { air(1837853957, 0.34, 5) } }, -- Hip Hop Samurai
	voyage = { force = 0.15, fondu = 0.12, airs = {
		air(9038214603, 0.26, 35), -- Gekido
		air(9048330838, 0.2, 35), -- Asian Warrior
		air(9047132593, 0.24, 25), -- Fight Of Utsusemi
	} },
	legendario = { force = 0.17, fondu = 0.5, airs = { air(1839772553, 0.3, 0) } }, -- Epic Combat
	divino = { force = 0.19, fondu = 0.6, airs = { air(1843030072, 0.36, 0) } }, -- Dying Light
}

local Musique = { active = true }
local groupe = Sons.groupes.Musique
local sourd: any = Instance.new("EqualizerSoundEffect")
sourd.LowGain, sourd.MidGain, sourd.HighGain, sourd.Parent = 0, 0, 0, groupe

local moment: string? = nil
local platine: { son: Sound, volume: number }? = nil
local places: { [string]: { rang: number, temps: number } } = {}
local volume = 1
local tour = 0

local function glisser(o: Instance, d: number, but)
	TweenService:Create(o, TweenInfo.new(d, Enum.EasingStyle.Sine), but):Play()
end

local function lancer(nom: string, fondu: number)
	local m = MOMENTS[nom]
	local p = places[nom] or { rang = math.random(0, #m.airs - 1), temps = -1 }
	places[nom] = p
	local a: Air = m.airs[p.rang % #m.airs + 1]
	local s = Instance.new("Sound")
	s.Name, s.SoundId, s.SoundGroup = nom, "rbxassetid://" .. a.id, groupe
	s.Volume, s.Looped = 0, #m.airs == 1 or not m.suite
	s.Parent = groupe
	s.TimePosition = if p.temps >= 0 then p.temps else a.debut
	s:Play()
	local ici = { son = s, volume = math.min(10, m.force / a.niveau) }
	platine = ici
	glisser(s, fondu, { Volume = ici.volume * volume })
	tour += 1
	local moi = tour
	if m.suite and #m.airs > 1 then -- le morceau suivant s'enchaîne
		s.Ended:Connect(function()
			if tour == moi then
				p.rang, p.temps = p.rang + 1, -1
				s:Destroy()
				lancer(nom, 1.5)
			end
		end)
	end
end

-- Change de musique (nil : silence). Le même moment deux fois : rien ne bouge.
function Musique.mettre(nom: string?, fondu: number?)
	if nom == moment then
		return
	end
	local avant, d = platine, fondu or (if nom then MOMENTS[nom].fondu else 0.8)
	if avant then
		local m = MOMENTS[moment :: string]
		local p = places[moment :: string]
		if m.suite then
			p.temps = avant.son.TimePosition
		else
			p.rang += 1 -- un autre morceau au prochain voyage
		end
		local s = avant.son
		glisser(s, d, { Volume = 0 })
		task.delay(d + 0.05, s.Destroy, s)
	end
	platine, moment, volume = nil, nom, 1
	tour += 1
	if nom then
		lancer(nom, d)
	end
end

-- Baisse la musique en cours (1 : normale).
function Musique.baisser(v: number, d: number?)
	volume = v
	if platine then
		glisser(platine.son, d or 0.4, { Volume = platine.volume * v })
	end
end

-- Pendant la visée, la musique passe derrière un mur : on retient son souffle.
function Musique.etouffer(oui: boolean)
	glisser(sourd, if oui then 0.35 else 0.25, if oui then { HighGain = -26, MidGain = -11, LowGain = 1 } else { HighGain = 0, MidGain = 0, LowGain = 0 })
end

function Musique.regler(oui: boolean)
	Musique.active = oui
	groupe.Volume = if oui then 1 else 0
end

---------------------------------------------------------------- ambiance du village : oiseaux, carillons, cascades
local function autour(rayon: number, haut: number): Vector3
	local a = math.random() * math.pi * 2
	return workspace.CurrentCamera.CFrame.Position + Vector3.new(math.cos(a) * rayon, haut, math.sin(a) * rayon)
end
function Musique.demarrer(cascades: { Vector3 })
	task.spawn(function()
		local liste = {}
		for _, m in MOMENTS do
			for _, a in m.airs do
				local s = Instance.new("Sound")
				s.SoundId = "rbxassetid://" .. a.id
				table.insert(liste, s)
			end
		end
		pcall(ContentProvider.PreloadAsync, ContentProvider, liste)
		for _, s in liste do
			s:Destroy()
		end
	end)
	for _, point in cascades do
		Sons.boucle("cascade", point).regler(1.6, 1.25, 2)
	end
	task.spawn(function()
		while true do
			task.wait(4 + math.random() * 7)
			if moment == "village" then
				Sons.jouer(if math.random() < 0.7 then "oiseau" else "vent", 0.85 + math.random() * 0.4, 1, autour(24, 14))
			end
		end
	end)
end

return Musique
