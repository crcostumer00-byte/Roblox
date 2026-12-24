-- Créatures attrapées : rareté, taille, couleur spéciale, revenu. Calculs purs (serveur, client et tests).
-- Une créature s'écrit « 3b:1:0 » (espèce : taille : teinte) ; une liste, avec des virgules entre elles.
local Biomes = require(script.Parent.Biomes)
local rgb = Color3.fromRGB

local Creatures = {}

-- taux : % de base, sans chance (le premier rang prend le reste) ; pente : force de la chance sur ce rang.
-- Le poids d'un rang est multiplié par chance ^ pente : les raretés montent sans jamais devenir automatiques.
Creatures.raretes = {
	{ nom = "COMMUNO", taux = 75.69, pente = 0, mult = 1, couleur = rgb(214, 220, 232) },
	{ nom = "RARINO", taux = 20, pente = 0.26, mult = 4, couleur = rgb(70, 168, 255) },
	{ nom = "EPICO", taux = 4, pente = 0.46, mult = 16, couleur = rgb(186, 92, 255) },
	{ nom = "LEGENDARIO", taux = 0.3, pente = 0.58, mult = 400, couleur = rgb(255, 176, 32) },
	{ nom = "DIVINO", taux = 0.01, pente = 0.7, mult = 10000, couleur = rgb(255, 72, 108) },
}
Creatures.tailles = {
	{ nom = "", taux = 83.3, pente = 0, mult = 1, echelle = 1 },
	{ nom = "GRANDE", taux = 14, pente = 0.2, mult = 2, echelle = 1.3 },
	{ nom = "ENORMO", taux = 2.5, pente = 0.32, mult = 5, echelle = 1.7 },
	{ nom = "COLOSSALO", taux = 0.2, pente = 0.46, mult = 20, echelle = 2.3 },
}
Creatures.teintes = {
	{ nom = "", taux = 97.06, pente = 0, mult = 1 },
	{ nom = "DORATO", taux = 2.5, pente = 0.25, mult = 3, couleur = rgb(255, 204, 50) },
	{ nom = "RUBINO", taux = 0.4, pente = 0.36, mult = 7, couleur = rgb(255, 48, 92) },
	{ nom = "ARCOBALENO", taux = 0.04, pente = 0.48, mult = 25, couleur = rgb(255, 120, 220) },
}

-- Les monstres (LEGENDARIO et DIVINO) sont déjà immenses : leurs tailles montent moins vite.
local GEANTS = { 1, 1.12, 1.25, 1.42 }

export type Creature = { id: string, taille: number, teinte: number }

function Creatures.echelle(c: Creature): number
	return if Biomes.parId[c.id].rarete >= 4 then GEANTS[c.taille] else Creatures.tailles[c.taille].echelle
end

function Creatures.lire(texte: string?): { Creature }
	local r = {}
	for id, taille, teinte in string.gmatch(texte or "", "(%w+):(%d):(%d)") do
		local a, b = tonumber(taille) :: number, tonumber(teinte) :: number
		if Biomes.parId[id] and Creatures.tailles[a] and Creatures.teintes[b] then
			table.insert(r, { id = id, taille = a, teinte = b })
		end
	end
	return r
end

function Creatures.ecrire(liste: { Creature }): string
	local t = {}
	for i, c in liste do
		t[i] = `{c.id}:{c.taille}:{c.teinte}`
	end
	return table.concat(t, ",")
end

-- Revenu d'une créature commune du biome, en argent par seconde.
function Creatures.base(biome: number): number
	return 6 ^ (biome - 1)
end

function Creatures.revenu(c: Creature): number
	local e = Biomes.parId[c.id]
	return Creatures.base(e.biome) * Creatures.raretes[e.rarete].mult * Creatures.tailles[c.taille].mult * Creatures.teintes[c.teinte].mult
end

function Creatures.total(liste: { Creature }): number
	local s = 0
	for _, c in liste do
		s += Creatures.revenu(c)
	end
	return s
end

function Creatures.nom(c: Creature): string
	local teinte = Creatures.teintes[c.teinte].nom
	return Biomes.parId[c.id].nom .. (if teinte ~= "" then " " .. (string.lower(teinte):gsub("É", "é")) else "")
end

-- Les vrais taux d'un tirage pour cette chance : une probabilité par rang, dont la somme fait 1.
function Creatures.taux(liste, chance: number): { number }
	local r, somme = {}, 0
	for i, q in liste do
		r[i] = q.taux * chance ^ q.pente
		somme += r[i]
	end
	for i in r do
		r[i] /= somme
	end
	return r
end

local function rang(liste, chance: number, alea: () -> number): number
	local u = alea()
	for i, p in Creatures.taux(liste, chance) do
		u -= p
		if u < 0 then
			return i
		end
	end
	return 1
end

function Creatures.tirer(biome: number, chance: number, alea: () -> number): Creature
	return {
		id = Biomes.liste[biome].creatures[rang(Creatures.raretes, chance, alea)].id,
		taille = rang(Creatures.tailles, chance, alea),
		teinte = rang(Creatures.teintes, chance, alea),
	}
end

-- « 1 sur N » affiché à la révélation (taux de base, sans chance ; un rang ordinaire ne compte pas).
function Creatures.odds(c: Creature): number
	local r = 1
	for liste, i in { [Creatures.raretes] = Biomes.parId[c.id].rarete, [Creatures.tailles] = c.taille, [Creatures.teintes] = c.teinte } do
		r *= if i == 1 then 1 else 100 / liste[i].taux
	end
	return r
end

-- Garde les meilleures dans l'enclos. Renvoie enclos, sac.
function Creatures.meilleures(enclos: { Creature }, sac: { Creature }, places: number): ({ Creature }, { Creature })
	local toutes = table.clone(enclos)
	table.move(sac, 1, #sac, #toutes + 1, toutes)
	local rang = {}
	for i, c in toutes do
		rang[c] = i
	end
	table.sort(toutes, function(a, b)
		local ra, rb = Creatures.revenu(a), Creatures.revenu(b)
		return if ra ~= rb then ra > rb else rang[a] < rang[b]
	end)
	local e, s = {}, {}
	for i, c in toutes do
		table.insert(if i <= places then e else s, c)
	end
	return e, s
end

return Creatures
