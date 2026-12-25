"""Les 25 gants, sculptés en volumes adoucis (même poing que l'onde géante). Remplace les anciens gants en blocs de gants.py.
Repère de la main R15 droite, bras pendant : phalanges vers -y, dos de la main vers +x, pouce vers -z ; la manche monte vers le
coude (+y). Le jeu fabrique le gauche en miroir et agrandit (Gants.LARGE_*). Pièces : « main », « bras », « halo » (tourne autour
du poing) ; suffixe ArcN : pièce blanche peinte par le jeu aux couleurs de l'arc-en-ciel.
python3 gants_lisses.py [noms] : écrit src/modeles/gant-*.txt et sortie/gant-*.npz."""
import os, sys, numpy as np
from poing import A, capsule, oeuf, boite, u, tour, grille, maille, normales, ombre, main as poing_main
import format
ICI = os.path.dirname(os.path.abspath(__file__)); pi = np.pi
c = lambda *x: np.array(x, float) / 255
BLANC, NOIR, OR, OR2, ACIER, OS = c(252, 250, 246), c(36, 32, 44), c(255, 190, 52), c(206, 132, 34), c(150, 160, 182), c(244, 230, 200)
SP, NE = "SmoothPlastic", "Neon"
sombre = lambda k, q=.7: k * q
clair = lambda k, q=.4: k + (1 - k) * q
inter = np.maximum
moins = lambda a, b: np.maximum(a, -b)

class Atelier:
    def __init__(s):
        s.L, s.P = {}, {}; s.t = []
        for m, bas, haut, pas in (("main", (-1.0, -1.05, -1.05), (1.0, .75, 1.0), .027), ("bras", (-1.05, -.75, -1.05), (1.05, 1.15, 1.05), .030), ("halo", (-1.9, -1.3, -1.9), (1.9, 1.3, 1.9), .042)):
            s.L[m], s.P[m] = grille(A(*bas), A(*haut), pas); setattr(s, "o" + m, (A(*bas), pas))
        s.M, s.B, s.H = s.P["main"], s.P["bras"], s.P["halo"]; Q = np.stack([s.M[..., 2], s.M[..., 0], s.M[..., 1]], -1) * 5.5 - A(0, 0, -.35)
        s.brut = np.maximum(poing_main(Q), Q[..., 2] - 2.7) / 5.5; s.rho, s.y, s.a = np.hypot(s.B[..., 0], s.B[..., 2]), s.B[..., 1], np.arctan2(s.B[..., 2], s.B[..., 0])
    def __call__(s, nom, k, d, mat=SP, n=0, **o): s.t.append((nom, k, d, mat, n, o)); return d
    # ---- formes de base
    def poing(s, gros=.03): return s.brut - gros
    def mitaine(s):
        """Gant de boxe : une moufle rebondie, le pouce collé, un bourrelet au poignet."""
        P = s.M; d = u(oeuf(P, (.02, -.20, .03), (.55, .60, .66)), oeuf(P, (.04, .10, .03), (.46, .50, .55)), .2); p = u(capsule(P, (-.10, .20, -.44), (-.22, -.12, -.64), .19, .20), capsule(P, (-.22, -.12, -.64), (-.36, -.36, -.42), .20, .17), .1)
        d = moins(d, oeuf(P, (-.60, -.30, -.50), (.14, .44, .26)) + .02); return u(d, p, .035)
    def manche(s, r0=.34, r1=.44, y0=-.42, y1=.46, ep=.05, courbe=1.3):
        t = np.clip((s.y - y0) / (y1 - y0), 0, 1); r = r0 + (r1 - r0) * t ** courbe; q = np.stack([np.abs(s.rho - r) - ep, np.abs(s.y - (y0 + y1) / 2) - (y1 - y0) / 2], -1) + .035
        return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - .035
    def anneau(s, y, r, e, plat=1.0): return np.hypot(s.rho - r, (s.y - y) / plat) * min(1, plat) - e
    def autour(s, n, f, dec=0, P=None):
        P = s.B if P is None else P; d = None
        for i in range(n):
            a = (i + dec) / n * 2 * pi; q = P @ tour(0, np.degrees(a), 0).T; x = f(q, i); d = x if d is None else np.minimum(d, x)
        return d
    def cellules(s, P, n, graine, r=.62, plat=(1, 1, 1)):
        g = np.random.default_rng(graine); v = g.normal(size=(n, 3)); v /= np.linalg.norm(v, axis=1)[:, None]; v = v * r * A(*plat); D = np.full(P.shape[:-1] + (2,), 9.0); i0 = np.zeros(P.shape[:-1], int)
        for i, q in enumerate(v):
            x = np.linalg.norm(P - q, axis=-1); m = x < D[..., 0]; D[..., 1] = np.where(m, D[..., 0], np.minimum(D[..., 1], x)); i0 = np.where(m, i, i0); D[..., 0] = np.where(m, x, D[..., 0])
        return D[..., 1] - D[..., 0], i0, g.random(n)
    def cristal(s, P, a, b, r):
        """Prisme à six faces, taillé en pointe."""
        a, b = A(*a), A(*b); d = b - a; l = np.linalg.norm(d); d = d / l; e = np.cross(d, (0, 1, 0) if abs(d[1]) < .9 else (1, 0, 0)); e /= np.linalg.norm(e); f = np.cross(d, e); q = P - a; x, y, z = q @ e, q @ f, q @ d
        h = np.max([np.abs(x * np.cos(t) + y * np.sin(t)) for t in (0, pi / 3, 2 * pi / 3)], 0); return np.maximum(np.maximum(h - r, (h * .9 + z - l) * .75), -z)
    def doigt(s, i, h=-.60): return (.03, h + (.0, -.03, .0, .06)[i], (-.355, -.12, .125, .345)[i])  # au bout des phalanges
    # ---- maillage
    def finir(s, nom, budget=5200):
        poids = [max(1.0, (np.abs(d) < s.pas(n) * 1.2).sum() * s.pas(n) ** 2 * o.get("fin", 1)) for n, k, d, m, a, o in s.t]; T = sum(poids); g = {}
        tout = {m: np.min([d for n, k, d, a, b, o in s.t if n.startswith(m)] or [np.full(s.P[m].shape[:-1], 9.0)], 0) for m in ("main", "bras", "halo")}
        for (n, k, d, mat, _, o), w in zip(s.t, poids):
            m = n[:4]; bas, pas = getattr(s, "o" + m); v, t = maille(np.pad(d.astype("f4"), 1, constant_values=1), s.L[m], pas, max(24, int(budget * w / T)), bas - pas); N = normales(v, t)
            if m != "halo":
                from scipy.ndimage import map_coordinates; vu = map_coordinates(tout[m], ((v - bas) / pas).T, order=1, mode="nearest"); t = t[(vu > -.06)[t].any(1)]
                if len(t) == 0: continue
                w2, i = np.unique(t, return_inverse=True); v, N = v[w2], N[w2]; t = i.reshape(-1, 3)
            oc = ombre(tout[m], bas, pas, v, N) if mat != NE else np.ones(len(v)); q = (.58 + .42 * oc)[:, None] * np.ones((1, 3)) * A(1, .97, .98) ** ((1 - oc)[:, None] * 2)
            if mat != NE and m == "main": q *= (.90 + .16 * np.clip((-v[:, 1] + .3) / 1.0, 0, 1))[:, None]          # plus clair vers les phalanges
            if mat != NE and m == "bras": q *= (.88 + .14 * np.clip((v[:, 1] + .5) / 1.0, 0, 1))[:, None]
            q = q * (k(v) if callable(k) else k) if mat != NE else q
            g.setdefault((n, mat, tuple(k) if mat == NE else 0), []).append((v, np.clip(q, 0, 1), t))
        r = []
        for (n, mat, k), l in g.items():
            z = np.cumsum([0] + [len(x[0]) for x in l]); r.append((n, mat, A(*k) if mat == NE else np.ones(3), np.vstack([x[0] for x in l]), np.vstack([x[2] + b for x, b in zip(l, z)]), np.vstack([x[1] for x in l])))
        np.savez_compressed(f"{ICI}/sortie/gant-{nom}.npz", n=len(r), **{f"{a}_{i}": x for i, p in enumerate(r) for a, x in zip(("nom", "mat", "c", "v", "t", "s"), p)})
        return format.ecrire(f"{ICI}/../../src/modeles/gant-{nom}.txt", r)
    def pas(s, n): return getattr(s, "o" + n[:4])[1]

