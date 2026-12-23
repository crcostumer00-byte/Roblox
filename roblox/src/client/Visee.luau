-- La lunette : fond noir, cercle, croix fine qui suit le curseur, cible qui se déplace.
-- À gauche, la barre rouge montre en direct jusqu'où l'onde irait. Plus la croix est au centre, plus elle va loin.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Biomes = require(Partage.Biomes)
local Config = require(Partage.Config)
local Economie = require(Partage.Economie)
local Interface = require(script.Parent.Interface)
local K = Interface.COULEURS
local creer, cadre, texte = Interface.creer, Interface.cadre, Interface.texte
local px, part = UDim2.fromOffset, UDim2.fromScale

local RAYON = 0.42 -- rayon de la lunette, en part de la hauteur d'écran
local RANGEES = 72
local NB = #Biomes.liste

local Visee = { surAnnuler = nil }

local ecran = creer("ScreenGui", { Name = "Lunette", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 4, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Players.LocalPlayer:WaitForChild("PlayerGui"))

---------------------------------------------------------------- le noir autour du cercle : deux bandes par rangée
local bandes = {}
for i = 1, RANGEES do
	bandes[i] = {
		creer("Frame", { BorderSizePixel = 0, BackgroundColor3 = Color3.new(0, 0, 0) }, ecran),
		creer("Frame", { BorderSizePixel = 0, BackgroundColor3 = Color3.new(0, 0, 0) }, ecran),
	}
end
local zone = creer("Frame", { Name = "Zone", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = part(0.5, 0.5) }, ecran)
-- l'anneau épais recouvre les marches des bandes
local anneau = cadre({ Name = "Anneau", AnchorPoint = Vector2.new(0.5, 0.5), Position = part(0.5, 0.5), Size = part(0.968, 0.968), BackgroundTransparency = 1, ZIndex = 5 }, zone, 0.5, 24)
anneau.UIStroke.Color = Color3.fromRGB(14, 12, 18)
cadre({ AnchorPoint = Vector2.new(0.5, 0.5), Position = part(0.5, 0.5), Size = part(0.968, 0.968), BackgroundTransparency = 1, ZIndex = 6 }, zone, 0.5, 2).UIStroke.Color = Color3.fromRGB(92, 88, 108)

---------------------------------------------------------------- la cible. Tailles en part du diamètre de la lunette
local D = Config.RAYON_CIBLE / RAYON -- diamètre de la zone utile
local cible = creer("Frame", { Name = "Cible", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = part(D, D), ZIndex = 2 }, zone)
for i, r in { { 1, K.rouge }, { 1 - Config.BIEN, K.blanc }, { 1 - Config.SUPER, K.rouge }, { (1 - Config.PARFAIT) * 1.35, K.jaune } } do
	cadre({ AnchorPoint = Vector2.new(0.5, 0.5), Position = part(0.5, 0.5), Size = part(r[1], r[1]), BackgroundColor3 = r[2], BackgroundTransparency = if i < 4 then 0.22 else 0 }, cible, 0.5, if i == 1 then 4 else 2)
end

---------------------------------------------------------------- la croix : traits fins d'un bord à l'autre, épais près du bord
local croix = creer("Frame", { Name = "Croix", BackgroundTransparency = 1, Size = part(1, 1), ZIndex = 3 }, zone)
local function trait(props)
	props.BorderSizePixel = 0
	props.BackgroundColor3 = K.noir
	return creer("Frame", props, croix)
end
local vertical, horizontal = {}, {}
for _, epais in { 2, 6 } do
	for cote = -1, 1, 2 do
		table.insert(vertical, { f = trait({ AnchorPoint = Vector2.new(0.5, if cote < 0 then 0 else 1) }), cote = cote, epais = epais })
		table.insert(horizontal, { f = trait({ AnchorPoint = Vector2.new(if cote < 0 then 0 else 1, 0.5) }), cote = cote, epais = epais })
	end
end
local pointCroix = cadre({ AnchorPoint = Vector2.new(0.5, 0.5), Size = px(9, 9), BackgroundColor3 = K.rouge, ZIndex = 4 }, zone, 0.5, 2)

---------------------------------------------------------------- textes et barre de portée
local haut = creer("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = px(820, 44), ZIndex = 8 }, ecran)
Interface.redimensionnable(haut)
local consigne = texte({ Name = "Consigne", Size = part(1, 1), Text = "" }, haut, 4)

local gauche = creer("Frame", { Name = "BarrePortee", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 24, 0.5, 0), Size = px(290, 470), ZIndex = 8 }, ecran)
Interface.redimensionnable(gauche)
local HAUT = 400
texte({ Size = px(130, 24), Position = px(0, 0), Text = "PORTÉE", TextXAlignment = Enum.TextXAlignment.Left }, gauche, 2.5)
local tube = cadre({ Position = px(8, 34), Size = px(34, HAUT), BackgroundColor3 = K.fond }, gauche, 10, 4)
local plein = cadre({ AnchorPoint = Vector2.new(0, 1), Position = part(0, 1), Size = part(1, 0), BackgroundColor3 = K.rouge }, tube, 10)
for i = 1, NB do -- pastille de couleur et trait par biome
	if i > 1 then
		creer("Frame", { BorderSizePixel = 0, BackgroundColor3 = K.noir, Position = part(0, 1 - (i - 1) / NB), Size = UDim2.new(1, 0, 0, 3), ZIndex = 3 }, tube)
	end
	cadre({ Position = UDim2.new(1, 9, 1 - (i - 0.5) / NB, -7), Size = px(14, 14), BackgroundColor3 = Biomes.liste[i].sol }, tube, 0.5, 2)
end
local repere = creer("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = part(0, 1), Size = px(240, 46), ZIndex = 4 }, tube)
cadre({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -7, 0.5, 0), Size = px(48, 10), BackgroundColor3 = K.blanc }, repere, 5, 3)
local tBiome = texte({ Position = px(68, 0), Size = px(200, 25), Text = "", TextXAlignment = Enum.TextXAlignment.Left }, repere, 2.5)
local tPortee = texte({ Position = px(68, 25), Size = px(200, 20), Text = "", TextColor3 = K.portee, TextXAlignment = Enum.TextXAlignment.Left }, repere, 2.5)

local annuler = creer("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -22, 1, -20), Size = px(180, 44), ZIndex = 8 }, ecran)
Interface.redimensionnable(annuler)
local bAnnuler = Interface.bouton({ Name = "Annuler", Size = px(44, 44) }, annuler, K.fond2, if UserInputService.TouchEnabled then "X" else "S")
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
local calculer: ((number) -> number)? = nil

local function dessiner()
	local taille = ecran.AbsoluteSize
	h = taille.Y
	local r = RAYON * h
	zone.Size = px(2 * r, 2 * r)
	for i, b in bandes do
		local y0, y1 = math.floor((i - 1) * h / RANGEES), math.floor(i * h / RANGEES)
		local y = (y0 + y1) / 2 - h / 2
		local demi = if math.abs(y) < r then math.sqrt(r * r - y * y) else 0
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
	pointCroix.Position = part(x, y)
	-- les traits s'arrêtent au bord du cercle
	local dy = math.sqrt(math.max(0, 0.25 - (x - 0.5) ^ 2))
	local dx = math.sqrt(math.max(0, 0.25 - (y - 0.5) ^ 2))
	for _, v in vertical do
		local bord = 0.5 + v.cote * dy
		local long = math.max(0, v.cote * (bord - y)) * (if v.epais > 2 then 0.45 else 1)
		v.f.Position, v.f.Size = part(x, bord), UDim2.new(0, v.epais, long, 0)
	end
	for _, v in horizontal do
		local bord = 0.5 + v.cote * dx
		local long = math.max(0, v.cote * (bord - x)) * (if v.epais > 2 then 0.45 else 1)
		v.f.Position, v.f.Size = part(bord, y), UDim2.new(long, 0, 0, v.epais)
	end
end

function Visee.precision(): number
	return Economie.precision((curseur - but).Magnitude)
end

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
	curseur = vise + Vector2.new(math.sin(t * 23), math.sin(t * 31)) * math.clamp((t - 4) * 0.006, 0, 0.03)
	but = chemin(t)
	cible.Position = part(0.5 + but.X / (2 * RAYON), 0.5 + but.Y / (2 * RAYON))
	placerCroix()
	local p = Visee.precision()
	if calculer then
		local portee = calculer(p)
		local biome, avancee = Biomes.position(portee)
		local niveau = (biome - 1 + avancee) / NB
		plein.Size = part(1, niveau)
		repere.Position = part(0, 1 - niveau)
		tBiome.Text, tBiome.TextColor3 = Economie.majuscules(Biomes.liste[biome].nom), Biomes.liste[biome].sol:Lerp(K.blanc, 0.45)
		tPortee.Text = Economie.format(portee)
	end
	pointCroix.BackgroundColor3 = if p >= Config.PARFAIT then K.jaune else K.rouge
end
Visee.avancer = avancer

-- Caméra dans la lunette : dans l'axe du couloir, elle penche un peu vers le curseur.
function Visee.camera(): (CFrame, number)
	return base * CFrame.new(0, 7, -4) * CFrame.Angles(math.rad(-3.5) - curseur.Y * 0.12, -curseur.X * 0.16, 0), 40
end

local suivi: RBXScriptConnection? = nil
-- calcul : précision -> portée du coup, pour la barre de gauche.
function Visee.ouvrir(repereTorii: CFrame, touche: InputObject?, calcul: (number) -> number)
	base, calculer = repereTorii, calcul
	t, graine = 0, math.random() * 6
	baton = Vector2.zero
	vise = Vector2.zero
	doigt = touche
	if touche then
		dernierDoigt = Vector2.new(touche.Position.X, touche.Position.Y)
	end
	consigne.Text = if touche then "GLISSE LE DOIGT, RELÂCHE AU CENTRE" else "RELÂCHE QUAND LA CROIX EST AU CENTRE"
	dessiner()
	avancer(0)
	ecran.Enabled = true
	UserInputService.MouseIconEnabled = false
	suivi = RunService.RenderStepped:Connect(avancer)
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
