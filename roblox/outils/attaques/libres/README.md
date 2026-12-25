# Animations libres de droits

| Clips du jeu | Source | Licence |
| --- | --- | --- |
| Repos, Marche, Course, PoingD, PoingG, PiedD, PiedG | Quaternius (quaternius.com), personnage « Adventurer » | CC0 1.0 (domaine public) |
| Saut, Chute, Reception | Quaternius, personnage « Astronaut » | CC0 1.0 (domaine public) |
| Kata (essai 135_02), Danse (essai 85_14) | Carnegie Mellon University, mocap.cs.cmu.edu | usage libre, commercial compris |

Les données de capture viennent de mocap.cs.cmu.edu, base créée avec un financement de la NSF (EIA-0196217).

Refaire `src/partage/Mouvements.luau` : paquets npm `@netforge/asset-library-files` (modèles de Quaternius) et `jp.keijiro.cmu-mocap` (captures en FBX).

1. `npm i meshoptimizer`, puis `node decompresser.mjs adventurer.glb S/adv.json` et `node decompresser.mjs astronaut.glb S/astro.json`.
2. Avec `bpy` : `python3 capture.py 135_02.fbx S/135_02.pkl`, `python3 capture.py 85_14.fbx S/85_14.pkl`, `python3 capture.py --repos Base.fbx S/base.pkl`.
3. `python3 convertir.py S`.
