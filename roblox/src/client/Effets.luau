-- Effets du coup et caméra. Peu de choses à la fois, chacune avec un poids : poussière ronde qui gonfle puis fond, un seul anneau
-- d'air, des briques qui rebondissent vraiment, des traits de vitesse très fins. Rien ne clignote.
-- Tout est dessiné par le code, aucune image à importer.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Partage").Config)
local Particules = require(ReplicatedStorage:WaitForChild("Partage").Particules)
local Maillages = require(script.Parent.Maillages)
local C = Config.COULEURS
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb, BLANC = Color3.fromRGB, Color3.new(1, 1, 1)

local Effets = {}

local dossier = Instance.new("Folder")
dossier.Name = "Effets"
dossier.Parent = workspace

-- Réglage d'accessibilité de Roblox : pas de flash ni de secousse si le joueur l'a demandé.
local function calme(): boolean
	return GuiService.ReducedMotionEnabled
end
Effets.calme = calme

---------------------------------------------------------------- courbes
-- Trois mouvements qui partent tous à l'arrêt : jamais de saut d'une image à la suivante.
-- Un choc : monte à 1 en un dixième de seconde, puis retombe.
function Effets.choc(t: number, chute: number?): number
	if t <= 0 then
		return 0
	end
	local k = chute or 5
	return 2 * (math.exp(-k * t) - math.exp(-k * 4.4 * t)) * 0.99
end
-- Une arrivée : de 0 à 1 comme un ressort souple qui dépasse à peine. Renvoie aussi sa vitesse.
function Effets.arrivee(t: number, vif: number): (number, number)
	if t <= 0 then
		return 0, 0
	end
	local f, w = 0.74 * vif, 0.6726 * vif
	local e = math.exp(-f * t)
	return 1 - e * (math.cos(w * t) + f / w * math.sin(w * t)), vif * vif / w * e * math.sin(w * t)
end
-- Une poursuite : x rejoint but sans jamais changer brusquement de vitesse. Renvoie la nouvelle place et la nouvelle vitesse.
function Effets.suivre(x: number, v: number, but: number, vif: number, dt: number): (number, number)
	local d, e = x - but, math.exp(-vif * dt)
	local q = (v + vif * d) * dt
	return but + (d + q) * e, (v - vif * q) * e
end

