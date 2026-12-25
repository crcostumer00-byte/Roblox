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
local Appareil = require(script.Parent.Appareil)
local Musique = require(script.Parent.Musique)
Musique.mettre("village", 3)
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
local Lumiere = require(script.Parent.Lumiere)
local Maillages = require(script.Parent.Maillages)
local MesCreatures = require(script.Parent.MesCreatures)
local MesQuetes = require(script.Parent.MesQuetes)
local Monde = require(script.Parent.Monde)
local Mondes = require(script.Parent.Mondes)
local Mouvement = require(script.Parent.Mouvement)
local Palmares = require(script.Parent.Palmares)
local Poing = require(script.Parent.Poing)
local Plaques = require(script.Parent.Plaques)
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

local function baseDe(nom: string?): CFrame?
	local e = nom and emplacements:FindFirstChild(nom)
	local repere = e and e:FindFirstChild("Repere") :: BasePart?
	return repere and repere.CFrame * CFrame.new(0, -repere.Size.Y / 2, 0)
end
local function maBase(): CFrame?
	return baseDe(moi:GetAttribute("Emplacement"))
end

---------------------------------------------------------------- personnages
local function bloquer(personnage: Model, oui: boolean)
	local h = personnage:FindFirstChildOfClass("Humanoid")
	if h then
		h.WalkSpeed = if oui then 0 else Config.VITESSE
		h.JumpHeight = if oui then 0 else 7.2
		h.AutoRotate = not oui
		if personnage == moi.Character then
			Mouvement.bloquer(oui)
		end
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
	Interface.objectif(if not chezSoi or Appareil.tactile or (moi:GetAttribute("Index") or "") == "" then "" else "MAINTIENS LE CLIC POUR VISER")
end

-- Les premières minutes, sans rien à lire : une flèche montre où toucher. Frapper, ouvrir l'œuf, acheter son premier gant
-- avec l'argent offert, taper le mannequin, refrapper.
local coups = 0 -- depuis l'arrivée
local function novice(): boolean
	return (moi:GetAttribute("Index") or "") == ""
end
local function guider()
	local index, gants, portee = moi:GetAttribute("Index") or "", moi:GetAttribute("Gants") or "", moi:GetAttribute("Portee") or 0
	local especes = #string.split(index, ",")
	Interface.debut(if index == "" then 0 elseif gants == "" and especes < 3 then 1 else 2)
	local achat = index ~= "" and gants == "" and (moi:GetAttribute("Pieces") or 0) >= Objets.gants[1].prix
	local apprend = index ~= "" and especes < 3 and gants ~= ""
	local fort = portee >= Config.PORTEE_DEPART + 15
	local b = Interface.boutons
	if etat == "entrainement" then
		Interface.montrer(if apprend and fort then b.quitter else nil)
	elseif etat ~= "libre" then
		Interface.montrer(nil)
	elseif achat then
		if Interface.ouverte() == "Boutique" then
			Interface.montrer(Boutique.bAcheter, "droite")
		else
			Interface.montrer(b.boutique, "droite")
		end
	elseif not chezSoi then
		Interface.montrer(nil)
	elseif apprend and not fort then
		Interface.montrer(b.entrainer)
	else
		Interface.montrer(if index == "" or apprend and coups < 2 then b.frapper else nil)
	end
end

local bourdon: Sons.Boucle? = nil -- l'énergie qui monte pendant la visée
local function changer(nouvel: string)
	etat = nouvel
	Interface.etat(if nouvel == "frappe" or nouvel == "voyage" then "cinema" else nouvel)
	ProximityPromptService.Enabled = nouvel == "libre"
	Lumiere.moment(if nouvel == "visee" or nouvel == "voyage" then nouvel else "libre")
	if nouvel == "libre" then
		Lumiere.monde(0)
		Lumiere.vedette(0)
	end
	Enclos.retenir(nouvel == "frappe" or nouvel == "voyage") -- la créature gagnée reste une surprise jusqu'à l'œuf
	consigne()
	guider()
	-- la musique suit : étouffée pendant la visée, retenue pendant le coup, puis Voyage lance la sienne
	Musique.etouffer(nouvel == "visee" or nouvel == "frappe")
	if nouvel ~= "visee" and bourdon then
		bourdon.finir(0.25)
		bourdon = nil
	end
	if nouvel == "libre" then
		Musique.mettre("village")
	elseif nouvel == "entrainement" then
		Musique.mettre("entrainement")
	elseif nouvel == "frappe" then
		Musique.baisser(0.35, 0.5)
	end
	if nouvel == "libre" then
		Mondes.maj(true)
		MesQuetes.annoncer()
	end
