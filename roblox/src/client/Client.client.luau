-- Chef d'orchestre côté joueur : entrées, déroulé du coup, murs de tout le monde.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Attaques = require(Partage.Attaques)
local Config = require(Partage.Config)
local Economie = require(Partage.Economie)
local Matieres = require(Partage.Matieres)
local Objets = require(Partage.Objets)
local Casse = require(Partage.Casse)
local Boutique = require(script.Parent.Boutique)
local Decor = require(script.Parent.Decor)
local Effets = require(script.Parent.Effets)
local Gants = require(script.Parent.Gants)
local Interface = require(script.Parent.Interface)
local Mur = require(script.Parent.Mur)
local Poing = require(script.Parent.Poing)
local Sons = require(script.Parent.Sons)
local Spectacle = require(script.Parent.Spectacle)

local Evenements = ReplicatedStorage:WaitForChild("Evenements")
local carte = workspace:WaitForChild("Carte")
while not carte:GetAttribute("Prete") do -- le serveur pose le village
	carte:GetAttributeChangedSignal("Prete"):Wait()
end
local emplacements = carte:WaitForChild("Emplacements")
local moi = Players.LocalPlayer
local C = Config.COULEURS

local DISTANCE_EFFETS = 180

type Vue = { dossier: Instance, base: CFrame, mur: any, idVu: number, occupe: boolean }
local vues: { [string]: Vue } = {}
local etat = "libre" -- libre | charge | frappe
local maintenu = false
local debutCharge = 0
local numeroCoup = 0
local tours = { 0, 0, 0 } -- attaque suivante de chaque palier
local possedees = Objets.lire("attaque", nil)
local nouvelle: string? = nil -- attaque tout juste achetée : jouée dès que la charge le permet
local contours: { [Model]: Highlight } = {}

---------------------------------------------------------------- murs
local function maVue(): Vue?
	local nom = moi:GetAttribute("Emplacement")
	return nom and vues[nom]
end

local commencerCharge -- défini plus bas

local function afficherMur(v: Vue)
	if v == maVue() and v.mur.matiere then
		Interface.mur(v.dossier:GetAttribute("PV") or 0, v.dossier:GetAttribute("PVMax") or 1)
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

-- Poussière, fumée et brume : mêmes boules dessinées, autre couleur
local NUAGES = { fumee = Color3.fromRGB(74, 58, 82), brume = Color3.fromRGB(224, 246, 255) }
-- Couleurs des images d'impact
local BLANC = Color3.new(1, 1, 1)
local TEINTES = { { BLANC }, { BLANC, BLANC }, { BLANC, C.jaune, C.rouge } }

-- Coup intermédiaire d'une rafale : petit choc, fissure une fois sur trois.
local function toucheLegere(v: Vue, personnage: Model, i: number, cestMoi: boolean)
	local main = Poing.mainAvancee(personnage, v.base)
	if not main or not v.mur.matiere then
		return
	end
	local point = v.mur:faceAvant(v.mur:local2d(main.Position))
	Effets.etoile(point - v.base.LookVector * 0.3, -v.base.LookVector, 0.7, C.jaune)
	if i % 3 == 1 then
		v.mur:fissurer(point, 0.12)
	end
	if cestMoi then
		Effets.secouer(0.25)
	end
	Sons.jouer("choc", 1.3 + math.random() * 0.3, 0.5)
	Effets.onde(CFrame.lookAt(point, point + v.base.LookVector) * CFrame.new(0, 0, 0.3), 0.3, 2.6, C.jaune, 0.2)
end

