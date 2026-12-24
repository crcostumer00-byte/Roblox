-- Boutique : gants, attaques et dés. Cartes colorées selon la rareté, qui défilent de gauche à droite.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Attaques = require(Partage.Attaques)
local Creatures = require(Partage.Creatures)
local Economie = require(Partage.Economie)
local Objets = require(Partage.Objets)
local EffetsGants = require(script.Parent.EffetsGants)
local Figurine = require(script.Parent.Figurine)
local Interface = require(script.Parent.Interface)
local Portrait = require(script.Parent.Portrait)
local K = Interface.COULEURS
local creer, cadre, texte = Interface.creer, Interface.cadre, Interface.texte
local px = UDim2.fromOffset
local moi = Players.LocalPlayer

local Boutique = { surObjet = nil, surDe = nil, surEssai = nil }

local fenetre = Interface.fenetre("Boutique", "Boutique", K.orange, 806, 474, { icone = "boutique" })
fenetre.cadre.Position -= px(54, 0) -- place pour les onglets, collés à droite de la fenêtre
fenetre.place = fenetre.cadre.Position
local corps = fenetre.corps

local pages, onglets = {}, {}
local active = "Gants"
local function montrer(nom: string)
	active = nom
	for n, p in pages do
		p.Visible = n == nom
		onglets[n].texte.TextColor3 = if n == nom then K.jaune else K.blanc
		onglets[n].fond.Visible = n == nom
	end
end
for i, nom in { "Gants", "Attaques", "Dés" } do
	local o = creer("TextButton", { Name = "Onglet" .. nom, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = UDim2.new(1, 28, 0, 8 + (i - 1) * 122), Size = px(112, 112) }, corps)
	local fond = cadre({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = K.fond, BackgroundTransparency = 0.25 }, o, 14)
	Interface.icone(({ "gant", "eclair", "de" })[i], { AnchorPoint = Vector2.new(0.5, 0), Position = px(56, 6), Size = px(70, 70), Rotation = -6, ZIndex = 2 }, o)
	onglets[nom] = { texte = texte({ Position = px(0, 80), Size = px(112, 24), Text = nom, ZIndex = 3 }, o, 3), fond = fond }
	pages[nom] = creer("ScrollingFrame", {
		Name = nom, BackgroundTransparency = 1, BorderSizePixel = 0, Position = px(0, 6), Size = px(778, 384), Visible = false,
		CanvasSize = px(0, 0), ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 10, ScrollBarImageColor3 = K.gris,
	}, corps)
	o.Activated:Connect(function()
		montrer(nom)
	end)
end

---------------------------------------------------------------- cartes
local LARGEUR, HAUTEUR = 184, 358
type Carte = { objet: any, genre: string, bouton: TextButton, legende: TextLabel, cache: Frame?, vitrine: ViewportFrame?, animer: ((number) -> ())? }
local cartes: { Carte } = {}
local arcs: { UIGradient } = {} -- dégradés qui tournent sans arrêt

local function carte(genre: string, objet, i: number, page): (Carte, Frame)
	local r = if genre == "gant" then Objets.raretes[objet.rarete] else Creatures.raretes[objet.rarete]
	local f = cadre({ Name = objet.id, Position = px(4 + (i - 1) * (LARGEUR + 12), 4), Size = px(LARGEUR, HAUTEUR), BackgroundColor3 = r.couleur:Lerp(Color3.new(0, 0, 0), 0.12) }, page, 12, 3.5)
	if not r.arc then
		Interface.plots(f, LARGEUR, HAUTEUR, 46, 0.6)
	end
	local degrade = creer("UIGradient", { Rotation = 70, Color = if r.arc then EffetsGants.ARC else ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(130, 120, 150)) }, f)
	if r.arc then
		table.insert(arcs, degrade)
	end
	local titre = texte({ Size = px(LARGEUR - 14, 30), Position = px(7, 7), Text = objet.nom }, f)
	if objet.arc and not r.arc then -- nom aux couleurs de l'arc-en-ciel
		table.insert(arcs, creer("UIGradient", { Color = EffetsGants.ARC }, titre))
	end
	texte({ Size = px(LARGEUR - 14, 18), Position = px(7, 37), Text = r.nom, TextColor3 = r.couleur:Lerp(Color3.new(1, 1, 1), 0.55) }, f, 2)
	local b, legende = Interface.bouton({ Name = "Acheter", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = px(LARGEUR - 18, 54) }, f, K.vert, "")
	b.Activated:Connect(function()
		if Boutique.surObjet then
			Boutique.surObjet(genre, objet.id)
		end
	end)
	local c: Carte = { objet = objet, genre = genre, bouton = b, legende = legende }
	table.insert(cartes, c)
	page.CanvasSize = px(i * (LARGEUR + 12) + 4, 0)
	return c, f
end

local function bandeau(f: Frame): Frame
	return cadre({ Position = px(10, 236), Size = px(LARGEUR - 20, 48), BackgroundColor3 = K.noir, BackgroundTransparency = 0.45 }, f, 9)
