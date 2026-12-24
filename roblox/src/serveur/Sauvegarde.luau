-- Sauvegarde DataStore. Règle : si le chargement a échoué, on n'écrit JAMAIS (sinon on écraserait
-- la vraie progression). En test dans Studio sans jeu publié, le jeu tourne simplement sans sauvegarde.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Config = require(Partage.Config)
local Creatures = require(Partage.Creatures)
local Economie = require(Partage.Economie)
local Objets = require(Partage.Objets)
local Paliers = require(Partage.Paliers)
local Premium = require(Partage.Premium)
local Quetes = require(Partage.Quetes)

local CHAMPS = { "Pieces", "Portee", "Cristaux", "Mannequin", "Places", "Des", "Quitte" }
local TEXTES = { "Attaques", "Attaque", "Gants", "Gant", "Enclos", "Sac", "Index", "Quetes", "Mondes", "Acquis", "Pouvoir", "Aura", "StyleOnde", "Recus" }
local DEFAUT = {
	Pieces = 0, Portee = Config.PORTEE_DEPART, Cristaux = 0, Mannequin = 1, Places = Config.PLACES_DEPART, Des = 0,
	Attaques = "", Attaque = "Eclair", Gants = "", Gant = "", Enclos = "", Sac = "", Index = "", Quetes = "", Mondes = "", Quitte = 0,
	Acquis = "", Pouvoir = "", Aura = "", StyleOnde = "", Recus = "",
}

local Sauvegarde = {}
local magasin = nil
local chargees: { [number]: boolean } = {}

local okMagasin, erreur = pcall(function()
	magasin = DataStoreService:GetDataStore("PoingFinal_v2")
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
	-- valeurs remises dans les limites du jeu, et seulement des objets et des créatures qui existent
	donnees.Portee = math.max(Config.PORTEE_DEPART, donnees.Portee)
	donnees.Mannequin = math.clamp(math.floor(donnees.Mannequin), 1, #Economie.mannequins)
	donnees.Places = math.clamp(math.floor(donnees.Places / 2) * 2, Config.PLACES_DEPART, Config.PLACES_MAX)
	donnees.Des = math.clamp(math.floor(donnees.Des), 0, Economie.DES_MAX)
	local attaques, gants = Objets.lire("attaque", donnees.Attaques), Objets.lire("gant", donnees.Gants)
	donnees.Attaques, donnees.Gants = Objets.ecrire("attaque", attaques), Objets.ecrire("gant", gants)
	donnees.Attaque = if attaques[donnees.Attaque] then donnees.Attaque else "Eclair"
	donnees.Gant = if gants[donnees.Gant] then donnees.Gant else ""
	local enclos, sac = Creatures.lire(donnees.Enclos), Creatures.lire(donnees.Sac)
	while #enclos > donnees.Places do
		table.insert(sac, table.remove(enclos))
	end
	donnees.Enclos, donnees.Sac = Creatures.ecrire(enclos), Creatures.ecrire(sac)
	local vus, index = Economie.lireIndex(donnees.Index), {}
	for id in vus do
		table.insert(index, id)
	end
	donnees.Index = table.concat(index, ",")
	donnees.Mondes = Paliers.ecrire(Paliers.lire(donnees.Mondes))
	-- offres payées en cristaux ; ce qui est équipé est vérifié à l'usage (Premium.equipe), après les passes
	local acquis = ""
	for id in Premium.lire(donnees.Acquis) do
		acquis = if Premium.parId[id].cristaux then Premium.ajouter(acquis, id) else acquis
	end
	donnees.Acquis = acquis
	-- l'enclos a continué de rapporter un peu pendant l'absence
	local gain, duree = 0, 0
	if donnees.Quitte > 0 then
		gain, duree = Quetes.absence(workspace:GetServerTimeNow() - donnees.Quitte, Creatures.total(enclos))
	end
	donnees.Quitte = nil
	donnees.Pieces += gain
	donnees.Absence, donnees.GainAbsence = duree, gain
	for c, v in donnees do
		joueur:SetAttribute(c, v)
	end
	joueur:SetAttribute("SauvegardeActive", chargees[joueur.UserId] == true)
end

-- Renvoie vrai si la partie est bien écrite. Les valeurs sont lues au moment de l'écriture : deux sauvegardes qui se
-- suivent ne peuvent pas remettre un ancien état.
function Sauvegarde.enregistrer(joueur: Player): boolean
	if not (magasin and chargees[joueur.UserId]) or joueur:GetAttribute("Essai") then
		return false
	end
	local function photo()
		local donnees = {}
		for _, c in CHAMPS do
			donnees[c] = joueur:GetAttribute(c)
		end
		for _, c in TEXTES do
			donnees[c] = joueur:GetAttribute(c)
		end
		donnees.Quitte = math.floor(workspace:GetServerTimeNow())
		return donnees
	end
	local ok, r = pcall(function()
		magasin:UpdateAsync("joueur_" .. joueur.UserId, photo)
	end)
	if not ok then
		warn("[Sauvegarde] écriture impossible :", r)
	end
	return ok
end

function Sauvegarde.oublier(joueur: Player)
	chargees[joueur.UserId] = nil
end

return Sauvegarde
