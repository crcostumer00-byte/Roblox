-- Sons : effets professionnels « (SFX) » du catalogue gratuit de Roblox (Pro Sound Effects), choisis et mesurés dans Studio.
-- Chaque enregistrement a son volume le plus fort, son départ (le blanc du début est sauté : le son tombe pile sur le geste)
-- et l'instant de son sommet. Tous sortent donc à la force voulue, quel que soit l'enregistrement.
local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

-- Sons fournis avec Roblox, pour un enregistrement qui ne se chargerait pas.
local BOUM, CHOC, CLIC, EAU, VOIX = { "impact_explosion_03.mp3", 0.56 }, { "action_jump_land.mp3", 0.047 }, { "volume_slider.ogg", 0.185 }, { "impact_water.mp3", 0.38 }, { "uuhhh.mp3", 0.59 }

-- nom = { force voulue, secours, { numéro, volume mesuré, départ, sommet }, … } : un enregistrement au hasard à chaque fois.
local FICHIERS = {
	-- écran
	tic = { 0.05, CLIC, { 9119717523, 0.131, 0 } },
	ouvrir = { 0.06, CLIC, { 9117841516, 0.205, 0 }, { 9117842018, 0.169, 0 } },
	refus = { 0.09, CLIC, { 9114381603, 0.105, 0.02 } },
	achat = { 0.14, CLIC, { 9113728049, 0.125, 0.42, 0.65 } },
	pieces = { 0.06, CLIC, { 9113849651, 0.268, 0 }, { 9113849731, 0.257, 0 } },
	equiper = { 0.11, CLIC, { 9116422213, 0.201, 0 }, { 9116422179, 0.144, 0 } },
	magie = { 0.12, CLIC, { 9125635650, 0.362, 0.22 }, { 9125635430, 0.288, 0.2 } },
	ding = { 0.07, CLIC, { 9126073318, 0.096, 0.1 } },
	note = { 0.13, CLIC, { 9117040764, 0.514, 0.74 } }, -- une note de boîte à musique : la hauteur fait la mélodie
	pop = { 0.12, CLIC, { 9113263649, 0.499, 0 } },
	foule = { 0.11, CLIC, { 9120974911, 0.204, 0.1 }, { 9120975204, 0.217, 0.4 } },
	fanfare = { 0.1, CLIC, { 9114898840, 0.081, 0.32 } }, -- au kazoo
	mirliton = { 0.09, CLIC, { 9113864076, 0.163, 0.14 } },
	boing = { 0.12, CLIC, { 9113863528, 0.201, 0.02 }, { 9113863523, 0.123, 0.02 } },
	sifflet = { 0.07, CLIC, { 9119198140, 0.05, 0.02 }, { 9119198150, 0.057, 0.02 } },
	bulle = { 0.09, CLIC, { 9112751731, 0.132, 0 }, { 9112752910, 0.169, 0.06 } },
	-- coups
	poing = { 0.28, CHOC, { 9113564874, 0.337, 0.02 }, { 9120728883, 0.367, 0.1 }, { 9120729339, 0.383, 0.09 }, { 9120729412, 0.344, 0.1 }, { 9120728815, 0.371, 0.09 } },
	claque = { 0.15, CHOC, { 9119061517, 0.192, 0.2 }, { 9119061110, 0.152, 0.2 }, { 9119061271, 0.116, 0.2 }, { 9113487341, 0.186, 0 } },
	bois = { 0.15, CHOC, { 9120907213, 0.431, 0.17 } },
	roche = { 0.15, CHOC, { 9118627630, 0.296, 0.04 } },
	gravats = { 0.14, CHOC, { 9125929705, 0.1, 0.18 } },
	eboulis = { 0.17, BOUM, { 9125392745, 0.197, 0.47 } },
	fendre = { 0.11, CHOC, { 9120742903, 0.23, 0.05 }, { 9113319162, 0.27, 0.42 } }, -- le bras fend l'air
	souffle = { 0.17, CHOC, { 9113080188, 0.336, 0.55, 0.92 }, { 9119058516, 0.441, 0.9, 1.43 } },
	supersonique = { 0.34, BOUM, { 9119382258, 0.609, 0.12 }, { 9119382815, 0.526, 0.3 }, { 9120769331, 0.784, 0.27 } },
	grave = { 0.24, BOUM, { 9125404320, 0.297, 0.04 }, { 9125402735, 0.291, 0 } },
	battement = { 0.2, CHOC, { 9119882039, 0.17, 0.05 }, { 9119879867, 0.189, 0.02 } },
	explosion = { 0.28, BOUM, { 9120705982, 0.491, 0.03 }, { 9117982785, 0.456, 0.02 }, { 9117982449, 0.481, 0 } },
	enorme = { 0.36, BOUM, { 9117876706, 0.353, 0.12 }, { 9126102254, 0.709, 0 } },
	tremblement = { 0.2, BOUM, { 9114224800, 0.442, 0 } },
	-- montées : à lancer avec Sons.monter, leur sommet tombe sur le coup
	monte = { 0.14, CHOC, { 9125805383, 0.057, 0.16, 1.51 } },
	aspire = { 0.18, CHOC, { 9125626856, 0.253, 1, 2.87 } },
	puissance = { 0.13, CHOC, { 9117297453, 0.157, 0.3, 1.61 } },
	passage = { 0.24, CHOC, { 9114428748, 0.487, 0.3, 1.36 } }, -- une boule de feu qui arrive
	energie = { 0.09, CHOC, { 9125973882, 0.143, 0.18 }, { 9125973984, 0.126, 0.17 } },
	-- attaques et mondes
	eclair = { 0.17, CHOC, { 9114277402, 0.168, 0.13 }, { 9114277528, 0.198, 0.15 } },
	foudre = { 0.26, BOUM, { 9126068434, 0.166, 0.21 } },
	feu = { 0.18, CHOC, { 9114446277, 0.217, 0.2 }, { 9114444052, 0.153, 0.24 }, { 9114446852, 0.117, 0.08 } },
	fouet = { 0.13, CHOC, { 9120668838, 0.078, 1.86 } },
	gong = { 0.22, CHOC, { 9125585534, 0.286, 0 }, { 9114630316, 0.154, 0 } },
	bol = { 0.2, CHOC, { 9120032667, 0.585, 0.32 } }, -- grand bol tibétain
	elephant = { 0.13, VOIX, { 9114300941, 0.182, 0.12 } },
	singe = { 0.11, VOIX, { 9116956171, 0.114, 0.13 }, { 9119557011, 0.092, 0.04 }, { 9113797082, 0.058, 0 } },
	sable = { 0.15, CHOC, { 9118772469, 0.349, 0.78 } },
	glace = { 0.16, CLIC, { 9114858583, 0.421, 0.17 } },
	grenouille = { 0.12, VOIX, { 9113858402, 0.357, 0.1 }, { 9113858648, 0.547, 0.6 } },
	eau = { 0.17, EAU, { 9120585252, 0.192, 0.15 } },
	soucoupe = { 0.11, CLIC, { 9114281714, 0.118, 0.17 }, { 9114279576, 0.069, 0.05 } },
	carillon = { 0.08, CLIC, { 9119447936, 0.046, 0.3 } },
	-- œufs et créatures
	coquille = { 0.14, CHOC, { 9113959343, 0.114, 0.17 }, { 9113959332, 0.105, 0.17 }, { 9113959071, 0.062, 0.18 }, { 9113958797, 0.079, 0.17 }, { 9113958649, 0.133, 0.2 } },
	cristal = { 0.09, CLIC, { 9116395085, 0.019, 0 }, { 9116395089, 0.019, 0 } },
	gloire = { 0.15, CLIC, { 9125641025, 0.135, 0.95, 1.51 } },
	joie = { 0.12, CLIC, { 9125641284, 0.081, 0.33, 0.71 } },
	rugissement = { 0.3, BOUM, { 9113987603, 0.252, 0.62, 2.2 }, { 9113980512, 0.198, 0 } },
	cri = { 0.22, VOIX, { 9125474863, 0.472, 1.2, 1.61 }, { 9116302323, 0.186, 0.04 }, { 9125474229, 0.278, 0.02 } },
	grogne = { 0.13, VOIX, { 9113971531, 0.114, 0.05 }, { 9113980319, 0.11, 0.1 } },
	pas = { 0.24, BOUM, { 9125404769, 0.331, 0 } },
	syllabe = { 0.075, VOIX, { 9118555490, 0.115, 0.03 }, { 9118555487, 0.105, 0.03 }, { 9118549378, 0.056, 0.02 } },
	oiseau = { 0.02, nil, { 9113844830, 0.169, 0.27 }, { 9113845102, 0.113, 0.2 }, { 9113844972, 0.111, 0 } },
	vent = { 0.022, nil, { 9120750577, 0.057, 0 }, { 9119447936, 0.046, 0.3 } }, -- carillon dans le vent
	-- boucles : { numéro, volume, début, fin }
	champ = { 0.075, nil, { 9116386092, 0.13, 1, 35 } },
	reacteur = { 0.11, nil, { 9125970753, 0.13, 1, 38 } },
	cascade = { 0.05, nil, { 9119412790, 0.071, 0.3, 8.6 } },
}
export type Boucle = { regler: (number, number?, number?) -> (), finir: (number?) -> () }

