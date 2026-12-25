-- Joue les attaques (données dans Partage/Attaques) directement sur les articulations R15.
-- Aucune animation à importer sur Roblox : pas de problème de permission.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Attaques = require(ReplicatedStorage:WaitForChild("Partage").Attaques)
local Gestes = require(script.Parent.Gestes)

local Poing = {}

local FONDU = { charge = 0.24, frappe = 0.16, sortie = 0.12 } -- secondes pour passer d'une pose à l'autre
local DUREE_SORTIE = 0.34

type Lecture = {
	articulations: { [string]: any }, clip: any, echelle: number,
	phase: string, t: number, poids: number, charge: number, gel: number,
	avant: { [string]: CFrame }, depuis: number, dernieres: { [string]: CFrame },
	vitesse: number, touche: number, auTouche: ((number) -> ())?, auContact: (() -> ())?,
}
local lectures: { [Model]: Lecture } = {}

-- Images préparées une seule fois : { bassin = Vector3 (studs), [articulation] = CFrame }
local clips = {}
for nom, a in Attaques.attaques do
	local images = {}
	for _, brut in a.images do
		local image: any = { bassin = Vector3.new(brut[1], brut[2], brut[3]) }
		for i, articulation in Attaques.articulations do
			local o = 3 + (i - 1) * 4
			image[articulation] = CFrame.new(0, 0, 0, brut[o + 1], brut[o + 2], brut[o + 3], brut[o + 4])
		end
		table.insert(images, image)
	end
	clips[nom] = { images = images, main = a.main, touches = a.touches, duree = a.duree, ips = Attaques.ips, membre = a.main .. "Hand" }
end
-- Coups d'entraînement (Gestes) : on garde la fin du mouvement, de l'armé au retour en garde. debut et contact en images.
Poing.ENTRAINEMENT = { "PoingD", "PoingG", "PiedD", "PoingG", "PoingD", "PiedG" }
for nom, d in { PoingD = { 8, 16, "RightHand" }, PoingG = { 8, 14, "LeftHand" }, PiedD = { 6, 14, "RightFoot" }, PiedG = { 6, 14, "LeftFoot" } } do
	local c = Gestes.clip(nom)
	clips[nom] = { images = table.move(c.images, d[1] + 1, c.n, 1, {}), main = if nom:sub(-1) == "D" then "Right" else "Left", touches = { (d[2] - d[1]) / Gestes.ips }, duree = (c.n - 1 - d[1]) / Gestes.ips, ips = Gestes.ips, membre = d[3] }
end

-- Taille du personnage par rapport au R15 standard (hanches à 2 studs).
function Poing.echelle(personnage: Model): number
	local h = personnage:FindFirstChildOfClass("Humanoid")
	return if h then math.clamp(h.HipHeight / 2, 0.7, 1.4) else 1
end

-- Motor6D (classique) ou AnimationConstraint (nouvelles articulations Roblox) : les deux ont Transform.
local function trouverArticulations(personnage: Model)
	local r = {}
	for _, o in personnage:GetDescendants() do
		if (o:IsA("Motor6D") or o:IsA("AnimationConstraint")) and table.find(Attaques.articulations, o.Name) then
			r[o.Name] = o
		end
	end
	return r
end

local function commencer(personnage: Model, nom: string, phase: string): Lecture?
	if not personnage:FindFirstChildOfClass("Humanoid") then
		return nil
	end
	local ancien = lectures[personnage]
	local l: Lecture = {
		articulations = trouverArticulations(personnage),
		clip = clips[nom],
		echelle = Poing.echelle(personnage),
		phase = phase,
		t = 0,
		poids = if ancien then ancien.poids else 0,
		charge = 0,
		gel = 0,
		avant = if ancien then ancien.dernieres else {},
		depuis = 0,
		dernieres = {},
		vitesse = 1,
		touche = 1,
		auTouche = nil,
		auContact = nil,
	}
	lectures[personnage] = l
	return l
end

function Poing.charger(personnage: Model)
	commencer(personnage, "Charge", "charge")
end

function Poing.reglerCharge(personnage: Model, charge: number)
	local l = lectures[personnage]
	if l and l.phase == "charge" then
		l.charge = charge
	end
end

