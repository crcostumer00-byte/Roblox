"""Construit le squelette de la carte (carte/Carte.model.json) : les 6 emplacements de torii et le point d'apparition.
Le reste du village est pose par src/serveur/Carte.luau au lancement. Usage : python3 outils/generer_carte.py"""
import json, os
XT, Z, SOL = (-290, -182, -74, 74, 182, 290), -260, 0.5  # memes valeurs que modeles/plan.py
def part(nom, pos, taille, classe="Part", **plus):
    return {"Name": nom, "ClassName": classe, "Properties": {"Size": list(taille), "CFrame": {"CFrame": {"position": list(pos), "orientation": [[1, 0, 0], [0, 1, 0], [0, 0, 1]]}},
            "Anchored": True, "Transparency": 1, "CanQuery": False, "CanTouch": False, "TopSurface": "Smooth", "BottomSurface": "Smooth", **plus}, "Children": []}
places = []
for i, x in enumerate(XT):           # le bas du repere = le pied du torii, pose sur le socle
    a = (x+(XT[i-1] if i else x-130))/2; b = (x+(XT[i+1] if i+1 < len(XT) else x+130))/2
    places.append({"Name": str(i+1), "ClassName": "Folder", "attributes": {"Proprio": 0}, "Children": [
        part("Repere", (x, SOL+.9, Z), (36, 1, 1), CanCollide=False), part("Barriere", ((a+b)/2, 15, Z-3.2), (b-a, 30, 1), CollisionGroup="Murs")]})
# les joueurs arrivent au bord de la place, face au grand arbre et aux murs
carte = {"ClassName": "Folder", "Children": [{"Name": "Emplacements", "ClassName": "Folder", "Children": places},
         part("Depart", (0, SOL+.05, 58), (16, .1, 10), "SpawnLocation", Neutral=True, Duration=0)]}
json.dump(carte, open(os.path.join(os.path.dirname(__file__), "..", "carte", "Carte.model.json"), "w"), separators=(",", ":"))
