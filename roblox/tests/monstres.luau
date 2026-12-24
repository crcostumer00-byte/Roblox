-- Images des monstres géants sur un sol nu, au repos et en plein rugissement, effets compris :
-- lune run tests/monstres 8e 10e …, puis outils/attaques/apercu/ecran.cjs avec m_8e, r_8e…
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local F = require("./faux")
local roblox, charger = F.roblox, F.charger
local CF, V3, I = roblox.CFrame, roblox.Vector3, roblox.Instance.new
local Config = charger("src/partage/Config")
local Maillages, Bestiaire, Squelette, EffetsMonstres = charger("src/client/Maillages"), charger("src/client/Bestiaire"), charger("src/client/Squelette"), charger("src/client/EffetsMonstres")
local Bio = charger("src/partage/Biomes")
local demandes = require("@lune/process").args
local ids = {}
for _, c in Bio.creatures do if c.rarete >= 4 and (#demandes == 0 or table.find(demandes, c.id)) then table.insert(ids, c.id) end end
charger("src/client/Plaques").origine = V3.new(0, 0, 0)
F.env.task.spawn(function() Maillages.preparerBriques() end)
F.avancer(0.2)
local vide, vues, sorties = F.arbre(I("ScreenGui")), {}, {}
for n, id in ids do
	local fait = false
	if not Bestiaire.pret(id, function() fait = true end) then assert(F.avancer(20, function() return fait end), id) end
	assert(Squelette.existe(id), id .. " : pas d'os")
	local m = I("Model"); m.Parent = F.monde
	local pieces, places = Bestiaire.construire({ id = id, taille = 1, teinte = 1 }, CF.new(), m)
	local haut, large = Bestiaire.mesure(places, pieces)
	local b = { modele = m, pieces = pieces, places = places, cadres = {} }
	EffetsMonstres.allumer(b, id, 3)
	local s = Bestiaire.squelette(places)
	s.calme = true
	local joueur = I("Part"); joueur.Size = V3.new(2, 5, 1); joueur.CFrame = CF.new(-large * 0.75, 2.5, -large * 0.9); joueur.Color = roblox.Color3.fromRGB(240, 200, 60); joueur.Anchored = true; joueur.Parent = m
	local r = math.max(haut, large * 1.3)
	local function prendre(nom, tour)
		F.env.CAMERA.CFrame = CF.lookAt(CF.Angles(0, tour, 0) * V3.new(0, haut * 0.32, -r * 1.18), V3.new(0, haut * 0.5, 0)); F.env.CAMERA.FieldOfView = 50
		F.avancer(1 / 30)
		local v = F.vue(); v.pieces = F.scene(F.monde); v.fond = "#3a2c40"
		sorties[nom] = v
	end
	F.env.CAMERA.CFrame = CF.new(0, 20, -60)
	for _ = 1, 60 do F.avancer(1 / 60); Bestiaire.poser(b, CF.new(), 1) end
	-- l'animation reste continue : aucune pièce ne saute, même au rugissement
	local avant, pire = table.clone(b.cadres), 0
	Squelette.rugir(s)
	for k = 1, 190 do
		F.avancer(1 / 60); Bestiaire.poser(b, CF.new(), 1)
		for i, c in b.cadres do pire = math.max(pire, (c.Position - avant[i].Position).Magnitude); avant[i] = c end
		if k == 80 then prendre("r_" .. id, 0.5) end
	end
	assert(pire < haut * 0.09, `{id} : saut de {pire}`)
	F.avancer(1); for _ = 1, 5 do F.avancer(1 / 60); Bestiaire.poser(b, CF.new(), 1) end
	prendre("m_" .. id, -0.5)
	print(id, "haut", math.floor(haut), "demi-largeur", math.floor(large), #pieces, "pièces, plus grand pas", math.floor(pire * 100) / 100)
	m:Destroy()
end
local mm = {}
for i, q in F.maillages do
	local v, c, t, n = {}, {}, {}, {}
	for f, coins in q.t do for k, s in coins do
		local p, w, o = q.v[s], if q.tn[f] then q.n[q.tn[f][k]] else V3.yAxis, q.c[q.tc[f][k]]
		for _, x in { p.X, p.Y, p.Z } do table.insert(v, x) end; for _, x in { w.X, w.Y, w.Z } do table.insert(n, x) end; for _, x in { o.R, o.G, o.B } do table.insert(c, x) end
		table.insert(t, #t)
	end end
	mm[i] = { v = v, c = c, t = t, n = n }
end
fs.writeFile("/tmp/apercu-maillages.json", serde.encode("json", mm))
for nom, v in sorties do fs.writeFile(`/tmp/apercu-{nom}.json`, serde.encode("json", { gui = vide, scene = v })) end
print("MONSTRES : bons")
