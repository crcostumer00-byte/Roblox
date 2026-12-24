-- Quêtes du jour et gains hors ligne. Calculs purs : serveur, client et tests.
-- Tout tient dans un texte : « jour;p1,p2,p3;reçues;série;dernier jour complet » (reçues : quatre chiffres 0 ou 1, coffre en dernier).
local Config = require(script.Parent.Config)

local Quetes = {}

local JOUR = 86400
-- trois difficultés par quête ; {n} est remplacé par le nombre à faire
Quetes.genres = {
	{ id = "ondes", texte = "Envoie {n} ondes de choc", buts = { 8, 16, 30 } },
	{ id = "mannequin", texte = "Frappe le mannequin {n} fois", buts = { 60, 150, 300 } },
	{ id = "supers", texte = "Réussis {n} tirs SUPER ou PARFAITS", buts = { 4, 8, 15 } },
	{ id = "biomes", texte = "Traverse {n} biomes en tout", buts = { 10, 25, 50 } },
	{ id = "ventes", texte = "Vends {n} créatures", buts = { 3, 8, 15 } },
	{ id = "rares", texte = "Attrape {n} créatures RARINO ou mieux", buts = { 2, 5, 10 } },
	{ id = "parfaits", texte = "Réussis {n} tirs PARFAITS", buts = { 2, 4, 8 } },
	{ id = "etoiles", texte = "Tire {n} fois pendant la pluie d'étoiles", buts = { 2, 4, 6 } },
}
-- récompense par difficulté : cristaux, et argent en minutes de revenu de l'enclos
Quetes.primes = { { cristaux = 1, minutes = 3 }, { cristaux = 2, minutes = 6 }, { cristaux = 4, minutes = 10 } }
Quetes.COFFRE = 5 -- cristaux du coffre, plus un par jour de série
Quetes.SERIE_MAX = 7

export type Etat = { jour: number, faits: { number }, recues: { boolean }, serie: number, dernier: number }

function Quetes.jour(horloge: number): number
	return math.floor(horloge / JOUR)
end
function Quetes.reste(horloge: number): number -- secondes avant les prochaines quêtes
	return JOUR - horloge % JOUR
end

-- Les trois quêtes d'un jour, les mêmes pour tout le monde, jamais deux fois le même genre.
function Quetes.duJour(jour: number): { { id: string, texte: string, but: number } }
	local libres, r = {}, {}
	for i in Quetes.genres do
		libres[i] = i
	end
	local g = (jour * 7919 + 104729) % 2147483647
	for niveau = 1, 3 do
		g = (g * 48271) % 2147483647
		local q = Quetes.genres[table.remove(libres, g % #libres + 1)]
		local but = q.buts[niveau]
		r[niveau] = { id = q.id, texte = (q.texte:gsub("{n}", tostring(but))), but = but }
	end
	return r
end

-- Lit le texte pour ce jour-là : un nouveau jour remet les quêtes à zéro, un jour manqué casse la série.
function Quetes.lire(texte: string?, jour: number): Etat
	local j, a, b, c, recues, serie, dernier = string.match(texte or "", "^(%d+);(%d+),(%d+),(%d+);([01][01][01][01]);(%d+);(%d+)$")
	local e: Etat = { jour = jour, faits = { 0, 0, 0 }, recues = { false, false, false, false }, serie = 0, dernier = 0 }
	if not j then
		return e
	end
	e.dernier = tonumber(dernier) :: number
	e.serie = if e.dernier >= jour - 1 then tonumber(serie) :: number else 0
	if tonumber(j) == jour then
		for i, q in Quetes.duJour(jour) do
			e.faits[i] = math.min(tonumber(({ a, b, c })[i]) :: number, q.but)
		end
		for i = 1, 4 do
			e.recues[i] = string.sub(recues, i, i) == "1"
		end
	end
	return e
end

function Quetes.ecrire(e: Etat): string
	local r = ""
	for i = 1, 4 do
		r ..= if e.recues[i] then "1" else "0"
	end
	return `{e.jour};{e.faits[1]},{e.faits[2]},{e.faits[3]};{r};{e.serie};{e.dernier}`
end

-- faits : { ondes = 1, biomes = 4… }
function Quetes.avancer(texte: string?, jour: number, faits: { [string]: number }): string
	local e = Quetes.lire(texte, jour)
	for i, q in Quetes.duJour(jour) do
		e.faits[i] = math.min(q.but, e.faits[i] + (faits[q.id] or 0))
	end
	return Quetes.ecrire(e)
end

-- Récompense d'une quête (1 à 3) ou du coffre (4). revenu : argent par seconde de l'enclos.
function Quetes.prime(e: Etat, i: number, revenu: number): (number, number)
	if i == 4 then
		-- la série affichée est celle qu'on aura en ouvrant le coffre
		local serie = if e.recues[4] then e.serie else e.serie + 1
		return Quetes.COFFRE + math.min(serie, Quetes.SERIE_MAX), 0
	end
	local p = Quetes.primes[i]
	return p.cristaux, math.floor(math.max(revenu, 1) * p.minutes * 60)
end

function Quetes.prete(e: Etat, i: number): boolean
	if e.recues[i] ~= false then
		return false
	elseif i == 4 then
		return e.recues[1] and e.recues[2] and e.recues[3]
	end
	return e.faits[i] >= Quetes.duJour(e.jour)[i].but
end

-- Renvoie le nouveau texte, les cristaux et l'argent, ou nil si rien n'est à prendre.
function Quetes.reclamer(texte: string?, jour: number, i: any, revenu: number): (string?, number, number)
	local e = Quetes.lire(texte, jour)
	if type(i) ~= "number" or not Quetes.prete(e, i) then
		return nil, 0, 0
	end
	local cristaux, argent = Quetes.prime(e, i, revenu)
	e.recues[i] = true
	if i == 4 then
		e.serie, e.dernier = e.serie + 1, jour
	end
	return Quetes.ecrire(e), cristaux, argent
end

-- Argent gagné par l'enclos pendant l'absence, et durée comptée.
function Quetes.absence(secondes: number, revenu: number): (number, number)
	if secondes < Config.ABSENCE_MIN then
		return 0, 0
	end
	local t = math.min(secondes, Config.ABSENCE_MAX)
	return math.floor(revenu * t * Config.ABSENCE_PART), t
end

function Quetes.duree(s: number): string -- « 5 H 12 » ou « 12 MIN »
	local h, m = math.floor(s / 3600), math.floor(s % 3600 / 60)
	return if h > 0 then string.format("%d H %02d", h, m) else `{math.max(m, 1)} MIN`
end

---------------------------------------------------------------- classement : « numéro:nom:valeur,… », déjà trié
function Quetes.lireClassement(texte: string?): { { id: number, nom: string, valeur: number } }
	local r = {}
	for id, nom, valeur in string.gmatch(texte or "", "(%-?%d+):([^:,]*):(%d+)") do
		table.insert(r, { id = tonumber(id) :: number, nom = nom, valeur = tonumber(valeur) :: number })
	end
	return r
end
function Quetes.ecrireClassement(liste): string
	local t = {}
	for i, l in liste do
		t[i] = string.format("%d:%s:%.0f", l.id, (l.nom:gsub("[:,]", "")), l.valeur)
	end
	return table.concat(t, ",")
end

return Quetes