G = {}
def gant(f): G[f.__name__] = f; return f
def boxe(o, k, manche=None, bord=OR, lien=None, r1=.43):
    """Le gant de boxe commun : moufle, couture, manche, deux liserés."""
    o.mit = o.mitaine(); P = o.M; k0 = k(np.zeros((1, 3)))[0] if callable(k) else k; paume = k0 * .42 + c(255, 236, 208) * .58
    for y, l, f in ((-.40, .035, .045), (-.12, .030, .028)): o.mit = o.mit + f * np.exp(-((P[..., 1] - y - .10 * P[..., 2] ** 2) / l) ** 2) * np.clip((P[..., 0] + .15) / .2, 0, 1)   # plis du rembourrage, sur le dos
    o("main", lambda v: np.where(v[:, :1] < -.115, paume, k0), o.mit); o("main", bord, inter(np.abs(o.mit) - .032, np.abs(P[..., 0] + .115) - .030))              # paume claire, passepoil
    o("bras", manche if manche is not None else sombre(k, .82), o.manche(.36, r1)); o("bras", bord, o.anneau(.46, r1, .058)); o("bras", bord, o.anneau(-.36, .375, .05))
    if lien is not None: o("main", lien, inter(np.abs(o.mit + .005) - .03, np.abs(P[..., 1] - .30) - .055))
def medaillon(o, k, r=.17, bord=OR, x=.56, y=-.10):
    P = o.M; q = np.hypot(P[..., 1] - y, P[..., 2] - .03); o("main", bord, np.hypot(np.maximum(q - r, 0), P[..., 0] - x + .06) - .055); return o("main", k, oeuf(P, (x - .03, y, .03), (.10, r * .92, r * .92)))

