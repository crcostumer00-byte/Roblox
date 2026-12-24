-- Chef d'orchestre côté joueur : entrées, visée, coup de poing, voyage de l'onde, entraînement.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Attaques = require(Partage.Attaques)
local Biomes = require(Partage.Biomes)
local Config = require(Partage.Config)
local Creatures = require(Partage.Creatures)
local Economie = require(Partage.Economie)
local Objets = require(Partage.Objets)
local Paliers = require(Partage.Paliers)
local Premium = require(Partage.Premium)
local Quetes = require(Partage.Quetes)

local carte = workspace:WaitForChild("Carte")
while not carte:GetAttribute("Prete") do -- le serveur pose le village
	carte:GetAttributeChangedSignal("Prete"):Wait()
end
local finirChargement = require(script.Parent.Chargement)() -- avant les autres modules : ils se servent des modèles

local Bestiaire = require(script.Parent.Bestiaire)
local Boutique = require(script.Parent.Boutique)
local BoutiquePremium = require(script.Parent.BoutiquePremium)
local Corps = require(script.Parent.Corps)
local Cosmetiques = require(script.Parent.Cosmetiques)
local Decor = require(script.Parent.Decor)
local Effets = require(script.Parent.Effets)
local Enclos = require(script.Parent.Enclos)
local Energie = require(script.Parent.Energie)
local Fluidite = require(script.Parent.Fluidite)
local Gants = require(script.Parent.Gants)
local Geants = require(script.Parent.Geants)
local Promeneurs = require(script.Parent.Promeneurs)
local Index = require(script.Parent.Index)
local Interface = require(script.Parent.Interface)
local Maillages = require(script.Parent.Maillages)
local MesCreatures = require(script.Parent.MesCreatures)
local MesQuetes = require(script.Parent.MesQuetes)
local Monde = require(script.Parent.Monde)
local Mondes = require(script.Parent.Mondes)
local Palmares = require(script.Parent.Palmares)
local Poing = require(script.Parent.Poing)
local Reglages = require(script.Parent.Reglages)
local Sons = require(script.Parent.Sons)
local Spectacle = require(script.Parent.Spectacle)
local Ville = require(script.Parent.Ville)
local Visee = require(script.Parent.Visee)
local Voyage = require(script.Parent.Voyage)

local Evenements = ReplicatedStorage:WaitForChild("Evenements")
local emplacements = carte:WaitForChild("Emplacements")
local moi = Players.LocalPlayer
local C, K = Config.COULEURS, Interface.COULEURS

local DISTANCE_EFFETS = 300
local CHEZ_SOI = 128 -- jusqu'au bout de l'enclos
local RECUL = 3.4 -- le joueur frappe à cette distance du torii
local TAP = 0.12 -- un appui plus court n'est pas une visée
local BREF = 0.4 -- sur le gros bouton : relâché avant, la lunette reste ouverte et le clic suivant frappe

local etat = "libre" -- libre | visee | frappe | voyage | entrainement
local numero = 0 -- change à chaque coup ou interruption
local debut = 0
local maintenu = false
local arme = false -- la lunette a été ouverte d'une touche brève : le prochain appui frappe
local appuiBref, heureAppui = false, 0 -- appui sur le gros bouton ou sur F, et quand il a commencé
local appui = 0 -- numéro de l'appui en cours
local doigt: InputObject? = nil -- doigt qui vise, sur écran tactile
local recu = nil -- réponse du serveur au coup en cours
local contours: { [Model]: Highlight } = {}

local function baseDe(nom: string?): CFrame?
	local e = nom and emplacements:FindFirstChild(nom)
	local repere = e and e:FindFirstChild("Repere") :: BasePart?
	return repere and repere.CFrame * CFrame.new(0, -repere.Size.Y / 2, 0)
end
local function maBase(): CFrame?
	return baseDe(moi:GetAttribute("Emplacement"))
end

---------------------------------------------------------------- personnages
local function encrer(joueur: Player)
	local function ajouter(p: Model)
		contours[p] = Effets.contourPersonnage(p)
		p.Destroying:Once(function()
			contours[p] = nil
		end)
	end
	joueur.CharacterAdded:Connect(ajouter)
	if joueur.Character then
		ajouter(joueur.Character)
	end
end
Players.PlayerAdded:Connect(encrer)
for _, j in Players:GetPlayers() do
	encrer(j)
end

local function bloquer(personnage: Model, oui: boolean)
	local h = personnage:FindFirstChildOfClass("Humanoid")
	if h then
		h.WalkSpeed = if oui then 0 else Config.VITESSE
		h.JumpHeight = if oui then 0 else 7.2
		h.AutoRotate = not oui
	end
