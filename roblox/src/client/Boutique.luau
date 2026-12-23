-- Boutique : onglets Force, Attaques et Gants, avec une vitrine animée par objet.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Attaques = require(Partage.Attaques)
local Config = require(Partage.Config)
local Economie = require(Partage.Economie)
local Objets = require(Partage.Objets)
local Figurine = require(script.Parent.Figurine)
local Gants = require(script.Parent.Gants)
local Interface = require(script.Parent.Interface)
local C = Config.COULEURS
local creer, case, texte = Interface.creer, Interface.case, Interface.texte
local moi = Players.LocalPlayer

local Boutique = { surForce = nil, surObjet = nil, surEssai = nil }

local GAUCHE = Enum.TextXAlignment.Left
local GRIS = C.papier:Lerp(C.encre, 0.25)
local CARTE = Vector2.new(197, 200)
local DECLENCHE = { "TOUJOURS PRÊTE", "DEMI-CHARGE", "PLEINE CHARGE" }

---------------------------------------------------------------- cadre
local panneau = case({ Name = "Boutique", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(860, 560), Visible = false, Active = true, ZIndex = 10 }, Interface.racine)
Interface.redimensionnable(panneau)
local titre = creer("Frame", { Size = UDim2.new(1, 0, 0, 62), BackgroundColor3 = C.rouge, BorderSizePixel = 0 }, panneau)
texte({ Size = UDim2.fromOffset(300, 48), Position = UDim2.fromOffset(18, 7), Text = "BOUTIQUE", TextColor3 = C.papier, TextXAlignment = GAUCHE }, titre)
local tBourse = texte({ AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(380, 38), Position = UDim2.new(1, -72, 0, 12), Text = "", TextColor3 = C.jaune, TextXAlignment = Enum.TextXAlignment.Right }, titre)
local bFermer = case({ Classe = "TextButton", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(42, 42), Text = "X", Font = Enum.Font.Bangers, TextScaled = true, TextColor3 = C.encre }, titre)
bFermer.Activated:Connect(function()
	Boutique.ouvrir(false)
end)

local pages, onglets = {}, {}
local pageActive = "Attaques"
local function montrer(nom: string)
	pageActive = nom
	for n, p in pages do
		p.Visible = n == nom
		onglets[n].BackgroundColor3 = if n == nom then C.jaune else GRIS
	end
end
for i, nom in { "Attaques", "Gants", "Force" } do
	local b = case({ Classe = "TextButton", Name = "Onglet" .. nom, Position = UDim2.fromOffset(18 + (i - 1) * 279, 76), Size = UDim2.fromOffset(266, 44), Text = "" }, panneau)
	texte({ Size = UDim2.new(1, -16, 1, -10), Position = UDim2.fromOffset(8, 5), Text = string.upper(nom) }, b)
	onglets[nom] = b
	pages[nom] = creer("Frame", { Name = nom, BackgroundTransparency = 1, Position = UDim2.fromOffset(18, 134), Size = UDim2.fromOffset(824, 412), Visible = false }, panneau)
	b.Activated:Connect(function()
		montrer(nom)
	end)
end

---------------------------------------------------------------- cartes
type Carte = { objet: any, genre: string, bouton: TextButton, prix: TextLabel, bande: Frame, animer: (number) -> () }
local cartes: { Carte } = {}

local function pourcent(x: number): string
	return `+{math.floor(x * 100 + 0.5)} %`
end

local function vitrine(parent: Instance, fond: Color3): (ViewportFrame, Camera)
	local v = creer("ViewportFrame", {
		Size = UDim2.new(1, 0, 0, 112), BackgroundColor3 = fond, BorderSizePixel = 0,
		Ambient = Color3.fromRGB(170, 140, 160), LightColor = Color3.fromRGB(255, 226, 200), LightDirection = Vector3.new(-1, -1.4, 0.7),
	}, parent)
	local camera = creer("Camera", { FieldOfView = 34 }, v)
	v.CurrentCamera = camera
	return v, camera
end