@gant
def bandes(o):
    R, P = c(214, 48, 48), o.M; d = o.poing(.02); o("main", c(250, 232, 206), d)
    for y, i in ((-.02, .10), (.14, -.12), (.30, .1), (-.20, -.06)): o("main", R if y != .14 else c(236, 74, 66), inter(d - .045, np.abs(P[..., 1] - y - i * P[..., 2]) - .062))
    f = ((o.y + .16 * o.a / (2 * pi)) / .16) % 1; o("bras", c(250, 232, 206), inter(np.abs(o.rho - .315 - .035 * (1 - f)) - .035, np.abs(o.y) - .44)); o("bras", R, inter(np.abs(o.rho - .325) - .05, np.abs(o.y - .40) - .06)); o("bras", R, inter(np.abs(o.rho - .325) - .05, np.abs(o.y + .30) - .05))
    o("bras", R, capsule(o.B, (.34, .40, -.10), (.46, .10, -.22), .05, .04)); o("bras", R, capsule(o.B, (.34, .40, -.06), (.52, .16, .02), .05, .035))
@gant
def cuir(o):
    k = c(166, 84, 42); boxe(o, k, c(206, 128, 66), c(120, 56, 30)); P = o.M
    for y in (.02, .13, .24): o("main", c(255, 232, 190), capsule(P, (.47, y, -.12), (.47, y + .05, .16), .026, .026))
    o("bras", c(120, 56, 30), inter(np.abs(o.rho - .40) - .05, np.abs(o.y - .10) - .085)); o("bras", OR, moins(boite(o.B, (.44, .10, 0), (.06, .13, .15), .04), boite(o.B, (.46, .10, 0), (.2, .07, .09), .02)))
def rocher(o, k, n, graine, rel=.05, gros=.05):
    P = o.M; e, i, h = o.cellules(P + A(0, .15, 0), n, graine, .62); d = o.poing(gros); f = d - rel * np.clip(e * 6, 0, 1) - .035 * h[i]; return o("main", lambda v: k * (.86 + .22 * h[o.cellules(v + A(0, .15, 0), n, graine, .62)[1]])[:, None], f)
@gant
def pierre(o):
    k, m = c(140, 138, 152), c(110, 184, 78); f = rocher(o, k, 34, 3); P = o.M; o("main", m, inter(f - .035, oeuf(P, (.42, .16, .1), (.30, .24, .42)) + .02 * np.sin(P[..., 2] * 22) * np.cos(P[..., 1] * 19))); o("main", m, inter(f - .03, oeuf(P, (.35, -.45, -.33), (.24, .2, .2))))
    o("bras", sombre(k, .9), o.autour(7, lambda q, i: boite(q, (.40, .02 + .05 * (i % 3), 0), (.14, .40 + .06 * (i % 2), .20), .08, tour(0, 8 * (i % 3 - 1), 5 * (i % 2))))); o("bras", m, o.autour(7, lambda q, i: oeuf(q, (.44, .44 + .05 * (i % 3), 0), (.15, .08, .17)), 0)); o("bras", c(196, 160, 110), o.anneau(-.34, .40, .055))
@gant
def bambou(o):
    v = c(142, 196, 84); boxe(o, v, c(112, 160, 66), c(196, 52, 44))
    o("bras", lambda p: v * (.86 + .24 * ((np.floor((np.arctan2(p[:, 2], p[:, 0]) / 2 / pi) * 10) % 2)))[:, None], o.autour(10, lambda q, i: np.minimum(capsule(q, (.47, -.30, 0), (.52, .60 + .07 * (i % 3), 0), .115, .115), np.minimum(oeuf(q, (.49, .02, 0), (.135, .045, .135)), oeuf(q, (.51, .38, 0), (.135, .045, .135))))))
    for y in (-.18, .24): o("bras", c(206, 54, 46), o.anneau(y, .60, .05))
    medaillon(o, c(236, 74, 60), .15, c(255, 236, 200))
def plaques(o, fond, k, mat=SP, bout=None, gros=.02):
    """Poing sombre couvert de plaques d'armure arrondies."""
    P = o.M; d = o.poing(gros - .02); o("main", fond, d); e = d - .075
    for i in range(4):
        x, y, z = o.doigt(i); o("main", bout if bout is not None else k, u(inter(e, boite(P, (x + .04, y + .02, z), (.30, .15, .098), .05)), oeuf(P, (x + .27, y + .14, z), (.15, .14, .108)), .04), mat); o("main", k, inter(e, boite(P, (-.42, y + .24, z), (.2, .12, .10), .04)), mat)
    o("main", k, inter(e - .015, boite(P, (.42, .02, .03), (.24, .30, .46), .10)), mat); o("main", k, inter(e, boite(P, (-.28, -.06, -.62), (.30, .22, .22), .08, tour(-20, 0, 25))), mat); return d
@gant
def fer(o):
    k, R = c(168, 178, 202), c(226, 44, 50); plaques(o, NOIR, k); o("bras", k, o.manche(.36, .54, ep=.055)); o("bras", c(96, 104, 128), o.anneau(.46, .54, .07)); o("bras", c(96, 104, 128), o.anneau(-.38, .38, .06)); o("bras", R, inter(np.abs(o.rho - .47) - .055, np.abs(o.y - .14) - .06))
    o("bras", c(226, 232, 246), o.autour(8, lambda q, i: oeuf(q, (.56, .32, 0), (.06, .06, .06)))); medaillon(o, R, .15, c(226, 232, 246), .62)
