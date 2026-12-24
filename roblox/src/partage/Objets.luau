-- Ce qui se débloque à la boutique : attaques et gants. Calculs purs (serveur, client et tests).
-- Le joueur garde ses achats dans des attributs texte : « Eclair,Toupie ».
local Config = require(script.Parent.Config)

local M = Enum.Material
local rgb = Color3.fromRGB

local Objets = {}

-- portee : bonus permanent ajouté dès l'achat (0.1 = +10 %), que l'attaque soit choisie ou non.
Objets.attaques = {
	{ id = "Eclair", nom = "ÉCLAIR", prix = 0, portee = 0, rarete = 1 },
	{ id = "Toupie", nom = "TOUPIE", prix = 300, portee = 0.2, rarete = 1 },
	{ id = "Dragon", nom = "DRAGON MONTANT", prix = 20e3, portee = 0.3, rarete = 2 },
	{ id = "Pluie", nom = "PLUIE DE POINGS", prix = 1.5e6, portee = 0.5, rarete = 2 },
	{ id = "Meteore", nom = "MÉTÉORE", prix = 80e6, portee = 0.75, rarete = 3 },
	{ id = "Seisme", nom = "SÉISME", prix = 6e9, portee = 1, rarete = 4 },
	{ id = "Final", nom = "POING FINAL", prix = 500e9, portee = 1.5, rarete = 5 },
}

-- Raretés des gants : quatre gants dans chacune, et un seul suprême.
Objets.raretes = {
	{ nom = "COMMUN", couleur = rgb(200, 208, 222) },
	{ nom = "RARE", couleur = rgb(70, 168, 255) },
	{ nom = "TRÈS RARE", couleur = rgb(44, 214, 156) },
	{ nom = "ÉPIQUE", couleur = rgb(186, 92, 255) },
	{ nom = "LÉGENDAIRE", couleur = rgb(255, 176, 32) },
	{ nom = "MYTHIQUE", couleur = rgb(255, 60, 100) },
	{ nom = "SUPRÊME", couleur = rgb(255, 255, 255), arc = true },
}

