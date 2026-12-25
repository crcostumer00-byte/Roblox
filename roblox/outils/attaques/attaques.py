"""Les attaques : poses clés du corps et plans de caméra, puis écriture de src/partage/Attaques.luau et de l'aperçu.
Usage : python3 attaques.py [apercu.json]. Animations originales, dessinées par poses clés pour ce jeu.

Corps : une clé hérite de la précédente. Mains : (x, y, z) dans le repère du torse, ou W(x, y, z) dans le monde.
Angles (lacet, tangage, roulis) en degrés dans le monde : lacet > 0 tourne à gauche, tangage < 0 penche en avant.
Caméra : liste de plans ; dans un plan, des clés (t, position, cible, roulis, champ, adoucissement)."""
import json, os, sys
import numpy as np
from squelette import *

FPS = 60
class W(tuple):
    def __new__(c, *a): return super().__new__(c, a)

GARDE = dict(bassin=(0, 1.8, .1), bR=(-35, 0, 0), tR=(-38, -8, 0), hR=(0, -2, 0), mD=(.75, .35, -.85), mG=(-.55, .6, -1.25), cD=(.6, -1, .2), cG=(-.5, -1, .1),
             pD=(.75, .2, .95), pG=(-.55, .2, -.75), fD=(-50, 0, 0), fG=(-8, 0, 0), gD=(.25, 0, -1), gG=(-.1, 0, -1))
CHARGE = GARDE | dict(bassin=(.15, 1.45, .45), bR=(-62, 0, 0), tR=(-82, -6, 4), hR=(-12, -6, 0), mD=(1.5, .05, .75), mG=W(-.35, 3.45, -1.75), cD=(.7, .15, 1), cG=(-.3, -1, 0), pD=(1.0, .2, 1.35), pG=(-.65, .2, -1.0))

def seq(base, *cles):
    r, p = [], dict(base)
    for t, e, d in cles: p = p | d; r.append((t, e, p))
    return r

A = {}
# 1. ECLAIR : direct sec, fente avant. La caméra colle au dos puis saute de profil.
A["Eclair"] = dict(titre="ÉCLAIR", touches=[.17], main="Right", duree=.62, corps=seq(CHARGE,
    (0, "lin", {}),
    (.06, "in2", dict(bassin=(.1, 1.4, .1), bR=(-45, 0, 0), tR=(-62, -14, 0), mD=(1.35, .3, .5))),
    (.17, "in", dict(bassin=(0, 1.5, -1.0), bR=(28, 0, 0), tR=(58, -14, 0), hR=(0, 0, 0), mD=W(.1, 3.55, -3.15), mG=(-1.0, .25, -.35), cD=(1, 0, 0), cG=(-.6, -1, .5), pG=(-.6, .2, -2.0), pD=(.9, .45, 1.45), fD=(-20, -48, 0))),
    (.32, "fixe", {}),
    (.62, "io", GARDE)),
  camera=[[(0, (2.6, 4.6, 5.6), (0, 3.4, -2.5), 0, 66, "lin"), (.12, (2.0, 4.2, 4.2), (0, 3.4, -3), 5, 58, "in2")],
          [(.12, (7.2, 2.6, .8), (0, 3.4, -1.9), -7, 50, "lin"), (.17, (6.2, 2.7, -.4), (.2, 3.5, -2.2), -10, 44, "snap"), (.62, (6.8, 2.9, .3), (.2, 3.4, -1.9), -7, 52, "out")]])

