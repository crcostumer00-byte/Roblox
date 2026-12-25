"""Le héros : corps du joueur quand Roblox refuse son avatar. Un combattant de dessin animé, volumes adoucis, un modèle par membre R15.
Repère d'un membre : son centre, aux tailles R15 de base (torse 2 x 1,6 x 1), face vers -z. La peau est blanche : le jeu la teinte.
python3 heros.py : écrit src/modeles/heros.txt et sortie/heros.npz (assemblé, pour montrer.py)."""
import os, numpy as np
from poing import A, capsule, oeuf, boite, u, tour, grille, maille, normales, ombre, main as poing_main
import format
ICI = os.path.dirname(os.path.abspath(__file__))
c = lambda *x: np.array(x, float) / 255
VESTE, OR, CREME, CREME2, CEINT, BANDEAU, CHEV, NOIR, BLANC, SEM = c(44, 84, 168), c(240, 180, 70), c(236, 226, 208), c(214, 200, 178), c(196, 52, 46), c(206, 48, 44), c(44, 34, 48), c(26, 22, 32), c(252, 250, 246), c(58, 52, 70)
IRIS = c(74, 44, 40)
def tore(P, ce, R, r, ax=1.0, M=None):  # anneau autour de y ; ax : aplatissement en z
    q = P - A(*ce); q = q @ M if M is not None else q; return np.hypot(np.hypot(q[..., 0], q[..., 2] / ax) - R, q[..., 1]) - r
def cone(P, a, b, r): return capsule(P, a, b, r, .015)
moins = lambda a, b: np.maximum(a, -b)
def helice(P, d, ax, pas, e): t = np.arctan2(P[..., 2], P[..., 0]) / (2 * np.pi); f = ((P[..., ax] + pas * t) / pas) % 1; return d - e * (1 - .55 * f) * np.clip(f * 8, 0, 1)

def tete(P):
    p = u(oeuf(P, (0, .10, .02), (.80, .76, .76)), oeuf(P, (0, -.26, -.10), (.60, .46, .60)), .30)
    p = u(p, capsule(P, (0, -.5, .06), (0, -.92, .06), .30, .30), .12)
    for s in (-1, 1): p = u(p, oeuf(P, (s * .80, -.06, .06), (.13, .21, .16)), .06)
    p = u(p, oeuf(P, (0, -.17, -.74), (.07, .06, .07)), .08)
    h = np.maximum(oeuf(P, (0, .20, .08), (.88, .80, .84)), -(P[..., 1] * .8 + P[..., 2] * .95 + .16))
    M = [((0, .75, .1), (.1, 1.55, .25), .34), ((.38, .66, .1), (.72, 1.35, .3), .32), ((-.38, .66, .1), (-.66, 1.42, .2), .32), ((.62, .4, .3), (1.2, .9, .6), .30), ((-.62, .4, .3), (-1.18, .98, .5), .30),
         ((0, .6, .5), (.05, 1.15, 1.15), .36), ((.4, .3, .6), (.72, .55, 1.3), .32), ((-.4, .3, .6), (-.74, .6, 1.25), .32), ((0, .05, .7), (0, -.1, 1.32), .36), ((.42, -.2, .5), (.66, -.6, .95), .26), ((-.42, -.2, .5), (-.62, -.62, .92), .26), ((0, -.3, .6), (.03, -.8, .9), .28),
         ((.1, .74, -.42), (.36, .44, -1.0), .24), ((-.2, .74, -.42), (-.12, .36, -.98), .24), ((.46, .62, -.34), (.80, .34, -.72), .22), ((-.5, .62, -.34), (-.84, .30, -.70), .24), ((-.02, .86, -.1), (-.3, 1.3, -.5), .26)]
    for a, b, r in M: h = u(h, cone(P, a, b, r), .07)
    ban = np.maximum(np.minimum(p, oeuf(P, (0, .12, .04), (.84, .80, .80))) - .055, np.abs(P[..., 1] - .33 + .10 * P[..., 2]) - .125)
    r = [("peau", None, p), ("tenue", CHEV, h), ("tenue", BANDEAU, ban), ("tenue", BANDEAU, oeuf(P, (0, .24, .90), (.17, .13, .11)))]
    for s in (-1, 1):
        r += [("tenue", BLANC, oeuf(P, (s * .295, -.035, -.655), (.185, .225, .095))), ("tenue", IRIS, oeuf(P, (s * .275, -.055, -.715), (.115, .165, .055))), ("tenue", NOIR, oeuf(P, (s * .272, -.055, -.742), (.066, .105, .042))),
              ("tenue", BLANC, oeuf(P, (s * .272 + .045, .025, -.775), (.036, .042, .022))),
              ("tenue", NOIR, np.minimum(capsule(P, (s * .12, .165, -.735), (s * .32, .20, -.72), .024, .036), capsule(P, (s * .32, .20, -.72), (s * .50, .09, -.60), .036, .018))),
              ("tenue", CHEV, capsule(P, (s * .10, .235, -.765), (s * .47, .355, -.67), .042, .030))]
    r.append(("tenue", c(120, 48, 48), capsule(P, (-.12, -.415, -.665), (.13, -.40, -.665), .018, .024)))
    return r
