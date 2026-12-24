"""Les trois géants du décor : dragon, oni, tortue-île. Chaque morceau est sculpté en petit (1 unité = quelques studs) ; client/Geants les agrandit et les anime.
Repère d'un morceau : l'articulation à l'origine, y en haut, l'avant vers -z."""
import math, numpy as np
from sculpter import Forme, sculpter
DOUX = np.array([.62, .62, .76])  # ombres bleutées, pas violettes
def rgb(r, g, b): return (r / 255, g / 255, b / 255)
def rot(x=0, y=0, z=0):
    """Angles en degrés, comme CFrame.Angles."""
    a, b, c = map(math.radians, (x, y, z)); X = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]]); Y = np.array([[math.cos(b), 0, math.sin(b)], [0, 1, 0], [-math.sin(b), 0, math.cos(b)]]); Z = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]]); return X @ Y @ Z
class Atelier:
    def __init__(s): s.f = []
    def pose(s, f, p, t, c, r=None, mat="SmoothPlastic", fondu=None, nom="", vif=.38):
        R = np.eye(3) if r is None else (rot(*r) if isinstance(r, tuple) else r); s.f.append(Forme(f, t, [*p, *R.ravel()], c, mat, nom, fondu, vif)); return s.f[-1]
    def boule(s, p, t, c, r=None, **k): return s.pose("Sphere", p, t if isinstance(t, tuple) else (t,) * 3, c, r, **k)
    def bloc(s, p, t, c, r=None, **k): return s.pose("Block", p, t, c, r, **k)
    def tube(s, a, b, d, c, **k):
        """Cylindre de a vers b."""
        a, b = np.array(a, float), np.array(b, float); u = b - a; l = np.linalg.norm(u); u /= l; w = np.array([0, 1, 0]) if abs(u[1]) < .9 else np.array([1, 0, 0]); v = np.cross(w, u); v /= np.linalg.norm(v)
        return s.pose("Cylinder", (a + b) / 2, (l, d, d), c, np.stack([u, v, np.cross(u, v)], 1), **k)
    def tige(s, pts, d0, d1, c, n=None, plat=1, **k):
        """Forme souple et pointue le long d'une courbe : cornes, flammes, moustaches."""
        P = np.array(pts, float); t = np.linspace(0, len(P) - 1, 40); i = np.minimum(t.astype(int), len(P) - 2); f = (t - i)[:, None]; g = lambda j: P[np.clip(j, 0, len(P) - 1)]
        Q = .5 * (2 * g(i) + (g(i + 1) - g(i - 1)) * f + (2 * g(i - 1) - 5 * g(i) + 4 * g(i + 1) - g(i + 2)) * f ** 2 + (3 * g(i) - g(i - 1) - 3 * g(i + 1) + g(i + 2)) * f ** 3)
        L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1))]; n = n or int(np.clip(L[-1] / max((d0 + d1) / 2, .02) * 1.5, 4, 26))
        for k0 in range(n):
            u0, u1 = k0 / n, (k0 + 1) / n; a, b = [np.array([np.interp(u * L[-1], L, Q[:, j]) for j in range(3)]) for u in (u0, u1)]; d = d0 + (d1 - d0) * (u0 + u1) / 2; e = b - a; l = np.linalg.norm(e); e /= l
            w = np.array([1, 0, 0]) if abs(e[0]) < .9 else np.array([0, 1, 0]); v = np.cross(e, w); v /= np.linalg.norm(v); s.pose("Sphere", (a + b) / 2, (l * 1.9, d, d * plat), c, np.stack([e, v, np.cross(e, v)], 1), fondu=d * .5, **k)
    def fini(s, budget, **k): return sculpter(s.f, budget, sol=False, voile=DOUX, **k)

JADE, JADE2, JADE3, CREME, OR, CORAIL, ORANGE = rgb(46, 170, 158), rgb(26, 122, 128), rgb(120, 214, 186), rgb(255, 232, 186), rgb(246, 186, 66), rgb(238, 78, 62), rgb(255, 142, 66)
IVOIRE, NUIT, AMBRE = rgb(255, 246, 222), rgb(30, 26, 48), rgb(255, 206, 64)

