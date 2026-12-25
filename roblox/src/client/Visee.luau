-- La lunette de sniper : corps en métal, réticule gradué qui suit le curseur, cible holographique qui se déplace.
-- Le tube de gauche montre en direct jusqu'où l'onde irait, avec la couleur du monde atteint. Celui de droite montre la
-- précision : tout en haut, le bout arc-en-ciel est le coup parfait.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Biomes = require(Partage.Biomes)
local Config = require(Partage.Config)
local Economie = require(Partage.Economie)
local Appareil = require(script.Parent.Appareil)
local Interface = require(script.Parent.Interface)
local K = Interface.COULEURS
local creer, cadre, texte = Interface.creer, Interface.cadre, Interface.texte
local px, part = UDim2.fromOffset, UDim2.fromScale

local RAYON = 0.42 -- rayon de la lentille, en part de la hauteur d'écran
local RANGEES = 72
local TAU = 2 * math.pi
local V2, rgb = Vector2.new, Color3.fromRGB
local CENTRE = V2(0.5, 0.5)
local BLANC, VERRE = K.blanc, rgb(150, 236, 255)

local Visee = { surAnnuler = nil }

local ecran = creer("ScreenGui", { Name = "Lunette", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 4, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Players.LocalPlayer:WaitForChild("PlayerGui"))

---------------------------------------------------------------- le noir autour du cercle : deux bandes par rangée
local NUIT = rgb(7, 7, 11)
local bandes = {}
for i = 1, RANGEES do
	bandes[i] = {
		creer("Frame", { BorderSizePixel = 0, BackgroundColor3 = NUIT }, ecran),
		creer("Frame", { BorderSizePixel = 0, BackgroundColor3 = NUIT }, ecran),
	}
end
local zone = creer("Frame", { Name = "Zone", BackgroundTransparency = 1, AnchorPoint = CENTRE, Position = part(0.5, 0.5) }, ecran)

---------------------------------------------------------------- outils : les tailles sont en part du diamètre, les épaisseurs en part du rayon
local traits: { { t: UIStroke, e: number } } = {}
local function rond(parent: Instance, d: number, e: number, couleur: Color3, clair: number, z: number, degrade): Frame
	local f = cadre({ AnchorPoint = CENTRE, Position = part(0.5, 0.5), Size = part(d, d), BackgroundTransparency = 1, ZIndex = z }, parent, 0.5, 1)
	local t = f:FindFirstChildOfClass("UIStroke") :: UIStroke
	t.Color, t.Transparency = couleur, clair
	table.insert(traits, { t = t, e = e })
	if degrade then
		creer("UIGradient", degrade, t)
	end
	return f
end
local function fondu(...: number): NumberSequence
	local l, r = { ... }, {}
	for i = 1, #l, 2 do
		table.insert(r, NumberSequenceKeypoint.new(l[i], l[i + 1]))
	end
	return NumberSequence.new(r)
end
local function metal(a: Color3, b: Color3, c: Color3)
	return { Rotation = 62, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(0.42, b), ColorSequenceKeypoint.new(0.6, c), ColorSequenceKeypoint.new(1, b) }) }
end

---------------------------------------------------------------- le corps de la lunette
-- molettes de réglage, à moitié cachées derrière le tube
for _, m in { { 1.075, 0.5, 0 }, { 0.5, -0.075, 90 } } do
	local f = cadre({ AnchorPoint = CENTRE, Position = part(m[1], m[2]), Size = if m[3] == 0 then part(0.1, 0.17) else part(0.17, 0.1), BackgroundColor3 = rgb(46, 48, 58), ZIndex = 4 }, zone, 0.12, 2)
	creer("UIGradient", { Rotation = if m[3] == 0 then 90 else 0, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(90, 90, 100)), ColorSequenceKeypoint.new(0.35, rgb(255, 255, 255)), ColorSequenceKeypoint.new(1, rgb(70, 70, 80)) }) }, f)
	for i = 1, 7 do
		local p = i / 8
		creer("Frame", { BorderSizePixel = 0, BackgroundColor3 = rgb(16, 16, 22), AnchorPoint = CENTRE, Position = if m[3] == 0 then part(0.62, p) else part(p, 0.38), Size = if m[3] == 0 then part(0.7, 0.035) else part(0.035, 0.7) }, f)
	end
