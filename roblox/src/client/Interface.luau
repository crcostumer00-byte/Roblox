-- Interface : gros textes ronds à contour noir, boutons colorés, fenêtres sombres à en-tête vif.
-- Ce fichier contient la boîte à outils (textes, boutons, icônes, fenêtres) et l'affichage permanent.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Config = require(Partage.Config)
local Economie = require(Partage.Economie)
local Objets = require(Partage.Objets)

local rgb = Color3.fromRGB
local NOIR, BLANC = rgb(16, 12, 22), Color3.new(1, 1, 1)
local V2 = Vector2.new
local px, part = UDim2.fromOffset, UDim2.fromScale

local Interface = {
	surAppui = nil, surRelache = nil, surQuitter = nil, surRetour = nil, surAttaque = nil,
	COULEURS = {
		noir = NOIR, blanc = BLANC, fond = rgb(38, 36, 48), fond2 = rgb(56, 54, 70),
		vert = rgb(104, 214, 60), rouge = rgb(240, 66, 62), bleu = rgb(66, 160, 250), violet = rgb(156, 82, 240),
		orange = rgb(255, 156, 36), jaune = rgb(255, 212, 60), gris = rgb(150, 152, 168), argent = rgb(134, 240, 82), portee = rgb(255, 96, 78), cristal = rgb(110, 214, 255),
	},
}
local K = Interface.COULEURS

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
		creer("UICorner", { CornerRadius = if rayon < 1 then UDim.new(rayon, 0) else UDim.new(0, rayon) }, f)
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
	props.Font = Enum.Font.FredokaOne
	props.TextScaled = true
	props.TextColor3 = props.TextColor3 or BLANC
	local t = creer("TextLabel", props, parent)
	if epaisseur ~= 0 then
		trait(t, epaisseur or 2.5)
	end
	return t
end
Interface.texte = texte

