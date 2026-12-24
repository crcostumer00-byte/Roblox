-- Boutique Robux : passes, pouvoirs, style (auras et ondes), argent et cristaux. Le prix affiché vient de Roblox.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Creatures = require(Partage.Creatures)
local Economie = require(Partage.Economie)
local Premium = require(Partage.Premium)
local EffetsGants = require(script.Parent.EffetsGants)
local Figurine = require(script.Parent.Figurine)
local Interface = require(script.Parent.Interface)
local Voyage = require(script.Parent.Voyage)
local K = Interface.COULEURS
local creer, cadre, texte = Interface.creer, Interface.cadre, Interface.texte
local px, part = UDim2.fromOffset, UDim2.fromScale
local BLANC = Color3.new(1, 1, 1)
local moi = Players.LocalPlayer
local studio = RunService:IsStudio()

local BoutiquePremium = { surAction = nil, ROBUX = utf8.char(0xE002) } -- surAction(action, id) ; ROBUX : le symbole, dans les polices de Roblox

local fenetre = Interface.fenetre("Premium", "Boutique Robux", Color3.fromRGB(255, 186, 30), 806, 520, { icone = "couronne" })
fenetre.cadre.Position -= px(54, 0) -- place pour les onglets
fenetre.place = fenetre.cadre.Position
local corps = fenetre.corps

local LARGEUR, HAUTEUR = 184, 358
local pages, onglets = {}, {}
local active = "Passes"
local PAGES = {
	{ nom = "Passes", icone = "couronne", genres = { passe = true } },
	{ nom = "Pouvoirs", icone = "eclair", genres = { pouvoir = true } },
	{ nom = "Style", icone = "etoile", genres = { aura = true, onde = true } },
	{ nom = "Argent", icone = "argent", genres = { lot = true } },
}
local function montrer(nom: string)
	active = nom
	for n, p in pages do
		p.Visible = n == nom
		onglets[n].texte.TextColor3 = if n == nom then K.jaune else K.blanc
		onglets[n].fond.Visible = n == nom
	end
end
for i, q in PAGES do
	local o = creer("TextButton", { Name = "Onglet" .. q.nom, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = UDim2.new(1, 28, 0, (i - 1) * 108), Size = px(112, 102) }, corps)
	local fond = cadre({ Size = part(1, 1), BackgroundColor3 = K.fond, BackgroundTransparency = 0.25 }, o, 14)
	Interface.icone(q.icone, { AnchorPoint = Vector2.new(0.5, 0), Position = px(56, 5), Size = px(62, 62), Rotation = -6, ZIndex = 2 }, o)
	onglets[q.nom] = { texte = texte({ Position = px(0, 72), Size = px(112, 23), Text = q.nom, ZIndex = 3 }, o, 3), fond = fond }
	pages[q.nom] = creer("ScrollingFrame", {
		Name = q.nom, BackgroundTransparency = 1, BorderSizePixel = 0, Position = px(0, 6), Size = px(778, 380), Visible = false,
		CanvasSize = px(0, 0), ScrollingDirection = Enum.ScrollingDirection.X, ScrollBarThickness = 10, ScrollBarImageColor3 = K.gris,
	}, corps)
	o.Activated:Connect(function()
		montrer(q.nom)
	end)
end

---------------------------------------------------------------- illustrations
local animees: { { cadre: Frame, f: (number) -> () } } = {}
local arcs: { UIGradient } = {}
local function vitrine(parent): (ViewportFrame, Camera)
	local v = creer("ViewportFrame", { Position = px(6, 44), Size = px(172, 158), BackgroundTransparency = 1, Ambient = Color3.fromRGB(190, 176, 196), LightColor = Color3.fromRGB(255, 244, 230), LightDirection = Vector3.new(-1, -1.4, 0.7) }, parent)
	local c = creer("Camera", { FieldOfView = 34 }, v)
	v.CurrentCamera = c
	return v, c