@gant
def jade(o):
    k = c(46, 190, 142); P = o.M; d = o("main", lambda v: k * (1 + .14 * np.sin(v[:, 1] * 9 + 3 * np.sin(v[:, 2] * 5)))[:, None], o.poing(.045)); o("main", OR, inter(d - .035, np.abs(P[..., 1] - .22) - .055)); medaillon(o, c(150, 255, 214), .15, OR, .60)
    o("bras", k, o.manche(.35, .50, ep=.06)); o("bras", OR, o.anneau(.46, .50, .075)); o("bras", OR, o.anneau(-.36, .38, .06)); o("bras", OR, o.anneau(.08, .43, .05)); o("bras", c(150, 255, 214), o.autour(6, lambda q, i: oeuf(q, (.53, .27, 0), (.07, .09, .07)))); o("bras", OR, o.autour(6, lambda q, i: cone(q, (.50, .50, 0), (.58, .74, 0), .085)))
cone = lambda P, a, b, r: capsule(P, a, b, r, .012)
def petale(q, x, y, l, w, pen):
    p = (q - A(x, y, 0)) @ tour(0, 0, pen); return oeuf(p, (0, l / 2, 0), (.045, l / 2, w))
@gant
def sakura(o):
    k, k2 = c(242, 104, 158), c(255, 208, 226); boxe(o, k, k, OR); o.t = [x for x in o.t if x[0] != "bras"]; o("bras", sombre(k, .85), o.manche(.35, .40, ep=.045))
    for r, (y, n, l, pen, kk) in enumerate(((-.30, 8, .52, -22, k2), (-.02, 8, .54, -26, k), (.22, 8, .50, -32, k2))): o("bras", kk, o.autour(n, lambda q, i: petale(q, .38, y, l, .17, pen), r * .5))
    P = o.M; f = None
    for i in range(5): a = i / 5 * 2 * pi; x = oeuf(P, (.56, -.10 + .13 * np.cos(a), .03 + .13 * np.sin(a)), (.05, .10, .10)); f = x if f is None else np.minimum(f, x)
    o("main", BLANC, f); o("main", OR, oeuf(P, (.60, -.10, .03), (.06, .06, .06))); o("halo", k2, np.min([oeuf((o.H - A(1.35 * np.cos(a), .35 * np.sin(2 * a), 1.35 * np.sin(a))) @ tour(30 * i, 50 * i, 20), (0, 0, 0), (.13, .035, .09)) for i, a in enumerate(np.arange(5) / 5 * 2 * pi)], 0))
@gant
def argile(o):
    k, b = c(230, 124, 74), c(48, 122, 226); P = o.M; d = o("main", k, o.poing(.05)); o("main", b, inter(d - .02, np.abs(P[..., 1] - .12 - .06 * np.sin(P[..., 2] * 14)) - .035)); o("main", BLANC, inter(d - .018, np.abs(P[..., 1] - .24 - .06 * np.sin(P[..., 2] * 14)) - .02)); medaillon(o, b, .12, BLANC, .62, -.16)
    o("bras", k, o.manche(.36, .50, ep=.065)); 
    for y, kk in ((.36, b), (.0, b), (.18, BLANC)): o("bras", kk, inter(np.abs(o.rho - .40 - .10 * np.clip((o.y + .42) / .9, 0, 1) - .05) - .03, np.abs(o.y - y - .045 * np.sin(o.a * 8)) - .035))
    o("bras", c(236, 206, 150), np.minimum(o.anneau(-.34, .42, .045), o.anneau(-.25, .42, .045))); o("bras", sombre(k, .8), o.anneau(.47, .50, .075))
@gant
def corail(o):
    k, r = c(36, 108, 206), c(255, 112, 118); boxe(o, k, c(28, 84, 172), c(255, 214, 160), r1=.46); medaillon(o, c(255, 246, 250), .15, r)
    def branche(q, i): h = .32 + .10 * (i % 3); return np.min([capsule(q, (.46, .28, 0), (.62, .48 + h, .03), .075, .05), capsule(q, (.55, .46, 0), (.60, .48 + h * .8, .20), .055, .042), capsule(q, (.57, .54, .02), (.74, .50 + h * .7, -.14), .05, .04)], 0)
    o("bras", r, o.autour(6, branche)); o("bras", c(255, 182, 150), o.autour(6, lambda q, i: oeuf(q, (.50, .16, 0), (.09, .08, .10)), .5)); o("halo", c(186, 236, 255), np.min([oeuf(o.H, (1.25 * np.cos(a), .4 * np.sin(3 * a), 1.25 * np.sin(a)), (r, r, r)) for a, r in zip(np.arange(6) / 6 * 2 * pi, (.11, .07, .13, .08, .1, .06))], 0), NE)
def gemmes(o, k, k2, dents, nb=7, long=.62):
    P = o.M; d = o.poing(.05); n = [tour(37 * i, 61 * i, 23 * i)[0] for i in range(26)]; f = np.max([P @ q + .13 * q[1] - (.50 + .05 * (i % 3)) for i, q in enumerate(n)], 0); o("main", k, np.maximum(u(d, d, .001), f - .035))
    for i in range(4): x, y, z = o.doigt(i, -.52); o("main", k2, o.cristal(P, (x + .12, y + .12, z), (x + .22, y - .30, z), .095), dents)
    o("bras", sombre(k, .85), o.manche(.35, .42, ep=.06)); o("bras", k, o.autour(nb, lambda q, i: o.cristal(q, (.36, -.10, 0), (.64 + .05 * (i % 2), long + .16 * (i % 3), .05), .145))); o("bras", k2, o.autour(nb, lambda q, i: o.cristal(q, (.42, -.22, 0), (.70, .24 + .1 * (i % 2), 0), .09), .5))
