# Poing Final (jeu Roblox)

Un mur, un coup de poing. Chaque mur est d'une matière différente du précédent. Village japonais au coucher
de soleil : place et grand arbre, rue du marché, bureau de change, pavillon VIP, 8 torii avec un mur à casser.

## Installer le village dans Studio

1. Ouvrir `dist/PoingFinal.rbxl`, puis File > Save to Roblox (les images importées appartiennent alors au bon jeu).
2. File > Import : choisir les 5 fichiers `1_Decor` à `5_Murs` (.glb) et garder les réglages par défaut.
3. Appuyer sur Play. Le serveur range les morceaux et pose le village. Un message `[Carte]` dans la sortie dit
   s'il en manque.

- `dist/PoingFinal.rbxl` : le jeu, à ouvrir avec Roblox Studio.
- `src/partage/Config.luau` : tous les réglages. `src/partage/Matieres.luau` : les matières.
- `src/serveur` : murs, dégâts, pièces, sauvegarde (le serveur décide de tout).
- `src/serveur/Carte.luau` : pose le village. `src/partage/Plan.luau` et `Catalogue.luau` sont écrits par `modeles/kits.py`.
- `modeles/` : scripts Blender. `plan.py` = où va chaque objet, `kits.py` = fichiers à importer, `assembler.py` = images de contrôle.
- `src/partage/Casse.luau` : façon de se briser de chaque matière. `src/client/Spectacle.luau` : effets propres à chaque attaque. `src/client/Sons.luau` : sons.
- `src/partage/Objets.luau` : attaques et gants à débloquer (prix, bonus, règles d'achat). `src/client/Boutique.luau` : la boutique ; `Gants.luau` : dessin des gants ; `Figurine.luau` : combattant des vitrines.
- `src/client` : animations, casse des murs, effets, interface.
- `outils/generer_carte.py` : emplacements des murs et point d'arrivée.
- `outils/attaques/attaques.py` : poses et caméras des 7 attaques, écrit `src/partage/Attaques.luau`. `outils/attaques/apercu` : rendu vidéo hors Roblox.

Reconstruire : `python3 outils/generer_carte.py && rojo build -o dist/PoingFinal.rbxl`
Les modèles déjà importés sur Roblox sont dans `carte/village/` et entrent dans ce fichier. Après un nouvel import : enregistrer la place, puis `lune run outils/extraire_village place.rbxl`.
Tester hors Studio : `lune run tests/tests`

## Crédits

- Attaques : animations originales, écrites en poses clés par script.
- Sons : effets « (SFX) » publiés par Roblox sur le Creator Store, avec secours `rbxasset://sounds/`.
- Décor : modèles originaux faits dans Blender par script. Effets et interface : dessinés par le code.
