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

-- portee : bonus tant que le gant est porté ; des : nombre de dés lancés à chaque onde. forme : voir client/Gants.luau.
Objets.gants = {
	{ id = "bandes", nom = "BANDES ROUGES", prix = 100, portee = 0, des = 2, rarete = 1, forme = "bandes", materiau = M.Fabric, couleur = rgb(214, 44, 48), accent = rgb(255, 226, 184) },
	{ id = "cuir", nom = "GANTS DE CUIR", prix = 3e3, portee = 0.1, des = 3, rarete = 1, forme = "boxe", materiau = M.SmoothPlastic, couleur = rgb(150, 74, 40), accent = rgb(255, 208, 52) },
	{ id = "bambou", nom = "POINGS DE BAMBOU", prix = 60e3, portee = 0.15, des = 4, rarete = 2, forme = "bambou", materiau = M.Wood, couleur = rgb(134, 184, 82), accent = rgb(196, 52, 44) },
	{ id = "fer", nom = "GANTELETS DE FER", prix = 2e6, portee = 0.25, des = 5, rarete = 2, forme = "gantelet", materiau = M.Metal, couleur = rgb(126, 138, 160), accent = rgb(226, 38, 46) },
	{ id = "glace", nom = "GANTS DE GLACE", prix = 60e6, portee = 0.35, des = 6, rarete = 3, forme = "glace", materiau = M.Ice, couleur = rgb(150, 220, 255), accent = rgb(232, 250, 255), brille = true, particules = "etincelles", sillage = rgb(150, 230, 255) },
	{ id = "magma", nom = "POINGS DE MAGMA", prix = 3e9, portee = 0.5, des = 7, rarete = 3, forme = "magma", materiau = M.Basalt, couleur = rgb(56, 34, 44), accent = rgb(255, 110, 30), brille = true, particules = "feu", sillage = rgb(255, 120, 40) },
	{ id = "or", nom = "GANTS D'OR", prix = 150e9, portee = 0.75, des = 8, rarete = 4, forme = "royal", materiau = M.Foil, couleur = rgb(255, 200, 40), accent = rgb(226, 38, 46), brille = true, particules = "etincelles", sillage = rgb(255, 214, 80) },
	{ id = "dragon", nom = "GRIFFES DU DRAGON", prix = 6e12, portee = 1.25, des = 9, rarete = 5, forme = "dragon", materiau = M.SmoothPlastic, couleur = rgb(24, 140, 120), accent = rgb(120, 255, 210), brille = true, particules = "feu", sillage = rgb(80, 240, 200) },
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
