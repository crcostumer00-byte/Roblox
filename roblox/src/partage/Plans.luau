-- Mouvements de caméra des attaques (calcul pur, mêmes courbes que outils/attaques/squelette.py).
-- plans = liste de plans ; un plan = liste de clés { t, x, y, z, cibleX, cibleY, cibleZ, roulis, champ, adoucissement }.
local COURBES = {
	lin = function(u) return u end,
	["in"] = function(u) return u ^ 3 end,
	in2 = function(u) return u * u end,
	out = function(u) return 1 - (1 - u) ^ 3 end,
	io = function(u) return u * u * (3 - 2 * u) end,
	snap = function(u) return 1 - (1 - u) ^ 5 end,
}

local Plans = {}

-- Renvoie position, cible, roulis (degrés), champ de vision à l'instant t.
function Plans.a(plans, t: number): (Vector3, Vector3, number, number)
	local plan = plans[1]
	for _, p in plans do
		if p[1][1] <= t + 1e-6 then
			plan = p
		end
	end
	local a, b, u = plan[#plan], plan[#plan], 0
	for i = 1, #plan - 1 do
		if t <= plan[i + 1][1] then
			a, b = plan[i], plan[i + 1]
			u = COURBES[b[10]](math.clamp((t - a[1]) / (b[1] - a[1]), 0, 1))
			break
		end
	end
	local function v(i: number): number
		return a[i] + (b[i] - a[i]) * u
	end
	return Vector3.new(v(2), v(3), v(4)), Vector3.new(v(5), v(6), v(7)), v(8), v(9)
end

return Plans
