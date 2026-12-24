-- L'énergie du coup : poing géant de lumière, anneaux et spirales de charge, pierres qui lévitent, sol qui se fissure, puis l'explosion du contact.
-- Tout est dessiné par le code et déplacé d'un bloc à chaque image.
local RunService = game:GetService("RunService")

local Bestiaire = require(script.Parent.Bestiaire)
local Effets = require(script.Parent.Effets)
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local BLANC, NOIR = Color3.new(1, 1, 1), rgb(18, 12, 24)
local PI = math.pi

local Energie = {}

local function doux(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local function sortie(u: number): number -- part vite, finit lentement
	return 1 - (1 - math.clamp(u, 0, 1)) ^ 3
end

-- Le néon de Roblox blanchit les couleurs claires : on garde la teinte, mais franche et un peu sombre.
function Energie.franc(c: Color3, valeur: number): Color3
	local h, s = c:ToHSV()
	return Color3.fromHSV(h, math.max(s, 0.82), valeur)
end
local franc = Energie.franc

-- Le poing de lumière, tourné vers -z : paume sombre, quatre doigts repliés bien séparés, pouce, manchette. e : taille.
-- ajouter(taille, place, couleur, opacité, mat) pose une pièce.
function Energie.poing(ajouter: (Vector3, CFrame, Color3, number, boolean?) -> any, couleur: Color3, nuit: number)
	local vif, clair, moyen, ombre = franc(couleur, 0.86 * nuit), franc(couleur, 1):Lerp(BLANC, 0.18), franc(couleur, 0.62 * nuit), franc(couleur, 0.26 * nuit)
	ajouter(V(5.8, 5, 4.6), CF(0, 0, 0.4), ombre, 1, true)
	ajouter(V(5.4, 0.5, 4), CF(0, 2.6, 0.7), vif, 1) -- dos de la main
	for i = 0, 3 do
		local x, haut = -2.22 + i * 1.48, if i == 0 or i == 3 then -0.25 else 0.05
		ajouter(V(1.06, 2.5, 2.3), CF(x, 1.25 + haut, -2.5), vif, 1) -- première phalange
		ajouter(V(1.06, 0.6, 2.9), CF(x, 2.75 + haut, -1.4), clair, 1) -- jointure
		ajouter(V(1.06, 1.8, 1.9), CF(x, -1.2 + haut, -2.3), moyen, 1) -- doigt replié
	end
	for i = -1, 1 do -- traits sombres entre les doigts : sans ombres, le néon les confondrait
		ajouter(V(0.4, 4.6, 0.3), CF(i * 1.48, 0.2, -3.54), ombre, 1, true)
		ajouter(V(0.4, 0.3, 2.9), CF(i * 1.48, 2.62, -1.5), ombre, 1, true)
	end
	ajouter(V(4, 1.3, 1.4), CF(-0.8, -1.5, -3.3) * A(0, 0, 0.16), clair, 1)
	ajouter(V(3.4, 3.1, 4.4), CF(0, 0, 4.4), moyen, 1) -- poignet, manchette, avant-bras
	ajouter(V(4.6, 4.3, 1), CF(0, 0, 4), vif, 1)
	ajouter(V(3.8, 3.5, 0.5), CF(0, 0, 5.4), clair, 1)
end

---------------------------------------------------------------- outils
local function scene(nom: string): Model
	local m = Instance.new("Model")
	m.Name = nom
	return m
end
local function lumiere(parent: Instance, couleur: Color3, portee: number, force: number): PointLight
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = couleur, portee, force, false
	l.Parent = parent
	return l
end
local function encre(m: Model)
	local h = Instance.new("Highlight")
	h.FillTransparency, h.OutlineColor, h.DepthMode = 1, NOIR, Enum.HighlightDepthMode.Occluded
	h.Parent = m
end
-- Fait vivre une scène : maj(t) à chaque image, jusqu'à ce qu'elle renvoie vrai.
local function animer(m: Model, maj: (number) -> boolean?)
	local t, lien = 0, nil
	lien = RunService.Heartbeat:Connect(function(dt)
		t += dt
		if not m.Parent or maj(t) then
			lien:Disconnect()
			m:Destroy()
		end
	end)
end
local function deplacer(pieces, cadres)
	if #pieces > 0 then
		workspace:BulkMoveTo(pieces, cadres, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

---------------------------------------------------------------- la charge
-- main : la main qui frappe ; sol : pied du joueur, le torii vers -z ; rang 1 à 3.
-- Renvoie { poing = fonction(taille voulue du poing géant), exploser = fonction(), finir = fonction() }.
function Energie.charger(main: BasePart, sol: CFrame, couleur: Color3, rang: number)
	local m = scene("Energie")
	local roches = scene("Roches")
	roches.Parent = m
	encre(roches)
	local vif, clair, sombre = franc(couleur, 0.95), franc(couleur, 1):Lerp(BLANC, 0.12), franc(couleur, 0.6)
	local p = { parent = m, origine = CFrame.identity, pieces = {} }
	local cadres = {}
	local function piece(taille: Vector3, c: Color3, opacite: number?): BasePart
		local o = Bestiaire.piece(p, taille, CF(0, -60, 0), c, "bloc", true)
		o.CastShadow, o.Transparency = false, 1 - (opacite or 1)
		return o
	end
	-- trois anneaux inclinés autour du poing
	local ANNEAUX, COTES = 3, 12
	for i = 1, ANNEAUX do
		for _ = 1, COTES do
			piece(V(1, 0.05 + rang * 0.015, 0.1), if i == 2 then clair else vif, 0.9)
		end
	end
	-- deux spirales de cubes aspirés par le poing
	local BRINS, CUBES = 1 + rang, 13
	for _ = 1, BRINS do
		for k = 1, CUBES do
			piece(V(1, 1, 1) * 0.2, if k % 3 == 0 then clair else vif)
		end
	end
	-- fissures lumineuses qui courent sur le sol
	local fissures = {}
	for i = 1, 6 + rang * 2 do
		local a, r = (i + math.random() * 0.6) / (6 + rang * 2) * PI * 2, 0.8
		for k = 1, 3 do
			local l = 1.5 + math.random() * (1 + rang * 0.6)
			local cf = sol * A(0, a, 0) * CF(0, 0.1, -r - l / 2) * A(0, (math.random() - 0.5) * 0.7, 0)
			local o = piece(V(0.34 - k * 0.07, 0.09, l), if k == 1 then clair else sombre)
			o.CFrame = cf
			table.insert(fissures, { o = o, cf = cf, l = l, depart = k * 0.09 + math.random() * 0.1 })
			r += l
		end
	end
	-- pierres arrachées au sol
	local q = { parent = roches, origine = CFrame.identity, pieces = {} }
	local pierres, places = {}, {}
	for i = 1, 8 + rang * 3 do
		local a, r = i * 2.4 + math.random(), 3 + math.random() * (3.5 + rang)
		local e = 0.2 + math.random() ^ 2 * (0.4 + rang * 0.1)
		local o = Bestiaire.piece(q, V(e * 1.3, e, e * 1.1), CF(0, -60, 0), rgb(150, 126, 132):Lerp(rgb(104, 82, 98), math.random()), "bloc")
		o.Material, o.CastShadow = Enum.Material.Slate, false
		pierres[i] = { x = math.cos(a) * r, z = math.abs(math.sin(a)) * r - 0.6, h = 1 + math.random() * (3.4 + rang), t0 = math.random() * 0.35, tour = V(math.random(), math.random(), math.random()) * 2.4, v = Vector3.zero }
	end
	-- le poing géant, posé sur le vrai
	local f = { parent = scene("PoingGeant"), origine = CFrame.identity, pieces = {} }
	f.parent.Parent = m
	encre(f.parent)
	local modele = {}
	Energie.poing(function(taille, cf, c, _, mat)
		local o = Bestiaire.piece(f, taille * 0.02, CF(0, -60, 0), c, "bloc", not mat)
		o.CastShadow = false
		table.insert(modele, { taille = taille, cf = cf })
	end, couleur, 1)
	local lampe = lumiere(p.pieces[1], couleur, 14 + rang * 4, 0)
	m.Parent = workspace

	local ampleur, serre = 1, 1
	local voulu, taille, eclate = 0, 0, nil
	local fini = false
	local avance = sol.Rotation
	animer(m, function(t)
		local k = doux(t / 0.8)
		local centre = main.Position
		local oeil = workspace.CurrentCamera.CFrame.Position
		ampleur += (serre - ampleur) * 0.15
		local n = 0
		local disparait = if eclate then math.clamp((t - eclate) / 0.3, 0, 1) else 0
		for i = 1, ANNEAUX do
			local r = (2.5 + i * 0.6) * (1.6 - 0.6 * k) * ampleur + disparait * 9
			local tour = CF(centre) * avance * A(0.5 * i + t * (1.1 + i * 0.4), t * (if i % 2 == 0 then -1.7 else 1.4), 0)
			local cote = 2 * r * math.sin(PI / COTES) * 0.72
			for c = 1, COTES do
				n += 1
				cadres[n] = tour * A(0, c / COTES * PI * 2 + t * 5, 0) * CF(0, 0, r)
				local o = p.pieces[n]
				o.Size = V(cote * k * (1 - disparait), o.Size.Y, 0.1)
			end
		end
		for b = 1, BRINS do
			for c = 1, CUBES do
				n += 1
				local u = (c / CUBES + t * (0.7 + 0.5 * k)) % 1 -- 0 : loin, 1 : dans le poing
				local r, a = ((1 - u) ^ 1.3 * (4.6 + rang) + 0.3) * ampleur, b / BRINS * PI * 2 + u * 8 - t * 1.6
				cadres[n] = CF(centre + V(math.cos(a) * r, (1 - u) ^ 2 * -2.6 + math.sin(a * 2) * r * 0.16, math.sin(a) * r)) * A(a, a, 0)
				p.pieces[n].Size = V(1, 1, 1) * ((0.05 + 0.17 * math.sin(u * PI)) * k * (1 - disparait) + 0.01)
			end
		end
		for _, x in fissures do
			n += 1
			local u = sortie((t - x.depart) / 0.3) * (1 - disparait)
			cadres[n] = x.cf * CF(0, 0, x.l * (1 - u) / 2)
			x.o.Size = V(x.o.Size.X, 0.09, math.max(0.02, x.l * u))
		end
		for i = 1, n do
			if (cadres[i].Position - oeil).Magnitude < 2.6 then
				cadres[i] = CF(0, -60, 0)
			end
		end
		deplacer(p.pieces, cadres)
		for i, x in pierres do
			local u = sortie((t - x.t0) / 0.9)
			local y = u * x.h + math.sin(t * 2.4 + i) * 0.25 * u - 0.6 * (1 - u)
			local pos = V(x.x, y, x.z)
			if eclate then -- soufflées par le coup
				local s = t - eclate
				pos += V(x.x, 0, x.z).Unit * s * 34 + V(0, 16 * s - 48 * s * s, 6 * s)
			end
			if eclate and disparait > 0.5 then
				q.pieces[i].Size *= 0.93
			end
			places[i] = sol * CF(pos) * A(x.tour.X * t, x.tour.Y * t, x.tour.Z * t)
			if (places[i].Position - oeil).Magnitude < (if eclate then 10 else 7) then -- jamais devant l'objectif
				places[i] = CF(0, -60, 0)
			end
		end
		deplacer(q.pieces, places)
		taille += (voulu - taille) * (if eclate then 0.08 else 0.22)
		if taille > 0.012 and not (eclate and t - eclate > 0.55) then
			local file = if eclate then (t - eclate) * 62 else 0 -- au contact, il part devant : c'est lui l'onde
			local vue = CF(centre) * avance * CF(0, 0, -0.35 - taille * 1.2 - file)
			local battement = taille * (1 + 0.05 * math.sin(t * 30))
			local ici = {}
			for i, x in modele do
				f.pieces[i].Size = x.taille * battement
				ici[i] = vue * CF(x.cf.Position * battement) * x.cf.Rotation
			end
			deplacer(f.pieces, ici)
		end
		lampe.Brightness = 3.2 * k * (1 - disparait)
		return fini or (eclate ~= nil and t - eclate > 0.75)
	end)
	local moment = os.clock()
	return {
		poing = function(e: number)
			voulu = e
		end,
		serrer = function() -- pendant le geste, l'énergie colle au poing : la caméra est tout près
			serre = 0.42
		end,
		exploser = function()
			if not eclate then
				eclate = os.clock() - moment
				voulu = 1.5
			end
		end,
		finir = function()
			fini = true
		end,
	}
end

---------------------------------------------------------------- le contact
-- face : point d'impact, +z vers le joueur. force 0 à 1.
function Energie.impact(face: CFrame, sol: CFrame, couleur: Color3, rang: number, force: number)
	local m = scene("Impact")
	local vif, clair, sombre = franc(couleur, 0.95), franc(couleur, 1):Lerp(rgb(255, 214, 90), 0.45), franc(couleur, 0.42)
	local p = { parent = m, origine = CFrame.identity, pieces = {} }
	local cadres = {}
	local grand = (0.8 + 0.4 * force) * (0.85 + rang * 0.2)
	local function piece(c: Color3, opacite: number, forme: string?): BasePart
		local o = Bestiaire.piece(p, V(1, 1, 1) * 0.05, face, c, forme or "bloc", true)
		o.CastShadow, o.Transparency = false, 1 - opacite
		return o
	end
	-- étoile de manga : deux couronnes de pointes derrière le poing
	local pointes = {}
	for couche, l in { 4.4, 2.5 } do
		for i = 1, 14 do
			table.insert(pointes, { a = (i + (couche - 1) * 0.5) / 14 * PI * 2 + math.random() * 0.14, l = l * grand * (if i % 2 == 0 then 1 else 0.62) * (0.85 + math.random() * 0.3), z = -0.5 - couche * 0.25, e = 0.5 / couche })
			piece(if couche == 1 then vif else clair, 0.96, "rond")
		end
	end
	-- anneaux d'air comprimé qui partent l'un derrière l'autre dans l'axe du coup
	local COTES, NB = 18, 3 + rang
	for i = 1, NB do
		for _ = 1, COTES do
			piece(if i % 2 == 0 then clair else vif, 0.8)
		end
	end
	-- traits de vitesse qui filent devant
	local traits = {}
	for i = 1, 14 + rang * 8 do
		local a, r = i * 2.4, 1 + (i % 7) * 0.75 * grand
		traits[i] = { x = math.cos(a) * r, y = math.sin(a) * r, l = 9 + math.random() * 16, v = 90 + math.random() * 90, d = math.random() * 0.12 }
		piece(if i % 3 == 0 then clair else vif, 0.75)
	end
	-- souffle au ras du sol
	local SOUFFLE = 22
	for i = 1, SOUFFLE do
		piece(if i % 2 == 0 then vif else sombre, 0.7)
	end
	local lampe = lumiere(p.pieces[1], couleur, 26 + rang * 8, 6)
	m.Parent = workspace
	animer(m, function(t)
		local n = 0
		local oeil = workspace.CurrentCamera.CFrame.Position
		local ouvre, ferme = sortie(t / 0.09), 1 - doux((t - 0.13) / 0.2)
		for _, x in pointes do
			n += 1
			local l = x.l * (ouvre + 0.18 * math.min(1, t * 2))
			p.pieces[n].Size = V(math.max(0.02, x.e * grand * ouvre * ferme), math.max(0.02, l * 2), 0.12)
			cadres[n] = face * A(0, 0, x.a + t * 0.25) * CF(0, l * 0.8, x.z)
		end
		for i = 1, NB do
			local u = math.clamp((t - i * 0.045) / 0.6, 0, 1)
			local r = (1.2 + (6.5 + i * 1.7) * sortie(u)) * grand
			local z = -(1 + i * 2.2 + 26 * u * (0.6 + i * 0.16))
			local cote = 2 * r * math.sin(PI / COTES)
			for c = 1, COTES do
				n += 1
				local o = p.pieces[n]
				o.Size = V(cote * (0.75 + c % 2 * 0.3), (0.9 + c % 3 * 0.35) * grand * (1 - u) + 0.02, 0.9 * (1 - u) + 0.02)
				o.Transparency = 0.2 + 0.8 * u * u
				cadres[n] = face * CF(0, 0, z) * A(0, 0, c / COTES * PI * 2 + u * 1.4 * (if i % 2 == 0 then 1 else -1)) * CF(0, r, 0) * A(0.5, 0, 0)
			end
		end
		for i, x in traits do
			n += 1
			local s = math.max(0, t - x.d)
			local u = math.clamp(s / 0.42, 0, 1)
			p.pieces[n].Size = V(0.16, 0.16, math.max(0.02, x.l * math.sin(u * PI)))
			cadres[n] = face * CF(x.x * (1 + u), x.y * (1 + u), -2 - s * x.v)
		end
		local u = math.clamp(t / 0.55, 0, 1)
		local r = (2 + 15 * sortie(u)) * grand
		for i = 1, SOUFFLE do
			n += 1
			local o = p.pieces[n]
			o.Size = V(2 * r * math.sin(PI / SOUFFLE) * 0.8, (1 + i % 3 * 0.5) * (1 - u) * grand + 0.02, 0.5 * (1 - u) + 0.05)
			o.Transparency = 0.3 + 0.7 * u
			cadres[n] = sol * A(0, i / SOUFFLE * PI * 2, 0) * CF(0, 0.3, -r) * A(-0.5, 0, 0)
		end
		for i = 1, n do
			if (cadres[i].Position - oeil).Magnitude < 4 then
				cadres[i] = CF(0, -60, 0)
			end
		end
		deplacer(p.pieces, cadres)
		lampe.Brightness = 6 * (1 - math.min(1, t / 0.4))
		return t > 0.85
	end)
	-- poussière qui roule en cercle, puis le sol cède
	for i = 1, 6 + rang * 2 do
		local d = A(0, i / (6 + rang * 2) * PI * 2, 0).LookVector
		Effets.nuages((sol * CF(d * 3 + V(0, 0.4, 0))).Position, sol.Rotation * d * (7 + rang * 2), 2, rgb(214, 172, 150), 0.9 + rang * 0.15)
	end
	Effets.particules("etincelles", 18 + rang * 12, face, couleur)
	Effets.particules("cailloux", 10 + rang * 6, sol * CF(0, 0.4, -1), rgb(140, 110, 116))
end

return Energie
