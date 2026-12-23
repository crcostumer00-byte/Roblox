# Poing Final (jeu Roblox)

Un mur, un coup de poing. Chaque mur est d'une matière différente du précédent. Style manga.

- `dist/PoingFinal.rbxl` : le jeu, à ouvrir avec Roblox Studio.
- `src/partage/Config.luau` : tous les réglages. `src/partage/Matieres.luau` : les matières.
- `src/serveur` : murs, dégâts, pièces, sauvegarde (le serveur décide de tout).
- `src/client` : animations, casse des murs, effets, interface.
- `outils/generer_carte.py` : construit le décor. `outils/convertir_animations.py` : convertit les animations.

Reconstruire : `python3 outils/generer_carte.py && rojo build -o dist/PoingFinal.rbxl`
Tester hors Studio : `lune run tests/tests`

## Crédits

- Animations `Punch_Cross` et `Punch_Jab` : Universal Animation Library (Standard), Quaternius, CC0 1.0,
  https://quaternius.com/packs/universalanimationlibrary.html (fichier repris du paquet npm `@v12-engine/assets`).
- Sons : fichiers fournis avec Roblox (`rbxasset://sounds/`).
- Décor, effets et interface : dessinés par le code, sans image externe.