end
-- Aura : le combattant, et des éclats qui montent autour de lui (une vitrine n'affiche pas les vraies particules).
local function dessinerAura(o, f)
	local v, camera = vitrine(f)
	local figurine = Figurine.nouvelle(v)
	figurine:poser("Eclair", 0)
	camera.CFrame = CFrame.lookAt(Vector3.new(6.4, 4.6, -11.5), Vector3.new(0, 2.7, 0))
	local grains = {}
	for i = 1, 26 do
		local t = 0.2 + i % 4 * 0.11
		local p = Instance.new("Part")
		p.Anchored, p.Material, p.Size = true, Enum.Material.SmoothPlastic, Vector3.new(t, t * (if o.effets[1] == "eclairs" then 4 else 1.4), t)
		p.Color = if i % 3 == 0 then BLANC:Lerp(o.accent, 0.35) else o.accent:Lerp(o.couleur, i % 2 * 0.6)
		p.Parent = v
		grains[i] = p
	end
	local function animer(t: number)
		for i, p in grains do
			local u = (t * (0.16 + i % 3 * 0.05) + i * 0.29) % 1
			local a, r = i * 2.4 + t * 0.35, 1.7 + i % 4 * 0.3
			p.CFrame = CFrame.new(math.cos(a) * r, 0.2 + u * 5.8, math.sin(a) * r) * CFrame.Angles(t * 0.6 + i, a, i)
			p.Transparency = math.max(0, u - 0.7) * 3
			if o.arc then
				p.Color = Color3.fromHSV((t * 0.06 + i * 0.07) % 1, 0.5, 0.95)
			end
		end
	end
	animer(1.7)
	table.insert(animees, { cadre = f, f = animer })
end
-- Onde : le vrai poing de lumière du jeu.
local function dessinerOnde(o, f)
	local v, camera = vitrine(f)
	local m = creer("Model", {}, v)
	local poser = Voyage.onde(m, o.couleur, 1, o, true)
	camera.CFrame = CFrame.lookAt(Vector3.new(-15, 8, -27), Vector3.new(0, 0, 2))
	local function animer(t: number)
		poser(CFrame.Angles(0, math.sin(t * 0.8) * 0.3, 0), 1 + t % 1000)
	end
	animer(1)
	table.insert(animees, { cadre = f, f = animer })
end
-- Chance : les cinq taux avant et après, comme Roblox le demande avant tout achat qui touche au hasard.
local function dessinerTaux(o, f)
	texte({ Position = px(8, 46), Size = px(168, 17), Text = "TAUX DE BASE, TIR NORMAL", TextColor3 = K.jaune }, f, 2)
	local avant, apres = Creatures.taux(Creatures.raretes, 1), Creatures.taux(Creatures.raretes, o.chance)
	for i, r in Creatures.raretes do
		local l = cadre({ Position = px(8, 68 + (i - 1) * 27), Size = px(168, 24), BackgroundColor3 = r.couleur:Lerp(K.noir, 0.66) }, f, 5, 2)
		texte({ Position = px(5, 5), Size = px(66, 14), Text = r.nom, TextColor3 = r.couleur:Lerp(BLANC, 0.3), TextXAlignment = Enum.TextXAlignment.Left }, l, 1.5)
		texte({ Position = px(74, 5), Size = px(92, 14), Text = `{Economie.pourcent(avant[i])} > {Economie.pourcent(apres[i])}`, TextXAlignment = Enum.TextXAlignment.Right }, l, 1.5)
	end
end

---------------------------------------------------------------- cartes
local NOMS = { passe = "PASSE", pouvoir = "POUVOIR", aura = "AURA", onde = "ONDE", lot = "PACK" }
type Carte = { offre: any, cadre: Frame, robux: TextButton, tRobux: TextLabel, cristaux: TextButton?, tCristaux: TextLabel?, gain: TextLabel?, prix: number? }
local cartes: { Carte } = {}

local function agir(action: string, id: string)
	if BoutiquePremium.surAction then
		BoutiquePremium.surAction(action, id)
	end
end

for _, q in PAGES do
	for _, o in Premium.offres do
		if not q.genres[o.genre] then
			continue
		end
		local f = cadre({ Name = o.id, Size = px(LARGEUR, HAUTEUR), BackgroundColor3 = if o.arc then BLANC else o.couleur:Lerp(K.noir, 0.18) }, pages[q.nom], 12, 3.5)
		Interface.plots(f, LARGEUR, HAUTEUR, 46, 0.5)
		local degrade = creer("UIGradient", { Rotation = 70, Color = if o.arc then EffetsGants.ARC else ColorSequence.new(BLANC, Color3.fromRGB(120, 112, 140)) }, f)
		if o.arc then
			table.insert(arcs, degrade)
		end
		texte({ Position = px(7, 8), Size = px(LARGEUR - 14, 29), Text = o.nom }, f)
		if o.genre == "aura" then
			dessinerAura(o, f)
		elseif o.genre == "onde" then
			dessinerOnde(o, f)
		elseif o.chance then
			dessinerTaux(o, f)
		else
			Interface.icone(o.icone, { AnchorPoint = Vector2.new(0.5, 0.5), Position = px(LARGEUR / 2, 122), Size = px(128, 128), Rotation = -6 }, f)
			if o.secondes and o.secondes > 1000 then -- le plus gros lot montre plus de billets
				for i, d in if o.secondes > 4000 then { { -44, 34 }, { 44, 34 } } else { { 34, 34 } } do
					Interface.icone(o.icone, { AnchorPoint = Vector2.new(0.5, 0.5), Position = px(LARGEUR / 2 + d[1], 122 + d[2]), Size = px(74, 74), Rotation = i * 14 - 8, ZIndex = 3 }, f)
				end
			end
		end
		local b = cadre({ Position = px(8, 208), Size = px(LARGEUR - 16, 58), BackgroundColor3 = K.noir, BackgroundTransparency = 0.4 }, f, 8)
		local c: Carte = { offre = o, cadre = f } :: any
		if o.genre == "lot" then
			c.gain = texte({ Name = "Contenu", Position = px(5, 5), Size = px(LARGEUR - 26, 27), Text = "", TextColor3 = if o.donne then K.cristal else K.argent }, b, 2.4)
			texte({ Position = px(5, 35), Size = px(LARGEUR - 26, 17), Text = o.texte }, b, 1.5)
		else
			texte({ Position = px(5, 4), Size = px(LARGEUR - 26, 50), Text = o.texte .. (if o.recharge then `. Recharge {o.recharge} s` else ""), TextWrapped = true }, b, 1.5)
		end
		c.robux, c.tRobux = Interface.bouton({ Name = "Robux", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = px(LARGEUR - 16, 42) }, f, K.vert, "")
		c.robux.Activated:Connect(function()
			agir(if Premium.possede(moi, o.id) then "equiper" else "robux", o.id)
		end)
		if o.cristaux then
			c.cristaux, c.tCristaux = Interface.bouton({ Name = "Cristaux", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -53), Size = px(LARGEUR - 16, 34) }, f, K.bleu, `OU {o.cristaux} CRISTAUX`, { plots = false })
			c.cristaux.Activated:Connect(function()
				agir("cristaux", o.id)
			end)
		else
			texte({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -58), Size = px(LARGEUR - 24, 20), Text = NOMS[o.genre] .. (if o.genre == "lot" then "" elseif o.genre == "passe" then " PERMANENT" else ", RIEN QUE DU STYLE"), TextColor3 = BLANC }, f, 2)
		end
		table.insert(cartes, c)
	end
