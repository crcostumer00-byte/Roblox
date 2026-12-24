"""Le combattant du jeu, dessin original : cheveux en flammes, bandeau, veste ouverte, bandages, hakama.
Sculpté debout, puis chaque membre est ramené au repère de la pièce R15 qu'il habille (face vers -z, main droite vers +x)."""
import numpy as np, math
from sculpter import Forme, sculpter
from falaises import tour

c = lambda r, g, b: (r / 255, g / 255, b / 255)
PEAU, CHEVEUX, MECHE = c(244, 184, 140), c(44, 38, 78), c(240, 84, 66)
VESTE, OR, HAKAMA = c(28, 104, 116), c(250, 190, 70), c(84, 50, 98)
CORAIL, BANDE, BOIS, ENCRE = c(232, 66, 58), c(246, 222, 186), c(150, 92, 58), c(34, 22, 40)
# centre des pièces R15 (tailles standard), bassin à l'origine
C = {"LowerTorso": (0, 0, 0), "UpperTorso": (0, 1, 0), "Head": (0, 2.4, 0)}
for cote, s in (("Right", 1), ("Left", -1)):
    C |= {cote + "UpperArm": (1.5 * s, 1.169, 0), cote + "LowerArm": (1.5 * s, .576, 0), cote + "Hand": (1.5 * s, -.1, 0),
          cote + "UpperLeg": (.5 * s, -.621, 0), cote + "LowerLeg": (.5 * s, -1.401, 0), cote + "Foot": (.5 * s, -2.099, 0)}

