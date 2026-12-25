-- Le couloir des biomes derrière le torii du joueur, construit chez lui seulement (les autres ont le leur).
-- Repère : base du torii, le couloir part vers -z. Dix biomes à la suite, entre deux falaises.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Biomes = require(Partage.Biomes)
local Config = require(Partage.Config)
local Bestiaire = require(script.Parent.Bestiaire)
local Flore = require(script.Parent.Flore)
local Maillages = require(script.Parent.Maillages)
local Plaques = require(script.Parent.Plaques)
local piece = Bestiaire.piece

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local NOIR, BLANC = rgb(18, 12, 24), Color3.new(1, 1, 1)
local L, LARG = Config.LONGUEUR_BIOME, Config.LARGEUR_COULOIR
local BORD = LARG / 2
local SOL = 0.2 -- dessus du sol des biomes, au-dessus du sol du village

local Monde = {}

-- Petits détails au sol, par biome : { couleur, taille, néon }
local SEMIS = {
	cerisiers = { rgb(255, 190, 214), V(1.1, 0.3, 1.1) }, savane = { rgb(250, 214, 120), V(0.5, 2, 0.5) }, jungle = { rgb(120, 220, 90), V(1.4, 1.1, 1.4) },
	desert = { rgb(196, 90, 60), V(2, 1.2, 1.7) }, neige = { rgb(255, 255, 255), V(3.4, 1.3, 3) }, marais = { rgb(150, 240, 110), V(0.7, 0.7, 0.7), true },
	mer = { rgb(255, 214, 130), V(1.3, 0.5, 1.3) }, volcan = { rgb(255, 110, 36), V(2.6, 0.24, 1), true }, neon = { rgb(255, 64, 180), V(0.4, 0.3, 6), true }, planete = { rgb(130, 255, 190), V(1, 0.9, 1), true },
}

---------------------------------------------------------------- un biome
local function hasard(graine: number): () -> number
	local r = Random.new(graine)
	return function()
		return r:NextNumber()
	end
end

