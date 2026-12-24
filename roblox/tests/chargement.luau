-- Images de l'écran de chargement : lune run tests/chargement, puis outils/attaques/apercu/ecran.cjs avec g_debut, g_milieu, g_plein.
local fs, serde = require("@lune/fs"), require("@lune/serde")
local F = require("./faux")
local Maillages = F.charger("src/client/Maillages")
Maillages.preparerTout = function() while Maillages.avancee < 1 do F.env.task.wait() end end
local finir
F.env.task.spawn(function() finir = F.charger("src/client/Chargement")() end)
local images = {}
local function photo(nom) images[nom] = { gui = F.arbre(F.gui), scene = F.vue() }; images[nom].scene.pieces = F.scene(F.monde) end
for _, q in { { "g_debut", 0.3 }, { "g_milieu", 0.72 }, { "g_plein", 1 } } do Maillages.avancee = q[2]; F.avancer(4); photo(q[1]) end
assert(finir, "chargement pas fini"); finir(); F.avancer(2)
assert(not F.monde:FindFirstChild("Maquette") and #F.gui:GetChildren() > 0 and not F.gui:FindFirstChild("Chargement"), "écran de chargement resté")
local m = {}
for i, q in F.maillages do
	local v, c, t, n = {}, {}, {}, {}
	for f, coins in q.t do for k, s in coins do
		local p, w, o = q.v[s], q.n[q.tn[f][k]], q.c[q.tc[f][k]]
		for _, x in { p.X, p.Y, p.Z } do table.insert(v, x) end; for _, x in { w.X, w.Y, w.Z } do table.insert(n, x) end; for _, x in { o.R, o.G, o.B } do table.insert(c, x) end
		table.insert(t, #t)
	end end
	m[i] = { v = v, c = c, t = t, n = n }
end
fs.writeFile("/tmp/apercu-maillages.json", serde.encode("json", m))
for nom, a in images do fs.writeFile(`/tmp/apercu-{nom}.json`, serde.encode("json", a)) end
print("chargement : ok")
