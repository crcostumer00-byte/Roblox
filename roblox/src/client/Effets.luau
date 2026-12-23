-- Effets manga : images d'impact, lignes de vitesse, onomatopées, nuages de poussière, caméra.
-- Tout est dessiné par le code, aucune image à importer.
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Partage").Config)
local C = Config.COULEURS

local Effets = {}

local dossier = Instance.new("Folder")
dossier.Name = "Effets"
dossier.Parent = workspace

-- Réglage d'accessibilité de Roblox : pas de flash ni de secousse si le joueur l'a demandé.
local function calme(): boolean
	return GuiService.ReducedMotionEnabled
end

---------------------------------------------------------------- lignes de vitesse
local ecran = Instance.new("ScreenGui")
ecran.Name = "EffetsEcran"
ecran.IgnoreGuiInset = true
ecran.ResetOnSpawn = false
ecran.DisplayOrder = -5
ecran.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local NB_LIGNES = 64
local lignes = {}
local conteneur = Instance.new("Frame")
conteneur.Size = UDim2.fromScale(1, 1)
conteneur.BackgroundTransparency = 1
conteneur.Visible = false
conteneur.Parent = ecran
for i = 1, NB_LIGNES do
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.BackgroundColor3 = C.encre
	local g = Instance.new("UIGradient") -- plein au bord de l'écran, transparent vers le centre
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.35, 0.25),
		NumberSequenceKeypoint.new(1, 0),
	})
	g.Parent = f
	f.Parent = conteneur
	lignes[i] = f
end

local intensiteLignes, finLignes = 0, 0
local dernierDessin = 0
local function dessinerLignes()
	local t = ecran.AbsoluteSize
	local rayon = t.Magnitude / 2
	for i, f in lignes do
		local a = (i + math.random() * 0.9) / NB_LIGNES * math.pi * 2
		local interieur = rayon * (1 - intensiteLignes * (0.35 + math.random() * 0.3))
		local longueur = rayon * 1.1 - interieur
		local r = interieur + longueur / 2
		f.Size = UDim2.fromOffset(longueur, math.random(2, 5 + math.floor(intensiteLignes * 14)))
		f.Position = UDim2.new(0.5, math.cos(a) * r, 0.5, math.sin(a) * r)
		f.Rotation = math.deg(a)
	end
end

function Effets.lignes(intensite: number, duree: number, couleur: Color3?)
	intensiteLignes = math.clamp(intensite, 0, 1)
	finLignes = os.clock() + duree
	for _, f in lignes do
		f.BackgroundColor3 = couleur or C.encre
	end
	conteneur.Visible = intensiteLignes > 0.02
end

---------------------------------------------------------------- caméra
local secousse, champ = 0, 0
local CHAMP_NORMAL = 70
local coupe: { fin: number, cf: CFrame, vers: CFrame, debut: number }? = nil

function Effets.secouer(force: number)
	if not calme() then
		secousse = math.max(secousse, force)
	end
end

-- decalage du champ de vision : négatif = zoom, positif = effet d'explosion
function Effets.champ(decalage: number)
	champ = decalage
end

-- Plan de coupe façon anime : caméra au ras du sol, sur le côté.
function Effets.planDeCoupe(base: CFrame, duree: number)
	if calme() then
		return
	end
	local cible = (base * CFrame.new(0, 4, 2)).Position
	coupe = {
		debut = os.clock(),
		fin = os.clock() + duree,
		cf = CFrame.lookAt((base * CFrame.new(11, 1.6, 9)).Position, cible) * CFrame.Angles(0, 0, math.rad(-9)),
		vers = CFrame.lookAt((base * CFrame.new(8.5, 1.4, 8)).Position, cible) * CFrame.Angles(0, 0, math.rad(-13)),
	}
end

function Effets.finCoupe()
	coupe = nil
end