-- entree : milieu du bord sud du biome. Renvoie le dossier.
function Monde.biome(n: number, entree: CFrame): Folder
	local b = Biomes.liste[n]
	local a = hasard(n * 97)
	local dossier = Instance.new("Folder")
	dossier.Name = "Biome" .. n
	local relief = Instance.new("Model")
	relief.Name = "Relief"
	relief.Parent = dossier
	local sol = { parent = dossier, origine = entree, pieces = {} }
	local p = { parent = relief, origine = entree, pieces = {} }

	-- sol : une grande plaque de base, et des plaques plus sombres posées dessus, toutes à plots
	piece(sol, V(LARG, 2, L), CF(0, SOL - 1, -L / 2), b.sol, "bloc")
	local coin = entree.Position
	Plaques.zone(coin.X - BORD, coin.Z - L, coin.X + BORD, coin.Z, coin.Y + SOL, b.sol)
	local CASE = 8
	for i = 1, 9 do
		local l, p = (2 + math.floor(a() * 2)) * CASE, (2 + math.floor(a() * 2)) * CASE
		local x = -BORD + math.floor(a() * ((LARG - l) / CASE + 1)) * CASE
		local z1 = math.floor((coin.Z - Plaques.origine.Z - (i - 0.1 - a() * 0.3) * (L - 40) / 9) / CASE) * CASE + Plaques.origine.Z -- calé sur la grille des plots
		local z = z1 - coin.Z
		if z - p > -L and z < 0 then
			piece(sol, V(l, 0.5, p), CF(x + l / 2, SOL + 0.05, z - p / 2), b.sol2, "bloc")
			Plaques.zone(coin.X + x, z1 - p, coin.X + x + l, z1, coin.Y + SOL + 0.3, b.sol2)
		end
	end
	-- falaises : blocs de hauteurs différentes, coiffés, avec deux grottes
	for _, s in { -1, 1 } do
		local z = 0
		local i = 0
		while z < L - 1 do
			local l = math.min(L - z, 34 + a() * 18)
			if L - z - l < 18 then
				l = L - z
			end
			local h = 34 + a() * 22
			local x = s * (BORD + 12 + a() * 4)
			local grotte = i % 3 == 1
			local modele = if grotte then "falaise-grotte" else `falaise-{1 + (i + n) % 3}`
			if not Maillages.poser(p, modele, CF(x, -1, -(z + l / 2)) * A(0, if s == 1 then 0 else math.pi, 0), V(1.7, (h + 1) / 27, (l + 0.6) / 24), { roche = { b.roche:Lerp(NOIR, a() * 0.1) }, mousse = { b.mousse } }, true) then
				piece(p, V(29, h, l), CF(x, h / 2 - 1, -(z + l / 2)), b.roche:Lerp(NOIR, a() * 0.14), "bloc")
				piece(p, V(30.4, h * 0.34, l * 0.7), CF(x - s * 1.6, h * 0.17 - 1, -(z + l * 0.42)), b.roche:Lerp(BLANC, 0.1), "bloc") -- pied de falaise
				piece(p, V(31.2, 3.4, l + 0.8), CF(x, h - 0.4, -(z + l / 2)), b.mousse, "bloc")
				for k = 0, 2 do -- mousse qui coule sur la paroi
					piece(p, V(2.2, 3 + a() * 5, l * 0.24), CF(x - s * 14.5, h - 2.4, -(z + l * (0.2 + k * 0.3))), b.mousse)
				end
				piece(p, V(6, 5 + a() * 5, 9), CF(x - s * 13.6, 1, -(z + l * a())), b.roche:Lerp(BLANC, 0.08))
				if grotte then -- grotte d'où sortent les créatures
					local g = CF(x - s * 14.7, 0, -(z + l / 2))
					piece(p, V(1.4, 15, 11), g * CF(0, 1.6, 0), NOIR)
					for k = 0, 6 do
						local t = k / 6 * math.pi
						piece(p, V(2.6, 3.4, 3.4), g * CF(-s * 0.4, 1.4 + math.sin(t) * 7.6, math.cos(t) * 5.9), b.roche:Lerp(BLANC, 0.22))
					end
				end
			end
			Flore.planter(p, CF(x + s * 2, h + 0.6, -(z + l / 2)) * A(0, a() * 6, 0), 1.3 + a() * 0.6, b, a)
			Flore.planter(p, CF(x - s * 5, h + 0.6, -(z + l * 0.15)) * A(0, a() * 6, 0), 0.8 + a() * 0.4, b, a)
			z += l
			i += 1
		end
	end
	-- végétation le long des bords : le milieu reste libre pour l'onde et les créatures
	-- grandes plantes au pied des falaises, plus petites vers le milieu
	for i = 1, 18 do
		local s = if i % 2 == 0 then 1 else -1
		local pres = i % 3 == 0
		Flore.planter(p, CF(s * (BORD - (if pres then 19 + a() * 8 else 5 + a() * 9)), SOL, -(i - 0.2 - a() * 0.6) * L / 18) * A(0, a() * 6, 0), if pres then 0.6 + a() * 0.3 else 1.25 + a() * 0.75, b, a)
	end
	local g = SEMIS[b.decor]
	for _ = 1, 30 do
		piece(sol, g[2] * (0.9 + a() * 1.1), CF((a() * 2 - 1) * (BORD - 4), SOL + 0.05, -a() * L) * A(0, a() * 6, 0), g[1], nil, g[3])
	end
	return dossier
end

---------------------------------------------------------------- le couloir du joueur
local couloir: { base: CFrame, biomes: { any }, dossier: Folder }? = nil

-- Milieu de l'endroit où s'arrête une onde (biome n, avancée 0 à 1), dans le repère du torii.
function Monde.profondeur(n: number, avancee: number): number
	return Config.DEPART_COULOIR + (n - 1) * L + (0.18 + 0.64 * avancee) * L
end