end
rond(zone, 1.0, 0.150, rgb(255, 255, 255), 0, 5, metal(rgb(92, 96, 112), rgb(26, 27, 34), rgb(54, 57, 68))) -- tube
rond(zone, 1.098, 0.012, rgb(255, 255, 255), 0, 6, metal(rgb(196, 204, 222), rgb(48, 50, 60), rgb(120, 126, 142))) -- arête extérieure
rond(zone, 1.052, 0.006, rgb(10, 10, 14), 0, 6)
rond(zone, 0.996, 0.052, rgb(9, 9, 13), 0, 6) -- bague intérieure
rond(zone, 1.046, 0.010, K.rouge, 0, 7, { Rotation = 90, Transparency = fondu(0, 1, 0.86, 1, 0.9, 0, 1, 0) }) -- liseré rouge du bas
for i = 1, 12 do -- crans gravés sur la bague
	local a = i / 12 * TAU
	creer("Frame", { BorderSizePixel = 0, BackgroundColor3 = if i % 3 == 0 then BLANC else rgb(120, 124, 140), AnchorPoint = CENTRE, Position = part(0.5 + 0.537 * math.cos(a), 0.5 + 0.537 * math.sin(a)), Size = part(0.014, 0.004), Rotation = math.deg(a), ZIndex = 7 }, zone)
end
-- la lentille : bord assombri, reflet coloré du traitement, deux éclats de verre
for i, clair in { 0.12, 0.34, 0.52, 0.68, 0.8, 0.9 } do
	rond(zone, 1.0 - i * 0.026, 0.027, Color3.new(0, 0, 0), clair, 4)
end
rond(zone, 0.978, 0.016, rgb(255, 255, 255), 0.25, 5, { Rotation = 130, Color = ColorSequence.new(rgb(90, 220, 255), rgb(196, 92, 255)), Transparency = fondu(0, 0.1, 0.3, 0.75, 0.5, 1, 0.72, 0.75, 1, 0.2) })
rond(zone, 0.90, 0.030, BLANC, 0.35, 5, { Rotation = 48, Transparency = fondu(0, 0.35, 0.09, 0.55, 0.13, 1, 1, 1) })
rond(zone, 0.84, 0.008, BLANC, 0.45, 5, { Rotation = 40, Transparency = fondu(0, 0.3, 0.05, 0.6, 0.08, 1, 1, 1) })

---------------------------------------------------------------- la cible holographique. Tailles en part du diamètre de la lentille
local D = Config.RAYON_CIBLE / RAYON -- diamètre de la zone utile
local cible = creer("Frame", { Name = "Cible", BackgroundTransparency = 1, AnchorPoint = CENTRE, Size = part(D, D), ZIndex = 2 }, zone)
local function disque(d: number, couleur: Color3, clair: number, z: number): Frame
	return cadre({ AnchorPoint = CENTRE, Position = part(0.5, 0.5), Size = part(d, d), BackgroundColor3 = couleur, BackgroundTransparency = clair, ZIndex = z }, cible, 0.5)
