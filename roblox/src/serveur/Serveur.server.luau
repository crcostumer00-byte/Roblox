-- Script serveur : seul maître de la portée, de l'argent et des créatures. Le client ne fait que demander.
local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Biomes = require(Partage.Biomes)
local Config = require(Partage.Config)
local Creatures = require(Partage.Creatures)
local Economie = require(Partage.Economie)
local Objets = require(Partage.Objets)
local Paliers = require(Partage.Paliers)
local Premium = require(Partage.Premium)
local Quetes = require(Partage.Quetes)
local Carte = require(script.Parent.Carte)
local Classement = require(script.Parent.Classement)
local Sauvegarde = require(script.Parent.Sauvegarde)
local Ventes = require(script.Parent.Ventes)

local Evenements = ReplicatedStorage:WaitForChild("Evenements")
local emplacements = workspace:WaitForChild("Carte"):WaitForChild("Emplacements")

local hasard = Random.new()
local function alea(): number
	return hasard:NextNumber()
end

-- Les joueurs se traversent ; seuls les VIP traversent la porte du pavillon.
for _, groupe in { "Joueurs", "JoueursVIP", "Murs", "PorteVIP" } do
	PhysicsService:RegisterCollisionGroup(groupe)
end
PhysicsService:CollisionGroupSetCollidable("Joueurs", "Joueurs", false)
PhysicsService:CollisionGroupSetCollidable("Joueurs", "JoueursVIP", false)
PhysicsService:CollisionGroupSetCollidable("JoueursVIP", "JoueursVIP", false)
PhysicsService:CollisionGroupSetCollidable("JoueursVIP", "PorteVIP", false)

Carte.construire()

-- forcee : rareté imposée au prochain coup par l'aide de test
type Etat = { debut: number?, dernier: number, coup: number, emplacement: Instance?, forcee: number? }
local etats: { [Player]: Etat } = {}

local function repere(emplacement: Instance): BasePart
	return emplacement:WaitForChild("Repere") :: BasePart
end

-- Seuls les VIP traversent la porte invisible du pavillon.
local function groupe(joueur: Player, p: Instance)
	if p:IsA("BasePart") then
		p.CollisionGroup = if joueur:GetAttribute("VIP") then "JoueursVIP" else "Joueurs"
	end
end

local function preparerPersonnage(joueur: Player, personnage: Model)
	for _, p in personnage:GetDescendants() do
		groupe(joueur, p)
	end
	personnage.DescendantAdded:Connect(function(p)
		groupe(joueur, p)
	end)
	local etat = etats[joueur]
	if etat and etat.emplacement then -- on arrive à la porte de son enclos : le chemin mène droit à la ligne de lancement
		task.wait() -- Roblox place d'abord le personnage au point de départ
		local nouveau = joueur:GetAttribute("Index") == "" -- lui arrive sur la ligne, prêt à frapper
		personnage:PivotTo(repere(etat.emplacement).CFrame * CFrame.new(0, 3.5, if nouveau then 16 else Config.CHEMIN - 6))
	end
	local h = personnage:WaitForChild("Humanoid", 10)
	if h then
		h.WalkSpeed = Config.VITESSE
	end
end

local function donnerVIP(joueur: Player)
	joueur:SetAttribute("VIP", true)
	if joueur.Character then
		for _, p in joueur.Character:GetDescendants() do
			groupe(joueur, p)
		end
	end
end

-- Le salon est ouvert à tous tant que le passe VIP n'est pas en vente.
local function suivreVIP(joueur: Player)
	local function maj()
		if not joueur:GetAttribute("VIP") and (Premium.parId.vip.produit == 0 or Premium.possede(joueur, "vip")) then
			donnerVIP(joueur)
		end
	end
	joueur:GetAttributeChangedSignal("Passes"):Connect(maj)
	maj()
end

-- Un joueur sans pass qui touche la porte voit la fenêtre d'achat (au plus une fois toutes les 8 secondes).
local porte = workspace.Carte:FindFirstChild("PorteVIP", true)
if porte then
	local derniere: { [Player]: number } = {}
	porte.Touched:Connect(function(p)
		local joueur = p.Parent and Players:GetPlayerFromCharacter(p.Parent)
		if joueur and not joueur:GetAttribute("VIP") and os.clock() - (derniere[joueur] or -8) >= 8 then
			derniere[joueur] = os.clock()
			Ventes.agir(joueur, "robux", "vip", 0)
		end
	end)
	Players.PlayerRemoving:Connect(function(j)
		derniere[j] = nil
	end)
