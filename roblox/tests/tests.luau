-- Tests hors Studio. Lancer depuis la racine du dépôt : lune run tests/tests
-- Charge les vrais modules dans un faux Roblox ; Instance refuse les propriétés qui n'existent pas.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local task = require("@lune/task")
local serde = require("@lune/serde")

local function signal()
	local s = {}
	function s:Connect() return { Disconnect = function() end } end
	s.Once = s.Connect
	function s:Wait() end
	return s
end
local function impl(classe, noms)
	for _, n in noms do
		roblox.implementProperty(classe, n, signal, function() end)
	end
end
impl("Instance", { "Destroying", "Changed" })
impl("GuiObject", { "InputBegan", "InputEnded" })
impl("GuiButton", { "Activated" })
roblox.implementMethod("Instance", "GetPropertyChangedSignal", signal)
-- vrais déplacements de modèles : le pivot est mémorisé, les pièces suivent
local function pieces(m) local t = {} for _, p in m:GetDescendants() do if p:IsA("BasePart") then table.insert(t, p) end end return t end
roblox.implementMethod("PVInstance", "PivotTo", function(m, cf)
	if not m:IsA("Model") then m.CFrame = cf return end
	for _, p in pieces(m) do p.CFrame = cf * p.CFrame end -- dans les tests, un modèle n'est posé qu'une fois depuis l'origine
end)
roblox.implementMethod("Model", "ScaleTo", function(m, e)
	for _, p in pieces(m) do
		p.Size = p.Size * e
		p.CFrame = roblox.CFrame.new(p.CFrame.Position * e) * (p.CFrame - p.CFrame.Position)
	end
end)
roblox.implementMethod("Sound", "Play", function() end)

local place = roblox.Instance.new("Folder")
local terrain = roblox.Instance.new("Folder"); terrain.Name = "Terrain"; terrain.Parent = place
local gui = roblox.Instance.new("Folder"); gui.Name = "PlayerGui"
local moi = roblox.Instance.new("Folder"); gui.Parent = moi
roblox.implementMethod("Instance", "WaitForChild", function(i, n) return i:FindFirstChild(n) end)
local faux = {
	Players = { LocalPlayer = moi },
	UserInputService = { TouchEnabled = true },
	GuiService = { ReducedMotionEnabled = false },
	Lighting = roblox.Instance.new("Folder"),
	ContentProvider = { PreloadAsync = function() end },
	SoundService = roblox.Instance.new("Folder"),
	TweenService = { Create = function(_, o, _, props)
		for k in props do local _ = o[k] end -- la propriété existe ?
		return { Play = function() end, Completed = signal() }
	end },
	RunService = { IsStudio = function() return true end, BindToRenderStep = function() end, PreSimulation = signal(), Heartbeat = signal(), RenderStepped = signal() },
}
local cache = {}
local env
local function dossier(chemin)
	return setmetatable({}, { __index = function(_, k)
		if k == "WaitForChild" then return function(_, n) return dossier(chemin .. "/" .. n) end end
		if k == "Parent" then return dossier((chemin:gsub("/[^/]+$", ""))) end
		if k == "chemin" then return chemin end
		return dossier(chemin .. "/" .. k)
	end })
end
local function charger(d)
	local c = d.chemin:gsub("^RS/Partage", "src/partage")
	if cache[c] == nil then
		env.script = dossier(c)
		cache[c] = luau.load((fs.readFile(c .. ".luau"):gsub("ecran%.AbsoluteSize", "TAILLE_ECRAN"):gsub("%.Parent = ReplicatedStorage", ".Parent = RESERVE"):gsub("d%.corps%.AssemblyMass", "1"):gsub("workspace%.Gravity", "150")), { debugName = c, environment = env })()
	end
	return cache[c]
