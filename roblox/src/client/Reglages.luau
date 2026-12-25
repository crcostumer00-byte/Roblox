-- Fenêtre « Réglages » : sons, secousses de la caméra, gros plans avant le coup. Valable pour la partie en cours.
local Effets = require(script.Parent.Effets)
local Interface = require(script.Parent.Interface)
local Musique = require(script.Parent.Musique)
local Sons = require(script.Parent.Sons)
local K = Interface.COULEURS
local cadre, texte = Interface.cadre, Interface.texte
local px = UDim2.fromOffset

local Reglages = { gros = true }

local fenetre = Interface.fenetre("Reglages", "Réglages", K.bleu, 500, 412, { icone = "engrenage" })
local LIGNES = {
	{ "Musique", "Tranquille au village, épique en vol", Musique.regler },
	{ "Sons", "Coups, onde et voix des créatures", Sons.regler },
	{ "Secousses", "La caméra tremble aux gros chocs", function(oui)
		Effets.secousses = oui
	end },
	{ "Gros plans", "La caméra tourne avant chaque coup", function(oui)
		Reglages.gros = oui
	end },
}
for i, q in LIGNES do
	local f = cadre({ Position = px(3, 6 + (i - 1) * 82), Size = px(466, 72), BackgroundColor3 = ({ K.violet, K.rose, K.orange, K.vert })[i]:Lerp(K.noir, 0.1) }, fenetre.corps, 12, 3)
	Interface.degrade(f, 220)
	Interface.lisere(f, 466, 72, 18, 3)
	texte({ Position = px(16, 10), Size = px(310, 28), Text = q[1], TextXAlignment = Enum.TextXAlignment.Left }, f, 2.8)
	texte({ Position = px(16, 43), Size = px(310, 17), Text = q[2], TextXAlignment = Enum.TextXAlignment.Left }, f, 1.5)
	local actif = true
	local b, regler
	b, regler = Interface.interrupteur({ Name = "Regler" .. i, Position = px(346, 16) }, f, true)
	b.Activated:Connect(function()
		actif = not actif
		regler(actif)
		q[3](actif)
		Sons.jouer("tic", 1.2)
	end)
end

return Reglages
