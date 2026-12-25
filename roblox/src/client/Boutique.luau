-- Boutique : gants, attaques et dés. On touche une tuile, elle s'expose en grand dans la vitrine, et on l'achète là.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Attaques = require(Partage.Attaques)
local Creatures = require(Partage.Creatures)
local Economie = require(Partage.Economie)
local Objets = require(Partage.Objets)
local Etal = require(script.Parent.Etal)
local Figurine = require(script.Parent.Figurine)
local Interface = require(script.Parent.Interface)
local Portrait = require(script.Parent.Portrait)
local K, ARC = Interface.COULEURS, Interface.ARC
local creer, cadre, texte = Interface.creer, Interface.cadre, Interface.texte
local px, part = UDim2.fromOffset, UDim2.fromScale
local BLANC = Color3.new(1, 1, 1)
local moi = Players.LocalPlayer

local Boutique = { surObjet = nil, surDe = nil, surEssai = nil }

local etal = Etal.nouveau("Boutique", "Boutique", K.rose, "boutique", {
	{ nom = "Gants", icone = "gant", couleur = K.orange },
	{ nom = "Attaques", icone = "eclair", couleur = K.bleu },
	{ nom = "Dés", icone = "de", couleur = K.vert },
	{ nom = "Robux", icone = "couronne", couleur = K.violet, action = function()
		Interface.ouvrir("Premium")
	end },
})
local fenetre = etal.fenetre
Boutique.bAcheter = etal.bPrix
local pages = { gant = etal.grille("Gants"), attaque = etal.grille("Attaques", 4, 201) }
local LUMIERE = { BackgroundTransparency = 1, Ambient = Color3.fromRGB(196, 182, 206), LightColor = Color3.fromRGB(255, 244, 230), LightDirection = Vector3.new(-1, -1.4, 0.7) }

local COMMUN = Color3.fromRGB(140, 226, 84) -- les objets communs : vert pomme plutôt que gris
local function couleurDe(genre: string, o): (Color3, any)
	local r = if genre == "gant" then Objets.raretes[o.rarete] else Creatures.raretes[o.rarete]
	return if o.rarete == 1 then COMMUN else r.couleur, r
end

---------------------------------------------------------------- tuiles
type Article = { objet: any, genre: string, rang: number, tuile: Etal.Tuile, cache: Frame?, image: ViewportFrame }
local articles: { Article } = {}
local choix: { [string]: Article } = {} -- article exposé, pour chaque page
local exposee = "" -- ce que montre la vitrine en ce moment

local function regarder(p: Vector3): CFrame -- la caméra d'une figurine
	return CFrame.lookAt(Vector3.new(11.6, p.Y + 1.7, p.Z - 5.4), Vector3.new(p.X * 0.5, p.Y + 0.35, p.Z - 0.6))
end
local function pose(id: string, parent: Instance, props): ViewportFrame -- l'attaque à l'instant où elle touche
	for k, v in LUMIERE do
		props[k] = v
	end
	local v = creer("ViewportFrame", props, parent)
	local figurine = Figurine.nouvelle(v)
	v.CurrentCamera = creer("Camera", { FieldOfView = 32, CFrame = regarder(figurine:poser(id, Attaques.attaques[id].touches[1])) }, v)
	return v
end

