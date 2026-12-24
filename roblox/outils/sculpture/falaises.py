"""Falaises des biomes : rocher taillé et tapis de mousse. Les couleurs viennent du biome, dans le jeu. Repère : le côté
visible est vers -x (à gauche), pied à y = 0, 17 x 27 x 24 studs."""
import numpy as np, math
from sculpter import Forme, sculpter

def tour(x, y, z, a=0, b=0, c=0):
    ca, sa, cb, sb, cc, sc = math.cos(a), math.sin(a), math.cos(b), math.sin(b), math.cos(c), math.sin(c)
    X = np.array([[1, 0, 0], [0, ca, -sa], [0, sa, ca]]); Y = np.array([[cb, 0, sb], [0, 1, 0], [-sb, 0, cb]]); Z = np.array([[cc, -sc, 0], [sc, cc, 0], [0, 0, 1]])
    return [x, y, z, *(X @ Y @ Z).ravel()]

ROCHE, MOUSSE, NOIR = (.8, .8, .8), (.85, .85, .85), (.07, .05, .09)

def bruit(g):
    return relief

def relief(P):
    s = lambda a, b, c, o: np.sin(P @ np.array([a, b, c], np.float32) + o)
    return (.34 * s(.55, .3, .7, 0) * s(-.5, .8, .35, 1) + .16 * s(1.3, -.9, 1.1, 2) * s(.8, 1.7, -1.2, .5) + .13 * np.sin(P[..., 1] * 1.9 + 1.4 * s(.3, 0, .35, 1))).astype(np.float32)

def falaise(graine, grotte):
    def faire():
        r = np.random.default_rng(graine); f = []
        def roc(x, y, z, t, a=.14): f.append(Forme("Block", t, tour(x, y, z, *(r.uniform(-a, a, 3))), ROCHE, "Rock", "roche", .5, .16))
        roc(1.5, 13, 0, (14, 27, 24.5), 0)
        etages = [(0, 7.5, 0), (7, 8, 1.4), (14, 7, .4), (20, 6.5, 2)]
        for y, h, recul in etages:  # gradins taillés, plus larges en bas
            z = -12
            while z < 12:
                l = r.uniform(4.5, 8)
                if not (grotte and y < 14 and abs(z + l / 2) < 6.5):
                    roc(-5.6 + recul + r.uniform(-.8, .8), y + h / 2, z + l / 2, (r.uniform(5, 7.5), h * r.uniform(.95, 1.25), l * 1.08))
                z += l
        for _ in range(4):  # éboulis
            z = r.uniform(-10, 10)
            if grotte and abs(z) < 7: z += 9 * np.sign(z or 1)
            t = r.uniform(2.2, 4.4); roc(-9 - r.uniform(0, 1.4), t * .3, np.clip(z, -10.5, 10.5), (t, t * .9, t * 1.1), .6)
        if grotte:
            f.append(Forme("Sphere", (5, 15.5, 11), tour(-6.2, 2, 0), NOIR, "Slate", "noir"))
            for k in range(9):
                t = k / 8 * math.pi; f.append(Forme("Block", (3.4, 3.6, 3.6), tour(-7.4, 1.6 + math.sin(t) * 8, math.cos(t) * 6.4, t, .2, .3), ROCHE, "Rock", "roche", .5, .2))
        m = lambda x, y, z, t: f.append(Forme("Sphere", t, tour(x, y, z), MOUSSE, "Grass", "mousse", .9))
        f.append(Forme("Block", (15.5, 2.6, 24.6), tour(1.2, 27, 0), MOUSSE, "Grass", "mousse", .9, .8))
        for z in np.arange(-11, 11.6, 2.2):  # mousse qui déborde et coule
            m(-5.6 + r.uniform(-.7, .7), 26.6, z, (4.4, 3, 3.6)); l = r.uniform(2, 9)
            if r.random() < .7: m(-7 + r.uniform(-.4, .5), 26 - l * .45, z, (2, l, 2.4))
        for _ in range(5): m(-8 + r.uniform(-.3, .8), r.choice([7.6, 14.6]) + .3, r.uniform(-10, 10) * (1 if not grotte else 1), (3.4, 1.3, r.uniform(3, 5)))
        for _ in range(3): m(r.uniform(-3, 5), 28.4, r.uniform(-8, 8), (6, 2.4, 6))
        return sculpter(f, 3800, True, 7, bruit, marge=1.15)
    return faire

LISTE = {f"falaise-{i}": falaise(i * 7, False) for i in (1, 2, 3)} | {"falaise-grotte": falaise(5, True)}
