-- Interface façon planche de manga : cases blanches, traits noirs, un seul rouge.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Config = require(Partage.Config)
local Economie = require(Partage.Economie)
local C = Config.COULEURS

local Interface = { surAmelioration = nil, surAppui = nil, surRelache = nil, surMonMur = nil }

local ecran = Instance.new("ScreenGui")
ecran.Name = "Interface"
ecran.ResetOnSpawn = false
ecran.IgnoreGuiInset = false
ecran.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ecran.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local function creer(classe: string, props, parent: Instance)
	local o = Instance.new(classe)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local function case(props, parent)
	props.BackgroundColor3 = props.BackgroundColor3 or C.papier
	props.BorderSizePixel = 0
	local f = creer(props.Classe or "Frame", (function()
		props.Classe = nil
		return props
	end)(), parent)
	creer("UIStroke", { Thickness = 4, Color = C.encre, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Miter }, f)
	return f
end

local function texte(props, parent): TextLabel
	props.BackgroundTransparency = 1
	props.Font = Enum.Font.Bangers
	props.TextScaled = true
	props.TextColor3 = props.TextColor3 or C.encre
	return creer("TextLabel", props, parent)
end

-- Tout grandit ou rétrécit avec l'écran.
local racine = creer("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, ecran)
local echelles = {}
local function redimensionnable(f: GuiObject)
	table.insert(echelles, creer("UIScale", {}, f))
end
local function ajuster()
	local t = ecran.AbsoluteSize
	local s = math.clamp(math.min(t.X / 1280, t.Y / 720), 0.5, 1.5)
	for _, e in echelles do
		e.Scale = s
	end
end

---------------------------------------------------------------- mur (haut)
local haut = case({ Name = "Mur", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(460, 78), Rotation = -1 }, racine)
redimensionnable(haut)
local nomMur = texte({ Size = UDim2.new(1, -20, 0, 40), Position = UDim2.fromOffset(10, 2), Text = "..." }, haut)
local fondPV = creer("Frame", { Size = UDim2.new(1, -24, 0, 22), Position = UDim2.fromOffset(12, 46), BackgroundColor3 = C.encre, BorderSizePixel = 0 }, haut)
local barrePV = creer("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.rouge, BorderSizePixel = 0 }, fondPV)
local textePV = texte({ Size = UDim2.fromScale(1, 1), TextColor3 = C.papier, Text = "", ZIndex = 3 }, fondPV)

---------------------------------------------------------------- compteurs (gauche)
local gauche = case({ Name = "Compteurs", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.42, 0), Size = UDim2.fromOffset(190, 118), Rotation = 1 }, racine)
redimensionnable(gauche)
local tPieces = texte({ Size = UDim2.new(1, -20, 0, 46), Position = UDim2.fromOffset(10, 6), Text = "0", TextXAlignment = Enum.TextXAlignment.Left }, gauche)
local tMurs = texte({ Size = UDim2.new(1, -20, 0, 30), Position = UDim2.fromOffset(10, 52), Text = "", TextXAlignment = Enum.TextXAlignment.Left }, gauche)
local tNiveau = texte({ Size = UDim2.new(1, -20, 0, 26), Position = UDim2.fromOffset(10, 84), Text = "", TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.rouge }, gauche)

---------------------------------------------------------------- combo (droite)
local tCombo = texte({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -30, 0.32, 0), Size = UDim2.fromOffset(230, 80), Rotation = -8, Text = "", TextColor3 = C.rouge }, racine)
creer("UIStroke", { Thickness = 4, Color = C.encre }, tCombo)
redimensionnable(tCombo)

