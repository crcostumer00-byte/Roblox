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
	papier = { 9120080332, SOUFFLE, 1 }, -- Tissue Paper Impact 10
	carton = { 9117221130, SOUFFLE, 1 }, -- Paper Handling 9
	verre = { 9114615843, CHOC, 1 }, -- Glass Splat 6
	bouteille = { 9113850618, CHOC, 0.9 }, -- Coke Glass Smash 1
	schiste = { 9119049084, CHOC, 1 }, -- Shale Break 2
	gravats = { 9125929705, CHOC, 0.9 }, -- Shale Burst
	boisCraque = { 9120827361, CHOC, 1 }, -- Wood Crack Snapping
	boisCasse = { 9120801707, CHOC, 1 }, -- Wood Break 2
	boisTombe = { 9120907213, CHOC, 0.6 }, -- Wood Impact 2
	roche = { 9118627630, CHOC, 1 }, -- Rock Impacts 11
	rocheTombe = { 9118628948, CHOC, 0.6 }, -- Rock Impacts 13
	tremblement = { 9114224800, GRAVE, 1 }, -- Earthquake Explosion 2
	metal = { 9116669896, CHOC, 1 }, -- Metal Impact 3
	tole = { 9116546593, CHOC, 1 }, -- Metal Crash 4
	enclume = { 9113134016, CHOC, 0.8 }, -- Anvil Hits
	cristal = { 9125719267, "rbxasset://sounds/electronicpingshort.wav", 1 }, -- Ominous Crystal
}

-- { son, hauteur } joués ensemble ; coup : le mur tient, casse : il cède, chute : les morceaux retombent
local MATIERES = {
	papier = { coup = { { "papier", 1.2 } }, casse = { { "papier", 0.8 }, { "carton", 1.2 } } },
	sable = { coup = { { "gravats", 1.4 } }, casse = { { "gravats", 0.9 }, { "souffle", 0.7 } }, chute = { "gravats", 1.2 } },
	verre = { coup = { { "bouteille", 1.5 } }, casse = { { "verre", 1 }, { "bouteille", 0.9 } } },
	carton = { coup = { { "carton", 1 } }, casse = { { "carton", 0.75 }, { "papier", 0.7 } } },
	gelee = { coup = { { "papier", 0.45 } }, casse = { { "papier", 0.4 }, { "souffle", 0.6 } } },
	bambou = { coup = { { "boisCraque", 1.5 } }, casse = { { "boisCraque", 1.25 }, { "boisCasse", 1.4 } }, chute = { "boisTombe", 1.5 } },
	bois = { coup = { { "boisCraque", 1 } }, casse = { { "boisCasse", 0.9 }, { "boisCraque", 0.85 } }, chute = { "boisTombe", 1 } },
	glace = { coup = { { "schiste", 1.6 } }, casse = { { "schiste", 1.3 }, { "verre", 0.8 } } },
	brique = { coup = { { "roche", 1.2 } }, casse = { { "roche", 0.9 }, { "gravats", 1 } }, chute = { "rocheTombe", 1.1 } },
	beton = { coup = { { "roche", 0.9 } }, casse = { { "roche", 0.7 }, { "tremblement", 1.1 } }, chute = { "rocheTombe", 0.75 } },
	acier = { coup = { { "metal", 1.1 } }, casse = { { "tole", 0.85 }, { "metal", 0.7 } }, chute = { "tole", 1.2 } },
	obsidienne = { coup = { { "roche", 0.75 } }, casse = { { "tremblement", 0.85 }, { "schiste", 0.7 } }, chute = { "rocheTombe", 0.7 } },
	cristal = { coup = { { "cristal", 1.6 } }, casse = { { "cristal", 1.1 }, { "verre", 1.4 } } },
	["or"] = { coup = { { "enclume", 1.2 } }, casse = { { "enclume", 1.4 }, { "metal", 1.4 } }, chute = { "enclume", 1.9 } },
}

local Sons = {}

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

-- Le mur tient.
function Sons.coup(matiere: string)
	Sons.jouer("poing", 1.1 * varie(), 0.7)
	for _, q in MATIERES[matiere].coup do
		Sons.jouer(q[1], q[2] * varie(), 0.8)
	end
end

-- Le mur cède. rang : 1 légère, 3 spéciale.
function Sons.casse(matiere: string, rang: number)
	Sons.jouer("poing", (1.1 - rang * 0.12) * varie())
	Sons.jouer("grave", 0.95 - rang * 0.1, 0.5 + rang * 0.2)
	for _, q in MATIERES[matiere].casse do
		Sons.jouer(q[1], q[2] * varie())
	end
	if rang == 3 then
		Sons.jouer("explosion", 0.9)
	end
end

function Sons.retombee(matiere: string)
	local q = MATIERES[matiere].chute
	if q then
		Sons.jouer(q[1], q[2] * varie(), 0.6)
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