@gant
def glace(o):
    gemmes(o, c(128, 206, 250), c(232, 250, 255), SP); o("bras", c(236, 248, 255), o.autour(9, lambda q, i: oeuf(q, (.40, -.33, 0), (.15, .11, .16)))); o("main", c(236, 248, 255), inter(o.poing(.09), oeuf(o.M, (.30, .28, .05), (.5, .16, .6)) + .02 * np.sin(o.M[..., 2] * 20)))
@gant
def amethyste(o):
    gemmes(o, c(150, 72, 226), c(232, 170, 255), SP, 8, .70); P = o.M; o("main", c(190, 110, 250), np.minimum(o.cristal(P, (.36, .0, .0), (.86, -.10, -.06), .13), np.minimum(o.cristal(P, (.36, .1, .12), (.74, .22, .26), .10), o.cristal(P, (.36, .1, -.12), (.72, .16, -.30), .085))))
    o("halo", c(206, 130, 255), np.min([o.cristal(o.H, (1.3 * np.cos(a), -.22, 1.3 * np.sin(a)), (1.3 * np.cos(a), .24, 1.3 * np.sin(a)), .085) for a in np.arange(5) / 5 * 2 * pi], 0), NE)
def roue(P, ce, R, n, ep, axe):  # engrenage d'axe x
    q = (P - A(*ce)) @ tour(*axe).T; r, t = np.hypot(q[..., 1], q[..., 2]), np.arctan2(q[..., 2], q[..., 1]); return np.maximum(np.maximum(r - R - .05 * np.clip(np.cos(t * n) * 3, -1, 1), np.abs(q[..., 0]) - ep), R * .42 - r)
@gant
def vapeur(o):
    k, l = c(214, 122, 66), c(255, 204, 92); plaques(o, c(84, 50, 40), k); P = o.M; o("main", l, roue(P, (.62, -.02, .06), .24, 9, .05, (0, 0, 0))); o("main", c(120, 226, 255), oeuf(P, (.62, -.02, .06), (.08, .10, .10)), NE); o("main", l, roue(P, (.60, .24, -.22), .13, 7, .045, (0, 0, 0)))
    o("bras", c(176, 92, 52), o.manche(.38, .50, ep=.06)); o("bras", l, o.anneau(.46, .50, .07)); o("bras", l, o.anneau(-.36, .40, .06)); o("bras", l, o.autour(3, lambda q, i: np.minimum(capsule(q, (.58, -.26, 0), (.60, .62, 0), .10, .10), np.minimum(capsule(q, (.60, .62, 0), (.60, .82, 0), .13, .15), oeuf(q, (.59, .10, 0), (.14, .05, .14)))))); o("bras", c(110, 60, 44), o.autour(3, lambda q, i: capsule(q, (.60, .84, 0), (.60, .90, 0), .10, .10))); o("bras", c(255, 236, 190), o.autour(3, lambda q, i: oeuf(q, (.55, .16, 0), (.06, .14, .14)), .5))
@gant
def cyber(o):
    k, n = c(238, 242, 250), c(0, 214, 255); d = plaques(o, c(38, 44, 62), k); P = o.M; o("main", n, inter(d - .115, np.minimum(np.abs(P[..., 2] - .03) - .022, np.abs(P[..., 1] - .02) - .022) + 0 * d) + np.where(np.abs(P[..., 2] - .03) > .40, .1, 0) + np.where(P[..., 0] < .3, .3, 0) + np.where(np.abs(P[..., 1]) > .28, .3, 0), NE)
    for i in range(4): x, y, z = o.doigt(i); o("main", n, oeuf(P, (x + .37, y + .06, z), (.045, .05, .05)), NE)
    o("bras", k, o.manche(.38, .50, ep=.06)); o("bras", c(38, 44, 62), inter(np.abs(o.rho - .47) - .055, np.abs(o.y - .04) - .10)); o("bras", n, o.anneau(.04, .52, .025), NE); o("bras", n, o.anneau(.40, .555, .028), NE); o("bras", k, o.autour(3, lambda q, i: boite(q, (.60, .22, 0), (.09, .30, .13), .06)), fin=1.2); o("bras", n, o.autour(3, lambda q, i: boite(q, (.68, .24, 0), (.03, .20, .035), .02)), NE)
    R, a = np.hypot(o.H[..., 0], o.H[..., 2]), np.arctan2(o.H[..., 2], o.H[..., 0]); o("halo", n, np.maximum(np.hypot(R - 1.28, o.H[..., 1]) - .045, .35 - np.abs(np.sin(a * 1.5))), NE)
def fendu(o, k, feu, n, graine, large=.032, mat=SP):
    P = o.M; e, i, h = o.cellules(P + A(0, .15, 0), n, graine, .62); d = o.poing(.05); o("main", feu, d, NE); o("main", k, np.maximum(d - .075 - .03 * h[i], large - e), mat); e2, i2, h2 = o.cellules(o.B, 30, graine + 1, .55, (1, 1.1, 1)); m = o.manche(.37, .50, ep=.05); o("bras", feu, m, NE); o("bras", k, np.maximum(m - .07 - .04 * h2[i2], large * 1.1 - e2), mat)