local function reflet(o: Instance) -- dégradé clair vers foncé
	creer("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), rgb(196, 190, 206)) }, o)
end

-- Bouton coloré. Renvoie le bouton et son texte.
function Interface.bouton(props, parent, couleur: Color3, legende: string): (TextButton, TextLabel)
	props.Classe = "TextButton"
	props.Text = ""
	props.AutoButtonColor = true
	props.BackgroundColor3 = couleur
	local b = cadre(props, parent, 9, 3)
	reflet(b)
	local t = texte({ Name = "Texte", Size = UDim2.new(1, -12, 0.72, 0), Position = part(0.5, 0.5), AnchorPoint = V2(0.5, 0.5), Text = legende }, b)
	return b, t
end

---------------------------------------------------------------- boutons penchés de la boutique
-- Parallélogramme arrondi dessiné ligne par ligne : contour noir, tranche foncée en bas, dégradé, trame de points et
-- deux reflets en biais. Au survol il grossit, l'icône penche et une lumière traverse le texte ; il rétrécit à l'appui.
-- Changer BackgroundColor3 du bouton le repeint. Options : icone, cote ("haut" ou "gauche"), penchant, tranche.
local LIGNE, BORD = 1, 3
local function ligne(parent, x: number, y: number, l: number, h: number, couleur: Color3, z: number)
	return creer("Frame", { BorderSizePixel = 0, Position = px(x, y), Size = px(l, h), BackgroundColor3 = couleur, ZIndex = z }, parent)
end
local function creux(y: number, h: number, r: number): number -- retrait du coin arrondi à la hauteur y
	local d = math.min(y, h - y)
	return if d >= r then 0 else r - math.sqrt(math.max(0, r * r - (r - d) ^ 2))
end
function Interface.penche(props, parent, couleur: Color3, legende: string, options): (TextButton, TextLabel)
	options = options or {}
	local l, h = props.Size.X.Offset, props.Size.Y.Offset
	local biais, tranche, r = options.penchant or math.min(16, h * 0.24), options.tranche or math.max(4, h * 0.08), math.min(8, h * 0.17)
	props.Text, props.AutoButtonColor, props.BackgroundTransparency, props.BackgroundColor3 = "", false, 1, couleur
	local b = creer("TextButton", props, parent)
	local f = creer("Frame", { Name = "Forme", AnchorPoint = V2(0.5, 0.5), Position = part(0.5, 0.5), Size = px(l, h), BackgroundTransparency = 1 }, b)
	local taille = creer("UIScale", {}, f)
	local function gauche(y: number): number
		return biais * (1 - y / h)
	end
	local L, H = l - biais, h + BORD * 2
	for y = 0, H - LIGNE, LIGNE do
		local c = creux(y + 0.5, H, r + BORD)
		ligne(f, gauche(y - BORD + 0.5) - BORD + c, y - BORD, L + BORD * 2 - c * 2, LIGNE + 0.5, NOIR, 1)
	end
	local rangs = {}
	for y = 0, h - LIGNE, LIGNE do
		local c = creux(y + 0.5, h, r)
		rangs[#rangs + 1] = { y = y, fond = y >= h - tranche, o = ligne(f, gauche(y + 0.5) + c, y, L - c * 2, LIGNE + (if y < h - LIGNE then 0.5 else 0), BLANC, 2) }
	end
	for _, g in rangs do
		g.degrade = if g.fond then nil else creer("UIGradient", {}, g.o)
	end
	for i = 0, 3 do -- trame de points, de plus en plus fine
		for k = 0, math.floor(l / 26) do
			local t = (h * 0.085) * (1 - i * 0.17) * (1 - k * 26 / l * 0.55)
			local y = h * 0.12 + i * h * 0.13
			creer("UICorner", { CornerRadius = UDim.new(0.5, 0) }, creer("Frame", { BorderSizePixel = 0, AnchorPoint = V2(0.5, 0.5), Position = px(gauche(y) + 9 + k * h * 0.15 + (i % 2) * h * 0.075, y), Size = px(t, t), BackgroundColor3 = BLANC, BackgroundTransparency = 0.45 + i * 0.1 + k * 0.05, ZIndex = 3, Visible = k * h * 0.15 < L * 0.6 and 0.45 + i * 0.1 + k * 0.05 < 0.95 }, f))
		end
	end
	local function peindre()
		local c = b.BackgroundColor3
		for _, g in rangs do
			local u = g.y / h
			if g.fond then
				g.o.BackgroundColor3 = c:Lerp(NOIR, 0.45)
				continue
			end
			local corps = if g.y < 2.5 then c:Lerp(BLANC, 0.85) else c:Lerp(BLANC, 0.42 * (1 - u) ^ 1.3):Lerp(NOIR, 0.1 * u)
			local clair, bord = corps:Lerp(BLANC, 0.4 * (1 - u * 0.7)), corps:Lerp(BLANC, 0.6 * (1 - u))
			local x = 0.5 + u * 0.12
			local function cle(t, q)
				return ColorSequenceKeypoint.new(t, q)
			end
			g.degrade.Color = ColorSequence.new({
				cle(0, bord), cle(2.5 / L, bord), cle(4 / L, corps), cle(x, corps), cle(x + 0.02, clair), cle(x + 0.13, clair), cle(x + 0.15, corps),
				cle(x + 0.19, corps), cle(x + 0.2, clair), cle(x + 0.24, clair), cle(x + 0.25, corps), cle(1 - 4 / L, corps), cle(1 - 2.5 / L, bord), cle(1, bord),
			})
		end
	end
	peindre()
	b:GetPropertyChangedSignal("BackgroundColor3"):Connect(peindre)

	local icone, t
	local haut = options.cote ~= "gauche"
	if options.icone then
		local c = if haut then h * 0.74 else h * 0.86
		icone = Interface.icone(options.icone, { AnchorPoint = V2(0.5, 0.5), Position = if haut then px(l / 2, h * 0.37) else px(biais * 0.5 + 8 + c / 2, h * 0.46), Size = px(c, c), ZIndex = 4 }, f)
	end
	local props = { Name = "Texte", ZIndex = 5, Text = legende, AnchorPoint = V2(0.5, 0.5) }
	if options.icone and haut then
		props.Position, props.Size = px(l / 2 - biais * 0.25, h * 0.8), px(l - 16, h * 0.32)
	elseif options.icone then
		local x = biais * 0.5 + 12 + h * 0.86
		props.Position, props.Size = px((x + l - biais * 0.6) / 2, (h - tranche) / 2), px(l - biais * 0.6 - x - 4, h * 0.56)
	else
		props.Position, props.Size = px(l / 2, (h - tranche) / 2), px(L - 12, (h - tranche) * 0.74)
	end
	t = texte(props, f, 3)
	local lueur = creer("UIGradient", { Rotation = 20, Offset = V2(-1, 0), Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, BLANC), ColorSequenceKeypoint.new(0.38, BLANC), ColorSequenceKeypoint.new(0.5, rgb(255, 206, 70)), ColorSequenceKeypoint.new(0.62, BLANC), ColorSequenceKeypoint.new(1, BLANC),
	}) }, t)

	local function vers(o, d: number, style, but)
		TweenService:Create(o, TweenInfo.new(d, style, Enum.EasingDirection.Out), but):Play()
	end
	b.MouseEnter:Connect(function()
		vers(taille, 0.22, Enum.EasingStyle.Back, { Scale = 1.08 })
		if icone then
			vers(icone, 0.25, Enum.EasingStyle.Back, { Rotation = -9 })
		end
		lueur.Offset = V2(-1, 0)
		vers(lueur, 0.6, Enum.EasingStyle.Sine, { Offset = V2(1, 0) })
	end)
	b.MouseLeave:Connect(function()
		vers(taille, 0.18, Enum.EasingStyle.Quad, { Scale = 1 })
		if icone then
			vers(icone, 0.2, Enum.EasingStyle.Quad, { Rotation = 0 })
		end
	end)
	b.MouseButton1Down:Connect(function()
		vers(taille, 0.07, Enum.EasingStyle.Quad, { Scale = 0.93 })
	end)
	b.MouseButton1Up:Connect(function()
		vers(taille, 0.2, Enum.EasingStyle.Back, { Scale = 1.04 })
	end)
	return b, t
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
	c = c or K.fond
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
		reflet(f)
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
local echelles = {}
local function ajuster()
	local t = ecran.AbsoluteSize
	local s = math.clamp(math.min(t.X / 1280, t.Y / 720), 0.5, 1.6)
	for _, e in echelles do
		e.Scale = s
	end
