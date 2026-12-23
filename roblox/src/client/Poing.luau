-- Joue les coups de poing (données CC0 dans Partage/Poses) directement sur les articulations R15.
-- Aucune animation à importer sur Roblox : pas de problème de permission.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Poses = require(ReplicatedStorage:WaitForChild("Partage").Poses)

local Poing = {}

type Lecture = {
	articulations: { [string]: any }, clip: any, hanche: number,
	phase: string, t: number, poids: number, charge: number,
	vitesse: number, gel: number, contactFait: boolean, auContact: (() -> ())?,
}
local lectures: { [Model]: Lecture } = {}

-- Images préparées une seule fois : { bassin = Vector3, [articulation] = CFrame }
local clips = {}
for nom, c in Poses.clips do
	local images = {}
	for _, brut in c.images do
		local image = { bassin = Vector3.new(brut[1], brut[2], brut[3]) }
		for i, articulation in Poses.articulations do
			local o = 3 + (i - 1) * 4
			image[articulation] = CFrame.new(0, 0, 0, brut[o + 1], brut[o + 2], brut[o + 3], brut[o + 4])
		end
		table.insert(images, image)
	end
	clips[nom] = { images = images, main = c.main, arme = c.arme, contact = c.contact, duree = (#images - 1) / Poses.imagesParSeconde }
end

-- Motor6D (classique) ou AnimationConstraint (nouvelles articulations Roblox) : les deux ont Transform.
local function trouverArticulations(personnage: Model)
	local r = {}
	for _, o in personnage:GetDescendants() do
		if (o:IsA("Motor6D") or o:IsA("AnimationConstraint")) and table.find(Poses.articulations, o.Name) then
			r[o.Name] = o
		end
	end
	return r
end

local function commencer(personnage: Model, nomClip: string): Lecture?
	local humanoide = personnage:FindFirstChildOfClass("Humanoid")
	if not humanoide then
		return nil
	end
	local ancien = lectures[personnage]
	local clip = clips[nomClip]
	local l: Lecture = {
		articulations = trouverArticulations(personnage),
		clip = clip,
		hanche = math.max(humanoide.HipHeight, 1),
		phase = "charge",
		t = 0,
		poids = if ancien then ancien.poids else 0,
		charge = 0,
		vitesse = 1,
		gel = 0,
		contactFait = false,
		auContact = nil,
	}
	lectures[personnage] = l
	return l
end

function Poing.charger(personnage: Model, nomClip: string)
	commencer(personnage, nomClip)
end

function Poing.reglerCharge(personnage: Model, charge: number)
	local l = lectures[personnage]
	if l and l.phase == "charge" then
		l.charge = charge
	end
end

-- Lance le coup. Le poing touche après "delai" secondes, puis auContact est appelé.
function Poing.frapper(personnage: Model, nomClip: string, charge: number, delai: number, auContact: () -> ())
	local l: Lecture? = lectures[personnage]
	if not l or l.phase ~= "charge" then
		l = commencer(personnage, nomClip)
	end
	if not l then
		task.delay(delai, auContact)
		return
	end
	l.phase = "frappe"
	l.t = l.clip.arme
	l.charge = charge
	l.vitesse = (l.clip.contact - l.clip.arme) / math.max(delai, 0.03)
	l.auContact = auContact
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

local function pose(l: Lecture, nom: string): CFrame
	local images = l.clip.images
	local x = math.clamp(l.t * Poses.imagesParSeconde, 0, #images - 1)
	local i = math.floor(x)
	local a, b = images[i + 1], images[math.min(i + 2, #images)]
	local cf = a[nom]:Lerp(b[nom], x - i)
	if nom == "Root" then
		cf = CFrame.new(a.bassin:Lerp(b.bassin, x - i) * l.hanche) * cf
	end
	-- On exagère l'armé selon la charge : torsion du buste et coude tiré en arrière.
	local elan = l.charge
	if l.phase == "frappe" then
		elan *= math.clamp(1 - (l.t - l.clip.arme) / (l.clip.contact - l.clip.arme), 0, 1)
	elseif l.phase == "sortie" then
		elan = 0
	end
	if elan > 0 then
		local sens = if l.clip.main == "Right" then -1 else 1
		local tremble = if l.phase == "charge" and l.charge > 0.8 then math.sin(os.clock() * 70) * 0.03 else 0
		if nom == "Waist" then
			cf = CFrame.Angles(0, sens * 0.75 * elan + tremble, 0) * cf
		elseif nom == "Neck" then
			cf = CFrame.Angles(0, -sens * 0.7 * elan, 0) * cf
		elseif nom == l.clip.main .. "Shoulder" then
			cf = CFrame.Angles(-0.7 * elan + tremble, 0, 0) * cf
		end
	end
	return cf
end

-- PreSimulation passe après les animations normales : on écrit par-dessus.
RunService.PreSimulation:Connect(function(dt)
	for personnage, l in lectures do
		if not personnage.Parent then
			lectures[personnage] = nil
			continue
		end
		if l.gel > 0 then
			l.gel -= dt
		elseif l.phase == "charge" then
			l.t = math.min(l.t + dt, l.clip.arme)
		elseif l.phase == "frappe" then
			l.t += dt * l.vitesse
			if l.t >= l.clip.contact and not l.contactFait then
				l.contactFait = true
				l.t = l.clip.contact
				l.vitesse = 1
				if l.auContact then
					task.spawn(l.auContact)
				end
			end
			if l.t >= l.clip.duree - 0.15 then
				l.phase = "sortie"
			end
		end
		l.poids = math.clamp(l.poids + (if l.phase == "sortie" then -dt * 6 else dt * 14), 0, 1)
		if l.phase == "sortie" and l.poids <= 0 then
			lectures[personnage] = nil
			continue
		end
		for nom, articulation in l.articulations do
			articulation.Transform = articulation.Transform:Lerp(pose(l, nom), l.poids)
		end
	end
end)

-- Position du poing qui frappe.
function Poing.positionMain(personnage: Model, nomClip: string): Vector3?
	local main = personnage:FindFirstChild(clips[nomClip].main .. "Hand")
	return main and main:IsA("BasePart") and main.Position or nil
end

return Poing
