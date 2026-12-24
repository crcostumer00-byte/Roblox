-- Des créatures se promènent dans le village : quatre autour du grand arbre, quatre dans la rue du marché.
-- Elles marchent, s'arrêtent, dansent et disent n'importe quoi. Décor seulement : rien n'est attrapable.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Repliques = require(ReplicatedStorage:WaitForChild("Partage").Repliques)
local Bestiaire = require(script.Parent.Bestiaire)
local Interface = require(script.Parent.Interface)
local CF, A = CFrame.new, CFrame.Angles

local Promeneurs = {}

-- s : distance parcourue -> endroit et direction
local RAYON = 31
local function place(s: number): CFrame
	return A(0, s / RAYON, 0) * CF(0, 1.15, RAYON) * A(0, -math.pi / 2, 0)
end
local DEBUT, LONG = 84, 138
local function rue(cote: number): (number) -> CFrame
	return function(s)
		local u = s % (LONG * 2)
		local va = u < LONG
		local z = DEBUT + (if va then u else LONG * 2 - u)
		return CF(if va then cote else cote - 4.5, 0.6, z) * A(0, if va then math.pi else 0, 0)
	end
end

local TROUPE = { -- créature, chemin, départ, vitesse
	{ "2a", place, 0, 4.2 }, { "3c", place, 48, 2.6 }, { "9c", place, 97, 3.2 }, { "4b", place, 146, 3.6 },
	{ "1b", rue(6), 10, 4 }, { "7b", rue(-1.5), 90, 3 }, { "5a", rue(6), 160, 3.4 }, { "8a", rue(-1.5), 230, 4.4 },
}

function Promeneurs.demarrer()
	local troupe = {}
	local dossier = Instance.new("Folder")
	dossier.Name = "Promeneurs"
	dossier.Parent = workspace
	for i, q in TROUPE do
		local m = Instance.new("Model")
		m.Name = q[1]
		local ici = q[2](q[3])
		local pieces, places = Bestiaire.construire({ id = q[1], taille = 1, teinte = 1 }, ici, m)
		local haut = Bestiaire.mesure(places, pieces)
		m.Parent = dossier
		troupe[i] = { id = q[1], chemin = q[2], s = q[3], vitesse = q[4], pieces = pieces, places = places, cadres = {}, pause = 4 + i * 2.3, dit = false, bulle = Interface.bulle(pieces[1], haut + 1.2, m) }
	end
	RunService.Heartbeat:Connect(function(dt)
		local camera = workspace.CurrentCamera.CFrame.Position
		if camera.X ^ 2 + (camera.Z - 60) ^ 2 > 230 ^ 2 or camera.Z < -90 then
			return
		end
		local t = os.clock()
		for i, b in troupe do
			-- marche une dizaine de secondes, puis s'arrête cinq secondes pour danser et parler
			b.pause -= dt
			local arret = b.pause < 0
			if b.pause < -5 then
				b.pause = 9 + math.random() * 8
			end
			if arret ~= b.dit then
				b.dit = arret
				b.bulle(if arret then Repliques[b.id] else nil)
			end
			local cf
			if arret then
				cf = b.chemin(b.s) * A(0, math.min(1, -b.pause * 3) * 0.9, 0) * Bestiaire.danse(b.id, t + i)
			else
				b.s += b.vitesse * dt
				local pas = b.s * 1.9
				cf = b.chemin(b.s) * CF(0, math.abs(math.sin(pas)) * 0.28, 0) * A(0, 0, math.sin(pas) * 0.11) -- dandinement
			end
			for k, l in b.places do
				b.cadres[k] = cf * l
			end
			workspace:BulkMoveTo(b.pieces, b.cadres, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

return Promeneurs
