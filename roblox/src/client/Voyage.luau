-- L'onde de choc traverse la ville puis les biomes : poing géant en briques, anneaux, briques du sol soulevées, dés de chance, nom des biomes, puis l'œuf et la créature.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Biomes = require(Partage.Biomes)
local Config = require(Partage.Config)
local Creatures = require(Partage.Creatures)
local Economie = require(Partage.Economie)
local Repliques = require(Partage.Repliques)
local Bestiaire = require(script.Parent.Bestiaire)
local Effets = require(script.Parent.Effets)
local EffetsMonstres = require(script.Parent.EffetsMonstres)
local Energie = require(script.Parent.Energie)
local Frise = require(script.Parent.Frise)
local Interface = require(script.Parent.Interface)
local Maillages = require(script.Parent.Maillages)
local Monde = require(script.Parent.Monde)
local Revelation = require(script.Parent.Revelation)
local Sons = require(script.Parent.Sons)
local K = Interface.COULEURS
local creer, texte = Interface.creer, Interface.texte
local px, part = UDim2.fromOffset, UDim2.fromScale
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local BLANC = Color3.new(1, 1, 1)

local Voyage = {}

---------------------------------------------------------------- écran de cinéma
local ecran = creer("ScreenGui", { Name = "Cinema", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 5, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Players.LocalPlayer:WaitForChild("PlayerGui"))
local bandes = creer("Frame", { Name = "Bandes", Size = part(1, 1), BackgroundTransparency = 1, Visible = false }, ecran)
for _, y in { 0, 1 } do
	creer("Frame", { BorderSizePixel = 0, BackgroundColor3 = Color3.new(0, 0, 0), AnchorPoint = Vector2.new(0, y), Position = part(0, y), Size = part(1, 0.1) }, bandes)
end

local function bloc(nom: string, y: number, ancre: number, l: number, haut: number): Frame
	local f = creer("Frame", { Name = nom, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, ancre), Position = part(0.5, y), Size = px(l, haut), Visible = false }, ecran)
	Interface.redimensionnable(f)
	return f
end

local ARC = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 90)), ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 190, 60)), ColorSequenceKeypoint.new(0.4, Color3.fromRGB(250, 255, 90)),
	ColorSequenceKeypoint.new(0.6, Color3.fromRGB(90, 240, 120)), ColorSequenceKeypoint.new(0.8, Color3.fromRGB(80, 200, 255)), ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 120, 255)),
})
local fVerdict = bloc("Verdict", 0.3, 0.5, 700, 120)
local tVerdict = texte({ Size = part(1, 1), Text = "" }, fVerdict, 6)
local arc = creer("UIGradient", { Color = ARC, Enabled = false }, tVerdict)

-- haut : nom du monde traversé, frise des dix mondes, distance parcourue
local fBiome = bloc("Biome", 0.115, 0, 900, 142)
local tBiome = texte({ AnchorPoint = Vector2.new(0.5, 0.5), Position = px(450, 28), Size = px(900, 56), Text = "" }, fBiome, 5)
local _, poserFrise = Frise.nouvelle({ Name = "Frise", Position = px(190, 66), Size = px(520, 22) }, fBiome)
local tDistance = texte({ Position = px(250, 102), Size = px(400, 36), Text = "" }, fBiome, 4)

-- coin haut droit : l'œuf en jeu et la chance
local fChance = creer("Frame", { Name = "PanneauChance", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0.1, 16), Size = px(290, 126), Visible = false }, ecran)
Interface.redimensionnable(fChance)
local fondChance = Interface.cadre({ Size = part(1, 1), BackgroundColor3 = K.fond, BackgroundTransparency = 0.12 }, fChance, 9, 4)
local carreOeuf = Interface.cadre({ Position = px(10, 10), Size = px(62, 62), BackgroundColor3 = K.vert }, fondChance, 9, 3)
Interface.degrade(carreOeuf, 160)
Interface.icone("oeuf", { AnchorPoint = Vector2.new(0.5, 0.5), Position = part(0.5, 0.5), Size = part(0.86, 0.86) }, carreOeuf, Color3.fromRGB(255, 238, 206))
texte({ Position = px(84, 9), Size = px(196, 30), Text = "Œuf en jeu", TextXAlignment = Enum.TextXAlignment.Left }, fondChance, 3)
local puce = Interface.cadre({ Position = px(84, 46), Size = px(180, 25), BackgroundColor3 = K.vert }, fondChance, 6, 2.5)
local tPuce = texte({ Position = px(7, 4), Size = px(166, 17), Text = "" }, puce, 2)
Interface.icone("trefle", { Position = px(14, 78), Size = px(42, 42) }, fondChance)
local tChance = texte({ Position = px(64, 80), Size = px(216, 36), Text = "", TextColor3 = K.argent, TextXAlignment = Enum.TextXAlignment.Left }, fondChance, 3.6)

