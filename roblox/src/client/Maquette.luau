-- La maquette de l'écran de chargement : un socle de présentation en briques, le torii, le soleil couchant et le poing,
-- montés pièce par pièce pendant que le jeu se prépare. Elle flotte très haut au-dessus de la carte, avec son propre fond.
local RunService = game:GetService("RunService")

local Energie = require(script.Parent.Energie)
local Maillages = require(script.Parent.Maillages)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local PI = math.pi

local Maquette = {}

local ORIGINE = CF(0, 2600, 0)
local PRUNE, PRUNE2 = rgb(74, 58, 84), rgb(60, 47, 70)
local HERBE, HERBE2, SABLE, PIERRE = rgb(122, 164, 98), rgb(108, 150, 90), rgb(222, 196, 152), rgb(150, 142, 150)
local LAQUE, LAQUE2, TUILE = rgb(164, 58, 60), rgb(146, 50, 56), rgb(70, 62, 82)
local CREME, OR = rgb(250, 232, 200), rgb(238, 186, 92)
local ROSE, ROSE2, ROSE3, TRONC = rgb(236, 168, 184), rgb(224, 146, 168), rgb(244, 194, 202), rgb(122, 86, 74)
local SOLEIL = { rgb(255, 222, 146), rgb(252, 206, 126), rgb(248, 186, 110), rgb(242, 164, 100), rgb(234, 142, 96) }
local MONT, MONT2 = rgb(134, 122, 164), rgb(116, 104, 148)

-- Lettres de cinq lignes ; chaque rang donne les traits « début, longueur ».
local LETTRES: { [string]: { any } } = {
	P = { 3, { 0, 3 }, { 0, 1, 2, 1 }, { 0, 3 }, { 0, 1 }, { 0, 1 } },
	O = { 3, { 0, 3 }, { 0, 1, 2, 1 }, { 0, 1, 2, 1 }, { 0, 1, 2, 1 }, { 0, 3 } },
	I = { 1, { 0, 1 }, { 0, 1 }, { 0, 1 }, { 0, 1 }, { 0, 1 } },
	N = { 4, { 0, 1, 3, 1 }, { 0, 2, 3, 1 }, { 0, 1, 1, 1, 2, 1, 3, 1 }, { 0, 1, 2, 2 }, { 0, 1, 3, 1 } },
	G = { 4, { 0, 4 }, { 0, 1 }, { 0, 1, 2, 2 }, { 0, 1, 3, 1 }, { 0, 4 } },
	F = { 3, { 0, 3 }, { 0, 1 }, { 0, 2 }, { 0, 1 }, { 0, 1 } },
	A = { 3, { 0, 3 }, { 0, 1, 2, 1 }, { 0, 3 }, { 0, 1, 2, 1 }, { 0, 1, 2, 1 } },
	L = { 3, { 0, 1 }, { 0, 1 }, { 0, 1 }, { 0, 1 }, { 0, 3 } },
}
local TITRE = "POING FINAL"

local CRANS = 24 -- briques de la barre de chargement, sur la face du socle
local POING = 1.3 -- taille du poing
local AVANT = 9 -- face avant du socle

type Piece = { o: BasePart, cf: CFrame, a: number, haut: number, ne: number? } -- a : avancée où la pièce arrive

