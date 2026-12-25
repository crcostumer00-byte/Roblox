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

	local pied = creer("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = part(0.5, 0.965), Size = px(680, 74), BackgroundTransparency = 1 }, ecran)
	Interface.redimensionnable(pied)
	local mot = Interface.texte({ Size = px(680, 32), Text = MOTS[1] }, pied, 3)
	-- barre arc-en-ciel : le cache recule et découvre les couleurs
	local barre = Interface.cadre({ AnchorPoint = Vector2.new(0.5, 0), Position = px(340, 42), Size = px(460, 26), BackgroundColor3 = Interface.COULEURS.noir }, pied, 0.5, 4)
	local plein = Interface.cadre({ Name = "Plein", Size = part(0.06, 1), BackgroundColor3 = Color3.new(1, 1, 1) }, barre, 0.5)
	Interface.arc(plein)
	local function remplir(u: number)
		TweenService:Create(plein, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = part(math.max(0.06, u), 1) }):Play()
	end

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
			remplir(Maillages.avancee * 0.94)
			task.wait(0.1)
		end
	end)
	Maillages.preparerTout(45)
	fini = true;
	(avancer :: any)(1)
	mot.Text = "On pose le village"
	remplir(1)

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