end
local reserve = roblox.Instance.new("Folder") -- ReplicatedStorage : les modules d'un côté, les vrais objets de l'autre
faux.ReplicatedStorage = setmetatable({}, { __index = function(_, k)
	if k == "WaitForChild" then return function(_, n) return dossier("RS/" .. n) end end
	return function(_, ...) return reserve[k](reserve, ...) end
end })
local Enum2 = roblox.Enum
env = {
	game = { GetService = function(_, n) return assert(faux[n], n) end },
	workspace = place, require = charger, task = task, warn = warn, print = print,
	Random = { new = function(g)
		local s = g or 1
		return { NextNumber = function() s = (s * 1103515245 + 12345) % 2147483648 return s / 2147483648 end }
	end },
	TweenInfo = { new = function(...) return { ... } end },
	Instance = roblox.Instance, Enum = Enum2,
	TAILLE_ECRAN = roblox.Vector2.new(1280, 720), -- propriétés calculées par le moteur, absentes ici
}
for _, n in { "CFrame", "Color3", "Vector2", "Vector3", "UDim", "UDim2", "NumberSequence", "NumberSequenceKeypoint", "NumberRange", "ColorSequence", "PhysicalProperties" } do
	env[n] = roblox[n]
end

local Config = charger(dossier("src/partage/Config"))
local Eco = charger(dossier("src/partage/Economie"))
local Mat = charger(dossier("src/partage/Matieres"))
local Frac = charger(dossier("src/partage/Fracture"))
local Obj = charger(dossier("src/partage/Objets"))
local function alea() return math.random() end

-- 1. deux murs de suite sont toujours différents
do
	local prec
	for i = 0, 5000 do
		local id = Eco.tirerMatiere(i % 90, prec, alea)
		assert(id ~= prec, "même matière deux fois")
		assert(Mat.parId[id].seuil <= i % 90)
		prec = id
	end
end
-- 2. la fracture couvre tout le mur
for _ = 1, 2000 do
	local s = 0
	for _, p in Frac.cellules(18, 12, roblox.Vector2.new(math.random(-7, 7), math.random(2, 9)), 25, alea) do s += Frac.aire(p) end
	assert(math.abs(s - 216) < 0.5, "aire " .. s)
