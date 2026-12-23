"""Construit le squelette de la carte (carte/Carte.model.json) : les 8 emplacements de mur et le point d'apparition.
Le reste du village est pose par src/serveur/Carte.luau au lancement. Usage : python3 outils/generer_carte.py"""
import json, os
NB, PAS, Z, SOL = 8, 40, -170, 0.5
def part(nom, pos, taille, classe="Part", **plus):
    return {"Name": nom, "ClassName": classe, "Properties": {"Size": list(taille), "CFrame": {"CFrame": {"position": list(pos), "orientation": [[1, 0, 0], [0, 1, 0], [0, 0, 1]]}},
            "Anchored": True, "Transparency": 1, "CanQuery": False, "CanTouch": False, "TopSurface": "Smooth", "BottomSurface": "Smooth", **plus}, "Children": []}
places = []
for i in range(NB):
    x = (i+1-(NB+1)/2)*PAS          # le bas du repere = le pied du mur, pose sur le socle
    places.append({"Name": str(i+1), "ClassName": "Folder", "attributes": {"Proprio": 0, "IdMur": 0}, "Children": [
        part("Repere", (x, SOL+.9, Z), (18, 1, 1), CanCollide=False), part("Barriere", (x, 8, Z-1.6), (PAS, 16, 1), CollisionGroup="Murs")]})
# les joueurs arrivent au bord de la place, face au grand arbre et aux murs
carte = {"ClassName": "Folder", "Children": [{"Name": "Emplacements", "ClassName": "Folder", "Children": places},
         part("Depart", (0, SOL+.05, 58), (16, .1, 10), "SpawnLocation", Neutral=True, Duration=0)]}
json.dump(carte, open(os.path.join(os.path.dirname(__file__), "..", "carte", "Carte.model.json"), "w"), separators=(",", ":"))
