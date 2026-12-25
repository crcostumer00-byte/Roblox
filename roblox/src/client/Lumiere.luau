-- La lumière du jeu : soleil bas et chaud, ombres nettes, ciel en dégradé continu qui change d'ambiance d'un monde à l'autre.
-- Tout est réglé ici, pas seulement dans le fichier : en ouvrant la place, Studio convertit l'ancien éclairage (il doublait la
-- lumière et ajoutait un filtre « Retro » qui brûlait les couleurs). Toutes les valeurs glissent, rien ne saute.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local Maillages = require(script.Parent.Maillages)
local rgb = Color3.fromRGB
local BLANC = Color3.new(1, 1, 1)

local Lumiere = {}

-- cinq teintes de l'horizon au zénith ; soleil : force ; tour : lumière d'ambiance ; chaud : teinte du soleil
type Ambiance = { ciel: { Color3 }, soleil: number, tour: Color3, chaud: Color3 }
local AMBIANCES: { [number]: Ambiance } = {
	[0] = { ciel = { rgb(255, 204, 124), rgb(255, 158, 92), rgb(228, 104, 106), rgb(134, 78, 142), rgb(76, 58, 126) }, soleil = 2.5, tour = rgb(114, 92, 114), chaud = rgb(70, 34, 0) },
	{ ciel = { rgb(255, 212, 164), rgb(255, 168, 146), rgb(238, 124, 148), rgb(162, 96, 166), rgb(96, 74, 150) }, soleil = 2.5, tour = rgb(118, 94, 120), chaud = rgb(66, 32, 10) },
	{ ciel = { rgb(255, 222, 130), rgb(255, 184, 88), rgb(238, 132, 78), rgb(172, 86, 100), rgb(94, 62, 112) }, soleil = 2.7, tour = rgb(122, 96, 98), chaud = rgb(80, 42, 0) },
	{ ciel = { rgb(255, 226, 140), rgb(228, 178, 108), rgb(160, 126, 118), rgb(88, 92, 126), rgb(50, 62, 104) }, soleil = 2.3, tour = rgb(96, 104, 102), chaud = rgb(56, 40, 0) },
	{ ciel = { rgb(255, 206, 134), rgb(255, 156, 94), rgb(222, 100, 80), rgb(150, 64, 98), rgb(80, 46, 98) }, soleil = 2.7, tour = rgb(120, 88, 96), chaud = rgb(80, 34, 0) },
	{ ciel = { rgb(255, 220, 206), rgb(240, 178, 194), rgb(180, 144, 204), rgb(112, 118, 190), rgb(70, 82, 152) }, soleil = 2.1, tour = rgb(112, 104, 134), chaud = rgb(50, 26, 10) },
	{ ciel = { rgb(224, 204, 128), rgb(176, 152, 118), rgb(124, 100, 136), rgb(76, 66, 124), rgb(44, 44, 94) }, soleil = 1.9, tour = rgb(98, 92, 122), chaud = rgb(40, 34, 0) },
	{ ciel = { rgb(255, 212, 160), rgb(255, 166, 140), rgb(216, 122, 156), rgb(116, 102, 182), rgb(60, 82, 154) }, soleil = 2.4, tour = rgb(98, 100, 130), chaud = rgb(56, 30, 8) },
	{ ciel = { rgb(255, 156, 66), rgb(232, 90, 50), rgb(150, 44, 54), rgb(82, 30, 60), rgb(40, 22, 48) }, soleil = 1.9, tour = rgb(112, 70, 82), chaud = rgb(80, 24, 0) },
	{ ciel = { rgb(248, 116, 190), rgb(180, 74, 196), rgb(108, 54, 178), rgb(60, 38, 132), rgb(28, 22, 74) }, soleil = 1.7, tour = rgb(98, 80, 134), chaud = rgb(40, 10, 40) },
	{ ciel = { rgb(178, 120, 234), rgb(116, 78, 196), rgb(68, 52, 146), rgb(36, 32, 94), rgb(16, 16, 48) }, soleil = 1.8, tour = rgb(94, 84, 134), chaud = rgb(30, 16, 40) },
}
-- ce que chaque moment enlève à la lumière du monde
local MOMENTS = { libre = 0, visee = -0.12, voyage = 0, vedette = -0.35 }

---------------------------------------------------------------- réglages fixes
local couleurs, halo, vedette
local function regler()
	if vedette then
		return
	end
	pcall(function() -- anciens fichiers : l'éclairage converti par Studio
		(Lighting :: any).LightingStyle = (Enum :: any).LightingStyle.Realistic
	end)
	pcall(function() -- la fluidité avant tout
		(Lighting :: any).PrioritizeLightingQuality = false
	end)
	for _, o in Lighting:GetChildren() do
		if o.ClassName == "ColorGradingEffect" then
			o:Destroy()
		end
	end
	Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = 0.55, 0.3
	Lighting.ColorShift_Bottom = Color3.new()
	Lighting.ShadowSoftness = 0.2
	Lighting.GlobalShadows = true
	couleurs, halo = Lighting:FindFirstChild("Couleurs"), Lighting:FindFirstChild("Halo")
	if couleurs then
		couleurs.Brightness, couleurs.Contrast, couleurs.Saturation, couleurs.TintColor = 0, 0.06, 0.06, rgb(255, 248, 240)
	end
	if halo then
		halo.Intensity, halo.Size, halo.Threshold = 0.22, 20, 1.6
	end
	vedette = Instance.new("ColorCorrectionEffect")
	vedette.Name = "Vedette"
	vedette.Parent = Lighting
end

