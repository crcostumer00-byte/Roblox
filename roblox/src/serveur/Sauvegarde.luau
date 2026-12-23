-- Sauvegarde DataStore. Règle : si le chargement a échoué, on n'écrit JAMAIS (sinon on écraserait
-- la vraie progression). En test dans Studio sans jeu publié, le jeu tourne simplement sans sauvegarde.
local DataStoreService = game:GetService("DataStoreService")

local CHAMPS = { "Pieces", "Niveau", "Murs", "MeilleurCombo" }
local DEFAUT = { Pieces = 0, Niveau = 1, Murs = 0, MeilleurCombo = 0 }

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
				end
				break
			end
			warn(`[Sauvegarde] lecture impossible ({essai}/3) :`, r)
			task.wait(essai)
		end
	end
	donnees.Niveau = math.max(1, math.floor(donnees.Niveau))
	for _, c in CHAMPS do
		joueur:SetAttribute(c, donnees[c])
	end
	joueur:SetAttribute("SauvegardeActive", chargees[joueur.UserId] == true)
end

function Sauvegarde.enregistrer(joueur: Player)
	if not (magasin and chargees[joueur.UserId]) then
		return
	end
	local donnees = {}
	for _, c in CHAMPS do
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