end

local function liberer()
	numero += 1
	Monde.toutMontrer(false)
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
	if not Economie.chezSoi(base:PointToObjectSpace(racine.Position)) then
		return
	end
	Effets.finPrise(true)
	placer(personnage, racine, h, base * CFrame.new(0, 0, RECUL * Poing.echelle(personnage)))
	debut = os.clock()
	Poing.charger(personnage)
	arme = false
	Evenements.Viser:FireServer()
	Sons.jouer("fendre", 0.75)
	Sons.jouer("energie", 0.8, 0.7)
	Monde.toutMontrer(true)
	changer("visee")
	bourdon = Sons.boucle("champ")
	Interface.objectif("")
	Visee.ouvrir(base, touche, porteePour, moi:GetAttribute("PouvoirArme") == "temps", novice())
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
local function toucheLegere(base: CFrame, personnage: Model)
	local main = Poing.mainAvancee(personnage, base)
	if not main then
		return
	end
	local point = main.Position + base.LookVector * 0.6
	Effets.couronne(point, -base.LookVector, 0.8, C.jaune)
	local ou = if personnage ~= moi.Character then point else nil
	Sons.jouer("poing", 1.2 + math.random() * 0.25, 0.6, ou)
	Sons.jouer("claque", 1.1 + math.random() * 0.2, 0.7, ou)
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
	Spectacle.contact(nom, face, sol, force)
	Sons.depart(rang, precision, if cestMoi then nil else point)
	Sons.signature(nom, if cestMoi then nil else point)
	if cestMoi then
		task.delay(gel, Effets.secouer, 0.5 + force * 0.5)
	end
	return gel
end