---------------------------------------------------------------- caméra
local secousse, tremble = 0, 0 -- voulue, et celle qu'on voit : elle monte en un dixième de seconde
Effets.champLibre = 70 -- s'ouvre un peu quand on court (Mouvement)
local champLisse = 70
-- vue : la fonction qui donne la caméra à chaque image (visée, attaque, voyage de l'onde, entraînement) ; nil quand elle a fini.
type Prise = { vue: (number) -> (CFrame?, number?) }
local prise: Prise? = nil
local heureTremble = 0
local derniereVue: { cf: CFrame, champ: number }? = nil
local retour = 1 -- 0 -> 1 : retour en douceur vers la caméra normale
local DUREE_RETOUR = 0.6

-- Un léger tremblement, jamais plus : force au-delà de 1 ne secoue pas davantage.
function Effets.secouer(force: number)
	if not calme() and Effets.secousses ~= false then
		secousse = math.max(secousse, math.min(force, 1) * 0.3)
	end
end

-- Le champ s'ouvre d'un coup sous le choc, puis revient comme un ressort.
local coup, elanCoup = 0, 0
function Effets.pousser(degres: number)
	if not calme() and Effets.secousses ~= false then
		elanCoup += degres * 14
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
		workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	end
end

function Effets.filme(): boolean
	return prise ~= nil
end

RunService:BindToRenderStep("CameraManga", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local camera = workspace.CurrentCamera
	champLisse += (Effets.champLibre - champLisse) * (1 - math.exp(-dt * 4))
	local champBase = champLisse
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
			champBase = derniereVue.champ + (champLisse - derniereVue.champ) * u
		end
	end
	tremble += (secousse - tremble) * (1 - math.exp(-dt * 18))
	if tremble > 0.004 then
		local s = tremble
		heureTremble += dt * 6
		local h = heureTremble -- bruit continu : la caméra vibre sans sauter d'une image à l'autre
		camera.CFrame *= CFrame.new(math.noise(h, 0.3) * s * 1.2, math.noise(h, 7.7) * s * 1.2, 0) * CFrame.Angles(math.noise(h, 3.1) * s * 0.012, 0, math.noise(h, 5.9) * s * 0.045)
	end
	secousse *= math.exp(-dt * 6)
	local pas = math.min(dt, 0.033)
	elanCoup += (-coup * 130 - elanCoup * 15) * pas
	coup += elanCoup * pas
	camera.FieldOfView = math.clamp(champBase + coup, 15, 110)
end)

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

---------------------------------------------------------------- ce qui vit quelques instants
-- maj(u, t, dt) : u de 0 à 1 sur la durée. Tout avance dans la même boucle, à chaque image affichée.
type Vie = { t: number, duree: number, objets: { Instance }, maj: (number, number, number) -> () }
local vies: { Vie } = {}
local function vivre(objets: { Instance }, duree: number, maj: (number, number, number) -> (), attente: number?)
	table.insert(vies, { t = -(attente or 0), duree = duree, objets = objets, maj = maj })
end
Effets.vivre = vivre
RunService:BindToRenderStep("EffetsVivants", Enum.RenderPriority.Camera.Value - 1, function(dt)
	dt = math.min(dt, 0.05)
	for i = #vies, 1, -1 do
		local v = vies[i]
		v.t += dt
		if v.t >= v.duree or v.objets[1].Parent == nil and v.t > 0.1 then
			for _, o in v.objets do
				o:Destroy()
			end
			vies[i] = vies[#vies]
			vies[#vies] = nil
		elseif v.t >= 0 then
			v.maj(v.t / v.duree, v.t, dt)
		end
	end
end)

local LOIN = CF(0, -400, 0)
local function objet(nom: string, couleur: Color3): BasePart
	local g = Maillages.modele(nom)
	local o: BasePart
	if g then
		o = g[1].piece:Clone()
	else
		o = Instance.new("Part")
		o.Shape = Enum.PartType.Ball
		o.Material = Enum.Material.SmoothPlastic
		o.Anchored, o.CanCollide, o.CanTouch, o.CanQuery = true, false, false, false
	end
	o.CastShadow = false
	o.Color, o.CFrame, o.Parent = couleur, LOIN, dossier
	return o
end
local function vite(u: number): number -- part fort, finit doucement
	return 1 - (1 - math.clamp(u, 0, 1)) ^ 3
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
local function nuance(c: Color3): Color3 -- deux ou trois tons d'une même couleur
	return c:Lerp(if math.random() < 0.5 then C.papier else C.encre, math.random() * 0.16)
end

---------------------------------------------------------------- poussière et lueurs
-- Images livrées avec le moteur (rien à importer) : une fumée douce et une lueur ronde.
local FUMEE, LUEUR = "rbxasset://textures/particles/smoke_main.dds", "rbxasset://textures/particles/explosion01_implosion_main.dds"
Effets.LUEUR = LUEUR
local N, NK, P = NumberSequence.new, NumberSequenceKeypoint.new, NumberRange.new

local function foyer(cf: CFrame, taille: Vector3, reste: number): Part
	local o = Instance.new("Part")
	o.Name, o.Transparency, o.Size = "Foyer", 1, taille
	o.Anchored, o.CanCollide, o.CanTouch, o.CanQuery, o.CastShadow = true, false, false, false, false
	o.CFrame, o.Parent = cf, dossier
	task.delay(reste, o.Destroy, o)
	return o
end

-- Un nuage de poussière doux, éclairé par le soleil du jeu : il part au ras du sol en couronne, freine, gonfle et se dissipe.
function Effets.nuages(position: Vector3, direction: Vector3, n: number, couleur: Color3, taille: number)
	local o = foyer(CF(position), V(1.6, 0.3, 1.6) * taille, 2.4)
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.LightInfluence, e.LightEmission, e.Enabled = FUMEE, 1, 0, false
	e.Color = ColorSequence.new(couleur:Lerp(C.papier, 0.55), couleur:Lerp(C.papier, 0.3))
	e.Shape, e.ShapeStyle, e.ShapeInOut = Enum.ParticleEmitterShape.Cylinder, Enum.ParticleEmitterShapeStyle.Surface, Enum.ParticleEmitterShapeInOut.Outward
	e.EmissionDirection = Enum.NormalId.Top
	e.Lifetime, e.Speed, e.Drag = P(0.6, 1.25), P(7 * taille, 17 * taille), 5
	e.Rotation, e.RotSpeed = P(0, 360), P(-70, 70)
	e.Acceleration = direction * 1.5 + V(0, 2.4, 0)
	e.Size = N({ NK(0, 0.9 * taille, 0.3 * taille), NK(0.25, 2.5 * taille, 0.7 * taille), NK(1, 3.9 * taille, 0.9 * taille) })
	e.Transparency = N({ NK(0, 0.45), NK(0.2, 0.5), NK(0.6, 0.78), NK(1, 1) })
	e.Parent = o
	e:Emit(math.ceil(n * 1.6))
end

-- Une lueur ronde et douce qui gonfle et s'éteint : jamais blanche ni plein écran.
function Effets.eclat(position: Vector3, rayon: number, couleur: Color3, duree: number)
	local o = foyer(CF(position), V(0.1, 0.1, 0.1), duree + 0.2)
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.LightInfluence, e.LightEmission, e.Enabled = LUEUR, 0, 0.7, false
	e.Color = ColorSequence.new(couleur:Lerp(BLANC, 0.35), couleur)
	e.Lifetime, e.Speed, e.ZOffset = P(duree), P(0), 1
	e.Size = N({ NK(0, rayon * 0.6), NK(0.25, rayon * 2), NK(1, rayon * 2.6) })
	e.Transparency = N({ NK(0, 0.35), NK(0.25, 0.4), NK(1, 1) })
	e.Parent = o
	e:Emit(1)
end

---------------------------------------------------------------- anneau d'air
-- Une seule lame fine qui s'ouvre et s'amincit (ou se referme si depart > arrivee). cf : l'axe Z traverse l'anneau.
function Effets.onde(cf: CFrame, depart: number, arrivee: number, couleur: Color3, duree: number)
	if not Maillages.modele("anneau") then
		return
	end
	local o = objet("anneau", Maillages.neon(couleur:Lerp(BLANC, 0.4)))
	o.Material = Enum.Material.Neon
	local pose, ouvre = cf * A(math.pi / 2, 0, 0), arrivee > depart
	vivre({ o }, duree * 1.25, function(u)
		local v = if ouvre then vite(u) else u * u * (3 - 2 * u)
		local r = depart + (arrivee - depart) * v
		local mince = if ouvre then 1 - u else math.sin(u * math.pi)
		o.Size = V(r * 2.1, math.max(0.03, math.min(r, 6) * 0.22 * mince), r * 2.1)
		o.Transparency = if ouvre then 0.2 + 0.8 * u ^ 1.3 else 1 - 0.7 * mince
		o.CFrame = pose
	end)
end

-- Petit choc devant le poing : un anneau et six traits d'air. normale : vers le joueur.
function Effets.couronne(position: Vector3, normale: Vector3, taille: number, couleur: Color3)
	local plan = CFrame.lookAt(position, position + normale)
	Effets.onde(plan, 0.3 * taille, 2.1 * taille, couleur, 0.28)
	Effets.traits(plan, 7, 1.1 * taille, 2.4 * taille, couleur, 0.24)
end

-- Traits d'air très fins qui partent en étoile autour de l'axe Z, puis s'effilent.
function Effets.traits(cf: CFrame, n: number, long: number, rayon: number, couleur: Color3, duree: number)
	local clair, tour = Maillages.neon(couleur:Lerp(BLANC, 0.6)), math.random() * 6
	for i = 1, n do
		local o = Instance.new("Part")
		o.Material, o.Color, o.CastShadow = Enum.Material.Neon, clair, false
		o.Anchored, o.CanCollide, o.CanTouch, o.CanQuery = true, false, false, false
		o.CFrame, o.Parent = LOIN, dossier
		local axe = cf * A(0, 0, tour + i / n * math.pi * 2 + (math.random() - 0.5) * 0.4) * A((math.random() - 0.3) * 0.5, 0, 0)
		local l, e = long * (0.6 + math.random() * 0.8), 0.03 + 0.012 * long
		vivre({ o }, duree * (0.8 + math.random() * 0.4), function(u)
			local tete, queue = vite(u), vite(math.max(0, u - 0.25) / 0.75)
			local a, b = rayon * 0.35 + rayon * tete + l * tete, rayon * 0.35 + (rayon + l) * queue
			o.Size = V(e * (1 - u * 0.7), math.max(0.02, a - b), e * (1 - u * 0.7))
			o.CFrame = axe * CF(0, (a + b) / 2, 0)
		end)
	end
end

-- Un filet d'air fin aspiré vers un point qui bouge.
function Effets.aspirer(centre: () -> Vector3, loin: number, couleur: Color3)
	local o = Instance.new("Part")
	o.Material, o.Color, o.CastShadow = Enum.Material.SmoothPlastic, couleur:Lerp(BLANC, 0.55), false
	o.Anchored, o.CanCollide, o.CanTouch, o.CanQuery = true, false, false, false
	o.CFrame, o.Parent = LOIN, dossier
	local sens = V(math.random() - 0.5, math.random() * 0.7 - 0.1, math.random() - 0.5).Unit
	local cote = sens:Cross(Vector3.yAxis) * (math.random() - 0.5) * 1.6
	vivre({ o }, 0.42, function(u)
		local function lieu(x: number): Vector3 -- il s'enroule un peu en approchant
			local k = 1 - x * x
			return centre() + sens * loin * k + cote * loin * 0.5 * k * x
		end
		local a, b = lieu(u), lieu(math.max(0, u - 0.24))
		local l = (a - b).Magnitude
		if l > 0.02 then
			o.Size = V(0.07, 0.07, l)
			o.CFrame = CFrame.lookAt((a + b) / 2, a)
		end
		o.Transparency = 0.25 + 0.6 * (1 - u)
	end)
end

---------------------------------------------------------------- briques qui volent
-- De vrais objets lourds : ils retombent, rebondissent, roulent, s'arrêtent, puis s'enfoncent.
type Eclat = { p: BasePart, pos: Vector3, v: Vector3, r: CFrame, w: Vector3, t: number, duree: number, genre: any, sol: number, taille: Vector3, plat: boolean }
local eclats: { Eclat } = {}
local MAX_ECLATS = 90
Effets.sol = nil :: number? -- hauteur du sol sous l'action

-- repere : point d'impact, +z vers le joueur. genre : voir Partage/Particules.
function Effets.particules(nom: string, nombre: number, repere: CFrame, couleur: Color3, sol: number?)
	local genre = Particules.genres[nom]
	local plat = nom == "confettis" or nom == "paillettes"
	for _ = 1, math.min(math.ceil(nombre * 0.6), MAX_ECLATS - #eclats) do
		local p: BasePart
		local e = genre.taille * (0.7 + math.random() * 0.7)
		if plat then -- petits carrés de papier
			p = Instance.new("Part")
			p.Material, p.Size, p.CastShadow = Enum.Material.SmoothPlastic, V(e, 0.05, e * 1.5), false
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
			p.Color = if nom == "confettis" then Color3.fromHSV(math.random(), 0.55, 0.95):Lerp(couleur, 0.4) else nuance(couleur)
			p.Parent = dossier
		else
			p = Effets.brique(e, LOIN, nuance(couleur))
		end
		table.insert(eclats, {
			p = p, pos = repere.Position, v = repere:VectorToWorldSpace(Particules.gerbe(genre, math.random)), r = A(math.random() * 6, math.random() * 6, math.random() * 6),
			w = V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 22, t = 0, duree = genre.duree * (1 + math.random() * 0.5), genre = genre,
			sol = sol or Effets.sol or repere.Position.Y - 5, taille = p.Size, plat = plat,
		})
	end
end

RunService:BindToRenderStep("Eclats", Enum.RenderPriority.Camera.Value - 1, function(dt)
	dt = math.min(dt, 0.04)
	for i = #eclats, 1, -1 do
		local e = eclats[i]
		e.t += dt
		if e.t >= e.duree then
			e.p:Destroy()
			eclats[i] = eclats[#eclats]
			eclats[#eclats] = nil
			continue
		end
		local g = e.genre
		e.v = e.v * math.exp(-g.frein * (if e.plat then 1.2 else 0.35) * dt) - V(0, g.gravite * dt, 0)
		if e.plat then
			e.v += V(math.sin(e.t * 7 + i), 0, math.cos(e.t * 6 + i)) * dt * 9
		end
		e.pos += e.v * dt
		local bas = e.sol + (if e.plat then 0.05 else e.taille.Y * 0.45)
		if e.pos.Y < bas and g.gravite > 0 then
			e.pos = V(e.pos.X, bas, e.pos.Z)
			if e.v.Y < -5 and not e.plat then
				e.v = V(e.v.X * 0.62, -e.v.Y * 0.42, e.v.Z * 0.62)
				e.w = V(e.v.Z, e.w.Y * 0.5, -e.v.X) * 0.9 -- il roule dans le sens de sa course
			else
				e.v, e.w = V(e.v.X, 0, e.v.Z) * math.exp(-dt * 9), e.w * math.exp(-dt * 14)
			end
		end
		local w = e.w.Magnitude
		if w > 0.05 then
			e.r = (CFrame.fromAxisAngle(e.w.Unit, w * dt) * e.r):Orthonormalize()
		end
		local fin = math.clamp((e.duree - e.t) / 0.28, 0, 1)
		e.p.Size = e.taille * math.max(0.02, fin)
		e.p.CFrame = CF(e.pos) * e.r
	end
end)

---------------------------------------------------------------- traits de vitesse
-- Des fils blancs qui défilent autour de l'image, jamais au milieu. force : 0 (rien) à 1.
local filsDeVent: { { o: BasePart, a: number, r: number, z: number, l: number } } = {}
local vent, ventVoulu = 0, 0
function Effets.vitesse(force: number)
	ventVoulu = if calme() then 0 else math.clamp(force, 0, 1)
end
RunService:BindToRenderStep("Vent", Enum.RenderPriority.Camera.Value + 4, function(dt)
	vent += (ventVoulu - vent) * (1 - math.exp(-dt * 7))
	if vent < 0.02 then
		for _, f in filsDeVent do
			f.o:Destroy()
		end
		table.clear(filsDeVent)
		return
	end
	if #filsDeVent == 0 then
		for i = 1, 22 do
			local o = Instance.new("Part")
			o.Material, o.Color, o.CastShadow = Enum.Material.SmoothPlastic, rgb(255, 246, 232), false
			o.Anchored, o.CanCollide, o.CanTouch, o.CanQuery = true, false, false, false
			o.CFrame, o.Parent = LOIN, dossier
			filsDeVent[i] = { o = o, a = i * 2.4, r = 0.62 + (i * 0.37 % 1) * 0.5, z = -(i * 0.618 % 1) * 90, l = 9 + i % 5 * 4 }
		end
	end
	local camera = workspace.CurrentCamera
	local ouverture = math.tan(math.rad(camera.FieldOfView / 2))
	for _, f in filsDeVent do
		f.z += dt * (110 + 120 * vent)
		if f.z > -8 then
			f.z, f.a = -92 - math.random() * 12, math.random() * 6.28
		end
		local r = f.r * ouverture * 46 -- au bord de l'image à mi-course
		local voile = math.clamp((-f.z - 8) / 20, 0, 1) * math.clamp((f.z + 100) / 24, 0, 1)
		local o = f.o
		o.Size = V(0.06, 0.06, f.l * (0.5 + 0.8 * vent))
		o.Transparency = 1 - 0.42 * vent * voile
		o.CFrame = camera.CFrame * CF(math.cos(f.a) * r * 1.5, math.sin(f.a) * r, f.z)
	end
end)

---------------------------------------------------------------- colonne de lumière
-- Une colonne de lumière aux bords doux, plus vive au pied. Renvoie regler(force 0 à 1, largeur, couleur) ; elle part avec son parent.
function Effets.faisceau(parent: Instance, pied: CFrame, haut: number, couleur: Color3): (number, number, Color3?) -> ()
	local p = Instance.new("Part")
	p.Name, p.Transparency, p.Size = "Faisceau", 1, V(0.2, 0.2, 0.2)
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.CFrame = CF(pied.Position)
	local rubans = {}
	for i, q in { { 3.4, 0.45, 1 }, { 1.9, 0.3, 0.8 }, { 0.8, 0.15, 0.62 } } do -- la lueur ronde, très étirée : son milieu est au ras du sol
		local bas, cime = Instance.new("Attachment"), Instance.new("Attachment")
		bas.Position, cime.Position = V(0, -haut * q[3], 0), V(0, haut * q[3], 0)
		bas.Parent, cime.Parent = p, p
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = bas, cime
		b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = LUEUR, Enum.TextureMode.Stretch, 1, 0
		b.FaceCamera, b.LightEmission, b.LightInfluence, b.Segments = true, 0.55, 0, 1
		b.Enabled = false
		b.ZOffset = i * 0.05
		b.Parent = p
		rubans[i] = { b = b, large = q[1], voile = q[2] }
	end
	p.Parent = parent
	return function(force: number, large: number, teinte: Color3?)
		local c = teinte or couleur
		for i, r in rubans do
			r.b.Enabled = force > 0.01
			r.b.Color = ColorSequence.new(if i == 3 then c:Lerp(BLANC, 0.6) else c)
			r.b.Transparency = N(1 - (1 - r.voile) * math.clamp(force, 0, 1))
			r.b.Width0, r.b.Width1 = large * r.large, large * r.large
		end
	end
end

-- Ruban de couleur derrière une main ou un pied : plein au départ, en pointe à la fin.
function Effets.sillage(membre: BasePart, couleur: Color3, duree: number)
	local h, b = Instance.new("Attachment"), Instance.new("Attachment")
	h.Position, b.Position = V(0, 0.42, 0), V(0, -0.42, 0)
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1 = h, b
	t.Color = ColorSequence.new(couleur:Lerp(BLANC, 0.55), couleur)
	t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(0.6, 0.6), NumberSequenceKeypoint.new(1, 1) })
	t.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
	t.Lifetime, t.MinLength, t.LightInfluence = 0.24, 0.05, 0.4
	t.FaceCamera = true
	h.Parent, b.Parent, t.Parent = membre, membre, membre
	task.delay(duree, function()
		t.Enabled = false
		task.wait(0.3)
		t:Destroy()
		h:Destroy()
		b:Destroy()
	end)
end

-- Dalles du sol qui basculent vers l'extérieur sous le choc, puis retombent. ouvert : garde libre le côté de la caméra (+z, +x).
function Effets.solSouleve(cf: CFrame, rayon: number, couleur: Color3, ouvert: boolean?, duree: number?)
	local n, tient = math.clamp(math.floor(rayon * 1.5), 9, 20), duree or 0.9
	for i = 1, n do
		local a = i / n * math.pi * 2 + (math.random() - 0.5) * 0.25
		if ouvert ~= false and math.cos(a) > -0.2 and math.sin(a) > -0.75 then
			continue
		end
		local r, e = rayon * (0.78 + math.random() * 0.3), rayon * (0.17 + math.random() * 0.1)
		local o = Maillages.brique(2, 2, V(e * 1.3, e * 0.5, e * 1.5), nuance(couleur))
		o.CastShadow, o.CFrame, o.Parent = true, LOIN, dossier
		local pose, penche = cf * A(0, -a, 0) * CF(r, 0, 0), 0.55 + math.random() * 0.45
		vivre({ o }, tient + 0.75, function(_, t)
			local monte = 1 - math.exp(-t * 9) * (math.cos(t * 9) + math.sin(t * 9)) -- un ressort sans à-coup : part à l'arrêt, dépasse à peine, se pose
			local fin = math.clamp((t - tient) / 0.6, 0, 1)
			local h = monte * (1 - fin * fin)
			o.CFrame = pose * CF(0, -e * 0.75 + e * 0.8 * h, 0) * A(0, 0, -penche * h)
		end, i % 4 * 0.015)
	end
end

return Effets