RunService:BindToRenderStep("CameraManga", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local camera = workspace.CurrentCamera
	if coupe then
		if os.clock() > coupe.fin then
			coupe = nil
		else
			local u = (os.clock() - coupe.debut) / (coupe.fin - coupe.debut)
			camera.CFrame = coupe.cf:Lerp(coupe.vers, u)
		end
	end
	if secousse > 0.01 then
		local s = secousse
		camera.CFrame *= CFrame.new((math.random() - 0.5) * s, (math.random() - 0.5) * s, 0) * CFrame.Angles(0, 0, (math.random() - 0.5) * s * 0.03)
		secousse *= math.exp(-dt * 9)
	end
	camera.FieldOfView += (CHAMP_NORMAL + champ - camera.FieldOfView) * math.min(1, dt * 18)

	local maintenant = os.clock()
	if maintenant > finLignes then
		conteneur.Visible = false
	elseif maintenant - dernierDessin > 1 / 20 then -- cadence d'anime
		dernierDessin = maintenant
		dessinerLignes()
	end
end)

---------------------------------------------------------------- image d'impact (noir et blanc)
local correction = Instance.new("ColorCorrectionEffect")
correction.Name = "Impact"
correction.Enabled = false
correction.Parent = Lighting

-- Deux images : personnage noir sur fond clair, puis l'inverse. Volontairement limité à un seul aller-retour.
function Effets.imageImpact(contours: { Highlight }, duree: number)
	if calme() then
		return
	end
	local anciens = {}
	for i, h in contours do
		anciens[i] = { h.FillColor, h.FillTransparency, h.OutlineColor }
	end
	local function image(remplissage: Color3, trait: Color3, clair: boolean)
		for _, h in contours do
			h.FillColor, h.FillTransparency, h.OutlineColor = remplissage, 0, trait
		end
		correction.Enabled = true
		correction.Saturation = -1
		correction.Contrast = 1.5
		correction.Brightness = if clair then 0.35 else -0.55
		Effets.lignes(1, duree, trait == C.encre and C.papier or C.encre)
	end
	image(C.encre, C.papier, true)
	task.wait(duree * 0.5)
	image(C.papier, C.encre, false)
	task.wait(duree * 0.5)
	correction.Enabled = false
	for i, h in contours do
		h.FillColor, h.FillTransparency, h.OutlineColor = anciens[i][1], anciens[i][2], anciens[i][3]
	end
end

---------------------------------------------------------------- textes
local function texteFlottant(position: Vector3, taille: UDim2, duree: number)
	local ancre = Instance.new("Attachment")
	ancre.Parent = workspace.Terrain
	ancre.WorldPosition = position
	local b = Instance.new("BillboardGui")
	b.Size = taille
	b.AlwaysOnTop = true
	b.LightInfluence = 0
	b.MaxDistance = 220
	b.Adornee = ancre
	b.Parent = ancre
	task.delay(duree, ancre.Destroy, ancre)
	return b
end

local function etiquette(parent: Instance, texte: string, couleur: Color3, trait: Color3, epaisseur: number): TextLabel
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.5)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.Bangers
	t.Text = texte
	t.TextScaled = true
	t.TextColor3 = couleur
	local s = Instance.new("UIStroke")
	s.Thickness = epaisseur
	s.Color = trait
	s.Parent = t
	t.Parent = parent
	return t
end

function Effets.onomatopee(texte: string, kana: string, position: Vector3, couleur: Color3, taille: number)
	local b = texteFlottant(position, UDim2.fromScale(11 * taille, 6 * taille), 1.1)
	local cadre = Instance.new("Frame")
	cadre.Size = UDim2.fromScale(1, 1)
	cadre.AnchorPoint = Vector2.new(0.5, 0.5)
	cadre.Position = UDim2.fromScale(0.5, 0.5)
	cadre.BackgroundTransparency = 1
	cadre.Rotation = math.random(-16, 16)
	cadre.Parent = b
	local grand = etiquette(cadre, texte, couleur, C.encre, 6)
	grand.Size = UDim2.fromScale(1, 0.68)
	grand.Position = UDim2.fromScale(0.5, 0.36)
	local petit = etiquette(cadre, kana, C.papier, C.encre, 4)
	petit.Size = UDim2.fromScale(0.6, 0.32)
	petit.Position = UDim2.fromScale(0.68, 0.84)
	local echelle = Instance.new("UIScale")
	echelle.Scale = 0.2
	echelle.Parent = cadre
	TweenService:Create(echelle, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(0.8, function()
		TweenService:Create(echelle, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 }):Play()
	end)
