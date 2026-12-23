-- Effets manga : images d'impact, lignes de vitesse, onomatopées, nuages de poussière, caméra.
-- Tout est dessiné par le code, aucune image à importer.
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Partage").Config)
local Casse = require(ReplicatedStorage:WaitForChild("Partage").Casse)
local Fracture = require(ReplicatedStorage:WaitForChild("Partage").Fracture)
local Plans = require(ReplicatedStorage:WaitForChild("Partage").Plans)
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
local champLisse = 0
-- Plans de caméra de l'attaque en cours ; horloge() donne l'instant de l'animation, nil quand elle est finie.
local prise: { base: CFrame, echelle: number, plans: any, horloge: () -> number? }? = nil
local derniereVue: { cf: CFrame, champ: number }? = nil
local retour = 1 -- 0 -> 1 : retour en douceur vers la caméra normale
local DUREE_RETOUR = 0.3

function Effets.secouer(force: number)
	if not calme() then
		secousse = math.max(secousse, force)
	end
end

-- decalage du champ de vision : négatif = zoom, positif = effet d'explosion
function Effets.champ(decalage: number)
	champ = decalage
end

-- base : sol sous le joueur, le mur vers -z.
function Effets.filmer(base: CFrame, echelle: number, plans, horloge: () -> number?)
	if not calme() then
		prise = { base = base, echelle = echelle, plans = plans, horloge = horloge }
	end
end

function Effets.finPrise()
	if prise then
		prise = nil
		retour = 0
	end
end

function Effets.filme(): boolean
	return prise ~= nil
end

RunService:BindToRenderStep("CameraManga", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local camera = workspace.CurrentCamera
	champLisse += (champ - champLisse) * math.min(1, dt * 18)
	local champBase = CHAMP_NORMAL
	local t = prise and prise.horloge()
	if prise and t then
		local position, cible, roulis, c = Plans.a(prise.plans, t)
		local e = prise.echelle
		camera.CFrame = CFrame.lookAt(prise.base * (position * e), prise.base * (cible * e)) * CFrame.Angles(0, 0, math.rad(-roulis))
		champBase = c
		derniereVue = { cf = camera.CFrame, champ = c }
	else
		Effets.finPrise()
		if retour < 1 and derniereVue then
			retour = math.min(1, retour + dt / DUREE_RETOUR)
			local u = retour * retour * (3 - 2 * retour)
			camera.CFrame = derniereVue.cf:Lerp(camera.CFrame, u)
			champBase = derniereVue.champ + (CHAMP_NORMAL - derniereVue.champ) * u
		end
	end
	if secousse > 0.01 then
		local s = secousse
		camera.CFrame *= CFrame.new((math.random() - 0.5) * s, (math.random() - 0.5) * s, 0) * CFrame.Angles(0, 0, (math.random() - 0.5) * s * 0.03)
		secousse *= math.exp(-dt * 9)
	end
	camera.FieldOfView = math.clamp(champBase + champLisse, 15, 110)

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

-- Aplats successifs : noir sur blanc, puis l'inverse, teinté si l'attaque est spéciale.
-- Une seule série par coup et rien du tout si le joueur a demandé moins de mouvement.
function Effets.imageImpact(contours: { Highlight }, duree: number, teintes: { Color3 })
	if calme() then
		return
	end
	local anciens = {}
	for i, h in contours do
		anciens[i] = { h.FillColor, h.FillTransparency, h.OutlineColor }
	end
	correction.Enabled = true
	correction.Saturation = -1
	correction.Contrast = 1.5
	for i, teinte in teintes do
		local clair = i % 2 == 1
		for _, h in contours do
			h.FillColor, h.FillTransparency, h.OutlineColor = if clair then C.encre else C.papier, 0, if clair then C.papier else C.encre
		end
		correction.TintColor = teinte
		correction.Brightness = if clair then 0.35 else -0.1
		Effets.lignes(1, duree, if clair then C.encre else C.papier)
		task.wait(duree / #teintes)
	end
	correction.Enabled = false
	correction.TintColor = Color3.new(1, 1, 1)
	for i, h in contours do
		h.FillColor, h.FillTransparency, h.OutlineColor = anciens[i][1], anciens[i][2], anciens[i][3]
	end
end

---------------------------------------------------------------- nom de l'attaque et étoile sur le poing
local titre = Instance.new("TextLabel")
titre.AnchorPoint = Vector2.new(0, 0.5)
titre.Size = UDim2.fromScale(0.5, 0.12)
titre.BackgroundTransparency = 1
titre.Font = Enum.Font.Bangers
titre.TextScaled = true
titre.TextXAlignment = Enum.TextXAlignment.Left
titre.TextColor3 = C.jaune
titre.Rotation = -3
titre.Visible = false
titre.Parent = ecran
local traitTitre = Instance.new("UIStroke")
traitTitre.Thickness = 5
traitTitre.Color = C.encre
traitTitre.Parent = titre
local numeroTitre = 0

function Effets.titre(nom: string)
	numeroTitre += 1
	local n = numeroTitre
	titre.Text = nom
	titre.Position = UDim2.fromScale(-0.5, 0.74)
	titre.Visible = true
	TweenService:Create(titre, TweenInfo.new(0.14, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.04, 0.74) }):Play()
	task.delay(0.9, function()
		if n == numeroTitre then
			TweenService:Create(titre, TweenInfo.new(0.15, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Position = UDim2.fromScale(-0.6, 0.74) }):Play()
		end
	end)
end

-- Croix de lumière qui grandit sur le poing jusqu'au coup. Le corps peut la cacher.
function Effets.eclatPoing(main: BasePart, duree: number)
	local b = Instance.new("BillboardGui")
	b.Size = UDim2.fromScale(1, 1)
	b.StudsOffset = Vector3.new(0, 0, 0.9) -- vers la caméra
	b.LightInfluence = 0
	b.Brightness = 3
	b.Adornee = main
	b.Parent = main
	for _, trait in { { 1, 0.012 }, { 0.6, 0.026 }, { 0.3, 0.045 } } do -- trois traits superposés : la croix s'affine au bout
		for _, vertical in { false, true } do
			local f = Instance.new("Frame")
			local long = trait[1] * (if vertical then 0.6 else 1)
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.Position = UDim2.fromScale(0.5, 0.5)
			f.Size = if vertical then UDim2.fromScale(trait[2], long) else UDim2.fromScale(long, trait[2])
			f.BorderSizePixel = 0
			f.BackgroundColor3 = if trait[1] == 1 then C.rouge elseif trait[1] == 0.6 then C.jaune else Color3.new(1, 1, 1)
			f.Parent = b
		end
	end
	TweenService:Create(b, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromScale(7, 7) }):Play()
	task.delay(duree, b.Destroy, b)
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

