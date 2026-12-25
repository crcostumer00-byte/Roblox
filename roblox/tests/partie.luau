-- Une partie complète : le vrai serveur relié au vrai client. Écrit aussi /tmp/apercu-*.json pour outils/attaques/apercu/ecran.cjs.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local F = require("./faux")
local roblox, charger, moi = F.roblox, F.charger, F.moi
local CF, V3 = roblox.CFrame, roblox.Vector3
local function M(n) return charger("src/partage/" .. n) end
local Config, Eco, Bio, Cre, Obj = M("Config"), M("Economie"), M("Biomes"), M("Creatures"), M("Objets")
-- boutique Robux : offres gratuites de Studio ; avec VRAIS=1, les vrais numéros (RETIRE=1 : articles pas encore en vente)
local ENV = require("@lune/process").env
local vrais, retire = ENV.VRAIS ~= nil, ENV.RETIRE ~= nil
local prixVrai = {}
for _, o in M("Premium").offres do prixVrai[o.produit] = o.robux; if not vrais then o.produit = 0 end end
F.services.MarketplaceService.GetProductInfoAsync = function(_, id) return if retire then { IsForSale = false } else { IsForSale = true, PriceInRobux = prixVrai[id] } end

local I = roblox.Instance.new
local carte = I("Folder"); carte.Name = "Carte"; carte:SetAttribute("Prete", true); carte.Parent = F.monde
local emplacements = I("Folder"); emplacements.Name = "Emplacements"; emplacements.Parent = carte
for i = 1, Config.NB_EMPLACEMENTS do
	local e = I("Folder"); e.Name = tostring(i); e:SetAttribute("Proprio", 0); e.Parent = emplacements
	local r = I("Part"); r.Name = "Repere"; r.Size = V3.new(18, 1, 1); r.CFrame = CF.new(Config.TORIIS[i], 1.4, Config.Z_TORII); r.Position = r.CFrame.Position; r.Parent = e
end
F.cache["src/serveur/Carte"] = { construire = function() end, position = function() return CF.new(0, 0, 50) end }
local corps = I("Model"); corps.Name = "Perso"
local membres = { HumanoidRootPart = { 0, 0, 2, 2, 1 }, LowerTorso = { 0, -0.8, 2, 0.4, 1 }, UpperTorso = { 0, 0.2, 2, 1.6, 1 }, Head = { 0, 1.6, 1.2, 1.2, 1.2 } }
for cote, s in { Right = 1, Left = -1 } do -- corps R15 debout : x, y, tailles
	membres[cote .. "UpperArm"], membres[cote .. "LowerArm"], membres[cote .. "Hand"] = { 1.5 * s, 0.369, 1, 1.169, 1 }, { 1.5 * s, -0.224, 1, 1.052, 1 }, { 1.5 * s, -0.9, 1, 0.3, 1 }
	membres[cote .. "UpperLeg"], membres[cote .. "LowerLeg"], membres[cote .. "Foot"] = { 0.5 * s, -1.421, 1, 1.217, 1 }, { 0.5 * s, -2.201, 1, 1.193, 1 }, { 0.5 * s, -2.899, 1, 0.3, 1 }
end
for n, d in membres do
	local p = I("Part"); p.Name = n; p.Size = V3.new(d[3], d[4], d[5]); p.CFrame = CF.new(d[1], 3 + d[2], 0); p.Color = roblox.Color3.fromRGB(214, 160, 122); p.Parent = corps
end
local h = I("Humanoid"); h.HipHeight = 2; h.MoveDirection = V3.zero; h.FloorMaterial = roblox.Enum.Material.Grass; h.Health = 100; h.Sit = false; h.WalkSpeed = Config.VITESSE; h.Parent = corps; corps.HumanoidRootPart.AssemblyLinearVelocity = V3.zero
corps.Parent = F.monde
moi.Character = corps

do -- articulations R15 (mêmes attaches que outils/attaques/squelette.py) : les poses bougent vraiment le corps, comme dans Roblox
	local attaches = { { "Root", "HumanoidRootPart", "LowerTorso", V3.new(0, -1, 0), V3.new(0, -0.2, 0) }, { "Waist", "LowerTorso", "UpperTorso", V3.new(0, 0.2, 0), V3.new(0, -0.8, 0) }, { "Neck", "UpperTorso", "Head", V3.new(0, 0.8, 0), V3.new(0, -0.6, 0) } }
	for _, q in { { "Right", 1 }, { "Left", -1 } } do
		local c, s = q[1], q[2]
		for _, a in { { "Shoulder", "UpperTorso", "UpperArm", V3.new(s, 0.563, 0), V3.new(-0.5 * s, 0.394, 0) }, { "Elbow", "UpperArm", "LowerArm", V3.new(0, -0.334, 0), V3.new(0, 0.259, 0) }, { "Wrist", "LowerArm", "Hand", V3.new(0, -0.526, 0), V3.new(0, 0.15, 0) },
			{ "Hip", "LowerTorso", "UpperLeg", V3.new(0.5 * s, -0.2, 0), V3.new(0, 0.421, 0) }, { "Knee", "UpperLeg", "LowerLeg", V3.new(0, -0.401, 0), V3.new(0, 0.379, 0) }, { "Ankle", "LowerLeg", "Foot", V3.new(0, -0.596, 0), V3.new(0, 0.102, 0) } } do
			table.insert(attaches, { c .. a[1], if a[2]:find("Torso") then a[2] else c .. a[2], c .. a[3], a[4], a[5] })
		end
	end
	for _, a in attaches do local j = I("Motor6D"); j.Name = a[1]; j.Transform = CF.new(); j.Parent = corps:FindFirstChild(a[3]); a[6] = j end
	local n, images, soudures = 0, require("@lune/process").args[1] ~= nil, {}
	F.services.RunService.Heartbeat:Connect(function()
		n += 1; if not images and n % 6 ~= 0 then return end -- sans images, une pose sur six suffit
		for _, a in attaches do
			corps:FindFirstChild(a[3]).CFrame = corps:FindFirstChild(a[2]).CFrame * CF.new(a[4]) * a[6].Transform * CF.new(a[5]):Inverse()
			a[6].Transform = CF.new() -- Roblox les remet à zéro
		end
		if n % 6 == 0 then soudures = {}; for _, w in corps:GetDescendants() do if w:IsA("Weld") then table.insert(soudures, w) end end end
		for _, w in soudures do
			if w.Parent and w.Part0 and w.Part1 then w.Part1.CFrame = w.Part0.CFrame * w.C0 * w.C1:Inverse() end
		end
	end)
end

F.lancer("src/serveur/Serveur.server.luau")
F.avancer(0.2)
local E = moi:GetAttribute("Emplacement"); assert(E == "3", "emplacement " .. tostring(E))
local base = CF.new(Config.TORIIS[3], 0.9, Config.Z_TORII)
corps:PivotTo(base * CF.new(0, 3.5, 34))
F.lancer("src/client/Client.client.luau")
F.avancer(4) -- la ville et les géants se posent sur une centaine d'images
local UIS, UI, Visee, Voy = F.services.UserInputService, charger("src/client/Interface"), charger("src/client/Visee"), charger("src/client/Voyage")
assert(charger("src/client/Monde").pret(), "couloir pas construit")
local function trouver(nom, racine) for _, o in (racine or F.gui):GetDescendants() do if o.Name == nom then return o end end end
local clic = { UserInputType = roblox.Enum.UserInputType.MouseButton1 }
local function touche(nom) UIS.InputBegan:Fire({ UserInputType = roblox.Enum.UserInputType.Keyboard, KeyCode = roblox.Enum.KeyCode[nom] }, false) end
local function objectif() return trouver("Objectif").Text end
assert(objectif() == "" and trouver("Guide", trouver("Frapper")).Visible, "pas de flèche au premier coup")
assert(not trouver("BoutonBoutique").Visible and not trouver("Compteurs").Visible and not trouver("Entrainer").Visible, "un nouveau joueur voit déjà tout")

