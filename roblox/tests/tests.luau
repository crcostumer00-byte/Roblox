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
	RunService = { BindToRenderStep = function() end, PreSimulation = signal(), Heartbeat = signal(), RenderStepped = signal() },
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
for _, n in { "CFrame", "Color3", "Vector2", "Vector3", "UDim", "UDim2", "NumberSequence", "NumberSequenceKeypoint", "ColorSequence", "PhysicalProperties" } do
	env[n] = roblox[n]
end

local Config = charger(dossier("src/partage/Config"))
local Eco = charger(dossier("src/partage/Economie"))
local Mat = charger(dossier("src/partage/Matieres"))
local Frac = charger(dossier("src/partage/Fracture"))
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
-- 3. équilibrage : un joueur moyen qui achète dès qu'il peut
do
	local pieces, niveau, prec, combo, coups, total = 0, 1, nil, 0, 0, 0
	for mur = 0, 400 do
		local id = Eco.tirerMatiere(mur, prec, alea); prec = id
		local max = Eco.pvMur(id, mur); local pv = max
		while pv > 0 do
			local c = 0.55 + math.random() * 0.45
			combo = if c >= Config.SEUIL_COMBO then combo + 1 else 0
			pv -= Eco.degats(niveau, c); coups += 1; total += 1
		end
		pieces += Eco.gain(id, max, combo)
		while pieces >= Eco.cout(niveau) do pieces -= Eco.cout(niveau); niveau += 1 end
		if mur % 50 == 49 then
			print(`murs {mur + 1} : niveau {niveau}, {string.format("%.2f", coups / 50)} coups par mur`)
			coups = 0
		end
	end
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
UI.mur("X", 5, 10); UI.stats(20, 2, 3); UI.combo(4); UI.jauge(0.95); UI.jauge(nil); UI.consigne("x")
local Eff = charger(dossier("src/client/Effets"))
local V = roblox.Vector3
Eff.lignes(1, 1); Eff.nuages(V.zero, V.new(0, 0, 1), 3, Config.COULEURS.papier, 1); Eff.etoile(V.zero, V.new(0, 0, 1), 1, Config.COULEURS.rouge)
Eff.trainee(V.zero, V.new(0, 0, 30)); Eff.contourPersonnage(place); Eff.imageImpact({ roblox.Instance.new("Highlight") }, 0.02, { Config.COULEURS.papier, Config.COULEURS.jaune })
Eff.titre("X"); Eff.particules("gouttes", 5, roblox.CFrame.new(), Config.COULEURS.rouge); Eff.onde(roblox.CFrame.new(), 1, 4, Config.COULEURS.rouge, 0.01)
Eff.sillage(roblox.Instance.new("Part"), Config.COULEURS.rouge, 0.01); Eff.solFendu(roblox.CFrame.new(), 8, Config.COULEURS.rouge); Eff.aura(V.zero, 1, Config.COULEURS.rouge)
do
	local p = roblox.Instance.new("Model")
	for _, n in { "RightHand", "LeftHand", "RightFoot", "LeftFoot" } do local q = roblox.Instance.new("Part"); q.Name = n; q.Parent = p end
	p.Parent = place
	local Spec = charger(dossier("src/client/Spectacle"))
	for i, n in charger(dossier("src/partage/Attaques")).ordre do
		Spec.jouer(p, n, roblox.CFrame.new(), function() return true end); Spec.contact(n, roblox.CFrame.new(), roblox.CFrame.new(), math.min(i, 3), true)
		charger(dossier("src/client/Sons")).elan(n)
	end
end Eff.eclatPoing(roblox.Instance.new("Part"), 0.01); Eff.filmer(roblox.CFrame.new(), 1, {}, function() return nil end); Eff.finPrise()
if not pcall(Eff.degats, "12", V.zero, true) then print("(degats et onomatopee : à voir dans Studio, Attachment.WorldPosition)") end
-- 5 bis. attaques : données complètes, noms des paliers, caméra jamais sous le sol ni dans le mur avant le coup
do
	local Att, Plans = charger(dossier("src/partage/Attaques")), charger(dossier("src/partage/Plans"))
	for _, c in { 0, 0.44, 0.45, 0.89, 0.9, 1 } do
		local noms, rang = Eco.palier(c)
		assert(rang == (if c >= 0.9 then 3 elseif c >= 0.45 then 2 else 1))
		for _, nom in noms do assert(Att.attaques[nom], nom) end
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

UI.alerte("x"); UI.boutique(true); UI.devantMur(true); UI.stats(1e5, 2, 3)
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
