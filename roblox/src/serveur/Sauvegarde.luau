-- Sauvegarde DataStore. Règle : si le chargement a échoué, on n'écrit JAMAIS (sinon on écraserait
-- la vraie progression). En test dans Studio sans jeu publié, le jeu tourne simplement sans sauvegarde.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Objets = require(ReplicatedStorage:WaitForChild("Partage").Objets)

local CHAMPS = { "Pieces", "Niveau", "Murs", "MeilleurCombo" }
local TEXTES = { "Attaques", "Gants", "Gant" } -- achats de la boutique
local DEFAUT = { Pieces = 0, Niveau = 1, Murs = 0, MeilleurCombo = 0, Attaques = "", Gants = "", Gant = "" }

local Sauvegarde = {}
local magasin = nil
local chargees: { [number]: boolean } = {}

local okMagasin, erreur = pcall(function()
	magasin = DataStoreService:GetDataStore("PoingFinal_v1")
end)
if not okMagasin then
	warn("[Sauvegarde] désactivée :", erreur)
end

local function valide(v): boolean
	return type(v) == "number" and v == v and v >= 0 and v < math.huge
end

function Sauvegarde.charger(joueur: Player)
	local donnees = table.clone(DEFAUT)
	if magasin then
		for essai = 1, 3 do
			local ok, r = pcall(function()
				return magasin:GetAsync("joueur_" .. joueur.UserId)
			end)
			if ok then
				chargees[joueur.UserId] = true
				if type(r) == "table" then
					for _, c in CHAMPS do
						if valide(r[c]) then
							donnees[c] = r[c]
						end
					end
					for _, c in TEXTES do
						if type(r[c]) == "string" then
							donnees[c] = r[c]
						end
					end
				end
				break
			end
			warn(`[Sauvegarde] lecture impossible ({essai}/3) :`, r)
			task.wait(essai)
		end
	end
	donnees.Niveau = math.max(1, math.floor(donnees.Niveau))
	-- seulement des objets qui existent, et un gant porté qui est bien acheté
	donnees.Attaques = Objets.ecrire("attaque", Objets.lire("attaque", donnees.Attaques))
	local gants = Objets.lire("gant", donnees.Gants)
	donnees.Gants = Objets.ecrire("gant", gants)
	donnees.Gant = if gants[donnees.Gant] then donnees.Gant else ""
	for c, v in donnees do
		joueur:SetAttribute(c, v)
	end
	joueur:SetAttribute("SauvegardeActive", chargees[joueur.UserId] == true)
end

function Sauvegarde.enregistrer(joueur: Player)
	if not (magasin and chargees[joueur.UserId]) or joueur:GetAttribute("Essai") then
		return
	end
	local donnees = {}
	for _, c in CHAMPS do
		donnees[c] = joueur:GetAttribute(c)
	end
	for _, c in TEXTES do
		donnees[c] = joueur:GetAttribute(c)
	end
	local ok, r = pcall(function()
		magasin:UpdateAsync("joueur_" .. joueur.UserId, function()
			return donnees
		end)
	end)
	if not ok then
		warn("[Sauvegarde] écriture impossible :", r)
	end
end

function Sauvegarde.oublier(joueur: Player)
	chargees[joueur.UserId] = nil
end

return Sauvegarde
