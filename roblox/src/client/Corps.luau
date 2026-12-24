-- Corps de secours : quand Roblox refuse les modèles 3D de l'avatar (erreur 403), le joueur serait invisible.
-- On pose alors un corps en blocs sur les membres de l'avatar. Rien ne change si l'avatar se charge.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Poing = require(script.Parent.Poing)
local V, CF, rgb = Vector3.new, CFrame.new, Color3.fromRGB

local Corps = {}
local NOM = "CorpsBlocs"
local HAUT, BAS, CEINTURE, SEMELLE, CHEVEUX, ENCRE, BLANC = rgb(204, 74, 66), rgb(62, 80, 128), rgb(236, 190, 92), rgb(240, 236, 228), rgb(46, 34, 42), rgb(24, 20, 30), rgb(255, 255, 255)

-- membre -> liste de { taille, décalage, couleur, inclinaison ou "plot" } en part de la taille du membre ; "peau" = couleur du membre, "creux" = plus sombre
local PIECES = {
	UpperTorso = { { V(1, 1, 1.02), V(0, 0, 0), HAUT }, { V(0.34, 0.5, 0.06), V(0, 0.25, -0.52), BLANC }, { V(1.03, 0.1, 1.06), V(0, -0.46, 0), CEINTURE } },
	LowerTorso = { { V(0.99, 1.05, 1), V(0, 0, 0), BAS } },
	UpperArm = { { V(0.96, 0.9, 0.96), V(0, 0.05, 0), HAUT }, { V(1.02, 0.12, 1.02), V(0, -0.36, 0), BLANC }, { V(0.55, 0.16, 0.55), V(0, 0.57, 0), HAUT, "plot" } },
	LowerArm = { { V(0.86, 1.05, 0.86), V(0, 0, 0), "peau" } },
	Hand = { -- un poing fermé : paume, quatre doigts séparés par des creux, pouce
		{ V(0.84, 1.7, 0.9), V(0, 0.1, 0), "creux" },
		{ V(0.98, 0.7, 0.98), V(0, 0.66, 0), "peau" },
		{ V(1, 1.35, 0.2), V(0, -0.36, -0.38), "peau" }, { V(1.04, 1.45, 0.21), V(0, -0.38, -0.13), "peau" }, { V(1.04, 1.45, 0.21), V(0, -0.38, 0.12), "peau" }, { V(1, 1.3, 0.2), V(0, -0.33, 0.37), "peau" },
		{ V(0.44, 0.8, 0.34), V(0, -0.1, -0.52), "peau" },
	},
	UpperLeg = { { V(0.97, 1.02, 0.97), V(0, 0, 0), BAS } },
	LowerLeg = { { V(0.92, 1.02, 0.92), V(0, 0, 0), BAS } },
	Foot = { { V(1, 1.1, 1.2), V(0, 0.05, -0.08), HAUT }, { V(1.04, 0.36, 1.26), V(0, -0.4, -0.08), SEMELLE }, { V(0.5, 0.36, 0.42), V(0, 0.74, -0.34), HAUT, "plot" } },
	Head = {
		{ V(1, 1, 1), V(0, 0, 0), "peau" },
		{ V(1.1, 0.3, 1.1), V(0, 0.45, 0.02), CHEVEUX }, { V(1.1, 0.72, 0.3), V(0, 0.12, 0.42), CHEVEUX },
		{ V(0.1, 0.42, 0.62), V(0.51, 0.2, 0.14), CHEVEUX }, { V(0.1, 0.42, 0.62), V(-0.51, 0.2, 0.14), CHEVEUX },
		{ V(0.34, 0.16, 0.12), V(-0.3, 0.26, -0.5), CHEVEUX }, { V(0.3, 0.22, 0.12), V(0.06, 0.24, -0.5), CHEVEUX }, { V(0.24, 0.14, 0.12), V(0.4, 0.27, -0.5), CHEVEUX },
{ V(0.34, 0.16, 0.34), V(-0.26, 0.66, 0.28), CHEVEUX, "plot" }, { V(0.34, 0.16, 0.34), V(0.26, 0.66, 0.28), CHEVEUX, "plot" }, { V(0.34, 0.16, 0.34), V(-0.26, 0.66, -0.24), CHEVEUX, "plot" }, { V(0.34, 0.16, 0.34), V(0.26, 0.66, -0.24), CHEVEUX, "plot" },
		{ V(0.15, 0.24, 0.04), V(-0.23, -0.02, -0.5), ENCRE }, { V(0.15, 0.24, 0.04), V(0.23, -0.02, -0.5), ENCRE },
		{ V(0.06, 0.08, 0.05), V(-0.25, 0.05, -0.51), BLANC }, { V(0.06, 0.08, 0.05), V(0.21, 0.05, -0.51), BLANC },
		{ V(0.26, 0.05, 0.04), V(0, -0.27, -0.5), ENCRE },
		{ V(0.3, 0.075, 0.07), V(-0.24, 0.15, -0.51), CHEVEUX, -0.3 }, { V(0.3, 0.075, 0.07), V(0.24, 0.15, -0.51), CHEVEUX, 0.3 }, -- sourcils froncés
	},
}

