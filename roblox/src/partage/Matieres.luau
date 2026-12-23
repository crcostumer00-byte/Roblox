-- Les matières de mur. "seuil" = nombre de murs cassés avant qu'elle apparaisse.
-- "mode" = façon de se briser (voir client/Mur.luau).
local M = Enum.Material
local rgb = Color3.fromRGB

local liste = {
	{ id = "papier", nom = "PAPIER", seuil = 0, pv = 0.35, poids = 10, mode = "feuilles", materiau = M.SmoothPlastic, couleur = rgb(252, 248, 232), epaisseur = 0.3, onomatopee = "FRRRT!", kana = "ビリッ" },
	{ id = "sable", nom = "SABLE", seuil = 0, pv = 0.7, poids = 10, mode = "grains", materiau = M.Sand, couleur = rgb(236, 200, 128), epaisseur = 2.4, onomatopee = "POUF!", kana = "ザザッ" },
	{ id = "verre", nom = "VERRE", seuil = 0, pv = 0.9, poids = 10, mode = "eclats", materiau = M.Glass, couleur = rgb(150, 220, 240), transparence = 0.45, epaisseur = 0.4, onomatopee = "CLING!", kana = "ガシャン" },
	{ id = "carton", nom = "CARTON", seuil = 3, pv = 0.8, poids = 8, mode = "feuilles", materiau = M.Cardboard, couleur = rgb(196, 146, 92), epaisseur = 0.7, onomatopee = "SCRATCH!", kana = "バリッ" },
	{ id = "gelee", nom = "GELÉE", seuil = 5, pv = 1.0, poids = 8, mode = "grains", materiau = M.Glass, couleur = rgb(255, 96, 160), transparence = 0.25, epaisseur = 2.4, onomatopee = "SPLOTCH!", kana = "ぷるん" },
	{ id = "bambou", nom = "BAMBOU", seuil = 8, pv = 1.15, poids = 9, mode = "tubes", materiau = M.Wood, couleur = rgb(134, 184, 82), epaisseur = 1.2, onomatopee = "TCHAK!", kana = "バキッ" },
	{ id = "bois", nom = "BOIS", seuil = 12, pv = 1.3, poids = 10, mode = "planches", materiau = M.WoodPlanks, couleur = rgb(168, 106, 60), epaisseur = 0.9, onomatopee = "CRAC!", kana = "メキッ" },
	{ id = "glace", nom = "GLACE", seuil = 16, pv = 1.45, poids = 9, mode = "eclats", materiau = M.Ice, couleur = rgb(176, 228, 255), transparence = 0.15, epaisseur = 1.4, onomatopee = "KRRRK!", kana = "パリン" },
	{ id = "brique", nom = "BRIQUE", seuil = 22, pv = 1.7, poids = 10, mode = "briques", materiau = M.Brick, couleur = rgb(188, 78, 58), epaisseur = 1.5, onomatopee = "BAOUM!", kana = "ドゴォ" },
	{ id = "beton", nom = "BÉTON", seuil = 30, pv = 2.1, poids = 9, mode = "blocs", materiau = M.Concrete, couleur = rgb(168, 168, 172), epaisseur = 1.8, onomatopee = "BRAAM!", kana = "ドドン" },
	{ id = "acier", nom = "ACIER", seuil = 40, pv = 2.7, poids = 8, mode = "plaques", materiau = M.DiamondPlate, couleur = rgb(132, 142, 158), epaisseur = 1.1, onomatopee = "KLANG!", kana = "ガキィン" },
	{ id = "obsidienne", nom = "OBSIDIENNE", seuil = 55, pv = 3.3, poids = 7, mode = "blocs", materiau = M.Basalt, couleur = rgb(44, 32, 56), lueur = rgb(255, 72, 40), epaisseur = 2, onomatopee = "GRONDE!", kana = "ゴゴゴ" },
	{ id = "cristal", nom = "CRISTAL", seuil = 70, pv = 3.8, poids = 7, mode = "eclats", materiau = M.Neon, couleur = rgb(178, 110, 255), transparence = 0.1, epaisseur = 1.2, onomatopee = "SHIIING!", kana = "キィン" },
	-- rare : beaucoup de pièces
	{ id = "or", nom = "OR", seuil = 4, pv = 1.4, poids = 3, valeur = 5, mode = "plaques", materiau = M.Foil, couleur = rgb(255, 200, 40), epaisseur = 1.2, onomatopee = "JACKPOT!", kana = "キラキラ" },
}

local parId = {}
for _, m in liste do
	parId[m.id] = m
end

return { liste = liste, parId = parId }
