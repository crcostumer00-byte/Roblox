-- Index : toutes les créatures, biome par biome. Un biome complet donne +10 % de portée.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Biomes = require(Partage.Biomes)
local Creatures = require(Partage.Creatures)
local Economie = require(Partage.Economie)
local Interface = require(script.Parent.Interface)
local Portrait = require(script.Parent.Portrait)
local K = Interface.COULEURS
local creer, cadre, texte = Interface.creer, Interface.cadre, Interface.texte
local px, part = UDim2.fromOffset, UDim2.fromScale
local moi = Players.LocalPlayer

local Index = {}
local fenetre = Interface.fenetre("Index", "Index", K.bleu, 820, 480)
local corps = fenetre.corps
local choisi = 1

local liste = creer("ScrollingFrame", { Name = "Biomes", BackgroundTransparency = 1, BorderSizePixel = 0, Size = px(236, 402), CanvasSize = px(0, 10 * 52), ScrollBarThickness = 8, ScrollBarImageColor3 = K.gris }, corps)
local lignes = {}
for i, b in Biomes.liste do
	local f = cadre({ Classe = "TextButton", Name = "Biome" .. i, Text = "", AutoButtonColor = true, Position = px(3, (i - 1) * 52 + 3), Size = px(218, 44), BackgroundColor3 = b.sol:Lerp(K.noir, 0.3) }, liste, 9, 2.5)
	texte({ Position = px(9, 9), Size = px(144, 26), Text = b.nom, TextXAlignment = Enum.TextXAlignment.Left }, f, 2)
	local pct = texte({ Position = px(156, 9), Size = px(54, 26), Text = "0%", TextXAlignment = Enum.TextXAlignment.Right }, f, 2)
	lignes[i] = { cadre = f, pct = pct, trait = f:FindFirstChildOfClass("UIStroke") }
	f.Activated:Connect(function()
		choisi = i
		Index.maj()
	end)
end

local droite = creer("Frame", { Name = "Creatures", BackgroundTransparency = 1, Position = px(250, 0), Size = px(540, 402) }, corps)
local titre = texte({ Size = px(540, 34), Text = "" }, droite, 3)
local tube = cadre({ Position = px(0, 322), Size = px(540, 28), BackgroundColor3 = K.noir }, droite, 9, 3)
local plein = cadre({ Size = part(0, 1), BackgroundColor3 = K.vert }, tube, 9)
local avancement = texte({ Size = part(1, 0.84), Position = part(0, 0.08), Text = "", ZIndex = 3 }, tube, 2)
local recompense = texte({ Position = px(0, 362), Size = px(540, 32), Text = "" }, droite, 3)
local grille = creer("Frame", { BackgroundTransparency = 1, Position = px(0, 44), Size = px(540, 270) }, droite)

local fait = "" -- ce qui est déjà affiché
function Index.maj()
	local vus = Economie.lireIndex(moi:GetAttribute("Index"))
	for i, l in lignes do
		local n = 0
		for _, c in Biomes.liste[i].creatures do
			n += if vus[c.id] then 1 else 0
		end
		l.pct.Text = `{n * 20}%`
		l.pct.TextColor3 = if n == 5 then K.vert else K.blanc
		l.trait.Color, l.trait.Thickness = if i == choisi then K.blanc else K.noir, if i == choisi then 4 else 2.5
	end
	local b = Biomes.liste[choisi]
	local cle, n = tostring(choisi), 0
	for _, c in b.creatures do
		cle ..= if vus[c.id] then "1" else "0"
		n += if vus[c.id] then 1 else 0
	end
	if cle == fait or not fenetre.cadre.Visible then
		return
	end
	fait = cle
	titre.Text = Economie.majuscules(b.nom)
	titre.TextColor3 = b.sol:Lerp(K.blanc, 0.45)
	plein.Size = part(n / 5, 1)
	plein.Visible = n > 0
	avancement.Text = `{n} / 5`
	recompense.Text = if n == 5 then "BONUS OBTENU : +10 % DE PORTÉE" else "LES 5 CRÉATURES : +10 % DE PORTÉE"
	recompense.TextColor3 = if n == 5 then K.vert else K.jaune
	grille:ClearAllChildren()
	for i, c in b.creatures do
		local r = Creatures.raretes[c.rarete]
		local vu = vus[c.id]
		local f = cadre({ Position = px((i - 1) * 109, 4), Size = px(101, 258), BackgroundColor3 = if vu then r.couleur:Lerp(K.noir, 0.25) else K.fond2 }, grille, 10, 3)
		creer("UIGradient", { Rotation = 80, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(130, 120, 150)) }, f)
		Portrait.creature({ id = c.id, taille = 1, teinte = 1 }, { Position = px(2, 38), Size = px(97, 116) }, f, not vu)
		texte({ Position = px(4, 6), Size = px(93, 24), Text = r.nom, TextColor3 = r.couleur:Lerp(K.blanc, 0.4) }, f, 2)
		texte({ Position = px(4, 162), Size = px(93, 46), Text = if vu then c.nom else "???", TextWrapped = true }, f, 2)
		texte({ Position = px(4, 218), Size = px(93, 28), Text = if vu then `+${Economie.format(Creatures.revenu({ id = c.id, taille = 1, teinte = 1 }))}/s` else `1 SUR {Economie.format(r.odds)}`, TextColor3 = if vu then K.argent else K.blanc }, f, 2)
	end
end
fenetre.maj = Index.maj

return Index