function Corps.habiller(personnage: Model)
	local ancien = personnage:FindFirstChild(NOM)
	if ancien then
		ancien:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = NOM
	for _, membre in personnage:GetChildren() do
		local liste = membre:IsA("BasePart") and PIECES[(membre.Name:gsub("^Left", ""):gsub("^Right", ""))]
		if not liste then
			continue
		end
		local s = membre.Size
		if membre.Name == "Head" then -- un cube, quelle que soit la forme de la tête
			s = V(1, 1, 1) * math.min(s.X, s.Y, s.Z) * 1.06
		end
		for _, d in liste do
			local p = Instance.new("Part")
			p.Name = membre.Name
			p.Size, p.Color = s * d[1], if d[3] == "peau" then membre.Color elseif d[3] == "creux" then membre.Color:Lerp(ENCRE, 0.55) else d[3]
			p.Material = Enum.Material.SmoothPlastic
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless = false, false, false, false, true
			local plot = d[4] == "plot"
			local place = CF(s * d[2]) * CFrame.Angles(0, 0, if plot then math.pi / 2 else d[4] or 0)
			if plot then -- un cylindre debout
				local e = math.min(p.Size.X, p.Size.Z)
				p.Shape, p.Size = Enum.PartType.Cylinder, V(p.Size.Y, e, e)
			end
			p.CFrame = membre.CFrame * place
			local w = Instance.new("Weld")
			w.Part0, w.Part1, w.C0 = membre, p, place
			w.Parent = p
			p.Parent = m
		end
	end
	m.Parent = personnage
end

-- Roblox refuse-t-il ce corps ? Deux essais, pour ne pas confondre avec une connexion lente.
local function refuse(personnage: Model): boolean
	local temoins = {}
	for _, nom in { "UpperTorso", "RightUpperArm", "LeftUpperLeg" } do
		local p = personnage:WaitForChild(nom, 10)
		if p and p:IsA("MeshPart") then
			table.insert(temoins, p)
		end
	end
	for essai = 1, 2 do
		local rates, modeles = 0, {}
		for _, p in temoins do
			modeles[p.MeshId] = true
		end
		ContentProvider:PreloadAsync(temoins, function(id, statut)
			if modeles[id] and statut == Enum.AssetFetchStatus.Failure then
				rates += 1
			end
		end)
		if rates == 0 then
			return false
		elseif essai == 1 then
			task.wait(1)
		end
	end
	return true
end