end

-- Comptoir de la boutique : la touche E ouvre le panneau (affiché par le client).
local comptoir = Carte.position("Comptoir")
if comptoir then
	local ancre = Instance.new("Attachment")
	ancre.Name = "Comptoir"
	ancre.Parent = workspace.Terrain
	ancre.WorldPosition = (comptoir * CFrame.new(0, 4.5, 2)).Position
	local invite = Instance.new("ProximityPrompt")
	invite.Name = "Boutique"
	invite.ObjectText = "Boutique"
	invite.ActionText = "Ouvrir"
	invite.MaxActivationDistance = 12
	invite.RequiresLineOfSight = false
	invite.Parent = ancre
end

local function arrivee(joueur: Player)
	if etats[joueur] then
		return
	end
	local etat: Etat = { debut = nil, dernier = 0, coup = 0, emplacement = nil }
	etats[joueur] = etat
	Sauvegarde.charger(joueur)
	if not joueur.Parent then
		etats[joueur] = nil
		Sauvegarde.oublier(joueur)
		return
	end
	suivreVIP(joueur)
	task.spawn(Ventes.arrivee, joueur)

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for nom, attribut in { ["Portée"] = "Portee", ["Argent"] = "Pieces" } do
		local v = Instance.new("NumberValue")
		v.Name = nom
		v.Value = joueur:GetAttribute(attribut)
		joueur:GetAttributeChangedSignal(attribut):Connect(function()
			v.Value = joueur:GetAttribute(attribut)
		end)
		v.Parent = stats
	end
	stats.Parent = joueur

	for i = 1, Config.NB_EMPLACEMENTS do
		-- on remplit depuis le centre pour que les joueurs se voient
		local n = if i % 2 == 1 then Config.NB_EMPLACEMENTS / 2 - (i - 1) / 2 else Config.NB_EMPLACEMENTS / 2 + i / 2
		local e = emplacements:FindFirstChild(tostring(n))
		if e and (e:GetAttribute("Proprio") or 0) == 0 then
			e:SetAttribute("Proprio", joueur.UserId)
			etat.emplacement = e
			joueur:SetAttribute("Emplacement", e.Name)
			break
		end
	end

	joueur.CharacterAdded:Connect(function(p)
		preparerPersonnage(joueur, p)
	end)
	if joueur.Character then
		preparerPersonnage(joueur, joueur.Character)
	end
end

local function depart(joueur: Player)
	local etat = etats[joueur]
	etats[joueur] = nil
	if etat and etat.emplacement then
		etat.emplacement:SetAttribute("Proprio", 0)
	end
	if joueur:GetAttribute("Portee") then
		Sauvegarde.enregistrer(joueur)
		Classement.enregistrer(joueur)
	end
	Sauvegarde.oublier(joueur)
	Classement.oublier(joueur)
	Ventes.depart(joueur)
end

---------------------------------------------------------------- jeu
-- Attributs du joueur, ou nil si la sauvegarde n'est pas encore chargée.
local function pret(joueur: Player): Etat?
	local etat = etats[joueur]
	return if etat and etat.emplacement and joueur:GetAttribute("Portee") then etat else nil
end

local function chezLui(joueur: Player, etat: Etat): boolean
	local racine = joueur.Character and joueur.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return racine ~= nil and Economie.chezSoi(repere(etat.emplacement :: Instance).CFrame:PointToObjectSpace(racine.Position))
end

local function fraction(v): number? -- nombre valide ramené entre 0 et 1
	return if type(v) == "number" and v == v then math.clamp(v, 0, 1) else nil
end

local function ranger(joueur: Player, enclos, sac)
	joueur:SetAttribute("Enclos", Creatures.ecrire(enclos))
	joueur:SetAttribute("Sac", Creatures.ecrire(sac))
end

local function effets(joueur: Player)
	return Premium.effets(joueur, workspace:GetServerTimeNow())
end
local function aujourdhui(): number
	return Quetes.jour(workspace:GetServerTimeNow())
end
local function avancer(joueur: Player, faits: { [string]: number })
	joueur:SetAttribute("Quetes", Quetes.avancer(joueur:GetAttribute("Quetes"), aujourdhui(), faits))
end

-- Nouvel avancement des mondes : chaque palier passé donne sa récompense, une seule fois.
local function progresser(joueur: Player, texte: string, franchis: { Paliers.Franchi })
	joueur:SetAttribute("Mondes", texte)
	for _, f in franchis do
		local cristaux, argent = Paliers.prime(f)
		joueur:SetAttribute("Cristaux", joueur:GetAttribute("Cristaux") + cristaux)
		joueur:SetAttribute("Pieces", joueur:GetAttribute("Pieces") + argent)
	end
