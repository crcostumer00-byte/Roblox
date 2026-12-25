-- Les trois géants qui vivent autour du village : le dragon qui poursuit sa perle dans le ciel, l'oni des montagnes à
-- l'ouest, la tortue-île à l'est. Décor vivant : rien à frapper, rien à toucher. Sculptures : outils/sculpture/monstres.py.
local RunService = game:GetService("RunService")

local Bestiaire = require(script.Parent.Bestiaire)
local Maillages = require(script.Parent.Maillages)
local Ville = require(script.Parent.Ville)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local PI = math.pi

local Geants = {}

-- Formes de secours si Roblox refuse les sculptures : { taille, centre, couleur }
local SECOURS = {
	["dragon-anneau"] = { V(2, 2, 2.6), V(0, 0, 0), rgb(46, 170, 158) }, ["dragon-tete"] = { V(2.3, 2.2, 4.8), V(0, 0.1, -2), rgb(46, 170, 158) }, ["dragon-machoire"] = { V(1.3, 0.6, 2.8), V(0, -0.3, -1.3), rgb(255, 232, 186) },
	["dragon-patte"] = { V(0.8, 2.2, 1), V(0, -1.1, 0), rgb(26, 122, 128) }, ["dragon-queue"] = { V(1.2, 1.2, 4), V(0, 0, 1.6), rgb(238, 78, 62) }, ["dragon-perle"] = { V(1.6, 1.6, 1.6), V(0, 0, 0), rgb(255, 214, 110), true },
	["oni-torse"] = { V(4.6, 5, 2.8), V(0, 1.8, 0), rgb(206, 74, 58) }, ["oni-tete"] = { V(2.4, 3, 2.4), V(0, 1.1, 0), rgb(206, 74, 58) }, ["oni-bras"] = { V(1.7, 3, 1.7), V(0, -1.2, 0), rgb(206, 74, 58) },
	["oni-avant"] = { V(1.7, 3.4, 1.7), V(0, -1.6, 0), rgb(196, 138, 66) }, ["oni-massue"] = { V(1.4, 1.4, 7), V(0, 0, -2.4), rgb(86, 92, 112) }, ["oni-jambes"] = { V(4.2, 4.2, 2.2), V(0, -2.1, 0), rgb(58, 72, 150) },
	["tortue-corps"] = { V(7.4, 3.4, 8.8), V(0, 1.4, 0), rgb(112, 146, 152) }, ["tortue-tete"] = { V(2, 2, 4.8), V(0, 0.9, -2.2), rgb(112, 146, 152) }, ["tortue-patte"] = { V(1.9, 2.4, 2), V(0, -1.1, 0), rgb(82, 112, 126) }, ["tortue-queue"] = { V(1, 0.9, 3.4), V(0, 0, 1.2), rgb(112, 146, 152) },
}

---------------------------------------------------------------- assemblage
type Geant = { modele: Model, pieces: { BasePart }, places: { CFrame }, liens: { number }, cadres: { CFrame }, os: { CFrame } }
local function geant(nom: string): Geant
	local m = Instance.new("Model")
	m.Name = nom
	return { modele = m, pieces = {}, places = {}, liens = {}, cadres = {}, os = {} }
end

-- Ajoute un morceau sculpté, tenu par l'os `os` (sa place est recalculée à chaque image). Renvoie sa première pièce.
local function morceau(g: Geant, nom: string, os: number, e: number): BasePart
	local q = { parent = g.modele, origine = CFrame.identity, pieces = {} }
	if not Maillages.poser(q, "geant-" .. nom, CFrame.identity, Vector3.one * e) then
		local s = SECOURS[nom]
		Bestiaire.piece(q, s[1] * e, CF(s[2] * e), s[3], nil, s[4])
	end
	for _, o in q.pieces do
		table.insert(g.pieces, o)
		table.insert(g.places, o.CFrame)
		table.insert(g.liens, os)
	end
	return q.pieces[1]
end

-- Accroche un objet du village (arbre, pagode) à un os.
local function accrocher(g: Geant, nom: string, os: number, cf: CFrame, e: number)
	local m = Ville.mobile(nom, e, g.modele)
	for _, o in if m then m:GetDescendants() else {} do
		if o:IsA("BasePart") then
			table.insert(g.pieces, o)
			table.insert(g.places, cf * o.CFrame)
			table.insert(g.liens, os)
		end
	end