def anneau():
    """Un tronçon du dragon : 1,6 d'axe en axe, diamètre 2."""
    A = Atelier(); A.tube((0, 0, -1.15), (0, 0, 1.15), 1.92, JADE)
    for z, d, n in ((-.55, 1.0, 7), (.25, 1.02, 8)):  # deux rangs d'écailles qui se chevauchent
        for i in range(n):
            a = math.radians(-18 + 216 * i / (n - 1)); x, y = math.cos(a) * d * .93, math.sin(a) * d * .93
            A.boule((x, y, z), (.30, .62, .98), JADE2 if i % 2 else JADE3, rot(0, 0, math.degrees(a)) @ rot(0, -10, 0), fondu=.02)
    for z in (-.62, .18): A.bloc((0, -.86, z), (1.16, .42, .76), CREME, (9, 0, 0), fondu=.05, vif=.7)
    A.tige([(0, .8, -.5), (0, 1.25, -.05), (0, 1.62, .55), (0, 1.62, 1.25)], .62, .08, CORAIL, plat=.42); A.tige([(0, .82, -.05), (0, 1.12, .3), (0, 1.25, .75)], .4, .06, ORANGE, plat=1.2)
    return A.fini(620)

def tete():
    """Tête sans la mâchoire. Le cou arrive en z = 0, le museau en z = -4,6."""
    A = Atelier()
    A.boule((0, .1, -.6), (2.5, 2.3, 2.6), JADE); A.boule((0, .25, -1.7), (2.15, 1.7, 2.2), JADE); A.bloc((0, .02, -3.05), (1.5, .95, 2.5), JADE, (-3, 0, 0), vif=.7); A.boule((0, .2, -4.1), (1.55, .98, 1.05), JADE)
    A.boule((0, .55, -2.7), (.75, .6, 2.6), JADE3, (-6, 0, 0), fondu=.1)
    for s in (-1, 1):
        A.boule((s * .42, .62, -4.3), (.52, .5, .66), JADE, (0, s * 16, 0)); A.boule((s * .5, .56, -4.62), (.2, .2, .16), NUIT)  # naseaux
        A.boule((s * .78, .82, -2.02), (.62, .5, 1.5), JADE2, (-14, s * 12, s * -22), fondu=.1); A.tige([(s * .74, .98, -2.6), (s * .95, 1.16, -1.9), (s * 1.24, 1.6, -1.0), (s * 1.5, 1.95, -.2)], .3, .05, ORANGE)  # arcade et sourcil de flamme
        A.boule((s * .82, .46, -2.2), (.5, .52, .74), AMBRE, (0, s * 10, 0), mat="Neon"); A.boule((s * 1.03, .47, -2.27), (.12, .44, .16), NUIT, (0, s * 10, 0))
        A.tige([(s * .62, 1.0, -.95), (s * .95, 1.95, -.25), (s * 1.3, 2.75, .9), (s * 1.35, 3.5, 2.3)], .46, .1, OR); A.tige([(s * 1.02, 2.1, -.1), (s * 1.7, 2.6, -.45), (s * 2.05, 3.2, -.35)], .3, .07, OR); A.tige([(s * 1.28, 2.75, .9), (s * 2.0, 3.0, 1.2), (s * 2.5, 3.6, 1.5)], .26, .06, OR)  # bois
        for k, (y, z, l, c) in enumerate(((.9, -.5, 2.6, CORAIL), (.35, -.35, 2.9, ORANGE), (-.25, -.3, 2.6, CORAIL), (-.75, -.35, 2.1, ORANGE))): A.tige([(s * 1.02, y, z), (s * (1.6 + .1 * k), y + .28, z + l * .35), (s * (1.75 + .1 * k), y - .05, z + l * .7), (s * (2.2 + .1 * k), y + .12, z + l)], .74, .08, c, plat=.6)  # crinière
        A.tige([(s * .95, .2, -.4), (s * 1.75, .75, -.2), (s * 2.35, 1.35, .5)], .7, .1, JADE3, plat=.4)  # oreille
        A.tige([(s * .74, .08, -4.05), (s * 1.6, -.1, -4.7), (s * 2.5, .5, -4.2), (s * 3.0, 0, -2.8), (s * 3.7, .7, -1.2), (s * 3.9, .3, .6)], .2, .05, OR)  # longue moustache
        for z, l in ((-4.42, .52), (-3.9, .72), (-3.35, .42), (-2.9, .5), (-2.45, .36)): A.tige([(s * (.52 if z < -4 else .66), -.32, z), (s * (.54 if z < -4 else .68), -.38 - l, z + .06)], .26, .05, IVOIRE, n=3)
    for x, z, l in ((0, -.6, 3.1), (-.55, -.45, 2.8), (.55, -.45, 2.8), (0, .1, 2.7)): A.tige([(x, 1.05, z), (x * 1.3, 1.85, z + l * .35), (x * 1.5, 1.75, z + l * .7), (x * 1.9, 2.15, z + l)], .86, .1, CORAIL if x == 0 else ORANGE, plat=.7)
    A.bloc((0, -.3, -3.1), (1.2, .2, 2.3), rgb(150, 40, 58), fondu=.02); return A.fini(6400)

