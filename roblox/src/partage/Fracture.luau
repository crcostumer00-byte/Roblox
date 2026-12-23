-- Géométrie pure : découpe un rectangle [-L/2, L/2] x [0, H] en morceaux.
-- Un polygone est une liste de Vector2, convexe.
local Fracture = {}

-- Garde la partie du polygone plus proche de a que de b.
local function couper(poly, a: Vector2, b: Vector2)
	local milieu, n = (a + b) / 2, b - a
	local sortie = {}
	for i, p in poly do
		local q = poly[i % #poly + 1]
		local dp, dq = (p - milieu):Dot(n), (q - milieu):Dot(n)
		if dp <= 0 then
			table.insert(sortie, p)
		end
		if (dp < 0 and dq > 0) or (dp > 0 and dq < 0) then
			table.insert(sortie, p + (q - p) * (dp / (dp - dq)))
		end
	end
	return sortie
end

-- Cellules de Voronoï, plus petites près de l'impact.
function Fracture.cellules(L: number, H: number, impact: Vector2, n: number, alea: () -> number)
	local sites = {}
	for i = 1, n do
		local p
		if i <= n * 0.45 then
			local angle, r = alea() * math.pi * 2, 0.6 + alea() * math.min(L, H) * 0.33
			p = impact + Vector2.new(math.cos(angle), math.sin(angle)) * r
			-- marge tirée au sort : deux points ramenés dans le même coin ne doivent pas se superposer
			local m = 0.1 + alea() * 0.4
			p = Vector2.new(math.clamp(p.X, -L / 2 + m, L / 2 - m), math.clamp(p.Y, m, H - m))
		else
			p = Vector2.new((alea() - 0.5) * L, alea() * H)
		end
		table.insert(sites, p)
	end
	local cellules = {}
	for i, s in sites do
		local poly = {
			Vector2.new(-L / 2, 0), Vector2.new(L / 2, 0), Vector2.new(L / 2, H), Vector2.new(-L / 2, H),
		}
		for j, autre in sites do
			if i ~= j and #poly > 0 then
				poly = couper(poly, s, autre)
			end
		end
		if #poly >= 3 then
			table.insert(cellules, poly)
		end
	end
	return cellules
end

function Fracture.centre(poly): Vector2
	local s = Vector2.new(0, 0)
	for _, p in poly do
		s += p
	end
	return s / #poly
end

function Fracture.aire(poly): number
	local a = 0
	for i, p in poly do
		local q = poly[i % #poly + 1]
		a += p.X * q.Y - q.X * p.Y
	end
	return math.abs(a) / 2
end

-- Triangle 3D -> deux coins (WedgePart) : renvoie { {taille, cframe}, {taille, cframe} }.
function Fracture.triangle(a: Vector3, b: Vector3, c: Vector3, epaisseur: number)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local normale = ac:Cross(ab)
	if normale.Magnitude < 1e-3 then
		return {}
	end
	local droite = normale.Unit
	local haut = bc:Cross(droite).Unit
	local arriere = bc.Unit
	local h = math.max(math.abs(ab:Dot(haut)), 0.05)
	return {
		{ Vector3.new(epaisseur, h, math.max(math.abs(ab:Dot(arriere)), 0.05)), CFrame.fromMatrix((a + b) / 2, droite, haut, arriere) },
		{ Vector3.new(epaisseur, h, math.max(math.abs(ac:Dot(arriere)), 0.05)), CFrame.fromMatrix((a + c) / 2, -droite, haut, -arriere) },
	}
end

-- Lignes brisées qui partent de l'impact : liste de segments {Vector2, Vector2, largeur}.
function Fracture.fissures(L: number, H: number, impact: Vector2, branches: number, longueur: number, alea: () -> number)
	local segments = {}
	local depart = alea() * math.pi * 2
	for b = 1, branches do
		local angle = depart + (b + (alea() - 0.5) * 0.6) / branches * math.pi * 2
		local p, l = impact, longueur * (0.6 + alea() * 0.6)
		local pas = 4
		for k = 1, pas do
			local a = angle + (alea() - 0.5) * 1.1
			local q = p + Vector2.new(math.cos(a), math.sin(a)) * (l / pas)
			if math.abs(q.X) > L / 2 or q.Y < 0 or q.Y > H then
				break
			end
			table.insert(segments, { p, q, 0.24 * (1 - (k - 1) / pas) + 0.05 })
			p = q
		end
	end
	return segments
end

return Fracture