-- Les animations de marche viennent aussi de Roblox : on anime le corps nous-mêmes, d'après sa vraie vitesse.
local habilles: { [Model]: { [string]: any } } = {}
type Allure = { poses: { [string]: CFrame }, pas: number, vite: number, chute: number, choc: number, enLair: boolean, vire: number, ou: Vector3?, cap: Vector3? }
local allures: { [Model]: Allure } = {} -- Roblox remet Transform à zéro à chaque image : on garde nos poses ici
local A = CFrame.Angles
local function entre(a: number, b: number, u: number): number
	return a + (b - a) * u
end
local function marcher(dt: number)
	local t = os.clock()
	for p, joints in habilles do
		local h = p:FindFirstChildOfClass("Humanoid")
		local racine = p:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not p.Parent then
			habilles[p], allures[p] = nil, nil
			continue
		elseif not h or not racine then
			continue
		end
		local a = allures[p]
		if not a then
			a = { poses = {}, pas = 0, vite = 0, chute = 0, choc = 0, enLair = false, vire = 0 }
			allures[p] = a
		end
		-- vitesse mesurée sur le déplacement (un voyage d'un coup d'un seul ne compte pas)
		local d = if a.ou then racine.Position - a.ou else Vector3.zero
		a.ou = racine.Position
		if Poing.actif(p) then
			a.poses, a.vite = {}, 0 -- l'attaque rend un corps droit : on repart de là
			continue
		end
		local bouge = h.MoveDirection.Magnitude > 0.05
		local plat = Vector3.new(d.X, 0, d.Z).Magnitude / math.max(dt, 1e-3)
		a.vite += ((if plat > 90 then 0 elseif bouge then math.max(plat, 6) else plat * 0.6) - a.vite) * math.min(1, dt * 10)
		a.chute += (math.clamp(d.Y / math.max(dt, 1e-3), -60, 60) - a.chute) * math.min(1, dt * 14)
		local enLair = h.FloorMaterial == Enum.Material.Air
		if a.enLair and not enLair then
			a.choc = math.clamp(-a.chute / 40, 0.45, 1) -- il amortit la chute avec les genoux
		end
		a.enLair = enLair
		a.choc = math.max(0, a.choc - dt * 3.6)
		-- il se penche dans les virages
		local face = racine.CFrame.LookVector
		local tourne = if a.cap then math.clamp((a.cap.X * face.Z - a.cap.Z * face.X) / math.max(dt, 1e-3), -6, 6) else 0
		a.cap = face
		a.vire += (tourne - a.vire) * math.min(1, dt * 8)

		local m = math.clamp(a.vite / 7, 0, 1) -- 0 : arrêté, 1 : marche
		local r = math.clamp((a.vite - 9) / 15, 0, 1) -- 1 : course
		a.pas += dt * a.vite * entre(0.62, 0.47, r)
		local s, c = math.sin(a.pas), math.cos(a.pas)
		local repos = 1 - m
		local souffle = math.sin(t * 1.9)
		local k = a.choc * a.choc * (3 - 2 * a.choc)
		local angles
		if enLair then
			local monte = math.clamp(a.chute / 26, -1, 1)
			local haut = math.max(0, monte)
			angles = { -- un genou monte au départ ; les bras s'ouvrent dans la descente
				Root = CFrame.new(0, 0.1, 0) * A(-0.18 * haut + 0.06, 0, 0), Waist = A(-0.12 * haut, 0.12, 0), Neck = A(0.12 * haut - 0.16 * (1 - haut), 0, 0),
				RightHip = A(entre(0.5, 1.25, haut), 0, 0), RightKnee = A(entre(-0.7, -1.5, haut), 0, 0), LeftHip = A(entre(0.15, -0.35, haut), 0, 0), LeftKnee = A(entre(-0.45, -0.75, haut), 0, 0),
				RightAnkle = A(-0.4, 0, 0), LeftAnkle = A(-0.5, 0, 0),
				RightShoulder = A(entre(0.5, -0.9, haut), 0, entre(1.25, 0.35, haut)), LeftShoulder = A(entre(0.5, 2.5, haut), 0, entre(-1.25, -0.25, haut)), RightElbow = A(0.9, 0, 0), LeftElbow = A(0.6, 0, 0),
			}
		else
			local ouvre = m * entre(0.5, 0.98, r)
			local pli = m * entre(0.65, 1.55, r)
			local rebond = m * entre(0.07, 0.24, r) * (math.abs(c) - 0.45)
			angles = {
				Root = CFrame.new(0, rebond + 0.03 * souffle * repos - 0.75 * k, 0) * A(-0.05 * m - 0.17 * r, 0, s * 0.04 * m + a.vire * 0.045 * m),
				Waist = A(-0.03 * m - 0.1 * r - 0.35 * k + 0.02 * souffle * repos, s * entre(0.1, 0.26, r) * m, 0),
				Neck = A(0.05 * m + 0.2 * r + 0.2 * k, -s * entre(0.08, 0.2, r) * m + math.sin(t * 0.6) * 0.18 * repos, 0),
				RightHip = A(s * ouvre + 0.14 * r + 0.95 * k, 0, 0.03), LeftHip = A(-s * ouvre + 0.14 * r + 0.95 * k, 0, -0.03),
				-- le genou se plie quand la jambe revient vers l'avant
				RightKnee = A(-0.06 - 0.14 * m - pli * math.max(0, c) ^ 1.3 - 1.6 * k, 0, 0), LeftKnee = A(-0.06 - 0.14 * m - pli * math.max(0, -c) ^ 1.3 - 1.6 * k, 0, 0),
				RightAnkle = A(-0.32 * m * math.min(0, s) * -1 + 0.6 * k, 0, 0), LeftAnkle = A(-0.32 * m * math.min(0, -s) * -1 + 0.6 * k, 0, 0),
				RightShoulder = A(-s * m * entre(0.5, 1.05, r) - 0.5 * k, 0, 0.1 + 0.04 * souffle * repos + 0.3 * k), LeftShoulder = A(s * m * entre(0.5, 1.05, r) - 0.5 * k, 0, -0.1 - 0.04 * souffle * repos - 0.3 * k),
				RightElbow = A(0.2 + entre(0.2, 1.25, r) * m, 0, 0), LeftElbow = A(0.2 + entre(0.2, 1.25, r) * m, 0, 0),
			}
		end
		local suit = math.min(1, dt * (if enLair or k > 0.2 then 13 else 20))
		for nom, j in joints do
			a.poses[nom] = (a.poses[nom] or CFrame.identity):Lerp(angles[nom] or CFrame.identity, suit)
			j.Transform = a.poses[nom]
		end
	end
