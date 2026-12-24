-- Tout ce qui bouge autour d'un gant : couleurs de l'arc-en-ciel qui défilent, ronde des pierres et des anneaux, particules, lumière, traînée.
-- Que des textures livrées avec Roblox : rien à charger depuis un compte.
local RunService = game:GetService("RunService")

local EffetsGants = {}

-- arc : décalage dans l'arc-en-ciel ; tourne : la pièce fait la ronde autour du poing.
export type Piece = { piece: BasePart, membre: BasePart, decalage: CFrame, arc: number?, tourne: boolean }

local TOUR_ARC, TOUR_HALO = 3.2, 4.5 -- secondes pour un tour complet

function EffetsGants.teinte(rang: number, vif: number?): Color3
	return Color3.fromHSV((os.clock() / TOUR_ARC + rang * 0.13) % 1, vif or 0.75, 1)
end

function EffetsGants.peindre(pieces: { Piece }, t: number)
	for _, p in pieces do
		if p.arc then
			p.piece.Color = Color3.fromHSV((t / TOUR_ARC + p.arc * 0.13) % 1, if p.piece.Material == Enum.Material.Neon then 0.75 else 0.5, 1)
		end
	end
end

---------------------------------------------------------------- animation
type Ronde = { pieces: { Piece }, actif: (() -> boolean)?, suite: { (number) -> () } }
local rondes: { Ronde } = {}
RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for i = #rondes, 1, -1 do
		local r = rondes[i]
		if not r.pieces[1].piece.Parent then -- gant enlevé
			rondes[i] = rondes[#rondes]
			rondes[#rondes] = nil
		elseif not r.actif or r.actif() then
			EffetsGants.peindre(r.pieces, t)
			for _, p in r.pieces do
				if p.tourne then
					local d = CFrame.new(0, math.sin(t * 2) * 0.05, 0) * CFrame.Angles(0, t / TOUR_HALO * 2 * math.pi, 0) * p.decalage
					local w = p.piece:FindFirstChildOfClass("Weld")
					if w then
						w.C0 = d
					else
						p.piece.CFrame = p.membre.CFrame * d
					end
				end
			end
			for _, f in r.suite do
				f(t)
			end
		end
	end
end)

function EffetsGants.animer(pieces: { Piece }, actif: (() -> boolean)?, suite: { (number) -> () }?)
	local bouge = suite ~= nil and #suite > 0
	for _, p in pieces do
		bouge = bouge or p.arc ~= nil or p.tourne
	end
	if bouge and pieces[1] then
		table.insert(rondes, { pieces = pieces, actif = actif, suite = suite or {} })
	end
end

---------------------------------------------------------------- particules
local DOSSIER = "rbxasset://textures/particles/"
local FEU, ETINCELLE, FUMEE, LUEUR, VORTEX = DOSSIER .. "fire_main.dds", DOSSIER .. "sparkles_main.dds", DOSSIER .. "smoke_main.dds", DOSSIER .. "forcefield_glow_main.dds", DOSSIER .. "forcefield_vortex_main.dds"
local BLANC = Color3.new(1, 1, 1)
local rgb = Color3.fromRGB
local N, S = NumberRange.new, NumberSequence.new

-- couleur : reçoit le gant, renvoie une ou deux teintes. bras : part de la manche. monte : accélération verticale.
type Recette = { texture: string, couleur: (any) -> (Color3, Color3?), taille: NumberSequence, debit: number, vie: NumberRange, vitesse: NumberRange, monte: number?, lumiere: number, clair: number?, colle: boolean?, bras: boolean?, cone: number?, tourne: number? }
local function accent(g)
	return g.accent, g.couleur:Lerp(g.accent, 0.5)
end
local RECETTES: { [string]: Recette } = {
	poussiere = { texture = FUMEE, couleur = function(g) return g.couleur:Lerp(rgb(220, 200, 170), 0.7) end, taille = S(0.3, 0.9), debit = 5, vie = N(0.5, 0.9), vitesse = N(0.3, 0.8), monte = 0.6, lumiere = 0, clair = 0.75 },
	feuilles = { texture = ETINCELLE, couleur = function(g) return g.couleur, rgb(230, 250, 140) end, taille = S(0.3, 0), debit = 8, vie = N(0.6, 1.1), vitesse = N(0.6, 1.6), monte = -2.5, lumiere = 0.3, tourne = 180 },
	etincelles = { texture = ETINCELLE, couleur = function(g) return BLANC, g.accent end, taille = S(0.34, 0), debit = 13, vie = N(0.3, 0.7), vitesse = N(0.6, 2), lumiere = 0.9, tourne = 120 },
	petales = { texture = ETINCELLE, couleur = accent, taille = S(0.4, 0.1), debit = 10, vie = N(0.9, 1.6), vitesse = N(0.8, 1.8), monte = -1.6, lumiere = 0.5, tourne = 220 },
	gouttes = { texture = LUEUR, couleur = function() return rgb(120, 190, 255) end, taille = S(0.22, 0.05), debit = 9, vie = N(0.4, 0.7), vitesse = N(1, 2), monte = -9, lumiere = 0.5 },
	bulles = { texture = LUEUR, couleur = function() return rgb(170, 235, 255), rgb(90, 190, 255) end, taille = S(0.14, 0.36), debit = 12, vie = N(0.7, 1.3), vitesse = N(0.3, 0.9), monte = 3, lumiere = 0.6 },
	givre = { texture = FUMEE, couleur = function() return rgb(220, 245, 255) end, taille = S(0.5, 1.2), debit = 9, vie = N(0.6, 1), vitesse = N(0.2, 0.7), monte = -1.8, lumiere = 0.5, clair = 0.72 },
	fumee = { texture = FUMEE, couleur = function(g) return if g.id == "ogre" then rgb(150, 230, 110) else rgb(245, 240, 235) end, taille = S(0.4, 1.5), debit = 10, vie = N(0.6, 1.1), vitesse = N(1.2, 2.4), monte = 3, lumiere = 0.2, clair = 0.62, bras = true, cone = 40 },
	numerique = { texture = ETINCELLE, couleur = accent, taille = S(0.2, 0.2), debit = 18, vie = N(0.4, 0.8), vitesse = N(0.2, 0.6), monte = 5, lumiere = 1 },
	feu = { texture = FEU, couleur = accent, taille = S(1, 0), debit = 26, vie = N(0.25, 0.5), vitesse = N(0.6, 1.8), monte = 5, lumiere = 0.9, tourne = 90 },
	flamme = { texture = FEU, couleur = function(g) return BLANC:Lerp(g.accent, 0.6), g.couleur end, taille = S(1.05, 0), debit = 28, vie = N(0.25, 0.55), vitesse = N(0.6, 1.8), monte = 5, lumiere = 1, tourne = 90 },
	braises = { texture = ETINCELLE, couleur = accent, taille = S(0.24, 0), debit = 16, vie = N(0.7, 1.3), vitesse = N(1, 3), monte = 4, lumiere = 1 },
	eclairs = { texture = ETINCELLE, couleur = function(g) return BLANC, g.accent end, taille = S(0.7, 0), debit = 26, vie = N(0.08, 0.2), vitesse = N(4, 10), lumiere = 1, tourne = 600 },
	etoiles = { texture = ETINCELLE, couleur = function(g) return BLANC, g.accent end, taille = S(0.55, 0), debit = 15, vie = N(0.7, 1.4), vitesse = N(0.4, 1.4), lumiere = 1, tourne = 60 },
	reacteur = { texture = FEU, couleur = function() return rgb(255, 214, 110), rgb(255, 90, 20) end, taille = S(0.9, 0), debit = 40, vie = N(0.15, 0.3), vitesse = N(7, 11), lumiere = 1, bras = true, cone = 10 },
	aura = { texture = LUEUR, couleur = accent, taille = S(2.6, 3.6), debit = 3, vie = N(0.8, 0.8), vitesse = N(0, 0), lumiere = 1, clair = 0.78, colle = true, tourne = 40 },
	trouNoir = { texture = VORTEX, couleur = accent, taille = S(3.4, 0.4), debit = 3, vie = N(0.9, 0.9), vitesse = N(0, 0), lumiere = 0.8, clair = 0.35, colle = true, tourne = 260 },
	prisme = { texture = ETINCELLE, couleur = function() return BLANC end, taille = S(0.5, 0), debit = 24, vie = N(0.5, 1), vitesse = N(0.8, 2.4), monte = 1.5, lumiere = 1, tourne = 160 },
}

local function fondu(clair: number): NumberSequence
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, clair), NumberSequenceKeypoint.new(0.6, clair), NumberSequenceKeypoint.new(1, 1) })
end