local fDes = bloc("Des", 0.985, 1, 1000, 138)
local rangee = creer("Frame", { Position = px(150, 34), Size = px(700, 52), BackgroundTransparency = 1 }, fDes)
local tCause = texte({ Position = px(150, 0), Size = px(700, 28), Text = "", TextColor3 = K.jaune }, fDes, 3.4)
local tTaux = {} -- taux de chaque rareté pour la chance de ce coup : ils bougent à chaque dé
local gauche = 0
for i, r in Creatures.raretes do
	local large = ({ 206, 186, 170, 238, 200 })[i]
	gauche += large
	local f = Interface.cadre({ Position = px(gauche - large + 4, 98), Size = px(large - 8, 32), BackgroundColor3 = r.couleur }, fDes, 7, 3)
	Interface.degrade(f, 160)
	tTaux[i] = texte({ Name = "Taux" .. i, Position = px(6, 7), Size = px(large - 20, 18), Text = "" }, f, 2.2)
end
local function montrerChance(chance: number, cause: string?)
	tChance.Text = `x{Economie.format(chance)} CHANCE`
	tCause.Text = cause or "CLIQUE POUR PASSER"
	tCause.TextColor3 = if cause then K.jaune else BLANC
	for i, p in Creatures.taux(Creatures.raretes, chance) do
		tTaux[i].Text = `{Creatures.raretes[i].nom} {Economie.pourcent(p)}`
	end
end

local fOeuf = bloc("Oeuf", 0.22, 0.5, 700, 118)
local tOeuf = texte({ AnchorPoint = Vector2.new(0.5, 0.5), Position = px(350, 34), Size = px(700, 68), Text = "" }, fOeuf, 6)
local tSur = texte({ Position = px(0, 76), Size = px(700, 40), Text = "" }, fOeuf, 4)

-- révélation : rareté, nom et « 1 sur N » en haut ; ce qu'elle rapporte en bas
local fCarte = bloc("Revelation", 0.12, 0, 1000, 190)
local tRarete = texte({ Position = px(0, 0), Size = px(1000, 40), Text = "" }, fCarte, 4)
local tNom = texte({ AnchorPoint = Vector2.new(0.5, 0.5), Position = px(500, 78), Size = px(1000, 72), Text = "" }, fCarte, 6)
local tOdds = texte({ Position = px(0, 122), Size = px(486, 42), Text = "", TextXAlignment = Enum.TextXAlignment.Right }, fCarte, 4.2)
local tRevenu = texte({ Name = "Gain", Position = px(516, 122), Size = px(484, 42), Text = "", TextColor3 = K.argent, TextXAlignment = Enum.TextXAlignment.Left }, fCarte, 4.2)
local fNouvelle, _ = Interface.etiquette({ Name = "Nouvelle", AnchorPoint = Vector2.new(0.5, 0.5), Position = part(0.2, 0.42), Size = px(190, 54), Rotation = -9, Visible = false }, ecran, K.rouge, "NOUVEAU !")
Interface.redimensionnable(fNouvelle)
local arcNom = creer("UIGradient", { Color = ARC, Enabled = false }, tNom)
local fReplique = bloc("Replique", 0.825, 0.5, 720, 74) -- bulle de BD : ce que dit la créature
local bulle = Interface.cadre({ Size = part(1, 1), BackgroundColor3 = BLANC }, fReplique, 26, 4.5)
local tReplique = creer("TextLabel", { BackgroundTransparency = 1, Position = px(22, 15), Size = px(676, 44), Font = Interface.POLICE, TextScaled = true, TextColor3 = K.noir, Text = "" }, bulle)
local fSuite = bloc("Suite", 0.95, 0.5, 700, 34)
local tSuite = texte({ Size = part(1, 1), Text = "" }, fSuite, 3)

