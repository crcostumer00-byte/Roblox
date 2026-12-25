-- Index : une rangée par monde avec ses cinq créatures, et à droite la fiche de celle qu'on regarde.
-- Un monde complet donne +10 % de portée.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Biomes = require(Partage.Biomes)
local Creatures = require(Partage.Creatures)
local Economie = require(Partage.Economie)
local Repliques = require(Partage.Repliques)
local Frise = require(script.Parent.Frise)
local Interface = require(script.Parent.Interface)
local Portrait = require(script.Parent.Portrait)
local K = Interface.COULEURS
local creer, cadre, texte = Interface.creer, Interface.cadre, Interface.texte
local px, part = UDim2.fromOffset, UDim2.fromScale
local moi = Players.LocalPlayer
local GAUCHE, DROITE = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

local Index = {}
local fenetre = Interface.fenetre("Index", "Index", K.bleu, 900, 540, { icone = "index" })
local corps = fenetre.corps
local TOTAL = #Biomes.liste * 5
local HAUT, VUE = 158, 396 -- hauteur d'une rangée, hauteur visible

local tBonus = texte({ Name = "Bonus", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -Interface.CROIX, 0, 19), Size = px(330, 24), Text = "", TextXAlignment = DROITE, ZIndex = 5 }, fenetre.tete, 2.6)

---------------------------------------------------------------- fiche de droite
local fiche = cadre({ Name = "Fiche", Position = px(642, 2), Size = px(228, 456), BackgroundColor3 = K.fond2 }, corps, 10, 3.5)
local fImage = cadre({ Position = px(10, 10), Size = px(208, 178), BackgroundColor3 = K.violet }, fiche, 9, 3)
Interface.degrade(fImage, 215)
Interface.lisere(fImage, 208, 178, 13, 3)
Interface.pois(fImage, 208, 178, 34, 0.7)
local tNom = texte({ Position = px(8, 198), Size = px(212, 50), Text = "", TextWrapped = true }, fiche, 2.8)
local tRarete = texte({ Position = px(8, 252), Size = px(212, 26), Text = "" }, fiche, 2.6)
Interface.icone("argent", { Position = px(18, 286), Size = px(32, 32) }, fiche)
local tRevenu = texte({ Position = px(58, 290), Size = px(156, 26), Text = "", TextColor3 = K.argent, TextXAlignment = GAUCHE }, fiche, 2.6)
local bulle = cadre({ Position = px(12, 330), Size = px(204, 72), BackgroundColor3 = K.blanc }, fiche, 14, 3)
local tReplique = texte({ Position = px(10, 9), Size = px(184, 54), Text = "", TextWrapped = true, TextColor3 = K.noir }, bulle, 0)
local tMonde = texte({ Position = px(8, 416), Size = px(212, 24), Text = "" }, fiche, 2.4)