end

-- Personnage vivant et debout, ou nil.
local function valide(): (Model?, BasePart?, Humanoid?)
	local personnage = moi.Character
	local racine = personnage and personnage:FindFirstChild("HumanoidRootPart") :: BasePart?
	local h = personnage and personnage:FindFirstChildOfClass("Humanoid")
	if personnage and racine and h and h.Health > 0 and not h.Sit then
		return personnage, racine, h
	end
	return nil
end

-- Pose le personnage au sol à cet endroit, tourné vers -z.
local function placer(personnage: Model, racine: BasePart, h: Humanoid, sol: CFrame)
	local arrivee = sol * CFrame.new(0, h.HipHeight + racine.Size.Y / 2, 0)
	Effets.trainee(racine.Position, arrivee.Position)
	personnage:PivotTo(arrivee * racine.CFrame:ToObjectSpace(personnage:GetPivot()))
	racine.AssemblyLinearVelocity = Vector3.zero
	bloquer(personnage, true)
end

---------------------------------------------------------------- consigne du haut
local chezSoi = false
local function consigne()
	if etat ~= "libre" then
		return
	end
	local portee, index = moi:GetAttribute("Portee") or 0, moi:GetAttribute("Index") or ""
	Interface.objectif(if not chezSoi then ""
		elseif index ~= "" and portee < Config.PORTEE_DEPART + 15 then "FRAPPE LE MANNEQUIN POUR GAGNER DE LA PORTÉE"
		elseif index == "" then ""
		elseif UserInputService.TouchEnabled then "TOUCHE LE BOUTON POUR VISER"
		else "MAINTIENS LE CLIC POUR VISER")
	Interface.guider(chezSoi and index == "")
end

local function changer(nouvel: string)
	etat = nouvel
	Interface.etat(if nouvel == "frappe" or nouvel == "voyage" then "cinema" else nouvel)
	ProximityPromptService.Enabled = nouvel == "libre"
	Effets.lumiere(if nouvel == "visee" or nouvel == "voyage" then nouvel else "libre")
	Enclos.retenir(nouvel == "frappe" or nouvel == "voyage") -- la créature gagnée reste une surprise jusqu'à l'œuf
	consigne()
	if nouvel == "libre" then
		Mondes.maj(true)
		MesQuetes.annoncer()
	end
end

local function liberer()
	numero += 1
	Monde.toutMontrer(false)
	Effets.champ(0)
	if moi.Character then
		bloquer(moi.Character, false)
	end
	changer("libre")
end

---------------------------------------------------------------- 1. viser
local function elan(): number
	return math.clamp((os.clock() - debut) / Config.ELAN, 0, 1)
end

-- Portée du coup pour une précision donnée, avec tous les bonus (même calcul que le serveur).
local function porteePour(precision: number, e: number?): number
	local bonus = Objets.bonus(moi:GetAttribute("Attaques"), moi:GetAttribute("Gant"))
	return Economie.portee(moi:GetAttribute("Portee") or Config.PORTEE_DEPART, precision, e or elan(), bonus * Economie.bonusIndex(moi:GetAttribute("Index")) * Premium.portee(moi))
end

local function viser(touche: InputObject?)
	local base = maBase()
	local personnage, racine, h = valide()
	if etat ~= "libre" or not base or not personnage or not racine or not h or not Monde.pret() then
		return
	end
	if (racine.Position - base.Position).Magnitude > CHEZ_SOI then
		return
	end
	Effets.finPrise(true)
	placer(personnage, racine, h, base * CFrame.new(0, 0, RECUL * Poing.echelle(personnage)))
	debut = os.clock()
	Poing.charger(personnage)
	arme = false
	Evenements.Viser:FireServer()
	Sons.jouer("charge", 0.8)
	Monde.toutMontrer(true)
	changer("visee")
	Interface.objectif("")
	Visee.ouvrir(base, touche, porteePour, moi:GetAttribute("PouvoirArme") == "temps")
	Effets.cadrer(Visee.camera, 0.22)
end

local function annuler()
	if etat ~= "visee" then
		return
	end
	Visee.fermer()
	Effets.finPrise(true)
	if moi.Character then
		Poing.arreter(moi.Character)
	end
	liberer()
end
Visee.surAnnuler = annuler

---------------------------------------------------------------- 2. frapper
local BLANC = Color3.new(1, 1, 1)

