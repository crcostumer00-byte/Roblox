-- Tout ce qui entoure un monstre géant : braises, flammes, givre ou pétales selon son élément, souffle à la gueule quand il rugit,
-- blocs en orbite, cercle de briques lumineuses au sol, colonne de lumière des DIVINO, éclairs lents, onde du rugissement.
-- Et la lumière sous toutes les créatures. Que des textures livrées avec Roblox. Rien ne clignote : tout naît et meurt en fondu.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Biomes = require(ReplicatedStorage:WaitForChild("Partage").Biomes)
local Bestiaire = require(script.Parent.Bestiaire)
local Effets = require(script.Parent.Effets)
local Maillages = require(script.Parent.Maillages)
local Sons = require(script.Parent.Sons)
local Squelette = require(script.Parent.Squelette)
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local N, TAU = NumberRange.new, math.pi * 2

local EffetsMonstres = {}

local DOSSIER = "rbxasset://textures/particles/"
local FEU, ETINCELLE, FUMEE, LUEUR, VORTEX = DOSSIER .. "fire_main.dds", DOSSIER .. "sparkles_main.dds", DOSSIER .. "smoke_main.dds", DOSSIER .. "forcefield_glow_main.dds", DOSSIER .. "forcefield_vortex_main.dds"

---------------------------------------------------------------- recettes, pour un monstre de 36 studs de haut
-- taille : au début et à la fin ; monte : accélération verticale ; clair : transparence ; lumiere : part de lumière ajoutée.
type Recette = { texture: string, taille: { number }, debit: number, vie: NumberRange, vitesse: NumberRange, monte: number?, clair: number?, lumiere: number?, tourne: number?, cone: number?, frein: number?, colle: boolean? }
local RECETTES: { [string]: Recette } = {
	braises = { texture = ETINCELLE, taille = { 1.4, 0 }, debit = 42, vie = N(1.4, 3), vitesse = N(2, 7), monte = 5, lumiere = 0.8, tourne = 90 },
	flammes = { texture = FEU, taille = { 6, 0.8 }, debit = 42, vie = N(0.7, 1.4), vitesse = N(2, 6), monte = 13, clair = 0.25, lumiere = 0.7, tourne = 60 },
	fumee = { texture = FUMEE, taille = { 4, 10 }, debit = 8, vie = N(2, 3.6), vitesse = N(1, 4), monte = 3, clair = 0.72, tourne = 25 },
	petales = { texture = ETINCELLE, taille = { 1.2, 0.7 }, debit = 26, vie = N(2.6, 5), vitesse = N(3, 7), monte = -1.4, lumiere = 0.25, tourne = 160, frein = 0.6 },
	ames = { texture = LUEUR, taille = { 2.6, 0 }, debit = 16, vie = N(1.2, 2.6), vitesse = N(1, 4), monte = 6, clair = 0.35, lumiere = 0.8 },
	givre = { texture = FUMEE, taille = { 4, 11 }, debit = 10, vie = N(1.8, 3.2), vitesse = N(2, 5), monte = -1.6, clair = 0.75, lumiere = 0.2, tourne = 20 },
	flocons = { texture = ETINCELLE, taille = { 0.9, 0.3 }, debit = 30, vie = N(2, 4), vitesse = N(2, 7), monte = -2.4, lumiere = 0.5, tourne = 80 },
	sable = { texture = FUMEE, taille = { 5, 12 }, debit = 12, vie = N(1.6, 2.8), vitesse = N(5, 11), monte = 1, clair = 0.74, frein = 1, tourne = 40 },
	spores = { texture = LUEUR, taille = { 1.2, 0.2 }, debit = 24, vie = N(2, 4.5), vitesse = N(1, 4), monte = 1.6, clair = 0.3, lumiere = 0.6 },
	bulles = { texture = LUEUR, taille = { 0.7, 1.7 }, debit = 20, vie = N(1.6, 3.2), vitesse = N(1, 3), monte = 6, clair = 0.4, lumiere = 0.5 },
	etincelles = { texture = ETINCELLE, taille = { 1.7, 0 }, debit = 22, vie = N(0.3, 0.7), vitesse = N(8, 20), clair = 0.1, lumiere = 0.9, tourne = 200, frein = 3 },
	etoiles = { texture = ETINCELLE, taille = { 1.5, 0 }, debit = 26, vie = N(1.8, 4), vitesse = N(0.5, 3), monte = 0.8, lumiere = 0.9, tourne = 50 },
	tourbillon = { texture = VORTEX, taille = { 30, 8 }, debit = 1.1, vie = N(2.4, 2.4), vitesse = N(0, 0), clair = 0.62, lumiere = 0.4, tourne = 70, colle = true },
	aura = { texture = LUEUR, taille = { 34, 42 }, debit = 1.2, vie = N(2.4, 2.4), vitesse = N(0, 0), clair = 0.8, lumiere = 0.5, tourne = 12, colle = true },
}
-- ce qui sort de la gueule pendant le rugissement
local SOUFFLES: { [string]: Recette } = {
	feu = { texture = FEU, taille = { 1.2, 6.5 }, debit = 34, vie = N(0.45, 0.85), vitesse = N(34, 52), monte = 8, clair = 0.45, lumiere = 0.4, tourne = 90, cone = 9, frein = 1.4 },
	fumee = { texture = FUMEE, taille = { 1.4, 8 }, debit = 26, vie = N(0.7, 1.2), vitesse = N(28, 46), monte = 3, clair = 0.7, lumiere = 0.12, tourne = 60, cone = 12, frein = 1.6 },
	eclats = { texture = ETINCELLE, taille = { 0.9, 0.1 }, debit = 40, vie = N(0.6, 1.2), vitesse = N(40, 70), monte = -4, clair = 0.2, lumiere = 0.5, tourne = 200, cone = 15, frein = 1.2 },
	rayon = { texture = LUEUR, taille = { 1.4, 3.6 }, debit = 40, vie = N(0.4, 0.7), vitesse = N(60, 85), clair = 0.6, lumiere = 0.45, cone = 4, frein = 0.6 },
}

