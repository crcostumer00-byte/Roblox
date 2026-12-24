-- Ventes en Robux, avec de faux numéros de produit et un faux Roblox : lune run tests/ventes
local F = require("./faux")
local Premium = F.charger("src/partage/Premium")
for i, o in Premium.offres do o.produit = 1000 + i end
local sauve = true
F.cache["src/serveur/Sauvegarde"] = { enregistrer = function() return sauve end }
local V = F.charger("src/serveur/Ventes")
local Marche, Politique, Studio = F.services.MarketplaceService, F.services.PolicyService, F.services.RunService
Studio.studio = false
local Fait = F.roblox.Enum.ProductPurchaseDecision
local function nouveau(id, enclos)
	local j = F.joueur(id); table.insert(F.services.Players.joueurs, j)
	for k, v in { Portee = 100, Pieces = 0, Cristaux = 0, Enclos = enclos or "", SauvegardeActive = true } do j:SetAttribute(k, v) end
	return j
end
local function n(id) return Premium.parId[id].produit end
local function recu(j, id, achat) return Marche.ProcessReceipt({ PlayerId = j.UserId, ProductId = if type(id) == "string" then n(id) else id, PurchaseId = achat }) end

-- passes achetés avant : retrouvés à l'arrivée
Marche.possedes[n("vip")] = true
local j = nouveau(101); V.arrivee(j)
assert(j:GetAttribute("Passes") == "vip" and j:GetAttribute("Hasard") == true and math.abs(Premium.effets(j, 0).argent - 1.25) < 1e-9)
-- un achat ouvre la fenêtre de Roblox et ne donne rien tout seul ; pas deux demandes dans la même seconde
F.heure += 5; V.agir(j, "robux", "sac", 0); V.agir(j, "robux", "force2", 0); assert(#Marche.demandes == 1 and Marche.demandes[1][1] == "lot" and Marche.demandes[1][3] == n("sac") and j:GetAttribute("Pieces") == 0)
F.heure += 5; V.agir(j, "robux", "vip", 0); assert(#Marche.demandes == 1, "déjà possédé")
V.agir(j, "robux", "force2", 0); assert(#Marche.demandes == 2 and Marche.demandes[2][1] == "passe" and not Premium.possede(j, "force2"))
Marche.PromptGamePassPurchaseFinished:Fire(j, n("force2"), false); assert(not Premium.possede(j, "force2"), "donné après un refus")
Marche.PromptGamePassPurchaseFinished:Fire(j, n("force2"), true); assert(Premium.effets(j, 0).entrainement == 2)
Marche.PromptGamePassPurchaseFinished:Fire(j, n("a_arc"), true); assert(j:GetAttribute("Aura") == "a_arc")
-- reçus : donnés une fois, jamais sans sauvegarde
assert(recu(j, "sac", "A1") == Fait.PurchaseGranted and j:GetAttribute("Pieces") == 900)
assert(recu(j, "sac", "A1") == Fait.PurchaseGranted and j:GetAttribute("Pieces") == 900, "donné deux fois")
assert(recu(j, "cristaux30", "A2") == Fait.PurchaseGranted and j:GetAttribute("Cristaux") == 30)
sauve = false; assert(recu(j, "sac", "A3") == Fait.NotProcessedYet, "accusé sans sauvegarde"); sauve = true
assert(recu(j, "sac", "A3") == Fait.PurchaseGranted and j:GetAttribute("Pieces") == 1800, "reprise du reçu")
j:SetAttribute("SauvegardeActive", nil); assert(recu(j, "sac", "A4") == Fait.NotProcessedYet and j:GetAttribute("Pieces") == 1800); j:SetAttribute("SauvegardeActive", true)
assert(recu(j, 424242, "A5") == Fait.NotProcessedYet and recu({ UserId = 999 }, "sac", "A6") == Fait.NotProcessedYet)
for i = 1, 80 do recu(j, "cristaux30", "B" .. i) end; assert(#string.split(j:GetAttribute("Recus"), ",") == 60)
-- pays ou âge où le hasard payant est interdit, ou réponse impossible : rien de tout ça n'est vendu
Politique.restreint = true; local k = nouveau(102); V.arrivee(k); assert(k:GetAttribute("Hasard") == false)
local avant = #Marche.demandes; for _, o in Premium.offres do F.heure += 5; V.agir(k, "robux", o.id, 0) end
for i = avant + 1, #Marche.demandes do for _, o in Premium.offres do assert(o.produit ~= Marche.demandes[i][3] or not o.hasard, o.id .. " vendu malgré la restriction") end end
assert(#Marche.demandes > avant)
local vraie = Politique.GetPolicyInfoForPlayerAsync; Politique.GetPolicyInfoForPlayerAsync = function() error("panne") end
local l = nouveau(103); V.arrivee(l); assert(l:GetAttribute("Hasard") == false, "panne : dans le doute, caché"); Politique.GetPolicyInfoForPlayerAsync = vraie
-- jeu publié, produit pas encore créé : rien n'est donné
Premium.parId.force2.produit = 0; V.agir(l, "robux", "force2", 0); assert(not Premium.possede(l, "force2"), "offre gratuite dans le jeu publié")
print("VENTES : bonnes")
