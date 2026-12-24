"""Les 8 gants de la boutique. Repère de la main R15 (phalanges vers -y, pouce vers -z) et de l'avant-bras. Le gauche est le miroir du droit."""
import json, math, os, numpy as np
from sculpter import Forme, sculpter
from falaises import tour
D = json.load(open(os.path.dirname(os.path.abspath(__file__)) + "/sortie/formes.json"))
GANTS = {k: d for k, d in D.items() if d["genre"] == "gant"}

def gant(nom):
    d = GANTS["gant-" + nom]; A, B, mat = d["couleur"], d["accent"], d["materiau"]
    f = []; pi = math.pi
    def o(membre, t, p, coul, r=(0, 0, 0), g="Sphere", m="SmoothPlastic", **k): f.append(Forme(g, t, tour(*p, *r), coul, m, membre, **k))
    def main(t, p, coul=A, r=(0, 0, 0), g="Sphere", m=mat, **k): o("main", t, p, coul, r, g, m, **k)
    def bras(t, p, coul=A, r=(0, 0, 0), g="Sphere", m=mat, **k): o("bras", t, p, coul, r, g, m, **k)
    ombre = lambda c, q: tuple(x * q for x in c)
    def poing(coul=A, m=mat, e=1.0, **k):
        main((.92 * e, .8 * e, 1.0 * e), (0, .06, 0), coul, g="Block", m=m, vif=.6, **k)
        for i in range(4):
            z = (i - 1.5) * .25 * e
            main((.5 * e, .52 * e, .29 * e), (.12, -.32 * e, z), coul, m=m, fondu=.04); main((.44 * e, .5 * e, .27 * e), (-.26 * e, -.22 * e, z), coul, m=m, fondu=.04)
        main((.34 * e, .68 * e, .36 * e), (-.2 * e, -.04, -.54 * e), coul, (.25, 0, .5), m=m, fondu=.07)
    def anneau(h, larg, y, coul, m="SmoothPlastic", r=(0, 0, 0), membre=bras, **k): membre((h, larg, larg), (0, y, 0), coul, (r[0], r[1], pi / 2 + r[2]), "Cylinder", m, **k)
    def tours(n, rayon): return [(math.cos(i / n * 2 * pi) * rayon, math.sin(i / n * 2 * pi) * rayon, i / n * 2 * pi) for i in range(n)]

    if nom == "bandes":
        poing(e=.86)
        for i in range(3): anneau(.2, 1.0, .3 - i * .17, A if i % 2 else B, mat, (.1, 0, (-1) ** i * .14), main)
        for i in range(6): anneau(.24, .82 - .015 * i, -.45 + i * .17, B if i % 2 else A, mat, (0, 0, (-1) ** i * .15))
        for z, a in ((.2, .5), (.34, .9)): bras((.09, .75, .2), (.42, -.28, z), A, (a, 0, .4), "Block", vif=.8)
    elif nom == "cuir":
        main((1.24, 1.14, 1.34), (0, -.06, .02)); main((1.1, .7, 1.2), (.06, -.34, -.02), fondu=.4); main((.46, .92, .5), (-.3, .02, -.6), A, (.3, 0, .3), fondu=.08)
        anneau(.5, .98, -.4, ombre(A, .8), mat); anneau(.13, 1.04, -.14, B); anneau(.1, 1.02, -.62, B)
        for i in range(4): main((.42, .07, .08), (.0, .32 - i * .14, .64 + .012 * i), B, (0, 0, .3 * (-1) ** i), "Block", "SmoothPlastic")
        main((.12, .5, .5), (.62, -.05, .02), B, m="SmoothPlastic")
    elif nom == "bambou":
        poing(ombre(A, .62), "Fabric", .92)
        for i in range(4): main((.36, .26, .22), (.34, -.3, (i - 1.5) * .235), A, (0, 0, .7), "Block")
        for x, z, a in tours(9, .42):
            h = 1.0 + .16 * (round(a * 9) % 3); bras((h, .29, .29), (x, .04, z), A if round(a / (2 * pi) * 9) % 2 else ombre(A, .82), (0, 0, pi / 2), "Cylinder")
            bras((.07, .33, .33), (x, .1, z), ombre(A, .7), (0, 0, pi / 2), "Cylinder")
        for y in (-.27, .36): anneau(.13, 1.2, y, B); anneau(.09, 1.17, y - .13, B)
    elif nom == "fer":
        poing(ombre(A, .75), e=.95)
        for i in range(4):
            z = (i - 1.5) * .25; main((.4, .3, .23), (.36, -.36, z), A, (0, 0, .75), "Block", vif=.25); main((.3, .22, .22), (.02, -.58, z), A, g="Block", vif=.3)
        main((.2, .72, .9), (.46, .1, 0), A, (0, 0, -.06), "Block", vif=.25); main((.12, .4, .4), (.58, .12, 0), B, (pi / 4, 0, 0), "Block", "SmoothPlastic")
        anneau(.72, .92, 0, A, mat); anneau(.2, 1.1, -.4, A, mat); anneau(.26, 1.22, .34, A, mat, fondu=.2); anneau(.09, 1.28, .46, B); anneau(.08, 1.0, .02, B)
        for x, z, a in tours(8, .56): bras((.14, .14, .14), (x, -.4, z), B, m="SmoothPlastic")
    elif nom == "glace":
        poing(e=.94); r = np.random.default_rng(3)
        for i in range(4): main((.24, .5, .22), (.3, -.42, (i - 1.5) * .25), B, (0, .5, .7), "Block", "Neon", vif=.1)
        for i in range(5): main((.3, r.uniform(.4, .7), .3), (.42, .1 + r.uniform(-.2, .2), (i - 2) * .22), B, (r.uniform(-.4, .4), .6, -r.uniform(.3, .8)), "Block", vif=.12)
        anneau(.6, .9, -.2, A, mat)
        for x, z, a in tours(9, .42):
            h = r.uniform(.7, 1.25); bras((.26, h, .26), (x * 1.12, .02 + h * .28, z * 1.12), B if r.random() < .5 else A, (math.sin(a) * .34, .7, -math.cos(a) * .34), "Block", vif=.12)
    elif nom == "magma":
        main((1.02, .98, 1.08), (0, -.06, 0), B, m="Neon"); anneau(.95, .82, 0, B, "Neon"); r = np.random.default_rng(8)
        for i in range(4):
            z = (i - 1.5) * .28; main((.46, .36, .2), (.3, -.36, z), A, (.1, .1, .6), "Block", vif=.2); main((.38, .34, .2), (-.24, -.36, z), A, (0, 0, -.2), "Block", vif=.2)
        for x, z, a in tours(7, .5): main((.26, .4, .3), (x, .12 + r.uniform(-.06, .06), z), A, (r.uniform(-.2, .2), -a, r.uniform(-.2, .2)), "Block", vif=.2)
        main((.36, .6, .36), (-.24, -.02, -.6), A, (.3, 0, .4), "Block", vif=.3)
        for y in (-.32, .04, .4):
            for x, z, a in tours(7, .43 + .06 * y): bras((.24, .24, .27), (x, y + r.uniform(-.04, .04), z), A, (r.uniform(-.25, .25), -a + y * 3, r.uniform(-.2, .2)), "Block", vif=.2)
    elif nom == "or":
        poing(e=.96)
        for i in range(4): main((.36, .3, .25), (.34, -.34, (i - 1.5) * .25), A, (pi / 4, 0, .7), "Block", vif=.2)
        main((.18, .7, .86), (.46, .1, 0), ombre(A, .85), g="Block"); main((.24, .42, .42), (.54, .12, 0), B, (pi / 4, 0, 0), "Block", "Neon", vif=.2)
        anneau(.8, .9, 0, A, mat); anneau(.14, 1.06, -.42, B); anneau(.3, 1.14, .24, A, mat); anneau(.1, 1.2, .2, B)
        for i, (x, z, a) in enumerate(tours(10, .56)):
            h = .62 if i % 2 else .42; bras((.12, h, .24), (x * 1.04, .4 + h * .3, z * 1.04), A, (0, -a, -.12), vif=.2); bras((.12, .12, .12), (x * 1.1, .42 + h * .6, z * 1.1), B if i % 2 else A, m="SmoothPlastic")
    else:  # dragon
        poing(e=.96)
        for i in range(4):
            z = (i - 1.5) * .26
            for k in range(4): main((.26 - k * .055, .24, .24 - k * .05), (.36 - k * .09, -.42 - k * .15, z), B, (0, 0, -.5 - .1 * k), m="Neon", fondu=.04)
        for y in range(3):
            for z in range(4 - y % 2): main((.13, .32, .3), (.5 - .02 * y, .3 - y * .22, (z - (1.5 if y % 2 == 0 else 1)) * .25), ombre(A, 1.25 if (z + y) % 2 else .8), (pi / 4, 0, -.25), "Block", vif=.25)
        anneau(1, .82, 0, A, mat)
        for y in range(5):
            for x, z, a in tours(8, .4 + .025 * y): bras((.16, .36, .32), (x * math.cos(y * .39) - z * math.sin(y * .39), -.38 + y * .2, x * math.sin(y * .39) + z * math.cos(y * .39)), ombre(A, 1.2 if y % 2 else .85), (0, -a - y * .39, -.35), vif=.3)
        for z in (-1, 1):
            for k in range(5): bras((.3 - k * .05, .36, .3 - k * .05), (.44 + k * .06, .34 + k * .2, z * (.3 + k * .03)), B, (0, 0, -.35 + k * .1), m="SmoothPlastic", fondu=.05)
    droite = sculpter(f, 2200, False, .5, membres=True)
    gauche = [(n + "G", m, c, v * [-1, 1, 1], t[:, ::-1], s) for n, m, c, v, t, s in droite]
    return droite + gauche

LISTE = {k: (lambda n=k[5:]: gant(n)) for k in GANTS}