@gant
def magma(o): fendu(o, c(64, 46, 56), c(255, 120, 30), 30, 5); o("bras", c(52, 36, 46), o.autour(6, lambda q, i: cone(q, (.48, .40, 0), (.66, .76 + .10 * (i % 2), 0), .15)))
@gant
def ogre(o):
    k = c(98, 184, 74); P = o.M; o("main", k, o.poing(.085)); o("main", clair(k, .3), np.min([oeuf(P, q, (r, r, r)) for q, r in (((.50, .02, .22), .08), ((.52, .16, -.02), .06), ((.50, -.12, -.24), .05), ((.46, .24, .28), .05))], 0))
    for i in range(4): x, y, z = o.doigt(i, -.50); o("main", OS, cone(P, (-.44, y - .02, z), (-.60, y + .20, z), .085)); o("main", OS, cone(P, (.34, y + .06, z), (.52, y - .26, z), .10))
    o("bras", c(130, 80, 48), o.manche(.40, .52, ep=.07)); o("bras", c(92, 54, 34), np.minimum(o.anneau(.44, .54, .075), o.anneau(-.34, .43, .065))); o("bras", OS, o.autour(7, lambda q, i: cone(q, (.52, .12, 0), (.86, .26, 0), .12))); o("bras", c(255, 206, 90), o.autour(7, lambda q, i: oeuf(q, (.55, .12, 0), (.07, .15, .15))))
def eclair(P, ce, e, ep, R=None):  # polygone en éclair, dans le plan yz
    V = np.array([(.0, 1.0), (.42, 1.0), (.16, .28), (.52, .28), (-.22, -1.0), (.02, -.12), (-.38, -.12)]) * e; q = P - A(*ce); q = q @ R if R is not None else q; x, y = q[..., 2], q[..., 1]; d = np.full(x.shape, 9.0); s = np.ones(x.shape)
    for i in range(len(V)):
        a, b = V[i], V[i - 1]; ex, ey = b - a; wx, wy = x - a[0], y - a[1]; t = np.clip((wx * ex + wy * ey) / (ex * ex + ey * ey), 0, 1); d = np.minimum(d, np.hypot(wx - ex * t, wy - ey * t)); c1, c2, c3 = y >= a[1], y < b[1], ex * wy > ey * wx; s = np.where((c1 & c2 & c3) | (~c1 & ~c2 & ~c3), -s, s)
    return np.maximum(d * s - .012, np.abs(q[..., 0]) - ep)
@gant
def foudre(o):
    k, j = c(46, 60, 146), c(255, 226, 60); boxe(o, k, c(34, 42, 108), j, r1=.48); o("main", j, eclair(o.M, (.58, -.12, .03), .34, .07)); o("bras", j, o.autour(5, lambda q, i: eclair(q, (.60, .42, 0), .40, .045, tour(0, 0, -14))))
    o("halo", j, np.min([eclair(o.H, (1.3 * np.cos(a), 0, 1.3 * np.sin(a)), .30, .05, tour(0, -np.degrees(a), 0)) for a in np.arange(4) / 4 * 2 * pi], 0), NE)
def couronne(o, k=OR, gem=c(226, 40, 60), n=7, r=.52, h=.36): o("bras", k, o.manche(.38, r, ep=.055)); o("bras", k, o.autour(n, lambda q, i: np.minimum(cone(q, (r, .42, 0), (r + .10, .46 + h, 0), .15), oeuf(q, (r + .10, .50 + h, 0), (.065, .065, .065))))); o("bras", clair(k, .35), np.minimum(o.anneau(.40, r + .01, .06), o.anneau(-.36, .40, .06))); o("bras", gem, o.autour(n, lambda q, i: oeuf(q, (r + .02, .18, 0), (.08, .11, .085)), .5))
@gant
def or_(o): boxe(o, OR, OR2, clair(OR, .45)); o.t = [x for x in o.t if x[0] != "bras"]; medaillon(o, c(232, 44, 66), .18, clair(OR, .4)); o("main", clair(OR, .35), inter(np.abs(o.mit) - .035, np.abs(o.M[..., 1] - .28) - .06)); couronne(o)
def etoile(P, ce, r, ep, n=5):
    q = P - A(*ce); t, s = np.arctan2(q[..., 2], q[..., 1]), np.hypot(q[..., 1], q[..., 2]); a = np.abs((t / (2 * pi) * n + .5) % 1 - .5) * 2 * pi / n; return np.maximum((s * np.cos(a) * .62 + s * np.sin(a) * .85) - r * .62, np.abs(q[..., 0]) - ep * np.clip(1.4 - s / r, .2, 1))
