-- Faux Roblox pour les tests hors Studio : vraies Instances (Lune), horloge et tâches simulées, signaux qui se déclenchent.
-- Une propriété inconnue de Roblox provoque une erreur, comme dans Studio.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local CF = roblox.CFrame

local PAS = tonumber(require("@lune/process").env.PAS) or 1 / 30
local F = { heure = 100, roblox = roblox }

---------------------------------------------------------------- tâches
local file = {}
local numero = 0
local function reprendre(co, ...)
	local ok, e = coroutine.resume(co, ...)
	if ok then return end
	local pile = debug.traceback(co, tostring(e))
	-- un monstre vendu juste avant son cri : Roblox répond « plus dans le monde » pour un objet détruit, lune lève une erreur
	if pile:find("has been destroyed", 1, true) and (pile:find("EffetsMonstres", 1, true) or pile:find("Figurine", 1, true)) then return end
	error(pile, 0)
end
local function planifier(delai, f, ...)
	numero += 1
	table.insert(file, { t = F.heure + (delai or 0), n = numero, f = f, args = table.pack(...) })
end
local tache = {}
function tache.wait(d)
	local co, debut = coroutine.running(), F.heure
	planifier(math.max(d or 0, PAS), function() reprendre(co, F.heure - debut) end)
	return coroutine.yield()
end
function tache.spawn(f, ...)
	local co = if type(f) == "thread" then f else coroutine.create(f)
	reprendre(co, ...)
	return co
end
function tache.delay(d, f, ...) planifier(d, function(...) tache.spawn(f, ...) end, ...) end
function tache.defer(f, ...) planifier(0, function(...) tache.spawn(f, ...) end, ...) end

---------------------------------------------------------------- signaux
local function signal()
	local s = { liens = {} }
	function s:Connect(f)
		local l = { f = f }
		function l:Disconnect() l.f = nil end
		table.insert(s.liens, l)
		return l
	end
	s.Once = s.Connect
	function s:Wait()
		local co = coroutine.running()
		local l; l = s:Connect(function(...) l:Disconnect(); reprendre(co, ...) end)
		return coroutine.yield()
	end
	function s:Fire(...)
		for _, l in table.clone(s.liens) do
			if l.f then tache.spawn(l.f, ...) end
		end
	end
	return s
end
F.signal = signal
-- signaux des Instances : retrouvés par un numéro écrit en attribut
local parInstance, compte = {}, 0
local function de(o, nom)
	local id = o:GetAttribute("_id")
	if not id then
		compte += 1; id = compte
		o:SetAttribute("_id", id)
	end
	local cle = id .. nom
	parInstance[cle] = parInstance[cle] or signal()
	return parInstance[cle]
end
F.signalDe = de
for classe, noms in {
	Instance = { "Destroying", "Changed", "DescendantAdded", "ChildAdded" }, GuiObject = { "InputBegan", "InputEnded", "MouseEnter", "MouseLeave" }, GuiButton = { "Activated", "MouseButton1Down", "MouseButton1Up" }, BasePart = { "Touched" }, Sound = { "Ended" },
} do
	for _, n in noms do
		roblox.implementProperty(classe, n, function(o) return de(o, n) end, function() end)
	end
end
roblox.implementMethod("Instance", "GetPropertyChangedSignal", function(o, n) return de(o, "p" .. n) end)
roblox.implementMethod("Instance", "GetAttributeChangedSignal", function(o, n) return de(o, "a" .. n) end)
roblox.implementMethod("Instance", "WaitForChild", function(i, n) return i:FindFirstChild(n) or error("absent : " .. n) end)

---------------------------------------------------------------- géométrie et moteur
local function pieces(m) local t = {} for _, p in m:GetDescendants() do if p:IsA("BasePart") then table.insert(t, p) end end return t end
F.pieces = pieces
local function pivot(m)
	if not m:IsA("Model") then return m.CFrame end
	local r = m:FindFirstChild("HumanoidRootPart")
	return if r then r.CFrame else m:GetAttribute("_pivot") or CF.new()