end
local voile = disque(1, K.rouge, 0.84, 1)
disque(1 - Config.BIEN, K.rouge, 0.78, 1)
disque(1 - Config.SUPER, K.rouge, 0.5, 1)
rond(cible, 1, 0.022, Color3.new(0, 0, 0), 0.35, 2)
rond(cible, 1, 0.009, BLANC, 0.1, 3)
rond(cible, 1 - Config.BIEN, 0.018, Color3.new(0, 0, 0), 0.45, 2)
rond(cible, 1 - Config.BIEN, 0.007, BLANC, 0.15, 3)
rond(cible, 1 - Config.SUPER, 0.018, Color3.new(0, 0, 0), 0.35, 2)
rond(cible, 1 - Config.SUPER, 0.008, BLANC, 0, 3)
local coeur = cadre({ AnchorPoint = CENTRE, Position = part(0.5, 0.5), Size = part((1 - Config.PARFAIT) * 1.35, (1 - Config.PARFAIT) * 1.35), BackgroundColor3 = K.jaune, ZIndex = 4 }, cible, 0.5, 2)
-- deux paires d'arcs qui tournent en sens contraire
local ARCS = fondu(0, 0, 0.13, 0, 0.14, 1, 0.86, 1, 0.87, 0, 1, 0)
local arcs = {}
for i, r in { { 1.12, 0.034, 0 }, { 1.12, 0.034, 90 }, { 0.8, 0.014, 45 } } do
	local f = rond(cible, r[1], r[2], BLANC, 0, 3, { Rotation = r[3], Transparency = ARCS })
	arcs[i] = { t = f:FindFirstChildOfClass("UIStroke") :: UIStroke, a = r[3], sens = if i < 3 then 1 else -1.6 }
	arcs[i].g = (arcs[i].t :: Instance):FindFirstChildOfClass("UIGradient")
end
local reperes = {} -- quatre pointes qui se referment sur le centre quand on vise juste
for i = 0, 3 do
	reperes[i + 1] = { a = i * TAU / 4, f = cadre({ AnchorPoint = CENTRE, Size = part(0.085, 0.022), Rotation = i * 90, BackgroundColor3 = BLANC, ZIndex = 4 }, cible, 0.3, 1.5) }
end
local verdict = texte({ Name = "Verdict", AnchorPoint = V2(0.5, 0), Position = part(0.5, 0.13), Size = part(0.4, 0.075), Text = "", ZIndex = 5 }, zone, 2.5)

---------------------------------------------------------------- le réticule : traits fins d'un bord à l'autre, épais près du bord, graduations
local croix = creer("Frame", { Name = "Croix", BackgroundTransparency = 1, Size = part(1, 1), ZIndex = 3 }, zone)
local ENCRE = rgb(10, 10, 14)
local function trait(props)
	props.BorderSizePixel = 0
	props.BackgroundColor3 = props.BackgroundColor3 or ENCRE
	return creer("Frame", props, croix)
end
local vertical, horizontal = {}, {}
for _, epais in { 2, 8 } do
	for cote = -1, 1, 2 do
		table.insert(vertical, { f = trait({ AnchorPoint = V2(0.5, if cote < 0 then 0 else 1) }), cote = cote, epais = epais })
		table.insert(horizontal, { f = trait({ AnchorPoint = V2(if cote < 0 then 0 else 1, 0.5) }), cote = cote, epais = epais })
	end
end
local graduations = {} -- décalage par rapport à la croix, en part du diamètre
for i = 1, 6 do
	for _, s in { -1, 1 } do
		local long = if i % 2 == 0 then 0.03 else 0.016
		table.insert(graduations, { x = s * i * 0.042, y = 0, f = trait({ AnchorPoint = CENTRE, Size = UDim2.new(0, 2, long, 0) }) })
		table.insert(graduations, { x = 0, y = s * i * 0.042, f = trait({ AnchorPoint = CENTRE, Size = UDim2.new(if s > 0 then long * (1 + i * 0.25) else long, 0, 0, 2) }) })
		if i % 2 == 0 and s > 0 then -- chiffres sous la croix, comme un vrai réticule balistique
			table.insert(graduations, { x = 0.045, y = i * 0.042, f = texte({ AnchorPoint = CENTRE, Size = part(0.05, 0.026), Text = tostring(i), TextColor3 = ENCRE }, croix, 0) })
		end
	end
end
-- point lumineux et quatre traits rouges qui s'écartent quand on vise mal
local halo = cadre({ AnchorPoint = CENTRE, Size = part(0.034, 0.034), BackgroundColor3 = K.rouge, BackgroundTransparency = 0.65, ZIndex = 4 }, zone, 0.5)
local pointCroix = cadre({ AnchorPoint = CENTRE, Size = part(0.013, 0.013), BackgroundColor3 = K.rouge, ZIndex = 5 }, zone, 0.5, 1)
local branches = {}
for i = 0, 3 do
	branches[i + 1] = { a = i * TAU / 4, f = creer("Frame", { BorderSizePixel = 0, AnchorPoint = CENTRE, Size = UDim2.new(0.026, 0, 0, 3), Rotation = i * 90, BackgroundColor3 = K.rouge, ZIndex = 4 }, zone) }
