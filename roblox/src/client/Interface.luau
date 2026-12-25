-- Interface « bonbon arc-en-ciel » : lettres toutes rondes, boutons brillants aux couleurs vives, liserés blancs, pois,
-- fenêtres cerclées d'un arc-en-ciel, icônes qui débordent. Tout est dessiné par le code, sans image.
-- Ce fichier contient la boîte à outils (textes, boutons, icônes, fenêtres) et l'affichage permanent.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local GuiService = game:GetService("GuiService")
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Config = require(Partage.Config)
local Economie = require(Partage.Economie)
local Objets = require(Partage.Objets)
local Appareil = require(script.Parent.Appareil)
local Sons = require(script.Parent.Sons)

local rgb = Color3.fromRGB
local NOIR, BLANC = rgb(44, 18, 88), Color3.new(1, 1, 1) -- « noir » : le violet très foncé des contours
local V2 = Vector2.new
local px, part = UDim2.fromOffset, UDim2.fromScale
local CENTRE = V2(0.5, 0.5)

local Interface = {
	surAppui = nil, surRelache = nil, surQuitter = nil, surRetour = nil, surAttaque = nil, surEntrainer = nil, surPouvoir = nil,
	POLICE = Enum.Font.FredokaOne,
	COULEURS = {
		noir = NOIR, blanc = BLANC, fond = rgb(84, 52, 176), fond2 = rgb(122, 84, 226),
		vert = rgb(72, 214, 82), rouge = rgb(255, 78, 98), bleu = rgb(48, 164, 255), violet = rgb(172, 94, 255),
		orange = rgb(255, 150, 40), jaune = rgb(255, 218, 58), gris = rgb(158, 152, 204), argent = rgb(134, 244, 100), portee = rgb(255, 156, 74), cristal = rgb(112, 224, 255),
		turquoise = rgb(28, 208, 196), rose = rgb(255, 96, 184), corps = rgb(142, 96, 246), corps2 = rgb(64, 150, 255),
	},
	-- rouge, orange, jaune, vert, bleu, violet, rose
	ARC = { rgb(255, 84, 104), rgb(255, 156, 46), rgb(255, 218, 58), rgb(84, 218, 92), rgb(54, 172, 255), rgb(162, 104, 255), rgb(255, 104, 192) },
}
local K, ARC = Interface.COULEURS, Interface.ARC
do
	local t = {}
	for i, c in ARC do
		t[i] = ColorSequenceKeypoint.new((i - 1) / (#ARC - 1), c)
	end
	Interface.DEGRADE_ARC = ColorSequence.new(t)
end

local ecran = Instance.new("ScreenGui")
ecran.Name = "Interface"
ecran.ResetOnSpawn = false
ecran.IgnoreGuiInset = false
ecran.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ecran.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

---------------------------------------------------------------- outils
local function creer(classe: string, props, parent: Instance)
	local o = Instance.new(classe)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end
Interface.creer = creer

local function trait(o: Instance, epaisseur: number, couleur: Color3?)
	return creer("UIStroke", { Thickness = epaisseur, Color = couleur or NOIR, LineJoinMode = Enum.LineJoinMode.Round, ApplyStrokeMode = if o:IsA("TextLabel") then Enum.ApplyStrokeMode.Contextual else Enum.ApplyStrokeMode.Border }, o)
end
Interface.trait = trait

-- Cadre arrondi, avec contour noir si trait > 0.
local function cadre(props, parent, rayon: number?, epaisseur: number?)
	local classe = props.Classe or "Frame"
	props.Classe = nil
	props.BorderSizePixel = 0
	local f = creer(classe, props, parent)
	if rayon then
		creer("UICorner", { CornerRadius = if rayon < 1 then UDim.new(rayon, 0) else UDim.new(0, rayon * 1.5) }, f) -- tout est bien rond
	end
	if epaisseur then
		trait(f, epaisseur)
	end
	return f
end
Interface.cadre = cadre

-- Texte blanc cerné de noir, qui remplit sa boîte.
local function texte(props, parent, epaisseur: number?): TextLabel
	props.BackgroundTransparency = 1
	props.Font = Interface.POLICE
	props.TextScaled = true
	props.TextColor3 = props.TextColor3 or BLANC
	local t = creer("TextLabel", props, parent)
	if epaisseur ~= 0 then
		trait(t, epaisseur or 2.5)
	end
	return t
end
Interface.texte = texte

local function degrade(o: Instance, bas: number?) -- clair en haut, plus foncé en bas
	local v = bas or 190
	return creer("UIGradient", { Rotation = 90, Color = ColorSequence.new(BLANC, rgb(v, v - 8, v)) }, o)
end
Interface.degrade = degrade

-- Petits pois clairs, en quinconce, un gros un petit.
function Interface.pois(parent: Instance, l: number, h: number, pas: number, force: number?, z: number?)
	local nx, ny = math.max(1, math.floor(l / pas)), math.max(1, math.floor(h / pas))
	for i = 0, nx - 1 do
		for j = 0, ny - 1 do
			if (i + j) % 2 == 0 then
				local t = pas * (if (i + j * 2) % 4 == 0 then 0.52 else 0.32)
				local p = creer("Frame", { Name = "Pois", BorderSizePixel = 0, AnchorPoint = CENTRE, Position = px((l - nx * pas) / 2 + (i + 0.5) * pas, (h - ny * pas) / 2 + (j + 0.5) * pas), Size = px(t, t), BackgroundColor3 = BLANC, BackgroundTransparency = 1 - 0.2 * (force or 1), ZIndex = z or 1 }, parent)
				creer("UICorner", { CornerRadius = UDim.new(0.5, 0) }, p)
			end
		end
	end
end

-- Liseré blanc à l'intérieur d'un cadre, comme un autocollant.
function Interface.lisere(parent: Instance, l: number, h: number, rayon: number, epaisseur: number?, z: number?): Frame
	local e = epaisseur or 3
	local f = creer("Frame", { Name = "Lisere", BackgroundTransparency = 1, Position = px(e, e), Size = px(l - 2 * e, h - 2 * e), ZIndex = z or 1 }, parent)
	creer("UICorner", { CornerRadius = UDim.new(0, math.max(2, rayon - e)) }, f)
	creer("UIStroke", { Thickness = e, Color = BLANC, Transparency = 0.1 }, f)
	return f
end

-- Reflet de bonbon : une bande claire qui s'efface vers le bas, et une goutte de lumière.
function Interface.reflet(parent: Instance, l: number, h: number, rayon: number, z: number?)
	local m = math.max(4, rayon * 0.42)
	local f = creer("Frame", { Name = "Eclat", BorderSizePixel = 0, Position = px(m, math.max(3, h * 0.07)), Size = px(l - 2 * m, h * 0.4), BackgroundColor3 = BLANC, ZIndex = z or 1 }, parent)
	creer("UICorner", { CornerRadius = UDim.new(0, math.max(3, rayon * 0.8)) }, f)
	creer("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.42, 0.9) }, f)
end

-- Dégradé arc-en-ciel. balance : il glisse doucement d'un côté à l'autre tant que « quand » est affiché.
local arcs: { { g: UIGradient, quand: GuiObject, tour: number, balance: number } } = {}
function Interface.arc(o: Instance, tour: number?, balance: number?, quand: GuiObject?): UIGradient
	local g = creer("UIGradient", { Rotation = tour or 0, Color = Interface.DEGRADE_ARC }, o)
	if balance and quand then
		table.insert(arcs, { g = g, quand = quand, tour = tour or 0, balance = balance })
	end
	return g
end

-- Une couleur de l'arc-en-ciel par lettre (texte riche).
function Interface.lettresArc(contenu: string): string
	local r, i = {}, 0
	for _, code in utf8.codes(contenu) do
		local c = utf8.char(code)
		if c ~= " " then
			i += 1
			c = `<font color="#{ARC[(i - 1) % #ARC + 1]:Lerp(BLANC, 0.5):ToHex()}">{c}</font>`
		end
		table.insert(r, c)
	end
	return table.concat(r)
end

local function vers(o, d: number, style, but)
	TweenService:Create(o, TweenInfo.new(d, style, Enum.EasingDirection.Out), but):Play()
end
Interface.vers = vers

-- Bouton bonbon : tranche foncée en bas, liseré blanc, reflet, icône qui déborde. Au survol il grossit et l'icône
-- penche ; il s'enfonce à l'appui. Changer BackgroundColor3 du bouton le repeint. La taille est en pixels.
-- options : icone, cote ("haut" : icône au-dessus du texte ; sinon à gauche), tranche, rayon, texte, arc (face arc-en-ciel).
function Interface.bouton(props, parent, couleur: Color3, legende: string, options): (TextButton, TextLabel)
	options = options or {}
	local l, h = props.Size.X.Offset, props.Size.Y.Offset
	local r, tranche = options.rayon or math.min(24, h * 0.36), options.tranche or math.max(3, h * 0.1)
	props.Text, props.AutoButtonColor, props.BackgroundTransparency, props.BackgroundColor3 = "", false, 1, couleur
	local b = creer("TextButton", props, parent)
	local f = creer("Frame", { Name = "Forme", AnchorPoint = CENTRE, Position = part(0.5, 0.5), Size = px(l, h), BackgroundTransparency = 1 }, b)
	local taille = creer("UIScale", {}, f)
	local socle = cadre({ Name = "Socle", Size = px(l, h), BackgroundColor3 = couleur:Lerp(NOIR, 0.42) }, f, r / 1.5, if h < 40 then 2.5 else 3.5)
	local face = cadre({ Name = "Face", Size = px(l, h - tranche), BackgroundColor3 = if options.arc then BLANC else couleur }, f, r / 1.5)
	if options.arc then
		Interface.arc(face, 8, 14, b)
	else
		creer("UIGradient", { Rotation = 90, Color = ColorSequence.new(BLANC, rgb(224, 212, 236)) }, face)
	end
	if h >= 40 then
		Interface.lisere(f, l, h - tranche, r, if h < 60 then 2 else 2.5)
	end
	Interface.reflet(f, l, h - tranche, r)
	b:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
		face.BackgroundColor3 = if options.arc then BLANC else b.BackgroundColor3
		socle.BackgroundColor3 = b.BackgroundColor3:Lerp(NOIR, 0.42)
	end)

	local icone
	local haut = options.cote == "haut"
	if options.icone then
		local c = if haut then h * 0.8 else h * 0.98
		icone = Interface.icone(options.icone, { AnchorPoint = CENTRE, Position = if haut then px(l / 2, h * 0.34) else px(c * 0.44, h * 0.42), Size = px(c, c), ZIndex = 3 }, f)
	end
	local q = { Name = "Texte", ZIndex = 5, Text = legende, AnchorPoint = CENTRE }
	if options.icone and haut then
		q.Position, q.Size = px(l / 2, h * 0.83), px(l + 6, h * 0.29)
	elseif options.icone then
		local x = h * 0.96
		q.Position, q.Size = px((x + l - 8) / 2, (h - tranche) / 2), px(l - x - 8, h * 0.5)
	else
		q.Position, q.Size = px(l / 2, (h - tranche) / 2 + 0.5), px(l - 14, (h - tranche) * (options.texte or 0.62))
	end
	local t = texte(q, f, if h < 40 then 2 elseif h < 70 then 2.6 else 3.4)

	b.MouseEnter:Connect(function()
		vers(taille, 0.18, Enum.EasingStyle.Quad, { Scale = 1.05 })
		if icone then
			vers(icone, 0.2, Enum.EasingStyle.Quad, { Rotation = -8 })
		end
	end)
	b.MouseLeave:Connect(function()
		vers(taille, 0.16, Enum.EasingStyle.Quad, { Scale = 1 })
		if icone then
			vers(icone, 0.2, Enum.EasingStyle.Quad, { Rotation = 0 })
		end
	end)
	b.MouseButton1Down:Connect(function()
		vers(taille, 0.06, Enum.EasingStyle.Quad, { Scale = 0.92 })
		Sons.jouer("tic", 0.95 + math.random() * 0.1)
	end)
	b.MouseButton1Up:Connect(function()
		vers(taille, 0.28, Enum.EasingStyle.Back, { Scale = 1.03 })
	end)
	return b, t
end

-- Pastille rouge posée sur un coin : « ! » ou un nombre.
function Interface.pastille(parent: Instance, position: UDim2, taille: number): (Frame, TextLabel)
	local f = cadre({ Name = "Pastille", AnchorPoint = CENTRE, Position = position, Size = px(taille, taille), BackgroundColor3 = K.rouge, Visible = false, ZIndex = 8 }, parent, 0.5, 2.5)
	degrade(f, 200)
	return f, texte({ Size = part(0.84, 0.72), Position = part(0.08, 0.14), Text = "!", ZIndex = 9 }, f, 1.5)
end

-- Étiquette rouge un peu tournée (« ÉQUIPÉ », « PRÊT »).
function Interface.etiquette(props, parent, couleur: Color3, contenu: string): (Frame, TextLabel)
	props.BackgroundColor3 = couleur
	props.Rotation = props.Rotation or 6
	local f = cadre(props, parent, 6, 2.5)
	degrade(f, 200)
	return f, texte({ Size = part(0.88, 0.68), Position = part(0.06, 0.16), Text = contenu, ZIndex = (props.ZIndex or 1) + 1 }, f, 2)
end

-- Interrupteur OUI / NON. Renvoie le bouton et de quoi le régler.
function Interface.interrupteur(props, parent, actif: boolean): (TextButton, (boolean) -> ())
	props.Size = px(104, 40)
	local b = creer("TextButton", props, parent)
	b.Text, b.BackgroundTransparency, b.AutoButtonColor = "", 1, false
	local rail = cadre({ Position = px(0, 5), Size = px(104, 30), BackgroundColor3 = K.fond }, b, 0.5, 3)
	local bouton = cadre({ Size = px(54, 40), BackgroundColor3 = K.vert }, b, 0.5, 3)
	degrade(bouton, 220)
	Interface.reflet(bouton, 54, 40, 18)
	local t = texte({ Size = part(0.86, 0.5), Position = part(0.07, 0.25), Text = "" }, bouton, 2)
	local function regler(oui: boolean)
		bouton.BackgroundColor3 = if oui then K.vert else K.rouge
		rail.BackgroundColor3 = if oui then K.vert:Lerp(BLANC, 0.55) else K.rouge:Lerp(BLANC, 0.55)
		t.Text = if oui then "OUI" else "NON"
		vers(bouton, 0.15, Enum.EasingStyle.Quad, { Position = px(if oui then 50 else 0, 0) })
	end
	regler(actif)
	return b, regler
end

---------------------------------------------------------------- icônes dessinées. t : côté en pixels
local ICONES = {}
local function point(parent, x, y, t, couleur, epais: number?)
	return cadre({ AnchorPoint = V2(0.5, 0.5), Position = part(x, y), Size = part(t, t), BackgroundColor3 = couleur }, parent, 0.5, epais)
end
local function barre(parent, x, y, l, h, couleur, tour: number?, rayon: number?, epais: number?)
	return cadre({ AnchorPoint = V2(0.5, 0.5), Position = part(x, y), Size = part(l, h), BackgroundColor3 = couleur, Rotation = tour or 0 }, parent, rayon or 0.3, epais)
end
function ICONES.portee(f)
	point(f, 0.5, 0.5, 0.78, K.rouge, 2)
	point(f, 0.5, 0.5, 0.52, BLANC)
	point(f, 0.5, 0.5, 0.28, K.rouge)
	for _, q in { { 0.5, 0.08, 0.12, 0.2 }, { 0.5, 0.92, 0.12, 0.2 }, { 0.08, 0.5, 0.2, 0.12 }, { 0.92, 0.5, 0.2, 0.12 } } do
		barre(f, q[1], q[2], q[3], q[4], K.rouge, 0, 0.3, 1.5)
	end
end
function ICONES.argent(f)
	barre(f, 0.54, 0.6, 0.86, 0.5, rgb(48, 150, 54), -8, 0.18, 2)
	barre(f, 0.48, 0.42, 0.86, 0.5, rgb(110, 220, 84), -8, 0.18, 2)
	point(f, 0.48, 0.42, 0.28, rgb(222, 255, 190))
end
function ICONES.cristal(f)
	barre(f, 0.3, 0.62, 0.32, 0.32, rgb(56, 150, 240), 45, 0.12, 2)
	barre(f, 0.72, 0.62, 0.3, 0.3, rgb(56, 150, 240), 45, 0.12, 2)
	barre(f, 0.5, 0.42, 0.46, 0.46, K.cristal, 45, 0.1, 2)
	barre(f, 0.44, 0.36, 0.16, 0.16, BLANC, 45, 0.1)
end
function ICONES.boutique(f)
	-- petite échoppe : toit bleu nuit, store rayé, comptoir en bois et lampion
	barre(f, 0.5, 0.64, 0.74, 0.5, rgb(255, 226, 170), 0, 0.06, 3)
	barre(f, 0.5, 0.8, 0.86, 0.22, rgb(150, 84, 48), 0, 0.12, 3)
	barre(f, 0.5, 0.735, 0.86, 0.06, rgb(206, 130, 76), 0, 0.3)
	barre(f, 0.5, 0.17, 0.9, 0.17, rgb(62, 58, 120), 0, 0.3, 3)
	for i = -2, 2 do
		barre(f, 0.5 + i * 0.188, 0.37, 0.188, 0.27, if i % 2 == 0 then K.rouge else BLANC, 0, 0.35, 2.5)
	end
	barre(f, 0.5, 0.26, 0.92, 0.08, rgb(255, 120, 104), 0, 0.3)
	point(f, 0.5, 0.61, 0.17, K.orange, 2)
end
function ICONES.quete(f) -- rouleau de papier avec trois lignes cochées
	barre(f, 0.5, 0.5, 0.66, 0.74, rgb(255, 238, 200), 0, 0.06, 3)
	for i = -1, 1 do
		point(f, 0.31, 0.5 + i * 0.19, 0.13, if i < 1 then K.vert else rgb(214, 180, 130))
		barre(f, 0.58, 0.5 + i * 0.19, 0.32, 0.07, rgb(150, 100, 70), 0, 0.5)
	end
	barre(f, 0.5, 0.13, 0.86, 0.15, K.rouge, 0, 0.5, 3)
	barre(f, 0.5, 0.87, 0.86, 0.15, K.rouge, 0, 0.5, 3)
end
function ICONES.coupe(f)
	point(f, 0.24, 0.34, 0.3, rgb(214, 148, 24), 2.5)
	point(f, 0.76, 0.34, 0.3, rgb(214, 148, 24), 2.5)
	barre(f, 0.5, 0.66, 0.13, 0.24, rgb(214, 148, 24), 0, 0.1, 2.5)
	barre(f, 0.5, 0.86, 0.5, 0.17, rgb(150, 84, 48), 0, 0.2, 3)
	barre(f, 0.5, 0.34, 0.5, 0.5, K.jaune, 0, 0.32, 3)
	barre(f, 0.38, 0.3, 0.08, 0.26, BLANC, 0, 0.5)
	barre(f, 0.53, 0.35, 0.18, 0.18, K.rouge, 45, 0.1, 2)
end
function ICONES.index(f)
	barre(f, 0.53, 0.54, 0.72, 0.84, rgb(24, 84, 190), 6, 0.12, 2.5)
	barre(f, 0.52, 0.5, 0.62, 0.78, BLANC, 6, 0.06)
	barre(f, 0.46, 0.48, 0.7, 0.84, K.bleu, 6, 0.12, 2)
	barre(f, 0.5, 0.36, 0.42, 0.14, rgb(206, 232, 255), 6, 0.3)
	barre(f, 0.2, 0.46, 0.1, 0.8, rgb(30, 104, 214), 6, 0.3)
end
function ICONES.patte(f, c)
	c = c or rgb(255, 186, 132)
	barre(f, 0.5, 0.66, 0.5, 0.42, c, 0, 0.5)
	for _, q in { { 0.17, 0.42 }, { 0.38, 0.22 }, { 0.62, 0.22 }, { 0.83, 0.42 } } do
		point(f, q[1], q[2], 0.22, c)
	end
end
function ICONES.etoile(f, c)
	for i = 0, 4 do
		barre(f, 0.5 + math.sin(i * 1.2566) * 0.2, 0.52 - math.cos(i * 1.2566) * 0.2, 0.26, 0.56, c or K.jaune, i * 72, 0.5)
	end
	point(f, 0.5, 0.52, 0.42, c or K.jaune)
end
function ICONES.poing(f, c)
	c = c or rgb(255, 196, 150)
	barre(f, 0.52, 0.8, 0.48, 0.34, K.rouge, 0, 0.2, 2)
	barre(f, 0.5, 0.48, 0.74, 0.56, c, 0, 0.26, 2)
	for i = 0, 3 do
		barre(f, 0.22 + i * 0.187, 0.28, 0.19, 0.32, c, 0, 0.4, 1.5)
	end
	barre(f, 0.34, 0.55, 0.42, 0.2, c, 0, 0.5, 1.5)
end
function ICONES.cadenas(f)
	barre(f, 0.5, 0.36, 0.42, 0.5, K.gris, 0, 0.5, 2)
	barre(f, 0.5, 0.36, 0.2, 0.3, K.fond, 0, 0.5)
	barre(f, 0.5, 0.66, 0.68, 0.5, K.jaune, 0, 0.18, 2)
	point(f, 0.5, 0.64, 0.16, NOIR)
end
function ICONES.trefle(f)
	barre(f, 0.56, 0.8, 0.1, 0.36, rgb(40, 140, 40), -14, 0.4, 2)
	for i = 0, 3 do
		local a = math.rad(45 + i * 90)
		point(f, 0.5 + math.cos(a) * 0.23, 0.44 + math.sin(a) * 0.23, 0.42, rgb(70, 200, 60), 2)
	end
	for i = 0, 3 do
		local a = math.rad(45 + i * 90)
		point(f, 0.5 + math.cos(a) * 0.19, 0.44 + math.sin(a) * 0.19, 0.32, rgb(110, 232, 84))
	end
end
function ICONES.engrenage(f)
	for i = 0, 3 do
		barre(f, 0.5, 0.5, 0.2, 0.94, rgb(120, 196, 255), i * 45, 0.2, 2)
	end
	point(f, 0.5, 0.5, 0.7, rgb(120, 196, 255))
	point(f, 0.5, 0.5, 0.32, rgb(30, 46, 84), 2)
end
function ICONES.eclair(f)
	for k = 1, 2 do
		local e = if k == 1 then 3 else nil
		barre(f, 0.44, 0.33, 0.27, 0.62, K.jaune, 28, 0.06, e)
		barre(f, 0.56, 0.67, 0.23, 0.62, K.jaune, 28, 0.06, e)
	end
end
function ICONES.de(f)
	barre(f, 0.6, 0.58, 0.6, 0.6, K.jaune, 14, 0.18, 3)
	barre(f, 0.4, 0.42, 0.6, 0.6, BLANC, -10, 0.18, 3)
	for _, q in { { 0.26, 0.28 }, { 0.4, 0.42 }, { 0.54, 0.56 }, { 0.5, 0.25 }, { 0.3, 0.59 } } do
		point(f, q[1], q[2], 0.12, NOIR)
	end
end
function ICONES.couronne(f)
	for k = 1, 2 do -- contour, puis or
		local e = if k == 1 then 3 else nil
		for _, q in { { 0.2, -14 }, { 0.5, 0 }, { 0.8, 14 } } do
			barre(f, q[1], 0.44, 0.24, 0.46, K.jaune, q[2], 0.12, e)
		end
		barre(f, 0.5, 0.68, 0.8, 0.3, K.jaune, 0, 0.12, e)
	end
	barre(f, 0.5, 0.8, 0.84, 0.13, rgb(226, 150, 24), 0, 0.3, 2)
	for _, q in { { 0.16, 0.22, K.bleu }, { 0.5, 0.17, K.rouge }, { 0.84, 0.22, K.bleu } } do
		point(f, q[1], q[2], 0.17, q[3], 2)
	end
	barre(f, 0.5, 0.62, 0.15, 0.15, K.rouge, 45, 0.1, 2)
end
function ICONES.horloge(f)
	barre(f, 0.5, 0.08, 0.22, 0.14, K.gris, 0, 0.3, 2)
	point(f, 0.5, 0.54, 0.84, K.bleu, 3)
	point(f, 0.5, 0.54, 0.64, BLANC, 2)
	barre(f, 0.5, 0.43, 0.08, 0.26, NOIR, 0, 0.5)
	barre(f, 0.6, 0.57, 0.24, 0.08, NOIR, 24, 0.5)
	point(f, 0.5, 0.54, 0.12, K.rouge)
end
function ICONES.globe(f)
	point(f, 0.5, 0.5, 0.88, rgb(64, 156, 255), 3)
	barre(f, 0.36, 0.36, 0.34, 0.26, rgb(96, 214, 76), -20, 0.5)
	barre(f, 0.3, 0.56, 0.2, 0.24, rgb(96, 214, 76), 14, 0.5)
	barre(f, 0.66, 0.64, 0.28, 0.32, rgb(96, 214, 76), 20, 0.5)
	barre(f, 0.7, 0.32, 0.16, 0.14, rgb(96, 214, 76), 0, 0.5)
	point(f, 0.34, 0.24, 0.12, rgb(214, 238, 255))
end
function ICONES.haltere(f)
	barre(f, 0.5, 0.5, 0.9, 0.13, rgb(214, 220, 236), 0, 0.4, 2)
	for _, q in { { 0.13, 0.42 }, { 0.87, 0.42 }, { 0.27, 0.7 }, { 0.73, 0.7 } } do
		barre(f, q[1], 0.5, 0.15, q[2], if q[2] > 0.5 then rgb(255, 206, 84) else rgb(236, 150, 40), 0, 0.22, 2.5)
	end
end
function ICONES.oeuf(f, c)
	c = c or rgb(255, 178, 130)
	cadre({ AnchorPoint = CENTRE, Position = part(0.5, 0.52), Size = part(0.72, 0.9), BackgroundColor3 = c }, f, 0.5, 3)
	point(f, 0.36, 0.34, 0.16, c:Lerp(BLANC, 0.7))
	point(f, 0.62, 0.6, 0.16, c:Lerp(NOIR, 0.18))
	point(f, 0.4, 0.72, 0.12, c:Lerp(NOIR, 0.18))
end
function ICONES.fleche(f, c) -- grosse flèche vers le bas, en trois morceaux
	for k = 1, 2 do
		local e = if k == 1 then 3.5 else nil
		c = c or BLANC
		barre(f, 0.5, 0.32, 0.34, 0.56, c, 0, 0.06, e)
		barre(f, 0.5, 0.6, 0.5, 0.5, c, 45, 0.06, e)
	end
	local cache = barre(f, 0.5, 0.34, 0.3, 0.5, c, 0, 0.02)
	cache.ZIndex = 2
end
function ICONES.gant(f, c) -- gant de boxe vu de côté
	c = c or K.rouge
	barre(f, 0.24, 0.72, 0.3, 0.42, BLANC, 34, 0.16, 3)
	barre(f, 0.3, 0.64, 0.12, 0.44, K.jaune, 34, 0.2)
	cadre({ AnchorPoint = CENTRE, Position = part(0.58, 0.42), Size = part(0.68, 0.64), BackgroundColor3 = c, Rotation = -10 }, f, 0.42, 3)
	cadre({ AnchorPoint = CENTRE, Position = part(0.45, 0.62), Size = part(0.4, 0.26), BackgroundColor3 = c:Lerp(BLANC, 0.14), Rotation = 24 }, f, 0.5, 2.5)
	cadre({ AnchorPoint = CENTRE, Position = part(0.58, 0.24), Size = part(0.34, 0.1), BackgroundColor3 = c:Lerp(BLANC, 0.65), Rotation = -10 }, f, 0.5)
end
local FACES = { { 5 }, { 1, 9 }, { 1, 5, 9 }, { 1, 3, 7, 9 }, { 1, 3, 5, 7, 9 }, { 1, 3, 4, 6, 7, 9 } }

function Interface.icone(nom: string, props, parent, couleur: Color3?): Frame
	props.BackgroundTransparency = 1
	props.Name = "Icone"
	local f = creer("Frame", props, parent)
	ICONES[nom](f, couleur)
	return f
end

-- Dé, blanc ou doré, montrant une face de 1 à 6. Renvoie le cadre et de quoi changer la face.
function Interface.de(props, parent, dore: boolean, face: number): (Frame, (number) -> ())
	props.BackgroundColor3 = if dore then K.jaune else BLANC
	local f = cadre(props, parent, 0.2, 2.5)
	if dore then
		degrade(f, 200)
	end
	local points = {}
	for i = 1, 9 do
		points[i] = point(f, 0.22 + (i - 1) % 3 * 0.28, 0.22 + math.floor((i - 1) / 3) * 0.28, 0.2, if dore then rgb(140, 70, 0) else NOIR)
	end
	local function montrer(n: number)
		for i, p in points do
			p.Visible = table.find(FACES[n], i) ~= nil
		end
	end
	montrer(face)
	return f, montrer
end

---------------------------------------------------------------- échelle : tout grandit ou rétrécit avec l'écran
local racine = creer("Frame", { Name = "Racine", Size = part(1, 1), BackgroundTransparency = 1 }, ecran)
Interface.racine, Interface.ecran = racine, ecran
local jeu = creer("Frame", { Name = "Jeu", Size = part(1, 1), BackgroundTransparency = 1 }, racine) -- visible quand on est libre
Interface.jeu = jeu
-- Trois façons de grandir : le reste de l'écran suit sa taille ; sur un téléphone, ce que le pouce touche est plus gros, et
-- chaque fenêtre prend toute la hauteur, derrière la barre du haut de Roblox comprise.
local tactile = Appareil.tactile
type Echelle = { e: UIScale, genre: string?, l: number, h: number }
local echelles: { Echelle } = {}
local base, pouce, marge = 1, 1, 0
local function calculer(q: Echelle): number
	if q.genre == "fenetre" and tactile then
		local t = ecran.AbsoluteSize
		return math.min((t.Y + marge - 12) / (q.h + 38), (t.X - 16) / (q.l + 44), 1.5)
	end
	return if q.genre == "pouce" then pouce else base
end
local function ajuster()
	local t = ecran.AbsoluteSize
	base = math.clamp(math.min(t.X / 1280, t.Y / 720), 0.5, 1.6)
	pouce = if tactile then math.min(base * 1.25, 1.15) else base
	marge = if tactile then GuiService:GetGuiInset().Y else 0
	for _, q in echelles do
		q.e.Scale = calculer(q)
	end
end
function Interface.redimensionnable(f: GuiObject, genre: string?, l: number?, h: number?): UIScale
	local q = { e = creer("UIScale", {}, f), genre = genre, l = l or 1, h = h or 1 }
	table.insert(echelles, q)
	ajuster()
	return q.e
end
local grandir = Interface.redimensionnable
Interface.CROIX = if tactile then 98 else 72 -- place prise par la croix, à droite du bandeau d'une fenêtre
ecran:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajuster)

---------------------------------------------------------------- fenêtres
local etat = "libre" -- libre | visee | entrainement | cinema
local fenetres: { [string]: any } = {}
-- Le jeu s'assombrit derrière une fenêtre ; cliquer à côté la ferme.
local voile = creer("TextButton", { Name = "Voile", Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 1, 400), Position = px(0, -200), BorderSizePixel = 0, BackgroundColor3 = rgb(40, 20, 96), BackgroundTransparency = 0.45, Visible = false, ZIndex = 18 }, racine)
voile.Activated:Connect(function()
	Interface.ouvrir(nil)
end)

