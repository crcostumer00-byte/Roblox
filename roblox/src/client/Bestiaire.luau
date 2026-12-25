-- Les 30 créatures et les 20 monstres géants (LEGENDARIO et DIVINO). Dessinés ici en formes simples, au cas où Roblox
-- refuserait les sculptures (outils/sculpture), que le jeu montre à la place dès qu'elles sont prêtes.
-- Une créature regarde vers -z, ses pattes touchent y = 0, elle mesure environ 4 studs ; un monstre, 14 à 20.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Biomes = require(Partage.Biomes)
local Config = require(Partage.Config)
local Creatures = require(Partage.Creatures)
local Maillages = require(script.Parent.Maillages)
local Squelette = require(script.Parent.Squelette)

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local ENCRE, BLANC = rgb(30, 20, 36), rgb(255, 252, 244)
local LISSE, NEON = Enum.Material.SmoothPlastic, Enum.Material.Neon

local Bestiaire = {}

---------------------------------------------------------------- pinceau
type Pinceau = { parent: Instance, origine: CFrame, pieces: { BasePart } }

-- forme : "rond" (ellipsoïde, par défaut), "bloc", "tube" (axe y), "coin" (pointe vers le haut)
function Bestiaire.piece(p: Pinceau, taille: Vector3, cf: CFrame, couleur: Color3, forme: string?, neon: boolean?): Part
	local o = Instance.new("Part")
	o.Anchored, o.CanCollide, o.CanTouch, o.CanQuery = true, false, false, false
	o.Material = if neon then NEON else LISSE
	o.Color = couleur
	o.TopSurface, o.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if forme == "tube" then
		o.Shape = Enum.PartType.Cylinder
		o.Size = V(taille.Y, taille.X, taille.Z)
		o.CFrame = p.origine * cf * A(0, 0, math.pi / 2)
	else
		o.Size = taille
		o.CFrame = p.origine * cf
		if forme ~= "bloc" then
			local m = Instance.new("SpecialMesh")
			m.MeshType = if forme == "coin" then Enum.MeshType.Wedge else Enum.MeshType.Sphere
			m.Parent = o
		end
	end
	o.Parent = p.parent
	table.insert(p.pieces, o)
	return o
end
local piece = Bestiaire.piece

local function paire(p, taille, cf: CFrame, couleur, forme: string?, neon: boolean?)
	piece(p, taille, cf, couleur, forme, neon)
	local r, q = cf.Position, cf - cf.Position
	local x, y, z = q:ToEulerAnglesXYZ()
	piece(p, taille, CF(-r.X, r.Y, r.Z) * A(x, -y, -z), couleur, forme, neon)
end

-- Pointe faite de deux boules qui s'affinent (cornes, dents, griffes).
local function pointe(p, taille: number, cf: CFrame, couleur, neon: boolean?)
	piece(p, V(taille * 0.5, taille, taille * 0.5), cf, couleur, nil, neon)
	piece(p, V(taille * 0.26, taille * 0.9, taille * 0.26), cf * CF(0, taille * 0.42, 0), couleur, nil, neon)
end

-- Comme paire, dans le repère d'une tête.
local function paireEn(p, repere: CFrame, taille, cf, couleur, neon)
	local ici = { parent = p.parent, origine = p.origine * repere, pieces = p.pieces }
	paire(ici, taille, cf, couleur, nil, neon)
end

-- Grands yeux brillants, posés sur une tête de rayon r.
local function yeux(p, tete: CFrame, r: Vector3, d)
	local t = (d.oeil or 0.36) * r.Y
	local ecart, y, z = r.X * 0.46, r.Y * 0.12, -r.Z * 0.86
	local fond = d.iris or ENCRE
	paireEn(p, tete, V(t, t * 1.35, t * 0.5), CF(ecart, y, z), fond, d.yeuxNeon)
	if not d.yeuxNeon then
		paireEn(p, tete, V(t * 0.42, t * 0.46, t * 0.3), CF(ecart - t * 0.12, y + t * 0.32, z - t * 0.17), BLANC, true)
	end
	if d.joues ~= false then
		paireEn(p, tete, V(t * 0.75, t * 0.42, t * 0.3), CF(ecart + t * 0.55, y - t * 0.85, z + t * 0.2), d.joue or rgb(255, 138, 150))
	end
end

---------------------------------------------------------------- morceaux de tête
local function oreilles(p, tete: CFrame, r: Vector3, genre: string, c, dedans)
	local ici = { parent = p.parent, origine = p.origine * tete, pieces = p.pieces }
	if genre == "longues" then
		paire(ici, V(0.42, 1.9, 0.34), CF(r.X * 0.4, r.Y + 0.6, 0.1) * A(0.15, 0, -0.16), c)
		paire(ici, V(0.22, 1.4, 0.16), CF(r.X * 0.4, r.Y + 0.6, -0.05) * A(0.15, 0, -0.16), dedans)
	elseif genre == "pointues" then
		paire(ici, V(0.62, 1.05, 0.36), CF(r.X * 0.62, r.Y * 0.95, 0.05) * A(0, 0, -0.35), c)
		paire(ici, V(0.36, 0.7, 0.2), CF(r.X * 0.62, r.Y * 0.93, -0.1) * A(0, 0, -0.35), dedans)
	elseif genre == "rondes" then
		paire(ici, V(0.72, 0.72, 0.36), CF(r.X * 0.72, r.Y * 0.8, 0.1), c)
		paire(ici, V(0.42, 0.42, 0.2), CF(r.X * 0.72, r.Y * 0.8, -0.07), dedans)
	elseif genre == "tombantes" then
		paire(ici, V(0.9, 0.36, 0.34), CF(r.X * 1.05, r.Y * 0.4, 0.1) * A(0, 0, -0.4), c)
	elseif genre == "eventail" then
		paire(ici, V(1.5, 1.7, 0.26), CF(r.X * 1.25, r.Y * 0.1, 0.2) * A(0, 0.4, 0), c)
		paire(ici, V(1.1, 1.25, 0.2), CF(r.X * 1.25, r.Y * 0.1, 0.08) * A(0, 0.4, 0), dedans)
	end
end

local function cornes(p, tete: CFrame, r: Vector3, genre: string, c, neon: boolean?)
	local ici = { parent = p.parent, origine = p.origine * tete, pieces = p.pieces }
	if genre == "bois" then -- ramure
		for _, s in { -1, 1 } do
			local base = CF(s * r.X * 0.35, r.Y * 0.85, 0.1) * A(0.1, 0, -s * 0.45)
			piece(ici, V(0.2, 1.6, 0.2), base * CF(0, 0.7, 0), c, nil, neon)
			for i = 0, 2 do
				piece(ici, V(0.15, 0.8, 0.15), base * CF(s * (0.18 - i * 0.16), 0.65 + i * 0.36, 0) * A(-0.2, 0, -s * (0.9 - i * 0.55)) * CF(0, 0.32, 0), c, nil, neon)
			end
		end
	elseif genre == "dragon" then
		for _, s in { -1, 1 } do
			local base = CF(s * r.X * 0.42, r.Y * 0.8, 0.2) * A(0.75, 0, -s * 0.25)
			piece(ici, V(0.32, 1, 0.32), base * CF(0, 0.4, 0), c, nil, neon)
			piece(ici, V(0.2, 0.9, 0.2), base * CF(0, 1, -0.1) * A(-0.35, 0, 0), c, nil, neon)
		end
	elseif genre == "taureau" then
		for _, s in { -1, 1 } do
			piece(ici, V(0.95, 0.42, 0.42), CF(s * r.X * 1.05, r.Y * 0.6, 0) * A(0, 0, s * 0.2), c, nil, neon)
			piece(ici, V(0.28, 0.95, 0.28), CF(s * (r.X * 1.05 + 0.42), r.Y * 0.6 + 0.45, 0) * A(0, 0, s * 0.12), c, nil, neon)
		end
	elseif genre == "licorne" then
		piece(ici, V(0.3, 1.5, 0.3), CF(0, r.Y + 0.35, -0.35) * A(-0.35, 0, 0), c, nil, true)
	elseif genre == "petites" then
		paire(ici, V(0.24, 0.6, 0.24), CF(r.X * 0.35, r.Y + 0.1, 0) * A(0, 0, -0.15), c, nil, neon)
	elseif genre == "antennes" then
		for _, s in { -1, 1 } do
			piece(ici, V(0.09, 0.95, 0.09), CF(s * r.X * 0.4, r.Y + 0.3, -0.1) * A(-0.2, 0, -s * 0.35), ENCRE)
			piece(ici, V(0.32, 0.32, 0.32), CF(s * (r.X * 0.4 + 0.2), r.Y + 0.75, -0.2), c, nil, true)
		end
	end
end

---------------------------------------------------------------- familles
local FAMILLES = {}