end

---------------------------------------------------------------- les tubes : portée à gauche (une couleur par monde), précision à droite
-- Hauts tubes noirs avec un curseur blanc qui monte. Tout en haut du tube de droite, le bout arc-en-ciel : le coup parfait.
local PORTEES = 32
local TX, TL, TH, TY = 0.7, 0.082, 0.8, 0.46 -- distance au centre, largeur, hauteur et milieu, en part du diamètre
local jauges = creer("Frame", { Name = "Jauges", BackgroundTransparency = 1, Size = part(1, 1), ZIndex = 6 }, zone)
local ETEINT = K.fond
local ARC = {}
for i, c in Interface.ARC do
	ARC[i] = ColorSequenceKeypoint.new((i - 1) / 6, c)
end
local function tube(nom: string, cote: number): (Frame, Frame, Frame)
	local f = cadre({ Name = nom, AnchorPoint = CENTRE, Position = part(0.5 + cote * TX, TY), Size = part(TL, TH), BackgroundColor3 = K.noir }, jauges, 9, 5)
	local dedans = creer("Frame", { Name = "Dedans", BackgroundTransparency = 1, Size = part(1, 1) }, f)
	-- reflet de verre et bouchon du haut
	cadre({ Position = part(0.14, 0.02), Size = part(0.14, 0.96), BackgroundColor3 = BLANC, BackgroundTransparency = 0.62, ZIndex = 3 }, f, 0.5)
	cadre({ AnchorPoint = CENTRE, Position = part(0.5, 0), Size = part(1.26, 0.032), BackgroundColor3 = if cote > 0 then BLANC else rgb(210, 216, 232), ZIndex = 4 }, f, 5, 4)
	local curseur = cadre({ Name = "Curseur", AnchorPoint = CENTRE, Position = part(0.5, 1), Size = part(1.42, 0.03), BackgroundColor3 = BLANC, ZIndex = 5 }, f, 5, 4)
	return f, dedans, curseur
end
local function vive(c: Color3): Color3
	local t, s, v = c:ToHSV()
	return Color3.fromHSV(t, math.min(1, s * 1.2), math.max(v, 0.88))
end

local _, dansPortee, curseurPortee = tube("TubePortee", -1)
local portees = {}
for i = 1, PORTEES do -- les couleurs dépendent du joueur : voir Visee.ouvrir
	local f = cadre({ AnchorPoint = V2(0, 1), Position = part(0, 1 - (i - 1) / PORTEES), Size = part(1, 1 / PORTEES + 0.002), BackgroundColor3 = ETEINT }, dansPortee, if i == 1 or i == PORTEES then 7 else nil)
	portees[i] = { f = f, c = K.vert, allume = false }
end

local tubePrecision, dansPrecision, curseurPrecision = tube("TubePrecision", 1)
local fondPrecision = cadre({ Size = part(1, 1), BackgroundColor3 = BLANC }, dansPrecision, 8)
local COULEURS_PRECISION = ColorSequence.new({
	ColorSequenceKeypoint.new(0, K.vert), ColorSequenceKeypoint.new(1 - Config.SUPER, rgb(190, 232, 70)), ColorSequenceKeypoint.new(1 - Config.BIEN, K.jaune),
	ColorSequenceKeypoint.new(1, K.rouge),
})
local degradePrecision = creer("UIGradient", { Rotation = 90, Color = COULEURS_PRECISION }, fondPrecision)
for _, v in { Config.BIEN, Config.SUPER } do
	creer("Frame", { BorderSizePixel = 0, BackgroundColor3 = K.noir, BackgroundTransparency = 0.35, AnchorPoint = CENTRE, Position = part(0.5, 1 - v), Size = UDim2.new(1, 0, 0, 3), ZIndex = 2 }, dansPrecision)
