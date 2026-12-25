-- Animations des créatures très rares, entre l'œuf et la révélation. Un clic les passe.
-- LEGENDARIO : l'œuf s'élève dans une colonne de lumière dorée, trois battements soulèvent le sol, puis il s'ouvre.
-- DIVINO : la nuit tombe, les dix mondes entrent dans l'œuf un par un, puis un poing géant descend du ciel et l'ouvre.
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
local Scene = require(script.Parent.Scene)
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
local REVEILS = { [4] = 6.4, [5] = 7.6 }
local CIEL = 560 -- hauteur de la chambre noire des DIVINO, au-dessus du décor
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
-- L'image entière s'assombrit : u de 0 à 1, réglé à chaque image.
function Revelation.nuit(u: number)
	if u > 0 then
		eclair.BackgroundColor3, eclair.BackgroundTransparency = Color3.fromRGB(7, 5, 18), 1 - u
	end
end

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

-- Un battement : 1 à l'instant du coup, puis retombe.
local function battement(t: number, instants: { number }): number
	local r = 0
	for _, i in instants do
		if t >= i then
			r = math.max(r, Effets.choc(t - i, 4))
		end
	end
	return r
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
	local BATS = { 1.5, 2.2, 2.8 }
	preparerMot("LEGENDARIO", OR2, 96, 1.15)
	penombre.Enabled = true
	local colonne = Effets.faisceau(scene, sol, 120, OR)
	local rayons = Scene.rayons(scene, 16, OR2)
	local cercles = {}
	for i = 1, 3 do
		cercles[i] = Scene.cercle(scene, if i == 2 then OR2 else OR, 0.16)
	end
	local cailloux = atelier(scene)
	for i = 1, 18 do
		local t = 0.5 + i % 4 * 0.24
		brique(cailloux, V(t * 1.2, t, t * 1.2), if i % 3 == 0 then OR else Color3.fromRGB(158, 136, 150), 0)
	end
	local temps = {
		{ 0, function() Sons.jouer("grave", 0.7) end },
		{ 0.45, function()
			Sons.jouer("gong", 0.75, 1.2)
			Sons.jouer("supersonique", 0.8)
			Sons.jouer("eboulis", 0.9)
			Effets.onde(sol * CF(0, 0.6, 0) * A(math.pi / 2, 0, 0), 1, 30, OR2, 0.8)
			Effets.solSouleve(sol, 6 + 2 * e, Color3.fromRGB(128, 108, 122), true, 2.6)
		end },
	}
	for i = 1, 10 do
		table.insert(temps, { 1 + i * 0.11, function()
			frapperLettre(i)
			Sons.jouer("poing", 0.8 + i * 0.05, 0.6)
			Sons.jouer("note", Sons.gamme(i - 1), 0.9)
		end })
	end
	for i, q in BATS do
		table.insert(temps, { q, function()
			Sons.jouer("roche", 0.9 + i * 0.15)
			Sons.jouer("coquille", 0.8, 1 + i * 0.2)
			Sons.jouer("grave", 0.8 + i * 0.12)
			Effets.onde(sol * CF(0, 0.6, 0) * A(math.pi / 2, 0, 0), 2, 14 + 4 * i, OR2, 0.55)
			Effets.particules("etincelles", 8 + 3 * i, sol * CF(0, 6, 0), OR2)
		end })
	end
	table.insert(temps, { math.max(0, fin - 1.7), function() Sons.monter("aspire", math.min(1.7, fin)) end })
	table.sort(temps, function(a, b) return a[1] < b[1] end)
	local jouer = minuterie(temps)
	return function(t: number): (CFrame, number)
		jouer(t)
		penombre.Brightness, penombre.Contrast = -0.05 * doux(t / 0.8), 0.05 * doux(t / 0.8)
		local ouvre = doux((t - 0.3) / 0.8)
		local serre = doux((t - fin + 0.6) / 0.6) -- la caméra se rapproche juste avant l'ouverture
		local bat = battement(t, BATS)
		local y = 5 * doux((t - 0.5) / 1.3)
		local gros = e * (1 + 0.12 * bat + 0.16 * serre)
		local tremble = math.sin(t * 15) * 0.03 * serre
		poser(sol * CF(0, y + math.sin(t * 1.6) * 0.25, 0) * A(0, t * t * 0.35 + t * 0.5, 0) * A(0, 0, 0.05 * math.sin(t * 2.1) + tremble), gros, 1 + 0.16 * bat - 0.06 * serre)
		local coeur = sol * CF(0, y + 2.1 * gros, 0)
		colonne(ouvre * (0.6 + 0.4 * bat + 0.3 * serre), (5 + 2 * e) * ouvre * (1 + 0.5 * bat + 0.6 * serre))
		for i, poserCercle in cercles do -- ils tournent autour de l'œuf comme un gyroscope, et se resserrent à la fin
			local a = t * (0.9 + 0.3 * i) + i * 2
			poserCercle(coeur * A(0.5 * math.sin(a), a * 0.6, 0.42 * math.cos(a * 0.8 + i)), (3 + 0.9 * i) * e * ouvre * (1 + 0.1 * bat - 0.35 * serre), ouvre * 0.9)
		end
		for i, o in cailloux.pieces do
			local a, d = i * 2.4 + t * 0.25, 5 + i % 5 * 1.7
			local leve = doux((t - 0.45 - i * 0.05) / 2.4)
			o.CFrame = sol * CF(math.cos(a) * d, leve * (3 + i % 4 * 2.4) - 0.8 + 0.5 * bat, math.sin(a) * d) * A(t * 0.5 + i, t * 0.7 + i, 0)
		end
		local tour, r = 0.75 - t * 0.14, 17 + 6 * e - 5 * serre
		local depuis = sol * CF(math.sin(tour) * r, 1.8 + t * 0.9, math.cos(tour) * r)
		local vue = CFrame.lookAt(depuis.Position, (sol * CF(0, y * 0.9 + 1.9 * e + 0.8, 0)).Position)
		rayons(CFrame.lookAt(coeur.Position, depuis.Position) * A(0, math.pi, 0) * CF(0, 0, -5 - 2 * e), 24, ouvre * (0.5 + 0.5 * bat), t * 0.12)
		return vue, 58 - 9 * serre
	end
