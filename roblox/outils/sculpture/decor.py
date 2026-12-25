"""Décor du village en volumes adoucis : toriis laqués, corde tressée, guirlande de lampions.
Remplace, pour ces objets, les modèles réduits par ville.py (mêmes noms, mêmes dimensions). python3 decor.py [noms]"""
import os, sys, numpy as np
from poing import A, capsule, oeuf, boite, u, tour, grille, maille, normales, ombre
import format
ICI = os.path.dirname(os.path.abspath(__file__)); pi = np.pi
c = lambda *x: np.array(x, float) / 255
LAQUE, LAQUE2, NOIR, TUILE, OR, PIERRE, PIERRE2, PAILLE, PAPIER, MOUSSE = c(214, 62, 50), c(176, 42, 44), c(44, 34, 52), c(52, 72, 132), c(240, 184, 78), c(176, 168, 176), c(146, 138, 152), c(236, 200, 132), c(255, 246, 228), c(126, 176, 92)

def ecrire(nom, objets, coin, haut, pas, budget):
    """objets : (membre, couleur, champ, matière, poids)"""
    L, P = grille(A(*coin), A(*haut), pas); bas = A(*coin); D = [(m, k, f(P).astype("f4"), mat, w) for m, k, f, mat, w in objets]; tout = np.min([d[2] for d in D], 0); r = {}
    aire = [max(1, (np.abs(d[2]) < pas * 1.2).sum()) * d[4] for d in D]
    for (m, k, d, mat, _), a in zip(D, aire):
        v, t = maille(np.pad(d, 1, constant_values=1), L, pas, max(40, int(budget * a / sum(aire))), bas - pas); N = normales(v, t); oc = ombre(tout, bas, pas, v, N) if mat != "Neon" else np.ones(len(v))
        q = np.ones((len(v), 3)) * (k(v) if callable(k) else k)
        if mat != "Neon": q *= (.62 + .38 * oc)[:, None] * (.94 + .06 * N[:, 1:2])
        r.setdefault((m, mat, tuple(k) if mat == "Neon" else 0), []).append((v, np.clip(q, 0, 1), t))
    p = []
    for (m, mat, k), l in r.items():
        n = np.cumsum([0] + [len(x[0]) for x in l]); p.append((m, mat, A(*k) if mat == "Neon" else np.ones(3), np.vstack([x[0] for x in l]), np.vstack([x[2] + b for x, b in zip(l, n)]), np.ones((n[-1], 3)) if mat == "Neon" else np.vstack([x[1] for x in l])))
    np.savez_compressed(f"{ICI}/sortie/v-{nom}.npz", n=len(p), **{f"{a}_{i}": x for i, q in enumerate(p) for a, x in zip(("nom", "mat", "c", "v", "t", "s"), q)})
    print(nom, format.ecrire(f"{ICI}/../../src/modeles/v-{nom}.txt", p), flush=True)

def corde(P, l, h, z, r, creux):  # shimenawa : trois torons, grosse au milieu, qui pend
    x = np.clip(P[..., 0], -l, l); g = r * (.55 + .45 * np.cos(x / l * pi / 2) ** .8); y0 = h - creux * np.cos(x / l * pi / 2); d = None
    for k in range(3):
        a = k * 2 * pi / 3 + x * 1.15 / r * .9; q = np.hypot(P[..., 1] - y0 - np.cos(a) * g * .52, P[..., 2] - z - np.sin(a) * g * .52) - g * .60; d = q if d is None else np.minimum(d, q)
    return np.maximum(d * .8, np.abs(P[..., 0]) - l)
def pan(P, x, y, z, e):  # papier plié en éclair
    return np.min([boite(P, (x + dx * e, y - dy * e, z), (.36 * e, .30 * e, .10 * e), .04) for dx, dy in ((-.18, .2), (.18, .72), (-.18, 1.24), (.18, 1.76))], 0)
