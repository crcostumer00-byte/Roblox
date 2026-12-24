-- Vie du décor, côté joueur : pétales qui tombent, contours masqués au loin (pour la fluidité).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NB_PETALES = 70
local RAYON = 55
local DISTANCE_CONTOURS = 130

local Decor = {}

-- importes : les modèles importés se chargent sur cet appareil.
local function petales(importes: boolean)
	local modeles = importes and ReplicatedStorage:FindFirstChild("Modeles")
	local fx = modeles and modeles:FindFirstChild("Fx_Petale")
	local modele = fx and fx:FindFirstChildWhichIsA("BasePart")
	local dossier = Instance.new("Folder")
	dossier.Name = "Petales"
	local pieces, positions, etats = {}, {}, {}
	local centre = workspace.CurrentCamera.CFrame.Position
	for i = 1, NB_PETALES do
		local p: BasePart
		if modele then
			p = modele:Clone()
			p.Size = modele.Size * 1.6
		else
			p = Instance.new("Part")
			p.Size = Vector3.new(0.45, 0.05, 0.35)
			p.Color = Color3.fromRGB(240, 150, 190)
			p.Material = Enum.Material.SmoothPlastic
		end
		p.Anchored = true
		p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
		p.Parent = dossier
		pieces[i] = p
		etats[i] = {
			pos = centre + Vector3.new((math.random() - 0.5) * 2 * RAYON, math.random() * 40 - 10, (math.random() - 0.5) * 2 * RAYON),
			chute = 1.6 + math.random() * 1.8,
			phase = math.random() * 6.28,
			tour = 0.6 + math.random() * 1.6,
		}
	end
	dossier.Parent = workspace
	local t = 0
	RunService.Heartbeat:Connect(function(dt)
		t += dt
		local c = workspace.CurrentCamera.CFrame.Position
		for i, e in etats do
			local balance = math.sin(t * e.tour + e.phase)
			local x = e.pos.X + (1.4 + balance * 1.5) * dt
			local y = e.pos.Y - e.chute * dt
			local z = e.pos.Z + math.cos(t * e.tour * 0.7 + e.phase) * dt
			-- sorti de la zone autour de la caméra : il réapparaît de l'autre côté, ou en haut
			x = c.X + (x - c.X + RAYON) % (2 * RAYON) - RAYON
			z = c.Z + (z - c.Z + RAYON) % (2 * RAYON) - RAYON
			if y < 0.6 or y < c.Y - 25 then
				y = math.max(c.Y, 10) + 18 + math.random() * 14
			end
			e.pos = Vector3.new(x, y, z)
			positions[i] = CFrame.new(x, y, z) * CFrame.Angles(balance * 0.9, t * e.tour + e.phase, 0.5 + balance * 0.6)
		end
		workspace:BulkMoveTo(pieces, positions, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end

local function contours()
	local parents: { [BasePart]: Instance } = {}
	for _, p in CollectionService:GetTagged("Contour") do
		if p:IsDescendantOf(workspace.Carte) then
			parents[p] = p.Parent
		end
	end
	while true do
		local c = workspace.CurrentCamera.CFrame.Position
		local n = 0
		for p, parent in parents do
			local voulu = (p.Position - c).Magnitude - p.Size.Magnitude / 2 < DISTANCE_CONTOURS
			if voulu ~= (p.Parent ~= nil) then
				p.Parent = if voulu then parent else nil
			end
			n += 1
			if n % 150 == 0 then
				task.wait()
			end
		end
		task.wait(0.5)
	end
end

function Decor.demarrer(importes: boolean)
	petales(importes)
	if importes then
		task.spawn(contours)
	end
end

return Decor