end
local bout = cadre({ Name = "Bout", Size = part(1, math.max(0.1, 1 - Config.PARFAIT)), BackgroundColor3 = BLANC, ZIndex = 2 }, dansPrecision, 8, 3)
local arcBout = creer("UIGradient", { Color = ColorSequence.new(ARC) }, bout)

local function niveauDe(p: number): (string, Color3)
	if p >= Config.PARFAIT then
		return "PARFAIT", K.jaune
	elseif p >= Config.SUPER then
		return "SUPER", K.vert
	elseif p >= Config.BIEN then
		return "BIEN", K.orange
	end
	return "", K.rouge
end
local function allumer(l, niveau: number)
	for i, x in l do
		local plein = i - 0.5 <= niveau * #l
		if plein ~= x.allume then
			x.allume = plein
			x.f.BackgroundColor3 = if plein then x.c else x.c:Lerp(ETEINT, 0.82)
		end
	end
end
-- mots sous les tubes
texte({ AnchorPoint = V2(0.5, 0), Position = part(0.5 - TX, TY + TH / 2 + 0.02), Size = part(0.3, 0.062), Text = "PORTÉE" }, jauges, 4)
local tMot = texte({ Name = "Mot", AnchorPoint = V2(0.5, 0), Position = part(0.5 + TX, TY + TH / 2 + 0.02), Size = part(0.36, 0.07), Text = "VISE !" }, jauges, 4.5)
local arcMot = creer("UIGradient", { Color = ColorSequence.new(ARC), Enabled = false }, tMot)
local tPrecision = texte({ Name = "Precision", AnchorPoint = V2(0.5, 1), Position = part(0.5 + TX, TY - TH / 2 - 0.035), Size = part(0.3, 0.05), Text = "" }, jauges, 3.5)

-- étiquette de portée : suit le curseur du tube de gauche
local repere = creer("Frame", { Name = "Portee", BackgroundTransparency = 1, AnchorPoint = V2(1, 0.5), Size = px(172, 88), ZIndex = 8 }, ecran)
Interface.redimensionnable(repere)
local plaque = cadre({ Size = part(1, 1), BackgroundColor3 = K.rouge }, repere, 9, 4)
Interface.degrade(plaque, 220)
Interface.lisere(plaque, 172, 88, 13, 2.5)
Interface.pois(plaque, 172, 88, 34, 0.7)
local fleche = cadre({ AnchorPoint = CENTRE, Position = UDim2.new(1, 3, 0.5, 0), Size = px(18, 18), Rotation = 45, BackgroundColor3 = BLANC, ZIndex = 0 }, repere, 3, 4)
local tPortee = texte({ Position = px(8, 7), Size = px(156, 32), Text = "", ZIndex = 3 }, plaque, 3.4)
local tBiome = texte({ Position = px(8, 44), Size = px(156, 36), Text = "", TextWrapped = true, ZIndex = 3 }, plaque, 2)

local consigne = texte({ Name = "Consigne", AnchorPoint = CENTRE, Position = part(0.5, 0.9), Size = part(0.46, 0.036), Text = "", ZIndex = 5 }, zone, 2)
local fZoom = cadre({ Name = "Zoom", AnchorPoint = CENTRE, Position = part(0.5, 0.075), Size = part(0.11, 0.042), BackgroundColor3 = rgb(16, 16, 22), BackgroundTransparency = 0.25, ZIndex = 5 }, zone, 0.3, 1)
texte({ AnchorPoint = CENTRE, Position = part(0.5, 0.5), Size = part(0.8, 0.74), Text = "x 12", TextColor3 = VERRE, ZIndex = 5 }, fZoom, 0)