-- Arc-en-ciel et ses deux nuages, posés sur le bord haut d'une fenêtre. rayon : celui du plus grand cercle.
local function nuage(parent, x: number, y: number, t: number, z: number)
	for k = 1, 2 do -- le contour, puis le blanc par-dessus : les trois boules ne font qu'un nuage
		for _, q in { { -0.52, 0.12, 0.62 }, { 0, -0.12, 0.86 }, { 0.54, 0.14, 0.58 } } do
			local d = q[3] * t + (if k == 1 then 7 else 0)
			cadre({ Name = "Nuage", AnchorPoint = CENTRE, Position = px(x + q[1] * t, y + q[2] * t), Size = px(d, d), BackgroundColor3 = if k == 1 then NOIR else BLANC, ZIndex = z }, parent, 0.5)
		end
	end
end
Interface.nuage = nuage
function Interface.arche(parent: Instance, x: number, y: number, rayon: number)
	local coupe = creer("Frame", { Name = "Arche", BackgroundTransparency = 1, ClipsDescendants = true, AnchorPoint = V2(0.5, 1), Position = px(x, y), Size = px(rayon * 2 + 12, rayon * 0.62), ZIndex = 1 }, parent)
	local bande = rayon * 0.082
	for i = 0, #ARC + 1 do
		local d = (rayon - math.max(0, i - 1) * bande) * 2 + (if i == 0 then 9 else 0)
		cadre({ AnchorPoint = V2(0.5, 0), Position = px(rayon + 6, 6 + (rayon - d / 2)), Size = px(d, d), BackgroundColor3 = if i == 0 or i > #ARC then NOIR else ARC[i], ZIndex = 1 }, coupe, 0.5)
	end
	cadre({ AnchorPoint = V2(0.5, 0), Position = px(rayon + 6, 6 + #ARC * bande + 4), Size = px((rayon - #ARC * bande - 4) * 2, (rayon - #ARC * bande - 4) * 2), BackgroundColor3 = rgb(150, 222, 255), ZIndex = 1 }, coupe, 0.5)
end

-- Fenêtre : cerclée d'un arc-en-ciel, bandeau brillant plus large que le corps, titre aux lettres de toutes les couleurs,
-- icône qui déborde, croix rouge. Une seule ouverte à la fois.
-- options : icone, droite (vrai : collée au bord droit, le jeu reste visible à côté), arche (un arc-en-ciel dessus).
function Interface.fenetre(nom: string, titre: string, couleur: Color3, largeur: number, hauteur: number, options)
	options = options or {}
	if tactile then -- pas la place de garder le jeu à côté, ni l'arc-en-ciel dessus
		options.droite, options.arche = false, false
	end
	local f = creer("Frame", { Name = nom, AnchorPoint = V2(if options.droite then 1 else 0.5, 0.5), Position = if options.droite then UDim2.new(1, -26, 0.43, 0) else UDim2.new(0.5, 0, 0.5, if tactile then 6 - GuiService:GetGuiInset().Y / 2 else 4), Size = px(largeur, hauteur), BackgroundTransparency = 1, Visible = false, Active = true, ZIndex = 20 }, racine)
	local echelle = grandir(f, "fenetre", largeur, hauteur)
	if options.arche then
		Interface.arche(f, largeur / 2, 6, 132)
		nuage(f, largeur / 2 - 122, -10, 58, 2)
		nuage(f, largeur / 2 + 122, -10, 58, 2)
	end
	local tour = cadre({ Name = "Tour", Position = px(-8, 18), Size = px(largeur + 16, hauteur - 10), BackgroundColor3 = BLANC }, f, 21, 4)
	Interface.arc(tour, 35, 40, f)
	local dos = cadre({ Name = "Fond", Position = px(2, 26), Size = px(largeur - 4, hauteur - 28), BackgroundColor3 = BLANC }, f, 15, 3)
	creer("UIGradient", { Rotation = 90, Color = ColorSequence.new(K.corps, K.corps2) }, dos)
	local L = largeur + 32
	local tete = cadre({ Name = "EnTete", Position = px(-16, -8), Size = px(L, 62), BackgroundColor3 = couleur, ZIndex = 3 }, f, 17, 4.5)
	creer("UIGradient", { Rotation = 90, Color = ColorSequence.new(BLANC, rgb(226, 214, 238)) }, tete)
	Interface.pois(tete, L, 62, 26, 0.9)
	Interface.lisere(tete, L, 62, 25, 3)
	Interface.reflet(tete, L, 62, 25)
	local x0 = 20
	if options.icone then
		Interface.icone(options.icone, { Position = px(8, -18), Size = px(84, 84), Rotation = -7, ZIndex = 5 }, tete)
		x0 = 102
	end
	local t = texte({ Name = "Titre", Size = px(L - x0 - (if tactile then 100 else 76), 38), Position = px(x0, 11), Text = Interface.lettresArc(titre), RichText = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5 }, tete, 4)
	local x = Interface.bouton({ Name = "Fermer", AnchorPoint = V2(1, 0.5), Position = UDim2.new(1, -9, 0.5, 0), Size = if tactile then px(74, 54) else px(48, 46), ZIndex = 6 }, tete, K.rouge, "X", { rayon = 23 })
	x.Activated:Connect(function()
		Interface.ouvrir(nil)
	end)
	local corps = creer("Frame", { Name = "Corps", BackgroundTransparency = 1, Position = px(14, 66), Size = UDim2.new(1, -28, 1, -80), ZIndex = 2 }, f)
	fenetres[nom] = { cadre = f, corps = corps, tete = tete, titre = t, maj = nil, droite = options.droite, place = f.Position, echelle = echelle }
	return fenetres[nom]
end
-- Réduction des fenêtres sur l'écran du joueur (CanvasPosition se compte en vrais pixels).
-- Tout l'écran de jeu, caché pendant le chargement.
function Interface.cacher(oui: boolean)
	racine.Visible = not oui
end
function Interface.echelle(fenetre: string?): number
	return if fenetre then fenetres[fenetre].echelle.Scale else base
end

-- Le chat de Roblox passe par-dessus tout : on le cache pendant la visée, le voyage et dans les fenêtres.
-- Il est aussi replié au départ (l'icône en haut le rouvre) : sa fenêtre couvre le bouton Boutique sur un petit écran.
local chatVisible, chatOuvert = true, false
local StarterGui = game:GetService("StarterGui")
local function replierChat()
	return pcall(function()
		StarterGui:SetCore("ChatActive", chatOuvert)
	end)
end
task.spawn(function()
	pcall(function()
		local c = game:GetService("TextChatService"):FindFirstChildOfClass("ChatWindowConfiguration") :: any
		c.HeightScale, c.WidthScale = 0.5, 0.75
	end)
	for _ = 1, 20 do -- Roblox met quelques secondes à préparer son chat
		replierChat()
		task.wait(0.5)
		local lu, ouvert = pcall(function()
			return StarterGui:GetCore("ChatActive")
		end)
		if lu and ouvert == false then
			break
		end
	end
end)
local function majChat()
	local voulu = etat == "libre" and Interface.ouverte() == nil
	if voulu ~= chatVisible then
		chatVisible = voulu
		pcall(function()
			if not voulu then
				chatOuvert = StarterGui:GetCore("ChatActive") == true
			end
		end)
		pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, voulu)
		end)
		if voulu then
			replierChat()
		end
	end
end
local haut = creer("Frame", { Name = "Haut", AnchorPoint = V2(0.5, 0), Position = UDim2.new(0.5, 0, 0, 34), Size = px(760, 44), BackgroundTransparency = 1 }, racine)
function Interface.ouvrir(nom: string?)
	local ouverte = nil
	local avant = Interface.ouverte()
	for n, f in fenetres do
		f.cadre.Visible = n == nom and not f.cadre.Visible
		if f.cadre.Visible then
			ouverte = f
			if f.maj then
				f.maj()
			end
			f.cadre.Position = f.place + (if f.droite then px(60, 0) else px(0, 26)) -- elle arrive en glissant
			vers(f.cadre, 0.22, Enum.EasingStyle.Quad, { Position = f.place })
		end
	end
	if ouverte then
		Sons.jouer("ouvrir", 1.15)
	elseif avant then
		Sons.jouer("ouvrir", 0.8, 0.8)
	end
	voile.Visible = ouverte ~= nil and not ouverte.droite
	jeu.Visible = etat == "libre" and not voile.Visible
	haut.Visible = etat ~= "cinema" and ouverte == nil
	Interface.panneauDroit(ouverte ~= nil and ouverte.droite == true)
	majChat()
end
function Interface.ouverte(): string?
	for n, f in fenetres do
		if f.cadre.Visible then
			return n
		end
	end
	return nil
end

---------------------------------------------------------------- objectif (haut, sous la barre du monde)
grandir(haut, "pouce")
local tObjectif = texte({ Name = "Objectif", Size = px(760, 30), Position = px(0, 0), Text = "" }, haut, 4)

function Interface.objectif(t: string)
	tObjectif.Text = t
end

---------------------------------------------------------------- menu carré à gauche
-- Sur un téléphone : deux colonnes en haut à gauche, et le bas de l'écran reste libre pour le pouce qui fait marcher.
local menu = creer("Frame", { Name = "Menu", AnchorPoint = V2(0, if tactile then 0 else 0.5), Position = if tactile then px(12, 6) else UDim2.new(0, 16, 0.42, 0), Size = if tactile then px(330, 340) else px(90, 390), BackgroundTransparency = 1 }, jeu)
grandir(menu, "pouce")
local function entree(nom: string, legende: string, icone: string, couleur: Color3, rang: number, fenetre: string)
	local b = Interface.bouton({ Name = nom, Position = if tactile then px((rang - 1) % 2 * 100, (rang - 1) // 2 * 100) else px(0, (rang - 1) * 100), Size = px(90, 90) }, menu, couleur, legende, { icone = icone, cote = "haut" })
	b.Activated:Connect(function()
		Interface.ouvrir(fenetre)
	end)
	return Interface.pastille(b, UDim2.new(1, -5, 0, 5), 30)
end
local pBoutique = entree("BoutonBoutique", "Boutique", "boutique", K.rose, 1, "Boutique")
entree("BoutonPremium", "Robux", "couronne", K.orange, 2, "Premium")
local pIndex, tIndex = entree("BoutonIndex", "Index", "index", K.bleu, 3, "Index")
local pQuetes, tQuetes = entree("BoutonQuetes", "Quêtes", "quete", K.vert, 4, "Quetes")

---------------------------------------------------------------- ronds en haut à droite : classement et réglages
local coin = creer("Frame", { Name = "Coin", AnchorPoint = V2(1, 0), Position = UDim2.new(1, -14, 0, 6), Size = px(if tactile then 140 else 110, 50), BackgroundTransparency = 1 }, jeu)
grandir(coin, "pouce")
local ROND = if tactile then 64 else 50
local function rond(nom: string, icone: string, x: number, fenetre: string)
	local b = cadre({ Classe = "TextButton", Name = nom, Text = "", AutoButtonColor = true, Position = px(x, 0), Size = px(ROND, ROND), BackgroundColor3 = if x == 0 then K.jaune else K.violet }, coin, 0.5, 3.5)
	degrade(b, 220)
	Interface.lisere(b, ROND, ROND, ROND / 2, 2.5)
	Interface.reflet(b, ROND, ROND, ROND / 2)
	Interface.icone(icone, { AnchorPoint = CENTRE, Position = part(0.5, 0.5), Size = part(0.66, 0.66) }, b)
	b.Activated:Connect(function()
		Interface.ouvrir(fenetre)
	end)
end
rond("BoutonClassement", "coupe", 0, "Classement")
rond("BoutonReglages", "engrenage", if tactile then 76 else 60, "Reglages")

---------------------------------------------------------------- à droite : créatures (rond), pluie d'étoiles, chance
local cotes = creer("Frame", { Name = "Droite", AnchorPoint = V2(1, if tactile then 0 else 0.5), Position = if tactile then UDim2.new(1, -4, 0, 76 * pouce) else UDim2.new(1, -14, 0.46, 0), Size = px(200, 330), BackgroundTransparency = 1 }, jeu)
grandir(cotes, "pouce")
local bCreatures = cadre({ Classe = "TextButton", Name = "BoutonCreatures", Text = "", AutoButtonColor = true, AnchorPoint = V2(1, 0), Position = px(182, 6), Size = px(100, 100), BackgroundColor3 = K.turquoise }, cotes, 0.5, 4)
degrade(bCreatures, 220)
Interface.lisere(bCreatures, 100, 100, 50, 4)
Interface.reflet(bCreatures, 100, 100, 50)
Interface.icone("patte", { AnchorPoint = CENTRE, Position = part(0.5, 0.48), Size = px(66, 66), ZIndex = 3 }, bCreatures, rgb(176, 84, 58))
Interface.boutonCreatures = bCreatures
local pCreatures, tCreatures = Interface.pastille(bCreatures, UDim2.new(1, -10, 0, 12), 32)
local legendeCreatures = texte({ Name = "Legende", AnchorPoint = V2(0.5, 0), Position = px(132, 108), Size = px(132, 27), Text = "Créatures" }, cotes, 3.4)

local iEvt = Interface.icone("etoile", { AnchorPoint = V2(0.5, 0), Position = if tactile then px(6, 10) else px(132, 158), Size = px(60, 60), Rotation = -8 }, cotes)
local tEvt = texte({ Name = "Evenement", AnchorPoint = V2(1, 0), Position = px(200, 220), Size = px(200, 24), Text = "", TextXAlignment = Enum.TextXAlignment.Center }, cotes, 3)
tEvt.Position, tEvt.Size = if tactile then px(70, 74) else px(196, 222), px(128, 22)
local tEvtTemps = texte({ AnchorPoint = V2(0.5, 0), Position = if tactile then px(6, 98) else px(132, 246), Size = px(110, 26), Text = "" }, cotes, 3)
function Interface.evenement(actif: boolean, secondes: number)
	local s = math.max(0, math.ceil(secondes))
	tEvtTemps.Text = string.format("%d:%02d", s // 60, s % 60)
	tEvt.Text = if actif then `CHANCE x{Config.EVENEMENT_CHANCE}` else "ÉTOILES DANS"
	tEvt.TextColor3 = if actif then K.jaune else BLANC
	iEvt.Rotation = if actif then os.clock() * 60 % 360 else -8
end

local fChance = creer("Frame", { Name = "Chance", AnchorPoint = V2(1, 1), Position = UDim2.new(1, -16, 1, -12), Size = px(150, 50), BackgroundTransparency = 1, Visible = not tactile }, jeu) -- sur un téléphone, le bouton de saut est là
grandir(fChance, "pouce")
Interface.icone("trefle", { Position = px(100, 0), Size = px(50, 50), Rotation = 8 }, fChance)
local tChance = texte({ Position = px(0, 10), Size = px(94, 32), Text = "+0 %", TextXAlignment = Enum.TextXAlignment.Right }, fChance, 3)

local debut = 2 -- 0 : jamais frappé, seul le gros bouton est là ; 1 : premier œuf ouvert ; 2 : tout
function Interface.panneauDroit(ouvert: boolean) -- une fenêtre collée à droite prend la place de cette colonne
	cotes.Visible, coin.Visible, fChance.Visible = not ouvert, not ouvert, not ouvert and not tactile and debut >= 2
end
-- quetes : récompenses à prendre ; sac : créatures en attente ; chance : bonus permanent (0,08 = +8 %)
function Interface.pastilles(boutique: boolean, index: number, quetes: number, sac: number, chance: number)
	pBoutique.Visible, pIndex.Visible, pQuetes.Visible, pCreatures.Visible = boutique, index > 0, quetes > 0, sac > 0
	tIndex.Text, tQuetes.Text, tCreatures.Text = tostring(index), tostring(quetes), tostring(sac)
	tChance.Text = `+{math.floor(chance * 100 + 0.5)} %`
end

---------------------------------------------------------------- compteurs (bas gauche)
local bas = creer("Frame", { Name = "Compteurs", AnchorPoint = V2(0, if tactile then 0 else 1), Position = if tactile then px(2, 206) else UDim2.new(0, 18, 1, -14), Size = px(330, 132), BackgroundTransparency = 1 }, if tactile then menu else jeu)
if not tactile then
	grandir(bas, "pouce")
end
local compteurs = {}
for i, c in { { "cristal", K.cristal }, { "portee", K.portee }, { "argent", K.argent } } do
	local y = (i - 1) * 45
	local pilule = cadre({ Name = "Pilule", Position = px(20, y + 2), Size = px(260, 38), BackgroundColor3 = c[2]:Lerp(NOIR, 0.62), BackgroundTransparency = 0.12 }, bas, 0.5, 3)
	creer("UIStroke", { Thickness = 2, Color = c[2]:Lerp(BLANC, 0.2), Transparency = 0.1 }, creer("Frame", { BackgroundTransparency = 1, Position = px(3, 3), Size = UDim2.new(1, -6, 1, -6) }, pilule))
	creer("UICorner", { CornerRadius = UDim.new(0.5, 0) }, pilule:FindFirstChildOfClass("Frame"))
	Interface.icone(if c[1] == "portee" then "gant" else c[1], { Position = px(0, y), Size = px(42, 42), Rotation = -6 }, bas)
	local t = texte({ Name = c[1], Position = px(52, y + 7), Size = px(214, 28), Text = "0", TextColor3 = c[2], TextXAlignment = Enum.TextXAlignment.Left, RichText = true, ZIndex = 3 }, bas, 3)
	compteurs[c[1]] = t
end

-- L'argent et la portée montent en douceur vers leur nouvelle valeur.
local affiche, cible, suite = { argent = 0, portee = 0 }, { argent = 0, portee = 0 }, { argent = "", portee = "" }
local function ecrire(nom: string)
	compteurs[nom].Text = (if nom == "argent" then "$" else "") .. Economie.format(affiche[nom]) .. suite[nom]
end
function Interface.stats(argent: number, portee: number, cristaux: number, bonus: number, revenu: number)
	cible.argent, cible.portee = argent, portee
	suite.portee = if bonus > 1.001 then ` <font color="#ffffff">(x{(string.format("%.2f", bonus):gsub("%.?0+$", ""))})</font>` else ""
	suite.argent = if revenu > 0 then ` <font color="#ffd040">+${Economie.format(revenu)}/s</font>` else ""
	compteurs.cristal.Text = Economie.format(cristaux)
	ecrire("argent")
	ecrire("portee")
end
function Interface.defiler(dt: number)
	for nom, but in cible do
		if affiche[nom] ~= but then
			local pas = (but - affiche[nom]) * math.min(1, dt * 10)
			affiche[nom] = if math.abs(but - affiche[nom]) < math.max(0.5, but * 0.0005) then but else affiche[nom] + pas
			ecrire(nom)
		end
	end
end

---------------------------------------------------------------- bas centre : attaques (touches 1 à 7), FRAPPER et ENTRAÎNER
local barreAttaques = creer("Frame", { Name = "Attaques", AnchorPoint = V2(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = px(7 * 53 - 5, 48), BackgroundTransparency = 1 }, jeu)
grandir(barreAttaques, "pouce")
if tactile then -- un seul gros bouton : l'attaque choisie ; le toucher passe à la suivante
	barreAttaques.AnchorPoint, barreAttaques.Size = V2(1, 1), px(90, 90)
end
local cases = {}
for i, a in Objets.attaques do
	local f = cadre({ Classe = "TextButton", Name = a.id, Text = "", AutoButtonColor = true, Position = if tactile then px(0, 0) else px((i - 1) * 53, 0), Size = px(48, 48), BackgroundColor3 = ARC[i] }, barreAttaques, 9, 3)
	degrade(f, 220)
	Interface.reflet(f, 48, 48, 13)
	local v = creer("Frame", { Size = part(1, 1), BackgroundTransparency = 1 }, f)
	local cadenas = Interface.icone("cadenas", { AnchorPoint = CENTRE, Position = part(0.5, 0.54), Size = px(25, 25) }, f)
	if tactile then
		creer("UIScale", { Scale = 90 / 48 }, f)
		texte({ AnchorPoint = V2(0.5, 1), Position = px(24, 50), Size = px(52, 13), Text = "Attaque", ZIndex = 3 }, f, 1.4)
	else
		texte({ Position = px(3, 1), Size = px(13, 15), Text = tostring(i), ZIndex = 3 }, f, 2)
	end
	cases[a.id] = { cadre = f, contenu = v, cadenas = cadenas, couleur = ARC[i], trait = f:FindFirstChildOfClass("UIStroke") }
	f.Activated:Connect(function()
		if Interface.surAttaque then
			local k = i
			if tactile then
				repeat
					k = k % #Objets.attaques + 1
				until k == i or cases[Objets.attaques[k].id].contenu.Visible
				k = if k == i then i % #Objets.attaques + 1 else k -- une seule attaque : la suivante, à acheter
			end
			Interface.surAttaque(k)
		end
	end)
end
Interface.casesAttaques = cases
function Interface.attaques(possedees: { [string]: boolean }, choisie: string)
	for id, c in cases do
		c.cadenas.Visible = not possedees[id]
		c.contenu.Visible = possedees[id] == true
		c.cadre.Visible = not tactile or id == choisie
		local entoure = id == choisie and not tactile
		c.trait.Color = if entoure then BLANC else NOIR
		c.trait.Thickness = if entoure then 4.5 else 3
		c.cadre.BackgroundColor3 = if possedees[id] then c.couleur else c.couleur:Lerp(K.gris, 0.72)
	end
end

-- Le gros bouton. Maintenu, il arme le coup et on relâche pour frapper ; touché une fois, la lunette s'ouvre et le
-- clic suivant frappe.
local actions = creer("Frame", { Name = "Actions", AnchorPoint = V2(0.5, 1), Position = UDim2.new(0.5, 0, 1, -72), Size = px(368, 92), BackgroundTransparency = 1 }, jeu)
grandir(actions, "pouce")
if tactile then -- sous le pouce droit, à gauche du bouton de saut de Roblox (deux tailles selon l'écran), les trois autres au-dessus
	actions.AnchorPoint = V2(1, 1)
	local function ranger()
		local t = ecran.AbsoluteSize
		local saut = if math.min(t.X, t.Y) <= 500 then 108 else 186
		actions.Position = UDim2.new(1, -saut, 1, -10)
		barreAttaques.Position = UDim2.new(1, -saut - 212 * pouce, 1, -10 - 114 * pouce)
	end
	ranger()
	ecran:GetPropertyChangedSignal("AbsoluteSize"):Connect(ranger)
end
local bFrapper = Interface.bouton({ Name = "Frapper", Size = px(368, 88) }, actions, K.violet, "FRAPPER !", { rayon = 40, arc = true })
do
	local forme = bFrapper:FindFirstChild("Forme")
	local t = forme:FindFirstChild("Texte")
	t.Position, t.Size = px(if tactile then 226 else 204, 39), px(if tactile then 262 else 216, 54)
	t:FindFirstChildOfClass("UIStroke").Thickness = 5
	Interface.icone("gant", { AnchorPoint = CENTRE, Position = px(36, 34), Size = px(118, 118), Rotation = -6, ZIndex = 6 }, forme)
	if not tactile then
		local touche = cadre({ AnchorPoint = CENTRE, Position = px(338, 40), Size = px(36, 36), BackgroundColor3 = NOIR, BackgroundTransparency = 0.1, ZIndex = 5 }, forme, 7)
		texte({ Size = part(0.7, 0.62), Position = part(0.15, 0.19), Text = "F", ZIndex = 6 }, touche, 0)
	end
end
bFrapper.InputBegan:Connect(function(i)
	if (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1) and Interface.surAppui then
		Interface.surAppui(if i.UserInputType == Enum.UserInputType.Touch then i else nil, true)
	end
end)
local bEntrainer = Interface.bouton({ Name = "Entrainer", Position = if tactile then px(278, -112) else px(384, 0), Size = px(90, 88) }, actions, K.turquoise, "PORTÉE +", { icone = "haltere", cote = "haut" })
bEntrainer.Activated:Connect(function()
	if Interface.surEntrainer then
		Interface.surEntrainer()
	end
end)
-- À gauche du gros bouton : le pouvoir équipé (touche R), son temps de recharge ou son état.
local bPouvoir, tPouvoir = Interface.bouton({ Name = "Pouvoir", Position = if tactile then px(172, -112) else px(-106, 0), Size = px(90, 88) }, actions, K.gris, "")
local iconesPouvoir = {}
do
	local forme = bPouvoir:FindFirstChild("Forme")
	tPouvoir.Position, tPouvoir.Size = px(45, 73), px(98, 25)
	for _, nom in { "horloge", "eclair", "argent", "oeuf", "cadenas" } do
		iconesPouvoir[nom] = Interface.icone(nom, { AnchorPoint = CENTRE, Position = px(45, 30), Size = px(68, 68), Visible = false, ZIndex = 3 }, forme)
	end
end
bPouvoir.Activated:Connect(function()
	if Interface.surPouvoir then
		Interface.surPouvoir()
	end
end)
function Interface.pouvoir(icone: string, legende: string, couleur: Color3)
	for nom, i in iconesPouvoir do
		i.Visible = nom == icone
	end
	tPouvoir.Text = legende
	if bPouvoir.BackgroundColor3 ~= couleur then
		bPouvoir.BackgroundColor3 = couleur
	end
end
-- Guide sans texte : une flèche qui rebondit et montre où toucher. cote : d'où elle vient (« haut » ou « droite »).
local fleches: { [GuiObject]: { f: Frame, droite: boolean, x: number, y: number } } = {}
local montree: GuiObject? = nil
function Interface.montrer(cible: GuiObject?, cote: string?)
	if cible == montree then
		return
	end
	if montree then
		fleches[montree].f.Visible = false
	end
	montree = cible
	if cible then
		if not fleches[cible] then
			local droite = cote == "droite"
			local l, h = cible.Size.X.Offset, cible.Size.Y.Offset
			local x, y = if droite then l + 42 else l / 2, if droite then h / 2 else -44
			fleches[cible] = { f = Interface.icone("fleche", { AnchorPoint = CENTRE, Position = px(x, y), Size = px(74, 74), Rotation = if droite then 90 else 0, ZIndex = 30 }, cible), droite = droite, x = x, y = y }
		end
		fleches[cible].f.Name = "Guide"
		fleches[cible].f.Visible = true
	end
end
Interface.boutons = { quitter = nil, frapper = bFrapper, entrainer = bEntrainer, boutique = menu:FindFirstChild("BoutonBoutique") }

---------------------------------------------------------------- entraînement : barre jusqu'au monde suivant et STOP
local salle = creer("Frame", { Name = "Entrainement", AnchorPoint = V2(0.5, 1), Position = UDim2.new(0.5, 0, 1, -26), Size = px(560, 126), BackgroundTransparency = 1, Visible = false }, racine)
grandir(salle, "pouce")
local bQuitter = Interface.bouton({ Name = "Quitter", AnchorPoint = V2(0.5, 0), Position = px(280, 0), Size = px(150, 58), Visible = false }, salle, K.rouge, "STOP")
Interface.boutons.quitter = bQuitter
bQuitter.Activated:Connect(function()
	if Interface.surQuitter then
		Interface.surQuitter()
	end
end)
local rail = cadre({ Position = px(20, 74), Size = px(520, 42), BackgroundColor3 = K.fond }, salle, 9, 4)
local pleinRail = cadre({ Name = "Plein", Size = part(0, 1), BackgroundColor3 = BLANC }, rail, 9)
Interface.arc(pleinRail)
Interface.icone("gant", { AnchorPoint = CENTRE, Position = px(14, 94), Size = px(74, 74), Rotation = -8, ZIndex = 4 }, salle)
local tMondeRail = texte({ Position = px(50, 9), Size = px(280, 24), Text = "", TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 }, rail, 2.6)
local tPorteeRail = texte({ AnchorPoint = V2(1, 0), Position = px(508, 9), Size = px(170, 24), Text = "", TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3 }, rail, 2.6)
-- monde : jusqu'où va un coup parfait ; avancee : de 0 à 1 vers le monde suivant.
function Interface.entrainement(monde: string, avancee: number, portee: string)
	tMondeRail.Text, tPorteeRail.Text = monde, portee
	pleinRail.Size = part(math.max(avancee, 0.04), 1)
end

local bRetour = Interface.bouton({ Name = "Retour", AnchorPoint = V2(0.5, 1), Position = UDim2.new(0.5, 0, 1, -40), Size = px(390, 74), Visible = false }, jeu, K.rouge, "RETOUR À MON TORII", { texte = 0.5 })
grandir(bRetour, "pouce")
bRetour.Activated:Connect(function()
	if Interface.surRetour then
		Interface.surRetour()
	end
end)

-- Tactile, à l'entraînement : un gros rond pour frapper le mannequin.
local bPoing = cadre({ Classe = "TextButton", Name = "Poing", Text = "", AutoButtonColor = false, AnchorPoint = V2(1, 1), Position = UDim2.new(1, -30, 1, -110), Size = px(136, 136), BackgroundColor3 = K.rose, Visible = false }, racine, 0.5, 5)
grandir(bPoing, "pouce")
degrade(bPoing, 220)
Interface.lisere(bPoing, 136, 136, 68, 5)
Interface.reflet(bPoing, 136, 136, 68)
Interface.icone("gant", { AnchorPoint = CENTRE, Position = part(0.5, 0.5), Size = part(0.74, 0.74) }, bPoing)
bPoing.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.Touch and Interface.surAppui then
		Interface.surAppui(i)
	end
end)

---------------------------------------------------------------- états de l'écran
local chezSoi = false
local function appliquer()
	jeu.Visible = etat == "libre" and not voile.Visible
	for nom, d in { BoutonBoutique = 1, BoutonPremium = 2, BoutonIndex = 2, BoutonQuetes = 2 } do
		(menu:FindFirstChild(nom) :: GuiObject).Visible = debut >= d
	end
	local barre = jeu:FindFirstChild("BarreMonde") :: GuiObject?
	if barre then
		barre.Visible = debut >= 1
	end
	bas.Visible, bCreatures.Visible, legendeCreatures.Visible, bEntrainer.Visible = debut >= 1, debut >= 1, debut >= 1, debut >= 1
	iEvt.Visible, tEvt.Visible, tEvtTemps.Visible, bPouvoir.Visible = debut >= 2, debut >= 2, debut >= 2, debut >= 2
	fChance.Visible = debut >= 2 and not tactile and cotes.Visible
	haut.Visible = etat ~= "cinema" and Interface.ouverte() == nil
	haut.Position = UDim2.new(0.5, 0, 0, if etat == "libre" then 78 * pouce else 34) -- sous la barre du monde
	salle.Visible = etat == "entrainement"
	bQuitter.Visible = etat == "entrainement"
	bPoing.Visible = tactile and etat == "entrainement"
	bRetour.Visible = not chezSoi
	barreAttaques.Visible, actions.Visible = chezSoi and debut >= 2, chezSoi
end
-- libre | visee | entrainement | cinema
function Interface.etat(nom: string)
	etat = nom
	pcall(function() -- le manche et le saut de Roblox ne servent qu'à marcher
		(GuiService :: any).TouchControlsEnabled = nom == "libre"
	end)
	if nom ~= "libre" then
		Interface.ouvrir(nil)
	end
	majChat()
	appliquer()
end
function Interface.chezSoi(oui: boolean)
	chezSoi = oui
	appliquer()
end
-- Le jeu se découvre petit à petit : un nouveau joueur ne voit que ce qui lui sert.
function Interface.debut(etape: number)
	if debut ~= etape then
		debut = etape
		appliquer()
	end
end
appliquer()
-- Petits mouvements permanents : les arcs-en-ciel se balancent lentement, la flèche du guide flotte.
function Interface.animer(t: number)
	for _, a in arcs do
		if a.quand.Visible and (jeu.Visible or not a.quand:IsDescendantOf(jeu)) then
			a.g.Rotation = a.tour + math.sin(t * 0.5) * a.balance
		end
	end
	if montree then
		local q = fleches[montree]
		local d = math.abs(math.sin(t * 3)) * 12
		q.f.Position = px(q.x + (if q.droite then d else 0), q.y - (if q.droite then 0 else d))
	end
end

---------------------------------------------------------------- petits textes qui s'envolent (« +10 »)
function Interface.envoler(contenu: string, couleur: Color3, x: number, y: number, icone: string?)
	local f = creer("Frame", { AnchorPoint = V2(0.5, 0.5), Position = part(x, y), Size = px(190, 40), BackgroundTransparency = 1, ZIndex = 8 }, racine)
	creer("UIScale", { Scale = base }, f)
	if icone then
		Interface.icone(icone, { Size = px(36, 36), Position = px(20, 2) }, f)
	end
	if icone == "argent" then
		Sons.jouer("pieces")
	end
	local t = texte({ Size = px(130, 40), Position = px(if icone then 60 else 30, 0), Text = contenu, TextColor3 = couleur, TextXAlignment = if icone then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center }, f, 3)
	TweenService:Create(f, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = part(x + (math.random() - 0.5) * 0.03, y - 0.08) }):Play()
	task.delay(0.45, function()
		vers(t, 0.25, Enum.EasingStyle.Quad, { TextTransparency = 1 })
		vers(t:FindFirstChildOfClass("UIStroke"), 0.2, Enum.EasingStyle.Quad, { Transparency = 1 })
		task.wait(0.25)
		f:Destroy()
	end)
end

-- Bulle de BD au-dessus d'une pièce. Rend une fonction : bulle(texte) l'ouvre, bulle(nil) la ferme.
function Interface.bulle(piece: BasePart, haut: number, parent: Instance): (string?) -> ()
	local g = creer("BillboardGui", { Name = "Bulle", Size = part(9, 2.1), SizeOffset = V2(0, 0.5), StudsOffsetWorldSpace = Vector3.new(0, haut, 0), MaxDistance = 75, LightInfluence = 0, Adornee = piece, Enabled = false }, parent)
	local f = creer("Frame", { AnchorPoint = V2(0.5, 1), Position = part(0.5, 0.92), Size = part(0.96, 0.8), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, g)
	creer("UICorner", { CornerRadius = UDim.new(0.35, 0) }, f)
	creer("UIStroke", { Color = K.noir, Thickness = 3 }, f)
	local e = creer("UIScale", { Scale = 1 }, f)
	local t = creer("TextLabel", { BackgroundTransparency = 1, Position = part(0.05, 0.1), Size = part(0.9, 0.8), Font = Interface.POLICE, TextScaled = true, TextWrapped = true, TextColor3 = K.noir, Text = "" }, f)
	return function(contenu)
		g.Enabled = contenu ~= nil
		if contenu then
			t.Text = contenu
			e.Scale = 0.92
			TweenService:Create(e, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end
end

-- Grande annonce courte au milieu du haut. Plusieurs annonces passent l'une après l'autre.
local annonceLibre = 0
local function montrerAnnonce(contenu: string, couleur: Color3)
	Sons.jouer("ding")
	local f = creer("Frame", { Name = "Annonce", AnchorPoint = CENTRE, Position = part(0.5, 0.29), Size = px(760, 60), BackgroundTransparency = 1, ZIndex = 9 }, racine)
	local e = creer("UIScale", { Scale = base * 0.92 }, f)
	local t = texte({ Size = part(1, 1), Text = contenu, TextColor3 = BLANC, ZIndex = 9 }, f, 5.5)
	creer("UIGradient", { Rotation = 90, Color = ColorSequence.new(couleur:Lerp(BLANC, 0.45), couleur) }, t)
	vers(e, 0.3, Enum.EasingStyle.Quad, { Scale = base })
	t.TextTransparency = 1
	vers(t, 0.3, Enum.EasingStyle.Quad, { TextTransparency = 0 })
	task.delay(1.8, function()
		vers(t, 0.25, Enum.EasingStyle.Quad, { TextTransparency = 1 })
		vers(t:FindFirstChildOfClass("UIStroke"), 0.2, Enum.EasingStyle.Quad, { Transparency = 1 })
		task.wait(0.25)
		f:Destroy()
	end)
end
function Interface.annoncer(contenu: string, couleur: Color3)
	local attente = math.max(0, annonceLibre - os.clock())
	annonceLibre = os.clock() + attente + 2
	if attente > 0 then
		task.delay(attente, montrerAnnonce, contenu, couleur)
	else
		montrerAnnonce(contenu, couleur)
	end
end

-- Message d'installation, visible seulement dans Studio.
function Interface.alerte(message: string)
	local f = cadre({ AnchorPoint = V2(0.5, 0), Position = UDim2.new(0.5, 0, 1, -300), Size = px(620, 84), BackgroundColor3 = K.rouge, ZIndex = 9 }, racine, 12, 4)
	grandir(f)
	texte({ Size = UDim2.new(1, -24, 1, -16), Position = px(12, 8), Text = message, TextWrapped = true }, f)
end

return Interface
