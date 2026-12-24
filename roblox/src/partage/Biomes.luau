-- Les biomes traversés par l'onde de choc, du plus proche au plus lointain, et les créatures qui y vivent.
-- seuil : portée à partir de laquelle l'onde entre dans le biome. Les modèles sont dans client/Bestiaire.luau.
local rgb = Color3.fromRGB
local M = Enum.Material

local Biomes = {}

-- sol, sol2 : damier ; roche : falaises ; mousse : bord des falaises ; plante, plante2 : végétation ; decor : voir client/Monde.luau
-- matieres : sol, falaises, bord des falaises, feuillage (textures fournies par Roblox, rien à charger)
Biomes.liste = {
	{ nom = "Prateria Sakurina", seuil = 0, decor = "cerisiers", matieres = { M.Grass, M.Rock, M.LeafyGrass, M.LeafyGrass }, sol = rgb(126, 196, 92), sol2 = rgb(110, 180, 82), roche = rgb(146, 98, 84), mousse = rgb(244, 150, 186), plante = rgb(250, 160, 196), plante2 = rgb(255, 196, 214), tronc = rgb(110, 66, 58) },
	{ nom = "Savana Doratina", seuil = 60, decor = "savane", matieres = { M.Ground, M.Sandstone, M.Grass, M.LeafyGrass }, sol = rgb(236, 184, 84), sol2 = rgb(224, 168, 70), roche = rgb(190, 112, 62), mousse = rgb(214, 160, 58), plante = rgb(170, 160, 56), plante2 = rgb(200, 184, 72), tronc = rgb(120, 74, 44) },
	{ nom = "Giungla Smeraldina", seuil = 600, decor = "jungle", matieres = { M.LeafyGrass, M.Rock, M.LeafyGrass, M.LeafyGrass }, sol = rgb(48, 140, 78), sol2 = rgb(40, 124, 70), roche = rgb(74, 88, 76), mousse = rgb(34, 160, 84), plante = rgb(28, 150, 92), plante2 = rgb(96, 196, 84), tronc = rgb(92, 64, 44) },
	{ nom = "Deserto Piccantino", seuil = 7e3, decor = "desert", matieres = { M.Sand, M.Sandstone, M.Sandstone, M.Grass }, sol = rgb(232, 126, 74), sol2 = rgb(218, 110, 62), roche = rgb(168, 62, 48), mousse = rgb(226, 100, 60), plante = rgb(64, 160, 104), plante2 = rgb(96, 188, 120), tronc = rgb(140, 60, 46) },
	{ nom = "Montagna Gelatina", seuil = 90e3, decor = "neige", matieres = { M.Snow, M.Glacier, M.Snow, M.LeafyGrass }, sol = rgb(226, 238, 252), sol2 = rgb(204, 222, 246), roche = rgb(118, 142, 184), mousse = rgb(244, 250, 255), plante = rgb(70, 136, 150), plante2 = rgb(236, 246, 255), tronc = rgb(92, 74, 82) },
	{ nom = "Palude Puzzolina", seuil = 1.2e6, decor = "marais", matieres = { M.Mud, M.Slate, M.LeafyGrass, M.LeafyGrass }, sol = rgb(116, 82, 148), sol2 = rgb(100, 70, 134), roche = rgb(66, 52, 92), mousse = rgb(150, 214, 96), plante = rgb(176, 88, 206), plante2 = rgb(140, 230, 110), tronc = rgb(214, 196, 190) },
	{ nom = "Fondo Marinello", seuil = 16e6, decor = "mer", matieres = { M.Sand, M.Rock, M.Pebble, M.SmoothPlastic }, sol = rgb(56, 170, 196), sol2 = rgb(46, 152, 184), roche = rgb(38, 84, 144), mousse = rgb(255, 128, 122), plante = rgb(255, 112, 118), plante2 = rgb(255, 196, 96), tronc = rgb(120, 220, 210) },
	{ nom = "Vulcano Bollentino", seuil = 220e6, decor = "volcan", matieres = { M.Basalt, M.CrackedLava, M.Basalt, M.SmoothPlastic }, sol = rgb(76, 56, 66), sol2 = rgb(64, 46, 56), roche = rgb(48, 34, 44), mousse = rgb(255, 106, 36), plante = rgb(255, 120, 40), plante2 = rgb(255, 196, 60), tronc = rgb(44, 32, 40) },
	{ nom = "Città Neonina", seuil = 3e9, decor = "neon", matieres = { M.DiamondPlate, M.Metal, M.Neon, M.SmoothPlastic }, sol = rgb(58, 60, 108), sol2 = rgb(48, 48, 92), roche = rgb(36, 34, 70), mousse = rgb(64, 232, 255), plante = rgb(255, 64, 180), plante2 = rgb(64, 232, 255), tronc = rgb(84, 88, 140) },
	{ nom = "Pianeta Stranino", seuil = 45e9, decor = "planete", matieres = { M.Salt, M.Rock, M.LeafyGrass, M.LeafyGrass }, sol = rgb(170, 74, 214), sol2 = rgb(148, 58, 196), roche = rgb(112, 84, 196), mousse = rgb(96, 240, 160), plante = rgb(84, 226, 150), plante2 = rgb(190, 255, 120), tronc = rgb(80, 60, 170) },
}
Biomes.FIN = 700e9 -- portée qui atteint le bout du dernier biome

