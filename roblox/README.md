# Punchissimo (jeu Roblox)

Ancien nom : Poing Final. Les fichiers et la clé de sauvegarde `PoingFinal_v2` gardent ce nom : changer la clé effacerait les progressions.

Un coup de poing envoie une onde de choc. Plus le curseur est bien placé au centre de la cible, plus l'onde traverse
de biomes (10 en tout). Elle s'arrête sur un œuf : la créature qui en sort rejoint l'enclos et rapporte de l'argent.
Village japonais au coucher de soleil : place et grand arbre, rue du marché, boutique, pavillon VIP, 6 torii et leurs grands abris.

## Commandes

- Maintenir le clic (ou F, ou le bouton rouge) devant son torii : viser. Relâcher : frapper. S : annuler.
- E sur le mannequin : s'entraîner (portée). 1 à 7 : choisir l'attaque. B : boutique. M : mondes, paliers et taux de drop.
- Dans Studio : Boutique > Dés > TEST STUDIO multiplie l'argent et la portée (la partie n'est alors plus sauvegardée).

## Fichiers

- `dist/PoingFinal.rbxl` : le jeu, à ouvrir avec Roblox Studio.
- `src/partage` : règles sans objet Roblox. `Config` (réglages), `Economie` (précision, portée, dés, mannequins),
  `Biomes`, `Creatures`, `Objets` (attaques et gants), `Quetes` (quêtes du jour, gains hors ligne),
  `Paliers` (avancement de 0 à 100 % dans chaque monde, 4 paliers avec récompenses), `Attaques` (poses, écrit par `outils/attaques/attaques.py`).
- `src/serveur` : `Serveur` décide de tout, `Sauvegarde`, `Classement` (scores de tous les joueurs), `Carte` (sol, limites et collisions du village selon `Plan`).
- `src/client` : `Client` (déroulé), `Visee` (lunette), `Voyage` (onde, dés, révélation), `Monde` (couloir des biomes),
  `Ville` (village, grand-rue, montagnes, cascades et ciel ; modèles sculptés `v-*`, pièces simples si Roblox les refuse),
  `Bestiaire` (créatures), `Enclos`, `Interface` (boîte à outils « bonbon arc-en-ciel » et écran de jeu), `Etal` (grille et vitrine communes aux deux boutiques), `Frise` (les dix mondes), `Reglages`, `Boutique`, `Index`, `MesCreatures`, `MesQuetes`, `Mondes` (barre du haut, paliers, taux de drop), `Palmares` (classement), `Poing`, `Spectacle`, `Effets`, `Sons`, `Musique`.
- `modeles/` : scripts Blender du village en haute définition (textures peintes, 2,9 millions de triangles). `outils/sculpture/ville.py` les allège, copie leurs couleurs sur les triangles et écrit `src/modeles/v-*.txt` : `python3 ville.py [nom…]`. `outils/attaques/apercu/ecran.cjs` : image de l'écran hors Roblox.

- `outils/sculpture/` : sculptures Blender (gants, plantes, falaises). `lune run outils/sculpture/exporter`, puis `python3 modeles.py [nom…]` dans ce dossier (`pip install bpy numpy scikit-image`) ; image : `python3 montrer.py sortie.png nom…`.
- `src/modeles/` : les sculptures en texte. `client/Maillages` en fait des maillages au démarrage (aucun import). Si Roblox refuse, le jeu garde ses formes simples et affiche l'erreur dans Studio. Les gants sont fabriqués après le reste, à la demande ; le gant gauche est le miroir du droit. Noms des pièces : `main`, `bras`, `halo` (tourne autour du poing), suffixe `ArcN` = couleur de l'arc-en-ciel décalée de N.
- `outils/sculpture/brainrot.py` : les 30 créatures COMMUNO, RARO et EPICO, mi-animal mi-objet (`python3 brainrot.py [id ou numéro de biome]`), dessinées avec l'atelier `bete.py` (pelages, écailles, yeux, bouches, baskets). Noms dans `partage/Biomes`, répliques dans `partage/Repliques`, danses dans `Bestiaire.danse`.
- Monstres géants : les 20 créatures LEGENDARIO (`1d` à `10d`) et DIVINO (`1e` à `10e`), un de chaque par monde.
  - `outils/sculpture/colosse.py` (atelier : os, marques, pièces) et `colosses_*.py` (un dessin par monstre). `python3 colosse.py [id…]`, puis `python3 briques.py id…`. Écrit `src/modeles/<id>.txt` et `src/client/Squelettes.luau`. Image : `python3 montrer_monstre.py`.
  - `client/Squelette` : animation par os (respiration, regard, ailes, queue, mâchoire, rugissement). `client/EffetsMonstres` : particules, souffles, blocs en orbite, cercle au sol, colonne de lumière, et le halo de toutes les créatures.
  - Gardiens : les deux monstres qui rapportent le plus se tiennent en grand de chaque côté du tatami (`client/Enclos`).
  - Rendement et taux : `raretes` dans `partage/Creatures` (LEGENDARIO x400, DIVINO x10 000).