end

-- bas de la fenêtre : la règle du jeu, et les vrais taux
local tNote = texte({ Name = "Note", Position = px(6, 404), Size = px(560, 22), Text = "", TextXAlignment = Enum.TextXAlignment.Left }, corps, 2)
local bTaux = Interface.bouton({ Name = "VoirTaux", Position = px(586, 392), Size = px(188, 44) }, corps, K.bleu, "TAUX DE DROP")
bTaux.Activated:Connect(function()
	Interface.ouvrir("Mondes")
end)

---------------------------------------------------------------- mises à jour
local function prixTexte(c: Carte): string
	local o = c.offre
	if o.produit == 0 then
		return if studio then `TEST ({BoutiquePremium.ROBUX}{o.robux})` else "BIENTÔT"
	end
	return if c.prix then `{BoutiquePremium.ROBUX}{c.prix}` else "..."
end

function BoutiquePremium.maj()
	if not fenetre.cadre.Visible then
		return
	end
	local hasard, cristaux = moi:GetAttribute("Hasard") == true, moi:GetAttribute("Cristaux") or 0
	local revenu = Creatures.total(Creatures.lire(moi:GetAttribute("Enclos")))
	local rang = {}
	for _, c in cartes do
		local o = c.offre
		local possede = Premium.possede(moi, o.id)
		local champ = Premium.CHAMPS[o.genre]
		-- hasard payant interdit : l'offre disparaît, sauf si elle s'obtient aussi en jouant
		local visible = hasard or not o.hasard or possede or o.cristaux ~= nil
		c.cadre.Visible = visible
		if visible then
			local page = c.cadre.Parent :: ScrollingFrame
			rang[page] = (rang[page] or 0) + 1
			c.cadre.Position = px(4 + (rang[page] - 1) * (LARGEUR + 12), 4)
			page.CanvasSize = px(rang[page] * (LARGEUR + 12) + 4, 0)
		end
		if possede then
			local porte = champ and moi:GetAttribute(champ) == o.id
			c.tRobux.Text = if not champ then "ACHETÉ" elseif porte then "ÉQUIPÉ" else "ÉQUIPER"
			c.robux.BackgroundColor3 = if not champ or porte then K.bleu else K.gris
			c.robux.Visible = true
		else
			c.tRobux.Text = prixTexte(c)
			c.robux.BackgroundColor3 = if o.produit == 0 and not studio then K.gris else K.vert
			c.robux.Visible = hasard or not o.hasard
		end
		if c.cristaux then
			c.cristaux.Visible = not possede
			c.cristaux.BackgroundColor3 = if cristaux >= o.cristaux then K.bleu else K.gris
		end
		if c.gain then
			local argent, donne = Premium.contenu(o, revenu)
			c.gain.Text = if donne > 0 then `+{donne} CRISTAUX` else "+$" .. Economie.format(argent)
		end
	end
	for _, q in PAGES do
		onglets[q.nom].texte.Parent.Visible = rang[pages[q.nom]] ~= nil
	end
	if not rang[pages[active]] then
		montrer("Passes")
	end
	tNote.Text = if active == "Argent" then "Achète gants et dés dorés, qui montent aussi ta chance." elseif active == "Pouvoirs" then "Un seul pouvoir à la fois. Touche R pour l'activer." elseif active == "Style" then "Aucun avantage : seulement pour le style." else "Tu peux finir tous les mondes sans payer."
end
fenetre.maj = BoutiquePremium.maj
for _, q in PAGES do
	pages[q.nom]:GetPropertyChangedSignal("Visible"):Connect(BoutiquePremium.maj)
end

-- Vrais prix, demandés à Roblox (ils changent selon le pays du joueur).
task.spawn(function()
	for _, c in cartes do
		local o = c.offre
		if o.produit ~= 0 then
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfoAsync(o.produit, if o.genre == "lot" then Enum.InfoType.Product else Enum.InfoType.GamePass)
			end)
			c.prix = if ok and info then info.PriceInRobux else nil
			BoutiquePremium.maj()
		end
	end
end)

function BoutiquePremium.page(nom: string)
	montrer(nom)
	BoutiquePremium.maj()
end

RunService.RenderStepped:Connect(function()
	if fenetre.cadre.Visible and active == "Style" then
		for i, g in arcs do
			g.Rotation = (os.clock() * 90 + i * 40) % 360
		end
		for _, a in animees do
			local x = a.cadre.Position.X.Offset - pages.Style.CanvasPosition.X / Interface.echelle()
			if x > -LARGEUR and x < 778 then
				a.f(os.clock())
			end
		end
	end
end)
montrer("Passes")

return BoutiquePremium
