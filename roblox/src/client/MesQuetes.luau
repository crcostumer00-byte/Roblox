-- Fenêtre « Quêtes du jour » et fenêtre de retour (ce que l'enclos a gagné pendant l'absence).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Creatures = require(Partage.Creatures)
local Economie = require(Partage.Economie)
local Quetes = require(Partage.Quetes)
local Interface = require(script.Parent.Interface)
local K = Interface.COULEURS
local creer, cadre, texte = Interface.creer, Interface.cadre, Interface.texte
local px = UDim2.fromOffset
local moi = Players.LocalPlayer
local GAUCHE, DROITE = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

local MesQuetes = { surReclamer = nil } -- (rang de la quête, 4 pour le coffre)

local LARGEUR, LIGNE = 660, 84
local fenetre = Interface.fenetre("Quetes", "Quêtes du jour", K.violet, LARGEUR, 456)
local corps = fenetre.corps
Interface.icone("quete", { Position = px(12, -12), Size = px(64, 64), Rotation = -6, ZIndex = 5 }, fenetre.tete)
fenetre.titre.Position = px(86, 9)
fenetre.titre.Size = px(260, 34)
local tReste = texte({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -60, 0, 15), Size = px(240, 22), Text = "", TextXAlignment = DROITE }, fenetre.tete, 2)

local function prime(parent, x: number, couleur: Color3, icone: string): TextLabel
	Interface.icone(icone, { Position = px(x, 47), Size = px(28, 28) }, parent)
	return texte({ Position = px(x + 32, 49), Size = px(78, 24), Text = "", TextColor3 = couleur, TextXAlignment = GAUCHE }, parent, 2)
end

local lignes = {}
for i = 1, 4 do
	local coffre = i == 4
	local f = cadre({ Name = "Quete" .. i, Position = px(4, 4 + (i - 1) * (LIGNE + 10)), Size = px(LARGEUR - 36, LIGNE), BackgroundColor3 = if coffre then K.jaune:Lerp(K.noir, 0.55) else K.fond2 }, corps, 12, 3)
	local titre = texte({ Position = px(14, 8), Size = px(420, 28), Text = "", TextXAlignment = GAUCHE }, f, 2.5)
	local fond = cadre({ Position = px(14, 48), Size = px(210, 24), BackgroundColor3 = K.noir }, f, 12, 2)
	local plein = cadre({ Size = UDim2.fromScale(0, 1), BackgroundColor3 = K.vert }, fond, 12)
	creer("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 190)) }, plein)
	local compte = texte({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = px(200, 21), Text = "", ZIndex = 3 }, fond, 2)
	local cristaux = prime(f, 238, K.cristal, "cristal")
	local argent = nil
	if not coffre then
		argent = prime(f, 330, K.argent, "argent")
	end
	local b, legende = Interface.penche({ Name = "Reclamer" .. i, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = px(166, 54) }, f, K.vert, "")
	b.Activated:Connect(function()
		if MesQuetes.surReclamer then
			MesQuetes.surReclamer(i)
		end
	end)
	lignes[i] = { titre = titre, plein = plein, compte = compte, cristaux = cristaux, argent = argent, bouton = b, legende = legende }
end

local function lire(): (Quetes.Etat, number)
	local horloge = workspace:GetServerTimeNow()
	return Quetes.lire(moi:GetAttribute("Quetes"), Quetes.jour(horloge)), horloge
end

local function chrono(horloge: number)
	tReste.Text = "NOUVELLES DANS " .. Quetes.duree(Quetes.reste(horloge))
end

-- Combien de récompenses attendent. Met aussi la fenêtre à jour.
local pretesAvant: { [number]: boolean }, jourVu = {}, nil
local annonces = 0
function MesQuetes.maj(): number
	local e, horloge = lire()
	if jourVu ~= e.jour then
		jourVu, pretesAvant = e.jour, {}
	end
	local jour = Quetes.duJour(e.jour)
	local revenu = Creatures.total(Creatures.lire(moi:GetAttribute("Enclos")))
	local pretes = 0
	chrono(horloge)
	for i, l in lignes do
		local prete, cristaux, argent = Quetes.prete(e, i), Quetes.prime(e, i, revenu)
		local fait, but
		if i == 4 then
			fait, but = 0, 3
			for k = 1, 3 do
				fait += if e.recues[k] then 1 else 0
			end
			l.titre.Text = if e.serie > 0 then `Coffre du jour  •  série de {e.serie} jour{if e.serie > 1 then "s" else ""}` else "Coffre du jour"
		else
			fait, but = e.faits[i], jour[i].but
			l.titre.Text = jour[i].texte
			l.argent.Text = "+" .. Economie.format(argent)
		end
		l.cristaux.Text = "+" .. cristaux
		l.compte.Text = `{fait} / {but}`
		l.plein.Size = UDim2.fromScale(fait / but, 1)
		l.plein.Visible = fait > 0
		l.legende.Text = if e.recues[i] then "REÇU" elseif prete then "PRENDRE" else "EN COURS"
		l.bouton.BackgroundColor3 = if prete then K.vert elseif e.recues[i] then K.bleu else K.gris
		pretes += if prete then 1 else 0
		if prete and not pretesAvant[i] then
			annonces += 1
		end
		pretesAvant[i] = prete
	end
	return pretes
end
fenetre.maj = MesQuetes.maj

-- « QUÊTE FINIE » : affiché dès que le joueur est revenu du voyage de l'onde.
function MesQuetes.annoncer()
	if annonces > 0 then
		annonces = 0
		Interface.annoncer("QUÊTE FINIE !", K.jaune)
	end
end

---------------------------------------------------------------- retour après une absence
local retour = Interface.fenetre("Absence", "Bon retour !", K.orange, 460, 300)
texte({ Position = px(16, 2), Size = px(400, 26), Text = "Pendant ton absence, ton enclos a gagné :" }, retour.corps, 2)
local tGain = texte({ Name = "Gain", Position = px(16, 36), Size = px(400, 66), Text = "", TextColor3 = K.argent }, retour.corps, 4)
local tDuree = texte({ Position = px(16, 108), Size = px(400, 22), Text = "" }, retour.corps, 2)
local bSuper = Interface.penche({ Name = "Super", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 148), Size = px(230, 60) }, retour.corps, K.vert, "SUPER !")
bSuper.Activated:Connect(function()
	Interface.ouvrir(nil)
end)

-- Vrai si la fenêtre vient de s'ouvrir.
local vue = nil
function MesQuetes.absence(): boolean
	local gain, duree = moi:GetAttribute("GainAbsence") or 0, moi:GetAttribute("Absence") or 0
	if gain <= 0 or vue == gain then
		return false
	end
	vue = gain
	tGain.Text = "+$" .. Economie.format(gain)
	tDuree.Text = "Absence comptée : " .. Quetes.duree(duree)
	if Interface.ouverte() ~= "Absence" then
		Interface.ouvrir("Absence")
	end
	return true
end

return MesQuetes