-- Quatre pattes. long, haut, gros : corps ; cou : longueur ; tete : grosseur ; museau, queue, crete, motif, forme.
function FAMILLES.quadrupede(p, d)
	local L, H, G = d.long or 2.4, d.haut or 1.1, d.gros or 1.7
	local f = d.forme
	local c, v = d.c, d.ventre or BLANC
	local yc = H + G * 0.4
	piece(p, V(G, G * 0.92, L), CF(0, yc, 0), c, f)
	piece(p, V(G * 0.8, G * 0.6, L * 0.86), CF(0, yc - G * 0.2, 0), v, f)
	for _, z in { -L * 0.32, L * 0.32 } do
		paire(p, V(G * 0.3, H + G * 0.3, G * 0.32), CF(G * 0.3, (H + G * 0.3) / 2, z), d.pattes or c, f)
		paire(p, V(G * 0.36, 0.34, G * 0.44), CF(G * 0.3, 0.17, z - 0.06), d.pieds or d.pattes or c, f)
	end
	local cou = d.cou or 0
	local t = d.tete or 1.5
	local tete = CF(0, yc + G * 0.42 + cou * 0.95, -L * 0.42 - 0.15 - cou * 0.22)
	if cou > 0 then
		piece(p, V(G * 0.42, cou + G * 0.7, G * 0.44), CF(0, yc + G * 0.2 + cou * 0.45, -L * 0.36 - cou * 0.1) * A(-0.22, 0, 0), c, f)
	end
	local r = V(t * 0.56, t * 0.5, t * 0.52)
	piece(p, r * 2, tete, d.cTete or c, f)
	local museau = d.museau or 0.42
	if museau > 0 then
		local l = d.lmuseau or 0.6
		piece(p, V(t * 0.62, t * museau, t * l), tete * CF(0, -t * 0.17, -t * (0.42 + l * 0.18)), d.cMuseau or v, f)
		piece(p, V(t * 0.24, t * 0.16, t * 0.14), tete * CF(0, -t * 0.03, -t * (0.42 + l * 0.68)), d.nez or ENCRE)
	end
	yeux(p, tete * CF(0, t * 0.08, 0), r, d)
	if d.oreilles then
		oreilles(p, tete, r, d.oreilles, d.cOreilles or d.cTete or c, d.dedans or rgb(255, 176, 186))
	end
	if d.cornes then
		cornes(p, tete, r, d.cornes, d.cCornes or BLANC, d.neonCornes)
	end
	local q, cq = d.queue, d.cQueue or c
	local fin = CF(0, yc + G * 0.1, L * 0.48)
	if q == "pompon" then
		piece(p, V(0.75, 0.75, 0.75), fin * CF(0, 0.15, 0.15), d.cQueue or v)
	elseif q == "touffue" then
		piece(p, V(0.85, 0.85, 1.7), fin * CF(0, 0.45, 0.6) * A(-0.65, 0, 0), cq)
		piece(p, V(0.62, 0.62, 0.85), fin * CF(0, 0.92, 1.18) * A(-0.65, 0, 0), v)
	elseif q == "fine" then
		piece(p, V(0.18, 0.18, 1.3), fin * CF(0, 0.05, 0.5) * A(-0.35, 0, 0), cq)
		piece(p, V(0.42, 0.42, 0.55), fin * CF(0, -0.15, 1.1), d.cBout or ENCRE)
	elseif q == "longue" then
		piece(p, V(0.7, 0.6, 1.5), fin * CF(0, -0.1, 0.5) * A(-0.2, 0, 0), cq)
		piece(p, V(0.45, 0.4, 1.3), fin * CF(0, -0.2, 1.4) * A(0.1, 0, 0), cq)
	elseif q == "neuf" then -- éventail de queues
		for i = -2, 2 do
			local b = fin * A(-0.7, 0, 0) * A(0, i * 0.5, 0)
			piece(p, V(0.6, 0.6, 2.2), b * CF(0, 0, 1), cq, nil, d.neonQueue)
			piece(p, V(0.44, 0.44, 0.9), b * CF(0, 0, 1.95), d.cBout or v, nil, d.neonQueue)
		end
	end
	if d.criniere then -- collerette de rayons
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			piece(p, V(0.55, 0.95 * (d.lCriniere or 1), 0.5), tete * CF(0, 0, t * 0.2) * A(0, 0, a) * CF(0, t * 0.62, 0), if i % 2 == 0 then d.criniere else (d.criniere2 or d.criniere), nil, d.neonCriniere)
		end
	end
	if d.crete then
		for i = 0, 4 do
			local z = -L * 0.34 + i * L * 0.17
			pointe(p, (d.lCrete or 0.7) * (1 - math.abs(i - 2) * 0.12), CF(0, yc + G * 0.5, z) * A(0.25, 0, 0), d.crete, d.neonCrete)
		end
	end
	local m, cm = d.motif, d.cMotif or ENCRE
	if m == "rayures" then
		for i = 0, 3 do
			piece(p, V(G * 1.03, G * 0.8, L * 0.075), CF(0, yc + G * 0.1, -L * 0.24 + i * L * 0.17), cm, f, d.neonMotif)
		end
	elseif m == "taches" then
		for i, q2 in { { 0.86, 0.2, -0.3 }, { 0.92, 0.05, 0.12 }, { 0.7, 0.55, 0.3 }, { 0.62, 0.62, -0.12 } } do
			paire(p, V(0.34, 0.42, 0.42) * (G / 1.7), CF(G * 0.5 * q2[1], yc + G * 0.46 * q2[2], L * q2[3]), if i % 2 == 0 then cm else (d.cMotif2 or cm), nil, d.neonMotif)
		end
	elseif m == "fleurs" then
		for _, q2 in { { 0.62, 0.6, -0.28 }, { 0, 0.98, 0 }, { 0.62, 0.62, 0.22 } } do
			for k = 0, 4 do
				local a = k / 5 * math.pi * 2
				paire(p, V(0.3, 0.16, 0.3), CF(G * 0.5 * q2[1] + math.cos(a) * 0.2, yc + G * 0.46 * q2[2], L * q2[3] + math.sin(a) * 0.2), cm)
			end
			paire(p, V(0.2, 0.24, 0.2), CF(G * 0.5 * q2[1], yc + G * 0.46 * q2[2] + 0.04, L * q2[3]), rgb(255, 220, 90))
		end
	elseif m == "plaques" then -- carapace articulée
		for i = 0, 4 do
			piece(p, V(G * (1.12 - math.abs(i - 2) * 0.08), G * (1.06 - math.abs(i - 2) * 0.07), L * 0.2), CF(0, yc + G * 0.08, -L * 0.36 + i * L * 0.18), if i % 2 == 0 then cm else (d.cMotif2 or c), f, d.neonMotif and i % 2 == 0)
		end
	elseif m == "cristaux" then
		for _, q2 in { { 0.3, 0.9, -0.2, 0.3 }, { 0, 1, 0.05, 0 }, { 0.45, 0.8, 0.25, 0.5 } } do
			paire(p, V(0.5, 1.4, 0.5), CF(G * 0.5 * q2[1], yc + G * 0.5 * q2[2] + 0.3, L * q2[3]) * A(0, 0.6, -q2[4]), cm, "bloc", true)
		end
	end
	if d.bosse then
		piece(p, V(G * 0.75, G * 0.8, L * 0.4), CF(0, yc + G * 0.5, L * 0.02), d.bosse, f)
	end
	if d.trompe then
		piece(p, V(0.55, 1.3, 0.6), tete * CF(0, -t * 0.5, -t * 0.62) * A(0.25, 0, 0), c)
		piece(p, V(0.42, 0.9, 0.42), tete * CF(0, -t * 0.98, -t * 0.9) * A(0.8, 0, 0), c)
		paireEn(p, tete, V(0.34, 0.34, 1.7), CF(t * 0.36, -t * 0.4, -t * 0.66) * A(0.3, 0, 0), d.defenses or BLANC, d.neonCornes)
	end
	if d.ailes then
		for _, s in { -1, 1 } do
			for i = 0, 3 do
				piece(p, V(0.2, 2.7 - i * 0.45, 0.8), CF(s * G * 0.42, yc + G * 0.35, -0.1 + i * 0.36) * A(0.3 + i * 0.22, 0, -s * (0.75 + i * 0.16)) * CF(0, 1.15 - i * 0.18, 0), if i % 2 == 0 then d.ailes else (d.ailes2 or d.ailes), nil, d.neonAiles)
			end
		end
	end
	return tete, r
end