local annuler = creer("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -22, 1, -20), Size = px(180, 44), ZIndex = 8 }, ecran)
Interface.redimensionnable(annuler)
local bAnnuler = Interface.bouton({ Name = "Annuler", Size = px(44, 44) }, annuler, K.fond2, if Appareil.tactile then "X" else "S")
texte({ Position = px(56, 8), Size = px(124, 28), Text = "ANNULER", TextXAlignment = Enum.TextXAlignment.Left }, annuler, 3)
bAnnuler.Activated:Connect(function()
	if Visee.surAnnuler then
		Visee.surAnnuler()
	end
end)

---------------------------------------------------------------- mouvement
local t, h = 0, 720
local curseur, but = Vector2.zero, Vector2.zero -- par rapport au centre de l'écran, en part de sa hauteur
local doigt: InputObject? = nil
local dernierDoigt = Vector2.zero
local baton = Vector2.zero
local graine = 0
local base = CFrame.identity
local calculer: ((number, number?) -> number)? = nil
local mini, maxi = 1, 2 -- portée d'un coup raté et d'un coup parfait, bras armé

local function dessiner()
	local taille = ecran.AbsoluteSize
	-- sur un écran étroit, tout rapetisse pour garder les deux tubes visibles
	local place = (taille.X / 2 - 130 * Interface.echelle()) / (1.42 * RAYON)
	h = math.min(taille.Y, math.max(place, taille.X * 0.95))
	local r = RAYON * h
	local bord = r * 1.05 -- le noir commence sous le tube : ses marches ne se voient pas
	zone.Size = px(2 * r, 2 * r)
	for _, x in traits do
		x.t.Thickness = math.max(1, x.e * r)
	end
	for i, b in bandes do
		local y0, y1 = math.floor((i - 1) * taille.Y / RANGEES), math.floor(i * taille.Y / RANGEES)
		local y = (y0 + y1) / 2 - taille.Y / 2
		local demi = if math.abs(y) < bord then math.sqrt(bord * bord - y * y) else 0
		local cote = math.ceil(taille.X / 2 - demi) + 1
		b[1].Position, b[1].Size = px(0, y0), px(cote, y1 - y0)
		b[2].Position, b[2].Size = px(taille.X - cote, y0), px(cote, y1 - y0)
	end
end

-- Chemin de la cible : une boucle qui ne se répète jamais tout à fait.
local function chemin(s: number): Vector2
	return Vector2.new(0.15 * math.sin(s * 1.15 + graine) + 0.045 * math.sin(s * 2.9 + graine * 2), 0.12 * math.sin(s * 1.6 + graine * 3) + 0.035 * math.sin(s * 3.3))
end

local function placerCroix()
	local x, y = 0.5 + curseur.X / (2 * RAYON), 0.5 + curseur.Y / (2 * RAYON)
	pointCroix.Position, halo.Position = part(x, y), part(x, y)
	for _, g in graduations do
		local gx, gy = x + g.x, y + g.y
		g.f.Position = part(gx, gy)
		g.f.Visible = (gx - 0.5) ^ 2 + (gy - 0.5) ^ 2 < 0.22
	end
	-- les traits s'arrêtent au bord du cercle
	local dy = math.sqrt(math.max(0, 0.25 - (x - 0.5) ^ 2))
	local dx = math.sqrt(math.max(0, 0.25 - (y - 0.5) ^ 2))
	for _, v in vertical do
		local bord = 0.5 + v.cote * dy
		local long = math.max(0, v.cote * (bord - y)) * (if v.epais > 2 then 0.36 else 1)
		v.f.Position, v.f.Size = part(x, bord), UDim2.new(0, v.epais, long, 0)
	end
	for _, v in horizontal do
		local bord = 0.5 + v.cote * dx
		local long = math.max(0, v.cote * (bord - x)) * (if v.epais > 2 then 0.36 else 1)
		v.f.Position, v.f.Size = part(bord, y), UDim2.new(long, 0, 0, v.epais)
	end
end

function Visee.precision(): number
	return Economie.precision((curseur - but).Magnitude)
end

-- Premier coup : des points filent de la croix vers la cible, pour montrer le geste sans l'écrire.
local apprend = false
local pas = {}
for i = 1, 5 do
	pas[i] = cadre({ Name = "Pas", AnchorPoint = CENTRE, Size = px(12, 12), BackgroundColor3 = BLANC, Visible = false, ZIndex = 6 }, zone, 0.5, 3)
end
local tour = 0 -- rotation des arcs de la cible
local tempsCible, figee = 0, false -- pouvoir Temps figé : la cible ne bouge plus
local vise = Vector2.zero -- où le joueur pointe, avant le tremblement
local function avancer(dt: number)
	t += dt
	if doigt then
		local p = Vector2.new(doigt.Position.X, doigt.Position.Y)
		vise += (p - dernierDoigt) / h * 1.3
		dernierDoigt = p
	elseif baton.Magnitude > 0.12 then
		vise += Vector2.new(baton.X, -baton.Y) * dt * 0.55
	elseif UserInputService.MouseEnabled then
		vise = (UserInputService:GetMouseLocation() - ecran.AbsoluteSize / 2) / h
	end
	local limite = RAYON * 0.96
	vise = if vise.Magnitude > limite then vise.Unit * limite else vise
	-- le bras fatigue si on attend trop : la croix se met à trembler
	curseur = vise + Vector2.new(math.sin(t * 7), math.sin(t * 9)) * math.clamp((t - 4) * 0.006, 0, 0.025)
	tempsCible += if figee then 0 else dt
	but = chemin(tempsCible)
	cible.Position = part(0.5 + but.X / (2 * RAYON), 0.5 + but.Y / (2 * RAYON))
	placerCroix()
	local p = Visee.precision()
	for i, f in pas do
		local u = (t * 0.7 + i / #pas) % 1
		f.Visible = apprend and p < Config.SUPER
		f.Position = part(0.5 + (curseur.X + (but.X - curseur.X) * u) / (2 * RAYON), 0.5 + (curseur.Y + (but.Y - curseur.Y) * u) / (2 * RAYON))
		f.BackgroundTransparency = 1 - math.sin(u * math.pi)
	end
	local mot, couleur = niveauDe(p)
	-- cible : arcs qui tournent plus vite et pointes qui se resserrent quand on vise juste
	tour += dt * (10 + 26 * p * p)
	for _, a in arcs do
		a.g.Rotation = a.a + tour * a.sens
		a.t.Color = couleur
	end
	for _, r in reperes do
		local d = 0.47 - 0.3 * p
		r.f.Position = part(0.5 + d * math.cos(r.a), 0.5 + d * math.sin(r.a))
		r.f.BackgroundColor3 = couleur
	end
	voile.BackgroundColor3 = couleur
	local pouls = 1 + 0.05 * math.sin(t * 3)
	coeur.Size = part((1 - Config.PARFAIT) * 1.35 * pouls, (1 - Config.PARFAIT) * 1.35 * pouls)
	if verdict.Text ~= mot then
		verdict.Text, verdict.TextColor3 = mot, couleur
	end
	-- réticule
	local x, y, ecart = 0.5 + curseur.X / (2 * RAYON), 0.5 + curseur.Y / (2 * RAYON), 0.024 + 0.03 * (1 - p)
	local lumiere = if p >= Config.PARFAIT then K.jaune else K.rouge
	for _, b in branches do
		b.f.Position = part(x + ecart * math.cos(b.a), y + ecart * math.sin(b.a))
		b.f.BackgroundColor3 = lumiere
	end
	pointCroix.BackgroundColor3, halo.BackgroundColor3 = lumiere, lumiere
	consigne.TextTransparency = math.clamp((t - 3) / 0.6, 0, 1)
	local bord = consigne:FindFirstChildOfClass("UIStroke")
	if bord then
		bord.Transparency = consigne.TextTransparency
	end
	-- tubes
	local parfait = p >= Config.PARFAIT
	curseurPrecision.Position = part(0.5, 1 - p)
	arcBout.Offset = V2((t * 0.15) % 1 * 0.4 - 0.2, 0)
	degradePrecision.Color = if parfait then ColorSequence.new(ARC) else COULEURS_PRECISION
	tMot.Text, tMot.TextColor3 = if mot == "" then "VISE !" else mot .. " !", if parfait then BLANC else couleur:Lerp(BLANC, if mot == "" then 1 else 0.2)
	arcMot.Enabled = parfait
	tPrecision.Text = `{math.round(p * 100)} %`
	if calculer then
		local portee = calculer(p)
		local biome = Biomes.position(portee)
		local niveau = math.clamp(math.log(portee / mini) / math.log(maxi / mini), 0.02, 1)
		allumer(portees, niveau)
		local c = vive(Biomes.liste[biome].sol)
		tBiome.Text = `{biome}. {Economie.majuscules(Biomes.liste[biome].nom)}`
		tPortee.Text = Economie.format(portee)
		plaque.BackgroundColor3 = c
		curseurPortee.Position = part(0.5, 1 - niveau)
		-- l'étiquette glisse le long du tube ; sur un écran étroit, elle reste dans le coin
		local d = 2 * RAYON * h
		local gx, large = ecran.AbsoluteSize.X / 2 - d * (TX + TL * 0.71) - 14, 172 * Interface.echelle()
		fleche.Visible = gx > large + 6
		repere.Position = if fleche.Visible then px(gx, ecran.AbsoluteSize.Y / 2 + d * (TY - 0.5 + TH * (0.5 - niveau))) else px(large + 12, ecran.AbsoluteSize.Y * 0.08 + 20)
	end
end
Visee.avancer = avancer

-- Caméra dans la lunette : dans l'axe du couloir, elle penche un peu vers le curseur.
function Visee.camera(): (CFrame, number)
	return base * CFrame.new(0, 7, -4) * CFrame.Angles(math.rad(-3.5) - curseur.Y * 0.12, -curseur.X * 0.16, 0), 34 + 26 * (1 - math.min(t / 0.28, 1)) ^ 3 -- zoom rapide à l'ouverture
end

local suivi: RBXScriptConnection? = nil
-- calcul : (précision, élan) -> portée du coup, pour le tube de gauche. Sans élan : celui du moment.
function Visee.ouvrir(repereTorii: CFrame, touche: InputObject?, calcul: (number, number?) -> number, tempsFige: boolean?, novice: boolean?)
	tempsCible, figee = 0, tempsFige == true or novice == true -- premier coup de la vie du joueur : la cible l'attend
	apprend = novice == true
	base, calculer = repereTorii, calcul
	mini, maxi = calcul(0, 0.5), calcul(1, 1)
	for i, x in portees do
		x.c = vive(Biomes.liste[(Biomes.position(mini * (maxi / mini) ^ ((i - 0.5) / PORTEES)))].sol)
		x.allume = false
		x.f.BackgroundColor3 = x.c:Lerp(ETEINT, 0.82)
	end
	t, graine = 0, math.random() * 6
	baton = Vector2.zero
	vise = Vector2.zero
	doigt = touche
	if touche then
		dernierDoigt = Vector2.new(touche.Position.X, touche.Position.Y)
	end
	consigne.Text = if novice then "" elseif figee then "TEMPS FIGÉ : LA CIBLE NE BOUGE PLUS" elseif touche then "GLISSE LE DOIGT, RELÂCHE AU CENTRE" else "RELÂCHE QUAND LA CROIX EST AU CENTRE"
	dessiner()
	avancer(0)
	ecran.Enabled = true
	UserInputService.MouseIconEnabled = false
	suivi = RunService.RenderStepped:Connect(avancer)
end

function Visee.consigner(t: string)
	consigne.Text = if apprend then "" else t
end
-- Un nouveau doigt prend la main (la lunette était ouverte sans lui).
function Visee.suivre(touche: InputObject)
	doigt = touche
	dernierDoigt = Vector2.new(touche.Position.X, touche.Position.Y)
end

function Visee.fermer(): number
	local p = Visee.precision()
	if suivi then
		suivi:Disconnect()
		suivi = nil
	end
	ecran.Enabled = false
	UserInputService.MouseIconEnabled = true
	return p
end

ecran:GetPropertyChangedSignal("AbsoluteSize"):Connect(dessiner)
UserInputService.InputChanged:Connect(function(i)
	if i.KeyCode == Enum.KeyCode.Thumbstick2 or i.KeyCode == Enum.KeyCode.Thumbstick1 then
		baton = Vector2.new(i.Position.X, i.Position.Y)
	end
end)

return Visee