-- Chaque monstre : ses deux couleurs, ce qui flotte autour de lui, son souffle, ses blocs en orbite, et ce qui brûle sur ses marques.
type Theme = { c1: Color3, c2: Color3, corps: { string }, souffle: { string }, orbite: string, marques: { [string]: string }?, foudre: Color3? }
local THEMES: { [string]: Theme } = {
	["1d"] = { c1 = rgb(255, 96, 150), c2 = rgb(255, 190, 214), corps = { "petales", "spores" }, souffle = { "eclats", "fumee" }, orbite = "lames", marques = { coeur = "ames", main = "petales", main2 = "petales" } },
	["1e"] = { c1 = rgb(70, 190, 255), c2 = rgb(170, 240, 255), corps = { "ames", "petales" }, souffle = { "fumee", "rayon" }, orbite = "ames", marques = { lame = "flammes", coeur = "ames", main = "ames" } },
	["2d"] = { c1 = rgb(255, 140, 50), c2 = rgb(224, 184, 120), corps = { "sable", "braises" }, souffle = { "fumee" }, orbite = "roches" },
	["2e"] = { c1 = rgb(255, 150, 30), c2 = rgb(255, 214, 90), corps = { "flammes", "braises" }, souffle = { "feu", "eclats" }, orbite = "flammes", marques = { dard = "ames" } },
	["3d"] = { c1 = rgb(90, 240, 110), c2 = rgb(190, 255, 150), corps = { "spores", "sable" }, souffle = { "fumee" }, orbite = "roches", marques = { coeur = "ames", main = "ames", main2 = "ames" } },
	["3e"] = { c1 = rgb(60, 230, 160), c2 = rgb(255, 200, 80), corps = { "petales", "etoiles" }, souffle = { "rayon", "eclats" }, orbite = "lames", marques = { coeur = "ames", queue = "ames" } },
	["4d"] = { c1 = rgb(255, 90, 40), c2 = rgb(255, 180, 90), corps = { "sable", "braises" }, souffle = { "feu" }, orbite = "roches", marques = { dard = "flammes" } },
	["4e"] = { c1 = rgb(170, 90, 255), c2 = rgb(255, 204, 90), corps = { "ames", "sable" }, souffle = { "fumee", "rayon" }, orbite = "runes", marques = { orbe = "flammes", main = "ames", coeur = "ames", queue = "ames" } },
	["5d"] = { c1 = rgb(90, 200, 255), c2 = rgb(220, 244, 255), corps = { "givre", "flocons" }, souffle = { "fumee", "eclats" }, orbite = "glace", marques = { coeur = "ames", main = "givre", main2 = "givre" } },
	["5e"] = { c1 = rgb(110, 214, 255), c2 = rgb(214, 246, 255), corps = { "flocons", "givre" }, souffle = { "rayon", "fumee" }, orbite = "glace", marques = { queue = "ames", coeur = "ames", main = "ames" } },
	["6d"] = { c1 = rgb(150, 255, 70), c2 = rgb(190, 90, 255), corps = { "spores", "fumee" }, souffle = { "fumee" }, orbite = "runes", marques = { coeur = "ames" } },
	["6e"] = { c1 = rgb(140, 255, 80), c2 = rgb(90, 200, 140), corps = { "fumee", "spores" }, souffle = { "fumee" }, orbite = "flammes", marques = { coeur = "ames", queue = "ames" } },
	["7d"] = { c1 = rgb(60, 230, 230), c2 = rgb(190, 255, 230), corps = { "bulles", "spores" }, souffle = { "fumee", "eclats" }, orbite = "ames", marques = { leurre = "ames" } },
	["7e"] = { c1 = rgb(255, 80, 120), c2 = rgb(80, 200, 230), corps = { "bulles", "fumee" }, souffle = { "fumee", "eclats" }, orbite = "roches", marques = { coeur = "ames" }, foudre = rgb(110, 210, 255) },
	["8d"] = { c1 = rgb(255, 84, 30), c2 = rgb(255, 180, 60), corps = { "flammes", "fumee" }, souffle = { "feu" }, orbite = "flammes", marques = { queue = "flammes", coeur = "ames" } },
	["8e"] = { c1 = rgb(255, 92, 24), c2 = rgb(255, 176, 60), corps = { "flammes", "braises", "fumee" }, souffle = { "feu", "eclats" }, orbite = "roches", marques = { lame = "flammes", coeur = "ames", queue = "flammes", main = "braises" } },
	["9d"] = { c1 = rgb(255, 50, 100), c2 = rgb(70, 220, 255), corps = { "etincelles", "fumee" }, souffle = { "rayon" }, orbite = "runes", marques = { coeur = "ames", queue = "etincelles", canonG = "ames", canonD = "ames" }, foudre = rgb(255, 110, 160) },
	["9e"] = { c1 = rgb(64, 220, 255), c2 = rgb(255, 60, 160), corps = { "etincelles", "etoiles" }, souffle = { "rayon", "eclats" }, orbite = "runes", marques = { coeur = "ames", main = "etincelles", orbe = "ames" }, foudre = rgb(110, 230, 255) },
	["10d"] = { c1 = rgb(120, 90, 255), c2 = rgb(120, 255, 220), corps = { "ames", "etoiles", "tourbillon" }, souffle = { "fumee", "rayon" }, orbite = "runes", marques = { lame = "ames", coeur = "ames", orbe = "ames" } },
	["10e"] = { c1 = rgb(170, 90, 255), c2 = rgb(110, 255, 220), corps = { "etoiles", "braises", "tourbillon" }, souffle = { "rayon", "feu" }, orbite = "etoiles", marques = { coeur = "ames", orbe = "etoiles", queue = "ames" }, foudre = rgb(200, 150, 255) },
}
function EffetsMonstres.couleurs(id: string): (Color3, Color3)
	local t = THEMES[id]
	return t.c1, t.c2
