-- Façon de se briser propre à chaque matière (calcul pur : utilisé par client/Mur.luau et par l'aperçu vidéo).
-- Repère du mur : x à droite, y en haut, -z = sens du coup (derrière le mur).
--
-- grille    : colonnes et rangées de débris ; taille : grosseur des morceaux
-- onde      : trait de fissure qui parcourt le mur avant la casse (couleur)
-- flotte    : part de la gravité annulée (papier) ; rebond, tour (rotation) ; duree avant disparition
-- suspens   : secondes pendant lesquelles les morceaux restent en l'air, comme si le temps s'arrêtait
-- eclate    : secondes avant que les gros morceaux se brisent à leur tour
-- depart(dx, dy, r, f, a) -> délai, vitesse x, y, z. dx, dy, r : écart au point d'impact ; f : 1 à l'impact, 0 loin ; a() : hasard 0 à 1
-- particules : { genre, nombre, couleur? } (voir client/Effets.luau) ; sol : poussière quand les morceaux retombent
local rgb = Color3.fromRGB

local Casse = {}

local function s(a): number -- hasard de -1 à 1
	return a() * 2 - 1
end

Casse.recettes = {
	-- se déchire et plane
	papier = {
		grille = { 7, 5 }, taille = 1, flotte = 0.86, rebond = 0, tour = 9, duree = 2.8,
		depart = function(dx, dy, r, f, a)
			return r * 0.012, dx * 1.4 + s(a) * 10, dy * 0.8 + 7 + a() * 11, -(8 + 46 * f)
		end,
		particules = { { "confettis", 40 } },
	},
	-- le poing fait un trou, le reste s'écoule sur place
	sable = {
		grille = { 10, 7 }, taille = 0.95, rebond = 0, tour = 3, duree = 2.4, sol = 1.5,
		depart = function(dx, dy, r, _, a)
			if r < 3.6 then
				return 0, dx * 5, dy * 4 + 9, -(30 + 38 * a())
			end
			return 0.05 + r * 0.03 + a() * 0.08, s(a) * 2.5, -1, s(a) * 5 - 2
		end,
		particules = { { "poussiere", 26 }, { "grains", 60 } },
	},
	-- une toile blanche parcourt la vitre, puis tout éclate
	verre = {
		grille = { 9, 6 }, taille = 0.95, onde = rgb(255, 255, 255), attente = 0.12, rebond = 0.25, tour = 30, duree = 1.9,
		depart = function(dx, dy, r, f, a)
			return 0.12 + r * 0.006, dx * 4 * f + s(a) * 12, dy * 3 * f + 5 + a() * 14, -(20 + 78 * f * (0.5 + a()))
		end,
		particules = { { "eclats", 70 }, { "paillettes", 24 } },
	},
	-- grands pans légers qui tournoient
	carton = {
		grille = { 5, 3 }, taille = 1.05, flotte = 0.5, rebond = 0.1, tour = 13, duree = 2.3,
		depart = function(dx, dy, r, f, a)
			return r * 0.01, dx * 2.2 + s(a) * 6, dy * 1.4 + 7 + a() * 10, -(14 + 52 * f)
		end,
		particules = { { "confettis", 18 }, { "poussiere", 8 } },
	},
	-- éclaboussures qui rebondissent
	gelee = {
		grille = { 8, 5 }, taille = 1, rebond = 0.9, tour = 5, duree = 3,
		depart = function(dx, dy, r, f, a)
			return r * 0.015, dx * 3 + s(a) * 7, dy * 2 + 11 + a() * 14, -(10 + 40 * f)
		end,
		particules = { { "gouttes", 60 } },
	},
	-- cannes tranchées à hauteur du poing : le haut bascule, le bas part en arrière
	bambou = {
		grille = { 9, 4 }, taille = 1.15, rebond = 0.3, tour = 16, duree = 2.2, sol = 0.6,
		depart = function(dx, dy, r, f, a)
			if dy > 0 then
				return r * 0.02, (if dx < 0 then -1 else 1) * (5 + a() * 9), 9 + a() * 12, -(6 + 26 * f)
			end
			return r * 0.008, dx * 2, 3 + a() * 5, -(16 + 48 * f)
		end,
		particules = { { "echardes", 36 }, { "feuilles", 16 } },
	},
	-- planches rompues et pluie d'échardes
	bois = {
		grille = { 7, 4 }, taille = 1.1, rebond = 0.2, tour = 22, duree = 2, sol = 0.8,
		depart = function(dx, dy, r, f, a)
			return r * 0.008, dx * 3 * f + s(a) * 8, dy * 2 * f + 7 + a() * 13, -(17 + 66 * f)
		end,
		particules = { { "echardes", 70 }, { "poussiere", 8 } },
	},
	-- gros blocs qui se brisent une seconde fois en l'air
	glace = {
		grille = { 5, 3 }, taille = 1, onde = rgb(226, 248, 255), attente = 0.08, eclate = 0.34, rebond = 0.15, tour = 9, duree = 2.1,
		depart = function(dx, dy, r, f, a)
			return 0.08 + r * 0.006, dx * 2 + s(a) * 3, 8 + a() * 8 + dy * 0.6, -(10 + 40 * f)
		end,
		particules = { { "brume", 16 }, { "paillettes", 30 } },
	},
	-- un trou au milieu, puis les rangées du dessus s'effondrent
	brique = {
		grille = { 9, 7 }, taille = 1, rebond = 0.1, tour = 12, duree = 2.6, sol = 1.6,
		depart = function(dx, dy, r, f, a)
			if r < 4.2 then
				return 0, dx * 3.2, dy * 3 + 6, -(42 + 46 * a())
			elseif dy > 0 then
				return 0.12 + r * 0.035 + a() * 0.06, s(a) * 2, -1, -(2 + 5 * a())
			end
			return 0.3 + r * 0.04, -dx * 0.35, 1, -(4 + 7 * a())
		end,
		particules = { { "poussiere", 20 }, { "cailloux", 30 } },
	},
	-- lourd et lent : les blocs font trembler le sol en retombant
	beton = {
		grille = { 6, 4 }, taille = 1.1, rebond = 0.03, tour = 5, duree = 2.5, sol = 2.6, poids = 1,
		depart = function(dx, dy, r, f, a)
			return r * 0.02, dx * 1.7, dy * 0.8 + 9 + a() * 7, -(13 + 36 * f)
		end,
		particules = { { "poussiere", 30 }, { "cailloux", 40 } },
	},
	-- grandes plaques arrachées d'un bloc, gerbe d'étincelles
	acier = {
		grille = { 4, 3 }, taille = 1.12, rebond = 0.2, tour = 7, duree = 2.3, sol = 1, poids = 0.7,
		depart = function(dx, dy, _, f, a)
			return 0, dx * 1.1 + s(a) * 2, dy * 0.7 + 8 + a() * 4, -(50 + 34 * f)
		end,
		particules = { { "etincelles", 90 }, { "fumee", 6 } },
	},
	-- les veines s'allument, puis éruption vers le ciel
	obsidienne = {
		grille = { 6, 4 }, taille = 1.05, onde = rgb(255, 104, 40), attente = 0.16, rebond = 0.1, tour = 15, duree = 2.4, sol = 1.6, poids = 0.8,
		depart = function(dx, dy, r, f, a)
			return 0.16 + r * 0.01, dx * 2.4 + s(a) * 6, dy + 24 + a() * 24, -(8 + 34 * f)
		end,
		particules = { { "braises", 80 }, { "fumee", 14 } },
	},
	-- tout reste suspendu un instant, puis part comme des flèches
	cristal = {
		grille = { 8, 5 }, taille = 0.95, onde = rgb(240, 200, 255), attente = 0.05, suspens = 0.42, rebond = 0.3, tour = 28, duree = 2,
		depart = function(dx, dy, r, f, a)
			return 0.05, dx * 5 + s(a) * 4, dy * 4.5 + 3, -(24 + 62 * f)
		end,
		particules = { { "paillettes", 80 } },
	},
	-- fontaine de lingots qui retombe en pluie, y compris vers le joueur
	["or"] = {
		grille = { 9, 6 }, taille = 0.8, rebond = 0.5, tour = 24, duree = 3, sol = 0.6,
		depart = function(dx, dy, r, f, a)
			return r * 0.012, dx * 1.2 + s(a) * 14, 26 + a() * 26, s(a) * 17 - 14 * f
		end,
		particules = { { "paillettes", 110 }, { "etincelles", 30 } },
	},
}

-- Petits éclats dessinés : taille, gravité, freinage de l'air, vitesse (min, max), durée, brille (néon), file (orienté selon sa vitesse).
Casse.genres = {
	confettis = { taille = Vector3.new(0.5, 0.36, 0.05), gravite = 26, frein = 2.2, vitesse = { 18, 46 }, duree = 1.7 },
	feuilles = { taille = Vector3.new(0.6, 0.24, 0.05), gravite = 20, frein = 2, vitesse = { 14, 34 }, duree = 1.8, couleur = rgb(120, 170, 60) },
	grains = { taille = Vector3.new(0.2, 0.2, 0.2), gravite = 110, frein = 0.6, vitesse = { 12, 40 }, duree = 0.8 },
	cailloux = { taille = Vector3.new(0.4, 0.34, 0.38), gravite = 130, frein = 0.2, vitesse = { 14, 46 }, duree = 0.9 },
	eclats = { taille = Vector3.new(0.2, 0.42, 0.05), gravite = 110, frein = 0.4, vitesse = { 20, 62 }, duree = 0.9 },
	gouttes = { taille = Vector3.new(0.42, 0.42, 0.42), gravite = 120, frein = 0.4, vitesse = { 14, 44 }, duree = 0.9, boule = true },
	echardes = { taille = Vector3.new(0.11, 0.11, 1.2), gravite = 95, frein = 0.5, vitesse = { 20, 54 }, duree = 0.9 },
	etincelles = { taille = Vector3.new(0.07, 0.07, 1.6), gravite = 60, frein = 1, vitesse = { 40, 95 }, duree = 0.5, brille = true, file = true, couleur = rgb(255, 190, 70) },
	braises = { taille = Vector3.new(0.2, 0.2, 0.2), gravite = -7, frein = 1.6, vitesse = { 10, 40 }, duree = 1.5, brille = true, couleur = rgb(255, 110, 36) },
	paillettes = { taille = Vector3.new(0.24, 0.24, 0.24), gravite = 18, frein = 2, vitesse = { 14, 46 }, duree = 1.2, brille = true },
}

-- Vitesse d'un petit éclat, dans le repère du mur : en gerbe, surtout vers le joueur (+z).
function Casse.gerbe(genre, a: () -> number): Vector3
	local d = Vector3.new(s(a), s(a) * 0.8 + 0.35, a() * 1.3 - 0.45).Unit
	return d * (genre.vitesse[1] + (genre.vitesse[2] - genre.vitesse[1]) * a())
end

-- Position après t secondes (freinage exponentiel et gravité).
function Casse.vol(genre, v: Vector3, t: number): Vector3
	return v * ((1 - math.exp(-genre.frein * t)) / genre.frein) - Vector3.new(0, genre.gravite * t * t / 2, 0)
end

-- Morceaux d'un mur modélisé : { centre x, y, profondeur, angles, longueur du plus grand côté, numéro du modèle }.
function Casse.morceaux(recette, L: number, H: number, a: () -> number)
	local nx, ny = recette.grille[1], recette.grille[2]
	local cx, cy = L / nx, H / ny
	local liste = {}
	for i = 0, nx - 1 do
		for j = 0, ny - 1 do
			table.insert(liste, {
				x = (i + 0.5 + s(a) * 0.2) * cx - L / 2,
				y = (j + 0.5 + s(a) * 0.2) * cy,
				z = s(a) * 0.4,
				angles = Vector3.new(s(a) * 0.4, s(a) * 0.4, a() * math.pi * 2),
				longueur = math.max(cx, cy) * (0.95 + a() * 0.5) * recette.taille,
				modele = 1 + math.floor(a() * 5) % 5,
			})
		end
	end
	return liste
end

-- Temps avant le départ d'un morceau, vitesse et rotation. puissance : force du coup (0,75 à 1,35).
function Casse.lancer(recette, dx: number, dy: number, puissance: number, a: () -> number): (number, Vector3, Vector3)
	local r = math.sqrt(dx * dx + dy * dy)
	local delai, x, y, z = recette.depart(dx, dy, r, math.exp(-r / 6), a)
	local k = 0.55 + 0.45 * puissance
	return delai, Vector3.new(x, y, z) * k, Vector3.new(s(a), s(a), s(a)) * recette.tour * k
end

return Casse