-- Oiseau debout. ailes : ouvertes si vol ; bec, huppe, traine (longues plumes).
function FAMILLES.oiseau(p, d)
	local g, h = d.gros or 1.8, d.haut or 0.7
	local c, v = d.c, d.ventre or BLANC
	local yc = h + g * 0.55 + (d.vol or 0)
	piece(p, V(g, g * 1.15, g * 1.05), CF(0, yc, 0), c)
	piece(p, V(g * 0.76, g * 0.92, g * 0.5), CF(0, yc - g * 0.06, -g * 0.32), v)
	if not d.vol then
		paire(p, V(0.18, h + 0.4, 0.18), CF(g * 0.22, (h + 0.4) / 2, 0), d.bec or rgb(255, 170, 60))
		paire(p, V(0.5, 0.18, 0.75), CF(g * 0.22, 0.09, -0.18), d.bec or rgb(255, 170, 60))
	end
	local cou, t = d.cou or 0, d.tete or 1.35
	local tete = CF(0, yc + g * 0.62 + cou, -0.15 - cou * 0.15)
	if cou > 0 then
		piece(p, V(g * 0.34, cou + g * 0.6, g * 0.34), CF(0, yc + g * 0.42 + cou * 0.45, -0.2), d.cCou or c)
	end
	local r = V(t * 0.52, t * 0.5, t * 0.5)
	piece(p, r * 2, tete, d.cTete or c)
	piece(p, V(t * 0.3, t * 0.26, t * (d.lBec or 0.5)), tete * CF(0, -t * 0.08, -t * (0.42 + (d.lBec or 0.5) * 0.35)), d.bec or rgb(255, 170, 60))
	yeux(p, tete * CF(0, t * 0.1, 0), r, d)
	if d.huppe then
		for i = -1, 1 do
			piece(p, V(0.24, 1, 0.3), tete * CF(0, t * 0.52, 0.1) * A(0.2 + (i + 1) * 0.42, 0, 0) * CF(0, 0.35, 0), if i == 0 then (d.huppe2 or d.huppe) else d.huppe, nil, d.neon)
		end
	end
	for _, s in { -1, 1 } do
		if d.vol then
			for i = 0, 3 do
				piece(p, V(2.5 - i * 0.45, 0.2, 0.75), CF(s * g * 0.36, yc + g * 0.2, -0.35 + i * 0.4) * A(0, -s * i * 0.22, s * (0.42 - i * 0.05)) * CF(s * (1.15 - i * 0.2), 0, 0), if i % 2 == 0 then (d.aile or c) else (d.aile2 or d.aile or c), nil, d.neon and i % 2 == 1)
			end
		else
			piece(p, V(0.36, g * 0.88, g * 0.72), CF(s * g * 0.5, yc, 0.1) * A(0.25, 0, s * 0.18), d.aile or c)
			piece(p, V(0.3, g * 0.5, g * 0.5), CF(s * g * 0.54, yc - g * 0.28, 0.32) * A(0.4, 0, s * 0.18), d.aile2 or d.aile or c)
		end
	end
	for i = -1, 1 do
		local l = d.traine or 0.9
		piece(p, V(0.42, 0.2, l), CF(i * 0.3, yc - g * 0.2, g * 0.42) * A(-0.25, i * 0.22, 0) * CF(0, 0, l * 0.42), if i == 0 then (d.aile2 or c) else (d.aile or c), nil, d.neon)
		if l > 1.5 then
			piece(p, V(0.6, 0.24, 0.6), CF(i * 0.3, yc - g * 0.2, g * 0.42) * A(-0.25, i * 0.22, 0) * CF(0, 0, l * 0.88), d.huppe or c, nil, true)
		end
	end
	if d.casque then
		piece(p, V(t * 1.12, t * 0.62, t * 1.08), tete * CF(0, t * 0.34, 0), d.casque)
		piece(p, V(0.4, 0.4, 0.4), tete * CF(0, t * 0.72, 0), BLANC)
	end
end

-- Serpent ou dragon ondulant. n anneaux ; pattes, cornes, moustaches.
function FAMILLES.serpent(p, d)
	local n, g = d.n or 9, d.gros or 1.1
	local c, v = d.c, d.ventre or BLANC
	local function place(u: number): CFrame
		return CF(math.sin(u * 5.2) * 1.15, g * 0.5 + (d.haut or 0.4) + (1 - u) ^ 2 * (d.leve or 2.1) + math.sin(u * 7) * 0.25, -1.5 + u * 4.6)
	end
	for i = 0, n * 2 do
		local u = i / (n * 2)
		local e = g * (1 - u * 0.62)
		local ici = CFrame.lookAt(place(u).Position, place(u - 0.03).Position)
		piece(p, V(e, e * 0.96, e * 1.05), ici, c)
		piece(p, V(e * 0.72, e * 0.62, e * 0.95), ici * CF(0, -e * 0.24, 0), v)
		if d.crete and i % 2 == 0 then
			piece(p, V(0.18, e * 0.8, e * 0.55), ici * CF(0, e * 0.55, 0.1) * A(0.4, 0, 0), d.crete, nil, d.neonCrete)
		end
		if d.pattes and (i == math.floor(n * 0.7) or i == math.floor(n * 1.3)) then
			for _, s in { -1, 1 } do
				piece(p, V(0.34, 0.95, 0.34), ici * CF(s * e * 0.55, -e * 0.4, 0) * A(0, 0, s * 0.5), c)
				piece(p, V(0.5, 0.26, 0.6), ici * CF(s * e * 0.8, -e * 0.4 - 0.45, -0.1), d.pattes)
			end
		end
	end
	local bout = place(1)
	for i = -1, 1 do
		piece(p, V(0.26, 0.26, 1), bout * A(0.3, i * 0.5, 0) * CF(0, 0, 0.5), d.crete or c, nil, d.neonCrete)
	end
	local tetes = d.tetes or 1
	for k = 1, tetes do
		local s = if tetes == 1 then 0 else (k - 2) * 1.35
		local t = (d.tete or 1.7) * (if tetes > 1 and k ~= 2 then 0.8 else 1)
		local tete = CF(place(0).Position) * CF(s, if s ~= 0 then -0.1 else 0.45, -0.35)
		if s ~= 0 then
			piece(p, V(0.62, 1.8, 0.62), CF(place(0.06).Position) * CF(s * 0.55, -0.6, 0) * A(0, 0, -s * 0.5), c)
		end
		local r = V(t * 0.52, t * 0.46, t * 0.54)
		piece(p, r * 2, tete, c)
		piece(p, V(t * 0.72, t * 0.42, t * 0.72), tete * CF(0, -t * 0.12, -t * 0.52), d.cMuseau or c)
		piece(p, V(t * 0.64, t * 0.22, t * 0.66), tete * CF(0, -t * 0.32, -t * 0.46), v)
		paireEn(p, tete, V(0.13, 0.13, 0.1), CF(t * 0.14, -t * 0.02, -t * 0.87), ENCRE)
		yeux(p, tete * CF(0, t * 0.16, 0.1), r, d)
		if d.cornes then
			cornes(p, tete, r, d.cornes, d.cCornes or BLANC, d.neonCornes)
		end
		if d.moustaches then
			paireEn(p, tete, V(0.1, 0.1, 1.7), CF(t * 0.62, -t * 0.1, -t * 0.3) * A(0.2, 0.7, 0), d.moustaches, true)
		end
		if d.criniere then
			for i = 0, 8 do
				local a = i / 9 * math.pi * 2
				piece(p, V(0.42, 1, 0.42), tete * CF(0, 0, t * 0.4) * A(0, 0, a) * A(-0.5, 0, 0) * CF(0, t * 0.52, 0), if i % 2 == 0 then d.criniere else (d.criniere2 or d.criniere), nil, d.neonCriniere)
			end
		end
	end
	if d.ailes then
		for _, s in { -1, 1 } do
			local dos = CF(place(0.3).Position) * CF(s * 0.4, 0.4, 0)
			for i = 0, 3 do
				piece(p, V(0.18, 2.9 - i * 0.5, 0.85), dos * A(0.35 + i * 0.3, 0, -s * (0.85 + i * 0.1)) * CF(0, 1.3 - i * 0.2, 0), if i % 2 == 0 then d.ailes else (d.ailes2 or d.ailes), nil, d.neonAiles and i % 2 == 1)
			end
		end
	end
end

-- Tortue : carapace, plaques, chose sur le dos.
function FAMILLES.tortue(p, d)
	local g = d.gros or 3
	piece(p, V(g, g * 0.72, g * 1.12), CF(0, g * 0.42, 0), d.carapace)
	piece(p, V(g * 1.08, g * 0.26, g * 1.2), CF(0, g * 0.3, 0), d.bord or d.ventre or BLANC)
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		piece(p, V(g * 0.3, g * 0.14, g * 0.3), CF(0, g * 0.42, 0) * A(0, a, 0) * CF(0, g * 0.24, g * 0.33) * A(0.75, 0, 0), d.plaque, nil, d.neon)
	end
	piece(p, V(g * 0.34, g * 0.14, g * 0.34), CF(0, g * 0.76, 0), d.plaque, nil, d.neon)
	for _, z in { -0.34, 0.36 } do
		paire(p, V(g * 0.3, g * 0.34, g * 0.36), CF(g * 0.4, g * 0.16, z * g), d.c)
	end
	piece(p, V(0.4, 0.34, 0.8), CF(0, g * 0.24, g * 0.62), d.c)
	local t = g * 0.5
	local tete = CF(0, g * 0.5, -g * 0.72)
	local r = V(t * 0.54, t * 0.5, t * 0.52)
	piece(p, r * 2, tete, d.c)
	yeux(p, tete * CF(0, t * 0.05, 0), r, d)
	if d.dos == "corail" then
		for i, q in { { 0, 0 }, { 0.5, 0.3 }, { -0.5, 0.2 }, { 0.1, -0.6 } } do
			for k = 0, 2 do
				piece(p, V(0.28, 1.15 - k * 0.15, 0.28), CF(q[1], g * 0.78, q[2]) * A(q[2] * 0.6, k * 2.1, 0.35 * k - 0.3) * CF(0, 0.4, 0), if i % 2 == 0 then d.cDos else d.cDos2)
			end
		end
	elseif d.dos == "volcan" then
		piece(p, V(1.7, 1.2, 1.7), CF(0, g * 0.82, 0), d.carapace)
		piece(p, V(1.05, 0.5, 1.05), CF(0, g * 0.82 + 0.5, 0), d.plaque, nil, true)
		for i = 0, 2 do
			piece(p, V(0.45, 0.45, 0.45) * (1 - i * 0.2), CF(math.sin(i * 2) * 0.4, g * 0.82 + 1.05 + i * 0.5, math.cos(i * 2) * 0.3), d.cDos or d.plaque, nil, true)
		end
	end
