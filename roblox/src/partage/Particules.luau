-- Petites briques qui volent (calcul pur, affichées par client/Effets.luau).
-- taille : côté de la brique ; gravité ; freinage de l'air ; vitesse (min, max) ; durée.
local Particules = {}

Particules.genres = {
	confettis = { taille = 0.42, gravite = 16, frein = 2.4, vitesse = { 12, 30 }, duree = 2 },
	cailloux = { taille = 0.3, gravite = 70, frein = 0.6, vitesse = { 10, 26 }, duree = 1.1 },
	briques = { taille = 0.8, gravite = 62, frein = 0.5, vitesse = { 16, 34 }, duree = 1.7 },
	etincelles = { taille = 0.32, gravite = 34, frein = 1.6, vitesse = { 14, 34 }, duree = 1 },
	braises = { taille = 0.3, gravite = -4, frein = 1.8, vitesse = { 8, 24 }, duree = 1.6 },
	paillettes = { taille = 0.28, gravite = 10, frein = 2, vitesse = { 8, 24 }, duree = 1.5 },
}

-- Vitesse de départ, dans le repère de l'impact : en gerbe, surtout vers +z.
function Particules.gerbe(genre, a: () -> number): Vector3
	local d = Vector3.new(a() * 2 - 1, (a() * 2 - 1) * 0.8 + 0.35, a() * 1.3 - 0.45).Unit
	return d * (genre.vitesse[1] + (genre.vitesse[2] - genre.vitesse[1]) * a())
end

-- Position après t secondes (freinage exponentiel et gravité).
function Particules.vol(genre, v: Vector3, t: number): Vector3
	return v * ((1 - math.exp(-genre.frein * t)) / genre.frein) - Vector3.new(0, genre.gravite * t * t / 2, 0)
end

return Particules
