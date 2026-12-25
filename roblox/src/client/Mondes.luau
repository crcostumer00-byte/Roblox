-- Barre du monde en cours (en haut), fenêtre « Mondes » (avancement, paliers, taux de drop) et annonces de palier.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Biomes = require(Partage.Biomes)
local Config = require(Partage.Config)
local Creatures = require(Partage.Creatures)
local Economie = require(Partage.Economie)
local Objets = require(Partage.Objets)
local Paliers = require(Partage.Paliers)
local Premium = require(Partage.Premium)
local Frise = require(script.Parent.Frise)
local Interface = require(script.Parent.Interface)
local Sons = require(script.Parent.Sons)
local K = Interface.COULEURS
local creer, cadre, texte = Interface.creer, Interface.cadre, Interface.texte
local px, part = UDim2.fromOffset, UDim2.fromScale
local GAUCHE, DROITE = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local moi = Players.LocalPlayer

local Mondes = {}

-- Barre remplie, avec une marque à chaque palier. Renvoie poser(pourcentage, couleur, durée).
local function jauge(props, parent, rayon: number): (Frame, (number, Color3, number?) -> ())
	props.BackgroundColor3 = K.noir
	local fond = cadre(props, parent, rayon, 3)
	local plein = cadre({ Name = "Plein", Size = part(0, 1), BackgroundColor3 = K.vert }, fond, rayon)
	Interface.degrade(plein, 220)
	local marques = {}
	for i, q in Paliers.liste do
		if q.a < 100 then
			marques[i] = cadre({ AnchorPoint = Vector2.new(0.5, 0.5), Position = part(q.a / 100, 1), Size = px(13, 13), Rotation = 45, BackgroundColor3 = K.gris, ZIndex = 3 }, fond, 2, 2)
		end
	end
	return fond, function(v: number, couleur: Color3, duree: number?)
		plein.BackgroundColor3 = couleur
		plein.Visible = v > 0
		local but = { Size = part(math.max(v / 100, 0.03), 1) }
		if duree then
			TweenService:Create(plein, TweenInfo.new(duree, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), but):Play()
		else
			plein.Size = but.Size
		end
		for i, m in marques do
			m.BackgroundColor3 = if v >= Paliers.liste[i].a then K.jaune else K.gris
		end
	end
end
local function couleurDe(m: number): Color3 -- lisible sur fond noir, sous un texte blanc
	return Frise.vive(Biomes.liste[m].sol):Lerp(K.vert, 0.2)
end

---------------------------------------------------------------- barre du haut
local bBarre = creer("TextButton", { Name = "BarreMonde", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = px(560, 68) }, Interface.jeu)
Interface.redimensionnable(bBarre, "pouce")
local _, poserBarre = jauge({ Size = px(560, 38) }, bBarre, 13)
local _, poserFrise = Frise.nouvelle({ Name = "Frise", Position = px(10, 47), Size = px(540, 18) }, bBarre)
local tMonde = texte({ Name = "Monde", Position = px(16, 7), Size = px(424, 24), Text = "", TextXAlignment = GAUCHE, ZIndex = 5 }, bBarre, 2.5)
local tPct = texte({ Name = "Pourcent", AnchorPoint = Vector2.new(1, 0), Position = px(546, 5), Size = px(100, 28), Text = "", TextXAlignment = DROITE, ZIndex = 5 }, bBarre, 3)
bBarre.Activated:Connect(function()
	Interface.ouvrir("Mondes")
end)

