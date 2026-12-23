-- Récupère les modèles importés dans Studio (maillages et images hébergés par Roblox) depuis une place enregistrée.
-- Usage : lune run outils/extraire_village chemin/vers/place.rbxl ; rojo les remet ensuite dans dist/PoingFinal.rbxl
local fs, roblox = require("@lune/fs"), require("@lune/roblox")
local place = roblox.deserializePlace(fs.readFile(require("@lune/process").args[1]))
for _, nom in { "1_Decor", "2_Nature", "3_Boutique", "4_VIP", "5_Murs" } do
	local kit = place:GetService("Workspace"):FindFirstChild(nom)
	assert(kit, nom .. " absent de la place")
	local n = 0
	for _, p in kit:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			n += 1
		end
	end
	fs.writeFile("carte/village/" .. nom .. ".rbxm", roblox.serializeModel({ kit }))
	print(nom, n, "maillages")
end