# 2. TOUPIE : tour complet sur la jambe avant, revers du poing. La caméra tourne en sens inverse.
A["Toupie"] = dict(titre="TOUPIE", touches=[.52], main="Right", duree=1.05, corps=seq(CHARGE,
    (0, "lin", {}),
    (.12, "out", dict(bassin=(.1, 1.15, .3), bR=(-85, 0, 0), tR=(-118, -18, 6), hR=(-70, -10, 0), mD=(.2, .1, -1.0), mG=(-.6, .1, -.95), cD=(1, -.4, -.4), cG=(-1, -.5, -.4))),
    (.26, "in2", dict(bassin=(-.1, 1.6, -.4), bR=(-235, 0, 0), tR=(-270, -6, -8), hR=(-250, 0, 0), mD=(.35, .5, -1.05), pD=(.55, 1.15, -.9), fD=(-235, -45, 0), pG=(-.2, .25, -.6), fG=(-200, -25, 0))),
    (.42, "lin", dict(bassin=(-.15, 1.75, -.8), bR=(-480, 0, 0), tR=(-520, -4, -10), hR=(-470, 0, 0), mD=(.9, .6, -1.1), cD=(1, .2, -.3), pD=(.4, 1.05, -.3), fD=(-480, -40, 0), pG=(-.25, .25, -.8), fG=(-440, -25, 0))),
    (.52, "lin", dict(bassin=(-.3, 1.5, -1.0), bR=(-615, 0, 0), tR=(-648, -4, -8), hR=(-705, 0, 0), mD=W(.35, 4.0, -3.15), mG=(-1.2, .2, .1), cD=(1, .3, .2), pD=(1.1, .2, -1.2), fD=(-655, 0, 0), pG=(-.8, .2, .8), fG=(-640, 0, 0))),
    (.70, "fixe", {}),
    (1.05, "io", dict(GARDE, bR=(-755, 0, 0), tR=(-758, -8, 0), hR=(-720, 0, 0), fD=(-770, 0, 0), fG=(-728, 0, 0)))),
  camera=[[(0, (-4.5, 2.2, 5.2), (0, 3.0, 0), 6, 60, "lin"), (.34, (5.2, 1.5, 4.6), (0, 3.2, -.8), -8, 56, "io"), (.52, (6.6, 2.0, -.6), (0, 3.7, -2.0), -14, 48, "in2"), (.68, (6.4, 2.1, -.9), (0, 3.7, -2.0), -12, 46, "out"), (1.05, (6.6, 3.0, 2.6), (0, 3.4, -1.6), -4, 58, "io")]])

# 3. DRAGON MONTANT : accroupi, uppercut en sautant. La caméra part du sol et monte avec le poing.
A["Dragon"] = dict(titre="DRAGON MONTANT", touches=[.46], main="Right", duree=1.35, corps=seq(CHARGE,
    (0, "lin", {}),
    (.26, "out", dict(bassin=(.1, .95, -.2), bR=(-40, 0, 0), tR=(-62, -34, 8), hR=(-8, 8, 0), mD=(1.35, -.75, .45), mG=(-.7, .55, -.95), cD=(.5, -.3, 1), cG=(-.5, -1, 0), pD=(.95, .2, .7), pG=(-.75, .2, -1.2), fD=(-55, 0, 0))),
    (.36, "in2", dict(bassin=(.05, 1.35, -.8), bR=(0, 0, 0), tR=(-12, -20, 0), mD=(1.05, -.9, -.7), cD=(.6, -.4, .8))),
    (.46, "lin", dict(bassin=(0, 2.35, -1.55), bR=(30, 8, 0), tR=(46, 8, -6), hR=(5, 22, 0), mD=W(.25, 5.55, -3.0), mG=(-1.0, -.35, .25), cD=(.4, -1, -.3), pD=(.45, 1.0, -.5), fD=(0, -40, 0), pG=(-.5, .55, -.9), fG=(0, -55, 0))),
    (.54, "fixe", {}),
    (.78, "out", dict(bassin=(0, 5.2, -1.5), bR=(75, 4, 0), tR=(95, 10, -8), hR=(20, 35, 0), mD=W(.15, 8.6, -1.9), mG=(-.9, -.65, .3), pD=(.5, 4.6, -1.2), fD=(40, -60, 0), pG=(-.35, 3.35, -.9), fG=(40, -70, 0), cD=(1, 0, -.6))),
    (.92, "fixe", dict()),
    (1.16, "in2", dict(bassin=(0, 1.25, -.4), bR=(10, 0, 0), tR=(0, -26, 0), hR=(0, 4, 0), mD=(1.1, -.1, -.9), mG=(-1.1, -.1, -.6), pD=(.8, .2, .4), fD=(-30, 0, 0), pG=(-.7, .2, -1.0), fG=(0, 0, 0))),
    (1.35, "io", GARDE)),
  camera=[[(0, (4.6, 1.3, 1.6), (0, 2.8, -.8), 10, 60, "lin"), (.30, (4.0, 1.1, 1.2), (.2, 2.5, -.6), 14, 52, "out"), (.46, (4.2, 1.1, 1.4), (.1, 4.6, -2.2), 8, 68, "in"), (.54, (4.2, 1.1, 1.4), (.1, 4.7, -2.2), 8, 66, "lin"), (.80, (4.4, 1.1, 2.4), (0, 7.0, -1.7), -6, 74, "out")],
          [(.80, (-10, 5.2, 6.5), (0, 5.4, -1.8), 5, 56, "lin"), (1.35, (-8.8, 3.6, 7), (0, 3.4, -1.6), 0, 60, "io")]])

