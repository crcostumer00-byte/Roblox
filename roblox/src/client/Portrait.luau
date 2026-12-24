-- Vignettes 3D : une créature ou un poing ganté dans un cadre d'interface.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Creatures = require(Partage.Creatures)
local Bestiaire = require(script.Parent.Bestiaire)
local EffetsGants = require(script.Parent.EffetsGants)
local Gants = require(script.Parent.Gants)
local creer = require(script.Parent.Interface).creer

local Portrait = {}

local function vitrine(props, parent): (ViewportFrame, Camera)
	props.BackgroundTransparency = 1
	props.Ambient = Color3.fromRGB(190, 176, 196)
	props.LightColor = Color3.fromRGB(255, 244, 230)
	props.LightDirection = Vector3.new(-0.6, -1, 0.8)
	local v = creer("ViewportFrame", props, parent)
	local camera = creer("Camera", { FieldOfView = 30 }, v)
	v.CurrentCamera = camera
	return v, camera
end

-- silhouette : créature jamais attrapée, toute noire.
function Portrait.creature(c: Creatures.Creature, props, parent: Instance, silhouette: boolean?): ViewportFrame
	local v, camera = vitrine(props, parent)
	local function dessiner()
		local pieces, places = Bestiaire.construire({ id = c.id, taille = 1, teinte = c.teinte }, CFrame.identity, v)
		if silhouette then
			for _, p in pieces do
				p.Color = Color3.fromRGB(16, 12, 22)
				p.Material = Enum.Material.Neon -- sans ombre
			end
		end
		local haut, large = Bestiaire.mesure(places, pieces)
		local geant = Bestiaire.geant(c.id)
		local r = if geant then math.max(haut * 0.5, large * 0.68) else math.max(haut * 0.56, large * 0.8)
		local centre = Vector3.new(0, haut * (if geant then 0.56 else 0.5), 0)
		camera.CFrame = CFrame.lookAt(centre + Vector3.new(-0.62, if geant then 0.05 else 0.32, -1).Unit * r * 4.1, centre)
	end
	-- un monstre encore à la sculpture se dessine dès qu'il est prêt, si la vignette existe toujours
	if Bestiaire.pret(c.id, function()
		if v.Parent then
			dessiner()
		end
	end) then
		dessiner()
	end
	return v
end

-- actif() : vrai quand la vignette est à l'écran, pour ne pas animer le reste.
function Portrait.gant(g, props, parent: Instance, actif: () -> boolean): ViewportFrame
	local v, camera = vitrine(props, parent)
	local function peau(taille: Vector3): Part
		return creer("Part", { Color = Color3.fromRGB(240, 180, 138), Material = Enum.Material.SmoothPlastic, Anchored = true, Size = taille }, v)
	end
	local main, bras = peau(Vector3.new(1, 0.3, 1)), peau(Vector3.new(1, 1.052, 1))
	main.CFrame = CFrame.Angles(math.pi, 0, 0) -- le poing vers le haut
	bras.CFrame = main.CFrame * CFrame.new(0, 0.676, 0)
	local function monter()
		for _, p in v:GetChildren() do
			if p.Name == "PieceGant" then
				p:Destroy()
			end
		end
		local pieces = Gants.construire(g, main, bras, v, function(p, membre, decalage)
			p.Anchored = true
			p.CFrame = membre.CFrame * decalage
		end, monter)
		EffetsGants.animer(pieces, actif)
	end
	monter()
	camera.CFrame = CFrame.lookAt(Vector3.new(4.55, 1.9, 2.55), Vector3.new(0, -0.28, 0))
	return v
end

return Portrait
