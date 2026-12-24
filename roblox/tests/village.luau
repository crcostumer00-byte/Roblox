-- Le village est bien posé, même si les kits sont importés de travers ; rien ne gêne l'enclos ; le fichier de jeu est complet.
local fs = require("@lune/fs")
local F = require("./faux")
local roblox, charger, dossier = F.roblox, F.charger, F.dossier
local CF, V3 = roblox.CFrame, roblox.Vector3
local Catalogue, Plan = charger(dossier("src/partage/Catalogue")), charger(dossier("src/partage/Plan"))
local function importer(tour, echelle, cuit, melange)
	local ws = roblox.Instance.new("Folder")
	local c = roblox.Instance.new("Folder"); c.Name = "Carte"; c.Parent = ws
	local kits, doubles = {}, roblox.Instance.new("Model")
	for nom, v in Catalogue do
		-- melange : tout regroupé dans un seul modèle, chaque fichier décalé à sa façon
		local cle = if melange then "Groupe" else tostring(v.kit)
		if not kits[cle] then
			kits[cle] = roblox.Instance.new("Model"); kits[cle].Name = cle; kits[cle].Parent = ws
		end
		local p = roblox.Instance.new("MeshPart")
		p.Name = if #nom % 2 == 0 then nom .. "_Node" else nom
		p.Size = V3.new(v[5], v[6], v[7]) * echelle
		local r = CF.Angles(0, tour, 0)
		p.CFrame = CF.new(40 + v.kit * 90, 7, -300) * r * CF.new(V3.new(v[8], v[9], v[10]) * echelle)
		if cuit then p.CFrame = CF.new(p.CFrame.Position) end -- rotation cuite dans le maillage
		p.Parent = kits[cle]
		if melange and v.kit == 3 then -- fichier importé deux fois
			local q = p:Clone(); q.CFrame += V3.new(500, 0, 0); q.Name = p.Name; q.Parent = doubles
		end
	end
	if melange then doubles.Parent = ws end
	return ws
end
F.services.CollectionService = { AddTag = function() end }
F.services.ServerStorage = roblox.Instance.new("Folder")
F.services.Lighting = { GetSunDirection = function() return V3.new(1, 0.3, 0) end, ClockTime = 16.3 }
for _, cas in { { 0, 1, false }, { math.pi, 3, false }, { math.pi, 1, true }, { math.pi / 2, 0.28, false }, { 0, 1, false, true } } do
	local ws = importer(table.unpack(cas))
	F.env.workspace, F.env.RESERVE = ws, F.reserve
	F.reserve:ClearAllChildren()
	F.cache["src/serveur/Carte"] = nil
	local Carte = charger(dossier("src/serveur/Carte"))
	Carte.construire()
	assert(#ws:GetChildren() == 1, "restes d'import dans le jeu")
	local decor = ws:FindFirstChild("Carte"):FindFirstChild("Decor")
	local copies = decor:GetChildren()
	assert(#copies == #Plan.objets, #copies .. " modèles posés sur " .. #Plan.objets)
	local pire, n = 0, 0
	for i, o in Plan.objets do
		local base = CF.new(o[2], o[3], o[4]) * CF.Angles(0, math.rad(o[5]), 0)
		assert(copies[i].Name == o[1])
		for _, p in copies[i]:GetChildren() do
			local v = Catalogue[p.Name]
			pire = math.max(pire, (p.CFrame.Position - base * (V3.new(v[2], v[3], v[4]) * o[6])).Magnitude, (p.Size - V3.new(v[5], v[6], v[7]) * o[6]).Magnitude)
			local attendu = base.LookVector
			if cas[3] then attendu = -attendu end
			pire = math.max(pire, (p.CFrame.LookVector - attendu).Magnitude * 10)
			n += 1
		end
	end
	assert(pire < 0.1, "écart " .. pire)
	print(`village : {n} morceaux bien placés (écart max {string.format("%.4f", pire)}), {#ws:FindFirstChild("Carte"):FindFirstChild("Collisions"):GetChildren()} collisions, {#F.reserve:FindFirstChild("Modeles"):GetChildren()} modèles en réserve`)
end

for _, o in Plan.objets do -- enclos, mannequin et panneaux : rien du village dedans
	for i = 1, 8 do
		local x, z = o[2] - (-180 + i * 40), o[4] + 170
		local dedans = math.abs(x) < 18 and z > 29 and z < 55
		assert(not dedans or o[1]:find("^Sol"), `{o[1]} dans l'enclos {i}`)
	end
end
for _, c in { { -27, -76 }, { 27, -76 } } do -- panneaux du classement (Palmares.PLACES) : rien à moins de 11 studs
	for _, o in Plan.objets do
		assert(math.abs(o[2] - c[1]) > 11 or math.abs(o[4] - c[2]) > 7 or o[3] > 20 or o[1]:find("^Sol") or o[1]:find("^Petales") or o[1]:find("^Herbe"), `{o[1]} sur le classement`)
	end
end
local jeu = roblox.deserializePlace(fs.readFile("dist/PoingFinal.rbxl"))
local carte = jeu:GetService("Workspace").Carte
assert(#carte.Emplacements:GetChildren() == charger("src/partage/Config").NB_EMPLACEMENTS)
local client = jeu:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("Client")
for _, n in { "Voyage", "Visee", "Enclos", "Monde", "Bestiaire", "MesCreatures", "Index", "Ville", "MesQuetes", "Palmares" } do assert(client:FindFirstChild(n), n) end
print("VILLAGE ET FICHIER : bons")
