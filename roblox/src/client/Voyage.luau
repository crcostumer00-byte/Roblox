-- L'onde de choc traverse la ville puis les biomes : poing géant et sa traînée, dés de chance, nom des biomes, puis l'œuf et la créature.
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
local Lumiere = require(script.Parent.Lumiere)
local Maillages = require(script.Parent.Maillages)
local Monde = require(script.Parent.Monde)
local Revelation = require(script.Parent.Revelation)
local Scene = require(script.Parent.Scene)
local Musique = require(script.Parent.Musique)
local Sons = require(script.Parent.Sons)
local K = Interface.COULEURS
local creer, texte = Interface.creer, Interface.texte
local px, part = UDim2.fromOffset, UDim2.fromScale
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local BLANC = Color3.new(1, 1, 1)
local HAUT = A(-math.pi / 2, 0, 0) -- une gerbe vers le ciel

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

local ARC = Interface.DEGRADE_ARC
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
local fondChance = Interface.cadre({ Size = part(1, 1), BackgroundColor3 = K.fond2 }, fChance, 11, 4)
Interface.lisere(fondChance, 290, 126, 16, 3)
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
	e.Scale = 0.9
	TweenService:Create(e, TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = 1 }):Play()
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
	Sons.verdict(v)
	fVerdict.Visible = true
	surgir(tVerdict)
	task.delay(1, function()
		fVerdict.Visible = false
	end)
end

---------------------------------------------------------------- l'onde de choc
-- Un vrai poing géant et sa traînée, rien d'autre. Il naît petit en vrillant, comme un vrai direct, puis file droit.
-- style (facultatif, voir Cosmetiques) ; vitrine : vrai dans une fenêtre 3D de l'interface, sans traînée ; peau : celle du joueur local par défaut.
local TRAINEE = 15
local function construireOnde(parent: Instance, couleur: Color3, e: number, style, vitrine: boolean?, peau: Color3?)
	local poser = Energie.geant(parent, couleur, peau or Energie.peau(Players.LocalPlayer), style, if vitrine then -1 else TRAINEE)
	return function(cf: CFrame, t: number)
		local ouvre = Bestiaire.doux(t / 0.5)
		poser(cf * A(0, 0, -1.3 * (1 - ouvre) + math.sin(t * 1.7) * 0.05), e * (0.35 + 0.65 * ouvre), t)
	end
end
Voyage.onde = construireOnde

-- L'onde d'un autre joueur : on la voit seulement partir sous son torii.
function Voyage.depart(base: CFrame, couleur: Color3, style, peau: Color3?)
	local m = creer("Model", { Name = "Onde" }, workspace)
	local avancer = construireOnde(m, couleur, 1.3, style, false, peau)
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

---------------------------------------------------------------- le voyage
local GRAND = 2.1 -- taille de l'onde, à la mesure des biomes
local enCours: { arreter: () -> () }? = nil

-- Le vol n'est jamais à vitesse constante : il s'arrache, file, puis retient son souffle juste avant l'impact.
local COURSE = { [0] = 0 }
do
	local somme = 0
	for i = 1, 100 do
		local x = (i - 0.5) / 100
		somme += (0.2 + 0.8 * Bestiaire.doux(x / 0.2)) * (1 - 0.62 * Bestiaire.doux((x - 0.8) / 0.2))
		COURSE[i] = somme
	end
	for i = 1, 100 do
		COURSE[i] /= somme
	end