local function carte(genre: string, objet, i: number, page: Frame, fond: Color3, detail: string): (Carte, ViewportFrame, Camera)
	local x, y = (i - 1) % 4, math.floor((i - 1) / 4)
	local b = case({ Classe = "TextButton", Name = objet.id, Position = UDim2.fromOffset(x * (CARTE.X + 12), y * (CARTE.Y + 12)), Size = UDim2.fromOffset(CARTE.X, CARTE.Y), Text = "", AutoButtonColor = true }, page)
	local v, camera = vitrine(b, fond)
	texte({ Size = UDim2.new(1, -16, 0, 26), Position = UDim2.fromOffset(8, 115), Text = objet.nom }, b)
	texte({ Size = UDim2.new(1, -16, 0, 19), Position = UDim2.fromOffset(8, 142), Text = detail, TextColor3 = C.rouge }, b)
	local bande = creer("Frame", { Size = UDim2.new(1, 0, 0, 34), Position = UDim2.new(0, 0, 1, -34), BackgroundColor3 = C.jaune, BorderSizePixel = 0 }, b)
	local prix = texte({ Size = UDim2.new(1, -16, 1, -8), Position = UDim2.fromOffset(8, 4), Text = "" }, bande)
	b.Activated:Connect(function()
		if Boutique.surObjet then
			Boutique.surObjet(genre, objet.id)
		end
	end)
	local c: Carte = { objet = objet, genre = genre, bouton = b, prix = prix, bande = bande, animer = function() end }
	table.insert(cartes, c)
	return c, v, camera
end

local FONDS = { Color3.fromRGB(255, 176, 102), Color3.fromRGB(224, 112, 138), Color3.fromRGB(110, 70, 150) }
for i, a in Objets.attaques do
	local rang = Economie.rang(a.id)
	local detail = if a.force > 0 then `{pourcent(a.force)} FORCE, {DECLENCHE[rang]}` else DECLENCHE[rang]
	local c, v, camera = carte("attaque", a, i, pages.Attaques, FONDS[rang], detail)
	local f = Figurine.nouvelle(v)
	local duree = Attaques.attaques[a.id].duree
	local porte = nil
	c.animer = function(t)
		if moi:GetAttribute("Gant") ~= porte then
			porte = moi:GetAttribute("Gant")
			f:habiller(Objets.parId.gant[porte or ""])
		end
		local p = f:poser(a.id, math.max(0, t % (duree + 0.9) - 0.35))
		camera.CFrame = CFrame.lookAt(Vector3.new(9.6, p.Y + 1.5, p.Z - 4.6), Vector3.new(p.X * 0.5, p.Y + 0.45, p.Z - 0.7))
	end
	c.animer(0.35 + Attaques.attaques[a.id].touches[1])
end
local tTotal
do -- huitième case : bonus total des attaques
	local f = case({ Position = UDim2.fromOffset(3 * (CARTE.X + 12), CARTE.Y + 12), Size = UDim2.fromOffset(CARTE.X, CARTE.Y), BackgroundColor3 = C.encre }, pages.Attaques)
	texte({ Size = UDim2.new(1, -24, 0, 56), Position = UDim2.fromOffset(12, 22), Text = "CHAQUE ATTAQUE REND TOUS TES COUPS PLUS FORTS", TextColor3 = C.papier, TextWrapped = true }, f)
	tTotal = texte({ Size = UDim2.new(1, -24, 0, 54), Position = UDim2.fromOffset(12, 98), Text = "", TextColor3 = C.jaune }, f)
end

for i, g in Objets.gants do
	local t = {}
	if g.force > 0 then
		table.insert(t, pourcent(g.force) .. " FORCE")
	end
	if g.pieces > 0 then
		table.insert(t, pourcent(g.pieces) .. " PIÈCES")
	end
	local c, v, camera = carte("gant", g, i, pages.Gants, FONDS[if i <= 3 then 1 elseif i <= 6 then 2 else 3], table.concat(t, ", "))
	local groupe = creer("Model", {}, v)
	local peau = { Color = Color3.fromRGB(240, 180, 138), Material = Enum.Material.SmoothPlastic, Anchored = true }
	peau.Size = Vector3.new(1, 0.3, 1)
	local main = creer("Part", peau, groupe)
	peau.Size = Vector3.new(1, 1.052, 1)
	local bras = creer("Part", peau, groupe)
	-- le poing vers le haut
	main.CFrame = CFrame.Angles(math.pi, 0, 0)
	bras.CFrame = main.CFrame * CFrame.new(0, 0.676, 0)
	Gants.construire(g, main, bras, groupe, function(p, membre, decalage)
		p.Anchored = true
		p.CFrame = membre.CFrame * decalage
	end)
	c.animer = function(s)
		local a = s * 0.9 + i
		camera.CFrame = CFrame.lookAt(Vector3.new(math.sin(a) * 4.7, 1.7, math.cos(a) * 4.7), Vector3.new(0, -0.42, 0))
	end
	c.animer(0)
