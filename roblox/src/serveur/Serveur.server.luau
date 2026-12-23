-- Script serveur : seul maître des murs, des dégâts et des pièces. Le client ne fait que demander.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Config = require(Partage.Config)
local Economie = require(Partage.Economie)
local Objets = require(Partage.Objets)
local Carte = require(script.Parent.Carte)
local Sauvegarde = require(script.Parent.Sauvegarde)

local Evenements = ReplicatedStorage:WaitForChild("Evenements")
local emplacements = workspace:WaitForChild("Carte"):WaitForChild("Emplacements")

local hasard = Random.new()
local function alea(): number
	return hasard:NextNumber()
end

-- Les débris traversent les joueurs et les murs, mais rebondissent sur le sol.
for _, groupe in { "Debris", "Joueurs", "JoueursVIP", "Murs", "PorteVIP" } do
	PhysicsService:RegisterCollisionGroup(groupe)
end
PhysicsService:CollisionGroupSetCollidable("Debris", "Debris", false)
PhysicsService:CollisionGroupSetCollidable("Debris", "Joueurs", false)
PhysicsService:CollisionGroupSetCollidable("Debris", "Murs", false)
PhysicsService:CollisionGroupSetCollidable("Joueurs", "Joueurs", false)
PhysicsService:CollisionGroupSetCollidable("Joueurs", "JoueursVIP", false)
PhysicsService:CollisionGroupSetCollidable("JoueursVIP", "JoueursVIP", false)
PhysicsService:CollisionGroupSetCollidable("JoueursVIP", "Debris", false)
PhysicsService:CollisionGroupSetCollidable("JoueursVIP", "PorteVIP", false)

Carte.construire()

type Etat = { debut: number?, dernier: number, pretA: number, emplacement: Instance? }
local etats: { [Player]: Etat } = {}

local function nouveauMur(joueur: Player, emplacement: Instance)
	local murs = joueur:GetAttribute("Murs")
	local id = Economie.tirerMatiere(murs, emplacement:GetAttribute("Matiere"), alea)
	local pv = Economie.pvMur(id, murs)
	emplacement:SetAttribute("Matiere", id)
	emplacement:SetAttribute("PVMax", pv)
	emplacement:SetAttribute("PV", pv)
	emplacement:SetAttribute("Graine", hasard:NextInteger(1, 1e6))
	-- en dernier : c'est ce changement que les clients surveillent
	emplacement:SetAttribute("IdMur", (emplacement:GetAttribute("IdMur") or 0) + 1)
end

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

local function verifierVIP(joueur: Player)
	if Config.PASS_VIP == 0 then
		return donnerVIP(joueur)
	end
	local ok, possede = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(joueur.UserId, Config.PASS_VIP)
	end)
	if ok and possede then
		donnerVIP(joueur)
	end
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(joueur, pass, achete)
	if achete and pass == Config.PASS_VIP then
		donnerVIP(joueur)
	end
end)

