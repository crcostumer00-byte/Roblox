"""Colosses, série b : 2d rhinocéros-mastodonte de bronze, 2e manticore solaire, 7d baudroie abyssale, 8d chien des enfers, 9d tyrannosaure-machine."""
from contextlib import contextmanager
import numpy as np
BLANC_OS = "#f0e4c8"
from colosse import monstre, segment, h, NOIR

@contextmanager
def ici(k, nom, x, y, z, r=None):
    """Os articulé en x, y, z, dans lequel on continue de dessiner en coordonnées du monstre. r : pose l'os tourné, autour de l'articulation."""
    with k.os(nom, (x, y, z), r or (0, 0, 0)):
        with k.en(-x, -y, -z): yield k

def cotes():
    return ((-1, "G"), (1, "D"))

def arc(k, y, z, rx, ry, p, angles, cols, ep=.55, inc=-5, x=0, m="metal", large=1.06):
    """Plaques de cuirasse posées autour d'un tonneau d'axe z. angles en degrés, 0 : dessus, positif : côté droit. inc négatif : le bord arrière se soulève."""
    A = np.radians(angles); pas = np.radians(abs(angles[1] - angles[0])) if len(angles) > 1 else .6
    for i, t in enumerate(A):
        u, v = rx * np.cos(t), -ry * np.sin(t)
        with k.en(x + rx * np.sin(t), y + ry * np.cos(t), z, (0, 0, float(np.degrees(np.arctan2(v, u))))): k.b(0, 0, 0, float(np.hypot(u, v) * pas * large), ep, p, cols[i % len(cols)], (inc, 0, 0), m=m if i % 2 else None)

def flamme(k, a, b, g, c, neon=False, vague=.35, n=3):
    """Mèche de feu de a vers b, ondulée."""
    a, b = np.array(a, float), np.array(b, float); e = b - a; l = np.linalg.norm(e); w = np.cross(e / l, [0, 0, 1.] if abs(e[2]) < .8 * l else [1., 0, 0]); w /= np.linalg.norm(w)
    k.corne([tuple(a), tuple(a + e * .4 + w * l * vague * .5), tuple(a + e * .75 - w * l * vague * .25), tuple(b)], g, c, .1, n, neon=neon)

def baguee(k, pts, g, bout, c, c2, n=5, e=1.1, part=.22):
    """Corne courbe à bagues minces : tronçons c séparés par des anneaux c2."""
    P = np.array(pts, float); m = len(P) - 1; X = np.arange(m + 1); u = np.linspace(0, m, 60)
    Q = np.stack([np.polyval(np.polyfit(X, P[:, j], min(m, 3)), u) for j in range(3)], 1); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1))] ; L /= L[-1]
    p = lambda t: np.array([np.interp(t, L, Q[:, j]) for j in range(3)]); G = lambda t: g + (bout - g) * t
    for i in range(n):
        a, b = i / n, (i + 1) / n; k.pointe(p(a), p(min(1, b + .02)), G(a), c, G(b) / G(a))
        if i: d = part / n / 2; k.pointe(p(a - d), p(a + d), G(a) * e, c2, .97)

def endroit(f):
    """Queue vers l'arrière : la chaîne y met le dessus en bas, on retourne le dessin du tronçon."""
    def g(k, *a):
        with k.en(r=(0, 0, 180)): f(k, *a)
    return g

def alleger(k, px=.9):
    """Grain d'ombre plus gros sur les boîtes sans motif : moins de triangles, même forme."""
    k.L = [b if b[4] or b[6] or b[8] else (*b[:8], px) for b in k.L]

def disque(k, x, y, z, d, ep, c, r=0, m=None, allonge=1.0):
    """Plaque hexagonale posée sur un flanc (axe x)."""
    for i in range(3): k.b(x, y, z, ep - i * .045, d * allonge if i == 0 else d, d * .577, c, (r + i * 60, 0, 0), m=m)

def orteils(k, x, y, z, n, large, g, l, c, griffe, lg=1.0):
    """Doigts de patte bombés, chacun avec sa griffe recourbée."""
    for i in range(n):
        q = i - (n - 1) / 2; X = x + q * large
        with k.en(X, y, z, (0, -q * 12, 0)): k.b(0, 0, -l * .3, g, g * 1.05, l, c, m=None); k.b(0, g * .3, -l * .15, g * .8, g * .8, l * .7, c); k.corne([(0, g * .15, -l * .7), (0, g * .2, -l * .8 - lg * .5), (0, -y + .06, -l * .8 - lg)], g * .72, griffe, .12, 3)

# ------------------------------------------------------------------ 2d : le rhinocéros-mastodonte
B1, B2, B3, B4, SOMBRE, CORNE, FEU = "#9a6530", "#bd8a42", "#6e4229", "#4f2d26", "#30282a", "#d2a24e", "#ffa020"