-- Contact : tout ce qu'on voit et entend. d = données envoyées par le serveur.
local function contact(v: Vue, personnage: Model?, d)
	local cestMoi = d.joueur == moi.UserId
	local m = Matieres.parId[d.matiere]
	local base = v.base
	local rang = Economie.rang(d.attaque)
	local main = personnage and Poing.main(personnage, d.attaque)
	local point = v.mur.matiere and v.mur:faceAvant(v.mur:local2d(if main then main.Position else (base * CFrame.new(0, 4.2, 0)).Position)) or base.Position
	local recul = -base.LookVector -- vers le joueur
	local force = if d.parfait then 1 else 0.3 + d.charge * 0.5
	local gel = if d.casse then 0.08 + rang * 0.03 else 0.06

	if personnage then
		Poing.figer(personnage, gel)
	end
	Effets.etoile(point + recul * 0.3, recul, 0.8 + force * 1.2, if d.parfait then C.jaune else C.rouge)

	local face = CFrame.lookAt(point, point + base.LookVector) -- +z vers le joueur
	local sol = base * CFrame.new(base:PointToObjectSpace(point).X, 0, v.mur.face + Config.DISTANCE_FRAPPE)
	Spectacle.contact(d.attaque, face, sol, rang, d.casse)
	if d.casse then
		local debris = v.mur:casser(point, 0.75 + force * 0.6, gel, function(position, lourd)
			Effets.nuages(position, Vector3.zero, 3, m.couleur:Lerp(C.papier, 0.4), 0.7 + lourd * 0.35)
			if cestMoi then
				Effets.secouer(lourd * 0.28)
			end
			Sons.retombee(m.id)
		end)
		task.delay(gel, function()
			for _, q in Casse.recettes[m.id].particules do
				if Casse.genres[q[1]] then
					Effets.particules(q[1], q[2], face, m.lueur or m.couleur)
				else
					Effets.nuages(point, recul * -9, math.ceil(q[2] / 3), NUAGES[q[1]] or m.couleur:Lerp(C.papier, 0.35), 1.1) -- derrière le mur : la caméra voit le poing
				end
			end
		end)
		if cestMoi then
			local h = {}
			if personnage and contours[personnage] then
				table.insert(h, contours[personnage])
			end
			local hd = debris and debris:FindFirstChildOfClass("Highlight")
			if hd then
				table.insert(h, hd)
			end
			task.spawn(Effets.imageImpact, h, gel, TEINTES[rang])
			task.delay(gel, function()
				Effets.champ(22 * force)
				Effets.secouer(1 + force * 1.6)
				Effets.lignes(0.55 + force * 0.4, 0.3)
				task.wait(0.14)
				Effets.champ(0)
			end)
		end
		Sons.casse(m.id, rang)
	else
		v.mur:fissurer(point, math.clamp(1 - d.pv / d.pvMax, 0.15, 1))
		Effets.nuages(point, recul * 3, 4, m.couleur, 0.6)
		if cestMoi then
			Effets.secouer(0.4 + force * 0.6)
			Effets.champ(0)
		end
		Sons.coup(m.id)
	end

	if cestMoi then
		Interface.mur(d.pv, d.pvMax)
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
	local z = v.mur.face + Config.DISTANCE_FRAPPE * Poing.echelle(personnage)
	local lateral = math.clamp(v.base:PointToObjectSpace(racine.Position).X, -1.5, 1.5) -- près du milieu : les caméras ont la place
	local arrivee = v.base * CFrame.new(lateral, h.HipHeight + racine.Size.Y / 2, z)
	Effets.finPrise()
	Effets.trainee(racine.Position, arrivee.Position)
	personnage:PivotTo(arrivee * racine.CFrame:ToObjectSpace(personnage:GetPivot()))
	racine.AssemblyLinearVelocity = Vector3.zero
	bloquer(personnage, true)

	etat = "charge"
	debutCharge = os.clock()
	Poing.charger(personnage)
	Evenements.DebutCharge:FireServer()
	Effets.champ(-14)
	Sons.jouer("charge", 0.8)
	Interface.consigne("")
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
	local noms, rang = Economie.palier(charge, possedees)
	tours[rang] = tours[rang] % #noms + 1
	local nom = noms[tours[rang]]
	if nouvelle and table.find(noms, nouvelle) then
		nom, nouvelle = nouvelle, nil
	end
	local attaque = Attaques.attaques[nom]
	local tContact = attaque.touches[#attaque.touches]
	Evenements.Frappe:FireServer(charge, nom)
	Interface.jauge(charge)
	Interface.consigne("")
	task.delay(0.25, function() -- laisse la place à l'image
		if etat == "frappe" and coup == numeroCoup then
			Interface.jauge(nil)
		end
	end)

	-- la caméra suit l'attaque ; repère : sol sous le joueur, à la distance de frappe du mur
	local echelle = Poing.echelle(personnage)
	local x = v.base:PointToObjectSpace(personnage:GetPivot().Position).X
	local sol = v.base * CFrame.new(x, 0, v.mur.face + Config.DISTANCE_FRAPPE * echelle)
	Effets.champ(0)
	Sons.elan(nom)
	Spectacle.jouer(personnage, nom, sol, Gants.sillage(moi), function()
		return coup == numeroCoup
	end)
	if rang > 1 then
		Effets.lignes(0.3, tContact)
	end
	if attaque.etoile then
		task.delay(attaque.etoile, function()
			local main = Poing.main(personnage, nom)
			if main and coup == numeroCoup then
				Effets.eclatPoing(main, tContact - attaque.etoile)
				Sons.jouer("charge", 1.6)
			end
		end)
	end
	Poing.frapper(personnage, nom, function(i)
		if coup == numeroCoup then
			toucheLegere(v, personnage, i, true)
		end
	end, function()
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
			Effets.finPrise()
			Poing.arreter(personnage)
			return liberer()
		end
		contact(v, personnage, d)
		task.wait(if d.casse then 0.35 else 0.22)
		if coup == numeroCoup then
			if not d.casse then -- le mur tient : on enchaîne sans attendre la pose de fin
				Effets.finPrise()
				Poing.arreter(personnage)
			end
			liberer()
		end
		if d.casse then
			-- le mur suivant attend la fin de la pose
			task.wait(math.max(Config.DELAI_NOUVEAU_MUR, attaque.duree - tContact) - 0.35)
			installerMur(v)
		else
			v.occupe = false
			if maintenu then
				commencerCharge()
			end
		end
	end)
	Effets.filmer(sol, echelle, attaque.camera, function()
		return Poing.temps(personnage)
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
	local attaque = Attaques.attaques[d.attaque]
	local x = v.base:PointToObjectSpace(personnage:GetPivot().Position).X
	Spectacle.jouer(personnage, d.attaque, v.base * CFrame.new(x, 0, v.mur.face + Config.DISTANCE_FRAPPE), Gants.sillage(joueur), function()
		return true
	end)
	Poing.frapper(personnage, d.attaque, function(i)
		toucheLegere(v, personnage, i, false)
	end, function()
		contact(v, personnage, d)
		if d.casse then
			task.wait(math.max(Config.DELAI_NOUVEAU_MUR, attaque.duree - attaque.touches[#attaque.touches]))
			installerMur(v)
		end
	end)
end)

---------------------------------------------------------------- entrées
local function appuyer()
	if Boutique.ouverte() then
		return
	end
	maintenu = true
	commencerCharge()
end
local function relacher()
	maintenu = false
	finirCharge()
end
Interface.surAppui = appuyer
Interface.surRelache = relacher
local function ameliorer(combien: number?)
	if (moi:GetAttribute("Pieces") or 0) >= Economie.cout(moi:GetAttribute("Niveau") or 1) then
		Sons.jouer("achat", 1.2)
		Evenements.Ameliorer:FireServer(combien or 1)
	end
end
Interface.surAmelioration = ameliorer
Interface.surBoutique = function()
	Boutique.ouvrir(not Boutique.ouverte())
end
Boutique.surForce = ameliorer
Boutique.surObjet = function(genre: string, id: string)
	local avoir = { Pieces = moi:GetAttribute("Pieces") or 0, Attaques = moi:GetAttribute("Attaques") or "", Gants = moi:GetAttribute("Gants") or "", Gant = moi:GetAttribute("Gant") or "" }
	local r = Objets.acheter(genre, id, avoir) -- même règle que le serveur, pour répondre tout de suite par un son
	if r then
		Sons.jouer("achat", if r.Pieces then 0.9 else 1.4)
		Evenements.Acheter:FireServer(genre, id)
	end
end
Boutique.surEssai = function()
	Evenements.Essai:FireServer()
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
		Boutique.ouvrir(true)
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
		ameliorer()
	elseif i.KeyCode == Enum.KeyCode.B or i.KeyCode == Enum.KeyCode.ButtonX then
		Interface.surBoutique()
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
		local _, rang = Economie.palier(charge, possedees)
		Effets.aura(moi.Character:GetPivot().Position, charge, if rang == 3 then C.rouge elseif rang == 2 then C.jaune else C.papier)
	elseif etat == "libre" and moi.Character and Effets.filme() then
		-- bouger coupe la pose de fin
		local h = moi.Character:FindFirstChildOfClass("Humanoid")
		if h and h.MoveDirection.Magnitude > 0.1 then
			Poing.arreter(moi.Character)
			Effets.finPrise()
		end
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
	Effets.finPrise()
end)

---------------------------------------------------------------- démarrage
local function majStats()
	Interface.stats(moi:GetAttribute("Pieces") or 0, moi:GetAttribute("Murs") or 0, moi:GetAttribute("Niveau") or 1, (Objets.bonus(moi:GetAttribute("Attaques"), moi:GetAttribute("Gant"))))
	Boutique.maj()
end
for _, a in { "Pieces", "Murs", "Niveau", "Attaques", "Gants", "Gant" } do
	moi:GetAttributeChangedSignal(a):Connect(majStats)
end
local function majAttaques()
	local avant = possedees
	possedees = Objets.lire("attaque", moi:GetAttribute("Attaques"))
	for id in possedees do
		if not avant[id] then
			nouvelle = id
		end
	end
end
majAttaques()
nouvelle = nil
moi:GetAttributeChangedSignal("Attaques"):Connect(majAttaques)
Gants.demarrer()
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
