-- Devant chaque torii : l'enclos où vivent les créatures du joueur, son mannequin et ses deux panneaux en bois.
-- Repère : base du torii, l'enclos est vers +z. Construit chez chaque client à partir des attributs des joueurs.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Biomes = require(Partage.Biomes)
local Config = require(Partage.Config)
local Creatures = require(Partage.Creatures)
local Economie = require(Partage.Economie)
local Bestiaire = require(script.Parent.Bestiaire)
local Interface = require(script.Parent.Interface)
local K = Interface.COULEURS
local creer, texte = Interface.creer, Interface.texte
local piece = Bestiaire.piece
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local moi = Players.LocalPlayer

local AVANT, ARRIERE, DEMI = 30, 54, 17 -- limites de l'enclos
local TERRE = CF(0, -0.4, 0) -- hors du tatami, le sol est plus bas que le pied du torii
local BOIS, BOIS2, LAQUE = rgb(150, 92, 60), rgb(112, 66, 46), rgb(190, 48, 44)

local Enclos = { MANNEQUIN = CF(-10, 0, 10) }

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

type Parcelle = { nom: string, base: CFrame, dossier: Folder, proprio: Player?, betes: { any }, cleBetes: string, mannequin: any, niveau: number, panneaux: any, liens: { RBXScriptConnection } }
local parcelles: { [string]: Parcelle } = {}

---------------------------------------------------------------- mannequin
local function construireMannequin(p: Parcelle, niveau: number)
	if p.mannequin then
		p.mannequin.modele:Destroy()
	end
	local m = creer("Model", { Name = "Mannequin" }, p.dossier)
	local q = { parent = m, origine = CFrame.identity, pieces = {} }
	local c = MANNEQUINS[niveau]
	piece(q, V(4.4, 0.6, 4.4), CF(0, 0.3, 0), BOIS2, "tube")
	piece(q, V(0.8, 3, 0.8), CF(0, 1.6, 0), BOIS, "tube")
	piece(q, V(2.7, 3.2, 2.3), CF(0, 3.9, 0), c[1])
	piece(q, V(5.6, 0.62, 0.62), CF(0, 4.7, 0), BOIS, "bloc")
	for _, s in { -1, 1 } do
		piece(q, V(1.2, 1, 1), CF(s * 2.6, 4.7, 0), c[1])
		piece(q, V(0.42, 0.42, 0.2), CF(s * 0.42, 6.5, 0.86), K.noir)
	end
	piece(q, V(2, 1.9, 1.9), CF(0, 6.4, 0), c[1])
	piece(q, V(2.1, 0.4, 2), CF(0, 7, 0), c[2], "tube", c[3])
	for i, y in { 3.1, 3.9, 4.6 } do -- bandes, puis cible peinte sur le ventre
		local l = if i == 2 then 2.78 else 2.5
		piece(q, V(l, 0.26, l * 0.86), CF(0, y, 0), c[2], "tube", c[3])
	end
	piece(q, V(1.5, 1.5, 0.3), CF(0, 3.9, 1.08), K.blanc)
	piece(q, V(0.9, 0.9, 0.3), CF(0, 3.9, 1.16), K.rouge)
	creer("Highlight", { FillTransparency = 1, OutlineColor = K.noir, DepthMode = Enum.HighlightDepthMode.Occluded }, m)
	local places = {}
	for i, o in q.pieces do
		places[i] = o.CFrame
	end
	p.mannequin = { modele = m, pieces = q.pieces, places = places, choc = 0, cadres = {} }
	p.niveau = niveau
end

local function poserMannequin(p: Parcelle)
	local m = p.mannequin
	local cf = p.base * Enclos.MANNEQUIN * A(-m.choc * 0.5 * math.cos(os.clock() * 26), 0, m.choc * 0.12)
	for i, l in m.places do
		m.cadres[i] = cf * l
	end
	workspace:BulkMoveTo(m.pieces, m.cadres, Enum.BulkMoveMode.FireCFrameChanged)
end

---------------------------------------------------------------- panneaux (chez soi seulement)
local function panneau(p: Parcelle, nom: string, x: number, action: string)
	local q = { parent = p.dossier, origine = p.base * TERRE * CF(x, 0, 8) * A(0, if x < 0 then 0.35 else -0.35, 0), pieces = {} }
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
	local invite = creer("ProximityPrompt", { Name = nom, ActionText = action, ObjectText = "", MaxActivationDistance = 9, RequiresLineOfSight = false, HoldDuration = 0 }, plaque)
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