end

---------------------------------------------------------------- sources de particules
local function fondu(clair: number): NumberSequence
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.18, clair), NumberSequenceKeypoint.new(0.55, clair + (1 - clair) * 0.2), NumberSequenceKeypoint.new(1, 1) })
end
local function emetteur(nom: string, r: Recette, c1: Color3, c2: Color3, parent: Instance, k: number, debit: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = nom
	e.Texture = r.texture
	e.Color = ColorSequence.new(c1, c2)
	e.Size = NumberSequence.new(r.taille[1] * k, r.taille[2] * k)
	e.Transparency = fondu(r.clair or 0.1)
	e.Lifetime, e.Rate = r.vie, r.debit * debit
	e.Speed = N(r.vitesse.Min * k, r.vitesse.Max * k)
	e.Acceleration = V(0, (r.monte or 0) * k, 0)
	e.LightEmission, e.LightInfluence = r.lumiere or 0, 0.3
	e.Rotation, e.RotSpeed = N(0, 360), N(-(r.tourne or 0), r.tourne or 0)
	e.SpreadAngle = Vector2.new(r.cone or 180, r.cone or 180)
	e.EmissionDirection = if r.cone then Enum.NormalId.Front else Enum.NormalId.Top
	e.Drag, e.LockedToPart = r.frein or 0, r.colle == true
	e.Parent = parent
	return e
end

local function lumiere(parent: Instance, couleur: Color3, portee: number, force: number): PointLight
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = couleur, portee, force, false
	l.Parent = parent
	return l
end

---------------------------------------------------------------- blocs en orbite et cercle au sol
-- forme : taille d'un bloc, couleur, brille ; rangs : { hauteur, rayon, tours par seconde, nombre } en part de la hauteur du monstre.
local ORBITES = {
	roches = { taille = function(i) local e = 1.5 + i % 3 * 0.8 return V(e, e * 0.8, e * 1.1) end, teinte = function(c, _, i) return c:Lerp(rgb(58, 50, 60), 0.72 + i % 2 * 0.12) end },
	glace = { taille = function(i) return V(0.8, 3 + i % 3 * 1.3, 0.8) end, teinte = function(c, d, i) return if i % 2 == 0 then d else c end, neon = true },
	lames = { taille = function(i) return V(1.7, 0.4, 1 + i % 2 * 0.5) end, teinte = function(c, d, i) return if i % 3 == 0 then d else c end },
	runes = { taille = function(i) return V(1.3, 2.2 + i % 2, 0.36) end, teinte = function(c, d, i) return if i % 3 == 0 then d else c end, neon = true },
	flammes = { taille = function(i) local e = 0.9 + i % 3 * 0.35 return V(e, e, e) end, teinte = function(c, d, i) return if i % 2 == 0 then d else c end, neon = true },
	ames = { taille = function(i) local e = 1 + i % 2 * 0.5 return V(e, e * 1.5, e) end, teinte = function(c, d, i) return if i % 2 == 0 then d else c end, neon = true },
	etoiles = { taille = function(i) local e = 0.7 + i % 4 * 0.4 return V(e, e, e) end, teinte = function(c, d, i) return if i % 3 == 0 then rgb(255, 226, 140) elseif i % 3 == 1 then d else c end, neon = true },
}

-- Une brique décorative, déplacée à chaque image avec les autres.
local function brique(parent: Instance, nx: number, nz: number, taille: Vector3, couleur: Color3, neon: boolean?, clair: number?): BasePart
	local o = Maillages.brique(nx, nz, taille, if neon then Maillages.neon(couleur) else couleur)
	if neon then
		o.Material = Enum.Material.Neon
	end
	o.Transparency, o.CFrame, o.CastShadow, o.Parent = clair or 0, CF(0, -300, 0), false, parent
	return o
end

local function orbite(parent: Instance, theme: Theme, h: number, rayon: number, nombre: number)
	local f = ORBITES[theme.orbite]
	local pieces, cadres = {}, {}
	for i = 1, nombre do
		pieces[i] = brique(parent, 1, 1, f.taille(i) * h / 36, f.teinte(theme.c1, theme.c2, i), f.neon)
	end
	return function(_, cf: CFrame, t: number, r: number)
		for i = 1, nombre do
			-- deux ceintures penchées qui tournent en sens contraire ; au rugissement elles s'écartent et montent
			local sens = if i % 2 == 0 then 1 else -1
			local a = i / nombre * TAU + t * sens * 0.32
			local y = h * (0.42 + sens * 0.1 + 0.05 * math.sin(t * 0.8 + i * 2.1) + 0.1 * r)
			local d = rayon * (0.92 + 0.12 * math.sin(i * 5.3) + 0.22 * r)
			cadres[i] = cf * CF(0, y, 0) * A(sens * 0.22, 0, sens * 0.14) * A(0, a, 0) * CF(0, 0, d) * A(math.sin(t * 0.7 + i) * 0.4, t * 0.5 + i, 0.2 * sens)
		end
		workspace:BulkMoveTo(pieces, cadres, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

local function cercle(parent: Instance, theme: Theme, rayon: number)
	local pieces, cadres, dehors, dedans = {}, {}, 20, 12
	for i = 1, dehors + dedans do
		local grand = i <= dehors
		local l = TAU * rayon * (if grand then 1 else 0.74) / (if grand then dehors else dedans)
		pieces[i] = brique(parent, 1, 2, if grand then V(l * 0.62, 0.35, 0.8) else V(l * (if i % 3 == 0 then 0.7 else 0.24), 0.35, 0.55), if grand then theme.c1 else theme.c2, true, 0.15)
	end
	return function(_, cf: CFrame, t: number, r: number)
		for i = 1, #pieces do
			local grand = i <= dehors
			local a = if grand then i / dehors * TAU + t * 0.16 else i / dedans * TAU - t * 0.24
			local leve = 0.3 + 0.12 * math.sin(t * 1.4 + a * 3) + r * (0.6 + 0.5 * math.sin(a * 4 + t * 5))
			cadres[i] = cf * A(0, a, 0) * CF(0, leve, rayon * (if grand then 1 else 0.74) * (1 + 0.14 * r))
		end
		workspace:BulkMoveTo(pieces, cadres, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- Colonne de lumière d'un DIVINO, visible de loin.
local function colonne(parent: Instance, theme: Theme, rayon: number, h: number)
	local pieces, cadres = {}, {}
	for i, q in { { 0.62, 0.955 }, { 0.36, 0.93 } } do
		local o = Instance.new("Part")
		o.Shape, o.Material, o.Color = Enum.PartType.Cylinder, Enum.Material.Neon, Maillages.neon(if i == 1 then theme.c1 else theme.c2)
		o.Size, o.Transparency = V(h * 3.4, rayon * 2 * q[1], rayon * 2 * q[1]), q[2]
		o.Anchored, o.CanCollide, o.CanTouch, o.CanQuery, o.CastShadow = true, false, false, false, false
		o.Name, o.Parent = "Colonne", parent
		pieces[i] = o
	end
	return function(_, cf: CFrame, t: number, r: number)
		for i, o in pieces do
			cadres[i] = CF(cf.Position + V(0, h * 1.7, 0)) * A(0, 0, math.pi / 2)
			o.Transparency = (if i == 1 then 0.955 else 0.93) + 0.015 * math.sin(t * 0.9 + i) - 0.05 * r
		end
		workspace:BulkMoveTo(pieces, cadres, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- Éclairs : une ligne brisée de briques qui se dessine, tient, puis s'amincit. Jamais plus d'un toutes les deux secondes.
local function foudre(parent: Instance, couleur: Color3, h: number, rayon: number)
	local SEGMENTS, DUREE = 7, 0.8
	local pieces, points = {}, {}
	for i = 1, SEGMENTS do
		pieces[i] = brique(parent, 1, 1, V(0.1, 0.1, 0.1), couleur, true, 1)
	end
	local debut, suivant, cache = -9, 0, true
	return function(_, cf: CFrame, t: number, r: number)
		if t > suivant then
			debut, suivant = t, t + (if r > 0.3 then 1 else 2.4 + math.random() * 2)
			cache = false
			local a, b = math.random() * TAU, math.random() * TAU
			local de, vers = V(math.cos(a) * rayon * 0.35, h * (0.6 + math.random() * 0.35), math.sin(a) * rayon * 0.35), V(math.cos(b) * rayon * 1.05, h * math.random() * 0.25, math.sin(b) * rayon * 1.05)
			for i = 0, SEGMENTS do
				local u = i / SEGMENTS
				points[i] = de:Lerp(vers, u) + V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * h * 0.2 * math.sin(u * math.pi)
			end
		end
		local age = (t - debut) / DUREE
		if age > 1 then
			if not cache then
				cache = true
				for _, o in pieces do
					o.Transparency = 1
				end
			end
			return
		end
		for i, o in pieces do
			local x, y = cf * points[i - 1], cf * points[i]
			local g = h * 0.018 * (1 - age ^ 2)
			o.Transparency = if age * 3 > i / SEGMENTS then age * 0.5 else 1 -- le trait descend, puis s'efface
			o.Size = V(g, g, (y - x).Magnitude * 1.04)
			o.CFrame = CFrame.lookAt((x + y) / 2, y)
		end
	end
end

---------------------------------------------------------------- allumage
-- niveau : 1 (réduit, dans l'étable), 2 (socle), 3 (grandeur nature, avec tout). b : { modele, pieces, places } de Bestiaire.construire.
-- cote : rayon du cercle au sol, s'il doit rester sur une estrade.
function EffetsMonstres.allumer(b, id: string, niveau: number, cote: number?)
	local s = Bestiaire.squelette(b.places)
	local theme = THEMES[id]
	if not s or not theme then
		return
	end
	local h = s.haut
	local k = h / 36
	local calme = Effets.calme()
	local divin = Biomes.parId[id].rarete == 5
	local large = 0
	for i, l in b.places do
		large = math.max(large, math.abs(l.Position.X) + b.pieces[i].Size.X * 0.4, math.abs(l.Position.Z) + b.pieces[i].Size.Z * 0.4)
	end
	local rayon = math.clamp(large, h * 0.3, h * 0.62)
	local dossier = Instance.new("Model")
	dossier.Name = "Effets"
	dossier.Parent = b.modele
	-- une boîte invisible tient tout le corps : les particules naissent dedans et la suivent
	local corps = Instance.new("Part")
	corps.Name, corps.Transparency, corps.Anchored, corps.CanCollide, corps.CanTouch, corps.CanQuery, corps.CastShadow = "Aura", 1, true, false, false, false, false
	corps.Size = V(rayon * 1.5, h * 0.8, rayon * 1.5)
	corps.Parent = dossier
	table.insert(b.pieces, corps)
	table.insert(b.places, CF(0, h * 0.45, 0))
	table.insert(s.liens, { os = 1, cf = s.os[1].repos:Inverse() * CF(0, h * 0.45, 0) })

	local debit = ({ 0.35, 0.7, 1 })[niveau] * (if calme then 0.4 else 1)
	local milieu = Instance.new("Attachment") -- les grandes lueurs partent du centre, le reste de tout le corps
	milieu.Name, milieu.Parent = "Milieu", corps
	for i, nom in theme.corps do
		if niveau > 1 or i == 1 then
			local r = RECETTES[nom]
			emetteur(nom, r, if i % 2 == 1 then theme.c1 else theme.c2, if i % 2 == 1 then theme.c2 else theme.c1, if r.colle then milieu else corps, k, if r.colle then 1 else debit)
		end
	end
	if niveau > 1 then
		emetteur("aura", RECETTES.aura, theme.c1, theme.c2, milieu, k, 1)
	end
	local force = ({ 0.6, 0.75, 1 })[niveau]
	local lueur = lumiere(corps, theme.c1, math.min(60, h * 1.2), force)

	local function fixer(nom: string): Attachment?
		local piece, cf = Squelette.marque(s, nom, b.pieces)
		if not piece or not cf then
			return nil
		end
		local a = Instance.new("Attachment")
		a.Name, a.CFrame, a.Parent = nom, cf, piece
		return a
	end
	for nom, recette in theme.marques or {} do
		local a = fixer(nom)
		if a then
			emetteur(recette, RECETTES[recette], theme.c1, theme.c2, a, k * 0.62, debit)
		end
	end
	local souffles, feux = {}, {}
	if niveau > 1 then
		for i = 1, 5 do -- une gueule par tête
			local a = fixer(if i == 1 then "gueule" else "gueule" .. i)
			if a then
				for _, nom in theme.souffle do
					local e = emetteur("souffle", SOUFFLES[nom], theme.c2, theme.c1, a, k * (if i == 1 then 1 else 0.8), debit)
					e.Enabled = false
					table.insert(souffles, e)
				end
				if i == 1 then
					table.insert(feux, lumiere(a, theme.c2, math.min(60, h), 0))
				end
			end
		end
	end
	local souffle = false
	table.insert(s.suite, function(_, _, t, r)
		lueur.Brightness = force * (1 + 0.2 * math.sin(t * 1.1) + 1.3 * r)
		for _, l in feux do
			l.Brightness = 2.2 * force * r
		end
		if souffle ~= (r > 0.35) then
			souffle = r > 0.35
			for _, e in souffles do
				e.Enabled = souffle
			end
		end
	end)
	if niveau == 3 then
		table.insert(s.suite, orbite(dossier, theme, h, rayon * 1.12, if divin then 14 else 9))
		if divin then
			table.insert(s.suite, colonne(dossier, theme, rayon, h))
		end
		if theme.foudre and not calme then
			table.insert(s.suite, foudre(dossier, theme.foudre, h, rayon))
		end
	end
	if niveau > 1 then
		table.insert(s.suite, cercle(dossier, theme, cote or rayon * (if niveau == 3 then 1.06 else 0.9)))
	end
	-- le rugissement : son, onde de briques au sol, poussière, la caméra tremble si on est tout près
	table.insert(s.auCri, function(cf: CFrame)
		local d = (workspace.CurrentCamera.CFrame.Position - cf.Position).Magnitude
		if not corps:IsDescendantOf(workspace) or d > 170 then
			return
		end
		local pres = 1 - d / 170
		Sons.rugir(h, (0.35 + 0.65 * pres) * ({ 0.35, 0.6, 1 })[niveau])
		if niveau > 1 then
			for i = 0, if divin then 2 else 1 do
				task.delay(i * 0.35, Effets.onde, cf * CF(0, 0.8, 0) * A(math.pi / 2, 0, 0), rayon * 0.4, rayon * (1.9 - i * 0.3), if i % 2 == 0 then theme.c1 else theme.c2, 0.9)
			end
			Effets.secouer(0.9 * pres * (if niveau == 3 then 1 else 0.5))
		end
	end)
end

---------------------------------------------------------------- lumière sous chaque créature
-- Un halo doux à la couleur de sa rareté, posé au sol, une lampe, et quelques étincelles à partir d'EPICO.
function EffetsMonstres.halo(parent: Instance, sol: CFrame, rayon: number, rarete: number, couleur: Color3)
	local o = Instance.new("Part")
	o.Name, o.Transparency, o.Anchored, o.CanCollide, o.CanTouch, o.CanQuery, o.CastShadow = "Halo", 1, true, false, false, false, false
	o.Size, o.CFrame, o.Parent = V(rayon * 1.6, 0.2, rayon * 1.6), sol * CF(0, 0.25, 0), parent
	local centre = Instance.new("Attachment")
	centre.Parent = o
	local e = Instance.new("ParticleEmitter") -- une seule lueur à plat, qui se renouvelle en fondu
	e.Name, e.Texture, e.Color = "halo", LUEUR, ColorSequence.new(couleur)
	e.Size, e.Transparency = NumberSequence.new(rayon * 2.3, rayon * 2.7), fondu(0.45)
	e.Lifetime, e.Rate, e.Speed = N(3, 3), 1, N(0.02, 0.02)
	e.Orientation, e.EmissionDirection = Enum.ParticleOrientation.VelocityPerpendicular, Enum.NormalId.Top
	e.LightEmission, e.LightInfluence, e.LockedToPart, e.RotSpeed = 0.6, 0, true, N(8, 8)
	e.Parent = centre
	local lampe = Instance.new("Attachment")
	lampe.Position, lampe.Parent = V(0, rayon * 1.1, 0), o
	if rarete < 4 then -- un monstre a déjà sa propre lumière
		lumiere(lampe, couleur, math.min(60, rayon * 3.2), 0.5 + rarete * 0.2)
	end
	if rarete >= 2 then
		local r = table.clone(RECETTES.spores)
		r.debit = 1.5 + rarete * 1.5
		emetteur("poussiere", r, couleur, couleur:Lerp(Color3.new(1, 1, 1), 0.4), o, 0.34, if Effets.calme() then 0.4 else 1)
	end
	return o
end

for _, c in Biomes.creatures do
	assert(c.rarete < 4 or THEMES[c.id], c.id)
end

return EffetsMonstres