---------------------------------------------------------------- jauge (centre bas)
local jauge = case({ Name = "Jauge", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -110), Size = UDim2.fromOffset(420, 34), Visible = false }, racine)
redimensionnable(jauge)
local remplissage = creer("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.encre, BorderSizePixel = 0 }, jauge)
creer("Frame", { Size = UDim2.fromScale(1 - Config.SEUIL_PARFAIT, 1), Position = UDim2.fromScale(Config.SEUIL_PARFAIT, 0), BackgroundColor3 = C.rouge, BorderSizePixel = 0, ZIndex = 0 }, jauge)
local curseur = creer("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(0, 10, 1, 22), BackgroundColor3 = C.jaune, BorderSizePixel = 0, ZIndex = 3 }, jauge)
creer("UIStroke", { Thickness = 3, Color = C.encre }, curseur)

---------------------------------------------------------------- consigne
local consigne = texte({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -64), Size = UDim2.fromOffset(620, 34), Text = "" }, racine)
creer("UIStroke", { Thickness = 3, Color = C.papier }, consigne)
redimensionnable(consigne)

---------------------------------------------------------------- bouton force
local bForce = case({ Classe = "TextButton", Name = "Force", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0.5, -110, 1, -8), Size = UDim2.fromOffset(220, 50), Text = "", AutoButtonColor = true, BackgroundColor3 = C.papier }, racine)
redimensionnable(bForce)
local tForce = texte({ Size = UDim2.new(1, -12, 1, -8), Position = UDim2.fromOffset(6, 4), Text = "" }, bForce)
bForce.Activated:Connect(function()
	if Interface.surAmelioration then
		Interface.surAmelioration()
	end
end)

---------------------------------------------------------------- bouton tactile
local bPoing = case({ Classe = "TextButton", Name = "Frapper", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -130), Size = UDim2.fromOffset(170, 170), Text = "FRAPPE", Font = Enum.Font.Bangers, TextScaled = true, TextColor3 = C.papier, BackgroundColor3 = C.rouge, Visible = UserInputService.TouchEnabled }, racine)
creer("UICorner", { CornerRadius = UDim.new(1, 0) }, bPoing)
creer("UIPadding", { PaddingLeft = UDim.new(0.12, 0), PaddingRight = UDim.new(0.12, 0) }, bPoing)
redimensionnable(bPoing)
bPoing.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.Touch and Interface.surAppui then
		Interface.surAppui()
	end
end)
bPoing.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.Touch and Interface.surRelache then
		Interface.surRelache()
	end
end)

---------------------------------------------------------------- bouton « mon mur »
local bMur = case({ Classe = "TextButton", Name = "MonMur", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(250, 56), Text = "", BackgroundColor3 = C.rouge, Rotation = -1, Visible = false }, racine)
redimensionnable(bMur)
texte({ Size = UDim2.new(1, -16, 1, -12), Position = UDim2.fromOffset(8, 6), Text = "ALLER À MON MUR", TextColor3 = C.papier }, bMur)
bMur.Activated:Connect(function()
	if Interface.surMonMur then
		Interface.surMonMur()
	end
end)

---------------------------------------------------------------- boutique
local panneau = case({ Name = "Boutique", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(460, 330), Visible = false, ZIndex = 10 }, racine)
redimensionnable(panneau)
local titre = creer("Frame", { Size = UDim2.new(1, 0, 0, 62), BackgroundColor3 = C.rouge, BorderSizePixel = 0 }, panneau)
texte({ Size = UDim2.new(1, -90, 1, -14), Position = UDim2.fromOffset(18, 7), Text = "BUREAU DE CHANGE", TextColor3 = C.papier, TextXAlignment = Enum.TextXAlignment.Left }, titre)
local bFermer = case({ Classe = "TextButton", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(42, 42), Text = "X", Font = Enum.Font.Bangers, TextScaled = true, TextColor3 = C.encre }, titre)
local tBourse = texte({ Size = UDim2.new(1, -36, 0, 40), Position = UDim2.fromOffset(18, 74), Text = "", TextXAlignment = Enum.TextXAlignment.Left }, panneau)
local bUn = case({ Classe = "TextButton", Position = UDim2.fromOffset(18, 130), Size = UDim2.new(1, -36, 0, 74), Text = "" }, panneau)
local tUn = texte({ Size = UDim2.new(1, -24, 1, -22), Position = UDim2.fromOffset(12, 11), Text = "" }, bUn)
local bDix = case({ Classe = "TextButton", Position = UDim2.fromOffset(18, 226), Size = UDim2.new(1, -36, 0, 74), Text = "" }, panneau)
local tDix = texte({ Size = UDim2.new(1, -24, 1, -22), Position = UDim2.fromOffset(12, 11), Text = "" }, bDix)
bFermer.Activated:Connect(function()
	panneau.Visible = false
end)
for b, n in { [bUn] = 1, [bDix] = 10 } do
	b.Activated:Connect(function()
		if Interface.surAmelioration then
			Interface.surAmelioration(n)
		end
	end)