end
function Interface.redimensionnable(f: GuiObject)
	table.insert(echelles, creer("UIScale", {}, f))
	ajuster()
end
local grandir = Interface.redimensionnable
ecran:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajuster)
-- Réduction des fenêtres sur l'écran du joueur (CanvasPosition se compte en vrais pixels).
function Interface.echelle(): number
	return echelles[1].Scale
end

---------------------------------------------------------------- fenêtres
local etat = "libre" -- libre | visee | entrainement | cinema
local fenetres: { [string]: any } = {}

-- Fenêtre centrée : fond sombre, en-tête coloré, croix rouge. Une seule ouverte à la fois.
function Interface.fenetre(nom: string, titre: string, couleur: Color3, largeur: number, hauteur: number)
	local f = cadre({ Name = nom, AnchorPoint = V2(0.5, 0.5), Position = part(0.5, 0.5), Size = px(largeur, hauteur), BackgroundColor3 = K.fond, Visible = false, Active = true, ZIndex = 20 }, racine, 14, 4)
	grandir(f)
	local tete = cadre({ Name = "EnTete", Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = couleur }, f, 14, 3)
	reflet(tete)
	local t = texte({ Size = UDim2.new(1, -150, 0, 34), Position = px(18, 9), Text = titre, TextXAlignment = Enum.TextXAlignment.Left }, tete, 3)
	local x = Interface.bouton({ Name = "Fermer", AnchorPoint = V2(1, 0.5), Position = UDim2.new(1, -9, 0.5, 0), Size = px(38, 36) }, tete, K.rouge, "X")
	x.Activated:Connect(function()
		Interface.ouvrir(nil)
	end)
	local corps = creer("Frame", { Name = "Corps", BackgroundTransparency = 1, Position = px(14, 64), Size = UDim2.new(1, -28, 1, -78) }, f)
	fenetres[nom] = { cadre = f, corps = corps, tete = tete, titre = t, maj = nil }
	return fenetres[nom]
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
function Interface.ouvrir(nom: string?)
	for n, f in fenetres do
		f.cadre.Visible = n == nom and not f.cadre.Visible
		if f.cadre.Visible and f.maj then
			f.maj()
		end
	end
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