# 4. PLUIE DE POINGS : rafale gauche-droite puis un dernier direct. Caméra de face, presque dans le mur, puis de profil.
def rafale(t0, n, pas):
    r = []
    for i in range(n):
        d = i % 2 == 0; t = t0+i*pas; h = (3.9, 2.9, 4.4, 3.3, 2.6, 4.1, 3.0, 4.5)[i % 8]; x = (.5, -.5, .1, -.8, .9, -.1, .3, -.6)[i % 8]
        r.append((t, "lin", dict(bassin=((.06 if d else -.06), 1.5+.04*(i % 3), -1.0), bR=((14 if d else -14), 0, 0), tR=((44, -12, -5) if d else (-44, -12, 5)), hR=(0, -4, 0),
            mD=W(x, h, -3.15) if d else (.8, .25, .15), mG=(-.8, .25, .15) if d else W(x, h, -3.15), cD=(1, -.2, .4), cG=(-1, -.2, .4), pG=(-.7, .2, -1.8), pD=(.85, .3, .9), fD=(-25, -30, 0))))
    return r
_t = [.26+i*.062 for i in range(12)]
A["Pluie"] = dict(titre="PLUIE DE POINGS", touches=_t+[1.32], main="Right", duree=1.85, corps=seq(CHARGE,
    (0, "lin", {}),
    (.18, "in2", dict(bassin=(0, 1.45, -.8), bR=(-20, 0, 0), tR=(-40, -12, 0), hR=(0, -4, 0), mD=(1.0, .25, .3), mG=(-.7, .3, -.4), pG=(-.7, .2, -1.8))),
    *rafale(.26, 12, .062),
    (1.12, "out", dict(bassin=(.15, 1.3, .1), bR=(-60, 0, 0), tR=(-95, -4, 8), hR=(-10, -4, 0), mD=(1.5, .2, .8), mG=(-.4, .5, -1.3), cD=(.7, .3, 1), pG=(-.65, .2, -1.4), pD=(1.0, .2, 1.3), fD=(-60, 0, 0))),
    (1.24, "lin", dict(bassin=(.15, 1.28, .15))),
    (1.32, "in", dict(bassin=(0, 1.45, -1.05), bR=(30, 0, 0), tR=(62, -16, 0), hR=(0, 0, 0), mD=W(.05, 3.6, -3.15), mG=(-1.1, .2, .3), cD=(1, 0, 0), pG=(-.65, .2, -2.1), pD=(.95, .5, 1.3), fD=(-20, -50, 0))),
    (1.52, "fixe", {}),
    (1.85, "io", GARDE)),
  camera=[[(0, (0, 4.4, 5.5), (0, 3.4, -2), 0, 66, "lin"), (.20, (.6, 4.0, 3.2), (0, 3.6, -3), -4, 74, "in2")],
          [(.20, (1.9, 2.1, -3.25), (-.1, 3.9, -.4), 12, 84, "lin"), (.62, (1.2, 2.3, -3.3), (0, 3.9, -.6), 16, 78, "lin")],
          [(.62, (-5.2, 4.8, -1.2), (.1, 3.3, -1.9), -10, 54, "lin"), (1.02, (-4.4, 4.6, .2), (.1, 3.3, -1.9), -14, 50, "lin")],
          [(1.02, ("Head", 1.1, -.4, -2.9), ("Head", .25, -.15, 0), 8, 44, "lin"), (1.25, ("Head", .8, -.3, -2.4), ("Head", .15, -.1, 0), 12, 34, "out")],
          [(1.25, (7.5, 1.4, .8), (0, 3.4, -1.8), -8, 54, "lin"), (1.34, (6.4, 1.5, -.6), (0, 3.5, -2.2), -13, 44, "snap"), (1.85, (7.4, 2.2, .8), (0, 3.4, -1.8), -8, 54, "io")]])

