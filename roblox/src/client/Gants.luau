-- Gants, sculptés dans Blender (outils/sculpture/gants.py) ou à défaut dessinés par le code : mêmes pièces sur les poings des joueurs et dans les vitrines de la boutique.
-- Repère d'une main R15 : bras pendant, les phalanges sont vers -y et le pouce vers -z.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maillages = require(script.Parent.Maillages)
local Objets = require(ReplicatedStorage:WaitForChild("Partage").Objets)

local Gants = {}

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
-- les gants sont sculptés sur un bras fin : agrandis, ils entourent les bras carrés des avatars
local LARGE_BRAS, LARGE_MAIN = V(1.45, 1, 1.45), V(1.26, 1.2, 1.26)
local BRILLE = Enum.Material.Neon

type Piece = { bras: boolean?, taille: Vector3, cf: CFrame, accent: boolean?, neon: boolean?, forme: string?, sombre: number? }

-- Tailles pour une main d'un stud de large.
local function base(hauteur: number): { Piece }
	return {
		{ taille = V(1.24, hauteur, 1.24), cf = CF(0, hauteur / 2 - 0.34, 0) },
		{ taille = V(0.42, 0.5, 0.26), cf = CF(0, 0.02, -0.68) * A(0.25, 0, 0), sombre = 0.12 },
	}
end
local function phalanges(t: { Piece }, epaisseur: number, neon: boolean?)
	for i = -1, 1 do
		table.insert(t, { taille = V(0.32, epaisseur, 0.9), cf = CF(i * 0.39, -0.34, 0), accent = true, neon = neon })
	end
end
local function manchette(t: { Piece }, largeur: number, hauteur: number)
	table.insert(t, { bras = true, taille = V(largeur, hauteur, largeur), cf = CF(0, 0.04, 0), sombre = 0.18 })
	table.insert(t, { bras = true, taille = V(largeur + 0.07, 0.12, largeur + 0.07), cf = CF(0, 0.04 + hauteur / 2, 0), accent = true })
end

