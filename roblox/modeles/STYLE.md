# Style visuel : village japonais féodal au coucher de soleil (version 2)

Références fournies par Charles : `references/*.jpeg`. **Les regarder avant de modéliser.** On en reprend l'ambiance, la densité et les couleurs ; on ne copie ni logo, ni personnage, ni bâtiment précis d'une oeuvre existante.

- **Ambiance** : fin de journée calme. Lumière rasante orangée, ombres violettes, fenêtres et lanternes déjà allumées, brume rose, pétales dans l'air.
- **Couleurs** : sol ocre orangé, bois sombres chauds, laque rouge, toits bleu nuit violacé, feuillages rose à violet, lueurs jaune d'or. **Aucune grande surface blanche ni grise** (le plus clair : CREME). Aucun noir pur : l'encre est ENCRE_CHAUDE. Palette « coucher de soleil » dans `atelier.py`.
- **Peint à la main** : dégradés verticaux (`bas=OCRE`, `haut=violet`), arêtes usées plus claires (`usure=0.5`), fil du bois, taches, rangs de tuiles. L'ombre reste nette.
- **Trait** : fin et coloré (`encre=A.ENCRE_CHAUDE`, trait 0,03 à 0,05). Contour extérieur léger (0,04 à 0,06) sur les objets proches, aucun (`contour=0`) sur bâtiments, arbres et lointain. Les murs à casser gardent un contour plus fort : ils doivent ressortir.
- **Détail** : trois niveaux toujours présents. Grande silhouette (toits très courbes, débords exagérés), éléments moyens (poutres, balcons, auvents, volets), petits accessoires (cordes nouées, tonneaux, enseignes, tuiles faîtières, chevrons, lanternes).
- **Lueurs** : fenêtres et papier de lanternes dans un maillage séparé via `A.finaliser_lueur(nom, objets)`, exporté avec le reste.
- **Échelle** : 1 unité = 1 stud, personnage = 5 studs, portes de 8 de haut minimum. Face vers -Y, pied à z = 0, centré.
- **Budget** : moins de 20 000 triangles par maillage (limite Roblox). Accessoire 300 à 1 500, étal ou arbre 3 000 à 9 000, bâtiment 6 000 à 16 000. Texture 1024 maximum.
- **Droits** : tout est modélisé par nos scripts. Aucun fichier extérieur.
