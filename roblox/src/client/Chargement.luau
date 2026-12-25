-- Écran montré pendant que le jeu fabrique les modèles sculptés puis pose le village (une seule fois) : la maquette en
-- briques (voir Maquette) se monte au rythme du chargement. Rend une fonction : à appeler quand le village est là.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Interface = require(script.Parent.Interface)
local Lumiere = require(script.Parent.Lumiere)
local Maillages = require(script.Parent.Maillages)
local creer = Interface.creer

local MOTS = {
	"Réveil des bestiolini", "On lace deux cents baskets", "Cuisson des spaghetti", "Montage du torii, brique par brique",
	"On cherche le cerveau", "Cerveau introuvable", "Tant pis, on lance",
}
local VOILE = Color3.fromRGB(84, 54, 100)

return function(): () -> ()
	local px, part = UDim2.fromOffset, UDim2.fromScale
	local ecran = creer("ScreenGui", { Name = "Chargement", IgnoreGuiInset = true, DisplayOrder = 100, ResetOnSpawn = false }, Players.LocalPlayer:WaitForChild("PlayerGui"))
	local voile = creer("Frame", { Name = "Voile", Size = part(1, 1), BackgroundColor3 = VOILE, BorderSizePixel = 0, ZIndex = 5 }, ecran)
	local function voiler(transparence: number, duree: number)
		TweenService:Create(voile, TweenInfo.new(duree, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = transparence }):Play()
	end
	Interface.cacher(true)
	Lumiere.preparer()
	Maillages.preparerBriques()

	local pied = creer("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = part(0.5, 0.965), Size = px(680, 34), BackgroundTransparency = 1 }, ecran)
	Interface.redimensionnable(pied)
	local mot = Interface.texte({ Size = part(1, 1), Text = MOTS[1], TextColor3 = Color3.fromRGB(255, 240, 218) }, pied, 0)
	mot.Font = Enum.Font.GothamMedium

	local ok, avancer, ranger, frapper = pcall(require(script.Parent.Maquette).monter)
	if not ok then
		warn(`[PoingFinal] maquette : {avancer}`)
		avancer, ranger, frapper = function() end, function() end, function() end
	else
		voiler(1, 0.5)
	end
	local fini = false
	task.spawn(function()
		while not fini do
			(avancer :: any)(Maillages.avancee * 0.94)
			mot.Text = `{MOTS[math.min(#MOTS, 1 + math.floor(Maillages.avancee * (#MOTS - 1)))]}, {math.floor(Maillages.avancee * 94)} %`
			task.wait(0.1)
		end
	end)
	Maillages.preparerTout(45)
	fini = true;
	(avancer :: any)(1)
	mot.Text = "On pose le village"

	local sorti = false
	local function finir()
		if sorti then
			return
		end
		sorti = true;
		(frapper :: any)() -- le poing recule, puis remplit l'écran
		task.delay(0.44, voiler, 0, 0.1)
		task.delay(0.6, function()
			(ranger :: any)()
			pied.Visible = false
			Interface.cacher(false)
			voiler(1, 0.6)
			task.wait(0.65)
			ecran:Destroy()
		end)
	end
	task.delay(25, finir) -- une erreur ailleurs ne doit jamais laisser le joueur devant cet écran
	return finir
end