end
-- 3. équilibrage : un joueur moyen qui achète dès qu'il peut (il met de côté pour un objet s'il vaut moins de 6 forces)
do
	local prec, combo, coups = nil, 0, 0
	local a = { Pieces = 0, Attaques = "", Gants = "", Gant = "" }
	local niveau = 1
	local achats = {}
	for mur = 0, 600 do
		local id = Eco.tirerMatiere(mur, prec, alea); prec = id
		local max = Eco.pvMur(id, mur); local pv = max
		local force, bourse = Obj.bonus(a.Attaques, a.Gant)
		while pv > 0 do
			local c = 0.55 + math.random() * 0.45
			combo = if c >= Config.SEUIL_COMBO then combo + 1 else 0
			pv -= Eco.degats(niveau, c, force); coups += 1
		end
		a.Pieces += Eco.gain(id, max, combo, bourse)
		local reserve = 0
		for _, g in { "attaque", "gant" } do
			for _, o in if g == "attaque" then Obj.attaques else Obj.gants do
				if not Obj.lire(g, if g == "attaque" then a.Attaques else a.Gants)[o.id] then
					local r = Obj.acheter(g, o.id, a)
					if r then
						for k, v in r do a[k] = v end
						table.insert(achats, `{o.id} {mur + 1}`)
					elseif o.prix < 6 * Eco.cout(niveau) then
						reserve = 1
					end
					break
				end
			end
		end
		while reserve == 0 and a.Pieces >= Eco.cout(niveau) do a.Pieces -= Eco.cout(niveau); niveau += 1 end
		if mur % 50 == 49 then
			print(`murs {mur + 1} : niveau {niveau}, {string.format("%.2f", coups / 50)} coups par mur`)
			coups = 0
		end
	end
	print("achats (objet, mur) : " .. table.concat(achats, ", "))
	assert(#achats == #Obj.attaques - 1 + #Obj.gants, "un objet est hors de portée")
end
-- 3 bis. règles d'achat
do
	local a = { Pieces = 100, Attaques = "", Gants = "", Gant = "" }
	assert(Obj.acheter("attaque", "Final", a) == nil and Obj.acheter("attaque", "Eclair", a) == nil)
	assert(Obj.acheter("x", "Toupie", a) == nil and Obj.acheter("gant", 5, a) == nil and Obj.acheter("gant", "rien", a) == nil)
	local r = Obj.acheter("attaque", "Toupie", a)
	assert(r.Pieces == 40 and r.Attaques == "Eclair,Toupie")
	a.Pieces = 1e4
	r = Obj.acheter("gant", "cuir", a); assert(r.Gant == "cuir" and r.Gants == "cuir" and r.Pieces == 9200)
	for k, v in r do a[k] = v end
	r = Obj.acheter("gant", "cuir", a); assert(r.Gant == "" and r.Pieces == nil) -- on l'enlève, sans repayer
	assert(math.abs(Obj.bonus("Eclair,Toupie", "cuir") - 1.1 * 1.25) < 1e-9)
	assert(next(Obj.lire("gant", "triche,cuir")) == "cuir")
	-- sans achat, toujours Éclair ; avec un palier vide, celui d'avant
	local n, rang = Eco.palier(1, Obj.lire("attaque", "")); assert(n[1] == "Eclair" and #n == 1 and rang == 1)
	n, rang = Eco.palier(1, Obj.lire("attaque", "Toupie,Pluie")); assert(#n == 2 and rang == 2)
end
-- 3 quater. le vrai script serveur : une partie, des coups, des achats
do
	local recus, evenements, impacts, heure = {}, {}, {}, 100
	for _, n in { "DebutCharge", "Frappe", "Ameliorer", "Acheter", "Essai", "Impact" } do
		evenements[n] = { OnServerEvent = { Connect = function(_, f) recus[n] = f end }, FireAllClients = function(_, d) table.insert(impacts, d) end }
	end
	local function avecAttributs(t)
		local a = {}
		t.SetAttribute = function(_, k, v) a[k] = v end
		t.GetAttribute = function(_, k) return a[k] end
		t.GetAttributeChangedSignal = signal
		return t
	end
	local V = roblox.Vector3
	local places = {}
	for i = 1, Config.NB_EMPLACEMENTS do
		places[tostring(i)] = avecAttributs({ Name = tostring(i), WaitForChild = function() return { Position = V.zero } end })
	end
	local lieu = { WaitForChild = function() return { FindFirstChild = function(_, n) return places[n] end } end, FindFirstChild = function() end }
	local j = avecAttributs({ UserId = 7, Parent = place, CharacterAdded = signal() })
	j.Character = { GetDescendants = function() return {} end, DescendantAdded = signal(), WaitForChild = function() return {} end, FindFirstChild = function() return { Position = V.zero } end }
	local studio = true
	local services = {
		MarketplaceService = { PromptGamePassPurchaseFinished = signal() },
		Players = { PlayerAdded = signal(), PlayerRemoving = signal(), GetPlayers = function() return { j } end },
		PhysicsService = { RegisterCollisionGroup = function() end, CollisionGroupSetCollidable = function() end },
		RunService = { IsStudio = function() return studio end },
		ReplicatedStorage = { WaitForChild = function(_, n) return if n == "Evenements" then evenements else dossier("RS/" .. n) end },
	}
	local monde = setmetatable({
		game = { GetService = function(_, n) return assert(services[n], n) end, BindToClose = function() end },
		workspace = { WaitForChild = function() return lieu end, Carte = lieu },
		script = { Parent = { Carte = "Carte", Sauvegarde = "Sauvegarde" } },
		require = function(m)
			if m == "Carte" then return { construire = function() end, position = function() end } end
			if m == "Sauvegarde" then return {
				charger = function(q) for k, v in { Pieces = 0, Niveau = 1, Murs = 0, MeilleurCombo = 0, Attaques = "Eclair", Gants = "", Gant = "" } do q:SetAttribute(k, v) end end,
				enregistrer = function() end, oublier = function() end,
			} end
			return charger(m)
		end,
		os = { clock = function() return heure end },
		task = { spawn = function(f, ...) if f and select("#", ...) > 0 then f(...) end end, wait = function() end },
		Random = { new = function() return { NextNumber = function() return math.random() end, NextInteger = function(_, a, b) return math.random(a, b) end } end },
		Instance = { new = function() return {} end },
	}, { __index = env })
	luau.load(fs.readFile("src/serveur/Serveur.server.luau"), { debugName = "Serveur", environment = monde })()
	assert(j:GetAttribute("Emplacement") and j:GetAttribute("Pieces") == 0)
	local function frapper(nom)
		heure += 2; recus.DebutCharge(j); heure += 1; recus.Frappe(j, 1, nom)
		return impacts[#impacts]
	end
	assert(frapper("Final").attaque == "Eclair", "attaque pas achetée") -- un tricheur la demande quand même
	local nu = impacts[1].degats
	recus.Acheter(j, "attaque", "Final"); assert(j:GetAttribute("Attaques") == "Eclair")
	studio = false; recus.Essai(j); assert(j:GetAttribute("Pieces") < 1e5)
	studio = true; recus.Essai(j); assert(j:GetAttribute("Pieces") >= 1e6)
	recus.Acheter(j, "attaque", "Final"); recus.Acheter(j, "gant", "cuir"); recus.Acheter(j, nil, {}); recus.Ameliorer(j, 1)
	assert(j:GetAttribute("Attaques") == "Eclair,Final" and j:GetAttribute("Gant") == "cuir" and j:GetAttribute("Niveau") == 2)
	local d = frapper("Final")
	assert(d.attaque == "Final" and d.degats > nu * 1.6, `{nu} puis {d.degats}`)
	print("serveur :", nu, "dégâts sans rien, puis", d.degats, "avec Final, cuir et force 2")
end
-- 3 ter. sauvegarde : relue à l'identique, triche et données abîmées nettoyées, partie d'essai jamais écrite
do
	local donnees = {}
	faux.DataStoreService = { GetDataStore = function() return {
		GetAsync = function(_, k) return donnees[k] end,
		UpdateAsync = function(_, k, f) donnees[k] = f(donnees[k]) end,
	} end }
	local Sauv = charger(dossier("src/serveur/Sauvegarde"))
	local function joueur()
		local t = {}
		return { UserId = 1, SetAttribute = function(_, k, v) t[k] = v end, GetAttribute = function(_, k) return t[k] end }
	end
	local j = joueur(); Sauv.charger(j)
	assert(j:GetAttribute("Attaques") == "Eclair" and j:GetAttribute("Gant") == "" and j:GetAttribute("Niveau") == 1)
	j:SetAttribute("Gants", "cuir"); j:SetAttribute("Gant", "cuir"); j:SetAttribute("Pieces", 12); Sauv.enregistrer(j)
	j = joueur(); Sauv.charger(j); assert(j:GetAttribute("Gant") == "cuir" and j:GetAttribute("Pieces") == 12)
	j:SetAttribute("Essai", true); j:SetAttribute("Pieces", 1e9); Sauv.enregistrer(j); assert(donnees.joueur_1.Pieces == 12)
	donnees.joueur_1 = { Pieces = 5, Gant = "or", Gants = "cuir,faux", Attaques = 3 }
	j = joueur(); Sauv.charger(j); assert(j:GetAttribute("Gant") == "" and j:GetAttribute("Gants") == "cuir" and j:GetAttribute("Attaques") == "Eclair")
end
print("format", Eco.format(999), Eco.format(1530), Eco.format(2e6), Eco.format(100000), Eco.format(110))

-- 4. chaque matière se construit, se fissure et se casse
local Mur = charger(dossier("src/client/Mur"))
local sortie = { murs = {} }
local function vider(m)
	local t = {}
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			local c = { p.CFrame:GetComponents() }
			table.insert(t, { cf = c, s = { p.Size.X, p.Size.Y, p.Size.Z }, c = { p.Color.R, p.Color.G, p.Color.B }, t = p.Transparency, f = if p.ClassName == "WedgePart" then "Wedge" elseif p.ClassName == "MeshPart" then "Mesh" else p.Shape.Name, n = p.Material == roblox.Enum.Material.Neon })
		end
	end
	return t
end
local function murs()
for i, m in Mat.liste do
	local mur = Mur.nouveau(roblox.CFrame.new(0, 0, 0))
	mur:construire(m.id, i * 77)
	mur:fissurer(roblox.Vector3.new(1, 4.2, 1), 0.7)
	local intact = vider(mur.modele)
	local d = mur:casser(roblox.Vector3.new(1, 4.2, 1), 1, 0.1)
	local casse = vider(d)
	for _, p in casse do for _, v in p.cf do assert(v == v, "NaN " .. m.id) end end
	print(m.id, #intact, "pièces ->", #casse, "débris")
	assert(#intact > 0 and #casse > 10, "mur vide " .. m.id)
	table.insert(sortie.murs, { id = m.id, intact = intact, casse = casse })
end
end
murs()
-- 5. modules visuels : chargement et chaque effet une fois
charger(dossier("src/client/Poing")); 
do -- sons et mise en scène : une entrée par matière et par attaque
	local Sons = charger(dossier("src/client/Sons"))
	for _, m in Mat.liste do
		for rang = 1, 3 do Sons.casse(m.id, rang) end
		Sons.coup(m.id); Sons.retombee(m.id)
		local r = charger(dossier("src/partage/Casse")).recettes[m.id]
		assert(r and r.duree and r.grille[1] * r.grille[2] <= 72, m.id)
	end
end
local UI = charger(dossier("src/client/Interface"))
UI.mur(5, 10); UI.stats(20, 2, 3, 1.2); UI.jauge(0.95); UI.jauge(nil); UI.consigne("x")
local Eff = charger(dossier("src/client/Effets"))
local V = roblox.Vector3
Eff.lignes(1, 1); Eff.nuages(V.zero, V.new(0, 0, 1), 3, Config.COULEURS.papier, 1); Eff.etoile(V.zero, V.new(0, 0, 1), 1, Config.COULEURS.rouge)
Eff.trainee(V.zero, V.new(0, 0, 30)); Eff.contourPersonnage(place); Eff.imageImpact({ roblox.Instance.new("Highlight") }, 0.02, { Config.COULEURS.papier, Config.COULEURS.jaune })
Eff.particules("gouttes", 5, roblox.CFrame.new(), Config.COULEURS.rouge); Eff.onde(roblox.CFrame.new(), 1, 4, Config.COULEURS.rouge, 0.01)
Eff.sillage(roblox.Instance.new("Part"), Config.COULEURS.rouge, 0.01); Eff.solFendu(roblox.CFrame.new(), 8, Config.COULEURS.rouge); Eff.aura(V.zero, 1, Config.COULEURS.rouge)
do
	local p = roblox.Instance.new("Model")
	for _, n in { "RightHand", "LeftHand", "RightFoot", "LeftFoot" } do local q = roblox.Instance.new("Part"); q.Name = n; q.Parent = p end
	p.Parent = place
	local Spec = charger(dossier("src/client/Spectacle"))
	for i, n in charger(dossier("src/partage/Attaques")).ordre do
		Spec.jouer(p, n, roblox.CFrame.new(), nil, function() return true end); Spec.contact(n, roblox.CFrame.new(), roblox.CFrame.new(), math.min(i, 3), true)
		charger(dossier("src/client/Sons")).elan(n)
	end
end Eff.eclatPoing(roblox.Instance.new("Part"), 0.01); Eff.filmer(roblox.CFrame.new(), 1, {}, function() return nil end); Eff.finPrise()
-- 5 ter. boutique et gants : tout se construit ; l'arbre des fenêtres est écrit pour l'aperçu
do
	local Gants = charger(dossier("src/client/Gants"))
	local p = roblox.Instance.new("Model")
	for _, c in { "Right", "Left" } do for _, m in { "Hand", "LowerArm" } do local q = roblox.Instance.new("Part"); q.Name = c .. m; q.Size = V.new(1, if m == "Hand" then 0.3 else 1.05, 1); q.Parent = p end end
	for _, g in Obj.gants do
		Gants.mettre(p, g.id)
		assert(#p:FindFirstChild("Gants"):GetChildren() >= 10, g.id)
	end
	Gants.mettre(p, ""); assert(not p:FindFirstChild("Gants"))
	for k, v in { Pieces = 9000, Niveau = 9, Murs = 48, Attaques = "Eclair,Toupie,Dragon", Gants = "bandes,cuir,dragon", Gant = "dragon" } do moi:SetAttribute(k, v) end
	local B = charger(dossier("src/client/Boutique"))
	UI.stats(9000, 48, 9, 1.5); UI.devantMur(true)
	local function arbre(o)
		local t = { classe = o.ClassName, nom = o.Name, enfants = {} }
		local function v2(u) return { u.X.Scale, u.X.Offset, u.Y.Scale, u.Y.Offset } end
		local function c3(c) return { c.R, c.G, c.B } end
		if o:IsA("GuiObject") then
			t.p, t.s, t.a, t.r, t.v, t.z = v2(o.Position), v2(o.Size), { o.AnchorPoint.X, o.AnchorPoint.Y }, o.Rotation, o.Visible, o.ZIndex
			t.fond, t.ft = c3(o.BackgroundColor3), o.BackgroundTransparency
		end
		if o:IsA("TextLabel") or o:IsA("TextButton") then t.texte, t.c, t.tt, t.x, t.w = o.Text, c3(o.TextColor3), o.TextTransparency, o.TextXAlignment.Name, o.TextWrapped end
		if o:IsA("UIStroke") then t.e, t.c = o.Thickness, c3(o.Color) end
		if o:IsA("Camera") then t.cf, t.fov = { o.CFrame:GetComponents() }, o.FieldOfView end
		if o:IsA("BasePart") then t.cf, t.taille, t.c, t.neon, t.forme = { o.CFrame:GetComponents() }, { o.Size.X, o.Size.Y, o.Size.Z }, c3(o.Color), o.Material.Name == "Neon", o.Shape.Name end
		for _, e in o:GetChildren() do table.insert(t.enfants, arbre(e)) end
		return t
	end
	local vues = {}
	for _, page in { "Attaques", "Gants", "Force" } do
		B.ouvrir(true, page); vues[page] = arbre(gui)
	end
	fs.writeFile("/tmp/boutique.json", serde.encode("json", vues))
	B.ouvrir(false)
end
-- 5 bis. attaques : données complètes, noms des paliers, caméra jamais sous le sol ni dans le mur avant le coup
do
	local Att, Plans = charger(dossier("src/partage/Attaques")), charger(dossier("src/partage/Plans"))
	for _, c in { 0, 0.44, 0.45, 0.89, 0.9, 1 } do
		local noms, rang = Eco.palier(c, Obj.lire("attaque", "Toupie,Dragon,Pluie,Meteore,Seisme,Final"))
		assert(rang == (if c >= 0.9 then 3 elseif c >= 0.45 then 2 else 1))
		for _, nom in noms do assert(Att.attaques[nom] and Eco.rang(nom) == rang, nom) end
	end
	local plusProche = 0
	for _, nom in Att.ordre do
		local a = Att.attaques[nom]
		assert(#a.images == math.floor(a.duree * Att.ips + 0.5) + 1, nom)
		for _, i in a.images do assert(#i == 3 + 4 * #Att.articulations, nom) end
		assert(a.touches[#a.touches] < a.duree and (not a.etoile or a.etoile < a.touches[#a.touches]), nom)
		for i = 0, #a.images - 1 do
			local t = i / Att.ips
			local pos, cible, _, champ = Plans.a(a.camera, t)
			assert(pos.Y > 0.8 and champ > 15 and champ < 100 and (pos - cible).Magnitude > 1, `{nom} à {t}`)
			plusProche = math.min(plusProche, pos.Z)
		end
	end
	assert(plusProche > -Config.DISTANCE_FRAPPE, "caméra dans le mur : " .. plusProche)
end
-- 6. le fichier de jeu contient bien tout
local jeu = roblox.deserializePlace(fs.readFile("dist/PoingFinal.rbxl"))
local carte = jeu:GetService("Workspace").Carte
assert(#carte.Emplacements:GetChildren() == Config.NB_EMPLACEMENTS)
sortie.carte = vider(carte)
fs.writeFile("/tmp/scene.json", serde.encode("json", sortie))
print("TOUT EST BON")
task.wait(2.6)

UI.alerte("x"); UI.devantMur(true); UI.stats(1e5, 2, 3, 1)
do -- achat groupé : jamais plus que ce qu'on a
	local n, prix = Eco.achat(1, 100, 10)
	assert(n > 0 and prix <= 100 and prix + Eco.cout(1 + n) > 100)
	assert(Eco.achat(1, 0, 10) == 0)
end

-- 6. le village : on simule un import Studio tourné d'un demi-tour et 3 fois trop grand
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
faux.CollectionService = { AddTag = function() end }
faux.ServerStorage = roblox.Instance.new("Folder")
faux.Lighting = { GetSunDirection = function() return V3.new(1, 0.3, 0) end, ClockTime = 16.3 }
for _, cas in { { 0, 1, false }, { math.pi, 3, false }, { math.pi, 1, true }, { math.pi / 2, 0.28, false }, { 0, 1, false, true } } do
	local ws = importer(table.unpack(cas))
	env.workspace, env.RESERVE = ws, reserve
	reserve:ClearAllChildren()
	cache["src/serveur/Carte"] = nil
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
	print(`village : {n} morceaux bien placés (écart max {string.format("%.4f", pire)}), {#ws:FindFirstChild("Carte"):FindFirstChild("Collisions"):GetChildren()} collisions, {#reserve:FindFirstChild("Modeles"):GetChildren()} modèles en réserve`)
end
env.workspace = place
print("murs modélisés :")
murs()
print("TOUT EST BON")