def torii(nom, l, h, d, budget, lampions=False):
    def piliers(P):
        s = np.abs(P[..., 0]); x = s - (l * .985 - P[..., 1] * .022); return np.maximum(np.hypot(x, P[..., 2]) - d * .60 + .05 * d * (P[..., 1] / h), np.maximum(-P[..., 1], P[..., 1] - h * .87))
    def socles(P): q = np.stack([np.abs(P[..., 0]) - l * .985, P[..., 1], P[..., 2]], -1); r = np.hypot(q[..., 0], q[..., 2]); return u(np.maximum(r - d * .98, np.abs(q[..., 1] - h * .012) - h * .016) , np.maximum(r - d * .84, np.abs(q[..., 1] - h * .035) - h * .022), .12) - .06
    def bagues(P): q = np.stack([np.abs(P[..., 0]) - (l * .985 - P[..., 1] * .022), P[..., 2]], -1); r = np.hypot(q[..., 0], q[..., 1]); return np.maximum(r - d * .68, np.abs(P[..., 1] - h * .105) - h * .05) - .04
    def ors(P): q = np.stack([np.abs(P[..., 0]) - (l * .985 - P[..., 1] * .022), P[..., 2]], -1); r = np.hypot(q[..., 0], q[..., 1]); return np.minimum(np.hypot(r - d * .69, P[..., 1] - h * .158) - d * .13, np.hypot(r - d * .57, P[..., 1] - h * .668) - d * .12)
    lev = lambda P, k: k * h * .045 * (np.abs(P[..., 0]) / (l * 1.42)) ** 2.4                                                      # la courbe des deux grandes poutres
    def poutre(P, y, demi, ep, prof, courbe):
        q = np.stack([np.abs(P[..., 0]) - demi - (P[..., 1] - y) * .28 * courbe, np.abs(P[..., 1] - y - lev(P, courbe)) - ep, np.abs(P[..., 2]) - prof], -1) + .12; return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - .12
    toit = lambda P: u(poutre(P, h * .955, l * 1.44, h * .017, d * .98, 1), poutre(P, h * .978, l * 1.45, h * .010, d * .62, 1), .1)
    def cannele(P): return toit(P) - .05 * np.clip(np.cos(P[..., 0] * 2 * pi / (l * .115)) * 1.6, 0, 1) * (P[..., 1] > h * .955)
    kas = lambda P: poutre(P, h * .908, l * 1.38, h * .030, d * .66, 1); nuki = lambda P: poutre(P, h * .72, l * 1.22, h * .024, d * .36, 0)
    coins = lambda P: np.maximum(np.minimum(nuki(P), 9) - .05, l * 1.16 - np.abs(P[..., 0]))
    plaque = lambda P: boite(P, (0, h * .805, 0), (d * .92, h * .068, d * .46), .12); cadre = lambda P: np.maximum(boite(P, (0, h * .805, 0), (d * 1.06, h * .080, d * .52), .14), -boite(P, (0, h * .805, 0), (d * .86, h * .060, d * 2), .1))
    soleil = lambda P: np.maximum(np.hypot(P[..., 0], P[..., 1] - h * .805) - h * .040, np.abs(P[..., 2]) - d * .52) - .03
    ficelle = lambda P: corde(P, l * .90, h * .655, d * .62, d * .30, h * .035)
    def noeuds(P): q = np.stack([np.abs(P[..., 0]), P[..., 1], P[..., 2]], -1); return u(oeuf(q, (l * .90, h * .650, d * .62), (d * .32, d * .42, d * .36)), capsule(q, (l * .90, h * .63, d * .62), (l * .90, h * .585, d * .62), d * .14, d * .30), .1)
    papiers = lambda P: np.min([pan(P, x * l, h * .640 - h * .032 * np.cos(x * pi / 2), d * .66, d * .56) for x in (-.56, -.19, .19, .56)], 0)
    o = [("corps", lambda v: LAQUE * (1.0 + .06 * (v[:, 1:2] / h - .5)), piliers, "SmoothPlastic", 1), ("corps", PIERRE2, socles, "SmoothPlastic", 1), ("corps", NOIR, bagues, "SmoothPlastic", .8), ("corps", OR, ors, "SmoothPlastic", 1.3), ("corps", TUILE, cannele, "SmoothPlastic", 1.1), ("corps", LAQUE, kas, "SmoothPlastic", 1), ("corps", LAQUE, nuki, "SmoothPlastic", .8), ("corps", OR, coins, "SmoothPlastic", .8),
         ("corps", NOIR, plaque, "SmoothPlastic", .6), ("corps", OR, cadre, "SmoothPlastic", 1), ("corps", OR, soleil, "SmoothPlastic", 1), ("corps", PAILLE, ficelle, "SmoothPlastic", 2.6), ("corps", PAILLE, noeuds, "SmoothPlastic", 1), ("corps", PAPIER, papiers, "SmoothPlastic", 1.2)]
    if lampions:
        def corps(P): q = np.stack([np.abs(P[..., 0]) - l * .43, P[..., 1], P[..., 2]], -1); return oeuf(q, (0, h * .50, d * .62), (1.7, 2.1, 1.7)) - .05 * np.cos((q[..., 1] - h * .5) * 5)
        def bouts(P): q = np.stack([np.abs(P[..., 0]) - l * .43, P[..., 1], P[..., 2]], -1); return np.min([np.maximum(np.hypot(q[..., 0], q[..., 2] - d * .62) - .95, np.abs(q[..., 1] - h * .5 - s * 1.95) - .22) for s in (-1, 1)] + [capsule(q, (0, h * .56, d * .62), (0, h * .62, d * .62), .09, .09), capsule(q, (0, h * .44, d * .62), (0, h * .40, d * .62), .12, .22)], 0)
        o += [("lueur", c(255, 186, 96), corps, "Neon", 1), ("corps", NOIR, bouts, "SmoothPlastic", 1)]
    ecrire(nom, o, (-l * 1.55, -.4, -d * 1.2), (l * 1.55, h * 1.06, d * 1.35), l * .0115, budget)