end

local facesDes = {} -- dés dessinés, repeints quand on achète un dé doré
for i, g in Objets.gants do
	local c, f = carte("gant", g, i, pages.Gants)
	-- cache : le gant reste secret tant que le joueur n'a pas de quoi le débloquer
	local cache = cadre({ Name = "Secret", Size = px(LARGEUR, HAUTEUR - 72), BackgroundColor3 = K.fond, ZIndex = 5 }, f, 12)
	Interface.plots(cache, LARGEUR, HAUTEUR - 72, 46, 0.5, 5)
	texte({ Position = px(0, 74), Size = px(LARGEUR, 110), Text = "?", TextColor3 = K.gris, ZIndex = 6 }, cache, 5)
	texte({ Position = px(14, 206), Size = px(LARGEUR - 28, 22), Text = "GANT SECRET", ZIndex = 6 }, cache, 2.5)
	texte({ Position = px(14, 232), Size = px(LARGEUR - 28, 18), Text = `se dévoile à ${Economie.format(g.prix)}`, TextColor3 = K.gris, ZIndex = 6 }, cache, 2)
	c.cache = cache
	local vitrine = Portrait.gant(g, { Position = px(4, 56), Size = px(LARGEUR - 8, 178) }, f, function()
		if not fenetre.cadre.Visible or active ~= "Gants" or cache.Visible then
			return false
		end
		local x = f.Position.X.Offset - pages.Gants.CanvasPosition.X / Interface.echelle()
		return x > -LARGEUR and x < 778
	end)
	c.vitrine = vitrine
	local b = bandeau(f)
	for k = 1, g.des do
		local t = 15
		local de = Interface.de({ Position = px((LARGEUR - 20 - g.des * (t + 2.5)) / 2 + (k - 1) * (t + 2.5), 5), Size = px(t, t) }, b, false, (k * 2) % 6 + 1)
		table.insert(facesDes, { de = de, rang = k })
	end
	texte({ Position = px(4, 25), Size = px(LARGEUR - 28, 19), Text = if g.portee > 0 then `+{math.floor(g.portee * 100 + 0.5)} % PORTÉE` else `{g.des} DÉS DE CHANCE`, TextColor3 = K.portee:Lerp(Color3.new(1, 1, 1), 0.35) }, b, 2)
end

for i, a in Objets.attaques do
	local c, f = carte("attaque", a, i, pages.Attaques)
	local v = creer("ViewportFrame", { Position = px(6, 58), Size = px(172, 176), BackgroundTransparency = 1, Ambient = Color3.fromRGB(180, 160, 180), LightColor = Color3.fromRGB(255, 240, 224), LightDirection = Vector3.new(-1, -1.4, 0.7) }, f)
	local camera = creer("Camera", { FieldOfView = 34 }, v)
	v.CurrentCamera = camera
	local figurine = Figurine.nouvelle(v)
	local duree = Attaques.attaques[a.id].duree
	local porte = nil
	c.animer = function(t)
		if moi:GetAttribute("Gant") ~= porte then
			porte = moi:GetAttribute("Gant")
			figurine:habiller(Objets.parId.gant[porte or ""])
		end
		local p = figurine:poser(a.id, math.max(0, t % (duree + 0.9) - 0.35))
		camera.CFrame = CFrame.lookAt(Vector3.new(11.6, p.Y + 1.7, p.Z - 5.4), Vector3.new(p.X * 0.5, p.Y + 0.35, p.Z - 0.6))
	end
	c.animer(0.35 + Attaques.attaques[a.id].touches[1])
	texte({ Position = px(4, 13), Size = px(LARGEUR - 28, 22), Text = if a.portee > 0 then `+{math.floor(a.portee * 100 + 0.5)} % PORTÉE` else "DE DÉPART", TextColor3 = K.portee:Lerp(Color3.new(1, 1, 1), 0.35) }, bandeau(f), 2)
	-- la même pose, en petit, dans la barre du bas
	local case = Interface.casesAttaques[a.id].contenu
	local w = creer("ViewportFrame", { Position = UDim2.fromScale(0.04, 0.04), Size = UDim2.fromScale(0.92, 0.92), BackgroundTransparency = 1, Ambient = Color3.fromRGB(200, 180, 200), LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-1, -1.4, 0.7) }, case)
	local petite = Figurine.nouvelle(w)
	local p = petite:poser(a.id, Attaques.attaques[a.id].touches[1])
	w.CurrentCamera = creer("Camera", { FieldOfView = 32, CFrame = CFrame.lookAt(Vector3.new(11.6, p.Y + 1.7, p.Z - 5.4), Vector3.new(p.X * 0.5, p.Y + 0.2, p.Z - 0.6)) }, w)
end