---------------------------------------------------------------- objectif (haut)
local haut = creer("Frame", { Name = "Haut", AnchorPoint = V2(0.5, 0), Position = UDim2.new(0.5, 0, 0, 34), Size = px(760, 120), BackgroundTransparency = 1 }, racine)
grandir(haut)
local lPortee = creer("Frame", { Name = "Portee", Size = px(760, 40), BackgroundTransparency = 1, Visible = false }, haut)
Interface.icone("portee", { Position = px(218, 0), Size = px(40, 40) }, lPortee)
local tPorteeHaut = texte({ Size = px(300, 40), Position = px(268, 0), Text = "", TextXAlignment = Enum.TextXAlignment.Left, RichText = true }, lPortee, 3)
local tObjectif = texte({ Name = "Objectif", Size = px(760, 46), Position = px(0, 0), Text = "" }, haut, 4)

function Interface.objectif(t: string)
	tObjectif.Text = t
end

---------------------------------------------------------------- menu penché à gauche
local menu = creer("Frame", { Name = "Menu", AnchorPoint = V2(0, 0.5), Position = UDim2.new(0, 32, 0.43, 0), Size = px(196, 266), BackgroundTransparency = 1 }, jeu)
grandir(menu)
local function entree(nom: string, legende: string, icone: string, couleur: Color3, position: UDim2, taille: UDim2, cote: string?)
	local b = Interface.penche({ Name = nom, Position = position, Size = taille }, menu, couleur, legende, { icone = icone, cote = cote, penchant = taille.Y.Offset * 0.2 })
	local pastille = cadre({ AnchorPoint = V2(0.5, 0.5), Position = UDim2.new(1, -4, 0, 4), Size = px(26, 26), BackgroundColor3 = K.jaune, Visible = false, Rotation = 8, ZIndex = 8 }, b, 6, 3)
	texte({ Size = part(1, 0.9), Position = part(0, 0.05), Text = "!", ZIndex = 9 }, pastille, 2.5)
	return b, pastille
end
local bBoutique, pBoutique = entree("BoutonBoutique", "Boutique", "boutique", K.rouge, px(12, 0), px(184, 72), "gauche")
bBoutique.Activated:Connect(function()
	Interface.ouvrir("Boutique")
end)
local bIndex, pIndex = entree("BoutonIndex", "Index", "index", K.bleu, px(0, 84), px(94, 86))
bIndex.Activated:Connect(function()
	Interface.ouvrir("Index")
end)
Interface.boutonCreatures = entree("BoutonCreatures", "Créatures", "patte", K.orange, px(93, 84), px(94, 86))
local bQuetes, pQuetes = entree("BoutonQuetes", "Quêtes", "quete", K.violet, px(-18, 178), px(94, 86))
bQuetes.Activated:Connect(function()
	Interface.ouvrir("Quetes")
end)
local bClassement = entree("BoutonClassement", "Top", "coupe", K.vert, px(75, 178), px(94, 86))
bClassement.Activated:Connect(function()
	Interface.ouvrir("Classement")
end)
function Interface.pastilles(boutique: boolean, index: boolean, quetes: boolean)
	pBoutique.Visible, pIndex.Visible, pQuetes.Visible = boutique, index, quetes
end

---------------------------------------------------------------- compteurs (bas gauche)
local bas = creer("Frame", { Name = "Compteurs", AnchorPoint = V2(0, 1), Position = UDim2.new(0, 22, 1, -16), Size = px(280, 104), BackgroundTransparency = 1 }, jeu)
grandir(bas)
local compteurs = {}
for i, c in { { "cristal", K.cristal }, { "portee", K.portee }, { "argent", K.argent } } do
	local y = (i - 1) * 35
	Interface.icone(c[1], { Position = px(0, y), Size = px(32, 32) }, bas)
	compteurs[c[1]] = texte({ Name = c[1], Position = px(40, y + 1), Size = px(240, 30), Text = "0", TextColor3 = c[2], TextXAlignment = Enum.TextXAlignment.Left }, bas, 3)
end