end
roblox.implementMethod("PVInstance", "GetPivot", pivot)
roblox.implementMethod("PVInstance", "PivotTo", function(m, cf)
	if not m:IsA("Model") then m.CFrame = cf return end
	local d = cf * pivot(m):Inverse()
	for _, p in pieces(m) do p.CFrame = d * p.CFrame; p.Position = p.CFrame.Position end -- Lune ne relie pas les deux
	m:SetAttribute("_pivot", cf)
end)
roblox.implementMethod("Model", "ScaleTo", function(m, e)
	for _, p in pieces(m) do
		p.Size = p.Size * e
		p.CFrame = CF.new(p.CFrame.Position * e) * (p.CFrame - p.CFrame.Position)
	end
end)
roblox.implementMethod("Model", "GetBoundingBox", function(m)
	local a, b = roblox.Vector3.new(1e9, 1e9, 1e9), roblox.Vector3.new(-1e9, -1e9, -1e9)
	for _, p in pieces(m) do a, b = a:Min(p.CFrame.Position - p.Size / 2), b:Max(p.CFrame.Position + p.Size / 2) end
	return CF.new((a + b) / 2), b - a
end)
roblox.implementMethod("MeshPart", "ApplyMesh", function(o, p) o:SetAttribute("Maillage", p:GetAttribute("Maillage")) end)
roblox.implementMethod("Humanoid", "GetState", function() return roblox.Enum.HumanoidStateType.Running end)
-- journal des sons joués : { heure, nom, volume, hauteur }
F.sons = {}
roblox.implementMethod("Sound", "Play", function(s)
	assert(s.Volume >= 0 and s.Volume <= 10 and s.PlaybackSpeed > 0.05 and s.PlaybackSpeed < 6 and s.TimePosition >= 0, "son impossible : " .. s.Name)
	table.insert(F.sons, { F.heure, s.Name, s.Volume, s.PlaybackSpeed })
end)
roblox.implementProperty("Attachment", "WorldPosition", function() return roblox.Vector3.zero end, function() end)
roblox.implementMethod("ParticleEmitter", "Emit", function() end)
roblox.implementMethod("Folder", "BulkMoveTo", function(_, liste, cadres)
	assert(#liste == #cadres, "BulkMoveTo : listes inégales")
	for i, p in liste do
		local c = cadres[i]
		assert(c.X == c.X and math.abs(c.X) + math.abs(c.Y) + math.abs(c.Z) < 1e5, "position impossible")
		p.CFrame = c
	end
end)
roblox.implementMethod("Folder", "GetServerTimeNow", function() return F.heure end)

---------------------------------------------------------------- lieux et services
local monde = roblox.Instance.new("Folder"); monde.Name = "Workspace"
local terrain = roblox.Instance.new("Part"); terrain.Name = "Terrain"; terrain.Parent = monde
local camera = roblox.Instance.new("Camera"); camera.Name = "CurrentCamera"; camera.Parent = monde
F.monde = monde
local gui = roblox.Instance.new("Folder"); gui.Name = "PlayerGui"
F.gui = gui
local hote = roblox.Instance.new("Folder")
gui.Parent = hote
local reserve = roblox.Instance.new("Folder")
F.reserve = reserve

-- joueur : attributs qui préviennent quand ils changent
function F.joueur(id)
	local a, s = {}, {}
	local j = { UserId = id, Name = "Joueur" .. id, Parent = monde, CharacterAdded = signal(), CharacterAppearanceLoaded = signal(), Character = nil }
	function j:SetAttribute(k, v)
		local avant = a[k]; a[k] = v
		if avant ~= v and s[k] then s[k]:Fire() end
	end
	function j:GetAttribute(k) return a[k] end
	function j:GetAttributeChangedSignal(k) s[k] = s[k] or signal(); return s[k] end
	function j:WaitForChild(n) return assert(n == "PlayerGui" and gui) end
	function j:FindFirstChild() end
	return j
end
F.moi = F.joueur(7)

local souris = { position = roblox.Vector2.new(640, 360) }
F.souris = souris
F.tweens = {}
F.services = {
	Players = { LocalPlayer = F.moi, PlayerAdded = signal(), PlayerRemoving = signal(), joueurs = { F.moi },
		GetPlayers = function(s) return s.joueurs end,
		GetPlayerByUserId = function(s, id) for _, j in s.joueurs do if j.UserId == id then return j end end end,
		GetPlayerFromCharacter = function() end, GetNameFromUserIdAsync = function(_, id) return "Joueur" .. id end },
	UserInputService = { TouchEnabled = require("@lune/process").env.TACTILE ~= nil, MouseEnabled = true, MouseIconEnabled = true, InputBegan = signal(), InputEnded = signal(), InputChanged = signal(), WindowFocusReleased = signal(), GetMouseLocation = function() return souris.position end },
	ProximityPromptService = { Enabled = true, PromptTriggered = signal() },
	GuiService = { ReducedMotionEnabled = false, TouchControlsEnabled = true, GetGuiInset = function() return roblox.Vector2.new(0, 58), roblox.Vector2.zero end },
	Lighting = roblox.Instance.new("Lighting"),
	StarterGui = { SetCore = function(s, _, v) s.chat = v end, GetCore = function(s) return s.chat end, SetCoreGuiEnabled = function() end },
	TextChatService = roblox.Instance.new("Folder"),
	ContentProvider = { PreloadAsync = function() end },
	SoundService = roblox.Instance.new("Folder"),
	DataStoreService = { GetDataStore = function() return { GetAsync = function() end, UpdateAsync = function() end } end,
		GetOrderedDataStore = function() return { SetAsync = function() end, GetSortedAsync = function() return { GetCurrentPage = function() return F.top or {} end } end } end },
	CollectionService = { AddTag = function() end, GetTagged = function() return {} end },
	MarketplaceService = { PromptGamePassPurchaseFinished = signal(), demandes = {}, possedes = {},
		PromptGamePassPurchase = function(s, j, id) table.insert(s.demandes, { "passe", j.UserId, id }) end, PromptProductPurchase = function(s, j, id) table.insert(s.demandes, { "lot", j.UserId, id }) end,
		UserOwnsGamePassAsync = function(s, _, id) return s.possedes[id] == true end, GetProductInfoAsync = function(_, id) return { PriceInRobux = id } end },
	PolicyService = { restreint = false, GetPolicyInfoForPlayerAsync = function(s) return { ArePaidRandomItemsRestricted = s.restreint } end },
	PhysicsService = { RegisterCollisionGroup = function() end, CollisionGroupSetCollidable = function() end },
	TweenService = { Create = function(_, o, info, props)
		for k in props do local _ = o[k] end -- la propriété existe ?
		return { Completed = signal(), Play = function()
			planifier(info[1] or 0, function() if o.Parent then for k, v in props do o[k] = v end end end)
		end }
	end },
	AssetService = {
		ouverts = 0, -- comme Roblox : 8 maillages modifiables à la fois, pas plus
		CreateEditableMesh = function(s)
			if F.maillagesRefuses or s.ouverts >= 8 then return nil end
			s.ouverts += 1
			local m = { v = {}, c = {}, t = {}, tc = {} }
			function m:Destroy() assert(not m.mort, "détruit deux fois") m.mort = true s.ouverts -= 1 end
			function m:AddVertex(v) assert(#m.v < 60000, "trop de sommets") table.insert(m.v, v) return #m.v end
			function m:AddColor(c, a) assert(a == 1) table.insert(m.c, c) return #m.c end
			function m:AddTriangle(a, b, c)
				assert(m.v[a] and m.v[b] and m.v[c] and a ~= b and b ~= c and a ~= c, "triangle faux")
				assert(#m.t < 20000, "trop de triangles")
				table.insert(m.t, { a, b, c })
				return #m.t
			end
			m.n, m.tn = {}, {}
			function m:AddNormal(n) assert(math.abs(n.Magnitude - 1) < 1e-3, "normale fausse") assert(#m.n < 20000, "trop de normales") table.insert(m.n, n) return #m.n end
			function m:SetFaceNormals(f, l) assert(m.t[f] and #l == 3 and m.n[l[1]] and m.n[l[2]] and m.n[l[3]], "normales fausses") m.tn[f] = l end
			function m:SetFaceColors(f, l) assert(m.t[f] and #l == 3 and m.c[l[1]] and m.c[l[2]] and m.c[l[3]], "couleurs fausses") m.tc[f] = l end
			return m
		end,
		CreateDataModelContentAsync = function(_, contenu)
			if F.sansFiger then error("méthode absente") end
			assert(not contenu.objet.mort)
			return roblox.Enum.CreateContentResult.Success, { objet = contenu.objet, fige = true }
		end,
		CreateEditableMeshAsync = function(_, contenu, options)
			assert(options.FixedSize and not contenu.objet.mort)
			return { copie = contenu.objet }
		end,
		CreateMeshPartAsync = function(_, contenu)
			local o = contenu.objet.copie or contenu.objet
			assert(contenu.fige or contenu.objet.copie, "maillage modifiable gardé en mémoire")
			table.insert(F.maillages, o)
			local p = roblox.Instance.new("MeshPart")
			p:SetAttribute("Maillage", #F.maillages)
			return p
		end,
	},
	RunService = { studio = true, IsStudio = function(s) return s.studio end, rendu = {}, BindToRenderStep = function(s, nom, _, f) s.rendu[nom] = f end, UnbindFromRenderStep = function(s, nom) s.rendu[nom] = nil end, PreSimulation = signal(), Heartbeat = signal(), RenderStepped = signal() },
}

-- ReplicatedStorage : les modules d'un côté, les vrais objets de l'autre
local cache = {}
F.cache = cache
local function dossier(chemin)
	return setmetatable({}, { __index = function(_, k)
		if k == "WaitForChild" then return function(_, n) return dossier(chemin .. "/" .. n) end end
		if k == "Parent" then return dossier((chemin:gsub("/[^/]+$", ""))) end
		if k == "chemin" then return chemin end
		return dossier(chemin .. "/" .. k)
	end })
end
F.dossier = dossier
F.evenements = {}
F.services.ReplicatedStorage = setmetatable({}, { __index = function(_, k)
	if k == "WaitForChild" then return function(_, n) return if n == "Evenements" then F.evenements elseif n == "Modeles" then F.modeles else dossier("RS/" .. n) end end
	return function(_, ...) return reserve[k](reserve, ...) end
end })
-- serveur <-> joueur : les vrais appels passent par ici
for nom in require("@lune/serde").decode("json", fs.readFile("default.project.json")).tree.ReplicatedStorage.Evenements do
	if nom:sub(1, 1) ~= "$" then
		local serveur, client = signal(), signal()
		F.evenements[nom] = {
			OnServerEvent = serveur, OnClientEvent = client,
			FireServer = function(_, ...) tache.delay(0.05, function(...) serveur:Fire(F.moi, ...) end, ...) end,
			FireAllClients = function(_, ...) tache.delay(0.05, function(...) client:Fire(...) end, ...) end,
		}
	end
end

-- les données des modèles sculptés
F.maillages = {}
F.modeles = roblox.Instance.new("Folder"); F.modeles.Name = "Modeles"; F.modeles.Parent = reserve
if fs.isDir("src/modeles") then
	for _, f in fs.readDir("src/modeles") do
		local v = roblox.Instance.new("StringValue"); v.Name = f:gsub("%.txt$", ""); v.Value = fs.readFile("src/modeles/" .. f); v.Parent = F.modeles
	end
end

local env
local sources = {} -- lus d'avance : lire un fichier met la tâche en attente
for _, d in { "src/partage", "src/client", "src/serveur" } do
	for _, f in fs.readDir(d) do sources[d .. "/" .. f] = fs.readFile(d .. "/" .. f) end
end
function F.source(chemin)
	return (assert(sources[chemin], chemin):gsub("[%w_]+%.AbsoluteSize", "TAILLE_ECRAN"):gsub("camera%.ViewportSize", "TAILLE_ECRAN"):gsub("%.Parent = ReplicatedStorage", ".Parent = RESERVE"):gsub("workspace%.Terrain", "TERRAIN"):gsub("workspace%.CurrentCamera", "CAMERA"):gsub("%.Parent = joueur\n", ".Parent = RESERVE\n"))
end
local function charger(d)
	local c = if type(d) == "string" then d else d.chemin:gsub("^RS/Partage", "src/partage")
	if cache[c] == nil then
		local avant = env.script
		env.script = dossier(c)
		cache[c] = luau.load(F.source(c .. ".luau"), { debugName = c, environment = env })()
		env.script = avant
	end
	return cache[c]
end
F.charger = charger
env = {
	game = { GetService = function(_, n) return assert(F.services[n], n) end, BindToClose = function() end },
	workspace = monde, require = charger, task = tache, warn = function(...) print("ALERTE", ...) end, print = print,
	os = { clock = function() return F.heure end },
	math = setmetatable({ random = function(a, b) if b then return math.random(a, b) elseif a then return math.random(a) end return math.random() end }, { __index = math }),
	Random = { new = function(g)
		local s = g or math.random(1, 1e6)
		return { NextNumber = function() s = (s * 1103515245 + 12345) % 2147483648 return s / 2147483648 end }
	end },
	TweenInfo = { new = function(...) return { ... } end },
	Instance = roblox.Instance, Enum = roblox.Enum, RESERVE = reserve, TERRAIN = terrain, CAMERA = camera,
	Content = { fromObject = function(o) return { objet = o } end }, buffer = buffer,
	TAILLE_ECRAN = roblox.Vector2.new(tonumber(require("@lune/process").env.LARGEUR) or 1280, tonumber(require("@lune/process").env.HAUTEUR) or 720), -- propriété calculée par le moteur, absente ici
}
for _, n in { "CFrame", "Color3", "Vector2", "Vector3", "UDim", "UDim2", "NumberSequence", "NumberSequenceKeypoint", "NumberRange", "ColorSequence", "ColorSequenceKeypoint", "PhysicalProperties" } do
	env[n] = roblox[n]
end
F.env = env

-- Lance un script (pas un module) comme Roblox.
function F.lancer(chemin)
	env.script = dossier((chemin:gsub("%.%w+%.luau$", "")))
	local f = luau.load(F.source(chemin), { debugName = chemin, environment = env })
	tache.spawn(f)
end

-- Rubans (Trail) : on garde le chemin de leurs deux attaches, comme Roblox.
local rubans, neuf = {}, roblox.Instance.new
env.Instance = { new = function(c, ...) local o = neuf(c, ...); if c == "Trail" then table.insert(rubans, { o = o, k = {} }) end return o end }
local function lieu(a) local p = a and a.Parent; return if p and p:IsA("BasePart") then (p.CFrame * a.CFrame).Position else nil end
function F.tracer()
	for i = #rubans, 1, -1 do
		local r = rubans[i]; local o = r.o
		local vivant, dedans = pcall(o.IsDescendantOf, o, monde)
		if not vivant then table.remove(rubans, i) continue end
		if not dedans then continue end
		local a, b = lieu(o.Attachment0), lieu(o.Attachment1)
		if a and b and o.Enabled then table.insert(r.k, { t = F.heure, a = a, b = b }) end
		while r.k[1] and F.heure - r.k[1].t > o.Lifetime do table.remove(r.k, 1) end
	end
end
function F.traces()
	local l = {}
	for _, r in rubans do
		if #r.k < 2 or not pcall(function() return r.o.Parent.Parent.Name end) then continue end
		local o, p = r.o, {}
		local function sur(q, u) for i = 2, #q do if u <= q[i].Time then local v = (u - q[i - 1].Time) / math.max(1e-6, q[i].Time - q[i - 1].Time); return q[i - 1].Value, q[i].Value, v end end return q[#q].Value, q[#q].Value, 0 end
		for _, k in r.k do
			local u = math.clamp((F.heure - k.t) / o.Lifetime, 0, 1); local m = (k.a + k.b) / 2
			local t1, t2, tv = sur(o.Transparency.Keypoints, u); local w1, w2, wv = sur(o.WidthScale.Keypoints, u); local c1, c2, cv = sur(o.Color.Keypoints, u)
			table.insert(p, { m.X, m.Y, m.Z, (k.a - k.b).Magnitude / 2 * (w1 + (w2 - w1) * wv), 1 - (t1 + (t2 - t1) * tv), c1.R + (c2.R - c1.R) * cv, c1.G + (c2.G - c1.G) * cv, c1.B + (c2.B - c1.B) * cv })
		end
		table.insert(l, p)
	end
	return l
end

F.pas = PAS
-- Fait passer le temps, image par image.
function F.avancer(duree, chaque)
	local fin = F.heure + duree
	local R = F.services.RunService
	while F.heure < fin - 1e-6 do
		F.heure += PAS
		table.sort(file, function(a, b) return if a.t ~= b.t then a.t < b.t else a.n < b.n end)
		local garde = 0
		while file[1] and file[1].t <= F.heure do
			local q = table.remove(file, 1)
			q.f(table.unpack(q.args, 1, q.args.n))
			garde += 1
			assert(garde < 20000, "boucle sans fin")
			table.sort(file, function(a, b) return if a.t ~= b.t then a.t < b.t else a.n < b.n end)
		end
		R.PreSimulation:Fire(PAS)
		R.Heartbeat:Fire(PAS)
		for _, f in R.rendu do f(PAS) end
		R.RenderStepped:Fire(PAS)
		F.tracer()
		if chaque and chaque() then return true end
	end
	return false
end

---------------------------------------------------------------- copies pour les aperçus
local function c3(c) return { c.R, c.G, c.B } end
local function efface(p) -- LocalTransparencyModifier n'a pas de valeur par défaut dans Lune
	local ok, v = pcall(function() return p.LocalTransparencyModifier end)
	return ok and v == 1
end
function F.scene(racine, liste)
	liste = liste or {}
	for _, p in racine:GetDescendants() do
		if p:IsA("BasePart") and p ~= terrain and not efface(p) then
			local m = p:FindFirstChildOfClass("SpecialMesh")
			table.insert(liste, { cf = { p.CFrame:GetComponents() }, s = { p.Size.X, p.Size.Y, p.Size.Z }, c = if p.Material.Name == "Neon" then { p.Color.R / 0.7, p.Color.G / 0.7, p.Color.B / 0.7 } else c3(p.Color), t = p.Transparency, f = if m then m.MeshType.Name elseif p:IsA("Part") then p.Shape.Name else "Block", n = p.Material.Name == "Neon", k = p:GetAttribute("Maillage") })
		end
	end
	return liste
end
-- Particules et lampes à cet instant : chaque source est simulée d'un coup, avec des âges au hasard.
function F.effets(racine)
	local grains, lampes = {}, {}
	local function ou(o)
		local q, cf = o.Parent, CF.new()
		if q:IsA("Attachment") then cf, q = q.CFrame, q.Parent end
		return if q and q:IsA("BasePart") then q.CFrame * cf else nil, if q and o.Parent == q then q.Size else roblox.Vector3.zero
	end
	local function suite(k, u) return k[1].Value + (k[#k].Value - k[1].Value) * u end
	for _, o in racine:GetDescendants() do
		if o:IsA("PointLight") and o.Brightness > 0.05 then
			local cf = ou(o); if cf then table.insert(lampes, { p = { cf.X, cf.Y, cf.Z }, c = c3(o.Color), r = o.Range, b = o.Brightness }) end
		elseif o:IsA("ParticleEmitter") and o.Enabled then
			local cf, taille = ou(o)
			if not cf or (cf.Position - camera.CFrame.Position).Magnitude > 260 then continue end
			local vie = (o.Lifetime.Min + o.Lifetime.Max) / 2
			local tr = o.Transparency.Keypoints
			for _ = 1, math.min(90, math.max(1, math.floor(o.Rate * vie + 0.5))) do
				local u = math.random(); local t = u * vie
				local v = o.Speed.Min + math.random() * (o.Speed.Max - o.Speed.Min)
				local a, b = math.rad(o.SpreadAngle.X) * (math.random() * 2 - 1), math.rad(o.SpreadAngle.Y) * (math.random() * 2 - 1)
				local d = (cf * CF.Angles(a, b, 0)).LookVector
				local frein = o.Drag; local chemin = if frein > 0 then (1 - math.exp(-frein * t)) / frein else t
				local p = cf * roblox.Vector3.new((math.random() - 0.5) * taille.X, (math.random() - 0.5) * taille.Y, (math.random() - 0.5) * taille.Z) + d * v * chemin + o.Acceleration * t * t / 2
				local alpha = 1
				for i = 2, #tr do if u >= tr[i - 1].Time and u <= tr[i].Time then alpha = tr[i - 1].Value + (tr[i].Value - tr[i - 1].Value) * (u - tr[i - 1].Time) / math.max(1e-6, tr[i].Time - tr[i - 1].Time) end end
				table.insert(grains, { p = { p.X, p.Y, p.Z }, s = suite(o.Size.Keypoints, u), c = c3(o.Color.Keypoints[1].Value:Lerp(o.Color.Keypoints[#o.Color.Keypoints].Value, u)), a = 1 - alpha, f = o.Texture:match("(%w+)_main") or "sparkles", l = o.LightEmission, plat = o.Orientation == roblox.Enum.ParticleOrientation.VelocityPerpendicular or nil })
			end
		end
	end
	return grains, lampes
end
function F.vue()
	local cf = camera.CFrame
	local but = cf * CF.new(0, 0, -10)
	local grains, lampes = F.effets(monde)
	return { cam = { cf.X, cf.Y, cf.Z }, cible = { but.X, but.Y, but.Z }, champ = camera.FieldOfView, grains = grains, lampes = lampes, rubans = F.traces() }
end
function F.arbre(o)
	local t = { classe = o.ClassName, nom = o.Name, enfants = {} }
	local function v2(u) return { u.X.Scale, u.X.Offset, u.Y.Scale, u.Y.Offset } end
	local function seq(q) local r = {} for _, k in q.Keypoints do table.insert(r, { k.Time, c3(k.Value) }) end return r end
	if o:IsA("ScreenGui") then t.actif, t.ordre, t.plein = o.Enabled, o.DisplayOrder, o.IgnoreGuiInset end
	if o:IsA("GuiObject") then
		t.p, t.s, t.a, t.r, t.v, t.z = v2(o.Position), v2(o.Size), { o.AnchorPoint.X, o.AnchorPoint.Y }, o.Rotation, o.Visible, o.ZIndex
		t.fond, t.ft, t.coupe = c3(o.BackgroundColor3), o.BackgroundTransparency, o.ClipsDescendants or nil
		if not t.v then return t end
	end
	if o:IsA("TextLabel") or o:IsA("TextButton") then t.texte, t.c, t.tt, t.x, t.w = o.Text, c3(o.TextColor3), o.TextTransparency, o.TextXAlignment.Name, o.TextWrapped end
	if o:IsA("UIStroke") then t.e, t.c, t.tr = o.Thickness, c3(o.Color), o.Transparency end
	if o:IsA("UICorner") then t.rayon = { o.CornerRadius.Scale, o.CornerRadius.Offset } end
	if o:IsA("UIGradient") then t.couleurs, t.tour, t.actif = seq(o.Color), o.Rotation, o.Enabled; t.voile = {}; for _, k in o.Transparency.Keypoints do table.insert(t.voile, { k.Time, k.Value }) end end
	if o:IsA("UIScale") then t.echelle = o.Scale end
	if o:IsA("ScrollingFrame") then t.defile = { o.CanvasPosition.X, o.CanvasPosition.Y }; t.barre = { v2(o.CanvasSize), o.ScrollBarThickness } end
	if o:IsA("ViewportFrame") then
		t.pieces = F.scene(o)
		local k = o:FindFirstChildOfClass("Camera")
		t.camera = { cf = { k.CFrame:GetComponents() }, champ = k.FieldOfView }
		return t
	end
	for _, e in o:GetChildren() do table.insert(t.enfants, F.arbre(e)) end
	return t
end

return F