@monstre("2d")
def rhino(k):
    P = [B1, B3, B2, B1, B4, B2, B3]
    k.masse(0, 7.0, .4, 7.0, 6.0, 9.0, SOMBRE)
    with ici(k, "torse", 0, 7.4, .5):
        k.masse(0, 7.7, -2.8, 8.8, 9.0, 6.4, B4); k.masse(0, 7.4, 2.6, 8.4, 8.2, 7.0, B4)
        # anneaux de plaques : la bosse des épaules, puis le dos qui descend
        for z, y, rx, ry, p, a0, n in ((-5.2, 7.9, 3.7, 4.6, 1.9, 62, 5), (-3.5, 7.9, 4.5, 5.3, 2.1, 78, 7), (-1.6, 7.7, 4.8, 5.2, 2.1, 104, 9), (.4, 7.5, 4.8, 4.9, 2.1, 104, 9), (2.4, 7.3, 4.7, 4.6, 2.1, 104, 9), (4.2, 7.2, 4.2, 4.2, 2.0, 78, 7), (5.7, 7.2, 3.2, 3.5, 1.6, 66, 5)):
            arc(k, y, z, rx, ry, p, np.linspace(-a0, a0, n), P[int(z * 3) % 4:] + P, ep=.7, inc=-7)
        for i, (z, y, g) in enumerate(((-5.0, 12.5, 1.0), (-3.4, 13.2, 1.3), (-1.6, 12.9, 1.4), (.3, 12.4, 1.3), (2.2, 11.9, 1.2), (4.0, 11.4, 1.0), (5.5, 10.6, .8))):
            k.pointe((0, y - .4, z), (0, y + g * 1.15, z + .9), g * 1.15, CORNE, .3); k.d(1.75, y - .7, z + .4, .9, 1.0, 1.0, CORNE if i % 2 else B2, (-14, 0, -20), haut=(1, .3))
        for x in (-1, 1):  # le feu entre les plaques du flanc
            k.b(x * 4.95, 6.6, -.55, .3, 2.6, .3, FEU, (0, 0, x * 8), neon=True); k.b(x * 4.95, 6.2, 1.4, .3, 2.4, .4, FEU, (0, 0, x * 8), neon=True); k.b(x * 4.75, 5.0, .4, .4, .4, 3.4, FEU, neon=True); k.b(x * 4.9, 8.2, .4, .3, .35, 3.0, FEU, neon=True)
            k.b(x * 3.4, 3.7, .4, 2.6, .7, 6.0, B3, (0, 0, x * 38), m="metal")
        k.b(0, 3.3, .3, 3.4, .8, 8.4, B4)
        # croupe : écailles étagées de chaque côté de la queue, une fissure entre elles
        k.b(0, 5.2, 6.1, 4.6, 1.5, .8, B3, (14, 0, 0)); k.b(0, 6.35, 6.2, 3.4, .3, .5, FEU, neon=True)
        for x in (-1, 1): k.b(x * 2.3, 9.4, 5.9, 2.4, 2.0, 1.0, B2, (-22, x * 16, x * -14), m="metal"); k.b(x * 2.7, 7.5, 6.1, 2.2, 2.0, .9, B1, (-4, x * 16, 0), m="metal")
        with ici(k, "cou1", 0, 8.2, -4.8):
            k.masse(0, 8.1, -5.8, 6.4, 7.0, 4.0, B4); arc(k, 8.0, -6.6, 3.5, 3.9, 1.5, np.linspace(-120, 120, 9), [B2, B1, B3], ep=.7, inc=-16); k.b(0, 4.9, -6.4, 3.6, .5, .5, FEU, neon=True); k.d(2.7, 5.7, -6.7, 2.0, .45, .45, FEU, (0, 0, 48), neon=True)
            with ici(k, "tete", 0, 8.4, -6.6):
                k.masse(0, 8.4, -8.0, 5.4, 5.0, 4.2, B3, m="metal"); k.b(0, 10.4, -8.3, 4.2, 1.0, 3.8, B1, (12, 0, 0), m="metal"); k.b(0, 9.9, -9.9, 2.6, 1.2, 1.6, B2, (26, 0, 0), m="metal")
                k.b(0, 7.6, -10.6, 3.7, 2.0, 3.2, B3, (-8, 0, 0), m="metal"); k.b(0, 8.5, -11.0, 3.0, 1.2, 2.9, B1, (-10, 0, 0), m="metal"); k.b(0, 7.2, -12.2, 2.7, 1.5, .9, B2, (-8, 0, 0)); k.d(.8, 7.0, -12.66, .5, .3, .2, B4); k.b(0, 7.75, -12.5, 1.7, .5, .8, B3, (-8, 0, 0))  # museau
                k.d(2.1, 7.5, -10.1, .9, 1.9, 2.6, B2, (0, 0, 8), m="metal"); k.d(2.75, 7.9, -8.6, .9, 3.2, 2.6, B1, (0, 14, 0), m="metal"); k.d(3.2, 7.6, -7.6, .8, 3.8, 1.8, B2, (0, 24, 6), m="metal")  # joues
                for x in (-1, 1):
                    k.b(x * 2.0, 9.0, -10.2, 2.0, 1.2, .9, NOIR, (0, x * -14, x * 16)); k.b(x * 2.0, 8.95, -10.65, 1.6, .62, .35, FEU, (0, x * -14, x * 16), neon=True); k.b(x * 1.95, 9.8, -10.5, 2.7, .75, 1.7, B2, (0, x * -14, x * 22), m='metal'); k.b(x * 2.2, 8.15, -10.5, 1.7, .55, 1.0, B1, (0, x * -14, x * 10))
                    k.corne([(x * 2.3, 10.2, -7.4), (x * 3.4, 11.3, -7.2), (x * 3.7, 12.7, -6.5)], 1.3, B2, .2, 3); k.pointe((x * 3.0, 8.4, -7.4), (x * 4.8, 9.2, -6.6), 1.0, CORNE)
                    k.masse(x * 2.5, 6.7, -9.6, 1.9, 1.9, 2.0, B4); k.corne([(x * 2.6, 6.6, -9.6), (x * 3.9, 5.4, -10.6), (x * 4.3, 5.1, -11.9), (x * 3.6, 6.2, -13.1)], 1.5, CORNE, .3, 6); k.b(x * 2.9, 6.3, -9.9, 1.9, 1.9, .6, B4, (-30, x * -50, 0))
                baguee(k, [(0, 8.4, -11.2), (0, 10.8, -12.5), (0, 13.8, -12.7), (0, 17.6, -11.3)], 2.1, .3, CORNE, B1, 6); k.b(0, 9.0, -11.4, 2.7, .9, 2.5, B4, (14, 0, 0)); baguee(k, [(0, 10.2, -9.3), (0, 12.0, -9.9), (0, 14.0, -9.4)], 1.5, .25, CORNE, B1, 3)
                k.b(0, 6.5, -10.2, 2.6, .5, 3.4, FEU, neon=True); k.dents(-1.2, 1.2, 6.6, -12.3, 5, .8, CORNE); k.dents_cote(1.45, 6.6, -11.7, -9.6, 4, .75, CORNE); k.marque("gueule", 0, 6, -13)
                with ici(k, "machoire", 0, 6.6, -8.0, (-16, 0, 0)):
                    k.masse(0, 5.9, -8.4, 3.4, 1.8, 2.2, B4); k.b(0, 5.6, -10.0, 2.9, 1.1, 3.8, B3, m="metal"); k.b(0, 5.2, -11.2, 2.3, 1.2, 1.5, B1, m="metal"); k.dents(-1.0, 1.0, 6.0, -11.7, 4, .75, CORNE, bas=False); k.dents_cote(1.25, 6.0, -11.0, -9.2, 3, .65, CORNE, bas=False)
    for i, z in ((1, -3.7), (2, 4.2)):
        for x, L in cotes():
            with ici(k, f"patte{L}{i}", x * 4.0, 7.6, z):
                k.masse(x * 4.4, 7.4, z, 3.0, 6.2, 4.6, B4); X = x * 5.75
                # grand bouclier d'épaule en trois étages
                k.b(X - x * .15, 9.7, z, .9, 2.2, 3.0, B2, (0, 0, x * 24), m="metal"); k.b(X + x * .35, 7.7, z, .8, 2.4, 3.0, B1, m="metal"); k.b(X + x * .1, 7.6, z - 1.9, .8, 3.4, 1.5, B2, (0, x * 32, 0)); k.b(X + x * .1, 7.6, z + 1.9, .8, 3.4, 1.5, B3, (0, x * -32, 0)); k.b(X + x * .05, 5.7, z, .8, 2.0, 3.4, B3, (0, 0, x * -14), m="metal"); k.b(X + x * .8, 7.9, z, .3, 1.3, 1.7, B2); k.pointe((X + x * .2, 10.2, z), (X + x * 1.0, 12.4, z + .5), 1.1, CORNE, .2)
                k.b(x * 4.5, 4.2, z + .1, 2.6, 2.8, 2.6, SOMBRE); k.masse(x * 4.6, 3.6, z + .1, 3.0, 1.6, 3.2, B3)
                k.b(x * 4.6, 2.1, z, 3.0, 2.6, 3.0, B3); k.b(x * 4.6, 2.6, z - 1.6, 2.4, 2.0, .6, B2, (8, 0, 0), m="metal"); k.b(x * 6.1, 2.2, z, .5, 1.9, 2.3, B1, m="metal"); k.b(x * 4.6, 3.6, z - 1.68, 1.8, .28, .3, FEU, neon=True)
                k.b(x * 4.6, .75, z - .1, 3.5, 1.5, 3.5, B4)
                for q in (-1, 0, 1): k.b(x * 4.6 + q * 1.15, .62, z - 1.95 + abs(q) * .2, 1.0, 1.2, 1.3, CORNE, (0, q * -12, 0))
    def tail(k, i, n, a, l, g0, g1):
        segment(B3, m="metal", epine=CORNE, bague=B2)(k, i, n, a, l, g0, g1); k.masse(0, 0, 0, g0 * 1.05, g0 * 1.05, g0 * 1.05, B4)
    with k.chaine("queue", [(0, 8.2, 5.2), (.2, 7.8, 7.0), (.6, 7.0, 8.6), (1.1, 7.2, 9.9)], 2.2, 1.0, endroit(tail)):
        with k.en(0, 0, -.7):
            k.masse(0, 0, 0, 2.7, 2.7, 2.7, B4, m="metal"); k.b(0, 0, 0, 2.8, .4, 2.8, FEU, neon=True); k.marque("queue")
            for u in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, -1), (.7, .7, -.3), (-.7, .7, -.3), (.7, -.7, -.3), (-.7, -.7, -.3), (.6, .3, .8), (-.6, .3, .8)): u = np.array(u) / np.linalg.norm(u); k.pointe(u * 1.0, u * 2.2, .8, CORNE)
    alleger(k, 1.1)

# ------------------------------------------------------------------ 2e : la manticore solaire
T1, T2, T3, T4, GRIFFE, FL1, FL2, FL3 = "#cf9a48", "#e6bd6c", "#a5692f", "#74451f", "#2f2a33", "#c93a1c", "#f2701c", "#ffb02a"