- `client/Promeneurs` : huit créatures se promènent dans le village.
- `client/Geants` : le dragon, l'oni et la tortue-île, décor animé par le code. Morceaux dans `outils/sculpture/monstres.py` (`python3 modeles.py geant-`).
- `modeles/scripts_abris/` : abris des créatures (étable, portail, murets, socles), allégés par `ville.py`. `python3 outils/plan.py` réécrit les objets de `src/partage/Plan.luau` d'après `modeles/plan.py`.
- `outils/sculpture/cubes.py` : style du jeu, « faces plates, cubique mais réaliste ». Toutes les sculptures y passent : boîtes aux arêtes vives (`cubiser`, `batir`), petits cubes (`cailler`), dessins à la main (`caisses`, par exemple `lion`, `chat`, `lanterne_rue` dans `ville.py`).
- Chemin guidé (`client/Enclos`, `chemin`) : `Config.CHEMIN` = distance entre la ligne de lancement et l'enclos (180 studs), `Config.Z_TORII` = la ligne. Portes rouges, haies, flèches dorées, écriteaux. `YM` dans `modeles/plan.py` suit la ligne.
- `client/Energie` : le poing géant sculpté (`outils/sculpture/poing.py`, `src/modeles/poing.txt`), à la couleur de peau du joueur, et sa traînée (`client/Sillages` : comète multicolore, rubans des mains et des pieds, sillage de course) ; la charge et l'anneau du contact. `Energie.poing` : le poing en briques de secours. `client/Fluidite` : mesure les images par seconde (relevé dans la console de Studio) et allège le décor si l'appareil peine.
- Tailles : `ECHELLE_BASE`, `ECHELLE_CREATURES`, `DEPART_COULOIR` (zone de lancer), `LONGUEUR_BIOME` dans `Partage/Config` ; les x des torii sont aussi dans `modeles/plan.py` et `outils/generer_carte.py`.
- `client/Corps` : corps sculpté (`outils/sculpture/heros.py`), rubans du bandeau et de la ceinture, seulement si Roblox refuse les modèles 3D de l'avatar (erreur 403). Il anime aussi tous les joueurs avec `client/Gestes`, qui lit `partage/Mouvements` : repos, marche, course, saut, karaté après 16 s immobile, danse de victoire, coups d'entraînement. Animations libres de droits converties par `outils/attaques/libres` (sources et licences dans son README).
- Téléphone : `client/Appareil` dit si le joueur a un écran tactile. Alors les boutons sont plus gros et placés sous le pouce droit, les fenêtres prennent toute la hauteur, les douze plus gros décors gardent leur version légère, les petites ombres sont coupées et `Fluidite` part de la marche 2.
- Premières minutes : une flèche (`Interface.montrer`, choix dans `guider()` de `Client`) mène à FRAPPER, au premier gant puis à l'entraînement ; les autres boutons arrivent ensuite (`Interface.debut`). Premier coup à cible fixe, premier œuf RARINO garanti par le serveur, prime `Config.BIENVENUE` qui paie le premier gant.
- Légèreté : `Maillages.poser(..., decor)` affiche une version légère au loin, faite de boîtes simples pour garder le style briques (`outils/sculpture/loin.py`, fichiers `loin-*.txt`, à relancer après `briques.py`), efface les petits objets et les plots éloignés ; `Monde` pose les biomes par morceaux ; `Fluidite` allège encore en quatre marches. Coût d'une vue : `lune run tests/partie poids`.
- `partage/Premium` : toutes les offres de la boutique Robux (prix conseillés, bonus, recharges). `produit` : numéro de l'article sur Roblox, à ne pas changer. À 0 : gratuit dans Studio, « BIENTÔT » en ligne ; un article retiré de la vente affiche aussi « BIENTÔT », et s'ouvre tout seul une fois remis en vente. Images avec les vrais numéros : `VRAIS=1 lune run tests/partie premium` (`RETIRE=1` : avant la mise en vente).
- `serveur/Ventes` : passes, reçus, achats en cristaux, pouvoirs. Tout ce qui touche au hasard est caché si Roblox l'interdit au joueur (`PolicyService`). Écran : `client/BoutiquePremium`, auras et couronne : `client/Cosmetiques`. Pouvoir équipé : touche R.
- `client/Revelation` : réveil d'un monstre, LEGENDARIO (5,6 s) et DIVINO (7 s) : cercle, ombre qui sort de terre, yeux, rugissement. Dans Studio : Boutique > Dés > VOIR LEGENDARIO ou VOIR DIVINO, puis donner un coup.
- Style du jeu : briques à plots, couleurs mates, une seule caméra lente par coup, aucun flash plein écran.
  - `client/Maillages.brique(nx, nz, taille, couleur)` : une brique à plots (1x1 à 8x8). `client/Plaques` : le tapis de plots qui suit la caméra sur tous les sols (`Plaques.zone`, `Plaques.fond`).
  - `outils/sculpture/briques.py` : ajoute les plots aux sculptures et adoucit leurs couleurs (`python3 briques.py [préfixe…]`, à relancer après `modeles.py`, `brainrot.py` ou `ville.py`). Les plots lointains sont masqués.
  - `client/Effets` : fondu, briques qui volent, couronne, onde, sol soulevé. `client/Energie.geant` : le vrai poing et sa traînée.
  - `client/Chargement` et `client/Maquette` : écran de chargement. Les vrais modèles du jeu s'y posent dès qu'ils sont fabriqués (`Maillages.PREMIERS`), et le poing part vers la caméra à la fin.
