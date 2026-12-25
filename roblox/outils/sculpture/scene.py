"""Objets de la mise en scène, en volumes adoucis : œuf (deux moitiés à bord en zigzag), socle rond, anneau d'air, bouffée de poussière.
Les pièces sont blanches : le jeu les teinte. python3 scene.py : écrit src/modeles/{oeuf,socle,anneau,bouffee}.txt et sortie/*.npz."""
import os, numpy as np
from poing import A, capsule, oeuf, boite, u, tour, grille, maille, normales, ombre
import format
ICI = os.path.dirname(os.path.abspath(__file__)); pi = np.pi
BL = np.ones(3)

def sortir(nom, liste, coin, haut, pas, montre=None, creux=True):
    """liste : (nom, champ(P), couleur, matière, triangles, ombrée)"""
    L, P = grille(A(*coin), A(*haut), pas); bas = A(*coin); champs = [x[1](P) for x in liste]; tout = np.min([d for d, x in zip(champs, liste)], 0); r = []
    for d, (n, _, k, mat, budget, omb) in zip(champs, liste):
        v, t = maille(np.pad(d.astype("f4"), 1, constant_values=1), L, pas, budget, bas - pas); N = normales(v, t); q = np.ones((len(v), 3)) * k
        if omb: oc = ombre(tout, bas, pas, v, N); q = q * (.62 + .38 * oc)[:, None]
        r.append((n, mat, BL, v, t, np.clip(q, 0, 1)))
    np.savez_compressed(f"{ICI}/sortie/{nom}.npz", n=len(r), **{f"{a}_{i}": x for i, p in enumerate(r) for a, x in zip(("nom", "mat", "c", "v", "t", "s"), (p[0], p[1], (montre or {}).get(p[0], p[2]), *p[3:]))})
    print(nom, [(p[0], len(p[4])) for p in r], format.ecrire(f"{ICI}/../../src/modeles/{nom}.txt", r))

# ---- l'œuf : 4,3 de haut, posé en y = 0
def coque(P, gros=0.0):
    y = P[..., 1] - 1.95; k = np.where(y > 0, 1.0 / 2.42, 1.0 / 2.0); r = np.hypot(P[..., 0], P[..., 2]); q = np.hypot(r / 1.62, y * k * 1.0)
    return (q - 1) * 1.62 - gros
def bord(P):  # la ligne de cassure, en zigzag : positif au-dessus
    a = np.arctan2(P[..., 2], P[..., 0]); z = np.abs(((a / (2 * pi) * 9) % 1) - .5) * 4 - 1
    return P[..., 1] - 2.28 - z * .24
def vide(P, d): return np.maximum(d, -(d + .16))
TACHES = [(.3, 1.2, .46), (1.5, .75, .34), (2.4, 1.55, .5), (3.6, .95, .42), (4.6, 1.6, .40), (5.6, .62, .34), (.9, 2.95, .42), (2.1, 3.35, .30), (3.1, 2.85, .46), (4.2, 3.4, .34), (5.2, 2.95, .44), (0, 3.72, .24)]
def taches(P):
    d = None
    for a, y, r in TACHES:
        e = 1.62 * np.sqrt(max(0, 1 - ((y - 1.95) / (2.42 if y > 1.95 else 2.0)) ** 2)); x = oeuf(P, (np.cos(a) * e, y, np.sin(a) * e), (r, r * 1.12, r)); d = x if d is None else np.minimum(d, x)
    return d
bas = lambda P: np.maximum(vide(P, coque(P)), bord(P) * .8)
haut = lambda P: np.maximum(vide(P, coque(P)), -bord(P) * .8)
sortir("oeuf", [
    ("bas:coque", bas, BL, "SmoothPlastic", 1500, True), ("haut:coque", haut, BL, "SmoothPlastic", 1500, True),
    ("bas:motif", lambda P: np.maximum(np.maximum(coque(P, .035), -coque(P, -.05)), np.maximum(taches(P), bord(P) * .8 + .02)), BL, "SmoothPlastic", 1100, True),
    ("haut:motif", lambda P: np.maximum(np.maximum(coque(P, .035), -coque(P, -.05)), np.maximum(taches(P), -bord(P) * .8 + .02)), BL, "SmoothPlastic", 1100, True),
], (-1.8, -.2, -1.8), (1.8, 4.6, 1.8), .05, {"bas:coque": A(1, .93, .86), "haut:coque": A(1, .93, .86), "bas:motif": A(1, .5, .6), "haut:motif": A(1, .5, .6)})

# ---- le socle : rayon 1, dessus en y = 0
def disque(P, r, y, h, e): R = np.hypot(P[..., 0], P[..., 2]); q = np.stack([R - r, np.abs(P[..., 1] - y) - h], -1) + e; return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - e
def tore(P, r, y, e): return np.hypot(np.hypot(P[..., 0], P[..., 2]) - r, P[..., 1] - y) - e
sortir("socle", [
    ("base", lambda P: u(disque(P, .98, -.20, .075, .05), disque(P, .84, -.075, .075, .03), .03), BL, "SmoothPlastic", 1500, True),
    ("dessus", lambda P: disque(P, .70, -.02, .03, .02), BL, "SmoothPlastic", 500, False),
    ("cercle1", lambda P: tore(P, .915, -.122, .022), BL, "Neon", 700, False), ("cercle2", lambda P: tore(P, .76, .004, .016), BL, "Neon", 700, False),
], (-1.1, -.32, -1.1), (1.1, .1, 1.1), .022, {"base": A(.35, .3, .5), "dessus": A(.9, .85, .95), "cercle1": A(1, .8, .3), "cercle2": A(1, .8, .3)})

# ---- anneau d'air : lame fine vers l'extérieur, rayon 1, à plat (axe y)
def lame(P): R = np.hypot(P[..., 0], P[..., 2]); x = R - .93; return np.maximum(np.abs(P[..., 1]) - .05 * np.clip((.07 - x) / .15, 0, 1) + .012, np.maximum(x - .07, -.08 - x))
sortir("anneau", [("anneau", lame, BL, "SmoothPlastic", 1100, False)], (-1.08, -.12, -1.08), (1.08, .12, 1.08), .02)

# ---- bouffée de poussière : des boules fondues
def nuee(P):
    d = None
    for x, y, z, r in ((0, .02, 0, .36), (.30, -.05, .08, .25), (-.27, -.03, -.10, .27), (.06, .22, -.06, .25), (-.06, -.06, .28, .24), (.10, -.04, -.29, .22)): q = oeuf(P, (x, y, z), (r, r, r)); d = q if d is None else u(d, q, .06)
    return d
sortir("bouffee", [("bouffee", nuee, BL, "SmoothPlastic", 260, True)], (-.7, -.55, -.7), (.7, .65, .7), .04)
