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
	bases[i] = CF.new(x, 0.9, -170)
	moi:SetAttribute("Places", 18); moi:SetAttribute("Emplacement", "3")
	moi:SetAttribute("Enclos", "1a:1:1,2b:2:1,3c:1:1,4d:1:1,5e:2:1,6a:1:1,7b:1:1,8c:1:1,9d:1:1,10e:1:1,1b:1:1,2c:2:1,3d:1:1,4e:1:1,5a:1:1,6b:1:1,7c:1:1,8d:1:1")
	charger("src/client/Enclos").creer(e, bases[i])
end
charger("src/client/Ville").construire(bases[3], function() end)
fini = true
end)
F.avancer(12)
assert(fini)
charger("src/client/Promeneurs").demarrer()
if fs.isFile("src/client/Geants.luau") then charger("src/client/Geants").demarrer(); F.avancer(tonumber(require("@lune/process").args[1]) or 6) end
local B = bases[3].Position
local VUES = {
	s_haut = { B.X + 40, 62, -60, B.X, 0, -122 }, s_entree = { B.X, 9, -78, B.X, 6, -120 }, s_dedans = { B.X + 1, 8, -139, B.X - 8, 4, -112 }, s_droite = { B.X - 3, 8, -101, B.X + 14, 4, -122 },
	s_torii = { B.X + 5, 12, -134, B.X, 6, -170 }, s_rue = { 6, 8, 236, 0, 12, 100 }, s_place = { -30, 9, 62, 14, 14, -20 }, s_tout = { 150, 130, 240, 0, 0, -40 }, s_allee = { 0, 10, -60, 0, 6, -140 }, s_ciel = { 0, 8, 60, 20, 60, -200 },
	s_dragon = { 20, 12, 60, -60, 70, -20 }, s_oni = { -186, 30, -40, -276, 46, -95 }, s_oni2 = { -196, 50, -150, -276, 60, -95 }, s_tortue = { 196, 26, -60, 278, 34, -110 }, s_tortue2 = { 205, 12, -205, 278, 38, -115 }, s_coup = { -200, 22, -20, -262, 44, -110 }, s_vol = { -30, 90, -60, -80, 85, -110 }, s_ouest = { 37, 9, -146, -100, 30, -100 }, s_est = { -37, 9, -93, 100, 24, -95 }, s_plaza = { 10, 7, 44, -10, 26, -100 },
	s_prom = { -16, 6, 46, -2, 4, 28 }, s_prom2 = { 2, 6, 84, 2, 3, 110 }, s_prom3 = { 30, 6, -48, 2, 3, -26 },
	s_loin = { -60, 30, -20, -40, 40, -330 },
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
fs.writeFile("/tmp/apercu-maillages.json", serde.encode("json", maillages()))
local pieces, tri = F.scene(monde), 0
for _, o in monde:GetDescendants() do local k = o:IsA("BasePart") and o:GetAttribute("Maillage"); if k then tri += #F.maillages[k].t end end
print("heure", F.heure, F.heure % 22); print(#pieces, "pièces", tri, "triangles")
local vide = F.arbre(I("ScreenGui"))
for nom, v in VUES do
	F.env.CAMERA.CFrame = CF.lookAt(V3.new(v[1], v[2], v[3]), V3.new(v[4], v[5], v[6]))
	local s = F.vue(); s.pieces = pieces
	fs.writeFile(`/tmp/apercu-{nom}.json`, serde.encode("json", { gui = vide, scene = s }))
end