@monstre("2e")
def manticore(k):
    k.masse(0, 8.0, .6, 4.6, 4.6, 8.0, T4)
    with ici(k, "torse", 0, 8.2, .5):
        k.masse(0, 8.4, -3.2, 6.6, 7.0, 5.6, T1); k.masse(0, 8.3, .4, 5.0, 5.2, 6.4, T3); k.masse(0, 8.2, 4.0, 5.6, 5.6, 5.0, T1)
        for z, y, rx, ry, p, a, n in ((-1.4, 8.6, 2.9, 3.1, 1.9, 80, 5), (.4, 8.4, 2.7, 2.8, 1.9, 100, 7), (2.2, 8.4, 2.8, 2.8, 1.9, 80, 5)): arc(k, y, z, rx, ry, p, np.linspace(-a, a, n), [T1, T3, T2], ep=.6, inc=-8)
        k.b(0, 5.8, -.4, 2.6, .7, 6.4, T2); k.b(0, 5.3, -3.6, 3.0, 1.0, 3.2, T2, (14, 0, 0)); k.b(0, 7.0, -5.8, 3.2, 3.6, 1.0, T2, (-16, 0, 0))
        for i in range(5): flamme(k, (0, 11.0 - i * .25, -2.0 + i * 1.5), (0, 12.9 - i * .4, -.4 + i * 1.6), 1.0 - i * .08, FL2 if i % 2 else FL1)  # crête de feu sur le dos
        for x in (-1, 1): k.fente([(x * 2.75, 7.2, -.6), (x * 2.75, 7.9, .5), (x * 2.75, 7.0, 1.4), (x * 2.8, 7.6, 2.4)], .28, FL2)
        with ici(k, "cou1", 0, 9.4, -4.2):
            # la crinière : une couronne pleine, puis trois rangs de flammes qui partent vers l'arrière
            k.masse(0, 10.6, -5.6, 6.8, 7.2, 3.6, FL1); k.masse(0, 10.9, -6.6, 6.0, 6.2, 2.4, FL2)
            for rang, (n, r0, r1, z0, z1, g, C) in enumerate(((15, 2.4, 5.4, -7.5, -7.9, 1.15, FL3), (14, 2.8, 6.6, -6.5, -6.0, 1.35, FL2), (12, 2.8, 7.0, -5.3, -3.6, 1.5, FL1))):
                for i in range(n):
                    t = 2 * np.pi * (i + rang * .5) / n; l = r1 * (1.1 if i % 2 else .9); u = np.array([np.sin(t), np.cos(t), 0])
                    flamme(k, u * r0 + (0, 10.7, z0), u * l + (0, 10.7, z1), g, C, neon=rang == 0 or (rang == 1 and i % 4 == 0), vague=.34 if i % 2 else -.34)
            with ici(k, "tete", 0, 10.8, -6.6):
                k.masse(0, 11.4, -8.4, 4.8, 4.2, 4.0, T1, m="metal"); k.b(0, 13.0, -8.6, 3.6, 1.0, 3.2, T2, (10, 0, 0)); k.b(0, 12.5, -10.0, 1.5, 1.6, 1.4, T2, (24, 0, 0))
                k.b(0, 11.1, -10.7, 2.5, 1.8, 3.0, T2, (6, 0, 0), m="metal"); k.b(0, 11.9, -10.8, 1.5, .7, 2.8, T1, (12, 0, 0)); k.b(0, 11.75, -12.25, 1.4, .8, .5, GRIFFE); k.b(0, 11.2, -12.2, .3, .7, .4, T4)
                for x in (-1, 1):
                    k.b(x * .85, 10.75, -11.8, 1.5, 1.3, 1.3, T2, (0, x * -10, 0)); k.b(x * 2.1, 10.6, -9.0, 1.1, 2.4, 2.4, T3, (0, x * 14, 0)); k.b(x * 1.7, 11.0, -10.0, 1.0, .8, 1.8, T1, (0, x * 16, x * 10))
                    k.b(x * 1.5, 12.1, -10.35, 1.8, 1.05, .6, GRIFFE, (0, x * -12, x * 20)); k.b(x * 1.5, 12.05, -10.62, 1.35, .55, .3, "#ffe9a0", (0, x * -12, x * 20), neon=True); k.b(x * 1.5, 12.8, -10.5, 2.2, .7, 1.4, T3, (0, x * -12, x * 24))
                    k.corne([(x * 1.3, 13.2, -8.4), (x * 2.2, 14.4, -7.7), (x * 2.5, 16.2, -7.5), (x * 1.9, 17.8, -8.3)], 1.25, GRIFFE, .15, 7, anneaux="#4a4350"); k.b(x * 2.5, 12.9, -7.6, 1.2, 1.4, .8, T4, (0, 0, x * -30), haut=(1, .4))
                # gueule : fond de feu, quatre grands crocs
                k.b(0, 10.0, -9.8, 2.2, .5, 3.4, "#7a1c1c"); k.b(0, 9.5, -8.4, 2.4, 2.0, .5, FL2, neon=True); k.dents(-1.0, 1.0, 10.2, -12.0, 6, .7); k.dents_cote(1.25, 10.2, -11.2, -9.2, 4, .7); k.marque("gueule", 0, 9.4, -12.4)
                for x in (-1, 1): k.pointe((x * 1.0, 10.4, -12.0), (x * .95, 8.5, -12.2), .62, BLANC_OS)
                with ici(k, "machoire", 0, 10.0, -8.0, (-26, 0, 0)):
                    k.masse(0, 9.3, -8.4, 3.4, 1.8, 2.0, T3); k.b(0, 9.0, -10.1, 2.4, .9, 3.6, T1, m="metal"); k.b(0, 8.6, -11.2, 1.8, 1.1, 1.4, T2); k.b(0, 9.5, -10.0, 1.4, .3, 3.0, "#d8403a", (4, 0, 0)); k.dents(-.9, .9, 9.4, -11.7, 5, .6, bas=False); k.dents_cote(1.1, 9.4, -11.0, -9.2, 3, .6, bas=False)
                    for x in (-1, 1): k.pointe((x * .9, 9.3, -11.6), (x * .95, 10.9, -11.9), .55, BLANC_OS); flamme(k, (x * .5, 8.4, -10.6), (x * .8, 6.4, -10.2), .9, FL2, vague=x * .5)
                    flamme(k, (0, 8.3, -11.2), (0, 6.0, -11.2), 1.1, FL3)
    for i, z in ((1, -3.4), (2, 4.2)):
        for x, L in cotes():
            with ici(k, f"patte{L}{i}", x * 2.8, 8.4, z):
                X = x * 3.7; k.b(x * 2.9, 7.9, z, 2.4, 3.6, 3.0, T3)
                k.masse(X - x * .2, 7.7, z, 2.4, 4.6, 3.8, T1, k=.75); disque(k, X + x * .8, 8.1, z, 4.6, .8, T1, 0, 'metal'); disque(k, X + x * 1.2, 8.1, z, 3.2, .5, T2, 30); k.b(X + x * 1.45, 8.1, z, .3, 1.3, 1.3, T3, (45, 0, 0)); k.fente([(X + x * 1.3, 6.1, z - .9), (X + x * 1.3, 5.7, z), (X + x * 1.3, 6.1, z + .9)], .3, FL2)
                if i == 1: genou, chev = (X, 4.6, z - .3), (X, 1.5, z - .8)
                else: genou, chev = (X, 4.7, z - .4), (X, 2.4, z + 1.7)
                k.b(*genou, 2.5, 1.7, 1.7, GRIFFE, (45, 0, 0)); k.b(X, *genou[1:], 2.8, 1.0, 1.0, T3)
                k.pointe((X, 6.2, z), genou, 2.7, T1, .85); k.pointe(genou, chev, 2.2, T1, .9); k.pointe((X, genou[1] - .2, genou[2] - .6), (X, chev[1] + .4, chev[2] - .8), 1.5, T2, .9)
                if i == 2: k.b(*chev, 2.0, 1.5, 1.5, GRIFFE, (45, 0, 0)); k.pointe(chev, (X, .8, z + .6), 1.6, T3, .95)
                zp = z - (1.0 if i == 1 else -.3); k.b(X, .8, zp, 3.0, 1.4, 2.4, T1); k.b(X, 1.6, zp + .1, 2.0, .6, 1.6, T2); orteils(k, X, .74, zp - 1.0, 3, 1.04, .98, 1.3, T2, GRIFFE, 1.3)
                flamme(k, (X, genou[1] + .2, genou[2] + .9), (X + x * .2, genou[1] + 1.4, genou[2] + 2.6), .9, FL2)
    def tail(k, i, n, a, l, g0, g1):
        g = (g0 + g1) / 2; k.b(0, 0, -l * .52, g, g * .86, l * .8, [T1, T2][i % 2]); k.b(0, 0, -l * .52, g * .8, g * 1.06, l * .72, T3); k.b(0, 0, 0, g0 * .86, g0 * .86, g0 * .86, GRIFFE, (45, 0, 0)); k.b(0, g * .5, -l * .5, g * .5, g * .4, l * .5, T2, (-14, 0, 0))
    with k.chaine("queue", [(0, 9.4, 5.4), (0, 9.2, 7.8), (0, 10.6, 10.2), (0, 13.0, 11.8), (0, 15.6, 11.8), (0, 17.6, 10.2), (0, 18.4, 7.8)], 2.0, 1.2, tail):
        with k.en(0, 0, 0, (-34, 0, 0)):
            k.masse(0, 0, -.5, 2.6, 2.6, 2.2, FL1); k.pointe((0, 0, -1.2), (0, 0, -4.8), 1.5, FL3, neon=True); k.marque("dard", 0, 0, -3.6)
            for t in range(5): u = np.array([np.sin(t * 1.257), np.cos(t * 1.257), 0]); k.corne([tuple(u * .9 + (0, 0, -.6)), tuple(u * 1.9 + (0, 0, -1.6)), tuple(u * 1.7 + (0, 0, -3.2))], .8, FL2, .12, 3)
    for x, L in cotes():
        with ici(k, "torse", 0, 8.2, .5):
            k.masse(x * 2.0, 10.4, -1.0, 2.0, 2.0, 2.4, GRIFFE)
            with k.os("aile" + L, (x * 2.2, 10.8, -1.0)):
                P = (3.4, 4.0, 1.2)
                k.aile(x, [[P, (7.6, 5.6, 1.6), (11.4, 4.6, 2.4)], [P, (7.4, 2.4, 2.4), (10.2, -.4, 3.0)], [P, (5.6, .8, 3.0), (7.2, -3.4, 3.8)], [(1.8, 2.2, .9), (2.6, 0, 2.6), (3.4, -3.0, 4.0)]], GRIFFE, "#f5a623", .62, pli=1, c2="#cf3d17", bord=FL3, bandes=4)
                k.masse(0, 0, 0, 1.8, 1.8, 1.8, T3)
    alleger(k, 1.3)

# ------------------------------------------------------------------ 7d : la baudroie abyssale
E1, E2, E3, E4, OS, CHAIR, CY, CY2 = "#1f5c58", "#2d7a70", "#17444a", "#22343f", "#eadfc2", "#7c1f2c", "#34e2ee", "#d2fbff"