-- Avant le coup : un seul plan, lent, qui glisse autour du joueur pendant que le poing géant grandit.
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
end
local function prendreElan(personnage: Model, nom: string, sol: CFrame, suite: () -> ())
	local main = Poing.main(personnage, nom)
	lacher()
	if Effets.calme() or not main then
		return suite()
	end
	local rang, couleur = Spectacle.rang(nom), Gants.sillage(moi) or Spectacle.couleur(nom)
	local teinte, style = Cosmetiques.onde(moi, couleur)
	energie = Energie.charger(main, sol, teinte, rang, Energie.peau(moi), style)
	if not Reglages.gros then
		energie.poing(0.4)
		return suite()
	end
	local duree = 1.25 + 0.15 * rang
	local depart, e = os.clock(), Poing.echelle(personnage)
	Spectacle.concentrer(nom, sol, duree)
	Sons.monter("puissance", duree, 1.05 - rang * 0.06)
	Sons.jouer("energie", 0.7, 1.1)
	energie.poing(0.3 + rang * 0.04)
	Effets.cadrer(function()
		local v = Bestiaire.doux((os.clock() - depart) / duree)
		return Spectacle.approche(nom, sol, e, v)
	end, 0.55)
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
	coups += 1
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
		Sons.elan(nom, tContact)
		Spectacle.jouer(personnage, nom, sol, Gants.sillage(moi), function()
			return coup == numero
		end)
		if energie then -- le poing géant grossit encore pendant le geste
			local rang = Spectacle.rang(nom)
			energie.poing(0.36 + rang * 0.04)
			task.delay(math.max(0, tContact - 0.2), function()
				if energie and coup == numero then
					energie.poing(0.46 + rang * 0.05)
				end
			end)
		end
		Poing.frapper(personnage, nom, function()
			if coup == numero then
				toucheLegere(base, personnage)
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
				Effets.fondu()
				Effets.finPrise(true)
				Poing.arreter(personnage)
				liberer()
				if Economie.verdict(precision) == "PARFAIT" or Biomes.parId[d.creature.id].rarete >= 3 then
					Corps.geste(personnage, "Danse", 9) -- danse de victoire, jusqu'à ce qu'il bouge
				end
				Mondes.tropCourt(d.biome)
			end)
		end, rythme)
		if not Effets.calme() then
			Effets.cadrer(Spectacle.camera(nom, personnage, sol, Poing.echelle(personnage), function()
				return Poing.temps(personnage)
			end), 0.3)
		end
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
			task.delay(Voyage.duree(d.biome) + (if rarete == 5 then 16 else 11), function() -- tout le serveur l'entend
				Interface.annoncer(`{joueur.Name} A RÉVEILLÉ {Economie.majuscules(Creatures.nom(c))} !`, Creatures.raretes[rarete].couleur)
				Sons.rugir(if rarete == 5 then 46 else 34, if rarete == 5 then 0.5 else 0.3)
				Sons.jouer("gong", 0.8, 0.6)
			end)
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
		toucheLegere(base, personnage)
	end, function()
		contact(base, personnage, d.attaque, d.precision, false)
		local couleur, style = Cosmetiques.onde(joueur, Gants.sillage(joueur) or Spectacle.couleur(d.attaque))
		Voyage.depart(base, couleur, style, Energie.peau(joueur))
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
local dernierCoup, dernierEnchaine, enchaine = 0, 0, 0
local function coupEntrainement()
	local personnage = valide()
	local base = maBase()
	if etat ~= "entrainement" or not personnage or not base or os.clock() - dernierCoup < Config.DELAI_ENTRAINEMENT then
		return
	end
	dernierCoup = os.clock()
	Evenements.Entrainer:FireServer()
	local niveau = moi:GetAttribute("Mannequin") or 1
	enchaine = if os.clock() - dernierEnchaine < 1.2 then enchaine % #Poing.ENTRAINEMENT + 1 else 1 -- droite, gauche, pied : un vrai enchaînement
	dernierEnchaine = os.clock()
	local coup = Poing.ENTRAINEMENT[enchaine]
	Sons.jouer("fendre", 1.05 + enchaine % 3 * 0.1, 0.6)
	Poing.frapper(personnage, coup, function() end, function()
		if etat ~= "entrainement" then
			return
		end
		local main = Poing.main(personnage, coup)
		if main then
			Effets.couronne(main.Position + base.LookVector * 0.4, -base.LookVector, 0.8, C.jaune)
		end
		Enclos.toucher(moi:GetAttribute("Emplacement"))
		Sons.mannequin(niveau, enchaine)
		local bonus = Objets.bonus(moi:GetAttribute("Attaques"), moi:GetAttribute("Gant")) * Economie.bonusIndex(moi:GetAttribute("Index"))
		Interface.envoler("+" .. Economie.format(Economie.mannequins[niveau].gain * bonus * Premium.effets(moi, workspace:GetServerTimeNow()).entrainement), Interface.COULEURS.portee, 0.5 + math.random() * 0.12, 0.42, "portee")
	end, 1.5)
end