-- Coup intermédiaire d'une rafale : petit choc dans l'air.
local function toucheLegere(base: CFrame, personnage: Model, cestMoi: boolean)
	local main = Poing.mainAvancee(personnage, base)
	if not main then
		return
	end
	local point = main.Position + base.LookVector * 0.6
	Effets.etoile(point, -base.LookVector, 0.7, C.jaune)
	Effets.onde(CFrame.lookAt(point, point + base.LookVector), 0.3, 2.6, C.jaune, 0.2)
	Sons.jouer("choc", 1.3 + math.random() * 0.3, 0.5)
	if cestMoi then
		Effets.secouer(0.25)
	end
end

-- Le poing touche l'air : l'onde naît ici. Renvoie la durée de l'arrêt sur image.
local function contact(base: CFrame, personnage: Model, nom: string, precision: number, cestMoi: boolean): number
	local rang = Spectacle.rang(nom)
	local force = 0.35 + precision * 0.65
	local gel = 0.1 + rang * 0.035
	local main = Poing.main(personnage, nom)
	local point = (if main then main.Position else personnage:GetPivot().Position) + base.LookVector * 0.8
	local face = CFrame.lookAt(point, point + base.LookVector) -- +z vers le joueur
	local sol = base * CFrame.new(base:PointToObjectSpace(point).X, 0, RECUL)
	Poing.figer(personnage, gel)
	Effets.etoile(point, -base.LookVector, 0.8 + force * 1.2, if precision >= Config.PARFAIT then C.jaune else C.rouge)
	Spectacle.contact(nom, face, sol, force)
	Effets.nuages((sol * CFrame.new(0, 0.5, -2)).Position, base.LookVector * 9, 6, C.papier, 1.1)
	Sons.depart(rang)
	if cestMoi then
		local teinte = Spectacle.couleur(nom)
		task.spawn(Effets.imageImpact, { contours[personnage] }, gel, ({ { teinte }, { C.jaune, teinte }, { C.jaune, teinte, C.rouge } })[rang])
		task.delay(gel, function()
			Effets.champ(22 * force)
			Effets.secouer(1 + force * 1.6)
			Effets.lignes(0.55 + force * 0.4, 0.3)
			task.wait(0.14)
			Effets.champ(0)
		end)
	end
	return gel
end

-- Plans d'anime avant le coup : le corps entier qui se charge, le regard sur fond de couleur, puis le poing qui devient géant.
local energie: any = nil
local function lacher(explose: boolean?)
	if energie then
		if explose then
			energie.exploser()
		else
			energie.finir()
		end
		energie = nil
	end
	Effets.finFond()
end
local function prendreElan(personnage: Model, nom: string, sol: CFrame, suite: () -> ())
	local tete, main = personnage:FindFirstChild("Head"), Poing.main(personnage, nom)
	lacher()
	if Effets.calme() or not tete or not main then
		return suite()
	end
	local rang, couleur = Spectacle.rang(nom), Gants.sillage(moi) or Spectacle.couleur(nom)
	energie = Energie.charger(main, sol, couleur, rang)
	if not Reglages.gros then
		energie.poing(0.4)
		return suite()
	end
	local duree = 1.05 + 0.15 * rang
	local depart, tour, plan = os.clock(), sol.Rotation, 0
	Spectacle.concentrer(nom, sol, duree)
	Sons.jouer("charge", 1.3)
	Effets.lignes(0.4, duree * 0.42, couleur)
	Effets.cadrer(function()
		local u = math.clamp((os.clock() - depart) / duree, 0, 1)
		if u < 0.42 then -- 1. en contre-plongée, la caméra tourne autour de lui pendant que les pierres montent
			local v = Bestiaire.doux(u / 0.42)
			local milieu = (sol * CFrame.new(0, 3.1 + v * 0.5, 0)).Position
			return CFrame.lookAt(milieu + tour * CFrame.Angles(0, 0.95 - v * 0.75, 0) * Vector3.new(0, -2.2 + v * 0.9, -12.5 + v * 3), milieu) * CFrame.Angles(0, 0, 0.1 - 0.16 * v), 62 - 8 * v
		elseif u < 0.68 then -- 2. le regard
			if plan < 2 then
				plan = 2
				Effets.fond(couleur, 13)
				Sons.jouer("tic", 0.7)
			end
			local v = (u - 0.42) / 0.26
			local but = tete.Position + Vector3.new(0, 0.1, 0)
			return CFrame.lookAt(but + tour * Vector3.new(1.7 - v * 0.7, -0.2, -5.4 + v * 1.1), but) * CFrame.Angles(0, 0, -0.1), 40 - 10 * v
		end
		if plan < 3 then -- 3. le poing
			plan = 3
			Effets.finFond()
			Effets.lignes(0.7, duree * 0.32, couleur)
			Effets.secouer(0.5)
			Sons.jouer("charge", 1.7)
			if energie then
				energie.poing(0.34 + rang * 0.05)
			end
		end
		local v = Bestiaire.doux((u - 0.68) / 0.32)
		local but = main.Position + tour * Vector3.new(0, 0.2, -0.8)
		return CFrame.lookAt(but + tour * Vector3.new(6.4 - v * 1.6, 1.4 + v * 0.4, -5.4 + v * 1.6), but) * CFrame.Angles(0, 0, 0.14 - 0.1 * v), 56 - 8 * v
	end)
	task.delay(duree, suite)
