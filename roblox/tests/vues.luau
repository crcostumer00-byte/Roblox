-- Images rapides du village et des abris, sans jouer : lune run tests/vues, puis outils/attaques/apercu/ecran.cjs avec les noms ci-dessous.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local F = require("./faux")
local roblox, charger, moi = F.roblox, F.charger, F.moi
local CF, V3, I = roblox.CFrame, roblox.Vector3, roblox.Instance.new
local Config = charger("src/partage/Config")
local Maillages = charger("src/client/Maillages")
local monde = F.monde
local carte = I("Folder"); carte.Name = "Carte"; carte.Parent = monde
local bases = {}
local fini = false
F.env.task.spawn(function()
Maillages.preparerTout(1e9)
for i, x in Config.TORIIS do
	local e = I("Folder"); e.Name = tostring(i); e:SetAttribute("Proprio", if i == 3 then moi.UserId else 0); e.Parent = monde
	bases[i] = CF.new(x, 0.9, Config.Z_TORII)
	moi:SetAttribute("Places", 18); moi:SetAttribute("Emplacement", "3")
	moi:SetAttribute("Enclos", "1a:1:1,2b:2:1,3c:1:1,4d:1:1,5e:2:1,6a:1:1,7b:1:1,8c:1:1,9d:1:1,10e:1:1,1b:1:1,2c:2:1,3d:1:1,4e:1:1,5a:1:1,6b:1:1,7c:1:1,8d:1:1")
	charger("src/client/Enclos").creer(e, bases[i])
end
charger("src/client/Plaques").origine = bases[3].Position
charger("src/client/Ville").construire(bases[3], function() end)
fini = true
end)
F.avancer(12)
assert(fini)
charger("src/client/Promeneurs").demarrer()
if fs.isFile("src/client/Geants.luau") then charger("src/client/Geants").demarrer(); F.avancer(tonumber(require("@lune/process").args[1]) or 6) end
local B = bases[3].Position
charger("src/client/Plaques").demarrer()
local Z = Config.Z_TORII
local VUES = {
	s_base = { B.X, 190, Z + 150, B.X, 0, Z + 110 }, s_haut = { B.X + 90, 120, Z + 300, B.X, 0, Z + 130 }, s_entree = { B.X, 9, -82, B.X, 9, -150 }, s_dedans = { B.X + 1, 9, -196, B.X - 16, 6, -150 }, s_droite = { B.X - 6, 9, -124, B.X + 28, 6, -165 },
	s_chemin = { B.X, 9, Z + 196, B.X, 5, Z + 100 }, s_chemin2 = { B.X + 15, 26, Z + 200, B.X - 2, 2, Z + 90 }, s_retour = { B.X - 3, 9, Z + 30, B.X, 9, Z + 120 },
	s_torii = { B.X + 8, 14, Z + 70, B.X, 12, Z }, s_rue = { 6, 8, 236, 0, 12, 100 }, s_place = { -30, 9, 62, 14, 14, -20 }, s_tout = { 270, 260, 260, 0, 0, -170 }, s_allee = { 0, 10, -60, 0, 10, -200 },
	s_lancer = { B.X, 9, Z + 22, B.X, 9, Z - 70 }, s_zone = { B.X + 60, 70, Z - 2, B.X - 6, 0, Z - 130 }, s_zone2 = { B.X - 12, 7, Z - 70, B.X + 40, 12, Z - 140 }, s_zone3 = { B.X + 8, 10, Z - 190, B.X, 16, Z - 270 }, s_canal = { B.X + 36, 6, Z - 40, B.X + 42, 5, Z - 120 },
	s_dragon = { 20, 12, 60, -60, 90, -40 }, s_oni = { -330, 30, -100, -500, 70, -150 }, s_tortue = { 330, 26, -100, 480, 40, -170 }, s_pre = { 120, 10, -60, 220, 10, 60 }, s_pre2 = { -100, 40, 60, -260, 4, 120 },
	s_prom = { -16, 6, 46, -2, 4, 28 }, s_loin = { -60, 40, -40, -60, 40, -430 },
}
local function maillages()
	local m = {}
	for i, q in F.maillages do
		local v, c, t = {}, {}, {}
		if next(q.tn) then
			local n = {}
			for f, coins in q.t do for k, s in coins do
				local p, w, o = q.v[s], q.n[q.tn[f][k]], q.c[q.tc[f][k]]
				for _, x in { p.X, p.Y, p.Z } do table.insert(v, x) end; for _, x in { w.X, w.Y, w.Z } do table.insert(n, x) end; for _, x in { o.R, o.G, o.B } do table.insert(c, x) end
				table.insert(t, #t)
			end end
			m[i] = { v = v, c = c, t = t, n = n }
			continue
		end
		for _, p in q.v do for _, x in { p.X, p.Y, p.Z } do table.insert(v, x) end end
		for _, o in q.c do for _, x in { o.R, o.G, o.B } do table.insert(c, x) end end
		for _, f in q.t do for _, k in f do table.insert(t, k - 1) end end
		m[i] = { v = v, c = c, t = t }
	end
	return m
end
local pieces, tri = F.scene(monde), 0
for _, o in monde:GetDescendants() do local k = o:IsA("BasePart") and o:GetAttribute("Maillage"); if k then tri += #F.maillages[k].t end end
local par, PAR_MODELE = {}, {} -- où passent les triangles
for _, o in monde:GetDescendants() do
	local k = o:IsA("BasePart") and o:GetAttribute("Maillage")
	if k then
		local nom = `{if o.Parent.Name == "Plaques" then "" else o.Parent.Name .. " "}{o.Name}`
		if not par[nom] then par[nom] = { nom = nom, n = 0, t = 0 }; table.insert(PAR_MODELE, par[nom]) end
		par[nom].n += 1; par[nom].t += #F.maillages[k].t
	end
end
table.sort(PAR_MODELE, function(x, y) return x.t > y.t end)
for i = 1, math.min(34, #PAR_MODELE) do print(PAR_MODELE[i].nom, PAR_MODELE[i].n, PAR_MODELE[i].t) end
print("heure", F.heure, F.heure % 22); print(#pieces, "pièces", tri, "triangles")
local vide = F.arbre(I("ScreenGui"))
for nom, v in VUES do
	F.env.CAMERA.CFrame = CF.lookAt(V3.new(v[1], v[2], v[3]), V3.new(v[4], v[5], v[6]))
	F.avancer(0.7) -- le tapis de plots rejoint la caméra, les plots lointains s'effacent
	local s = F.vue(); s.pieces = F.scene(monde)
	local vus = 0
	for _, p in s.pieces do vus += if p.k then #F.maillages[p.k].t else 0 end
	print(nom, vus, "triangles")
	fs.writeFile(`/tmp/apercu-{nom}.json`, serde.encode("json", { gui = vide, scene = s }))
end
fs.writeFile("/tmp/apercu-maillages.json", serde.encode("json", maillages()))