end
local function course(u: number): number
	local x = math.clamp(u, 0, 1) * 100
	local i = math.min(99, math.floor(x))
	return COURSE[i] + (COURSE[i + 1] - COURSE[i]) * (x - i)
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
	local poserOeuf: any, teindreOeuf: any, etape, tCran = nil, nil, 0, 0
	local rang, vRang = 0, 0 -- cran affiché : il glisse d'une rareté à la suivante
	local crans: { { nom: string, part: string, couleur: Color3, e: number } } = {}
	local eclairer: any = nil
	local colonne: any, sortie: any, eclosion: any = nil, nil, nil -- faisceau de l'œuf ; caméra du plan d'avant ; coquille qui s'ouvre
	local cote, pente = 0, 0 -- balancement du vol, suivi avec retard par la caméra
	local rare: any = nil -- animation d'une créature très rare
	local estrade: CFrame, bete: any, parle = arrivee, nil, false
	local prochainEclat = 99
	local tOuvert = 0
	local reveil: any, conclure: any = nil, nil -- réveil d'un monstre géant
	Bestiaire.pret(gagnee.id) -- un monstre pas encore sculpté passe devant les autres pendant le vol
	if seconde then
		Bestiaire.pret(seconde.id)
	end

	-- le son du voyage : la traînée gronde, les tambours battent, et les voix se préparent
	local trainee = Sons.trainee()
	Musique.mettre("voyage")
	local paroles = {}
	for _, c in { gagnee, seconde } do
		local geant = Bestiaire.geant(c.id)
		for i, q in { Creatures.nom(c), Repliques[c.id] } do
			table.insert(paroles, q)
			Sons.preparer(q, geant, i == 2)
		end
	end
	local presse1, tombes = false, 0

	local function terminer()
		Voyage.arreter()
		fini()
	end
	enCours = {
		arreter = function()
			clics:Disconnect()
			scene:Destroy()
			Monde.passage(nil)
			Monde.scene(nil)
			Effets.vitesse(0)
			Lumiere.vedette(0)
			Revelation.finir()
			trainee.finir(0.3)
			for _, q in paroles do
				Sons.oublier(q)
			end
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
		Sons.jouer("tic", 1.2, 1.4)
		Sons.jouer("note", Sons.gamme(tombes), 0.8)
		tombes += 1
	end

	-- Le modèle de la créature gagnée, posé sur lieu.
	local function naitre(lieu: CFrame)
		local m = creer("Model", { Name = "Creature" }, scene)
		local pieces, places = Bestiaire.construire(gagnee, lieu, m)
		local haut, large = Bestiaire.mesure(places, pieces)
		local s = Bestiaire.squelette(places)
		if s then
			s.vedette = true -- animé à chaque image, même quand la caméra recule
		end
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
		Lumiere.vedette(0) -- le réveil a sa propre pénombre
		estrade = Revelation.lieu(fiche.rarete, arrivee)
		naitre(estrade)
		Monde.scene(arrivee.Position, 110)
		reveil, conclure = Revelation.reveiller(fiche.rarete, scene, estrade, gagnee.id, bete)
	end

	local devoile, silhouette, poserSocle, poserRayons = 0, nil :: any, nil :: any, nil :: any
	local devoiler: any = nil
	local function eclore()
		phase, tOuvert = "carte", t
		if fiche.rarete >= 4 then
			Musique.baisser(0.5, 1)
		else
			Musique.mettre(nil, 0.5) -- la petite mélodie de la créature passe toute seule
		end
		parle, prochainEclat = false, 0.6
		fOeuf.Visible, fBiome.Visible, fChance.Visible = false, false, false
		silhouette, poserSocle, eclosion, devoiler = nil, nil, nil, nil
		if conclure then
			conclure()
			conclure = nil
		else
			Revelation.finir()
			estrade = arrivee
			naitre(arrivee * CF(0, -60, 0))
			if bete.monstre then
				scene:ClearAllChildren()
				naitre(arrivee)
				EffetsMonstres.allumer(bete, gagnee.id, 3)
			end
		end
		local haut = bete.haut
		local centre = estrade * CF(0, haut * 0.5, 0)
		local r = bete.rayon * 1.25
		devoile = if bete.monstre then 0 else 0.9
		if not bete.monstre then
			-- la coquille éclate, la créature sort du socle en ombre chinoise, puis ses couleurs arrivent d'un coup
			eclosion = { e = Creatures.tailles[gagnee.taille].echelle }
			estrade = arrivee * CF(0, r * 0.17, 0)
			poserSocle = Scene.socle(scene, rarete.couleur)
			silhouette = Scene.silhouette(bete.modele, rarete.couleur)
			poserRayons = Scene.rayons(scene, 14, rarete.couleur)
			Lumiere.vedette(0.85)
			Effets.sol = arrivee.Position.Y
			Effets.onde(arrivee * CF(0, 0.5, 0) * A(math.pi / 2, 0, 0), 1, r * 2.4, rarete.couleur, 0.6)
			for i = 1, 14 do -- des morceaux de coquille, avec leur poids
				local a = i * 2.4
				Effets.particules("briques", 1, arrivee * CF(0, 2.6 * eclosion.e, 0) * A(0, a, 0) * A(-0.7, 0, 0), if i % 3 == 0 then rarete.couleur else biome.plante2:Lerp(BLANC, 0.55), arrivee.Position.Y)
			end
			Sons.eclore()
			devoiler = function()
				Lumiere.vedette(0.42)
				Effets.onde(centre * A(math.pi / 2, 0, 0) * CF(0, 0, haut * 0.3), r * 0.4, r * 2.8, rarete.couleur, 0.55)
				Effets.particules("confettis", 30, centre * CF(0, haut * 0.3, 0), rarete.couleur, arrivee.Position.Y)
				Effets.eclat(centre.Position, bete.rayon * 1.5, rarete.couleur, 0.7)
			end
		end
		local taille = Creatures.tailles[gagnee.taille].nom
		tNom.Text = Economie.majuscules(Creatures.nom(gagnee))
		tNom.TextColor3 = rarete.couleur
		tRarete.Text = rarete.nom .. (if taille ~= "" then "  •  " .. taille else "")
		tRarete.TextColor3 = rarete.couleur:Lerp(BLANC, 0.35)
		local odds = Creatures.odds(gagnee)
		tOdds.Text = if odds > 1.05 then `1 SUR {Economie.format(odds)}` else "TRÈS COURANT"
		tRevenu.Text = `+${Economie.format(Creatures.revenu(gagnee))}/s`
		tRevenu.Visible, fNouvelle.Visible = false, false
		arcNom.Enabled = fiche.rarete == 5 or gagnee.teinte == 4
		tNom.MaxVisibleGraphemes = 0 -- le nom s'écrit pendant que la créature le dit
		tSuite.Text = "CLIQUE POUR CONTINUER"
		if seconde then
			tSuite.Text = "CLIQUE POUR OUVRIR LE SECOND ŒUF"
		end
		local couleurs = devoiler
		devoiler = function() -- tout arrive ensemble : couleurs, son, nom et argent
			if couleurs then
				couleurs()
			end
			Sons.revelation(fiche.rarete)
			surgir(tNom)
			if bete.monstre then
				Sons.rugir(haut, 0.8)
			end
			task.delay(0.35, function()
				if phase == "carte" then
					Sons.dire(Creatures.nom(gagnee), if bete.monstre then 0.7 else 1.9 - haut * 0.09)
				end
			end)
			Interface.envoler("+$" .. Economie.format(d.prime), K.argent, 0.5, 0.7, "argent")
		end
	end

	-- Un cran par rareté franchie, puis un par taille : la couleur, le nom et le taux montent ensemble.
	local function pondre()
		poserOeuf, teindreOeuf = Scene.oeuf(scene, biome.plante2:Lerp(BLANC, 0.62), Creatures.raretes[1].couleur)
		colonne = Effets.faisceau(scene, arrivee, 90, Creatures.raretes[1].couleur)
		crans, etape, tCran, presse1 = {}, 0, 0, false
		task.delay(0.1, Sons.jouer, "sifflet", 1.1)
		task.delay(1, Sons.jouer, "boing", 0.85)
		rang, vRang = 1, 0
		eclairer = Scene.projecteurs(scene, Creatures.raretes[fiche.rarete].couleur)
		local taux2 = Creatures.taux(Creatures.raretes, d.chance)
		for i = 1, fiche.rarete do
			local q = Creatures.raretes[i]
			table.insert(crans, { nom = q.nom, part = Economie.pourcent(taux2[i]), couleur = q.couleur, e = 0.62 + 0.38 * i / fiche.rarete })
		end
		for i = 2, gagnee.taille do
			table.insert(crans, { nom = Creatures.tailles[i].nom .. " !", part = crans[fiche.rarete].part, couleur = rarete.couleur, e = Creatures.tailles[i].echelle })
		end
		fBiome.Visible, fDes.Visible, fOeuf.Visible = false, false, false
	end

	local flanc = nil :: number?
	local function vol(dt: number): (CFrame, number)
		local x = math.clamp(t / duree, 0, 1)
		local u = course(x)
		local vite = math.clamp((course(x + 0.01) - course(x - 0.01)) / 0.022, 0, 1.2) -- 1 : pleine vitesse
		local z = -4 + (fin + 4) * u
		local ici = if z < Config.DEPART_COULOIR then 0 else Monde.numero(z)
		local sol = Biomes.liste[math.max(ici, 1)]
		if ici ~= vu then
			vu = ici
			Lumiere.monde(ici)
			tBiome.Text = if ici == 0 then "VILLAGGIO DEL PUGNO" else Economie.majuscules(sol.nom)
			tBiome.TextColor3 = if ici == 0 then K.jaune else sol.sol:Lerp(BLANC, 0.5)
			tPuce.Text = tBiome.Text
			puce.BackgroundColor3 = if ici == 0 then K.orange else Frise.vive(sol.sol)
			carreOeuf.BackgroundColor3 = puce.BackgroundColor3
			surgir(tBiome)
			Sons.monde(ici)
		end
		-- frise et distance : la rue compte comme le départ du premier monde
		local place = math.clamp((z - Config.DEPART_COULOIR) / (Monde.profondeur(2, 0) - Monde.profondeur(1, 0)), 0, #Biomes.liste)
		for i = 1, #Biomes.liste do
			taux[i] = math.clamp(place - i + 1, 0, 1)
		end
		poserFrise(taux, place)
		tDistance.Text = `{math.floor(math.max(0, z + 4))} m`
		-- trajectoire : il file bas dans l'avenue, monte en serpentant au-dessus des mondes, puis plonge
		local libre = math.clamp((z - Config.DEPART_COULOIR + 40) / 120, 0, 1)
		local plonge = Bestiaire.doux((x - 0.86) / 0.14)
		local function lieu(q: number): Vector3
			local s = course(q)
			local l = math.clamp((-4 + (fin + 4) * s - Config.DEPART_COULOIR + 40) / 120, 0, 1)
			local p = Bestiaire.doux((q - 0.86) / 0.14)
			return Vector3.new(math.sin(q * duree * 1.5) * 8 * l * (1 - p), 5.4 * GRAND + 9 * math.sin(math.min(1, q / 0.9) * math.pi) * l - 8 * p, -4 + (fin + 4) * s)
		end
		local la, plus = lieu(x), lieu(math.min(1, x + 0.012))
		if x > 0.985 then
			local moins = lieu(x - 0.012)
			plus = la + (la - moins)
		end
		local cf = CFrame.lookAt(Monde.point(la.X, la.Y, la.Z).Position, Monde.point(plus.X, plus.Y, plus.Z + 0.01).Position)
		local tournant = math.cos(x * duree * 1.5) * libre * (1 - plonge)
		avancerOnde(cf * A(0, 0, -0.42 * tournant), t)
		trainee.suivre(vite, tournant, plonge)
		Monde.passage(cf.Position)
		Effets.vitesse(math.clamp((vite - 0.55) * 1.7, 0, 1) * (1 - plonge))
		if t - derniereTrace > 0.24 and la.Y < 16 then -- la poussière se soulève quand il rase le sol
			derniereTrace = t
			for _, w in { -9, 9 } do
				Effets.nuages(Monde.point(la.X + w, 0.8, la.Z - 6).Position, base.LookVector * -8, 1, sol.sol2, 1.5)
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
			Sons.jouer("magie", 1 + 0.08 * tombes, 0.8)
			surgir(tChance)
			table.remove(bonus, 1)
		end
		-- La caméra : devant lui au départ, elle le laisse passer et se cale derrière, du côté du pouce ; elle suit ses virages avec
		-- retard, s'éloigne quand il accélère, puis se resserre au ras du sol pour la plongée.
		local suit = 1 - math.exp(-dt * 5)
		cote += (la.X - cote) * suit
		pente += ((la.Y - 5.4 * GRAND) - pente) * suit
		if not flanc then -- elle part du côté où était la caméra du coup : jamais de demi-tour
			local ici = workspace.CurrentCamera.CFrame.Position
			flanc = if (Monde.point(-20, 5, la.Z).Position - ici).Magnitude <= (Monde.point(20, 5, la.Z).Position - ici).Magnitude then 1 else -1
		end
		local depart = Bestiaire.doux(x * duree / (if flanc == 1 then 0.95 else 1.25))
		local angle = 2.1 * flanc * (1 - depart) + (0.6 + 0.12 * math.sin(t * 0.8)) * depart
		angle *= 0.4 + 0.6 * math.max(libre, 1 - depart) -- entre les arbres de l'avenue, elle reste dans l'axe
		local leve = if flanc == 1 then 0 else math.sin(depart * math.pi) -- elle passe par-dessus et derrière lui
		local loin = 24 + 11 * depart * math.min(1, vite) + 2 * plonge + 3 * leve
		local vue = CFrame.lookAt(
			Monde.point(cote * 0.75 - math.sin(angle) * loin, math.max(4.5, 5.4 * GRAND + pente * 0.8 + 9.5 * depart - 3 * (1 - depart) - 1 * plonge + 6 * leve), la.Z - math.cos(angle) * loin).Position,
			Monde.point(cote * 0.85 + (la.X - cote) * 0.5, la.Y + 0.8 - 1.5 * plonge, la.Z + 9 * depart * (1 - plonge)).Position
		)
		return vue * A(0, 0, 0.05 * tournant), 58 + 22 * depart * math.min(1, vite) - 8 * plonge
	end

	local repere = false
	local function plan(dt: number): (CFrame, number)
		t += dt
		if phase == "vol" then
			if passer and t > 0.5 or t >= duree then
				t = math.max(t, duree)
				local cf, champ = vol(dt)
				passer = false
				phase, t = "oeuf", 0
				sortie = { cf = cf, champ = champ, t = 0, duree = 1.05 }
				scene:ClearAllChildren()
				Monde.passage(nil)
				Effets.vitesse(0)
				Lumiere.vedette(0.4)
				Monde.scene(arrivee.Position, 44)
				-- l'impact : le sol se soulève en couronne, les briques volent et retombent
				Effets.sol = arrivee.Position.Y
				Effets.solSouleve(arrivee, 9, biome.sol, false, 1.4)
				Effets.onde(arrivee * CF(0, 0.6, 0) * A(math.pi / 2, 0, 0), 2, 26, couleur, 0.6)
				Effets.nuages((arrivee * CF(0, 1, 0)).Position, Vector3.zero, 12, biome.sol, 1.7)
				Effets.particules("briques", 16, arrivee * CF(0, 1.5, 0) * HAUT, biome.sol2, arrivee.Position.Y)
				Effets.particules("cailloux", 10, arrivee * CF(0, 1, 0) * HAUT, biome.sol, arrivee.Position.Y)
				Effets.secouer(0.6)
				Effets.pousser(5)
				trainee.finir(0.2)
				Musique.baisser(0.5, 0.5)
				Sons.jouer("explosion", 0.95)
				Sons.jouer("grave", 0.9)
				Sons.jouer("eboulis", 1, 1.1)
				Sons.jouer("gravats", 1)
				pondre()
				return cf, champ
			end
			return vol(dt)
		elseif phase == "oeuf" then
			-- l'œuf jaillit du cratère, retombe, puis flotte : sa taille et sa couleur glissent d'une rareté à la suivante, sans marche
			local POSE, PAS = 1, 0.62
			local voulu = math.clamp(math.floor((t - POSE - 0.25) / PAS) + 1, 0, #crans)
			if voulu ~= etape then
				etape, tCran = voulu, t
				local q = crans[etape]
				local haut = etape / #crans
				fOeuf.Visible = true
				tOeuf.Text, tSur.Text, tOeuf.TextColor3 = q.nom, q.part, q.couleur
				surgir(tOeuf)
				Effets.onde(arrivee * CF(0, 0.5, 0) * A(math.pi / 2, 0, 0), 1.5, 10 + 5 * haut, q.couleur, 0.8)
				Effets.particules("briques", 2 + etape, arrivee * CF(0, 1, 0) * HAUT, q.couleur, arrivee.Position.Y)
				Lumiere.vedette(0.4 + 0.4 * haut)
				Sons.cran(etape, #crans)
			end
			rang, vRang = Effets.suivre(rang, vRang, math.max(1, etape), 8.5, math.min(dt, 0.05))
			local bas = math.clamp(math.floor(rang), 1, math.max(1, #crans - 1))
			local q, suivant, part = crans[bas], crans[math.min(bas + 1, #crans)], math.clamp(rang - bas, 0, 1)
			local couleur1 = q.couleur:Lerp(suivant.couleur, part)
			local e = q.e + (suivant.e - q.e) * part
			teindreOeuf(couleur1)
			local fini2 = POSE + 0.25 + PAS * #crans + 0.7
			local s, pose = t - tCran, t - POSE
			local y, etire = 0, 1
			if pose < 0 then -- saut en cloche, un peu étiré
				local v = math.clamp((t - 0.12) / (POSE - 0.12), 0, 1)
				y = 4 * 8 * v * (1 - v) - 5 * (1 - Bestiaire.doux(v * 5))
				etire = 1 + 0.12 * v
				e *= 0.5 + 0.5 * Bestiaire.doux(v * 1.5)
			else -- il s'écrase, se redresse et s'élève
				etire = 1 + math.exp(-pose * 6) * (0.12 * math.cos(pose * 11) - 0.2 * math.sin(pose * 11))
				y = Bestiaire.doux((pose - 0.1) / 1) * (0.9 + 0.22 * math.sin(pose * 2.2)) * e
			end
			local battre = if etape > 0 then Effets.choc(s, 4) else 0
			etire += 0.07 * battre
			local presse = Bestiaire.doux((t - fini2 + 0.8) / 0.75) -- il se gonfle et frémit avant de s'ouvrir
			if presse > 0 and not presse1 then
				presse1 = true
				Sons.monter("aspire", 0.8, 1.2)
			end
			local tremble = math.sin(t * 15) * 0.035 * presse
			poserOeuf(arrivee * CF(0, y, 0) * A(0, t * 0.7, 0) * A(0, 0, tremble + 0.03 * math.sin(t * 2)), math.max(0.05, e * (1 + 0.1 * presse + 0.04 * battre)), etire)
			local montee = math.clamp((rang - 1) / math.max(1, #crans - 1), 0, 1) * Bestiaire.doux((pose - 0.1) / 0.6)
			eclairer(arrivee * CF(0, y + 2.2 * e, 0), 3 * e, 0.85 * Bestiaire.doux(t / 0.6))
			colonne(Bestiaire.doux((pose - 0.1) / 0.5) * (0.45 + 0.4 * montee + 0.15 * battre) + 0.25 * presse, (3 + 4 * montee) * e * (1 + 0.35 * battre + 0.3 * presse), couleur1)
			local r = 14 + 6.5 * e - 3 * presse
			local tour = 0.62 - 0.07 * t
			local cf = CFrame.lookAt((arrivee * CF(math.sin(tour) * r, 2.2 + r * 0.13, math.cos(tour) * r)).Position, (arrivee * CF(0, 2.5 * e + 0.6, 0)).Position)
			local champ = 56 - 3 * presse
			if t >= fini2 or passer and t > 0.4 then
				passer = false
				local final = crans[#crans].e
				if Revelation.duree(fiche.rarete) > 0 then -- très rare : une animation avant de voir la créature
					sortie = { cf = cf, champ = champ, t = 0, duree = 1.1 }
					phase, t = "rare", 0
					Musique.mettre(if fiche.rarete == 5 then "divino" else "legendario")
					fOeuf.Visible, fChance.Visible = false, false
					teindreOeuf(rarete.couleur)
					colonne(0, 1)
					Lumiere.vedette(0.6)
					rare = Revelation.commencer(fiche.rarete, scene, arrivee, poserOeuf, final, construireOnde, teindreOeuf)
				else
					sortie = { cf = cf, champ = champ, t = 0, duree = 1.1 }
					eclore()
				end
			end
			return cf, champ
		elseif phase == "rare" then
			local cf, champ = rare(t)
			if t < 0.5 then
				passer = false
			end
			local fini3 = t >= Revelation.duree(fiche.rarete)
			if not passer then -- la nuit tombe en fondu, le changement de scène ne se voit pas
				Revelation.nuit(Bestiaire.doux((t - Revelation.duree(fiche.rarete) + 0.4) / 0.4))
			end
			if (passer or fini3) and (Bestiaire.pret(gagnee.id) or t > Revelation.duree(fiche.rarete) + 6) then
				Revelation.voile(Color3.fromRGB(7, 5, 18), 1, 0.9) -- et se relève sur le monstre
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
				sortie = { cf = cf, champ = champ, t = 0, duree = 1.6 }
				eclore()
			end
			return cf, champ
		end
		-- révélation : ombre chinoise au ras du sol, puis les couleurs, et une lente poussée vers elle
		local s = t - tOuvert
		local vrai = s - devoile -- instant depuis que ses couleurs sont là
		if devoiler and vrai >= 0 then
			devoiler()
			devoiler = nil
		end
		local monstre = bete.monstre
		local angle = if monstre then 0.05 + 0.35 * math.sin(s * 0.16) else 0.52 - 0.3 * Bestiaire.doux(s / 6) - s * 0.012 -- le monstre fait face : la caméra ne passe jamais derrière lui
		local pousse = Bestiaire.doux(s / 3.4)
		local r = if monstre then math.min(math.max(bete.haut * 2.3, bete.large * 2.6), 104) else bete.rayon * (5.4 - 0.9 * pousse)
		local milieu = estrade * CF(0, bete.haut * (if monstre then 0.74 else 0.62), 0)
		local oeil = milieu * CF(math.sin(angle) * r, bete.haut * (if monstre then -0.3 else 0.3 * pousse - 0.24), math.cos(angle) * r)
		local vue = CFrame.lookAt(oeil.Position, milieu.Position)
		fCarte.Visible = vrai >= 0
		fSuite.Visible = vrai >= 0
		if vrai > 0.5 and not tRevenu.Visible then
			tRevenu.Visible, fNouvelle.Visible = true, inedite
		end
		if fiche.rarete == 3 and vrai > prochainEclat then -- pluie de confettis tant qu'on admire une EPICO
			prochainEclat = vrai + 1.6
			Effets.particules("confettis", 9, milieu * CF((math.random() - 0.5) * r, bete.haut * 0.6, 0) * A(-1.2, 0, 0), rarete.couleur, arrivee.Position.Y)
		end
		tNom.MaxVisibleGraphemes = if vrai > 1 then -1 else math.max(0, math.floor(vrai * 26))
		arcNom.Rotation = s * 20 % 360
		if not parle and vrai > 1.4 then
			parle = true
			tReplique.Text = Repliques[gagnee.id]
			fReplique.Visible = true
			surgir(bulle)
			Sons.dire(tReplique.Text, if monstre then 0.7 else 1.7 - bete.haut * 0.08)
		end
		if eclosion then -- la moitié haute saute en tournant, celle du bas s'enfonce avec le socle qui se lève
			local e = eclosion.e
			if s < 1.1 then
				local fond = Bestiaire.doux((s - 0.12) / 0.5)
				local saut = arrivee * CF(1.5 * s * e, 15 * s - 13 * s * s, -9 * s) * A(-4.2 * s, 0, -2.6 * s)
				poserOeuf(arrivee * CF(0, -3 * e * fond, 0), e * 1.08 * (1 - 0.35 * fond), 1, saut)
				colonne((1 - Bestiaire.doux(s / 0.9)) * 1, 8 * e * (1 + s), rarete.couleur)
			else
				eclosion = nil
				poserOeuf(CF(0, -400, 0), 0.05, 1)
				colonne(0, 1)
			end
		end
		-- elle jaillit du socle, se pose en douceur, puis se met à danser
		if monstre then
			Bestiaire.poser(bete, estrade * A(0, math.pi + 0.25, 0), 1)
		else
			local plein = bete.rayon * 1.25
			local leve = Effets.arrivee(s - 0.1, 8) -- le socle monte en ressort
			poserSocle(arrivee * CF(0, plein * 0.17 * leve - 2 * (1 - math.min(1, leve * 4)), 0) * A(0, s * 0.25, 0), plein * math.max(0.05, leve))
			silhouette(1 - Bestiaire.doux(vrai / 0.6))
			local face = CFrame.lookAt(milieu.Position, oeil.Position) * A(0, math.pi, 0)
			poserRayons(face * CF(0, 0, -bete.rayon * 1.5), r * 0.72, Bestiaire.doux((s - 0.25) / 0.7) * (0.55 + 0.45 * Bestiaire.doux((vrai + 0.1) / 0.5)), s * 0.09)
			eclairer(estrade * CF(0, bete.haut * 0.55, 0), bete.rayon, 0.25 * (1 - Bestiaire.doux(s / 0.3)) + Bestiaire.doux(vrai / 0.6))
			local danse, etire = Bestiaire.danse(gagnee.id, math.max(0, vrai - 0.6), Creatures.tailles[gagnee.taille].echelle * Config.ECHELLE_CREATURES)
			local w = Bestiaire.doux((vrai - 0.6) / 1.3)
			-- elle monte d'un seul élan, s'étire avec la vitesse, puis respire quand ses couleurs arrivent
			local x, vx = Effets.arrivee(s - 0.18, 5.6)
			local forme = 1 + 0.05 * vx + 0.07 * Effets.choc(vrai, 3.5)
			Bestiaire.poser(bete, estrade * CF(0, -bete.haut * 1.25 * (1 - x), 0) * A(0, math.pi + 0.25, 0) * CFrame.identity:Lerp(danse, w), forme + (etire - 1) * w)
		end
		if vrai < 0.35 then
			if passer and vrai < 0 then
				tOuvert -= -vrai -- un clic pendant l'ombre la dévoile tout de suite
			end
			passer = false
		elseif passer or vrai > (if bete.monstre then 14 else 9) then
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
				Lumiere.vedette(0.4)
				pondre()
			else
				task.defer(terminer)
			end
		end
		return vue, 50 - 3 * pousse
	end
	Effets.cadrer(function(dt)
		local cf, champ = plan(dt)
		if sortie then -- glisse depuis le plan d'avant, sans coupe
			sortie.t += dt
			local v = Bestiaire.doux(sortie.t / sortie.duree)
			cf, champ = sortie.cf:Lerp(cf, v), sortie.champ + (champ - sortie.champ) * v
			if v >= 1 then
				sortie = nil
			end
		end
		if phase ~= "vol" then
			local but = if bete then (estrade * CF(0, bete.haut * 0.5, 0)).Position else (arrivee * CF(0, 3, 0)).Position
			Monde.degager(cf.Position, but)
		elseif not repere and t > duree * 0.6 then
			repere = true
			Monde.reperer(arrivee.Position)
		end
		return cf, champ
	end, 0.35)
end

function Voyage.arreter()
	if enCours then
		local e = enCours
		enCours = nil
		e.arreter()
	end
end

return Voyage