def machoire():
    """Pivot au coin de la gueule, à (0, -.35, -1.5) de la tête."""
    A = Atelier(); A.bloc((0, -.3, -1.35), (1.28, .42, 2.7), JADE, vif=.8); A.boule((0, -.3, -2.55), (1.2, .5, .8), JADE); A.boule((0, -.28, .1), (1.7, .8, 1.1), JADE); A.bloc((0, -.46, -1.3), (.86, .3, 2.5), CREME, vif=.8, fondu=.05)
    A.boule((0, -.05, -1.35), (.72, .22, 2.0), rgb(240, 96, 110), (4, 0, 0), fondu=.02)
    for s in (-1, 1):
        for z, l in ((-2.65, .5), (-2.2, .62), (-1.7, .36), (-1.2, .42)): A.tige([(s * .5, -.1, z), (s * .52, -.04 + l, z)], .22, .05, IVOIRE, n=3)
        A.tige([(s * .5, -.4, -2.1), (s * .75, -1.0, -1.7), (s * .7, -1.6, -1.0), (s * .95, -1.9, -.2)], .42, .06, ORANGE, plat=.6)
    A.tige([(0, -.45, -2.6), (0, -1.15, -2.5), (0, -1.75, -1.9), (0, -2.5, -1.5)], .6, .06, CORAIL, plat=.7); return A.fini(1500)

def patte():
    """Patte courte, hanche à l'origine, griffes vers l'avant."""
    A = Atelier(); A.boule((0, -.35, .1), (1.0, 1.5, 1.3), JADE, (20, 0, 0)); A.tube((0, -.7, .35), (0, -1.75, -.2), .62, JADE); A.boule((0, -1.85, -.35), (.86, .5, .9), JADE2)
    A.tige([(0, -.75, .5), (0, -.8, 1.1), (0, -.35, 1.7)], .5, .06, CORAIL, plat=.6)
    for x in (-.32, 0, .32): A.tige([(x, -1.88, -.6), (x * 1.5, -1.9, -1.05), (x * 1.7, -2.12, -1.35)], .34, .2, JADE, n=4); A.tige([(x * 1.7, -2.1, -1.3), (x * 1.8, -2.3, -1.62), (x * 1.8, -2.62, -1.7)], .24, .04, IVOIRE, n=4)
    A.tige([(0, -1.9, .05), (0, -2.1, .35), (0, -2.45, .4)], .26, .04, IVOIRE, n=4); return A.fini(900)

def queue():
    A = Atelier(); A.tige([(0, 0, -.8), (0, 0, .6), (0, .05, 1.8)], 1.7, .7, JADE)
    for x, y, l, c in ((0, .5, 3.6, CORAIL), (.35, .1, 3.0, ORANGE), (-.35, .1, 3.0, ORANGE), (0, -.35, 2.8, CORAIL), (.55, .6, 2.4, CORAIL), (-.55, .6, 2.4, CORAIL)): A.tige([(x * .4, y * .4, .9), (x * 2, y * 2.2, 1.0 + l * .35), (x * 1.4, y * 1.6, 1 + l * .7), (x * 3, y * 3.4, 1 + l)], .8, .08, c, plat=.7)
    return A.fini(1100)

def perle():
    A = Atelier(); A.boule((0, 0, 0), 1.6, rgb(255, 214, 110), mat="Neon"); return A.fini(180)

