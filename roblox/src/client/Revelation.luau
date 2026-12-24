-- Animations des créatures très rares, entre l'œuf et la révélation. Un clic les passe.
-- LEGENDARIO : l'œuf monte au milieu d'une tour de briques d'or qui se construit autour de lui, puis s'ouvre.
-- DIVINO : la nuit tombe, les dix mondes entrent dans l'œuf un par un, puis un poing géant en briques descend du ciel et l'ouvre.
-- Puis, pour les deux, le réveil du monstre : un cercle se dessine au sol, une ombre immense en sort, ses yeux s'allument,
-- et il rugit : ses couleurs, ses effets et son nom arrivent d'un coup.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Biomes = require(Partage.Biomes)
local Creatures = require(Partage.Creatures)
local Bestiaire = require(script.Parent.Bestiaire)
local Effets = require(script.Parent.Effets)
local EffetsMonstres = require(script.Parent.EffetsMonstres)
local Frise = require(script.Parent.Frise)
local Interface = require(script.Parent.Interface)
local Maillages = require(script.Parent.Maillages)
local Sons = require(script.Parent.Sons)
local Squelette = require(script.Parent.Squelette)
local K = Interface.COULEURS
local creer, texte = Interface.creer, Interface.texte
local px, part = UDim2.fromOffset, UDim2.fromScale
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local BLANC, TAU = Color3.new(1, 1, 1), math.pi * 2
local OR, OR2 = Color3.fromRGB(222, 156, 62), Color3.fromRGB(240, 200, 104)

local Revelation = {}
local DUREES = { [4] = 3.8, [5] = 7 }
local REVEILS = { [4] = 5.6, [5] = 7 }
local CIEL = 200 -- hauteur de la chambre noire des DIVINO, au-dessus du décor
local SOL_DU_CIEL = -34 -- et de son sol, sous l'œuf