# 5. METEORE : bond très haut, silhouette suspendue, plongée poing en avant.
A["Meteore"] = dict(etoile=0.72, titre="MÉTÉORE", touches=[1.36], main="Right", duree=2.1, corps=seq(CHARGE,
    (0, "lin", {}),
    (.20, "out", dict(bassin=(.1, .9, .5), bR=(-20, 0, 0), tR=(-25, -42, 0), hR=(-5, 12, 0), mD=(1.3, -.5, .8), mG=(-1.3, -.5, .8), cD=(.4, 0, 1), cG=(-.4, 0, 1), pD=(.8, .2, .9), pG=(-.75, .2, -.2), fD=(-20, 0, 0))),
    (.30, "in2", dict(bassin=(0, 3.6, .8), bR=(-10, 6, 0), tR=(-10, 10, 0), hR=(0, 20, 0), mD=(1.4, -.9, .2), mG=(-1.1, 1.6, -.4), pD=(.5, 1.7, 1.1), fD=(0, -70, 0), pG=(-.5, 2.6, .4), fG=(0, -40, 0))),
    (.62, "out", dict(bassin=(0, 13.0, 3.4), bR=(-50, 14, 0), tR=(-78, 18, 10), hR=(-5, -18, 0), mD=(1.5, .9, .75), mG=(-.9, .3, -1.35), cD=(.6, 1, .5), cG=(-.6, -.6, 0), pD=(.9, 11.6, 4.7), fD=(-40, -60, 0), pG=(-.6, 12.4, 2.6), fG=(-20, -40, 0), gG=(-.1, .3, -1))),
    (1.06, "lin", dict(bassin=(0, 13.35, 3.2), bR=(-56, 16, 0), tR=(-88, 20, 12), mD=(1.5, 1.0, .85), pD=(.9, 12.0, 4.6), pG=(-.6, 12.8, 2.5))),
    (1.20, "in2", dict(bassin=(0, 10.6, 1.6), bR=(0, -48, 0), tR=(10, -58, 0), hR=(0, -20, 0), mD=(1.2, 1.1, -1.0), mG=(-1.2, .1, .5), cD=(1, .4, 0), pD=(.55, 11.6, 3.1), fD=(0, -110, 0), pG=(-.5, 10.6, 3.2), fG=(0, -120, 0))),
    (1.36, "in", dict(bassin=(0, 5.0, -.75), bR=(28, -46, 0), tR=(50, -52, 0), hR=(5, -8, 0), mD=W(.1, 4.6, -3.1), mG=(-1.2, .3, .6), cD=(1, .4, 0), pD=(.6, 5.9, 1.0), pG=(-.6, 4.7, .9))),
    (1.56, "fixe", {}),
    (1.80, "in2", dict(bassin=(0, 1.1, -.2), bR=(10, 0, 0), tR=(5, -34, 0), hR=(0, 6, 0), mD=W(.9, .55, -1.5), mG=(-1.3, .1, .3), cD=(1, 0, .3), pD=(.85, .2, .9), fD=(-20, 0, 0), pG=(-.75, .2, -1.0), fG=(0, 0, 0), gG=(-.1, 0, -1))),
    (2.1, "io", GARDE)),
  camera=[[(0, (3.8, 1.0, 4.4), (0, 2.6, .2), 8, 58, "lin"), (.22, (3.4, 1.0, 4.0), (0, 2.2, .3), 10, 54, "out"), (.34, (3.6, 1.0, 4.4), (0, 7.5, 1.4), 4, 76, "in2")],
          [(.34, (-15, 3.0, 11), (0, 8.4, 0), -5, 60, "lin"), (.70, (-14, 3.0, 10.5), (0, 9.4, 0), -5, 58, "out")],
          [(.70, ("Head", .9, 1.3, -3.3), ("Head", .3, -.1, 0), 10, 50, "lin"), (1.04, ("Head", .6, .8, -2.7), ("Head", .1, -.05, 0), 16, 36, "out")],
          [(1.04, (-.4, 2.2, -2.7), ("UpperTorso", 0, 0, 0), -8, 42, "lin"), (1.30, (-.9, 1.6, -2.3), ("UpperTorso", 0, 0, 0), -14, 66, "in2")],
          [(1.30, (10, 3.6, 1.6), (0, 7.4, -.6), 8, 66, "lin"), (1.38, (8.2, 3.2, .4), (0, 4.7, -1.8), 12, 46, "snap"), (1.60, (8.6, 3.2, 1.0), (0, 4.4, -1.7), 10, 48, "lin"), (2.1, (9.2, 2.4, 3.4), (0, 3.2, -1.2), 2, 58, "io")]])