def torse(P):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]; k = np.clip((y + .8) / 1.4, 0, 1); q = P / np.stack([.70 + .30 * k, np.ones_like(k), .86 + .14 * k], -1)
    d = boite(q, (0, 0, 0), (.93, .84, .47), .34) * .8; d = u(d, oeuf(P, (.36, .30, -.30), (.42, .32, .24)), .16); d = u(d, oeuf(P, (-.36, .30, -.30), (.42, .32, .24)), .16)
    peau = np.maximum(d - .0, -1 - y); ouv = np.abs(x) - .02 - .52 * np.clip((y + .26) / 1.0, 0, 1.2) + np.clip(-(y + .26), 0, 1) * 3      # échancrure en V
    v = moins(d - .055, np.maximum(ouv, z)); col = np.maximum(d - .10, np.maximum(np.abs(ouv) - .055, np.maximum(z + .05, -.24 - y)))
    dos = np.maximum(np.abs(d - .085) - .02, np.maximum(np.hypot(x, y - .16) - .36, .1 - z)); s = np.maximum(d - .095, np.abs(y + .70) - .15)
    trap = u(capsule(P, (-.5, .72, .05), (0, .92, .06), .16, .24), capsule(P, (0, .92, .06), (.5, .72, .05), .24, .16), .1); peau = u(peau, trap, .1)
    return [("peau", None, peau), ("tenue", VESTE, v), ("tenue", OR, col), ("tenue", OR, dos), ("tenue", CEINT, s)]
def bassin(P):
    d = boite(P, (0, -.04, 0), (.80, .34, .46), .26); s = np.maximum(d - .085, np.maximum(P[..., 1] - .30, .02 - P[..., 1]))
    n = np.minimum(oeuf(P, (.22, .10, -.55), (.17, .15, .12)), oeuf(P, (.22, .10, -.55), (.1, .19, .14)))
    return [("tenue", CREME, d), ("tenue", CEINT, s), ("tenue", CEINT, n)]
def bras(P, s):
    d = u(capsule(P, (-s * .12, .30, 0), (0, -.45, 0), .43, .335), oeuf(P, (-s * .10, .26, 0), (.50, .46, .46)), .1); d = u(d, oeuf(P, (0, -.02, -.14), (.32, .34, .30)), .1); d = u(d, capsule(P, (0, -.4, 0), (0, -.62, 0), .325, .30), .08)
    m = np.maximum(np.maximum(d - .06, .06 - P[..., 1] - s * P[..., 0] * .22), -.62 - P[..., 0] * s * 1.0); o = np.maximum(d - .095, np.abs(P[..., 1] + s * P[..., 0] * .22 - .06) - .05)
    return [("peau", None, d), ("tenue", VESTE, m), ("tenue", OR, o)]
