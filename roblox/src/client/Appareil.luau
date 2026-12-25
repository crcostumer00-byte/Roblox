-- Sur quoi on joue. tactile : téléphone ou tablette, boutons sous les pouces et jeu allégé dès le chargement.
-- Lu une fois au lancement. Un ordinateur à écran tactile garde l'affichage d'ordinateur.
local UserInputService = game:GetService("UserInputService")

local lu, prefere = pcall(function()
	return (UserInputService :: any).PreferredInput.Name
end)
local tactile = if lu then prefere == "Touch" else UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

return { tactile = tactile, leger = tactile }