-- Un joueur sans pass qui touche la porte voit la fenêtre d'achat (au plus une fois toutes les 8 secondes).
local porte = workspace.Carte:FindFirstChild("PorteVIP", true)
if porte then
	local derniere: { [Player]: number } = {}
	porte.Touched:Connect(function(p)
		local joueur = p.Parent and Players:GetPlayerFromCharacter(p.Parent)
		if joueur and not joueur:GetAttribute("VIP") and os.clock() - (derniere[joueur] or -8) >= 8 then
			derniere[joueur] = os.clock()
			MarketplaceService:PromptGamePassPurchase(joueur, Config.PASS_VIP)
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
	local etat: Etat = { debut = nil, dernier = 0, pretA = 0, emplacement = nil }
	etats[joueur] = etat
	Sauvegarde.charger(joueur)
	if not joueur.Parent then
		etats[joueur] = nil
		Sauvegarde.oublier(joueur)
		return
	end
	joueur:SetAttribute("Combo", 0)
	task.spawn(verifierVIP, joueur)

	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _, nom in { "Murs", "Niveau" } do
		local v = Instance.new("NumberValue")
		v.Name = nom
		v.Value = joueur:GetAttribute(nom)
		joueur:GetAttributeChangedSignal(nom):Connect(function()
			v.Value = joueur:GetAttribute(nom)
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
			nouveauMur(joueur, e)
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
		etat.emplacement:SetAttribute("IdMur", (etat.emplacement:GetAttribute("IdMur") or 0) + 1)
	end
	if joueur:GetAttribute("Murs") then
		Sauvegarde.enregistrer(joueur)
	end
	Sauvegarde.oublier(joueur)
end

Evenements.DebutCharge.OnServerEvent:Connect(function(joueur)
	local etat = etats[joueur]
	if etat then
		etat.debut = os.clock()
	end
end)

Evenements.Frappe.OnServerEvent:Connect(function(joueur, charge, attaque)
	local etat = etats[joueur]
	if not (etat and etat.emplacement and etat.debut) then
		return
	end
	if type(charge) ~= "number" or charge ~= charge then
		return
	end
	charge = math.clamp(charge, 0, 1)
	-- l'attaque n'est que visuelle, mais elle est montrée aux autres joueurs : seulement un nom permis
	local permises = Economie.palier(charge, Objets.lire("attaque", joueur:GetAttribute("Attaques")))
	if not table.find(permises, attaque) then
		attaque = permises[1]
	end

	local maintenant = os.clock()
	if maintenant < etat.pretA or maintenant - etat.dernier < Config.DELAI_ENTRE_COUPS then
		return
	end
	-- impossible d'être à 100 % juste après avoir appuyé (0.35 = marge pour la latence)
	if charge > (maintenant - etat.debut) / Config.DUREE_MONTEE + 0.35 then
		return
	end
	local personnage = joueur.Character
	local racine = personnage and personnage:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not racine or (racine.Position - repere(etat.emplacement).Position).Magnitude > Config.PORTEE_SERVEUR then
		return
	end
	etat.dernier = maintenant
	etat.debut = nil

	local e = etat.emplacement
	local matiere, pvMax = e:GetAttribute("Matiere"), e:GetAttribute("PVMax")
	local bonusForce, bonusPieces = Objets.bonus(joueur:GetAttribute("Attaques"), joueur:GetAttribute("Gant"))
	local degats = Economie.degats(joueur:GetAttribute("Niveau"), charge, bonusForce)
	local pv = math.max(0, e:GetAttribute("PV") - degats)
	local combo = if charge >= Config.SEUIL_COMBO then joueur:GetAttribute("Combo") + 1 else 0
	joueur:SetAttribute("Combo", combo)
	if combo > joueur:GetAttribute("MeilleurCombo") then
		joueur:SetAttribute("MeilleurCombo", combo)
	end

	local casse, gain = pv <= 0, 0
	if casse then
		gain = Economie.gain(matiere, pvMax, combo, bonusPieces)
		etat.pretA = maintenant + Config.DELAI_SERVEUR
	end
	Evenements.Impact:FireAllClients({
		emplacement = e.Name,
		joueur = joueur.UserId,
		idMur = e:GetAttribute("IdMur"),
		matiere = matiere,
		charge = charge,
		attaque = attaque,
		parfait = Economie.estParfait(charge),
		degats = degats,
		pv = pv,
		pvMax = pvMax,
		combo = combo,
		casse = casse,
		gain = gain,
	})
	if casse then
		joueur:SetAttribute("Murs", joueur:GetAttribute("Murs") + 1)
		joueur:SetAttribute("Pieces", joueur:GetAttribute("Pieces") + gain)
		nouveauMur(joueur, e)
	else
		e:SetAttribute("PV", pv)
	end
end)

Evenements.Ameliorer.OnServerEvent:Connect(function(joueur, combien)
	local niveau, pieces = joueur:GetAttribute("Niveau"), joueur:GetAttribute("Pieces")
	if not (etats[joueur] and niveau and pieces) then
		return
	end
	local n, prix = Economie.achat(niveau, pieces, if combien == 10 then 10 else 1)
	if n > 0 then
		joueur:SetAttribute("Pieces", pieces - prix)
		joueur:SetAttribute("Niveau", niveau + n)
	end
end)

-- Boutique : attaques et gants. Toutes les règles sont dans Objets.acheter.
Evenements.Acheter.OnServerEvent:Connect(function(joueur, genre, id)
	local avoir = {}
	for _, c in { "Pieces", "Attaques", "Gants", "Gant" } do
		avoir[c] = joueur:GetAttribute(c)
		if avoir[c] == nil then
			return -- sauvegarde pas encore chargée
		end
	end
	for c, v in Objets.acheter(genre, id, avoir) or {} do
		joueur:SetAttribute(c, v)
	end
end)

-- Pièces de test, dans Studio seulement. La partie n'est alors plus sauvegardée.
Evenements.Essai.OnServerEvent:Connect(function(joueur)
	if RunService:IsStudio() and joueur:GetAttribute("Pieces") then
		joueur:SetAttribute("Essai", true)
		joueur:SetAttribute("Pieces", joueur:GetAttribute("Pieces") + 1e6)
	end
end)

Players.PlayerAdded:Connect(arrivee)
Players.PlayerRemoving:Connect(depart)
for _, j in Players:GetPlayers() do
	task.spawn(arrivee, j)
end

task.spawn(function()
	while true do
		task.wait(Config.SAUVEGARDE_AUTO)
		for _, j in Players:GetPlayers() do
			if etats[j] and j:GetAttribute("Murs") then
				task.spawn(Sauvegarde.enregistrer, j)
			end
		end
	end
end)

game:BindToClose(function()
	local restants = 0
	for _, j in Players:GetPlayers() do
		if etats[j] and j:GetAttribute("Murs") then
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
