-- Calculs purs (aucun objet Roblox) : utilisés par le serveur, le client et les tests.
local Config = require(script.Parent.Config)
local Biomes = require(script.Parent.Biomes)
local Creatures = require(script.Parent.Creatures)

local Economie = {}

-- Mannequins d'entraînement : portée gagnée à chaque coup.
Economie.mannequins = {
	{ nom = "PAILLE", gain = 1, prix = 0 },
	{ nom = "BOIS", gain = 6, prix = 150 },
	{ nom = "PIERRE", gain = 40, prix = 8e3 },
	{ nom = "TERRE CUITE", gain = 260, prix = 200e3 },
	{ nom = "FER", gain = 1700, prix = 5e6 },
	{ nom = "GLACE", gain = 11e3, prix = 120e6 },
	{ nom = "OR", gain = 72e3, prix = 2.5e9 },
	{ nom = "MAGMA", gain = 470e3, prix = 50e9 },
	{ nom = "ÉTOILE", gain = 3e6, prix = 900e9 },
}
-- Places d'enclos : prix pour passer de n à n + 2.
Economie.places = { [6] = 1e3, [8] = 80e3, [10] = 10e6, [12] = 800e6, [14] = 60e9, [16] = 4e12 }

-- Vrai si ce point, dans le repère du torii, est chez le joueur : ligne de lancement, chemin ou enclos.
function Economie.chezSoi(p: Vector3): boolean
	return math.abs(p.X) < 60 and math.abs(p.Y) < 60 and p.Z > -40 and p.Z < Config.CHEMIN + Config.ENCLOS + 2
end

---------------------------------------------------------------- précision et portée
-- distance : écart entre le curseur et le centre de la cible, en part de la hauteur d'écran.
function Economie.precision(distance: number): number
	return math.clamp(1 - math.max(distance - 0.008, 0) / Config.RAYON_CIBLE, 0, 1)
end

-- elan : 0 à 1, temps d'appui. Relâcher trop tôt coûte de la portée.
function Economie.portee(portee: number, precision: number, elan: number, bonus: number): number
	return portee * bonus * (0.25 + 0.75 * elan) * Config.PORTEE_MIN * Config.PORTEE_ECART ^ precision
end

function Economie.verdict(precision: number): string
	return if precision >= Config.PARFAIT then "PARFAIT" elseif precision >= Config.SUPER then "SUPER" elseif precision >= Config.BIEN then "BIEN" else "RATÉ"
end

-- Biomes complets dans l'index : +10 % de portée chacun.
function Economie.bonusIndex(index: string?): number
	local vus = Economie.lireIndex(index)
	local complets = 0
	for _, b in Biomes.liste do
		local n = 0
		for _, c in b.creatures do
			n += if vus[c.id] then 1 else 0
		end
		complets += if n == #b.creatures then 1 else 0
	end
	return 1 + 0.1 * complets
end

function Economie.lireIndex(index: string?): { [string]: boolean }
	local r = {}
	for id in string.gmatch(index or "", "%w+") do
		if Biomes.parId[id] then
			r[id] = true
		end
	end
	return r
end

---------------------------------------------------------------- chance : les dés
local NORMAL, DORE = { 1, 1, 1, 2, 2, 3 }, { 2, 2, 3, 3, 4, 5 }

-- nombre : dés du gant ; dores : combien sont dorés. Renvoie les faces et leur produit.
function Economie.lancer(nombre: number, dores: number, alea: () -> number): ({ { dore: boolean, face: number, mult: number } }, number)
	local des, produit = {}, 1
	for i = 1, nombre do
		local dore = i <= dores
		local face = math.min(6, 1 + math.floor(alea() * 6))
		local mult = (if dore then DORE else NORMAL)[face]
		des[i] = { dore = dore, face = face, mult = mult }
		produit *= mult
	end
	return des, produit
end

-- Taux de drop moyens d'un tir : on pèse tous les lancers de dés possibles. mult : le reste de la chance (paliers, étoiles, parfait).
function Economie.taux(liste, nombre: number, dores: number, mult: number): { number }
	local lancers = { [1] = 1 } -- produit des dés -> probabilité
	for i = 1, nombre do
		local suite = {}
		for produit, p in lancers do
			for _, m in if i <= dores then DORE else NORMAL do
				suite[produit * m] = (suite[produit * m] or 0) + p / 6
			end
		end
		lancers = suite
	end
	local r = table.create(#liste, 0)
	for produit, p in lancers do
		for i, q in Creatures.taux(liste, produit * mult) do
			r[i] += p * q
		end
	end
	return r
end

-- « 23 % », « 4,5 % », « 0,031 % »
function Economie.pourcent(p: number): string
	local v = p * 100
	local decimales = if v >= 99.95 or v < 1e-9 then 0 elseif v >= 10 then 1 else math.min(6, 1 + math.max(0, math.ceil(-math.log10(v))))
	local t = string.format(`%.{decimales}f`, v)
	if t:find("%.") then
		t = t:gsub("0+$", ""):gsub("%.$", "")
	end
	return (t:gsub("%.", ",")) .. " %"
end

-- Prix en cristaux du prochain dé doré.
Economie.DES_MAX = 9
function Economie.coutDe(dores: number): number
	return 3 + dores * (dores + 2)
end

---------------------------------------------------------------- événement
-- Le même calcul partout, à partir de l'horloge du serveur : en cours ?, secondes avant le prochain changement.
function Economie.evenement(horloge: number): (boolean, number)
	local t = horloge % Config.EVENEMENT_PERIODE
	local debut = Config.EVENEMENT_PERIODE - Config.EVENEMENT_DUREE
	return t >= debut, if t >= debut then Config.EVENEMENT_PERIODE - t else debut - t
end

-- Argent gagné sur le chemin de l'onde.
function Economie.prime(biome: number): number
	local s = 0
	for b = 1, biome do
		s += Creatures.base(b)
	end
	return math.floor(s * Config.PRIME_BIOME)
end

-- string.upper et string.lower laissent les lettres accentuées telles quelles.
local ACCENTS = { ["é"] = "É", ["è"] = "È", ["ê"] = "Ê", ["à"] = "À", ["â"] = "Â", ["ç"] = "Ç", ["î"] = "Î", ["ô"] = "Ô", ["œ"] = "Œ" }
function Economie.majuscules(t: string): string
	return (string.upper(t):gsub(utf8.charpattern, ACCENTS))
end

local SUFFIXES = { "", "K", "M", "Md", "T", "Qa", "Qi", "Sx", "Sp", "Oc" }
function Economie.format(n: number): string
	local i = 1
	while n >= 999.5 and i < #SUFFIXES do
		n /= 1000
		i += 1
	end
	if i == 1 then
		return if n < 10 and n % 1 > 0.05 then string.format("%.1f", n) else tostring(math.floor(n + 0.5))
	end
	return (string.format(if n < 99.95 then "%.1f" else "%.0f", n):gsub("%.0$", "")) .. SUFFIXES[i]
end

return Economie