-- portee : bonus tant que le gant est porté ; des : nombre de dés lancés à chaque onde.
-- effets : ce qui vole autour du gant (client/EffetsGants.luau). arc : les couleurs de l'arc-en-ciel défilent sans arrêt.
-- forme : dessin de secours si Roblox refuse le modèle sculpté (client/Gants.luau).
Objets.gants = {
	{ id = "bandes", nom = "BANDES ROUGES", prix = 100, portee = 0, des = 2, rarete = 1, forme = "bandes", materiau = M.Fabric, couleur = rgb(214, 44, 48), accent = rgb(255, 226, 184), effets = { "poussiere" } },
	{ id = "cuir", nom = "GANTS DE CUIR", prix = 300, portee = 0.05, des = 2, rarete = 1, forme = "boxe", materiau = M.SmoothPlastic, couleur = rgb(150, 74, 40), accent = rgb(255, 208, 52), effets = { "poussiere" } },
	{ id = "pierre", nom = "POING DE PIERRE", prix = 1e3, portee = 0.05, des = 3, rarete = 1, forme = "gantelet", materiau = M.Slate, couleur = rgb(132, 130, 142), accent = rgb(104, 176, 70), effets = { "poussiere" } },
	{ id = "bambou", nom = "POINGS DE BAMBOU", prix = 3e3, portee = 0.1, des = 3, rarete = 1, forme = "bambou", materiau = M.Wood, couleur = rgb(134, 184, 82), accent = rgb(196, 52, 44), effets = { "feuilles" } },
	{ id = "fer", nom = "GANTELETS DE FER", prix = 8e3, portee = 0.1, des = 4, rarete = 2, forme = "gantelet", materiau = M.Metal, couleur = rgb(126, 138, 160), accent = rgb(226, 38, 46), effets = { "etincelles" } },
	{ id = "jade", nom = "POING DE JADE", prix = 25e3, portee = 0.15, des = 4, rarete = 2, forme = "royal", materiau = M.Marble, couleur = rgb(40, 178, 134), accent = rgb(255, 204, 70), effets = { "etincelles" }, sillage = rgb(90, 240, 180) },
	{ id = "sakura", nom = "ARMURE SAKURA", prix = 80e3, portee = 0.2, des = 4, rarete = 2, forme = "bambou", materiau = M.SmoothPlastic, couleur = rgb(240, 92, 150), accent = rgb(255, 206, 226), effets = { "petales" }, sillage = rgb(255, 150, 200) },
	{ id = "argile", nom = "POING D'ARGILE", prix = 250e3, portee = 0.2, des = 5, rarete = 2, forme = "boxe", materiau = M.Sandstone, couleur = rgb(224, 112, 62), accent = rgb(40, 110, 220), effets = { "poussiere", "gouttes" }, sillage = rgb(80, 160, 255) },
	{ id = "corail", nom = "POING DE CORAIL", prix = 800e3, portee = 0.25, des = 5, rarete = 3, forme = "glace", materiau = M.SmoothPlastic, couleur = rgb(28, 92, 196), accent = rgb(255, 104, 112), effets = { "bulles" }, sillage = rgb(90, 200, 255) },
	{ id = "glace", nom = "GANTS DE GLACE", prix = 2.5e6, portee = 0.3, des = 5, rarete = 3, forme = "glace", materiau = M.Ice, couleur = rgb(150, 220, 255), accent = rgb(232, 250, 255), effets = { "givre" }, sillage = rgb(150, 230, 255) },
	{ id = "vapeur", nom = "POINGS À VAPEUR", prix = 8e6, portee = 0.35, des = 6, rarete = 3, forme = "gantelet", materiau = M.Metal, couleur = rgb(206, 112, 58), accent = rgb(255, 196, 70), effets = { "fumee" }, sillage = rgb(255, 190, 120) },
	{ id = "cyber", nom = "GANT CYBER", prix = 25e6, portee = 0.35, des = 6, rarete = 3, forme = "gantelet", materiau = M.SmoothPlastic, couleur = rgb(236, 240, 250), accent = rgb(0, 226, 255), effets = { "numerique" }, sillage = rgb(0, 226, 255) },
	{ id = "magma", nom = "POINGS DE MAGMA", prix = 80e6, portee = 0.4, des = 6, rarete = 4, forme = "magma", materiau = M.Basalt, couleur = rgb(56, 34, 44), accent = rgb(255, 110, 30), effets = { "feu", "braises" }, sillage = rgb(255, 120, 40) },
	{ id = "amethyste", nom = "POING D'AMÉTHYSTE", prix = 200e6, portee = 0.45, des = 6, rarete = 4, forme = "glace", materiau = M.SmoothPlastic, couleur = rgb(146, 64, 226), accent = rgb(226, 150, 255), effets = { "etincelles", "aura" }, sillage = rgb(200, 110, 255) },
	{ id = "ogre", nom = "POING D'OGRE", prix = 600e6, portee = 0.5, des = 7, rarete = 4, forme = "boxe", materiau = M.SmoothPlastic, couleur = rgb(86, 168, 62), accent = rgb(244, 232, 200), effets = { "fumee", "aura" }, sillage = rgb(130, 230, 90) },
	{ id = "foudre", nom = "GANT DE FOUDRE", prix = 2e9, portee = 0.55, des = 7, rarete = 4, forme = "gantelet", materiau = M.SmoothPlastic, couleur = rgb(38, 48, 120), accent = rgb(255, 232, 50), effets = { "eclairs" }, sillage = rgb(255, 240, 90) },
	{ id = "or", nom = "GANTS D'OR", prix = 6e9, portee = 0.6, des = 7, rarete = 5, forme = "royal", materiau = M.Foil, couleur = rgb(255, 200, 40), accent = rgb(226, 38, 46), effets = { "etincelles", "aura" }, sillage = rgb(255, 214, 80) },
	{ id = "astres", nom = "GANTELET DES ASTRES", prix = 20e9, portee = 0.7, des = 7, rarete = 5, forme = "royal", materiau = M.Metal, couleur = rgb(196, 132, 52), accent = rgb(60, 70, 170), effets = { "etoiles", "aura" }, arc = true },
	{ id = "mecha", nom = "POING MÉCHA", prix = 60e9, portee = 0.8, des = 8, rarete = 5, forme = "gantelet", materiau = M.SmoothPlastic, couleur = rgb(226, 40, 48), accent = rgb(60, 190, 255), effets = { "reacteur" }, sillage = rgb(60, 190, 255) },
	{ id = "phenix", nom = "AILES DU PHÉNIX", prix = 200e9, portee = 0.9, des = 8, rarete = 5, forme = "magma", materiau = M.SmoothPlastic, couleur = rgb(255, 96, 24), accent = rgb(255, 214, 60), effets = { "feu", "braises" }, sillage = rgb(255, 140, 30) },
	{ id = "dragon", nom = "GRIFFES DU DRAGON", prix = 600e9, portee = 1, des = 8, rarete = 6, forme = "dragon", materiau = M.SmoothPlastic, couleur = rgb(24, 140, 120), accent = rgb(120, 255, 210), effets = { "flamme", "aura" }, sillage = rgb(80, 240, 200) },
	{ id = "cosmos", nom = "POING DU COSMOS", prix = 1.5e12, portee = 1.1, des = 8, rarete = 6, forme = "magma", materiau = M.SmoothPlastic, couleur = rgb(62, 30, 130), accent = rgb(255, 120, 230), effets = { "etoiles", "trouNoir" }, sillage = rgb(190, 90, 255) },
	{ id = "prisme", nom = "GANT PRISME", prix = 5e12, portee = 1.2, des = 9, rarete = 6, forme = "glace", materiau = M.SmoothPlastic, couleur = rgb(250, 250, 255), accent = rgb(255, 255, 255), effets = { "prisme" }, arc = true },
	{ id = "titan", nom = "POING DU TITAN", prix = 15e12, portee = 1.4, des = 9, rarete = 6, forme = "gantelet", materiau = M.Slate, couleur = rgb(52, 70, 112), accent = rgb(70, 255, 240), effets = { "braises", "aura" }, sillage = rgb(70, 255, 240) },
	{ id = "supreme", nom = "POING SUPRÊME", prix = 50e12, portee = 2, des = 9, rarete = 7, forme = "royal", materiau = M.SmoothPlastic, couleur = rgb(255, 250, 240), accent = rgb(255, 204, 60), effets = { "prisme", "etoiles", "aura" }, arc = true },
}