def nageoire(k, rayons, c, c2, g=.4, bouts=OS, rangs=2):
    """Éventail : rayons = [(pied, bout)…], une toile entre deux rayons voisins, une épine d'os au bout de chacun."""
    R = [(np.array(a, float), np.array(b, float)) for a, b in rayons]
    for a, b in R: k.pointe(a, a + (b - a) * .9, g, c2, .55); k.pointe(a + (b - a) * .86, a + (b - a) * 1.12, g * .62, bouts)
    for (a, b), (d, f) in zip(R, R[1:]):
        for j in range(rangs):
            u0, u1 = .9 * j / rangs, .9 * (j + 1) / rangs; p, q = a + (b - a) * (u0 + u1) / 2, d + (f - d) * (u0 + u1) / 2; e = q - p; l = np.linalg.norm(e); e /= l; v = ((b - a) + (f - d)) / 2 * (u1 - u0); H = np.linalg.norm(v); w = np.cross(e, v); w /= np.linalg.norm(w); v = np.cross(w, e)
            k.L.append((k.o + k.R @ ((p + q) / 2 - v * H * (.08 if j == rangs - 1 else 0)), k.R @ np.stack([e, v, w], 1), np.array([l * 1.04, H * 1.06, .2]) / 2, h(c if j else c2), None, None, False, (1, .62) if j == rangs - 1 else None, None))

def fer(rx, rz, z, y, n, a=100, monte=0):
    """Points d'une mâchoire en fer à cheval, avec l'angle de chacun. monte : l'avant est plus haut que les coins."""
    for t in np.linspace(-a, a, n): r = np.radians(t); yield rx * np.sin(r), y + monte * max(0, np.cos(r)), z - rz * np.cos(r), t

def balanes(k, x, y, z, e=1.0):
    """Coquillages accrochés à la peau."""
    for i, (a, b, g) in enumerate(((0, 0, .7), (.62, .3, .55), (-.1, .66, .5), (.45, -.45, .45))): k.b(x, y + a * e, z + b * e, g * e, g * e, g * e, "#a8947a" if i % 2 else "#c6b494", (45, 0, 0) if i % 2 else (0, 0, 0)); k.b(x * 1.0 + np.sign(x) * g * e * .42, y + a * e, z + b * e, g * e * .3, g * e * .5, g * e * .5, E4)

