-- Les plots du sol, comme sur une plaque de jeu de construction. Un tapis de carreaux suit la caméra : chaque carreau
-- prend la couleur et la hauteur de la zone où il tombe, ou disparaît (dalles lisses, eau, bâtiments).
-- Grille du monde : un plot tous les deux studs, carreaux de 8 studs, coupés en quatre au bord d'une zone.
local RunService = game:GetService("RunService")

local Maillages = require(script.Parent.Maillages)

local Plaques = { origine = Vector3.zero }

local CASE, PAS, RAYON = 8, 2, 96
local PRES = 44 -- au-delà, seul le dessus des plots est dessiné
local N = math.ceil(RAYON * 2 / CASE)
local LOIN = CFrame.new(0, -400, 0)

type Zone = { x1: number, z1: number, x2: number, z2: number, y: number, couleur: Color3?, rond: boolean? }
local zones: { Zone } = {}

-- La dernière zone posée passe devant. couleur nil : pas de plots ici. rond : disque inscrit dans le rectangle.
function Plaques.zone(x1: number, z1: number, x2: number, z2: number, y: number, couleur: Color3?, rond: boolean?)
	table.insert(zones, { x1 = math.min(x1, x2), z1 = math.min(z1, z2), x2 = math.max(x1, x2), z2 = math.max(z1, z2), y = y, couleur = couleur, rond = rond })
end

-- Le sol qui s'étend partout, sous toutes les autres zones.
function Plaques.fond(y: number, couleur: Color3)
	table.insert(zones, 1, { x1 = -4000, z1 = -4000, x2 = 4000, z2 = 4000, y = y, couleur = couleur })
end

-- Zone d'un carré de côté c dont le coin est (x, z). Deuxième valeur : le carré est à cheval sur un bord.
local function lire(x: number, z: number, c: number): (Zone?, boolean)
	for i = #zones, 1, -1 do
		local q = zones[i]
		if x + c <= q.x1 or x >= q.x2 or z + c <= q.z1 or z >= q.z2 then
			continue
		end
		if q.rond then
			local cx, cz, r = (q.x1 + q.x2) / 2, (q.z1 + q.z2) / 2, (q.x2 - q.x1) / 2
			local px, pz = math.clamp(cx, x, x + c) - cx, math.clamp(cz, z, z + c) - cz
			if px * px + pz * pz >= r * r then
				continue
			end
			local lx, lz = math.max(math.abs(x - cx), math.abs(x + c - cx)), math.max(math.abs(z - cz), math.abs(z + c - cz))
			if lx * lx + lz * lz <= r * r then
				return q, false
			end
			return nil, true
		end
		if x >= q.x1 - 0.01 and x + c <= q.x2 + 0.01 and z >= q.z1 - 0.01 and z + c <= q.z2 + 0.01 then
			return q, false
		end
		return nil, true
	end
	return nil, false
end

type Case = { i: number?, j: number?, pres: boolean?, grand: BasePart, loin: BasePart, petits: { BasePart }? }
local cases: { Case } = {}
local modeleGrand: BasePart?, modelePetit: BasePart?, modeleLoin: BasePart? = nil, nil, nil
local dossier: Folder? = nil

local function poser(o: BasePart, q: Zone, x: number, z: number, c: number)
	local cf = CFrame.new(x + c / 2, q.y + o.Size.Y / 2, z + c / 2)
	if o.CFrame ~= cf then
		o.CFrame = cf
	end
	if o.Color ~= q.couleur then
		o.Color = q.couleur :: Color3
	end
end
local function ranger(o: BasePart)
	if o.CFrame ~= LOIN then
		o.CFrame = LOIN
	end
end

local function remplir(k: Case, i: number, j: number, pres: boolean)
	k.i, k.j, k.pres = i, j, pres
	local x, z = Plaques.origine.X + i * CASE, Plaques.origine.Z + j * CASE
	local q, bord = lire(x, z, CASE)
	if q and q.couleur then
		poser(if pres then k.grand else k.loin, q, x, z, CASE)
		ranger(if pres then k.loin else k.grand)
	else
		ranger(k.grand)
		ranger(k.loin)
	end
	if bord then
		local petits = k.petits
		if not petits then
			petits = {}
			for n = 1, 4 do
				local o = (modelePetit :: BasePart):Clone()
				o.Parent = dossier
				petits[n] = o
			end
			k.petits = petits
		end
		for n = 0, 3 do
			local px, pz = x + n % 2 * CASE / 2, z + n // 2 * CASE / 2
			local r = lire(px, pz, CASE / 2)
			if r and r.couleur then
				poser((petits :: any)[n + 1], r, px, pz, CASE / 2)
			else
				ranger((petits :: any)[n + 1])
			end
		end
	elseif k.petits then
		for _, o in k.petits do
			ranger(o)
		end
	end
end

local centreI, centreJ = nil :: number?, nil :: number?
local function suivre()
	local camera = workspace.CurrentCamera.CFrame
	local vue = camera.LookVector * Vector3.new(1, 0, 1)
	local p = camera.Position + (if vue.Magnitude > 0.05 then vue.Unit else Vector3.zero) * 52 - Plaques.origine -- surtout devant
	local ci, cj = math.floor(p.X / CASE), math.floor(p.Z / CASE)
	local oeil = camera.Position - Plaques.origine
	local oi, oj = math.floor(oeil.X / CASE), math.floor(oeil.Z / CASE)
	if ci == centreI and cj == centreJ then
		return
	end
	centreI, centreJ = ci, cj
	local demi = N // 2
	for a = 0, N - 1 do
		for b = 0, N - 1 do
			local i, j = ci - demi + a, cj - demi + b
			local k = cases[i % N * N + j % N + 1]
			local pres = (i - oi) ^ 2 + (j - oj) ^ 2 < (PRES / CASE) ^ 2 and oeil.Y < 60
			if k.i ~= i or k.j ~= j or k.pres ~= pres then
				remplir(k, i, j, pres)
			end
		end
	end
end

-- Tout relire : une zone vient d'être ajoutée après le départ.
function Plaques.relire()
	for _, k in cases do
		k.i = nil
	end
	centreI = nil
end

function Plaques.cacher()
	if dossier then
		dossier.Parent = nil
	end
end

function Plaques.demarrer()
	modeleGrand, modelePetit, modeleLoin = Maillages.tapis(CASE / PAS, PAS), Maillages.tapis(CASE / PAS / 2, PAS), Maillages.tapis(CASE / PAS, PAS, true)
	if not modeleGrand or not modelePetit or not modeleLoin then
		return -- Roblox refuse les maillages : le sol reste lisse
	end
	local f = Instance.new("Folder")
	f.Name = "Plaques"
	dossier = f
	for n = 1, N * N do
		local o = modeleGrand:Clone()
		o.CFrame = LOIN
		o.Parent = f
		local l = modeleLoin:Clone()
		l.CFrame = LOIN
		l.Parent = f
		cases[n] = { grand = o, loin = l }
	end
	f.Parent = workspace
	RunService.Heartbeat:Connect(suivre)
end

return Plaques