end

local function bouger(g: Geant)
	for i, l in g.places do
		g.cadres[i] = g.os[g.liens[i]] * l
	end
	workspace:BulkMoveTo(g.pieces, g.cadres, Enum.BulkMoveMode.FireCFrameChanged)
end

local function nuee(o: BasePart, place: Vector3, texture: string, reglages: { [string]: any }): ParticleEmitter
	local a = Instance.new("Attachment")
	a.Position = place
	a.Parent = o
	local p = Instance.new("ParticleEmitter")
	p.Texture = "rbxasset://textures/particles/" .. texture
	for k, v in reglages do
		(p :: any)[k] = v
	end
	p.Parent = a
	return p
end
local function courbe(...: number): NumberSequence -- temps, valeur, temps, valeur…
	local l, r = { ... }, {}
	for i = 1, #l, 2 do
		table.insert(r, NumberSequenceKeypoint.new(l[i], l[i + 1]))
	end
	return NumberSequence.new(r)
end
local function doux(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

---------------------------------------------------------------- dragon : 30 anneaux derrière la tête, le long d'une boucle au-dessus du village
local ROUTE = {
	V(-165, 78, -135), V(-50, 104, -205), V(75, 82, -190), V(185, 104, -90), V(150, 70, 30), V(178, 98, 170), V(40, 128, 235), V(-110, 92, 205),
	V(-186, 118, 90), V(-95, 66, 34), V(20, 56, 66), V(96, 84, -20), V(24, 74, -92), V(-70, 92, -60),
}
for i, p in ROUTE do
	ROUTE[i] = V(p.X * 1.75, p.Y * 1.2, p.Z * 1.25 - 20)
end
local E, NB, VITESSE = 9.6, 30, 24
local trace: { Vector3 }, longueurs: { number } = {}, { 0 }
do
	local n = #ROUTE
	for i = 1, n do
		local a, b, c, d = ROUTE[(i - 2) % n + 1], ROUTE[i], ROUTE[i % n + 1], ROUTE[(i + 1) % n + 1]
		for k = 0, 23 do
			local t = k / 24
			table.insert(trace, 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t))
		end
	end
	table.insert(trace, trace[1])
	for i = 2, #trace do
		longueurs[i] = longueurs[i - 1] + (trace[i] - trace[i - 1]).Magnitude
	end