end

-- Boule qui sautille : blobs, limaces, champignons, crapauds, grenouilles.
function FAMILLES.boule(p, d)
	local g, h = d.gros or 2.4, d.haut or 2.1
	piece(p, V(g, h, g * 0.96), CF(0, h * 0.5 + (d.vol or 0), 0), d.c, nil, d.neon)
	if d.ventre then
		piece(p, V(g * 0.8, h * 0.72, g * 0.5), CF(0, h * 0.4 + (d.vol or 0), -g * 0.27), d.ventre)
	end
	local tete = CF(0, h * 0.56 + (d.vol or 0), 0)
	local r = V(g * 0.5, h * 0.46, g * 0.48)
	if d.oeilUnique then
		piece(p, V(g * 0.7, g * 0.7, g * 0.3), tete * CF(0, 0.1, -g * 0.4), BLANC)
		piece(p, V(g * 0.42, g * 0.42, g * 0.2), tete * CF(0, 0.1, -g * 0.52), d.iris or ENCRE, nil, true)
		piece(p, V(g * 0.2, g * 0.22, g * 0.14), tete * CF(0, 0.1, -g * 0.6), ENCRE)
	elseif d.yeuxHaut then
		for _, s in { -1, 1 } do
			piece(p, V(0.85, 0.85, 0.8), CF(s * g * 0.27, h * 0.98, -g * 0.16), d.c)
			piece(p, V(0.6, 0.6, 0.3), CF(s * g * 0.27, h * 1.02, -g * 0.16 - 0.32), BLANC)
			piece(p, V(0.32, 0.42, 0.2), CF(s * g * 0.27, h * 1.02, -g * 0.16 - 0.45), d.iris or ENCRE)
		end
		piece(p, V(g * 0.62, 0.12, 0.2), CF(0, h * 0.62, -g * 0.43), ENCRE)
	else
		yeux(p, tete, r, d)
	end
	if d.chapeau then -- champignon
		piece(p, V(g * 1.5, h * 0.72, g * 1.5), CF(0, h * 1.04, 0), d.chapeau)
		piece(p, V(g * 1.36, h * 0.2, g * 1.36), CF(0, h * 0.84, 0), BLANC)
		for i = 0, 5 do
			piece(p, V(0.55, 0.3, 0.55), CF(0, h * 1.04, 0) * A(0, i * 1.05, 0) * A(0.75 + (i % 2) * 0.25, 0, 0) * CF(0, h * 0.42, 0), d.pois or BLANC, nil, d.neonPois)
		end
	end
	if d.pointu then -- chapeau de sorcier
		piece(p, V(g * 1.15, 0.24, g * 1.15), CF(0, h * 1.12, 0.1) * A(0.12, 0, 0), d.pointu)
		piece(p, V(g * 0.62, 1, g * 0.62), CF(0, h * 1.12 + 0.4, 0.12), d.pointu)
		piece(p, V(g * 0.36, 1.1, g * 0.36), CF(0.12, h * 1.12 + 1.1, 0.25) * A(0.3, 0, -0.25), d.pointu)
		piece(p, V(g * 0.68, 0.22, g * 0.68), CF(0, h * 1.12 + 0.2, 0.1), rgb(255, 208, 70))
	end
	if d.pattes then
		paire(p, V(0.9, 0.4, 1.1), CF(g * 0.4, 0.2, -g * 0.28), d.pattes)
		paire(p, V(0.75, 1.1, 1.3), CF(g * 0.46, 0.5, g * 0.22), d.c)
	end
	if d.coquille then
		piece(p, V(1.5, 1.7, 1.7), CF(0, h * 0.95, g * 0.25), d.coquille)
		piece(p, V(1.54, 1.05, 1.05), CF(0, h * 0.95, g * 0.2), d.coquille2)
		piece(p, V(1.58, 0.5, 0.5), CF(0, h * 0.95, g * 0.16), d.coquille)
	end
	if d.cornes then
		cornes(p, CF(0, h * 0.5 + (d.vol or 0), 0), V(g * 0.5, h * 0.46, g * 0.5), d.cornes, d.cCornes or BLANC, d.neonCornes)
	end
	if d.tentacules then
		for i = 0, 6 do
			local a = i / 7 * math.pi * 2
			local x, z = math.cos(a) * g * 0.3, math.sin(a) * g * 0.3
			for k = 0, 3 do
				piece(p, V(0.3 - k * 0.04, 0.75, 0.3 - k * 0.04), CF(x + math.sin(k * 1.4 + i) * 0.16, (d.vol or 0) - 0.05 - k * 0.52, z + math.cos(k * 1.4 + i) * 0.16), if k % 2 == 0 then d.tentacules else (d.tentacules2 or d.tentacules), nil, k % 2 == 1)
			end
		end
	end
	if d.ailes then
		for _, s in { -1, 1 } do
			for i = 0, 2 do
				piece(p, V(1.9 - i * 0.4, 1.1 - i * 0.2, 0.16), CF(s * g * 0.42, (d.vol or 0) + h * 0.62, 0.15) * A(0, 0, s * (0.5 - i * 0.55)) * CF(s * 0.85, 0, i * 0.08), if i == 1 then (d.ailes2 or d.ailes) else d.ailes)
			end
		end
	end
	if d.oreilles then
		oreilles(p, CF(0, h * 0.5 + (d.vol or 0), 0), V(g * 0.5, h * 0.46, g * 0.5), d.oreilles, d.c, d.dedans or rgb(255, 176, 186))
	end
	if d.flammes then
		for i = 0, 6 do
			local a = i / 7 * math.pi * 2
			piece(p, V(0.5, 1.2 + (i % 2) * 0.4, 0.5), CF(math.cos(a) * g * 0.28, h * 0.98, math.sin(a) * g * 0.28) * A(math.sin(a) * 0.4, 0, -math.cos(a) * 0.4), if i % 2 == 0 then d.flammes else d.flammes2, nil, true)
		end
		piece(p, V(0.8, 1.7, 0.8), CF(0, h * 1.2, 0), d.flammes2, nil, true)
	end
	if d.anneau then
		for i = 0, 15 do
			local a = i / 16 * math.pi * 2
			piece(p, V(0.5, 0.16, 0.42), CF(0, h * 0.5 + (d.vol or 0), 0) * A(0.35, 0, 0.25) * A(0, a, 0) * CF(0, 0, g * 0.82), if i % 2 == 0 then d.anneau else (d.anneau2 or d.anneau), nil, true)
		end
	end
	if d.gouttes then
		for i = 0, 4 do
			local a = i / 5 * math.pi * 2 + 0.4
			piece(p, V(0.8, 0.45, 0.8), CF(math.cos(a) * g * 0.46, 0.2, math.sin(a) * g * 0.46), d.c)
		end
	end
	if d.taches then
		for i = 0, 4 do
			piece(p, V(0.5, 0.22, 0.5), CF(0, h * 0.5 + (d.vol or 0), 0) * A(0, i * 1.25 + 0.6, 0) * A(1, 0, 0) * CF(0, h * 0.47, 0), d.taches, nil, d.neonTaches)
		end
	end
end