- Lumière : tout passe par `client/Lumiere` (éclairage Realistic, une ambiance et un ciel en dégradé par monde, `moment`, `vedette` pour assombrir le décor autour d'un seul objet). Une couleur de matière Neon s'écrit toujours avec `Maillages.neon(couleur)` : le moteur affiche environ 7 x couleur^2,8.
- Mise en scène : `client/Scene` (œuf, socle, cercles, rayons, billes, ombre chinoise, projecteurs, modèles de `outils/sculpture/scene.py`), `client/Voyage` (vol à vitesse variable, caméra en retard, œuf cran par cran, éclosion), `client/Monde.degager` (efface le décor qui bouche la caméra).
- `client/Mouvement` : élan, freinage et retard de la caméra pendant la course.
- `outils/sculpture/decor.py` : toriis, guirlandes, flèches et seuil de la zone de lancement.
- `lune run tests/chargement` : images de l'écran de chargement (`g_debut`, `g_milieu`, `g_plein`).
- `lune run tests/partie premium` : images de la boutique Robux et des deux animations (environ 40 s).
- `lune run tests/monstres [id…]` : images des monstres au repos (`m_<id>`) et en plein rugissement (`r_<id>`), et contrôle qu'aucune pièce ne saute. `lune run tests/partie monstres` : gardiens dans la base ; avec `4` ou `5` : réveil LEGENDARIO ou DIVINO. Un seul test à images à la fois : ils écrivent dans le même fichier.
- `lune run tests/partie vol` : le poing géant et sa traînée, de l'élan à l'œuf (images `tir-…`, environ 40 s).
- `lune run tests/partie ath` : images de l'écran, des deux boutiques et de toutes les fenêtres (environ 35 s). `lune run tests/partie souplesse` (PAS=0.0166667 devant) : à-coups de la caméra et des créatures.
- `lune run tests/partie visee` : images de la lunette, d'un coup, des fenêtres et du corps de secours (environ 15 s).
- `lune run tests/vues` : images rapides du village, des abris et des géants (environ 5 s).
- `client/EffetsGants` : arc-en-ciel, ronde et ruban des 25 gants (aucune particule sur le joueur ; les recettes servent aux auras). Pour un gant neuf : une ligne dans `Objets.gants`, un dessin dans `outils/sculpture/gants_lisses.py` (`gants.py` est l'ancienne version en blocs).
- Jeu publié : activer « Allow Mesh / Image APIs ».

Reconstruire : `python3 outils/generer_carte.py && rojo build -o dist/PoingFinal.rbxl`
Tester hors Studio : `sh tests/lancer.sh`
`carte/village/` : anciens modèles importés sur le compte Roblox de Charles. Le jeu ne s'en sert plus (refusés tant que le compte est bloqué).

## Crédits

- Attaques : animations originales, écrites en poses clés par script.
- `client/Sons` : environ 100 effets « (SFX) » du catalogue gratuit de Roblox (Pro Sound Effects). La table `FICHIERS` donne pour chacun la force voulue, puis par enregistrement : numéro, volume mesuré, départ utile, sommet. Pour changer un son : remplacer son numéro et ses mesures. `Sons.monter` fait tomber le sommet d'une montée pile sur le coup, `Sons.trainee` suit la vitesse du poing, `Sons.dire` fait parler les créatures (voix de synthèse de Roblox : italienne pour le nom, française pour la réplique).
- `client/Musique` : un morceau (APM, catalogue gratuit) par moment du jeu : village, entraînement, voyage, LEGENDARIO, DIVINO. Elle s'étouffe pendant la visée et baisse sous les gros chocs.
- `lune run tests/partie debut` : parcours minuté d'un nouveau joueur. `TACTILE=1 LARGEUR=750 HAUTEUR=332` devant n'importe quel test : téléphone.
- `lune run tests/partie icones` puis `node outils/attaques/apercu/icones.cjs vip argent2 …` : vignette de chaque article Robux, dans /tmp/icones.
- `lune run tests/partie sons 5 Final` : partition d'un coup, seconde par seconde (rareté, attaque).
- Décor : modèles originaux faits dans Blender par script. Effets et interface : dessinés par le code.
