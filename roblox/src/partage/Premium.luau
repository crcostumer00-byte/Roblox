-- Boutique Robux : passes, pouvoirs, cosmétiques, argent et cristaux. Calculs purs (serveur, client et tests).
--
-- « produit » : numéro de l'article sur Roblox (créés le 25/12/2026). Le changer couperait les achats déjà faits.
-- « lot » : developer product (achetable plusieurs fois). Tout le reste : game pass (acheté une fois, gardé toujours).
-- Avec 0 : simulé dans Studio (gratuit), affiché « BIENTÔT » dans le jeu publié, comme un article retiré de la vente.
-- « robux » n'est que le prix conseillé, montré dans Studio : dans le jeu, le prix vient de Roblox (il change selon le pays).
--
-- cristaux : s'obtient aussi en jouant, à ce prix. hasard : touche aux probabilités, donc caché aux joueurs dont le pays
-- ou l'âge interdit le hasard payant (PolicyService, voir serveur/Ventes).
local rgb = Color3.fromRGB

local Premium = {}

Premium.offres = {
	-- passes : bonus permanents
	{ id = "vip", genre = "passe", nom = "VIP", icone = "couronne", couleur = rgb(255, 190, 40), robux = 149, produit = 2133516970, argent = 0.25,
		texte = "Salon VIP, couronne au-dessus de la tête et +25 % d'argent" },
	{ id = "argent2", genre = "passe", nom = "ARGENT x2", icone = "argent", couleur = rgb(84, 200, 60), robux = 249, produit = 2133195521, argent = 1,
		texte = "Ton enclos et tes ondes rapportent 2 fois plus" },
	{ id = "force2", genre = "passe", nom = "ENTRAÎNEMENT x2", icone = "haltere", couleur = rgb(232, 70, 60), robux = 199, produit = 2132954050, entrainement = 1,
		texte = "Chaque coup sur le mannequin donne 2 fois plus de portée" },
	{ id = "chance2", genre = "passe", nom = "CHANCE x2", icone = "trefle", couleur = rgb(40, 170, 90), robux = 299, produit = 2132855903, chance = 2, hasard = true,
		texte = "Double ton bonus de chance : plus de créatures rares" },

	-- pouvoirs : un seul équipé, touche R. recharge en secondes ; duree : actif tout de suite, sinon au prochain coup.
	{ id = "temps", genre = "pouvoir", nom = "TEMPS FIGÉ", icone = "horloge", couleur = rgb(60, 150, 240), robux = 99, cristaux = 30, produit = 2133377486, recharge = 60,
		texte = "La cible s'arrête net pendant ta prochaine visée" },
	{ id = "surcharge", genre = "pouvoir", nom = "SURCHARGE", icone = "eclair", couleur = rgb(236, 90, 40), robux = 149, cristaux = 60, produit = 2133063766, recharge = 90, portee = 5,
		texte = "Ta prochaine onde a 5 fois plus de portée" },
	{ id = "or", genre = "pouvoir", nom = "PLUIE D'OR", icone = "argent", couleur = rgb(224, 160, 20), robux = 149, cristaux = 60, produit = 2133067616, recharge = 120, duree = 30, argent = 3,
		texte = "Argent x3 pendant 30 secondes" },
	{ id = "double", genre = "pouvoir", nom = "DOUBLE ŒUF", icone = "oeuf", couleur = rgb(160, 80, 230), robux = 199, cristaux = 90, produit = 2133473371, recharge = 120, hasard = true,
		texte = "Ta prochaine onde rapporte 2 créatures" },

	-- cosmétiques : rien que pour le style, aucun avantage. effets : recettes de client/EffetsGants. accent, teinte : leurs couleurs.
	{ id = "a_petales", genre = "aura", nom = "AURA SAKURA", couleur = rgb(240, 110, 170), robux = 49, cristaux = 20, produit = 2133151551, accent = rgb(255, 150, 200), effets = { "petales", "etincelles" }, texte = "Des pétales volent autour de toi" },
	{ id = "a_flammes", genre = "aura", nom = "AURA DE FEU", couleur = rgb(232, 84, 30), robux = 79, produit = 2133331637, accent = rgb(255, 130, 30), effets = { "feu", "braises" }, texte = "Tout ton corps s'enflamme" },
	{ id = "a_foudre", genre = "aura", nom = "AURA FOUDRE", couleur = rgb(50, 110, 230), robux = 79, produit = 2133403661, accent = rgb(120, 220, 255), effets = { "eclairs", "numerique" }, texte = "Des étincelles électriques sans arrêt" },
	{ id = "a_cosmos", genre = "aura", nom = "AURA COSMOS", couleur = rgb(110, 50, 200), robux = 129, produit = 2133121630, accent = rgb(220, 120, 255), effets = { "etoiles", "aura" }, texte = "Une nébuleuse et ses étoiles te suivent" },
	{ id = "a_arc", genre = "aura", nom = "AURA PRISME", couleur = rgb(255, 255, 255), robux = 199, produit = 2133247501, arc = true, accent = rgb(255, 255, 255), effets = { "prisme", "etoiles", "aura" }, texte = "Toutes les couleurs, qui changent sans arrêt" },
	{ id = "o_or", genre = "onde", nom = "ONDE D'OR", couleur = rgb(255, 186, 20), robux = 79, cristaux = 40, produit = 2133157512, texte = "Ton onde devient un poing en or" },
	{ id = "o_rose", genre = "onde", nom = "ONDE BONBON", couleur = rgb(255, 70, 170), robux = 49, produit = 2133303380, texte = "Une onde rose vif" },
	{ id = "o_ombre", genre = "onde", nom = "ONDE DE L'OMBRE", couleur = rgb(92, 30, 170), robux = 99, produit = 2133339392, sombre = true, texte = "Un poing noir et violet" },
	{ id = "o_arc", genre = "onde", nom = "ONDE ARC-EN-CIEL", couleur = rgb(255, 255, 255), robux = 149, produit = 2133091736, arc = true, texte = "Le poing et sa traînée changent de couleur" },

	-- lots : argent (en secondes du revenu de ton enclos) et cristaux
	{ id = "sac", genre = "lot", nom = "SAC D'ARGENT", icone = "argent", couleur = rgb(84, 200, 60), robux = 49, produit = 3752213144, secondes = 15 * 60, hasard = true, texte = "15 minutes de ton revenu" },
	{ id = "coffre", genre = "lot", nom = "COFFRE D'ARGENT", icone = "argent", couleur = rgb(50, 160, 90), robux = 149, produit = 3752213155, secondes = 3600, hasard = true, texte = "1 heure de ton revenu" },
	{ id = "montagne", genre = "lot", nom = "MONTAGNE D'ARGENT", icone = "argent", couleur = rgb(30, 130, 110), robux = 399, produit = 3752213162, secondes = 3 * 3600, hasard = true, texte = "3 heures de ton revenu" },
	{ id = "cristaux30", genre = "lot", nom = "30 CRISTAUX", icone = "cristal", couleur = rgb(40, 150, 230), robux = 59, produit = 3752213173, donne = 30, hasard = true, texte = "Dés dorés et pouvoirs" },
	{ id = "cristaux120", genre = "lot", nom = "120 CRISTAUX", icone = "cristal", couleur = rgb(70, 90, 230), robux = 199, produit = 3752213177, donne = 120, hasard = true, texte = "Dés dorés et pouvoirs" },
}