# ---------------------------------------------------------------- oni : 10 unités de haut
PEAU, PEAU2, CRIN, FER, BRONZE, CORDE, TISSU, MOUSSE = rgb(206, 74, 58), rgb(166, 50, 48), rgb(48, 50, 104), rgb(86, 92, 112), rgb(196, 138, 66), rgb(232, 190, 116), rgb(58, 72, 150), rgb(122, 164, 78)
def oni_torse():
    """Bassin à l'origine, épaules à y = 3,5 et x = +-2,3."""
    A = Atelier(); A.boule((0, .5, -.1), (3.3, 2.4, 2.7), PEAU); A.boule((0, 1.7, -.15), (3.5, 2.8, 2.8), PEAU); A.boule((0, 3.0, 0), (4.6, 2.3, 2.7), PEAU); A.boule((0, 1.1, -.75), (2.4, 2.0, 2.0), PEAU)
    for s in (-1, 1):
        A.boule((s * .95, 2.75, -.98), (1.95, 1.35, .95), PEAU, (0, s * 14, 0), fondu=.12); A.boule((s * 1.5, 3.75, .1), (2.0, 1.2, 1.8), PEAU)
        A.tige([(s * .12, 2.32, -1.5), (s * .8, 2.12, -1.5), (s * 1.7, 2.45, -1.2)], .2, .08, PEAU2, n=8)  # sous les pectoraux
        for y in (1.75, 1.2, .68): A.boule((s * .42, y, -1.38), (.8, .56, .6), PEAU, fondu=.05)  # abdominaux
        A.tige([(s * 1.0, 1.95, -1.4), (s * 1.12, 1.2, -1.5), (s * .95, .5, -1.5)], .14, .08, PEAU2, n=7)
    for i in range(13):  # collier de prière en travers du torse
        t = i / 12; a = math.pi * t; A.boule((-1.9 + 3.6 * t, 3.9 - 2.9 * math.sin(a * .5) ** 1.4, -.75 - 1.1 * math.sin(a) ** .6), .5 if i % 4 else .66, OR if i % 4 == 0 else rgb(150, 70, 60), fondu=.01)
    for i in range(3): A.bloc((0, .15 + i * .62, -1.5 + abs(i - 1) * .06), (1.7, .07, .12), PEAU2, fondu=.02)
    A.tige([(-1.9, .1, 0), (-1.45, .0, -1.2), (0, -.1, -1.72), (1.45, .0, -1.2), (1.9, .1, 0), (1.45, .1, 1.2), (0, .1, 1.5), (-1.45, .1, 1.2), (-1.9, .1, 0)], .72, .72, CORDE, n=30)  # corde
    for x in (-1.0, 0, 1.0): A.bloc((x, -.75, -1.62 + abs(x) * .22), (.42, 1.1, .1), IVOIRE, (6, 0, x * 5), fondu=.01); A.boule((x, -.2, -1.74 + abs(x) * .22), (.4, .5, .4), CORDE)
    A.tube((0, .2, 0), (0, -1.5, .05), 3.5, TISSU); A.bloc((0, -.9, -1.5), (1.5, 2.4, .3), rgb(196, 52, 52), (4, 0, 0), fondu=.02)
    for x, y, z, t in ((1.3, 4.35, .7, 1.3), (-1.2, 4.3, .8, 1.5), (0, 3.9, 1.15, 1.6), (-1.9, 3.7, 1.0, 1.1)): A.boule((x, y, z), (t, .6, t), rgb(140, 196, 84), fondu=.04, vif=.6)  # mousse des siècles
    return A.fini(6000)
