-- Frise des dix mondes : un segment par monde, à sa couleur, et un petit rond qui montre où l'on en est.
-- Sert sous la barre du monde (avancement) et pendant le voyage de l'onde (jusqu'où elle va).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Biomes = require(Partage.Biomes)
local Interface = require(script.Parent.Interface)
local K = Interface.COULEURS
local creer, cadre, texte = Interface.creer, Interface.cadre, Interface.texte
local px, part = UDim2.fromOffset, UDim2.fromScale

local Frise = {}

local function vive(c: Color3): Color3
	local t, s, v = c:ToHSV()
	return Color3.fromHSV(t, math.min(1, s * 1.15), math.max(v, 0.86))
end
Frise.vive = vive

-- Renvoie le cadre et poser(taux, position) : taux = part remplie de chaque monde (0 à 1), position = 0 à 10.
function Frise.nouvelle(props, parent: Instance): (Frame, ({ number }, number?) -> ())
	local l, h = props.Size.X.Offset, props.Size.Y.Offset
	props.BackgroundColor3 = K.noir
	local f = cadre(props, parent, 7, 3.5)
	local n = #Biomes.liste
	local pas = l / n
	local plis = {}
	for i, b in Biomes.liste do
		local c = vive(b.sol)
		local case = cadre({ Position = px((i - 1) * pas + 1, 0), Size = px(pas - 2, h), BackgroundColor3 = c:Lerp(K.noir, 0.66) }, f, 4)
		local plein = cadre({ Size = part(0, 1), BackgroundColor3 = c }, case, 4)
		Interface.degrade(plein, 170)
		texte({ AnchorPoint = Vector2.new(0.5, 0.5), Position = part(0.5, 0.5), Size = px(pas - 8, h * 0.72), Text = tostring(i), ZIndex = 3 }, case, 2)
		plis[i] = plein
	end
	local rond = cadre({ Name = "Repere", AnchorPoint = Vector2.new(0.5, 0.5), Position = px(0, h / 2), Size = px(h + 14, h + 14), BackgroundColor3 = K.blanc, ZIndex = 6 }, f, 0.5, 3)
	Interface.icone("gant", { AnchorPoint = Vector2.new(0.5, 0.5), Position = part(0.5, 0.5), Size = part(0.86, 0.86), ZIndex = 7 }, rond)
	return f, function(taux: { number }, position: number?)
		for i, p in plis do
			local v = taux[i] or 0
			p.Visible = v > 0
			p.Size = part(math.clamp(v, 0.06, 1), 1)
		end
		rond.Visible = position ~= nil
		if position then
			rond.Position = px(math.clamp(position, 0.12, n - 0.12) * pas, h / 2)
		end
	end
end

return Frise
