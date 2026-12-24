-- Avancement dans chaque monde (0 à 100 %) et ses quatre paliers. Calculs purs : serveur, client et tests.
-- Tout tient dans un texte : « 100,64,12 » (un pourcentage par monde, dans l'ordre).
local Biomes = require(script.Parent.Biomes)
local Creatures = require(script.Parent.Creatures)

local Paliers = {}

-- à : pourcentage du palier ; secondes : argent, en secondes de revenu d'une créature commune du monde
Paliers.liste = {
	{ a = 25, cristaux = 0, secondes = 120 },
	{ a = 50, cristaux = 2, secondes = 0 },
	{ a = 75, cristaux = 0, secondes = 300 },
	{ a = 100, cristaux = 5, secondes = 900 },
}
Paliers.CHANCE = 0.02 -- chance de drop gagnée pour toujours à chaque palier

-- Ce qu'une onde ajoute à la barre, en %, si elle atteint le monde en cours. Une créature rare compte plus.
Paliers.ONDE = 3
Paliers.PRECISION = 3
Paliers.RARETE = { 0, 1, 4, 12, 30 }

export type Franchi = { monde: number, palier: number }

function Paliers.lire(texte: string?): { number }
	local r = {}
	for v in string.gmatch(texte or "", "%d+") do
		if #r < #Biomes.liste then
			table.insert(r, math.min(100, tonumber(v) :: number))
		end
	end
	for i = #r + 1, #Biomes.liste do
		r[i] = 0
	end
	return r
end
function Paliers.ecrire(liste: { number }): string
	return table.concat(liste, ",")
end

function Paliers.points(precision: number, rarete: number): number
	return Paliers.ONDE + math.floor(precision * Paliers.PRECISION + 0.5) + Paliers.RARETE[rarete]
end

-- Paliers passés entre deux avancements.
function Paliers.franchis(avant: { number }, apres: { number }): { Franchi }
	local r = {}
	for m in apres do
		for p, q in Paliers.liste do
			if avant[m] < q.a and apres[m] >= q.a then
				table.insert(r, { monde = m, palier = p })
			end
		end
	end
	return r
end

-- Premier monde pas encore fini, ou nil quand tout est fini.
function Paliers.enCours(liste: { number }): number?
	for m, v in liste do
		if v < 100 then
			return m
		end
	end
	return nil
end

-- Ajoute des points au monde en cours ; le surplus passe au suivant, sans dépasser le biome atteint.
-- Renvoie le nouveau texte et les paliers passés.
function Paliers.ajouter(texte: string?, points: number, biome: number): (string, { Franchi })
	local avant = Paliers.lire(texte)
	local apres = table.clone(avant)
	while points > 0 do
		local m = Paliers.enCours(apres)
		if not m or m > biome then
			break
		end
		local pris = math.min(points, 100 - apres[m])
		apres[m] += pris
		points -= pris
	end
	return Paliers.ecrire(apres), Paliers.franchis(avant, apres)
end

function Paliers.total(liste: { number }): number -- 0 à 100
	local s = 0
	for _, v in liste do
		s += v
	end
	return s / #liste
end

-- Récompense d'un palier : cristaux et argent.
function Paliers.prime(f: Franchi): (number, number)
	local p = Paliers.liste[f.palier]
	return p.cristaux, math.floor(p.secondes * Creatures.base(f.monde))
end

-- Chance permanente : chaque palier passé compte.
function Paliers.chance(texte: string?): number
	local n = 0
	for _, v in Paliers.lire(texte) do
		for _, q in Paliers.liste do
			n += if v >= q.a then 1 else 0
		end
	end
	return 1 + Paliers.CHANCE * n
end

return Paliers