local function article(genre: string, objet, rang: number): Article
	local couleur, r = couleurDe(genre, objet)
	local t = Etal.tuile(pages[genre], rang, { id = objet.id, nom = objet.nom, couleur = couleur, arc = r.arc })
	local a: Article = { objet = objet, genre = genre, rang = rang, tuile = t } :: any
	if genre == "gant" then
		a.image = Portrait.gant(objet, { Size = part(1, 1) }, t.place, function()
			return false -- immobile dans la grille : il ne tourne que dans la vitrine
		end)
		-- cache : le gant reste secret tant que le joueur n'a pas de quoi le débloquer
		local c = cadre({ Name = "Secret", Position = px(6, 6), Size = px(118, 106), BackgroundColor3 = K.fond2, ZIndex = 5 }, t.cadre, 9)
		creer("UIGradient", { Rotation = 90, Color = ColorSequence.new(BLANC, Color3.fromRGB(190, 170, 220)) }, c)
		texte({ Position = px(0, 8), Size = px(118, 88), Text = "?", TextColor3 = ARC[(rang - 1) % #ARC + 1], ZIndex = 6 }, c, 4.5)
		a.cache = c
	else
		a.image = pose(objet.id, t.place, { Size = part(1, 1) })
	end
	t.cadre.Activated:Connect(function()
		choix[genre] = a
		Boutique.maj()
	end)
	table.insert(articles, a)
	return a
end
for i, g in Objets.gants do
	article("gant", g, i)
end
for i, a in Objets.attaques do
	article("attaque", a, i)
	-- la même pose, en petit, dans la barre du bas
	pose(a.id, Interface.casesAttaques[a.id].contenu, { Position = part(0.04, 0.04), Size = part(0.92, 0.92) })
end

---------------------------------------------------------------- vitrine
local animer: ((number) -> ())? = nil
local function exposer(a: Article, secret: boolean)
	local couleur, r = couleurDe(a.genre, a.objet)
	local o = a.objet
	local cle = `{o.id}|{secret}|{a.genre == "attaque" and moi:GetAttribute("Gant") or ""}`
	if exposee == cle then
		return
	end
	exposee, animer = cle, nil
	etal.exposer({
		nom = if secret then "GANT SECRET" else o.nom, ruban = if a.genre == "gant" then r.nom else `ATTAQUE N° {a.rang}`, teinteRuban = if o.rarete == 1 then K.vert elseif r.arc then K.rose else r.couleur:Lerp(K.noir, 0.18),
		couleur = if secret then K.violet else couleur, arc = r.arc and not secret,
	}, function(scene)
		if secret then
			texte({ Size = part(1, 1), Text = "?", TextColor3 = K.jaune }, scene, 6)
		elseif a.genre == "gant" then
			local v = Portrait.gant(o, { Size = part(1, 1) }, scene, function()
				return fenetre.cadre.Visible and etal.active == "Gants"
			end)
			local camera = v:FindFirstChildOfClass("Camera") :: Camera
			animer = function(t)
				local b = 0.51 + math.sin(t * 0.7) * 0.75
				camera.CFrame = CFrame.lookAt(Vector3.new(math.cos(b) * 5, 1.75, math.sin(b) * 5), Vector3.new(0, -0.28, 0))
			end
		else
			local props = { Size = part(1, 1) }
			for k, x in LUMIERE do
				props[k] = x
			end
			local v = creer("ViewportFrame", props, scene)
			local camera = creer("Camera", { FieldOfView = 34 }, v)
			v.CurrentCamera = camera
			local figurine = Figurine.nouvelle(v)
			figurine:habiller(Objets.parId.gant[moi:GetAttribute("Gant") or ""])
			local duree = Attaques.attaques[o.id].duree
			animer = function(t)
				camera.CFrame = regarder(figurine:poser(o.id, math.max(0, t % (duree + 0.9) - 0.35)))
			end
		end
	end)
	if animer then
		animer(os.clock())
	end
	local bonus = if o.portee > 0 then `+{math.floor(o.portee * 100 + 0.5)} % DE PORTÉE` else nil
	etal.tInfos.Text = if secret then `Il se dévoile quand tu as ${Economie.format(o.prix)}`
		elseif a.genre == "attaque" then (bonus or "TON ATTAQUE DE DÉPART")
		else `{o.des} DÉS DE CHANCE` .. (if bonus then "\n" .. bonus else "")
end
etal.bPrix.Activated:Connect(function()
	local a = choix[if etal.active == "Attaques" then "attaque" else "gant"]
	if a and Boutique.surObjet then
		Boutique.surObjet(a.genre, a.objet.id)
	end
end)

---------------------------------------------------------------- dés dorés (payés en cristaux)
local page = etal.libre("Dés")
local plateau = cadre({ Name = "Plateau", Size = px(872, 214), Position = px(0, 4), BackgroundColor3 = BLANC }, page, 16, 4)
Interface.arc(plateau, 10, 14, fenetre.cadre)
Interface.lisere(plateau, 872, 214, 24, 4)
Interface.pois(plateau, 872, 214, 48, 1)
texte({ Position = px(36, 16), Size = px(800, 38), Text = "Dore tes dés : plus de chance à chaque coup !" }, plateau, 3.6)
local grands = {}
for i = 1, Economie.DES_MAX do
	local pas = 800 / Economie.DES_MAX
	for _, dore in { false, true } do
		local d = Interface.de({ AnchorPoint = Vector2.new(0.5, 0.5), Position = px(36 + (i - 0.5) * pas, 124), Size = px(70, 70), Rotation = if i % 2 == 0 then 7 else -7, ZIndex = 2 }, plateau, dore, (i * 2) % 6 + 1)
		grands[i] = grands[i] or {}
		grands[i][if dore then 2 else 1] = d
	end
	texte({ AnchorPoint = Vector2.new(0.5, 0), Position = px(36 + (i - 0.5) * pas, 172), Size = px(60, 22), Text = tostring(i), ZIndex = 2 }, plateau, 2.4)
end
Interface.icone("cristal", { Position = px(196, 232), Size = px(44, 44), Rotation = -8 }, page)
texte({ Position = px(248, 238), Size = px(440, 30), Text = "Chaque coup PARFAIT te donne 1 cristal", TextColor3 = K.cristal, TextXAlignment = Enum.TextXAlignment.Left }, page, 3)
local bDe, tDe = Interface.bouton({ Name = "AcheterDe", Position = px(216, 288), Size = px(440, 74) }, page, K.vert, "", { icone = "de" })
bDe.Activated:Connect(function()
	if Boutique.surDe then
		Boutique.surDe()
	end
end)
if RunService:IsStudio() then -- pour tout essayer sans jouer des heures ; le serveur refuse hors de Studio
	for i, q in { { "TEST STUDIO : ARGENT, PORTÉE", nil, K.violet }, { "TEST : VOIR LEGENDARIO", 4, Creatures.raretes[4].couleur }, { "TEST : VOIR DIVINO", 5, Creatures.raretes[5].couleur } } do
		local b = Interface.bouton({ Name = "Essai" .. (q[2] or ""), Position = px((i - 1) * 294, 378), Size = px(284, 44) }, page, q[3], q[1])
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
	local pieces, cristaux = moi:GetAttribute("Pieces") or 0, moi:GetAttribute("Cristaux") or 0
	local possedes = { attaque = Objets.lire("attaque", moi:GetAttribute("Attaques")), gant = Objets.lire("gant", moi:GetAttribute("Gants")) }
	local porte = { attaque = moi:GetAttribute("Attaque"), gant = moi:GetAttribute("Gant") }
	local achetable = false
	for i = #Objets.gants, 1, -1 do -- dévoilés : ceux qu'il a, ceux d'avant, et tous ceux qu'il a pu s'offrir depuis son arrivée
		local g = Objets.gants[i]
		if possedes.gant[g.id] or pieces >= g.prix then
			devoiles = math.max(devoiles, i)
		end
	end
	for _, a in articles do
		local o, t = a.objet, a.tuile
		if a.cache then
			local secret = a.rang > devoiles
			a.cache.Visible, a.image.Visible, t.nom.Visible = secret, not secret, not secret
		end
		local a_lui, sur_lui = possedes[a.genre][o.id], porte[a.genre] == o.id
		local peut = not a_lui and pieces >= o.prix
		achetable = achetable or peut
		t.tPied.Text = if not a_lui then "$" .. Economie.format(o.prix) elseif sur_lui then "ÉQUIPÉ" else "À TOI"
		t.pied.BackgroundColor3 = if sur_lui and a_lui then K.bleu elseif a_lui then K.violet elseif peut then K.vert else K.gris
		choix[a.genre] = choix[a.genre] or a
		t.choisie(choix[a.genre] == a)
	end
	local dores = moi:GetAttribute("Des") or 0
	local cout = if dores < Economie.DES_MAX then Economie.coutDe(dores) else nil
	if fenetre.cadre.Visible then
		etal.bourse(pieces, cristaux)
		local a = choix[if etal.active == "Attaques" then "attaque" else "gant"]
		if a and etal.active ~= "Dés" then
			local o = a.objet
			exposer(a, a.cache ~= nil and (a.cache :: Frame).Visible)
			etal.disposer(false)
			local a_lui, sur_lui = possedes[a.genre][o.id], porte[a.genre] == o.id
			etal.tPrix.Text = if a_lui then (if sur_lui then "ÉQUIPÉ" else "ÉQUIPER") elseif pieces >= o.prix then `ACHETER ${Economie.format(o.prix)}` else `IL MANQUE ${Economie.format(o.prix - pieces)}`
			etal.bPrix.BackgroundColor3 = if a_lui then (if sur_lui then K.bleu else K.orange) elseif pieces >= o.prix then K.vert else K.gris
		end
		for i, g in grands do
			g[1].Visible, g[2].Visible = i > dores, i <= dores
		end
		tDe.Text = if cout then `DORER UN DÉ : {cout} CRISTAUX` else "TOUS DORÉS !"
		bDe.BackgroundColor3 = if not cout then K.jaune elseif cristaux >= cout then K.vert else K.gris
	end
	return achetable or (cout ~= nil and cristaux >= cout)
end
fenetre.maj = Boutique.maj
etal.surOnglet = Boutique.maj

function Boutique.page(nom: string)
	etal.montrer(nom)
end

RunService.RenderStepped:Connect(function()
	if fenetre.cadre.Visible and etal.active ~= "Dés" then
		local t = os.clock()
		etal.rayons.Rotation = t * 9 % 360
		if animer then
			animer(t)
		end
	end
end)
-- À l'ouverture, la page des gants montre le prochain à acheter.
fenetre.cadre:GetPropertyChangedSignal("Visible"):Connect(function()
	if not fenetre.cadre.Visible then
		return
	end
	local possedes = Objets.lire("gant", moi:GetAttribute("Gants"))
	for i, g in Objets.gants do
		if not possedes[g.id] then
			pages.gant.CanvasPosition = Etal.defilement(pages.gant, i)
			for _, a in articles do
				choix.gant = if a.genre == "gant" and a.rang == i then a else choix.gant
			end
			break
		end
	end
	Boutique.maj()
end)
etal.montrer("Gants")

return Boutique
