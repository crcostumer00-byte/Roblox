-- La maquette de l'écran de chargement : une île à plots, le torii, les cerisiers, le soleil couchant et le poing sculpté.
-- Les vrais modèles du jeu s'y posent dès qu'ils sont fabriqués (voir Maillages.PREMIERS). À la fin, le poing part vers
-- la caméra. Elle flotte très haut au-dessus de la carte, avec son propre fond et ses propres lampes.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Effets = require(script.Parent.Effets)
local Energie = require(script.Parent.Energie)
local Maillages = require(script.Parent.Maillages)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local PI = math.pi

local Maquette = {}

local ORIGINE = CF(0, 2600, 0)
local PRUNE, PRUNE2 = rgb(96, 62, 104), rgb(78, 48, 88)
local HERBE, HERBE2, SABLE = rgb(132, 186, 92), rgb(114, 168, 84), rgb(236, 204, 150)
local CREME, OR = rgb(255, 238, 206), rgb(255, 196, 84)
-- modèle, avancée où il arrive, taille, x, y, z, tour
local POSES = {
	{ "v-Torii", 0.3, 0.44, 0, 0, -3.4, 0 },
	{ "v-SakuraA", 0.42, 0.44, 10.8, 0, -4.2, 0.4 },
	{ "v-SakuraB", 0.5, 0.48, -11.4, 0, -3.6, 0.3 },
	{ "v-LanternePierre", 0.56, 0.46, -4.6, 0, 6.6, 0 },
	{ "v-LanternePierre", 0.58, 0.46, 4.6, 0, 6.6, 0 },
	{ "v-LionA", 0.62, 0.44, -8.4, 0, 3.6, 0 },
	{ "v-LionB", 0.64, 0.44, 8.4, 0, 3.6, 0 },
	{ "v-Pin", 0.67, 0.26, -13, 0, 5.4, 0.5 },
	{ "v-SakuraB", 0.69, 0.25, 13, 0, 5.6, 2.2 },
	{ "v-NuageA", 0.1, 0.5, -30, -9, -20, 0.1 },
	{ "v-NuageB", 0.14, 0.62, 31, -5, -22, -0.1 },
	{ "v-NuageB", 0.2, 0.44, 24, -13, -4, 0.1 },
	{ "v-NuageA", 0.24, 0.32, -25, -14, 0, -0.1 },
}

-- Lettres de cinq lignes ; chaque rang donne les traits « début, longueur ».
local LETTRES: { [string]: { any } } = {
	P = { 3, { 0, 3 }, { 0, 1, 2, 1 }, { 0, 3 }, { 0, 1 }, { 0, 1 } },
	O = { 3, { 0, 3 }, { 0, 1, 2, 1 }, { 0, 1, 2, 1 }, { 0, 1, 2, 1 }, { 0, 3 } },
	I = { 1, { 0, 1 }, { 0, 1 }, { 0, 1 }, { 0, 1 }, { 0, 1 } },
	N = { 4, { 0, 1, 3, 1 }, { 0, 2, 3, 1 }, { 0, 1, 1, 1, 2, 1, 3, 1 }, { 0, 1, 2, 2 }, { 0, 1, 3, 1 } },
	U = { 3, { 0, 1, 2, 1 }, { 0, 1, 2, 1 }, { 0, 1, 2, 1 }, { 0, 1, 2, 1 }, { 0, 3 } },
	C = { 3, { 0, 3 }, { 0, 1 }, { 0, 1 }, { 0, 1 }, { 0, 3 } },
	H = { 3, { 0, 1, 2, 1 }, { 0, 1, 2, 1 }, { 0, 3 }, { 0, 1, 2, 1 }, { 0, 1, 2, 1 } },
	S = { 3, { 0, 3 }, { 0, 1 }, { 0, 3 }, { 2, 1 }, { 0, 3 } },
	M = { 5, { 0, 1, 4, 1 }, { 0, 2, 3, 2 }, { 0, 1, 2, 1, 4, 1 }, { 0, 1, 4, 1 }, { 0, 1, 4, 1 } },
}
local TITRE = "PUNCHISSIMO"