-- Pinces et pattes fines : crabe, scorpion, mante.
function FAMILLES.pinces(p, d)
	local g = d.gros or 2.6
	local y = d.haut or 1
	piece(p, V(g, g * 0.55, g * (d.long or 0.8)), CF(0, y, 0), d.c)
	piece(p, V(g * 0.84, g * 0.3, g * (d.long or 0.8) * 0.86), CF(0, y - g * 0.12, 0), d.ventre or BLANC)
	for i = -1, 1 do
		for _, s in { -1, 1 } do
			local b = CF(s * g * 0.42, y, i * 0.55 + 0.2)
			piece(p, V(0.95, 0.24, 0.24), b * A(0, 0, s * 0.5) * CF(s * 0.4, 0, 0), d.pattes or d.c)
			piece(p, V(0.2, y + 0.15, 0.2), CF(s * (g * 0.42 + 0.82), y * 0.5 + 0.08, i * 0.62 + 0.2) * A(0, 0, s * 0.18), d.pattes or d.c)
		end
	end
	for _, s in { -1, 1 } do
		piece(p, V(0.34, 0.34, 1), CF(s * g * 0.42, y + 0.1, -g * 0.42) * A(0, s * 0.5, 0), d.c)
		local m = CF(s * g * 0.62, y + 0.35, -g * 0.72) * A(0.2, s * 0.2, 0)
		piece(p, V(0.85, 1.05, 0.95) * (d.pince or 1), m, d.cPince or d.c, nil, d.neonPince)
		piece(p, V(0.3, 0.85, 0.42) * (d.pince or 1), m * CF(-0.22, 0.62, -0.18) * A(-0.25, 0, 0.25), d.cPince or d.c, nil, d.neonPince)
		piece(p, V(0.26, 0.7, 0.38) * (d.pince or 1), m * CF(0.24, 0.6, -0.18) * A(-0.25, 0, -0.3), d.cPince or d.c, nil, d.neonPince)
	end
	if d.tambour then -- peau de tambour sur le dos
		piece(p, V(g * 0.72, 0.5, g * 0.62), CF(0, y + g * 0.24, 0), d.tambour, "tube")
		piece(p, V(g * 0.6, 0.56, g * 0.52), CF(0, y + g * 0.25, 0), BLANC, "tube")
	end
	if d.dard then
		for i = 0, 6 do -- queue recourbée au-dessus du dos
			local a = i / 6 * 2.7
			piece(p, V(0.72, 0.72, 0.72) * (1 - i * 0.05), CF(0, y + 0.1 + (1 - math.cos(a)) * 1.05, g * 0.42 + math.sin(a) * 1.05), d.c)
		end
		pointe(p, 0.75, CF(0, y + 2, g * 0.42 + 0.05) * A(-2, 0, 0), d.dard, true)
	end
	if d.buste then -- mante
		piece(p, V(0.75, 2.2, 0.75), CF(0, y + 0.95, -g * 0.36) * A(-0.2, 0, 0), d.c)
		local tete = CF(0, y + 2.25, -g * 0.52)
		piece(p, V(1.5, 1, 1), tete, d.c)
		yeux(p, tete * CF(0, 0.1, 0), V(0.75, 0.6, 0.55), d)
		cornes(p, tete, V(0.75, 0.42, 0.5), "antennes", d.cPince)
		for _, s in { -1, 1 } do
			piece(p, V(0.9, 0.12, 2.4), CF(s * 0.5, y + 0.75, 0.75) * A(0.25, s * 0.22, 0), d.ailes, nil, true)
		end
	else
		yeux(p, CF(0, y + g * 0.16, 0), V(g * 0.36, g * 0.3, g * (d.long or 0.8) * 0.5), d)
	end
end

-- Nageur suspendu : poisson, baleine, lézard volant.
function FAMILLES.nageur(p, d)
	local g, L = d.gros or 1.9, d.long or 2.4
	local y = d.vol or 1.9
	piece(p, V(g, g, L), CF(0, y, 0), d.c)
	piece(p, V(g * 0.84, g * 0.62, L * 0.88), CF(0, y - g * 0.19, -0.05), d.ventre or BLANC)
	local queue = CF(0, y + 0.1, L * 0.46)
	piece(p, V(g * 0.4, g * 0.4, L * 0.4), queue, d.c)
	if d.plate then -- queue de baleine
		paire(p, V(1.6, 0.22, 0.95), queue * CF(0.65, 0.3, L * 0.24) * A(0.3, -0.5, 0.15), d.nageoire)
	else
		piece(p, V(0.2, 1.3, 0.95), queue * CF(0, 0.42, L * 0.22) * A(0.6, 0, 0), d.nageoire)
		piece(p, V(0.2, 1.3, 0.95), queue * CF(0, -0.42, L * 0.22) * A(-0.6, 0, 0), d.nageoire)
	end
	paire(p, V(1.15, 0.2, 0.75) * (g / 1.9), CF(g * 0.68, y - g * 0.18, -0.1) * A(0, -0.4, -0.45), d.nageoire)
	piece(p, V(0.2, 0.95, 1.1) * (g / 1.9), CF(0, y + g * 0.55, 0.1) * A(0.35, 0, 0), d.nageoire)
	yeux(p, CF(0, y + g * 0.04, -L * 0.06), V(g * 0.52, g * 0.5, L * 0.42), d)
	if d.motif then
		for i = 0, 7 do
			local a = i * 2.4
			piece(p, V(0.24, 0.24, 0.24) * (d.eMotif or 1), CF(math.cos(a) * g * 0.36, y + g * (0.2 + 0.2 * math.abs(math.sin(a))), -L * 0.3 + i * L * 0.085), d.motif, nil, true)
		end
	end
	if d.bulles then
		for i = 0, 3 do
			piece(p, V(0.4, 0.4, 0.4) * (1 - i * 0.14), CF(math.sin(i * 2) * 0.3, y + 0.35 + i * 0.6, -L * 0.62 - 0.1), d.bulles)
		end
	end
	if d.jet then
		for i = -2, 2 do
			piece(p, V(0.22, 1.1, 0.22), CF(0, y + g * 0.5, -L * 0.12) * A(0, 0, i * 0.3) * CF(0, 0.85, 0), d.jet, nil, true)
		end
	end
	if d.pattes then
		for _, z in { -L * 0.25, L * 0.22 } do
			paire(p, V(0.34, y, 0.4), CF(g * 0.42, y * 0.45, z) * A(0, 0, 0.35), d.c)
		end
	end
end

-- Colosse sur deux jambes : golem, robot, singe.
function FAMILLES.colosse(p, d)
	local e, f = d.gros or 1, d.forme
	paire(p, V(0.95, 1.3, 1) * e, CF(0.62 * e, 0.62 * e, 0), d.jambes or d.c, f)
	paire(p, V(1.1, 0.42, 1.35) * e, CF(0.64 * e, 0.21 * e, -0.12 * e), d.pieds or d.c2, f)
	piece(p, V(2.5, 2.1, 1.7) * e, CF(0, 2.2 * e, 0), d.c, f)
	piece(p, V(1.6, 1.3, 0.5) * e, CF(0, 2.2 * e, -0.72 * e), d.ventre or d.c2, f)
	for _, s in { -1, 1 } do
		piece(p, V(1.05, 1.05, 1.05) * e, CF(s * 1.55 * e, 2.75 * e, 0), d.epaules or d.c2, f)
		piece(p, V(0.75, 1.5, 0.78) * e, CF(s * 1.85 * e, 1.85 * e, -0.1 * e) * A(0.15, 0, s * 0.18), d.c, f)
		piece(p, V(1.05, 1, 1.05) * e, CF(s * 1.98 * e, 1 * e, -0.22 * e), d.poings or d.c2, f)
	end
	local t = (d.tete or 1.5) * e
	local tete = CF(0, 3.35 * e + t * 0.34, -0.1 * e)
	local r = V(t * 0.56, t * 0.5, t * 0.52)
	piece(p, r * 2, tete, d.cTete or d.c, f)
	if d.visiere then
		piece(p, V(t * 0.92, t * 0.34, t * 0.2), tete * CF(0, t * 0.06, -t * 0.48), ENCRE, "bloc")
		paireEn(p, tete, V(t * 0.2, t * 0.2, t * 0.1), CF(t * 0.22, t * 0.06, -t * 0.58), d.visiere, true)
	else
		if d.masque then
			piece(p, V(t * 0.84, t * 0.74, t * 0.5), tete * CF(0, -t * 0.05, -t * 0.32), d.masque)
		end
		yeux(p, tete * CF(0, t * 0.04, -0.06), r, d)
	end
	if d.oreilles then
		oreilles(p, tete, r, d.oreilles, d.c, d.masque or d.c2)
	end
	if d.cornes then
		cornes(p, tete, r, d.cornes, d.cCornes or BLANC, d.neonCornes)
	end
	if d.coeur then
		piece(p, V(0.72, 0.72, 0.3) * e, CF(0, 2.35 * e, -0.95 * e), d.coeur, nil, true)
	end
	if d.tambour then
		piece(p, V(1.7, 0.8, 1.7) * e, CF(0, 1.75 * e, -1.25 * e) * A(0.35, 0, 0), d.tambour, "tube")
		piece(p, V(1.45, 0.88, 1.45) * e, CF(0, 1.75 * e, -1.25 * e) * A(0.35, 0, 0), BLANC, "tube")
	end
	if d.reacteurs then
		for _, s in { -1, 1 } do
			piece(p, V(0.6, 1.6, 0.6) * e, CF(s * 0.65 * e, 2.7 * e, 1.05 * e) * A(0.2, 0, 0), d.c2, f)
			piece(p, V(0.45, 0.5, 0.45) * e, CF(s * 0.65 * e, 1.8 * e, 1.25 * e), d.reacteurs, nil, true)
		end
	end
	if d.queue then
		piece(p, V(0.24, 0.24, 1.7) * e, CF(0, 1.6 * e, 1.4 * e) * A(0.5, 0, 0), d.c)
		piece(p, V(0.24, 1, 0.24) * e, CF(0, 2.35 * e, 2.1 * e), d.c)
	end