---------------------------------------------------------------- le ciel
-- hauteur (0 : horizon, 1 : zénith) ; dos : 0 du côté du soleil, 1 à l'opposé
local HAUTEURS = { 0.02, 0.16, 0.36, 0.62, 1 }
local function teinte(ciel: { Color3 }, h: number, dos: number): Color3
	local c = ciel[1]
	for i = 1, 4 do
		if h >= HAUTEURS[i] then
			local u = math.clamp((h - HAUTEURS[i]) / (HAUTEURS[i + 1] - HAUTEURS[i]), 0, 1)
			u = u * u * (3 - 2 * u)
			c = ciel[i]:Lerp(ciel[i + 1], u)
		end
	end
	return c:Lerp(ciel[math.min(5, 2 + math.floor(h * 3))], dos * 0.35 * (1 - h))
end

local RAYON = 960
local domes: { [number]: BasePart } = {}
local dossier: Instance? = nil
local function dome(n: number): BasePart?
	if not domes[n] then
		local ciel = AMBIANCES[n].ciel
		local o = Maillages.dome(function(h, dos)
			return teinte(ciel, h, dos)
		end)
		if not o then
			return nil
		end
		o.Name = "Dome" .. n
		domes[n] = o
	end
	return domes[n]
end
-- Vrai si le ciel en dégradé est possible ici (sinon la ville garde ses panneaux).
function Lumiere.ciel(parent: Instance): boolean
	local o = dome(0)
	if o then
		dossier = parent
		o.Parent = parent
	end
	return o ~= nil
end

---------------------------------------------------------------- chaque image
local ambiance, precedente, fondu = 0, 0, 1
local moment, ombre = "libre", 0
local ici: { soleil: number, tour: Color3, chaud: Color3, expo: number, ombre: number } = { soleil = AMBIANCES[0].soleil, tour = AMBIANCES[0].tour, chaud = AMBIANCES[0].chaud, expo = 0, ombre = 0 }

-- 0 : village, sinon le numéro du monde.
function Lumiere.monde(n: number)
	if n ~= ambiance and AMBIANCES[n] then
		if domes[precedente] and precedente ~= ambiance and precedente ~= n then
			domes[precedente].Parent = nil
		end
		precedente, ambiance, fondu = ambiance, n, 0
	end
end
-- sec : tout de suite, sans glisser (derrière un fondu).
function Lumiere.couper()
	fondu = 1
	local a = AMBIANCES[ambiance]
	ici.soleil, ici.tour, ici.chaud = a.soleil, a.tour, a.chaud
end
function Lumiere.moment(nom: string)
	moment = nom
end
-- Le décor s'assombrit autour de la vedette : une seule chose reste claire à l'écran. part : 0 à 1.
function Lumiere.vedette(part: number)
	ombre = math.clamp(part, 0, 1)
end

local function placer(o: BasePart, camera: Vector3, r: number, voile: number)
	local taille = (o:GetAttribute("Taille") :: Vector3) * r
	if o.Size ~= taille then
		o.Size = taille
	end
	o.CFrame = CFrame.new(camera.X, camera.Y * 0.2 + taille.Y / 2 - 0.09 * r * RAYON, camera.Z)
	o.Transparency = voile
	if o.Parent ~= dossier then
		o.Parent = dossier
	end
end

-- Dès l'écran de chargement : la lumière du village, sans son ciel.
function Lumiere.preparer()
	regler()
	local a = AMBIANCES[0]
	Lighting.Brightness, Lighting.ColorShift_Top = a.soleil, a.chaud
	Lighting.OutdoorAmbient, Lighting.Ambient = rgb(146, 118, 140), rgb(146, 118, 140)
end

function Lumiere.demarrer()
	regler()
	RunService:BindToRenderStep("Lumiere", Enum.RenderPriority.Camera.Value + 3, function(dt)
		local a = AMBIANCES[ambiance]
		local k = 1 - math.exp(-dt * 2.6)
		ici.soleil += (a.soleil - ici.soleil) * k
		ici.tour, ici.chaud = ici.tour:Lerp(a.tour, k), ici.chaud:Lerp(a.chaud, k)
		ici.expo += (MOMENTS[moment] - ici.expo) * (1 - math.exp(-dt * 6))
		ici.ombre += (ombre - ici.ombre) * (1 - math.exp(-dt * 7))
		local clair = 1 - 0.62 * ici.ombre
		Lighting.Brightness = ici.soleil * clair
		Lighting.OutdoorAmbient = Color3.new(ici.tour.R * clair, ici.tour.G * clair, ici.tour.B * clair)
		Lighting.Ambient = Color3.new(ici.tour.R * 0.55 * clair, ici.tour.G * 0.52 * clair, ici.tour.B * 0.6 * clair)
		Lighting.ColorShift_Top = ici.chaud
		Lighting.ExposureCompensation = ici.expo
		if not dossier then
			return
		end
		fondu = math.min(1, fondu + dt / (if moment == "voyage" then 0.55 else 1.1))
		local camera = workspace.CurrentCamera.CFrame.Position
		local neuf, vieux = dome(ambiance), domes[precedente]
		if neuf then
			local voile = 1 - fondu * fondu * (3 - 2 * fondu)
			placer(neuf, camera, if fondu < 1 then 0.985 else 1, voile)
			neuf.Color = Color3.new(1, 1, 1):Lerp(Color3.new(0.34, 0.3, 0.42), ici.ombre)
		end
		if vieux and vieux ~= neuf then
			if fondu < 1 then
				placer(vieux, camera, 1, 0)
			else
				vieux.Parent = nil
				precedente = ambiance
			end
		end
	end)
end

function Lumiere.teinteMonde(n: number, i: number): Color3
	return AMBIANCES[n].ciel[i]
end

Lumiere.BLANC = BLANC
return Lumiere