-- Cinq créatures par biome, de la commune à la divine. Noms originaux.
local NOMS = {
	{ "Lapino Mochino", "Volpino Baguettino", "Gruetta Violinetta", "Cervolo Sakurolo", "Dragolino Ramenolo" },
	{ "Souricetta Raclettina", "Zebrando Pianolando", "Giraffona Lampadona", "Leonardo Spaghettardo", "Solario Leonario" },
	{ "Ranocchio Skateocchio", "Papagallo Radiogallo", "Scimmiotto Tamburotto", "Tigretto Scooteretto", "Serpentino Trombonino" },
	{ "Lucertolo Tacolo", "Tatounino Casserolino", "Cammello Caravanello", "Scorpio Telefonio", "Fenicio Barbecuccio" },
	{ "Pinguino Gelatino", "Leprotto Sciotto", "Orsone Igloone", "Lupo Discolupo", "Mammutto Aspiratutto" },
	{ "Funghetto Gommetto", "Lumaca Teierina", "Pipistrello Ombrello", "Rospone Calderone", "Idra Idrantina" },
	{ "Pesciolino Boccalino", "Granchetto DJ", "Tartaruga Sottomaruga", "Medusa Lampadusa", "Balenone Autobussone" },
	{ "Braciolino Peperonino", "Salamandra Asciugandra", "Tartaforno Pizzaforno", "Toro Trattoro", "Dragone Locomotone" },
	{ "Robogatto Arcadatto", "Lucciola Dronuccia", "Pandino Consolino", "Volpina VRina", "Titanone Distributone" },
	{ "Blobbo Microondobbo", "Occhione Satellitone", "Mantide Karatide", "Lince Astronautince", "Divorone Lunone" },
}

Biomes.creatures = {} -- { id = "3b", nom, biome, rarete }
Biomes.parId = {}
for b, noms in NOMS do
	local ici = {}
	for r, nom in noms do
		local c = { id = b .. string.sub("abcde", r, r), nom = nom, biome = b, rarete = r }
		ici[r] = c
		table.insert(Biomes.creatures, c)
		Biomes.parId[c.id] = c
	end
	Biomes.liste[b].creatures = ici
end

-- Où s'arrête une onde de cette portée : numéro du biome et avancée dedans (0 à 1).
function Biomes.position(portee: number): (number, number)
	local n = 1
	for i, b in Biomes.liste do
		if portee >= b.seuil then
			n = i
		end
	end
	local bas = math.max(Biomes.liste[n].seuil, 1)
	local haut = if Biomes.liste[n + 1] then Biomes.liste[n + 1].seuil else Biomes.FIN
	return n, math.clamp(math.log(math.max(portee, 1) / bas) / math.log(haut / bas), 0, 1)
end

return Biomes
