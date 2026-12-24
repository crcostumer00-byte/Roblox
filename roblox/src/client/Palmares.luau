-- Classement : une fenêtre, et deux grands panneaux en bois au bord de l'allée centrale.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Config = require(Partage.Config)
local Economie = require(Partage.Economie)
local Quetes = require(Partage.Quetes)
local Bestiaire = require(script.Parent.Bestiaire)
local Interface = require(script.Parent.Interface)
local K = Interface.COULEURS
local creer, cadre, texte = Interface.creer, Interface.cadre, Interface.texte
local px = UDim2.fromOffset
local moi = Players.LocalPlayer
local GAUCHE, DROITE = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles

local Palmares = {}
local carte = workspace:WaitForChild("Carte")

local TABLEAUX = {
	{ nom = "Portee", titre = "PORTÉE", icone = "portee", couleur = K.portee, avant = "", apres = "" },
	{ nom = "Revenu", titre = "REVENU", icone = "argent", couleur = K.argent, avant = "$", apres = "/s" },
}
local PODIUM = { Color3.fromRGB(255, 204, 50), Color3.fromRGB(206, 214, 230), Color3.fromRGB(224, 142, 82) }
local N = Config.CLASSEMENT_LIGNES

-- Colonne de lignes : rang, nom, valeur. Renvoie de quoi la remplir.
local function colonne(parent, x: number, y: number, l: number, h: number, t)
	local lignes = {}
	for i = 1, N do
		local f = cadre({ Position = px(x, y + (i - 1) * h), Size = px(l, h - 4), BackgroundColor3 = K.fond2, Visible = false }, parent, 7, 2)
		local rang = cadre({ Position = px(4, 3), Size = px(h - 10, h - 10), BackgroundColor3 = PODIUM[i] or K.fond }, f, 0.5, 2)
		texte({ Size = UDim2.fromScale(1, 0.84), Position = UDim2.fromScale(0, 0.08), Text = tostring(i) }, rang, 2)
		lignes[i] = {
			cadre = f,
			nom = texte({ Position = px(h + 4, 4), Size = px(l * 0.56 - h, h - 12), Text = "", TextXAlignment = GAUCHE }, f, 2),
			valeur = texte({ Position = px(l * 0.58, 4), Size = px(l * 0.42 - 10, h - 12), Text = "", TextColor3 = t.couleur, TextXAlignment = DROITE }, f, 2),
		}
	end
	return function()
		local liste = Quetes.lireClassement(carte:GetAttribute("Classement" .. t.nom))
		for i, g in lignes do
			local e = liste[i]
			g.cadre.Visible = e ~= nil
			if e then
				g.nom.Text = e.nom
				g.valeur.Text = t.avant .. Economie.format(e.valeur) .. t.apres
				g.cadre.BackgroundColor3 = if e.id == moi.UserId then K.violet else K.fond2
			end
		end
	end
end

---------------------------------------------------------------- fenêtre
local fenetre = Interface.fenetre("Classement", "Classement", K.jaune, 720, 512)
Interface.icone("coupe", { Position = px(12, -12), Size = px(64, 64), Rotation = -6, ZIndex = 5 }, fenetre.tete)
fenetre.titre.Position = px(86, 9)
local remplir = {}
for i, t in TABLEAUX do
	local x = 4 + (i - 1) * 348
	Interface.icone(t.icone, { Position = px(x + 84, 0), Size = px(34, 34) }, fenetre.corps)
	texte({ Position = px(x + 126, 1), Size = px(140, 32), Text = t.titre, TextColor3 = t.couleur, TextXAlignment = GAUCHE }, fenetre.corps, 2.5)
	table.insert(remplir, colonne(fenetre.corps, x, 42, 338, 38, t))
end

local function maj()
	for _, f in remplir do
		f()
	end
end
fenetre.maj = maj
for _, t in TABLEAUX do
	carte:GetAttributeChangedSignal("Classement" .. t.nom):Connect(maj)
end

---------------------------------------------------------------- panneaux du village
Palmares.PLACES = { CF(-27, 0.5, -76) * A(0, math.rad(-14), 0), CF(27, 0.5, -76) * A(0, math.rad(14), 0) } -- la face regarde vers les toriis
local BOIS, SOMBRE, TUILE, ROUGE = Color3.fromRGB(128, 78, 48), Color3.fromRGB(70, 40, 34), Color3.fromRGB(56, 50, 104), Color3.fromRGB(196, 38, 36)
function Palmares.construire()
	local dossier = creer("Model", { Name = "Classement" }, workspace)
	for i, t in TABLEAUX do
		local p = { parent = dossier, origine = Palmares.PLACES[i], pieces = {} }
		local function bloc(taille: Vector3, cf: CFrame, couleur: Color3, matiere: Enum.Material?, forme: string?): BasePart
			local o = Bestiaire.piece(p, taille, cf, couleur, forme or "bloc")
			o.Material = matiere or Enum.Material.WoodPlanks
			o.CanCollide = true
			return o
		end
		for _, x in { -8.6, 8.6 } do
			bloc(V(1.3, 15.4, 1.3), CF(x, 7.7, 0), ROUGE, Enum.Material.Wood)
			bloc(V(2, 1.2, 2), CF(x, 0.6, 0), SOMBRE, Enum.Material.Slate)
		end
		bloc(V(16.4, 11.6, 0.8), CF(0, 8, 0), BOIS)
		bloc(V(18.4, 0.7, 1.2), CF(0, 2, 0), SOMBRE)
		bloc(V(18.4, 0.7, 1.2), CF(0, 14, 0), SOMBRE)
		for _, s in { -1, 1 } do -- petit toit
			bloc(V(22, 2.4, 3), CF(0, 16, s * 1.5) * A(0, if s > 0 then math.pi else 0, 0), TUILE, Enum.Material.ClayRoofTiles, "coin")
		end
		bloc(V(23, 0.7, 0.9), CF(0, 17.3, 0), TUILE:Lerp(K.noir, 0.35), Enum.Material.SmoothPlastic)
		local toile = bloc(V(15.6, 10.8, 0.2), CF(0, 8, -0.5), K.fond, Enum.Material.SmoothPlastic)
		local g = creer("SurfaceGui", { Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 40, LightInfluence = 0.2, MaxDistance = 220 }, toile)
		Interface.icone(t.icone, { Position = px(120, 8), Size = px(52, 52) }, g)
		texte({ Position = px(186, 8), Size = px(330, 52), Text = "TOP " .. t.titre, TextColor3 = t.couleur, TextXAlignment = GAUCHE }, g, 3)
		table.insert(remplir, colonne(g, 14, 70, 596, 36, t))
	end
	maj()
end

return Palmares
