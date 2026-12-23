-- Script serveur : seul maître des murs, des dégâts et des pièces. Le client ne fait que demander.
local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Config = require(Partage.Config)
local Economie = require(Partage.Economie)
local Sauvegarde = require(script.Parent.Sauvegarde)

local Evenements = ReplicatedStorage:WaitForChild("Evenements")
local emplacements = workspace:WaitForChild("Carte"):WaitForChild("Emplacements")

local hasard = Random.new()
local function alea(): number
	return hasard:NextNumber()
end

-- Les débris traversent les joueurs et les murs, mais rebondissent sur le sol.
for _, groupe in { "Debris", "Joueurs", "Murs" } do
	PhysicsService:RegisterCollisionGroup(groupe)
end
PhysicsService:CollisionGroupSetCollidable("Debris", "Debris", false)
PhysicsService:CollisionGroupSetCollidable("Debris", "Joueurs", false)
PhysicsService:CollisionGroupSetCollidable("Debris", "Murs", false)
PhysicsService:CollisionGroupSetCollidable("Joueurs", "Joueurs", false)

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

local function placer(joueur: Player, personnage: Model)
	local etat = etats[joueur]
	if not (etat and etat.emplacement) then
		return
	end
	task.wait() -- laisse Roblox finir sa propre mise en place
	if personnage.Parent then
		personnage:PivotTo(repere(etat.emplacement).CFrame * CFrame.new(0, 4, 16))
	end
end

local function preparerPersonnage(joueur: Player, personnage: Model)
	local function groupe(p: Instance)
		if p:IsA("BasePart") then
			p.CollisionGroup = "Joueurs"
		end
	end
	for _, p in personnage:GetDescendants() do
		groupe(p)
	end
	personnage.DescendantAdded:Connect(groupe)
	personnage:WaitForChild("HumanoidRootPart", 10)
	placer(joueur, personnage)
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

Evenements.Frappe.OnServerEvent:Connect(function(joueur, charge)
	local etat = etats[joueur]
	if not (etat and etat.emplacement and etat.debut) then
		return
	end
	if type(charge) ~= "number" or charge ~= charge then
		return
	end
	charge = math.clamp(charge, 0, 1)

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
	local degats = Economie.degats(joueur:GetAttribute("Niveau"), charge)
	local pv = math.max(0, e:GetAttribute("PV") - degats)
	local combo = if charge >= Config.SEUIL_COMBO then joueur:GetAttribute("Combo") + 1 else 0
	joueur:SetAttribute("Combo", combo)
	if combo > joueur:GetAttribute("MeilleurCombo") then
		joueur:SetAttribute("MeilleurCombo", combo)
	end

	local casse, gain = pv <= 0, 0
	if casse then
		gain = Economie.gain(matiere, pvMax, combo)
		etat.pretA = maintenant + Config.DELAI_SERVEUR
	end
	Evenements.Impact:FireAllClients({
		emplacement = e.Name,
		joueur = joueur.UserId,
		idMur = e:GetAttribute("IdMur"),
		matiere = matiere,
		charge = charge,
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

Evenements.Ameliorer.OnServerEvent:Connect(function(joueur)
	local niveau, pieces = joueur:GetAttribute("Niveau"), joueur:GetAttribute("Pieces")
	if not (etats[joueur] and niveau and pieces) then
		return
	end
	local cout = Economie.cout(niveau)
	if pieces >= cout then
		joueur:SetAttribute("Pieces", pieces - cout)
		joueur:SetAttribute("Niveau", niveau + 1)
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
