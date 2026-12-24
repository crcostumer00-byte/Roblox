-- Le village a ses collisions et ses sculptures ; rien ne gêne l'enclos ; le fichier de jeu est complet.
local fs = require("@lune/fs")
local F = require("./faux")
local roblox, charger, dossier = F.roblox, F.charger, F.dossier
local V3 = roblox.Vector3
local Plan = charger(dossier("src/partage/Plan"))
F.services.Lighting = { GetSunDirection = function() return V3.new(1, 0.3, 0) end, ClockTime = 16.3 }
do -- le serveur : collisions seulement
	local ws = roblox.Instance.new("Folder")
	local c = roblox.Instance.new("Folder"); c.Name = "Carte"; c.Parent = ws
	F.env.workspace = ws
	charger(dossier("src/serveur/Carte")).construire()
	local n = #c:FindFirstChild("Collisions"):GetChildren()
	assert(n > 150 and c:GetAttribute("Prete"), n)
	print(`village : {#Plan.objets} objets, {n} collisions`)
end
for _, o in Plan.objets do -- tout ce qui est posé est sculpté, sauf le sol, le ciel et le soleil
	assert(fs.isFile("src/modeles/v-" .. o[1] .. ".txt") or o[1] == "SolTerre" or o[1] == "Ciel" or o[1] == "Soleil", o[1])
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