@gant
def astres(o):
    b, k = c(56, 66, 168), c(226, 158, 66); plaques(o, b, k); o("mainArc1", BLANC, etoile(o.M, (.66, -.02, .03), .26, .10)); o("bras", b, o.manche(.38, .54, ep=.06)); o("bras", k, np.minimum(o.anneau(.46, .54, .07), o.anneau(-.36, .40, .06))); o("bras", k, o.anneau(.10, .47, .045))
    for i in range(3): o(f"brasArc{i + 2}", BLANC, o.autour(3, lambda q, j: etoile(q, (.56, .28, 0), .14, .07), i / 3))
    H = o.H @ tour(18, 0, 0); o("halo", k, np.hypot(np.hypot(H[..., 0], H[..., 2]) - 1.34, H[..., 1]) - .04)
    for i in range(3): a = i / 3 * 2 * pi; o(f"haloArc{i + 1}", BLANC, oeuf(H, (1.34 * np.cos(a), 0, 1.34 * np.sin(a)), (.17, .17, .17)))
@gant
def mecha(o):
    R, n = c(230, 50, 56), c(70, 200, 255); d = plaques(o, c(52, 56, 74), R, bout=c(240, 242, 248)); o("main", n, oeuf(o.M, (.63, .02, .03), (.09, .15, .15)), NE); o("main", c(240, 242, 248), moins(oeuf(o.M, (.58, .02, .03), (.11, .23, .23)), oeuf(o.M, (.70, .02, .03), (.2, .15, .15))))
    o("bras", c(240, 242, 248), o.manche(.38, .46, ep=.06)); o("bras", R, o.autour(4, lambda q, i: boite(q, (.52, .10, 0), (.12, .40, .20), .08))); o("bras", c(52, 56, 74), o.autour(2, lambda q, i: capsule(q, (.72, -.02, 0), (.78, .52, 0), .17, .20), .25)); o("bras", c(255, 200, 70), o.autour(2, lambda q, i: inter(capsule(q, (.72, -.02, 0), (.78, .52, 0), .19, .22), np.abs(q[..., 1] - .22) - .05), .25)); o("bras", n, o.autour(2, lambda q, i: oeuf(q, (.79, .70, 0), (.13, .10, .13)), .25), NE)
@gant
def phenix(o):
    def feu(v, a=c(255, 86, 30), b=c(255, 206, 70), y0=-.7, y1=.5): t = np.clip((v[:, 1] - y0) / (y1 - y0), 0, 1)[:, None]; return b * (1 - t) + a * t
    o("main", feu, o.poing(.06)); P = o.M
    for r in range(3): o("main", (OR, c(255, 120, 40), c(226, 52, 34))[r], np.min([oeuf((P - A(.50, .22 - r * .16, z)) @ tour(0, 0, 8), (0, -.10, 0), (.05, .17, .11)) for z in np.linspace(-.30, .34, 4) + .05 * (r % 2)], 0) - .004 * r)
    o("bras", c(206, 44, 34), o.manche(.36, .42, ep=.05))
    for r, (y, l, pen, k) in enumerate(((-.28, .56, -20, c(255, 206, 70)), (-.10, .72, -26, c(255, 138, 40)), (.10, .82, -34, c(232, 58, 36)))): o("bras", k, o.autour(8, lambda q, i: petale(q, .38, y, l * (1 + .10 * (i % 2)), .13, pen), r * .5))
    o("bras", OR, o.anneau(-.36, .40, .06))
@gant
def dragon(o):
    k, k2 = c(30, 156, 134), c(130, 255, 214); P = o.M; e, i, h = o.cellules(P + A(0, .15, 0), 90, 8, .62); d = o.poing(.045); o("main", lambda v: k * (.84 + .3 * h[o.cellules(v + A(0, .15, 0), 90, 8, .62)[1]])[:, None], d - .035 * np.clip(e * 9, 0, 1), fin=1.4)
    for j in range(4): x, y, z = o.doigt(j, -.48); o("main", OS, np.minimum(cone(P, (.22, y, z), (.20, y - .30, z), .10), 9 + 0 * d))
    o("main", OR, oeuf(P, (.52, .0, .03), (.10, .19, .25))); o("main", k2, oeuf(P, (.57, .0, .03), (.09, .13, .18)), NE); o("main", NOIR, oeuf(P, (.645, .0, .03), (.035, .12, .035)))
    o("bras", k, o.manche(.37, .50, ep=.06)); o("bras", lambda v: k * (1.0 + .2 * np.sin(v[:, 1] * 22))[:, None], o.autour(7, lambda q, i: petale(q, .44, .0, .50, .19, -20))); o("bras", OR, o.anneau(-.34, .41, .065)); o("bras", OS, o.autour(4, lambda q, i: np.minimum(capsule(q, (.46, .26, 0), (.76, .48, 0), .12, .085), cone(q, (.76, .48, 0), (.80, .98, 0), .085)), .5))