end

local function relacher()
	maintenu, arme = false, false
	if etat ~= "visee" then
		return
	end
	local base, personnage = maBase(), valide()
	if not base or not personnage then
		return annuler()
	end
	local e = elan()
	local precision = Visee.fermer()
	changer("frappe")
	numero += 1
	local coup = numero
	recu = nil
	Evenements.Frappe:FireServer(precision, e)
	Voyage.verdict(precision)

	local nom = Objets.jouee(moi:GetAttribute("Attaque") or "Eclair", precision)
	local attaque = Attaques.attaques[nom]
	local rythme = Spectacle.rythme(nom)
	local tContact = attaque.touches[#attaque.touches] / rythme
	local sol = base * CFrame.new(0, 0, RECUL * Poing.echelle(personnage))
	prendreElan(personnage, nom, sol, function()
		if coup ~= numero then
			return
		end
		Sons.elan(nom)
		Spectacle.jouer(personnage, nom, sol, Gants.sillage(moi), function()
			return coup == numero
		end)
		if Spectacle.rang(nom) > 1 then
			Effets.lignes(0.3, tContact)
		end
		if attaque.etoile then
			task.delay(attaque.etoile / rythme, function()
				local main = Poing.main(personnage, nom)
				if main and coup == numero then
					Effets.eclatPoing(main, tContact - attaque.etoile / rythme)
					Sons.jouer("charge", 1.6)
				end
			end)
		end
		Effets.finPrise(true)
		if energie then -- le poing géant grossit encore pendant le geste
			energie.serrer()
			energie.poing(0.2)
			task.delay(math.max(0, tContact - 0.2), function()
				if energie and coup == numero then
					energie.poing(0.3)
				end
			end)
		end
		Poing.frapper(personnage, nom, function()
			if coup == numero then
				toucheLegere(base, personnage, true)
			end
		end, function()
			-- connexion lente : le poing reste figé jusqu'à la réponse du serveur
			local limite = os.clock() + 1.5
			while not recu and os.clock() < limite and coup == numero do
				Poing.figer(personnage, 0.1)
				task.wait()
			end
			if coup ~= numero then
				return
			end
			local d = recu
			if not d then -- coup refusé par le serveur
				lacher()
				Effets.finPrise(true)
				Poing.arreter(personnage)
				return liberer()
			end
			local gel = contact(base, personnage, nom, precision, true)
			lacher(true)
			task.wait(gel + 0.34) -- le temps de voir le choc et la fin du geste
			if coup ~= numero then
				return
			end
			changer("voyage")
			local couleur, style = Cosmetiques.onde(moi, Gants.sillage(moi) or Spectacle.couleur(nom))
			Voyage.jouer(d, base, couleur, style, function()
				Effets.volet(couleur)
				Effets.finPrise(true)
				Poing.arreter(personnage)
				liberer()
				Mondes.tropCourt(d.biome)
			end)
		end, rythme)
		Effets.filmer(sol, Poing.echelle(personnage), attaque.camera, function()
			return Poing.temps(personnage)
		end)
	end)
end

Evenements.Onde.OnClientEvent:Connect(function(d)
	if d.joueur == moi.UserId then
		recu = d
		return
	end
	local joueur = Players:GetPlayerByUserId(d.joueur)
	-- tout le serveur apprend une très rare, une fois que son propriétaire l'a découverte
	for _, c in { d.creature, d.double } do
		local rarete = Biomes.parId[c.id].rarete
		if joueur and rarete >= 4 then
			task.delay(Voyage.duree(d.biome) + 11, Interface.annoncer, `{joueur.Name} : {Creatures.raretes[rarete].nom} ! {Creatures.nom(c)}`, Creatures.raretes[rarete].couleur)
		end
	end
	-- les autres : l'attaque, puis l'onde qui s'éloigne
	local personnage = joueur and joueur.Character
	local base = baseDe(d.emplacement)
	if not joueur or not personnage or not base or (workspace.CurrentCamera.CFrame.Position - base.Position).Magnitude > DISTANCE_EFFETS then
		return
	end
	Spectacle.jouer(personnage, d.attaque, base * CFrame.new(0, 0, RECUL), Gants.sillage(joueur), function()
		return true
	end)
	Poing.frapper(personnage, d.attaque, function()
		toucheLegere(base, personnage, false)
	end, function()
		contact(base, personnage, d.attaque, d.precision, false)
		Voyage.depart(base, Cosmetiques.onde(joueur, Gants.sillage(joueur) or Spectacle.couleur(d.attaque)))
	end, Spectacle.rythme(d.attaque))
end)

---------------------------------------------------------------- 3. s'entraîner sur le mannequin
-- Barre du bas : le monde où irait un coup parfait, et le chemin déjà fait vers le suivant.
local function majEntrainement()
	local portee = porteePour(1, 1)
	local n, avancee = Biomes.position(portee)
	local suivant = Biomes.liste[n + 1]
	Interface.entrainement(if suivant then `VERS LE MONDE {n + 1}` else "DERNIER MONDE", avancee, if suivant then `{Economie.format(portee)} / {Economie.format(suivant.seuil)}` else Economie.format(portee))
end
local dernierCoup = 0
local function coupEntrainement()
	local personnage = valide()
	local base = maBase()
	if etat ~= "entrainement" or not personnage or not base or os.clock() - dernierCoup < Config.DELAI_ENTRAINEMENT then
		return
	end
	dernierCoup = os.clock()
	Evenements.Entrainer:FireServer()
	local niveau = moi:GetAttribute("Mannequin") or 1
	Poing.frapper(personnage, "Eclair", function() end, function()
		if etat ~= "entrainement" then
			return
		end
		local main = Poing.main(personnage, "Eclair")
		if main then
			Effets.etoile(main.Position + base.LookVector * 0.4, -base.LookVector, 0.8, C.jaune)
		end
		Enclos.toucher(moi:GetAttribute("Emplacement"))
		Effets.secouer(0.3)
		Sons.mannequin(niveau)
		local bonus = Objets.bonus(moi:GetAttribute("Attaques"), moi:GetAttribute("Gant")) * Economie.bonusIndex(moi:GetAttribute("Index"))
		Interface.envoler("+" .. Economie.format(Economie.mannequins[niveau].gain * bonus * Premium.effets(moi, workspace:GetServerTimeNow()).entrainement), Interface.COULEURS.portee, 0.5 + math.random() * 0.12, 0.42, "portee")
	end)
end

local function entrainer()
	local base = maBase()
	local personnage, racine, h = valide()
	if etat ~= "libre" or not base or not personnage or not racine or not h or (racine.Position - base.Position).Magnitude > CHEZ_SOI then
		return
	end
	majEntrainement()
	local ici = base * Enclos.MANNEQUIN
	placer(personnage, racine, h, ici * CFrame.new(-0.6, 0, 3.6 * Poing.echelle(personnage)))
	changer("entrainement")
	Interface.objectif(if UserInputService.TouchEnabled then "TOUCHE LE POING POUR FRAPPER" else "CLIQUE POUR FRAPPER")
	Effets.cadrer(function()
		return CFrame.lookAt((ici * CFrame.new(8.5, 6.4, 9)).Position, (ici * CFrame.new(0.2, 3.4, 1)).Position), 58
	end, 0.4)
end

local function quitter()
	if etat == "entrainement" then
		maintenu = false
		Effets.finPrise()
		if moi.Character then
			Poing.arreter(moi.Character)
		end
		liberer()
	end
end
Interface.surQuitter = quitter
Interface.surEntrainer = entrainer

---------------------------------------------------------------- entrées
local function armer()
	arme = etat == "visee"
	if arme then
		Visee.consigner(if UserInputService.TouchEnabled then "GLISSE LE DOIGT, RELÂCHE AU CENTRE" else "CLIQUE QUAND LA CROIX EST AU CENTRE")
	end
end
-- bref : même un appui court ouvre la lunette (gros bouton, touche F) ; il faut alors un second appui pour frapper.
local function appuyer(touche: InputObject?, bref: boolean?)
	if Interface.ouverte() and Interface.ouverte() ~= "MesCreatures" then
		return
	end
	maintenu = true
	doigt = touche
	appui += 1
	appuiBref, heureAppui = bref == true, os.clock()
	if etat == "visee" then
		if not arme then
			return
		elseif touche then -- le doigt glisse pour viser, on frappe quand il se lève
			arme = false
			Visee.suivre(touche)
			return
		end
		return relacher()
	end
	local ici = appui
	if etat == "entrainement" then
		coupEntrainement()
	elseif etat == "libre" then
		task.delay(TAP, function()
			if appui == ici and (maintenu or bref) and etat == "libre" then
				viser(touche)
				if not maintenu then
					armer()
				end
			end
		end)
	end
end
Interface.surAppui = appuyer

local function ameliorer(quoi: string, monnaie: string, prix: number?)
	if prix and (moi:GetAttribute(monnaie) or 0) >= prix then
		Sons.jouer("achat", 1.2)
		Evenements.Ameliorer:FireServer(quoi)
	else
		Sons.jouer("tic", 0.6)
	end
end
Boutique.surDe = function()
	local dores = moi:GetAttribute("Des") or 0
	ameliorer("de", "Cristaux", if dores < Economie.DES_MAX then Economie.coutDe(dores) else nil)
end
Boutique.surObjet = function(genre: string, id: string)
	local avoir = {}
	for _, a in { "Pieces", "Attaques", "Attaque", "Gants", "Gant" } do
		avoir[a] = moi:GetAttribute(a) or (if a == "Pieces" then 0 else "")
	end
	local r = Objets.acheter(genre, id, avoir) -- même règle que le serveur, pour répondre tout de suite par un son
	if r then
		Sons.jouer("achat", if r.Pieces then 0.9 else 1.4)
		Evenements.Acheter:FireServer(genre, id)
	else
		Sons.jouer("tic", 0.6)
	end
end
Boutique.surEssai = function(rarete: number?)
	Evenements.Essai:FireServer(rarete)
	if rarete then
		Interface.ouvrir(nil)
		Interface.annoncer(`PROCHAIN COUP : {Creatures.raretes[rarete].nom}`, Creatures.raretes[rarete].couleur)
	end
end
BoutiquePremium.surAction = function(action: string, id: string)
	local o = Premium.parId[id]
	local refuse = action == "cristaux" and (moi:GetAttribute("Cristaux") or 0) < o.cristaux or action == "equiper" and not Premium.CHAMPS[o.genre]
	Sons.jouer(if refuse then "tic" else "achat", if refuse then 0.6 elseif action == "equiper" then 1.4 else 1)
	if not refuse then
		Evenements.Premium:FireServer(action, id)
	end
end

---------------------------------------------------------------- pouvoir : bouton de gauche ou touche R
local ouvrirPouvoirs = function()
	BoutiquePremium.page("Pouvoirs")
	if Interface.ouverte() ~= "Premium" then
		Interface.ouvrir("Premium")
	end
end
local function attentePouvoir(): number
	return (moi:GetAttribute("PouvoirPret") or 0) - workspace:GetServerTimeNow()
end
local function activerPouvoir()
	if etat ~= "libre" then
		return
	elseif not Premium.equipe(moi, "pouvoir") then
		return ouvrirPouvoirs()
	elseif attentePouvoir() > 0 or (moi:GetAttribute("PouvoirArme") or "") ~= "" then
		return Sons.jouer("tic", 0.6)
	end
	Sons.jouer("charge", 1.4)
	Evenements.Premium:FireServer("activer")
end
Interface.surPouvoir = activerPouvoir
local function majPouvoir()
	local o, reste = Premium.equipe(moi, "pouvoir"), attentePouvoir()
	local pluie = (moi:GetAttribute("PluieFin") or 0) - workspace:GetServerTimeNow()
	local arme = Premium.parId[moi:GetAttribute("PouvoirArme") or ""]
	if arme then
		Interface.pouvoir(arme.icone, "ARMÉ !", K.vert)
	elseif not o then
		Interface.pouvoir("cadenas", "Pouvoir", K.gris)
	elseif pluie > 0 then
		Interface.pouvoir(o.icone, `x{Premium.parId["or"].argent}  {math.ceil(pluie)} s`, K.vert)
	elseif reste > 0 then
		Interface.pouvoir(o.icone, `{math.ceil(reste)} s`, K.gris)
	else
		Interface.pouvoir(o.icone, if UserInputService.TouchEnabled then "Prêt" else "R : prêt", o.couleur)
	end
end
moi:GetAttributeChangedSignal("PouvoirArme"):Connect(function()
	local o = Premium.parId[moi:GetAttribute("PouvoirArme") or ""]
	if o then
		Interface.annoncer(`{o.nom} : AU PROCHAIN COUP`, o.couleur:Lerp(BLANC, 0.25))
	end
end)
moi:GetAttributeChangedSignal("PluieFin"):Connect(function()
	Interface.annoncer(`PLUIE D'OR : ARGENT x{Premium.parId["or"].argent}`, K.jaune)
end)
MesCreatures.surAction = function(action: string, rang: number?)
	Sons.jouer(if action == "vendre" or action == "toutVendre" then "achat" else "tic", 1.1)
	Evenements.Creature:FireServer(action, rang)
end
MesQuetes.surReclamer = function(i: number)
	local jour = Quetes.jour(workspace:GetServerTimeNow())
	if Quetes.prete(Quetes.lire(moi:GetAttribute("Quetes"), jour), i) then -- même règle que le serveur
		Sons.jouer("achat", if i == 4 then 0.8 else 1.2)
		Evenements.Reclamer:FireServer(i)
	else
		Sons.jouer("tic", 0.6)
	end
end
-- Barre du bas : choisir l'attaque, ou ouvrir la boutique si elle n'est pas achetée.
Interface.surAttaque = function(i: number)
	local a = Objets.attaques[i]
	if Objets.lire("attaque", moi:GetAttribute("Attaques"))[a.id] then
		Boutique.surObjet("attaque", a.id)
	else
		Boutique.page("Attaques")
		if Interface.ouverte() ~= "Boutique" then
			Interface.ouvrir("Boutique")
		end
	end
end
-- Du lobby à son torii en un clic.
Interface.surRetour = function()
	local base = maBase()
	if base and moi.Character and etat == "libre" then
		moi.Character:PivotTo(base * CFrame.new(0, 4, 34))
	end
end
ProximityPromptService.PromptTriggered:Connect(function(invite)
	if etat ~= "libre" then
		return
	elseif invite.Name == "Boutique" then
		if Interface.ouverte() ~= "Boutique" then
			Interface.ouvrir("Boutique")
		end
	elseif invite.Name == "Mannequin" then
		entrainer()
	elseif invite.Name == "AmeliorerMannequin" then
		local m = Economie.mannequins[(moi:GetAttribute("Mannequin") or 1) + 1]
		ameliorer("mannequin", "Pieces", m and m.prix)
	elseif invite.Name == "Places" then
		ameliorer("places", "Pieces", Economie.places[moi:GetAttribute("Places") or Config.PLACES_DEPART])
	end
end)

local ecranJeu = Interface.ecran
local function estFrappe(i: InputObject): boolean
	return i.UserInputType == Enum.UserInputType.MouseButton1 or i.KeyCode == Enum.KeyCode.F or i.KeyCode == Enum.KeyCode.ButtonR2
end
local CHIFFRES = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five, Enum.KeyCode.Six, Enum.KeyCode.Seven }
UserInputService.InputBegan:Connect(function(i, traite)
	if etat == "visee" and (i.KeyCode == Enum.KeyCode.S or i.KeyCode == Enum.KeyCode.ButtonB or i.UserInputType == Enum.UserInputType.MouseButton2) then
		return annuler() -- S sert aussi à reculer : à traiter même si le jeu l'a déjà vue
	end
	-- la manette tactile de Roblox garde pour elle les doigts de gauche : la visée passe avant (sauf sur « Annuler », à droite)
	if arme and i.UserInputType == Enum.UserInputType.Touch and not (traite and i.Position.X > ecranJeu.AbsoluteSize.X * 0.78) then
		return appuyer(i)
	end
	if traite then
		return
	end
	if estFrappe(i) then
		return appuyer(nil, i.KeyCode == Enum.KeyCode.F)
	end
	if etat ~= "libre" then
		return
	end
	local n = table.find(CHIFFRES, i.KeyCode)
	if n then
		Interface.surAttaque(n)
	elseif i.KeyCode == Enum.KeyCode.B or i.KeyCode == Enum.KeyCode.ButtonX then
		Interface.ouvrir("Boutique")
	elseif i.KeyCode == Enum.KeyCode.R or i.KeyCode == Enum.KeyCode.ButtonY then
		activerPouvoir()
	elseif i.KeyCode == Enum.KeyCode.M then
		Interface.ouvrir("Mondes")
	end
end)
UserInputService.InputEnded:Connect(function(i)
	if estFrappe(i) and not doigt or doigt and i == doigt then
		doigt = nil
		if arme then
			maintenu = false
		elseif appuiBref and etat == "visee" and os.clock() - heureAppui < BREF then
			maintenu = false -- fin de l'appui bref qui a ouvert la lunette
			armer()
		else
			relacher()
		end
	end
end)
UserInputService.WindowFocusReleased:Connect(function()
	maintenu = false
	annuler()
end)

