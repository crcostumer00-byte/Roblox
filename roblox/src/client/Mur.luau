-- Apparence des murs et façon de se briser. Tout est local au client : le serveur ne connaît que les PV.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Config = require(Partage.Config)
local Matieres = require(Partage.Matieres)
local Fracture = require(Partage.Fracture)
local Casse = require(Partage.Casse)
local Catalogue = require(Partage.Catalogue)

local L, H = Config.LARGEUR, Config.HAUTEUR
local ENCRE = Config.COULEURS.encre

local Mur = {}
Mur.__index = Mur

local dossier = Instance.new("Folder")
dossier.Name = "MursVisuels"
dossier.Parent = workspace

local function piece(parent: Instance, cf: CFrame, taille: Vector3, couleur: Color3, materiau: Enum.Material, transparence: number?): Part
	local p = Instance.new("Part")
	p.Size = taille
	p.CFrame = cf
	p.Color = couleur
	p.Material = materiau
	p.Transparency = transparence or 0
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function contour(parent: Instance): Highlight
	local h = Instance.new("Highlight")
	h.FillTransparency = 1
	h.OutlineColor = ENCRE
	h.OutlineTransparency = 0
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Parent = parent
	return h
end

local function varier(c: Color3, alea: () -> number, force: number): Color3
	local h, s, v = c:ToHSV()
	return Color3.fromHSV(h, s, math.clamp(v + (alea() - 0.5) * force, 0, 1))
end

-- Mur modélisé (importé par le kit 5_Murs), s'il est là.
local function source(id: string): Instance?
	local modeles = ReplicatedStorage:FindFirstChild("Modeles")
	return modeles and modeles:FindFirstChild("Mur_" .. id)
end

