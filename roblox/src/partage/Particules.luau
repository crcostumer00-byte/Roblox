-- Petits éclats dessinés (calcul pur, affichés par client/Effets.luau).
-- taille, gravité, freinage de l'air, vitesse (min, max), durée, brille (néon), file (orienté selon sa vitesse).
local rgb = Color3.fromRGB
local Particules = {}

Particules.genres = {
	confettis = { taille = Vector3.new(0.5, 0.36, 0.05), gravite = 26, frein = 2.2, vitesse = { 18, 46 }, duree = 1.7 },
	cailloux = { taille = Vector3.new(0.4, 0.34, 0.38), gravite = 130, frein = 0.2, vitesse = { 14, 46 }, duree = 0.9 },
	etincelles = { taille = Vector3.new(0.07, 0.07, 1.6), gravite = 60, frein = 1, vitesse = { 40, 95 }, duree = 0.5, brille = true, file = true, couleur = rgb(255, 190, 70) },
	braises = { taille = Vector3.new(0.2, 0.2, 0.2), gravite = -7, frein = 1.6, vitesse = { 10, 40 }, duree = 1.5, brille = true, couleur = rgb(255, 110, 36) },
	paillettes = { taille = Vector3.new(0.24, 0.24, 0.24), gravite = 18, frein = 2, vitesse = { 14, 46 }, duree = 1.2, brille = true },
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