local FORMES: { [string]: () -> { Piece } } = {
	bandes = function()
		local t: { Piece } = { { taille = V(1.12, 0.42, 1.12), cf = CF(0, 0, 0) } }
		for i = 0, 3 do
			table.insert(t, { bras = true, taille = V(1.1, 0.17, 1.1), cf = CF(0, -0.42 + i * 0.22, 0) * A(0, 0, (i % 2 - 0.5) * 0.2), accent = i % 2 == 1 })
		end
		table.insert(t, { bras = true, taille = V(0.1, 0.55, 0.26), cf = CF(0.6, -0.05, 0.3) * A(0.5, 0, 0.35) }) -- bout qui pend
		return t
	end,
	boxe = function()
		local t = base(0.95)
		table.insert(t, { taille = V(1.08, 0.3, 1.08), cf = CF(0, -0.42, 0) })
		manchette(t, 1.16, 0.3)
		for i = -1, 1 do -- lacets
			table.insert(t, { taille = V(0.5, 0.07, 0.08), cf = CF(0, 0.12 + i * 0.16, 0.64) * A(0, 0, i * 0.25 + 0.2), accent = true })
		end
		return t
	end,
	bambou = function()
		local t = base(0.6)
		for i = 0, 7 do -- cannes autour de l'avant-bras
			local a = i / 8 * math.pi * 2 + math.pi / 8
			local x, z = math.clamp(math.cos(a) * 0.85, -0.6, 0.6), math.clamp(math.sin(a) * 0.85, -0.6, 0.6)
			table.insert(t, { bras = true, taille = V(1.05 + (i % 3) * 0.12, 0.3, 0.3), cf = CF(x, 0.04, z) * A(0, 0, math.pi / 2), forme = "Cylinder", sombre = (i % 2) * 0.15 })
		end
		for _, y in { -0.26, 0.3 } do
			table.insert(t, { bras = true, taille = V(1.56, 0.12, 1.56), cf = CF(0, y, 0), accent = true })
		end
		phalanges(t, 0.16)
		return t
	end,
	gantelet = function()
		local t = base(0.85)
		phalanges(t, 0.22)
		manchette(t, 1.36, 0.5)
		for i = 0, 3 do -- rivets
			table.insert(t, { bras = true, taille = V(0.2, 0.2, 0.2), cf = A(0, i * math.pi / 2, 0) * CF(0, 0.04, 0.7), forme = "Ball", accent = true })
		end
		table.insert(t, { taille = V(0.7, 0.7, 0.1), cf = CF(0, 0.1, 0.66) * A(0, 0, math.pi / 4), sombre = 0.3 })
		return t
	end,
	glace = function()
		local t = base(0.8)
		manchette(t, 1.26, 0.36)
		for i = 0, 6 do -- aiguilles autour du poignet
			local a = i / 7 * math.pi * 2
			table.insert(t, { bras = true, taille = V(0.24, 0.7 + (i % 3) * 0.3, 0.24), cf = A(0, a, 0) * CF(0, 0.32, 0.62) * A(0.45, math.pi / 4, 0), accent = i % 2 == 0 })
		end
		for i = -1, 1 do
			table.insert(t, { taille = V(0.26, 0.42, 0.26), cf = CF(i * 0.38, -0.36, 0) * A(0, math.pi / 4, 0), accent = true, neon = true })
		end
		return t
	end,
	magma = function()
		local t = base(0.95)
		phalanges(t, 0.2, true)
		manchette(t, 1.4, 0.42)
		for i = 0, 3 do -- fentes brûlantes
			local cote = A(0, i * math.pi / 2, 0)
			table.insert(t, { taille = V(0.09, 0.62, 0.06), cf = cote * CF(0.12, 0.14, 0.62) * A(0, 0, 0.5), accent = true, neon = true })
			table.insert(t, { taille = V(0.07, 0.38, 0.06), cf = cote * CF(-0.2, 0.24, 0.62) * A(0, 0, -0.7), accent = true, neon = true })
			table.insert(t, { bras = true, taille = V(0.4, 0.4, 0.3), cf = cote * CF(0.3, 0.3, 0.62) * A(0.6, 0.4, 0.3), sombre = 0.25 })
		end
		return t
	end,
	royal = function()
		local t = base(0.9)
		phalanges(t, 0.24)
		manchette(t, 1.46, 0.4)
		for i = 0, 7 do -- couronne
			table.insert(t, { bras = true, taille = V(0.24, 0.4, 0.12), cf = A(0, i * math.pi / 4, 0) * CF(0, 0.44, if i % 2 == 0 then 0.7 else 0.86) })
		end
		table.insert(t, { taille = V(0.5, 0.5, 0.3), cf = CF(0, 0.12, 0.62) * A(0, 0, math.pi / 4), accent = true, neon = true })
		return t
	end,
	dragon = function()
		local t = base(0.85)
		manchette(t, 1.34, 0.4)
		for i = -1, 1 do -- griffes
			table.insert(t, { taille = V(0.2, 0.52, 0.34), cf = CF(i * 0.4, -0.42, -0.28) * A(0.35, 0, 0), accent = true, neon = true })
		end
		for r = 0, 2 do -- écailles sur le dos de la main
			for i = -1, 1 do
				table.insert(t, { taille = V(0.36, 0.34, 0.12), cf = CF(i * 0.36 + (r % 2) * 0.12, -0.1 + r * 0.26, 0.64) * A(-0.35, 0, math.pi / 4), sombre = 0.1 + (r % 2) * 0.2 })
			end
		end
		for _, x in { -1, 1 } do -- cornes vers le coude
			table.insert(t, { bras = true, taille = V(0.24, 0.85, 0.24), cf = CF(x * 0.72, 0.45, 0.1) * A(0, 0, -x * 0.35), accent = true })
			table.insert(t, { bras = true, taille = V(0.16, 0.5, 0.16), cf = CF(x * 0.98, 0.98, 0.1) * A(0, 0, -x * 0.1), accent = true })
		end
		return t
	end,
}

local TEXTURES = { feu = "rbxasset://textures/particles/fire_main.dds", etincelles = "rbxasset://textures/particles/sparkles_main.dds" }
local function particules(g, main: BasePart)
	local e = Instance.new("ParticleEmitter")
	local feu = g.particules == "feu"
	e.Texture = TEXTURES[g.particules]
	e.Color = ColorSequence.new(g.accent, g.couleur:Lerp(g.accent, 0.5))
	e.Size = if feu then NumberSequence.new(0.9, 0) else NumberSequence.new(0.28, 0)
	e.Transparency = NumberSequence.new(0.2, 1)
	e.Lifetime = NumberRange.new(0.25, 0.5)
	e.Rate = if feu then 22 else 9
	e.Speed = NumberRange.new(0.5, 1.6)
	e.SpreadAngle = Vector2.new(180, 180)
	e.LightEmission = 0.8
	e.LightInfluence = 0
	e.Parent = main