function Monde.numero(z: number): number -- biome à cette profondeur
	return math.clamp(math.floor((z - Config.DEPART_COULOIR) / L) + 1, 1, #Biomes.liste)
end

-- Le ciel peint suit le joueur le long du chemin.
local ciel: Model? = nil
function Monde.surCiel(m: Model)
	ciel = m
end

function Monde.construire(base: CFrame)
	if couloir then
		couloir.dossier:Destroy()
	end
	local dossier = Instance.new("Folder")
	dossier.Name = "Couloir"
	dossier.Parent = workspace
	couloir = { base = base, biomes = {}, dossier = dossier }
	-- seuil de bois sous le torii
	local p = { parent = dossier, origine = base, pieces = {} }
	for i = 0, 5 do
		piece(p, V(58, 0.7, 2.5), CF(0, SOL - 0.3, 2.2 - i * 2.6), if i % 2 == 0 then rgb(150, 92, 60) else rgb(132, 78, 52), "bloc")
	end
	-- entrée : les deux falaises vues du village finissent en rochers et en mousse, pas en mur plat
	local b, a = Biomes.liste[1], hasard(11)
	for _, s in { -1, 1 } do
		for i = 0, 9 do
			local h = 4 + (i % 5) * 9 + a() * 4
			piece(p, V(16 + a() * 8, 14 + a() * 6, 8), CF(s * (BORD + 2 + (i // 5) * 15 + a() * 5), h - 2, -Config.DEPART_COULOIR - 0.6), b.roche:Lerp(BLANC, a() * 0.12))
		end
		for i = 0, 5 do
			piece(p, V(7, 8 + a() * 11, 3), CF(s * (BORD + i * 5.4), 35 - a() * 3, -Config.DEPART_COULOIR + 1), b.mousse:Lerp(BLANC, i % 2 * 0.15))
		end
		Flore.planter(p, CF(s * (BORD + 7), SOL, -Config.DEPART_COULOIR + 9), 1.9, b, a)
	end
	for n in Biomes.liste do
		local entree = base * CF(0, 0, -Config.DEPART_COULOIR - (n - 1) * L)
		local biome = Monde.biome(n, entree)
		local pieces, relief = {}, biome:FindFirstChild("Relief") :: Instance
		for _, o in biome:GetChildren() do
			if o ~= relief then
				table.insert(pieces, { o = o, parent = biome })
			end
		end
		for _, o in relief:GetChildren() do
			table.insert(pieces, { o = o, parent = relief })
			o.Parent = nil -- il se pose petit à petit, quand on approche
		end
		for _, q in pieces do
			q.o.Parent = nil
		end
		biome.Parent = dossier
		table.insert(couloir.biomes, { dossier = biome, morceaux = pieces, poses = 0, centre = (entree * CF(0, 0, -L / 2)).Position, entree = entree, betes = {} })
		task.wait() -- un biome par image : pas de gel au chargement
	end
	-- fond du monde
	local fin = base * CF(0, 0, -Config.DEPART_COULOIR - #Biomes.liste * L)
	local dernier = couloir.biomes[#couloir.biomes]
	local fond = piece({ parent = dernier.dossier, origine = fin, pieces = {} }, V(LARG + 70, 52, 12), CF(0, 24, -5), Biomes.liste[#Biomes.liste].roche, "bloc")
	fond.Parent = nil
	table.insert(dernier.morceaux, { o = fond, parent = dernier.dossier })
	for n, v in couloir.biomes do
		local a = hasard(n * 31 + 5)
		for i = 1, 5 do
			local m = Instance.new("Model")
			local pieces, places = Bestiaire.construire({ id = Biomes.liste[n].creatures[i % 3 + 1].id, taille = 1, teinte = 1 }, CF(0, -500, 0), m)
			table.insert(v.betes, { modele = m, pieces = pieces, places = places, x = (a() * 2 - 1) * 32, z = -(i - 0.5) * L / 5, cadres = {}, cap = a() * 6, tourne = a() * 6, fuite = 0, pas = a() * 6, phase = a() * 10, vitesse = 4 + a() * 4 })
		end
		task.wait()
	end
end

-- Montre les biomes proches ; tout le couloir pendant la visée et le voyage de l'onde.
local entier = false
function Monde.toutMontrer(oui: boolean)
	entier = oui
end

local visibles, dernierTri = {}, 0
local cielPose: CFrame? = nil
local function trier(camera: Vector3)
	for n, v in (couloir :: any).biomes do
		local d = (v.centre - camera).Magnitude
		local voulu = d < (if entier then 1000 else 560)
		visibles[n] = voulu
		v.voulu, v.loin = voulu, d
		v.proche = d < 330
	end
end
-- Pose ou retire quelques morceaux par image, le biome le plus proche d'abord : jamais tout un monde d'un coup.
local function poser()
	local reste = 14
	while reste > 0 do
		local choix = nil
		for _, v in (couloir :: any).biomes do
			if (if v.voulu then v.poses < #v.morceaux else v.poses > 0) and (not choix or v.loin < choix.loin) then
				choix = v
			end
		end
		if not choix then
			return
		end
		for _ = 1, reste do
			if choix.voulu and choix.poses < #choix.morceaux then
				choix.poses += 1
				local q = choix.morceaux[choix.poses]
				q.o.Parent = q.parent
			elseif not choix.voulu and choix.poses > 0 then
				choix.morceaux[choix.poses].o.Parent = nil
				choix.poses -= 1
			else
				break
			end
			reste -= 1
		end
	end
end

-- Position au sol dans le couloir (repère du torii) -> monde.
function Monde.point(x: number, y: number, z: number): CFrame
	return (couloir :: any).base * CF(x, SOL + y, -z)
end

function Monde.pret(): boolean
	return couloir ~= nil and #couloir.biomes == #Biomes.liste
end

-- Fait fuir les créatures devant l'onde.
local onde: Vector3? = nil
function Monde.passage(position: Vector3?)
	onde = position
end

-- La scène de l'œuf : les créatures du coin laissent la place, et ce qui passe entre la caméra et la vedette s'efface.
local plateau: { ou: Vector3, rayon: number }? = nil
local obstacles: { { o: BasePart, voile: number } } = {}
local dernierVoile = 0
function Monde.scene(position: Vector3?, rayon: number?)
	plateau = if position then { ou = position, rayon = rayon or 40 } else nil
	if not position then
		for _, x in obstacles do
			x.o.LocalTransparencyModifier = if Maillages.caches[x.o] then 1 else 0
		end
		table.clear(obstacles)
	end
end
-- À appeler pendant le vol : relève les pièces de décor autour de l'arrivée.
local releve = 0
function Monde.reperer(position: Vector3)
	table.clear(obstacles)
	releve += 1
	local numero = releve
	local dossiers = { workspace:FindFirstChild("Ville") }
	for n, v in (couloir :: any).biomes do
		if visibles[n] and (v.centre - position).Magnitude < 420 then
			table.insert(dossiers, v.dossier)
		end
	end
	table.insert(dossiers, (couloir :: any).dossier)
	local vus: { [Instance]: boolean } = {}
	task.spawn(function() -- quelques centaines de pièces par image : le vol reste fluide
	local n = 0
	for _, d in dossiers do
		for _, o in d:GetDescendants() do
			n += 1
			if n % 400 == 0 then
				task.wait()
				if numero ~= releve or not o.Parent then
					if numero ~= releve then
						return
					end
					continue
				end
			end
			if o:IsA("BasePart") and not vus[o] and o.Transparency < 1 and (o.CFrame.Position - position).Magnitude < 170 and o.CFrame.Position.Y + o.Size.Y / 2 > position.Y + 1.6 and math.max(o.Size.X, o.Size.Z) < 120 then
				vus[o] = true
				table.insert(obstacles, { o = o, voile = 0 })
			end
		end
	end
	end)
end
-- La vue est-elle bouchée ? Test exact de la boîte de chaque pièce, un peu agrandie.
function Monde.degager(camera: Vector3, cible: Vector3)
	local t = os.clock()
	if t - dernierVoile < 0.05 then
		return
	end
	dernierVoile = t
	local axe, pres = (cible - camera).Unit, (cible - camera).Magnitude * 0.5
	for _, x in obstacles do
		local o = x.o
		if Maillages.caches[o] then
			continue
		end
		local a, d = o.CFrame:PointToObjectSpace(camera), o.CFrame:VectorToObjectSpace((cible - camera) * 0.86)
		local demi = o.Size / 2 + V(3, 3, 3)
		local entre, sort = 0, 1
		for _, q in { { a.X, d.X, demi.X }, { a.Y, d.Y, demi.Y }, { a.Z, d.Z, demi.Z } } do
			if math.abs(q[2]) < 1e-4 then
				if math.abs(q[1]) > q[3] then
					entre = 2
				end
			else
				local u, v = (-q[3] - q[1]) / q[2], (q[3] - q[1]) / q[2]
				entre, sort = math.max(entre, math.min(u, v)), math.min(sort, math.max(u, v))
			end
		end
		local bouche = entre <= sort
		if not bouche then -- un objet tout près de la caméra, dans le cadre : il passerait en gros au premier plan
			local vers = o.CFrame.Position - camera
			local d2 = vers:Dot(axe)
			bouche = d2 > 0 and d2 - math.max(o.Size.X, o.Size.Z) / 2 < pres and (vers - axe * d2).Magnitude - o.Size.Magnitude / 2 < d2 * 0.75
		end
		local voulu = if bouche then 1 else 0
		if x.voile ~= voulu or (voulu == 1 and o.LocalTransparencyModifier == 0) then
			x.voile = if voulu > x.voile then math.min(1, x.voile + 0.34) else math.max(0, x.voile - 0.2)
			o.LocalTransparencyModifier = x.voile
		end
	end
end

RunService.Heartbeat:Connect(function(dt)
	if not couloir then
		return
	end
	local camera = workspace.CurrentCamera.CFrame.Position
	local t = os.clock()
	if t - dernierTri > 0.05 then
		dernierTri = t
		trier(camera)
	end
	poser()
	-- le ciel peint suit la caméra : on ne sort jamais du décor
	if ciel then
		local loin = couloir.base:PointToObjectSpace(camera).Z < -20
		local voulu = if entier or loin then CF(couloir.base.X, 0, math.floor((camera.Z - 520) / 12) * 12) else CFrame.identity
		if voulu ~= cielPose then
			cielPose = voulu
			ciel:PivotTo(voulu)
		end
	end
	for _, v in couloir.biomes do
		if not v.proche then -- trop loin : ses créatures ne sont ni dessinées ni animées
			for _, b in if v.vivant then v.betes else {} do
				b.cachee, b.modele.Parent = true, nil
			end
			v.vivant = false
			continue
		end
		v.vivant = true
		for _, b in v.betes do
			local ici = (v.entree * CF(b.x, SOL, b.z)).Position
			local cachee = plateau ~= nil and (ici - plateau.ou).Magnitude < plateau.rayon
			if cachee ~= (b.cachee ~= false) then
				b.cachee = cachee
				b.modele.Parent = if cachee then nil else v.dossier
			end
			local peur = onde ~= nil and (ici - onde :: Vector3).Magnitude < 70
			b.fuite += ((if peur then 1 else 0) - b.fuite) * math.min(1, dt * (if peur then 14 else 2))
			local but = b.cap + math.sin(t * 0.35 + b.phase) * 1.4
			if peur then -- vers la falaise la plus proche, un peu dans le sens de l'onde
				but = if b.x > 0 then -1.2 else 1.2
			elseif math.abs(b.x) > 34 or b.z > -14 or b.z < -L + 14 then
				but = math.atan2(b.x, b.z + L / 2) -- demi-tour avant le bord
			end
			local ecart = (but - b.tourne + math.pi) % (2 * math.pi) - math.pi
			b.tourne += ecart * math.min(1, dt * (2.2 + 9 * b.fuite)) -- elle tourne sans à-coup
			local vite = b.vitesse + (46 - b.vitesse) * b.fuite
			b.x = math.clamp(b.x - math.sin(b.tourne) * vite * dt, -40, 40)
			b.z = math.clamp(b.z - math.cos(b.tourne) * vite * dt, -L + 8, -8)
			b.pas += dt * (3.2 + vite * 0.62)
			local marche, etire = Bestiaire.marche(b.pas, b.fuite)
			Bestiaire.poser(b, v.entree * CF(b.x, SOL, b.z) * A(0, b.tourne, 0) * marche, etire)
		end
	end
end)

return Monde