local Sons = { actifs = true, FICHIERS = FICHIERS }

---------------------------------------------------------------- sorties : un réglage par famille, et la musique s'efface sous les gros coups
local function creer(classe: string, props, parent: Instance)
	local o: any = Instance.new(classe)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local groupes = {}
for _, nom in { "Effets", "Musique" } do
	groupes[nom] = creer("SoundGroup", { Name = nom, Volume = 1 }, SoundService)
end
creer("CompressorSoundEffect", { Threshold = -11, Ratio = 6, Attack = 0.004, Release = 0.16, GainMakeup = 0 }, groupes.Effets) -- dix sons ensemble ne saturent pas
pcall(function()
	creer("CompressorSoundEffect", { Threshold = -23, Ratio = 5, Attack = 0.03, Release = 0.55, GainMakeup = 0, SideChain = groupes.Effets }, groupes.Musique)
end)
Sons.groupes = groupes

function Sons.regler(oui: boolean)
	Sons.actifs = oui
	groupes.Effets.Volume = if oui then 1 else 0
end

---------------------------------------------------------------- chargement : ceux qui servent tout de suite d'abord
local rates: { [number]: boolean } = {}
task.spawn(function()
	local attente = {}
	for _, f in FICHIERS do
		for i = 3, #f do
			local s = Instance.new("Sound")
			s.SoundId = "rbxassetid://" .. f[i][1]
			table.insert(attente, s)
		end
	end
	for essai = 1, 2 do -- un refus passager ne condamne pas un son : on redemande une fois
		pcall(function()
			ContentProvider:PreloadAsync(attente, function(id: string, statut)
				rates[tonumber(string.match(id, "%d+")) or 0] = if statut ~= Enum.AssetFetchStatus.Success then true else nil
			end)
		end)
		if not next(rates) then
			break
		end
		task.wait(15)
	end
	for _, s in attente do
		s:Destroy()
	end
end)