end

---------------------------------------------------------------- les 50 créatures
local BLOC = "bloc"
local FICHES: { [string]: { any } } = {
	["1a"] = { "quadrupede", c = rgb(255, 244, 238), long = 1.7, haut = 0.35, gros = 1.7, tete = 1.6, oreilles = "longues", queue = "pompon", museau = 0.3, lmuseau = 0.35, nez = rgb(240, 120, 150), cQueue = rgb(255, 190, 206) },
	["1b"] = { "quadrupede", c = rgb(240, 128, 56), long = 2.1, haut = 0.7, gros = 1.4, tete = 1.5, oreilles = "pointues", queue = "touffue", pattes = rgb(92, 48, 46), lmuseau = 0.75 },
	["1c"] = { "oiseau", c = rgb(255, 196, 214), haut = 1.5, gros = 1.5, cou = 1.3, tete = 1, lBec = 0.95, aile = rgb(250, 150, 186), aile2 = rgb(90, 58, 84), cTete = rgb(236, 70, 96), traine = 1.2 },
	["1d"] = { "colosse", c = rgb(96, 58, 62), c2 = rgb(70, 42, 50), poings = rgb(70, 42, 50), gros = 1.3, tete = 1.4, cornes = "dragon", cCornes = rgb(232, 110, 150), coeur = rgb(255, 90, 120), visiere = rgb(255, 60, 70), joues = false },
	["1e"] = { "colosse", c = rgb(150, 40, 46), c2 = rgb(48, 40, 58), poings = rgb(214, 204, 180), gros = 1.2, tete = 1.4, cornes = "taureau", cCornes = rgb(230, 180, 80), coeur = rgb(90, 220, 255), visiere = rgb(90, 220, 255), joues = false },
	["2a"] = { "quadrupede", c = rgb(214, 170, 104), long = 1.6, haut = 0.3, gros = 1.5, tete = 1.4, oreilles = "rondes", queue = "fine", cBout = rgb(150, 96, 60), nez = rgb(240, 120, 130) },
	["2b"] = { "quadrupede", c = rgb(250, 246, 236), long = 2.4, haut = 1.1, gros = 1.45, cou = 0.6, tete = 1.4, lmuseau = 0.8, cMuseau = rgb(80, 66, 90), oreilles = "pointues", motif = "rayures", cMotif = rgb(255, 208, 40), neonMotif = true, queue = "fine", crete = rgb(255, 208, 40), lCrete = 0.5 },
	["2c"] = { "quadrupede", c = rgb(250, 200, 92), long = 2, haut = 1.7, gros = 1.4, cou = 2.3, tete = 1.2, lmuseau = 0.75, oreilles = "tombantes", cornes = "petites", cCornes = rgb(255, 170, 70), neonCornes = true, motif = "taches", cMotif = rgb(190, 104, 50), queue = "fine" },
	["2d"] = { "quadrupede", c = rgb(140, 122, 104), long = 3, haut = 0.9, gros = 2.2, tete = 1.7, cornes = "taureau", cCornes = rgb(230, 214, 180), iris = rgb(255, 120, 40), yeuxNeon = true, joues = false },
	["2e"] = { "quadrupede", c = rgb(176, 88, 44), long = 2.8, haut = 1, gros = 1.8, tete = 1.8, criniere = rgb(120, 40, 34), cornes = "dragon", cCornes = rgb(255, 200, 90), queue = "longue", iris = rgb(255, 220, 90), yeuxNeon = true, joues = false },
	["3a"] = { "boule", c = rgb(120, 206, 84), ventre = rgb(236, 250, 190), gros = 2.2, haut = 1.6, yeuxHaut = true, pattes = rgb(255, 170, 70), taches = rgb(60, 156, 72) },
	["3b"] = { "oiseau", c = rgb(226, 52, 60), ventre = rgb(255, 208, 70), haut = 0.5, gros = 1.5, tete = 1.4, aile = rgb(40, 150, 220), aile2 = rgb(255, 208, 60), bec = rgb(60, 46, 66), huppe = rgb(40, 190, 120), traine = 1.4 },
	["3c"] = { "colosse", c = rgb(150, 92, 60), c2 = rgb(236, 190, 150), gros = 0.8, tete = 1.9, masque = rgb(236, 190, 150), oreilles = "rondes", tambour = rgb(214, 50, 50), queue = true },
	["3d"] = { "colosse", c = rgb(92, 104, 92), c2 = rgb(66, 78, 70), poings = rgb(66, 78, 70), gros = 1.5, tete = 1.3, coeur = rgb(120, 255, 120), visiere = rgb(120, 255, 120), joues = false },
	["3e"] = { "serpent", c = rgb(30, 110, 84), ventre = rgb(200, 170, 80), gros = 1.6, tete = 2, crete = rgb(230, 80, 60), ailes = rgb(24, 96, 76), ailes2 = rgb(220, 170, 60), iris = rgb(255, 220, 80), yeuxNeon = true, joues = false },
	["4a"] = { "quadrupede", c = rgb(244, 170, 100), ventre = rgb(255, 232, 190), long = 2.4, haut = 0.25, gros = 1.2, tete = 1.4, queue = "longue", crete = rgb(206, 84, 54), lCrete = 0.55, motif = "taches", cMotif = rgb(206, 84, 54), museau = 0.36, lmuseau = 0.7, cMuseau = rgb(244, 170, 100) },
	["4b"] = { "quadrupede", c = rgb(214, 140, 104), long = 2.2, haut = 0.35, gros = 1.7, tete = 1.2, lmuseau = 0.95, oreilles = "pointues", motif = "plaques", cMotif = rgb(170, 84, 62), cMotif2 = rgb(200, 110, 80), queue = "longue" },
	["4c"] = { "quadrupede", c = rgb(222, 158, 100), long = 2.4, haut = 1.5, gros = 1.5, cou = 1.1, tete = 1.35, lmuseau = 0.8, oreilles = "rondes", bosse = rgb(196, 126, 74), queue = "fine", motif = "taches", cMotif = rgb(196, 126, 74) },
	["4d"] = { "pinces", c = rgb(96, 34, 40), ventre = rgb(150, 70, 50), gros = 2.4, long = 1, dard = rgb(255, 110, 40), cPince = rgb(120, 40, 44), pattes = rgb(66, 26, 34), joues = false },
	["4e"] = { "colosse", c = rgb(50, 44, 58), c2 = rgb(214, 160, 60), poings = rgb(50, 44, 58), gros = 1.2, tete = 1.4, cornes = "taureau", cCornes = rgb(214, 160, 60), coeur = rgb(170, 90, 255), visiere = rgb(170, 90, 255), joues = false },
	["5a"] = { "oiseau", c = rgb(64, 86, 132), haut = 0.2, gros = 2, tete = 1.7, casque = rgb(226, 50, 60), aile = rgb(52, 70, 112), traine = 0.5, lBec = 0.35 },
	["5b"] = { "quadrupede", c = rgb(214, 236, 255), long = 1.9, haut = 0.7, gros = 1.5, tete = 1.5, oreilles = "longues", dedans = rgb(130, 200, 255), queue = "pompon", crete = rgb(130, 210, 255), neonCrete = true, lCrete = 0.6, museau = 0.3, lmuseau = 0.35, iris = rgb(40, 90, 190) },
	["5c"] = { "quadrupede", c = rgb(250, 252, 255), ventre = rgb(222, 236, 252), long = 2.6, haut = 0.7, gros = 2.3, tete = 1.9, oreilles = "rondes", dedans = rgb(170, 200, 240), queue = "pompon", pieds = rgb(150, 180, 224), museau = 0.4, lmuseau = 0.5 },
	["5d"] = { "colosse", c = rgb(176, 200, 226), c2 = rgb(120, 146, 186), poings = rgb(96, 120, 164), gros = 1.5, tete = 1.4, cornes = "taureau", cCornes = rgb(120, 220, 255), coeur = rgb(120, 220, 255), visiere = rgb(120, 220, 255), joues = false },
	["5e"] = { "serpent", c = rgb(110, 150, 200), ventre = rgb(210, 232, 250), gros = 1.5, tete = 2, cornes = "dragon", cCornes = rgb(190, 240, 255), ailes = rgb(90, 130, 190), ailes2 = rgb(170, 220, 255), iris = rgb(120, 230, 255), yeuxNeon = true, joues = false },
	["6a"] = { "boule", c = rgb(250, 232, 214), gros = 1.7, haut = 1.9, chapeau = rgb(196, 70, 200), pois = rgb(190, 255, 130), neonPois = true },
	["6b"] = { "boule", c = rgb(150, 230, 120), gros = 2, haut = 1.5, coquille = rgb(140, 84, 190), coquille2 = rgb(206, 150, 240), cornes = "antennes", cCornes = rgb(255, 120, 220), gouttes = true },
	["6c"] = { "boule", c = rgb(94, 70, 150), ventre = rgb(190, 164, 236), gros = 1.9, haut = 1.8, vol = 1.8, oreilles = "pointues", ailes = rgb(70, 50, 120), ailes2 = rgb(140, 100, 200), iris = rgb(255, 214, 80), yeuxNeon = true },
	["6d"] = { "pinces", c = rgb(56, 40, 72), ventre = rgb(96, 60, 110), gros = 2.6, long = 1, dard = rgb(150, 255, 90), cPince = rgb(74, 50, 92), pattes = rgb(44, 32, 58), joues = false },
	["6e"] = { "serpent", c = rgb(66, 60, 96), ventre = rgb(150, 190, 100), gros = 1.5, tetes = 3, tete = 1.7, crete = rgb(150, 255, 90), cornes = "dragon", cCornes = rgb(200, 220, 160), haut = 0, leve = 2.6, iris = rgb(170, 255, 90), yeuxNeon = true, joues = false },
	["7a"] = { "nageur", c = rgb(255, 150, 70), nageoire = rgb(255, 208, 90), bulles = rgb(200, 244, 255) },
	["7b"] = { "pinces", c = rgb(240, 84, 70), ventre = rgb(255, 214, 180), gros = 2.5, tambour = rgb(200, 44, 56), pince = 1.15 },
	["7c"] = { "tortue", c = rgb(120, 214, 180), carapace = rgb(44, 124, 140), bord = rgb(240, 224, 180), plaque = rgb(76, 176, 180), dos = "corail", cDos = rgb(255, 110, 130), cDos2 = rgb(255, 190, 90) },
	["7d"] = { "nageur", c = rgb(34, 50, 74), ventre = rgb(80, 100, 120), nageoire = rgb(30, 90, 110), gros = 3, long = 3.4, vol = 2, plate = true, oeil = 0.3 },
	["7e"] = { "boule", c = rgb(110, 44, 70), ventre = rgb(190, 110, 110), gros = 2.7, haut = 2.4, tentacules = rgb(120, 48, 76), tentacules2 = rgb(80, 30, 60), iris = rgb(255, 210, 80), yeuxNeon = true },
	["8a"] = { "boule", c = rgb(255, 130, 44), ventre = rgb(255, 216, 100), gros = 1.8, haut = 1.7, flammes = rgb(255, 84, 30), flammes2 = rgb(255, 206, 70) },
	["8b"] = { "quadrupede", c = rgb(52, 38, 50), ventre = rgb(255, 150, 60), long = 2.6, haut = 0.25, gros = 1.25, tete = 1.5, queue = "longue", motif = "taches", cMotif = rgb(255, 120, 30), neonMotif = true, cMuseau = rgb(52, 38, 50), lmuseau = 0.5, iris = rgb(255, 170, 40), yeuxNeon = true, joues = false },
	["8c"] = { "tortue", c = rgb(120, 84, 84), carapace = rgb(58, 42, 52), bord = rgb(90, 62, 66), plaque = rgb(255, 120, 34), neon = true, dos = "volcan", cDos = rgb(255, 200, 70) },
	["8d"] = { "quadrupede", c = rgb(54, 40, 46), ventre = rgb(120, 50, 40), long = 2.8, haut = 1.1, gros = 1.9, tete = 1.8, oreilles = "pointues", dedans = rgb(255, 100, 40), queue = "longue", iris = rgb(255, 120, 40), yeuxNeon = true, joues = false },
	["8e"] = { "colosse", c = rgb(74, 46, 50), c2 = rgb(48, 34, 44), poings = rgb(255, 110, 40), gros = 1.5, tete = 1.4, cornes = "taureau", cCornes = rgb(230, 200, 160), coeur = rgb(255, 120, 40), visiere = rgb(255, 150, 50), joues = false },
	["9a"] = { "quadrupede", c = rgb(226, 232, 246), ventre = rgb(130, 140, 176), forme = BLOC, long = 1.9, haut = 0.7, gros = 1.4, tete = 1.5, museau = 0, oreilles = "pointues", dedans = rgb(64, 232, 255), queue = "fine", cBout = rgb(64, 232, 255), motif = "rayures", cMotif = rgb(64, 232, 255), neonMotif = true, iris = rgb(64, 232, 255), yeuxNeon = true, joues = false },
	["9b"] = { "boule", c = rgb(74, 78, 126), gros = 1.8, haut = 1.5, vol = 1.9, oeilUnique = true, iris = rgb(190, 255, 80), anneau = rgb(190, 255, 80), anneau2 = rgb(255, 255, 210), cornes = "antennes", cCornes = rgb(255, 64, 180) },
	["9c"] = { "colosse", c = rgb(244, 246, 252), c2 = rgb(44, 40, 70), jambes = rgb(44, 40, 70), poings = rgb(44, 40, 70), gros = 0.8, tete = 2.1, forme = BLOC, visiere = rgb(255, 90, 190), oreilles = "rondes", coeur = rgb(255, 90, 190) },
	["9d"] = { "quadrupede", c = rgb(74, 80, 104), ventre = rgb(44, 46, 68), forme = BLOC, long = 2.6, haut = 1.3, gros = 1.8, tete = 2, lmuseau = 0.9, queue = "longue", iris = rgb(255, 60, 90), yeuxNeon = true, joues = false },
	["9e"] = { "colosse", c = rgb(48, 50, 78), c2 = rgb(32, 32, 52), poings = rgb(64, 232, 255), gros = 1.5, tete = 1.35, forme = BLOC, visiere = rgb(255, 60, 90), cornes = "taureau", cCornes = rgb(255, 60, 150), coeur = rgb(64, 232, 255), reacteurs = rgb(255, 60, 170) },
	["10a"] = { "boule", c = rgb(110, 240, 170), ventre = rgb(200, 255, 214), gros = 2.3, haut = 1.8, cornes = "antennes", cCornes = rgb(255, 230, 90), gouttes = true, taches = rgb(60, 190, 150) },
	["10b"] = { "boule", c = rgb(170, 90, 230), gros = 2, haut = 2, vol = 2, oeilUnique = true, iris = rgb(110, 255, 160), tentacules = rgb(200, 130, 250), tentacules2 = rgb(110, 255, 160) },
	["10c"] = { "pinces", c = rgb(70, 214, 150), ventre = rgb(210, 255, 190), gros = 1.9, long = 1.3, haut = 1.1, buste = true, cPince = rgb(190, 255, 120), neonPince = true, ailes = rgb(180, 130, 255), pince = 1.1, iris = rgb(255, 70, 160) },
	["10d"] = { "colosse", c = rgb(46, 34, 74), c2 = rgb(30, 24, 50), poings = rgb(206, 200, 214), gros = 1.2, tete = 1.4, cornes = "dragon", cCornes = rgb(150, 110, 240), coeur = rgb(120, 255, 220), visiere = rgb(120, 255, 220), joues = false },
	["10e"] = { "serpent", c = rgb(48, 34, 86), ventre = rgb(120, 80, 190), gros = 1.7, tete = 2.3, cornes = "dragon", cCornes = rgb(255, 220, 140), ailes = rgb(60, 40, 110), ailes2 = rgb(170, 90, 230), crete = rgb(130, 255, 210), iris = rgb(255, 236, 150), yeuxNeon = true, joues = false, leve = 3 },
}