def oni_tete():
    """Cou à l'origine."""
    A = Atelier(); A.boule((0, 1.0, -.15), (2.15, 2.3, 2.2), PEAU); A.boule((0, .45, -.55), (2.0, 1.25, 1.75), PEAU); A.boule((0, .95, -1.25), (.62, .55, .62), PEAU2, fondu=.12); A.tube((0, -.7, .2), (0, .6, .1), 1.6, PEAU)
    A.bloc((0, .2, -1.35), (1.25, .34, .3), NUIT, fondu=.02, vif=.8)
    for s in (-1, 1):
        A.boule((s * .5, 1.42, -1.0), (.95, .36, .55), PEAU2, (0, s * -10, s * 20), fondu=.08); A.boule((s * .48, 1.17, -1.1), (.5, .3, .3), AMBRE, (0, s * -14, s * 14), mat="Neon")
        A.tige([(s * .42, .12, -1.4), (s * .5, .5, -1.52), (s * .56, .92, -1.46)], .3, .05, IVOIRE, n=5); A.tige([(s * .16, .36, -1.46), (s * .16, .12, -1.5)], .2, .06, IVOIRE, n=3)
        A.tige([(s * .62, 1.95, -.45), (s * 1.15, 2.6, -.7), (s * 1.3, 3.5, -.45), (s * 1.0, 4.3, .1)], .74, .1, IVOIRE); A.tube((s * .6, 1.85, -.42), (s * .76, 2.12, -.5), .86, OR)
        A.tige([(s * 1.0, 1.0, .1), (s * 1.6, 1.3, .2), (s * 1.9, 1.55, .45)], .5, .1, PEAU, plat=.5); A.boule((s * 1.12, .62, .05), .34, OR)
        for y, l in ((2.0, 2.0), (1.35, 2.5), (.6, 2.4), (-.1, 1.9)): A.tige([(s * .8, y, .35), (s * 1.5, y + .25, .9), (s * 1.6, y - .3, 1.5), (s * 2.1, y - .5, 1.4 + l * .5)], 1.0, .1, CRIN, plat=.7)
    for x, y in ((0, 2.15), (0, 1.3), (-.5, 1.9), (.5, 1.9), (0, .4)): A.tige([(x, y, .3), (x * 1.6, y + .7, 1.1), (x * 1.8, y + .2, 2.0), (x * 2.2, y + .3, 2.8)], 1.15, .12, CRIN, plat=.8)
    A.tige([(0, -.1, -1.2), (0, -.75, -1.35), (0, -1.5, -1.0)], .8, .1, CRIN); return A.fini(3600)
def oni_bras():
    """Épaule à l'origine, coude à y = -2,3."""
    A = Atelier(); A.boule((0, -.2, 0), (1.9, 1.9, 1.8), PEAU); A.boule((0, -1.3, 0), (1.5, 2.5, 1.5), PEAU); A.boule((0, -2.3, 0), 1.15, PEAU)
    for y, d in ((-1.35, 1.72), (-1.75, 1.62)): A.tube((0, y - .09, 0), (0, y + .09, 0), d, PEAU2)  # tatouages
    for y, l, c in ((-.42, 2.55, FER), (.02, 2.4, BRONZE), (.45, 2.1, FER)): A.boule((0, y, 0), (l, .95, l), c, fondu=.02)  # épaulière en trois lames
    for i in range(8): a = math.pi * i / 4; A.boule((1.24 * math.cos(a), -.42, 1.24 * math.sin(a)), .24, OR)
    A.boule((0, .92, 0), .55, OR); return A.fini(1500)
def oni_avant():
    """Coude à l'origine, poing fermé à y = -2,9 ; le manche de la massue passe selon z."""
    A = Atelier(); A.boule((0, -.1, 0), 1.1, PEAU); A.boule((0, -1.1, 0), (1.75, 2.7, 1.7), PEAU); A.tube((0, -.75, 0), (0, -2.0, 0), 1.86, BRONZE)
    for y in (-.85, -1.9): A.tube((0, y - .12, 0), (0, y + .12, 0), 2.0, OR)
    A.boule((0, -2.85, 0), (1.5, 1.35, 1.6), PEAU)
    for z in (-.54, -.18, .18, .54): A.boule((-.5, -3.05, z), (.75, .6, .42), PEAU, fondu=.05)
    A.boule((.55, -2.75, -.35), (.55, .5, .9), PEAU, (20, 0, 0), fondu=.05); return A.fini(1300)
def oni_massue():
    """Tenue à l'origine, tête vers -z."""
    A = Atelier(); A.tube((0, 0, 1.4), (0, 0, -1.6), .5, rgb(120, 74, 52)); A.boule((0, 0, 1.5), .8, OR)
    for i in range(6): A.tube((0, 0, .9 - i * .32), (0, 0, .74 - i * .32), .6, CORDE)
    for i, (a, b, d) in enumerate(((-1.5, -2.9, 1.1), (-2.7, -4.3, 1.45), (-4.1, -5.7, 1.8))): A.tube((0, 0, a), (0, 0, b), d, FER)
    for z, d in ((-1.55, 1.25), (-2.85, 1.6), (-4.25, 1.95), (-5.7, 2.0)): A.tube((0, 0, z - .12), (0, 0, z + .12), d, BRONZE)
    for z, r, n in ((-2.2, .55, 5), (-3.5, .74, 6), (-4.75, .92, 7), (-5.3, .92, 7)):
        for i in range(n): a = 2 * math.pi * (i + z) / n; u = np.array([math.cos(a), math.sin(a), 0]); A.tige([u * (r - .08) + [0, 0, z], u * (r + .42) + [0, 0, z]], .4, .06, IVOIRE, n=3)
    return A.fini(2400)
