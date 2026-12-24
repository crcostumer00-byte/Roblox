-- Classement de tous les joueurs (OrderedDataStore), complété par les joueurs présents.
-- Le résultat est écrit en attribut sur la carte : les clients le lisent, même s'ils arrivent plus tard.
-- Sans sauvegarde (Studio, jeu jamais publié), seuls les joueurs présents sont classés.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Config = require(Partage.Config)
local Creatures = require(Partage.Creatures)
local Quetes = require(Partage.Quetes)

local Classement = {}
local TABLEAUX = {
	{ nom = "Portee", valeur = function(j: Player): number
		return j:GetAttribute("Portee")
	end },
	{ nom = "Revenu", valeur = function(j: Player): number
		return Creatures.total(Creatures.lire(j:GetAttribute("Enclos")))
	end },
}
local MAX = 9e15 -- au-delà, un nombre entier n'est plus exact

local magasins, tops = {}, {}
for _, t in TABLEAUX do
	pcall(function()
		magasins[t.nom] = DataStoreService:GetOrderedDataStore("Classement_" .. t.nom .. "_v1")
	end)
end

local function valeur(t, j: Player): number
	return math.clamp(math.floor(t.valeur(j)), 0, MAX)
end

local noms: { [number]: string } = {}
local function nomDe(id: number): string
	if not noms[id] then
		local ok, n = pcall(function()
			return Players:GetNameFromUserIdAsync(id)
		end)
		if not ok then
			return "Joueur " .. id -- on réessaiera la prochaine fois
		end
		noms[id] = n
	end
	return noms[id]
end

-- Enregistre un joueur, seulement si sa valeur a changé.
local ecrites: { [string]: number } = {}
function Classement.enregistrer(joueur: Player)
	if not joueur:GetAttribute("SauvegardeActive") or joueur:GetAttribute("Essai") then
		return
	end
	for _, t in TABLEAUX do
		local cle, v = t.nom .. joueur.UserId, valeur(t, joueur)
		if magasins[t.nom] and v > 0 and ecrites[cle] ~= v then
			local ok = pcall(function()
				magasins[t.nom]:SetAsync(tostring(joueur.UserId), v)
			end)
			ecrites[cle] = if ok then v else nil
		end
	end
end

function Classement.oublier(joueur: Player)
	for _, t in TABLEAUX do
		ecrites[t.nom .. joueur.UserId] = nil
	end
end

-- Relit les meilleurs scores enregistrés.
function Classement.relire()
	for _, t in TABLEAUX do
		if magasins[t.nom] then
			local ok, page = pcall(function()
				return magasins[t.nom]:GetSortedAsync(false, Config.CLASSEMENT_LIGNES):GetCurrentPage()
			end)
			if ok and page then
				local top = {}
				for i, l in page do
					local id = tonumber(l.key)
					if id then
						top[i] = { id = id, nom = nomDe(id), valeur = l.value }
					end
				end
				tops[t.nom] = top
			end
		end
	end
end

-- Mélange les scores enregistrés et les joueurs présents, puis affiche.
function Classement.afficher(carte: Instance)
	for _, t in TABLEAUX do
		local vus, liste = {}, {}
		for _, j in Players:GetPlayers() do
			if j:GetAttribute("Portee") then
				vus[j.UserId] = true
				table.insert(liste, { id = j.UserId, nom = j.Name, valeur = valeur(t, j) })
			end
		end
		for _, l in tops[t.nom] or {} do
			if not vus[l.id] then
				table.insert(liste, l)
			end
		end
		table.sort(liste, function(a, b)
			return if a.valeur ~= b.valeur then a.valeur > b.valeur else a.id < b.id
		end)
		while #liste > Config.CLASSEMENT_LIGNES do
			table.remove(liste)
		end
		carte:SetAttribute("Classement" .. t.nom, Quetes.ecrireClassement(liste))
	end
end

return Classement