def avant(P, s):
    d = u(capsule(P, (0, .42, 0), (0, -.52, 0), .315, .27), oeuf(P, (s * .04, .16, .02), (.385, .46, .37)), .12); w = np.maximum(helice(P, d, 1, .19, .06), np.maximum(P[..., 1] - .10, -.60 - P[..., 1]))
    return [("peau", None, d), ("tenue", CREME, w)]
def main_(P, s):  # le poing de l'onde, retourné comme une main qui pend : phalanges en bas, pouce devant
    e = 5.7 / 1.0; Q = np.stack([P[..., 2], P[..., 0] * s, P[..., 1] + .02], -1) * e; Q = Q * A(1, 1, 1) - A(0, 0, -.2)
    d = np.maximum(poing_main(Q), Q[..., 2] - 3.4) / e; w = np.maximum(d - .035, np.abs(P[..., 1] - .33) - .17); return [("peau", None, d), ("tenue", CREME, w)]
def cuisse(P, s):
    d = u(capsule(P, (0, .42, 0), (0, -.42, 0), .455, .47), oeuf(P, (s * .03, -.05, .02), (.50, .62, .50)), .15); f = .018 * np.sin(np.arctan2(P[..., 2], P[..., 0]) * 5 + P[..., 1] * 3); return [("tenue", CREME, d + f)]
def jambe(P, s):
    d = u(capsule(P, (0, .44, 0), (0, .02, 0), .46, .40), oeuf(P, (0, -.02, .03), (.47, .28, .47)), .12); f = .02 * np.sin(np.arctan2(P[..., 2], P[..., 0]) * 7 + P[..., 1] * 2) * np.clip(.6 - P[..., 1], 0, 1)
    b = capsule(P, (0, -.15, 0), (0, -.62, 0), .27, .245); return [("tenue", CREME, d + f), ("tenue", CREME2, helice(P, b, 1, .15, .07)), ("tenue", CEINT, np.maximum(b - .10, np.abs(P[..., 1] + .245) - .045))]
def pied(P, s):
    d = u(oeuf(P, (0, .03, -.32), (.36, .20, .46)), oeuf(P, (0, .10, .10), (.31, .27, .36)), .15); d = np.maximum(d, -.10 - P[..., 1]); d = u(d, capsule(P, (0, .15, .06), (0, .36, .04), .27, .27), .1); d = np.maximum(d, P[..., 1] - .36)
    b = np.maximum(np.minimum(oeuf(P * A(1, 0, 1), (0, 0, -.32), (.40, .4, .50)), u(oeuf(P * A(1, 0, 1), (0, 0, .10), (.35, .4, .41)), oeuf(P * A(1, 0, 1), (0, 0, -.32), (.40, .4, .50)), .2)), np.abs(P[..., 1] + .13) - .085)
    l = np.maximum(d - .03, np.maximum(np.abs(((P[..., 2] + .52) / .15) % 1 - .5) * .15 - .032, np.maximum(np.abs(P[..., 0]) - .17, np.maximum(-.02 - P[..., 1], np.maximum(-.60 - P[..., 2], P[..., 2] + .08)))))
    return [("tenue", SEM, d), ("tenue", BLANC, b - .02), ("tenue", OR, l), ("tenue", OR, np.maximum(d - .04, np.abs(P[..., 1] - .33) - .05))]
def pan(P): # bout de tissu (bandeau, ceinture) : un segment, suspendu à son bord haut
    return [("tenue", BLANC, boite(P, (0, -.25, 0), (.13, .28, .028), .026))]