def oni_jambes():
    """Bassin à l'origine, pieds à y = -4,2."""
    A = Atelier()
    for s in (-1, 1):
        A.boule((s * 1.05, -1.0, 0), (1.85, 2.9, 1.95), TISSU, (0, 0, s * 8)); A.boule((s * 1.35, -2.7, .05), (1.35, 2.2, 1.45), PEAU, (0, 0, s * 4)); A.tube((s * 1.36, -2.3, 0), (s * 1.42, -3.5, 0), 1.45, BRONZE); A.boule((s * 1.42, -3.85, -.4), (1.55, .9, 2.3), PEAU)
        for x in (-.42, 0, .42): A.boule((s * 1.42 + x, -4.0, -1.45), (.42, .4, .6), PEAU, fondu=.05); A.tige([(s * 1.42 + x, -3.95, -1.6), (s * 1.42 + x, -4.05, -1.98)], .24, .05, IVOIRE, n=3)
    return A.fini(2200)

# ---------------------------------------------------------------- tortue : carapace de 8 unités de long
ROCHE, ROCHE2, ROCHE3, HERBE, HERBE2, BARBE = rgb(112, 146, 152), rgb(82, 112, 126), rgb(150, 178, 172), rgb(126, 176, 86), rgb(158, 202, 104), rgb(232, 240, 226)
def tortue_corps():
    """Le ventre à y = 0 ; prairie sur le dessus (y = 3,1 au centre)."""
    A = Atelier(); h = np.random.default_rng(4); A.boule((0, .55, 0), (6.4, 1.9, 7.6), rgb(196, 176, 132)); A.boule((0, 1.35, 0), (7.4, 3.0, 8.6), ROCHE2)
    for n, r, y, t in ((14, .97, 1.0, 1.75), (11, .82, 1.95, 1.9)):  # grandes plaques de roche
        for i in range(n):
            a = 2 * math.pi * (i + (.5 if n == 11 else 0)) / n; p = (math.sin(a) * 3.55 * r, y, -math.cos(a) * 4.15 * r); u = math.degrees(-a)
            A.bloc(p, (t * h.uniform(.95, 1.1), t * .82, .72), ROCHE if i % 2 else ROCHE3, rot(0, u, 0) @ rot(24 if n == 14 else 48, 0, 0) @ rot(0, 0, h.uniform(-7, 7)), fondu=.02, vif=.5)
            if n == 14 and i % 2: A.tige([(p[0] * 1.02, .75, p[2] * 1.02), (p[0] * 1.17, .95, p[2] * 1.15), (p[0] * 1.27, 1.35, p[2] * 1.24)], .62, .1, ROCHE2)
    A.boule((0, 2.35, 0), (5.7, 1.5, 6.7), HERBE); A.boule((.7, 2.75, 1.1), (3.0, .95, 3.0), HERBE2, fondu=.3); A.boule((-1.3, 2.6, -1.2), (2.6, .9, 2.8), HERBE2, fondu=.3)
    for i in range(16): a = i * .39 + h.uniform(-.1, .1); A.boule((math.sin(a) * 2.75, 2.35 - h.uniform(0, .25), -math.cos(a) * 3.25), (h.uniform(.7, 1.1), h.uniform(.5, .9), h.uniform(.7, 1.1)), HERBE, fondu=.2)  # l'herbe déborde
    for x, z, t in ((1.9, -1.8, .8), (-2.1, 1.7, .9), (2.2, .6, .55), (-.4, -2.9, .7)): A.bloc((x, 2.75, z), (t, t, t * .9), ROCHE3, (h.uniform(-20, 20), h.uniform(0, 90), 12), fondu=.02, vif=.6)
    return A.fini(6000)
