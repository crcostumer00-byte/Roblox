-- Écran montré pendant que le jeu fabrique les modèles sculptés puis pose le village (une seule fois).
-- Rend une fonction : à appeler quand le village est là.
local Players = game:GetService("Players")

local Interface = require(script.Parent.Interface)
local Maillages = require(script.Parent.Maillages)
local creer = Interface.creer

local MOTS = { "RÉVEIL DES BESTIOLINI", "ON LACE 200 BASKETS", "CUISSON DES SPAGHETTI", "GONFLAGE DES POINGS", "ON CHERCHE LE CERVEAU", "CERVEAU PAS TROUVÉ", "TANT PIS, ON LANCE" }

return function(): () -> ()
	local fini = false
	local ecran = creer("ScreenGui", { Name = "Chargement", IgnoreGuiInset = true, DisplayOrder = 100, ResetOnSpawn = false }, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local K, cadre, texte = Interface.COULEURS, Interface.cadre, Interface.texte
	local px, part = UDim2.fromOffset, UDim2.fromScale
	local fond = creer("Frame", { Size = part(1, 1), BackgroundColor3 = Color3.fromRGB(255, 150, 44), BorderSizePixel = 0 }, ecran)
	creer("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 90, 150)) }, fond)
	-- plots géants, décalés une rangée sur deux
	for i = 0, 11 do
		for j = 0, 6 do
			cadre({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new((i + 0.5) / 12, 0, (j + 0.5) / 7, 0), Size = px(46, 46), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.9 }, fond, 11)
		end
	end
	local milieu = creer("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = part(0.5, 0.5), Size = px(760, 380), BackgroundTransparency = 1 }, fond)
	Interface.redimensionnable(milieu)
	local gant = Interface.icone("gant", { AnchorPoint = Vector2.new(0.5, 0.5), Position = px(380, 90), Size = px(190, 190) }, milieu)
	texte({ Position = px(0, 180), Size = px(760, 74), Text = "POING FINAL" }, milieu, 7)
	local titre = texte({ Position = px(80, 268), Size = px(600, 30), Text = MOTS[1], TextColor3 = K.jaune }, milieu, 3.4)
	local rail = cadre({ Position = px(120, 316), Size = px(520, 40), BackgroundColor3 = K.fond }, milieu, 9, 4.5)
	local barre = cadre({ Size = part(0, 1), BackgroundColor3 = K.vert }, rail, 9)
	Interface.degrade(barre, 180)
	local pct = texte({ Position = px(160, 8), Size = px(200, 24), Text = "0 %", ZIndex = 3 }, rail, 3)
	task.spawn(function()
		while not fini do
			barre.Size = part(math.max(0.03, Maillages.avancee), 1)
			pct.Text = `{math.floor(Maillages.avancee * 100)} %`
			gant.Rotation = math.sin(os.clock() * 5) * 12
			titre.Text = MOTS[math.min(#MOTS, 1 + math.floor(Maillages.avancee * #MOTS))]
			task.wait()
		end
	end)
	Maillages.preparerTout(45)
	fini = true
	barre.Size, pct.Text = part(1, 1), "100 %"
	titre.Text = "ON POSE LE VILLAGE"
	local function finir()
		ecran:Destroy()
	end
	task.delay(25, finir) -- une erreur ailleurs ne doit jamais laisser le joueur devant cet écran
	return finir
end