@monstre("7d")
def baudroie(k):
    def trait(cy, rx, ry, pts, g=.3):  # circuit de lumière posé sur le tonneau du corps : pts (angle, z)
        for x in (-1, 1): k.fente([(x * rx * np.sin(np.radians(t)), cy + ry * np.cos(np.radians(t)), z) for t, z in pts], g, CY)
    k.masse(0, 8.4, 2.2, 8.4, 5.6, 5.6, E4)
    with ici(k, "torse", 0, 10.4, 1.4):
        k.masse(0, 10.8, .2, 9.8, 10.0, 9.0, E3); k.masse(0, 10.6, 4.6, 7.4, 7.8, 5.6, E3)
        for z, y, rx, ry, p, a, n in ((-1.4, 11.0, 5.0, 5.1, 2.3, 112, 9), (.7, 11.0, 5.0, 5.0, 2.3, 112, 9), (2.8, 10.9, 4.5, 4.6, 2.3, 112, 9), (4.8, 10.7, 3.7, 3.8, 2.2, 112, 7), (6.5, 10.5, 2.7, 2.9, 1.8, 112, 5)): arc(k, y, z, rx, ry, p, np.linspace(-a, a, n), [E1, E2, E3, E1, E2] if int(z) % 2 else [E2, E1, E1, E3], ep=.7, inc=-8)
        k.b(0, 10.2, -4.3, 7.0, 5.6, .6, CHAIR); k.b(0, 10.2, -4.55, 3.6, 3.2, .3, "#4a1420"); k.b(0, 5.9, 1.0, 5.0, .9, 6.0, "#4a7c74", (4, 0, 0));  # fond de gorge, ventre
        trait(10.9, 5.45, 5.45, [(38, -1.8), (38, .2), (56, .9), (56, 2.6)]); trait(10.9, 5.0, 5.0, [(24, 1.6), (24, 3.2), (40, 4.4)]); trait(10.6, 4.1, 4.1, [(62, 4.2), (62, 5.6), (84, 6.2)])
        # voile du dos : deux éventails, puis les épines d'os
        nageoire(k, [((0, 15.4, -1.0), (0, 19.6, .2)), ((0, 15.4, .6), (0, 20.2, 2.8)), ((0, 15.2, 2.0), (0, 19.0, 5.4)), ((0, 14.8, 3.0), (0, 16.8, 6.4))], E2, E3, .55, rangs=3); nageoire(k, [((0, 14.2, 4.8), (0, 16.2, 7.6)), ((0, 13.4, 5.8), (0, 14.8, 8.8)), ((0, 12.6, 6.6), (0, 13.0, 9.0))], E2, E3)
        for x in (-1, 1):
            [k.pointe((x * 5.0 * np.sin(np.radians(t)), 11 + 5.1 * np.cos(np.radians(t)), z), (x * 6.7 * np.sin(np.radians(t)), 11 + 6.7 * np.cos(np.radians(t)), z + .9), .6, OS) for t, z in ((22, -.8), (24, 1.8), (44, 2.6), (70, 3.2), (48, .4))]; balanes(k, x * 4.9, 13.0, -1.6); balanes(k, x * 4.1, 9.0, 4.4)
        with ici(k, "tete", 0, 11.6, -1.8, (4, 0, 0)):  # le haut du crâne et la mâchoire du haut
            k.masse(0, 13.6, -4.0, 9.4, 5.4, 6.6, E3); arc(k, 11.6, -3.4, 4.8, 4.9, 2.4, np.linspace(-84, 84, 7), [E2, E1, E3], ep=.7, inc=-8); arc(k, 11.9, -5.4, 4.3, 4.2, 2.3, np.linspace(-80, 80, 7), [E1, E2, E1], ep=.7, inc=6); k.b(0, 14.7, -6.9, 4.2, 2.0, 1.8, E2, (34, 0, 0), m="metal"); k.b(0, 13.4, -7.6, 4.6, 1.6, 1.2, E1, (10, 0, 0), m="metal")
            k.b(0, 11.7, -4.0, 7.4, .6, 6.4, CHAIR); k.b(0, 11.0, -1.4, 7.6, 5.0, 1.2, CHAIR)
            for i, (x, y, z, t) in enumerate(fer(4.4, 4.7, -3.2, 11.6, 11, 96, .7)):
                with k.en(x, y, z, (0, -t, 0)): k.b(0, .35, .05, 2.1, 1.5, 1.2, [E1, E2][i % 2]); k.b(0, -.4, -.08, 1.6, .4, .8, CHAIR)
            for i, (x, y, z, t) in enumerate(fer(4.35, 4.75, -3.2, 11.3, 14, 88, .7)): l = (2.5, 1.2, 1.8)[i % 3]; k.corne([(x, y, z), (x * 1.03, y - l * .5, z - .15), (x * .94, y - l, z + .1)], .62, OS, .08, 2)
            for x in (-1, 1):
                with k.en(x * 3.0, 14.2, -6.9, (4, x * -30, x * 20)): k.b(0, 0, 0, 2.4, 1.6, 1.0, NOIR); k.b(0, -.22, -.42, 1.9, .55, .4, CY2, neon=True); k.b(0, -.05, -.3, 1.0, .9, .5, CY, neon=True); k.b(0, .62, -.55, 3.0, .95, 1.9, E2, (-10, 0, 0), m="metal"); k.b(0, -.9, -.3, 2.4, .6, 1.1, E1)
                k.pointe((x * 2.6, 15.4, -6.2), (x * 3.4, 17.2, -5.6), .8, OS); k.pointe((x * 1.3, 15.9, -5.4), (x * 1.6, 17.6, -4.6), .8, OS); k.pointe((x * 3.9, 14.6, -4.4), (x * 5.4, 16.2, -3.8), .7, OS); k.fente([(x * 4.95, 13.2, -5.4), (x * 5.2, 13.2, -3.8), (x * 5.0, 14.4, -3.2)], .3, CY); balanes(k, x * 4.8, 12.6, -2.6)
            k.marque("gueule", 0, 10.6, -9.0)
            def tige(k, i, n, a, l, g0, g1): k.b(0, 0, -l / 2, g0 * .9, g0 * .9, l * 1.1, [E3, E1][i % 2]); k.b(0, 0, 0, g0 * 1.2, g0 * 1.2, g0 * .7, E2); k.pointe((0, g0 * .3, -l * .4), (0, g0 * 1.4, -l * .2), .3, OS)
            with k.chaine("tent1_", [(0, 15.2, -4.2), (0, 17.6, -5.0), (0, 19.0, -6.8), (0, 19.0, -8.8), (0, 17.8, -10.2)], 1.0, .62, tige):
                with k.en(0, 0, 0, (-42, 0, 0)):  # la lanterne
                    k.b(0, 0, -.1, 1.3, 1.3, .6, E3); k.b(0, 0, -1.1, 1.5, 1.5, 1.6, CY, neon=True); k.b(0, 0, -1.1, 1.0, 1.0, 1.9, CY2, neon=True); k.marque("leurre", 0, 0, -1.2)
                    for x in (-1, 1): k.d(.8, x * .8, -1.0, .24, .24, 2.0, E4); k.pointe((x * .45, .3, -1.8), (x * .75, .4, -3.2), .34, CY, neon=True); k.pointe((x * .3, -.4, -1.8), (x * .4, -.7, -3.0), .3, CY, neon=True)
        with ici(k, "machoire", 0, 10.0, -.6, (-7, 0, 0)):  # la mâchoire du bas, une cuve plus large que le crâne
            k.masse(0, 7.6, -3.4, 9.2, 4.0, 7.6, E3); k.b(0, 6.0, -3.2, 5.6, 1.2, 6.0, E1, (-8, 0, 0), m="metal"); k.b(0, 9.0, -4.2, 7.4, .8, 7.4, CHAIR)
            for i, (x, y, z, t) in enumerate(fer(4.75, 5.9, -3.4, 8.9, 13, 100, 0)):
                with k.en(x, y, z, (0, -t, 0)): k.b(0, -.2, 0, 2.0, 1.4, 1.2, [E2, E1][i % 2]); k.b(0, -1.5, .25, 2.0, 1.7, 1.0, [E1, E3][i % 2], (-20, 0, 0)); k.b(0, .55, .1, 1.7, .4, .8, CHAIR)
            for i, (x, y, z, t) in enumerate(fer(4.65, 5.8, -3.4, 9.4, 15, 92, 0)): l = (1.4, 2.7, 1.1, 2.0)[i % 4]; k.corne([(x, y, z), (x * 1.03, y + l * .5, z - .2), (x * .95, y + l, z + .1)], .66, OS, .08, 2)
            k.b(0, 9.7, -4.4, 3.0, .7, 5.0, "#c4847c", (5, 0, 0)); k.b(0, 10.0, -6.6, 2.4, .6, 2.0, "#d49a8e", (-8, 0, 0)); k.b(0, 10.1, -4.6, .3, .3, 4.2, CHAIR, (5, 0, 0))
            for x in (-1, 1): balanes(k, x * 4.7, 7.4, -5.0); k.fente([(x * 4.7, 7.6, -2.8), (x * 4.6, 6.8, -1.6), (x * 4.7, 7.6, -.4)], .28, CY); [k.pointe((x * q, 6.2, -7.4 + q * .4), (x * q * 1.1, 4.8, -8.2 + q * .4), .5, OS) for q in (.7, 2.0, 3.2)]
        for x, L in cotes():
            with ici(k, "aile" + L, x * 4.6, 12.6, 1.2):  # nageoire du flanc
                k.masse(x * 4.9, 12.6, 1.2, 1.8, 2.4, 2.6, E3); B = (x * 5.2, 12.6, 1.2); nageoire(k, [((x * 5.0, 13.4, .8), (x * 7.6, 16.6, 2.6)), ((x * 5.2, 13.0, 1.2), (x * 8.6, 14.9, 3.4)), ((x * 5.2, 12.5, 1.6), (x * 8.6, 12.9, 4.0)), ((x * 5.0, 12.0, 1.8), (x * 7.6, 11.0, 4.2))], E2, E3, .45)
            with ici(k, "bras" + L, x * 4.6, 10.4, -1.8):
                k.masse(x * 5.2, 10.2, -1.9, 2.4, 2.6, 2.8, E1); k.pointe((x * 5.4, 10.0, -1.9), (x * 6.4, 7.4, -2.6), 1.7, E2, .85); k.pointe((x * 6.0, 10.6, -1.7), (x * 7.6, 11.4, -.8), .6, OS)
                with ici(k, "avant" + L, x * 6.4, 7.5, -2.6):
                    k.masse(x * 6.4, 7.5, -2.6, 1.8, 1.7, 1.8, E3); k.pointe((x * 6.4, 7.5, -2.6), (x * 6.3, 5.0, -4.2), 1.9, E1, .8); k.fente([(x * 7.3, 7.0, -3.2), (x * 7.25, 6.2, -3.4), (x * 7.1, 5.6, -4.2)], .26, CY); [k.pointe((x * 6.5, 7.2 - i * .8, -2.0 - i * .5), (x * 7.2, 7.0 - i * .8, -.6 - i * .5), .5, OS) for i in range(3)]
                    k.masse(x * 6.3, 4.8, -4.3, 1.9, 1.3, 1.9, E3)
                    for i in range(4): X = x * (5.6 + i * .5); k.pointe((X, 4.7, -4.6 - (i % 3 > 0) * .3), (X + x * (i - 1.5) * .14, 3.6, -5.5), .5, E2, .8); k.pointe((X + x * (i - 1.5) * .14, 3.8, -5.4), (X + x * (i - 1.5) * .2, 2.3, -5.6), .42, OS)
    for x, L in cotes():
        with ici(k, f"patte{L}1", x * 4.2, 8.6, 2.2):
            k.b(x * 4.2, 8.4, 2.0, 3.0, 4.0, 3.8, E4); k.masse(x * 5.6, 8.2, 1.8, 3.2, 6.0, 5.0, E1); k.b(x * 7.0, 8.6, 1.8, .7, 3.6, 3.2, E2, m="metal"); k.b(x * 5.6, 8.0, -.7, 2.2, 3.4, .6, E2, (8, 0, 0), m="metal"); k.fente([(x * 7.4, 10.1, .6), (x * 7.4, 9.0, 1.4), (x * 7.4, 8.4, .8), (x * 7.4, 6.9, 2.2)], .32, CY); k.fente([(x * 7.4, 9.0, 1.4), (x * 7.4, 9.6, 2.9)], .28, CY)
            [k.pointe((x * 6.2, 9.8 - i * 1.3, 3.8 - i * .2), (x * 7.0, 10.4 - i * 1.4, 5.4 - i * .2), .65, OS) for i in range(3)]; k.b(x * 5.7, 5.2, 1.2, 2.8, 1.8, 1.8, E4, (45, 0, 0)); k.b(x * 5.7, 5.2, 1.2, 3.1, 1.1, 1.1, E2)
            k.pointe((x * 5.7, 5.8, 1.0), (x * 5.7, 1.0, 2.2), 2.7, E1, .9); k.b(x * 5.7, 3.4, .3, 2.0, 2.8, .7, E2, (14, 0, 0), m="metal"); k.fente([(x * 5.1, 4.4, -.1), (x * 6.0, 3.6, .1), (x * 5.4, 2.6, .4)], .28, CY); [k.pointe((x * 6.2, 4.4 - i * 1.2, 2.4 + i * .3), (x * 6.9, 4.6 - i * 1.2, 3.9 + i * .3), .55, OS) for i in range(2)]
            k.b(x * 5.7, .8, 1.2, 3.4, 1.6, 4.0, E3); k.b(x * 5.7, 1.4, .4, 2.8, 1.0, 2.8, E1, (-10, 0, 0), m="metal"); orteils(k, x * 5.7, .78, -.9, 3, 1.25, 1.2, 1.7, E2, OS, 1.6); k.pointe((x * 5.7, .5, 3.0), (x * 5.7, .2, 4.6), .9, OS)
    def tail(k, i, n, a, l, g0, g1): k.masse(0, 0, -l * .45, g0, g0 * 1.05, l * 1.3, [E1, E3][i % 2]); k.d(g0 * .46, 0, -l * .5, .3, g0 * .5, l * .7, E2); k.pointe((0, g0 * .4, -l * .6), (0, g0 * .95, -l * .9), .6, OS)
    with k.chaine("queue", [(0, 10.2, 5.6), (0, 10.0, 7.6), (0, 10.4, 9.2)], 4.0, 2.4, endroit(tail)):
        k.masse(0, 0, 0, 1.6, 2.4, 1.4, E3); nageoire(k, [((0, .8, 0), (0, 4.2, -1.8)), ((0, .4, -.3), (0, 2.2, -2.8)), ((0, 0, -.4), (0, 0, -2.4)), ((0, -.4, -.3), (0, -2.1, -2.7)), ((0, -.8, 0), (0, -3.6, -1.6))], E2, E3, .5)
    alleger(k, 1.3)

# ------------------------------------------------------------------ 8d : le chien des enfers
D1, D2, D3, FER, L1, L2, BRAISE = "#2b2932", "#3c3944", "#4e4a57", "#77727f", "#ff5712", "#ffb42a", "#c93a16"

def maillons(k, x, y, z, n, e=.8):
    """Bout de chaîne qui pend."""
    for i in range(n):
        Y = y - i * e * .82
        if i % 2: k.b(x, Y, z, e * .28, e, e * .7, FER)
        else: k.b(x, Y, z, e * .7, e, e * .28, "#938e9c")

