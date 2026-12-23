-- Chef d'orchestre côté joueur : entrées, déroulé du coup, murs de tout le monde.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Config = require(Partage.Config)
local Economie = require(Partage.Economie)
local Matieres = require(Partage.Matieres)
local Decor = require(script.Parent.Decor)
local Effets = require(script.Parent.Effets)
local Interface = require(script.Parent.Interface)
local Mur = require(script.Parent.Mur)
local Poing = require(script.Parent.Poing)
local Sons = require(script.Parent.Sons)

local Evenements = ReplicatedStorage:WaitForChild("Evenements")
local carte = workspace:WaitForChild("Carte")
while not carte:GetAttribute("Prete") do -- le serveur pose le village
	carte:GetAttributeChangedSignal("Prete"):Wait()
end
local emplacements = carte:WaitForChild("Emplacements")
local moi = Players.LocalPlayer
local C = Config.COULEURS

local DELAI_COUP = 0.13 -- entre le relâchement et le contact
local DELAI_COUP_FINAL = 0.5 -- idem, pour le coup au ralenti
local DISTANCE_EFFETS = 180

type Vue = { dossier: Instance, base: CFrame, mur: any, idVu: number, occupe: boolean }
local vues: { [string]: Vue } = {}
local etat = "libre" -- libre | charge | frappe
local maintenu = false
local debutCharge = 0
local numeroCoup = 0
local clipActuel = "Direct"
local contours: { [Model]: Highlight } = {}

---------------------------------------------------------------- murs
local function maVue(): Vue?
	local nom = moi:GetAttribute("Emplacement")
	return nom and vues[nom]
end

local commencerCharge -- défini plus bas

local function afficherMur(v: Vue)
	if v == maVue() and v.mur.matiere then
		Interface.mur("MUR DE " .. v.mur.matiere.nom, v.dossier:GetAttribute("PV") or 0, v.dossier:GetAttribute("PVMax") or 1)
	end
end

local function installerMur(v: Vue)
	v.occupe = true
	v.idVu = v.dossier:GetAttribute("IdMur") or 0
	if (v.dossier:GetAttribute("Proprio") or 0) == 0 then
		v.mur:vider()
		v.occupe = false
		return
	end
	v.mur:construire(v.dossier:GetAttribute("Matiere"), v.dossier:GetAttribute("Graine"))
	afficherMur(v)
	v.mur:tomber()
	v.occupe = false
	if (v.dossier:GetAttribute("IdMur") or 0) ~= v.idVu then
		return installerMur(v) -- le mur a changé pendant la chute
	end
	local proche = (workspace.CurrentCamera.CFrame.Position - v.base.Position).Magnitude < DISTANCE_EFFETS
	if proche then
		local bord = Config.LARGEUR / 2
		for _, x in { -bord, 0, bord } do
			Effets.nuages((v.base * CFrame.new(x, 0.5, 1.5)).Position, v.base.LookVector * -4, 4, C.papier, 1)
		end
	end
	if v == maVue() then
		Effets.secouer(0.7)
		Sons.jouer("atterrit", 0.6)
		if maintenu then
			commencerCharge()
		end
	end
end

