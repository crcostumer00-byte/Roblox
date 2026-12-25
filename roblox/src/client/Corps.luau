-- Corps de secours : quand Roblox refuse les modèles 3D de l'avatar (erreur 403), le joueur serait invisible.
-- On pose alors un corps sculpté (outils/sculpture/heros.py) sur les membres de l'avatar, ou à défaut des blocs. Rien ne change
-- si l'avatar se charge. Le bandeau et la ceinture finissent en rubans qui suivent avec du retard.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Maillages = require(script.Parent.Maillages)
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

---------------------------------------------------------------- rubans : bouts du bandeau et de la ceinture
-- Chaque ruban est une chaîne de points qui ont leur propre élan : ils traînent, dépassent et retombent.
type Ruban = { membre: BasePart, attache: Vector3, penche: Vector3, points: { Vector3 }, avant: { Vector3 }, pas: number, pieces: { BasePart }, rang: number, corps: Model }
local rubans: { Ruban } = {}
local RUBANS = { -- membre, attache et inclinaison (repère du membre R15 de base), nombre de segments, taille
	{ "Head", V(-0.07, 0.24, 0.98), V(-0.75, -0.45, 1), 5, V(1.15, 0.52, 0.8) }, { "Head", V(0.07, 0.24, 0.98), V(0.6, -0.8, 1), 5, V(1.15, 0.46, 0.8) },
	{ "LowerTorso", V(-0.1, 0.1, -0.56), V(-0.35, -1, -0.15), 3, V(1.5, 0.6, 1) }, { "LowerTorso", V(0.1, 0.1, -0.56), V(0.35, -1, -0.15), 3, V(1.5, 0.5, 1) },
}
local ROUGE, PEAU = rgb(206, 48, 46), rgb(238, 188, 150)
local function nouer(personnage: Model, m: Model, segment: BasePart, echelles: { [string]: Vector3 })
	for i, d in RUBANS do
		local membre = personnage:FindFirstChild(d[1]) :: BasePart?
		local e = echelles[d[1]]
		if not membre or not e then
			continue
		end
		local depart, sens, pas = membre.CFrame:PointToWorldSpace(d[2] * e), membre.CFrame:VectorToWorldSpace(d[3].Unit), d[5].Y * e.Y * 0.95
		local r: Ruban = { membre = membre, attache = d[2] * e, penche = d[3].Unit, points = {}, avant = {}, pas = pas, pieces = {}, rang = i, corps = m }
		for k = 0, d[4] do
			r.points[k + 1] = depart + sens * pas * k
			r.avant[k + 1] = r.points[k + 1]
			if k > 0 then
				local o = segment:Clone()
				local mince = 1 - 0.09 * (k - 1)
				o.Name, o.Size, o.Color = "Ruban", V(segment.Size.X * d[5].X * e.X * mince, pas * 1.16, segment.Size.Z * e.Z * 0.9), ROUGE:Lerp(ENCRE, 0.05 * (k % 2))
				o.Anchored, o.CanCollide, o.CanTouch, o.CanQuery, o.Massless = true, false, false, false, true
				o.CFrame, o.Parent = CF(r.points[k + 1]), m
				r.pieces[k] = o
			end
		end
		table.insert(rubans, r)
	end