local parId = { attaque = {}, gant = {} }
for _, a in Objets.attaques do
	parId.attaque[a.id] = a
end
for _, g in Objets.gants do
	parId.gant[g.id] = g
end
Objets.parId = parId

export type Avoir = { Pieces: number, Attaques: string, Attaque: string, Gants: string, Gant: string }

-- « Eclair,Toupie » -> { Eclair = true, Toupie = true }. Les noms inconnus sont ignorés.
function Objets.lire(genre: string, texte: string?): { [string]: boolean }
	local r = {}
	for id in string.gmatch(texte or "", "[^,]+") do
		if parId[genre][id] then
			r[id] = true
		end
	end
	if genre == "attaque" then
		r.Eclair = true -- toujours acquise
	end
	return r
end

-- Attaque vraiment jouée : un beau tir déclenche une attaque plus forte, même pas encore achetée (spectacle seulement).
-- Même résultat chez tout le monde : le tirage vient de la précision.
local BONUS = { super = { "Toupie", "Dragon", "Pluie" }, parfait = { "Meteore", "Seisme", "Final" } }
function Objets.jouee(choisie: string, precision: number): string
	local liste = if precision >= Config.PARFAIT then BONUS.parfait elseif precision >= Config.SUPER then BONUS.super else nil
	if not liste then
		return choisie
	end
	local autre = liste[math.floor(precision * 9973) % #liste + 1]
	local function rang(id: string): number
		return table.find(Objets.attaques, parId.attaque[id]) or 1
	end
	return if rang(choisie) >= rang(autre) then choisie else autre
end

function Objets.ecrire(genre: string, possedes: { [string]: boolean }): string
	local t = {}
	for _, o in if genre == "attaque" then Objets.attaques else Objets.gants do
		if possedes[o.id] then
			table.insert(t, o.id)
		end
	end
	return table.concat(t, ",")
end

-- Multiplicateur de portée du joueur, et nombre de dés (un seul à mains nues).
function Objets.bonus(attaques: string?, gant: string?): (number, number)
	local portee = 1
	for id in Objets.lire("attaque", attaques) do
		portee += parId.attaque[id].portee
	end
	local g = parId.gant[gant or ""]
	return portee * (1 + (if g then g.portee else 0)), if g then g.des else 1
end

-- Achète, ou équipe ce qui est déjà possédé (reprendre son gant l'enlève). Renvoie les attributs à changer, ou nil si c'est refusé.
function Objets.acheter(genre: any, id: any, avoir: Avoir): { [string]: any }?
	if genre ~= "attaque" and genre ~= "gant" or type(id) ~= "string" then
		return nil
	end
	local objet = parId[genre][id]
	if not objet then
		return nil
	end
	local champ = if genre == "attaque" then "Attaques" else "Gants"
	local possedes = Objets.lire(genre, avoir[champ])
	if possedes[id] then
		if genre == "gant" then
			return { Gant = if avoir.Gant == id then "" else id }
		end
		return { Attaque = id }
	end
	if avoir.Pieces < objet.prix then
		return nil
	end
	possedes[id] = true
	local r: { [string]: any } = { Pieces = avoir.Pieces - objet.prix, [champ] = Objets.ecrire(genre, possedes) }
	r[if genre == "gant" then "Gant" else "Attaque"] = id
	return r
end

return Objets