---------------------------------------------------------------- rangées
local liste = creer("ScrollingFrame", { Name = "Biomes", BackgroundTransparency = 1, BorderSizePixel = 0, Position = px(0, 0), Size = px(630, VUE), CanvasSize = px(0, #Biomes.liste * HAUT), ScrollBarThickness = 8, ScrollBarImageColor3 = K.gris }, corps)
local cartes = {} -- id -> carte
local rangees = {}
local choisie = nil
for i, b in Biomes.liste do
	local y = (i - 1) * HAUT + 4
	local c = Frise.vive(b.sol)
	local plaque = cadre({ Name = "Biome" .. i, Position = px(4, y), Size = px(108, 146), BackgroundColor3 = c }, liste, 10, 3)
	Interface.degrade(plaque, 215)
	Interface.lisere(plaque, 108, 146, 15, 2.5)
	Interface.pois(plaque, 108, 146, 36, 0.7)
	texte({ Position = px(6, 10), Size = px(96, 44), Text = b.nom, TextWrapped = true }, plaque, 2.6)
	texte({ Position = px(6, 62), Size = px(96, 34), Text = tostring(i) }, plaque, 3)
	local pct = texte({ Position = px(6, 106), Size = px(96, 28), Text = "0 %" }, plaque, 2.8)
	for k, q in b.creatures do
		local r = Creatures.raretes[q.rarete]
		local f = cadre({ Classe = "TextButton", Name = "Carte" .. q.id, Text = "", AutoButtonColor = true, Position = px(120 + (k - 1) * 100, y), Size = px(92, 108), BackgroundColor3 = r.couleur }, liste, 9, 3)
		Interface.degrade(f, 215)
		Interface.lisere(f, 92, 108, 13, 2)
		cartes[q.id] = {
			cadre = f, fiche = q, monde = i, rarete = r, peint = nil,
			trait = f:FindFirstChildOfClass("UIStroke"),
			nom = texte({ Position = px(4, 4), Size = px(84, 28), Text = "???", TextWrapped = true, ZIndex = 4 }, f, 2),
		}
		texte({ Position = px(3, 86), Size = px(86, 17), Text = r.nom, ZIndex = 4 }, f, 2)
		f.Activated:Connect(function()
			choisie = q.id
			Index.maj()
		end)
	end
	local rail = cadre({ Position = px(120, y + 116), Size = px(492, 28), BackgroundColor3 = K.fond }, liste, 0.5, 2.5)
	rangees[i] = {
		pct = pct,
		compte = texte({ Position = px(12, 4), Size = px(120, 20), Text = "", TextXAlignment = GAUCHE }, rail, 2),
		bonus = texte({ AnchorPoint = Vector2.new(1, 0), Position = px(482, 4), Size = px(340, 20), Text = "", TextXAlignment = DROITE }, rail, 2),
	}
end

local pied = cadre({ Position = px(2, 410), Size = px(626, 48), BackgroundColor3 = K.fond2 }, corps, 9, 3.5)
Interface.icone("index", { Position = px(10, -4), Size = px(54, 54), Rotation = -8 }, pied)
local tTotal = texte({ Name = "Total", Position = px(76, 11), Size = px(530, 26), Text = "" }, pied, 3)

---------------------------------------------------------------- mise à jour
local vus = {}
-- Les vignettes 3D ne sont fabriquées qu'en arrivant à l'écran.
local function peindre()
	if not fenetre.cadre.Visible then
		return
	end
	local haut = liste.CanvasPosition.Y / Interface.echelle("Index")
	for id, c in cartes do
		local y = (c.monde - 1) * HAUT
		local vu = vus[id] == true
		if c.peint ~= vu and y + HAUT > haut and y < haut + VUE then
			c.peint = vu
			local ancien = c.cadre:FindFirstChildOfClass("ViewportFrame")
			if ancien then
				ancien:Destroy()
			end
			Portrait.creature({ id = id, taille = 1, teinte = 1 }, { Position = px(4, 24), Size = px(84, 66), ZIndex = 2 }, c.cadre, not vu)
			c.nom.Text = if vu then c.fiche.nom else "???"
		end
	end
end
liste:GetPropertyChangedSignal("CanvasPosition"):Connect(peindre)

local dansFiche = ""
function Index.maj()
	vus = Economie.lireIndex(moi:GetAttribute("Index"))
	if not fenetre.cadre.Visible then
		return
	end
	local total, complets = 0, 0
	for i, r in rangees do
		local n = 0
		for _, c in Biomes.liste[i].creatures do
			n += if vus[c.id] then 1 else 0
			choisie = choisie or (if vus[c.id] then c.id else nil)
		end
		total += n
		complets += if n == 5 then 1 else 0
		r.pct.Text = `{n * 20} %`
		r.pct.TextColor3 = if n == 5 then K.jaune else K.blanc
		r.compte.Text = `{n} / 5`
		r.bonus.Text = if n == 5 then "+10 % DE PORTÉE OBTENU" else "LES 5 : +10 % DE PORTÉE"
		r.bonus.TextColor3 = if n == 5 then K.vert else K.jaune
	end
	tBonus.Text = `BONUS PORTÉE +{math.floor((Economie.bonusIndex(moi:GetAttribute("Index")) - 1) * 100 + 0.5)} %`
	tTotal.Text = `DÉCOUVERTES : {total} / {TOTAL}`
	peindre()

	local id = choisie or Biomes.liste[1].creatures[1].id
	for k, c in cartes do
		c.trait.Color, c.trait.Thickness = if k == id then K.blanc else K.noir, if k == id then 4 else 3
	end
	local c, vu = cartes[id], vus[id] == true
	local cle = id .. tostring(vu)
	if cle == dansFiche then
		return
	end
	dansFiche = cle
	local ancien = fImage:FindFirstChildOfClass("ViewportFrame")
	if ancien then
		ancien:Destroy()
	end
	Portrait.creature({ id = id, taille = 1, teinte = 1 }, { Size = part(1, 1), ZIndex = 2 }, fImage, not vu)
	fImage.BackgroundColor3 = c.rarete.couleur
	tNom.Text = if vu then c.fiche.nom else "???"
	tRarete.Text = `{c.rarete.nom}  {Economie.pourcent(c.rarete.taux / 100)}`
	tRarete.TextColor3 = c.rarete.couleur:Lerp(K.blanc, 0.25)
	tRevenu.Text = if vu then `${Economie.format(Creatures.revenu({ id = id, taille = 1, teinte = 1 }))}/s` else "???"
	tReplique.Text = if vu then Repliques[id] else "Attrape-moi si tu peux !"
	tMonde.Text = `MONDE {c.monde}`
	tMonde.TextColor3 = Biomes.liste[c.monde].sol:Lerp(K.blanc, 0.4)
end
fenetre.maj = Index.maj

return Index