local function ecrireBarre(m: number?, v: number, duree: number?)
	local taux = {}
	for i = 1, #Biomes.liste do
		taux[i] = if not m or i < m then 1 elseif i == m then v / 100 else 0
	end
	poserFrise(taux, if m then m - 1 + v / 100 else #taux)
	if m then
		tMonde.Text = `MONDE {m}  •  {Economie.majuscules(Biomes.liste[m].nom)}`
		tPct.Text = v .. " %"
		poserBarre(v, couleurDe(m), duree)
	else
		tMonde.Text, tPct.Text = "TOUS LES MONDES SONT FINIS !", "100 %"
		poserBarre(100, K.jaune, duree)
	end
end

---------------------------------------------------------------- fenêtre
local fenetre = Interface.fenetre("Mondes", "Mondes et taux de drop", K.vert, 880, 542, { icone = "globe" })
local corps = fenetre.corps
local tTotal = texte({ Name = "Total", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -Interface.CROIX, 0, 19), Size = px(220, 24), Text = "", TextXAlignment = DROITE, ZIndex = 5 }, fenetre.tete, 2)
local choisi, suivi = 1, true -- suivi : la fenêtre montre le monde en cours

local liste = creer("ScrollingFrame", { Name = "ListeMondes", BackgroundTransparency = 1, BorderSizePixel = 0, Size = px(246, 462), CanvasSize = px(0, #Biomes.liste * 46), ScrollBarThickness = 8, ScrollBarImageColor3 = K.gris }, corps)
local lignes = {}
for i, b in Biomes.liste do
	local f = cadre({ Classe = "TextButton", Name = "Monde" .. i, Text = "", AutoButtonColor = true, Position = px(3, (i - 1) * 46 + 3), Size = px(228, 39), BackgroundColor3 = Frise.vive(b.sol):Lerp(K.noir, 0.12) }, liste, 9, 2.5)
	texte({ Position = px(9, 9), Size = px(148, 21), Text = `{i}. {b.nom}`, TextXAlignment = GAUCHE }, f, 2)
	lignes[i] = { pct = texte({ Position = px(166, 9), Size = px(54, 21), Text = "", TextXAlignment = DROITE }, f, 2), trait = f:FindFirstChildOfClass("UIStroke") }
	f.Activated:Connect(function()
		choisi, suivi = i, false
		Mondes.fenetre()
	end)
end

local droite = creer("Frame", { Name = "Detail", BackgroundTransparency = 1, Position = px(262, 0), Size = px(590, 462) }, corps)
local tTitre = texte({ Size = px(440, 32), Text = "", TextXAlignment = GAUCHE }, droite, 3)
local tDetail = texte({ AnchorPoint = Vector2.new(1, 0), Position = px(588, 2), Size = px(140, 30), Text = "", TextXAlignment = DROITE }, droite, 3)
local _, poserDetail = jauge({ Position = px(2, 38), Size = px(584, 24) }, droite, 9)
local cartes = {}
for i, q in Paliers.liste do
	local f = cadre({ Name = "Palier" .. i, Position = px(2 + (i - 1) * 148, 74), Size = px(140, 96), BackgroundColor3 = K.fond2 }, droite, 10, 3)
	cartes[i] = {
		cadre = f,
		titre = texte({ Position = px(6, 6), Size = px(128, 22), Text = "" }, f, 2),
		prime = texte({ Position = px(6, 34), Size = px(128, 26), Text = "" }, f, 2),
	}
	texte({ Position = px(6, 67), Size = px(128, 20), Text = `CHANCE +{Paliers.CHANCE * 100} %`, TextColor3 = K.jaune }, f, 2)
end

-- tableau des taux : une ligne par rareté, tir normal et tir parfait
texte({ Position = px(2, 182), Size = px(300, 26), Text = "TAUX DE DROP PAR ONDE", TextXAlignment = GAUCHE }, droite, 2.5)
texte({ Position = px(316, 186), Size = px(120, 20), Text = "TIR NORMAL" }, droite, 2)
texte({ Position = px(460, 186), Size = px(126, 20), Text = "TIR PARFAIT", TextColor3 = K.jaune }, droite, 2)
local taux = {}
for i, r in Creatures.raretes do
	local f = cadre({ Name = "Taux" .. i, Position = px(2, 212 + (i - 1) * 36), Size = px(584, 31), BackgroundColor3 = r.couleur:Lerp(K.noir, 0.42) }, droite, 8, 2.5)
	texte({ Position = px(10, 6), Size = px(114, 19), Text = r.nom, TextColor3 = r.couleur:Lerp(K.blanc, 0.3), TextXAlignment = GAUCHE }, f, 2)
	taux[i] = {
		nom = texte({ Position = px(134, 6), Size = px(178, 19), Text = "", TextXAlignment = GAUCHE }, f, 2),
		normal = texte({ Name = "Normal", Position = px(316, 4), Size = px(116, 23), Text = "" }, f, 2),
		parfait = texte({ Name = "Parfait", Position = px(460, 4), Size = px(120, 23), Text = "", TextColor3 = K.jaune }, f, 2),
	}
end
local tTailles = texte({ Position = px(2, 394), Size = px(584, 19), Text = "", TextXAlignment = GAUCHE }, droite, 2)
local tTeintes = texte({ Position = px(2, 416), Size = px(584, 19), Text = "", TextXAlignment = GAUCHE }, droite, 2)
local tChance = texte({ Position = px(2, 440), Size = px(584, 20), Text = "", TextXAlignment = GAUCHE, TextColor3 = K.jaune }, droite, 2)

-- « GRANDE 15 %  •  ENORMO 2,8 % »
local function resume(titre: string, rangs, nombre: number, dores: number, mult: number): string
	local t = {}
	for i, p in Economie.taux(rangs, nombre, dores, mult) do
		if i > 1 then
			table.insert(t, `{rangs[i].nom} {Economie.pourcent(p)}`)
		end
	end
	return `{titre} : {table.concat(t, "  •  ")}`
end

function Mondes.fenetre()
	if not fenetre.cadre.Visible then
		return
	end
	local texteMondes = moi:GetAttribute("Mondes")
	local l = Paliers.lire(texteMondes)
	if suivi then
		choisi = Paliers.enCours(l) or #l
	end
	tTotal.Text = `JEU FINI À {math.floor(Paliers.total(l))} %`
	for i, q in lignes do
		q.pct.Text = l[i] .. " %"
		q.pct.TextColor3 = if l[i] >= 100 then K.jaune else K.blanc
		q.trait.Color, q.trait.Thickness = if i == choisi then K.blanc else K.noir, if i == choisi then 4 else 2.5
	end
	local b, v = Biomes.liste[choisi], l[choisi]
	tTitre.Text = Economie.majuscules(b.nom)
	tTitre.TextColor3 = Frise.vive(b.sol):Lerp(K.blanc, 0.35)
	tDetail.Text = if v >= 100 then "FINI !" else v .. " %"
	tDetail.TextColor3 = if v >= 100 then K.vert else K.blanc
	poserDetail(v, couleurDe(choisi))
	for i, c in cartes do
		local q = Paliers.liste[i]
		local passe = v >= q.a
		local cristaux, argent = Paliers.prime({ monde = choisi, palier = i })
		c.titre.Text = if passe then "REÇU" else `PALIER {q.a} %`
		c.prime.Text = (if argent > 0 then "+$" .. Economie.format(argent) else "") .. (if argent > 0 and cristaux > 0 then "  " else "") .. (if cristaux > 0 then `+{cristaux} CRIST.` else "")
		c.prime.TextColor3 = if passe then K.blanc elseif argent > 0 then K.argent else K.cristal
		c.cadre.BackgroundColor3 = if passe then K.vert:Lerp(K.noir, 0.1) else K.fond2
	end
	local vus = Economie.lireIndex(moi:GetAttribute("Index"))
	local _, nombre = Objets.bonus(moi:GetAttribute("Attaques"), moi:GetAttribute("Gant"))
	local dores = moi:GetAttribute("Des") or 0
	local paliers = Paliers.chance(texteMondes)
	local etoiles = Economie.evenement(workspace:GetServerTimeNow())
	local passe = Premium.effets(moi, workspace:GetServerTimeNow()).chance
	local mult = paliers * passe * (if etoiles then Config.EVENEMENT_CHANCE else 1)
	local normal = Economie.taux(Creatures.raretes, nombre, dores, mult)
	local parfait = Economie.taux(Creatures.raretes, nombre, dores, mult * Config.PARFAIT_CHANCE)
	for i, q in taux do
		q.nom.Text = if vus[b.creatures[i].id] then b.creatures[i].nom else "???"
		q.normal.Text, q.parfait.Text = Economie.pourcent(normal[i]), Economie.pourcent(parfait[i])
	end
	tTailles.Text = resume("TAILLES", Creatures.tailles, nombre, dores, mult)
	tTeintes.Text = resume("COULEURS", Creatures.teintes, nombre, dores, mult)
	tChance.Text = `Avec tes {nombre} dé{if nombre > 1 then "s" else ""}  •  paliers : chance +{math.floor((paliers - 1) * 100 + 0.5)} %` .. (if passe > 1 then `  •  passe x{passe}` else "") .. (if etoiles then `  •  étoiles x{Config.EVENEMENT_CHANCE}` else "")
end
fenetre.maj = function()
	suivi = true
	Mondes.fenetre()
end

---------------------------------------------------------------- mise à jour et annonces
local affiche: string? = nil -- avancement déjà montré dans la barre
local tour = 0

-- libre : le joueur voit la barre (pas pendant un coup ni un voyage). La barre attend qu'il soit revenu.
function Mondes.maj(libre: boolean)
	local t = moi:GetAttribute("Mondes")
	if not t then
		return
	end
	Mondes.fenetre()
	local apres = Paliers.lire(t)
	local m = Paliers.enCours(apres)
	if affiche == nil then
		affiche = t
		return ecrireBarre(m, if m then apres[m] else 100)
	elseif not libre or affiche == t then
		return
	end
	local avant = Paliers.lire(affiche)
	affiche = t
	tour += 1
	local ici, de = tour, Paliers.enCours(avant)
	if de == m then
		ecrireBarre(m, if m then apres[m] else 100, 0.8)
	else -- monde fini : la barre va au bout, puis repart sur le suivant
		ecrireBarre(de, 100, 0.8)
		task.delay(1.6, function()
			if ici == tour then
				ecrireBarre(m, 0)
				ecrireBarre(m, if m then apres[m] else 100, 0.6)
			end
		end)
	end
	local gain = (Paliers.total(apres) - Paliers.total(avant)) * #apres
	Interface.envoler(`+{math.floor(gain + 0.5)} %`, K.jaune, 0.6, 0.2)

	local franchis = Paliers.franchis(avant, apres)
	if #franchis == 0 then
		return
	end
	local cristaux, argent, fini = 0, 0, nil
	for _, f in franchis do
		local c, a = Paliers.prime(f)
		cristaux, argent = cristaux + c, argent + a
		fini = if f.palier == #Paliers.liste then f.monde else fini
	end
	local dernier = franchis[#franchis]
	Interface.annoncer(if fini then `MONDE {fini} FINI !` else `PALIER {Paliers.liste[dernier.palier].a} % FRANCHI !`, if fini then K.vert else K.jaune)
	local lots = {}
	if argent > 0 then
		table.insert(lots, "+$" .. Economie.format(argent))
	end
	if cristaux > 0 then
		table.insert(lots, `+{cristaux} CRISTAUX`)
	end
	table.insert(lots, `CHANCE +{math.floor(#franchis * Paliers.CHANCE * 100 + 0.5)} %`)
	Interface.annoncer(table.concat(lots, "  •  "), K.argent)
	Sons.jouer("magie", if fini then 0.9 else 1.1)
	Sons.jouer("pieces")
	Sons.melodie(if fini then { 0, 2, 4, 5, 7, 9, 10 } else { 0, 2, 4, 5 }, 0.09)
	if fini then
		Sons.jouer("gloire")
		Sons.jouer("foule")
		task.delay(0.6, Sons.jouer, "fanfare")
	end
end

-- L'onde s'est arrêtée avant le monde en cours : la barre n'a pas bougé, on dit pourquoi.
function Mondes.tropCourt(biome: number)
	local m = Paliers.enCours(Paliers.lire(moi:GetAttribute("Mondes")))
	if m and biome < m then
		Interface.annoncer(`TROP COURT : VISE LE MONDE {m} !`, K.orange)
	end
end

return Mondes
