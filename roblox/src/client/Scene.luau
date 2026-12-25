-- Objets de la révélation : l'œuf (deux moitiés sculptées), le socle à anneaux, les cercles de lumière et les rayons du fond.
-- Tous se règlent à chaque image ; ils partent avec leur parent.
local Maillages = require(script.Parent.Maillages)
local Bestiaire = require(script.Parent.Bestiaire)
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local BLANC = Color3.new(1, 1, 1)
local PI = math.pi

local Scene = {}

local function poserPiece(g, parent: Instance, couleur: Color3): BasePart
	local o = g.piece:Clone()
	o.Color = if o.Material == Enum.Material.Neon then Maillages.neon(couleur) else couleur
	o.CFrame, o.Parent = CF(0, -400, 0), parent
	return o
end

---------------------------------------------------------------- l'œuf
-- Renvoie poser(cadre, taille, etire, chapeau) et teindre(couleur du motif). etire : 1 au repos, moins écrasé, plus étiré ; chapeau : où est passée la
-- moitié du haut quand l'œuf s'ouvre (nil : fermé).
export type PoserOeuf = (CFrame, number, number?, CFrame?) -> ()
function Scene.oeuf(parent: Instance, clair: Color3, motif: Color3): (PoserOeuf, (Color3) -> ())
	local modele = Maillages.modele("oeuf")
	if modele then
		local pieces = {}
		for i, g in modele do
			local o = poserPiece(g, parent, if g.nom:find("motif") then motif else clair)
			o.CastShadow = true
			pieces[i] = { o = o, motif = g.nom:find("motif") ~= nil, haut = g.nom:sub(1, 4) == "haut", lieu = g.cadre.Position, taille = g.piece.Size }
		end
		return function(cf: CFrame, e: number, etire: number?, chapeau: CFrame?)
			local y = etire or 1
			local x = 1 / math.sqrt(y)
			local forme = V(x, y, x) * e
			for _, p in pieces do
				p.o.Size = p.taille * forme
				p.o.CFrame = (if p.haut and chapeau then chapeau else cf) * CF(p.lieu * forme)
			end
		end, function(c: Color3)
			for _, p in pieces do
				if p.motif then
					p.o.Color = c
				end
			end
		end
	end
	-- sans maillages : une pile de disques
	local p = { parent = parent, origine = CFrame.identity, pieces = {} }
	for i, l in { 1.9, 2.7, 3.1, 3.2, 3.05, 2.7, 2.1, 1.2 } do
		Bestiaire.piece(p, V(l, 0.55, l), CF(0, (i - 0.5) * 0.54, 0), if i == 4 or i == 6 then motif else clair, "tube")
	end
	local lieux, tailles = {}, {}
	for i, o in p.pieces do
		lieux[i], tailles[i] = o.CFrame, o.Size
	end
	return function(cf: CFrame, e: number, _, chapeau: CFrame?)
		for i, o in p.pieces do
			o.Size = tailles[i] * e
			o.CFrame = (if i > 4 and chapeau then chapeau else cf) * CF(lieux[i].Position * e) * lieux[i].Rotation
		end
	end, function(c: Color3)
		p.pieces[4].Color, p.pieces[6].Color = c, c
	end
end

---------------------------------------------------------------- le socle
-- Renvoie poser(cadre du dessus, rayon) et teindre(couleur).
function Scene.socle(parent: Instance, couleur: Color3): ((CFrame, number) -> (), (Color3) -> ())
	local modele = Maillages.modele("socle")
	local pieces = {}
	if modele then
		for i, g in modele do
			local anneau = g.nom:sub(1, 6) == "cercle"
			pieces[i] = { o = poserPiece(g, parent, if anneau then couleur elseif g.nom == "base" then Color3.fromRGB(74, 62, 96) else Color3.fromRGB(232, 222, 238)), anneau = anneau, lieu = g.cadre.Position, taille = g.piece.Size }
		end
	else
		local p = { parent = parent, origine = CFrame.identity, pieces = {} }
		local o = Bestiaire.piece(p, V(2, 0.25, 2), CF(0, -0.14, 0), couleur, "tube")
		pieces[1] = { o = o, anneau = false, lieu = V(0, -0.14, 0), taille = o.Size, tourne = o.CFrame.Rotation }
	end
	return function(cf: CFrame, r: number)
		for _, p in pieces do
			p.o.Size = p.taille * r
			p.o.CFrame = cf * CF(p.lieu * r) * ((p :: any).tourne or CFrame.identity)
		end
	end, function(c: Color3)
		for _, p in pieces do
			if p.anneau then
				p.o.Color = Maillages.neon(c)
			end
		end
	end
end

---------------------------------------------------------------- cercles de lumière
-- Un anneau lumineux fin. Renvoie poser(cadre, rayon, force 0 à 1, couleur) ; l'axe Y traverse l'anneau.
function Scene.cercle(parent: Instance, couleur: Color3, epais: number?): (CFrame, number, number, Color3?) -> ()
	local modele = Maillages.modele("anneau")
	if not modele then
		return function() end
	end
	local o = modele[1].piece:Clone()
	o.Material, o.Color, o.CastShadow = Enum.Material.Neon, Maillages.neon(couleur), false
	o.CFrame, o.Parent = CF(0, -400, 0), parent
	local h = epais or 0.12
	return function(cf: CFrame, r: number, force: number, c: Color3?)
		o.Size = V(r * 2, math.max(0.04, h), r * 2)
		o.Transparency = 1 - math.clamp(force, 0, 1)
		o.CFrame = cf
		if c then
			o.Color = Maillages.neon(c)
		end
	end