---------------------------------------------------------------- teintes spéciales
-- Nouvelle couleur d'un point de la créature, ou nil s'il garde la sienne.
local function teinte(numero: number, couleur: Color3, place: Vector3): Color3?
	local _, _, clair = couleur:ToHSV()
	if clair < 0.16 then
		return nil -- les yeux restent noirs
	elseif numero == 4 then
		return Color3.fromHSV((place.Y * 0.13 + place.Z * 0.09 + 5) % 1, 0.62, 1)
	end
	return Creatures.teintes[numero].couleur:Lerp(Color3.new(0, 0, 0), (1 - clair) * 0.55):Lerp(BLANC, math.max(0, clair - 0.9) * 2)
end

local function teinter(pieces: { BasePart }, origine: CFrame, numero: number, modele: string?)
	if not Creatures.teintes[numero].couleur then
		return
	end
	if modele then -- sculpture : les couleurs sont sur les sommets
		Maillages.repeindre(modele, tostring(numero), pieces, function(couleur, place)
			local c = teinte(numero, couleur, place)
			if c and numero == 4 then -- garde les ombres peintes
				local _, _, clair = couleur:ToHSV()
				return Color3.new(0, 0, 0):Lerp(c, 0.45 + 0.55 * clair)
			end
			return c
		end)
	end
	for _, o in pieces do
		local c = if modele and o.Material ~= NEON then nil else teinte(numero, o.Color, origine:PointToObjectSpace(o.CFrame.Position))
		if c then
			o.Color = c
		end
		if numero ~= 4 then
			o.Reflectance = 0.12
		end
	end
end

-- Les monstres géants ont un squelette : client/Squelette les anime. Rangé d'après la table des places de Bestiaire.construire.
local squelettes: { [any]: Squelette.Corps } = setmetatable({}, { __mode = "k" }) :: any
local GEANT_SIMPLE = 3.4 -- un monstre en formes simples, à la taille de sa sculpture
function Bestiaire.squelette(places: { CFrame }): Squelette.Corps?
	return squelettes[places]