end

function Effets.degats(texte: string, position: Vector3, parfait: boolean)
	local b = texteFlottant(position, UDim2.fromScale(5, 2.2), 0.9)
	local t = etiquette(b, texte, if parfait then C.jaune else C.papier, C.encre, 3)
	TweenService:Create(b, TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffset = Vector3.new(0, 4, 0) }):Play()
	task.delay(0.55, function()
		TweenService:Create(t, TweenInfo.new(0.25), { TextTransparency = 1 }):Play()
	end)
end

---------------------------------------------------------------- poussière dessinée (boules blanches cernées de noir)
function Effets.nuages(position: Vector3, direction: Vector3, n: number, couleur: Color3, taille: number)
	local m = Instance.new("Model")
	for _ = 1, n do
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		p.Material = Enum.Material.SmoothPlastic
		p.Color = couleur
		p.CastShadow = false
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
		p.Size = Vector3.one * 0.4
		p.Position = position
		p.Parent = m
		local ecart = Vector3.new(math.random() - 0.5, math.random() * 0.5, math.random() - 0.5) * 9 * taille + direction * (0.4 + math.random())
		local duree = 0.45 + math.random() * 0.35
		TweenService:Create(p, TweenInfo.new(duree, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = position + ecart, Size = Vector3.one * (1.2 + math.random() * 2) * taille }):Play()
		task.delay(duree * 0.75, function()
			TweenService:Create(p, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = Vector3.one * 0.05 }):Play()
		end)
	end
	local h = Instance.new("Highlight")
	h.FillTransparency = 1
	h.OutlineColor = C.encre
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = m
	m.Parent = dossier
	task.delay(1.2, m.Destroy, m)
end

-- Étoile de choc : pointes qui jaillissent autour du poing.
function Effets.etoile(position: Vector3, normale: Vector3, taille: number, couleur: Color3)
	local plan = CFrame.lookAt(position, position + normale)
	for i = 1, 12 do
		local a = (i + math.random() * 0.6) / 12 * math.pi * 2
		local longueur = taille * (1.4 + math.random() * 1.8)
		local p = Instance.new("Part")
		p.Material = Enum.Material.Neon
		p.Color = if i % 3 == 0 then C.papier else couleur
		p.CastShadow = false
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
		local cf = plan * CFrame.Angles(0, 0, a)
		p.Size = Vector3.new(0.2, 0.35 * taille, 0.35 * taille)
		p.CFrame = cf * CFrame.new(taille * 0.5, 0, 0)
		p.Parent = dossier
		TweenService:Create(p, TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = Vector3.new(longueur, 0.05, 0.05), CFrame = cf * CFrame.new(taille + longueur * 0.8, 0, 0) }):Play()
		task.delay(0.22, p.Destroy, p)
	end
end

-- Images rémanentes quand le joueur fonce vers son mur.
function Effets.trainee(depuis: Vector3, vers: Vector3)
	local d = vers - depuis
	if d.Magnitude < 4 then
		return
	end
	for i = 1, 7 do
		local p = Instance.new("Part")
		p.Material = Enum.Material.Neon
		p.Color = if i % 2 == 0 then C.encre else C.papier
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Size = Vector3.new(0.14, 0.14, d.Magnitude)
		p.CFrame = CFrame.lookAt((depuis + vers) / 2, vers) * CFrame.new((math.random() - 0.5) * 3, (math.random() - 0.5) * 4.5, 0)
		p.Parent = dossier
		TweenService:Create(p, TweenInfo.new(0.28), { Transparency = 1, Size = Vector3.new(0.02, 0.02, d.Magnitude * 0.6) }):Play()
		task.delay(0.3, p.Destroy, p)
	end
end

function Effets.contourPersonnage(personnage: Model): Highlight
	local h = Instance.new("Highlight")
	h.Name = "Encre"
	h.FillTransparency = 1
	h.OutlineColor = C.encre
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = personnage
	return h
end

return Effets