# 6. SEISME : jambes ancrées, poing ramené lentement, plan très large, coup du plat du corps, pose tenue.
A["Seisme"] = dict(etoile=0.5, titre="SÉISME", touches=[1.42], main="Right", duree=2.35, corps=seq(CHARGE,
    (0, "lin", {}),
    (.36, "io", dict(bassin=(.1, 1.2, .3), bR=(-70, 0, 0), tR=(-80, 2, 0), hR=(-14, -8, 0), mD=(.9, .15, -1.05), mG=(-1.25, -.55, .1), cD=(1, -.4, 0), cG=(-1, -.1, .6), pD=(1.35, .2, 1.55), pG=(-.95, .2, -1.35), fD=(-85, 0, 0), fG=(-30, 0, 0))),
    (.98, "io", dict(bassin=(.25, 1.12, .55), bR=(-82, 0, 0), tR=(-112, 4, 8), hR=(-22, -10, 0), mD=(1.65, .4, .8), mG=W(-.55, 3.5, -1.6), cD=(.6, .4, 1), cG=(-.4, -1, 0))),
    (1.32, "lin", dict(bassin=(.28, 1.08, .6), tR=(-117, 4, 9), mD=(1.65, .42, .85))),
    (1.42, "in", dict(bassin=(-.1, 1.25, -1.15), bR=(35, 0, 0), tR=(72, -10, 0), hR=(0, 2, 0), mD=W(0, 3.45, -3.15), mG=(-1.35, .1, .45), cD=(1, .1, 0), cG=(-.7, -.3, 1), pG=(-.9, .2, -2.25), fG=(5, 0, 0), pD=(1.15, .2, 1.25), fD=(-45, 0, 0))),
    (1.98, "lin", dict(bassin=(-.1, 1.2, -1.2), tR=(75, -11, 0))),
    (2.35, "io", GARDE)),
  camera=[[(0, ("Head", 1.5, 1.0, -3.0), ("Head", .1, -.1, 0), -6, 40, "lin"), (.42, ("Head", 1.0, .35, -2.5), ("Head", .05, -.1, 0), -10, 28, "out")],
          [(.42, ("RightHand", 3.4, -.6, 3.2), "RightHand", 9, 46, "lin"), (.94, ("RightHand", 2.2, -.3, 2.6), ("RightHand", 0, .1, -.3), 14, 38, "io")],
          [(.94, (17, 1.0, 2.2), (0, 4.6, -1.6), 0, 46, "lin"), (1.38, (16.2, 1.0, 2.1), (0, 4.4, -1.6), 0, 44, "lin")],
          [(1.38, (5.4, 1.0, 2.4), (0, 3.2, -2.0), -9, 64, "lin"), (1.46, (4.4, 1.1, .8), (0, 3.4, -2.4), -14, 52, "snap"), (1.98, (4.9, 1.2, 1.5), (0, 3.4, -2.2), -12, 56, "lin"), (2.35, (5.6, 2.4, 4.0), (0, 3.4, -1.6), -2, 62, "io")]])

