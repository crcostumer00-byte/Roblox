-- Traînées de couleur : la comète du poing géant, les rubans des mains et des pieds pendant les coups, et la course.
-- Plusieurs couleurs voisines, franches mais mates (peu de lumière propre) : rien ne clignote et rien n'éblouit.
local V, CF = Vector3.new, CFrame.new
local BLANC = Color3.new(1, 1, 1)
local PI = math.pi

local Sillages = {}

local function teinte(h: number, s: number, v: number): Color3
	return Color3.fromHSV(h % 1, math.clamp(s, 0, 1), math.clamp(v, 0, 1))
end
-- Cinq couleurs, de la plus chaude à la plus froide, autour de la couleur du coup. arc : tout l'arc-en-ciel.
function Sillages.palette(c: Color3, arc: boolean?): { Color3 }
	if arc then
		return { teinte(0.98, 0.72, 1), teinte(0.09, 0.78, 1), teinte(0.15, 0.72, 1), teinte(0.42, 0.66, 0.92), teinte(0.57, 0.68, 1), teinte(0.78, 0.6, 1) }
	end
	local h, s = c:ToHSV()
	if s < 0.14 then -- un gant blanc ou gris : les couleurs du couchant
		h = 0.06
	end
	return { teinte(h, 0.76, 1), teinte(h + 0.07, 0.72, 1), teinte(h - 0.08, 0.72, 1), teinte(h + 0.15, 0.66, 1), teinte(h - 0.17, 0.62, 0.98) }
end

local function voile(a: number, b: number): NumberSequence
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(0.45, b), NumberSequenceKeypoint.new(1, 1) })
end
local PLEIN_POINTE = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.12, 1), NumberSequenceKeypoint.new(0.55, 0.72), NumberSequenceKeypoint.new(1, 0) })
local POINTE = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.62), NumberSequenceKeypoint.new(1, 0) })