-- aperçus : l'écran et le monde à cet instant
local apercus = {}
local function photo(nom)
	for _, o in F.gui:GetDescendants() do -- le faux Roblox ne signale pas les changements de propriété
		if o:IsA("TextButton") then F.signalDe(o, "pBackgroundColor3"):Fire() end
	end
	apercus[nom] = { gui = F.arbre(F.gui), scene = F.vue() }
	apercus[nom].scene.pieces = F.scene(F.monde)
end
local function ecrirePhotos()
	local m = {}
	for i, q in F.maillages do
		local v, c, t = {}, {}, {}
		if next(q.tn) then -- arêtes vives : chaque coin a sa couleur et sa normale
			local n = {}
			for f, coins in q.t do for k, s in coins do
				local p, w, o = q.v[s], q.n[q.tn[f][k]], q.c[q.tc[f][k]]
				for _, x in { p.X, p.Y, p.Z } do table.insert(v, x) end; for _, x in { w.X, w.Y, w.Z } do table.insert(n, x) end; for _, x in { o.R, o.G, o.B } do table.insert(c, x) end
				table.insert(t, #t)
			end end
			m[i] = { v = v, c = c, t = t, n = n }
			continue
		end
		for _, p in q.v do table.insert(v, p.X) table.insert(v, p.Y) table.insert(v, p.Z) end
		for _, k in q.c do table.insert(c, k.R) table.insert(c, k.G) table.insert(c, k.B) end
		for _, f in q.t do for _, k in f do table.insert(t, k - 1) end end
		m[i] = { v = v, c = c, t = t }
	end
	fs.writeFile("/tmp/apercu-maillages.json", serde.encode("json", m))
	for nom, a in apercus do fs.writeFile(`/tmp/apercu-{nom}.json`, serde.encode("json", a)) end
end

-- un tir ; ecart : distance entre la croix et la cible. Renvoie le message du serveur.
local dernier = nil
F.evenements.Onde.OnClientEvent:Connect(function(d) dernier = d end)
local function croix(ecart)
	for _ = 1, 4 do -- la souris suit la cible comme un joueur
		local c = trouver("Cible").Position
		local t = F.env.TAILLE_ECRAN
		F.souris.position = roblox.Vector2.new(t.X / 2 + ((c.X.Scale - 0.5) * 0.84 + ecart) * t.Y, t.Y / 2 + (c.Y.Scale - 0.5) * 0.84 * t.Y)
		F.avancer(1 / 60)
	end
end
if require("@lune/process").args[1] == "poids" then -- ce que coûte l'image : triangles et ombres dans le champ, interface par fenêtre
	local function vues() return { rue = { 6, 8, 236, 0, 12, 100 }, place = { -30, 9, 62, 14, 14, -20 }, depart = { -74, 12, -340, -74, 9, -430 }, retour = { -74, 12, -300, -74, 9, -100 }, haut = { 0, 120, 100, 0, 0, -150 } } end
	for nom, v in vues() do
		F.env.CAMERA.CFrame = CF.lookAt(V3.new(v[1], v[2], v[3]), V3.new(v[4], v[5], v[6])); F.avancer(1)
		local cam, tri, ombre, n, par = F.env.CAMERA.CFrame, 0, 0, 0, {}
		for _, o in F.monde:GetDescendants() do
			if not o:IsA("BasePart") or o.Transparency >= 1 then continue end
			local ok, cache = pcall(function() return o.LocalTransparencyModifier >= 1 end); if ok and cache then continue end
			local k = o:GetAttribute("Maillage"); local t = if k then #F.maillages[k].t else (if o:FindFirstChildOfClass("SpecialMesh") then 200 else 12)
			local l, r = cam:PointToObjectSpace(o.CFrame.Position), o.Size.Magnitude / 2
			local dedans = -l.Z > -r and math.abs(l.X) - r * 1.3 < -l.Z * 1.24 and math.abs(l.Y) - r * 1.3 < -l.Z * 0.7
			if dedans then tri += t; n += 1; local c = o.Parent.Name .. "/" .. o.Name; par[c] = (par[c] or 0) + t end
			if o.CastShadow and l.Magnitude < 400 then ombre += t end
		end
		local l = {}; for c, t in par do table.insert(l, { c, t }) end; table.sort(l, function(a, b) return a[2] > b[2] end)
		print(`{nom} : {tri} triangles, {n} pièces, ombres {ombre}`); local s = "   "; for i = 1, 9 do s ..= ` {l[i][1]} {l[i][2]} ;` end; print(s)
	end
	for _, g in F.gui:GetChildren() do print("écran", g.Name, #g:GetDescendants()); for _, r in g:GetChildren() do if #r:GetChildren() > 0 then for _, c in r:GetChildren() do local n = #c:GetDescendants(); if n > 60 then print("    ", c.Name, n) end end end end end
	local total = 0; for _, o in F.monde:GetDescendants() do if o:IsA("BasePart") then total += 1 end end; print("pièces du monde", total)
	require("@lune/process").exit(0)
end
local impacts = 0 -- nombre d'explosions de briques
do
	local E = charger("src/client/Energie"); local vrai = E.impact
	E.impact = function(...) impacts += 1; return vrai(...) end
end
local function tirer(ecart, nom)
	dernier = nil
	local avantImpact = impacts
	UIS.InputBegan:Fire(clic, false)
	F.avancer(1)
	assert(trouver("Lunette").Enabled, "la lunette ne s'ouvre pas")
	croix(ecart)
	if nom then photo(nom .. "-visee") end
	UIS.InputEnded:Fire(clic, false)
	F.avancer(0.12)
	assert(not trouver("Lunette").Enabled)
	if nom then
		F.avancer(0.24); photo(nom .. "-elan"); F.avancer(0.38); photo(nom .. "-regard"); F.avancer(0.5); photo(nom .. "-poing"); F.avancer(0.5); photo(nom .. "-coup")
		assert(F.avancer(4, function() return impacts > avantImpact end), "pas d'impact")
		photo(nom .. "-choc"); F.avancer(0.1); photo(nom .. "-choc2"); F.avancer(0.14); photo(nom .. "-choc3")
	end
	assert(F.avancer(4, function() return trouver("Bandes").Visible end), "l'onde ne part pas")
	assert(dernier, "pas de réponse du serveur")
	return dernier
end
local function finir(nom)
	local d = dernier
	if nom then
		F.avancer(0.25); photo(nom .. "-face"); F.avancer(0.3); photo(nom .. "-naissance")
		F.avancer((2.8 + 0.42 * d.biome) * 0.2); photo(nom .. "-vol")
		F.avancer((2.8 + 0.42 * d.biome) * 0.45); photo(nom .. "-vol2")
	end
	assert(F.avancer(9, function() return trouver("Oeuf").Visible end), "pas d'œuf")
	if nom then F.avancer(0.6); photo(nom .. "-oeuf") end
	local rare = Bio.parId[d.creature.id].rarete; if rare >= 4 then print("tirage très rare : " .. rare) end
	local attente = F.heure
	assert(F.avancer(if rare >= 4 then 21 else 6, function() return trouver("Revelation").Visible end), "pas de révélation, rareté " .. rare)
	if rare >= 4 then print(string.format("révélation de rareté %d : %.1f s", rare, F.heure - attente)) end
	assert(not trouver("Lettres").Visible and not F.services.Lighting:FindFirstChild("Penombre").Enabled, "animation rare restée affichée")
	F.avancer(0.7)
	if nom then
		photo(nom .. "-carte")
		F.avancer(1.6)
		assert(trouver("Replique").Visible, "la créature ne parle pas")
		photo(nom .. "-bulle")
	end
	UIS.InputBegan:Fire(clic, false); UIS.InputEnded:Fire(clic, false)
	F.avancer(0.3)
	assert(not trouver("Bandes").Visible and not F.monde:FindFirstChild("Voyage") and trouver("Jeu").Visible, "le voyage ne se ferme pas")
	assert(h.WalkSpeed == Config.VITESSE and trouver("Jeu").Visible, "joueur encore bloqué")
end
do -- promeneurs du village : ils avancent, puis s'arrêtent et parlent
	local p = F.monde:FindFirstChild("Promeneurs"); assert(p and #p:GetChildren() == 8, "promeneurs absents")
	F.env.CAMERA.CFrame = CF.new(0, 10, 40)
	local un = p:GetChildren()[1]; local avant = un:FindFirstChildWhichIsA("BasePart").CFrame.Position
	assert(F.avancer(30, function() return un:FindFirstChild("Bulle").Enabled end), "promeneur muet")
	assert((un:FindFirstChildWhichIsA("BasePart").CFrame.Position - avant).Magnitude > 2, "promeneur immobile")
end
do -- corps de secours : bras et jambes vont au bout de leur geste, même si Roblox remet les articulations à zéro à chaque image
	local C = charger("src/client/Corps")
	local m = I("Model"); local hm = I("Humanoid"); hm.HipHeight = 2; hm.Parent = m
	local racine = I("Part"); racine.Name = "HumanoidRootPart"; racine.CFrame = CF.new(); racine.Position = V3.zero; racine.AssemblyLinearVelocity = V3.zero; racine.Parent = m
	local epaule, hanche = I("Motor6D"), I("Motor6D"); epaule.Name, hanche.Name = "LeftShoulder", "RightHip"; epaule.Parent, hanche.Parent = m, m
	m.Parent = F.monde; hm.FloorMaterial = roblox.Enum.Material.Grass; hm.MoveDirection = V3.new(1, 0, 0)
	C.remplacer(m)
	local function maximum(j, v)
		local r = 0
		for _ = 1, 90 do racine.Position += v / 30; racine.CFrame = CF.new(racine.Position); epaule.Transform, hanche.Transform = CF.new(), CF.new(); F.avancer(1 / 30); r = math.max(r, math.abs((j.Transform:ToEulerAnglesXYZ()))) end
		return math.deg(r)
	end
	local a = maximum(hanche, V3.new(1, 0, 0) * Config.VITESSE); assert(a > 38 and a < 75, "jambe " .. a)
	hm.FloorMaterial = roblox.Enum.Material.Air; a = maximum(epaule, V3.new(0, 30, 0)); assert(a > 35, "bras en l'air " .. a)
	m.Parent = nil; F.avancer(0.1)
end
if require("@lune/process").args[1] == "vol" then -- le poing géant et sa traînée, de l'élan à l'œuf (images tir-…) : lune run tests/partie vol
	moi:SetAttribute("Portee", 3e4); F.avancer(0.3); tirer(0, "tir"); finir("tir"); ecrirePhotos()
	require("@lune/process").exit(0)
end
if require("@lune/process").args[1] == "ath" then -- images de l'écran de jeu, des deux boutiques et de toutes les fenêtres (environ 30 s) : lune run tests/partie ath
	for q, v in { Portee = 4.2e6, Pieces = 3.4e6, Cristaux = 64, Des = 3, Attaques = "Eclair,Toupie,Dragon,Pluie", Attaque = "Dragon", Gants = "bandes,cuir,bambou,fer", Gant = "fer", Places = 12, Mondes = "100,100,64",
		Enclos = "6a:1:1,5c:2:1,1e:2:1,3a:4:1", Sac = "1a:1:1,1a:1:1,2b:1:1,3d:2:1", Index = "1a,1b,1c,1d,1e,2a,2b,2d,3a,3c" } do moi:SetAttribute(q, v) end
	F.avancer(0.5); photo("h_libre")
	local B, P = charger("src/client/Boutique"), charger("src/client/BoutiquePremium"); P.ROBUX = "R$ "
	for _, n in { "Gants", "Attaques", "Dés" } do UI.ouvrir("Boutique"); B.page(n); F.avancer(0.5); photo("b_" .. (if n == "Dés" then "Des" else n)); UI.ouvrir(nil) end
	UI.ouvrir("Boutique"); B.page("Gants"); trouver("Gants", trouver("Boutique")).CanvasPosition = roblox.Vector2.new(0, 2000); F.signalDe(trouver("supreme", trouver("Boutique")), "Activated"):Fire(); F.avancer(0.2); photo("b_Fin"); UI.ouvrir(nil)
	UI.ouvrir("Premium"); for _, n in { "Passes", "Pouvoirs", "Style", "Argent" } do P.page(n); F.avancer(0.3); photo("p_" .. n) end
	P.page("Passes"); F.signalDe(trouver("chance2", trouver("Premium")), "Activated"):Fire(); F.avancer(0.2); photo("p_Chance"); UI.ouvrir(nil)
	for _, n in { "Index", "MesCreatures", "Mondes", "Quetes", "Classement", "Reglages" } do UI.ouvrir(n); F.avancer(0.4); photo("h_" .. n); UI.ouvrir(nil) end
	ecrirePhotos(); require("@lune/process").exit(0)
end
if require("@lune/process").args[1] == "visee" then -- images de la lunette, d'un coup, des fenêtres et du corps de secours (environ 15 s) : lune run tests/partie visee ; LARGEUR=812 HAUTEUR=375 devant pour un petit écran
	photo("h_depart")
	moi:SetAttribute("Index", "1a,1b,1c,1d,1e,2a,2b,2d"); moi:SetAttribute("Enclos", "2a:1:1,1e:2:1"); moi:SetAttribute("Sac", "1a:1:1,2b:1:1"); F.avancer(0.2)
	for _, n in { "Boutique", "Index", "MesCreatures", "Mondes", "Quetes", "Classement", "Reglages" } do UI.ouvrir(n); F.avancer(0.4); photo("h_" .. n); UI.ouvrir(nil) end
	F.avancer(0.1); photo("h_libre")
	UIS.InputBegan:Fire(clic, false)
	F.avancer(1)
	croix(0.075); photo("l_debut")
	touche("S"); UIS.InputEnded:Fire(clic, false); moi:SetAttribute("Portee", 3e6); F.avancer(0.3)
	UIS.InputBegan:Fire(clic, false); F.avancer(1)
	for nom, e in { ["l_loin"] = 0.16, ["l_bien"] = 0.075, ["l_parfait"] = 0 } do croix(e); photo(nom) end
	touche("S"); UIS.InputEnded:Fire(clic, false); F.avancer(0.3)
	charger("src/client/Corps").habiller(corps)
	for _, m in corps:GetChildren() do if m:IsA("BasePart") then m.Transparency = 1; m.Color = roblox.Color3.fromRGB(234, 184, 146) end end -- comme un modèle refusé
	charger("src/client/Corps").habiller(corps)
	local ici = corps.HumanoidRootPart.CFrame
	F.env.CAMERA.CFrame = CF.lookAt((ici * CF.new(3.4, 1.4, -5.4)).Position, (ici * CF.new(0, -0.3, 0)).Position); photo("corps")
	F.env.CAMERA.CFrame = CF.lookAt((ici * CF.new(-4, 3, 8)).Position, (ici * CF.new(0, 0, 0)).Position); photo("corps_dos")
	charger("src/client/Corps").remplacer(corps); local hm = corps:FindFirstChildOfClass("Humanoid"); hm.FloorMaterial = roblox.Enum.Material.Grass; hm.MoveDirection = V3.new(0, 0, -1)
	local function filer(n, vy) for _ = 1, n do ici = ici * CF.new(0, vy / 30, -Config.VITESSE / 30); corps:PivotTo(ici); F.avancer(1 / 30) end; F.env.CAMERA.CFrame = CF.lookAt((ici * CF.new(9, 0, -7)).Position, ici.Position) end
	trouver("Jeu").Visible = false
	for i, n in { 40, 2, 2, 2 } do filer(n, 0); photo("c_course" .. i) end
	hm.FloorMaterial = roblox.Enum.Material.Air; filer(6, 30); photo("c_saut"); filer(7, -30); photo("c_chute")
	hm.FloorMaterial = roblox.Enum.Material.Grass; filer(2, 0); photo("c_atterrit"); hm.MoveDirection = V3.zero; ici = base * CF.new(0, 3.5, 34); corps:PivotTo(ici); trouver("Jeu").Visible = true; F.avancer(1)
	if require("@lune/process").args[2] == "corps" then ecrirePhotos(); require("@lune/process").exit(0) end
	if require("@lune/process").args[2] == "attaques" then -- chaque attaque filmée à trois instants : a_<nom>1 à 3
		local P, S, Fx, T = charger("src/client/Poing"), charger("src/client/Spectacle"), charger("src/client/Effets"), charger("src/partage/Attaques")
		trouver("Jeu").Visible = false; local sol = base * CF.new(0, 0, 3.4); corps:PivotTo(sol * CF.new(0, 3, 0)); F.avancer(0.5)
		for _, n in T.ordre do
			local a, r = T.attaques[n], S.rythme(n); local tc = a.touches[#a.touches] / r
			S.jouer(corps, n, sol, nil, function() return true end); P.frapper(corps, n, function() end, function() end, r)
			Fx.cadrer(S.camera(n, corps, sol, 1, function() return P.temps(corps) end))
			local fait = 0; for i, u in { 0.3, 0.72, 0.98 } do F.avancer(tc * u - fait); fait = tc * u; photo("a_" .. n .. i) end
			F.avancer(3)
		end
		ecrirePhotos(); require("@lune/process").exit(0)
	end
	tirer(0, "tir"); finir("tir")
	ecrirePhotos()
	require("@lune/process").exit(0)
end
if require("@lune/process").args[1] == "monstres" then -- images des gardiens et des deux réveils : lune run tests/partie monstres
	moi:SetAttribute("Places", 18); moi:SetAttribute("Enclos", "8e:1:1,5e:1:1,3d:1:1,9e:1:1,1d:2:1,6d:1:1,2e:1:1,7d:1:1,1a:1:1,2b:1:1,3c:1:1,4d:1:1,5a:1:1,6b:2:1,7c:1:1,10d:1:1,8b:1:1,9c:1:1")
	F.avancer(12)
	local function vue(nom, x, y, z, a, b, c) F.env.CAMERA.CFrame = CF.lookAt((base * CF.new(x, y, z)).Position, (base * CF.new(a, b, c)).Position); F.env.CAMERA.FieldOfView = 70; photo(nom) end
	if not require("@lune/process").args[2] then vue("g_tir", 0, 9, 62, 0, 9, 0); vue("g_cote", -14, 6, 52, 30, 16, 30); vue("g_abri", 0, 9, 58, -12, 6, 100); vue("g_haut", 60, 60, 130, 0, 6, 50); vue("g_village", -20, 12, 190, 0, 18, 40); vue("g_garde", 8, 5, 48, 37, 18, 36); ecrirePhotos(); require("@lune/process").exit(0) end
	moi:SetAttribute("Portee", 3e6)
	local d = tonumber(require("@lune/process").args[2]) or 4
	F.evenements.Essai:FireServer(d); F.avancer(3); tirer(0)
	assert(F.avancer(14, function() return trouver("Lettres").Visible end), "pas d'animation"); assert(F.avancer(9, function() return not trouver("Lettres").Visible end))
	local t = 0; for i, x in { 0.6, 1.6, 2.6, 3.4, 4.2, 5.2 } do if d == 5 then x = x * 1.25 end; F.avancer(x - t); t = x; photo("v" .. d .. "_" .. i) end
	assert(F.avancer(4, function() return trouver("Revelation").Visible end)); F.avancer(1.6); photo("v" .. d .. "_7"); F.avancer(2.4); photo("v" .. d .. "_8")
	ecrirePhotos()
	require("@lune/process").exit(0)
end
if require("@lune/process").args[1] == "souplesse" then -- à-coups de la caméra et de la créature, de l'impact à la fiche : PAS=0.016667 lune run tests/partie souplesse
	moi:SetAttribute("Portee", 3e4)
	for r = 1, 5 do
		F.evenements.Essai:FireServer(r); F.avancer(3); tirer(0)
		assert(F.avancer(9, function() return trouver("Oeuf").Visible end), "pas d'œuf")
		local cam, bete, champ, pire, t, dt = {}, {}, {}, { cam = { 0, 0 }, bete = { 0, 0 }, champ = { 0, 0 } }, 0, F.pas
		local function noter(nom, l, v, ecart) -- accélération : ce que l'œil voit comme une saccade
			table.insert(l, v); local n = #l
			if n > 2 then local a = ecart(l[n], l[n - 1], l[n - 2]); if a > pire[nom][1] then pire[nom] = { a, t } end end
		end
		local avant, depuis = nil, 0
		F.avancer(if r > 3 then 26 else 12, function()
			t += dt
			local cf = F.env.CAMERA.CFrame
			noter("cam", cam, cf.LookVector, function(a, b, c) return math.deg((a - 2 * b + c).Magnitude) end)
			noter("champ", champ, F.env.CAMERA.FieldOfView, function(a, b, c) return math.abs(a - 2 * b + c) end)
			local m = F.monde:FindFirstChild("Voyage") and F.monde.Voyage:FindFirstChild("Creature")
			local p = m and m:FindFirstChildWhichIsA("BasePart", true)
			if p ~= avant then avant = p; bete = {}; depuis = 0 end
			depuis += 1
			if p and depuis > 4 then noter("bete", bete, cf:PointToObjectSpace(p.CFrame.Position) / (cf.Position - p.CFrame.Position).Magnitude, function(a, b, c) return math.deg((a - 2 * b + c).Magnitude) end) end
			return trouver("Suite").Visible and trouver("Replique").Visible
		end)
		print(string.format("SOUPLESSE rareté %d : caméra %.2f à %.1f s, créature %.2f à %.1f s, champ %.2f à %.1f s, fiche à %.1f s", r, pire.cam[1], pire.cam[2], pire.bete[1], pire.bete[2], pire.champ[1], pire.champ[2], t))
		UIS.InputBegan:Fire(clic, false); UIS.InputEnded:Fire(clic, false); F.avancer(3)
	end
	require("@lune/process").exit(0)
end
if require("@lune/process").args[1] == "debut" then -- les premières minutes d'un nouveau joueur, minutées, avec images (n_…) : lune run tests/partie debut
	local depart = F.heure
	local function note(texte) print(string.format("%5.1f s  %s", F.heure - depart, texte)) end
	local function fleche(nom) for _, o in F.gui:GetDescendants() do if o.Name == "Guide" and o.Visible then return o:FindFirstAncestor(nom) ~= nil end end return nom == "" end
	photo("n_0"); F.avancer(1.5) -- le temps de voir la flèche
	F.signalDe(trouver("Frapper"), "InputBegan"):Fire(clic); F.avancer(0.05); UIS.InputEnded:Fire(clic, true); F.avancer(1); photo("n_1")
	assert(trouver("Lunette").Enabled); croix(0); UIS.InputBegan:Fire(clic, false); UIS.InputEnded:Fire(clic, false); note("premier coup"); F.avancer(0.2)
	assert(charger("src/partage/Biomes").parId[moi:GetAttribute("Index")].rarete == 2 and moi:GetAttribute("Pieces") >= 100, "premier œuf banal, ou pas d'argent")
	finir(); note("créature découverte"); F.avancer(1.5)
	assert(fleche("BoutonBoutique") and not trouver("BoutonPremium").Visible, "la flèche ne montre pas la boutique"); photo("n_2")
	UI.ouvrir("Boutique"); F.avancer(1); assert(fleche("Acheter")); photo("n_3")
	F.signalDe(trouver("Acheter", trouver("Boutique")), "Activated"):Fire(); note("premier gant"); F.avancer(1)
	assert(moi:GetAttribute("Gant") == "bandes" and UI.ouverte() == nil and trouver("BoutonPremium").Visible and fleche("Entrainer"), "après l'achat"); photo("n_4")
	F.signalDe(trouver("Entrainer"), "Activated"):Fire(); F.avancer(0.5); photo("n_5")
	UIS.InputBegan:Fire(clic, false); F.avancer(7); UIS.InputEnded:Fire(clic, false); F.avancer(0.5); assert(fleche("Quitter"), "la flèche ne montre pas STOP"); note("portée " .. moi:GetAttribute("Portee"))
	F.signalDe(trouver("Quitter"), "Activated"):Fire(); F.avancer(1); assert(fleche("Frapper")); note("prêt à refrapper")
	tirer(0); finir(); F.avancer(2); note("deuxième créature"); assert(fleche(""), "la flèche reste"); photo("n_6")
	ecrirePhotos(); require("@lune/process").exit(0)
end
if require("@lune/process").args[1] == "sons" then -- partition d'un coup : quel son part à quelle seconde, et combien ensemble : lune run tests/partie sons [rareté]
	moi:SetAttribute("Portee", 3e6); moi:SetAttribute("Attaques", "Eclair,Toupie,Dragon,Pluie,Meteore,Seisme,Final"); moi:SetAttribute("Attaque", require("@lune/process").args[3] or "Meteore")
	F.evenements.Essai:FireServer(tonumber(require("@lune/process").args[2]) or 3); F.avancer(3)
	local debut, premier = F.heure, #F.sons + 1
	tirer(0); finir(); F.avancer(3)
	local ligne, quand = {}, nil
	for i = premier, #F.sons + 1 do
		local q = F.sons[i]
		if ligne[1] and (not q or q[1] - quand > 0.02) then print(string.format("%6.2f  %s", quand - debut, table.concat(ligne, "  "))); ligne = {} end
		if q then quand = q[1]; table.insert(ligne, string.format("%s(%.1f)", q[2], q[4])) end
	end
	require("@lune/process").exit(0)
end
if require("@lune/process").args[1] == "rares" then -- les deux animations rares jouées de bout en bout, avec leur durée : lune run tests/partie rares
	moi:SetAttribute("Portee", 3e6)
	for _, r in { 4, 5 } do
		F.evenements.Essai:FireServer(r); F.avancer(3); tirer(0); finir(); F.avancer(3)
	end
	print("ANIMATIONS RARES : bonnes")
	require("@lune/process").exit(0)
end
if require("@lune/process").args[1] == "icones" then -- une image par article Robux, pour la vignette du site : lune run tests/partie icones, puis découpe de l'élément « Vitrine »
	local B, P = charger("src/client/BoutiquePremium"), charger("src/partage/Premium"); UI.ouvrir("Premium")
	local pages = { passe = "Passes", pouvoir = "Pouvoirs", aura = "Style", onde = "Style", lot = "Argent" }
	for _, o in P.offres do
		B.page(pages[o.genre]); F.signalDe(trouver(o.id, trouver("Premium")), "Activated"):Fire(); F.avancer(0.3); photo("i_" .. o.id)
	end
	ecrirePhotos()
	require("@lune/process").exit(0)
end
if require("@lune/process").args[1] == "premium" then -- images de la boutique Robux et des animations très rares : lune run tests/partie premium
	moi:SetAttribute("Enclos", "4a:1:1,3e:2:1"); moi:SetAttribute("Cristaux", 64); F.avancer(0.2)
	local B = charger("src/client/BoutiquePremium"); B.ROBUX = "R$ "; UI.ouvrir("Premium")
	for _, n in { "Passes", "Pouvoirs", "Style", "Argent" } do B.page(n); F.avancer(0.4); photo("p_" .. n) end
	B.page("Style"); trouver("Style", trouver("Premium")).CanvasPosition = roblox.Vector2.new(5 * 196 * UI.echelle(), 0); F.avancer(0.2); photo("p_Style2"); UI.ouvrir(nil)
	if vrais then ecrirePhotos(); require("@lune/process").exit(0) end
	for _, id in { "vip", "chance2", "o_arc", "a_flammes" } do F.evenements.Premium:FireServer("robux", id) end
	F.evenements.Premium:FireServer("cristaux", "temps"); F.avancer(0.5); photo("p_jeu")
	touche("R"); F.avancer(0.4); photo("p_arme")
	moi:SetAttribute("Portee", 3e6)
	for _, q in { { 4, "r4", { 0.35, 0.6, 1.2, 1.9, 2.5, 3.3, 3.7 } }, { 5, "r5", { 0.8, 1.6, 2.4, 3.3, 4.2, 4.6, 4.8, 5.2, 5.8, 6.5 } } } do
		F.evenements.Essai:FireServer(q[1]); F.avancer(3)
		tirer(0, if q[1] == 4 then "p" else nil); if q[1] == 4 then F.avancer(1.6); photo("p_vol") end
		assert(F.avancer(9, function() return trouver("Oeuf").Visible end)); assert(F.avancer(6, function() return trouver("Lettres").Visible end), "pas d'animation")
		local t = 0; for _, x in q[3] do F.avancer(x - t); t = x; photo(q[2] .. "_" .. x) end
		assert(F.avancer(12, function() return trouver("Revelation").Visible end)); F.avancer(1.6); photo(q[2] .. "_fin")
		UIS.InputBegan:Fire(clic, false); UIS.InputEnded:Fire(clic, false); F.avancer(0.5)
	end
	ecrirePhotos()
	require("@lune/process").exit(0)
end
do -- achats en cristaux et pouvoirs (Robux : tests/ventes)
	local Premium, P = M("Premium"), F.evenements.Premium
	local garde = { Cristaux = moi:GetAttribute("Cristaux"), Pieces = moi:GetAttribute("Pieces"), Passes = "", Acquis = "", Pouvoir = "", PouvoirArme = "", PouvoirPret = 0, PluieFin = 0 }
	local function dire(...) P:FireServer(...); F.avancer(0.05) end
	local function a(n) return moi:GetAttribute(n) end
	assert(a("Hasard") == true, "hasard refusé sans raison")
	moi:SetAttribute("Cristaux", 29); dire("cristaux", "temps"); assert(not Premium.possede(moi, "temps") and a("Cristaux") == 29, "acheté sans cristaux")
	dire("cristaux", "a_foudre"); dire("cristaux", "sac"); dire("cristaux", {}); dire("robux", "faux"); dire(nil, nil); dire("equiper", "temps")
	assert(a("Cristaux") == 29 and (a("Aura") or "") == "" and (a("Pouvoir") or "") == "", "offre donnée à tort")
	moi:SetAttribute("Cristaux", 200); dire("cristaux", "temps"); dire("cristaux", "temps"); assert(a("Cristaux") == 170 and a("Pouvoir") == "temps", "payé deux fois")
	dire("equiper", "temps"); assert(a("Pouvoir") == ""); dire("activer"); assert((a("PouvoirArme") or "") == "", "pouvoir sans être équipé")
	dire("equiper", "temps"); dire("activer"); assert(a("PouvoirArme") == "temps")
	local V = charger("src/serveur/Ventes")
	assert(V.consommer(moi, 1000) == "temps" and V.consommer(moi, 1000) == "" and a("PouvoirPret") == 1000 + Premium.parId.temps.recharge, "recharge")
	V.activer(moi, 1001); assert(a("PouvoirArme") == "", "pouvoir pas rechargé"); V.activer(moi, a("PouvoirPret")); assert(a("PouvoirArme") == "temps"); moi:SetAttribute("PouvoirArme", "")
	dire("cristaux", "or"); V.activer(moi, 5000); assert(Premium.effets(moi, 5001).pluie and not Premium.effets(moi, 5031).pluie and a("PouvoirPret") == 5000 + Premium.parId["or"].recharge)
	for k, v in garde do moi:SetAttribute(k, v) end
	F.avancer(0.3)
end
do
	F.env.CAMERA.CFrame = CF.lookAt((base * CF.new(5, 11, 36)).Position, (base * CF.new(0, 4, 0)).Position); photo("depart")
	-- un clic bref ne tire pas ; S annule
	UIS.InputBegan:Fire(clic, false); F.avancer(0.05); UIS.InputEnded:Fire(clic, false); F.avancer(0.5)
	assert(not trouver("Lunette").Enabled and h.WalkSpeed == Config.VITESSE)
	UIS.InputBegan:Fire(clic, false); F.avancer(0.6); assert(trouver("Lunette").Enabled)
	touche("S"); F.avancer(0.2); assert(not trouver("Lunette").Enabled and h.WalkSpeed == Config.VITESSE)
	UIS.InputEnded:Fire(clic, false); F.avancer(3)
	-- le gros bouton, touché une fois : la lunette reste ouverte ; le clic suivant frappe (ici on annule avant)
	F.signalDe(trouver("Frapper"), "InputBegan"):Fire(clic); F.avancer(0.05); UIS.InputEnded:Fire(clic, true); F.avancer(1); assert(trouver("Lunette").Enabled, "le bouton n'ouvre pas la lunette")
	touche("S"); F.avancer(0.2); assert(not trouver("Lunette").Enabled)
	touche("F"); F.avancer(0.05); UIS.InputEnded:Fire({ UserInputType = roblox.Enum.UserInputType.Keyboard, KeyCode = roblox.Enum.KeyCode.F }, false); F.avancer(1); assert(trouver("Lunette").Enabled)
	touche("S"); F.avancer(0.2); assert(not trouver("Lunette").Enabled)
	F.signalDe(trouver("BoutonReglages"), "Activated"):Fire(); F.avancer(0.3); assert(UI.ouverte() == "Reglages" and not trouver("Jeu").Visible); photo("reglages")
	for i, module in { "Musique", "Sons" } do -- l'interrupteur coupe la famille, puis la rend
		local groupe = charger("src/client/Sons").groupes[if i == 1 then "Musique" else "Effets"]
		F.signalDe(trouver("Regler" .. i), "Activated"):Fire(); assert(groupe.Volume == 0, module .. " : pas coupé")
		F.signalDe(trouver("Regler" .. i), "Activated"):Fire(); assert(groupe.Volume == 1, module .. " : pas rendu")
	end
	UI.ouvrir(nil); F.avancer(3); assert(trouver("Jeu").Visible)
	assert(moi:GetAttribute("Enclos") == "")

	local d = tirer(0)
	assert(d.parfait and d.precision > 0.95, "précision " .. d.precision); finir()
	assert(#Cre.lire(moi:GetAttribute("Enclos")) == 1 and moi:GetAttribute("Cristaux") == 1 and moi:GetAttribute("Pieces") > 0)
	assert(moi:GetAttribute("Mondes"):find("^" .. 6 + M("Paliers").RARETE[Bio.parId[d.creature.id].rarete] .. ",0,") and trouver("Pourcent").Text == M("Paliers").lire(moi:GetAttribute("Mondes"))[1] .. " %" and d.paliers == 1, "barre du monde " .. trouver("Pourcent").Text)
	assert(#F.monde:GetDescendants() > 100)
	F.avancer(3)
	d = tirer(0.19, "petit"); assert(d.precision < 0.2, "précision " .. d.precision); finir("petit"); F.avancer(3)

	-- entraînement
	local avant = moi:GetAttribute("Portee")
	F.services.ProximityPromptService.PromptTriggered:Fire({ Name = "Mannequin" }); F.avancer(0.3)
	assert(trouver("Quitter").Visible)
	F.signalDe(trouver("Quitter"), "Activated"):Fire(); F.avancer(0.3); F.signalDe(trouver("Entrainer"), "Activated"):Fire(); F.avancer(0.3); assert(trouver("Quitter").Visible, "le bouton PORTÉE + n'entraîne pas")
	UIS.InputBegan:Fire(clic, false); F.avancer(3); photo("entrainement"); UIS.InputEnded:Fire(clic, false)
	local gagne = moi:GetAttribute("Portee") - avant
	assert(gagne >= 7 and gagne <= 11, "portée gagnée " .. gagne)
	F.signalDe(trouver("Quitter"), "Activated"):Fire(); F.avancer(0.3)
	assert(not trouver("Quitter").Visible and h.WalkSpeed == Config.VITESSE)

	-- triche : tirer sans viser, valeurs folles, loin de chez soi
	local n = moi:GetAttribute("Portee"); dernier = nil
	F.evenements.Frappe:FireServer(1, 1); F.avancer(0.2); assert(not dernier, "tir sans viser")
	F.evenements.Viser:FireServer(); F.evenements.Frappe:FireServer(0 / 0, 1); F.evenements.Frappe:FireServer("x", {}); F.avancer(0.2); assert(not dernier)
	for _ = 1, 30 do F.evenements.Entrainer:FireServer() end; F.avancer(0.1); assert(moi:GetAttribute("Portee") <= n + 1)
	F.evenements.Creature:FireServer("vendre", 1.5); F.evenements.Creature:FireServer("poser", -1); F.evenements.Ameliorer:FireServer({}); F.avancer(0.2)

	-- un joueur avancé
	F.services.RunService.studio = false
	local avantEssai = moi:GetAttribute("Portee"); F.evenements.Essai:FireServer(); F.avancer(0.2); assert(moi:GetAttribute("Portee") == avantEssai)
	F.services.RunService.studio = true
	F.evenements.Essai:FireServer(); F.avancer(0.2); assert(moi:GetAttribute("Pieces") >= 1e6)
	for k, v in { Portee = 4.2e6, Pieces = 3.4e6, Cristaux = 14, Des = 2, Attaques = "Eclair,Toupie,Dragon,Pluie", Attaque = "Dragon", Gants = "bandes,cuir,bambou,fer", Gant = "fer", Mannequin = 5, Places = 12,
		Enclos = "6a:1:1,5c:2:1,6b:1:2,4d:1:1,5e:1:1,3c:3:1,5b:1:1,6c:1:1,4b:1:3,2d:1:1,1e:2:1,3a:4:1", Sac = "1a:1:1,1a:1:1,2b:1:1,3d:2:1", Index = "1a,1b,1c,1d,1e,2a,2b,2d,3a,3c,3d,4b,4d,5b,5c,5e,6a,6b,6c" } do moi:SetAttribute(k, v) end
	F.avancer(1)
	F.env.CAMERA.CFrame = CF.lookAt((base * CF.new(20, 17, 74)).Position, (base * CF.new(0, 1, 32)).Position); photo("avance")
	F.services.ProximityPromptService.PromptTriggered:Fire({ Name = "Places" }); F.avancer(0.3); assert(moi:GetAttribute("Places") == 12) -- trop cher
	F.services.ProximityPromptService.PromptTriggered:Fire({ Name = "AmeliorerMannequin" }); F.avancer(0.3); assert(moi:GetAttribute("Mannequin") == 5)
	touche("One"); F.avancer(0.3); assert(moi:GetAttribute("Attaque") == "Eclair"); touche("Three"); F.avancer(0.3); assert(moi:GetAttribute("Attaque") == "Dragon")
	touche("Seven"); F.avancer(0.3); assert(UI.ouverte() == "Boutique" and trouver("Attaques", trouver("Boutique")).Visible)
	photo("attaques")
	local B = charger("src/client/Boutique")
	do -- gants secrets tant qu'on n'a pas de quoi les débloquer
		local vus, secrets = 0, 0
		for _, g in Obj.gants do local s = trouver("Secret", trouver(g.id, trouver("Gants", trouver("Boutique")))); if s.Visible then secrets += 1 else vus += 1 end end
		assert(vus >= 1 and secrets >= 1, `gants dévoilés : {vus}, secrets : {secrets}`)
	end
	B.page("Gants"); F.avancer(3); photo("gants")
	for i = 2, 7 do trouver("Gants", trouver("Boutique")).CanvasPosition = roblox.Vector2.new(((i - 1) * 4 * 196 - (if i == 7 then 392 else 0)) * UI.echelle(), 0); F.avancer(0.1); photo("gants" .. i) end
	B.page("Dés"); F.avancer(0.1); photo("des")
	F.signalDe(trouver("AcheterDe"), "Activated"):Fire(); F.avancer(0.3); assert(moi:GetAttribute("Des") == 3)
	-- classement : la carte reçoit les scores enregistrés et les joueurs présents
	F.avancer(12)
	local rangs = M("Quetes").lireClassement(carte:GetAttribute("ClassementPortee")); assert(#rangs == 1 and rangs[1].id == 7 and rangs[1].valeur >= 4.2e6)
	carte:SetAttribute("ClassementPortee", "11:Kaito_77:98000000,12:MinaStorm:41000000,13:poing2feu:9300000,7:Joueur7:4200000,14:Lou_xD:880000,15:Tanuki:120000,16:zed44:9800,17:Hiro:450")
	carte:SetAttribute("ClassementRevenu", "12:MinaStorm:2400000,11:Kaito_77:910000,7:Joueur7:64000,15:Tanuki:5200,14:Lou_xD:1800,16:zed44:90")
	F.signalDe(carte, "aClassementPortee"):Fire()
	UI.ouvrir("Classement"); F.avancer(0.2); photo("classement"); UI.ouvrir(nil)
	local avantCam = F.env.CAMERA.CFrame
	F.env.CAMERA.CFrame = CF.lookAt(V3.new(0, 9, -128), V3.new(0, 9, -60)); photo("panneaux"); F.env.CAMERA.CFrame = avantCam
	do
		local tri, pieces = 0, 0
		for _, o in F.monde:GetDescendants() do
			if o:IsA("BasePart") then pieces += 1; local k = o:GetAttribute("Maillage"); if k then tri += #F.maillages[k].t end end
		end
		print(`monde : {pieces} pièces, {tri} triangles sculptés`)
	end
	for nom, v in { v_rue = { 6, 8, 236, 0, 12, 100 }, v_place = { -30, 9, 62, 14, 14, -20 }, v_haut = { 120, 95, 210, 0, 5, 0 }, v_relief = { 0, 60, -20, 0, 40, -330 } } do
		F.env.CAMERA.CFrame = CF.lookAt(V3.new(v[1], v[2], v[3]), V3.new(v[4], v[5], v[6])); photo(nom)
	end
	for nom, d in { Boutique = { 6, 7, 38, 9 }, PavillonVIP = { 10, 9, 46, 11 }, Trone = { 0, 6, 26, 5 } } do
		for _, o in charger("src/partage/Plan").objets do
			if o[1] == nom then
				local b = CF.new(o[2], o[3], o[4]) * CF.Angles(0, math.rad(o[5]), 0)
				F.env.CAMERA.CFrame = CF.lookAt((b * CF.new(d[1], d[2], d[3])).Position, (b * CF.new(0, d[4], 0)).Position); photo("v_" .. nom)
			end
		end
	end
	F.env.CAMERA.CFrame = avantCam
	-- quêtes : l'aide de test les finit, on prend tout, puis plus rien
	UI.ouvrir("Quetes"); F.avancer(0.2); photo("quetes")
	F.evenements.Essai:FireServer(); F.avancer(0.4); assert(UI.ouverte() == "Absence", "pas de fenêtre de retour"); photo("retour")
	F.signalDe(trouver("Super"), "Activated"):Fire(); F.avancer(0.1); assert(not UI.ouverte())
	local cr, pi = moi:GetAttribute("Cristaux"), moi:GetAttribute("Pieces")
	UI.ouvrir("Quetes"); F.avancer(0.2)
	F.signalDe(trouver("Reclamer4"), "Activated"):Fire(); F.avancer(0.2); assert(moi:GetAttribute("Cristaux") == cr)
	for i = 1, 4 do F.signalDe(trouver("Reclamer" .. i), "Activated"):Fire(); F.avancer(0.2); if i == 2 then photo("quetes2") end end
	assert(moi:GetAttribute("Cristaux") == cr + 1 + 2 + 4 + 6 and moi:GetAttribute("Pieces") > pi, "récompenses")
	for i = 1, 4 do F.evenements.Reclamer:FireServer(i) end; F.evenements.Reclamer:FireServer({}); F.evenements.Reclamer:FireServer(0 / 0); F.avancer(0.3)
	assert(moi:GetAttribute("Cristaux") == cr + 13, "récompense prise deux fois")
	-- mondes : une onde courte ne fait rien avancer, un palier donne sa récompense une seule fois, la fenêtre montre les vrais taux
	do
		local P = M("Paliers"); UI.ouvrir(nil)
		moi:SetAttribute("Mondes", "100,100,100,64"); F.avancer(4.5); assert(trouver("Pourcent").Text == "64 %" and trouver("Monde").Text:find("MONDE 4"), trouver("Monde").Text); photo("barre")
		local cr, pi = moi:GetAttribute("Cristaux"), moi:GetAttribute("Pieces")
		F.evenements.Essai:FireServer(); F.avancer(0.3)
		assert(P.lire(moi:GetAttribute("Mondes"))[4] == 94 and moi:GetAttribute("Cristaux") == cr + 20 and moi:GetAttribute("Pieces") >= pi * 10 + 1e6 + select(2, P.prime({ monde = 4, palier = 3 })), "palier")
		F.avancer(0.2); assert(trouver("Annonce"), "palier pas annoncé"); photo("palier"); F.avancer(4)
		F.evenements.Essai:FireServer(); F.avancer(0.3); assert(P.lire(moi:GetAttribute("Mondes"))[5] == 24 and moi:GetAttribute("Cristaux") == cr + 45, "monde fini")
		F.avancer(5); assert(trouver("Pourcent").Text == "24 %")
		moi:SetAttribute("Portee", 4.2e6)
		touche("M"); F.avancer(0.2); assert(UI.ouverte() == "Mondes"); photo("mondes")
		local att = Eco.taux(Cre.raretes, select(2, Obj.bonus(moi:GetAttribute("Attaques"), moi:GetAttribute("Gant"))), moi:GetAttribute("Des"), P.chance(moi:GetAttribute("Mondes")) * (if Eco.evenement(F.heure) then 2 else 1))
		for i = 1, 5 do assert(trouver("Normal", trouver("Taux" .. i, trouver("Detail"))).Text == Eco.pourcent(att[i])) end
		F.signalDe(trouver("Monde2", trouver("ListeMondes")), "Activated"):Fire(); F.avancer(0.1); photo("mondes2"); UI.ouvrir(nil); F.avancer(0.1)
	end
	moi:SetAttribute("Portee", 4.2e6); F.avancer(0.2)
	UI.ouvrir("Index"); F.avancer(0.2); photo("index")
	UI.ouvrir("MesCreatures"); F.avancer(1); photo("creatures")
	local sac = #Cre.lire(moi:GetAttribute("Sac"))
	F.signalDe(trouver("Vendre", trouver("Liste")), "Activated"):Fire(); F.avancer(0.2)
	F.evenements.Creature:FireServer("vendre", 1); F.avancer(0.3); assert(#Cre.lire(moi:GetAttribute("Sac")) < sac)
	F.signalDe(trouver("Meilleures"), "Activated"):Fire(); F.avancer(0.3)
	UI.ouvrir(nil)
	F.avancer(1)
	d = tirer(0.02, "tir"); assert(d.biome >= 5, "biome " .. d.biome); finir("tir"); F.avancer(3)
	-- les 25 gants se portent : modèle sculpté des deux côtés, sans particules, arc-en-ciel et ronde qui bougent
	for _, g in Obj.gants do
		moi:SetAttribute("Gant", g.id); F.avancer(1.5)
		local pieces, emetteurs, couleurs, poses = corps:FindFirstChild("Gants"):GetChildren(), 0, {}, {}
		for _, p in pieces do
			assert(p:IsA("MeshPart"), g.id .. " : dessin simple"); couleurs[p], poses[p] = p.Color, p:FindFirstChildOfClass("Weld").C0
			for _, e in p:GetChildren() do if e:IsA("ParticleEmitter") then emetteurs += 1 end end
		end
		assert(#pieces % 2 == 0 and emetteurs == 0, g.id .. " : " .. emetteurs .. " effets")
		F.avancer(0.4)
		local change, tourne = false, false
		for _, p in pieces do change = change or p.Color ~= couleurs[p]; tourne = tourne or p:FindFirstChildOfClass("Weld").C0 ~= poses[p] end
		assert(change or not g.arc, g.id .. " : arc-en-ciel figé"); if g.id == "supreme" then assert(tourne, "anneau figé") end
	end
	do
		local c = F.env.CAMERA.CFrame; F.env.CAMERA.CFrame = CF.lookAt((corps:GetPivot() * CF.new(-2, 1.5, -7)).Position, corps:GetPivot().Position); photo("porte"); F.env.CAMERA.CFrame = c
	end
	-- chaque attaque va jusqu'au bout
	for _, a in Obj.attaques do
		moi:SetAttribute("Attaques", "Eclair,Toupie,Dragon,Pluie,Meteore,Seisme,Final"); moi:SetAttribute("Attaque", a.id); F.avancer(0.1)
		tirer(0.05); finir(); F.avancer(3)
	end
	-- mort pendant la visée, puis pendant le voyage
	UIS.InputBegan:Fire(clic, false); F.avancer(0.5); moi.CharacterAdded:Fire(corps); UIS.InputEnded:Fire(clic, false); F.avancer(1)
	assert(not trouver("Lunette").Enabled and trouver("Jeu").Visible); corps:PivotTo(base * CF.new(0, 3.5, 34)); F.avancer(3)
	tirer(0); moi.CharacterAdded:Fire(corps); F.avancer(1); assert(not trouver("Bandes").Visible and trouver("Jeu").Visible)
	-- l'onde d'un autre joueur
	local autre = F.joueur(8); autre.Character = corps; table.insert(F.services.Players.joueurs, autre)
	corps:PivotTo(base * CF.new(0, 3.5, 34)); F.avancer(3)
	local copie = table.clone(d); copie.joueur, copie.emplacement = 8, "5"
	F.evenements.Onde:FireAllClients(copie)
	assert(F.avancer(5, function() return F.monde:FindFirstChild("Onde") ~= nil end), "onde de l'autre joueur jamais partie"); F.avancer(1.6); assert(not F.monde:FindFirstChild("Onde"), "onde de l'autre joueur restée là")
	-- loin de chez soi : bouton de retour, pas de tir
	corps:PivotTo(CF.new(0, 4, 40)); F.avancer(0.5); assert(trouver("Retour").Visible)
	UIS.InputBegan:Fire(clic, false); F.avancer(0.6); UIS.InputEnded:Fire(clic, false); assert(not trouver("Lunette").Enabled)
	F.signalDe(trouver("Retour"), "Activated"):Fire(); F.avancer(0.5); assert(not trouver("Retour").Visible)
	F.avancer(3)
	do -- au doigt : bouton touché une fois, puis un doigt qui glisse et se lève
		local d1, d2 = { UserInputType = roblox.Enum.UserInputType.Touch, Position = V3.new(640, 600, 0) }, { UserInputType = roblox.Enum.UserInputType.Touch, Position = V3.new(300, 400, 0) }
		F.signalDe(trouver("Frapper"), "InputBegan"):Fire(d1); UIS.InputBegan:Fire(d1, true); F.avancer(0.05); UIS.InputEnded:Fire(d1, true); F.avancer(1); assert(trouver("Lunette").Enabled)
		UIS.InputBegan:Fire(d2, true); F.avancer(0.5); assert(trouver("Lunette").Enabled, "le doigt ferme la lunette trop tôt")
		UIS.InputEnded:Fire(d2, true); F.avancer(0.1); assert(not trouver("Lunette").Enabled, "le doigt levé ne frappe pas")
		assert(F.avancer(4, function() return trouver("Bandes").Visible end)); finir(); F.avancer(4)
	end
	ecrirePhotos()
	print("PARTIE COMPLÈTE : bonne")
end
