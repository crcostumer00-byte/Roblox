-- L'étal des deux boutiques : un arc-en-ciel sur le toit, un auvent rayé, des onglets bonbon, une grille de tuiles à
-- gauche et une grande vitrine à droite pour ce qu'on a choisi. On achète toujours depuis la vitrine, après avoir vu.
local Appareil = require(script.Parent.Appareil)
local Interface = require(script.Parent.Interface)
local Economie = require(game:GetService("ReplicatedStorage"):WaitForChild("Partage"):WaitForChild("Economie"))
local K, ARC = Interface.COULEURS, Interface.ARC
local creer, cadre, texte = Interface.creer, Interface.cadre, Interface.texte
local px, part = UDim2.fromOffset, UDim2.fromScale
local V2 = Vector2.new
local BLANC = Color3.new(1, 1, 1)

local Etal = {}
local L, H = 900, 590 -- fenêtre
local PAS = 9 -- entre deux tuiles
local VL, VH = 292, 424 -- vitrine
local SCENE = 176
Etal.LARGEUR, Etal.HAUTEUR = 872, VH

-- Fond coloré d'une tuile ou d'une vitrine : franc en haut, un peu plus soutenu en bas ; arc-en-ciel si arc.
local function teinter(g: UIGradient, f: Frame, couleur: Color3, arc: boolean?)
	f.BackgroundColor3 = if arc then BLANC else couleur
	g.Rotation = if arc then 40 else 90
	g.Color = if arc then Interface.DEGRADE_ARC else ColorSequence.new(BLANC, Color3.fromRGB(206, 178, 224))
end