end
function Bestiaire.geant(id: string): boolean
	return Biomes.parId[id].rarete >= 4
end
-- Hauteur et demi-largeur d'un monstre au repos, avant tout agrandissement.
function Bestiaire.gabarit(id: string): (number, number)
	local haut, large = 14, 7
	for _, g in Maillages.modele(id) or {} do
		local t, c = g.piece.Size, g.cadre.Position
		haut = math.max(haut, c.Y + t.Y / 2)
		large = math.max(large, math.abs(c.X) + t.X / 2, math.abs(c.Z) + t.Z / 2)
	end
	return haut, large
end
-- Vrai si la créature peut être construite tout de suite ; un monstre pas encore sculpté est commandé, et rappel() suit.
function Bestiaire.pret(id: string, rappel: (() -> ())?): boolean
	return not Bestiaire.geant(id) or Maillages.monstre(id, rappel)
end

-- Construit une créature dans parent, posée sur cf. Renvoie ses pièces et leur place par rapport à cf (pour l'animer).
-- grossir : taille dans le monde (Config.ECHELLE_CREATURES par défaut).
function Bestiaire.construire(c: Creatures.Creature, cf: CFrame, parent: Instance, grossir: number?): ({ BasePart }, { CFrame })
	local d = FICHES[c.id]
	local p: Pinceau = { parent = parent, origine = cf, pieces = {} }
	local sculptee = Maillages.poser(p, c.id, CFrame.identity, V(1, 1, 1))
	if not sculptee then
		FAMILLES[d[1]](p, d)
	end
	teinter(p.pieces, cf, c.teinte, if sculptee then c.id else nil)
	local e = Creatures.echelle(c) * (grossir or Config.ECHELLE_CREATURES)
	local monstre = sculptee and Squelette.existe(c.id)
	if Bestiaire.geant(c.id) and not monstre then
		e *= GEANT_SIMPLE
	end
	local places = {}
	for i, o in p.pieces do
		local l = cf:ToObjectSpace(o.CFrame)
		if e ~= 1 then
			o.Size *= e
			l = CF(l.Position * e) * (l - l.Position)
			o.CFrame = cf * l
		end
		places[i] = l
	end
	if monstre then
		squelettes[places] = Squelette.creer(c.id, p.pieces, places, e)
	end
	return p.pieces, places
end

-- Mouvements : tout est continu (aucun saut d'une image à l'autre), avec élan, étirement et écrasement comme en dessin animé.
local function doux(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * u * (u * (u * 6 - 15) + 10)
end
Bestiaire.doux = doux

local function geste(id: string, t: number, e: number?): (CFrame, number)
	local c = Biomes.parId[id]
	local g = e or Config.ECHELLE_CREATURES
	local genre = (c.biome + c.rarete) % 4
	local souffle = 1 + 0.018 * math.sin(t * 2.6)
	if genre == 0 then -- il se ramasse, bondit, s'écrase en retombant
		local u = t % 1.3 / 1.3
		local cap = math.sin(t * 0.7) * 0.55
		if u < 0.24 then
			return A(0, cap, 0), 1 - 0.2 * math.sin(u / 0.24 * math.pi / 2)
		elseif u < 0.68 then
			local v = (u - 0.24) / 0.44
			local depart = 1 - doux(v * 6) -- encore ramassé au décollage
			return CF(0, 4 * v * (1 - v) * 1.15 * g, 0) * A(0.16 * (v - 0.5), cap, 0), 1 - 0.2 * depart + 0.15 * math.sin(v * math.pi) ^ 0.5 * math.abs(1 - 2 * v)
		end
		local v = (u - 0.68) / 0.32
		return A(0, cap, 0), 1 - 0.24 * math.sin(math.min(1, v * 4) * math.pi / 2) * math.exp(-v * 5.5) * math.cos(v * 9) * (1 - v)
	elseif genre == 1 then -- d'un pied sur l'autre
		local s, k = math.sin(t * 4.4), (1 - math.cos(t * 8.8)) / 2
		return CF(s * 0.26 * g, k * 0.17 * g, 0) * A(0, math.sin(t * 2.2) * 0.38, -s * 0.2), 0.95 + 0.09 * k
	elseif genre == 2 then -- il prend son élan à l'envers, saute en se tournant, se rétablit
		local u = t % 3.6
		local elan = doux(u / 0.5) - doux((u - 0.5) / 0.16)
		local v = math.clamp((u - 0.52) / 0.8, 0, 1)
		local r = math.max(0, u - 1.32)
		local rebond = if u > 1.32 then math.exp(-r * 5) * math.sin(r * 13) else 0
		return CF(0, 4 * v * (1 - v) * 1.25 * g, 0) * A(0, -0.55 * elan + math.sin(v * math.pi) * 0.8 + rebond * 0.2, math.sin(t * 1.7) * 0.04), souffle - 0.17 * elan + 0.1 * math.sin(v * math.pi) - 0.16 * rebond
	end
	-- curieux : il regarde à gauche, puis à droite, penche la tête et sursaute
	local u = t % 5
	local cap = -0.55 + 1.1 * (doux((u - 0.4) / 0.5) - doux((u - 2.9) / 0.5))
	local penche = doux((u - 1.2) / 0.35) - doux((u - 2.4) / 0.35)
	local s = math.clamp((u - 3.7) / 0.5, 0, 1)
	return CF(0, 4 * s * (1 - s) * 0.45 * g, 0) * A(-0.05 * penche, cap, 0.2 * penche), souffle + 0.1 * math.sin(s * math.pi) - 0.06 * penche
end

-- Danse sur place, une des quatre par créature : bonds, dandinement, demi-tour, curieux. e : taille dans le monde.
-- Lente et petite : c'est un décor vivant, pas un spectacle. Renvoie la place et l'étirement en hauteur (1 = normal).
function Bestiaire.danse(id: string, t: number, e: number?): (CFrame, number)
	if Bestiaire.geant(id) then
		return CFrame.identity, 1 -- un monstre ne danse pas
	end
	local cf, etire = geste(id, t * 0.6, e)
	return CFrame.identity:Lerp(cf, 0.55), 1 + (etire - 1) * 0.5
end

-- Marche ou course : pas = phase (radians, un pas tous les pi), fort = 0 (pas) à 1 (fuite).
function Bestiaire.marche(pas: number, fort: number, e: number?): (CFrame, number)
	local g = e or Config.ECHELLE_CREATURES
	local s, k = math.sin(pas), (1 - math.cos(pas * 2)) / 2
	return CF(0, k * (0.11 + 0.2 * fort) * g, 0) * A(-0.05 - 0.2 * fort, s * 0.07, s * 0.08), 0.97 + (0.05 + 0.06 * fort) * k
end

-- Place une créature. b : { pieces, places, cadres, tailles } ; etire : étirement en hauteur, elle s'affine quand elle grandit.
function Bestiaire.poser(b, cf: CFrame, etire: number)
	local s = squelettes[b.places]
	if s then -- la vedette d'une scène bouge à chaque image ; très loin, une image sur deux, sur quatre, puis presque plus
		local d = (cf.Position - workspace.CurrentCamera.CFrame.Position).Magnitude
		s.attente -= 1
		if s.attente > 0 then
			return
		end
		s.attente = if s.vedette or d < 230 then 1 elseif d < 340 then 2 elseif d < 480 then 4 else 30
		Squelette.animer(s, cf, Squelette.heure())
		Squelette.cadres(s, b.cadres)
		workspace:BulkMoveTo(b.pieces, b.cadres, Enum.BulkMoveMode.FireCFrameChanged)
		return
	end
	local large = 1 / math.sqrt(etire)
	local forme = V(large, etire, large)
	if not b.tailles then
		b.tailles, b.droites, b.forme = {}, {}, 1
		for i, o in b.pieces do
			b.tailles[i] = o.Size
			b.droites[i] = b.places[i].RightVector.X > 0.999 and b.places[i].UpVector.Y > 0.999
		end
	end
	if math.abs(etire - b.forme) > 0.001 then
		b.forme = etire
		for i, o in b.pieces do
			if b.droites[i] then
				o.Size = b.tailles[i] * forme
			end
		end
	end
	for i, l in b.places do
		b.cadres[i] = cf * (CF(l.Position * forme) * l.Rotation)
	end
	workspace:BulkMoveTo(b.pieces, b.cadres, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Hauteur et largeur occupées (pour les caméras et les étiquettes).
function Bestiaire.mesure(places: { CFrame }, pieces: { BasePart }): (number, number)
	local haut, large = 0, 0
	for i, l in places do
		local k = if pieces[i]:IsA("MeshPart") then 0.5 else 0.4 -- une boule penchée tient moins de place que sa boîte
		haut = math.max(haut, l.Position.Y + pieces[i].Size.Y * k)
		large = math.max(large, math.abs(l.Position.X) + pieces[i].Size.X * k, math.abs(l.Position.Z) + pieces[i].Size.Z * k)
	end
	return haut, large
end

for _, c in Biomes.creatures do
	assert(FICHES[c.id], c.id)
end

return Bestiaire
