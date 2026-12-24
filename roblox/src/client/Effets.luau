-- Effets du coup, en briques de plastique mat, et caméra. Rien ne clignote : ni flash, ni image inversée, ni traits de lumière.
-- Tout est dessiné par le code, aucune image à importer.
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Partage").Config)
local Particules = require(ReplicatedStorage:WaitForChild("Partage").Particules)
local Maillages = require(script.Parent.Maillages)
local C = Config.COULEURS
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles

local Effets = {}

local dossier = Instance.new("Folder")
dossier.Name = "Effets"
dossier.Parent = workspace

-- Réglage d'accessibilité de Roblox : pas de flash ni de secousse si le joueur l'a demandé.
local function calme(): boolean
	return GuiService.ReducedMotionEnabled
end
Effets.calme = calme

---------------------------------------------------------------- caméra
local secousse = 0
local CHAMP_NORMAL = 70
-- vue : la fonction qui donne la caméra à chaque image (visée, attaque, voyage de l'onde, entraînement) ; nil quand elle a fini.
type Prise = { vue: (number) -> (CFrame?, number?) }
local prise: Prise? = nil
local derniereVue: { cf: CFrame, champ: number }? = nil
local retour = 1 -- 0 -> 1 : retour en douceur vers la caméra normale
local DUREE_RETOUR = 0.6

-- Un léger tremblement, jamais plus : force au-delà de 1 ne secoue pas davantage.
function Effets.secouer(force: number)
	if not calme() and Effets.secousses ~= false then
		secousse = math.max(secousse, math.min(force, 1) * 0.3)
	end
end

-- fondu : secondes pour glisser de la vue actuelle à celle-ci (0 : coupe franche).
local fondu, ageFondu, vueAvant = 0, 0, nil
function Effets.cadrer(vue: (number) -> (CFrame?, number?), duree: number?)
	local camera = workspace.CurrentCamera
	fondu, ageFondu, vueAvant = duree or 0, 0, { cf = camera.CFrame, champ = camera.FieldOfView }
	prise = { vue = vue }
end

-- sec : la caméra normale revient d'un coup, sans glisser.
function Effets.finPrise(sec: boolean?)
	if prise then
		prise = nil
		retour = if sec then 1 else 0
	end
end

function Effets.filme(): boolean
	return prise ~= nil
end

RunService:BindToRenderStep("CameraManga", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local camera = workspace.CurrentCamera
	local champBase = CHAMP_NORMAL
	local cf, c = nil, nil
	if prise then
		cf, c = prise.vue(dt)
	end
	if cf and c then
		if ageFondu < fondu and vueAvant then
			ageFondu += dt
			local u = math.clamp(ageFondu / fondu, 0, 1)
			u = u * u * (3 - 2 * u)
			cf, c = vueAvant.cf:Lerp(cf, u), vueAvant.champ + (c - vueAvant.champ) * u
		end
		camera.CFrame, champBase = cf, c
		derniereVue = { cf = cf, champ = c }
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
		local h = os.clock() * 9 -- bruit continu : la caméra vibre sans sauter d'une image à l'autre
		camera.CFrame *= CFrame.new(math.noise(h, 0.3) * s * 1.2, math.noise(h, 7.7) * s * 1.2, 0) * CFrame.Angles(math.noise(h, 3.1) * s * 0.012, 0, math.noise(h, 5.9) * s * 0.045)
		secousse *= math.exp(-dt * 7)
	end
	camera.FieldOfView = math.clamp(champBase, 15, 110)
end)

---------------------------------------------------------------- lumière selon le moment
-- Dans la lunette (verre teinté) et pendant le voyage de l'onde : moins d'exposition et moins de halo,
-- pour que la cible, le poing et les biomes gardent leurs couleurs. { exposition ajoutée, part du halo }
local LUMIERES = { libre = { 0, 1 }, visee = { -0.25, 0.2 }, voyage = { -0.1, 0.3 } }
local exposition, halo = Lighting.ExposureCompensation, nil
function Effets.lumiere(moment: string)
	local l, h = LUMIERES[moment], Lighting:FindFirstChild("Halo") :: BloomEffect?
	Lighting.ExposureCompensation = exposition + l[1]
	if h then
		halo = halo or h.Intensity
		h.Intensity = halo * l[2]
	end
end

---------------------------------------------------------------- fondu
-- L'écran passe doucement par une couleur sombre : cache le retour du bout du monde au village.
function Effets.fondu()
	local g = Instance.new("ScreenGui")
	g.Name, g.IgnoreGuiInset, g.DisplayOrder, g.ResetOnSpawn = "Fondu", true, 60, false
	local f = Instance.new("Frame")
	f.BorderSizePixel, f.Size, f.BackgroundColor3 = 0, UDim2.fromScale(1, 1), Color3.fromRGB(46, 36, 58)
	f.Parent = g
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	TweenService:Create(f, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { BackgroundTransparency = 1 }):Play()
	task.delay(0.8, g.Destroy, g)
end

---------------------------------------------------------------- briques
local FORMES = { { 1, 1 }, { 1, 2 }, { 2, 2 }, { 1, 1 } }
-- Une petite brique à plots, de côté e.
function Effets.brique(e: number, cf: CFrame, couleur: Color3, forme: number?): BasePart
	local f = FORMES[forme or math.random(#FORMES)]
	local o = Maillages.brique(f[1], f[2], V(f[1], 1, f[2]) * e, couleur)
	o.CFrame = cf
	o.Parent = dossier
	return o
end
local function glisser(o: BasePart, duree: number, cf: CFrame, taille: Vector3, style: Enum.EasingStyle?, sens: Enum.EasingDirection?)
	TweenService:Create(o, TweenInfo.new(duree, style or Enum.EasingStyle.Quad, sens or Enum.EasingDirection.Out), { CFrame = cf, Size = taille }):Play()
end
local function nuance(c: Color3): Color3 -- deux ou trois tons d'une même couleur, comme un tas de briques
	return c:Lerp(if math.random() < 0.5 then C.papier else C.encre, math.random() * 0.2)
end

-- Petit tas de briques qui se soulève puis se range.
function Effets.nuages(position: Vector3, direction: Vector3, n: number, couleur: Color3, taille: number)
	for i = 1, n do
		local e = (0.5 + math.random() * 0.5) * taille
		local cf = CF(position) * A(0, math.random() * 6, 0)
		local o = Effets.brique(e, cf, nuance(couleur))
		local pleine = o.Size
		o.Size *= 0.2
		local ecart = V(math.random() - 0.5, math.random() * 0.3, math.random() - 0.5) * 8 * taille + direction * (0.3 + math.random() * 0.5)
		local loin = CF(position + ecart) * cf.Rotation * A(math.random() * 0.5, 0.6, 0)
		glisser(o, 0.6, loin, pleine)
		task.delay(0.6 + i * 0.02, glisser, o, 0.4, loin * CF(0, -0.6, 0), pleine * 0.05, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(1.05 + i * 0.02, o.Destroy, o)
	end
end

-- Couronne de briques qui s'écarte du poing. normale : vers le joueur.
function Effets.couronne(position: Vector3, normale: Vector3, taille: number, couleur: Color3)
	local plan = CFrame.lookAt(position, position + normale)
	for i = 1, 8 do
		local cf = plan * A(0, 0, i / 8 * math.pi * 2)
		local o = Effets.brique(0.42 * taille, cf * CF(0.5 * taille, 0, 0), if i % 3 == 0 then C.papier else nuance(couleur), 1)
		glisser(o, 0.5, cf * CF(2.6 * taille, 0, 0) * A(0.8, 0.8, 0), o.Size * 0.05)
		task.delay(0.5, o.Destroy, o)
	end
end

local eclats = {} -- toutes les petites briques en vol, déplacées ensemble à chaque image
local MAX_ECLATS = 160

-- repere : point d'impact, +z vers le joueur. genre : voir Partage/Particules.
function Effets.particules(nom: string, nombre: number, repere: CFrame, couleur: Color3)
	local genre = Particules.genres[nom]
	for _ = 1, math.min(math.ceil(nombre * 0.6), MAX_ECLATS - #eclats) do
		local p = Effets.brique(genre.taille * (0.7 + math.random() * 0.6), repere, nuance(couleur))
		table.insert(eclats, {
			p = p, genre = genre, repere = repere, v = Particules.gerbe(genre, math.random), taille = p.Size,
			debut = os.clock(), duree = genre.duree * (0.8 + math.random() * 0.4), tour = V(math.random(), math.random(), math.random()) * 5,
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
		e.p.CFrame = CF(e.repere * Particules.vol(e.genre, e.v, t)) * A(e.tour.X * t, e.tour.Y * t, e.tour.Z * t)
		local reste = 1 - t / e.duree
		if reste < 0.4 then
			e.p.Size = e.taille * (reste / 0.4)
		end
	end
end)

-- Anneau de briques qui s'élargit (ou se referme si depart > arrivee), posées debout sur le cercle. cf : l'axe Z traverse l'anneau.
function Effets.onde(cf: CFrame, depart: number, arrivee: number, couleur: Color3, duree: number)
	local n = math.clamp(math.floor(math.max(depart, arrivee) * 1.6), 8, 22)
	local e = math.clamp(math.max(depart, arrivee) * 0.07, 0.24, 1)
	for i = 1, n do
		local tour = cf * A(0, 0, i / n * math.pi * 2)
		local o = Effets.brique(e, tour * CF(0, depart, 0), if i % 2 == 0 then couleur else couleur:Lerp(C.papier, 0.3), 2)
		local grande = o.Size
		if depart > arrivee then
			o.Size *= 0.1
			glisser(o, duree * 1.4, tour * CF(0, arrivee, 0), grande, Enum.EasingStyle.Sine)
		else
			glisser(o, duree * 1.4, tour * CF(0, arrivee, 0) * A(0.4, 0, 0), grande * 0.05)
		end
		task.delay(duree * 1.4, o.Destroy, o)
	end
end

-- Ruban de couleur derrière une main ou un pied.
function Effets.sillage(membre: BasePart, couleur: Color3, duree: number)
	local h, b = Instance.new("Attachment"), Instance.new("Attachment")
	h.Position, b.Position = Vector3.new(0, 0.5, 0), Vector3.new(0, -0.5, 0)
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1 = h, b
	t.Color = ColorSequence.new(couleur)
	t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
	t.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
	t.Lifetime = 0.2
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

-- Briques qui se soulèvent du sol en cercle, puis se remettent en place.
function Effets.solSouleve(cf: CFrame, rayon: number, couleur: Color3)
	for i = 1, 16 do
		local a, r = i / 16 * math.pi * 2 + math.random() * 0.3, rayon * (0.6 + math.random() * 0.4)
		if math.cos(a) > -0.2 and math.sin(a) > -0.75 then
			continue -- côté de la caméra : on laisse la vue libre
		end
		local e = 0.8 + math.random() * 0.5
		local pose = cf * CF(math.cos(a) * r, 0, math.sin(a) * r) * A(0, a, 0.25 + math.random() * 0.25)
		local o = Effets.brique(e, pose * CF(0, -e * 1.5, 0), nuance(couleur), 3)
		glisser(o, 0.35, pose * CF(0, e * 0.4, 0), o.Size, Enum.EasingStyle.Back)
		task.delay(1, glisser, o, 0.5, pose * CF(0, -e * 1.6, 0), o.Size, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(1.5, o.Destroy, o)
	end
end

return Effets