end
local TOUR = longueurs[#longueurs]
local function surRoute(s: number): Vector3
	s %= TOUR
	local a, b = 1, #longueurs
	while b - a > 1 do
		local m = (a + b) // 2
		if longueurs[m] <= s then
			a = m
		else
			b = m
		end
	end
	return trace[a]:Lerp(trace[b], (s - longueurs[a]) / math.max(longueurs[b] - longueurs[a], 1e-4))
end
local function corps(s: number, t: number): Vector3 -- la route, plus l'ondulation du serpent
	local p, d = surRoute(s), surRoute(s + 6) - surRoute(s - 6)
	local cote = d:Cross(Vector3.yAxis)
	cote = if cote.Magnitude > 0.01 then cote.Unit else Vector3.xAxis
	return p + cote * math.sin(s / 32 + t * 0.9) * 10 + V(0, math.sin(s / 40 - t * 0.7) * 7, 0)
end

local TETE, MACHOIRE, QUEUE, PERLE, PATTES = NB + 1, NB + 2, NB + 3, NB + 4, NB + 4
local GRIFFES = { { 5, -1 }, { 6, 1 }, { 18, -1 }, { 19, 1 } } -- anneau, côté
local function dragon(): (Geant, (number) -> ())
	local g = geant("Dragon")
	local echelles, retards = {}, {}
	local s = E * 0.9
	for i = 1, NB do -- cou fin, ventre large, queue effilée
		local u = (i - 1) / (NB - 1)
		local e = E * (0.86 + 0.2 * math.sin(math.min(u * 2.2, 1) * PI * 0.5) - 0.72 * math.max(0, (u - 0.45) / 0.55) ^ 1.3)
		echelles[i], retards[i] = e, s + e * 0.8
		s += e * 1.6
		morceau(g, "dragon-anneau", i, e)
	end
	local tete = morceau(g, "dragon-tete", TETE, E * 1.3)
	morceau(g, "dragon-machoire", MACHOIRE, E * 1.3)
	morceau(g, "dragon-queue", QUEUE, echelles[NB] * 1.5)
	local perle = morceau(g, "dragon-perle", PERLE, 5)
	for i in GRIFFES do
		morceau(g, "dragon-patte", PATTES + i, E * 1.25)
	end
	local lueur = Instance.new("PointLight")
	lueur.Color, lueur.Range, lueur.Brightness = rgb(255, 214, 120), 40, 1
	lueur.Parent = perle
	nuee(perle, Vector3.zero, "sparkles_main.dds", { Rate = 5, Lifetime = NumberRange.new(1.2, 2.2), Speed = NumberRange.new(2, 7), SpreadAngle = Vector2.new(180, 180), Size = courbe(0, 3, 1, 0), Color = ColorSequence.new(rgb(255, 226, 140)), LightEmission = 0.3 })
	local souffle = nuee(tete, V(0, -E * 1.2, -E * 5.4), "fire_main.dds", { Enabled = false, Rate = 36, Lifetime = NumberRange.new(0.6, 1.1), Speed = NumberRange.new(46, 70), SpreadAngle = Vector2.new(9, 9), EmissionDirection = Enum.NormalId.Front, Size = courbe(0, 4, 0.4, 13, 1, 22), Transparency = courbe(0, 0.1, 0.6, 0.45, 1, 1), Color = ColorSequence.new(rgb(255, 214, 110), rgb(255, 96, 60)), LightEmission = 0.3, Rotation = NumberRange.new(0, 360) })
	return g, function(t: number)
		local avance = t * VITESSE + 260
		local precedent = corps(avance, t)
		local cou = corps(avance - E, t)
		local crache = t % 60 > 57 -- souffle de feu, trois secondes par minute
		local ouverture = if crache then 0.62 else 0.1 + 0.12 * math.max(0, math.sin(t * 0.8))
		local tt = CFrame.lookAt(cou, precedent) * A(0.06 * math.sin(t * 1.3), 0.12 * math.sin(t * 0.7), 0.05 * math.sin(t))
		g.os[TETE] = tt
		g.os[MACHOIRE] = tt * CF(0, -0.35 * E * 1.3, -1.5 * E * 1.3) * A(-ouverture, 0, 0)
		if souffle.Enabled ~= crache then
			souffle.Enabled = crache
		end
		local devant = precedent
		for i = 1, NB do
			local p = corps(avance - retards[i], t)
			g.os[i] = CFrame.lookAt(p, devant)
			devant = p
		end
		g.os[QUEUE] = g.os[NB] * CF(0, 0, echelles[NB] * 1.2) * A(0, 0.25 * math.sin(t * 2), 0)
		g.os[PERLE] = CF(corps(avance + 69, t) + V(0, 3 * math.sin(t * 2.2), 0)) * A(0, t, 0)
		for i, q in GRIFFES do
			local e = echelles[q[1]]
			g.os[PATTES + i] = g.os[q[1]] * CF(q[2] * e * 0.78, -e * 0.45, 0) * A(-0.75 + 0.3 * math.sin(t * 1.7 + i * 1.6), 0, q[2] * 0.62)
		end
	end
end

---------------------------------------------------------------- oni : debout devant les montagnes de l'ouest ; il suit le joueur du regard et frappe le sol de sa massue
local O, ONI = 16, CF(-520, 0.4, -150) * A(0, -PI / 2, 0)
-- buste, épaule droite, coude droit, massue, épaule gauche, coude gauche
local REPOS, LEVE, FRAPPE = { -0.04, 0.55, 1.15, -0.15, 0.15, 0.55 }, { 0.16, 2.55, 0.7, 0.2, 0.3, 0.8 }, { -0.56, 1.05, 0.05, -0.85, -0.5, 0.9 }
local function oni(): (Geant, (number) -> ())
	local g = geant("Oni")
	local torse = morceau(g, "oni-torse", 1, O)
	morceau(g, "oni-tete", 2, O)
	morceau(g, "oni-jambes", 3, O)
	for i = 0, 1 do
		morceau(g, "oni-bras", 4 + i * 2, O)
		morceau(g, "oni-avant", 5 + i * 2, O)
	end
	morceau(g, "oni-massue", 8, O)
	accrocher(g, "Pin", 1, CF(-1.55 * O, 4.25 * O, 0.75 * O) * A(0, 0, 0.12), 2.6) -- des pins ont poussé sur ses épaules
	accrocher(g, "Pin", 1, CF(1.6 * O, 4.2 * O, 0.7 * O) * A(0, 2, -0.1), 2)
	-- l'onde du coup de massue
	local choc = Bestiaire.piece({ parent = g.modele, origine = CFrame.identity, pieces = {} }, V(1, 1, 1), CF(0, -60, 0), rgb(226, 206, 170), "tube")
	choc.CastShadow, choc.Transparency = false, 1
	local impact = ONI * CF(-3.45 * O, 0.3, -9.2 * O)
	local sol = Instance.new("Part")
	sol.Name, sol.Anchored, sol.CanCollide, sol.CanQuery, sol.CanTouch, sol.Transparency, sol.Size, sol.CFrame = "Impact", true, false, false, false, 1, V(1, 1, 1), impact
	sol.Parent = g.modele
	local poussiere = nuee(sol, Vector3.zero, "smoke_main.dds", { Enabled = false, Lifetime = NumberRange.new(1.4, 2.6), Speed = NumberRange.new(14, 40), SpreadAngle = Vector2.new(75, 75), Drag = 2, Size = courbe(0, 8, 1, 26), Transparency = courbe(0, 0.35, 1, 1), Color = ColorSequence.new(rgb(226, 206, 178)), Rotation = NumberRange.new(0, 360) })
	local dernier, regard, pose = -1, Vector2.zero, table.clone(REPOS)
	return g, function(t: number)
		local cycle, k = t // 44, t % 44 / 1.6
		-- 17 à 18,6 : il lève la massue ; 18,9 à 19,1 : il frappe ; 19,9 à 21,6 : il se redresse
		for i in pose do
			pose[i] = REPOS[i] + (LEVE[i] - REPOS[i]) * doux((k - 17) / 1.6)
			pose[i] += (FRAPPE[i] - pose[i]) * math.clamp((k - 18.9) / 0.2, 0, 1) ^ 2
			pose[i] += (REPOS[i] - pose[i]) * doux((k - 19.9) / 1.7)
		end
		if k > 19.1 and dernier ~= cycle then
			dernier = cycle
			poussiere:Emit(14)
		end
		local u = (k - 19.1) / 1.1
		choc.Transparency = if u > 0 and u < 1 then 0.65 + 0.35 * u else 1
		if u > 0 and u < 1 then
			local d = 18 + 200 * (1 - (1 - u) ^ 2)
			choc.Size = V(0.8, d, d) -- tube : l'axe est x
			choc.CFrame = CF(impact.Position) * A(0, 0, PI / 2)
		end
		local souffle = math.sin(t * 1.1)
		local bassin = ONI * CF(0, 4.2 * O, 0)
		g.os[3] = bassin
		local buste = bassin * A(pose[1], 0.05 * math.sin(t * 0.4), 0) * CF(0, 0.05 * O * souffle, 0)
		g.os[1] = buste
		local cou = buste * CF(0, 4.35 * O, -0.35 * O)
		local vers = cou:PointToObjectSpace(workspace.CurrentCamera.CFrame.Position).Unit
		local but = Vector2.new(math.clamp(math.atan2(-vers.X, -vers.Z), -1, 1), math.clamp(math.asin(vers.Y), -0.45, 0.3))
		regard = regard:Lerp(but, 0.03)
		g.os[2] = cou * A(0, regard.X, 0) * A(regard.Y - pose[1] * 0.3, 0, 0.03 * souffle)
		local function bras(i: number, cote: number, s: number, c: number, ecart: number)
			g.os[i] = buste * CF(cote * 2.65 * O, 3.45 * O, 0) * A(s + 0.03 * souffle, 0, cote * ecart)
			g.os[i + 1] = g.os[i] * CF(0, -2.3 * O, 0) * A(c, 0, 0)
		end
		bras(4, -1, pose[2], pose[3], 0.1)
		bras(6, 1, pose[5], pose[6], 0.3)
		g.os[8] = g.os[5] * CF(0, -2.85 * O, 0) * A(pose[4], 0, 0)
	end
end

---------------------------------------------------------------- tortue-île : elle marche de long en large à l'est, une pagode et des arbres sur le dos
local T = 14
local NORD, SUD, X_TORTUE = -250, -110, 480
local MARCHE, VIRAGE = 30, 16 -- secondes
local function tortue(): (Geant, (number) -> ())
	local g = geant("Tortue")
	morceau(g, "tortue-corps", 1, T)
	morceau(g, "tortue-tete", 2, T)
	morceau(g, "tortue-queue", 3, T)
	for i = 4, 7 do
		morceau(g, "tortue-patte", i, T * 1.05)
	end
	accrocher(g, "Pagode", 1, CF(-0.5 * T, 2.85 * T, 0.5 * T) * A(0, PI / 2, 0), 1.06)
	accrocher(g, "SakuraA", 1, CF(1.5 * T, 2.75 * T, -1.5 * T), 1.7)
	accrocher(g, "SakuraC", 1, CF(-1.6 * T, 2.65 * T, -1.7 * T), 1.4)
	accrocher(g, "Pin", 1, CF(1.7 * T, 2.65 * T, 1.4 * T), 1.5)
	accrocher(g, "Pin", 1, CF(-1.5 * T, 2.55 * T, 2.4 * T), 1.2)
	accrocher(g, "LanternePierre", 1, CF(0.9 * T, 2.95 * T, 0.2 * T), 1.8)
	return g, function(t: number)
		local k = t % (2 * (MARCHE + VIRAGE))
		local retour = k >= MARCHE + VIRAGE
		k -= if retour then MARCHE + VIRAGE else 0
		local m, v = math.min(k / MARCHE, 1), doux((k - MARCHE) / VIRAGE)
		local z = if retour then NORD + (SUD - NORD) * m else SUD + (NORD - SUD) * m
		local cap = (if retour then PI else 0) + v * PI -- cap 0 : vers -z
		local pas = t * 1.5
		local balance = math.sin(pas)
		local base = CF(X_TORTUE, 0.4, z) * A(0, cap, 0)
		local c = base * CF(balance * 0.06 * T, (2.02 + 0.04 * math.sin(pas * 2)) * T, 0) * A(0.012 * math.sin(pas * 2), 0, balance * 0.022)
		g.os[1] = c
		g.os[2] = c * CF(0, 0.9 * T, -3.7 * T) * A(0.09 * math.sin(t * 0.6) + 0.04, 0.32 * math.sin(t * 0.33), 0.03 * balance)
		g.os[3] = c * CF(0, 0.5 * T, 3.9 * T) * A(0, 0.3 * math.sin(t * 0.9), 0)
		for i = 0, 3 do -- pattes en diagonale : une paire avance pendant que l'autre pousse
			local cote, avant = if i % 2 == 0 then -1 else 1, if i < 2 then -1 else 1
			local phase = pas + (if (i == 0 or i == 3) then 0 else PI)
			local leve = math.max(0, math.cos(phase)) * 0.28 * T
			g.os[4 + i] = base * CF(cote * 2.65 * T, 2.31 * T + leve, avant * 2.5 * T - math.sin(phase) * 0.42 * T) * A(math.sin(phase) * 0.2, 0, 0)
		end
	end
end

---------------------------------------------------------------- vie
local lance = false
function Geants.demarrer()
	if lance then
		return
	end
	lance = true
	local dossier = Instance.new("Folder")
	dossier.Name = "Geants"
	dossier.Parent = workspace
	local vivants = {}
	task.spawn(function() -- un géant par image, sans retenir le démarrage
		while not Maillages.fini and not Maillages.erreur do -- sculptés après le reste
			task.wait(0.2)
		end
		for _, naissance in { dragon, oni, tortue } :: { () -> (Geant, (number) -> ()) } do
			local g, vie = naissance()
			vie(os.clock())
			bouger(g)
			for _, o in g.pieces do
				o.CastShadow = false -- grands et toujours en mouvement : leur ombre serait redessinée à chaque image
			end
			g.modele.Parent = dossier
			table.insert(vivants, { g = g, vie = vie })
			task.wait()
		end
	end)
	local image = 0
	RunService.Heartbeat:Connect(function()
		local t = os.clock()
		image += 1
		for i, x in vivants do
			local p = x.g.pieces[1]
			if (image + i) % 2 == 0 and p and (p.CFrame.Position - workspace.CurrentCamera.CFrame.Position).Magnitude > 260 then
				continue -- de loin, une image sur deux
			end
			x.vie(t)
			bouger(x.g)
		end
	end)
end

return Geants
