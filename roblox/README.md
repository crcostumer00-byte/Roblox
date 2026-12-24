# Poing Final (jeu Roblox)

Un coup de poing envoie une onde de choc. Plus le curseur est bien placé au centre de la cible, plus l'onde traverse
de biomes (10 en tout). Elle s'arrête sur un œuf : la créature qui en sort rejoint l'enclos et rapporte de l'argent.
Village japonais au coucher de soleil : place et grand arbre, rue du marché, boutique, pavillon VIP, 8 torii.

## Commandes

- Maintenir le clic (ou F, ou le bouton rouge) devant son torii : viser. Relâcher : frapper. S : annuler.
- E sur le mannequin : s'entraîner (portée). 1 à 7 : choisir l'attaque. B : boutique.
- Dans Studio : Boutique > Dés > TEST STUDIO multiplie l'argent et la portée (la partie n'est alors plus sauvegardée).

## Fichiers

- `dist/PoingFinal.rbxl` : le jeu, à ouvrir avec Roblox Studio.
- `src/partage` : règles sans objet Roblox. `Config` (réglages), `Economie` (précision, portée, dés, mannequins),
  `Biomes`, `Creatures`, `Objets` (attaques et gants), `Quetes` (quêtes du jour, gains hors ligne), `Attaques` (poses et caméras, écrit par `outils/attaques/attaques.py`).
- `src/serveur` : `Serveur` décide de tout, `Sauvegarde`, `Classement` (scores de tous les joueurs), `Carte` (pose le village selon `Plan` et `Catalogue`).
- `src/client` : `Client` (déroulé), `Visee` (lunette), `Voyage` (onde, dés, révélation), `Monde` (couloir des biomes),
  `Ville` (village, grand-rue, montagnes, cascades et ciel dessinés en pièces simples ; reprend seul les modèles importés de `Carte` s'ils se chargent),
  `Bestiaire` (créatures), `Enclos`, `Interface` (dont `penche`, le bouton penché du menu et de la boutique), `Boutique`, `Index`, `MesCreatures`, `MesQuetes`, `Palmares` (classement), `Poing`, `Spectacle`, `Effets`, `Sons`.
- `modeles/` : scripts Blender du village. `outils/attaques/apercu/ecran.cjs` : image de l'écran hors Roblox.

- `outils/sculpture/` : sculptures Blender (gants, créatures, plantes, falaises). `lune run outils/sculpture/exporter`, puis `python3 modeles.py [nom…]` dans ce dossier (`pip install bpy numpy scikit-image`) ; image : `python3 montrer.py sortie.png nom…`.
- `src/modeles/` : les sculptures en texte. `client/Maillages` en fait des maillages au démarrage (aucun import). Si Roblox refuse, le jeu garde ses formes simples et affiche l'erreur dans Studio. Les gants sont fabriqués après le reste, à la demande ; le gant gauche est le miroir du droit. Noms des pièces : `main`, `bras`, `halo` (tourne autour du poing), suffixe `ArcN` = couleur de l'arc-en-ciel décalée de N.
- `client/EffetsGants` : arc-en-ciel, ronde, particules, lumière et traînée des 25 gants (`effets` dans `Objets`). Pour un gant neuf : une ligne dans `Objets.gants`, un dessin dans `outils/sculpture/gants.py`.
- Jeu publié : activer « Allow Mesh / Image APIs ».

Reconstruire : `python3 outils/generer_carte.py && rojo build -o dist/PoingFinal.rbxl`
Tester hors Studio : `sh tests/lancer.sh`
Les modèles du village déjà importés sont dans `carte/village/`. Après un nouvel import : enregistrer la place, puis `lune run outils/extraire_village place.rbxl`.

## Crédits

- Attaques : animations originales, écrites en poses clés par script.
- Sons : effets « (SFX) » publiés par Roblox sur le Creator Store, avec secours `rbxasset://sounds/`.
- Décor : modèles originaux faits dans Blender par script. Effets et interface : dessinés par le code.