end

function Interface.boutique(ouverte: boolean)
	panneau.Visible = ouverte
end

-- Message d'installation, visible seulement dans Studio.
function Interface.alerte(message: string)
	local f = case({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 104), Size = UDim2.fromOffset(620, 84), BackgroundColor3 = C.jaune, ZIndex = 9 }, racine)
	redimensionnable(f)
	texte({ Size = UDim2.new(1, -24, 1, -16), Position = UDim2.fromOffset(12, 8), Text = message, TextWrapped = true }, f)
	ajuster()
end

function Interface.devantMur(oui: boolean)
	haut.Visible = oui
	bMur.Visible = not oui
	bPoing.Visible = oui and UserInputService.TouchEnabled
end

ajuster()
ecran:GetPropertyChangedSignal("AbsoluteSize"):Connect(ajuster)

---------------------------------------------------------------- mises à jour
function Interface.mur(nom: string, pv: number, pvMax: number)
	nomMur.Text = nom
	textePV.Text = Economie.format(math.ceil(pv)) .. " / " .. Economie.format(pvMax)
	TweenService:Create(barrePV, TweenInfo.new(0.15), { Size = UDim2.fromScale(math.clamp(pv / math.max(pvMax, 1), 0, 1), 1) }):Play()
end

function Interface.stats(pieces: number, murs: number, niveau: number)
	tPieces.Text = Economie.format(pieces) .. " PIÈCES"
	tMurs.Text = Economie.format(murs) .. if murs > 1 then " MURS CASSÉS" else " MUR CASSÉ"
	tNiveau.Text = "FORCE " .. Economie.format(Economie.force(niveau))
	local cout = Economie.cout(niveau)
	tForce.Text = "+ FORCE : " .. Economie.format(cout) .. " PIÈCES"
	bForce.BackgroundColor3 = if pieces >= cout then C.jaune else C.papier
	tForce.TextTransparency = if pieces >= cout then 0 else 0.5
	tBourse.Text = "TU AS " .. Economie.format(pieces) .. " PIÈCES"
	local n, prix = Economie.achat(niveau, pieces, 10)
	tUn.Text = "FORCE +1 : " .. Economie.format(cout) .. " PIÈCES"
	tDix.Text = if n > 1 then "FORCE +" .. n .. " : " .. Economie.format(prix) .. " PIÈCES" else "FORCE +10 : PAS ASSEZ DE PIÈCES"
	bUn.BackgroundColor3 = if n >= 1 then C.jaune else C.papier
	bDix.BackgroundColor3 = if n > 1 then C.jaune else C.papier
end

function Interface.combo(n: number)
	tCombo.Text = if n >= 2 then "COMBO x" .. n else ""
	if n >= 2 then
		tCombo.Rotation = -14
		TweenService:Create(tCombo, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Rotation = -8 }):Play()
	end
end

function Interface.jauge(valeur: number?)
	jauge.Visible = valeur ~= nil
	if valeur then
		remplissage.Size = UDim2.fromScale(valeur, 1)
		curseur.Position = UDim2.fromScale(valeur, 0.5)
		curseur.BackgroundColor3 = if valeur >= Config.SEUIL_PARFAIT then C.papier else C.jaune
	end
end

function Interface.consigne(t: string)
	consigne.Text = t
end

return Interface