end

---------------------------------------------------------------- DIVINO
local NUIT = Color3.fromRGB(7, 5, 18)
local function divino(scene: Instance, sol: CFrame, poser, e: number, onde, teindre)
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
		local o = Bestiaire.piece(boite, V(s, s, s), ciel * CF(math.cos(a) * r * 98, h * 86, math.sin(a) * r * 98) * A(i, i, 0), Maillages.neon(if i % 4 == 0 then teinte(i * 0.13) else Color3.fromRGB(226, 218, 255)), nil, true)
		o.CastShadow = false
	end
	local billes = {} -- une bille de lumière par monde
	for i, b in Biomes.liste do
		billes[i] = Scene.bille(scene, Frise.vive(b.sol))
	end
	local rayons, colonne = Scene.rayons(scene, 20, BLANC), Effets.faisceau(scene, ciel * CF(0, SOL_DU_CIEL, 0), 130, Color3.fromRGB(190, 170, 255))
	local cercles = {}
	for i = 1, 4 do
		cercles[i] = Scene.cercle(scene, teinte(i / 4), 0.18)
	end
	local poing = nil
	local avale = -9 -- instant du dernier monde avalé
	local temps = {
		{ 0, function() Sons.jouer("tremblement", 0.7) end },
		{ 0.5, function()
			Sons.jouer("grave", 0.5)
			Sons.jouer("bol", 0.5)
		end },
		{ COUP - 1.8, function() Sons.monter("aspire", 1.8, 0.9) end },
		{ NOIR - 0.12, function() voile(NUIT, 1, 0.9) end },
		{ COUP - 0.95, function()
			Sons.monter("passage", 0.95, 1, 1.3)
			local m = creer("Model", { Name = "PoingDivin" }, scene)
			poing = onde(m, Color3.fromRGB(255, 190, 40), 1.35)
		end },
		{ COUP, function()
			Sons.jouer("poing", 0.5)
			Sons.jouer("enorme", 0.8)
			Sons.jouer("supersonique", 0.75)
			Sons.jouer("foudre", 0.8)
			Sons.jouer("bol", 0.4, 1.3)
			Sons.jouer("tremblement", 0.9)
			Effets.secouer(0.6)
			for i = 0, 3 do
				task.delay(i * 0.16, function()
					if scene.Parent and mot.Visible then
						Effets.onde(ciel * A(i * 0.5, i * 0.4, 0), 2, 30 - i * 4, teinte(i / 4), 1.1)
						Effets.particules("etincelles", 10, ciel * CF(0, 2, 0) * A(0, i, 0), teinte(i / 4))
					end
				end)
			end
		end },
		{ fin - 1.6, function() Sons.monter("aspire", 1.6) end },
	}
	for i = 1, #Biomes.liste do
		table.insert(temps, { NOIR + 0.5 + i * 0.2, function()
			avale = NOIR + 0.5 + i * 0.2
			teindre(Frise.vive(Biomes.liste[i].sol))
			Sons.jouer("note", Sons.gamme(i - 1), 1.1)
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
			local agite = math.sin(t * 7) * 0.045 * soir
			poser(sol * CF(0, 0.25 * (1 - math.cos(t * 4)), 0) * A(0, 0, agite), e)
			local r = 13 + 5 * e - 6 * soir
			return CFrame.lookAt((sol * CF(-r * 0.3, 3, r)).Position, (sol * CF(0, 2 * e, 0)).Position), 60 - 14 * soir
		end
		local s = t - NOIR
		local choc = t - COUP
		local gros = e * (1 + 0.35 * doux((t - NOIR - 0.5) / 2.2))
		local monte = -16 * (1 - doux(s / 0.8))
		local tremble = if choc < 0 and choc > -1 then math.sin(t * 12) * 0.03 else 0
		-- frappé, l'œuf recule d'un coup puis flotte, au ralenti
		local recul = if choc > 0 then 4 * (1 - math.exp(-choc * 3)) else 0
		local pose = ciel * CF(recul, monte + math.sin(s * 2) * 0.4 - 1.5, 0) * A(0, s * 0.9, tremble - recul * 0.05)
		local bat = Effets.choc(t - avale, 6)
		local plat = if choc > 0 then -math.exp(-choc * 5) * math.sin(choc * 10) else 0 -- écrasé par le coup, il reprend sa forme
		gros *= 1 + 0.07 * bat
		poser(pose, gros, 1 + 0.08 * bat + 0.32 * plat)
		if choc > 0 then
			teindre(teinte(t * 0.25))
		end
		local coeur = (pose * CF(0, 1.9 * gros, 0)).Position
		for i, poserBille in billes do
			local arrive = NOIR + 0.5 + i * 0.2
			local u = doux((t - arrive + 0.9) / 0.9)
			local a = i / 10 * TAU + s * 0.6 + 2.4 * u * u -- il tombe en spirale
			local d = (13 + 0.6 * i) * (1 - u)
			poserBille((CF(coeur) * A(0, a, 0) * CF(0, math.sin(i * 1.7) * 5 * (1 - u), d)).Position, if t > arrive then 0 else 0.75 * (1 - 0.6 * u))
		end
		for i, poserCercle in cercles do
			local a = t * (0.6 + 0.25 * i) + i * 1.7
			local souffle = if choc > 0 then 1 + 0.35 * math.exp(-choc * 3) * math.sin(choc * 7) else 1
			poserCercle(CF(coeur) * A(0.7 * math.sin(a), a * 0.5, 0.6 * math.cos(a * 0.7 + i)), (3.4 + 0.8 * i) * gros * souffle, doux((s - 0.4 - i * 0.25) / 0.6) * 0.85, teinte(i / 4 + t * 0.06))
		end
		colonne(doux((s - 0.5) / 1.5) * (0.35 + 0.3 * bat) + (if choc > 0 then 0.35 else 0), 6 + 4 * gros * (if choc > 0 then 1.6 else 1), teinte(t * 0.08))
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
		rayons(CFrame.lookAt(coeur, depuis.Position) * A(0, math.pi, 0) * CF(0, 0, -8), 46 * (1 - math.exp(-math.max(0, choc) * 3)), if choc > 0 then 1 else 0, t * 0.1, teinte(t * 0.06))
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
	local SORT, YEUX, CRI = 0.5, if divin then 3.3 else 2.6, if divin then 4 else 3.2
	mot.Visible = false
	penombre.Enabled = true
	-- son corps est une ombre au contour de sa couleur, qui fond d'un seul geste ; ses yeux et ses runes, eux, s'allument avant
	local chair, vraies = creer("Model", { Name = "Corps" }, b.modele), {}
	for _, o in b.pieces do
		if o.Material == Enum.Material.Neon then
			table.insert(vraies, { o = o, c = o.Color })
			o.Color = OMBRE
		else
			o.Parent = chair
		end
	end
	local ombre = creer("Highlight", { Name = "Ombre", FillColor = OMBRE, FillTransparency = 0, OutlineColor = c1:Lerp(BLANC, 0.25), OutlineTransparency = 0.35, DepthMode = Enum.HighlightDepthMode.Occluded, Adornee = chair }, chair)
	if s then
		s.calme = true
	end
	local face = lieu * A(0, math.pi + 0.25, 0)

	-- deux cercles de lumière s'ouvrent au sol, une colonne en monte, puis les pierres se soulèvent
	local rayon = math.clamp(large, h * 0.35, h * 0.62) * 1.1
	local pierres = atelier(scene)
	local cercles = { Scene.cercle(scene, c1, 0.3), Scene.cercle(scene, c2, 0.24), Scene.cercle(scene, c1, 0.2) }
	local colonne = Effets.faisceau(scene, lieu, h * 3, c1)
	for i = 1, 26 do
		local e = 0.9 + i % 4 * 0.6
		brique(pierres, V(e, e * 0.8, e * 1.3), OMBRE:Lerp(c1, 0.12 + i % 3 * 0.07), 0)
	end
	-- derrière un DIVINO, une lune sombre à sa couleur se lève : son ombre se découpe dessus
	local disque: Part? = nil
	local couronne, rayons
	if divin then
		local o = Instance.new("Part")
		o.Shape, o.Material, o.Color = Enum.PartType.Cylinder, Enum.Material.Neon, Maillages.neon(NUIT:Lerp(c1, 0.42))
		o.Size = V(1, h * 1.8, h * 1.8)
		o.Anchored, o.CanCollide, o.CanTouch, o.CanQuery, o.CastShadow, o.Parent = true, false, false, false, false, scene
		disque, couronne, rayons = o, Scene.cercle(scene, c1, 1.2), Scene.rayons(scene, 22, c1)
	end
	local function poserLune(t: number)
		local leve = doux((t - 0.2) / 2.2)
		local centre = lieu * CF(0, h * (0.66 - 1.8 * (1 - leve)), -58);
		(disque :: Part).CFrame = centre * A(0, math.pi / 2, 0)
		couronne(centre * A(math.pi / 2, 0, 0), h * 0.97, 1)
		rayons(centre * CF(0, 0, -1.5), h * 1.9, leve, t * 0.05)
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
			Sons.jouer("eboulis", 0.7, 1.2)
		end },
		{ 0.75, function() Sons.jouer("pas", 0.8) end },
		{ 1.45, function() Sons.jouer("pas", 0.72) end },
		{ 2.15, function() Sons.jouer("pas", 0.65) end },
		{ SORT + 0.1, function()
			Sons.jouer("tremblement", 0.5)
			Effets.secouer(0.35)
			Effets.nuages((lieu * CF(0, 1, 0)).Position, Vector3.yAxis * 6, 14, OMBRE:Lerp(c1, 0.2), 2.2)
		end },
		{ YEUX, function() 
			Sons.jouer("cristal", 0.5, 1.4)
			Sons.jouer("bol", 0.6)
			Sons.jouer("grogne", 0.55, 1.4)
		end },
		{ CRI, function()
			Sons.jouer("souffle", 0.6)
			allumer()
			if s then
				Squelette.rugir(s)
			end
		end },
		{ CRI + 0.62, function()
			Sons.jouer("enorme", 0.8)
			Sons.jouer("foule", 1, 0.9)
			Effets.secouer(0.6)
			Effets.particules("confettis", 40, lieu * CF(0, h * 0.5, 0), c1)
			Effets.particules("etincelles", 40, lieu * CF(0, h * 0.4, 0), c2)
			voile(c1, if divin then 0.4 else 0.28, 0.9)
		end },
	}
	local jouer = minuterie(temps)
	local function couleurs(tout: number, yeux: number)
		ombre.FillTransparency, ombre.OutlineTransparency = tout, 0.35 + 0.65 * tout
		ombre.Enabled = tout < 1
		for _, q in vraies do
			q.o.Color = OMBRE:Lerp(q.c, math.max(tout, yeux))
		end
	end
	local peint = -1
	local function vue(t: number): (CFrame, number)
		jouer(t)
		local sort, cri = Bestiaire.doux((t - SORT) / (YEUX + 0.3 - SORT)), doux((t - CRI - 0.45) / 0.7)
		local yeux = doux((t - YEUX) / 0.7)
		if peint ~= cri + yeux then
			peint = cri + yeux
			couleurs(cri, yeux)
		end
		local reste = 1 - doux((t - REVEILS[rarete] + 1) / 0.9) -- la fiche s'ouvre sur des couleurs normales
		penombre.Brightness = (if divin then -0.04 else -0.2 * doux(t / 0.7)) * (1 - 0.7 * cri) * reste
		penombre.Contrast = 0.14 * doux(t / 0.7) * (1 - 0.5 * cri) * reste
		penombre.TintColor = BLANC:Lerp(c1, 0.22 * doux(t / 0.7) * (1 - cri))
		lueur.Brightness = 2.4 * doux(t / 0.8) + 0.9 * math.sin(t * 4.2) * (1 - cri) * doux(t) + 3 * cri * math.exp(-math.max(0, t - CRI - 0.9))
		if divin then
			poserLune(t)
		end
		-- il monte d'un seul élan, très lourd, en se balançant à peine
		Bestiaire.poser(b, face * CF(0, -h * 1.04 * (1 - sort), 0) * A(0, 0.1 * (1 - sort), 0.025 * math.sin(sort * math.pi)), 1)
		for i, poserCercle in cercles do -- le vrai cercle du monstre prend leur place à la fin
			local u = doux((t - 0.12 * i) / 0.7)
			local reste2 = 1 - doux((t - CRI - 0.3) / 0.4)
			poserCercle(lieu * CF(0, 0.3 + 0.12 * i, 0), rayon * ({ 1, 0.72, 1.18 })[i] * (0.15 + 0.85 * u) * (1 + 0.5 * (1 - reste2)), u * reste2)
		end
		colonne(doux(t / 0.7) * (0.45 + 0.35 * cri) * (1 - doux((t - CRI - 0.9) / 0.8)), rayon * (0.7 + 1.1 * cri))
		for i, o in pierres.pieces do
			local a, d = i * 2.4, rayon * (0.5 + i % 5 * 0.16)
			local leve = doux((t - SORT - i * 0.03) / 2)
			local souffle = math.max(0, t - CRI - 0.55)
			local loin = d + 60 * (1 - math.exp(-souffle * 1.6))
			o.Transparency = if t < SORT or souffle > 1.6 then 1 else math.clamp(souffle - 0.6, 0, 1)
			o.CFrame = lieu * CF(math.cos(a) * loin, leve * (3 + i % 6 * h * 0.11) + 8 * souffle - 14 * souffle ^ 2 * 0.5 - 1, math.sin(a) * loin) * A(t * 0.4 + i, t * 0.5 + i, 0)
		end
		-- la caméra monte de ses pieds à ses yeux, puis recule d'un coup de poumon
		local monte, recule = Bestiaire.doux((t - 0.2) / (CRI - 0.1)), Bestiaire.doux((t - CRI - 0.1) / 2)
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
		for _, o in pierres.pieces do
			o:Destroy()
		end
		for _, poserCercle in cercles do
			poserCercle(CF(0, -400, 0), 1, 0)
		end
		colonne(0, 1)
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
function Revelation.commencer(rarete: number, scene: Instance, sol: CFrame, poser, e: number, onde, teindre): (number) -> (CFrame, number)
	return if rarete == 5 then divino(scene, sol, poser, e, onde, teindre) else legendario(scene, sol, poser, e)
end
function Revelation.finir()
	mot.Visible, penombre.Enabled = false, false
	penombre.Brightness, penombre.Contrast, penombre.TintColor = 0, 0, BLANC
end

return Revelation