-- onglets : { { nom, icone, couleur, action? } } ; action : ce que fait l'onglet au lieu de montrer une page.
function Etal.nouveau(nom: string, titre: string, couleur: Color3, icone: string, onglets)
	local fenetre = Interface.fenetre(nom, titre, couleur, L, H, { icone = icone, arche = true })
	fenetre.cadre.Position += px(0, if Appareil.tactile then 0 else 16) -- place pour l'arc-en-ciel
	fenetre.place = fenetre.cadre.Position
	fenetre.titre.Size = px(410, 38)
	local corps = fenetre.corps
	local e = { fenetre = fenetre, corps = corps, active = nil :: string?, pages = {}, onglets = {}, surOnglet = nil, surVitrine = nil }

	-- la bourse, dans le bandeau
	for i, q in { { "argent", K.argent }, { "cristal", K.cristal } } do
		local p = cadre({ Name = "Bourse" .. q[1], AnchorPoint = V2(1, 0.5), Position = UDim2.new(1, -Interface.CROIX - (2 - i) * 172, 0.5, 0), Size = px(150, 36), BackgroundColor3 = q[2]:Lerp(K.noir, 0.62), ZIndex = 5 }, fenetre.tete, 0.5, 3)
		Interface.icone(q[1], { AnchorPoint = V2(0.5, 0.5), Position = px(12, 17), Size = px(46, 46), Rotation = -8, ZIndex = 3 }, p)
		e[q[1]] = texte({ Position = px(38, 6), Size = px(104, 24), Text = "", TextColor3 = q[2], ZIndex = 3 }, p, 2.4)
	end

	-- auvent : des festons de toutes les couleurs, sous le bandeau
	local auvent = creer("Frame", { Name = "Auvent", BackgroundTransparency = 1, Position = px(5, 40), Size = px(L - 10, 46), ZIndex = 2 }, fenetre.cadre)
	local n = 21
	local pas = (L - 10) / n
	for i = 1, n do
		local f = cadre({ Position = px((i - 1) * pas, 0), Size = px(pas, 36), BackgroundColor3 = if i % 2 == 0 then BLANC else ARC[(i // 2) % #ARC + 1] }, auvent, 11, 2.5)
		creer("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(196, 176, 220), BLANC) }, f)
	end

	-- onglets
	local large = (872 - (#onglets - 1) * 12) / #onglets
	for i, q in onglets do
		local b = Interface.bouton({ Name = "Onglet" .. q.nom, Position = px((i - 1) * (large + 12), 24), Size = px(large, 50) }, corps, q.couleur, q.nom, { icone = q.icone })
		e.onglets[q.nom] = { bouton = b, couleur = q.couleur, forme = b:FindFirstChild("Forme") }
		b.Activated:Connect(function()
			if q.action then
				q.action()
			else
				e.montrer(q.nom)
			end
		end)
	end

	-- vitrine
	local v = cadre({ Name = "Vitrine", Position = px(580, 86), Size = px(VL, VH), BackgroundColor3 = BLANC }, corps, 16, 4)
	local gv = creer("UIGradient", {}, v)
	Interface.lisere(v, VL, VH, 24, 4)
	local rayons = creer("Frame", { Name = "Rayons", BackgroundTransparency = 1, AnchorPoint = V2(0.5, 0.5), Position = px(VL / 2, 76 + SCENE / 2), Size = px(SCENE, SCENE) }, v)
	for i = 0, 5 do
		local r = creer("Frame", { BorderSizePixel = 0, AnchorPoint = V2(0.5, 0.5), Position = part(0.5, 0.5), Size = px(22, SCENE + 40), Rotation = i * 30, BackgroundColor3 = BLANC }, rayons)
		creer("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.62), NumberSequenceKeypoint.new(0.6, 0.62), NumberSequenceKeypoint.new(1, 1) }) }, r)
	end
	cadre({ Name = "Halo", AnchorPoint = V2(0.5, 0.5), Position = px(VL / 2, 76 + SCENE / 2), Size = px(SCENE - 22, SCENE - 22), BackgroundColor3 = BLANC, BackgroundTransparency = 0.72 }, v, 0.5)
	e.rayons = rayons
	e.vitrine = v
	e.tNom = texte({ Name = "Nom", Position = px(16, 13), Size = px(VL - 32, 34), Text = "" }, v, 3.4)
	e.ruban, e.tRuban = Interface.etiquette({ Name = "Ruban", AnchorPoint = V2(0.5, 0), Position = px(VL / 2, 50), Size = px(168, 27), Rotation = -2, ZIndex = 4 }, v, K.rose, "")
	e.scene = creer("Frame", { Name = "Scene", BackgroundTransparency = 1, Position = px(10, 78), Size = px(VL - 20, SCENE), ZIndex = 2 }, v)
	e.infos = cadre({ Name = "Infos", Position = px(14, 258), Size = px(VL - 28, 84), BackgroundColor3 = K.noir, BackgroundTransparency = 0.1, ZIndex = 3 }, v, 10)
	e.tInfos = texte({ Name = "Description", Position = px(12, 6), Size = px(VL - 52, 72), Text = "", TextWrapped = true }, e.infos, 2)
	e.bSecond, e.tSecond = Interface.bouton({ Name = "Cristaux", AnchorPoint = V2(0.5, 1), Position = px(VL / 2, 348), Size = px(VL - 28, 38), ZIndex = 3 }, v, K.bleu, "")
	e.bPrix, e.tPrix = Interface.bouton({ Name = "Acheter", AnchorPoint = V2(0.5, 1), Position = px(VL / 2, VH - 12), Size = px(VL - 28, 60), ZIndex = 3 }, v, K.vert, "")

	-- Remplit la vitrine. dessiner(scene) place l'objet ; second : la place d'un deuxième bouton.
	function e.exposer(o, dessiner: (Frame) -> ())
		teinter(gv, v, o.couleur, o.arc)
		e.tNom.Text = o.nom
		e.tRuban.Text = o.ruban
		e.ruban.BackgroundColor3 = o.teinteRuban
		e.infos.BackgroundColor3 = (if o.arc then K.violet else o.couleur):Lerp(K.noir, 0.62)
		e.scene:ClearAllChildren()
		dessiner(e.scene)
	end
	function e.disposer(second: boolean)
		e.bSecond.Visible = second
		e.infos.Size = px(VL - 28, if second then 48 else 84)
		e.tInfos.Size = px(VL - 52, if second then 38 else 72)
		e.tInfos.Position = px(12, if second then 5 else 6)
	end

	-- pages. Une grille, ou une page libre de toute la largeur (la vitrine s'efface).
	-- colonnes, hauteur : la taille des tuiles, pour que la page soit toujours bien remplie.
	function e.grille(cle: string, colonnes: number?, hauteur: number?): ScrollingFrame
		local p = creer("ScrollingFrame", {
			Name = cle, BackgroundTransparency = 1, BorderSizePixel = 0, Position = px(0, 84), Size = px(572, VH + 4), Visible = false,
			CanvasSize = px(0, 0), ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 9, ScrollBarImageColor3 = K.jaune,
		}, corps)
		e.pages[cle] = { cadre = p, large = false }
		p:SetAttribute("Colonnes", colonnes or 4)
		p:SetAttribute("Hauteur", hauteur or 148)
		return p
	end
	function e.libre(cle: string): Frame
		local p = creer("Frame", { Name = cle, BackgroundTransparency = 1, Position = px(0, 86), Size = px(872, VH), Visible = false }, corps)
		e.pages[cle] = { cadre = p, large = true }
		return p
	end
	function e.montrer(cle: string)
		e.active = cle
		for nomPage, p in e.pages do
			p.cadre.Visible = nomPage == cle
		end
		v.Visible = not e.pages[cle].large
		for nomPage, o in e.onglets do
			local ici = nomPage == cle
			o.bouton.BackgroundColor3 = if ici or not e.pages[nomPage] then o.couleur else o.couleur:Lerp(BLANC, 0.36)
			o.bouton.Position = UDim2.new(0, o.bouton.Position.X.Offset, 0, if ici then 20 else 26)
		end
		if e.surOnglet then
			e.surOnglet(cle)
		end
	end

	function e.bourse(argent: number, cristaux: number)
		e.argent.Text, e.cristal.Text = "$" .. Economie.format(argent), Economie.format(cristaux)
	end
	return e
end

-- Tuile n° rang d'une grille : fond coloré, image dans « place », nom, et pied qui dit le prix ou l'état.
export type Tuile = { cadre: TextButton, place: Frame, nom: TextLabel, pied: Frame, tPied: TextLabel, choisie: (boolean) -> (), ranger: (number) -> () }
function Etal.tuile(page: ScrollingFrame, rang: number, o): Tuile
	local colonnes, TH = page:GetAttribute("Colonnes"), page:GetAttribute("Hauteur")
	local TL = (547 - (colonnes - 1) * PAS) / colonnes
	local f = cadre({ Classe = "TextButton", Name = o.id, Text = "", AutoButtonColor = true, Size = px(TL, TH), BackgroundColor3 = o.couleur }, page, 13, 3)
	teinter(creer("UIGradient", {}, f), f, o.couleur, o.arc)
	Interface.pois(f, TL, TH - 50, 28, 0.9)
	Interface.lisere(f, TL, TH, 19, 3)
	local place = creer("Frame", { Name = "Place", BackgroundTransparency = 1, Position = px(6, 6), Size = px(TL - 12, TH - 58), ZIndex = 2 }, f)
	local nom = texte({ Name = "Nom", Position = px(8, TH - 55), Size = px(TL - 16, 20), Text = o.nom, ZIndex = 4 }, f, 2.4)
	local pied = cadre({ Name = "Pied", AnchorPoint = V2(0.5, 0), Position = px(TL / 2, TH - 32), Size = px(math.min(TL - 18, 170), 24), BackgroundColor3 = K.vert, ZIndex = 4 }, f, 0.5, 2)
	creer("UIGradient", { Rotation = 90, Color = ColorSequence.new(BLANC, Color3.fromRGB(216, 204, 230)) }, pied)
	local tPied = texte({ Position = px(8, 4), Size = UDim2.new(1, -16, 0, 16), Text = "", ZIndex = 5 }, pied, 1.8)
	local trait = f:FindFirstChildOfClass("UIStroke")
	local t: Tuile = {
		cadre = f, place = place, nom = nom, pied = pied, tPied = tPied,
		choisie = function(oui)
			trait.Color, trait.Thickness = if oui then K.jaune else K.noir, if oui then 5 else 3
			f.ZIndex = if oui then 2 else 1
		end,
		ranger = function(n)
			f.Position = px(7 + (n - 1) % colonnes * (TL + PAS), 7 + (n - 1) // colonnes * (TH + PAS))
			page.CanvasSize = px(0, 12 + math.ceil(n / colonnes) * (TH + PAS))
		end,
	}
	t.ranger(rang)
	return t
end
-- Défilement qui met la tuile n° rang sur la deuxième rangée visible.
function Etal.defilement(page: ScrollingFrame, rang: number): Vector2
	return V2(0, math.max(0, (rang - 1) // page:GetAttribute("Colonnes") - 1) * (page:GetAttribute("Hauteur") + PAS) * Interface.echelle(nom))
end

return Etal