end

---------------------------------------------------------------- rayons du fond
-- Un éventail de voiles doux derrière la vedette. Renvoie poser(centre tourné vers la caméra, longueur, force 0 à 1, tour, couleur).
function Scene.rayons(parent: Instance, n: number, couleur: Color3): (CFrame, number, number, number, Color3?) -> ()
	local p = Instance.new("Part")
	p.Name, p.Transparency, p.Size = "Rayons", 1, V(0.2, 0.2, 0.2)
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.CFrame = CF(0, -400, 0)
	local milieu = Instance.new("Attachment")
	milieu.Parent = p
	local voiles = {}
	for i = 1, n do
		local bout, b = Instance.new("Attachment"), Instance.new("Beam")
		bout.Parent = p
		b.Attachment0, b.Attachment1, b.Segments, b.FaceCamera = milieu, bout, 1, true
		b.LightEmission, b.LightInfluence, b.Width0 = 0.75, 0, 0
		b.Parent = p
		voiles[i] = { bout = bout, b = b }
	end
	p.Parent = parent
	return function(cf: CFrame, long: number, force: number, tour: number, c: Color3?)
		p.CFrame = cf
		local teinte = c or couleur
		for i, r in voiles do
			local a = tour + i / n * 2 * PI
			local l = long * (if i % 2 == 0 then 1 else 0.72)
			r.bout.Position = V(math.cos(a) * l, math.sin(a) * l, 0)
			r.b.Width1 = l * PI / n * (if i % 2 == 0 then 0.85 else 0.5)
			r.b.Color = ColorSequence.new(teinte:Lerp(BLANC, 0.35), teinte)
			local v = 1 - 0.42 * math.clamp(force, 0, 1)
			r.b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, v), NumberSequenceKeypoint.new(0.5, v + (1 - v) * 0.4), NumberSequenceKeypoint.new(1, 1) })
		end
	end
end

-- Une bille de lumière et son halo. Renvoie poser(position, rayon) ; rayon 0 : cachée.
function Scene.bille(parent: Instance, couleur: Color3): (Vector3, number) -> ()
	local boules = {}
	for i = 1, 2 do
		local o = Instance.new("Part")
		o.Shape, o.Material = Enum.PartType.Ball, Enum.Material.Neon
		o.Color = Maillages.neon(if i == 1 then couleur:Lerp(BLANC, 0.45) else couleur)
		o.Transparency = if i == 1 then 0 else 0.72
		o.Anchored, o.CanCollide, o.CanTouch, o.CanQuery, o.CastShadow = true, false, false, false, false
		o.CFrame, o.Parent = CF(0, -400, 0), parent
		boules[i] = o
	end
	return function(ou: Vector3, r: number)
		for i, o in boules do
			o.Size = Vector3.one * math.max(0.05, r * (if i == 1 then 2 else 3.4))
			o.CFrame = CF(if r > 0.03 then ou else V(0, -400, 0))
		end
	end
end

---------------------------------------------------------------- silhouette
-- La créature apparaît en ombre au contour blanc, puis prend ses couleurs. Renvoie regler(ombre 1 à 0).
function Scene.silhouette(modele: Model, contour: Color3): (number) -> ()
	local h = Instance.new("Highlight")
	h.Name = "Silhouette"
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.FillColor, h.OutlineColor = Color3.fromRGB(22, 16, 34), BLANC
	h.FillTransparency, h.OutlineTransparency = 0, 0
	h.Adornee, h.Parent = modele, modele
	return function(ombre: number)
		h.FillTransparency = 1 - math.clamp(ombre, 0, 1)
		h.OutlineColor = contour:Lerp(BLANC, 0.35 + 0.65 * ombre)
		h.OutlineTransparency = 0.25 * (1 - ombre)
	end
end

-- Lumière de studio sur la vedette : une clé chaude devant, une contre-lumière de sa couleur derrière.
function Scene.projecteurs(parent: Instance, couleur: Color3): (CFrame, number, number) -> ()
	local lampes = {}
	for i = 1, 2 do
		local p = Instance.new("Part")
		p.Name, p.Transparency, p.Size = "Projecteur", 1, V(0.2, 0.2, 0.2)
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		local l = Instance.new("SpotLight")
		l.Face, l.Angle, l.Shadows = Enum.NormalId.Front, 70, i == 1
		l.Color = if i == 1 then Color3.fromRGB(255, 238, 214) else couleur
		l.Parent, p.Parent = p, parent
		lampes[i] = { p = p, l = l }
	end
	-- centre : milieu de la vedette, +z vers la caméra ; r : son rayon
	return function(centre: CFrame, r: number, force: number)
		for i, x in lampes do
			local ou = centre * (if i == 1 then CF(-r * 1.6, r * 1.9, r * 2.6) else CF(r * 1.9, r * 2.2, -r * 2.4))
			x.p.CFrame = CFrame.lookAt(ou.Position, centre.Position)
			x.l.Range, x.l.Brightness = math.min(60, r * 7), (if i == 1 then 1.3 else 2.4) * force
		end
	end
end

return Scene
