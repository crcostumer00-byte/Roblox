-- Boutique Robux : passes, pouvoirs, style (auras et ondes), argent et cristaux. Le prix affiché vient de Roblox.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Creatures = require(Partage.Creatures)
local Economie = require(Partage.Economie)
local Premium = require(Partage.Premium)
local Appareil = require(script.Parent.Appareil)
local Etal = require(script.Parent.Etal)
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

local PAGES = {
	{ nom = "Passes", icone = "couronne", genres = { passe = true }, colonnes = 2, hauteur = 176, couleur = K.orange, note = "Tu peux finir tous les mondes sans payer." },
	{ nom = "Pouvoirs", icone = "eclair", genres = { pouvoir = true }, colonnes = 2, hauteur = 176, couleur = K.bleu, note = "Un seul pouvoir à la fois. " .. if Appareil.tactile then "Touche son bouton pour l'activer." else "Touche R pour l'activer." },
	{ nom = "Style", icone = "etoile", genres = { aura = true, onde = true }, couleur = K.rose, note = "Aucun avantage : seulement pour le style." },
	{ nom = "Argent", icone = "argent", genres = { lot = true }, colonnes = 3, hauteur = 176, couleur = K.vert, note = "Achète gants et dés dorés, qui montent aussi ta chance." },
}
local onglets = {}
for i, q in PAGES do
	onglets[i] = { nom = q.nom, icone = q.icone, couleur = q.couleur }
end
table.insert(onglets, { nom = "Gants", icone = "gant", couleur = K.violet, action = function()
	Interface.ouvrir("Boutique")
end })
local etal = Etal.nouveau("Premium", "Boutique Robux", K.jaune, "couronne", onglets)
local fenetre, corps = etal.fenetre, etal.corps
local pages = {}
for _, q in PAGES do
	pages[q.nom] = etal.grille(q.nom, q.colonnes, q.hauteur)
	pages[q.nom].Size = px(572, 376) -- la règle du jeu et les vrais taux tiennent dessous
end

---------------------------------------------------------------- illustrations. Chacune remplit la scène et rend de quoi s'animer.
type Animation = ((number) -> ())?
local function vitrine(parent): (ViewportFrame, Camera)
	local v = creer("ViewportFrame", { Size = part(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(190, 176, 196), LightColor = Color3.fromRGB(255, 244, 230), LightDirection = Vector3.new(-1, -1.4, 0.7) }, parent)
	local c = creer("Camera", { FieldOfView = 34 }, v)
	v.CurrentCamera = c
	return v, c
end
-- Aura : la silhouette du joueur, et des éclats qui montent autour de lui (une vitrine n'affiche pas les vraies particules).
local function dessinerAura(o, f): Animation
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
	return function(t: number)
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
end
-- Onde : le vrai poing du jeu.
local function dessinerOnde(o, f): Animation
	local v, camera = vitrine(f)
	local m = creer("Model", {}, v)
	local poser = Voyage.onde(m, o.couleur, 1, o, true)
	camera.CFrame = CFrame.lookAt(Vector3.new(-12.5, 5.5, -15), Vector3.new(0, 0, 3.6))
	return function(t: number)
		poser(CFrame.Angles(0, math.sin(t * 0.8) * 0.3, 0), 1 + t % 1000)
	end
end
-- Chance : les cinq taux avant et après, comme Roblox le demande avant tout achat qui touche au hasard.
local function dessinerTaux(o, f)
	texte({ Position = px(6, 0), Size = px(260, 21), Text = "TAUX DE BASE, TIR NORMAL", TextColor3 = K.jaune }, f, 2.2)
	local avant, apres = Creatures.taux(Creatures.raretes, 1), Creatures.taux(Creatures.raretes, o.chance)
	for i, r in Creatures.raretes do
		local l = cadre({ Position = px(6, 25 + (i - 1) * 30), Size = px(260, 27), BackgroundColor3 = r.couleur:Lerp(K.noir, 0.5) }, f, 6, 2)
		texte({ Position = px(9, 5), Size = px(100, 17), Text = r.nom, TextColor3 = r.couleur:Lerp(BLANC, 0.4), TextXAlignment = Enum.TextXAlignment.Left }, l, 2)
		texte({ Position = px(112, 5), Size = px(140, 17), Text = `{Economie.pourcent(avant[i])} > {Economie.pourcent(apres[i])}`, TextXAlignment = Enum.TextXAlignment.Right }, l, 2)
	end
end
-- Icône ; les plus gros lots montrent plus de billets. t : côté.
local function dessinerIcone(o, f, t: number)
	if o.secondes and o.secondes > 1000 then
		for i, d in if o.secondes > 4000 then { { -0.4, 0.2 }, { 0.4, 0.2 } } else { { 0.34, 0.22 } } do
			Interface.icone(o.icone, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, d[1] * t, 0.5, d[2] * t), Size = px(t * 0.62, t * 0.62), Rotation = i * 14 - 8 }, f)
		end
	end
	Interface.icone(o.icone, { AnchorPoint = Vector2.new(0.5, 0.5), Position = part(0.5, 0.5), Size = px(t, t), Rotation = -6, ZIndex = 2 }, f)