# 7. POING FINAL : gros plan sur le regard, étoile sur le poing, silence, traversée, puis pose de dos.
A["Final"] = dict(etoile=0.62, titre="POING FINAL", touches=[1.62], main="Right", duree=3.1, corps=seq(CHARGE,
    (0, "lin", dict(bassin=(0, 1.9, .5), bR=(-20, 0, 0), tR=(-24, -12, 0), hR=(-4, -26, 0), mD=(1.15, -.75, -.1), mG=(-1.15, -.75, -.1), cD=(.5, -.3, 1), cG=(-.5, -.3, 1), pD=(.75, .2, 1.0), pG=(-.6, .2, .0), fD=(-35, 0, 0))),
    (.30, "io", dict(tR=(-26, -9, 0), hR=(-4, -22, 0))),
    (.42, "out", dict(hR=(0, 2, 0))),
    (.58, "lin", {}),
    (.86, "io", dict(bassin=(.2, 1.3, .7), bR=(-70, 0, 0), tR=(-100, -2, 8), hR=(-14, -8, 0), mD=(1.6, .3, .85), mG=(-.3, .75, -1.35), cD=(.6, .5, 1), cG=(-.5, -1, 0), pD=(1.25, .2, 1.8), pG=(-.75, .2, -.8), fD=(-75, 0, 0), fG=(-15, 0, 0))),
    (1.40, "lin", dict(bassin=(.25, 1.18, .85), tR=(-110, -2, 10), mD=(1.62, .34, .95))),
    (1.52, "in2", dict(bassin=(.1, 1.25, -.2), bR=(-30, 0, 0), tR=(-45, -22, 0), hR=(-5, -6, 0), mD=(1.45, .35, .6), pG=(-.7, .5, -1.7), fG=(0, 20, 0))),
    (1.62, "in", dict(bassin=(0, 1.4, -1.2), bR=(38, 0, 0), tR=(78, -18, 0), hR=(0, 0, 0), mD=W(0, 3.6, -3.15), mG=(-1.35, .15, .5), cD=(1, .1, 0), cG=(-.7, -.3, 1), pG=(-.75, .2, -2.3), fG=(5, 0, 0), pD=(1.05, .55, 1.3), fD=(-25, -52, 0))),
    (2.02, "fixe", {}),
    (2.34, "io", dict(bassin=(.1, 1.85, -.2), bR=(-150, 0, 0), tR=(-165, 0, 0), hR=(-150, -6, 0), mD=(1.05, -.7, -.25), mG=(-1.05, -.7, -.15), cD=(.5, -.2, 1), cG=(-.5, -.2, 1), pD=(-.4, .2, -.7), pG=(.7, .2, .4), fD=(-165, 0, 0), fG=(-140, 0, 0))),
    (2.60, "out", dict(bR=(-172, 0, 0), tR=(-180, 4, 0), hR=(-176, -14, 0))),
    (2.90, "lin", {}),
    (3.1, "io", dict(GARDE, bR=(-395, 0, 0), tR=(-398, -8, 0), hR=(-360, 0, 0), fD=(-410, 0, 0), fG=(-368, 0, 0)))),
  camera=[[(0, ("Head", .8, -.5, -3.4), ("Head", 0, 0, 0), 0, 34, "lin"), (.40, ("Head", .55, -.1, -2.8), ("Head", 0, .02, 0), -4, 28, "io"), (.58, ("Head", .45, 0, -2.3), ("Head", .05, 0, 0), -7, 22, "out")],
          [(.58, (4.8, 2.0, 5.0), (.8, 3.0, .8), 10, 48, "lin"), (1.02, ("RightHand", 2.0, -.7, 2.6), ("RightHand", 0, .1, -.3), 16, 40, "io")],
          [(1.02, (-16, 1.2, 3.4), (0, 4.4, -1.4), 3, 46, "lin"), (1.44, (-15, 1.2, 3.1), (0, 4.2, -1.4), 3, 43, "lin")],
          [(1.44, (1.4, 1.0, -3.2), (.1, 3.4, .4), -12, 86, "lin"), (1.58, (1.2, 1.2, -3.25), (.1, 3.5, -.8), -18, 96, "in2")],
          [(1.58, (8.4, 1.6, 1.4), (0, 3.5, -1.9), 9, 50, "lin"), (1.66, (6.6, 1.8, -.2), (0, 3.6, -2.4), 13, 40, "snap"), (2.04, (7.0, 1.8, .2), (0, 3.6, -2.3), 12, 42, "lin")],
          [(2.04, (1.8, 1.3, 7.6), (0, 3.6, -2), -6, 52, "lin"), (2.9, (1.1, 1.2, 6.8), (0, 3.7, -2), -4, 48, "out"), (3.1, (.8, 3.4, 8.4), (0, 3.4, -2), 0, 62, "io")]])

NOMS = ["Eclair", "Toupie", "Dragon", "Pluie", "Meteore", "Seisme", "Final"]
CANAUX = ["bassin", "bR", "tR", "hR", "mD", "mG", "cD", "cG", "pD", "pG", "fD", "fG", "gD", "gG"]