---------------------------------------------------------------- écran : lettres, voile de couleur, pénombre
local ecran = creer("ScreenGui", { Name = "Rare", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 6, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Players.LocalPlayer:WaitForChild("PlayerGui"))
local eclair = creer("Frame", { Name = "Eclair", BorderSizePixel = 0, Size = part(1, 1), BackgroundColor3 = BLANC, BackgroundTransparency = 1, ZIndex = 5 }, ecran)
local mot = creer("Frame", { Name = "Lettres", AnchorPoint = Vector2.new(0.5, 0.5), Position = part(0.5, 0.2), Size = px(1160, 170), BackgroundTransparency = 1, Visible = false }, ecran)
Interface.redimensionnable(mot)
local tChance = texte({ Name = "Odds", AnchorPoint = Vector2.new(0.5, 0), Position = px(580, 150), Size = px(900, 44), Text = "" }, mot, 4.5)

local penombre = Instance.new("ColorCorrectionEffect")
penombre.Name = "Penombre"
penombre.Enabled = false
penombre.Parent = Lighting

-- Un voile de couleur qui se lève doucement : jamais plus qu'à moitié plein, sauf pour la nuit.
local function voile(couleur: Color3, force: number, duree: number)
	eclair.BackgroundColor3 = couleur
	eclair.BackgroundTransparency = 1 - force
	TweenService:Create(eclair, TweenInfo.new(duree, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
end
Revelation.voile = voile

local lettres = {}
local grandeur = 1 -- Roblox ne grossit pas un texte au-delà de 100 pixels : on agrandit la lettre entière
local function preparerMot(contenu: string, couleur: Color3, large: number, taille: number)
	grandeur = taille
	for _, l in lettres do
		l:Destroy()
	end
	table.clear(lettres)
	local depart = 580 - (#contenu - 1) * large / 2
	for i = 1, #contenu do
		lettres[i] = texte({ Name = "Lettre", AnchorPoint = Vector2.new(0.5, 0.5), Position = px(depart + (i - 1) * large, 72), Size = px(160, 110), Text = contenu:sub(i, i), TextColor3 = couleur, Visible = false }, mot, 8)
	end
	tChance.Text = ""
	mot.Visible = true
end
local function frapperLettre(i: number)
	local l = lettres[i]
	l.Visible = true
	local e = creer("UIScale", { Scale = grandeur * 1.25 }, l)
	TweenService:Create(e, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = grandeur }):Play()
end

---------------------------------------------------------------- outils
local function doux(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
-- Pinceau dont les pièces sont déplacées à chaque image.
local function atelier(scene: Instance)
	return { parent = scene, origine = CFrame.identity, pieces = {} }
end
local function brique(p, taille: Vector3, couleur: Color3, clair: number): BasePart
	local o = Maillages.brique(1, 2, taille, couleur)
	o.CFrame, o.Transparency, o.Parent = CF(0, -300, 0), clair, p.parent
	table.insert(p.pieces, o)
	return o
end
local function teinte(x: number): Color3
	return Color3.fromHSV(x % 1, 0.6, 0.95)
end

-- Briques de couleur qui ressortent de la coquille, dessinées une fois pour un œuf de taille 1.
local function plots(scene: Instance, nombre: number, couleur: (number) -> Color3)
	local p, places = atelier(scene), {}
	for i = 1, nombre do
		local a, y = i * 2.4, 0.7 + (i * 0.37 % 1) * 2.9
		local r = 1.62 - math.abs(y - 1.9) * 0.24
		places[i] = { cf = A(0, a, 0) * CF(0, y, r) * A(math.pi / 2, 0, 0), taille = V(0.4, 0.45, 0.7) }
		brique(p, places[i].taille, couleur(i), 1)
	end
	return function(cf: CFrame, e: number, ouvertes: number, t: number)
		for i, o in p.pieces do
			o.Transparency = if i <= ouvertes then 0 else 1
			o.Color = couleur(i + t)
			o.Size = places[i].taille * e
			o.CFrame = cf * CF(places[i].cf.Position * e) * places[i].cf.Rotation
		end
	end
end

-- Anneaux de blocs qui montent le long d'un axe vertical.
local COTES = 14
local function anneaux(scene: Instance, nombre: number, couleur: (number) -> Color3)
	local liste = {}
	for k = 1, nombre do
		local p = atelier(scene)
		for _ = 1, COTES do
			brique(p, V(1, 0.4, 0.4), couleur(k), 1)
		end
		liste[k] = p.pieces
	end
	return function(sol: CFrame, t: number, rayon: number, haut: number, force: number)
		for k, l in liste do
			local u = (t * 0.28 + k / nombre) % 1
			local r = rayon * (1.25 - 0.55 * u)
			for i, o in l do
				o.Transparency = 1 - force * math.min(1, 1.6 * math.sin(u * math.pi))
				o.Color = couleur(k + t * 0.6)
				o.Size = V(TAU * r / COTES * 0.5, 0.7, 1)
				o.CFrame = sol * CF(0, u * haut, 0) * A(0, i / COTES * TAU + t * (if k % 2 == 0 then 0.45 else -0.45), 0) * CF(0, 0, r)
			end
		end
	end
end

-- Évènements déclenchés une seule fois, quand leur instant est passé.
local function minuterie(liste)
	local i = 1
	return function(t: number)
		while liste[i] and t >= liste[i][1] do
			liste[i][2]()
			i += 1
		end
	end
end

---------------------------------------------------------------- LEGENDARIO
local function legendario(scene: Instance, sol: CFrame, poser, e: number)
	local fin = DUREES[4]
	preparerMot("LEGENDARIO", OR2, 96, 1.15)
	penombre.Enabled = true
	local tourDeBriques = atelier(scene) -- elle se construit derrière l'œuf, assise par assise
	local LARGE, ASSISES = 9, 13
	for i = 1, LARGE * ASSISES do
		brique(tourDeBriques, V(1, 1, 1), if i % 5 == 0 then OR2 elseif i % 3 == 0 then OR:Lerp(K.noir, 0.14) else OR, 0)
	end
	local cailloux = atelier(scene)
	for i = 1, 16 do
		local t = 0.4 + i % 4 * 0.22
		Bestiaire.piece(cailloux, V(t, t * 0.8, t * 1.1), CF(0, -300, 0), if i % 3 == 0 then OR else K.fond2, "bloc")
	end
	local poserAnneaux, poserPlots = anneaux(scene, 5, function() return OR end), plots(scene, 14, function() return OR2 end)
	local temps = {
		{ 0, function() Sons.jouer("grave", 0.7) end },
		{ 0.45, function()
			Sons.jouer("supersonique", 0.8)
			Effets.secouer(0.7)
			Effets.onde(sol * CF(0, 0.6, 0) * A(math.pi / 2, 0, 0), 1, 34, OR2, 0.8)
		end },
	}
	for i = 1, 10 do
		table.insert(temps, { 1 + i * 0.11, function()
			frapperLettre(i)
			Sons.jouer("poing", 0.8 + i * 0.05, 0.5)
		end })
	end
	for i, q in { 1.5, 2.2, 2.8 } do
		table.insert(temps, { q, function()
			Sons.jouer("roche", 0.9 + i * 0.15)
			Effets.particules("etincelles", 14, sol * CF(0, 7, 0), OR2)
		end })
	end
	table.insert(temps, { fin - 0.5, function() Sons.jouer("charge", 1.5) end })
	table.sort(temps, function(a, b) return a[1] < b[1] end)
	local jouer = minuterie(temps)
	return function(t: number): (CFrame, number)
		jouer(t)
		penombre.Brightness, penombre.Contrast = -0.06 * doux(t / 0.8), 0.04 * doux(t / 0.8)
		local ouvre = doux((t - 0.4) / 0.25)
		local serre = doux((t - fin + 0.5) / 0.5) -- la caméra se rapproche juste avant l'ouverture
		local y = 4.2 * doux((t - 0.5) / 1.1)
		local agite = math.sin(t * 8) * 0.02 * (1 + 2 * serre)
		local pose = sol * CF(0, y + math.sin(t * 1.6) * 0.2, 0) * A(0, t * 0.8, agite)
		poser(pose, e * (1 + 0.18 * serre))
		poserPlots(pose, e * (1 + 0.18 * serre), if t > 2.8 then 14 elseif t > 2.2 then 8 elseif t > 1.5 then 4 else 0, t)
		local tour, r = -0.75 + t * 0.14, 16 + 5 * e - 4 * serre
		-- un quart de tour ronde derrière l'œuf : chaque brique tombe à sa place, un rang après l'autre
		local rayon, h = 6.5 + 3 * e, 1.5 + 0.25 * e
		for i, o in tourDeBriques.pieces do
			local rang, k = (i - 1) // LARGE, (i - 1) % LARGE
			local arrive = 0.4 + rang * 0.17 + k * 0.03
			local u = doux((t - arrive) / 0.4)
			local a = math.pi - 0.5 + (k - (LARGE - 1) / 2 + rang % 2 * 0.5) * 0.3
			o.Size = V(rayon * 0.29, h * 1.2, 2)
			o.Transparency = if u > 0 then 0 else 1
			o.CFrame = sol * A(0, a, 0) * CF(0, (rang + 0.55) * h + 7 * (1 - u), rayon + 2)
		end
		poserAnneaux(sol, t, 4 + 2.2 * e, 15, ouvre)
		for i, o in cailloux.pieces do
			local a, r = i * 2.4, 5 + i % 5 * 1.7
			o.CFrame = sol * CF(math.cos(a) * r, (doux((t - 0.45 - i * 0.05) / 2.4) * (4 + i % 4 * 2.2)) - 0.6, math.sin(a) * r) * A(t * 0.2 + i, t * 0.3 + i, 0)
		end
		local but = sol * CF(0, y + 2 * e + 0.6, 0)
		return CFrame.lookAt((sol * CF(math.sin(tour) * r, 2.4 + t * 0.8, math.cos(tour) * r)).Position, but.Position), 60 - 8 * serre
	end
end

---------------------------------------------------------------- DIVINO
local NUIT = Color3.fromRGB(7, 5, 18)
local function divino(scene: Instance, sol: CFrame, poser, e: number, onde)
	local fin = DUREES[5]
	local NOIR, COUP = 1.1, 4.7 -- la nuit est tombée ; le poing touche l'œuf
	preparerMot("DIVINO", BLANC, 150, 1.75)
	penombre.Enabled = true
	local ciel = sol * CF(0, CIEL, 0) -- tout se passe dans une chambre noire, loin au-dessus du décor
	local boite = atelier(creer("Model", { Name = "Nuit" }, scene)) -- elle reste jusqu'à la fin de la révélation
	for _, q in { { V(230, 2, 230), 0, 92, 0 }, { V(230, 2, 230), 0, SOL_DU_CIEL - 1, 0 }, { V(2, 186, 230), 114, 0, 0 }, { V(2, 186, 230), -114, 0, 0 }, { V(230, 186, 2), 0, 0, 114 }, { V(230, 186, 2), 0, 0, -114 } } do
		Bestiaire.piece(boite, q[1], ciel * CF(q[2], q[3], q[4]), NUIT, "bloc").CastShadow = false
	end
	for i = 1, 150 do -- étoiles
		local h, a = 1 - 1.3 * (i - 0.5) / 150, i * 2.39996
		local r = math.sqrt(1 - h * h)
		local s = 0.4 + i % 5 * 0.2
		local o = Bestiaire.piece(boite, V(s, s, s), ciel * CF(math.cos(a) * r * 98, h * 86, math.sin(a) * r * 98) * A(i, i, 0), if i % 4 == 0 then teinte(i * 0.13) else BLANC, "bloc", true)
		o.CastShadow = false
	end
	local eclats = atelier(scene) -- un cristal par monde
	for _, b in Biomes.liste do
		brique(eclats, V(1, 2.1, 1), Frise.vive(b.sol), 0)
	end
	local traits = atelier(scene) -- éventail de briques derrière l'œuf
	for i = 1, 20 do
		brique(traits, V(0.5, 1, 0.5), teinte(i / 20), 1)
	end
	local arc = function(i) return teinte(i * 0.09) end
	local poserAnneaux, poserPlots = anneaux(scene, 6, arc), plots(scene, 18, arc)
	local poing = nil
	local mange = 0 -- mondes déjà avalés
	local temps = {
		{ 0, function() Sons.jouer("tremblement", 0.7) end },
		{ 0.5, function()
			Sons.jouer("grave", 0.5)
		end },
		{ NOIR - 0.12, function() voile(NUIT, 1, 0.9) end },
		{ COUP - 0.95, function()
			Sons.jouer("supersonique", 0.6)
			local m = creer("Model", { Name = "PoingDivin" }, scene)
			poing = onde(m, Color3.fromRGB(255, 190, 40), 1.35)
		end },
		{ COUP, function()
			Sons.jouer("poing", 0.5)
			Sons.jouer("explosion", 0.6)
			Sons.jouer("tremblement", 0.9)
			Effets.secouer(1)
			for i = 0, 3 do
				task.delay(i * 0.16, function()
					if scene.Parent and mot.Visible then
						Effets.onde(ciel * A(i * 0.5, i * 0.4, 0), 2, 30 - i * 4, teinte(i / 4), 1.1)
						Effets.particules("confettis", 16, ciel * CF(0, 2, 0) * A(0, i, 0), teinte(i / 4))
					end
				end)
			end
		end },
		{ fin - 0.6, function() Sons.jouer("charge", 0.8) end },
	}
	for i = 1, #Biomes.liste do
		table.insert(temps, { NOIR + 0.5 + i * 0.2, function()
			mange = i
			Sons.jouer("de", 0.7 + i * 0.11)
			Sons.jouer("cristal", 0.7 + i * 0.08, 0.5)
		end })
	end
	for i = 1, 6 do
		table.insert(temps, { COUP + 0.35 + i * 0.13, function()
			frapperLettre(i)
			Sons.jouer("poing", 0.7, 0.8)
			Sons.jouer("grave", 0.7 + i * 0.09, 0.8)
		end })
	end
	table.insert(temps, { COUP + 1.35, function()
		tChance.Text = (string.gsub(tostring(Creatures.raretes[5].taux), "%.", ",")) .. " % DE BASE"
	end })
	table.sort(temps, function(a, b) return a[1] < b[1] end)
	local jouer = minuterie(temps)
	return function(t: number): (CFrame, number)
		jouer(t)
		local soir = doux(t / NOIR)
		penombre.Brightness = if t < NOIR then -0.3 * soir else 0
		if t < NOIR then -- encore au sol : l'œuf tremble, le jour s'éteint
			local agite = math.sin(t * 10) * 0.05 * soir
			poser(sol * CF(0, math.abs(math.sin(t * 5)) * 0.2, 0) * A(0, 0, agite), e)
			local r = 13 + 5 * e - 6 * soir
			return CFrame.lookAt((sol * CF(-r * 0.3, 3, r)).Position, (sol * CF(0, 2 * e, 0)).Position), 60 - 14 * soir
		end
		local s = t - NOIR
		local choc = t - COUP
		local gros = e * (1 + mange * 0.035)
		local monte = -16 * (1 - doux(s / 0.8))
		local tremble = if choc < 0 and choc > -1 then math.sin(t * 12) * 0.03 else 0
		-- frappé, l'œuf recule d'un coup puis flotte, au ralenti
		local recul = if choc > 0 then 4 * (1 - math.exp(-choc * 3)) else 0
		local pose = ciel * CF(recul, monte + math.sin(s * 2) * 0.4 - 1.5, 0) * A(0, s * 0.9, tremble - recul * 0.05)
		poser(pose, gros)
		poserPlots(pose, gros, if choc > 0 then 18 else math.floor(mange * 0.8), t)
		poserAnneaux(ciel * CF(recul, -9, 0), t, 7 + gros * 2, 22, doux((s - 0.6) / 1) * (if choc > 0 then 1 else 0.55))
		local coeur = (pose * CF(0, 1.9 * gros, 0)).Position
		for i, o in eclats.pieces do
			local arrive = NOIR + 0.5 + i * 0.2
			local u = doux((t - arrive + 0.75) / 0.75)
			local a = i / 10 * TAU + s * 0.6
			local loin = 13 * (1 - u)
			o.CFrame = CF(coeur) * A(0, a, 0) * CF(0, math.sin(i * 1.7) * 4 * (1 - u), loin) * A(s * 0.5, a, 0.3)
			o.Transparency = if t > arrive then 1 else 0
		end
		if poing then
			-- il descend du ciel vers l'œuf ; son avant regarde vers -z
			local u = math.clamp((choc + 0.95) / 0.95, 0, 1)
			local loin = 56 * (1 - u ^ 2.4) + 2.4 * gros + 4
			-- il arrive du fond, au-dessus et à gauche : on voit ses doigts grossir
			local visee = CFrame.lookAt(coeur + ciel:VectorToWorldSpace(V(-0.66, 0.46, -0.6)) * loin, coeur) * A(0, 0, -0.35)
			if choc < 0.5 then
				poing(visee, choc + 1.6)
			else
				for _, m in scene:GetChildren() do
					if m.Name == "PoingDivin" then
						m:Destroy()
					end
				end
				poing = nil
			end
		end
		for i, o in traits.pieces do
			local l = if choc > 0 then 30 * (1 - math.exp(-choc * 1.6)) else 0
			o.Transparency = if choc > 0 then 0.1 else 1
			o.Color = teinte(i / 20 + t * 0.06)
			o.Size = V(1.1, math.max(l, 0.1), 1.1)
			-- en éventail derrière l'œuf, jamais vers la caméra
			o.CFrame = CF(coeur) * ciel.Rotation * A(0, 0, i / 20 * TAU + t * 0.1) * A(-0.3 - i % 3 * 0.25, 0, 0) * CF(0, l / 2 + 2, 0)
		end
		for i, l in lettres do
			l.TextColor3 = teinte(i / 6 + t * 0.08)
		end
		-- caméra : lente orbite pendant l'absorption, de côté pour le coup, puis elle recule
		local but, tour, r, champ = coeur, 0.5 - s * 0.12, 21 - 3 * doux(s / 3), 62
		if choc > -0.95 then
			local v = doux((choc + 0.95) / 0.4)
			tour, r = tour * (1 - v), r + 4 * v
			but = coeur:Lerp(coeur + ciel:VectorToWorldSpace(V(-5, 3.4, 0)), v * (1 - doux(choc / 0.2)))
			champ = 62 + 4 * v
		end
		if choc > 0 then
			r += 2 * doux(choc / 2)
			champ = 66
		end
		-- l'écran est toujours vu de face : la chambre est tournée comme le sol
		local depuis = CF(but) * ciel.Rotation * A(0, tour, 0) * CF(0, 3.5, r)
		return CFrame.lookAt(depuis.Position, but + V(0, if choc > 0 then 2.5 * doux(choc / 0.6) else 0, 0)), champ
	end
end

---------------------------------------------------------------- le réveil du monstre
local OMBRE = Color3.fromRGB(13, 9, 18)
-- Où se tient le monstre : sur la terre du monde atteint, ou dans la nuit pour un DIVINO.
function Revelation.lieu(rarete: number, sol: CFrame): CFrame
	return if rarete == 5 then sol * CF(0, CIEL + SOL_DU_CIEL, 0) else sol
end

-- b : { modele, pieces, places, cadres, haut, large }, posé sur lieu. Renvoie la caméra à l'instant t, et de quoi conclure tout de suite.
function Revelation.reveiller(rarete: number, scene: Instance, lieu: CFrame, id: string, b): ((number) -> (CFrame, number), () -> ())
	local divin = rarete == 5
	local s = Bestiaire.squelette(b.places)
	local c1, c2 = EffetsMonstres.couleurs(id)
	local h, large = b.haut, b.large
	-- il sort du sol, ses yeux s'allument, il rugit
	local SORT, YEUX, CRI = 0.7, if divin then 3 else 2.2, if divin then 3.7 else 2.8
	mot.Visible = false
	penombre.Enabled = true
	local vraies = {}
	for i, o in b.pieces do
		vraies[i] = { o = o, c = o.Color, neon = o.Material == Enum.Material.Neon }
		o.Color = OMBRE
	end
	if s then
		s.calme = true
	end
	local face = lieu * A(0, math.pi + 0.25, 0)

	-- cercle tracé brique après brique, puis pierres qui se soulèvent
	local rayon = math.clamp(large, h * 0.35, h * 0.62) * 1.1
	local trace, pierres = atelier(scene), atelier(scene)
	for i = 1, 40 do
		local o = brique(trace, V(rayon * (if i <= 26 then 0.17 else 0.2), 0.4, 0.9), Maillages.neon(if i <= 26 then c1 else c2), 1)
		o.Material = Enum.Material.Neon
	end
	for i = 1, 26 do
		local e = 0.9 + i % 4 * 0.6
		brique(pierres, V(e, e * 0.8, e * 1.3), OMBRE:Lerp(c1, 0.12 + i % 3 * 0.07), 0)
	end
	-- derrière un DIVINO, une lune sombre à sa couleur se lève : son ombre se découpe dessus
	local lune = atelier(scene)
	if divin then
		local disque = Instance.new("Part")
		disque.Shape, disque.Material, disque.Color = Enum.PartType.Cylinder, Enum.Material.Neon, NUIT:Lerp(c1, 0.3)
		disque.Size = V(1, h * 1.8, h * 1.8)
		disque.Anchored, disque.CanCollide, disque.CanTouch, disque.CanQuery, disque.CastShadow, disque.Parent = true, false, false, false, false, scene
		table.insert(lune.pieces, disque)
		for i = 1, 30 do
			local o = brique(lune, V(h * 0.13, 1.6, h * (if i % 3 == 0 then 0.12 else 0.05)), Maillages.neon(if i % 3 == 0 then c2 else c1), 0.1)
			o.Material = Enum.Material.Neon
		end
	end
	local function poserLune(t: number)
		local leve = doux((t - 0.2) / 2.2)
		local centre = lieu * CF(0, h * (0.66 - 1.8 * (1 - leve)), -58)
		for i, o in lune.pieces do
			if i == 1 then
				o.CFrame = centre * A(0, math.pi / 2, 0)
			else
				o.CFrame = centre * A(0, 0, i / 30 * TAU + t * 0.07) * CF(0, h * 0.97, 0) * A(math.pi / 2, 0, 0)
			end
		end
	end
	local lampe = Instance.new("Part")
	lampe.Anchored, lampe.CanCollide, lampe.CanTouch, lampe.CanQuery, lampe.Transparency, lampe.Size = true, false, false, false, 1, V(1, 1, 1)
	lampe.CFrame, lampe.Parent = lieu * CF(0, 3, 0), scene
	local lueur = Instance.new("PointLight")
	lueur.Color, lueur.Range, lueur.Brightness, lueur.Shadows, lueur.Parent = c1, 60, 0, false, lampe

	local allume = false
	local function allumer()
		if allume then
			return
		end
		allume = true
		b.modele.Name = "Creature"
		EffetsMonstres.allumer(b, id, 3)
	end
	local temps = {
		{ 0, function()
			Sons.jouer("tremblement", 0.6)
			Sons.jouer("grave", 0.4, 0.8)
		end },
		{ 0.75, function() Sons.jouer("grave", 0.4, 0.8) end },
		{ SORT + 0.1, function()
			Sons.jouer("tremblement", 0.5)
			Effets.secouer(0.8)
			Effets.nuages((lieu * CF(0, 1, 0)).Position, Vector3.yAxis * 6, 14, OMBRE:Lerp(c1, 0.2), 2.2)
		end },
		{ SORT + 1, function() Effets.secouer(0.6) end },
		{ YEUX, function() Sons.jouer("cristal", 0.5) end },
		{ CRI, function()
			Sons.jouer("souffle", 0.5)
			allumer()
			if s then
				Squelette.rugir(s)
			end
		end },
		{ CRI + 0.62, function()
			Sons.jouer("explosion", 0.6)
			Effets.secouer(1)
			Effets.particules("confettis", 40, lieu * CF(0, h * 0.5, 0), c1)
			Effets.particules("etincelles", 40, lieu * CF(0, h * 0.4, 0), c2)
			voile(c1, if divin then 0.4 else 0.28, 0.9)
		end },
	}
	local jouer = minuterie(temps)
	local function couleurs(tout: number, yeux: number)
		for _, q in vraies do
			q.o.Color = OMBRE:Lerp(q.c, if q.neon then math.max(tout, yeux) else tout)
		end
	end
	local peint = -1
	local function vue(t: number): (CFrame, number)
		jouer(t)
		local sort, cri = doux((t - SORT) / (YEUX - SORT)), doux((t - CRI - 0.5) / 0.35)
		local yeux = doux((t - YEUX) / 0.5)
		if peint ~= cri + yeux then
			peint = cri + yeux
			couleurs(cri, yeux)
		end
		local reste = 1 - doux((t - REVEILS[rarete] + 1) / 0.9) -- la fiche s'ouvre sur des couleurs normales
		penombre.Brightness = (if divin then -0.04 else -0.2 * doux(t / 0.7)) * (1 - 0.7 * cri) * reste
		penombre.Contrast = 0.14 * doux(t / 0.7) * (1 - 0.5 * cri) * reste
		penombre.TintColor = BLANC:Lerp(c1, 0.22 * doux(t / 0.7) * (1 - cri))
		lueur.Brightness = 2.4 * doux(t / 0.8) + 0.9 * math.sin(t * 4.2) * (1 - cri) * doux(t) + 4 * cri * math.exp(-math.max(0, t - CRI - 0.6))
		if divin then
			poserLune(t)
		end
		-- le sol le recrache : il monte par à-coups adoucis
		local pousse = sort + 0.018 * math.sin(sort * 25) * (1 - sort)
		Bestiaire.poser(b, face * CF(0, -h * 1.04 * (1 - pousse), 0), 1)
		for i, o in trace.pieces do
			local dehors = i <= 26
			local n, k = if dehors then 26 else 14, if dehors then i else i - 26
			local u = doux((t - k / n * 0.8) / 0.25) * (1 - doux((t - CRI - 0.3) / 0.4)) -- le vrai cercle du monstre prend sa place
			o.Transparency = 1 - u
			o.CFrame = lieu * A(0, k / n * TAU + t * (if dehors then 0.2 else -0.3), 0) * CF(0, 0.35 + 0.8 * (1 - u), rayon * (if dehors then 1 else 0.72))
		end
		for i, o in pierres.pieces do
			local a, d = i * 2.4, rayon * (0.5 + i % 5 * 0.16)
			local leve = doux((t - SORT - i * 0.03) / 2)
			local souffle = math.max(0, t - CRI - 0.55)
			local loin = d + 60 * (1 - math.exp(-souffle * 1.6))
			o.Transparency = if t < SORT or souffle > 1.6 then 1 else math.clamp(souffle - 0.6, 0, 1)
			o.CFrame = lieu * CF(math.cos(a) * loin, leve * (3 + i % 6 * h * 0.11) + 8 * souffle - 14 * souffle ^ 2 * 0.5 - 1, math.sin(a) * loin) * A(t * 0.4 + i, t * 0.5 + i, 0)
		end
		-- la caméra monte de ses pieds à ses yeux, puis recule d'un coup de poumon
		local monte, recule = doux((t - 0.4) / (CRI - 0.6)), doux((t - CRI - 0.35) / 1.1)
		local grand = math.max(h, large * 1.15)
		local tour = 0.62 - 0.5 * monte - 0.16 * recule + 0.03 * math.max(0, t - CRI)
		local loin = h * (1.12 - 0.12 * monte) + (grand * 1.62 - h) * recule + large * 0.35 * (1 - recule)
		local vise = h * (0.12 + 0.62 * monte - 0.24 * recule)
		local depuis = lieu * A(0, tour, 0) * CF(0, h * (0.07 + 0.36 * monte - 0.17 * recule) + 1.5, loin)
		return CFrame.lookAt(depuis.Position, (lieu * CF(0, vise, 0)).Position), 58 + 4 * recule
	end
	return vue, function()
		allumer()
		couleurs(1, 1)
		Revelation.finir()
		if s then
			s.calme = false
		end
		for _, p in { trace, pierres } do
			for _, o in p.pieces do
				o:Destroy()
			end
		end
		lampe:Destroy()
		Bestiaire.poser(b, face, 1)
	end
end

---------------------------------------------------------------- appels
function Revelation.dureeReveil(rarete: number): number
	return if Effets.calme() then 0 else REVEILS[rarete] or 0
end
function Revelation.duree(rarete: number): number
	return if Effets.calme() then 0 else DUREES[rarete] or 0
end
-- poser(cadre, échelle) place l'œuf ; onde : Voyage.onde. Renvoie la caméra pour l'instant t.
function Revelation.commencer(rarete: number, scene: Instance, sol: CFrame, poser: (CFrame, number) -> (), e: number, onde): (number) -> (CFrame, number)
	return if rarete == 5 then divino(scene, sol, poser, e, onde) else legendario(scene, sol, poser, e)
end
function Revelation.finir()
	mot.Visible, penombre.Enabled = false, false
	penombre.Brightness, penombre.Contrast, penombre.TintColor = 0, 0, BLANC
end

return Revelation