end
local function dessiner(o, f, grand: boolean): Animation
	if o.genre == "aura" then
		return dessinerAura(o, f)
	elseif o.genre == "onde" then
		return dessinerOnde(o, f)
	elseif o.chance and grand then
		dessinerTaux(o, f)
	else
		dessinerIcone(o, f, if grand then 156 elseif o.genre == "lot" then 104 else 112)
	end
	return nil
end

---------------------------------------------------------------- tuiles
local NOMS = { passe = "POUR TOUJOURS", pouvoir = "POUVOIR", aura = "AURA", onde = "ONDE", lot = "PACK" }
type Offre = { offre: any, tuile: Etal.Tuile, page: string, prix: number?, retire: boolean? }
local cartes: { Offre } = {}
local choix: { [string]: Offre } = {}
local exposee: any, animer: Animation = nil, nil

local function vive(c: Color3): Color3 -- les couleurs du catalogue, en plus gai
	local t, s, v = c:ToHSV()
	return Color3.fromHSV(t, math.min(s, 0.78), math.max(v, 0.96))
end
local function agir(action: string, id: string)
	if BoutiquePremium.surAction then
		BoutiquePremium.surAction(action, id)
	end
end
for _, q in PAGES do
	local rang = 0
	for _, o in Premium.offres do
		if q.genres[o.genre] then
			rang += 1
			local t = Etal.tuile(pages[q.nom], rang, { id = o.id, nom = o.nom, couleur = vive(o.couleur), arc = o.arc })
			local a = dessiner(o, t.place, false)
			if a then
				a(1.7)
			end
			local c: Offre = { offre = o, tuile = t, page = q.nom }
			t.cadre.Activated:Connect(function()
				choix[q.nom] = c
				BoutiquePremium.maj()
			end)
			choix[q.nom] = choix[q.nom] or c
			table.insert(cartes, c)
		end
	end
end
etal.bPrix.Activated:Connect(function()
	local c = choix[etal.active :: string]
	if c then
		agir(if Premium.possede(moi, c.offre.id) then "equiper" else "robux", c.offre.id)
	end
end)
etal.bSecond.Activated:Connect(function()
	local c = choix[etal.active :: string]
	if c then
		agir("cristaux", c.offre.id)
	end
end)

-- bas de la fenêtre : la règle du jeu, et les vrais taux
local tNote = texte({ Name = "Note", Position = px(8, 474), Size = px(376, 24), Text = "", TextXAlignment = Enum.TextXAlignment.Left }, corps, 2.4)
local bTaux = Interface.bouton({ Name = "VoirTaux", Position = px(396, 466), Size = px(172, 42) }, corps, K.turquoise, "TAUX DE DROP")
bTaux.Activated:Connect(function()
	Interface.ouvrir("Mondes")
end)

---------------------------------------------------------------- mises à jour
local function prixTexte(c: Offre): string
	local o = c.offre
	if o.produit == 0 and studio then
		return `TEST ({BoutiquePremium.ROBUX}{o.robux})`
	elseif o.produit == 0 or c.retire then
		return "BIENTÔT"
	end
	return if c.prix then `{BoutiquePremium.ROBUX}{c.prix}` else "..."
end