local function suite(...: Color3): ColorSequence
	local l, k = { ... }, {}
	for i, c in l do
		k[i] = ColorSequenceKeypoint.new((i - 1) / (#l - 1), c)
	end
	return ColorSequence.new(k)
end

type Ruban = { t: Trail, a: Attachment, b: Attachment }
local function ruban(porteur: BasePart, couleurs: ColorSequence, transparence: NumberSequence, forme: NumberSequence, face: boolean): Ruban
	local a, b, t = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Trail")
	a.Parent, b.Parent = porteur, porteur
	t.Attachment0, t.Attachment1 = a, b
	t.Color, t.Transparency, t.WidthScale = couleurs, transparence, forme
	t.LightEmission, t.LightInfluence = 0.2, 0.25
	t.FaceCamera, t.MinLength = face, 0.3
	t.Parent = porteur
	return { t = t, a = a, b = b }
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

---------------------------------------------------------------- la comète du poing géant
-- Un cœur clair qui se teinte vers la queue, et des rubans de couleur qui s'enroulent autour en s'éloignant.
-- Renvoie suivre(cadre du poignet, taille, durée de vie des rubans).
function Sillages.comete(parent: Instance, couleur: Color3, arc: boolean?): (CFrame, number, number) -> ()
	local p = porteur(parent)
	local l = Sillages.palette(couleur, arc)
	local coeur = ruban(p, suite(l[1]:Lerp(BLANC, 0.7), l[2], l[1], l[3], l[5]), voile(0.12, 0.35), PLEIN_POINTE, true)
	local halo = ruban(p, suite(l[2], l[1], l[3]), voile(0.62, 0.78), PLEIN_POINTE, true)
	local tours: { Ruban } = {}
	for i, c in l do
		local voisine = l[i % #l + 1]
		tours[i] = ruban(p, suite(c:Lerp(BLANC, 0.3), c, voisine), voile(0.02, 0.25), POINTE, false)
	end
	local ici, chemin = nil :: Vector3?, 0
	return function(cadre: CFrame, e: number, vie: number)
		if ici then -- l'hélice est liée au chemin parcouru : elle reste immobile dans l'air pendant que le poing file
			chemin += math.min((cadre.Position - ici :: Vector3).Magnitude, 20)
		end
		ici = cadre.Position
		p.CFrame = cadre
		coeur.a.CFrame, coeur.b.CFrame = CF(0, 0.95 * e, 0), CF(0, -0.95 * e, 0)
		halo.a.CFrame, halo.b.CFrame = CF(0, 2 * e, 0), CF(0, -2 * e, 0)
		coeur.t.Lifetime, halo.t.Lifetime = vie, vie * 0.7
		for i, r in tours do
			local a = chemin / (4.2 * e) + i / #tours * PI * 2
			local loin, demi = (1.75 + 0.45 * (i % 2)) * e, 0.21 + 0.09 * (i % 2) -- rayon ; demi-largeur en angle
			r.a.CFrame = CF(math.cos(a - demi) * loin, math.sin(a - demi) * loin, 0)
			r.b.CFrame = CF(math.cos(a + demi) * loin, math.sin(a + demi) * loin, 0)
			r.t.Lifetime = vie * (0.72 + 0.1 * (i % 4))
		end
	end
end

---------------------------------------------------------------- mains et pieds
-- Ruban d'un coup : un large ruban de deux couleurs, un second décalé d'une couleur voisine, un cœur clair.
function Sillages.membre(membre: BasePart, couleur: Color3, duree: number)
	local l = Sillages.palette(couleur)
	local e = math.max(membre.Size.X, membre.Size.Z)
	local r = {
		ruban(membre, suite(l[1], l[2], l[4]), voile(0.12, 0.4), POINTE, true),
		ruban(membre, suite(l[3], l[5]), voile(0.25, 0.5), POINTE, true),
		ruban(membre, suite(l[1]:Lerp(BLANC, 0.75), l[2]:Lerp(BLANC, 0.4)), voile(0.05, 0.35), POINTE, true),
	}
	for i, q in { { 0.62, 0, 0.42 }, { 0.3, -0.5, 0.5 }, { 0.17, 0.12, 0.34 } } do
		r[i].a.Position, r[i].b.Position = V(0, (q[2] + q[1]) * e, 0), V(0, (q[2] - q[1]) * e, 0)
		r[i].t.Lifetime, r[i].t.MinLength = q[3], 0.05
	end
	task.delay(duree, function()
		for _, x in r do
			x.t.Enabled = false
		end
		task.wait(0.55)
		for _, x in r do
			x.t:Destroy()
			x.a:Destroy()
			x.b:Destroy()
		end
	end)
end

---------------------------------------------------------------- la course
-- Deux rubans fins derrière les pieds, seulement quand on court vraiment. Renvoie regler(oui) et changer(couleur).
function Sillages.course(personnage: Model, couleur: Color3): ((boolean) -> (), (Color3) -> ())
	local r: { Ruban } = {}
	for i, nom in { "RightFoot", "LeftFoot" } do
		local p = personnage:FindFirstChild(nom)
		if p and p:IsA("BasePart") then
			local x = ruban(p, suite(couleur, couleur), voile(0.3, 0.6), POINTE, true)
			x.a.Position, x.b.Position = V(0, 0.26, 0.2), V(0, -0.1, 0.2)
			x.t.Lifetime, x.t.MinLength, x.t.Enabled = 0.3, 0.1, false
			r[i] = x
		end
	end
	local function changer(c: Color3)
		local l = Sillages.palette(c)
		for i, x in r do
			x.t.Color = if i == 1 then suite(l[1], l[2], l[4]) else suite(l[3], l[1], l[5])
		end
	end
	changer(couleur)
	local allume = false
	return function(oui: boolean)
		if oui ~= allume then
			allume = oui
			for _, x in r do
				x.t.Enabled = oui
			end
		end
	end, changer
end

return Sillages