MEMBRES = { # nom: (fonction, boîte, pas, budget, place dans le corps assemblé)
    "Head": (tete, (-1.35, -1.05, -1.15), (1.35, 1.7, 1.5), .032, 5200, (0, 2.62, 0)), "UpperTorso": (torse, (-1.15, -1, -.8), (1.15, 1.25, .8), .034, 2600, (0, 1, 0)), "LowerTorso": (bassin, (-1, -.5, -.8), (1, .45, .7), .034, 900, (0, 0, 0)),
    "UpperArm": (bras, (-.75, -1, -.6), (.75, .85, .6), .032, 1100, (1.5, 1.169, 0)), "LowerArm": (avant, (-.55, -.85, -.55), (.55, .8, .55), .028, 1300, (1.5, .576, 0)), "Hand": (main_, (-.55, -.75, -.65), (.55, .6, .65), .022, 1900, (1.5, -.05, 0)),
    "UpperLeg": (cuisse, (-.7, -1, -.7), (.7, 1, .7), .034, 700, (.5, -.621, 0)), "LowerLeg": (jambe, (-.65, -.95, -.65), (.65, 1, .65), .03, 1300, (.5, -1.401, 0)), "Foot": (pied, (-.5, -.35, -.95), (.5, .5, .6), .026, 1500, (.5, -2.049, 0)), "Pan": (pan, (-.2, -.6, -.1), (.2, .1, .1), .012, 60, None)}

def sculpter():
    pieces, montre = [], []
    for nom, (f, bas, haut, pas, budget, ou) in MEMBRES.items():
        L, P = grille(A(*bas), A(*haut), pas); cotes = [("", 1)] if ou is None or ou[0] == 0 else [("Right", 1)]
        for cote, s in cotes:
            corps = [(a, k, d.astype("f4")) for a, k, d in (f(P) if not cote else f(P, s))]; tout = np.min([d for _, _, d in corps], 0); g = {}
            aires = [max(1, (np.abs(d) < pas * 2).sum() * 1.0) for _, _, d in corps]; total = sum(aires)
            for (a, k, d), aire in zip(corps, aires):
                v, t = maille(np.pad(d, 1, constant_values=1), L, pas, max(60, int(budget * aire / total)), A(*bas) - pas); n = normales(v, t); o = ombre(tout, A(*bas), pas, v, n)
                seen = map_ext(tout, A(*bas), pas, v) ; garde = (seen > -.11)[t].any(1); t = t[garde]                      # sous une autre matière : invisible
                if len(t) == 0: continue
                w, i = np.unique(t, return_inverse=True); v, o = v[w], o[w]; t = i.reshape(-1, 3)
                q = (.60 + .40 * o)[:, None] * np.ones((1, 3)); q *= A(1, .96, .95) ** ((1 - o)[:, None] * 2); q = q * k if k is not None else q
                g.setdefault(a, []).append((v, np.clip(q, 0, 1), t))
            for a, l in g.items():
                n = np.cumsum([0] + [len(x[0]) for x in l]); v, k, t = np.vstack([x[0] for x in l]), np.vstack([x[1] for x in l]), np.vstack([x[2] + m for x, m in zip(l, n)])
                pieces.append((nom + ":" + a, "SmoothPlastic", np.ones(3), v, t, k))
                if ou is not None:
                    montre.append((a, v + A(*ou), t, k))
                    if cote: montre.append((a, v * A(-1, 1, 1) + A(-ou[0], ou[1], ou[2]), t[:, ::-1], k))
    return pieces, montre
def map_ext(F, bas, pas, v):
    from scipy.ndimage import map_coordinates; return map_coordinates(F, ((v - bas) / pas).T, order=1, mode="nearest")

if __name__ == "__main__":
    p, m = sculpter(); print(sum(len(x[4]) for x in p), {x[0]: len(x[4]) for x in p})
    np.savez_compressed(ICI + "/sortie/heros.npz", n=len(m), **{f"{a}_{i}": x for i, (nom, v, t, k) in enumerate(m) for a, x in (("nom", nom), ("mat", "SmoothPlastic"), ("c", c(236, 184, 146) if nom == "peau" else np.ones(3)), ("v", v + A(0, 2.4, 0)), ("t", t), ("s", k))})
    print(format.ecrire(ICI + "/../../src/modeles/heros.txt", p))