end
local GRAVITE = V(0, -34, 0)
local function flotter(dt: number)
	dt = math.clamp(dt, 0.004, 0.033)
	local t = os.clock()
	for i = #rubans, 1, -1 do
		local r = rubans[i]
		if not r.corps.Parent or not r.membre.Parent then
			rubans[i] = rubans[#rubans]
			rubans[#rubans] = nil
			continue
		end
		local cadre = r.membre.CFrame
		local p, a = r.points, r.avant
		local ancre = cadre:PointToWorldSpace(r.attache)
		local saute = (ancre - p[1]).Magnitude > 12 -- déplacé d'un coup : le ruban suit sans se tendre
		if saute then
			local d = ancre - p[1]
			for k = 1, #p do
				p[k] += d
				a[k] = p[k]
			end
		end
		local garde = cadre:VectorToWorldSpace(r.penche)
		p[1] = ancre
		for k = 2, #p do
			local v = (p[k] - a[k]) * math.exp(-dt * 3.2)
			a[k] = p[k]
			local brise = V(math.noise(t * 0.9, r.rang * 3.1, k * 0.4), 0, math.noise(t * 0.8, k * 0.4, r.rang * 5.3)) * 16
			p[k] += v + (GRAVITE + brise + garde * (26 / k)) * dt * dt
		end
		for _ = 1, 3 do
			for k = 2, #p do
				local d = p[k] - p[k - 1]
				local l = math.max(d.Magnitude, 1e-3)
				local tire = d * ((l - r.pas) / l)
				if k == 2 then
					p[k] -= tire
				else
					p[k] -= tire * 0.6
					p[k - 1] += tire * 0.4
				end
			end
			p[1] = ancre
		end
		local dehors = garde -- jamais à travers la tête ni le ventre
		for k = 2, #p do
			local fond = (p[k] - ancre):Dot(dehors)
			if fond < 0.02 * k then
				p[k] += dehors * (0.02 * k - fond)
			end
		end
		local cote = cadre.RightVector
		-- chaque bout reste de son côté
		for k, o in r.pieces do
			local haut, bas = p[k], p[k + 1]
			local axe = haut - bas
			if axe.Magnitude > 1e-3 then
				local y = axe.Unit
				local z = cote:Cross(y)
				if z.Magnitude > 0.05 then
					o.CFrame = CFrame.fromMatrix((haut + bas) / 2, (y:Cross(z.Unit)).Unit, y, z.Unit)
				end
			end
		end
	end
end

---------------------------------------------------------------- le corps
-- tailles des membres du R15 de base, sur lesquelles le corps est sculpté
local BASE = { UpperTorso = V(2, 1.6, 1), LowerTorso = V(2, 0.4, 1), UpperArm = V(1, 1.17, 1), LowerArm = V(1, 1.05, 1), Hand = V(1, 0.3, 1), UpperLeg = V(1, 1.22, 1), LowerLeg = V(1, 1.19, 1), Foot = V(1, 0.3, 1) }

-- Couleur de peau : celle de la tête. Le jaune vif des avatars vides de Roblox devient une peau.
function Corps.peau(personnage: Model?): Color3
	local tete = personnage and personnage:FindFirstChild("Head")
	local c = if tete and tete:IsA("BasePart") then tete.Color else PEAU
	local h, s, v = c:ToHSV()
	return if h > 0.12 and h < 0.17 and s > 0.6 and v > 0.8 then PEAU else c
end

-- Pose les pièces sculptées. Faux si elles ne sont pas là (pas encore fabriquées, ou refusées).
local function sculpte(personnage: Model, m: Model): boolean
	local function plusTard()
		if m.Parent == personnage and personnage:FindFirstChild(NOM) == m then
			Corps.habiller(personnage)
		end
	end
	local droite, gauche = Maillages.heros(false, plusTard), Maillages.heros(true, plusTard)
	if not droite or not gauche then
		return false
	end
	local gante, peau = personnage:FindFirstChild("Gants") ~= nil, Corps.peau(personnage)
	local segment: BasePart? = nil
	local echelles = {}
	for cote, liste in { Right = droite, Left = gauche } do
		for _, g in liste do
			local nom, genre = g.nom:match("^(%a+):(%a+)$")
			if nom == "Pan" then
				segment = g.piece
				continue
			end
			local milieu = nom == "Head" or nom == "UpperTorso" or nom == "LowerTorso"
			local membre = personnage:FindFirstChild(if milieu then nom else cote .. nom)
			if not membre or not membre:IsA("BasePart") then
				continue
			end
			local s, e = membre.Size, nil
			if nom == "Head" then
				e = V(1, 1, 1) * math.min(s.X, s.Y, s.Z) / 1.2 * 1.1
			elseif nom == "Hand" or nom == "Foot" or nom == "LowerTorso" then -- très plats : la hauteur ne dit rien de l'échelle
				local b = BASE[nom]
				e = V(s.X / b.X, (s.X / b.X + s.Z / b.Z) / 2, s.Z / b.Z)
			else
				e = s / BASE[nom]
			end
			echelles[nom] = e
			local p = g.piece:Clone()
			p.Name, p.Size = membre.Name, g.piece.Size * e
			p.Color = if genre == "peau" then peau else BLANC
			p.Material = Enum.Material.SmoothPlastic
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless, p.CastShadow = false, false, false, false, true, true
			if nom == "Hand" and gante then
				p.Transparency = 1
			end
			local place = CF(g.cadre.Position * e + V(0, if nom == "Foot" then 0.13 * e.Y else 0, 0)) -- la semelle au ras du sol
			p.CFrame = membre.CFrame * place
			local w = Instance.new("Weld")
			w.Part0, w.Part1, w.C0 = membre, p, place
			w.Parent = p
			p.Parent = m
		end
	end
	if segment then
		nouer(personnage, m, segment, echelles)
	end
	return true
end

-- Un gant couvre la main : le poing nu se cache dessous.
function Corps.ganter(personnage: Model, oui: boolean)
	local m = personnage:FindFirstChild(NOM)
	for _, p in if m then m:GetChildren() else {} do
		if p:IsA("BasePart") and (p.Name == "RightHand" or p.Name == "LeftHand") then
			p.Transparency = if oui then 1 else 0
		end
	end
end

function Corps.habiller(personnage: Model)
	local ancien = personnage:FindFirstChild(NOM)
	if ancien then
		ancien:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = NOM
	if sculpte(personnage, m) then
		m.Parent = personnage
		return
	end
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
type Allure = { poses: { [string]: CFrame }, elan: number, penche: number, balance: number, pas: number, vite: number, chute: number, choc: number, enLair: boolean, vire: number, ou: Vector3?, cap: Vector3? }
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
			a = { poses = {}, elan = 0, penche = 0, balance = 0, pas = 0, vite = 0, chute = 0, choc = 0, enLair = false, vire = 0 }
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
		local ancienne = a.vite
		a.vite += ((if plat > 90 then 0 elseif bouge then math.max(plat, 6) else plat * 0.6) - a.vite) * math.min(1, dt * 10)
		-- il part penché en avant, et bascule un peu en arrière quand il s'arrête : un ressort, qui dépasse avant de se poser
		local pousse = math.clamp((a.vite - ancienne) / math.max(dt, 1e-3) * 0.0045, -0.3, 0.3)
		local pas = math.min(dt, 0.033)
		a.balance += ((pousse - a.penche) * 150 - a.balance * 15) * pas
		a.penche += a.balance * pas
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
				Root = CFrame.new(0, rebond + 0.03 * souffle * repos - 0.75 * k, 0) * A(-0.05 * m - 0.17 * r - a.penche, 0, s * 0.04 * m + a.vire * 0.045 * m),
				Waist = A(-0.03 * m - 0.1 * r - 0.35 * k + 0.02 * souffle * repos, s * entre(0.1, 0.26, r) * m, 0),
				Neck = A(0.05 * m + 0.2 * r + 0.2 * k + a.penche * 0.6, -s * entre(0.08, 0.2, r) * m + math.sin(t * 0.6) * 0.18 * repos, 0),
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
			print("[PoingFinal] avatar refusé par Roblox : corps du jeu affiché")
		end
	end
	if personnage == Players.LocalPlayer.Character then
		local fin = os.clock() + 4 -- le jeu s'ouvre sur le corps sculpté, pas sur ses blocs d'attente
		while Corps.annonce and os.clock() < fin and not (Maillages.heros(false) and Maillages.heros(true)) and Maillages.erreur == nil do
			task.wait()
		end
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
	RunService:BindToRenderStep("Rubans", Enum.RenderPriority.Last.Value, flotter)
end

return Corps
