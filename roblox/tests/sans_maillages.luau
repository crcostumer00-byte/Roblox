-- Si Roblox refuse de fabriquer les maillages, le jeu démarre quand même avec ses formes simples.
local F = require("./faux")
F.maillagesRefuses = true
local M = F.charger("src/client/Maillages")
M.preparerTout(5)
assert(M.erreur and not M.modele("1a"), "le refus n'est pas vu")
local erreur = M.erreur
local CF, I = F.roblox.CFrame, F.roblox.Instance.new
local B, Mo, G, Fig = F.charger("src/client/Bestiaire"), F.charger("src/client/Monde"), F.charger("src/client/Gants"), F.charger("src/client/Figurine")
local d = I("Folder")
assert(#B.construire({ id = "1a", taille = 1, teinte = 4 }, CF.new(), d) > 10)
assert(#F.pieces(Mo.biome(2, CF.new())) > 100)
Fig.nouvelle(I("ViewportFrame")):habiller(F.charger("src/partage/Objets").gants[2])
-- Sans la méthode qui fige, les copies de taille fixe prennent le relais.
F.maillagesRefuses, F.sansFiger, M.erreur = false, true, nil
M.preparerTout(5)
assert(not M.erreur and M.modele("1a"), M.erreur)
-- Les gants sont fabriqués à la demande, et le gauche est le miroir du droit.
local prets = 0
for _, cote in { false, true } do assert(not M.gant("or", cote, function() prets += 1 end)) end
F.avancer(3); assert(prets == 2, "gants pas prêts")
local d2, g2 = M.gant("or", false), M.gant("or", true)
assert(#d2 == #g2 and d2[1].cadre.X == -g2[1].cadre.X and d2[1].cadre.Y == g2[1].cadre.Y)
print("SANS MAILLAGES : le jeu garde ses formes simples (" .. erreur:sub(1, 60) .. ")")