---------------------------------------------------------------- à chaque image
local dernierEvenement = 0
RunService.RenderStepped:Connect(function(dt)
	Interface.defiler(dt)
	Interface.animer(os.clock())
	if etat == "visee" and moi.Character then
		Poing.reglerCharge(moi.Character, elan())
	elseif etat == "entrainement" and maintenu then
		coupEntrainement()
	end
	if os.clock() - dernierEvenement > 0.25 then
		dernierEvenement = os.clock()
		Interface.evenement(Economie.evenement(workspace:GetServerTimeNow()))
		majPouvoir()
		local base, personnage = maBase(), moi.Character
		local ici = base ~= nil and personnage ~= nil and (personnage:GetPivot().Position - base.Position).Magnitude < CHEZ_SOI
		if ici ~= chezSoi then
			chezSoi = ici
			Interface.chezSoi(ici)
			consigne()
		end
		if Interface.ouverte() == "Quetes" then
			MesQuetes.maj() -- le temps restant défile, et les quêtes changent à minuit UTC
		elseif Interface.ouverte() == "Mondes" then
			Mondes.fenetre() -- la pluie d'étoiles change les taux
		end
	end
end)

moi.CharacterAdded:Connect(function()
	if etat == "visee" then
		Visee.fermer()
	end
	Voyage.arreter()
	lacher()
	Effets.finPrise(true)
	liberer()
end)

