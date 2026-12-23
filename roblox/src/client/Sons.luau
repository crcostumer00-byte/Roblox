-- Sons fournis avec Roblox (gratuits, rien à importer). Remplace un identifiant par
-- "rbxassetid://NUMERO" pour utiliser un son du Creator Store.
local SoundService = game:GetService("SoundService")

local FICHIERS = {
	charge = { "rbxasset://sounds/unsheath.wav", 0.4 },
	elan = { "rbxasset://sounds/swoosh.wav", 0.8 },
	coup = { "rbxasset://sounds/swordlunge.wav", 0.8 },
	choc = { "rbxasset://sounds/collide.wav", 1 },
	grave = { "rbxasset://sounds/bass.wav", 1 },
	atterrit = { "rbxasset://sounds/collide.wav", 0.7 },
	achat = { "rbxasset://sounds/electronicpingshort.wav", 0.5 },
}

local Sons = {}
function Sons.jouer(nom: string, vitesse: number?, volume: number?)
	local f = FICHIERS[nom]
	local s = Instance.new("Sound")
	s.SoundId = f[1]
	s.Volume = f[2] * (volume or 1)
	s.PlaybackSpeed = vitesse or 1
	s.PlayOnRemove = false
	s.Parent = SoundService
	s:Play()
	task.delay(4, s.Destroy, s)
end
return Sons
