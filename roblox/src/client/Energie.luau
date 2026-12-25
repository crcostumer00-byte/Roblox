-- Le poing géant du coup : un vrai poing sculpté et bandé (outils/sculpture/poing.py), à la couleur de peau du joueur, suivi
-- d'une seule traînée. Autour de lui, presque rien : l'image reste pure. Sans maillages, il est fait de briques.
local RunService = game:GetService("RunService")

local Corps = require(script.Parent.Corps)
local Effets = require(script.Parent.Effets)
local Maillages = require(script.Parent.Maillages)
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local BLANC = Color3.new(1, 1, 1)
local PI = math.pi

local Energie = {}

local function doux(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

-- Couleur de plastique : la teinte reste, sans être criarde.
function Energie.franc(c: Color3, valeur: number): Color3
	local h, s = c:ToHSV()
	return Color3.fromHSV(h, math.min(s, 0.66), valeur)
end
local franc = Energie.franc

export type Morceau = { taille: Vector3, cf: CFrame, couleur: Color3, nx: number?, nz: number? }

-- Le poing de secours (et celui de l'écran de chargement), tourné vers -z : paume, dos à plots, quatre doigts repliés dont les plots regardent devant, pouce, manchette.
function Energie.poing(couleur: Color3, nuit: number): { Morceau }
	local vif, clair, moyen, ombre = franc(couleur, 0.9 * nuit), franc(couleur, 0.98 * nuit):Lerp(BLANC, 0.22 * nuit), franc(couleur, 0.74 * nuit), franc(couleur, 0.5 * nuit)
	local r: { Morceau } = { { taille = V(5.7, 4.8, 4.6), cf = CF(0, 0, 0.4), couleur = moyen } }
	local function brique(taille: Vector3, cf: CFrame, c: Color3, nx: number, nz: number) -- taille sans les plots
		table.insert(r, { taille = V(taille.X, taille.Y * 1.2, taille.Z), cf = cf * CF(0, taille.Y * 0.1, 0), couleur = c, nx = nx, nz = nz })
	end
	brique(V(5.6, 1, 4.2), CF(0, 2.9, 0.7), vif, 4, 4)
	for i = 0, 3 do
		local x, haut = -2.22 + i * 1.48, if i == 0 or i == 3 then -0.2 else 0
		brique(V(1.38, 1.1, 2.8), CF(x, 2.5 + haut, -2.2), clair, 1, 2)
		brique(V(1.38, 1.2, 2.6), CF(x, 0.7 + haut, -2.9) * A(-PI / 2, 0, 0), vif, 1, 2)
		brique(V(1.34, 0.9, 1.7), CF(x, -1.5 + haut, -2.5) * A(-PI / 2, 0, 0), moyen, 1, 1)
	end
	brique(V(3.6, 1, 1.4), CF(-0.9, -1.3, -3.5) * A(0, 0, 0.12) * A(0, PI / 2, 0) * A(0, -PI / 2, 0), clair, 1, 1)
	table.insert(r, { taille = V(3.6, 3.2, 1.6), cf = CF(0, 0, 3.4), couleur = ombre })
	brique(V(4.4, 1.3, 3.9), CF(0, 0, 4.6) * A(PI / 2, 0, 0), clair, 4, 4) -- manchette : ses plots regardent derrière
	return r
end

-- Fabrique les morceaux du poing, à la taille e. Renvoie les pièces, dans le même ordre.
function Energie.monter(parent: Instance, morceaux: { Morceau }, e: number): { BasePart }
	local pieces = {}
	for i, x in morceaux do
		local o: BasePart
		if x.nx then
			o = Maillages.brique(x.nx, x.nz :: number, x.taille * e, x.couleur)
		else
			o = Instance.new("Part")
			o.Material = Enum.Material.SmoothPlastic
			o.Anchored, o.CanCollide, o.CanTouch, o.CanQuery, o.CastShadow = true, false, false, false, false
			o.Size, o.Color = x.taille * e, x.couleur
		end
		o.CFrame = CF(0, -60, 0)
		o.Parent = parent
		pieces[i] = o
	end
	return pieces
end

---------------------------------------------------------------- outils
-- Fait vivre une scène : maj(t) à chaque image, jusqu'à ce qu'elle renvoie vrai.
local function animer(m: Model, maj: (number) -> boolean?)
	local t, lien = 0, nil
	lien = RunService.Heartbeat:Connect(function(dt)
		t += dt
		if not m.Parent or maj(t) then
			lien:Disconnect()
			m:Destroy()
		end
	end)
end
---------------------------------------------------------------- le poing géant
local PEAU, TISSU = rgb(232, 182, 146), rgb(232, 222, 206)
-- Couleur de peau d'un joueur : celle de son avatar.
function Energie.peau(joueur: Player?): Color3
	return Corps.peau(joueur and joueur.Character)
end

local S = NumberSequence.new
local ARC = ColorSequence.new({
	ColorSequenceKeypoint.new(0, rgb(240, 96, 84)), ColorSequenceKeypoint.new(0.25, rgb(246, 196, 74)), ColorSequenceKeypoint.new(0.5, rgb(96, 206, 110)),
	ColorSequenceKeypoint.new(0.75, rgb(86, 160, 240)), ColorSequenceKeypoint.new(1, rgb(190, 104, 230)),
})
-- Un ruban tendu entre deux points de la pièce porteuse. voile : transparence à la naissance.
local function ruban(porteur: BasePart, couleur: ColorSequence, voile: number, fin: number): (number, Vector3, number) -> ()
	local a, b, t = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Trail")
	a.Parent, b.Parent = porteur, porteur
	t.Attachment0, t.Attachment1 = a, b
	t.Color, t.LightEmission, t.LightInfluence = couleur, 0.15, 0.4
	t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, voile), NumberSequenceKeypoint.new(0.5, voile + (1 - voile) * 0.45), NumberSequenceKeypoint.new(1, 1) })
	t.WidthScale = S(1, fin)
	t.FaceCamera, t.MinLength = true, 0.4
	t.Parent = porteur
	return function(demi: number, centre: Vector3, vie: number)
		a.CFrame, b.CFrame = CF(centre + V(0, demi, 0)), CF(centre - V(0, demi, 0))
		t.Lifetime = vie
	end
