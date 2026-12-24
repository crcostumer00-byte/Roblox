-- L'onde de choc traverse la ville puis les biomes : poing de lumière, anneaux, sol éventré, dés de chance, nom des biomes, puis l'œuf et la créature.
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
local Interface = require(script.Parent.Interface)
local Monde = require(script.Parent.Monde)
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

local fBiome = bloc("Biome", 0.13, 0, 900, 66)
local tBiome = texte({ Size = part(1, 1), Text = "" }, fBiome, 4.5)

local fDes = bloc("Des", 0.885, 1, 900, 144)
local rangee = creer("Frame", { Position = px(100, 0), Size = px(700, 52), BackgroundTransparency = 1 }, fDes)
local tChance = texte({ Position = px(100, 62), Size = px(700, 48), Text = "", TextColor3 = K.jaune }, fDes, 4)
local tTaux = {} -- taux de chaque rareté pour la chance de ce coup : ils bougent à chaque dé
local gauche = 0
for i, r in Creatures.raretes do
	local large = ({ 182, 160, 142, 220, 192 })[i]
	gauche += large
	tTaux[i] = texte({ Name = "Taux" .. i, Position = px(gauche - large + 4, 118), Size = px(large - 8, 21), Text = "", TextColor3 = r.couleur:Lerp(BLANC, 0.25) }, fDes, 2.5)
end
local function montrerChance(chance: number, cause: string?)
	tChance.Text = `CHANCE x{Economie.format(chance)}` .. (if cause then "  •  " .. cause else "")
	for i, p in Creatures.taux(Creatures.raretes, chance) do
		tTaux[i].Text = `{Creatures.raretes[i].nom} {Economie.pourcent(p)}`
	end
end

local fOeuf = bloc("Oeuf", 0.2, 0.5, 700, 90)
local tOeuf = texte({ Size = part(1, 1), Text = "" }, fOeuf, 5)

local fCarte = bloc("Revelation", 0.885, 1, 900, 214)
local tNouvelle = texte({ Size = px(900, 34), Text = "NUOVO BESTIOLINO !", TextColor3 = K.jaune }, fCarte, 3)
local tNom = texte({ Position = px(0, 34), Size = px(900, 74), Text = "" }, fCarte, 5)
local tRarete = texte({ Position = px(0, 110), Size = px(900, 40), Text = "" }, fCarte, 3.5)
local tRevenu = texte({ Position = px(0, 154), Size = px(900, 44), Text = "", TextColor3 = K.argent }, fCarte, 4)
local arcNom = creer("UIGradient", { Color = ARC, Enabled = false }, tNom)
local fReplique = bloc("Replique", 0.11, 0.5, 780, 78) -- bulle de BD : ce que dit la créature
local bulle = Interface.cadre({ Size = part(1, 1), BackgroundColor3 = BLANC }, fReplique, 26, 5)
local tReplique = creer("TextLabel", { BackgroundTransparency = 1, Position = px(22, 14), Size = px(736, 50), Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = K.noir, Text = "" }, bulle)
local fSuite = bloc("Suite", 0.95, 0.5, 700, 34)
local tSuite = texte({ Size = part(1, 1), Text = "" }, fSuite, 3)