-- L'argent et la portée montent en douceur vers leur nouvelle valeur.
local affiche, cible, suite = { argent = 0, portee = 0 }, { argent = 0, portee = 0 }, { argent = "", portee = "" }
local function ecrire(nom: string)
	compteurs[nom].Text = Economie.format(affiche[nom]) .. suite[nom]
	if nom == "portee" then
		tPorteeHaut.Text = `PORTÉE : <font color="#ff604e">{Economie.format(affiche.portee)}</font>`
	end
end
function Interface.stats(argent: number, portee: number, cristaux: number, bonus: number)
	cible.argent, cible.portee = argent, portee
	suite.portee = if bonus > 1.001 then " (x" .. (string.format("%.2f", bonus):gsub("%.?0+$", "")) .. ")" else ""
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

---------------------------------------------------------------- barre des attaques (bas centre) : touches 1 à 7
local barreAttaques = creer("Frame", { Name = "Attaques", AnchorPoint = V2(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = px(7 * 58 - 6, 52), BackgroundTransparency = 1 }, jeu)
grandir(barreAttaques)
local cases = {}
for i, a in Objets.attaques do
	local f = cadre({ Classe = "TextButton", Name = a.id, Text = "", AutoButtonColor = true, Position = px((i - 1) * 58, 0), Size = px(52, 52), BackgroundColor3 = K.fond, BackgroundTransparency = 0.25 }, barreAttaques, 10, 2.5)
	local v = creer("Frame", { Size = part(1, 1), BackgroundTransparency = 1 }, f)
	local cadenas = Interface.icone("cadenas", { AnchorPoint = V2(0.5, 0.5), Position = part(0.5, 0.52), Size = px(28, 28) }, f)
	texte({ Position = px(4, 1), Size = px(14, 17), Text = tostring(i), ZIndex = 3 }, f, 2)
	cases[a.id] = { cadre = f, contenu = v, cadenas = cadenas, trait = f:FindFirstChildOfClass("UIStroke") }
	f.Activated:Connect(function()
		if Interface.surAttaque then
			Interface.surAttaque(i)
		end
	end)
end
Interface.casesAttaques = cases
function Interface.attaques(possedees: { [string]: boolean }, choisie: string)
	for id, c in cases do
		c.cadenas.Visible = not possedees[id]
		c.contenu.Visible = possedees[id] == true
		c.trait.Color = if id == choisie then BLANC else NOIR
		c.trait.Thickness = if id == choisie then 4 else 2.5
		c.cadre.BackgroundTransparency = if id == choisie then 0 else 0.35
	end
end

---------------------------------------------------------------- événement (bas droite)
local evt = creer("Frame", { Name = "Evenement", AnchorPoint = V2(1, 1), Position = UDim2.new(1, -12, 1, -10), Size = px(330, 28), BackgroundTransparency = 1 }, jeu)
grandir(evt)
local tEvt = texte({ Size = px(330, 28), Text = "", TextXAlignment = Enum.TextXAlignment.Right }, evt, 2.5)
function Interface.evenement(actif: boolean, secondes: number)
	local s = math.max(0, math.ceil(secondes))
	local temps = string.format("%d:%02d", s // 60, s % 60)
	tEvt.Text = if actif then `CHANCE x{Config.EVENEMENT_CHANCE} : {temps}` else `PLUIE D'ÉTOILES DANS {temps}`
	tEvt.TextColor3 = if actif then K.jaune else BLANC
end

---------------------------------------------------------------- gros boutons du bas
local bQuitter = Interface.penche({ Name = "Quitter", AnchorPoint = V2(0.5, 1), Position = UDim2.new(0.5, 0, 1, -24), Size = px(250, 72), Visible = false }, racine, K.rouge, "QUITTER")
grandir(bQuitter)
bQuitter.Activated:Connect(function()
	if Interface.surQuitter then
		Interface.surQuitter()
	end
end)
local bRetour = Interface.penche({ Name = "Retour", AnchorPoint = V2(0.5, 1), Position = UDim2.new(0.5, 0, 0.9, 0), Size = px(280, 56), Visible = false }, jeu, K.rouge, "RETOUR À MON TORII")
grandir(bRetour)
bRetour.Activated:Connect(function()
	if Interface.surRetour then
		Interface.surRetour()
	end
end)

-- Tactile : on garde le doigt appuyé et on le fait glisser pour viser.
local bPoing = cadre({ Classe = "TextButton", Name = "Frapper", Text = "", AutoButtonColor = false, AnchorPoint = V2(1, 1), Position = UDim2.new(1, -30, 1, -120), Size = px(130, 130), BackgroundColor3 = K.rouge, Visible = false }, racine, 0.5, 5)
grandir(bPoing)
reflet(bPoing)
Interface.icone("poing", { AnchorPoint = V2(0.5, 0.5), Position = part(0.5, 0.5), Size = part(0.62, 0.62) }, bPoing)
bPoing.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.Touch and Interface.surAppui then
		Interface.surAppui(i)
	end
end)

---------------------------------------------------------------- états de l'écran
local chezSoi = false
local function appliquer()
	jeu.Visible = etat == "libre"
	haut.Visible = etat ~= "cinema"
	haut.Position = UDim2.new(0.5, 0, 0, if etat == "libre" then 50 * echelles[1].Scale else 34) -- sous la barre du monde
	lPortee.Visible = etat == "entrainement"
	tObjectif.Position = px(0, if etat == "entrainement" then 44 else 0)
	bQuitter.Visible = etat == "entrainement"
	bPoing.Visible = UserInputService.TouchEnabled and (etat == "entrainement" or (etat == "libre" and chezSoi))
	bRetour.Visible = not chezSoi
	barreAttaques.Visible = chezSoi
end
-- libre | visee | entrainement | cinema
function Interface.etat(nom: string)
	etat = nom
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
appliquer()

---------------------------------------------------------------- petits textes qui s'envolent (« +10 »)
function Interface.envoler(contenu: string, couleur: Color3, x: number, y: number, icone: string?)
	local f = creer("Frame", { AnchorPoint = V2(0.5, 0.5), Position = part(x, y), Size = px(190, 40), BackgroundTransparency = 1, ZIndex = 8 }, racine)
	creer("UIScale", { Scale = echelles[1].Scale }, f)
	if icone then
		Interface.icone(icone, { Size = px(36, 36), Position = px(20, 2) }, f)
	end
	local t = texte({ Size = px(130, 40), Position = px(if icone then 60 else 30, 0), Text = contenu, TextColor3 = couleur, TextXAlignment = if icone then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center }, f, 3)
	TweenService:Create(f, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = part(x + (math.random() - 0.5) * 0.06, y - 0.13) }):Play()
	task.delay(0.45, function()
		TweenService:Create(t, TweenInfo.new(0.25), { TextTransparency = 1 }):Play()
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
	local t = creer("TextLabel", { BackgroundTransparency = 1, Position = part(0.05, 0.1), Size = part(0.9, 0.8), Font = Enum.Font.FredokaOne, TextScaled = true, TextWrapped = true, TextColor3 = K.noir, Text = "" }, f)
	return function(contenu)
		g.Enabled = contenu ~= nil
		if contenu then
			t.Text = contenu
			e.Scale = 0.2
			TweenService:Create(e, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end
end

-- Grande annonce courte au milieu du haut. Plusieurs annonces passent l'une après l'autre.
local annonceLibre = 0
local function montrerAnnonce(contenu: string, couleur: Color3)
	local f = creer("Frame", { Name = "Annonce", AnchorPoint = V2(0.5, 0.5), Position = part(0.5, 0.27), Size = px(560, 74), BackgroundTransparency = 1, ZIndex = 9 }, racine)
	local e = creer("UIScale", { Scale = 0.2 }, f)
	texte({ Size = part(1, 1), Text = contenu, TextColor3 = couleur }, f, 5)
	TweenService:Create(e, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = echelles[1].Scale }):Play()
	task.delay(1.8, function()
		TweenService:Create(e, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 }):Play()
		task.wait(0.2)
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
	local f = cadre({ AnchorPoint = V2(0.5, 0), Position = UDim2.new(0.5, 0, 0, 118), Size = px(620, 84), BackgroundColor3 = K.rouge, ZIndex = 9 }, racine, 12, 4)
	grandir(f)
	texte({ Size = UDim2.new(1, -24, 1, -16), Position = px(12, 8), Text = message, TextWrapped = true }, f)
end

return Interface
