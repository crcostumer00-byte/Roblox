-- Devant chaque torii : le mannequin du joueur et ses deux panneaux en bois, puis l'abri de ses créatures
-- (portail, deux étables, socles d'herbe, mare et son pont, coin du foin).
-- Repère : base du torii, l'enclos est vers +z. Construit chez chaque client à partir des attributs des joueurs.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Biomes = require(Partage.Biomes)
local Config = require(Partage.Config)
local Creatures = require(Partage.Creatures)
local Economie = require(Partage.Economie)
local Repliques = require(Partage.Repliques)
local Sons = require(script.Parent.Sons)
local Bestiaire = require(script.Parent.Bestiaire)
local EffetsMonstres = require(script.Parent.EffetsMonstres)
local Interface = require(script.Parent.Interface)
local Maillages = require(script.Parent.Maillages)
local Plaques = require(script.Parent.Plaques)
local Squelette = require(script.Parent.Squelette)
local Ville = require(script.Parent.Ville)
local K = Interface.COULEURS
local creer, texte = Interface.creer, Interface.texte
local piece = Bestiaire.piece
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local moi = Players.LocalPlayer

-- Les mesures de l'abri sont écrites pour une base simple ; E les agrandit toutes ensemble.
local E = Config.ECHELLE_BASE
local AVANT, ARRIERE, DEMI = Config.CHEMIN / E, (Config.CHEMIN + Config.ENCLOS) / E, 27 -- limites de l'abri : côté torii, côté village, demi-largeur
local ETABLE = 19.3 -- milieu des étables
local TERRE = CF(0, -0.4, 0) -- hors du tatami, le sol est plus bas que le pied du torii
local HERBE = rgb(134, 182, 106)
local BOIS, BOIS2, LAQUE = rgb(150, 92, 60), rgb(112, 66, 46), rgb(190, 48, 44)

local Enclos = { MANNEQUIN = CF(-19, 0, 20) }

local function grand(cf: CFrame): CFrame -- mesure simple -> vraie place
	return CF(cf.Position * E) * cf.Rotation
end

-- corps, bandes, brille
local MANNEQUINS = {
	{ rgb(226, 190, 104), rgb(176, 60, 48) },
	{ rgb(164, 104, 62), rgb(96, 58, 40) },
	{ rgb(150, 152, 164), rgb(104, 104, 120) },
	{ rgb(206, 108, 70), rgb(255, 214, 160) },
	{ rgb(120, 132, 156), rgb(226, 60, 56) },
	{ rgb(150, 226, 255), rgb(236, 252, 255), true },
	{ rgb(255, 200, 50), rgb(214, 48, 46) },
	{ rgb(66, 40, 48), rgb(255, 118, 36), true },
	{ rgb(112, 84, 226), rgb(255, 240, 130), true },
}

type Parcelle = { nom: string, base: CFrame, dossier: Folder, proprio: Player?, betes: { [number]: any }, liste: { any }, cleBetes: string, mannequin: any, niveau: number, retenu: boolean, panneaux: any, chemin: Model?, liens: { RBXScriptConnection } }
local parcelles: { [string]: Parcelle } = {}

---------------------------------------------------------------- mannequin
local function construireMannequin(p: Parcelle, niveau: number)
	if p.mannequin then
		p.mannequin.modele:Destroy()
	end
	local m = creer("Model", { Name = "Mannequin" }, p.dossier)
	local q = { parent = m, origine = CFrame.identity, pieces = {} }
	local c = MANNEQUINS[niveau]
	piece(q, V(4.2, 0.4, 1.3), CF(0, 0.2, 0), BOIS2, "bloc")
	piece(q, V(1.3, 0.4, 4.2), CF(0, 0.22, 0), BOIS2, "bloc")
	piece(q, V(0.8, 2.4, 0.8), CF(0, 1.5, 0), BOIS, "bloc")
	piece(q, V(2.6, 2.9, 2), CF(0, 3.9, 0), c[1], "bloc")
	piece(q, V(5.6, 0.62, 0.62), CF(0, 4.7, 0), BOIS, "bloc")
	for _, s in { -1, 1 } do
		piece(q, V(1.2, 1, 1), CF(s * 2.6, 4.7, 0), c[1], "bloc")
		piece(q, V(1.26, 0.24, 1.06), CF(s * 2.6, 4.7, 0), c[2], "bloc", c[3])
		piece(q, V(0.34, 0.5, 0.1), CF(s * 0.42, 6.45, 0.92), K.noir, "bloc")
	end
	piece(q, V(0.9, 0.3, 0.9), CF(0, 5.42, 0), BOIS, "bloc")
	piece(q, V(1.8, 1.8, 1.8), CF(0, 6.4, 0), c[1], "bloc")
	piece(q, V(1.9, 0.4, 1.9), CF(0, 6.95, 0), c[2], "bloc", c[3])
	for _, y in { 2.75, 5.05 } do -- bandes, puis cible peinte sur le ventre
		piece(q, V(2.7, 0.28, 2.1), CF(0, y, 0), c[2], "bloc", c[3])
	end
	for i, r in { 1.7, 1.15, 0.55 } do
		piece(q, V(r, r, 0.1 * i), CF(0, 3.85, 1), if i == 2 then K.blanc else K.rouge, "bloc")
	end
	for _, b in { { 2, 2, 1.7, 7.32, 0, c[1] }, { 1, 1, 0.95, 5.3, 2.6, c[1] }, { 1, 1, 0.95, 5.3, -2.6, c[1] }, { 4, 4, 4.2, 0.5, 0, BOIS2 } } do -- plaques à plots : tête, poings, pied
		local o = Maillages.brique(b[1], b[2], V(b[3], 0.42, b[3]), b[6])
		o.CFrame, o.Parent = CF(b[5], b[4], 0), m
		table.insert(q.pieces, o)
	end
	local places = {}
	for i, o in q.pieces do
		places[i] = o.CFrame
	end
	p.mannequin = { modele = m, pieces = q.pieces, places = places, choc = 0, cadres = {} }
	p.niveau = niveau
end

local function poserMannequin(p: Parcelle)
	local m = p.mannequin
	local cf = p.base * Enclos.MANNEQUIN * A(-m.choc * 0.28 * math.cos(os.clock() * 11), 0, m.choc * 0.05)
	for i, l in m.places do
		m.cadres[i] = cf * l
	end
	workspace:BulkMoveTo(m.pieces, m.cadres, Enum.BulkMoveMode.FireCFrameChanged)
end

---------------------------------------------------------------- panneaux (chez soi seulement)
local function panneau(p: Parcelle, nom: string, x: number, z: number, action: string)
	local q = { parent = p.dossier, origine = p.base * TERRE * CF(x, 0, z) * A(0, if x < 0 then 0.35 else -0.35, 0), pieces = {} }
	local function piece(q, taille: Vector3, cf: CFrame, couleur: Color3, forme: string) -- panneaux agrandis avec la base
		return Bestiaire.piece(q, taille * 1.6, CF(cf.Position * 1.6) * cf.Rotation, couleur, forme)
	end
	for _, s in { -2.3, 2.3 } do
		piece(q, V(0.5, 6.2, 0.5), CF(s, 3.1, -0.3), BOIS2, "bloc")
	end
	piece(q, V(6.6, 0.5, 1), CF(0, 6.4, -0.1), LAQUE, "bloc")
	local plaque = piece(q, V(6, 3.4, 0.4), CF(0, 4.2, 0), BOIS, "bloc")
	local g = creer("SurfaceGui", { Name = "Texte", Face = Enum.NormalId.Back, CanvasSize = Vector2.new(480, 272), LightInfluence = 0, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize }, plaque)
	local lignes = {}
	for i, l in { { 14, 62, K.blanc }, { 84, 74, K.jaune }, { 172, 84, K.argent } } do
		lignes[i] = texte({ Position = UDim2.fromOffset(16, l[1]), Size = UDim2.fromOffset(448, l[2]), Text = "", TextColor3 = l[3] }, g, 6)
	end
	local invite = creer("ProximityPrompt", { Name = nom, ActionText = action, ObjectText = "", MaxActivationDistance = 15, RequiresLineOfSight = false, HoldDuration = 0 }, plaque)
	return { lignes = lignes, invite = invite }
end

local function majPanneaux(p: Parcelle)
	local pieces = moi:GetAttribute("Pieces") or 0
	local function prix(ligne: TextLabel, invite: ProximityPrompt, cout: number?)
		ligne.Text = if cout then "$" .. Economie.format(cout) else "MAX"
		ligne.TextColor3 = if cout and pieces >= cout then K.argent else K.portee
		invite.Enabled = cout ~= nil
	end
	local n = moi:GetAttribute("Mannequin") or 1
	local suivant = Economie.mannequins[n + 1]
	local a, b = p.panneaux.mannequin, p.panneaux.places
	a.lignes[1].Text = "MANNEQUIN " .. Economie.mannequins[if suivant then n + 1 else n].nom
	a.lignes[2].Text = `+{Economie.format((suivant or Economie.mannequins[n]).gain)} PORTÉE`
	prix(a.lignes[3], a.invite, suivant and suivant.prix)
	local places = moi:GetAttribute("Places") or Config.PLACES_DEPART
	b.lignes[1].Text = "ENCLOS PLUS GRAND"
	b.lignes[2].Text = if Economie.places[places] then `{places} À {places + 2} PLACES` else `{places} PLACES`
	prix(b.lignes[3], b.invite, Economie.places[places])
end

---------------------------------------------------------------- créatures
-- De chaque côté de l'allée, quatre socles d'herbe puis cinq stalles. Les deux monstres qui rapportent le plus montent la garde
-- à leur vraie taille le long du chemin, loin de la ligne de lancement ; les autres se font plus petits pour tenir sur leur socle ou dans leur stalle.
local GARDES = 2
local GRANDEUR = 0.92 -- taille des gardiens, par rapport à la révélation
local function garde(i: number): CFrame
	local cote = if i == 1 then 1 else -1
	return CF(cote * 38, 0.9, if i == 1 then 96 else 142) * A(0, cote * math.pi / 2, 0) -- tournés vers le chemin, en quinconce : le voisin a les siens
end
local function socle(cote: number, k: number): CFrame -- k : 0 à 3
	return CF(cote * (8.4 + k % 2 * 2.6), 0, AVANT + 5 + k * 6.6)
end
local function place(i: number): CFrame
	local cote = if i % 2 == 1 then -1 else 1
	local k = (i - 1) // 2 -- 0 à 8
	if k < 4 then
		return socle(cote, k) * CF(0, 0.84, 0) * A(0, cote * 1.15, 0)
	end
	return CF(cote * (ETABLE - 0.6), 1, (AVANT + ARRIERE) / 2 + (k - 6) * 7.4) * A(0, cote * math.pi / 2, 0)
end

local function poserBete(p: Parcelle, lieu: number, c: Creatures.Creature)
	local gardien, monstre = lieu > 100, Bestiaire.geant(c.id)
	local rarete = Creatures.raretes[Biomes.parId[c.id].rarete]
	local m = creer("Model", { Name = "Creature" }, p.dossier)
	local cf = p.base * TERRE * (if gardien then garde(lieu - 100) else grand(place(lieu)))
	local taille = nil
	if gardien then
		taille = Config.ECHELLE_CREATURES * GRANDEUR
	elseif monstre then -- sur un socle il a plus de place que sous le toit de l'étable
		local haut, large = Bestiaire.gabarit(c.id)
		local e = Creatures.echelle(c)
		taille = if lieu <= 8 then math.min(15 / haut, 9 / large) / e ^ 0.5 else math.min(10.5 / haut, 7.4 / large) / e
	end
	local pieces, places = Bestiaire.construire(c, cf, m, taille)
	local haut, large = Bestiaire.mesure(places, pieces)
	local b = { cle = Creatures.ecrire({ c }), modele = m, pieces = pieces, places = places, cf = cf, cadres = {}, phase = lieu * 1.7, id = c.id, monstre = Bestiaire.squelette(places) }
	local e = if gardien then 2 elseif monstre and lieu <= 8 then 1.3 else 1
	local etiquette = creer("BillboardGui", { Size = UDim2.fromScale(12 * e, 4.1 * e), StudsOffsetWorldSpace = V(0, haut + 2.4 * e, 0), MaxDistance = 130 * e, LightInfluence = 0, Adornee = pieces[1] }, m)
	texte({ Size = UDim2.fromScale(1, 0.46), Text = Creatures.nom(c), TextColor3 = rarete.couleur }, etiquette, 2)
	texte({ Position = UDim2.fromScale(0, 0.48), Size = UDim2.fromScale(1, 0.52), Text = `+${Economie.format(Creatures.revenu(c))}/s`, TextColor3 = K.argent }, etiquette, 2)
	;(b :: any).bulle = Interface.bulle(pieces[1], haut + 6.6 * e, m)
	EffetsMonstres.halo(m, cf, if gardien then large * 0.7 else math.clamp(large, 2.5, 7), Biomes.parId[c.id].rarete, rarete.couleur)
	if gardien then -- estrade de pierre sombre, en plaques à plots croisées
		for i, l in { 24, 20 } do
			for q = 0, 1 do
				local o = Maillages.brique(8, 8, V(l, 0.8, l), if i == 1 then rgb(74, 64, 82) else rarete.couleur:Lerp(rgb(60, 48, 70), 0.62))
				o.CFrame, o.Parent = cf * CF(0, -1.3 + i * 0.6 - q * 0.03, 0) * A(0, q * math.pi / 4, 0), m
			end
		end
	end
	EffetsMonstres.allumer(b, c.id, if gardien then 3 elseif lieu <= 8 then 2 else 1, if gardien then 14.5 else nil)
	Bestiaire.poser(b, cf, 1)
	return b
end

local majBetes
function majBetes(p: Parcelle)
	local texteEnclos = p.proprio and p.proprio:GetAttribute("Enclos") or ""
	if texteEnclos == p.cleBetes or p.retenu then
		return
	end
	p.cleBetes = texteEnclos
	local lieux = {} -- numéro de place -> créature ; les gardiens ont les places 101 et 102
	local monstres, rang = {}, 0
	local liste = Creatures.lire(texteEnclos)
	for i, c in liste do
		if Bestiaire.geant(c.id) then
			table.insert(monstres, { c = c, i = i })
		end
	end
	table.sort(monstres, function(a, b)
		local ra, rb = Creatures.revenu(a.c), Creatures.revenu(b.c)
		return if ra ~= rb then ra > rb else a.i < b.i
	end)
	local gardiens = {}
	for i = 1, math.min(GARDES, #monstres) do
		lieux[100 + i], gardiens[monstres[i].i] = monstres[i].c, true
	end
	for i, c in liste do
		if not gardiens[i] then
			rang += 1
			lieux[rang] = c
		end
	end
	for lieu, b in p.betes do -- on garde celles qui n'ont pas bougé
		if not lieux[lieu] or Creatures.ecrire({ lieux[lieu] }) ~= b.cle then
			b.modele:Destroy()
			p.betes[lieu] = nil
		end
	end
	for lieu, c in lieux do
		if p.betes[lieu] then
			continue
		end
		local prete = Bestiaire.pret(c.id, function() -- monstre encore à la sculpture : il viendra se poser dès qu'il est prêt
			p.cleBetes = "?"
			majBetes(p)
		end)
		if prete then
			p.betes[lieu] = poserBete(p, lieu, c)
		end
	end
	p.liste = {}
	for _, b in p.betes do
		table.insert(p.liste, b)
	end
end

---------------------------------------------------------------- parcelle
-- Mur invisible : le muret arrête le joueur (chez chaque client, comme le décor).
local function bloquer(p: Parcelle, centre: Vector3, taille: Vector3)
	local o = creer("Part", { Name = "Limite", Anchored = true, Transparency = 1, CanTouch = false, CanQuery = false, CastShadow = false, Size = taille * E, CFrame = p.base * TERRE * CF(centre * E) }, p.dossier)
	return o
end

local function abri(p: Parcelle)
	local sol = p.base * TERRE
	local milieu = (AVANT + ARRIERE) / 2
	local decor = creer("Model", { Name = "Abri" }, p.dossier)
	local function pose(nom: string, cf: CFrame, e: number?)
		return Ville.objet(nom, sol * grand(cf), (e or 1) * E, decor)
	end
	local q = { parent = p.dossier, origine = sol, pieces = {} }
	piece(q, V(DEMI * 2 * E, 0.12, (ARRIERE - AVANT) * E), CF(0, 0.02, milieu * E), HERBE, "bloc")
	local coin = sol.Position
	Plaques.zone(coin.X - DEMI * E, coin.Z + AVANT * E, coin.X + DEMI * E, coin.Z + ARRIERE * E, coin.Y + 0.08, HERBE)
	Plaques.zone(coin.X - 4.3 * E, coin.Z + (AVANT - 1) * E, coin.X + 4.3 * E, coin.Z + (ARRIERE + 1) * E, coin.Y, nil)
	Ville.paver(p.dossier, sol * CF(0, 0.02, 0), { -4 * E, AVANT * E, 4 * E, ARRIERE * E }, {}, 16)
	-- murets : le voisin de gauche a déjà dessiné le sien
	local function muret(x1: number, z1: number, x2: number, z2: number)
		local a, b = V(x1, 0, z1), V(x2, 0, z2)
		local n = math.max(1, math.round((b - a).Magnitude / 8))
		for i = 0, n - 1 do
			local m = pose("AbriMur", CFrame.lookAt(a:Lerp(b, (i + 0.5) / n), b) * A(0, math.pi / 2, 0))
			for _, o in if m then m:GetChildren() else {} do
				if o:IsA("MeshPart") then
					o.Size *= V((b - a).Magnitude / n / 8, 1, 1)
				end
			end
		end
		local d = b - a
		bloquer(p, (a + b) / 2 + V(0, 4, 0), V(math.max(1.2, math.abs(d.X)), 8, math.max(1.2, math.abs(d.Z))))
	end
	local partage = false
	for _, x in Config.TORIIS do
		partage = partage or math.abs(p.base.X - x - DEMI * 2 * E) < 1
	end
	if not partage then
		muret(-DEMI, AVANT, -DEMI, ARRIERE)
	end
	muret(DEMI, AVANT, DEMI, ARRIERE)
	for _, s in { -1, 1 } do
		muret(s * 6.6, ARRIERE, s * DEMI, ARRIERE)
		muret(s * 6.6, AVANT, s * DEMI, AVANT)
		pose("LanternePierre", CF(s * 6, 0, AVANT))
		pose("AbriEtable", CF(s * ETABLE, 0, milieu) * A(0, -s * math.pi / 2, 0))
		bloquer(p, V(s * (ETABLE + 4.2), 5, milieu), V(0.8, 10, 38))
		for k = 0, 3 do
			pose("AbriSocle", socle(s, k) * A(0, k * 1.3 + s, 0))
		end
	end
	pose("AbriPortail", CF(0, 0, ARRIERE))
	-- mare à gauche, foin et cerisier à droite
	pose("Bassin", CF(-9.4, -0.1, ARRIERE - 8.6) * A(0, math.pi / 2, 0), 0.36)
	pose("Pont", CF(-9.4, 0.05, ARRIERE - 8.6), 0.36)
	pose("Roseaux", CF(-6.4, 0, ARRIERE - 3.4), 0.6)
	pose("AbriFoin", CF(9.6, 0, ARRIERE - 10.4) * A(0, -0.5, 0))
	pose("SakuraC", CF(10, 0, ARRIERE - 3.6) * A(0, p.base.X, 0), 0.8)
	pose("Buisson", CF(-13.4, 0, ARRIERE - 2.6), 0.7)
end

-- Le chemin guidé, de la porte de l'enclos à la ligne de lancement : portes rouges, haies basses et flèches d'or au sol.
-- Les pavés viennent de Ville.sols. Chez soi, les flèches s'allument l'une après l'autre dans le sens de la marche.
local OR, OR_VIF = rgb(206, 160, 92), rgb(255, 224, 138)
local fleches: { { pieces: { BasePart }, z: number } } = {}
local function chemin(p: Parcelle)
	local sol = p.base * TERRE
	local decor = creer("Model", { Name = "Chemin" }, p.dossier)
	local q = { parent = decor, origine = sol, pieces = {} }
	local debut, fin = Config.CHEMIN - 6, 64
	for i = 0, 4 do -- portes : les mêmes toriis que sur la ligne, à la taille du joueur
		Ville.objet("Torii", sol * CF(0, 0, 76 + i * 23), 0.78, decor)
	end
	for _, s in { -1, 1 } do
		for i = 0, 4 do -- entre deux portes, une haie de briques et ses fleurs
			local z = if i == 0 then 67 else 64.5 + i * 23
			local long = if i == 0 then 9 else 17
			piece(q, V(1.6, 1.3, long), CF(s * 10.2, 0.65, z), rgb(88, 150, 84), "bloc").CastShadow = false
			piece(q, V(1.9, 0.4, long + 0.3), CF(s * 10.2, 0.2, z), rgb(150, 132, 128), "bloc").CastShadow = false
			for k = 1, if i == 0 then 1 else 3 do
				local o = Maillages.brique(1, 1, V(0.9, 0.5, 0.9), if k % 2 == 0 then rgb(250, 226, 214) else rgb(244, 134, 164))
				o.CFrame, o.CastShadow, o.Parent = sol * CF(s * 10.2, 1.5, z + (k - 2) * 5), false, decor
			end
		end
	end
	for z = debut, fin, -9 do -- flèches : des chevrons presque au ras des pavés, vers le lancement
		local l = {}
		local pose = { parent = decor, origine = sol, pieces = l }
		if Maillages.poser(pose, "v-Fleche", CF(0, 0.02, z), V(0.72, 0.5, 0.72), nil, true) then
			for _, o in l do
				o.Color, o.CastShadow = OR, false
			end
		else
			for _, s in { -1, 1 } do
				piece(pose, V(3.2, 0.1, 0.8), CF(s * 1.1, 0.06, z) * A(0, -s * 0.62, 0), OR, "bloc").CastShadow = false
			end
		end
		if p.proprio == moi then
			table.insert(fleches, { pieces = l, z = z })
		end
	end
	return decor
end

-- Panneau suspendu à la première porte de chaque bout, chez soi : où mène le chemin.
local function ecriteau(p: Parcelle, z: number, mot: string, face: Enum.NormalId)
	local q = { parent = p.dossier, origine = p.base * TERRE, pieces = {} }
	piece(q, V(10.6, 2.9, 0.5), CF(0, 14.6, z), BOIS2, "bloc")
	local plaque = piece(q, V(10, 2.3, 0.7), CF(0, 14.6, z), LAQUE, "bloc")
	local g = creer("SurfaceGui", { Name = "Texte", Face = face, CanvasSize = Vector2.new(500, 115), LightInfluence = 0, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize }, plaque)
	texte({ Position = UDim2.fromOffset(14, 16), Size = UDim2.fromOffset(472, 84), Text = mot, TextColor3 = OR_VIF }, g, 6)
end

local function proprietaire(p: Parcelle, id: number)
	for _, l in p.liens do
		l:Disconnect()
	end
	table.clear(p.liens)
	p.proprio = if id ~= 0 then Players:GetPlayerByUserId(id) else nil
	majBetes(p)
	local j = p.proprio
	if j then
		table.insert(p.liens, j:GetAttributeChangedSignal("Enclos"):Connect(function()
			majBetes(p)
		end))
		table.insert(p.liens, j:GetAttributeChangedSignal("Mannequin"):Connect(function()
			construireMannequin(p, j:GetAttribute("Mannequin") or 1)
			poserMannequin(p)
		end))
	end
	construireMannequin(p, j and j:GetAttribute("Mannequin") or 1)
	poserMannequin(p)
	if j == moi and not p.panneaux then
		p.panneaux = { mannequin = panneau(p, "AmeliorerMannequin", -31, 14, "Acheter"), places = panneau(p, "Places", 19, Config.CHEMIN - 9, "Agrandir") }
		creer("ProximityPrompt", { Name = "Mannequin", ActionText = "S'entraîner", ObjectText = "", MaxActivationDistance = 11, RequiresLineOfSight = false }, creer("Attachment", { CFrame = p.base * Enclos.MANNEQUIN * CF(0, 4, 1) }, workspace.Terrain))
		majPanneaux(p)
		ecriteau(p, 170.2, "LANCEMENT", Enum.NormalId.Back)
		ecriteau(p, 73.8, "MON ENCLOS", Enum.NormalId.Front)
		fleches = {}
		if p.chemin then -- le chemin a été dessiné avant que la place soit à nous
			p.chemin:Destroy()
			p.chemin = chemin(p)
		end
	end
end

function Enclos.creer(emplacement: Instance, base: CFrame)
	local p: Parcelle = { nom = emplacement.Name, base = base, dossier = creer("Folder", { Name = "Enclos" }, workspace), proprio = nil, betes = {}, liste = {}, cleBetes = "", mannequin = nil, niveau = 0, retenu = false, panneaux = nil, chemin = nil, liens = {} }
	parcelles[p.nom] = p
	proprietaire(p, emplacement:GetAttribute("Proprio") or 0)
	emplacement:GetAttributeChangedSignal("Proprio"):Connect(function()
		proprietaire(p, emplacement:GetAttribute("Proprio") or 0)
	end)
	abri(p)
	p.chemin = chemin(p)
end

-- Pendant le coup et le voyage, mon enclos garde le secret : la créature gagnée n'y arrive qu'après l'œuf.
function Enclos.retenir(oui: boolean)
	local p = parcelles[moi:GetAttribute("Emplacement") or ""]
	if p and p.retenu ~= oui then
		p.retenu = oui
		if not oui then
			p.cleBetes = "?" -- un monstre a pu finir d'être sculpté entre-temps
			majBetes(p)
		end
	end
end

function Enclos.maj()
	local p = parcelles[moi:GetAttribute("Emplacement") or ""]
	if p and p.panneaux then
		majPanneaux(p)
	end
end

-- Le mannequin de ce joueur encaisse un coup.
function Enclos.toucher(emplacement: string)
	local p = parcelles[emplacement]
	if p then
		p.mannequin.choc = 1
	end
end

local prochaine = 0
RunService.Heartbeat:Connect(function(dt)
	local camera = workspace.CurrentCamera.CFrame.Position
	local t = os.clock()
	for _, f in fleches do -- une vague lente, de l'enclos vers le lancement
		local u = (t * 0.45 + f.z / 72) % 1
		local c = OR:Lerp(OR_VIF, math.max(0, 1 - u * 2.2) ^ 1.5)
		for _, o in f.pieces do
			o.Color = c
		end
	end
	for _, p in parcelles do
		if p.mannequin.choc > 0 then
			p.mannequin.choc = math.max(0, p.mannequin.choc - dt * 1.6)
			poserMannequin(p)
		end
		local vu = p.base:PointToObjectSpace(camera) -- distance au plus proche point du chemin ou de l'enclos
		if (vu - V(0, 0, math.clamp(vu.Z, 0, Config.CHEMIN + Config.ENCLOS))).Magnitude > 200 then
			continue
		end
		if p.proprio == moi and t > prochaine then -- chez soi, une créature prise au hasard dit sa réplique
			prochaine = t + 5
			local b = p.liste[math.random(1, math.max(1, #p.liste))]
			if b and (b.cf.Position - camera).Magnitude < 120 then
				b.bulle(Repliques[b.id])
				if (b.cf.Position - camera).Magnitude < 75 then
					Sons.parler(Repliques[b.id], if b.monstre then 0.7 else 1.5, b.pieces[1], 0.8)
				end
				task.delay(3.4, function()
					if table.find(p.liste, b) then -- vendue entre-temps : sa bulle est partie avec elle
						b.bulle(nil)
					end
				end)
			end
		end
		for _, b in p.betes do
			-- elle se tourne vers le joueur quand il s'approche
			local vers = b.cf:PointToObjectSpace(camera)
			local but = if vers.Magnitude < 62 then math.clamp(math.atan2(-vers.X, -vers.Z), -1.1, 1.1) else 0
			if b.monstre then -- un monstre ne bouge que la tête
				b.monstre.regard += (math.clamp(math.atan2(-vers.X, -vers.Z), -1, 1) - b.monstre.regard) * math.min(1, dt * 1.6)
				Bestiaire.poser(b, b.cf, 1)
				continue
			end
			b.regard = (b.regard or 0) + (but - (b.regard or 0)) * math.min(1, dt * 3.5)
			local danse, etire = Bestiaire.danse(b.id, t + b.phase)
			Bestiaire.poser(b, b.cf * A(0, b.regard, 0) * danse, if vers.Magnitude < 120 then etire else 1) -- de loin, l'étirement ne se voit pas
		end
	end
end)

return Enclos
