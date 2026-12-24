-- Créatures attrapées : rareté, taille, couleur spéciale, revenu. Calculs purs (serveur, client et tests).
-- Une créature s'écrit « 3b:1:0 » (espèce : taille : teinte) ; une liste, avec des virgules entre elles.
local Biomes = require(script.Parent.Biomes)
local rgb = Color3.fromRGB

local Creatures = {}

-- odds : une chance sur N, divisée par la chance du coup
Creatures.raretes = {
	{ nom = "COMMUNO", odds = 1, mult = 1, couleur = rgb(214, 220, 232) },
	{ nom = "RARINO", odds = 5, mult = 3, couleur = rgb(70, 168, 255) },
	{ nom = "EPICO", odds = 40, mult = 10, couleur = rgb(186, 92, 255) },
	{ nom = "LEGENDARIO", odds = 600, mult = 50, couleur = rgb(255, 176, 32) },
	{ nom = "DIVINO", odds = 20000, mult = 500, couleur = rgb(255, 72, 108) },
}
-- pour les tailles et les teintes, seule la racine carrée de la chance compte
Creatures.tailles = {
	{ nom = "", odds = 1, mult = 1, echelle = 1 },
	{ nom = "GRANDE", odds = 7, mult = 2, echelle = 1.3 },
	{ nom = "ENORMO", odds = 40, mult = 5, echelle = 1.7 },
	{ nom = "COLOSSALO", odds = 500, mult = 20, echelle = 2.3 },
}
Creatures.teintes = {
	{ nom = "", odds = 1, mult = 1 },
	{ nom = "DORATO", odds = 40, mult = 3, couleur = rgb(255, 204, 50) },
	{ nom = "RUBINO", odds = 250, mult = 7, couleur = rgb(255, 48, 92) },
	{ nom = "ARCOBALENO", odds = 2500, mult = 25, couleur = rgb(255, 120, 220) },
}

export type Creature = { id: string, taille: number, teinte: number }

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

-- Du palier le plus rare au plus courant, comme si on lançait un dé pour chacun.
local function palier(liste, chance: number, alea: () -> number): number
	for i = #liste, 2, -1 do
		if alea() < chance / liste[i].odds then
			return i
		end
	end
	return 1
end

function Creatures.tirer(biome: number, chance: number, alea: () -> number): Creature
	local douce = math.sqrt(chance)
	return {
		id = Biomes.liste[biome].creatures[palier(Creatures.raretes, chance, alea)].id,
		taille = palier(Creatures.tailles, douce, alea),
		teinte = palier(Creatures.teintes, douce, alea),
	}
end

-- « 1 sur N » affiché à la révélation (sans la chance du coup).
function Creatures.odds(c: Creature): number
	return Creatures.raretes[Biomes.parId[c.id].rarete].odds * Creatures.tailles[c.taille].odds * Creatures.teintes[c.teinte].odds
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
