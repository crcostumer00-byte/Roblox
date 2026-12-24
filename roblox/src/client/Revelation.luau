-- Animations des créatures très rares, entre l'œuf et la révélation. Un clic les passe.
-- LEGENDARIO : l'œuf décolle dans une colonne d'or, se fissure et éclate.
-- DIVINO : la nuit tombe, les dix mondes entrent dans l'œuf un par un, puis un poing géant descend du ciel et le brise.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Biomes = require(Partage.Biomes)
local Creatures = require(Partage.Creatures)
local Bestiaire = require(script.Parent.Bestiaire)
local Effets = require(script.Parent.Effets)
local Frise = require(script.Parent.Frise)
local Interface = require(script.Parent.Interface)
local Sons = require(script.Parent.Sons)
local K = Interface.COULEURS
local creer, texte = Interface.creer, Interface.texte
local px, part = UDim2.fromOffset, UDim2.fromScale
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local BLANC, TAU = Color3.new(1, 1, 1), math.pi * 2
local OR, OR2 = Color3.fromRGB(255, 160, 10), Color3.fromRGB(255, 204, 40)

local Revelation = {}
local DUREES = { [4] = 3.8, [5] = 7 }

---------------------------------------------------------------- écran : lettres, éclair blanc, pénombre
local ecran = creer("ScreenGui", { Name = "Rare", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 6, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Players.LocalPlayer:WaitForChild("PlayerGui"))
local eclair = creer("Frame", { Name = "Eclair", BorderSizePixel = 0, Size = part(1, 1), BackgroundColor3 = BLANC, BackgroundTransparency = 1, ZIndex = 5 }, ecran)
local mot = creer("Frame", { Name = "Lettres", AnchorPoint = Vector2.new(0.5, 0.5), Position = part(0.5, 0.2), Size = px(1160, 170), BackgroundTransparency = 1, Visible = false }, ecran)
Interface.redimensionnable(mot)
local tChance = texte({ Name = "Odds", AnchorPoint = Vector2.new(0.5, 0), Position = px(580, 150), Size = px(900, 44), Text = "" }, mot, 4.5)

local penombre = Instance.new("ColorCorrectionEffect")
penombre.Name = "Penombre"
penombre.Enabled = false
penombre.Parent = Lighting

local function flash(couleur: Color3, force: number, duree: number)
	eclair.BackgroundColor3 = couleur
	eclair.BackgroundTransparency = if Effets.calme() then math.max(0.7, 1 - force) else 1 - force
	TweenService:Create(eclair, TweenInfo.new(duree, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
end
Revelation.flash = flash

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
	local e = creer("UIScale", { Scale = grandeur * 2.4 }, l)
	TweenService:Create(e, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = grandeur }):Play()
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
local function lueur(p, taille: Vector3, couleur: Color3, clair: number): BasePart
	local o = Bestiaire.piece(p, taille, CF(0, -300, 0), couleur, "bloc", true)
	o.CastShadow, o.Transparency = false, clair
	return o
end
local function teinte(x: number): Color3
	return Color3.fromHSV(x % 1, 0.86, 1)
end

-- Fentes de lumière sur la coquille, dessinées une fois pour un œuf de taille 1.
local function fentes(scene: Instance, nombre: number, couleur: (number) -> Color3)
	local p, places = atelier(scene), {}
	for i = 1, nombre do
		local a, y = i * 2.4, 0.7 + (i * 0.37 % 1) * 2.9
		local r = 1.62 - math.abs(y - 1.9) * 0.24
		places[i] = { cf = A(0, a, 0) * CF(0, y, r) * A(0, 0, (i % 2 - 0.5) * 1.7), taille = V(0.2, 0.7 + i % 3 * 0.35, 0.34) }
		lueur(p, places[i].taille, couleur(i), 1)
	end
	return function(cf: CFrame, e: number, ouvertes: number, t: number)
		for i, o in p.pieces do
			o.Transparency = if i <= ouvertes then 0 else 1
			o.Color = couleur(i + t * 6)
			o.Size = places[i].taille * e
			o.CFrame = cf * CF(places[i].cf.Position * e) * places[i].cf.Rotation
		end
	end
end

-- Anneaux de blocs qui montent le long d'un axe vertical.
local COTES = 18
local function anneaux(scene: Instance, nombre: number, couleur: (number) -> Color3)
	local liste = {}
	for k = 1, nombre do
		local p = atelier(scene)
		for _ = 1, COTES do
			lueur(p, V(1, 0.4, 0.4), couleur(k), 1)
		end
		liste[k] = p.pieces
	end
	return function(sol: CFrame, t: number, rayon: number, haut: number, force: number)
		for k, l in liste do
			local u = (t * 0.55 + k / nombre) % 1
			local r = rayon * (1.25 - 0.55 * u)
			for i, o in l do
				o.Transparency = 1 - force * 0.85 * math.sin(u * math.pi)
				o.Color = couleur(k + t * 3)
				o.Size = V(TAU * r / COTES * 0.72, 0.34, 0.34)
				o.CFrame = sol * CF(0, u * haut, 0) * A(0, i / COTES * TAU + t * (if k % 2 == 0 then 1.4 else -1.4), 0) * CF(0, 0, r)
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
	local lumiere = atelier(scene)
	local couches = { { 1, 0.15 }, { 1.7, 0.55 }, { 2.6, 0.78 } }
	for i, c in couches do -- la colonne d'or : trois épaisseurs
		lueur(lumiere, V(0.1, 90, 0.1), if i == 1 then OR2 else OR, c[2])
	end
	local cailloux = atelier(scene)
	for i = 1, 16 do
		local t = 0.4 + i % 4 * 0.22
		Bestiaire.piece(cailloux, V(t, t * 0.8, t * 1.1), CF(0, -300, 0), if i % 3 == 0 then OR else K.fond2, "bloc")
	end
	local poserAnneaux, poserFentes = anneaux(scene, 5, function() return OR end), fentes(scene, 14, function() return OR2 end)
	local temps = {
		{ 0, function() Sons.jouer("grave", 0.7) end },
		{ 0.45, function()
			Sons.jouer("supersonique", 0.8)
			Effets.secouer(1.1)
			flash(OR2, 0.55, 0.5)
			Effets.onde(sol * CF(0, 0.6, 0) * A(math.pi / 2, 0, 0), 1, 34, OR2, 0.8)
		end },
	}
	for i = 1, 10 do
		table.insert(temps, { 1 + i * 0.11, function()
			frapperLettre(i)
			Sons.jouer("poing", 0.8 + i * 0.05, 0.5)
			Effets.secouer(0.2)
		end })
	end
	for i, q in { 1.5, 2.2, 2.8 } do
		table.insert(temps, { q, function()
			Sons.jouer("roche", 0.9 + i * 0.15)
			Effets.secouer(0.3 + i * 0.2)
			Effets.particules("etincelles", 16, sol * CF(0, 7, 0), OR2)
		end })
	end
	table.insert(temps, { fin - 0.5, function() Sons.jouer("charge", 1.5) end })
	table.sort(temps, function(a, b) return a[1] < b[1] end)
	local jouer = minuterie(temps)
	return function(t: number): (CFrame, number)
		jouer(t)
		penombre.Brightness, penombre.Contrast = -0.16 * doux(t / 0.4), 0.18 * doux(t / 0.4)
		local ouvre = doux((t - 0.4) / 0.25)
		local serre = doux((t - fin + 0.5) / 0.5) -- la colonne se resserre juste avant l'éclat
		local y = 4.2 * doux((t - 0.5) / 1.1)
		local agite = math.sin(t * 40) * 0.03 * (1 + 5 * serre)
		local pose = sol * CF(0, y + math.sin(t * 3) * 0.25, 0) * A(0, t * t * 1.5, agite)
		poser(pose, e * (1 + 0.18 * serre))
		poserFentes(pose, e * (1 + 0.18 * serre), if t > 2.8 then 14 elseif t > 2.2 then 8 elseif t > 1.5 then 4 else 0, t)
		local tour, r = -0.5 + t * 0.42, 15 + 5 * e - 5 * serre
		-- la colonne reste juste derrière l'œuf, vue de la caméra : elle l'éclaire sans le cacher
		local fond = (sol * CF(-math.sin(tour) * (2 + 2.6 * e), 0, -math.cos(tour) * (2 + 2.6 * e))).Position
		for i, o in lumiere.pieces do
			local l = (couches[i][1] * (1.5 + e) + math.sin(t * 22 + i) * 0.25) * ouvre * (1 - 0.6 * serre) + 0.05
			o.Size = V(l, 90, l)
			o.CFrame = CF(fond) * CF(0, 44, 0) * A(0, t * 0.8 + i, 0)
			o.Transparency = if t < 0.4 then 1 else couches[i][2]
		end
		poserAnneaux(sol, t, 4 + 2.2 * e, 15, ouvre)
		for i, o in cailloux.pieces do
			local a, r = i * 2.4, 5 + i % 5 * 1.7
			o.CFrame = sol * CF(math.cos(a) * r, (doux((t - 0.45 - i * 0.05) / 2.4) * (4 + i % 4 * 2.2)) - 0.6, math.sin(a) * r) * A(t * 0.7 + i, t + i, 0)
		end
		local but = sol * CF(0, y + 2 * e + 0.6, 0)
		return CFrame.lookAt((sol * CF(math.sin(tour) * r, 1.4 + t * 1.1, math.cos(tour) * r)).Position, but.Position) * A(0, 0, 0.05 * math.sin(t)), 62 - 16 * serre
	end
end

---------------------------------------------------------------- DIVINO
local NUIT = Color3.fromRGB(7, 5, 18)
local function divino(scene: Instance, sol: CFrame, poser, e: number, onde)
	local fin = DUREES[5]
	local NOIR, COUP = 1.1, 4.7 -- la nuit est tombée ; le poing touche l'œuf
	preparerMot("DIVINO", BLANC, 150, 1.75)
	penombre.Enabled = true
	local ciel = sol * CF(0, 90, 0) -- tout se passe dans une chambre noire, loin au-dessus du décor
	local boite = atelier(scene)
	for _, q in { { V(150, 2, 150), 0, 62, 0 }, { V(150, 2, 150), 0, -62, 0 }, { V(2, 126, 150), 74, 0, 0 }, { V(2, 126, 150), -74, 0, 0 }, { V(150, 126, 2), 0, 0, 74 }, { V(150, 126, 2), 0, 0, -74 } } do
		Bestiaire.piece(boite, q[1], ciel * CF(q[2], q[3], q[4]), NUIT, "bloc").CastShadow = false
	end
	for i = 1, 110 do -- étoiles
		local h, a = 1 - 2 * (i - 0.5) / 110, i * 2.39996
		local r = math.sqrt(1 - h * h)
		local s = 0.25 + i % 5 * 0.12
		local o = Bestiaire.piece(boite, V(s, s, s), ciel * CF(math.cos(a) * r * 58, h * 50, math.sin(a) * r * 58) * A(i, i, 0), if i % 4 == 0 then teinte(i * 0.13) else BLANC, "bloc", true)
		o.CastShadow = false
	end
	local eclats = atelier(scene) -- un cristal par monde
	for _, b in Biomes.liste do
		lueur(eclats, V(1, 2.1, 1), Frise.vive(b.sol), 0)
	end
	local traits = atelier(scene) -- rayons de l'éclat final
	for i = 1, 20 do
		lueur(traits, V(0.5, 1, 0.5), teinte(i / 20), 1)
	end
	local arc = function(i) return teinte(i * 0.09) end
	local poserAnneaux, poserFentes = anneaux(scene, 6, arc), fentes(scene, 18, arc)
	local poing = nil
	local mange = 0 -- mondes déjà avalés
	local temps = {
		{ 0, function() Sons.jouer("tremblement", 0.7) end },
		{ 0.5, function()
			Sons.jouer("grave", 0.5)
			Effets.secouer(0.8)
		end },
		{ NOIR - 0.12, function() flash(NUIT, 1, 0.7) end },
		{ COUP - 0.95, function()
			Sons.jouer("supersonique", 0.6)
			local m = creer("Model", { Name = "PoingDivin" }, scene)
			poing = onde(m, Color3.fromRGB(255, 190, 40), 1.35)
		end },
		{ COUP, function()
			Sons.jouer("poing", 0.5)
			Sons.jouer("explosion", 0.6)
			Sons.jouer("tremblement", 0.9)
			flash(OR2, 0.7, 0.4)
			Effets.secouer(3)
			Effets.lignes(0.9, 0.5, BLANC)
			for i = 0, 6 do
				task.delay(i * 0.07, function()
					if scene.Parent and mot.Visible then
						Effets.onde(ciel * A(i * 0.5, i * 0.4, 0), 2, 46 - i * 3, teinte(i / 7), 1.1)
						Effets.particules("confettis", 16, ciel * CF(0, 2, 0) * A(0, i, 0), teinte(i / 7))
					end
				end)
			end
		end },
		{ fin - 0.6, function() Sons.jouer("charge", 0.8) end },
		{ fin - 0.1, function() flash(OR2, 0.9, 0.6) end },
	}
	for i = 1, #Biomes.liste do
		table.insert(temps, { NOIR + 0.5 + i * 0.2, function()
			mange = i
			Sons.jouer("de", 0.7 + i * 0.11)
			Sons.jouer("cristal", 0.7 + i * 0.08, 0.5)
			Effets.secouer(0.12 + i * 0.03)
			Effets.onde(ciel * CF(0, 2 * e, 0) * A(i, i * 0.7, 0), 1, 9 + i, Frise.vive(Biomes.liste[i].sol), 0.45)
		end })
	end
	for i = 1, 6 do
		table.insert(temps, { COUP + 0.35 + i * 0.13, function()
			frapperLettre(i)
			Sons.jouer("poing", 0.7, 0.8)
			Sons.jouer("grave", 0.7 + i * 0.09, 0.8)
			Effets.secouer(0.5)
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
		penombre.Brightness = if t < NOIR then -0.45 * soir else 0
		if t < NOIR then -- encore au sol : l'œuf tremble, le jour s'éteint
			local agite = math.sin(t * 46) * 0.12 * soir
			poser(sol * CF(0, math.abs(math.sin(t * 16)) * 0.3, 0) * A(0, 0, agite), e)
			local r = 13 + 5 * e - 6 * soir
			return CFrame.lookAt((sol * CF(-r * 0.3, 3, r)).Position, (sol * CF(0, 2 * e, 0)).Position), 60 - 14 * soir
		end
		local s = t - NOIR
		local choc = t - COUP
		local gros = e * (1 + mange * 0.035)
		local monte = -16 * (1 - doux(s / 0.8))
		local tremble = if choc < 0 and choc > -1 then math.sin(t * 60) * 0.06 else 0
		-- frappé, l'œuf recule d'un coup puis flotte, au ralenti
		local recul = if choc > 0 then 5 * (1 - math.exp(-choc * 7)) else 0
		local pose = ciel * CF(recul, monte + math.sin(s * 2) * 0.4 - 1.5, 0) * A(0, s * 0.9, tremble - recul * 0.05)
		poser(pose, gros)
		poserFentes(pose, gros, if choc > 0 then 18 else math.floor(mange * 0.8), t)
		poserAnneaux(ciel * CF(recul, -9, 0), t, 7 + gros * 2, 22, doux((s - 0.6) / 1) * (if choc > 0 then 1 else 0.55))
		local coeur = (pose * CF(0, 1.9 * gros, 0)).Position
		for i, o in eclats.pieces do
			local arrive = NOIR + 0.5 + i * 0.2
			local u = doux((t - arrive + 0.75) / 0.75)
			local a = i / 10 * TAU + s * 1.3
			local loin = 13 * (1 - u)
			o.CFrame = CF(coeur) * A(0, a, 0) * CF(0, math.sin(i * 1.7) * 4 * (1 - u), loin) * A(s * 2, a, 0.4)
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
			local l = if choc > 0 then 40 * (1 - math.exp(-choc * 3)) else 0
			o.Transparency = if choc > 0 then 0.25 + 0.3 * math.sin(i * 3 + t * 9) else 1
			o.Color = teinte(i / 20 + t * 0.4)
			o.Size = V(0.5, math.max(l, 0.1), 0.5)
			-- en éventail derrière l'œuf, jamais vers la caméra
			o.CFrame = CF(coeur) * ciel.Rotation * A(0, 0, i / 20 * TAU + t * 0.35) * A(-0.3 - i % 3 * 0.25, 0, 0) * CF(0, l / 2 + 2, 0)
		end
		for i, l in lettres do
			l.TextColor3 = teinte(i / 6 + t * 0.5)
		end
		-- caméra : lente orbite pendant l'absorption, de côté pour le coup, puis elle recule
		local but, tour, r, champ = coeur, 0.5 - s * 0.22, 21 - 3 * doux(s / 3), 62
		if choc > -0.95 then
			local v = doux((choc + 0.95) / 0.4)
			tour, r = tour * (1 - v), r + 4 * v
			but = coeur:Lerp(coeur + ciel:VectorToWorldSpace(V(-5, 3.4, 0)), v * (1 - doux(choc / 0.2)))
			champ = 62 + 10 * v
		end
		if choc > 0 then
			r += 2 * doux(choc / 2)
			champ = 72 - 16 * math.exp(-choc * 5)
		end
		-- l'écran est toujours vu de face : la chambre est tournée comme le sol
		local depuis = CF(but) * ciel.Rotation * A(0, tour, 0) * CF(0, 3.5, r)
		return CFrame.lookAt(depuis.Position, but + V(0, if choc > 0 then 2.5 * doux(choc / 0.6) else 0, 0)), champ
	end
end

---------------------------------------------------------------- appels
function Revelation.duree(rarete: number): number
	return if Effets.calme() then 0 else DUREES[rarete] or 0
end
-- poser(cadre, échelle) place l'œuf ; onde : Voyage.onde. Renvoie la caméra pour l'instant t.
function Revelation.commencer(rarete: number, scene: Instance, sol: CFrame, poser: (CFrame, number) -> (), e: number, onde): (number) -> (CFrame, number)
	return if rarete == 5 then divino(scene, sol, poser, e, onde) else legendario(scene, sol, poser, e)
end
function Revelation.finir()
	mot.Visible, penombre.Enabled = false, false
end

return Revelation