local function entrainer()
	local base = maBase()
	local personnage, racine, h = valide()
	if etat ~= "libre" or not base or not personnage or not racine or not h or not Economie.chezSoi(base:PointToObjectSpace(racine.Position)) then
		return
	end
	majEntrainement()
	local ici = base * Enclos.MANNEQUIN
	placer(personnage, racine, h, ici * CFrame.new(-0.6, 0, 3.6 * Poing.echelle(personnage)))
	changer("entrainement")
	Interface.objectif(if Appareil.tactile then "TOUCHE LE POING POUR FRAPPER" else "CLIQUE POUR FRAPPER")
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
		Visee.consigner(if Appareil.tactile then "GLISSE LE DOIGT, RELÂCHE AU CENTRE" else "CLIQUE QUAND LA CROIX EST AU CENTRE")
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
		Sons.jouer("achat")
		Sons.jouer("equiper", 1.1, 0.8)
		Evenements.Ameliorer:FireServer(quoi)
	else
		Sons.jouer("refus", 0.6)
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
		Sons.jouer("equiper", 1, 1)
		if r.Pieces then
			Sons.jouer("achat")
			Sons.jouer("magie", 1, 0.8)
		end
		Evenements.Acheter:FireServer(genre, id)
		if genre == "gant" and avoir.Gants == "" then
			Interface.ouvrir(nil) -- le tout premier gant : on retourne l'essayer
		end
	else
		Sons.jouer("refus", 0.6)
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
	Sons.jouer(if refuse then "refus" elseif action == "equiper" then "equiper" else "achat", if refuse then 0.6 else 1)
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
		return Sons.jouer("refus", 0.6)
	end
	Sons.jouer("energie", 1.1, 1.3)
	Sons.jouer("magie", 1.15)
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
		Interface.pouvoir(o.icone, if Appareil.tactile then "Prêt" else "R : prêt", o.couleur)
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
	local vente = action == "vendre" or action == "toutVendre"
	Sons.jouer(if vente then "achat" else "bulle", 1.1)
	if vente then
		Sons.jouer("pieces")
	end
	Evenements.Creature:FireServer(action, rang)
end
MesQuetes.surReclamer = function(i: number)
	local jour = Quetes.jour(workspace:GetServerTimeNow())
	if Quetes.prete(Quetes.lire(moi:GetAttribute("Quetes"), jour), i) then -- même règle que le serveur
		Sons.jouer("magie", if i == 4 then 0.9 else 1.1)
		Sons.jouer("pieces")
		Sons.melodie(if i == 4 then { 0, 2, 4, 5, 7 } else { 0, 2, 5 }, 0.08, 0.9)
		Evenements.Reclamer:FireServer(i)
	else
		Sons.jouer("refus", 0.6)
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
local dernierEvenement, dernierBourdon = 0, 0
RunService.RenderStepped:Connect(function(dt)
	Interface.defiler(dt)
	Interface.animer(os.clock())
	if etat == "visee" and moi.Character then
		local e = elan()
		Poing.reglerCharge(moi.Character, e)
		if bourdon and os.clock() - dernierBourdon > 0.1 then
			dernierBourdon = os.clock()
			bourdon.regler(0.25 + 0.75 * e, 0.7 + 0.7 * e)
		end
	elseif etat == "entrainement" and maintenu then
		coupEntrainement()
	end
	if os.clock() - dernierEvenement > 0.25 then
		dernierEvenement = os.clock()
		Interface.evenement(Economie.evenement(workspace:GetServerTimeNow()))
		majPouvoir()
		local base, personnage = maBase(), moi.Character
		local ici = base ~= nil and personnage ~= nil and Economie.chezSoi(base:PointToObjectSpace(personnage:GetPivot().Position))
		if ici ~= chezSoi then
			chezSoi = ici
			Interface.chezSoi(ici)
			consigne()
		end
		guider()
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
		Sons.jouer("achat")
		Sons.jouer("pieces")
		Sons.melodie({ 0, 2, 4 }, 0.1, 0.8)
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
Corps.couleur = function(joueur) -- le sillage de course prend la couleur du gant, ou celle de l'attaque choisie
	return Gants.sillage(joueur) or Spectacle.couleur(joueur and joueur:GetAttribute("Attaque") or "Eclair")
end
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
Plaques.origine = (maBase() :: CFrame).Position -- la grille des plots tombe juste dans le couloir du joueur
Monde.construire(maBase() :: CFrame)
Lumiere.demarrer()
Ville.construire(maBase() :: CFrame, Monde.surCiel)
Corps.attendre(5)
finirChargement()
Musique.demarrer(Ville.cascades)
Mouvement.demarrer()
Plaques.demarrer()
Geants.demarrer()
Promeneurs.demarrer()
Decor.demarrer()
Fluidite.demarrer(function()
	return etat
end)