def tete_chien(k, n, e=1.0):
    """Une tête, l'articulation à l'origine, le museau vers -z."""
    B = lambda x, y, z, l, h_, p, *a, **q: k.b(x * e, y * e, z * e, l * e, h_ * e, p * e, *a, **q); V = lambda *p: tuple(np.array(p, float) * e)
    k.masse(*V(0, .5, -1.3), 4.0 * e, 3.5 * e, 3.8 * e, D1); B(0, 1.9, -1.9, 2.6, .9, 2.8, D3, (14, 0, 0), m="metal"); B(0, 1.35, -3.6, 1.3, .9, 2.4, D3, (16, 0, 0)); B(0, .6, -4.2, 2.3, 1.3, 3.2, D2, (5, 0, 0)); B(0, 1.05, -5.6, 1.3, .7, .8, D1); B(0, .3, -5.75, 1.9, 1.0, .5, D3)
    for x in (-1, 1):
        B(x * 1.25, .95, -3.05, 1.6, .95, .7, "#242028", (0, x * -16, x * 22)); B(x * 1.25, .9, -3.35, 1.25, .46, .3, L2, (0, x * -16, x * 22), neon=True); B(x * 1.3, 1.55, -3.2, 2.0, .62, 1.7, D3, (0, x * -12, x * 26), m="metal")
        B(x * 1.95, -.1, -1.9, .8, 2.0, 2.4, D2, (0, x * 14, 0)); B(x * 2.05, .1, -.4, .7, 2.6, 1.6, D3, (0, x * 20, 0)); B(x * 1.3, .15, -3.4, .9, .7, 1.8, D3, (0, x * 14, x * 10)); k.fente([V(x * 2.4, .4, -2.7), V(x * 2.45, -.3, -2.1), V(x * 2.4, -.8, -2.4)], .28 * e, L1)
        k.pointe(V(x * 1.35, 1.6, -.7), V(x * 2.1, 4.7, .3), 1.7 * e, D2, .1); k.pointe(V(x * 1.4, 2.0, -1.25), V(x * 1.95, 3.8, -.6), .8 * e, BRAISE, .1)
        k.pointe(V(x * .85, .2, -5.4), V(x * .85, -1.35, -5.6), .55 * e, BLANC_OS)
    k.dents(-.5 * e, .5 * e, 0, -5.75 * e, 3, .6 * e, BLANC_OS, irreguliere=False); k.dents_cote(1.05 * e, .05 * e, -4.7 * e, -2.9 * e, 4, .75 * e, BLANC_OS); B(0, -.1, -3.6, 1.7, .4, 3.4, L1, neon=True); B(0, -.9, -2.0, 1.9, 1.6, .5, L2, neon=True)
    k.marque("gueule" if n == "" else "gueule" + n, *V(0, -.6, -6.2))
    with k.os("machoire" + n, V(0, -.5, -1.4), (-30, 0, 0)):
        k.masse(*V(0, -.2, -.3), 3.0 * e, 1.6 * e, 1.8 * e, D1); B(0, -.35, -2.1, 1.9, .9, 3.6, D2); B(0, -.65, -3.3, 1.5, .8, 1.3, D3); B(0, .13, -2.0, 1.3, .3, 3.0, L1, neon=True); k.pointe(V(0, -.6, -3.3), V(0, -1.7, -3.7), .8 * e, D1)
        k.dents(-.45 * e, .45 * e, 0, -3.75 * e, 3, .55 * e, BLANC_OS, bas=False, irreguliere=False); k.dents_cote(.85 * e, .05 * e, -3.0 * e, -1.3 * e, 3, .65 * e, BLANC_OS, bas=False); [k.pointe(V(x * .75, 0, -3.5), V(x * .8, 1.45, -3.8), .5 * e, BLANC_OS) for x in (-1, 1)]

@monstre("8d")
def cerbere(k):
    k.masse(0, 8.6, 3.4, 5.0, 4.6, 6.0, D1)
    with ici(k, "torse", 0, 9.0, 1.0):
        k.masse(0, 9.2, -2.8, 8.6, 7.8, 6.4, D1); k.masse(0, 9.2, 1.4, 5.8, 5.4, 6.4, D1); k.masse(0, 8.9, 4.8, 6.2, 5.8, 5.0, D1)
        for z, y, rx, ry, p, a, n in ((-3.0, 9.4, 4.1, 3.9, 2.0, 60, 5), (-1.2, 9.4, 3.8, 3.7, 2.0, 96, 7), (.6, 9.4, 3.2, 3.2, 2.0, 104, 7), (2.4, 9.2, 3.0, 3.0, 2.0, 104, 7), (4.2, 9.1, 3.1, 3.0, 2.0, 74, 5), (6.0, 9.0, 2.7, 2.7, 1.8, 74, 5)): arc(k, y, z, rx, ry, p, np.linspace(-a, a, n), [D2, D3, D1] if int(z * 2) % 4 else [D3, D2, D1], ep=.7, inc=-10, m=None)
        # le poitrail fendu : un sillon et trois paires de côtes de lave
        k.b(0, 8.6, -5.9, 5.0, 5.4, 1.2, D1, (-10, 0, 0)); k.b(0, 5.8, -3.6, 4.0, 1.0, 4.6, D2, (12, 0, 0), m="metal")
        with k.en(0, 8.6, -6.5, (-10, 0, 0)):
            k.b(0, -.4, 0, .75, 4.0, .4, L1, neon=True); k.b(0, .1, -.12, .9, .9, .4, L2, (0, 0, 45), neon=True); k.marque("coeur", 0, 0, -.4)
            for i in range(3):
                for x in (-1, 1): k.fente([(x * .3, .9 - i * 1.15, -.05), (x * 1.4, 1.25 - i * 1.1, -.05), (x * 2.5, 1.95 - i * 1.05, .1)], .42, L1); k.b(x * 1.55, .45 - i * 1.1, .02, 1.7, .55, .5, D3, (0, 0, x * 22))
        for x in (-1, 1):
            k.fente([(x * 3.5, 8.4, .2), (x * 3.55, 9.4, 1.0), (x * 3.5, 8.0, 2.0)], .34, L1); k.fente([(x * 2.2, 6.9, -.8), (x * 2.3, 6.6, .8), (x * 2.0, 6.6, 2.6)], .34, L1)
            [k.pointe((x * 2.0, 12.4 - i * .5, -1.4 + i * 1.8), (x * 2.7, 13.8 - i * .5, -.3 + i * 1.9), .8, D3) for i in range(4)]
        for i in range(6): flamme(k, (0, 12.4 - i * .25, -2.0 + i * 1.55), (0, 16.2 - i * .6, .2 + i * 1.7), 1.6 - i * .12, L2 if i % 2 else L1, neon=i % 2 == 0, vague=.3 * (-1) ** i)
        # trois cous, trois têtes : celle du milieu plus haute, les autres tournées vers les côtés
        for n, x, y, z, tx, ty, tz, lacet, e in (("2", -2.6, 9.9, -3.6, -4.9, 11.6, -6.0, 30, .92), ("3", 2.6, 9.9, -3.6, 4.9, 11.6, -6.0, -30, .92), ("", 0, 10.6, -3.6, 0, 13.2, -6.8, 0, 1.08)):
            with ici(k, "cou" + (n or "1"), x, y, z):
                k.b(x, y, z, 3.4, 3.8, 3.8, D1); A, T = np.array([x, y, z]), np.array([tx, ty, tz]); k.pointe(A - (T - A) * .2, T + (T - A) * .1, 3.7 * e, D1, .98); u = (T - A) / np.linalg.norm(T - A)
                with k.en(*(A + (T - A) * .55), (float(np.degrees(np.arcsin(u[1]))), float(np.degrees(np.arctan2(-u[0], -u[2]))), 0)):
                    k.b(0, 0, 0, 4.1 * e, 4.1 * e, .9, D3); [k.pointe((a * 1.9 * e, b * 1.9 * e, 0), (a * 3.0 * e, b * 3.0 * e, -.3), .7, FER) for a, b in ((-1, 0), (1, 0), (.7, -.8), (-.7, -.8), (0, -1.05))]; k.d(1.9 * e, .9, -1.1, .5, 1.6, 1.6, D2); k.d(1.0, 1.9 * e, -1.0, 1.7, .5, 1.7, D3, (0, 0, -20)); k.b(0, -1.6 * e, -1.0, 1.6, .5, .8, L1, neon=True)
                if n: maillons(k, x + (tx - x) * .55 + np.sign(x) * 1.0, 9.0, -6.9, 6)
                else: maillons(k, 2.3, 10.2, -7.3, 6); maillons(k, -2.3, 10.2, -7.3, 4)
                with k.os("tete" + n, (tx, ty, tz), (-4, lacet, 0)):
                    tete_chien(k, n, e)
                    for i, (a, b, c, dx, dy, dz) in enumerate(((0, 1.8, -1.7, .2, 5.0, -.2), (.3, 1.7, -.5, .5, 6.3, 1.7), (1.0, 1.4, .1, 1.9, 4.9, 2.3), (-.9, 1.5, .1, -1.6, 5.2, 2.5), (0, .9, .4, 0, 4.8, 4.0), (-.5, 1.6, -.9, -.9, 4.7, .5))): flamme(k, (a, b, c), (dx, dy, dz), (1.5 - .05 * i) * e, (L2, L1, BRAISE, BRAISE, L1, L1)[i], neon=i in (0, 1), vague=.36 * (-1) ** i)
    for i, z in ((1, -3.2), (2, 4.6)):
        for x, L in cotes():
            with ici(k, f"patte{L}{i}", x * 3.2, 8.8, z):
                k.b(x * 3.0, 8.6, z, 2.6, 3.8, 3.4, D1); X = x * (4.5 if i == 1 else 3.9)
                k.masse(X, 8.3, z, 2.8, 5.6, 4.4, D1); k.b(X + x * 1.2, 9.3, z, .8, 2.6, 3.4, D3, (0, 0, x * 14), m="metal"); k.b(X + x * 1.35, 7.4, z - .8, .6, 2.6, 1.6, D2, (12, 0, 0)); k.b(X + x * 1.35, 7.4, z + 1.0, .6, 2.6, 1.5, D3, (12, 0, 0)); k.fente([(X + x * 1.72, 8.2, z + .1), (X + x * 1.7, 7.4, z + .2), (X + x * 1.5, 6.2, z - .3)], .36, L1); k.pointe((X + x * .9, 10.4, z), (X + x * 1.9, 12.0, z + .7), 1.0, D3)
                G, C = ((X + x * .3, 5.0, z + .3), (X + x * .4, 1.5, z - .8)) if i == 1 else ((X + x * .2, 5.0, z - .9), (X + x * .3, 2.8, z + 1.7))
                k.pointe((X, 6.8, z), G, 2.9, D1, .85); k.b(*G, 2.7, 1.7, 1.7, D3, (45, 0, 0)); k.pointe(G, C, 2.4, D2, .9); mil = (np.array(G) + C) / 2; k.pointe(mil + (0, 1.0, -1.0), mil + (0, -1.1, -1.05), 1.6, D3, .9); k.fente([mil + (x * 1.15, 1.2, .1), mil + (x * 1.2, .2, -.3), mil + (x * 1.15, -.9, .1)], .34, L1); k.fente([mil + (-.5, .9, -1.8), mil + (.3, .2, -1.8), mil + (-.1, -.8, -1.75)], .28, L1)
                if i == 2: k.b(*C, 2.2, 1.5, 1.5, D3, (45, 0, 0)); k.pointe(C, (C[0], .7, z + .8), 2.0, D1, .95); k.pointe((C[0], 3.0, z + 2.0), (C[0], 4.2, z + 3.4), .8, D3)
                zp = z - (1.0 if i == 1 else -.4); k.b(C[0], .85, zp, 3.3, 1.6, 2.6, D1); k.b(C[0], 1.6, zp - .1, 2.4, .7, 1.8, D2, m="metal"); orteils(k, C[0], .78, zp - 1.1, 4, .84, .84, 1.4, D3, FER, 1.3)
    def tail(k, i, n, a, l, g0, g1): segment(D1, m=None, epine=D3, neon=L1)(k, i, n, a, l, g0, g1); k.b(0, 0, 0, g0 * .95, g0 * .95, g0 * .7, D2)
    with k.chaine("queue", [(0, 9.6, 6.4), (0, 8.2, 8.6), (0, 7.4, 10.2), (0, 8.4, 11.4)], 2.7, 1.4, endroit(tail)), k.en(r=(0, 0, 180)):
        k.b(0, 0, -.1, 1.7, 1.7, 1.3, D3); k.marque("queue", 0, 2, -.8)
        for i, (x, y, z) in enumerate(((0, 5.4, -.4), (.9, 3.9, -1.6), (-.9, 4.2, -.9), (.5, 3.0, .7), (-.4, 2.6, -2.0))): flamme(k, (x * .4, .2, -.4), (x, y, z), 1.7 - i * .15, (L2, L1, L1, BRAISE, BRAISE)[i], neon=i < 2, vague=.3 * (-1) ** i)
    alleger(k, 2.4)