end
local function porteur(parent: Instance): BasePart
	local o = Instance.new("Part")
	o.Name = "Sillage"
	o.Size, o.Transparency = V(0.2, 0.2, 0.2), 1
	o.Anchored, o.CanCollide, o.CanTouch, o.CanQuery, o.CastShadow = true, false, false, false, false
	o.CFrame = CF(0, -60, 0)
	o.Parent = parent
	return o
end

-- couleur : bandages et traînée. style (voir Cosmetiques) : arc = les couleurs défilent, sombre = poing noir ; un style acheté
-- teinte aussi la peau. trainee : longueur en studs derrière un poing de taille 1 ; 0 : aucune ; -1 : seulement l'air du poignet.
-- Renvoie poser(cadre, taille, t) ; le poing frappe vers -z.
function Energie.geant(parent: Instance, couleur: Color3, peau: Color3, style, trainee: number): (CFrame, number, number) -> ()
	local arc, nuit = style ~= nil and style.arc == true, if style ~= nil and style.sombre then 0.32 else 1
	local m = Instance.new("Model")
	m.Name = "PoingGeant"
	local vif, clair = franc(couleur, 0.92), franc(couleur, 1):Lerp(BLANC, 0.45)
	local teinteH, teinteS = couleur:ToHSV()
	local fort = Color3.fromHSV(teinteH, if teinteS < 0.12 then teinteS else math.clamp(teinteS * 1.15, 0.6, 0.88), 1) -- l'air du coup, franc mais mat
	if style then
		peau = franc(couleur, 0.95 * nuit)
	end
	local tons: { [string]: Color3 } = { peau = peau, bande = if style then franc(couleur, 1):Lerp(BLANC, 0.6) else TISSU:Lerp(vif, 0.16), queue = fort, ongle = peau:Lerp(rgb(255, 214, 204), 0.55) }
	local pieces, places, tailles = {}, {}, {}
	local modele = Maillages.modele("poing")
	if modele then
		for i, g in modele do -- la dernière pièce est la flamme d'air du poignet, translucide
			local o, air = g.piece:Clone(), g.nom == "queue"
			o.Color, o.CastShadow = tons[g.nom] or peau, trainee > 0 and not air
			if air then
				o.Transparency = if trainee == 0 then 1 elseif trainee > 0 then 0.6 else 0.45
			end
			o.CFrame = CF(0, -60, 0)
			o.Parent = m
			pieces[i], places[i], tailles[i] = o, g.cadre, g.piece.Size
		end
	else
		local morceaux = Energie.poing(couleur, if nuit < 1 then 0.5 else 1)
		pieces = Energie.monter(m, morceaux, 1)
		for i, x in morceaux do
			places[i], tailles[i] = x.cf, x.taille
		end
	end
	local sillage, voiles, fils = nil :: BasePart?, {}, {}
	if trainee > 0 then
		local p = porteur(m)
		sillage = p
		-- trois rubans l'un dans l'autre : bords doux, cœur clair
		local teinte = if arc then ARC else ColorSequence.new(fort, franc(couleur, 0.85))
		voiles = { { ruban(p, teinte, 0.76, 0), 1.5, 1 }, { ruban(p, teinte, 0.6, 0), 0.95, 0.85 }, { ruban(p, ColorSequence.new(clair), 0.35, 0), 0.4, 0.65 } }
		fils = { ruban(p, ColorSequence.new(clair), 0.35, 0.2), ruban(p, ColorSequence.new(clair), 0.35, 0.2) }
	end
	m.Parent = parent
	local taille, ici, avant, vitesse = 0, nil :: Vector3?, 0, 150
	return function(cf: CFrame, e: number, t: number)
		if math.abs(e - taille) > 0.002 then
			taille = e
			for i, o in pieces do
				o.Size = tailles[i] * e
			end
		end
		for i, o in pieces do
			o.CFrame = cf * CF(places[i].Position * e) * places[i].Rotation
			if arc then
				o.Color = Color3.fromHSV((t * 0.12 + (if i == 2 then 0.12 else 0)) % 1, if i == 2 then 0.22 else 0.55, 0.98)
			end
		end
		if sillage then
			if ici and t > avant then -- la traînée garde sa longueur, quelle que soit la vitesse
				vitesse += ((cf.Position - ici :: Vector3).Magnitude / (t - avant) - vitesse) * 0.3
			end
			ici, avant = cf.Position, t
			local vie = math.clamp(trainee * e / math.max(vitesse, 1), 0.03, 0.8)
			sillage.CFrame = cf * CF(0, 0, 4.4 * e)
			for _, x in voiles do
				x[1](x[2] * e, Vector3.zero, vie * x[3])
			end
			for i, fil in fils do
				local a = t * 9 + i * PI
				fil(0.1 * e, V(math.cos(a) * 2.6, math.sin(a) * 2.6, -2) * e, vie)
			end
		end
	end