-- Un texte arrive en grossissant à peine.
local function surgir(f: GuiObject)
	local e = f:FindFirstChild("Rebond") or creer("UIScale", { Name = "Rebond" }, f)
	e.Scale = 0.86
	TweenService:Create(e, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

local COULEUR_VERDICT = { PARFAIT = BLANC, SUPER = K.vert, BIEN = K.jaune, ["RATÉ"] = K.gris }
local MOT_VERDICT = { PARFAIT = "PARFAITISSIMO !", SUPER = "SUPERINO !", BIEN = "BIENO BIENO", ["RATÉ"] = "RATATATO" }
local AURA = { PARFAIT = 10000, SUPER = 1000, BIEN = 10, ["RATÉ"] = -1000 }
function Voyage.verdict(precision: number)
	local v = Economie.verdict(precision)
	tVerdict.Text = MOT_VERDICT[v]
	local aura = AURA[v]
	Interface.envoler((if aura > 0 then "+" else "") .. aura .. " AURA", if aura > 0 then K.jaune else K.gris, 0.5, 0.42)
	tVerdict.TextColor3 = COULEUR_VERDICT[v]
	arc.Enabled = v == "PARFAIT"
	fVerdict.Visible = true
	surgir(tVerdict)
	task.delay(1, function()
		fVerdict.Visible = false
	end)
end

---------------------------------------------------------------- l'onde de choc
local franc = Energie.franc

-- Un poing géant en briques pousse un dôme de briques translucides ; des anneaux restent derrière lui et s'élargissent.
local ANNEAUX, SEGMENTS, VIE = 4, 16, 0.9
-- style (facultatif, voir Cosmetiques) : arc = les couleurs défilent ; sombre = poing presque noir.
-- vitrine : vrai dans une fenêtre 3D de l'interface, où les pièces se déplacent une par une.
local function construireOnde(parent: Instance, couleur: Color3, e: number, style, vitrine: boolean?)
	local arc, nuit = style ~= nil and style.arc, if style ~= nil and style.sombre then 0.5 else 1
	local main = creer("Model", { Name = "PoingDeBriques" }, parent)
	local vif, clair = franc(couleur, 0.88 * nuit), franc(couleur, 0.98):Lerp(BLANC, 0.3)
	local morceaux = Energie.poing(couleur, nuit)
	local pieces, places, tons = Energie.monter(main, morceaux, e), {}, {}
	for i, x in morceaux do
		places[i], tons[i] = CF(x.cf.Position * e) * x.cf.Rotation, select(3, x.couleur:ToHSV())
	end
	local poing = #pieces
	local function brique(taille: Vector3, c: Color3, clarte: number): BasePart
		local o = Maillages.brique(1, 2, taille, c)
		o.CFrame, o.Transparency = CF(0, -60, 0), clarte
		o.Parent = parent
		return o
	end
	-- le dôme : cercles de plus en plus larges vers l'arrière, briques couchées comme des tuiles
	for k, c in { { 7.4, -1.6, 1.1, clair, 0.3 }, { 10.4, 1.8, 1.3, vif, 0.4 }, { 12.8, 6, 1.5, vif, 0.52 } } do
		for i = 1, SEGMENTS do
			table.insert(pieces, brique(V(c[1] * 2 * math.sin(math.pi / SEGMENTS) * 0.86, c[3] * 0.8, c[3] * 2.2) * e, if i % 4 == 0 then clair else c[4], c[5]))
			local cf = A(0, 0, i / SEGMENTS * math.pi * 2 + k * 0.2) * CF(0, c[1], c[2]) * A(0.6 - k * 0.1, 0, 0)
			places[#pieces], tons[#pieces] = CF(cf.Position * e) * cf.Rotation, 0.95
		end
	end
	-- anneaux laissés sur le passage
	local traces = {}
	for k = 1, ANNEAUX do
		local l = {}
		for i = 1, SEGMENTS do
			l[i] = brique(V(1, 1, 1), if k % 2 == 0 then clair else vif, 1)
		end
		traces[k] = { pieces = l, ne = -9, cf = CFrame.identity, cadres = {} }
	end
	local cadres = {}
	local suivant, dernier = 1, nil
	return function(cf: CFrame, t: number)
		local ouvre = 0.35 + 0.65 * Bestiaire.doux(t / 0.5) -- elle naît dans le poing puis s'ouvre
		local tour = A(0, 0, t * 0.5)
		for i, l in places do
			local ici = if i > poing then tour * l else l
			cadres[i] = cf * (CF(ici.Position * V(ouvre, ouvre, 1)) * ici.Rotation)
		end
		if vitrine then
			for i, o in pieces do
				o.CFrame = cadres[i]
			end
		else
			workspace:BulkMoveTo(pieces, cadres, Enum.BulkMoveMode.FireCFrameChanged)
		end
		if arc then
			for i, o in pieces do
				o.Color = Color3.fromHSV(((cadres[i].Position - cf.Position).Magnitude * 0.03 / e + t * 0.12) % 1, 0.6, tons[i])
			end
		end
		if not dernier or (cf.Position - dernier).Magnitude > 22 * e then
			dernier = cf.Position
			traces[suivant].ne, traces[suivant].cf = t, cf
			suivant = suivant % ANNEAUX + 1
		end
		for _, a in traces do
			local age = (t - a.ne) / VIE
			if age > 1.2 or vitrine then
				continue
			end
			age = math.min(age, 1)
			local r = (8 + 12 * (1 - (1 - age) ^ 2)) * e
			local cote = 2 * r * math.sin(math.pi / SEGMENTS) * 0.6 * (1 - age)
			for i, o in a.pieces do
				o.Size, o.Transparency = V(cote, 0.9 * e * (1 - age), 1.6 * e * (1 - age)) + V(0.05, 0.05, 0.05), 0.35 + 0.65 * age
				a.cadres[i] = a.cf * A(0, 0, i / SEGMENTS * math.pi * 2) * CF(0, r, 0)
			end
			workspace:BulkMoveTo(a.pieces, a.cadres, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
end
Voyage.onde = construireOnde

-- Le sol s'ouvre sous l'onde : les briques se soulèvent de chaque côté et restent en place.
local function eventrer(parent: Instance, sol: CFrame, b, force: number)
	for _, s in { -1, 1 } do
		for k = 1, 2 do
			local e = (1.9 + math.random() * 1.3) * (0.7 + force * 0.3)
			local pose = CF(s * (5.5 + k * 3 + math.random()), 0, (math.random() - 0.5) * 10) * A(0, math.random(0, 3) * math.pi / 2 + (math.random() - 0.5) * 0.4, 0) * A(0, 0, s * -(0.12 + math.random() * 0.3))
			local o = Maillages.brique(2, 2, V(2, 1.2, 2) * e, if k == 1 then b.sol else b.sol2)
			o.CFrame = sol * pose * CF(0, -e * 1.4, 0)
			o.Parent = parent
			TweenService:Create(o, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = sol * pose * CF(0, e * (0.1 + math.random() * 0.35), 0) }):Play()
		end
	end
end

-- L'onde d'un autre joueur : on la voit seulement partir sous son torii.
function Voyage.depart(base: CFrame, couleur: Color3, style)
	local m = creer("Model", { Name = "Onde" }, workspace)
	local avancer = construireOnde(m, couleur, 1.3, style)
	local debut = os.clock()
	local suivi
	suivi = RunService.Heartbeat:Connect(function()
		local t = os.clock() - debut
		if t > 1.3 then
			suivi:Disconnect()
			m:Destroy()
		else
			avancer(base * CF(0, 7.4, 2 - t * 150), t)
		end
	end)
end

---------------------------------------------------------------- l'œuf : il grossit selon la taille de la créature
local function construireOeuf(parent: Instance, b)
	local p = { parent = parent, origine = CFrame.identity, pieces = {} }
	local clair = b.plante2:Lerp(BLANC, 0.45)
	-- étages de briques croisées : les coins sont coupés, et les plots dépassent là où l'étage du dessus rentre
	local function etage(x: number, z: number, y: number, c: Color3, nx: number, nz: number)
		local o = Maillages.brique(nx, nz, V(x, 0.54 * 1.2, z), c)
		o.CFrame = CF(0, y + 0.054, 0)
		o.Parent = parent
		table.insert(p.pieces, o)
	end
	for i, l in { 1.7, 2.5, 3.0, 3.2, 3.1, 2.7, 2.0, 1.1 } do
		local y = (i - 0.5) * 0.54
		local c = if i == 4 or i == 7 then b.plante else clair:Lerp(BLANC, i * 0.04)
		local n = if l > 2.4 then 4 else 2
		etage(l, l * 0.7, y, c, n, n)
		etage(l * 0.7, l, y, c, n, n)
	end
	for i = 0, 3 do
		local face = A(0, i * math.pi / 2, 0)
		Bestiaire.piece(p, V(0.55, 0.5, 0.12), face * CF(-0.45, 2.95, 1.36), b.plante2, "bloc")
		Bestiaire.piece(p, V(0.5, 0.5, 0.12), face * CF(0.42, 1.0, 1.28), b.plante2, "bloc")
	end
	local places, tailles = {}, {}
	for i, o in p.pieces do
		places[i], tailles[i] = o.CFrame, o.Size
	end
	return function(cf: CFrame, e: number)
		for i, o in p.pieces do
			o.Size = tailles[i] * e
			o.CFrame = cf * CF(places[i].Position * e) * places[i].Rotation
		end
	end
end

---------------------------------------------------------------- le voyage
local GRAND = 1.7 -- taille de l'onde, à la mesure des biomes
local enCours: { arreter: () -> () }? = nil

local function onDoux(u: number): number
	return 1 - (1 - math.clamp(u, 0, 1)) ^ 1.7
end

function Voyage.duree(biome: number): number
	return 2.8 + 0.42 * biome
end

-- d : message « Onde » du serveur. base : torii. couleur : celle de l'attaque. style : onde achetée. fini : appelé à la fin.
function Voyage.jouer(d, base: CFrame, couleur: Color3, style, fini: () -> ())
	Voyage.arreter()
	local biome = Biomes.liste[d.biome]
	local gagnee, inedite = d.creature, d.nouvelle -- la créature montrée ; avec le pouvoir Double œuf, une seconde suit
	local seconde = d.double
	local fiche = Biomes.parId[gagnee.id]
	local rarete = Creatures.raretes[fiche.rarete]
	local fin = Monde.profondeur(d.biome, d.avancee)
	local duree = Voyage.duree(d.biome)
	local scene = creer("Model", { Name = "Voyage" }, workspace)
	local avancerOnde = construireOnde(scene, couleur, GRAND * (1 + d.biome * 0.04), style)
	local sillon = -2

	bandes.Visible, fBiome.Visible, fDes.Visible, fChance.Visible = true, true, true, true
	local taux = {}
	poserFrise(taux, 0)
	tBiome.Text = ""
	tDistance.Text, tPuce.Text = "", "VILLAGGIO DEL PUGNO"
	puce.BackgroundColor3, carreOeuf.BackgroundColor3 = K.orange, K.orange
	fSuite.Visible = false -- les dés occupent le bas pendant le vol

	-- dés du gant, puis bonus du coup parfait et de la pluie d'étoiles
	rangee:ClearAllChildren()
	local des, chance = {}, 1
	montrerChance(1)
	local n = #d.des
	for i, de in d.des do
		local f, montrer = Interface.de({ Position = px(350 - n * 31 + (i - 1) * 62 + 5, 0), Size = px(52, 52) }, rangee, de.dore, 1)
		des[i] = { cadre = f, montrer = montrer, arret = duree * (0.2 + 0.6 * i / n), fait = false, de = de }
	end
	local bonus = {}
	if d.paliers > 1 then
		table.insert(bonus, { duree * 0.83, d.paliers, `PALIERS +{math.floor((d.paliers - 1) * 100 + 0.5)} %` })
	end
	if d.passe > 1 then
		table.insert(bonus, { duree * 0.86, d.passe, "PASSE CHANCE x" .. d.passe })
	end
	if d.parfait then
		table.insert(bonus, { duree * 0.89, Config.PARFAIT_CHANCE, "PARFAITISSIMO x" .. Config.PARFAIT_CHANCE })
	end
	if d.etoiles then
		table.insert(bonus, { duree * 0.95, Config.EVENEMENT_CHANCE, "ÉTOILES x" .. Config.EVENEMENT_CHANCE })
	end

	local arrivee = Monde.point(0, 0, fin)
	local t, phase, vu, dernierDe, derniereTrace = 0, "vol", -1, 0, 0
	local passer, clics = false, nil
	local poserOeuf, etape = nil, 0
	local rare: any = nil -- animation d'une créature très rare
	local socle, estrade, bete, parle = nil, arrivee, nil, false
	local prochainEclat = 99
	local tOuvert = 0
	local reveil: any, conclure: any = nil, nil -- réveil d'un monstre géant
	Bestiaire.pret(gagnee.id) -- un monstre pas encore sculpté passe devant les autres pendant le vol
	if seconde then
		Bestiaire.pret(seconde.id)
	end

	local function terminer()
		Voyage.arreter()
		fini()
	end
	enCours = {
		arreter = function()
			clics:Disconnect()
			scene:Destroy()
			Monde.passage(nil)
			Revelation.finir()
			for _, f in { bandes, fBiome, fDes, fOeuf, fCarte, fNouvelle, fChance, fReplique, fSuite } do
				f.Visible = false
			end
		end,
	}
	clics = UserInputService.InputBegan:Connect(function(i)
		local clic = i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
		if clic or i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.ButtonA or i.KeyCode == Enum.KeyCode.ButtonR2 then
			passer = true
		end
	end)

	local function stopperDe(q)
		q.fait = true
		q.montrer(q.de.face)
		chance *= q.de.mult
		montrerChance(chance)
		surgir(q.cadre)
		surgir(tChance)
		Sons.jouer("de", 0.8 + math.log(chance, 2) * 0.08)
	end

	-- Le modèle de la créature gagnée, posé sur lieu.
	local function naitre(lieu: CFrame)
		local m = creer("Model", { Name = "Creature" }, scene)
		local pieces, places = Bestiaire.construire(gagnee, lieu, m)
		local haut, large = Bestiaire.mesure(places, pieces)
		bete = { modele = m, pieces = pieces, places = places, cadres = {}, haut = haut, large = large, rayon = math.max(haut * 0.62, large * 0.9, 2), monstre = Bestiaire.geant(gagnee.id) }
	end
	-- Un monstre sort de terre avant sa fiche. Seule la nuit des DIVINO reste de la scène d'avant.
	local function reveiller()
		phase, t = "reveil", 0
		for _, o in scene:GetChildren() do
			if o.Name ~= "Nuit" then
				o:Destroy()
			end
		end
		fOeuf.Visible, fBiome.Visible, fChance.Visible = false, false, false
		estrade = Revelation.lieu(fiche.rarete, arrivee)
		naitre(estrade)
		Monde.passage(arrivee.Position) -- les animaux du coin s'enfuient
		reveil, conclure = Revelation.reveiller(fiche.rarete, scene, estrade, gagnee.id, bete)
	end

	local function eclore()
		phase, tOuvert = "carte", t
		parle, prochainEclat = false, 0.6
		fOeuf.Visible, fBiome.Visible, fChance.Visible = false, false, false
		if conclure then
			conclure()
			conclure = nil
		else
			scene:ClearAllChildren()
			Revelation.finir()
			estrade = arrivee
			naitre(arrivee)
			if bete.monstre then
				EffetsMonstres.allumer(bete, gagnee.id, 3)
			end
		end
		local haut = bete.haut
		-- elle apparaît sur un socle tournant, trois plaques à plots à la couleur de sa rareté
		socle = {}
		local r = math.max(4, bete.rayon * 1.5)
		if not bete.monstre then
			estrade = arrivee * CF(0, r * 0.32, 0)
		end
		for i = 1, if bete.monstre then 0 else 3 do
			local l = r * (2.6 - i * 0.4)
			for q = 0, 1 do -- deux plaques croisées : un socle à huit côtés
				local o = Maillages.brique(8, 8, V(l, r * 0.12, l), if i % 2 == 0 then BLANC:Lerp(rarete.couleur, 0.25) else rarete.couleur:Lerp(K.noir, 0.12))
				o.Parent = scene
				table.insert(socle, { o = o, cf = CF(0, r * (0.1 * i - 0.04) - q * 0.02, 0) * A(0, q * math.pi / 4, 0) })
			end
		end
		local centre = estrade * CF(0, haut * 0.5, 0)
		if not bete.monstre then
			Effets.particules("confettis", 40, centre, rarete.couleur)
			Effets.particules("paillettes", 24, centre, K.jaune)
		end
		Sons.revelation(fiche.rarete)
		local taille = Creatures.tailles[gagnee.taille].nom
		tNom.Text = Economie.majuscules(Creatures.nom(gagnee))
		tNom.TextColor3 = rarete.couleur
		tRarete.Text = rarete.nom .. (if taille ~= "" then "  •  " .. taille else "")
		tRarete.TextColor3 = rarete.couleur:Lerp(BLANC, 0.35)
		local odds = Creatures.odds(gagnee)
		tOdds.Text = if odds > 1.05 then `1 SUR {Economie.format(odds)}` else "TRÈS COURANT"
		tRevenu.Text = `+${Economie.format(Creatures.revenu(gagnee))}/s`
		fCarte.Visible, tRevenu.Visible, fSuite.Visible = true, false, true
		arcNom.Enabled = fiche.rarete == 5 or gagnee.teinte == 4
		tNom.MaxVisibleGraphemes = 0 -- le nom s'écrit pendant que la créature le dit
		surgir(tNom)
		if not bete.monstre then
			Sons.parler(tNom.Text, 1.9 - haut * 0.09)
		end
		tSuite.Text = "CLIQUE POUR CONTINUER"
		if seconde then
			tSuite.Text = "CLIQUE POUR OUVRIR LE SECOND ŒUF"
		end
		Interface.envoler("+$" .. Economie.format(d.prime), K.argent, 0.5, 0.7, "argent")
	end

	local function pondre()
		poserOeuf = construireOeuf(scene, biome)
		fBiome.Visible, fDes.Visible, fOeuf.Visible = false, false, true
	end

	local function vol(): (CFrame, number)
		local u = onDoux(t / duree)
		local z = -4 + (fin + 4) * u
		local ici = if z < Config.DEPART_COULOIR then 0 else Monde.numero(z)
		local sol = Biomes.liste[math.max(ici, 1)]
		if ici ~= vu then
			vu = ici
			tBiome.Text = if ici == 0 then "VILLAGGIO DEL PUGNO" else Economie.majuscules(sol.nom)
			tBiome.TextColor3 = if ici == 0 then K.jaune else sol.sol:Lerp(BLANC, 0.5)
			tPuce.Text = tBiome.Text
			puce.BackgroundColor3 = if ici == 0 then K.orange else Frise.vive(sol.sol)
			carreOeuf.BackgroundColor3 = puce.BackgroundColor3
			surgir(tBiome)
			Sons.jouer("souffle", 0.8 + ici * 0.06, 0.7)
		end
		-- frise et distance : la rue compte comme le départ du premier monde
		local place = math.clamp((z - Config.DEPART_COULOIR) / (Monde.profondeur(2, 0) - Monde.profondeur(1, 0)), 0, #Biomes.liste)
		for i = 1, #Biomes.liste do
			taux[i] = math.clamp(place - i + 1, 0, 1)
		end
		poserFrise(taux, place)
		tDistance.Text = `{math.floor(math.max(0, z + 4))} m`
		local cf = Monde.point(0, 5.4 * GRAND, z)
		avancerOnde(cf, t)
		while sillon < z - 10 do
			sillon += 16
			eventrer(scene, Monde.point(0, if ici == 0 then -0.5 else 0, sillon), sol, 0.8 + d.precision * 0.6)
		end
		Monde.passage(cf.Position)
		if t - derniereTrace > 0.2 then -- terre soulevée et anneaux laissés derrière
			derniereTrace = t
			for _, x in { -17, 17 } do
				Effets.nuages((cf * CF(x, -4.4 * GRAND, 6)).Position, base.LookVector * -8, 2, if x < 0 then sol.sol2 else sol.plante2, 2)
			end
		end
		if t - dernierDe > 0.13 then
			dernierDe = t
			for _, q in des do
				if not q.fait then
					q.montrer(math.random(1, 6))
				end
			end
		end
		for _, q in des do
			if not q.fait and t >= q.arret then
				stopperDe(q)
			end
		end
		while bonus[1] and t >= bonus[1][1] do
			chance *= bonus[1][2]
			montrerChance(chance, bonus[1][3])
			surgir(tChance)
			table.remove(bonus, 1)
		end
		-- la caméra part de derrière le joueur, glisse doucement sur le côté, puis revient dans l'axe
		local cote = math.sin(math.min(1, t / duree) * math.pi) * (if d.biome % 2 == 0 then 18 else -18)
		cote *= 0.5 + 0.5 * math.clamp((z - Config.DEPART_COULOIR + 60) / 90, 0, 1) -- au-dessus de l'avenue, on reste entre les arbres
		local v = Bestiaire.doux(t / 1.4)
		local vue = CFrame.lookAt(Monde.point(cote, 10 + 16 * v, z - 32 - 18 * v + math.abs(cote) * 0.4).Position, Monde.point(0, 8, z + 16).Position)
		return vue, 72
	end

	Effets.cadrer(function(dt)
		t += dt
		if phase == "vol" then
			if passer and t > 0.5 or t >= duree then
				t = math.max(t, duree)
				local cf, champ = vol()
				passer = false
				phase, t = "oeuf", 0
				scene:ClearAllChildren()
				Monde.passage(nil)
				Effets.nuages((arrivee * CF(0, 1, 0)).Position, Vector3.zero, 10, biome.sol, 0.8)
				Effets.secouer(0.6)
				Sons.jouer("explosion", 1.2, 0.6)
				pondre()
				return cf, champ
			end
			return vol()
		elseif phase == "oeuf" then
			-- une étape par taille : l'œuf grossit d'un cran à chaque fois
			local nb = gagnee.taille
			local voulu = math.min(nb, 1 + math.floor(math.max(0, t - 0.45) / 0.5))
			if voulu ~= etape then
				etape = voulu
				tOeuf.Text = if etape == 1 then rarete.nom else Creatures.tailles[etape].nom .. " !"
				tSur.Text = Economie.pourcent(Creatures.taux(Creatures.raretes, d.chance)[fiche.rarete])
				tOeuf.TextColor3 = if etape == 1 then rarete.couleur else K.jaune
				surgir(tOeuf)
				Sons.jouer("tic", 0.8 + etape * 0.25)
			end
			local e = Creatures.tailles[etape].echelle * math.min(1, t / 0.2)
			local fini2 = 0.45 + 0.5 * nb
			local agite = math.sin(t * 9) * (0.03 + 0.07 * math.clamp(t / fini2, 0, 1))
			poserOeuf(arrivee * CF(0, math.abs(math.sin(t * 4.5)) * 0.25, 0) * A(0, 0, agite), math.max(0.05, e))
			local r = 6 + 5 * Creatures.tailles[etape].echelle
			local cf = CFrame.lookAt((arrivee * CF(-r * 0.35, r * 0.35 + 1.5, r)).Position, (arrivee * CF(0, 2 * e, 0)).Position)
			if t >= fini2 or passer then
				passer = false
				if Revelation.duree(fiche.rarete) > 0 then -- très rare : une animation avant de voir la créature
					phase, t = "rare", 0
					fOeuf.Visible, fChance.Visible = false, false
					rare = Revelation.commencer(fiche.rarete, scene, arrivee, poserOeuf, Creatures.tailles[nb].echelle, construireOnde)
				else
					eclore()
				end
			end
			return cf, 60
		elseif phase == "rare" then
			local cf, champ = rare(t)
			if t < 0.5 then
				passer = false
			end
			local fini3 = t >= Revelation.duree(fiche.rarete)
			if (passer or fini3) and (Bestiaire.pret(gagnee.id) or t > Revelation.duree(fiche.rarete) + 6) then
				Revelation.voile(Color3.fromRGB(7, 5, 18), 0.95, 0.5) -- un battement de nuit entre les deux scènes
				passer = false -- le premier clic mène au réveil, le second à la fiche
				reveiller()
			end
			return cf, champ
		elseif phase == "reveil" then
			local cf, champ = reveil(t)
			if t < 0.6 then
				passer = false
			end
			if passer or t >= Revelation.dureeReveil(fiche.rarete) then
				passer = false
				eclore()
			end
			return cf, champ
		end
		-- révélation : la créature se pose sur son socle, qui tourne lentement
		local s = t - tOuvert
		local angle = -0.45 + s * 0.12
		if bete.monstre then
			angle = 0.05 + 0.35 * math.sin(s * 0.16) -- il fait face : la caméra ne passe jamais derrière lui
		end
		local r = if bete.monstre then math.min(math.max(bete.haut * 2.3, bete.large * 2.6), 104) else bete.rayon * 4.7
		local milieu = estrade * CF(0, bete.haut * (if bete.monstre then 0.74 else 0.55), 0)
		local vue = CFrame.lookAt((milieu * CF(math.sin(angle) * r, bete.haut * (if bete.monstre then -0.3 else 0.35), math.cos(angle) * r)).Position, milieu.Position)
		if s > 0.5 and not tRevenu.Visible then
			tRevenu.Visible, fNouvelle.Visible = true, inedite
		end
		if fiche.rarete == 3 and s > prochainEclat then -- pluie de confettis tant qu'on admire une EPICO
			prochainEclat = s + 1.3
			Effets.particules("confettis", 10, milieu * CF((math.random() - 0.5) * r, bete.haut * 0.6, 0) * A(-1.2, 0, 0), rarete.couleur)
		end
		tNom.MaxVisibleGraphemes = if s > 1 then -1 else math.floor(s * 26)
		arcNom.Rotation = s * 20 % 360
		if not parle and s > 1.4 then
			parle = true
			tReplique.Text = Repliques[gagnee.id]
			fReplique.Visible = true
			surgir(bulle)
			if not bete.monstre then
				Sons.parler(tReplique.Text, 1.7 - bete.haut * 0.08)
			end
		end
		-- elle jaillit, rebondit comme un ressort, puis se met à danser
		if bete.monstre then
			Bestiaire.poser(bete, estrade * A(0, math.pi + 0.25, 0), 1)
		else
			local danse, etire = Bestiaire.danse(gagnee.id, s, Creatures.tailles[gagnee.taille].echelle * Config.ECHELLE_CREATURES)
			local w = Bestiaire.doux((s - 1.1) / 0.5)
			local ressort = 1 + 0.16 * math.exp(-s * 3.6) * math.sin(s * 8 + 0.6)
			Bestiaire.poser(bete, estrade * CF(0, math.max(0, 1 - s * 3) * bete.haut * 0.5, 0) * A(0, math.pi + 0.25, 0) * CFrame.identity:Lerp(danse, w), ressort + (etire - ressort) * w)
		end
		for _, q in socle do
			q.o.CFrame = arrivee * A(0, s * 0.2, 0) * q.cf
		end
		if s < 0.35 then
			passer = false
		elseif passer or s > (if bete.monstre then 14 else 9) then
			passer = false
			if seconde then -- second œuf
				gagnee, inedite, seconde = seconde, d.doubleNouvelle, nil
				fiche = Biomes.parId[gagnee.id]
				rarete = Creatures.raretes[fiche.rarete]
				scene:ClearAllChildren()
				Revelation.finir()
				estrade = arrivee
				for _, f in { fCarte, fNouvelle, fReplique, fSuite } do
					f.Visible = false
				end
				phase, t, etape = "oeuf", 0, 0
				pondre()
			else
				task.defer(terminer)
			end
		end
		return vue, 50
	end)
end

function Voyage.arreter()
	if enCours then
		local e = enCours
		enCours = nil
		e.arreter()
	end
end

return Voyage
