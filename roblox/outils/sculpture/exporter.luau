-- Écrit dans sortie/formes.json les dessins en formes simples (créatures, plantes) et les couleurs des gants : matière première de sculpter.py.
-- Depuis la racine : lune run outils/sculpture/exporter
local fs, serde = require("@lune/fs"), require("@lune/serde")
local F = require("../../tests/faux")
local B, Flore = F.charger("src/client/Bestiaire"), F.charger("src/client/Flore")
local Bio, Obj = F.charger("src/partage/Biomes"), F.charger("src/partage/Objets")
local CF, I = F.roblox.CFrame, F.roblox.Instance.new
local r = {}
local function relever(m)
	local t = {}
	for _, p in m:GetChildren() do
		local s = p:FindFirstChildOfClass("SpecialMesh")
		table.insert(t, { cf = { p.CFrame:GetComponents() }, s = { p.Size.X, p.Size.Y, p.Size.Z }, c = { p.Color.R, p.Color.G, p.Color.B },
			f = if s then s.MeshType.Name else p.Shape.Name, m = p.Material.Name })
	end
	return t
end
for _, c in Bio.creatures do
	local m = I("Folder")
	B.construire({ id = c.id, taille = 1, teinte = 1 }, CF.new(), m)
	r[c.id] = { genre = "creature", pieces = relever(m) }
end
local vus = {}
for n, b in Bio.liste do
	for v = 1, Flore.VARIANTES do
		local g, premier = v * 97 + n * 31, true
		local function a()
			if premier then premier = false return (v - 0.5) / Flore.VARIANTES end
			g = (g * 1103515245 + 12345) % 2147483648
			return g / 2147483648
		end
		local m = I("Folder")
		Flore.dessiner({ parent = m, origine = CF.new(), pieces = {} }, CF.new(), 1, b, a)
		local p = relever(m)
		local cle = serde.encode("json", p)
		if not vus[cle] then -- un dessin identique ne se sculpte qu'une fois
			vus[cle] = true
			r[`{b.decor}-{v}`] = { genre = "plante", pieces = p }
		end
	end
end
for _, g in Obj.gants do
	r["gant-" .. g.id] = { genre = "gant", couleur = { g.couleur.R, g.couleur.G, g.couleur.B }, accent = { g.accent.R, g.accent.G, g.accent.B }, materiau = g.materiau.Name }
end
if not fs.isDir("outils/sculpture/sortie") then fs.writeDir("outils/sculpture/sortie") end
fs.writeFile("outils/sculpture/sortie/formes.json", serde.encode("json", r))
print("formes exportées")