# ------------------------------------------------------------------ 9d : le tyrannosaure-machine
K1, K2, K3, K4, ACIER, MG, CN, CN2 = "#2a2a33", "#3b3b47", "#51515f", "#74748a", "#c9c9d6", "#ff2ccb", "#27dcf5", "#d6fbff"

def rotule(k, x, y, z, d, ep=.6):
    """Articulation mécanique vue de côté : flasque, bague, axe. x : la face, le disque sort vers l'extérieur."""
    s = np.sign(x); disque(k, x, y, z, d, ep, K2); disque(k, x + s * .2, y, z, d * .7, ep, K4, 30); disque(k, x + s * .36, y, z, d * .4, ep, K1)

def verin(k, a, b, g=.5):
    a, b = np.array(a, float), np.array(b, float); k.pointe(a, a + (b - a) * .6, g, K3, 1); k.pointe(a + (b - a) * .4, b, g * .6, ACIER, 1)

@monstre("9d")
def trex(k):
    k.masse(0, 9.6, 2.2, 6.0, 4.8, 4.8, K1)
    with ici(k, "torse", 0, 10.2, 1.0):
        k.masse(0, 10.4, -1.6, 7.8, 6.8, 6.4, K1); k.masse(0, 10.3, 2.6, 7.0, 6.0, 5.6, K1)
        for z, y, rx, ry, p, a, n in ((-3.4, 10.5, 3.7, 3.4, 2.0, 70, 5), (-1.4, 10.5, 3.9, 3.6, 2.0, 76, 5), (.6, 10.5, 3.8, 3.5, 2.0, 76, 5), (2.6, 10.4, 3.6, 3.3, 2.0, 70, 5), (4.4, 10.3, 3.0, 2.9, 1.8, 70, 5)): arc(k, y, z, rx, ry, p, np.linspace(-a, a, n), [K2, K3, K2, K3, K2] if int(z * 2) % 4 else [K1, K2, K3, K2, K1], ep=.7, inc=-9)
        for i in range(5): z = -3.6 + i * 1.7; k.b(0, 7.3 + .12 * i, z, 4.6 - i * .2, .9, 1.3, [K3, K2][i % 2], (-10, 0, 0)); k.d(2.75 - i * .1, 7.9 + .1 * i, z, .7, 1.7, 1.2, K2, (0, 0, 36)); i < 4 and k.d(1.5, 6.88 + .12 * i, z - .1, 1.2, .3, .34, CN if i % 2 == 0 else MG, neon=True)
        k.b(0, 8.6, -4.6, 4.2, 3.2, 1.0, K2, (-20, 0, 0), m="metal"); k.d(.6, 7.9, -4.9, 1.3, .3, .3, CN, (-20, 0, 32), neon=True); k.marque("coeur", 0, 8.6, -5.4)
        for x in (-1, 1):  # longue ligne magenta qui court de l'épaule à la hanche
            k.fente([(x * 3.1, 13.2, -3.4), (x * 3.3, 13.3, -1.4), (x * 3.95, 12.4, .4), (x * 3.9, 12.2, 2.4)], .34, MG); k.b(x * 4.1, 9.2, .2, .5, 2.4, 2.2, K3, (0, 0, x * -8), m="metal"); [k.b(x * 4.4, 9.9 - i * .7, .2, .2, .3, 1.6, K1) for i in range(3)]
        # les deux canons : affût, bloc arrière, fût octogonal, lentille
        k.b(0, 14.0, .9, 3.0, 1.6, 3.2, K2, m="metal"); k.b(0, 14.7, .9, 6.6, .8, 1.6, K3); k.b(0, 14.9, .9, 1.4, 1.2, 2.2, K1)
        for x, L in cotes():
            with k.en(x * 3.7, 16.0, .4, (3, x * -4, 0)):
                k.b(-x * .4, -1.3, .5, 1.6, 1.4, 2.0, K1); k.b(0, 0, 1.5, 2.7, 2.6, 3.6, K1, m="metal"); k.b(0, 1.2, 1.4, 1.9, .5, 3.0, K3, m="metal"); k.b(x * 1.3, 0, 1.5, .4, 1.5, 2.6, K2); k.b(x * 1.52, .3, 1.5, .16, .3, 1.8, CN, neon=True); k.b(0, 0, 3.5, 1.9, 1.8, .7, K3); k.b(0, 0, 3.85, 1.1, .4, .2, MG, neon=True)
                for a in (0, 45): k.b(0, 0, -1.4, 1.95, 1.95, 3.2, K2, (0, 0, a)); k.b(0, 0, -1.0, 2.35, 2.35, .4, K3, (0, 0, a)); k.b(0, 0, -.2, 2.35, 2.35, .4, K3, (0, 0, a))
                for i in range(8): t = np.radians(i * 45); k.b(1.42 * np.sin(t), 1.42 * np.cos(t), -3.3, 1.3, .6, 2.0, [K3, K2][i % 2], (0, 0, -i * 45))  # la bouche, creuse
                k.b(0, 0, -3.6, 2.0, 2.0, .3, CN, neon=True); k.b(0, 0, -3.75, 1.2, 1.2, .3, CN2, (0, 0, 45), neon=True); k.marque("canon" + L, 0, 0, -4.6)
        with ici(k, "cou1", 0, 11.2, -3.4):
            k.masse(0, 11.2, -3.8, 5.4, 5.6, 4.0, K1); k.pointe((0, 11.0, -3.2), (0, 12.4, -7.4), 4.8, K1, .86); arc(k, 11.9, -4.9, 2.9, 3.0, 1.5, np.linspace(-100, 100, 7), [K2, K3, K2], ep=.6, inc=-14); arc(k, 12.2, -6.3, 2.7, 2.8, 1.4, np.linspace(-100, 100, 7), [K3, K2, K1], ep=.6, inc=-14)
            for x in (-1, 1): k.fente([(x * 2.6, 13.9, -4.6), (x * 3.3, 12.9, -5.5), (x * 3.25, 11.4, -5.0)], .34, MG); verin(k, (x * 1.6, 8.9, -4.6), (x * 1.6, 10.2, -8.0), .7)
            with ici(k, "tete", 0, 12.4, -6.8, (-5, 0, 0)):
                k.masse(0, 12.6, -8.2, 5.2, 4.4, 4.0, K1); k.b(0, 14.8, -8.0, 4.0, 1.2, 3.6, K3, (-4, 0, 0), m="metal"); k.b(0, 13.9, -10.2, 1.7, 1.2, 2.6, K2, (-20, 0, 0), m="metal")
                k.b(0, 12.3, -11.2, 3.3, 1.9, 4.8, K2, (-3, 0, 0), m="metal"); k.b(0, 13.15, -11.9, 1.9, .7, 3.2, K3, (-10, 0, 0)); k.b(0, 12.2, -13.6, 2.7, 1.5, .8, K3, (-6, 0, 0)); k.b(0, 12.7, -13.8, 1.5, .7, .8, K2, (-14, 0, 0)); k.d(1.0, 12.45, -14.0, .42, .22, .16, K1); k.d(1.55, 12.3, -12.9, .7, 1.4, 1.3, K1, (0, -24, 0))
                for x in (-1, 1):
                    k.b(x * 2.1, 13.7, -10.1, 1.7, 1.5, 1.6, "#28242f", (0, x * -14, x * 20)); k.b(x * 2.15, 13.55, -10.55, 1.8, .6, 1.4, MG, (0, x * -14, x * 20), neon=True); k.b(x * 2.05, 14.5, -10.3, 2.5, .85, 2.9, K3, (-8, x * -12, x * 24), m="metal"); k.b(x * 2.1, 12.8, -10.4, 1.3, .7, 2.2, K3, (0, x * -8, x * 14))
                    k.b(x * 2.5, 12.2, -7.8, .9, 3.4, 3.0, K2, (0, x * 8, 0), m="metal"); rotule(k, x * 2.95, 11.2, -7.6, 1.9, .4); k.pointe((x * 2.2, 14.6, -7.4), (x * 2.8, 15.8, -5.6), 1.1, K3); k.b(x * 1.7, 12.6, -12.2, .2, .28, 1.4, MG, (-6, 0, 0), neon=True); k.b(x * 1.65, 11.6, -11.4, .5, .5, 4.2, K1)
                k.b(0, 11.3, -10.8, 2.8, .4, 5.0, MG, neon=True); k.b(0, 10.6, -8.2, 2.8, 2.4, .8, "#6a1c62"); k.dents(-1.1, 1.1, 11.6, -13.7, 4, 1.25, ACIER); k.dents_cote(1.6, 11.6, -13.0, -9.4, 6, 1.2, ACIER, g=.56); k.marque("gueule", 0, 10.6, -14.2)
                with ici(k, "machoire", 0, 11.2, -7.6, (-26, 0, 0)):
                    k.masse(0, 10.6, -8.0, 4.2, 2.2, 2.4, K1); k.b(0, 10.2, -10.5, 3.0, 1.3, 5.2, K2, m="metal"); k.b(0, 9.5, -11.0, 2.4, .9, 3.6, K1); k.b(0, 10.0, -12.9, 2.4, 1.6, 1.0, K3, (10, 0, 0), m="metal"); k.b(0, 10.92, -10.2, 1.7, .3, 4.4, "#8a2a80"); k.d(1.65, 10.2, -10.6, .3, .7, 3.6, K3); k.d(1.82, 10.2, -10.6, .14, .22, 2.2, MG, neon=True)
                    k.dents(-1.0, 1.0, 10.7, -12.9, 4, 1.15, ACIER, bas=False); k.dents_cote(1.4, 10.7, -12.3, -9.2, 6, 1.0, ACIER, bas=False, g=.5)
        for x, L in cotes():
            with ici(k, "bras" + L, x * 3.9, 10.2, -3.0):
                k.masse(x * 4.4, 10.2, -3.0, 2.4, 3.0, 3.0, K1); rotule(k, x * 5.3, 10.4, -3.0, 2.6); k.pointe((x * 4.7, 9.8, -3.0), (x * 5.1, 7.4, -3.4), 1.8, K2, .85)
                with ici(k, "avant" + L, x * 5.1, 7.5, -3.4):
                    k.b(x * 5.1, 7.5, -3.4, 2.0, 1.3, 1.3, K4, (45, 0, 0)); k.pointe((x * 5.1, 7.7, -3.2), (x * 4.8, 6.4, -6.0), 1.9, K1, .9); k.b(x * 5.0, 7.75, -4.8, 1.7, .5, 2.2, K3, (-26, 0, 0), m="metal"); k.b(x * 6.0, 7.1, -4.8, .2, .3, 1.7, MG, (-26, 0, 0), neon=True)
                    with ici(k, "main" + L, x * 4.8, 6.4, -6.0):
                        k.masse(x * 4.8, 6.3, -6.2, 1.9, 1.5, 1.6, K2)
                        for i in range(3): X = x * 4.8 + (i - 1) * .68; k.corne([(X, 6.4, -6.6), (X + (i - 1) * .2, 6.0, -7.8), (X + (i - 1) * .25, 4.9, -8.3), (X + (i - 1) * .1, 3.9, -7.8)], .66, K4, .12, 4)
    for x, L in cotes():
        with ici(k, f"patte{L}1", x * 3.4, 10.2, 2.2):
            k.b(x * 3.4, 10.0, 1.9, 2.6, 3.9, 3.7, K1); X = x * 4.9
            k.masse(X, 9.4, 1.8, 2.6, 6.0, 4.8, K1); k.b(X + x * 1.2, 9.4, 1.2, .8, 4.2, 2.4, K2, (18, 0, 0), m="metal"); k.b(X, 9.0, -.7, 2.2, 3.8, .7, K3, (16, 0, 0), m="metal"); rotule(k, X + x * 1.4, 10.8, 2.4, 3.2); k.fente([(X + x * 1.72, 9.0, 1.4), (X + x * 1.72, 7.4, .7)], .34, MG); k.b(X, 9.2, 4.0, 2.0, 3.6, .8, K2, (-14, 0, 0))
            G, C = (X + x * .3, 6.2, .1), (X + x * .4, 3.2, 2.4); k.pointe((X, 8.4, 1.4), G, 3.0, K1, .85); k.b(*G, 2.6, 1.9, 1.9, K3, (45, 0, 0)); rotule(k, G[0] + x * 1.3, G[1], G[2], 2.0, .5); k.b(G[0], 6.4, -1.15, 1.9, 1.5, .5, K3, (-8, 0, 0), m="metal"); k.b(G[0], 5.75, -1.3, 1.4, .3, .4, MG, neon=True)
            k.pointe(G, C, 2.4, K2, .85); verin(k, (G[0] + x * .9, 7.6, 2.8), (C[0] + x * .9, 3.6, 3.2), .6); k.b(G[0], 4.3, .55, 1.7, 2.4, .6, K3, (-38, 0, 0), m="metal"); k.b(*C, 2.3, 1.5, 1.5, K4, (45, 0, 0)); k.pointe(C, (C[0], .8, .6), 2.3, K1, .95); k.b(C[0], 2.3, .5, 1.8, 1.9, .5, K3, (36, 0, 0)); k.b(C[0], 2.35, .2, 1.1, .26, .3, CN, (36, 0, 0), neon=True)
            k.b(C[0], .75, .5, 3.3, 1.5, 2.8, K2); k.b(C[0], 1.4, .3, 2.4, .8, 2.0, K3, (-10, 0, 0), m="metal"); orteils(k, C[0], .8, -1.0, 3, 1.25, 1.15, 1.8, K3, ACIER, 1.6); k.corne([(C[0], .8, 1.6), (C[0], .7, 2.8), (C[0], .1, 3.6)], .9, K4, .12, 3)
    def tail(k, i, n, a, l, g0, g1):
        g = (g0 + g1) / 2; k.b(0, 0, -l / 2, g, g * .84, l * .98, K1); k.b(0, 0, -l / 2, g * .78, g * 1.06, l * .9, K2); k.masse(0, 0, 0, g0 * .92, g0 * .92, g0 * .8, K1); k.b(0, g * .52, -l * .5, g * .6, g * .3, l * .86, K3, (10, 0, 0)); k.d(g * .52, .1, -l * .5, .24, g * .5, l * .8, K3)
        k.d(g * .52 + .1, .12, -l * .5, .16, max(.2, g * .1), l * .96, MG, neon=True); k.d(g * .3, -g * .54, -l * .5, max(.2, g * .1), .16, l * .5, CN, neon=True); k.pointe((0, g * .5, -l * .35), (0, g * .95, -l * .85), g * .34, K4)
    with k.chaine("queue", [(0, 10.4, 4.2), (0, 9.9, 6.2), (0, 9.9, 8.1), (0, 10.8, 9.6), (0, 12.3, 10.6), (0, 14.2, 11.0)], 4.2, 1.2, endroit(tail)):
        k.pointe((0, 0, .1), (0, 0, -1.8), 1.0, K4, .15); k.marque("queue")
    alleger(k, 1.6)
