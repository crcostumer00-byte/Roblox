-- Ce qui se débloque à la boutique : attaques et gants. Calculs purs (serveur, client et tests).
-- Le joueur garde ses achats dans des attributs texte : « Eclair,Toupie ».
local M = Enum.Material
local rgb = Color3.fromRGB

local Objets = {}

-- force : bonus permanent ajouté dès l'achat (0.1 = +10 %), que l'attaque soit utilisée ou non.
Objets.attaques = {
	{ id = "Eclair", nom = "ÉCLAIR", prix = 0, force = 0 },
	{ id = "Toupie", nom = "TOUPIE", prix = 60, force = 0.1 },
	{ id = "Dragon", nom = "DRAGON MONTANT", prix = 350, force = 0.1 },
	{ id = "Pluie", nom = "PLUIE DE POINGS", prix = 1500, force = 0.15 },
	{ id = "Meteore", nom = "MÉTÉORE", prix = 6000, force = 0.15 },
	{ id = "Seisme", nom = "SÉISME", prix = 25000, force = 0.2 },
	{ id = "Final", nom = "POING FINAL", prix = 100000, force = 0.3 },
}

-- force et pieces : bonus tant que le gant est porté. forme : voir client/Gants.luau.
Objets.gants = {
	{ id = "bandes", nom = "BANDES ROUGES", prix = 150, force = 0.1, pieces = 0, forme = "bandes", materiau = M.Fabric, couleur = rgb(214, 44, 48), accent = rgb(255, 226, 184) },
	{ id = "cuir", nom = "GANTS DE CUIR", prix = 800, force = 0.25, pieces = 0, forme = "boxe", materiau = M.SmoothPlastic, couleur = rgb(150, 74, 40), accent = rgb(255, 208, 52) },
	{ id = "bambou", nom = "POINGS DE BAMBOU", prix = 3500, force = 0.25, pieces = 0.3, forme = "bambou", materiau = M.Wood, couleur = rgb(134, 184, 82), accent = rgb(196, 52, 44) },
	{ id = "fer", nom = "GANTELETS DE FER", prix = 15000, force = 0.5, pieces = 0.1, forme = "gantelet", materiau = M.Metal, couleur = rgb(126, 138, 160), accent = rgb(226, 38, 46) },
	{ id = "glace", nom = "GANTS DE GLACE", prix = 60000, force = 0.8, pieces = 0.2, forme = "glace", materiau = M.Ice, couleur = rgb(150, 220, 255), accent = rgb(232, 250, 255), brille = true, particules = "etincelles", sillage = rgb(150, 230, 255) },
	{ id = "magma", nom = "POINGS DE MAGMA", prix = 250000, force = 1.2, pieces = 0.2, forme = "magma", materiau = M.Basalt, couleur = rgb(56, 34, 44), accent = rgb(255, 110, 30), brille = true, particules = "feu", sillage = rgb(255, 120, 40) },
	{ id = "or", nom = "GANTS D'OR", prix = 1000000, force = 0.8, pieces = 1, forme = "royal", materiau = M.Foil, couleur = rgb(255, 200, 40), accent = rgb(226, 38, 46), brille = true, particules = "etincelles", sillage = rgb(255, 214, 80) },
	{ id = "dragon", nom = "GRIFFES DU DRAGON", prix = 5000000, force = 2, pieces = 0.5, forme = "dragon", materiau = M.SmoothPlastic, couleur = rgb(24, 140, 120), accent = rgb(120, 255, 210), brille = true, particules = "feu", sillage = rgb(80, 240, 200) },
}

local parId = { attaque = {}, gant = {} }
for _, a in Objets.attaques do
	parId.attaque[a.id] = a
end
for _, g in Objets.gants do
	parId.gant[g.id] = g
end
Objets.parId = parId

export type Avoir = { Pieces: number, Attaques: string, Gants: string, Gant: string }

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

function Objets.ecrire(genre: string, possedes: { [string]: boolean }): string
	local t = {}
	for _, o in if genre == "attaque" then Objets.attaques else Objets.gants do
		if possedes[o.id] then
			table.insert(t, o.id)
		end
	end
	return table.concat(t, ",")
end

-- Multiplicateurs de force et de pièces du joueur.
function Objets.bonus(attaques: string?, gant: string?): (number, number)
	local force, pieces = 1, 1
	for id in Objets.lire("attaque", attaques) do
		force += parId.attaque[id].force
	end
	local g = parId.gant[gant or ""]
	if g then
		force *= 1 + g.force
		pieces *= 1 + g.pieces
	end
	return force, pieces
end

-- Achète, ou met / enlève un gant déjà possédé. Renvoie les attributs à changer, ou nil si c'est refusé.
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
		return nil
	end
	if avoir.Pieces < objet.prix then
		return nil
	end
	possedes[id] = true
	local r: { [string]: any } = { Pieces = avoir.Pieces - objet.prix, [champ] = Objets.ecrire(genre, possedes) }
	if genre == "gant" then
		r.Gant = id
	end
	return r
end

return Objets