---------------------------------------------------------------- jouer
local vivants, dernier = 0, {}
local MAXI = 30 -- sons en même temps

-- Un son placé dans le monde : une pièce, ou un point.
local function lieu(ou: any): (Instance, Instance?)
	if typeof(ou) == "Vector3" then
		local a = Instance.new("Attachment")
		a.Parent = workspace.Terrain
		a.WorldPosition = ou
		return a, a
	end
	return ou or SoundService, nil
end

local function poser(nom: string, ou: any): (Sound?, any, any, Instance?)
	local f: any = FICHIERS[nom]
	local q = f[math.random(3, #f)]
	local s = Instance.new("Sound")
	local force, mesure, depart = f[1], q[2], q[3]
	if rates[q[1]] then
		if not f[2] then
			return nil
		end
		s.SoundId, mesure, depart = "rbxasset://sounds/" .. f[2][1], f[2][2], 0
	else
		s.SoundId = "rbxassetid://" .. q[1]
	end
	s.Name, s.SoundGroup = nom, groupes.Effets
	local parent, jetable = lieu(ou)
	if parent ~= SoundService then
		s.RollOffMode, s.RollOffMinDistance, s.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 26, 260
	end
	s.Parent = parent
	return s, force / mesure, { depart, q[4] }, jetable
end

-- nom ; vitesse : 2 = deux fois plus aigu ; volume : 1 = normal ; ou : point ou pièce du monde ; coupe : durée au plus.
function Sons.jouer(nom: string, vitesse: number?, volume: number?, ou: any, coupe: number?, depuis: number?)
	local ici = os.clock()
	if not Sons.actifs or vivants >= MAXI or ici - (dernier[nom] or 0) < 0.035 then
		return
	end
	dernier[nom] = ici
	local s, gain, q, jetable = poser(nom, ou)
	if not s then
		return
	end
	local v = vitesse or 1
	s.Volume = math.min(10, gain * (volume or 1))
	s.PlaybackSpeed = v
	s.TimePosition = depuis or q[1]
	s:Play()
	vivants += 1
	local fin = coupe or 5
	if coupe then
		task.delay(coupe * 0.6, function()
			TweenService:Create(s, TweenInfo.new(coupe * 0.4), { Volume = 0 }):Play()
		end)
	end
	task.delay(fin, function()
		vivants -= 1
		s:Destroy()
		if jetable then
			jetable:Destroy()
		end
	end)
end

-- Un son qui monte : son sommet tombe exactement dans « avant » secondes.
function Sons.monter(nom: string, avant: number, vitesse: number?, volume: number?)
	local v = vitesse or 1
	local q = FICHIERS[nom][3] :: any
	local depuis = q[4] - avant * v
	if depuis < q[3] then
		task.delay((q[3] - depuis) / v, Sons.jouer, nom, v, volume, nil, nil, q[3])
	else
		Sons.jouer(nom, v, volume, nil, nil, depuis)
	end
end

-- Son continu : regler(volume, vitesse, durée du glissement), finir(durée du fondu).
function Sons.boucle(nom: string, ou: any): Boucle
	local s, gain, q, jetable = poser(nom, ou)
	if not s then
		return { regler = function() end, finir = function() end }
	end
	s.Looped, s.Volume = true, 0
	pcall(function() -- seulement la partie régulière de l'enregistrement
		(s :: any).PlaybackRegionsEnabled = true;
		(s :: any).LoopRegion = NumberRange.new(q[1], q[2])
	end)
	s.TimePosition = q[1]
	s:Play()
	local fini = false
	return {
		regler = function(volume: number, vitesse: number?, glisse: number?)
			if not fini then
				TweenService:Create(s, TweenInfo.new(glisse or 0.12, Enum.EasingStyle.Linear), { Volume = math.min(10, gain * volume), PlaybackSpeed = vitesse or 1 }):Play()
			end
		end,
		finir = function(d: number?)
			if fini then
				return
			end
			fini = true
			TweenService:Create(s, TweenInfo.new(d or 0.3), { Volume = 0 }):Play()
			task.delay((d or 0.3) + 0.05, function()
				s:Destroy()
				if jetable then
					jetable:Destroy()
				end
			end)
		end,
	}
end

local function varie(): number
	return 0.95 + math.random() * 0.1
end

-- Gamme pentatonique, celle du koto : toutes les notes vont ensemble. rang : 0, 1, 2…
local GAMME = { 0, 2, 4, 7, 9 }
function Sons.gamme(rang: number): number
	return 2 ^ ((GAMME[rang % 5 + 1] + 12 * (rang // 5)) / 12)
end
-- Petite mélodie de boîte à musique. notes : rangs dans la gamme.
function Sons.melodie(notes: { number }, pas: number, volume: number?, base: number?)
	for i, n in notes do
		task.delay((i - 1) * pas, Sons.jouer, "note", (base or 1) * Sons.gamme(n), volume)
	end
end

---------------------------------------------------------------- les coups
-- Coup d'entraînement. dur : rang du mannequin (1 paille, 9 étoile) ; coup : rang dans l'enchaînement.
function Sons.mannequin(dur: number, coup: number?, ou: any)
	Sons.jouer("poing", (1.12 + (coup or 1) % 3 * 0.05) * varie(), 0.7, ou)
	Sons.jouer("claque", varie(), 0.7, ou)
	Sons.jouer(if dur <= 2 then "bois" else "roche", 1.25 * varie(), 0.6, ou)
end

-- Le poing touche l'air, l'onde part. rang : 1 légère, 3 spéciale ; force : 0 à 1 ; ou : seulement pour le coup d'un autre joueur.
function Sons.depart(rang: number, force: number?, ou: any)
	local f = 0.7 + 0.3 * (force or 1)
	Sons.jouer("poing", (1.02 - rang * 0.08) * varie(), f, ou)
	Sons.jouer("claque", 0.9 * varie(), f, ou)
	Sons.jouer("supersonique", 1.12 - rang * 0.12, f, ou)
	Sons.jouer("grave", 1 - rang * 0.12, 0.5 + rang * 0.2, ou)
	if rang >= 2 then
		Sons.jouer("explosion", 1.1 - rang * 0.1, 0.35 + rang * 0.2, ou)
	end
	if rang == 3 then
		Sons.jouer("enorme", 0.9, f, ou)
		task.delay(0.12, Sons.jouer, "gravats", 0.8, 1, ou)
	end
end

-- Pendant l'attaque, puis au contact (contact = vrai) : { instant ou écart au contact, son, hauteur, volume, contact }
local ATTAQUES: { [string]: { { any } } } = {
	Eclair = { { 0, "eclair", 1.2, 1 }, { 0.03, "fendre", 1.3, 1 }, { 0, "foudre", 1.15, 1, true }, { 0.1, "eclair", 0.9, 0.8, true } },
	Toupie = { { 0.02, "fendre", 0.9, 1 }, { 0.17, "fendre", 1.05, 1 }, { 0.32, "fendre", 1.25, 1.1 }, { 0, "souffle", 1.3, 1, true }, { 0.05, "fouet", 1, 1, true } },
	Dragon = { { 0.02, "grogne", 0.8, 1 }, { 0.2, "feu", 0.9, 1 }, { 0, "cri", 0.72, 1, true }, { 0.02, "feu", 0.75, 1.2, true }, { 0.2, "feu", 0.95, 0.8, true } },
	Pluie = { { 0.12, "fendre", 1.2, 1 }, { 0, "enorme", 1.2, 0.6, true } },
	Meteore = { { 0.1, "souffle", 1.15, 1 }, { 0, "feu", 0.7, 1.2, true }, { 0.06, "eboulis", 0.95, 1, true } },
	Seisme = { { 0.35, "pas", 0.9, 0.9 }, { 0, "tremblement", 0.85, 1.2, true }, { 0.05, "eboulis", 0.8, 1.3, true }, { 0.3, "gravats", 0.75, 1.2, true } },
	Final = { { 0, "energie", 0.8, 1 }, { 0.5, "energie", 0.95, 1.1 }, { 0.95, "energie", 1.15, 1.2 }, { 0, "gong", 0.7, 1, true }, { 0.05, "foudre", 0.8, 0.8, true }, { 0.3, "eboulis", 0.8, 0.9, true } },
}
local MONTEES = { Meteore = "passage", Seisme = "aspire", Final = "aspire", Dragon = "monte", Pluie = "monte" }
-- contact : dans combien de secondes le poing touche.
function Sons.elan(attaque: string, contact: number)
	for _, q in ATTAQUES[attaque] do
		if not q[5] and q[1] < contact then
			task.delay(q[1], Sons.jouer, q[2], q[3], q[4])
		end
	end
	if MONTEES[attaque] then
		Sons.monter(MONTEES[attaque], contact)
	end
end
function Sons.signature(attaque: string, ou: any)
	for _, q in ATTAQUES[attaque] do
		if q[5] then
			task.delay(q[1], Sons.jouer, q[2], q[3], q[4], ou)
		end
	end
end

-- Le verdict du viseur.
function Sons.verdict(v: string)
	if v == "PARFAIT" then
		Sons.melodie({ 0, 2, 4, 5, 7 }, 0.07, 1, 1.2)
		Sons.jouer("magie", 1.1)
		task.delay(0.3, Sons.jouer, "foule", 1.05, 0.9)
	elseif v == "SUPER" then
		Sons.melodie({ 0, 2, 4 }, 0.08, 0.9, 1.1)
	elseif v == "BIEN" then
		Sons.melodie({ 0, 2 }, 0.09, 0.8)
	else
		Sons.jouer("mirliton", 0.85)
	end
end

---------------------------------------------------------------- le voyage du poing géant
-- Chaque monde a son cri quand le poing y entre (0 : le village).
local MONDES = {
	[0] = { "carillon", 1 }, { "carillon", 1.1 }, { "elephant", 1 }, { "singe", 1 }, { "sable", 1 }, { "glace", 1 },
	{ "grenouille", 0.9 }, { "eau", 1 }, { "feu", 0.7 }, { "eclair", 1.2 }, { "soucoupe", 1 },
}
function Sons.monde(i: number)
	local q = MONDES[i] or MONDES[0]
	Sons.jouer(q[1], q[2] * varie())
	if i > 0 then
		Sons.jouer("souffle", 1 + i * 0.03, 0.8)
		Sons.jouer("note", Sons.gamme(i - 1), 0.7)
	end
end

-- La traînée : un grondement de réacteur et un champ d'énergie qui suivent la vitesse, et un souffle à chaque virage.
function Sons.trainee(): { suivre: (number, number, number) -> (), finir: (number?) -> () }
	local reacteur, champ = Sons.boucle("reacteur"), Sons.boucle("champ")
	local prochain, cote, fini = 0, 0, false
	return {
		-- vite : 0 à 1,2 ; tournant : -1 à 1 ; plonge : 0 à 1
		suivre = function(vite: number, tournant: number, plonge: number)
			local ici = os.clock()
			if fini or ici < prochain then
				return
			end
			prochain = ici + 0.1
			reacteur.regler((0.35 + 0.75 * vite) * (1 + 0.5 * plonge), 0.8 + 0.55 * vite + 0.35 * plonge)
			champ.regler(0.4 + 0.6 * vite, 1 + 0.35 * math.abs(tournant) + 0.6 * plonge)
			local sens = if tournant > 0.25 then 1 elseif tournant < -0.25 then -1 else cote
			if sens ~= cote then
				cote = sens
				Sons.jouer("souffle", 1.25 * varie(), 0.7)
			end
		end,
		finir = function(d: number?)
			fini = true
			reacteur.finir(d)
			champ.finir(d)
		end,
	}
end

---------------------------------------------------------------- œufs et créatures
-- Un cran de rareté de plus. i : rang du cran, n : combien.
function Sons.cran(i: number, n: number)
	Sons.jouer("note", Sons.gamme(i - 1), 1)
	Sons.jouer("coquille", 0.9 + i * 0.05, 0.7 + 0.5 * i / n)
	Sons.jouer("battement", 0.85 + i * 0.07, 0.8)
end

-- La coquille s'ouvre.
function Sons.eclore()
	Sons.jouer("coquille", 0.85, 1.6)
	task.delay(0.05, Sons.jouer, "coquille", 1.1, 1.2)
	Sons.jouer("pop", 0.8)
	Sons.jouer("souffle", 1.5, 0.6)
end

-- La créature apparaît. rarete : 1 à 5.
local AIRS = { { 0, 2, 4 }, { 0, 2, 4, 5 }, { 0, 2, 4, 5, 7, 9 }, { 0, 4, 5, 7, 9, 10 }, { 0, 2, 4, 5, 7, 9, 10, 12 } }
function Sons.revelation(rarete: number)
	Sons.melodie(AIRS[rarete], 0.085, 1)
	Sons.jouer("magie", 0.9 + rarete * 0.05, 0.6 + rarete * 0.12)
	if rarete >= 2 then
		Sons.jouer("joie", 1, 0.8)
	end
	if rarete >= 3 then
		Sons.jouer("gloire")
		Sons.jouer("foule", 1, 0.7 + rarete * 0.1)
		task.delay(0.5, Sons.jouer, "fanfare")
	end
	if rarete >= 4 then
		Sons.jouer("gong", 0.8, 1.2)
		Sons.jouer("explosion", 0.9)
	end
end

-- Rugissement d'un monstre géant, d'autant plus grave qu'il est grand. force : 0 à 1 ; ou : la bête.
function Sons.rugir(haut: number, force: number, ou: any)
	local g = math.clamp(34 / haut, 0.62, 1.4) * varie()
	Sons.jouer("rugissement", 0.8 * g, force * 1.2, ou)
	Sons.jouer("grogne", 0.6 * g, force, ou)
	Sons.jouer("tremblement", 0.8 * g, force * 0.7, ou)
	if force > 0.6 then
		task.delay(0.25, Sons.jouer, "cri", 0.6 * g, force * 0.9, ou)
	end
end

-- Baragouin : une syllabe par morceau de texte, aiguë pour les petites créatures.
function Sons.parler(contenu: string, aigu: number, ou: any, volume: number?)
	aigu = math.clamp(aigu, 0.55, 2.2)
	local n = math.clamp(#contenu // 3, 3, 11)
	for i = 0, n - 1 do
		local c = contenu:byte(1 + i * 3 % #contenu) or 97
		task.delay(i * 0.13, Sons.jouer, "syllabe", aigu * (0.62 + c % 13 * 0.05), volume, ou, 0.2)
	end
end

-- Une vraie voix : italienne pour crier le nom, française pour la réplique. Préparée pendant le vol, prête à l'éclosion. Baragouin si Roblox ne la donne pas.
local voix: { [string]: any } = {}
local sortie: any = nil
local file, occupe = {}, false -- Roblox refuse deux voix demandées ensemble : l'une après l'autre
local function charger(contenu: string, numero: string, hauteur: number)
	local o: any = Instance.new("AudioTextToSpeech")
	o.Text, o.VoiceId, o.AutoLocalize = contenu, numero, false
	o.Pitch, o.Volume = hauteur, 1.4
	o.Parent = SoundService
	for essai = 1, 2 do
		if o:LoadAsync() == Enum.AssetFetchStatus.Success then
			sortie = sortie or creer("AudioDeviceOutput", { Name = "SortieVoix" }, SoundService)
			creer("Wire", { SourceInstance = o, TargetInstance = sortie }, o)
			if voix[contenu] == false then
				voix[contenu] = o
				return
			end
			break -- arrivée trop tard : la créature est déjà passée
		end
		task.wait(0.6)
	end
	o:Destroy()
end
function Sons.preparer(contenu: string, grave: boolean?, francais: boolean?)
	if voix[contenu] ~= nil or not Sons.actifs then
		return
	end
	voix[contenu] = false
	table.insert(file, { contenu, if francais then (if grave then "401" else "402") else (if grave then "301" else "302"), if grave then -3 else 2 })
	if occupe then
		return
	end
	occupe = true
	task.spawn(function()
		while file[1] do
			pcall(charger, table.unpack(table.remove(file, 1) :: any))
			task.wait(0.15)
		end
		occupe = false
	end)
end
function Sons.dire(contenu: string, aigu: number)
	local o = voix[contenu]
	if not Sons.actifs then
		return
	elseif o then
		o.TimePosition = 0
		o:Play()
	else
		Sons.parler(contenu, aigu)
	end
end
-- Les voix servies une fois sont rendues, sauf celles qu'on garde.
function Sons.oublier(contenu: string)
	local o = voix[contenu]
	voix[contenu] = nil
	if o then
		task.delay(6, o.Destroy, o)
	end
end

return Sons