end

function Corps.remplacer(personnage: Model)
	Corps.habiller(personnage)
	habilles[personnage] = Poing.articulations(personnage)
end

local function verifier(personnage: Model)
	if refuse(personnage) and personnage.Parent then
		Corps.remplacer(personnage)
		if not Corps.annonce then
			Corps.annonce = true
			print("[PoingFinal] avatar refusé par Roblox : corps en blocs affiché")
		end
	end
	if personnage == Players.LocalPlayer.Character then
		Corps.decide = true
	end
end

-- Attend que le corps du joueur soit décidé (avatar ou blocs), pour ne pas ouvrir le jeu sur un personnage invisible.
function Corps.attendre(limite: number)
	local fin = os.clock() + limite
	while not Corps.decide and os.clock() < fin do
		task.wait()
	end
end

function Corps.demarrer()
	local function suivre(joueur: Player)
		joueur.CharacterAdded:Connect(function(p)
			task.spawn(verifier, p)
		end)
		joueur.CharacterAppearanceLoaded:Connect(function(p) -- l'avatar vient de changer de forme
			if p:FindFirstChild(NOM) then
				Corps.habiller(p)
			end
		end)
		if joueur.Character then
			task.spawn(verifier, joueur.Character)
		end
	end
	Players.PlayerAdded:Connect(suivre)
	for _, j in Players:GetPlayers() do
		suivre(j)
	end
	RunService.PreSimulation:Connect(marcher)
end

return Corps