@gant
def cosmos(o):
    def neb(v): a = np.sin(v[:, 0] * 5 + 2 * np.sin(v[:, 1] * 4)) * .5 + .5; b = np.sin(v[:, 2] * 6 + 3 * np.sin(v[:, 0] * 3 + v[:, 1] * 5)) * .5 + .5; return (c(58, 34, 140) * (1 - a)[:, None] + c(150, 52, 190) * a[:, None]) * (1 - .6 * b ** 3)[:, None] + c(255, 120, 220) * (.6 * b ** 3)[:, None]
    P = o.M; d = o("main", neb, o.poing(.06), fin=1.5); g = np.random.default_rng(4); S = None
    for q in g.normal(size=(34, 3)): q = q / np.linalg.norm(q) * .8; r = .022 + .02 * g.random(); t = np.linspace(1, .3, 30)[:, None] * q; f = t[np.argmin(np.abs([np.linalg.norm(np.maximum(np.abs(x) - (.42, .52, .5), 0)) - .06 for x in t]))]; x = oeuf(P, f, (r, r, r)); S = x if S is None else np.minimum(S, x)
    medaillon(o, c(255, 236, 160), .14, c(255, 140, 230), .62); o("bras", neb, o.manche(.37, .54, ep=.065), fin=1.5); o("bras", c(255, 150, 232), np.minimum(o.anneau(.46, .54, .06), o.anneau(-.36, .40, .055))); o("bras", c(255, 236, 160), o.autour(5, lambda q, i: etoile(q, (.56, .20, 0), .13, .07)))
    H = o.H @ tour(24, 0, 10); r = np.hypot(H[..., 0], H[..., 2]); o("halo", c(255, 110, 226), np.hypot(np.maximum(np.abs(r - 1.32) - .10, 0), H[..., 1]) - .028, NE); o("halo", c(130, 210, 255), oeuf(H, (1.05, .32, .6), (.15, .15, .15))); o("halo", c(255, 196, 110), oeuf(H, (-.9, -.3, -.85), (.11, .11, .11)))
@gant
def prisme(o):
    P = o.M; d = o.poing(.05); n = [tour(41 * i, 67 * i, 29 * i)[0] for i in range(24)]; f = np.max([P @ q + .13 * q[1] - (.48 + .06 * (i % 3)) for i, q in enumerate(n)], 0); o("main", c(244, 246, 255), np.maximum(d, f - .05))
    for i in range(4): x, y, z = o.doigt(i, -.50); o(f"mainArc{i + 1}", BLANC, o.cristal(P, (x + .10, y + .12, z), (x + .22, y - .30, z), .10))
    o("bras", c(236, 238, 250), o.manche(.36, .42, ep=.06))
    for i in range(4): o(f"brasArc{i + 1}", BLANC, o.autour(2, lambda q, j: np.minimum(o.cristal(q, (.38, -.12, 0), (.68, .66 + .1 * (i % 2), .05), .14), o.cristal(q, (.42, -.2, .1), (.76, .22, .14), .08)), i / 4))
    for i in range(4): a = i / 4 * 2 * pi; o(f"haloArc{i + 1}", BLANC, o.cristal(o.H, (1.3 * np.cos(a), -.2, 1.3 * np.sin(a)), (1.3 * np.cos(a), .26, 1.3 * np.sin(a)), .10))
@gant
def titan(o):
    fendu(o, c(74, 92, 142), c(60, 236, 228), 18, 11, .035); o("bras", c(60, 76, 122), o.autour(6, lambda q, i: boite(q, (.56, .30 + .06 * (i % 2), 0), (.13, .30, .20), .07, tour(0, 0, 8)))); o("bras", c(60, 236, 228), o.autour(6, lambda q, i: boite(q, (.70, .30 + .06 * (i % 2), 0), (.03, .14, .035), .015)), NE)
    o("halo", c(74, 92, 142), np.min([boite(o.H, (1.32 * np.cos(a), .25 * np.sin(3 * a), 1.32 * np.sin(a)), (.13, .17, .12), .05, tour(40 * i, 30 * i, 15)) for i, a in enumerate(np.arange(5) / 5 * 2 * pi)], 0))
@gant
def supreme(o):
    k = c(252, 248, 240); plaques(o, OR2, k, bout=OR); P = o.M; o("mainArc1", BLANC, o.cristal(P, (.50, -.02, .03), (.82, -.02, .03), .15)); o("main", OR, moins(oeuf(P, (.58, -.02, .03), (.10, .25, .25)), oeuf(P, (.72, -.02, .03), (.2, .155, .155)))); o("bras", k, o.manche(.38, .48, ep=.06)); o("bras", OR, np.minimum(o.anneau(.44, .48, .07), o.anneau(-.36, .40, .065)))
    def aile(q, i, l, w, pen): return petale(q, .46, .06, l, w, pen)
    for r, (l, pen, kk) in enumerate(((.98, -30, OR), (.80, -42, k), (.60, -56, clair(OR, .4)))): o("bras", kk, o.autour(8, lambda q, i: aile(q, i, l * (1 - .16 * (i % 2)), .12, pen), r * .5))
    for i in range(3): o(f"brasArc{i + 2}", BLANC, o.autour(1, lambda q, j: oeuf(q, (.54, -.10, 0), (.09, .12, .10)), i / 3))
    r = np.hypot(o.H[..., 0], o.H[..., 2]); a = np.arctan2(o.H[..., 2], o.H[..., 0]); o("halo", OR, np.hypot(r - 1.30, o.H[..., 1]) - .045, NE); o("halo", OR, np.min([cone(o.H, (1.36 * np.cos(t), 0, 1.36 * np.sin(t)), (1.68 * np.cos(t), 0, 1.68 * np.sin(t)), .09) for t in np.arange(12) / 12 * 2 * pi], 0))

if __name__ == "__main__":
    for nom, f in G.items():
        nom = nom.strip("_")
        if len(sys.argv) > 1 and nom not in sys.argv[1:]: continue
        o = Atelier(); f(o); print(nom, o.finir(nom), flush=True)