---------------------------------------------------------------- dés dorés (payés en cristaux)
local page = pages["Dés"]
local rangDes = creer("Frame", { BackgroundTransparency = 1, Position = px(38, 34), Size = px(700, 70) }, page)
local grands = {}
for i = 1, Economie.DES_MAX do
	for _, dore in { false, true } do
		local d = Interface.de({ Position = px((i - 1) * 78, 0), Size = px(62, 62) }, rangDes, dore, (i * 2) % 6 + 1)
		grands[i] = grands[i] or {}
		grands[i][if dore then 2 else 1] = d
	end
end
texte({ Position = px(38, 124), Size = px(700, 30), Text = "Un dé doré multiplie beaucoup plus ta chance." }, page)
texte({ Position = px(38, 162), Size = px(700, 24), Text = "Chaque coup PARFAIT te donne 1 cristal.", TextColor3 = K.cristal }, page)
local bDe, tDe = Interface.bouton({ Name = "AcheterDe", Position = px(199, 212), Size = px(380, 72) }, page, K.vert, "")
bDe.Activated:Connect(function()
	if Boutique.surDe then
		Boutique.surDe()
	end
end)
if RunService:IsStudio() then -- pour tout essayer sans jouer des heures ; le serveur refuse hors de Studio
	for i, q in { { "TEST STUDIO : ARGENT, PORTÉE", nil, K.violet }, { "TEST : VOIR LEGENDARIO", 4, Creatures.raretes[4].couleur }, { "TEST : VOIR DIVINO", 5, Creatures.raretes[5].couleur } } do
		local b = Interface.bouton({ Name = "Essai" .. (q[2] or ""), Position = px(38 + (i - 1) * 238, 312), Size = px(226, 46) }, page, q[3], q[1])
		b.Activated:Connect(function()
			if Boutique.surEssai then
				Boutique.surEssai(q[2])
			end
		end)
	end
end

---------------------------------------------------------------- mises à jour
local devoiles = 0 -- rang du plus beau gant dévoilé
function Boutique.maj()
	local pieces = moi:GetAttribute("Pieces") or 0
	local possedes = { attaque = Objets.lire("attaque", moi:GetAttribute("Attaques")), gant = Objets.lire("gant", moi:GetAttribute("Gants")) }
	local porte = { attaque = moi:GetAttribute("Attaque"), gant = moi:GetAttribute("Gant") }
	local achetable = false
	for i = #Objets.gants, 1, -1 do -- dévoilés : ceux qu'il a, ceux d'avant, et tous ceux qu'il a pu s'offrir depuis son arrivée
		local g = Objets.gants[i]
		if possedes.gant[g.id] or pieces >= g.prix then
			devoiles = math.max(devoiles, i)
		end
	end
	local rang = 0
	for _, c in cartes do
		if c.cache then
			rang += 1
			local secret = rang > devoiles
			c.cache.Visible, (c.vitrine :: ViewportFrame).Visible = secret, not secret
		end
		local a = possedes[c.genre][c.objet.id]
		local peut = not a and pieces >= c.objet.prix
		achetable = achetable or peut
		c.legende.Text = if not a then "$" .. Economie.format(c.objet.prix) elseif porte[c.genre] == c.objet.id then "ÉQUIPÉ" else "ÉQUIPER"
		c.bouton.BackgroundColor3 = if a then (if porte[c.genre] == c.objet.id then K.bleu else K.gris) elseif peut then K.vert else K.rouge
	end
	local dores, cristaux = moi:GetAttribute("Des") or 0, moi:GetAttribute("Cristaux") or 0
	for i, g in grands do
		g[1].Visible, g[2].Visible = i > dores, i <= dores
	end
	for _, d in facesDes do
		d.de.BackgroundColor3 = if d.rang <= dores then K.jaune else K.blanc
	end
	local cout = if dores < Economie.DES_MAX then Economie.coutDe(dores) else nil
	tDe.Text = if cout then `DORER UN DÉ : {cout} CRISTAUX` else "MAX"
	bDe.BackgroundColor3 = if not cout then K.gris elseif cristaux >= cout then K.vert else K.rouge
	return achetable or (cout ~= nil and cristaux >= cout)
end
fenetre.maj = Boutique.maj

function Boutique.page(nom: string)
	montrer(nom)
end

RunService.RenderStepped:Connect(function()
	if not fenetre.cadre.Visible or active == "Dés" then
		return
	end
	if active == "Gants" then
		for i, g in arcs do
			g.Rotation = (os.clock() * 90 + i * 40) % 360
		end
		return
	end
	for _, c in cartes do
		if c.animer then
			c.animer(os.clock())
		end
	end
end)
-- À l'ouverture, la page des gants s'arrête sur le prochain à acheter.
fenetre.cadre:GetPropertyChangedSignal("Visible"):Connect(function()
	local possedes = Objets.lire("gant", moi:GetAttribute("Gants"))
	for i, g in Objets.gants do
		if not possedes[g.id] then
			pages.Gants.CanvasPosition = Vector2.new(math.max(0, (i - 2) * (LARGEUR + 12)) * Interface.echelle(), 0)
			break
		end
	end
end)
montrer("Gants")

return Boutique