---------------------------------------------------------------- démarrage
local indexVu = nil
local function majStats()
	local attaques, gant = moi:GetAttribute("Attaques"), moi:GetAttribute("Gant")
	local index = moi:GetAttribute("Index") or ""
	local bonus = Objets.bonus(attaques, gant) * Economie.bonusIndex(index)
	Interface.stats(moi:GetAttribute("Pieces") or 0, (moi:GetAttribute("Portee") or 0) * bonus, moi:GetAttribute("Cristaux") or 0, bonus, Creatures.total(Creatures.lire(moi:GetAttribute("Enclos"))) * Premium.effets(moi, workspace:GetServerTimeNow()).argent)
	if etat == "entrainement" then
		majEntrainement()
	end
	Interface.attaques(Objets.lire("attaque", attaques), moi:GetAttribute("Attaque") or "Eclair")
	indexVu = if Interface.ouverte() == "Index" or indexVu == nil then index else indexVu
	local nouvelles = 0
	local vus = Economie.lireIndex(indexVu)
	for id in Economie.lireIndex(index) do
		nouvelles += if vus[id] then 0 else 1
	end
	Interface.pastilles(Boutique.maj(), nouvelles, MesQuetes.maj(), #Creatures.lire(moi:GetAttribute("Sac")), Paliers.chance(moi:GetAttribute("Mondes")) - 1)
	if etat == "libre" then
		MesQuetes.annoncer()
	end
	Mondes.maj(etat == "libre")
	BoutiquePremium.maj()
	Index.maj()
	Enclos.maj()
	consigne()
end
local prevu = false
for _, a in { "Pieces", "Portee", "Cristaux", "Des", "Attaques", "Attaque", "Gants", "Gant", "Index", "Mannequin", "Places", "Quetes", "Mondes", "Enclos", "Sac", "Passes", "Acquis", "Pouvoir", "Aura", "StyleOnde", "Hasard" } do
	moi:GetAttributeChangedSignal(a):Connect(function()
		if not prevu then -- plusieurs attributs changent ensemble : une seule mise à jour
			prevu = true
			task.defer(function()
				prevu = false
				majStats()
			end)
		end
	end)
end
for _, a in { "Enclos", "Sac", "Places" } do
	moi:GetAttributeChangedSignal(a):Connect(MesCreatures.maj)
end

local function retrouvailles()
	if etat == "libre" and MesQuetes.absence() then
		Sons.jouer("achat", 0.8)
	end
end
moi:GetAttributeChangedSignal("GainAbsence"):Connect(function()
	task.defer(retrouvailles) -- la durée arrive avec le gain
end)

majStats()
changer("libre")
retrouvailles()
Palmares.construire()
Interface.chezSoi(false)
Corps.demarrer()
Gants.demarrer()
Cosmetiques.demarrer()
if Maillages.erreur then
	warn("Modèles sculptés :", Maillages.erreur)
	if RunService:IsStudio() then
		Interface.alerte(`MODÈLES BLENDER REFUSÉS PAR ROBLOX : {Maillages.erreur}`)
	end
end
for _, e in emplacements:GetChildren() do
	local base = baseDe(e.Name)
	if base then
		Enclos.creer(e, base)
	end
end
while not maBase() do -- le serveur donne un torii à chaque joueur
	moi:GetAttributeChangedSignal("Emplacement"):Wait()
end
Monde.construire(maBase() :: CFrame)
Ville.construire(maBase() :: CFrame, Monde.surCiel)
Corps.attendre(3)
finirChargement()
Geants.demarrer()
Promeneurs.demarrer()
Decor.demarrer()
Fluidite.demarrer(function()
	return etat
end)