-- Toutes les couleurs d'un coup, pour les traînées.
local ARC: ColorSequence
do
	local t = {}
	for i = 0, 6 do
		table.insert(t, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6 % 1, 0.75, 1)))
	end
	ARC = ColorSequence.new(t)
end
EffetsGants.ARC = ARC

-- Une source de particules. g : ses couleurs (accent, couleur) ; ampleur : 1 pour un gant, plus pour tout le corps.
function EffetsGants.emetteur(nom: string, g, parent: Instance, ampleur: number?): ParticleEmitter
	local r, k = RECETTES[nom], ampleur or 1
	local e = Instance.new("ParticleEmitter")
	local c1, c2 = r.couleur(g)
	e.Name = nom
	e.Texture = r.texture
	e.Color = ColorSequence.new(c1, c2 or c1)
	e.Size = if k == 1 then r.taille else S(r.taille.Keypoints[1].Value * k, r.taille.Keypoints[#r.taille.Keypoints].Value * k)
	e.Transparency = fondu(r.clair or 0.1)
	e.Lifetime, e.Speed, e.Rate = r.vie, r.vitesse, r.debit * k
	e.LightEmission, e.LightInfluence = r.lumiere, if r.lumiere > 0.4 then 0 else 1
	e.LockedToPart = r.colle == true
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-(r.tourne or 30), r.tourne or 30)
	e.Acceleration = Vector3.new(0, r.monte or 0, 0)
	e.SpreadAngle = Vector2.new(r.cone or 180, r.cone or 180)
	e.EmissionDirection = Enum.NormalId.Top -- vers le coude
	e.Parent = parent
	return e
end

-- Allume les effets d'un gant porté par un joueur. Ils partent avec les pièces quand le gant est enlevé.
function EffetsGants.allumer(g, pieces: { Piece }, main: BasePart, bras: BasePart)
	local surMain, surBras = nil, nil
	for _, p in pieces do
		if not p.tourne then
			if p.membre == main then
				surMain = surMain or p.piece
			else
				surBras = surBras or p.piece
			end
		end
	end
	if not surMain or not surBras then
		return
	end
	local suite: { (number) -> () } = {}
	for _, nom in g.effets do
		local e = EffetsGants.emetteur(nom, g, if RECETTES[nom].bras then surBras else surMain)
		if g.arc then
			table.insert(suite, function()
				e.Color = ColorSequence.new(EffetsGants.teinte(2, 0.6), EffetsGants.teinte(4))
			end)
		end
	end
	if g.rarete >= 3 then -- le gant éclaire autour de lui
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = g.accent, 5 + g.rarete, 0.5 + g.rarete * 0.18, false
		l.Parent = surMain
		if g.arc then
			table.insert(suite, function()
				l.Color = EffetsGants.teinte(1)
			end)
		end
	end
	if g.rarete >= 4 then -- ruban derrière le poing
		local haut, bas = Instance.new("Attachment"), Instance.new("Attachment")
		haut.Position, bas.Position = Vector3.new(0, 0.5, 0), Vector3.new(0, -0.5, 0)
		haut.Parent, bas.Parent = surMain, surMain
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1 = haut, bas
		t.Color = if g.arc then ARC else ColorSequence.new(g.accent, g.couleur)
		t.Transparency = S(0.35, 1)
		t.WidthScale = S(1, 0.1)
		t.Lifetime = 0.18 + g.rarete * 0.03
		t.MinLength = 0.1
		t.LightEmission, t.LightInfluence, t.FaceCamera = 0.8, 0, true
		t.Parent = surMain
	end
	EffetsGants.animer(pieces, nil, suite)
end

return EffetsGants