def preparer(corps, touches=()):
    r = []; glisse = 0.
    for t, e, p in corps:
        p = dict(p); im = round(t*FPS); t = im/FPS
        if im in [round(x*FPS) for x in touches]:  # au contact, le corps avance juste assez pour que le poing atteigne le mur
            glisse = 0.; m, c = ("mD", "Right") if isinstance(p["mD"], W) else ("mG", "Left"); but = np.array(p[m]); b0 = np.array(p["bassin"], float)
            for glisse in np.arange(1.2, -1.8, -.02):  # le plus en arrière possible : bras tendu
                q = {k: np.array(v, float) for k, v in p.items()}; q["bassin"] = b0+V(0, 0, glisse); Rt = eul(*p["tR"]); torse = q["bassin"]+eul(*p["bR"]) @ V(0, .4, 0)+Rt @ V(0, .8, 0)
                for k in ("mD", "mG"):
                    if isinstance(p[k], W): q[k] = Rt.T @ (np.array(p[k])-torse)
                pos, R = pieces(*resoudre(q))[c+"Hand"]
                if np.linalg.norm(but-(pos+R @ V(0, .15, 0))) < .04: break
            p["bassin"] = tuple(b0+V(0, 0, glisse))
        elif e == "fixe": p["bassin"] = r[-1][2]["bassin"]
        Rt = eul(*p["tR"]); torse = np.array(p["bassin"])+eul(*p["bR"]) @ V(0, .4, 0)+Rt @ V(0, .8, 0)
        for m in ("mD", "mG"):
            if isinstance(p[m], W): p[m] = Rt.T @ (np.array(p[m])-torse)
        r.append((t, e, {k: np.array(p[k], float) for k in CANAUX}))
    return r

def interpoler(cles, t):
    if t <= cles[0][0]: return cles[0][2]
    for (t0, _, a), (t1, e, b) in zip(cles, cles[1:]):
        if t <= t1: u = EASE[e]((t-t0)/(t1-t0)); return {k: a[k]+(b[k]-a[k])*u for k in CANAUX} if e != "fixe" else a
    return cles[-1][2]

def camera(plans, t):
    p = [q for q in plans if q[0][0] <= t+1e-9][-1]; v = [np.array([*c[1], *c[2], c[3], c[4]], float) for c in p]
    if t >= p[-1][0]: return v[-1]
    for i in range(len(p)-1):
        if t <= p[i+1][0]: u = EASE[p[i+1][5]]((t-p[i][0])/(p[i+1][0]-p[i][0])); return v[i]+(v[i+1]-v[i])*u
    return v[0]

def accrocher(plans, pcs):
    """cible ou position "Head", ("RightHand", dx, dy, dz)... -> coordonnées de la pièce à cet instant"""
    def f(v, t):
        if isinstance(v, str): v = (v, 0, 0, 0)
        return tuple(np.array(pcs[min(round(t*FPS), len(pcs)-1)][v[0]][0])+np.array(v[1:])) if isinstance(v[0], str) else v
    g = lambda p: (p[0], p[1], max(p[2], -3.05))  # jamais dans le mur
    return [[(t, g(f(p, t)), f(c, t), *r) for t, p, c, *r in q] for q in plans]

def amortir(p, u, fin):
    """après le contact, le corps ne se fige pas : le buste dépasse, revient, et les genoux encaissent. u : secondes depuis le contact"""
    f = np.exp(-7*u)*np.clip((fin-u)/.15, 0, 1); p = {k: v.copy() for k, v in p.items()}
    p["tR"] += np.array([9, -4, 2.])*np.sin(19*u)*f; p["bR"][0] += 5*np.sin(19*u-.6)*f*min(1, u*12); p["hR"] += np.array([0, 5, 0.])*np.sin(19*u-1)*f*min(1, u*12)
    p["bassin"] += np.array([0, -.16, -.14])*np.sin(15*u)*f; return p

def glisser(a, b, u):
    """d'une rotation à l'autre par le plus court chemin"""
    p, q = quat(a), quat(b); q = -q if p @ q < 0 else q; w = np.arccos(np.clip(p @ q, -1, 1))
    r = p+(q-p)*u if w < 1e-3 else (p*np.sin((1-u)*w)+q*np.sin(u*w))/np.sin(w); x, y, z, s = r/np.linalg.norm(r)
    return np.array([[1-2*(y*y+z*z), 2*(x*y-z*s), 2*(x*z+y*s)], [2*(x*y+z*s), 1-2*(x*x+z*z), 2*(y*z-x*s)], [2*(x*z-y*s), 2*(y*z+x*s), 1-2*(x*x+y*y)]])

def membres(cles, fixes, t, L):
    """entre deux poses clés, les bras tournent aux articulations au lieu de viser un point : la main qui passe près de l'épaule
    ne retourne plus le bras d'un coup. Pareil pour une jambe en l'air ; un pied posé reste calculé par sa place au sol."""
    for i, ((t0, _, a), (t1, e, b)) in enumerate(zip(cles, cles[1:])):
        if t <= t1+1e-9:
            u = 0. if e == "fixe" else EASE[e](max(0, (t-t0)/(t1-t0)))
            for c, p in (("Right", "pD"), ("Left", "pG")):
                noms = [c+"Shoulder", c+"Elbow"]+([c+"Hip", c+"Knee", c+"Ankle"] if max(a[p][1], b[p][1]) > .6 and a["bassin"][1] > 2.2 or min(a[p][1], b[p][1]) > .6 else [])
                for n in noms: L[n] = glisser(fixes[i][n], fixes[i+1][n], u)
            return

