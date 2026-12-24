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
	local fond = creer("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(38, 24, 48), BorderSizePixel = 0 }, ecran)
	local titre = creer("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromScale(0.7, 0.09), BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = Color3.fromRGB(255, 226, 170), Text = MOTS[1] }, fond)
	local rail = creer("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.56), Size = UDim2.fromScale(0.36, 0.022), BackgroundColor3 = Color3.fromRGB(74, 50, 86), BorderSizePixel = 0 }, fond)
	creer("UICorner", { CornerRadius = UDim.new(1, 0) }, rail)
	local barre = creer("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(255, 122, 82), BorderSizePixel = 0 }, rail)
	creer("UICorner", { CornerRadius = UDim.new(1, 0) }, barre)
	task.spawn(function()
		while not fini do
			barre.Size = UDim2.fromScale(Maillages.avancee, 1)
			titre.Text = MOTS[math.min(#MOTS, 1 + math.floor(Maillages.avancee * #MOTS))]
			task.wait()
		end
	end)
	Maillages.preparerTout(45)
	fini = true
	barre.Size = UDim2.fromScale(1, 1)
	titre.Text = "ON POSE LE VILLAGE"
	local function finir()
		ecran:Destroy()
	end
	task.delay(25, finir) -- une erreur ailleurs ne doit jamais laisser le joueur devant cet écran
	return finir
end