---------------------------------------------------------------- petits éclats, traînées, ondes de choc
local function bloc(taille: Vector3, cf: CFrame, couleur: Color3, brille: boolean?): Part
	local p = Instance.new("Part")
	p.Size, p.CFrame, p.Color = taille, cf, couleur
	p.Material = if brille then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Parent = dossier
	return p
end

local eclats = {} -- tous les petits éclats en vol, déplacés ensemble à chaque image
local MAX_ECLATS = 420

-- repere : point d'impact, +z vers le joueur. genre : voir Partage/Casse.
function Effets.particules(nom: string, nombre: number, repere: CFrame, couleur: Color3)
	local genre = Casse.genres[nom]
	for _ = 1, math.min(nombre, MAX_ECLATS - #eclats) do
		local teinte = (genre.couleur or couleur):Lerp(if math.random() < 0.5 then C.papier else C.encre, math.random() * 0.28)
		local p = bloc(genre.taille * (0.7 + math.random() * 0.7), repere, teinte, genre.brille)
		if genre.boule then
			p.Shape = Enum.PartType.Ball
			p.Size = Vector3.one * p.Size.X
		end
		table.insert(eclats, {
			p = p, genre = genre, repere = repere, v = Casse.gerbe(genre, math.random), taille = p.Size,
			debut = os.clock(), duree = genre.duree * (0.7 + math.random() * 0.5), tour = Vector3.new(math.random(), math.random(), math.random()) * 18,
		})
	end
end

RunService.Heartbeat:Connect(function()
	local maintenant = os.clock()
	for i = #eclats, 1, -1 do
		local e = eclats[i]
		local t = maintenant - e.debut
		if t >= e.duree then
			e.p:Destroy()
			eclats[i] = eclats[#eclats]
			eclats[#eclats] = nil
			continue
		end
		local position = e.repere * Casse.vol(e.genre, e.v, t)
		if e.genre.file then
			e.p.CFrame = CFrame.lookAt(position, e.repere * Casse.vol(e.genre, e.v, t + 0.02))
		else
			e.p.CFrame = CFrame.new(position) * CFrame.Angles(e.tour.X * t, e.tour.Y * t, e.tour.Z * t)
		end
		local reste = 1 - t / e.duree
		if reste < 0.4 then
			e.p.Size = e.taille * (reste / 0.4)
		end
	end
end)

-- Anneau de choc plat qui s'élargit (ou se referme si depart > arrivee). cf : l'axe Z traverse l'anneau.
function Effets.onde(cf: CFrame, depart: number, arrivee: number, couleur: Color3, duree: number)
	local ancre = bloc(Vector3.one * 0.05, cf, couleur)
	ancre.Transparency = 1
	local a = Instance.new("CylinderHandleAdornment")
	a.Adornee = ancre
	a.Color3 = couleur
	a.Height = 0.1
	a.Radius = depart
	a.InnerRadius = depart * 0.72
	a.Transparency = 0.1
	a.Parent = ancre
	TweenService:Create(a, TweenInfo.new(duree, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Radius = arrivee, InnerRadius = arrivee * 0.97, Transparency = 1 }):Play()
	task.delay(duree, ancre.Destroy, ancre)
end

-- Ruban de couleur derrière une main ou un pied.
function Effets.sillage(membre: BasePart, couleur: Color3, duree: number)
	local h, b = Instance.new("Attachment"), Instance.new("Attachment")
	h.Position, b.Position = Vector3.new(0, 0.5, 0), Vector3.new(0, -0.5, 0)
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1 = h, b
	t.Color = ColorSequence.new(Color3.new(1, 1, 1), couleur)
	t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(1, 1) })
	t.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
	t.Lifetime = 0.2
	t.LightEmission = 0.8
	t.LightInfluence = 0
	t.FaceCamera = true
	h.Parent, b.Parent, t.Parent = membre, membre, membre
	task.delay(duree, function()
		t.Enabled = false
		task.wait(0.25)
		t:Destroy()
		h:Destroy()
		b:Destroy()
	end)
end

-- Silhouettes de couleur laissées derrière le personnage pendant un mouvement rapide.
function Effets.remanence(personnage: Model, couleur: Color3, duree: number, images: number)
	task.spawn(function()
		for i = 1, images do
			for _, p in personnage:GetChildren() do
				if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Transparency < 1 then
					local f = bloc(p.Size * 0.9, p.CFrame, couleur, true)
					f.Transparency = 0.45
					TweenService:Create(f, TweenInfo.new(0.22), { Transparency = 1 }):Play()
					task.delay(0.23, f.Destroy, f)
				end
			end
			if i < images then
				task.wait(duree / images)
			end
		end
	end)
end

-- Sol qui se fend entre deux points, avec des pierres soulevées de chaque côté.
function Effets.solFendu(cf: CFrame, rayon: number, couleur: Color3)
	local m = Instance.new("Folder")
	for _, s in Fracture.fissures(rayon * 2, rayon * 2, Vector2.new(0, rayon), 9, rayon, math.random) do
		local a, b, d = s[1], s[2], s[2] - s[1]
		local p = bloc(Vector3.new(d.Magnitude + 0.1, 0.06, s[3] * 1.6), cf * CFrame.new((a.X + b.X) / 2, 0.08, (a.Y + b.Y) / 2 - rayon) * CFrame.Angles(0, -math.atan2(d.Y, d.X), 0), C.encre)
		p.Parent = m
	end
	for i = 1, 20 do
		local a, r = i / 20 * math.pi * 2 + math.random() * 0.4, rayon * (0.55 + math.random() * 0.45)
		if math.cos(a) > -0.2 and math.sin(a) > -0.75 then
			continue -- côté de la caméra : on laisse la vue libre
		end
		local taille = Vector3.new(1 + math.random() * 1.2, 0.8 + math.random() * 1.6, 1 + math.random())
		local pose = cf * CFrame.new(math.cos(a) * r, 0, math.sin(a) * r) * CFrame.Angles(math.random() - 0.5, a, 0.5 + math.random() * 0.4)
		local p = bloc(taille, pose * CFrame.new(0, -taille.Y, 0), couleur:Lerp(C.encre, math.random() * 0.3))
		p.Parent = m
		TweenService:Create(p, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = pose * CFrame.new(0, taille.Y * 0.15, 0) }):Play()
		task.delay(1.1, function()
			TweenService:Create(p, TweenInfo.new(0.3), { CFrame = pose * CFrame.new(0, -taille.Y, 0) }):Play()
		end)
	end
	m.Parent = dossier
	task.delay(1.45, m.Destroy, m)
end

-- Aura de charge : flammèches qui montent autour du corps. intensite de 0 à 1.
local derniereFlamme = 0
function Effets.aura(position: Vector3, intensite: number, couleur: Color3)
	if intensite < 0.15 or os.clock() - derniereFlamme < 0.05 then
		return
	end
	derniereFlamme = os.clock()
	for _ = 1, 1 + math.floor(intensite * 3) do
		local a, r = math.random() * math.pi * 2, 1.6 + math.random() * 1.2
		local base = position + Vector3.new(math.cos(a) * r, -2.6 + math.random() * 1.5, math.sin(a) * r)
		local p = bloc(Vector3.new(0.12, 0.8 + intensite * 1.4, 0.12), CFrame.new(base), couleur, true)
		TweenService:Create(p, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(base + Vector3.new(0, 3 + intensite * 4, 0)), Size = Vector3.new(0.02, 0.4, 0.02) }):Play()
		task.delay(0.36, p.Destroy, p)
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