-- Traits d'encre et détails qui rendent chaque matière reconnaissable. z < 0 = derrière, z > 0 = face au joueur.
local function decorer(modele: Model, base: CFrame, m, alea)
	local e = m.epaisseur
	local face = e / 2 + 0.03
	local function trait(x, y, l, h, couleur, materiau, prof)
		return piece(modele, base * CFrame.new(x, y, face), Vector3.new(l, h, prof or 0.08), couleur or ENCRE, materiau or Enum.Material.SmoothPlastic)
	end
	if m.id == "papier" then -- porte shoji
		local bois = Color3.fromRGB(74, 46, 34)
		for i = 0, 6 do
			trait((i / 6 - 0.5) * (L - 0.4), H / 2, 0.3, H, bois, Enum.Material.Wood, 0.2)
		end
		for i = 0, 5 do
			trait(0, 0.2 + i / 5 * (H - 0.4), L, 0.3, bois, Enum.Material.Wood, 0.2)
		end
	elseif m.id == "carton" then
		trait(0, H / 2, L, 1.6, Color3.fromRGB(222, 190, 132))
		trait(-L / 2 + 3, 2.6, 0.25, 2.4)
		trait(-L / 2 + 4, 2.6, 0.25, 2.4)
	elseif m.id == "sable" then -- créneaux de château
		for i = 0, 4 do
			piece(modele, base * CFrame.new((i / 4 - 0.5) * (L - 2), H + 0.7, 0), Vector3.new(2, 1.4, e), m.couleur, m.materiau)
		end
		trait(0, 2.2, L, 0.12, Color3.fromRGB(190, 150, 90))
	elseif m.id == "verre" or m.id == "glace" or m.id == "cristal" then -- reflets
		for _, x in { -5, -3.8, 4 } do
			local r = piece(modele, base * CFrame.new(x, H / 2, face) * CFrame.Angles(0, 0, math.rad(-28)), Vector3.new(if x == -5 then 0.9 else 0.35, H * 0.72, 0.05), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
			r.Transparency = 0.35
		end
	elseif m.id == "bois" then
		for i = 1, 5 do
			trait((i / 6 - 0.5) * L, H / 2, 0.1, H)
		end
		trait(0, 2, L, 1, Color3.fromRGB(116, 70, 40), Enum.Material.Wood, 0.4)
		trait(0, H - 2, L, 1, Color3.fromRGB(116, 70, 40), Enum.Material.Wood, 0.4)
	elseif m.id == "beton" then
		trait(0, H / 3, L, 0.1)
		trait(0, H * 2 / 3, L, 0.1)
		for i = -1, 1, 2 do
			trait(i * L / 4, H / 2, 0.1, H)
		end
	elseif m.id == "acier" or m.id == "or" then -- rivets
		for i = 0, 6 do
			for _, y in { 0.8, H - 0.8 } do
				local r = piece(modele, base * CFrame.new((i / 6 - 0.5) * (L - 1.6), y, face), Vector3.new(0.7, 0.7, 0.7), varier(m.couleur, alea, 0.1), Enum.Material.Metal)
				r.Shape = Enum.PartType.Ball
			end
		end
		trait(0, H / 2, L, 0.12)
		trait(0, H / 2, 0.12, H)
	elseif m.id == "obsidienne" then -- veines de lave
		for _ = 1, 3 do
			local depart = Vector2.new((alea() - 0.5) * L * 0.8, H * (0.25 + alea() * 0.5))
			for _, s in Fracture.fissures(L, H, depart, 3, 6, alea) do
				local a, b = s[1], s[2]
				local d = b - a
				piece(modele, base * CFrame.new((a.X + b.X) / 2, (a.Y + b.Y) / 2, face) * CFrame.Angles(0, 0, math.atan2(d.Y, d.X)), Vector3.new(d.Magnitude + 0.1, s[3] + 0.08, 0.06), m.lueur, Enum.Material.Neon)
			end
		end
	end
end

-- base : pied du mur au centre ; l'axe -Z local va vers l'arrière du mur (sens du coup).
function Mur.nouveau(base: CFrame)
	return setmetatable({ base = base, id = nil, modele = nil, matiere = nil, pret = false, alea = math.random }, Mur)
end

function Mur:vider()
	if self.modele then
		self.modele:Destroy()
		self.modele = nil
	end
	self.pret = false
end

function Mur:construire(idMatiere: string, graine: number)
	self:vider()
	local m = Matieres.parId[idMatiere]
	local hasard = Random.new(graine)
	self.alea = function()
		return hasard:NextNumber()
	end
	self.matiere = m
	local base = self.base
	self.face = m.epaisseur / 2
	local original = source(idMatiere)
	if original then
		local copie = original:Clone()
		for _, p in copie:GetChildren() do
			if p.Name:find("^Debris_") then
				p:Destroy()
			end
		end
		local c = Catalogue["Mur_" .. idMatiere]
		self.face = math.min(c[4] + c[7] / 2, 1.4)
		copie:PivotTo(base)
		copie.Parent = dossier
		self.modele = copie
		return
	end
	local modele = Instance.new("Model")
	modele.Name = "Mur_" .. idMatiere
	if m.mode == "tubes" then
		local n = 14
		for i = 1, n do
			local x = ((i - 0.5) / n - 0.5) * L
			local h = H + self.alea() * 1.2
			local t = piece(modele, base * CFrame.new(x, h / 2, 0) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(h, 1.2, 1.2), varier(m.couleur, self.alea, 0.18), m.materiau)
			t.Shape = Enum.PartType.Cylinder
			for _, y in { 3, 6.2, 9.4 } do
				local noeud = piece(modele, base * CFrame.new(x, y + self.alea(), 0) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(0.18, 1.32, 1.32), Color3.fromRGB(66, 96, 40), Enum.Material.SmoothPlastic)
				noeud.Shape = Enum.PartType.Cylinder
			end
		end
	elseif m.mode == "briques" then
		piece(modele, base * CFrame.new(0, H / 2, -0.1), Vector3.new(L, H, m.epaisseur - 0.2), Color3.fromRGB(214, 200, 184), Enum.Material.Concrete)
		for _, b in Mur.briques() do
			piece(modele, base * CFrame.new(b.x, b.y, 0), Vector3.new(b.l - 0.14, b.h - 0.14, m.epaisseur), varier(m.couleur, self.alea, 0.2), Enum.Material.SmoothPlastic)
		end
	else
		piece(modele, base * CFrame.new(0, H / 2, 0), Vector3.new(L, H, m.epaisseur), m.couleur, m.materiau, m.transparence)
		decorer(modele, base, m, self.alea)
	end
	modele.WorldPivot = base
	self.contour = contour(modele)
	modele.Parent = dossier
	self.modele = modele
end

function Mur.briques()
	local r = {}
	local rangs, colonnes = 8, 6
	local h, l = H / rangs, L / colonnes
	for j = 0, rangs - 1 do
		local decale = j % 2 == 1
		for i = 0, if decale then colonnes else colonnes - 1 do
			local x, largeur = (i + 0.5) * l - L / 2, l
			if decale then
				x -= l / 2
				if i == 0 or i == colonnes then
					largeur = l / 2
					x += if i == 0 then l / 4 else -l / 4
				end
			end
			table.insert(r, { x = x, y = (j + 0.5) * h, l = largeur, h = h })
		end
	end
	return r
end

-- Le mur tombe du ciel. Bloque jusqu'à l'atterrissage.
function Mur:tomber()
	local modele = self.modele
	local hauteur = Instance.new("NumberValue")
	hauteur.Value = 46
	local connexion = hauteur.Changed:Connect(function(v)
		if modele.Parent then
			modele:PivotTo(self.base * CFrame.new(0, v, 0))
		end
	end)
	modele:PivotTo(self.base * CFrame.new(0, 46, 0))
	local t = TweenService:Create(hauteur, TweenInfo.new(Config.DUREE_CHUTE, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Value = 0 })
	t:Play()
	t.Completed:Wait()
	connexion:Disconnect()
	hauteur:Destroy()
	if self.modele == modele then
		modele:PivotTo(self.base)
		self.pret = true
	end
end

function Mur:local2d(point: Vector3): Vector2
	local p = self.base:PointToObjectSpace(point)
	return Vector2.new(math.clamp(p.X, -L / 2 + 1, L / 2 - 1), math.clamp(p.Y, 1, H - 1))
end

function Mur:faceAvant(p: Vector2): Vector3
	return (self.base * CFrame.new(p.X, p.Y, self.face)).Position
end

-- Fissures à l'encre + petit recul. intensite de 0 à 1.
function Mur:fissurer(point: Vector3, intensite: number)
	local modele = self.modele
	if not modele then
		return
	end
	local impact = self:local2d(point)
	local z = self.face + 0.08
	local segments = Fracture.fissures(L, H, impact, 5 + math.floor(intensite * 5), 3 + intensite * 7, self.alea)
	local couleur = Casse.recettes[self.matiere.id].onde or ENCRE
	for _, s in segments do
		local a, b, d = s[1], s[2], s[2] - s[1]
		piece(modele, self.base * CFrame.new((a.X + b.X) / 2, (a.Y + b.Y) / 2, z) * CFrame.Angles(0, 0, math.atan2(d.Y, d.X)), Vector3.new(d.Magnitude + 0.08, s[3], 0.08), couleur, Enum.Material.SmoothPlastic)
	end
	task.spawn(function()
		for i = 6, 0, -1 do
			if self.modele ~= modele or not modele.Parent then
				return
			end
			local a = i / 6 * (0.25 + intensite * 0.5)
			modele:PivotTo(self.base * CFrame.new((math.random() - 0.5) * a, 0, -a * (i % 2)))
			task.wait(0.03)
		end
	end)
end

-- Fabrique les débris (immobiles). Renvoie la liste { corps, centre2d, parts }.
function Mur:decouper(parent: Instance, impact: Vector2)
	local m, alea, base = self.matiere, self.alea, self.base
	local e = m.epaisseur
	local debris = {}
	local function ajouter(corps: BasePart, centre: Vector2, parts: { BasePart })
		for _, p in parts do
			p.CollisionGroup = "Debris"
			p.CanCollide = true
			if p ~= corps then
				local s = Instance.new("WeldConstraint")
				s.Part0, s.Part1 = corps, p
				s.Parent = corps
				p.Massless = true
			end
		end
		table.insert(debris, { corps = corps, centre = centre, parts = parts })
	end
	-- polygone 2D -> coins soudés entre eux
	local function polygone(poly, couleur)
		local centre = Fracture.centre(poly)
		local parts = {}
		for i, a in poly do
			local b = poly[i % #poly + 1]
			for _, w in Fracture.triangle(Vector3.new(centre.X, centre.Y, 0), Vector3.new(a.X, a.Y, 0), Vector3.new(b.X, b.Y, 0), e) do
				local p = Instance.new("WedgePart")
				p.Size, p.CFrame = w[1], base * w[2]
				p.Color, p.Material, p.Transparency = couleur, m.materiau, m.transparence or 0
				p.Anchored, p.CanTouch, p.CanQuery = true, false, false
				p.Parent = parent
				table.insert(parts, p)
			end
		end
		if parts[1] then
			ajouter(parts[1], centre, parts)
		end
	end

	local original = source(m.id)
	if original then -- débris modélisés : une grille un peu désordonnée de morceaux
		for _, q in Casse.morceaux(Casse.recettes[m.id], L, H, alea) do
			local modele = original:FindFirstChild(`Debris_{m.id}_{q.modele}`)
			if modele then
				local p = modele:Clone()
				p.Size = modele.Size * (q.longueur / math.max(modele.Size.X, modele.Size.Y, modele.Size.Z))
				p.CFrame = base * CFrame.new(q.x, q.y, q.z) * CFrame.Angles(q.angles.X, q.angles.Y, q.angles.Z)
				p.Parent = parent
				ajouter(p, Vector2.new(q.x, q.y), { p })
			end
		end
		if debris[1] then
			return debris
		end
	end

	if m.mode == "grains" then
		local cote = 1.5
		local nx, ny = math.floor(L / cote), math.floor(H / cote)
		for i = 0, nx - 1 do
			for j = 0, ny - 1 do
				local c = Vector2.new((i + 0.5) * cote - L / 2, (j + 0.5) * cote)
				local t = cote * (0.65 + alea() * 0.6)
				local p = piece(parent, base * CFrame.new(c.X, c.Y, (alea() - 0.5) * 0.6), Vector3.new(t, t, t), varier(m.couleur, alea, 0.14), m.materiau, m.transparence)
				if m.id == "gelee" or alea() < 0.6 then
					p.Shape = Enum.PartType.Ball
				end
				ajouter(p, c, { p })
			end
		end
	elseif m.mode == "planches" then
		local n = 9
		for i = 1, n do
			local x = ((i - 0.5) / n - 0.5) * L
			local coupe = math.clamp(impact.Y + (alea() - 0.5) * 4, 1.5, H - 1.5)
			for _, s in { { 0, coupe }, { coupe, H } } do
				local c = Vector2.new(x, (s[1] + s[2]) / 2)
				local p = piece(parent, base * CFrame.new(c.X, c.Y, 0), Vector3.new(L / n - 0.05, s[2] - s[1], e), varier(m.couleur, alea, 0.2), m.materiau)
				ajouter(p, c, { p })
			end
		end
		for _ = 1, 24 do -- échardes
			local c = impact + Vector2.new((alea() - 0.5) * 6, (alea() - 0.5) * 5)
			local p = piece(parent, base * CFrame.new(c.X, c.Y, 0.4) * CFrame.Angles(0, 0, alea() * 6), Vector3.new(0.2, 1 + alea() * 1.6, 0.2), varier(m.couleur, alea, 0.3), Enum.Material.Wood)
			ajouter(p, c, { p })
		end
	elseif m.mode == "tubes" then
		for i = 1, 14 do
			local x, y = ((i - 0.5) / 14 - 0.5) * L, 0
			while y < H - 0.5 do
				local h = math.min(2 + alea() * 3.5, H - y)
				local c = Vector2.new(x, y + h / 2)
				local p = piece(parent, base * CFrame.new(c.X, c.Y, 0) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(h, 1.2, 1.2), varier(m.couleur, alea, 0.2), m.materiau)
				p.Shape = Enum.PartType.Cylinder
				ajouter(p, c, { p })
				y += h
			end
		end
	elseif m.mode == "briques" then
		for _, b in Mur.briques() do
			local p = piece(parent, base * CFrame.new(b.x, b.y, 0), Vector3.new(b.l - 0.1, b.h - 0.1, e), varier(m.couleur, alea, 0.2), Enum.Material.SmoothPlastic)
			ajouter(p, Vector2.new(b.x, b.y), { p })
		end
	else -- feuilles, eclats, blocs, plaques : cellules de Voronoï
		local n = ({ feuilles = 20, eclats = 30, blocs = 20, plaques = 11 })[m.mode]
		for _, poly in Fracture.cellules(L, H, impact, n, alea) do
			polygone(poly, varier(m.couleur, alea, 0.16))
		end
	end
	return debris
end

-- Libère un morceau : il devient physique et part à sa vitesse.
local function liberer(d, v: Vector3, tour: Vector3, recette)
	for _, p in d.parts do
		p.Anchored = false
		p.CustomPhysicalProperties = PhysicalProperties.new(1, 0.6, recette.rebond, 1, 100)
	end
	if recette.flotte then -- le papier plane
		local attache = Instance.new("Attachment")
		attache.Parent = d.corps
		local force = Instance.new("VectorForce")
		force.Attachment0 = attache
		force.RelativeTo = Enum.ActuatorRelativeTo.World
		force.ApplyAtCenterOfMass = true
		force.Force = Vector3.new(0, d.corps.AssemblyMass * workspace.Gravity * recette.flotte, 0)
		force.Parent = d.corps
	end
	d.corps.AssemblyLinearVelocity = v
	d.corps.AssemblyAngularVelocity = tour
end

-- Casse le mur. gel = durée pendant laquelle les morceaux restent suspendus (arrêt sur image).
-- auSol(position, force) est appelé quand le gros des morceaux retombe.
function Mur:casser(point: Vector3, puissance: number, gel: number, auSol: ((Vector3, number) -> ())?)
	local m = self.matiere
	if not m then
		return
	end
	local recette = Casse.recettes[m.id]
	local impact = self:local2d(point)
	local base, alea = self.base, self.alea
	local modele = Instance.new("Model")
	modele.Name = "Debris"
	local debris = self:decouper(modele, impact)
	self:vider()
	local h = contour(modele)
	if source(m.id) then
		h.OutlineTransparency = 1 -- les débris modélisés ont déjà leur trait
	end
	for _, d in debris do -- le mur se bombe pendant le gel
		local ecart = d.centre - impact
		local f = math.exp(-ecart.Magnitude / 5)
		local cf = base * CFrame.new(ecart.X * 0.06, ecart.Y * 0.06, -1.6 * f) * base:Inverse()
		for _, p in d.parts do
			p.CFrame = cf * p.CFrame
		end
		local delai, v, tour = Casse.lancer(recette, ecart.X, ecart.Y, puissance, alea)
		d.delai, d.v, d.tour = delai, base:VectorToWorldSpace(v), tour
	end
	table.sort(debris, function(a, b)
		return a.delai < b.delai
	end)
	local fissures = nil
	if recette.onde then -- fissures lumineuses juste avant que tout parte
		fissures = Instance.new("Folder")
		for _, f in Fracture.fissures(L, H, impact, 11, 11, alea) do
			local a, b, e = f[1], f[2], f[2] - f[1]
			piece(fissures, base * CFrame.new((a.X + b.X) / 2, (a.Y + b.Y) / 2, self.face + 0.25) * CFrame.Angles(0, 0, math.atan2(e.Y, e.X)), Vector3.new(e.Magnitude + 0.1, f[3] + 0.05, 0.08), recette.onde, Enum.Material.Neon)
		end
		fissures.Parent = modele
	end
	modele.Parent = dossier

	task.delay(gel, function()
		local debut = os.clock()
		if fissures then
			task.delay(recette.attente, fissures.Destroy, fissures)
		end
		if auSol and recette.sol then
			for i, t in { 0.6, 0.85, 1.15 } do
				task.delay(t, auSol, (base * CFrame.new((alea() - 0.5) * L * 0.7, 0.4, -4 - i * 5)).Position, recette.sol)
			end
		end
		local suspendus = {}
		local i = 1
		while i <= #debris or #suspendus > 0 do
			local t = os.clock() - debut
			while i <= #debris and debris[i].delai <= t do
				local d = debris[i]
				i += 1
				if recette.suspens then
					d.origines = {}
					for k, p in d.parts do
						d.origines[k] = p.CFrame
					end
					table.insert(suspendus, d)
				else
					liberer(d, d.v, d.tour, recette)
				end
			end
			-- temps suspendu : les morceaux s'écartent doucement en tournant, puis partent d'un coup
			for k = #suspendus, 1, -1 do
				local d = suspendus[k]
				local u = t - d.delai
				if u >= recette.suspens then
					table.remove(suspendus, k)
					liberer(d, d.v, d.tour, recette)
				else
					local e = 1 - math.exp(-u * 7)
					local centre = d.origines[1].Position
					local cf = CFrame.new(centre + d.v * 0.05 * e) * CFrame.Angles(d.tour.X * 0.03 * u, d.tour.Y * 0.03 * u, 0) * CFrame.new(-centre)
					for n, p in d.parts do
						p.CFrame = cf * d.origines[n]
					end
				end
			end
			task.wait()
		end
		if recette.eclate then -- les gros blocs se brisent à leur tour
			task.wait(recette.eclate)
			for _, d in table.clone(debris) do
				local c = d.corps
				for _ = 1, 2 do
					local p = c:Clone()
					p:ClearAllChildren()
					p.Size = c.Size * (0.4 + alea() * 0.2)
					p.CFrame = c.CFrame * CFrame.new((alea() - 0.5) * c.Size.X, (alea() - 0.5) * c.Size.Y, 0)
					p.Parent = modele
					p.AssemblyLinearVelocity = c.AssemblyLinearVelocity + Vector3.new(alea() - 0.5, alea() * 0.7, alea() - 0.5) * 34
					p.AssemblyAngularVelocity = Vector3.new(alea() - 0.5, alea() - 0.5, alea() - 0.5) * 40
					table.insert(debris, { corps = p, parts = { p } })
				end
				if #d.parts == 1 then
					c.Size *= 0.6
				end
			end
		end
		task.wait(math.max(0, recette.duree - (os.clock() - debut)))
		h.Enabled = false
		for etape = 1, 8 do
			for _, d in debris do
				for _, p in d.parts do
					p.Transparency = math.max(p.Transparency, etape / 8)
				end
			end
			task.wait(0.04)
		end
		modele:Destroy()
	end)
	return modele
end

return Mur