end

-- Un coup sur le mannequin : la portée augmente.
Evenements.Entrainer.OnServerEvent:Connect(function(joueur)
	local etat = pret(joueur)
	local maintenant = os.clock()
	if not etat or maintenant - etat.coup < Config.DELAI_ENTRAINEMENT * 0.8 or not chezLui(joueur, etat) then
		return
	end
	etat.coup = maintenant
	joueur:SetAttribute("Portee", joueur:GetAttribute("Portee") + Economie.mannequins[joueur:GetAttribute("Mannequin")].gain * effets(joueur).entrainement)
	avancer(joueur, { mannequin = 1 })
end)

Evenements.Viser.OnServerEvent:Connect(function(joueur)
	local etat = pret(joueur)
	if etat then
		etat.debut = os.clock()
	end
end)

-- Le coup part. precision : place du curseur sur la cible ; elan : temps d'appui (tous deux de 0 à 1).
Evenements.Frappe.OnServerEvent:Connect(function(joueur, precision, elan)
	local etat = pret(joueur)
	precision, elan = fraction(precision), fraction(elan)
	if not etat or not etat.debut or not precision or not elan then
		return
	end
	local maintenant = os.clock()
	if maintenant - etat.dernier < Config.DELAI_TIR or not chezLui(joueur, etat) then
		return
	end
	-- impossible d'avoir tout son élan juste après avoir appuyé (0.35 : marge pour la connexion)
	elan = math.min(elan, (maintenant - etat.debut) / Config.ELAN + 0.35)
	etat.dernier, etat.debut = maintenant, nil

	local parfait = precision >= Config.PARFAIT
	local bonus, nombre = Objets.bonus(joueur:GetAttribute("Attaques"), joueur:GetAttribute("Gant"))
	local index = joueur:GetAttribute("Index")
	local premium = effets(joueur)
	local portee = Economie.portee(joueur:GetAttribute("Portee"), precision, elan, bonus * Economie.bonusIndex(index) * Premium.portee(joueur))
	local pouvoir = Ventes.consommer(joueur, workspace:GetServerTimeNow())
	local biome, avancee = Biomes.position(portee)
	local des, chance = Economie.lancer(nombre, joueur:GetAttribute("Des"), alea)
	local paliers = Paliers.chance(joueur:GetAttribute("Mondes"))
	chance *= paliers * premium.chance
	if parfait then
		chance *= Config.PARFAIT_CHANCE
		joueur:SetAttribute("Cristaux", joueur:GetAttribute("Cristaux") + 1)
	end
	local etoiles = Economie.evenement(workspace:GetServerTimeNow())
	if etoiles then
		chance *= Config.EVENEMENT_CHANCE
	end
	local creature = Creatures.tirer(biome, chance, alea)
	local double = if pouvoir == "double" then Creatures.tirer(biome, chance, alea) else nil
	local premier = index == ""
	if premier then -- le tout premier œuf : jamais la plus banale, et de quoi s'offrir un gant tout de suite
		etat.forcee = etat.forcee or 2
	end
	if etat.forcee then
		creature.id = Biomes.liste[biome].creatures[etat.forcee].id
		etat.forcee = nil
	end
	progresser(joueur, Paliers.ajouter(joueur:GetAttribute("Mondes"), Paliers.points(precision, Biomes.parId[creature.id].rarete), biome))
	local prime = Economie.prime(biome) * premium.argent + (if premier then Config.BIENVENUE else 0)
	joueur:SetAttribute("Pieces", joueur:GetAttribute("Pieces") + prime)

	-- dans l'enclos s'il reste une place, sinon dans le sac ; sac plein : la moins bonne du sac est vendue
	local enclos, sac = Creatures.lire(joueur:GetAttribute("Enclos")), Creatures.lire(joueur:GetAttribute("Sac"))
	local function recevoir(c: Creatures.Creature): boolean -- vrai si l'espèce est nouvelle
		local vus = joueur:GetAttribute("Index")
		table.insert(if #enclos < joueur:GetAttribute("Places") then enclos else sac, c)
		if Economie.lireIndex(vus)[c.id] then
			return false
		end
		joueur:SetAttribute("Index", vus .. (if vus ~= "" then "," else "") .. c.id)
		return true
	end
	local nouvelle = recevoir(creature)
	local doubleNouvelle = double ~= nil and recevoir(double)
	while #sac > Config.SAC_MAX do
		local pire = 1
		for i, c in sac do
			if Creatures.revenu(c) < Creatures.revenu(sac[pire]) then
				pire = i
			end
		end
		joueur:SetAttribute("Pieces", joueur:GetAttribute("Pieces") + Creatures.revenu(table.remove(sac, pire)) * Config.VENTE)
	end
	ranger(joueur, enclos, sac)
	avancer(joueur, {
		ondes = 1, biomes = biome, parfaits = if parfait then 1 else 0, supers = if precision >= Config.SUPER then 1 else 0,
		etoiles = if etoiles then 1 else 0,
		rares = (if Biomes.parId[creature.id].rarete >= 2 then 1 else 0) + (if double and Biomes.parId[double.id].rarete >= 2 then 1 else 0),
	})

	Evenements.Onde:FireAllClients({
		joueur = joueur.UserId, emplacement = etat.emplacement.Name, attaque = Objets.jouee(joueur:GetAttribute("Attaque"), precision),
		precision = precision, parfait = parfait, portee = portee, biome = biome, avancee = avancee,
		des = des, chance = chance, paliers = paliers, etoiles = etoiles, creature = creature, nouvelle = nouvelle, prime = prime,
		passe = premium.chance, pouvoir = pouvoir, double = double, doubleNouvelle = doubleNouvelle,
	})
end)

-- Panneaux en bois et dés dorés.
Evenements.Ameliorer.OnServerEvent:Connect(function(joueur, quoi)
	if not pret(joueur) then
		return
	end
	local pieces = joueur:GetAttribute("Pieces")
	if quoi == "mannequin" then
		local n = joueur:GetAttribute("Mannequin") + 1
		local m = Economie.mannequins[n]
		if m and pieces >= m.prix then
			joueur:SetAttribute("Pieces", pieces - m.prix)
			joueur:SetAttribute("Mannequin", n)
		end
	elseif quoi == "places" then
		local places = joueur:GetAttribute("Places")
		local prix = Economie.places[places]
		if prix and pieces >= prix then
			joueur:SetAttribute("Pieces", pieces - prix)
			joueur:SetAttribute("Places", places + 2)
		end
	elseif quoi == "de" then
		local des, cristaux = joueur:GetAttribute("Des"), joueur:GetAttribute("Cristaux")
		if des < Economie.DES_MAX and cristaux >= Economie.coutDe(des) then
			joueur:SetAttribute("Cristaux", cristaux - Economie.coutDe(des))
			joueur:SetAttribute("Des", des + 1)
		end
	end
end)

-- Créatures : poser (sac vers enclos), retirer, vendre (du sac), toutVendre, meilleures. i : rang dans la liste.
Evenements.Creature.OnServerEvent:Connect(function(joueur, action, i)
	if not pret(joueur) then
		return
	end
	local enclos, sac = Creatures.lire(joueur:GetAttribute("Enclos")), Creatures.lire(joueur:GetAttribute("Sac"))
	local places = joueur:GetAttribute("Places")
	local rang = if type(i) == "number" and i % 1 == 0 then i else 0
	local gain, vendues = 0, 0
	if action == "poser" and sac[rang] and #enclos < places then
		table.insert(enclos, table.remove(sac, rang))
	elseif action == "retirer" and enclos[rang] and #sac < Config.SAC_MAX then
		table.insert(sac, table.remove(enclos, rang))
	elseif action == "vendre" and sac[rang] then
		gain, vendues = Creatures.revenu(table.remove(sac, rang)) * Config.VENTE, 1
	elseif action == "toutVendre" then
		gain, vendues = Creatures.total(sac) * Config.VENTE, #sac
		sac = {}
	elseif action == "meilleures" then
		enclos, sac = Creatures.meilleures(enclos, sac, places)
	else
		return
	end
	if gain > 0 then
		joueur:SetAttribute("Pieces", joueur:GetAttribute("Pieces") + gain)
		avancer(joueur, { ventes = vendues })
	end
	ranger(joueur, enclos, sac)
end)

-- Récompense d'une quête du jour (1 à 3) ou du coffre (4).
Evenements.Reclamer.OnServerEvent:Connect(function(joueur, i)
	if not pret(joueur) then
		return
	end
	local revenu = Creatures.total(Creatures.lire(joueur:GetAttribute("Enclos")))
	local texte, cristaux, argent = Quetes.reclamer(joueur:GetAttribute("Quetes"), aujourdhui(), i, revenu)
	if texte then
		joueur:SetAttribute("Quetes", texte)
		joueur:SetAttribute("Cristaux", joueur:GetAttribute("Cristaux") + cristaux)
		joueur:SetAttribute("Pieces", joueur:GetAttribute("Pieces") + argent)
	end
end)

-- Boutique : attaques et gants. Toutes les règles sont dans Objets.acheter.
Evenements.Acheter.OnServerEvent:Connect(function(joueur, genre, id)
	if not pret(joueur) then
		return
	end
	local avoir = {}
	for _, c in { "Pieces", "Attaques", "Attaque", "Gants", "Gant" } do
		avoir[c] = joueur:GetAttribute(c)
	end
	for c, v in Objets.acheter(genre, id, avoir) or {} do
		joueur:SetAttribute(c, v)
	end
end)

-- Boutique Robux : acheter, équiper, activer son pouvoir.
Evenements.Premium.OnServerEvent:Connect(function(joueur, action, id)
	if pret(joueur) then
		Ventes.agir(joueur, action, id, workspace:GetServerTimeNow())
	end
end)

-- Aide de test, dans Studio seulement. La partie n'est alors plus sauvegardée.
-- rarete : 1 à 5, le prochain coup donne une créature de cette rareté (pour voir son animation).
Evenements.Essai.OnServerEvent:Connect(function(joueur, rarete)
	local etat = pret(joueur)
	if RunService:IsStudio() and etat and typeof(rarete) == "number" and Creatures.raretes[rarete] then
		joueur:SetAttribute("Essai", true)
		etat.forcee = rarete
	elseif RunService:IsStudio() and joueur:GetAttribute("Portee") then
		joueur:SetAttribute("Essai", true)
		joueur:SetAttribute("Pieces", joueur:GetAttribute("Pieces") * 10 + 1e6)
		joueur:SetAttribute("Portee", joueur:GetAttribute("Portee") * 10)
		joueur:SetAttribute("Cristaux", joueur:GetAttribute("Cristaux") + 20)
		-- le monde en cours avance de 30 %
		progresser(joueur, Paliers.ajouter(joueur:GetAttribute("Mondes"), 30, #Biomes.liste))
		-- toutes les quêtes finies, et un retour après huit heures d'absence
		local faits = {}
		for _, q in Quetes.genres do
			faits[q.id] = 1e3
		end
		avancer(joueur, faits)
		local gain, duree = Quetes.absence(Config.ABSENCE_MAX, Creatures.total(Creatures.lire(joueur:GetAttribute("Enclos"))))
		joueur:SetAttribute("Pieces", joueur:GetAttribute("Pieces") + gain)
		joueur:SetAttribute("Absence", duree)
		joueur:SetAttribute("GainAbsence", gain)
	end
end)

Players.PlayerAdded:Connect(arrivee)
Players.PlayerRemoving:Connect(depart)
for _, j in Players:GetPlayers() do
	task.spawn(arrivee, j)
end

-- Les créatures de l'enclos rapportent chaque seconde.
task.spawn(function()
	while true do
		task.wait(1)
		for joueur in etats do
			local gain = Creatures.total(Creatures.lire(joueur:GetAttribute("Enclos")))
			if gain > 0 then
				gain *= effets(joueur).argent
				joueur:SetAttribute("Pieces", joueur:GetAttribute("Pieces") + gain)
			end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(Config.SAUVEGARDE_AUTO)
		for _, j in Players:GetPlayers() do
			if etats[j] and j:GetAttribute("Portee") then
				task.spawn(function()
					Sauvegarde.enregistrer(j)
					Classement.enregistrer(j)
				end)
			end
		end
	end
end)

-- Classement : présents toutes les 10 secondes, scores enregistrés toutes les 2 minutes.
task.spawn(function()
	local n = 0
	while true do
		if n % 12 == 0 then
			Classement.relire()
		end
		n += 1
		Classement.afficher(workspace.Carte)
		task.wait(if n == 1 then 3 else 10)
	end
end)

game:BindToClose(function()
	local restants = 0
	for _, j in Players:GetPlayers() do
		if etats[j] and j:GetAttribute("Portee") then
			restants += 1
			task.spawn(function()
				Sauvegarde.enregistrer(j)
				restants -= 1
			end)
		end
	end
	local limite = os.clock() + 20
	while restants > 0 and os.clock() < limite do
		task.wait(0.1)
	end
end)
