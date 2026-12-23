-- Tire les débris de chaque matière avec le vrai module Partage/Casse et les écrit pour l'aperçu vidéo.
-- lune run outils/attaques/apercu/casse sortie.json   (depuis la racine du dépôt)
local fs, luau, roblox, serde, process = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox"), require("@lune/serde"), require("@lune/process")
local Enum2 = setmetatable({}, { __index = function() return setmetatable({}, { __index = function(_, k) return k end }) end })
local env = { Vector3 = roblox.Vector3, Vector2 = roblox.Vector2, Color3 = roblox.Color3, Enum = Enum2 }
local function charger(n) return luau.load(fs.readFile("src/partage/" .. n .. ".luau"), { environment = env })() end
local Casse, Mat, Frac = charger("Casse"), charger("Matieres"), charger("Fracture")
local Cat = charger("Catalogue")
local function v(x) return { x.X, x.Y, x.Z } end
local function c(x) return x and { x.R, x.G, x.B } end
local sortie = {}
for _, m in Mat.liste do
	local r = Casse.recettes[m.id]
	local t = { epaisseur = 2 * math.min(Cat["Mur_" .. m.id][4] + Cat["Mur_" .. m.id][7] / 2, 1.4), nom = m.nom, onomatopee = m.onomatopee, couleur = c(m.lueur or m.couleur), onde = c(r.onde), attente = r.attente or 0, flotte = r.flotte or 0, rebond = r.rebond, suspens = r.suspens or 0, eclate = r.eclate, duree = r.duree, sol = r.sol, morceaux = {}, eclats = {}, fissures = {}, nuages = {} }
	local ix, iy = 0.2, 3.6
	for _, q in Casse.morceaux(r, 18, 12, math.random) do
		local d, vit, tour = Casse.lancer(r, q.x - ix, q.y - iy, 1.35, math.random)
		table.insert(t.morceaux, { q.modele, q.x, q.y, q.z, q.angles.X, q.angles.Y, q.angles.Z, q.longueur, d, v(vit), v(tour) })
	end
	for _, f in Frac.fissures(18, 12, roblox.Vector2.new(ix, iy), 11, 11, math.random) do
		table.insert(t.fissures, { f[1].X, f[1].Y, f[2].X, f[2].Y, f[3] })
	end
	for _, p in r.particules do
		local g = Casse.genres[p[1]]
		if g then
			for _ = 1, p[2] do
				table.insert(t.eclats, { taille = v(g.taille * (0.7 + math.random() * 0.7)), v = v(Casse.gerbe(g, math.random)), frein = g.frein, gravite = g.gravite, duree = g.duree * (0.7 + math.random() * 0.5), brille = g.brille, file = g.file, boule = g.boule, couleur = c((g.couleur or m.lueur or m.couleur):Lerp(if math.random() < 0.5 then roblox.Color3.fromRGB(255, 226, 184) else roblox.Color3.fromRGB(26, 16, 30), math.random() * 0.28)) })
			end
		else
			table.insert(t.nuages, { p[1], math.ceil(p[2] / 3) })
		end
	end
	sortie[m.id] = t
end
fs.writeFile(process.args[1], serde.encode("json", sortie))
