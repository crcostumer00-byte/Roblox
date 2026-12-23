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
roblox.implementMethod("PVInstance", "PivotTo", function() end)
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
	SoundService = roblox.Instance.new("Folder"),
	TweenService = { Create = function(_, o, _, props)
		for k in props do local _ = o[k] end -- la propriété existe ?
		return { Play = function() end, Completed = signal() }
	end },
	RunService = { BindToRenderStep = function() end, PreSimulation = signal(), RenderStepped = signal() },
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
		cache[c] = luau.load((fs.readFile(c .. ".luau"):gsub("ecran%.AbsoluteSize", "TAILLE_ECRAN"):gsub("d%.corps%.AssemblyMass", "1")), { debugName = c, environment = env })()
	end
	return cache[c]
end
faux.ReplicatedStorage = dossier("RS")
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
for _, n in { "CFrame", "Color3", "Vector2", "Vector3", "UDim", "UDim2", "NumberSequence", "NumberSequenceKeypoint" } do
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
for _ = 1, 100 do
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
			table.insert(t, { cf = c, s = { p.Size.X, p.Size.Y, p.Size.Z }, c = { p.Color.R, p.Color.G, p.Color.B }, t = p.Transparency, f = if p.ClassName == "WedgePart" then "Wedge" else p.Shape.Name, n = p.Material == roblox.Enum.Material.Neon })
		end
	end
	return t
end
for i, m in Mat.liste do
	local mur = Mur.nouveau(roblox.CFrame.new(0, 0, 0))
	mur:construire(m.id, i * 77)
	mur:fissurer(roblox.Vector3.new(1, 4.2, 1), 0.7)
	local intact = vider(mur.modele)
	local d = mur:casser(roblox.Vector3.new(1, 4.2, 1), 1, 0.1)
	local casse = vider(d)
	for _, p in casse do for _, v in p.cf do assert(v == v, "NaN " .. m.id) end end
	print(m.id, #intact, "pièces ->", #casse, "débris")
	table.insert(sortie.murs, { id = m.id, intact = intact, casse = casse })
end
-- 5. modules visuels : chargement et chaque effet une fois
charger(dossier("src/client/Poing")); charger(dossier("src/client/Sons")).jouer("choc")
local UI = charger(dossier("src/client/Interface"))
UI.mur("X", 5, 10); UI.stats(20, 2, 3); UI.combo(4); UI.jauge(0.95); UI.jauge(nil); UI.consigne("x")
local Eff = charger(dossier("src/client/Effets"))
local V = roblox.Vector3
Eff.lignes(1, 1); Eff.nuages(V.zero, V.new(0, 0, 1), 3, Config.COULEURS.papier, 1); Eff.etoile(V.zero, V.new(0, 0, 1), 1, Config.COULEURS.rouge)
Eff.trainee(V.zero, V.new(0, 0, 30)); Eff.contourPersonnage(place); Eff.imageImpact({ roblox.Instance.new("Highlight") }, 0.02); Eff.planDeCoupe(roblox.CFrame.new(), 1)
if not pcall(Eff.degats, "12", V.zero, true) then print("(degats et onomatopee : à voir dans Studio, Attachment.WorldPosition)") end
-- 6. le fichier de jeu contient bien tout
local jeu = roblox.deserializePlace(fs.readFile("dist/PoingFinal.rbxl"))
local carte = jeu:GetService("Workspace").Carte
assert(#carte.Emplacements:GetChildren() == Config.NB_EMPLACEMENTS)
sortie.carte = vider(carte)
fs.writeFile("/tmp/scene.json", serde.encode("json", sortie))
print("TOUT EST BON")
task.wait(2.6)