-- Lance une attaque. auTouche(i) à chaque coup intermédiaire, auContact au coup décisif.
-- vitesse : ralenti du mouvement jusqu'au contact (1 = vitesse réelle).
function Poing.frapper(personnage: Model, nom: string, auTouche: (number) -> (), auContact: () -> (), vitesse: number?)
	local l = commencer(personnage, nom, "frappe")
	if l then
		l.auTouche, l.auContact, l.vitesse = auTouche, auContact, vitesse or 1
	else
		task.delay(clips[nom].touches[#clips[nom].touches], auContact)
	end
end

-- Arrêt sur image, comme dans un anime.
function Poing.figer(personnage: Model, duree: number)
	local l = lectures[personnage]
	if l then
		l.gel = duree
	end
end

function Poing.arreter(personnage: Model)
	local l = lectures[personnage]
	if l then
		l.phase = "sortie"
	end
end

-- Les articulations R15 d'un personnage, par nom.
Poing.articulations = trouverArticulations

function Poing.actif(personnage: Model): boolean
	return lectures[personnage] ~= nil
end

-- Où en est l'attaque, en secondes (nil quand elle est finie). La caméra suit cette horloge.
function Poing.temps(personnage: Model): number?
	local l = lectures[personnage]
	return l and l.t
end

local function pose(l: Lecture, nom: string): CFrame
	local images = l.clip.images
	local x = math.clamp(l.t * l.clip.ips, 0, #images - 1)
	local i = math.floor(x)
	local a, b = images[i + 1], images[math.min(i + 2, #images)]
	local cf = a[nom]:Lerp(b[nom], x - i)
	if nom == "Root" then
		cf = CFrame.new(a.bassin:Lerp(b.bassin, x - i) * l.echelle) * cf
		if l.phase == "charge" then -- il respire et se tasse sur ses appuis à mesure que la force monte
			cf = CFrame.new(0, (math.sin(os.clock() * 3.2) * 0.03 - 0.12 * l.charge) * l.echelle, 0) * cf
		end
	elseif nom == "Waist" and l.phase == "charge" then
		cf *= CFrame.Angles(math.sin(os.clock() * 3.2 + 0.6) * 0.02, -0.1 * l.charge + (if l.charge > 0.8 then math.sin(os.clock() * 20) * 0.012 else 0), 0) -- et tremble à pleine charge
	end
	return cf
end

-- Avance l'horloge et déclenche les touches franchies.
local function avancer(l: Lecture, dt: number)
	if l.gel > 0 then
		l.gel -= dt
		return
	end
	l.t += dt * (if l.phase == "frappe" and l.touche <= #l.clip.touches then l.vitesse else math.min(1, 0.35 + l.vitesse * 0.65)) -- après le contact, le geste finit sans accélérer d'un coup
	if l.phase ~= "frappe" then
		return
	end
	local touches = l.clip.touches
	while l.touche <= #touches and l.t >= touches[l.touche] do
		local i = l.touche
		l.touche += 1
		if i < #touches then
			if l.auTouche then
				task.spawn(l.auTouche, i)
			end
		else
			l.t = touches[i] -- pile sur l'image du contact
			if l.auContact then
				task.spawn(l.auContact)
			end
		end
	end
	if l.t >= l.clip.duree - DUREE_SORTIE and l.touche > #touches then
		l.phase = "sortie"
	end
end

-- PreSimulation passe après les animations normales : on écrit par-dessus.
RunService.PreSimulation:Connect(function(dt)
	for personnage, l in lectures do
		if not personnage.Parent then
			lectures[personnage] = nil
			continue
		end
		avancer(l, dt)
		if lectures[personnage] ~= l then
			continue -- une touche a lancé autre chose
		end
		l.depuis += dt
		l.poids = math.clamp(l.poids + (if l.phase == "sortie" then -dt / DUREE_SORTIE else dt * 14), 0, 1)
		if l.phase == "sortie" and l.poids <= 0 then
			lectures[personnage] = nil
			continue
		end
		local fondu = math.min(l.depuis / FONDU[l.phase], 1)
		fondu = fondu * fondu * (3 - 2 * fondu)
		for nom, articulation in l.articulations do
			local cf = pose(l, nom)
			if fondu < 1 and l.avant[nom] then
				cf = l.avant[nom]:Lerp(cf, fondu)
			end
			l.dernieres[nom] = cf
			if l.gel > 0 and l.phase == "frappe" and nom == "Root" then -- arrêt sur image : le corps encaisse à peine
				local h, f = os.clock() * 12, math.min(1, l.gel * 7)
				cf = CFrame.new(math.noise(h, 1.5) * 0.06 * f, math.noise(h, 8.5) * 0.04 * f, 0) * cf
			end
			articulation.Transform = articulation.Transform:Lerp(cf, l.poids)
		end
	end
end)

-- La main (ou le pied) qui frappe.
function Poing.main(personnage: Model, nom: string): BasePart?
	local main = personnage:FindFirstChild(clips[nom].membre)
	return if main and main:IsA("BasePart") then main else nil
end

-- La main la plus proche du mur (les rafales alternent gauche et droite).
function Poing.mainAvancee(personnage: Model, base: CFrame): BasePart?
	local meilleure, z = nil, math.huge
	for _, nom in { "RightHand", "LeftHand" } do
		local main = personnage:FindFirstChild(nom)
		if main and main:IsA("BasePart") then
			local d = base:PointToObjectSpace(main.Position).Z
			if d < z then
				meilleure, z = main, d
			end
		end
	end
	return meilleure
end

return Poing