-- Un texte arrive en rebondissant.
local function surgir(f: GuiObject)
	local e = f:FindFirstChild("Rebond") or creer("UIScale", { Name = "Rebond" }, f)
	e.Scale = 0.3
	TweenService:Create(e, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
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
	task.delay(0.6, function()
		fVerdict.Visible = false
	end)
end

---------------------------------------------------------------- l'onde de choc
-- Le néon de Roblox blanchit les couleurs claires : on garde la teinte, mais franche et un peu sombre.
local function franc(c: Color3, valeur: number): Color3
	local h, s = c:ToHSV()
	return Color3.fromHSV(h, math.max(s, 0.82), valeur)
end

-- Un poing de lumière pousse un dôme d'air comprimé ; des anneaux restent derrière lui et s'élargissent.
local ANNEAUX, SEGMENTS, VIE = 6, 20, 0.55
local function construireOnde(parent: Instance, couleur: Color3, e: number)
	local main = creer("Model", { Name = "PoingDeLumiere" }, parent)
	creer("Highlight", { FillTransparency = 1, OutlineColor = K.noir, DepthMode = Enum.HighlightDepthMode.Occluded }, main)
	local p = { parent = main, origine = CFrame.identity, pieces = {} }
	local function lumiere(taille: Vector3, cf: CFrame, c: Color3, opacite: number, mat: boolean?)
		local o = Bestiaire.piece(p, taille * e, CF(cf.Position * e) * cf.Rotation, c, "bloc", not mat)
		o.Transparency, o.CastShadow = 1 - opacite, false
		return o
	end
	local vif, clair, moyen, ombre = franc(couleur, 0.86), franc(couleur, 1):Lerp(BLANC, 0.18), franc(couleur, 0.62), franc(couleur, 0.26)
	-- le poing : paume sombre, quatre doigts repliés bien séparés, pouce, poignet, avant-bras qui se perd en traînée
	lumiere(V(5.8, 5, 4.6), CF(0, 0, 0.4), ombre, 1, true)
	lumiere(V(5.4, 0.5, 4), CF(0, 2.6, 0.7), vif, 1) -- dos de la main
	for i = 0, 3 do
		local x, haut = -2.22 + i * 1.48, if i == 0 or i == 3 then -0.25 else 0.05
		lumiere(V(1.06, 2.5, 2.3), CF(x, 1.25 + haut, -2.5), vif, 1) -- première phalange
		lumiere(V(1.06, 0.6, 2.9), CF(x, 2.75 + haut, -1.4), clair, 1) -- jointure
		lumiere(V(1.06, 1.8, 1.9), CF(x, -1.2 + haut, -2.3), moyen, 1) -- doigt replié
	end
	for i = -1, 1 do -- traits sombres entre les doigts : sans ombres, le néon les confondrait
		lumiere(V(0.4, 4.6, 0.3), CF(i * 1.48, 0.2, -3.54), ombre, 1, true)
		lumiere(V(0.4, 0.3, 2.9), CF(i * 1.48, 2.62, -1.5), ombre, 1, true)
	end
	lumiere(V(4, 1.3, 1.4), CF(-0.8, -1.5, -3.3) * A(0, 0, 0.16), clair, 1)
	lumiere(V(3.4, 3.1, 4.4), CF(0, 0, 4.4), moyen, 1) -- poignet, manchette, avant-bras
	lumiere(V(4.6, 4.3, 1), CF(0, 0, 4), vif, 1)
	lumiere(V(3.8, 3.5, 0.5), CF(0, 0, 5.4), clair, 1)
	local contour = #p.pieces
	p.parent = parent
	for i = 0, 3 do
		lumiere(V(3.6 - i * 0.7, 3.2 - i * 0.6, 4), CF(0, 0, 8.4 + i * 3.6), vif, 0.5 - i * 0.11)
	end
	local poing = #p.pieces
	-- le dôme : cercles de plus en plus larges vers l'arrière, assez transparents pour laisser voir le poing
	for k, c in { { 6.4, -3.6, 0.3, clair, 0.4 }, { 9, -1.4, 0.45, vif, 0.38 }, { 11.8, 2, 0.7, vif, 0.34 }, { 13.8, 6.4, 0.9, vif, 0.28 } } do
		for i = 1, SEGMENTS do
			local a = i / SEGMENTS * math.pi * 2
			lumiere(V(c[1] * 2.1 * math.sin(math.pi / SEGMENTS) * (0.8 + i % 3 * 0.1), c[3], c[3] * 2.4), A(0, 0, a) * CF(0, c[1], c[2]) * A(0.7 - k * 0.1, 0, 0), c[4], c[5])
		end
	end
	for i = 1, 18 do -- filets d'air
		local a, r = i * 2.4, 6 + i % 5 * 2.1
		lumiere(V(0.16, 0.16, 12 + i % 4 * 6), CF(math.cos(a) * r, math.sin(a) * r, 12), if i % 3 == 0 then clair else vif, 0.35)
	end
	local places, cadres, opacites = {}, {}, {}
	for i, o in p.pieces do
		places[i], opacites[i] = o.CFrame, 1 - o.Transparency
	end
	-- anneaux laissés sur le passage
	local traces = {}
	for k = 1, ANNEAUX do
		local q = { parent = parent, origine = CFrame.identity, pieces = {} }
		for i = 1, SEGMENTS do
			local o = Bestiaire.piece(q, V(1, 1, 1), CF(0, -50, 0), if k % 2 == 0 then clair else vif, "bloc", true)
			o.CastShadow, o.Transparency = false, 1
		end
		traces[k] = { pieces = q.pieces, ne = -9, cf = CFrame.identity, cadres = {} }
	end
	local suivant, dernier, voile = 1, nil, -1
	return function(cf: CFrame, t: number)
		local ouvre = 0.35 + 0.65 * math.min(1, t / 0.3) -- elle naît dans le poing puis s'ouvre
		local tour = A(0, 0, t * 2.2)
		for i, l in places do
			local ici = if i > poing then tour * l else l
			cadres[i] = cf * (CF(ici.Position * V(ouvre, ouvre, 1)) * ici.Rotation)
		end
		workspace:BulkMoveTo(p.pieces, cadres, Enum.BulkMoveMode.FireCFrameChanged)
		-- vu de face au départ : le dôme n'apparaît qu'ensuite, pour ne pas cacher le poing
		local v = 0.25 + 0.75 * math.clamp((t - 0.5) / 0.35, 0, 1)
		if v ~= voile then
			voile = v
			for i = contour + 1, #p.pieces do
				p.pieces[i].Transparency = 1 - opacites[i] * v
			end
		end
		if not dernier or (cf.Position - dernier).Magnitude > 13 then
			dernier = cf.Position
			traces[suivant].ne, traces[suivant].cf = t, cf
			suivant = suivant % ANNEAUX + 1
		end
		for _, a in traces do
			local age = (t - a.ne) / VIE
			if age > 1.2 then
				continue
			end
			age = math.min(age, 1)
			local r = (6 + 19 * (1 - (1 - age) ^ 2)) * e
			local taille = V(2.1 * r * math.sin(math.pi / SEGMENTS), 1.5 * e * (1 - age) + 0.05, 0.3)
			for i, o in a.pieces do
				o.Size, o.Transparency = taille, 0.6 + 0.4 * age
				a.cadres[i] = a.cf * A(0, 0, i / SEGMENTS * math.pi * 2) * CF(0, r, 0)
			end
			workspace:BulkMoveTo(a.pieces, a.cadres, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
end
Voyage.onde = construireOnde

-- Le sol s'ouvre sous l'onde : tranchée sombre et lumineuse, dalles soulevées de chaque côté.
local function eventrer(parent: Instance, sol: CFrame, couleur: Color3, b, force: number)
	local p = { parent = parent, origine = sol, pieces = {} }
	local t = Bestiaire.piece(p, V(4.4 + math.random() * 1.6, 0.16, 9), CF(0, 0.12, 0) * A(0, (math.random() - 0.5) * 0.3, 0), b.roche:Lerp(K.noir, 0.55), "bloc")
	t.Material = Enum.Material.Slate
	Bestiaire.piece(p, V(1.1, 0.2, 9.4), CF((math.random() - 0.5) * 1.6, 0.14, 0) * A(0, (math.random() - 0.5) * 0.4, 0), couleur, "bloc", true).CastShadow = false
	for _, s in { -1, 1 } do
		local l, h = 3 + math.random() * 2.4, (2.2 + math.random() * 2.6) * force
		local pose = CF(s * (4 + math.random() * 1.6), 0, (math.random() - 0.5) * 5) * A(0, math.random() * 0.8, 0) * A(0, 0, s * -(0.5 + math.random() * 0.4))
		local o = Bestiaire.piece(p, V(l, h, 1.6 + math.random() * 2), pose * CF(0, -h, 0), if math.random() < 0.5 then b.sol else b.roche, "bloc")
		o.Material = b.matieres[2]
		TweenService:Create(o, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = sol * pose * CF(0, h * 0.24, 0) }):Play()
	end
end

-- L'onde d'un autre joueur : on la voit seulement partir sous son torii.
function Voyage.depart(base: CFrame, couleur: Color3)
	local m = creer("Model", { Name = "Onde" }, workspace)
	local avancer = construireOnde(m, couleur, 0.8)
	local debut = os.clock()
	local suivi
	suivi = RunService.Heartbeat:Connect(function()
		local t = os.clock() - debut
		if t > 0.9 then
			suivi:Disconnect()
			m:Destroy()
		else
			avancer(base * CF(0, 5, 2 - t * 150), t)
		end
	end)
end

---------------------------------------------------------------- l'œuf : il grossit selon la taille de la créature
local function construireOeuf(parent: Instance, b)
	local p = { parent = parent, origine = CFrame.identity, pieces = {} }
	local clair = b.plante2:Lerp(BLANC, 0.45)
	-- étages de blocs : un œuf en cubes, avec une bande et des taches de la couleur du biome
	for i, l in { 1.7, 2.5, 3.0, 3.2, 3.1, 2.7, 2.0, 1.1 } do
		local y = (i - 0.5) * 0.54
		local c = if i == 4 then b.plante else clair:Lerp(BLANC, i * 0.05)
		Bestiaire.piece(p, V(l, 0.54, l * 0.72), CF(0, y, 0), c, "bloc") -- deux blocs croisés : les coins sont coupés
		Bestiaire.piece(p, V(l * 0.72, 0.54, l), CF(0, y, 0), c, "bloc")
	end
	for i = 0, 3 do
		local face = A(0, i * math.pi / 2, 0)
		Bestiaire.piece(p, V(0.55, 0.55, 0.12), face * CF(-0.45, 2.95, 1.36), b.plante, "bloc")
		Bestiaire.piece(p, V(0.4, 0.4, 0.12), face * CF(0.5, 3.2, 1.2), b.plante, "bloc")
		Bestiaire.piece(p, V(0.5, 0.5, 0.12), face * CF(0.42, 1.0, 1.28), b.plante, "bloc")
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
local enCours: { arreter: () -> () }? = nil

local function onDoux(u: number): number
	return 1 - (1 - math.clamp(u, 0, 1)) ^ 1.7
end

function Voyage.duree(biome: number): number
	return 2.1 + 0.42 * biome
end

-- d : message « Onde » du serveur. base : torii. couleur : celle de l'attaque. fini : appelé à la fin.
function Voyage.jouer(d, base: CFrame, couleur: Color3, fini: () -> ())
	Voyage.arreter()
	local biome = Biomes.liste[d.biome]
	local fiche = Biomes.parId[d.creature.id]
	local rarete = Creatures.raretes[fiche.rarete]
	local fin = Monde.profondeur(d.biome, d.avancee)
	local duree = Voyage.duree(d.biome)
	local scene = creer("Model", { Name = "Voyage" }, workspace)
	local avancerOnde = construireOnde(scene, couleur, 1 + d.biome * 0.04)
	local sillon = -2

	bandes.Visible, fBiome.Visible, fDes.Visible = true, true, true
	tBiome.Text = ""
	fSuite.Visible = true
	tSuite.Text = "CLIQUE POUR PASSER"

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
	if d.parfait then
		table.insert(bonus, { duree * 0.89, Config.PARFAIT_CHANCE, "PARFAITISSIMO x" .. Config.PARFAIT_CHANCE })
	end
	if d.etoiles then
		table.insert(bonus, { duree * 0.95, Config.EVENEMENT_CHANCE, "ÉTOILES x" .. Config.EVENEMENT_CHANCE })
	end

	local t, phase, vu, dernierDe, derniereTrace = 0, "vol", -1, 0, 0
	local passer, clics = false, nil
	local poserOeuf, etape = nil, 0
	local rayons, bete, coups, parle = nil, nil, 0, false
	local arrivee = Monde.point(0, 0, fin)
	local tOuvert = 0

	local function terminer()
		Voyage.arreter()
		fini()
	end
	enCours = {
		arreter = function()
			clics:Disconnect()
			scene:Destroy()
			Monde.passage(nil)
			for _, f in { bandes, fBiome, fDes, fOeuf, fCarte, fReplique, fSuite } do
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

	local function eclore()
		phase, tOuvert = "carte", t
		scene:ClearAllChildren()
		fOeuf.Visible, fDes.Visible, fBiome.Visible = false, false, false
		local m = creer("Model", { Name = "Creature" }, scene)
		local pieces, places = Bestiaire.construire(d.creature, arrivee, m)
		creer("Highlight", { FillTransparency = 1, OutlineColor = K.noir, DepthMode = Enum.HighlightDepthMode.Occluded }, m)
		local haut, large = Bestiaire.mesure(places, pieces)
		bete = { pieces = pieces, places = places, cadres = {}, haut = haut, rayon = math.max(haut * 0.62, large * 0.9, 2) }
		rayons = {}
		for i = 1, 16 do
			local r = creer("Part", { Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false, Material = Enum.Material.Neon, Transparency = 0.55, Color = if i % 2 == 0 then rarete.couleur else rarete.couleur:Lerp(BLANC, 0.6), Size = V(bete.rayon * 0.5, bete.rayon * 5, 0.1) }, scene)
			creer("SpecialMesh", { MeshType = Enum.MeshType.Sphere }, r)
			rayons[i] = r
		end
		local centre = arrivee * CF(0, haut * 0.5, 0)
		Effets.particules("confettis", 40, centre, rarete.couleur)
		Effets.particules("paillettes", 30, centre, K.jaune)
		Effets.onde(centre, 1, bete.rayon * 5, rarete.couleur, 0.6)
		Effets.secouer(0.5 + fiche.rarete * 0.25)
		Sons.revelation(fiche.rarete)
		local taille = Creatures.tailles[d.creature.taille].nom
		tNouvelle.Visible = d.nouvelle
		tNom.Text = Economie.majuscules(Creatures.nom(d.creature))
		tNom.TextColor3 = rarete.couleur
		tRarete.Text = rarete.nom .. (if taille ~= "" then "  •  " .. taille else "") .. `  •  1 SUR {Economie.format(Creatures.odds(d.creature))}`
		tRevenu.Text = `+${Economie.format(Creatures.revenu(d.creature))}/s`
		fCarte.Visible = true
		arcNom.Enabled = fiche.rarete == 5 or d.creature.teinte == 4
		tNom.MaxVisibleGraphemes = 0 -- le nom s'écrit pendant que la créature le dit
		surgir(tNom)
		Sons.parler(tNom.Text, 1.9 - haut * 0.09)
		tSuite.Text = "CLIQUE POUR CONTINUER"
		Interface.envoler("+$" .. Economie.format(d.prime), K.argent, 0.5, 0.4, "argent")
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
			surgir(tBiome)
			Sons.jouer("souffle", 0.8 + ici * 0.06, 0.7)
			Effets.secouer(0.35)
		end
		local cf = Monde.point(0, 5.4, z)
		avancerOnde(cf, t)
		while sillon < z - 6 do
			sillon += 8
			eventrer(scene, Monde.point(0, if ici == 0 then -0.5 else 0, sillon), couleur, sol, 0.8 + d.precision * 0.6)
		end
		Monde.passage(cf.Position)
		if t - derniereTrace > 0.09 then -- terre soulevée et anneaux laissés derrière
			derniereTrace = t
			for _, x in { -10, 10 } do
				Effets.nuages((cf * CF(x, -4.4, 4)).Position, base.LookVector * -8, 2, if x < 0 then sol.sol2 else sol.plante2, 1.3)
			end
		end
		if t - dernierDe > 0.06 then
			dernierDe = t
			for _, q in des do
				if not q.fait then
					q.montrer(math.random(1, 6))
					q.cadre.Rotation = math.random(-14, 14)
				end
			end
		end
		for _, q in des do
			if not q.fait and t >= q.arret then
				q.cadre.Rotation = 0
				stopperDe(q)
			end
		end
		while bonus[1] and t >= bonus[1][1] do
			chance *= bonus[1][2]
			montrerChance(chance, bonus[1][3])
			surgir(tChance)
			table.remove(bonus, 1)
		end
		-- la caméra part de derrière le joueur, passe sur le côté, puis revient dans l'axe
		local cote = math.sin(math.min(1, t / duree) * math.pi) * (if d.biome % 2 == 0 then 17 else -17)
		cote *= 0.55 + 0.45 * math.clamp((z - Config.DEPART_COULOIR + 30) / 40, 0, 1) -- dans la rue, on reste entre les maisons
		local recul = 34 - math.abs(cote) * 0.5
		local vue = CFrame.lookAt(Monde.point(cote, 11 - math.abs(cote) * 0.12, z - recul).Position, Monde.point(0, 5, z + 9).Position)
		if t < 0.6 then -- d'abord de face : le poing de lumière fonce sur nous
			return CFrame.lookAt(Monde.point(6, 3, z + 21 - t * 8).Position, Monde.point(0, 5.4, z).Position) * A(0, 0, 0.12), 66
		end
		return vue, 84 - 14 * u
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
				Effets.etoile(cf.Position, base.LookVector * -1, 0.1, couleur)
				Effets.nuages((arrivee * CF(0, 1, 0)).Position, Vector3.zero, 10, biome.sol, 0.45)
				Effets.secouer(1)
				Sons.jouer("explosion", 1.2, 0.6)
				poserOeuf = construireOeuf(scene, biome)
				creer("Highlight", { FillTransparency = 1, OutlineColor = K.noir, DepthMode = Enum.HighlightDepthMode.Occluded }, scene)
				fBiome.Visible, fOeuf.Visible = false, true
				return cf, champ
			end
			return vol()
		elseif phase == "oeuf" then
			-- une étape par taille : l'œuf grossit d'un cran à chaque fois
			local nb = d.creature.taille
			local voulu = math.min(nb, 1 + math.floor(math.max(0, t - 0.45) / 0.5))
			if voulu ~= etape then
				etape = voulu
				tOeuf.Text = if etape == 1 then `{rarete.nom} : {Economie.pourcent(Creatures.taux(Creatures.raretes, d.chance)[fiche.rarete])}` else Creatures.tailles[etape].nom .. " !"
				tOeuf.TextColor3 = if etape == 1 then rarete.couleur else K.jaune
				surgir(tOeuf)
				Sons.jouer("tic", 0.8 + etape * 0.25)
				Effets.secouer(0.15 * etape)
			end
			local e = Creatures.tailles[etape].echelle * math.min(1, t / 0.2)
			local fini2 = 0.45 + 0.5 * nb
			local agite = math.sin(t * 34) * (0.04 + 0.16 * math.clamp(t / fini2, 0, 1))
			poserOeuf(arrivee * CF(0, math.abs(math.sin(t * 9)) * 0.35, 0) * A(0, 0, agite), math.max(0.05, e))
			local r = 6 + 5 * Creatures.tailles[etape].echelle
			local cf = CFrame.lookAt((arrivee * CF(-r * 0.35, r * 0.35 + 1.5, r)).Position, (arrivee * CF(0, 2 * e, 0)).Position)
			if t >= fini2 or passer then
				passer = false
				eclore()
			end
			return cf, 60
		end
		-- révélation : la créature bondit et tourne, rayons derrière elle
		local s = t - tOuvert
		local angle = -0.45 + s * 0.12
		local r = bete.rayon * 4.3
		local milieu = arrivee * CF(0, bete.haut * 0.3, 0)
		local vue = CFrame.lookAt((milieu * CF(math.sin(angle) * r, bete.haut * 0.35, math.cos(angle) * r)).Position, milieu.Position)
		-- zooms secs sur la tête, un de plus par rareté, puis la caméra recule
		local nb = math.min(4, fiche.rarete)
		local cran = math.clamp(math.floor((s - 0.25) / 0.17) + 1, 0, nb)
		if cran > coups then
			coups = cran
			Sons.jouer("grave", 0.8 + cran * 0.2, 0.8)
			Effets.secouer(0.12 + cran * 0.08)
		end
		local retour = math.clamp((s - 0.55 - nb * 0.17) / 0.35, 0, 1)
		local serre = cran * (1 - retour * retour * (3 - 2 * retour))
		vue *= A(serre * 0.022, 0, if cran % 2 == 0 then serre * 0.02 else serre * -0.02)
		tNom.MaxVisibleGraphemes = if s > 1 then -1 else math.floor(s * 26)
		arcNom.Rotation = s * 90 % 360
		if not parle and s > 1.25 + nb * 0.1 then
			parle = true
			tReplique.Text = Repliques[d.creature.id]
			fReplique.Visible = true
			surgir(bulle)
			Sons.parler(tReplique.Text, 1.7 - bete.haut * 0.08)
		end
		local cf = arrivee * CF(0, math.max(0, 1 - s * 3) * bete.haut * 0.5, 0) * A(0, math.pi + 0.25, 0) * (if s < 1.4 then CFrame.identity else Bestiaire.danse(d.creature.id, s - 1.4))
		for i, l in bete.places do
			bete.cadres[i] = cf * l
		end
		workspace:BulkMoveTo(bete.pieces, bete.cadres, Enum.BulkMoveMode.FireCFrameChanged)
		local fond = CFrame.lookAt((milieu * CF(0, bete.haut * 0.14, 0)).Position, vue.Position) * CF(0, 0, bete.rayon * 1.6)
		for i, q in rayons do
			if fiche.rarete == 5 then
				q.Color = Color3.fromHSV((i / #rayons + s * 0.4) % 1, 0.85, 0.95)
			end
			q.CFrame = fond * A(0, 0, i / #rayons * math.pi * 2 + s * 0.5) * CF(0, bete.rayon * 2.6, 0)
		end
		if s < 0.35 then
			passer = false
		elseif passer or s > 9 then
			task.defer(terminer)
			passer = false
		end
		return vue, 50 - serre * 7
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