-- Rend avancer(u) (0 à 1) et ranger(). La caméra est tenue jusqu'à ranger().
function Maquette.monter(): ((number) -> (), () -> ())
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
	local mur = bloc(V(560, 300, 2), CF(0, 0, -90), rgb(136, 104, 146))
	local g = Instance.new("SurfaceGui")
	g.Face, g.LightInfluence, g.SizingMode, g.CanvasSize, g.MaxDistance = Enum.NormalId.Back, 0, Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(560, 300), 0
	local toile = Instance.new("Frame")
	toile.Size, toile.BorderSizePixel, toile.BackgroundColor3 = UDim2.fromScale(1, 1), 0, Color3.new(1, 1, 1)
	local d = Instance.new("UIGradient")
	d.Rotation = 90
	d.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, rgb(92, 76, 128)), ColorSequenceKeypoint.new(0.34, rgb(120, 92, 144)), ColorSequenceKeypoint.new(0.5, rgb(164, 110, 146)),
		ColorSequenceKeypoint.new(0.62, rgb(208, 134, 134)), ColorSequenceKeypoint.new(1, rgb(196, 122, 128)),
	})
	d.Parent, toile.Parent, g.Parent = toile, g, mur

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
	-- soleil : un disque de briques dont les plots regardent la caméra
	local RANGS = { 3, 5, 6, 7, 7, 7, 7, 6, 5, 3 }
	for j, demi in RANGS do
		local y, x = 17.6 - j * 1.6, -demi
		local c = SOLEIL[math.ceil(j / 2)]
		while x < demi do
			local l = if demi - x >= 4 then 4 elseif demi - x >= 2 then 2 else 1
			local o = if l == 1 then Maillages.brique(1, 2, V(1.2, 0.8, 1.6), c) elseif l == 2 then Maillages.brique(2, 2, V(2.4, 0.8, 1.6), c) else Maillages.brique(2, 4, V(1.6, 0.8, 4.8), c)
			table.insert(pieces, { o = o, cf = ORIGINE * CF((x + l / 2) * 1.2, y, -8.2) * A(PI / 2, 0, 0) * A(0, if l == 4 then PI / 2 else 0, 0), a = 0.2 + (#RANGS - j) * 0.018 + (x + demi) * 0.0012, haut = 3 })
			x += l
		end
	end
	-- montagne, à gauche au fond
	for y, l in { 8, 6, 4, 4, 2, 2 } do
		local c = if y >= 5 then CREME elseif y % 2 == 0 then MONT else MONT2
		for i = 0, l / 2 - 1 do
			brique(2, 4, -11 + (i + 0.5 - l / 4) * 2 + (if y % 2 == 0 then 0.5 else 0), y - 1, -5.4, c, 0.4 + y * 0.014 + i * 0.003, 0)
		end
	end
	-- cerisiers
	for k, q in { { 11.5, -3.5, 5, 1 }, { -12, 2.5, 3, 0.7 }, { 12.4, 4.4, 2, 0.6 } } do
		local x, z, h, debut = q[1], q[2], q[3], 0.44 + k * 0.05
		for y = 0, h - 1 do
			brique(1, 1, x, y, z, TRONC, debut + y * 0.008)
		end
		local etages = if k == 1 then { { 4, 4 }, { 4, 4 }, { 2, 4 }, { 2, 2 } } else { { 2, 4 }, { 2, 2 } }
		for y, t in etages do
			brique(t[1], t[2], x + (if y % 2 == 0 then 0.5 else 0), h + y - 1, z, ({ ROSE2, ROSE, ROSE3, ROSE })[y], debut + 0.05 + y * 0.014, if y % 2 == 0 then PI / 2 else 0)
		end
	end
	-- buissons, lanternes et pierres de l'allée
	for i, q in { { -5, 5.6, 1 }, { 5, 5.6, 1 }, { -5, -1.6, 1 }, { 5, -1.6, 1 } } do
		local a = 0.6 + i * 0.01
		brique(1, 1, q[1], 0, q[2], PIERRE, a)
		brique(1, 1, q[1], 1, q[2], OR, a + 0.01)
		brique(2, 2, q[1], 2, q[2], TUILE, a + 0.02, 0, 0.5)
	end
	for i, q in { { -8, 6.4 }, { 8, 6.6 }, { -8.6, -0.4 }, { 8, 0.4 } } do
		brique(2, if i % 2 == 0 then 3 else 2, q[1], 0, q[2], if i % 2 == 0 then HERBE2:Lerp(TUILE, 0.12) else HERBE:Lerp(CREME, 0.12), 0.58 + i * 0.012)
	end
	-- torii
	for _, s in { -1, 1 } do
		brique(2, 3, s * 6.2, 0, -3, TUILE, 0.56)
		for y = 1, 10 do
			brique(2, 2, s * 6.2, y, -3, if y % 2 == 0 then LAQUE else LAQUE2, 0.57 + y * 0.012)
		end
	end
	for i = -2, 2 do
		brique(2, 4, i * 4, 8, -3, LAQUE2, 0.7 + (i + 2) * 0.006, PI / 2)
		brique(2, 4, i * 4, 11, -3, LAQUE, 0.73 + (i + 2) * 0.006, PI / 2)
		brique(2, 4, i * 4.1, 12 + (if math.abs(i) == 2 then 0.35 else 0), -3, TUILE, 0.76 + (i + 2) * 0.006, PI / 2)
	end
	for y = 9, 10 do
		brique(2, 2, 0, y, -3, OR, 0.735)
	end
	-- titre, en lettres de briques sur la face du socle
	local large, E = -1, 0.62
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
	local crans, larg = {}, 24 / CRANS
	for i = 1, CRANS do
		local o = Maillages.brique(1, 1, V(larg * 0.92, 0.4, 0.92), PRUNE2)
		o.CFrame, o.Parent = ORIGINE * CF((i - 0.5 - CRANS / 2) * larg, -5.75, AVANT + 0.2) * A(PI / 2, 0, 0), m
		crans[i] = { o = o, plein = rgb(224, 118, 100):Lerp(rgb(246, 204, 122), i / CRANS), t = 0 }
	end
	-- le poing, assemblé devant le soleil, à travers le torii
	local morceaux = Energie.poing(rgb(246, 128, 92), 1)
	local doigts = Energie.monter(m, morceaux, POING)
	for _, o in doigts do
		o.Parent, o.CastShadow = nil, true
	end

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
		local flotte = ORIGINE * CF(0, 5.2 + math.sin(t * 0.8) * 0.18, 2.6) * A(0.06, PI + math.sin(t * 0.35) * 0.14, 0)
		for i, x in morceaux do
			local a = 0.72 + i / #morceaux * 0.24
			if vu >= a then
				local o = doigts[i]
				local q = x :: any
				q.ne = q.ne or t
				local r = (1 - math.min(1, (t - q.ne) / 0.7)) ^ 3
				o.Parent = m
				o.Transparency = math.min(1, r * 1.5)
				o.CFrame = flotte * CF(x.cf.Position * POING * (1 + r * 1.6)) * x.cf.Rotation
			end
		end
		-- caméra : un très lent va-et-vient. Sur un écran étroit elle recule pour garder tout le socle.
		local e = camera.ViewportSize
		local recul = 45 * math.max(1, 1.36 / math.max(e.X / math.max(e.Y, 1), 0.4))
		local cote = math.sin(t * 0.16) * 0.13
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = 40
		camera.CFrame = CFrame.lookAt((ORIGINE * CF(math.sin(cote) * recul, 3.4 + recul * 0.12, math.cos(cote) * recul)).Position, (ORIGINE * CF(0, 1.7, 0)).Position)
	end)

	return function(u: number)
		voulu = math.max(voulu, u)
	end, function()
		fini = true
		RunService:UnbindFromRenderStep("Maquette")
		camera.CFrame, camera.FieldOfView, camera.CameraType = avant, champ, Enum.CameraType.Custom
		m:Destroy()
	end
end

return Maquette