end

-- Construit un gant autour d'une main et d'un avant-bras déjà placés. pose(piece, membre, decalage) règle la position.
function Gants.construire(g, main: BasePart, bras: BasePart, parent: Instance, pose: (BasePart, BasePart, CFrame) -> ())
	local premiere = nil
	local modele = Maillages.modele("gant-" .. g.id)
	for _, m in modele or {} do -- gant sculpté : le côté gauche a ses propres pièces
		local membre = if m.nom:sub(1, 4) == "bras" then bras else main
		if (m.nom:sub(-1) == "G") == (main.Name:sub(1, 4) == "Left") then
			local e = (if membre == bras then LARGE_BRAS else LARGE_MAIN) * membre.Size.X
			local p = m.piece:Clone()
			p.Name = "PieceGant"
			p.Size = m.piece.Size * e
			p.Massless, p.Anchored = true, false
			pose(p, membre, CFrame.new(m.cadre.Position * e))
			p.Parent = parent
			premiere = premiere or p
		end
	end
	if modele then
		main.Transparency = 1 -- le poing sculpté prend la place de la main
		return premiere
	end
	for _, d in FORMES[g.forme]() do
		local membre = if d.bras then bras else main
		local e = membre.Size.X -- les autres morphologies ont des bras plus fins
		local p = Instance.new("Part")
		p.Name = "PieceGant"
		if d.forme then
			p.Shape = (Enum.PartType :: any)[d.forme]
		end
		p.Size = d.taille * e
		p.Color = if d.accent then g.accent else g.couleur:Lerp(Color3.new(0, 0, 0), d.sombre or 0)
		p.Material = if d.neon then BRILLE elseif d.accent then Enum.Material.SmoothPlastic else g.materiau
		p.Reflectance = if g.forme == "gantelet" or g.forme == "royal" then 0.12 else 0
		p.Massless, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
		pose(p, membre, CFrame.new(d.cf.Position * e) * (d.cf - d.cf.Position))
		p.Parent = parent
		premiere = premiere or p
	end
	return premiere
end

-- Met le gant sur les deux poings (ou l'enlève si id est vide).
function Gants.mettre(personnage: Model, id: string?)
	local ancien = personnage:FindFirstChild("Gants")
	if ancien then
		ancien:Destroy()
		for _, nom in { "RightHand", "LeftHand" } do
			local m = personnage:FindFirstChild(nom)
			if m and m:IsA("BasePart") then
				m.Transparency = 0
			end
		end
	end
	local g = Objets.parId.gant[id or ""]
	if not g then
		return
	end
	local dossier = Instance.new("Model")
	dossier.Name = "Gants"
	for _, cote in { "Right", "Left" } do
		local main, bras = personnage:FindFirstChild(cote .. "Hand"), personnage:FindFirstChild(cote .. "LowerArm")
		if main and bras and main:IsA("BasePart") and bras:IsA("BasePart") then
			local p = Gants.construire(g, main, bras, dossier, function(piece, membre, decalage)
				piece.CFrame = membre.CFrame * decalage
				local w = Instance.new("Weld")
				w.Part0, w.Part1, w.C0 = membre, piece, decalage
				w.Parent = piece
			end)
			if g.particules and p then
				particules(g, p)
			end
		end
	end
	dossier.Parent = personnage
end

-- Suit les gants de tous les joueurs (attribut « Gant », écrit par le serveur).
function Gants.demarrer()
	local function suivre(joueur: Player)
		local function maj()
			local p = joueur.Character
			if p then
				Gants.mettre(p, joueur:GetAttribute("Gant"))
			end
		end
		joueur:GetAttributeChangedSignal("Gant"):Connect(maj)
		joueur.CharacterAppearanceLoaded:Connect(maj) -- l'avatar vient de changer de forme
		joueur.CharacterAdded:Connect(function(p)
			p:WaitForChild("RightHand", 10)
			p:WaitForChild("LeftHand", 10)
			maj()
		end)
		maj()
	end
	Players.PlayerAdded:Connect(suivre)
	for _, j in Players:GetPlayers() do
		suivre(j)
	end
end

-- Couleur de la traînée du poing (nil : celle de l'attaque).
function Gants.sillage(joueur: Player?): Color3?
	local g = joueur and Objets.parId.gant[joueur:GetAttribute("Gant") or ""]
	return g and g.sillage
end

return Gants