Premium.parId = {}
for _, o in Premium.offres do
	Premium.parId[o.id] = o
end
-- attribut du joueur qui dit ce qui est équipé, pour chaque genre qui s'équipe
Premium.CHAMPS = { pouvoir = "Pouvoir", aura = "Aura", onde = "StyleOnde" }

-- « vip,temps » -> { vip = true, temps = true }. Les noms inconnus et les lots sont ignorés.
function Premium.lire(texte: string?): { [string]: boolean }
	local r = {}
	for id in string.gmatch(texte or "", "[^,]+") do
		if Premium.parId[id] and Premium.parId[id].genre ~= "lot" then
			r[id] = true
		end
	end
	return r
end
function Premium.ajouter(texte: string?, id: string): string
	local l = Premium.lire(texte)
	l[id] = true
	local t = {}
	for _, o in Premium.offres do
		if l[o.id] then
			table.insert(t, o.id)
		end
	end
	return table.concat(t, ",")
end

-- joueur : le Player ; ses attributs sont écrits par le serveur. Passes : payés en Robux (vérifiés à chaque arrivée, jamais
-- sauvegardés). Acquis : payés en cristaux (sauvegardés).
function Premium.possede(joueur, id: string): boolean
	return Premium.lire(joueur:GetAttribute("Passes"))[id] or Premium.lire(joueur:GetAttribute("Acquis"))[id] or false
end
function Premium.equipe(joueur, genre: string)
	local o = Premium.parId[joueur:GetAttribute(Premium.CHAMPS[genre]) or ""]
	return if o and o.genre == genre and Premium.possede(joueur, o.id) then o else nil
end

-- Bonus en cours : multiplicateurs d'argent, d'entraînement et de chance. heure : horloge du serveur.
function Premium.effets(joueur, heure: number): { argent: number, entrainement: number, chance: number, pluie: boolean }
	local e = { argent = 1, entrainement = 1, chance = 1, pluie = false }
	for id in Premium.lire(joueur:GetAttribute("Passes")) do
		local o = Premium.parId[id]
		if o.genre == "passe" then
			e.argent += o.argent or 0
			e.entrainement += o.entrainement or 0
			e.chance *= o.chance or 1
		end
	end
	if (joueur:GetAttribute("PluieFin") or 0) > heure then
		e.argent *= Premium.parId["or"].argent
		e.pluie = true
	end
	return e
end

-- Portée du prochain coup : multipliée si la surcharge est armée.
function Premium.portee(joueur): number
	return if joueur:GetAttribute("PouvoirArme") == "surcharge" then Premium.parId.surcharge.portee else 1
end

-- Contenu d'un lot : argent, cristaux.
function Premium.contenu(o, revenu: number): (number, number)
	return if o.secondes then math.floor(math.max(revenu, 1) * o.secondes) else 0, o.donne or 0
end

return Premium