def cuire(cles, duree, contact=None):
    images = []; avant = None; fixes = [resoudre(p)[1] for _, _, p in cles]
    for i in range(int(round(duree*FPS))+1):
        p = interpoler(cles, i/FPS); u = i/FPS-contact if contact is not None else -1
        if u > 0: p = amortir(p, u, duree-contact)
        dec, L = resoudre(p); membres(cles, fixes, i/FPS, L); q = []
        for j, a in enumerate(ORDRE):
            k = quat(L[a])
            if avant is not None and k @ avant[j] < 0: k = -k
            q.append(k)
        avant = q; images.append((dec, L, q))
    return images

if __name__ == "__main__":
    sortie = {"fps": FPS, "ordre": ORDRE, "tailles": TAILLES, "attaques": {}}
    ch = preparer(seq(CHARGE, (0, "lin", GARDE), (.28, "out", CHARGE), (.75, "lin", dict(CHARGE, bassin=(.18, 1.38, .52), tR=(-90, -6, 5)))))
    tout = {"Charge": dict(titre="", touches=[], main="Right", duree=.75, cles=ch, camera=[])} | {n: A[n] | {"cles": preparer(A[n]["corps"], A[n]["touches"])} for n in NOMS}
    F = lambda x: ("%.3f" % x).rstrip("0").rstrip(".").replace("-0.", "-.").replace("0.", ".", 1) if abs(x) >= 5e-4 and abs(x) < 1 else ("%.3f" % x).rstrip("0").rstrip(".") if abs(x) >= 5e-4 else "0"
    L = ["-- GENERE par outils/attaques/attaques.py : ne pas modifier a la main.", "-- images : décalage du bassin (3) puis un quaternion (4) par articulation, à la suite.",
         "return {", f"\tips = {FPS},", "\tarticulations = { "+", ".join(f'"{a}"' for a in ORDRE)+" },", "\tordre = { "+", ".join(f'"{n}"' for n in NOMS)+" },", "\tattaques = {"]
    for nom, a in tout.items():
        im = cuire(a["cles"], a["duree"], a["touches"][-1] if a["touches"] else None); pcs = [pieces(d, l) for d, l, _ in im]; a["camera"] = accrocher(a["camera"], pcs)
        for t in a["touches"]:
            P = pcs[round(t*FPS)]; bouts = [P[c+"Hand"][0] for c in ("Right", "Left")]; print(f"{nom:8s} contact {t:.2f} s : main à z = {min(b[2] for b in bouts):.2f}")
        bas = min(min((p+R @ (np.array(s)*np.array(TAILLES[k])/2))[1] for s in [(x, y, z) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]) for P in pcs for k, (p, R) in P.items() if k in TAILLES); print(f"{nom:8s} {len(im)} images, point le plus bas {bas:.2f}")
        sortie["attaques"][nom] = dict(titre=a["titre"], main=a["main"], duree=a["duree"], touches=[round(t*FPS)/FPS for t in a["touches"]], pieces=[{k: [*map(float, p), *map(float, quat(R))] for k, (p, R) in P.items() if k in TAILLES} for P in pcs],
            camera=[camera(a["camera"], i/FPS).tolist() for i in range(len(im))] if a["camera"] else [], coupes=[p[0][0] for p in a["camera"]])
        L += [f"\t\t{nom} = {{", f'\t\t\ttitre = "{a["titre"]}", main = "{a["main"]}", duree = {a["duree"]}, touches = {{ {", ".join("%.3f" % t for t in (round(x*FPS)/FPS for x in a["touches"]))} }},', "\t\t\timages = {"]+["\t\t\t\t{ "+", ".join(F(x) for x in (*d, *(v for k in q for v in k)))+" }," for d, _, q in im]+["\t\t\t},", "\t\t},"]
    L += ["\t},", "}", ""]
    open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../src/partage/Attaques.luau"), "w").write("\n".join(L))
    if len(sys.argv) > 1: json.dump(sortie, open(sys.argv[1], "w"))
