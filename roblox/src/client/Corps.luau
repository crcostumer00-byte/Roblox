-- Corps de secours : quand Roblox refuse les modèles 3D de l'avatar (erreur 403), le joueur serait invisible.
-- On pose alors un corps en blocs sur les membres de l'avatar. Rien ne change si l'avatar se charge.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Poing = require(script.Parent.Poing)
local V, CF, rgb = Vector3.new, CFrame.new, Color3.fromRGB

local Corps = {}
local NOM = "CorpsBlocs"
local HAUT, BAS, CEINTURE, SEMELLE, CHEVEUX, ENCRE, BLANC = rgb(226, 62, 58), rgb(44, 58, 104), rgb(250, 196, 70), rgb(240, 236, 228), rgb(46, 34, 42), rgb(24, 20, 30), rgb(255, 255, 255)

-- membre -> liste de { taille, décalage, couleur } en part de la taille du membre ; "peau" = couleur du membre, "creux" = plus sombre
local PIECES = {
	UpperTorso = { { V(1, 1, 1.02), V(0, 0, 0), HAUT }, { V(0.34, 0.5, 0.06), V(0, 0.25, -0.52), BLANC }, { V(1.03, 0.1, 1.06), V(0, -0.46, 0), CEINTURE } },
	LowerTorso = { { V(0.99, 1.05, 1), V(0, 0, 0), BAS } },
	UpperArm = { { V(0.96, 0.9, 0.96), V(0, 0.05, 0), HAUT }, { V(1.02, 0.12, 1.02), V(0, -0.36, 0), BLANC } },
	LowerArm = { { V(0.86, 1.05, 0.86), V(0, 0, 0), "peau" } },
	Hand = { -- un poing fermé : paume, quatre doigts séparés par des creux, pouce
		{ V(0.84, 1.7, 0.9), V(0, 0.1, 0), "creux" },
		{ V(0.98, 0.7, 0.98), V(0, 0.66, 0), "peau" },
		{ V(1, 1.35, 0.2), V(0, -0.36, -0.38), "peau" }, { V(1.04, 1.45, 0.21), V(0, -0.38, -0.13), "peau" }, { V(1.04, 1.45, 0.21), V(0, -0.38, 0.12), "peau" }, { V(1, 1.3, 0.2), V(0, -0.33, 0.37), "peau" },
		{ V(0.44, 0.8, 0.34), V(0, -0.1, -0.52), "peau" },
	},
	UpperLeg = { { V(0.97, 1.02, 0.97), V(0, 0, 0), BAS } },
	LowerLeg = { { V(0.92, 1.02, 0.92), V(0, 0, 0), BAS } },
	Foot = { { V(1, 1.1, 1.2), V(0, 0.05, -0.08), HAUT }, { V(1.04, 0.36, 1.26), V(0, -0.4, -0.08), SEMELLE } },
	Head = {
		{ V(1, 1, 1), V(0, 0, 0), "peau" },
		{ V(1.1, 0.3, 1.1), V(0, 0.45, 0.02), CHEVEUX }, { V(1.1, 0.72, 0.3), V(0, 0.12, 0.42), CHEVEUX },
		{ V(0.1, 0.42, 0.62), V(0.51, 0.2, 0.14), CHEVEUX }, { V(0.1, 0.42, 0.62), V(-0.51, 0.2, 0.14), CHEVEUX },
		{ V(0.34, 0.16, 0.12), V(-0.3, 0.26, -0.5), CHEVEUX }, { V(0.3, 0.22, 0.12), V(0.06, 0.24, -0.5), CHEVEUX }, { V(0.24, 0.14, 0.12), V(0.4, 0.27, -0.5), CHEVEUX },
		{ V(0.4, 0.26, 0.4), V(-0.2, 0.66, 0.1), CHEVEUX }, { V(0.34, 0.2, 0.36), V(0.22, 0.63, -0.12), CHEVEUX },
		{ V(0.15, 0.24, 0.04), V(-0.23, -0.02, -0.5), ENCRE }, { V(0.15, 0.24, 0.04), V(0.23, -0.02, -0.5), ENCRE },
		{ V(0.06, 0.08, 0.05), V(-0.25, 0.05, -0.51), BLANC }, { V(0.06, 0.08, 0.05), V(0.21, 0.05, -0.51), BLANC },
		{ V(0.26, 0.05, 0.04), V(0, -0.27, -0.5), ENCRE },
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
			p.CFrame = membre.CFrame * CF(s * d[2])
			local w = Instance.new("Weld")
			w.Part0, w.Part1, w.C0 = membre, p, CF(s * d[2])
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

-- Les animations de marche viennent aussi de Roblox : on balance bras et jambes nous-mêmes.
local habilles: { [Model]: { [string]: any } } = {}
local poses: { [Model]: { [string]: CFrame } } = {} -- Roblox remet Transform à zéro à chaque image : on garde nos poses ici
local function marcher(dt: number)
	local t = os.clock()
	for p, a in habilles do
		local h = p:FindFirstChildOfClass("Humanoid")
		if not p.Parent then
			habilles[p], poses[p] = nil, nil
		elseif Poing.actif(p) then
			poses[p] = {} -- l'attaque rend un corps droit : on repart de là
		elseif h then
			local mes = poses[p]
			if not mes then
				mes = {}
				poses[p] = mes
			end
			local u = math.clamp(h.MoveDirection.Magnitude, 0, 1)
			local enLair = h.FloorMaterial == Enum.Material.Air
			local pas = math.sin(t * 9) * 0.75 * u
			local angles = {
				RightShoulder = if enLair then 2.4 else -pas, LeftShoulder = if enLair then 2.4 else pas,
				RightHip = if enLair then 0.5 else pas, LeftHip = if enLair then -0.2 else -pas,
				RightElbow = 0.25 + 0.5 * u, LeftElbow = 0.25 + 0.5 * u, RightKnee = -math.max(0, -pas) * 0.9, LeftKnee = -math.max(0, pas) * 0.9,
				Waist = math.sin(t * 2) * 0.03,
			}
			for nom, j in a do
				mes[nom] = (mes[nom] or CFrame.identity):Lerp(CFrame.Angles(angles[nom] or 0, 0, 0), math.min(1, dt * 16))
				j.Transform = mes[nom]
			end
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
