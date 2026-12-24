-- Ventes en Robux et en cristaux. Roblox encaisse ; ce module vérifie, donne, et n'accuse réception qu'une fois la partie
-- sauvegardée. Les offres et leurs numéros de produit sont dans Partage/Premium.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Creatures = require(Partage.Creatures)
local Premium = require(Partage.Premium)
local Sauvegarde = require(script.Parent.Sauvegarde)

local Ventes = {}
local RECUS_GARDES = 60 -- numéros d'achat gardés dans la sauvegarde, pour ne jamais donner deux fois
local derniereDemande: { [Player]: number } = {}

local lots, passes = {}, {} -- numéro de produit Roblox -> offre
for _, o in Premium.offres do
	if o.produit ~= 0 then
		if o.genre == "lot" then
			lots[o.produit] = o
		else
			passes[o.produit] = o
		end
	end
end

local function equiper(joueur: Player, o)
	local champ = Premium.CHAMPS[o.genre]
	if champ then
		joueur:SetAttribute(champ, o.id)
	end
end

local function donnerPasse(joueur: Player, o)
	joueur:SetAttribute("Passes", Premium.ajouter(joueur:GetAttribute("Passes"), o.id))
end

local function donnerLot(joueur: Player, o)
	local argent, cristaux = Premium.contenu(o, Creatures.total(Creatures.lire(joueur:GetAttribute("Enclos"))))
	joueur:SetAttribute("Pieces", joueur:GetAttribute("Pieces") + argent)
	joueur:SetAttribute("Cristaux", joueur:GetAttribute("Cristaux") + cristaux)
end

-- À l'arrivée : droit au hasard payant (selon le pays et l'âge), puis passes déjà achetés.
function Ventes.arrivee(joueur: Player)
	local ok, regles = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(joueur)
	end)
	-- dans le doute, on cache tout ce qui touche au hasard
	joueur:SetAttribute("Hasard", if ok then regles.ArePaidRandomItemsRestricted == false else RunService:IsStudio())
	for produit, o in passes do
		for essai = 1, 3 do
			local lu, possede = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(joueur.UserId, produit)
			end)
			if lu then
				if possede then
					donnerPasse(joueur, o)
				end
				break
			end
			task.wait(essai * 2)
		end
	end
end

-- Achat en Robux : ouvre la fenêtre d'achat de Roblox. Dans Studio, une offre sans numéro est donnée pour l'essai.
local function demander(joueur: Player, o)
	if o.hasard and not joueur:GetAttribute("Hasard") or o.genre ~= "lot" and Premium.possede(joueur, o.id) then
		return
	elseif o.produit == 0 then
		if not RunService:IsStudio() then
			return
		elseif o.genre == "lot" then
			joueur:SetAttribute("Essai", true) -- la partie n'est plus sauvegardée
			donnerLot(joueur, o)
		else
			donnerPasse(joueur, o)
			equiper(joueur, o)
		end
		return
	end
	if os.clock() - (derniereDemande[joueur] or -9) < 1 then
		return
	end
	derniereDemande[joueur] = os.clock()
	if o.genre == "lot" then
		MarketplaceService:PromptProductPurchase(joueur, o.produit)
	else
		MarketplaceService:PromptGamePassPurchase(joueur, o.produit)
	end
end

local function payerEnCristaux(joueur: Player, o)
	local cristaux = joueur:GetAttribute("Cristaux")
	if o.cristaux and o.genre ~= "lot" and cristaux >= o.cristaux and not Premium.possede(joueur, o.id) then
		joueur:SetAttribute("Cristaux", cristaux - o.cristaux)
		joueur:SetAttribute("Acquis", Premium.ajouter(joueur:GetAttribute("Acquis"), o.id))
		equiper(joueur, o)
	end
end

-- Équipe, ou enlève ce qui est déjà porté.
local function basculer(joueur: Player, o)
	local champ = Premium.CHAMPS[o.genre]
	if champ and Premium.possede(joueur, o.id) then
		joueur:SetAttribute(champ, if joueur:GetAttribute(champ) == o.id then "" else o.id)
	end
end

-- Pouvoir équipé : actif tout de suite, ou armé pour le prochain coup. La recharge part quand il a servi.
function Ventes.activer(joueur: Player, heure: number)
	local o = Premium.equipe(joueur, "pouvoir")
	if not o or heure < (joueur:GetAttribute("PouvoirPret") or 0) or (joueur:GetAttribute("PouvoirArme") or "") ~= "" then
		return
	end
	if o.duree then
		joueur:SetAttribute("PluieFin", heure + o.duree)
		joueur:SetAttribute("PouvoirPret", heure + o.recharge)
	else
		joueur:SetAttribute("PouvoirArme", o.id)
	end
end
-- Au départ du coup : renvoie le pouvoir armé (ou "") et le consomme.
function Ventes.consommer(joueur: Player, heure: number): string
	local id = joueur:GetAttribute("PouvoirArme") or ""
	if id ~= "" then
		joueur:SetAttribute("PouvoirArme", "")
		joueur:SetAttribute("PouvoirPret", heure + Premium.parId[id].recharge)
	end
	return id
end

function Ventes.agir(joueur: Player, action: any, id: any, heure: number)
	if action == "activer" then
		return Ventes.activer(joueur, heure)
	end
	local o = type(id) == "string" and Premium.parId[id]
	if not o then
		return
	elseif action == "robux" then
		demander(joueur, o)
	elseif action == "cristaux" then
		payerEnCristaux(joueur, o)
	elseif action == "equiper" then
		basculer(joueur, o)
	end
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(joueur, produit, achete)
	local o = passes[produit]
	if achete and o then
		donnerPasse(joueur, o)
		equiper(joueur, o)
	end
end)

-- Roblox rappelle cette fonction tant qu'elle n'a pas répondu « donné » : à la prochaine connexion, sur un autre serveur…
-- Le numéro d'achat est rangé dans la même sauvegarde que ce qui est donné : l'un ne va jamais sans l'autre.
MarketplaceService.ProcessReceipt = function(recu)
	local PLUS_TARD = Enum.ProductPurchaseDecision.NotProcessedYet
	local joueur = Players:GetPlayerByUserId(recu.PlayerId)
	local o = lots[recu.ProductId]
	if not joueur or not o or not joueur:GetAttribute("Portee") then
		return PLUS_TARD
	end
	local studio = RunService:IsStudio()
	if not studio and not joueur:GetAttribute("SauvegardeActive") then
		return PLUS_TARD
	end
	local numero = string.gsub(tostring(recu.PurchaseId), "[,%s]", "")
	local liste = string.split(joueur:GetAttribute("Recus") or "", ",")
	if not table.find(liste, numero) then
		donnerLot(joueur, o)
		table.insert(liste, numero)
		while #liste > RECUS_GARDES do
			table.remove(liste, 1)
		end
		joueur:SetAttribute("Recus", table.concat(liste, ","))
	end
	if Sauvegarde.enregistrer(joueur) or studio then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return PLUS_TARD
end

function Ventes.depart(joueur: Player)
	derniereDemande[joueur] = nil
end

return Ventes