---------------------------------------------------------------- créatures : trois colonnes de chaque côté de l'allée
local function place(i: number): CFrame
	local cote = if i % 2 == 1 then -1 else 1
	local k = (i - 1) // 2 -- 0 à 8
	return CF(cote * (6.6 + k % 3 * 4), 0, ARRIERE - 4 - k // 3 * 8 - (k % 3) * 1.2) * A(0, math.pi - cote * 0.35, 0)
end

local function majBetes(p: Parcelle)
	local texteEnclos = p.proprio and p.proprio:GetAttribute("Enclos") or ""
	if texteEnclos == p.cleBetes then
		return
	end
	p.cleBetes = texteEnclos
	-- on garde celles qui n'ont pas bougé
	local liste = Creatures.lire(texteEnclos)
	for i = 1, math.max(#liste, #p.betes) do
		local c, b = liste[i], p.betes[i]
		local cle = c and Creatures.ecrire({ c })
		if b and b.cle == cle then
			continue
		end
		if b then
			b.modele:Destroy()
			p.betes[i] = nil
		end
		if c then
			local m = creer("Model", { Name = "Creature" }, p.dossier)
			local cf = p.base * TERRE * place(i)
			local pieces, places = Bestiaire.construire(c, cf, m)
			local haut = Bestiaire.mesure(places, pieces)
			local etiquette = creer("BillboardGui", { Size = UDim2.fromScale(7, 2.4), StudsOffsetWorldSpace = V(0, haut + 1.4, 0), MaxDistance = 60, LightInfluence = 0, Adornee = pieces[1] }, m)
			texte({ Size = UDim2.fromScale(1, 0.46), Text = Creatures.nom(c), TextColor3 = Creatures.raretes[Biomes.parId[c.id].rarete].couleur }, etiquette, 2)
			texte({ Position = UDim2.fromScale(0, 0.48), Size = UDim2.fromScale(1, 0.52), Text = `+${Economie.format(Creatures.revenu(c))}/s`, TextColor3 = K.argent }, etiquette, 2)
			p.betes[i] = { cle = cle, modele = m, pieces = pieces, places = places, cf = cf, cadres = {}, phase = i * 1.7 }
		end
	end
end

---------------------------------------------------------------- parcelle
local function cloture(p: Parcelle)
	local q = { parent = p.dossier, origine = p.base * TERRE, pieces = {} }
	local function rangee(x0: number, z0: number, x1: number, z1: number)
		local d = V(x1 - x0, 0, z1 - z0)
		local n = math.max(1, math.floor(d.Magnitude / 6 + 0.5))
		for i = 0, n do
			local o = V(x0, 0, z0) + d * (i / n)
			piece(q, V(0.7, 3, 0.7), CF(o + V(0, 1.5, 0)), BOIS2, "bloc")
			piece(q, V(1, 0.5, 1), CF(o + V(0, 3.1, 0)), LAQUE, "bloc")
		end
		for _, y in { 1.2, 2.3 } do
			piece(q, V(0.28, 0.42, d.Magnitude), CFrame.lookAt(V(x0, y, z0) + d / 2, V(x1, y, z1)), BOIS, "bloc")
		end
	end
	rangee(-DEMI, AVANT, -DEMI, ARRIERE)
	rangee(DEMI, AVANT, DEMI, ARRIERE)
	for _, z in { AVANT, ARRIERE } do
		rangee(-DEMI, z, -5, z)
		rangee(5, z, DEMI, z)
	end
	piece(q, V(DEMI * 2, 0.12, ARRIERE - AVANT), CF(0, 0.02, (AVANT + ARRIERE) / 2), rgb(132, 168, 84), "bloc")
	piece(q, V(7, 0.14, ARRIERE - AVANT), CF(0, 0.04, (AVANT + ARRIERE) / 2), rgb(206, 160, 112), "bloc")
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
		p.panneaux = { mannequin = panneau(p, "AmeliorerMannequin", -15.5, "Acheter"), places = panneau(p, "Places", 15.5, "Agrandir") }
		creer("ProximityPrompt", { Name = "Mannequin", ActionText = "S'entraîner", ObjectText = "", MaxActivationDistance = 8, RequiresLineOfSight = false }, creer("Attachment", { CFrame = p.base * Enclos.MANNEQUIN * CF(0, 4, 1) }, workspace.Terrain))
		majPanneaux(p)
	end
end

function Enclos.creer(emplacement: Instance, base: CFrame)
	local p: Parcelle = { nom = emplacement.Name, base = base, dossier = creer("Folder", { Name = "Enclos" }, workspace), proprio = nil, betes = {}, cleBetes = "", mannequin = nil, niveau = 0, panneaux = nil, liens = {} }
	parcelles[p.nom] = p
	cloture(p)
	proprietaire(p, emplacement:GetAttribute("Proprio") or 0)
	emplacement:GetAttributeChangedSignal("Proprio"):Connect(function()
		proprietaire(p, emplacement:GetAttribute("Proprio") or 0)
	end)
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

RunService.Heartbeat:Connect(function(dt)
	local camera = workspace.CurrentCamera.CFrame.Position
	local t = os.clock()
	for _, p in parcelles do
		if p.mannequin.choc > 0 then
			p.mannequin.choc = math.max(0, p.mannequin.choc - dt * 2.6)
			poserMannequin(p)
		end
		if (p.base.Position - camera).Magnitude > 130 then
			continue
		end
		for _, b in p.betes do -- petits sauts, regard qui balaie
			local saut = math.max(0, math.sin(t * 3.4 + b.phase)) ^ 2 * 0.7
			local cf = b.cf * CF(0, saut, 0) * A(0, math.sin(t * 0.7 + b.phase) * 0.6, math.sin(t * 3.4 + b.phase) * 0.03)
			for i, l in b.places do
				b.cadres[i] = cf * l
			end
			workspace:BulkMoveTo(b.pieces, b.cadres, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
end)

return Enclos