def guirlande():
    l = 19.5; fil = lambda x: -5 * (1 - (x / l) ** 2)
    P0 = [(i / 4.4 * l, fil(i / 4.4 * l) - 1.45) for i in range(-4, 5)]
    corde_ = lambda P: np.maximum(np.hypot((P[..., 1] - fil(P[..., 0])) * .9, P[..., 2]) - .085, np.abs(P[..., 0]) - l)
    lamp = lambda k: lambda P: np.min([oeuf(P, (x, y, 0), (.80, .98, .80)) for i, (x, y) in enumerate(P0) if i % 2 == k], 0)
    bouts = lambda P: np.min([np.maximum(np.hypot(P[..., 0] - x, P[..., 2]) - .44, np.abs(P[..., 1] - y - s * .92) - .11) for x, y in P0 for s in (-1, 1)] + [capsule(P, (x, y - 1, 0), (x, y - 1.55, 0), .05, .12) for x, y in P0], 0)
    ecrire("Guirlande", [("corps", NOIR, corde_, "SmoothPlastic", 1), ("corps", NOIR, bouts, "SmoothPlastic", 1), ("lueur", c(255, 186, 96), lamp(0), "Neon", 1), ("lueur", c(255, 120, 82), lamp(1), "Neon", 1)], (-19.8, -8.4, -1), (19.8, .4, 1), .10, 1500)

def fleche():  # flèche au sol du chemin guidé : un chevron arrondi, pointe vers -z
    ch = lambda P: np.maximum(np.min([capsule(P * A(1, 0, 1), (0, 0, -1.0), (s * 2.7, 0, .95), .55, .55) for s in (-1, 1)], 0), np.abs(P[..., 1] - .06) - .09) - .02
    ecrire("Fleche", [("corps", np.ones(3), ch, "SmoothPlastic", 1)], (-3.6, -.2, -2), (3.6, .4, 2), .07, 420)

def dallage():  # seuil du lancement : cadre sombre et grandes dalles plates aux bords coupés
    from cubes import boite as pave
    V, F, C = [], [], []; g = np.random.default_rng(4)
    def bloc(x, z, a, b, h, k, e=.05):
        P, T, N, _ = pave(A(x, h / 2, z), np.eye(3), A(a, h / 2, b), e, [1, 1, 0, 1, 1, 1]); V.append(P); F.append(T + sum(len(q) for q in V[:-1])); C.append(np.ones((len(P), 3)) * k * np.where(N[:, 1:2] > .9, 1, np.where(N[:, 1:2] > .3, 1.1, .66)))
    for s in (-1, 1): bloc(0, s * 2.72, 12.93, .21, .476, c(92, 78, 110), .06); bloc(s * 12.72, 0, .21, 2.51, .476, c(92, 78, 110), .06)
    for r, z in enumerate((-1.68, 0, 1.68)):
        x = [-12.5, -9.4, -5.8, -2.0, 2.0, 5.8, 9.4, 12.5] if r % 2 == 0 else [-12.5, -11, -7.6, -3.9, 0, 3.9, 7.6, 11, 12.5]
        for a, b in zip(x, x[1:]): bloc((a + b) / 2, z, (b - a) / 2 - .045, .80, .42, (c(196, 184, 176), c(182, 170, 168), c(206, 196, 184))[g.integers(3)])
    v, t, k = np.vstack(V), np.vstack(F), np.clip(np.vstack(C), 0, 1); p = [("corps", "SmoothPlastic", np.ones(3), v, t, k)]
    np.savez_compressed(f"{ICI}/sortie/v-Socle.npz", n=1, nom_0="corps", mat_0="SmoothPlastic", c_0=np.ones(3), v_0=v, t_0=t, s_0=k)
    print("Socle", format.ecrire(f"{ICI}/../../src/modeles/v-Socle.txt", p))

TOUT = dict(Socle=dallage, Torii=lambda: torii("Torii", 12.6, 25.7, 2, 3200), ToriiGeant=lambda: torii("ToriiGeant", 18.8, 42, 4, 4200, True), Guirlande=guirlande, Fleche=fleche)
if __name__ == "__main__":
    for n in sys.argv[1:] or TOUT: TOUT[n]()
