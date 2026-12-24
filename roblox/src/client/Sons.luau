-- Sons : bibliothèque gratuite d'effets « (SFX) » publiée par Roblox sur le Creator Store.
-- Chaque emplacement a un son de secours fourni avec Roblox, utilisé si le premier ne se charge pas.
local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")

local CHOC, GRAVE, SOUFFLE = "rbxasset://sounds/collide.wav", "rbxasset://sounds/bass.wav", "rbxasset://sounds/swoosh.wav"

-- { numéro du Creator Store (ou nil), son de secours, volume }
local FICHIERS = {
	charge = { nil, "rbxasset://sounds/unsheath.wav", 0.4 },
	elan = { nil, SOUFFLE, 0.8 },
	choc = { nil, CHOC, 1 },
	grave = { nil, GRAVE, 1 },
	atterrit = { nil, CHOC, 0.7 },
	achat = { nil, "rbxasset://sounds/electronicpingshort.wav", 0.5 },
	poing = { 9113964719, CHOC, 0.9 }, -- Cracky Punch 1
	souffle = { 9113081793, SOUFFLE, 0.8 }, -- Airy Whoosh Blast 4
	explosion = { 9120705982, GRAVE, 0.9 }, -- Whoosh Explosion 1
	supersonique = { 9120769331, GRAVE, 1 }, -- Wind Whoosh Sonic Boom
	gravats = { 9125929705, CHOC, 0.9 }, -- Shale Burst
	bois = { 9120907213, CHOC, 0.7 }, -- Wood Impact 2
	roche = { 9118627630, CHOC, 0.8 }, -- Rock Impacts 11
	tremblement = { 9114224800, GRAVE, 1 }, -- Earthquake Explosion 2
	cristal = { 9125719267, "rbxasset://sounds/electronicpingshort.wav", 1 }, -- Ominous Crystal
	de = { nil, "rbxasset://sounds/electronicpingshort.wav", 0.35 },
	tic = { nil, "rbxasset://sounds/clickfast.wav", 0.3 },
}

local Sons = { actifs = true }

-- Au lancement, on vérifie chaque numéro : ceux qui ne se chargent pas passent au son de secours.
local bons: { [string]: boolean } = {}
task.spawn(function()
	for nom, f in FICHIERS do
		if f[1] then
			local s = Instance.new("Sound")
			s.SoundId = "rbxassetid://" .. f[1]
			ContentProvider:PreloadAsync({ s }, function(_, statut)
				bons[nom] = statut == Enum.AssetFetchStatus.Success
			end)
			s:Destroy()
		end
	end
end)

function Sons.jouer(nom: string, vitesse: number?, volume: number?)
	if not Sons.actifs then
		return
	end
	local f = FICHIERS[nom]
	local s = Instance.new("Sound")
	s.SoundId = if bons[nom] then "rbxassetid://" .. f[1] else f[2]
	s.Volume = f[3] * (volume or 1)
	s.PlaybackSpeed = vitesse or 1
	s.Parent = SoundService
	s:Play()
	task.delay(4, s.Destroy, s)
end

local function varie(): number
	return 0.95 + math.random() * 0.1
end

-- Coup sur le mannequin. dur : rang du mannequin (1 paille, 9 étoile).
function Sons.mannequin(dur: number)
	Sons.jouer("poing", 1.15 * varie(), 0.6)
	Sons.jouer(if dur <= 2 then "bois" else "roche", 1.3 * varie(), 0.5)
end

-- Le poing touche l'air, l'onde part. rang : 1 légère, 3 spéciale.
function Sons.depart(rang: number)
	Sons.jouer("poing", (1.1 - rang * 0.12) * varie())
	Sons.jouer("grave", 0.95 - rang * 0.1, 0.5 + rang * 0.2)
	Sons.jouer("supersonique", 1.2 - rang * 0.12)
	if rang == 3 then
		Sons.jouer("explosion", 0.9)
	end
end

-- La créature apparaît. rarete : 1 à 5.
function Sons.revelation(rarete: number)
	Sons.jouer("cristal", 0.9 + rarete * 0.12)
	Sons.jouer("souffle", 1.3, 0.6)
	if rarete >= 3 then
		Sons.jouer("explosion", 1.1, 0.5 + rarete * 0.1)
	end
end

-- Rugissement d'un monstre géant : trois couches graves, d'autant plus graves qu'il est grand. force : 0 à 1.
function Sons.rugir(haut: number, force: number)
	local g = math.clamp(34 / haut, 0.7, 1.5) * varie()
	Sons.jouer("tremblement", 0.75 * g, force * 0.8)
	Sons.jouer("grave", 0.42 * g, force)
	Sons.jouer("souffle", 0.45 * g, force * 0.9)
	task.delay(0.25, Sons.jouer, "grave", 0.55 * g, force * 0.7)
end

-- Voix de robot : une note par syllabe, aiguë pour les petites créatures.
function Sons.parler(contenu: string, aigu: number)
	local n = math.clamp(#contenu // 3, 3, 11)
	for i = 0, n - 1 do
		local c = contenu:byte(1 + i * 3 % #contenu) or 97
		task.delay(i * 0.085, Sons.jouer, "de", aigu * (0.75 + c % 13 * 0.055), 0.6)
	end
end

-- Pendant l'attaque : { instant, son, hauteur, volume }
local ATTAQUES = {
	Eclair = { { 0, "elan", 1.3, 1 } },
	Toupie = { { 0.1, "elan", 0.9, 1 }, { 0.3, "souffle", 1.2, 0.8 } },
	Dragon = { { 0.1, "elan", 0.7, 0.8 }, { 0.36, "souffle", 0.9, 1 } },
	Pluie = { { 0.15, "elan", 1.1, 1 }, { 1.15, "souffle", 1.1, 1 } },
	Meteore = { { 0.24, "souffle", 1, 1 }, { 1.04, "supersonique", 1, 0.9 } },
	Seisme = { { 0.45, "grave", 0.6, 0.7 }, { 1.3, "supersonique", 0.8, 0.8 } },
	Final = { { 0.6, "charge", 0.8, 1 }, { 1.05, "grave", 0.5, 0.6 }, { 1.46, "supersonique", 0.9, 1 } },
}
function Sons.elan(attaque: string)
	for _, q in ATTAQUES[attaque] do
		task.delay(q[1], Sons.jouer, q[2], q[3], q[4])
	end
end

return Sons