local CRANS = 24 -- briques de la barre de chargement, sur la face du socle
local POING = 0.98 -- taille du poing
local AVANT = 9 -- face avant du socle

type Piece = { o: BasePart, cf: CFrame, a: number, haut: number, ne: number? } -- a : avancée où la pièce arrive

-- Rend avancer(u) (0 à 1), ranger() et frapper(). La caméra est tenue jusqu'à ranger().
function Maquette.monter(): ((number) -> (), () -> (), () -> ())
	local m = Instance.new("Model")
	m.Name = "Maquette"
	local pieces: { Piece } = {}
	-- brique posée : (x, y, z) est le milieu de sa base, un plot = un stud, une brique fait 1 de haut
	local function brique(nx: number, nz: number, x: number, y: number, z: number, c: Color3, a: number, tour: number?, haut: number?)
		local h = haut or 1
		local o = Maillages.brique(nx, nz, V(nx, h * 1.2, nz), c)
		o.CastShadow = true
		table.insert(pieces, { o = o, cf = ORIGINE * CF(x, y + h * 0.6, z) * A(0, tour or 0, 0), a = a, haut = 5 })
	end
	-- brique tournée vers la caméra : ses plots regardent devant
	local function face(nx: number, ny: number, x: number, y: number, z: number, c: Color3, a: number, e: number, fond: number)
		local o = Maillages.brique(nx, ny, V(nx * e, fond, ny * e), c)
		table.insert(pieces, { o = o, cf = ORIGINE * CF(x, y, z + fond / 2) * A(PI / 2, 0, 0), a = a, haut = 0 })
		return pieces[#pieces]
	end
	local function bloc(taille: Vector3, cf: CFrame, c: Color3): BasePart
		local o = Instance.new("Part")
		o.Material = Enum.Material.SmoothPlastic
		o.Anchored, o.CanCollide, o.CanTouch, o.CanQuery, o.CastShadow = true, false, false, false, false
		o.Size, o.CFrame, o.Color, o.Parent = taille, ORIGINE * cf, c, m
		return o
	end

	-- fond : un dégradé de fin de journée, uni et doux
	local mur = bloc(V(560, 300, 2), CF(0, 0, -90), rgb(210, 120, 130))
	local g = Instance.new("SurfaceGui")
	g.Face, g.LightInfluence, g.SizingMode, g.CanvasSize, g.MaxDistance = Enum.NormalId.Back, 0, Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(560, 300), 0
	local toile = Instance.new("Frame")
	toile.Size, toile.BorderSizePixel, toile.BackgroundColor3 = UDim2.fromScale(1, 1), 0, Color3.new(1, 1, 1)
	local d = Instance.new("UIGradient")
	d.Rotation = 90
	d.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0.0, rgb(92, 66, 148)), ColorSequenceKeypoint.new(0.32, rgb(134, 80, 156)), ColorSequenceKeypoint.new(0.43, rgb(222, 112, 134)),
		ColorSequenceKeypoint.new(0.52, rgb(255, 162, 108)), ColorSequenceKeypoint.new(0.58, rgb(244, 142, 116)), ColorSequenceKeypoint.new(0.68, rgb(140, 80, 126)), ColorSequenceKeypoint.new(1, rgb(92, 58, 112)),
	})
	d.Parent, toile.Parent, g.Parent = toile, g, mur
	-- soleil : un disque doux et son halo, derrière le torii
	local ancre = bloc(V(0.2, 0.2, 0.2), CF(0, 8.4, -14), Color3.new())
	ancre.Transparency = 1
	local halo = Instance.new("BillboardGui")
	halo.Size, halo.LightInfluence, halo.MaxDistance = UDim2.fromScale(62, 62), 0, 0
	local lueur = Instance.new("ImageLabel")
	lueur.Size, lueur.BackgroundTransparency, lueur.Image = UDim2.fromScale(1, 1), 1, Effets.LUEUR
	lueur.ImageColor3, lueur.ImageTransparency = rgb(255, 196, 130), 0.3
	lueur.Parent = halo
	local disque = Instance.new("Frame")
	disque.AnchorPoint, disque.Position, disque.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(19 / 62, 19 / 62)
	disque.BorderSizePixel, disque.BackgroundColor3, disque.ZIndex = 0, Color3.new(1, 1, 1), 2
	local rond, teintes = Instance.new("UICorner"), Instance.new("UIGradient")
	rond.CornerRadius = UDim.new(0.5, 0)
	teintes.Rotation, teintes.Color = 90, ColorSequence.new(rgb(255, 238, 178), rgb(255, 178, 104))
	rond.Parent, teintes.Parent, disque.Parent = disque, disque, halo
	halo.Parent = ancre
	-- lampes : une grande, douce et chaude, devant à gauche ; une rose, à droite
	for _, q in { { V(-18, 16, 34), rgb(255, 226, 200), 0.75, 60 }, { V(24, 4, 26), rgb(255, 170, 170), 0.4, 48 } } do
		local o = bloc(V(0.2, 0.2, 0.2), CF(q[1]), Color3.new())
		o.Transparency = 1
		local l = Instance.new("PointLight")
		l.Color, l.Brightness, l.Range, l.Shadows, l.Parent = q[2], q[3], q[4], false, o
	end

	-- socle : là dès la première image
	bloc(V(32, 6.4, 18), CF(0, -4.2, 0), PRUNE)
	bloc(V(33.2, 0.7, 19.2), CF(0, -7.4, 0), PRUNE2)
	bloc(V(33.2, 0.5, 19.2), CF(0, -0.95, 0), PRUNE2)

	-- plaque de sol
	local n = 0
	for x = -14, 14, 4 do
		for z = -6.5, 6.5, 4 do
			n += 1
			brique(4, 4, x, -0.8, z, if (x + z * 2) // 4 % 2 == 0 then HERBE else HERBE2, 0.01 + 0.13 * n / 32, 0, 0.8)
		end
	end
	for i = 0, 3 do -- l'allée
		brique(4, 4, 0, 0, 6.5 - i * 4, SABLE, 0.15 + i * 0.012, 0, 0.3)
	end
	-- titre, en lettres de briques sur la face du socle
	local large, E = -1, 0.73
	for c in TITRE:gmatch(".") do
		large += if c == " " then 3 else LETTRES[c][1] + 1
	end
	local x0, rang = -large * E / 2, 0
	for c in TITRE:gmatch(".") do
		if c == " " then
			x0 += 3 * E
			continue
		end
		local l = LETTRES[c]
		for j = 1, 5 do
			local traits = l[j + 1]
			for k = 1, #traits, 2 do
				for u = 0, traits[k + 1] - 1 do
					face(1, 1, x0 + (traits[k] + u + 0.5) * E, -1.35 - j * E, AVANT, if c == "I" and j == 1 then OR else CREME, 0.03 + rang * 0.014, E, 0.55)
				end
			end
		end
		x0 += (l[1] + 1) * E
		rang += 1
	end
	-- barre de chargement : des briques éteintes, qui se colorent
	local crans, larg = {}, 29.6 / CRANS
	for i = 1, CRANS do
		local o = Maillages.brique(1, 1, V(larg * 0.94, 0.4, 0.9), PRUNE2)
		o.CFrame, o.Parent = ORIGINE * CF((i - 0.5 - CRANS / 2) * larg, -6, AVANT + 0.2) * A(PI / 2, 0, 0), m
		crans[i] = { o = o, plein = rgb(255, 116, 96):Lerp(rgb(255, 210, 96), i / CRANS), t = 0 }
	end
	-- les vrais modèles du jeu, posés dès qu'ils existent
	type Pose = { q: any, cf: CFrame, ne: number, pieces: { { o: BasePart, place: Vector3, taille: Vector3 } }? }
	local poses: { Pose } = {}
	for _, q in POSES do
		table.insert(poses, { q = q, cf = ORIGINE * CF(q[4], q[5], q[6]) * A(0, q[7], 0), ne = 0 })
	end
	local function poser(p: Pose, t: number)
		local modele = Maillages.modele(p.q[1])
		if not modele then
			return
		end
		local l = {}
		for i, x in modele do
			local o = x.piece:Clone()
			o.Parent = m
			l[i] = { o = o, place = x.cadre.Position, taille = x.piece.Size }
		end
		p.pieces, p.ne = l, t
	end
	local poing, neuf, coup = nil :: ((CFrame, number, number) -> ())?, 0, nil :: number?

	local voulu, vu, t = 0, 0, 0
	local camera = workspace.CurrentCamera
	local avant, champ = camera.CFrame, camera.FieldOfView
	local fini = false
	m.Parent = workspace

	RunService:BindToRenderStep("Maquette", Enum.RenderPriority.Last.Value, function(dt: number)
		if fini then
			return
		end
		t += dt
		vu += math.clamp((voulu - vu) * math.min(1, dt * 5), 0, dt * 0.5) -- la barre avance sans à-coup
		if voulu - vu < 0.004 then
			vu = voulu
		end
		for _, p in pieces do
			local ne = p.ne
			if not ne then
				if vu < p.a then
					continue
				end
				p.ne, ne = t, t
				p.o.Parent = m
			end
			local u = math.min(1, (t - ne :: number) / 0.55)
			if p.haut >= 0 then
				local r = (1 - u) ^ 3
				p.o.CFrame = p.cf + V(0, r * p.haut, if p.haut == 0 then r * 1.4 else 0)
				p.o.Transparency = math.max(0, 1 - u * 3)
				if u >= 1 then
					p.haut = -1
				end
			end
		end
		for i, k in crans do
			k.t = math.clamp(k.t + (if vu * CRANS >= i - 0.5 then dt * 3 else 0), 0, 1)
			k.o.Color = PRUNE2:Lerp(k.plein, k.t)
		end
		for _, p in poses do
			local e = p.q[3]
			if not p.pieces and vu >= p.q[2] then
				poser(p, t)
			end
			if p.pieces and p.ne >= 0 then -- il pousse du sol, dépasse un peu sa taille et se pose
				local u = math.min(1, (t - p.ne) / 0.7)
				local v = u - 1
				e *= 1 + 2.2 * v * v * v + 1.2 * v * v
				for _, x in p.pieces do
					x.o.Size = x.taille * math.max(e, 0.01)
					x.o.CFrame = p.cf * CF(x.place * e)
				end
				if u >= 1 then
					p.ne = -1
				end
			end
		end
		-- le poing flotte sous le torii ; à la fin il recule, puis part vers la caméra
		if not poing and vu >= 0.74 then
			poing, neuf = Energie.geant(m, rgb(255, 128, 84), Energie.peau(Players.LocalPlayer), nil, 0), t
		end
		local avance, recule = 0, 0
		if poing then
			local v = math.min(1, (t - neuf) / 0.8) - 1
			local e = math.max(0.01, POING * (1 + 2.4 * v * v * v + 1.4 * v * v))
			if coup then
				local u = t - coup
				avance = math.clamp((u - 0.26) / 0.26, 0, 1) ^ 2 * 0.9
				recule = 3.6 * math.sin(math.min(u / 0.26, 1) * PI / 2)
			end
			local ici = V(0, 5.4 + math.sin(t * 0.9) * 0.22, 2.6 - recule):Lerp(ORIGINE:PointToObjectSpace(camera.CFrame.Position), avance)
			poing(ORIGINE * CF(ici) * A(0.12, PI + (0.52 + math.sin(t * 0.4) * 0.1) * (1 - math.min(1, avance * 3)), 0.05), e, t)
		end
		-- caméra : un très lent va-et-vient. Sur un écran étroit elle recule pour garder tout le socle.
		local e = camera.ViewportSize
		local recul = 42 * math.max(1, 1.36 / math.max(e.X / math.max(e.Y, 1), 0.4))
		local cote = math.sin(t * 0.16) * 0.16
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = 40
		camera.CFrame = CFrame.lookAt((ORIGINE * CF(math.sin(cote) * recul, 2.6 + recul * 0.1, math.cos(cote) * recul)).Position, (ORIGINE * CF(0, 1.7, 0)).Position)
	end)

	return function(u: number)
		voulu = math.max(voulu, u)
	end, function()
		fini = true
		RunService:UnbindFromRenderStep("Maquette")
		camera.CFrame, camera.FieldOfView, camera.CameraType = avant, champ, Enum.CameraType.Custom
		m:Destroy()
	end, function()
		coup = if poing then t else nil
	end
end

return Maquette
