-- Tous les réglages du jeu. C'est ici qu'on équilibre.
return {
	NB_EMPLACEMENTS = 8,

	VITESSE = 24, -- marche, en studs par seconde (16 dans Roblox par défaut)

	-- Salle VIP : numéro du game pass. Tant qu'il vaut 0, tout le monde entre (pratique pour tester).
	PASS_VIP = 0,

	-- Mur (studs)
	LARGEUR = 18,
	HAUTEUR = 12,
	DISTANCE_FRAPPE = 3.4, -- entre la face du mur et le joueur
	PORTEE_APPROCHE = 45, -- distance max pour foncer vers son mur
	PORTEE_SERVEUR = 25, -- tolérance du serveur

	-- Jauge
	DUREE_MONTEE = 0.75, -- secondes pour aller de 0 à 1
	SEUIL_PARFAIT = 0.9,
	SEUIL_COMBO = 0.7,
	MULT_MIN = 0.4,
	MULT_CHARGE = 0.8,
	MULT_PARFAIT = 2,

	-- Attaques selon la charge au moment du relâchement (elles s'enchaînent à tour de rôle)
	ATTAQUES = {
		{ seuil = 0, noms = { "Eclair" } },
		{ seuil = 0.45, noms = { "Toupie", "Dragon", "Pluie" } },
		{ seuil = 0.9, noms = { "Meteore", "Seisme", "Final" } },
	},

	-- Rythme (secondes)
	DELAI_NOUVEAU_MUR = 0.95, -- après la casse, avant que le suivant tombe
	DUREE_CHUTE = 0.35,
	DELAI_SERVEUR = 1.2,
	DELAI_ENTRE_COUPS = 0.35,

	-- Économie
	FORCE_BASE = 10,
	FORCE_CROISSANCE = 1.16,
	COUT_BASE = 14,
	COUT_CROISSANCE = 1.185,
	PV_BASE = 10,
	PV_CROISSANCE = 1.036,
	GAIN_PAR_PV = 0.55,
	BONUS_COMBO = 0.1, -- +10 % de pièces par coup de combo
	COMBO_MAX_BONUS = 10,

	SAUVEGARDE_AUTO = 90,

	COULEURS = {
		encre = Color3.fromRGB(26, 16, 30),
		papier = Color3.fromRGB(255, 226, 184),
		rouge = Color3.fromRGB(226, 38, 46),
		jaune = Color3.fromRGB(255, 208, 52),
	},
}