local function creerVue(dossier: Instance)
	local repere = dossier:WaitForChild("Repere") :: BasePart
	local base = repere.CFrame * CFrame.new(0, -repere.Size.Y / 2, 0)
	local v: Vue = { dossier = dossier, base = base, mur = Mur.nouveau(base), idVu = 0, occupe = false }
	vues[dossier.Name] = v
	dossier:GetAttributeChangedSignal("IdMur"):Connect(function()
		-- Normalement c'est l'événement Impact qui enchaîne. Ceci rattrape les autres cas
		-- (arrivée ou départ d'un joueur).
		task.wait(0.6)
		if not v.occupe and dossier:GetAttribute("IdMur") ~= v.idVu then
			installerMur(v)
		end
	end)
	if (dossier:GetAttribute("Proprio") or 0) ~= 0 then
		task.spawn(installerMur, v)
	end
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

---------------------------------------------------------------- le coup
local function liberer()
	etat = "libre"
	Interface.jauge(nil)
	Effets.champ(0)
	if moi.Character then
		bloquer(moi.Character, false)
	end
end

-- Contact : tout ce qu'on voit et entend. d = données envoyées par le serveur.
local function contact(v: Vue, personnage: Model?, d, clip: string)
	local cestMoi = d.joueur == moi.UserId
	local m = Matieres.parId[d.matiere]
	local base = v.base
	local main = personnage and Poing.positionMain(personnage, clip)
	local point = v.mur.matiere and v.mur:faceAvant(v.mur:local2d(main or (base * CFrame.new(0, 4.2, 0)).Position)) or base.Position
	local recul = -base.LookVector -- vers le joueur
	local force = if d.parfait then 1 else 0.3 + d.charge * 0.5
	local gel = if d.casse then (if d.parfait then 0.16 else 0.09) else 0.05

	if personnage then
		Poing.figer(personnage, gel)
	end
	Effets.etoile(point + recul * 0.3, recul, 0.8 + force * 1.2, if d.parfait then C.jaune else C.rouge)
	local place = point + recul * 2 + Vector3.new(math.random(-4, 4), 4 + math.random() * 2, 0)

	if d.casse then
		local debris = v.mur:casser(point, 0.75 + force * 0.6, gel)
		Effets.onomatopee(m.onomatopee, m.kana, place, if d.parfait then C.jaune else C.rouge, 1 + force * 0.4)
		task.delay(gel, Effets.nuages, point, base.LookVector * 10, 9, m.couleur, 1.3)
		if cestMoi then
			if d.parfait then
				local h = {}
				if personnage and contours[personnage] then
					table.insert(h, contours[personnage])
				end
				local hd = debris and debris:FindFirstChildOfClass("Highlight")
				if hd then
					table.insert(h, hd)
				end
				task.spawn(Effets.imageImpact, h, gel)
			end
			task.delay(gel, function()
				Effets.finCoupe()
				Effets.champ(22 * force)
				Effets.secouer(1 + force * 1.6)
				Effets.lignes(0.55 + force * 0.4, 0.3)
				task.wait(0.14)
				Effets.champ(0)
			end)
		end
		Sons.jouer("grave", 0.8 + math.random() * 0.2)
		Sons.jouer("choc", 0.7)
	else
		v.mur:fissurer(point, math.clamp(1 - d.pv / d.pvMax, 0.15, 1))
		Effets.nuages(point, recul * 3, 4, m.couleur, 0.6)
		if cestMoi then
			Effets.secouer(0.4 + force * 0.6)
			Effets.champ(0)
			Effets.finCoupe()
		end
		Sons.jouer("choc", 1 + math.random() * 0.2)
	end

	if cestMoi then
		Effets.degats((if d.parfait then "PARFAIT ! " else "") .. Economie.format(d.degats), point + recul * 2 + Vector3.new(0, 1, 0), d.parfait)
		Interface.mur("MUR DE " .. m.nom, d.pv, d.pvMax)
		Interface.combo(d.combo)
	end
end

function commencerCharge()
	local v, personnage = maVue(), moi.Character
	if etat ~= "libre" or not v or not v.mur.pret or not personnage then
		return
	end
	local racine = personnage:FindFirstChild("HumanoidRootPart") :: BasePart?
	local h = personnage:FindFirstChildOfClass("Humanoid")
	if not racine or not h or h.Health <= 0 or h.Sit then
		return
	end
	if (racine.Position - v.base.Position).Magnitude > Config.PORTEE_APPROCHE then
		return
	end
	-- fonce devant le mur
	local z = v.mur.matiere.epaisseur / 2 + Config.DISTANCE_FRAPPE
	local lateral = math.clamp(v.base:PointToObjectSpace(racine.Position).X, -Config.LARGEUR / 2 + 3, Config.LARGEUR / 2 - 3)
	local arrivee = v.base * CFrame.new(lateral, h.HipHeight + racine.Size.Y / 2, z)
	Effets.trainee(racine.Position, arrivee.Position)
	personnage:PivotTo(arrivee * racine.CFrame:ToObjectSpace(personnage:GetPivot()))
	racine.AssemblyLinearVelocity = Vector3.zero
	bloquer(personnage, true)

	etat = "charge"
	debutCharge = os.clock()
	clipActuel = if clipActuel == "Direct" then "Jab" else "Direct" -- gauche, droite, gauche...
	Poing.charger(personnage, clipActuel)
	Evenements.DebutCharge:FireServer()
	Effets.champ(-14)
	Sons.jouer("charge", 0.8)
	Interface.consigne("RELÂCHE DANS LE ROUGE !")
end

local recu = nil -- réponse du serveur pour le coup en cours

local function finirCharge()
	if etat ~= "charge" then
		return
	end
	local v, personnage = maVue(), moi.Character
	if not v or not personnage then
		return liberer()
	end
	etat = "frappe"
	numeroCoup += 1
	local coup = numeroCoup
	local charge = Economie.jauge(os.clock() - debutCharge)
	recu = nil
	Evenements.Frappe:FireServer(charge)
	Interface.jauge(charge)
	Interface.consigne("")

	-- Coup final prévu : ralenti et plan de coupe
	local final = Economie.estParfait(charge) and Economie.degats(moi:GetAttribute("Niveau") or 1, charge) >= (v.dossier:GetAttribute("PV") or math.huge)
	if final then
		Effets.planDeCoupe(v.base * CFrame.new(v.base:PointToObjectSpace(personnage:GetPivot().Position).X, 0, 0), DELAI_COUP_FINAL + 0.6)
		Effets.lignes(0.7, DELAI_COUP_FINAL)
	end
	Sons.jouer("elan", if final then 0.6 else 1.1)
	local clip = clipActuel
	Poing.frapper(personnage, clip, charge, if final then DELAI_COUP_FINAL else DELAI_COUP, function()
		-- attend la réponse du serveur si la connexion est lente : le poing reste figé contre le mur
		local limite = os.clock() + 1.5
		while not recu and os.clock() < limite and coup == numeroCoup do
			Poing.figer(personnage, 0.1)
			task.wait()
		end
		local d = recu
		if coup ~= numeroCoup then
			return
		end
		if not d then -- coup refusé par le serveur
			Effets.finCoupe()
			return liberer()
		end
		contact(v, personnage, d, clip)
		task.wait(if d.casse then 0.3 else 0.22)
		liberer()
		if d.casse then
			task.wait(Config.DELAI_NOUVEAU_MUR - 0.3)
			installerMur(v)
		else
			v.occupe = false
			if maintenu then
				commencerCharge()
			end
		end
	end)
end

Evenements.Impact.OnClientEvent:Connect(function(d)
	local v = vues[d.emplacement]
	if not v then
		return
	end
	if d.casse then
		v.occupe = true -- on s'occupe nous-mêmes du mur suivant
	end
	if d.joueur == moi.UserId then
		recu = d
		return
	end
	local joueur = Players:GetPlayerByUserId(d.joueur)
	local personnage = joueur and joueur.Character
	local loin = (workspace.CurrentCamera.CFrame.Position - v.base.Position).Magnitude > DISTANCE_EFFETS
	if not personnage or loin or not v.mur.modele then
		if d.casse then
			installerMur(v)
		end
		return
	end
	local clip = if d.idMur % 2 == 0 then "Jab" else "Direct"
	Poing.frapper(personnage, clip, d.charge, DELAI_COUP, function()
		contact(v, personnage, d, clip)
		if d.casse then
			task.wait(Config.DELAI_NOUVEAU_MUR)
			installerMur(v)
		end
	end)
end)

---------------------------------------------------------------- entrées
local function appuyer()
	maintenu = true
	commencerCharge()
end
local function relacher()
	maintenu = false
	finirCharge()
end
Interface.surAppui = appuyer
Interface.surRelache = relacher
Interface.surAmelioration = function(combien: number?)
	if (moi:GetAttribute("Pieces") or 0) >= Economie.cout(moi:GetAttribute("Niveau") or 1) then
		Sons.jouer("achat", 1.2)
		Evenements.Ameliorer:FireServer(combien or 1)
	end
end
-- Bouton « mon mur » : du lobby à son emplacement en un clic.
Interface.surMonMur = function()
	local v, personnage = maVue(), moi.Character
	if v and personnage and etat == "libre" then
		personnage:PivotTo(v.base * CFrame.new(0, 4, 16))
	end
end
ProximityPromptService.PromptTriggered:Connect(function(invite)
	if invite.Name == "Boutique" then
		Interface.boutique(true)
	end
end)

local function estFrappe(i: InputObject): boolean
	return i.UserInputType == Enum.UserInputType.MouseButton1 or i.KeyCode == Enum.KeyCode.F or i.KeyCode == Enum.KeyCode.ButtonR2
end
UserInputService.InputBegan:Connect(function(i, traite)
	if traite then
		return
	end
	if estFrappe(i) then
		appuyer()
	elseif i.KeyCode == Enum.KeyCode.R or i.KeyCode == Enum.KeyCode.ButtonY then
		Interface.surAmelioration()
	end
end)
UserInputService.InputEnded:Connect(function(i)
	if estFrappe(i) then
		relacher()
	end
end)
UserInputService.WindowFocusReleased:Connect(relacher)

RunService.RenderStepped:Connect(function()
	if etat == "charge" and moi.Character then
		local charge = Economie.jauge(os.clock() - debutCharge)
		Interface.jauge(charge)
		Poing.reglerCharge(moi.Character, charge)
		Effets.lignes(charge * 0.45, 0.1)
	end
end)

moi.CharacterAdded:Connect(function()
	numeroCoup += 1 -- annule un coup en cours
	local v = maVue()
	if v and etat == "frappe" and v.occupe then
		task.delay(1, installerMur, v)
	end
	etat = "libre"
	Interface.jauge(nil)
	Effets.champ(0)
end)

---------------------------------------------------------------- démarrage
local function majStats()
	Interface.stats(moi:GetAttribute("Pieces") or 0, moi:GetAttribute("Murs") or 0, moi:GetAttribute("Niveau") or 1)
end
for _, a in { "Pieces", "Murs", "Niveau" } do
	moi:GetAttributeChangedSignal(a):Connect(majStats)
end
moi:GetAttributeChangedSignal("Emplacement"):Connect(function()
	local v = maVue()
	if v then
		afficherMur(v)
	end
end)
majStats()
local CONSIGNE = if UserInputService.TouchEnabled then "MAINTIENS LE BOUTON ROUGE" else "MAINTIENS LE CLIC (OU F) POUR CHARGER TON POING"
Decor.demarrer()
if (carte:GetAttribute("Manquants") or 0) > 0 and RunService:IsStudio() then
	Interface.alerte(`VILLAGE INCOMPLET : {carte:GetAttribute("Manquants")} MORCEAUX MANQUENT. ARRÊTE LE TEST, PUIS FILE > IMPORT ET CHOISIS LES 5 FICHIERS .GLB`)
end

-- Barre du mur, consigne et bouton de frappe seulement devant son mur ; ailleurs, le bouton « mon mur ».
task.spawn(function()
	local avant = nil
	while true do
		local v, personnage = maVue(), moi.Character
		local pres = v ~= nil and personnage ~= nil and (personnage:GetPivot().Position - v.base.Position).Magnitude < Config.PORTEE_APPROCHE
		if pres ~= avant then
			avant = pres
			Interface.devantMur(pres)
			if etat == "libre" then
				Interface.consigne(if pres then CONSIGNE else "")
			end
		end
		task.wait(0.25)
	end
end)

for _, dossier in emplacements:GetChildren() do
	creerVue(dossier)
end