def tortue_tete():
    """Base du cou à l'origine."""
    A = Atelier(); A.tige([(0, -.2, .8), (0, .15, -.6), (0, .8, -1.7), (0, 1.25, -2.5)], 2.0, 1.5, ROCHE, n=9); A.boule((0, 1.5, -2.9), (2.0, 1.75, 2.3), ROCHE); A.boule((0, 1.25, -3.75), (1.5, 1.15, 1.3), ROCHE); A.tige([(0, 1.65, -3.9), (0, 1.4, -4.45), (0, .95, -4.6)], .9, .2, ROCHE3, n=5)
    A.bloc((0, .92, -3.75), (1.35, .1, 1.2), NUIT, fondu=.01)
    for i in range(5): A.boule((0, -.45 + i * .34, .2 - i * .62), (1.3, .5, .7), rgb(206, 190, 146), (30, 0, 0), fondu=.06)
    for s in (-1, 1):
        A.boule((s * .8, 1.72, -3.3), (.46, .56, .6), rgb(255, 214, 92), mat="Neon"); A.boule((s * 1.0, 1.7, -3.4), (.14, .32, .28), NUIT); A.boule((s * .82, 2.02, -3.25), (.72, .34, .95), ROCHE2, (0, s * 8, s * -14), fondu=.05)
        A.tige([(s * .55, 2.2, -2.7), (s * .85, 2.8, -2.45), (s * .85, 3.3, -1.9)], .5, .08, rgb(236, 220, 176)); A.boule((s * .36, 1.62, -4.3), .16, NUIT)
        for k, (z, l) in enumerate(((-3.9, 1.5), (-3.4, 1.9), (-2.9, 1.5))): A.tige([(s * (.45 + .1 * k), .85, z), (s * (.62 + .1 * k), .2, z - .1), (s * (.5 + .1 * k), -.4, z + .1), (s * (.66 + .1 * k), .8 - l, z + .2)], .55, .07, BARBE)
    A.tige([(0, .8, -4.1), (0, .1, -4.25), (0, -.7, -3.95), (0, -1.35, -4.05)], .75, .08, BARBE); A.boule((0, 2.35, -2.5), (1.3, .5, 1.5), HERBE, fondu=.2); return A.fini(3400)
def tortue_patte():
    """Hanche à l'origine, sol à y = -2,2."""
    A = Atelier(); A.boule((0, -.1, 0), (2.0, 1.8, 2.1), ROCHE); A.tube((0, -.3, 0), (0, -1.95, -.05), 1.55, ROCHE); A.boule((0, -1.8, -.15), (1.95, .85, 2.1), ROCHE)
    for x, y, z in ((.72, -.7, -.3), (-.72, -.7, -.3), (.7, -1.2, .3), (-.7, -1.2, .3), (0, -.8, -.75), (0, -1.3, .75)): A.boule((x, y, z), (.5, .5, .5), ROCHE2, fondu=.04)
    for x in (-.58, 0, .58): A.tige([(x, -1.85, -.95), (x * 1.05, -2.0, -1.45)], .5, .16, rgb(236, 220, 176), n=3)
    return A.fini(1000)
def tortue_queue():
    A = Atelier(); A.tige([(0, 0, -.5), (0, -.1, .8), (0, .1, 2.0), (0, .6, 3.0)], 1.3, .25, ROCHE)
    for z, y, t in ((.6, .45, .7), (1.3, .45, .6), (2.0, .55, .5)): A.tige([(0, y - .1, z), (0, y + t, z + .35)], t, .08, ROCHE2, plat=.4, n=4)
    return A.fini(500)

LISTE = {"geant-dragon-anneau": anneau, "geant-dragon-tete": tete, "geant-dragon-machoire": machoire, "geant-dragon-patte": patte, "geant-dragon-queue": queue, "geant-dragon-perle": perle,
    "geant-oni-torse": oni_torse, "geant-oni-tete": oni_tete, "geant-oni-bras": oni_bras, "geant-oni-avant": oni_avant, "geant-oni-massue": oni_massue, "geant-oni-jambes": oni_jambes,
    "geant-tortue-corps": tortue_corps, "geant-tortue-tete": tortue_tete, "geant-tortue-patte": tortue_patte, "geant-tortue-queue": tortue_queue}