end

---------------------------------------------------------------- la charge
-- La vraie main du joueur (nue ou gantée) grossit : tout ce qui est soudé dessus suit, du poignet vers les phalanges.
-- Renvoie aussi de combien elle peut grossir : un gros gant grandit moins, il ne doit jamais cacher le joueur.
local function main3D(main: BasePart): ((number) -> (), number)
	local personnage = main.Parent
	local pieces, envergure = {}, main.Size.Magnitude
	for _, w in if personnage then personnage:GetDescendants() else {} do
		if w:IsA("Weld") and w.Part0 == main and w.Part1 then
			table.insert(pieces, { o = w.Part1, w = w, c = w.C0, taille = w.Part1.Size })
			envergure = math.max(envergure, w.Part1.Size.Magnitude)
		end
	end
	return function(e: number)
		for _, p in pieces do
			if p.o.Parent then
				p.o.Size = p.taille * e
				p.w.C0 = CF(p.c.Position * e - V(0, (e - 1) * 0.3, 0)) * p.c.Rotation
			end
		end
	end, math.clamp(main.Size.Magnitude * 1.5 / envergure, 0.4, 1)
end

-- main : la main qui frappe ; sol : pied du joueur, le torii vers -z ; rang 1 à 3.
-- Renvoie { poing = fonction(taille voulue), exploser = fonction(), finir = fonction() }.
function Energie.charger(main: BasePart, sol: CFrame, couleur: Color3, rang: number, peau: Color3?, style)
	local m = Instance.new("Model")
	m.Name = "Energie"
	m.Parent = workspace
	local gonfler, ampleur = main3D(main)
	local voulu, taille, elan = 1, 1, 0 -- taille de la main : un ressort, elle dépasse puis se pose
	local onde, eclate = nil :: any, nil :: number?
	local depuis = sol
	local fini, dernier = false, 0
	local clair = franc(couleur, 1)
	local depart = os.clock()
	animer(m, function(t)
		local pas = 1 / 60
		elan += ((voulu - taille) * 160 - elan * 15) * pas
		taille += elan * pas
		if not eclate then
			if voulu > 1 and t - dernier > 0.05 then -- l'air est aspiré par le poing
				dernier = t
				Effets.aspirer(function()
					return main.Position
				end, 5 + 1.5 * rang, clair)
			end
			gonfler(math.max(0.2, taille + math.noise(t * 14, 3) * 0.05 * (taille - 1)))
		else
			-- au contact la main reprend sa taille, et le poing géant en jaillit
			local u = t - eclate
			gonfler(1 + (taille - 1) * math.exp(-u * 14))
			if onde then
				local g = 0.25 + 1.15 * (1 - math.exp(-u * 9))
				local loin = 5 + 11 * (1 - math.exp(-u * 7)) + u * u * 55
				onde(depuis * CF(0, 0.5 * g, -loin * 1) * A(0, 0, -1.4 * math.exp(-u * 6)), g, u + 0.01)
			end
		end
		if fini or (eclate ~= nil and t - eclate > 0.8) then
			gonfler(1)
			return true
		end
		return false
	end)
	return {
		poing = function(e: number)
			voulu = 1 + e * 2.7 * ampleur
		end,
		exploser = function()
			if not eclate then
				eclate = os.clock() - depart
				depuis = CF(main.Position) * sol.Rotation
				onde = Energie.geant(m, couleur, peau or PEAU, style, -1)
			end
		end,
		finir = function()
			fini = true
		end,
	}
end

---------------------------------------------------------------- le contact
-- face : point d'impact, +z vers le joueur. force 0 à 1. Un choc net : un anneau, des traits d'air, la poussière chassée des pieds.
function Energie.impact(face: CFrame, sol: CFrame, couleur: Color3, rang: number, force: number)
	local clair = franc(couleur, 0.98):Lerp(BLANC, 0.3)
	local grand = (0.8 + 0.4 * force) * (0.85 + rang * 0.2)
	Effets.sol = sol.Position.Y
	Effets.onde(face * CF(0, 0, -1.5), 0.8, 7.5 * grand, clair, 0.42)
	Effets.traits(face, 12 + rang * 2, 3 * grand, 6 * grand, clair, 0.34)
	Effets.nuages((sol * CF(0, 0.3, 0)).Position, sol.LookVector * 3, 9 + rang * 3, rgb(226, 206, 178), 0.9 + rang * 0.12)
	Effets.eclat(face.Position, 2.4 * grand, clair, 0.3)
	Effets.particules("cailloux", 5 + rang * 4, sol * CF(0, 0.4, 0.8), rgb(196, 176, 158), sol.Position.Y)
	Effets.pousser(-5 - 2 * rang)
end

return Energie