def corps():
    f = []; m = [""]
    def o(t, p, coul, r=(0, 0, 0), f_="Sphere", mat="SmoothPlastic", fondu=None, vif=.5):
        f.append(Forme(f_, t, tour(*p, *r), coul, mat, m[0], fondu, vif)); return f[-1]
    b = lambda t, p, coul, r=(0, 0, 0), **k: o(t, p, coul, r, "Block", **k)
    def pointe(p, d, l, e, coul, courbe=(0, 0, 0)):  # mèche ou ruban qui s'affine
        p, d = np.array(p, float), np.array(d, float); d /= np.linalg.norm(d); n = 6
        for i in range(n):
            u = i / (n - 1); q = d + np.array(courbe) * u; q /= np.linalg.norm(q)
            z = q; x = np.cross((0, 1, 0) if abs(z[1]) < .95 else (1, 0, 0), z); x /= np.linalg.norm(x); y = np.cross(z, x)
            w = e * (1 - u) ** .75 + .035
            f.append(Forme("Sphere", (w, w * .8, l / n * 2.1), [*p, *np.stack([x, y, z], 1).ravel()], coul, "SmoothPlastic", m[0], .09))
            p = p + q * l / n

    m[0] = "Head"
    o((1.46, 1.42, 1.4), (0, 2.52, .02), PEAU); o((1.04, .84, 1), (0, 2.12, -.12), PEAU, fondu=.3); o((.5, .36, .42), (0, 1.88, -.34), PEAU, fondu=.24)
    o((.13, .15, .2), (0, 2.27, -.7), PEAU, fondu=.1)
    for s in (1, -1):
        o((.2, .38, .28), (s * .73, 2.34, .05), PEAU, fondu=.06)
        o((.4, .46, .16), (s * .3, 2.42, -.6), c(255, 250, 244), (0, -s * .35, 0))
        o((.27, .37, .12), (s * .285, 2.41, -.665), c(214, 92, 40), (0, -s * .3, 0))
        o((.14, .24, .08), (s * .28, 2.41, -.715), ENCRE, (0, -s * .3, 0))
        o((.1, .12, .06), (s * .28 + .05, 2.5, -.74), (1, 1, 1), mat="Neon")
        b((.46, .075, .14), (s * .31, 2.645, -.645), ENCRE, (0, -s * .35, -s * .06))  # cils
        b((.44, .11, .14), (s * .33, 2.79, -.63), CHEVEUX, (0, -s * .38, s * .24))   # sourcil décidé
    o((.34, .075, .1), (.05, 2.03, -.655), c(120, 44, 50), (0, 0, .16))
    b((.32, .11, .08), (0, 2.31, -.745), BANDE, (0, 0, .06)) # pansement sur le nez
    b((.1, .08, .09), (0, 2.31, -.765), c(232, 190, 150))
    o((1.56, .27, 1.5), (0, 2.93, .02), CORAIL, (-.1, 0, 0))
    o((.4, .2, .07), (0, 2.985, -.735), OR)
    pointe((.06, 2.86, .74), (.5, -.35, 1), 1.15, .2, CORAIL, (.2, .5, .2)); pointe((-.06, 2.84, .74), (-.35, -.8, 1), 1, .19, CORAIL, (-.2, .5, .2))
    o((.26, .24, .2), (0, 2.85, .77), CORAIL)
    o((1.6, 1.1, 1.56), (0, 3.02, .1), CHEVEUX); o((1.5, 1.2, .9), (0, 2.6, .42), CHEVEUX)
    for x, y, z, d, l, e in [(0, 3.4, -.1, (.05, 1, .1), 1.05, .62), (.42, 3.3, -.1, (.6, 1, .1), .95, .55), (-.42, 3.3, -.1, (-.55, 1, .15), 1, .56), (.18, 3.35, .4, (.3, 1, .75), 1.1, .6),
                             (-.3, 3.3, .45, (-.4, .9, .8), 1.05, .58), (.62, 2.95, .2, (1, .5, .35), .85, .5), (-.62, 2.95, .2, (-1, .5, .35), .85, .5), (0, 2.9, .72, (.05, .5, 1), .95, .6),
                             (.42, 2.6, .66, (.5, -.05, 1), .7, .46), (-.42, 2.6, .66, (-.5, -.05, 1), .7, .46), (.2, 2.25, .68, (.2, -.6, .8), .5, .4), (-.2, 2.25, .68, (-.2, -.6, .8), .5, .4)]:
        pointe((x, y, z), d, l, e, CHEVEUX, (0, .35, .25))
    for x, d, l, e, k in [(-.5, (-.45, -.75, -.42), .72, .34, CHEVEUX), (-.24, (-.35, -.55, -.75), .66, .34, CHEVEUX), (.5, (.5, -.8, -.4), .72, .34, CHEVEUX), (.08, (.55, -.42, -.75), .74, .36, MECHE)]:
        pointe((x, 3.2, -.56), d, l, e, k, (0, -.9, .2))
    for s in (1, -1): pointe((s * .7, 2.75, -.2), (s * .12, -1, -.15), .62, .24, CHEVEUX, (-s * .2, 0, -.2))

    m[0] = "UpperTorso"
    o((.62, .8, .6), (0, 1.86, .04), PEAU); o((1.62, 1.1, .96), (0, 1.36, 0), PEAU); o((1.24, 1.3, .8), (0, .62, 0), PEAU, fondu=.3)
    for s in (1, -1):
        o((.78, .54, .36), (s * .36, 1.42, -.34), PEAU, fondu=.1); o((.62, .5, .6), (s * .72, 1.62, .02), PEAU, fondu=.3)
        o((.34, .2, .16), (s * .17, .98, -.36), PEAU, fondu=.07)
    for i in range(4): o((1.33 + .03 * i, .27, .9), (0, .3 + .175 * i, -.015), BANDE, (0, 0, (-1) ** i * .07), fondu=.035)
    b((1.78, 1.62, .4), (0, .98, .32), VESTE, fondu=.3)
    for s in (1, -1):
        b((.34, 1.58, .98), (s * .84, .97, .02), VESTE, (0, 0, s * .03), fondu=.3)
        b((.46, 1.6, .2), (s * .7, .98, -.5), VESTE, (0, s * .28, -s * .05), fondu=.25)
        o((.8, .42, 1.02), (s * .74, 1.7, .02), VESTE, fondu=.25)
        b((.1, 1.66, .13), (s * .47, .98, -.555), OR, (.02, 0, -s * .05))        # galon
        b((.5, .1, .16), (s * .7, .2, -.5), OR, (0, s * .28, 0))
        b((.12, .1, .98), (s * .98, .19, .02), OR)
    b((1.7, .1, .12), (0, .19, .5), OR)
    # emblème du dos : le point d'impact et ses ondes
    o((.42, .42, .1), (0, 1.02, .535), OR)
    for r, n in ((.4, 14), (.6, 20)):
        for i in range(n):
            a = i * 2 * math.pi / n; b((2 * math.pi * r / n * 1.15, .075, .08), (math.sin(a) * r, 1.02 + math.cos(a) * r, .53), OR, (0, 0, -a), fondu=.02)
    # écharpe
    o((1.24, .42, 1.12), (0, 1.86, .02), CORAIL, (.12, 0, 0)); o((1.1, .34, 1), (0, 2.0, .04), CORAIL, (-.1, 0, .06), fondu=.05)
    pointe((.42, 1.9, .46), (.7, .1, 1), 1.9, .46, CORAIL, (.2, -.7, .3)); pointe((.3, 1.84, .5), (.45, -.35, 1), 1.4, .38, CORAIL, (.2, -.7, .2))

    m[0] = "LowerTorso"
    o((1.62, 1, 1.06), (0, -.14, 0), HAKAMA)
    for i in range(2): o((1.6, .2, 1.08), (0, .24 - i * .15, 0), CORAIL, (0, 0, (-1) ** i * .04), fondu=.03)
    o((.34, .3, .26), (.34, .16, -.52), CORAIL)
    pointe((.36, .1, -.56), (.12, -1, -.1), .85, .2, CORAIL, (.2, 0, 0)); pointe((.3, .1, -.56), (-.25, -1, -.12), .65, .18, CORAIL, (-.1, 0, 0))

    for cote, s in (("Right", 1), ("Left", -1)):
        m[0] = cote + "UpperArm"
        o((.74, .74, .76), (s * 1.34, 1.5, 0), PEAU); o((.58, 1.16, .62), (s * 1.46, 1.16, 0), PEAU, fondu=.25); o((.4, .6, .3), (s * 1.44, 1.2, -.2), PEAU, fondu=.15)
        o((.96, .66, 1), (s * 1.24, 1.62, 0), VESTE)
        for i in range(7):  # manche arrachée
            a = i / 7 * 2 * math.pi; pointe((s * 1.32 + math.cos(a) * .36, 1.48, math.sin(a) * .4), (math.cos(a) * .3 + s * .3, -1, math.sin(a) * .3), .34 + .1 * (i % 2), .3, VESTE)
        m[0] = cote + "LowerArm"
        o((.54, .56, .56), (s * 1.48, .86, 0), PEAU); o((.6, 1, .62), (s * 1.5, .54, 0), BANDE)
        for i in range(6): o((.66 - .02 * abs(i - 3.4), .22, .68 - .02 * abs(i - 3.4)), (s * 1.5, .86 - i * .15, 0), BANDE, (0, 0, (-1) ** i * .16), fondu=.03)
        pointe((s * 1.78, .3, .12), (s * .5, -.6, .6), .55, .16, BANDE, (0, -.4, .3))
        m[0] = cote + "Hand"
        b((.52, .52, .66), (s * 1.5, -.1, 0), PEAU, vif=.7)
        for i in range(4):
            z = (i - 1.5) * .17
            o((.34, .34, .19), (s * 1.54, -.36, z), PEAU, fondu=.03); o((.26, .3, .18), (s * 1.28, -.27, z), PEAU, fondu=.03)
        o((.2, .46, .22), (s * 1.34, -.18, -.38), PEAU, (.3, 0, s * .5), fondu=.05)
        o((.6, .2, .7), (s * 1.5, .1, 0), BANDE); o((.62, .15, .74), (s * 1.5, -.1, 0), BANDE, (0, 0, .2), fondu=.03)
        m[0] = cote + "UpperLeg"
        o((.98, 1.3, 1.08), (s * .5, -.62, 0), HAKAMA); o((.94, .7, 1), (s * .46, -.3, 0), HAKAMA, fondu=.3); o((1.06, .8, 1.14), (s * .53, -.95, 0), HAKAMA, fondu=.3)
        for z in (-1, 1): b((.12, 1.05, .16), (s * .62, -.72, z * .5), HAKAMA, (z * .08, 0, s * .05), fondu=.1)  # plis
        m[0] = cote + "LowerLeg"
        o((1.02, .84, 1.1), (s * .52, -1.16, 0), HAKAMA); o((.74, .3, .8), (s * .51, -1.5, 0), HAKAMA, fondu=.1)
        o((.6, .15, .66), (s * .5, -1.62, 0), CORAIL)
        o((.48, .9, .52), (s * .5, -1.75, 0), BANDE)
        for i in range(3): o((.52, .2, .56), (s * .5, -1.72 - i * .14, 0), BANDE, (0, 0, (-1) ** i * .14), fondu=.03)
        m[0] = cote + "Foot"
        o((.5, .42, .5), (s * .5, -1.98, .02), PEAU); o((.52, .3, .86), (s * .5, -2.04, -.2), PEAU, fondu=.2)
        for i in range(4): o((.15, .14, .2), (s * .5 + (i - 1.5) * .125, -2.08, -.62 + abs(i - 1.3) * .035), PEAU, fondu=.03)
        b((.66, .13, 1.24), (s * .5, -2.185, -.16), BOIS, vif=.6)
        for k in (1, -1): b((.12, .1, .5), (s * .5 + k * .17, -1.93, -.3), CORAIL, (.45, k * .55, 0))
    r = sculpter(f, 7600, True, .55, membres=True)
    return [(n, mat, k, v - np.array(C[n]), t, x) for n, mat, k, v, t, x in r]

LISTE = {"combattant": corps}
