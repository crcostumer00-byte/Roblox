-- Tous les réglages du jeu. C'est ici qu'on équilibre.
return {
	NB_EMPLACEMENTS = 6,
	TORIIS = { -145, -91, -37, 37, 91, 145 }, -- leur x ; z = -170 (mêmes valeurs dans modeles/plan.py et outils/generer_carte.py)
	VITESSE = 24, -- marche, en studs par seconde (16 dans Roblox par défaut)

	-- Salle VIP : numéro du game pass. Tant qu'il vaut 0, tout le monde entre (pratique pour tester).
	PASS_VIP = 0,

	-- Visée : le curseur doit être au centre de la cible quand on relâche.
	RAYON_CIBLE = 0.2, -- rayon de la cible, en part de la hauteur d'écran
	ELAN = 0.6, -- secondes pour armer le poing (en dessous, le coup part moins loin)
	PARFAIT = 0.92, -- précision à partir de laquelle le coup est parfait
	PARFAIT_CHANCE = 2, -- un coup parfait multiplie la chance de drop
	SUPER = 0.7,
	BIEN = 0.4,
	-- portée du coup = portée du joueur x PORTEE_MIN x PORTEE_ECART ^ précision (de 0,01 à 1,5)
	PORTEE_MIN = 0.01,
	PORTEE_ECART = 150,

	-- Parcours des biomes (studs)
	LONGUEUR_BIOME = 130,
	LARGEUR_COULOIR = 64,
	DEPART_COULOIR = 140, -- du torii au premier biome : la grand-rue du village

	PORTEE_DEPART = 10,
	DELAI_ENTRAINEMENT = 0.3, -- entre deux coups sur le mannequin
	DELAI_TIR = 2.5, -- entre deux ondes
	DISTANCE_SERVEUR = 60, -- tolérance du serveur autour de son torii

	-- Enclos et sac
	PLACES_DEPART = 6,
	PLACES_MAX = 18,
	SAC_MAX = 60,
	PRIME_BIOME = 4, -- argent gagné par biome traversé, en secondes de revenu d'une créature commune de ce biome
	VENTE = 30, -- une créature se vend 30 secondes de son revenu

	-- Pluie d'étoiles : chance doublée pour tout le monde
	EVENEMENT_PERIODE = 300,
	EVENEMENT_DUREE = 60,
	EVENEMENT_CHANCE = 2,

	-- Gains hors ligne : part du revenu de l'enclos, et durée comptée au plus (secondes)
	ABSENCE_PART = 0.1,
	ABSENCE_MAX = 8 * 3600,
	ABSENCE_MIN = 120,

	CLASSEMENT_LIGNES = 10,
	SAUVEGARDE_AUTO = 90,

	COULEURS = {
		encre = Color3.fromRGB(26, 16, 30),
		papier = Color3.fromRGB(255, 226, 184),
		rouge = Color3.fromRGB(226, 38, 46),
		jaune = Color3.fromRGB(255, 208, 52),
	},
}