function BoutiquePremium.maj()
	if not fenetre.cadre.Visible then
		return
	end
	local hasard, cristaux = moi:GetAttribute("Hasard") == true, moi:GetAttribute("Cristaux") or 0
	local revenu = Creatures.total(Creatures.lire(moi:GetAttribute("Enclos")))
	etal.bourse(moi:GetAttribute("Pieces") or 0, cristaux)
	local rang: { [string]: number } = {}
	for _, c in cartes do
		local o, t = c.offre, c.tuile
		local possede = Premium.possede(moi, o.id)
		local champ = Premium.CHAMPS[o.genre]
		-- hasard payant interdit : l'offre disparaît, sauf si elle s'obtient aussi en jouant
		local visible = hasard or not o.hasard or possede or o.cristaux ~= nil
		t.cadre.Visible = visible
		if visible then
			rang[c.page] = (rang[c.page] or 0) + 1
			t.ranger(rang[c.page])
			if not choix[c.page].tuile.cadre.Visible then
				choix[c.page] = c
			end
		end
		local porte = champ and moi:GetAttribute(champ) == o.id
		t.tPied.Text = if possede then (if not champ then "ACHETÉ" elseif porte then "ÉQUIPÉ" else "À TOI") elseif hasard or not o.hasard then prixTexte(c) else `{o.cristaux} CRISTAUX`
		t.pied.BackgroundColor3 = if possede then (if not champ or porte then K.bleu else K.violet) elseif c.retire or o.produit == 0 and not studio then K.gris else K.vert
	end
	for _, q in PAGES do
		etal.onglets[q.nom].bouton.Visible = rang[q.nom] ~= nil
	end
	if not rang[etal.active :: string] then
		return etal.montrer("Passes")
	end
	for _, c in cartes do
		c.tuile.choisie(choix[c.page] == c)
	end
	for _, q in PAGES do
		tNote.Text = if q.nom == etal.active then q.note else tNote.Text
	end

	local c = choix[etal.active :: string]
	local o = c.offre
	if exposee ~= c then
		exposee, animer = c, nil
		etal.exposer({ nom = o.nom, ruban = NOMS[o.genre], teinteRuban = if o.arc then K.rose else vive(o.couleur):Lerp(K.noir, 0.2), couleur = vive(o.couleur), arc = o.arc }, function(scene)
			animer = dessiner(o, scene, true)
		end)
		if animer then
			animer(1.7)
		end
	end
	local possede, champ = Premium.possede(moi, o.id), Premium.CHAMPS[o.genre]
	local porte = champ and moi:GetAttribute(champ) == o.id
	etal.disposer(o.cristaux ~= nil and not possede)
	if o.genre == "lot" then
		local argent, donne = Premium.contenu(o, revenu)
		etal.tInfos.Text = (if donne > 0 then `+{donne} CRISTAUX` else "+$" .. Economie.format(argent)) .. "\n" .. o.texte
	else
		etal.tInfos.Text = o.texte .. (if o.recharge then `. Recharge {o.recharge} s` else "")
	end
	etal.tPrix.Text = if possede then (if not champ then "ACHETÉ" elseif porte then "ÉQUIPÉ" else "ÉQUIPER") else prixTexte(c)
	etal.bPrix.BackgroundColor3 = if possede then (if not champ or porte then K.bleu else K.orange) elseif c.retire or o.produit == 0 and not studio then K.gris else K.vert
	etal.bPrix.Visible = possede or hasard or not o.hasard
	if o.cristaux then
		etal.tSecond.Text = `OU {o.cristaux} CRISTAUX`
		etal.bSecond.BackgroundColor3 = if cristaux >= o.cristaux then K.bleu else K.gris
	end
end
fenetre.maj = BoutiquePremium.maj
etal.surOnglet = BoutiquePremium.maj

-- Vrais prix, demandés à Roblox (ils changent selon le pays du joueur). Une offre sans prix (pas de réponse, ou pas en
-- vente) est redemandée plus tard : la mettre en vente l'ouvre sans quitter la partie.
task.spawn(function()
	for essai = 1, 30 do
		local reste = false
		for _, c in cartes do
			local o = c.offre
			if o.produit ~= 0 and not c.prix then
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfoAsync(o.produit, if o.genre == "lot" then Enum.InfoType.Product else Enum.InfoType.GamePass)
				end)
				if ok and info then
					c.retire = info.IsForSale == false or info.PriceInRobux == nil
					c.prix = if c.retire then nil else info.PriceInRobux
				end
				reste = reste or not c.prix
				BoutiquePremium.maj()
			end
		end
		if not reste then
			return
		end
		task.wait(if essai == 1 then 5 else 60)
	end
end)

function BoutiquePremium.page(nom: string)
	etal.montrer(nom)
end

RunService.RenderStepped:Connect(function()
	if fenetre.cadre.Visible then
		local t = os.clock()
		etal.rayons.Rotation = t * 9 % 360
		if animer then
			animer(t)
		end
	end
end)
etal.montrer("Passes")

return BoutiquePremium
