-- Calculs purs (aucun objet Roblox) : utilisés par le serveur, le client et les tests.
local Config = require(script.Parent.Config)
local Matieres = require(script.Parent.Matieres)

local Economie = {}

function Economie.force(niveau: number): number
	return Config.FORCE_BASE * Config.FORCE_CROISSANCE ^ (niveau - 1)
end

function Economie.cout(niveau: number): number
	return math.floor(Config.COUT_BASE * Config.COUT_CROISSANCE ^ (niveau - 1))
end

-- Combien de niveaux on peut acheter (au plus max) et à quel prix.
function Economie.achat(niveau: number, pieces: number, max: number): (number, number)
	local n, total = 0, 0
	while n < max do
		local c = Economie.cout(niveau + n)
		if total + c > pieces then
			break
		end
		total += c
		n += 1
	end
	return n, total
end

-- Position de la jauge (aller-retour 0 -> 1 -> 0) après t secondes d'appui.
function Economie.jauge(t: number): number
	local x = (math.max(t, 0) / Config.DUREE_MONTEE) % 2
	return if x <= 1 then x else 2 - x
end

function Economie.estParfait(charge: number): boolean
	return charge >= Config.SEUIL_PARFAIT
end

-- Attaques permises pour cette charge parmi celles du joueur, et leur rang (1 = légère, 3 = spéciale).
-- Sans attaque achetée à ce palier, on redescend au palier d'avant.
function Economie.palier(charge: number, possedees: { [string]: boolean }): ({ string }, number)
	local noms, rang = { Config.ATTAQUES[1].noms[1] }, 1
	for i, p in Config.ATTAQUES do
		local ici = {}
		for _, nom in p.noms do
			if possedees[nom] then
				table.insert(ici, nom)
			end
		end
		if charge >= p.seuil and #ici > 0 then
			noms, rang = ici, i
		end
	end
	return noms, rang
end

function Economie.rang(attaque: string): number
	for i, p in Config.ATTAQUES do
		if table.find(p.noms, attaque) then
			return i
		end
	end
	return 1
end

-- bonus : multiplicateur des attaques et du gant (Partage/Objets).
function Economie.degats(niveau: number, charge: number, bonus: number): number
	local mult = if Economie.estParfait(charge) then Config.MULT_PARFAIT else Config.MULT_MIN + Config.MULT_CHARGE * charge
	return math.max(1, math.floor(Economie.force(niveau) * mult * bonus + 0.5))
end

function Economie.pvMur(idMatiere: string, murs: number): number
	local m = Matieres.parId[idMatiere]
	return math.max(1, math.floor(Config.PV_BASE * m.pv * Config.PV_CROISSANCE ^ murs + 0.5))
end

function Economie.gain(idMatiere: string, pvMax: number, combo: number, bonusPieces: number): number
	local m = Matieres.parId[idMatiere]
	local bonus = 1 + Config.BONUS_COMBO * math.min(combo, Config.COMBO_MAX_BONUS)
	return math.max(1, math.floor(pvMax * Config.GAIN_PAR_PV * (m.valeur or 1) * bonus * bonusPieces + 0.5))
end

-- Tire une matière débloquée, toujours différente de la précédente.
-- alea() renvoie un nombre dans [0, 1[.
function Economie.tirerMatiere(murs: number, precedente: string?, alea: () -> number): string
	local choix, total = {}, 0
	for _, m in Matieres.liste do
		if murs >= m.seuil and m.id ~= precedente then
			total += m.poids
			table.insert(choix, m)
		end
	end
	local r = alea() * total
	for _, m in choix do
		r -= m.poids
		if r < 0 then
			return m.id
		end
	end
	return choix[#choix].id
end

local SUFFIXES = { "", "K", "M", "Md", "T", "Qa", "Qi", "Sx", "Sp", "Oc" }
function Economie.format(n: number): string
	local i = 1
	while n >= 1000 and i < #SUFFIXES do
		n /= 1000
		i += 1
	end
	if i == 1 then
		return tostring(math.floor(n))
	end
	return (string.format(if n < 100 then "%.1f" else "%.0f", n):gsub("%.0$", "")) .. SUFFIXES[i]
end

return Economie