end

---------------------------------------------------------------- force
local tForce = texte({ Size = UDim2.fromOffset(824, 60), Position = UDim2.fromOffset(0, 14), Text = "" }, pages.Force)
local boutonsForce = {}
for i, n in { 1, 10 } do
	local b = case({ Classe = "TextButton", Name = "Force" .. n, Position = UDim2.fromOffset(112, 96 + (i - 1) * 100), Size = UDim2.fromOffset(600, 80), Text = "" }, pages.Force)
	boutonsForce[n] = { bouton = b, texte = texte({ Size = UDim2.new(1, -24, 1, -26), Position = UDim2.fromOffset(12, 13), Text = "" }, b) }
	b.Activated:Connect(function()
		if Boutique.surForce then
			Boutique.surForce(n)
		end
	end)
end
if RunService:IsStudio() then -- pour essayer les achats sans jouer des heures ; le serveur refuse hors de Studio
	local b = case({ Classe = "TextButton", Name = "Essai", Position = UDim2.fromOffset(112, 318), Size = UDim2.fromOffset(600, 56), Text = "", BackgroundColor3 = GRIS }, pages.Force)
	texte({ Size = UDim2.new(1, -24, 1, -16), Position = UDim2.fromOffset(12, 8), Text = "TEST (STUDIO SEULEMENT) : +1M PIÈCES" }, b)
	b.Activated:Connect(function()
		if Boutique.surEssai then
			Boutique.surEssai()
		end
	end)
end

---------------------------------------------------------------- mises à jour
function Boutique.maj()
	local pieces, niveau = moi:GetAttribute("Pieces") or 0, moi:GetAttribute("Niveau") or 1
	local possedes = { attaque = Objets.lire("attaque", moi:GetAttribute("Attaques")), gant = Objets.lire("gant", moi:GetAttribute("Gants")) }
	local porte = moi:GetAttribute("Gant")
	local achetable = false
	for _, c in cartes do
		local a = possedes[c.genre][c.objet.id]
		local peut = not a and pieces >= c.objet.prix
		achetable = achetable or peut
		if a then
			c.prix.Text = if c.genre == "attaque" then "ACQUISE" elseif porte == c.objet.id then "PORTÉ" else "METTRE"
		else
			c.prix.Text = Economie.format(c.objet.prix) .. " PIÈCES"
		end
		local actif = a and (c.genre == "attaque" or porte == c.objet.id)
		c.bande.BackgroundColor3 = if actif then C.rouge elseif a or peut then C.jaune else GRIS
		c.prix.TextColor3 = if actif then C.papier else C.encre
		c.prix.TextTransparency = if a or peut then 0 else 0.4
	end
	tBourse.Text = Economie.format(pieces) .. " PIÈCES"
	local mult = Objets.bonus(moi:GetAttribute("Attaques"), porte)
	tTotal.Text = pourcent(Objets.bonus(moi:GetAttribute("Attaques"), nil) - 1)
	tForce.Text = `TA FORCE : {Economie.format(Economie.force(niveau) * mult)}`
	local n, prix = Economie.achat(niveau, pieces, 10)
	boutonsForce[1].texte.Text = "FORCE +1 : " .. Economie.format(Economie.cout(niveau)) .. " PIÈCES"
	boutonsForce[10].texte.Text = if n > 1 then "FORCE +" .. n .. " : " .. Economie.format(prix) .. " PIÈCES" else "FORCE +10 : PAS ASSEZ DE PIÈCES"
	boutonsForce[1].bouton.BackgroundColor3 = if n >= 1 then C.jaune else C.papier
	boutonsForce[10].bouton.BackgroundColor3 = if n > 1 then C.jaune else C.papier
	Interface.achatPossible(achetable)
end

function Boutique.ouvrir(oui: boolean, page: string?)
	panneau.Visible = oui
	if page then
		montrer(page)
	end
	if oui then
		Boutique.maj()
	end
end

function Boutique.ouverte(): boolean
	return panneau.Visible
end

RunService.RenderStepped:Connect(function()
	if not panneau.Visible then
		return
	end
	local genre = if pageActive == "Attaques" then "attaque" elseif pageActive == "Gants" then "gant" else nil
	for _, c in cartes do
		if c.genre == genre then
			c.animer(os.clock())
		end
	end
end)
montrer("Attaques")

return Boutique
