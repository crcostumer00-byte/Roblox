"""Les 25 gants de la boutique, sculptés d'après nos planches Higgsfield (/mnt/project-files/jeu/gants).
Repère de la main R15 droite, bras pendant : phalanges vers -y, dos de la main vers +x, paume vers -x, pouce vers -z ; la manche
monte vers le coude (+y). Le jeu fabrique le gauche en miroir. Membres : « main », « bras » et « halo » (tourne autour du
poing dans le jeu). Suffixe ArcN : pièce blanche que le jeu peint aux couleurs de l'arc-en-ciel, avec un décalage N."""
import json, math, os, numpy as np
from sculpter import Forme, sculpter, union
from falaises import tour
D = json.load(open(os.path.dirname(os.path.abspath(__file__)) + "/sortie/formes.json"))
GANTS = {k[5:]: d for k, d in D.items() if d["genre"] == "gant"}
pi, SP, NE = math.pi, "SmoothPlastic", "Neon"
BLANC, NOIR, OR, OS = (1, 1, 1), (.12, .12, .16), (1, .74, .2), (.93, .87, .72)
Z, DY = (-.36, -.12, .12, .345), (-.03, -.08, -.03, .05)  # index, majeur, annulaire, auriculaire
ombre = lambda c, q: tuple(min(1, x * q) for x in c)
vers = lambda c, d, q: tuple(x + (y - x) * q for x, y in zip(c, d))

class Atelier:
    def __init__(s, d): s.f, s.A, s.B, s.mat = [], tuple(d["couleur"]), tuple(d["accent"]), d["materiau"]
    def pose(s, membre, t, p, c, r=(0, 0, 0), g="Sphere", m=SP, R=None, **k):
        s.f.append(Forme(g, t, [*p, *R.ravel()] if R is not None else tour(*p, *r), c, m, membre, **k)); return s.f[-1]
    def main(s, *a, **k): return s.pose("main", *a, **k)
    def bras(s, *a, **k): return s.pose("bras", *a, **k)
    def halo(s, *a, **k): return s.pose("halo", *a, **k)

    def poing(s, c, m=SP, vif=.38, bout=None, pouce=None, doigts=None, fondu=.025, ongles=None, arc=False, gros=1.0):
        """Vrai poing fermé : quatre doigts repliés, pouce en travers."""
        n = lambda i: f"mainArc{i + 1}" if arc else "main"; l = .25 * gros
        s.main((.8, .74, .98 * gros), (.06, -.02, 0), c, g="Block", m=m, vif=min(.55, vif * 1.3), fondu=fondu)
        for z in (-.22, .24): s.main((.44, .5, .5), (-.2, .16, z), c, g="Block" if vif < .3 else "Sphere", m=m, vif=vif, fondu=.06)
        for i in range(4):
            z, y = Z[i] * gros, DY[i]; q = (doigts or [c, ombre(c, .9)] * 2)[i]
            s.pose(n(i), (.66, .32, l * .97), (.06, -.47 + y, z), q, (0, 0, .1), "Block", m, vif=vif, fondu=fondu)
            s.pose(n(i), (.3, .5, l * .94), (-.38, -.3 + y, z), q, (0, 0, -.08), "Block", m, vif=vif, fondu=fondu)
            s.main((.26, .22, l * .9), (-.36, -.02 + y, z), bout or ombre(q, .95), (0, 0, .25), "Block", m, vif=max(vif, .2), fondu=fondu)
        p = pouce or ombre(c, 1.08)
        s.main((.46, .56, .36), (-.1, .06, -.56 * gros), c, (.42, 0, .1), "Block", m, vif=max(vif, .25), fondu=.05)
        s.main((.32, .4, .32), (-.38, -.2, -.56 * gros), p, (-.35, 0, .5), "Block", m, vif=max(vif, .2), fondu=fondu)
        s.main((.28, .27, .52), (-.6, -.2, -.3 * gros), p, (.2, .1, 0), "Block", m, vif=max(vif, .25), fondu=fondu)
        if ongles: s.main((.08, .17, .2), (-.74, -.21, -.17), ongles, (.2, .1, 0), g="Block", vif=.5)
    def armure(s, c, dessous, m="Metal", vif=.2, bouts=None):
        """Poing sombre couvert de plaques articulées."""
        s.poing(dessous, SP, .35)
        for i in range(4):
            z, y = Z[i], DY[i]
            s.main((.42, .16, .235), (-.02, -.62 + y, z), c, (0, 0, .1), "Block", m, vif=vif); s.main((.3, .3, .235), (.34, -.5 + y, z), c, (0, 0, -.5), "Block", m, vif=vif)
            s.main((.14, .3, .225), (-.51, -.42 + y, z), bouts or c, (0, 0, -.08), "Block", m, vif=vif); s.main((.14, .2, .215), (-.48, -.11 + y, z), c, (0, 0, .25), "Block", m, vif=vif)
        s.main((.42, .4, .2), (-.12, .04, -.7), c, (.42, 0, .1), "Block", m, vif=vif); s.main((.3, .32, .16), (-.42, -.24, -.69), c, (-.35, 0, .5), "Block", m, vif=vif); s.main((.2, .3, .46), (-.68, -.2, -.28), c, (.2, .1, 0), "Block", m, vif=vif)
    def dos(s, c, m=SP, vif=.2, bord=None, e=.0):
        """Plaque sur le dos de la main, avec un liseré."""
        if bord: s.main((.12, .74, .98), (.47 + e, -.06, 0), bord, (0, 0, .03), "Block", "Foil", vif=vif)
        s.main((.16, .62, .86), (.49 + e, -.06, 0), c, (0, 0, .03), "Block", m, vif=vif)
    def anneau(s, h, larg, y, c, m=SP, r=(0, 0, 0), membre="bras", **k): s.pose(membre, (h, larg, larg), (0, y, 0), c, (r[0], r[1], pi / 2 + r[2]), "Cylinder", m, **k)
    def manche(s, c, m=SP, a=.92, b=1.22, y0=-.42, y1=.5, n=6):
        for i in range(n): t = i / (n - 1); s.anneau((y1 - y0) / n * 1.7, a + (b - a) * t ** 1.3, y0 + (y1 - y0) * t, c, m, fondu=.12)
    def bord(s, c=OR, m="Foil", a=1.02, b=1.32): s.anneau(.13, a, -.42, c, m); s.anneau(.15, b, .52, c, m)
    def cercle(s, membre, rayon, y, c, m=NE, e=.07, n=24, vide=0, haut=None, incl=0):
        for i in range(n):
            if vide and i % vide == 0: continue
            a = i / n * 2 * pi
            Q = np.array(tour(0, 0, 0, -math.atan(incl))[3:]).reshape(3, 3)
            s.pose(membre, (e, haut or e, 2 * pi * rayon / n * 1.3), Q @ np.array([math.cos(a) * rayon, 0, math.sin(a) * rayon]) + [0, y, 0], c, m=m, g="Block", R=Q @ np.array(tour(0, 0, 0, 0, -a)[3:]).reshape(3, 3), vif=.3, fondu=.02)
    def corde(s, larg, y, c, incl=0, n=22, e=.15, m="Fabric"):
        for i in range(n):
            a = i / n * 2 * pi; s.bras((e, e * 1.7, e * .9), (math.cos(a) * larg / 2, y + math.sin(a) * incl, math.sin(a) * larg / 2), c, (.75, -a, 0), m=m, fondu=.015)
    def plume(s, membre, a, y, l, c, incl, rayon=.5, m=SP, larg=.3):
        s.pose(membre, (.1, l, larg), (math.cos(a) * (rayon + l * .5 * math.sin(incl)), y + l * .42, math.sin(a) * (rayon + l * .5 * math.sin(incl))), c, (0, -a, -incl), "Sphere", m, fondu=.02)
    def pointe(s, membre, p, d, l, e, c, m=SP, n=4, courbe=None, bloc=False):
        """Griffe, corne ou flamme : va de p dans la direction d, de plus en plus fine."""
        p, d = np.array(p, float), np.array(d, float) / np.linalg.norm(d)
        for k in range(n):
            t = e * (1 - k / n * .85); R = s.repere(d); s.pose(membre, (t, l / n * 1.9, t), p, c, m=m, g="Block" if bloc else "Sphere", R=R, fondu=e * .25, **({"vif": .15} if bloc else {})); p = p + d * l / n
            if courbe is not None: d = d + np.array(courbe) / n; d /= np.linalg.norm(d)
    def cristal(s, membre, p, d, l, e, c, m=SP):
        """Prisme à quatre pans, taillé en pointe au bout de la direction d."""
        p, d = np.array(p, float), np.array(d, float) / np.linalg.norm(d); R = s.repere(d) @ np.array(tour(0, 0, 0, 0, .78)[3:]).reshape(3, 3)
        s.pose(membre, (e, l * .8, e), p, c, m=m, g="Block", R=R, vif=.08, fondu=.0)
        for k in range(3): t = e * (.74 - k * .25); s.pose(membre, (t, l * .16, t), p + d * l * (.42 + k * .09), c, m=m, g="Block", R=R, vif=.08, fondu=.05)
    def losange(s, membre, p, h, c, m=SP, l=.6, e=.12, R=None): s.pose(membre, (e, h * .72, h * .72 * l * 1.4), p, c, (pi / 4, 0, 0), "Block", m, vif=.1, R=R)
    def etoile(s, membre, p, r, c, m, n=5, a0=0, plat=.12, larg=.5, ry=0):
        R0 = np.array(tour(0, 0, 0, 0, ry)[3:]).reshape(3, 3)
        for i in range(n):
            a = a0 + i / n * 2 * pi; q = r * (1 if n != 8 or i % 2 == 0 else .7); d = np.array([0, math.cos(a) * q * .42, math.sin(a) * q * .42])
            s.pose(membre, (plat, q * 1.1, r * larg), np.array(p) + R0 @ d, c, m=m, R=R0 @ np.array(tour(0, 0, 0, a)[3:]).reshape(3, 3), fondu=.03)
    def eclair(s, membre, p, h, c, ry=0, m=NE, e=.1):
        R0 = np.array(tour(0, 0, 0, 0, ry)[3:]).reshape(3, 3)
        for dy, dz, a in ((.27, .1, .4), (0, 0, -1.05), (-.27, -.1, .4)): s.pose(membre, (.09, h * .44, e), np.array(p) + R0 @ np.array([0, dy * h, dz * h]), c, m=m, g="Block", R=R0 @ np.array(tour(0, 0, 0, a)[3:]).reshape(3, 3), vif=.1, fondu=.01)
    @staticmethod
    def repere(n, tourne=0):
        """Rotation dont l'axe y suit n."""
        n = np.array(n, float) / np.linalg.norm(n); a = np.array([1., 0, 0]) if abs(n[0]) < .8 else np.array([0, 0, 1.]); x = np.cross(n, a); x /= np.linalg.norm(x); z = np.cross(x, n)
        x, z = x * math.cos(tourne) + z * math.sin(tourne), z * math.cos(tourne) - x * math.sin(tourne); return np.stack([x, n, z], 1)
    def peau(s, membre, n, graine=1, y=(-9, 9)):
        """Points bien répartis sur la surface déjà posée d'un membre : (position, normale)."""
        base = [f for f in s.f if f.nom == membre]; c = np.array([-.05, -.14, 0]) if membre == "main" else np.array([0, .05, 0]); r = []
        for i in range(n):
            h = 1 - 2 * (i + .5) / n; a = pi * (1 + 5 ** .5) * i + graine
            if membre == "main": d = np.array([math.cos(a) * math.sqrt(1 - h * h), h, math.sin(a) * math.sqrt(1 - h * h)]); p = c + d * 1.8
            else: d = np.array([math.cos(a), 0, math.sin(a)]); p = np.array([0, h * .46 + .04, 0]) + d * 1.6
            for _ in range(24): p = p - d * float(union(base, p[None])[0]) * .9
            e = .03; g = np.array([union(base, (p + e * v)[None])[0] - union(base, (p - e * v)[None])[0] for v in np.eye(3)]); g /= max(np.linalg.norm(g), 1e-6)
            if y[0] < p[1] < y[1]: r.append((p, g))
        return r

tours = lambda n, r, d=0: [(math.cos(i / n * 2 * pi + d) * r, math.sin(i / n * 2 * pi + d) * r, i / n * 2 * pi + d) for i in range(n)]

def bandes(o):
    T, R, P = (.94, .88, .76), o.A, (.94, .68, .5); o.poing(T, "Fabric", .42, bout=P, pouce=P, doigts=[T, T, T, T], ongles=(1, .84, .72))
    for i, y in ((0, -.5), (2, -.44), (3, -.36), (1, -.3)): o.main((.2, .38, .285) if i != 1 else (.36, .15, .28), (.16, -.47 + DY[i], Z[i]) if i != 1 else (-.385, y + DY[i], Z[i]), R, (0, 0, .1), "Block", "Fabric", vif=.3)
    for y, a, c in ((-.1, .22, T), (.02, -.2, R), (.14, .2, T), (.25, -.14, T)): o.anneau(.17, 1.12, y, c, "Fabric", (a, 0, a * .5), "main")
    for i in range(7): o.anneau(.23, .94 + .035 * i, -.46 + i * .155, (R if i in (6,) else T), "Fabric", (.05, 0, (-1) ** i * .13))
    o.corde(1.1, -.14, (.8, .62, .36), .07); o.corde(1.1, -.06, (.8, .62, .36), -.08)
    for p, a in (((-.1, .16, .62), .5), ((-.16, .3, .68), .9)): o.main((.08, .46, .2), p, R, (a, .2, .3), "Block", "Fabric", vif=.4)
    for z, a in ((-.62, -.6), (-.68, -.95)): o.bras((.08, .5, .2), (.1, .3, z), R, (a, 0, .2), "Block", "Fabric", vif=.4)

def cuir(o):
    A, C = o.A, ombre(o.A, .8); o.poing(A, SP, .48, fondu=.03)
    for i in range(4): o.main((.2, .2, .2), (.3, -.62 + DY[i], Z[i]), OR, m="Foil"); o.main((.6, .06, .28), (.06, -.4 + DY[i], Z[i]), C, (0, 0, .1), "Block", vif=.5)
    o.main((.12, .5, .6), (.45, -.02, 0), C, g="Block", vif=.6); o.main((.2, .2, .2), (.5, -.02, 0), OR, m="Foil")
    for i in range(8): a = i / 8 * pi; o.main((.05, .1, .05), (-.44, .2 - math.sin(a) * .2, .02 + math.cos(a) * .26), OR, (a, 0, 0), "Block")
    o.manche(A, a=.96, b=1.18); o.anneau(.44, 1.24, .1, C, vif=.2); o.anneau(.05, 1.28, -.08, OR); o.anneau(.05, 1.28, .28, OR); o.anneau(.12, 1.26, .52, C)
    for x, z, a in tours(9, .62): o.bras((.16, .18, .18), (x, .1, z), OR, m="Foil")

def pierre(o):
    A = o.A; o.poing(A, "Slate", .2, doigts=[ombre(A, 1.06), A, ombre(A, 1.1), ombre(A, .95)]); r = np.random.default_rng(3)
    for p, n in o.peau("main", 14, 2, (-.2, .4)): t = r.uniform(.34, .5); o.main((t, .16, t), p, ombre(A, r.uniform(.85, 1.15)), R=o.repere(n, r.uniform(0, 3)), g="Block", m="Slate", vif=.2)
    o.anneau(.96, .86, .02, ombre(A, .6), "Slate")
    for k, (y, l) in enumerate(((-.32, .42), (.04, .47), (.42, .53))):
        for x, z, a in tours(6, l, k * .5): o.bras((.38, .4, .56), (x, y + r.uniform(-.03, .03), z), ombre(A, r.uniform(.85, 1.15)), (r.uniform(-.12, .12), -a, r.uniform(-.12, .12)), "Block", "Slate", vif=.18)
    for p in ((.4, .24, .3), (-.3, .3, .46), (.3, -.62, .12), (-.42, -.36, .3), (.1, .2, -.66)): [o.main((.24, .14, .24), np.array(p) + r.normal(0, .06, 3), ombre(o.B, r.uniform(.85, 1.15)), m="Grass", fondu=.08) for _ in range(3)]
    for x, z, a in tours(5, .66, .4): [o.bras((.22, .2, .24), (x + r.normal(0, .05), (.22 if k else .34) - (-.55 if a > 3 else 0) * k * .5, z + r.normal(0, .07)), ombre(o.B, r.uniform(.85, 1.15)), m="Grass", fondu=.08) for k in range(3)]

def bambou(o):
    W, P, R = (.68, .43, .2), o.A, o.B; o.poing(W, "Wood", .3, doigts=[W, ombre(W, 1.1), W, ombre(W, 1.08)], ongles=ombre(W, 1.3))
    for z in (-.3, -.1, .1, .3): o.main((.06, .5, .04), (.47, -.02, z), ombre(W, .7), (.06, 0, 0), "Block", "Wood")
    r = np.random.default_rng(2)
    for k, (x, z, a) in enumerate(tours(11, .48)):
        h = 1.02 + r.uniform(-.08, .1); c = P if k % 2 else ombre(P, 1.2); o.bras((h, .31, .31), (x, .04, z), c, (0, 0, pi / 2 + .0), "Cylinder", "Wood", fondu=.01)
        o.bras((.06, .35, .35), (x, .16 if k % 2 else -.12, z), ombre(P, .75), (0, 0, pi / 2), "Cylinder", "Wood")
    for y in (-.3, -.22, .3, .38): o.corde(1.32, y, R, e=.11, n=26)
    for p in ((.68, -.26, .1), (.68, .34, .1)):
        o.bras((.18, .2, .2), p, R, m="Fabric")
        for s in (-1, 1): o.bras((.1, .2, .26), (p[0], p[1] - .04, p[2] + s * .18), R, (s * .5, 0, 0), m="Fabric"); o.bras((.08, .34, .1), (p[0], p[1] + .2, p[2] + s * .08), R, (s * .3, 0, 0), m="Fabric")

def rivets(o, membre, pts, c, t=.12, m="Metal"): [o.pose(membre, (t, t, t), p, c, m=m) for p in pts]
def fer(o):
    A, S = o.A, ombre(o.A, 1.35); o.armure(A, ombre(A, .45)); o.dos(S, "Metal", bord=None); o.main((.14, .3, .4), (.58, -.06, 0), o.B, (pi / 4, 0, 0), "Block", SP, vif=.15)
    rivets(o, "main", [(.58, y, z) for y in (-.28, .16) for z in (-.34, .34)], S); o.main((.14, .4, .42), (-.4, .18, -.24), S, (0, 0, .2), "Block", "Metal", vif=.2); o.main((.14, .4, .42), (-.4, .18, .24), S, (0, 0, .2), "Block", "Metal", vif=.2)
    o.manche(A, "Metal", .94, 1.14); o.anneau(.26, 1.14, -.36, S, "Metal"); o.anneau(.28, 1.34, .46, S, "Metal")
    for i, (x, z, a) in enumerate(tours(6, .54)): o.bras((.1, .5, .08), (x, .06, z), S, (0, -a, 0), "Block", "Metal", vif=.2)
    rivets(o, "bras", [(x, -.36, z) for x, z, a in tours(9, .57)] + [(x, .46, z) for x, z, a in tours(10, .67)], ombre(A, 1.6))

def jade(o):
    A, G = o.A, o.B; o.poing(A, "Marble", .5, fondu=.03, ongles=ombre(A, 1.5))
    for i in range(4): o.main((.15, .4, .31), (.16, -.47 + DY[i], Z[i]), G, (0, 0, .1), "Block", "Foil", vif=.5); o.main((.18, .14, .16), (.2, -.68 + DY[i], Z[i]), G, m="Foil")
    o.main((.5, .13, .44), (-.12, .06, -.58), G, (.42, 0, .1), "Block", "Foil", vif=.5)
    for a in range(16): t = a / 15 * 2.6 * 2 * pi; q = .05 + .017 * a; o.main((.09, .1, .1), (.47, -.04 + math.cos(t) * q, math.sin(t) * q), G, m="Foil", fondu=.06)
    o.manche(A, "Marble", .94, 1.2); o.anneau(.15, 1.06, -.4, G, "Foil"); o.anneau(.18, 1.36, .5, G, "Foil")
    for i, (x, z, a) in enumerate(tours(6, .54)):
        for s in (-1, 0, 1): o.bras((.1, .26 - .1 * abs(s), .15), (x * 1.08 - s * z * .3, .32 + .06 * abs(s), z * 1.08 + s * x * .3), G, (0, -a, 0), m="Foil", fondu=.05)
        o.bras((.09, .24, .14), (x * .96, -.24, z * .96), G, (0, -a, 0), m="Foil")

def sakura(o):
    A, F, K = o.A, o.B, ombre(o.A, .55); o.armure(ombre(A, 1.1), K, SP, .3)
    for k in range(3): y = -.24 + k * .24; o.main((.14, .28, .98 - .07 * k), (.49 + .03 * k, y, 0), OR, (0, 0, .12), "Block", "Foil", vif=.3); o.main((.16, .21, .9 - .07 * k), (.51 + .03 * k, y, 0), ombre(A, 1.1), (0, 0, .12), "Block", vif=.35)
    o.manche(A, a=.94, b=1.22); o.bord()
    for x, z, a in tours(3, .59): o.etoile("bras", (x, .06, z), .36, F, SP, plat=.12, larg=.62, ry=-a); o.bras((.14, .12, .12), (x * 1.12, .06, z * 1.12), OR, m="Foil")
    for x, z, a in tours(3, .6, pi / 3): [o.bras((.08, .2, .13), (x * (1 + .05 * k), -.12 + .24 * k, z), F, (k, -a, 0)) for k in range(2)]
    for i, (x, z, a) in enumerate(tours(7, 1.1)): o.halo((.07, .28, .2), (x, .3 * math.sin(a * 2), z), F if i % 2 else A, (a, a * 2, .6))

def argile(o):
    A, B, C = o.A, o.B, (.98, .9, .76); o.poing(A, SP, .5, fondu=.03, ongles=ombre(A, 1.25))
    for i in range(4): [o.main((.08, .37, .28), (x, -.47 + DY[i] + .1 * (x - .06), Z[i]), B, (0, 0, .1), "Block", vif=.4) for x in (.2, .05)]; [o.main((.36, .07, .275), (-.385, y + DY[i], Z[i]), B, g="Block", vif=.4) for y in (-.36, -.24)]
    for k in range(13):
        z = -.42 + k * .07; o.main((.1, .12, .1), (.46, .14 + .07 * math.sin(k * 1.05), z), B, fondu=.06); o.main((.1, .07, .1), (.47, .05 + .07 * math.sin(k * 1.05), z), C, fondu=.04)
    o.manche(A, a=.92, b=1.2); o.anneau(.14, 1.04, -.4, ombre(A, 1.15)); o.anneau(.12, 1.32, .52, ombre(A, 1.15)); o.anneau(.09, 1.28, .4, B)
    for k in range(40):
        a = k / 40 * 2 * pi; y = .16 + .1 * math.sin(a * 5); q = .5 + (y + .4) * .13
        o.bras((.12, .2, .13), (math.cos(a) * q, y, math.sin(a) * q), B, (0, -a, 0), fondu=.06); o.bras((.1, .08, .12), (math.cos(a) * (q + .0), y - .14, math.sin(a) * (q + .0)), C, (0, -a, 0), fondu=.05)
    for x, z, a in tours(5, .54, .1): o.bras((.14, .14, .14), (x, -.12, z), C); o.bras((.09, .09, .09), (x * .98 - z * .3, -.2, z * .98 + x * .3), C)

def corail(o):
    A, C = o.A, o.B; T = (.1, .66, .74); V = (.36, .28, .74); o.poing(A, SP, .3, doigts=[vers(A, T, .35), A, vers(A, V, .5), vers(A, T, .5)])
    for i in range(4): o.pointe("main", (.3, -.54 + DY[i], Z[i]), (.35, -1, 0), .34, .22, vers(A, T, .4 + .15 * i)); o.pointe("main", (-.44, -.5 + DY[i], Z[i]), (-.8, -.7, 0), .22, .16, vers(A, V, .4))
    for k in range(5): o.main((.12, .7 - .06 * abs(k - 2), .16), (.46, -.04, (k - 2) * .19), (T, vers(A, T, .5), A, vers(A, V, .6), V)[k], (.13 * (k - 2), 0, .05), fondu=.03)
    for k in range(5): o.anneau(.28, .92 + .08 * k + .05 * (k % 2), -.38 + k * .22, (A, vers(A, T, .7), vers(A, T, .3), vers(A, V, .5), A)[k], r=(.08 * (-1) ** k, 0, .07), fondu=.05)
    def branche(p, d, l, e, c, n=2):
        p, d = np.array(p, float), np.array(d, float) / np.linalg.norm(d); o.bras((e, l * 1.25, e), p + d * l / 2, c, R=o.repere(d), fondu=.05)
        if n: [branche(p + d * l * q, d + np.array(v), l * .66, e * .8, c, n - 1) for q, v in ((.95, (0, .5, .75)), (.95, (0, -.2, -.8)))]
    for x, z, a in tours(4, .56, .4): d = np.array([x, -.35, z]); branche((x, .34, z), d, .34, .16, C if a < 3 else (.8, .4, .74))
    for x, z, a in tours(4, .62, 1.2): o.bras((.18, .24, .24), (x, .42, z), (.96, .92, .84)); o.bras((.12, .1, .1), (x * 1.14, .42, z * 1.14), (.25, .2, .3))
    for i, (x, z, a) in enumerate(tours(6, 1.08)): t = .12 + .05 * (i % 3); o.halo((t, t, t), (x, .4 * math.sin(a * 3), z), (.72, .94, 1), m=NE)

def gemme(o, A, B, neon):
    o.poing(A, SP, .1, doigts=[ombre(A, 1.05), ombre(A, 1.2), A, ombre(A, 1.12)], fondu=.005); r = np.random.default_rng(6)
    for i in range(4): o.losange("main", (.45, -.36 + DY[i], Z[i]), .36, B, NE if neon else SP, .55, .18)
    for p, d in (((.42, .0, 0), (1, .3, 0)), ((.42, .05, .26), (1, .4, .4)), ((.42, .05, -.26), (1, .4, -.4))): o.main((.26, .5, .42), p, ombre(A, r.uniform(.95, 1.25)), (.5 * d[2] + .5, .5 * d[2], .2), "Block", SP, vif=.08)
    o.manche(ombre(A, .85), a=.86, b=1.06)
    for k in range(3):
        for x, z, a in tours(7, .4 + .07 * k, k * .45): o.cristal("bras", (x, -.26 + .3 * k, z), (x * (.5 + .5 * k), -1 if k < 2 else .9, z * (.5 + .5 * k)), r.uniform(.5, .74), r.uniform(.24, .34), ombre(A, r.uniform(.9, 1.3)) if r.random() < .75 else B)
def glace(o): gemme(o, (.45, .8, .98), o.B, False); [o.bras((.2, .16, .3), (x, -.44, z), BLANC, fondu=.1) for x, z, a in tours(9, .44)]; [o.halo((.05, .34, .07), (x, .25 * math.sin(2 * a), z), BLANC, (q * pi / 3, -a, 0), "Block", NE) for x, z, a in tours(4, 1.12) for q in range(3)]
def amethyste(o):
    gemme(o, o.A, o.B, True)
    for d, l, e in (((.7, -1, .1), .8, .24), ((.8, -.8, .7), .6, .18), ((.8, -.7, -.7), .62, .18)): o.cristal("main", (.42, .22, d[2] * .25), d, l, e, ombre(o.A, 1.35))
    for i, (x, z, a) in enumerate(tours(6, 1.14)): o.cristal("halo", (x, .25 * math.sin(a * 2), z), (.1, -1, .1), .4, .15, o.B if i % 2 else ombre(o.A, 1.2), NE if i % 2 else SP)

def engrenage(o, membre, p, R, c, Rot, m="Foil", trou=NOIR, n=9):
    p = np.array(p, float); o.pose(membre, (.12, R * 1.56, R * 1.56), p, c, m=m, g="Cylinder", R=Rot)
    for i in range(n): q = i / n * 2 * pi; o.pose(membre, (.11, R * .4, R * .32), p + Rot @ np.array([0, math.cos(q) * R * .84, math.sin(q) * R * .84]), c, m=m, g="Block", R=Rot @ np.array(tour(0, 0, 0, q)[3:]).reshape(3, 3), vif=.2, fondu=.02)
    o.pose(membre, (.2, R * .5, R * .5), p, trou, m="Metal", g="Cylinder", R=Rot)
def vapeur(o):
    A, L, B = o.A, (.94, .68, .3), (.36, .19, .13); ry = lambda a: np.array(tour(0, 0, 0, 0, -a)[3:]).reshape(3, 3); o.armure(A, B); o.dos(ombre(A, 1.05), "Metal", bord=L); I = np.eye(3)
    for i in range(4): engrenage(o, "main", (.56, -.4 + DY[i], Z[i]), .13, L, I)
    o.main((.16, .46, .46), (.6, .02, .14), L, g="Cylinder", m="Foil"); o.main((.06, .35, .35), (.68, .02, .14), (1, .96, .84), g="Cylinder"); o.main((.05, .2, .045), (.72, -.03, .18), (.95, .1, .08), (.8, 0, 0), "Block", NE)
    engrenage(o, "main", (.59, -.1, -.27), .17, L, I); engrenage(o, "main", (.6, .17, -.2), .12, L, I); engrenage(o, "main", (-.12, .06, -.8), .15, L, np.array(tour(0, 0, 0, 0, pi / 2)[3:]).reshape(3, 3))
    o.manche(B, "Metal", .88, 1.08)
    for y in (-.16, -.02, .12, .26): o.anneau(.07, 1.08, y, ombre(B, 1.5), "Metal")
    o.anneau(.2, 1.1, -.36, L, "Foil"); o.anneau(.24, 1.36, .46, L, "Foil"); rivets(o, "bras", [(x, -.36, z) for x, z, a in tours(9, .55)] + [(x, .46, z) for x, z, a in tours(10, .68)], ombre(L, .7))
    for x, z, a in tours(4, .52, .4): o.bras((.1, .6, .16), (x, .06, z), L, (0, -a, 0), "Block", "Foil", vif=.2)
    for a, s in ((1.5, 1), (4.7, 1)):  # tuyaux
        for k in range(9): t = k / 8 * pi; q = .6 + .26 * math.sin(t); o.bras((.18, .2, .18), (math.cos(a) * q, .32 - .56 * k / 8, math.sin(a) * q), A, m="Metal", fondu=.08)
        for y in (.32, -.24): o.bras((.24, .15, .24), (math.cos(a) * .66, y, math.sin(a) * .66), L, m="Foil")

def cyber(o):
    W, C, N = o.A, o.B, NOIR; o.armure(W, N, SP, .3); o.dos(W, SP, .35)
    for i in range(4): o.main((.44, .06, .26), (-.02, -.545 + DY[i], Z[i]), C, (0, 0, .1), "Block", NE); o.main((.14, .05, .24), (-.5, -.23 + DY[i], Z[i]), C, g="Block", m=NE)
    for s in (-1, 1): o.main((.06, .34, .06), (.58, -.2, s * .3), C, g="Block", m=NE); o.main((.06, .3, .06), (.58, .06, s * .2), C, (-s * .7, 0, 0), "Block", NE); o.main((.5, .42, .12), (.05, .06, s * .5), W, g="Block", vif=.3)
    o.main((.14, .26, .32), (.54, .26, 0), N, g="Block", vif=.2); o.main((.12, .07, .2), (.58, .28, 0), C, g="Block", m=NE)
    o.manche(N, a=.9, b=1.1)
    for i, (x, z, a) in enumerate(tours(4, .48)): o.bras((.26, .94, .62), (x, .06, z), W, (0, -a, -.12), "Block", vif=.3); o.bras((.12, .4, .3), (x * 1.24, .22, z * 1.24), N, (0, -a, -.12), "Block", vif=.25); o.bras((.1, .06, .2), (x * 1.38, .2, z * 1.38), C, (0, -a, -.12), "Block", NE); o.bras((.1, .06, .2), (x * 1.42, .32, z * 1.42), C, (0, -a, -.12), "Block", NE)
    for x, z, a in tours(4, .56, pi / 4): o.bras((.08, .8, .1), (x, .06, z), C, (0, -a, -.12), "Block", NE)
    o.anneau(.07, 1.02, -.44, C, NE); o.cercle("halo", 1.06, .0, C, e=.045, vide=6, haut=.14, incl=.12); o.cercle("halo", 1.2, .16, C, e=.04, vide=4, incl=-.1)

def magma(o):
    A, B = o.A, o.B; o.poing(B, NE, .42); r = np.random.default_rng(8); D2 = (1, .3, .05)
    for i in range(4): o.main((.4, .16, .22), (.02, -.62 + DY[i], Z[i]), A, (0, r.uniform(-.1, .1), .1), "Block", "Basalt", vif=.25); o.main((.3, .3, .22), (.37, -.46 + DY[i], Z[i]), ombre(A, 1.3), (.1, 0, -.6), "Block", "Basalt", vif=.25); o.main((.14, .32, .2), (-.52, -.36 + DY[i], Z[i]), A, g="Block", m="Basalt", vif=.25)
    for p, n in o.peau("main", 40, 1, (-.22, .4)): t = r.uniform(.24, .33); o.main((t, .16, t * r.uniform(.9, 1.2)), p, ombre(A, r.uniform(.9, 1.4)), R=o.repere(n, r.uniform(0, 3)), g="Block", m="Basalt", vif=.25, fondu=0)
    o.manche(D2, NE, .92, 1.12)
    for k, (y, n, q) in enumerate(((-.34, 7, .5), (-.06, 8, .54), (.22, 8, .58), (.48, 9, .64))):
        for x, z, a in tours(n, q, k * .4): o.bras((.2, .25 + .1 * (k == 3), 2 * pi * q / n * .8), (x, y + r.uniform(-.03, .03), z), ombre(A, r.uniform(.9, 1.4)), (r.uniform(-.25, .25), -a, r.uniform(-.1, .1)), "Block", "Basalt", vif=.25, fondu=0)

def ogre(o):
    A, G = o.A, (.24, .2, .19); L = ombre(A, 1.25); o.poing(A, SP, .55, fondu=.05, gros=1.12, doigts=[A, L, A, L])
    for i in range(4): o.pointe("main", (-.46, -.02 + DY[i], Z[i] * 1.12), (-.45, 1, 0), .36, .19, G); o.main((.3, .26, .27), (.36, -.52 + DY[i], Z[i] * 1.12), L, fondu=.08)
    o.pointe("main", (-.68, -.2, -.1), (-.3, -.25, 1), .34, .2, G)
    for y, z, a in ((.0, -.24, .25), (-.02, .2, -.3), (.08, 0, .05)): o.main((.12, .6, .1), (.47, y, z), ombre(A, .8), (a, 0, .05), fondu=.08)
    for x, y, l in ((0, -.34, .96), (.04, .0, 1.2), (0, .34, 1.24)): o.bras((l, .74, l * 1.02), (x, y, 0), A, fondu=.2)
    o.corde(1.14, -.34, (.6, .44, .27), .06, e=.17); o.corde(1.24, -.18, (.6, .44, .27), -.07, e=.17); o.corde(1.32, .2, (.6, .44, .27), 0, e=.15)
    for i, (x, z, a) in enumerate(tours(8, .68)): o.pointe("bras", (x, .22, z), (x * 1.2, .9 if i % 2 else -.25, z * 1.2), .42 if i % 2 else .36, .19, OS)

def foudre(o):
    A, J = o.A, o.B; S = (.72, .78, .9); M = ombre(A, 1.5); o.armure(M, ombre(A, .6)); o.dos(A, SP, .3, OR)
    for i in range(4): o.losange("main", (.56, -.42 + DY[i], Z[i]), .34, OR, "Foil", .62, .1); o.losange("main", (.6, -.42 + DY[i], Z[i]), .24, S, "Metal", .62, .14)
    for z, a in ((-.22, .3), (.18, -.3)): o.eclair("main", (.585, .02, z), .5, J, e=.07)
    for x, z, a in tours(8, .5): o.bras((.4, .26, .42), (x, -.42 + .04 * math.sin(3 * a), z), (.62, .68, .84), fondu=.08)
    o.manche(A, a=.96, b=1.18)
    for i, (x, z, a) in enumerate(tours(11, .62)): o.bras((.36, .3 + .08 * (i % 2), .4), (x, .5, z), ombre((.62, .68, .84), .9 + .1 * (i % 2)), fondu=.08)
    for x, z, a in tours(3, .61): o.eclair("bras", (x, .1, z), .82, J, -a, e=.17)
    for x, z, a in tours(3, .59, pi / 3): o.eclair("bras", (x, .04, z), .42, J, -a, e=.06)
    for x, z, a in tours(4, 1.12): o.eclair("halo", (x, .25 * math.sin(a * 2 + 1), z), .6, J, -a, e=.08)

def royal(o):  # gants d'or : couronne à la manche, soleil gravé sur le dos de la main
    A, R = o.A, o.B; D2 = ombre(A, .8); o.armure(A, ombre(A, .5), "Foil", .28); o.dos(A, "Foil", .3); H = ombre(A, 1.3)
    o.main((.12, .3, .3), (.57, -.04, 0), H, g="Cylinder", m="Foil")
    for i in range(12): a = i / 12 * 2 * pi; q = .3 if i % 2 else .25; o.main((.08, .2 if i % 2 else .13, .07), (.57, -.04 + math.cos(a) * q, math.sin(a) * q), H, (a, 0, 0), m="Foil")
    o.manche(D2, "Foil", .92, 1.1); o.anneau(.14, 1.04, -.42, A, "Foil"); o.anneau(.34, 1.34, .44, A, "Foil"); o.anneau(.08, 1.4, .56, H, "Foil"); o.anneau(.07, 1.38, .3, H, "Foil")
    for i, (x, z, a) in enumerate(tours(10, .68)):
        h = .52 if i % 2 == 0 else .3; o.pointe("bras", (x, .26, z), (x * .5, -1, z * .5), h, .28, A, "Foil", 3); o.bras((.17, .17, .17), (x * 1.24 if i % 2 == 0 else x * 1.12, .2 - h, z * 1.24 if i % 2 == 0 else z * 1.12), H, m="Foil")
        if i % 2 == 0: o.losange("bras", (x * 1.02, .43, z * 1.02), .26, R, SP, .7, .12, R=np.array(tour(0, 0, 0, 0, -a)[3:]).reshape(3, 3) @ np.array(tour(0, 0, 0, pi / 4)[3:]).reshape(3, 3))

def astres(o):
    BR, BL = o.A, (.13, .13, .36); r = np.random.default_rng(4); o.armure(BR, (.2, .1, .1), "Metal", .25); o.dos(BL, SP, .3, BR, .01)
    for i in (1, 2): o.main((.44, .17, .24), (-.02, -.625 + DY[i], Z[i]), ombre(BL, 1.8), (0, 0, .1), "Block", vif=.25)
    o.etoile("main", (.6, -.06, 0), .5, OR, "Foil", 8, plat=.1, larg=.3); o.etoile("mainArc1", (.64, -.06, 0), .36, BLANC, NE, 8, plat=.12, larg=.28)
    for _ in range(12): t = r.uniform(.04, .07); o.main((.05, t, t), (.585, -.06 + r.uniform(-.28, .28), r.uniform(-.4, .4)), (1, 1, .9), m=NE)
    o.manche(BL, a=.94, b=1.2); o.bord(BR, "Metal", 1.06, 1.36); o.anneau(.05, 1.4, .58, OR, "Foil")
    for x, z, a in tours(3, .56): 
        for s in (-1, 1): o.bras((.12, .5, .12), (x - s * z * .22, -.16, z + s * x * .22), BR, (s * .55, -a, 0), "Block", "Metal", vif=.2)
        o.etoile("bras", (x * 1.1, .12, z * 1.1), .4, OR, "Foil", 4, plat=.14, larg=.34, ry=-a)
    for i, (x, z, a) in enumerate(tours(6, .6, pi / 6)): o.etoile(f"brasArc{i % 3 + 1}", (x, .2 + .08 * (-1) ** i, z), .28, BLANC, NE, 4, plat=.1, larg=.34, ry=-a)
    for i, (x, z, a) in enumerate(tours(6, 1.16)): o.etoile(f"haloArc{i + 1}", (x, .22 * math.sin(a * 2), z), .3, BLANC, NE, 5, plat=.08, larg=.4, ry=-a)

def mecha(o):
    R, W, N, J, F = o.A, (.94, .95, .98), (.26, .27, .32), (1, .78, .15), (1, .5, .12); o.armure(R, N, SP, .16, W)
    o.main((.24, .72, .94), (.5, -.04, 0), W, (0, 0, .04), "Block", vif=.16); o.main((.16, .4, .5), (.62, -.08, 0), R, (0, 0, .04), "Block", vif=.16); [o.main((.08, .09, .3), (.7, y, 0), J, g="Block", vif=.2) for y in (-.16, -.02)]
    for s in (-1, 1): o.main((.4, .4, .14), (.1, .1, s * .54), W if s > 0 else R, (0, 0, 0), "Block", vif=.18); o.main((.2, .4, .4), (-.38, .2, s * .25), W if s > 0 else R, (0, 0, .2), "Block", vif=.18)
    o.anneau(.4, .76, -.42, N, "Metal"); [o.bras((.3, .14, .14), (x, -.4, z), J, (0, 0, pi / 2), "Cylinder", "Metal") for x, z, a in tours(6, .4)]
    o.manche(R, a=.98, b=1.2, y0=-.2)
    for i, (x, z, a) in enumerate(tours(4, .56)): o.bras((.18, .74, .5), (x, .18, z), W if i % 2 == 0 else R, (0, -a, -.12), "Block", vif=.16); [o.bras((.08, .07, .22), (x * 1.24, y, z * 1.24), J if i % 2 == 0 else W, (.4, -a, 0), "Block") for y in (.12, .24)]
    o.anneau(.14, 1.38, .52, W)
    for x, z, a in tours(4, .82, pi / 4):  # réacteurs
        o.bras((.34, .1, .1), (x * .92, -.18, z * .92), (.8, .82, .88), (0, 0, pi / 2), "Cylinder", "Metal"); o.bras((.32, .5, .32), (x, .16, z), R, vif=.3); o.bras((.12, .3, .3), (x, .02, z), J, (0, 0, pi / 2), "Cylinder", "Metal"); o.bras((.22, .3, .3), (x, .38, z), W, (0, 0, pi / 2), "Cylinder"); o.bras((.14, .36, .36), (x, .54, z), N, (0, 0, pi / 2), "Cylinder", "Metal")
        o.pointe("bras", (x, .62, z), (0, 1, 0), .5, .26, F, NE)

def phenix(o):
    A, J, R = o.A, o.B, (.86, .16, .08); o.poing(R, SP, .5, doigts=[A, ombre(A, 1.1), A, ombre(A, 1.1)]); r = np.random.default_rng(3)
    for i in range(4):
        for k in range(3): o.main((.4, .1, .24 - .03 * k), (.34 - .22 * k, -.64 + DY[i] - .03 * (k == 0), Z[i]), (A, ombre(J, .95), A)[k], (0, 0, .5), fondu=.02)
        o.pointe("main", (-.46, -.08 + DY[i], Z[i]), (-.5, 1, 0), .36, .17, J, "Foil")
    o.pointe("main", (-.68, -.2, -.1), (-.4, -.2, 1), .34, .18, J, "Foil")
    for k in range(4):
        for i in range(5 - k % 2): o.main((.1, .36, .26), (.47 + .03 * k, -.26 + k * .16, (i - (2 if k % 2 == 0 else 1.5)) * .2), (A, R, ombre(A, 1.15), J)[k], (0, 0, -.18), fondu=.02)
    for s in (-1, 1): [o.pointe("main", (.1 - .16 * k, .12 + .06 * k, s * .46), (.1 - .3 * k, .4, s), .36, .22, (A, R)[k % 2]) for k in range(3)]
    o.manche(R, a=.92, b=1.12)
    for k in range(4):
        for i in range(8): o.plume("bras", (i + k * .5) / 8 * 2 * pi, -.34 + k * .17, .44, (R, ombre(R, 1.2), A, ombre(A, 1.2))[k], .2, .46 + .03 * k, larg=.36)
    o.anneau(.13, 1.08, -.42, OR, "Foil"); o.anneau(.13, 1.34, .54, OR, "Foil")
    for x, z, a in tours(2, .56): [o.bras((.12, .44, .12), (x - s * z * .28, -.24, z + s * x * .28), OR, (s * .7, -a, 0), "Block", "Foil", vif=.2) for s in (-1, 1)]
    for i, (x, z, a) in enumerate(tours(9, .66)): h = .42 + .2 * (i % 2); o.pointe("bras", (x, .46, z), (x * .5, -1, z * .5), h, .28, J if i % 2 else (1, .5, .1), NE, 4, (z * .8, 0, -x * .8))
    for i, (x, z, a) in enumerate(tours(5, 1.12)): o.pointe("halo", (x, .2, z), (z * .5, -1, -x * .5), .56, .22, J if i % 2 else (1, .45, .08), NE, 4, (-z, 0, x))

def dragon(o):
    A, B = o.A, o.B; P = vers(A, (.75, 1, .75), .5); r = np.random.default_rng(1); o.poing(A, SP, .4, bout=P)
    for i in range(4):
        o.pointe("main", (-.46, -.06 + DY[i], Z[i]), (-.6, 1, 0), .42, .18, B, NE); o.pointe("main", (.34, -.56 + DY[i], Z[i]), (.7, -1, 0), .3, .2, P)
        for k in range(3): o.main((.26, .1, .24), (.26 - .22 * k, -.63 + DY[i], Z[i]), ombre(A, 1.35 - .15 * k), (0, 0, .35), "Block", vif=.4)
    o.pointe("main", (-.68, -.2, -.1), (-.4, -.25, 1), .4, .19, B, NE)
    for y in range(5):
        for z in range(5 - y % 2): o.main((.12, .24, .24), (.48 - .01 * y, -.3 + y * .14, (z - (2 if y % 2 == 0 else 1.5)) * .2), ombre(A, 1.4 if (z + y) % 2 else .85), (pi / 4, 0, .22), "Block", vif=.25)
    o.manche(A, a=.92, b=1.14)
    for y in range(5):
        for x, z, a in tours(11, .48 + .028 * y, y * .285):
            if x > -.3: o.bras((.12, .28, .28), (x, -.34 + y * .2, z), ombre(A, 1.4 if y % 2 else .85), (0, -a, 0), "Block", vif=.3, R=np.array(tour(0, 0, 0, 0, -a)[3:]).reshape(3, 3) @ np.array(tour(0, 0, 0, 0, 0, .2)[3:]).reshape(3, 3) @ np.array(tour(0, 0, 0, pi / 4)[3:]).reshape(3, 3))
    for k in range(4): o.bras((.2, .26, .7 + .06 * k), (-.44 - .035 * k, -.32 + k * .26, 0), P, (0, 0, .1), "Block", vif=.4); o.bras((.2, .05, .66 + .06 * k), (-.45 - .035 * k, -.19 + k * .26, 0), B, g="Block", m=NE)
    for s in (-1, 1):
        for y, l in ((-.2, .4), (.1, .72), (.42, .46)): o.pointe("bras", (.1, y, s * (.5 + .08 * y)), (.15, -.1, s), l, .27, P, SP, 5, (0, -1.7, 0))

def etoiles(o, membre, n, graine, t=(.05, .1), cs=((1, .96, .8), (.5, .85, 1), (1, .6, .95))):
    r = np.random.default_rng(graine)
    for p, g in o.peau(membre, n, graine): q = r.uniform(*t); o.pose(membre, (q, q * .5, q), p, cs[int(r.integers(len(cs)))], R=o.repere(g), m=NE)
def cosmos(o):
    A, R = o.A, o.B; F, V, T = ombre(A, .75), (.44, .16, .62), (.12, .24, .5); o.poing(F, SP, .5, doigts=[V, F, T, vers(F, V, .5)], pouce=V, fondu=.03); etoiles(o, "main", 26, 2)
    o.main((.1, .5, .8), (.45, .0, 0), V, (.5, 0, .04), fondu=.1); [o.pointe("main", (.5, -.02, 0), (0, math.cos(k * pi / 2), math.sin(k * pi / 2)), .22, .1, (1, .92, .6), NE, 3) for k in range(4)]
    for k in range(6): o.anneau(.24, .92 + .05 * k, -.42 + k * .18, (F, T, V, vers(V, T, .5), T, F)[k], r=(.1, 0, .06), fondu=.05)
    etoiles(o, "bras", 22, 5); o.anneau(.2, 1.1, -.42, ombre(A, 1.05)); o.anneau(.22, 1.36, .48, ombre(A, 1.05))
    for x, z, a in tours(3, .66, .5):  # petits trous noirs
        o.bras((.26, .26, .26), (x, .14, z), (.02, .01, .05)); Q = np.array(tour(0, 0, 0, 0, -a)[3:]).reshape(3, 3) @ np.array(tour(0, 0, 0, 0, .0, .5)[3:]).reshape(3, 3)
        for k in range(14): t = k / 14 * 2 * pi; o.bras((.07, .07, .13), np.array([x, .14, z]) + Q @ np.array([.0 + math.cos(t) * .05, math.cos(t) * .2, math.sin(t) * .2]), R if k % 2 else (.6, .35, 1), m=NE)
    o.cercle("halo", 1.08, -.05, R, e=.1, n=32, haut=.04, incl=.3); o.cercle("halo", 1.26, -.05, (.56, .36, 1), e=.13, n=32, haut=.03, incl=.3); [o.halo((t, t, t), (math.cos(a) * 1.42, -.05 + math.sin(a) * .42, math.sin(a) * 1.42), c) for a, t, c in ((.4, .2, (.4, .8, 1)), (2.5, .15, (1, .7, .35)), (4.3, .12, (.6, 1, .6)))]

def prisme(o):
    P = [(.98, .84, .96), (.82, .95, 1), (.84, 1, .9), (.92, .86, 1), (1, .95, .82)]; r = np.random.default_rng(5); o.poing((.95, .96, 1), SP, .08, fondu=.004, arc=True)
    for i, (p, n) in enumerate(o.peau("main", 16, 3, (-.2, .4))): t = r.uniform(.34, .46); o.main((t, .1, t), p, P[i % 5], R=o.repere(n, r.uniform(0, 3)), g="Block", vif=.06, fondu=0)
    for i in range(4): o.losange(f"mainArc{i + 1}", (.46, -.4 + DY[i], Z[i]), .3, BLANC, NE, .6, .14)
    o.manche((.94, .95, 1), a=.8, b=.96)
    for k, (x, z, a) in enumerate(tours(8, .47)): o.pose(f"brasArc{k % 4 + 1}", (.2, .96, .42), (x, .06, z), BLANC, (0, -a, -.14), "Block", SP, vif=.06); o.bras((.09, 1, .06), (x * 1.0 - z * .4, .06, z + x * .4), BLANC, (0, -a - .39, -.14), "Block", NE)
    o.anneau(.07, 1.06, -.42, BLANC, NE); o.anneau(.08, 1.32, .54, BLANC, NE)
    for i, (x, z, a) in enumerate(tours(6, 1.14)): o.cristal(f"haloArc{i % 3 + 1}", (x, .28 * math.sin(a * 2), z), (.15, -1, .1), .4, .16, BLANC, NE)

def titan(o):
    A, C = o.A, o.B; r = np.random.default_rng(9); G = lambda: ombre(A, r.uniform(1.0, 1.5)); o.poing(A, "Slate", .14, doigts=[G() for _ in range(4)], fondu=.005); o.main((.2, .66, .9), (.47, -.04, 0), ombre(A, 1.3), (0, 0, .04), "Block", "Slate", vif=.16)
    def rune(membre, p, e, Rot, k):
        for (y, z, h, l) in (((0, -.4, 1, .16), (.42, 0, .16, .9), (-.05, .1, .16, .5)), ((0, .4, 1, .16), (-.42, 0, .16, .9), (.1, -.35, .5, .16)), ((.4, 0, .16, 1), (0, -.42, .9, .16), (-.4, .1, .16, .7), (-.1, .4, .5, .16)))[k % 3]: o.pose(membre, (.08, h * e, l * e), np.array(p) + Rot @ np.array([0, y * e, z * e]), C, m=NE, g="Block", R=Rot, vif=.2)
    rune("main", (.58, -.06, 0), .4, np.eye(3), 2)
    for i in range(4): rune("main", (0, -.66 + DY[i], Z[i]), .16, np.array(tour(0, 0, 0, 0, 0, -pi / 2 + .1)[3:]).reshape(3, 3), i)
    o.manche(C, NE, .84, 1.02)
    for k, (y, n, q) in enumerate(((-.36, 6, .43), (.02, 6, .48), (.42, 7, .56))):
        for i, (x, z, a) in enumerate(tours(n, q, k * .5)):
            Rot = np.array(tour(0, 0, 0, 0, -a)[3:]).reshape(3, 3); o.bras((.3, .32 if k < 2 else .4, 2 * pi * q / n * .9), (x, y, z), G(), g="Block", m="Slate", R=Rot, vif=.2, fondu=0)
            if k == 1 and i % 2 == 0: rune("bras", (x * 1.32, y, z * 1.32), .2, Rot, i // 2)
    for i, (x, z, a) in enumerate(tours(7, 1.18)): t = r.uniform(.2, .32); o.halo((t, t * 1.3, t), (x, r.uniform(-.3, .3), z), C if i % 3 == 0 else G(), tuple(r.uniform(-1, 1, 3)), "Block", NE if i % 3 == 0 else "Slate", vif=.16)

def supreme(o):
    W, G = o.A, o.B; o.poing(W, SP, .4, fondu=.02); o.dos(W, SP, .4, G, -.02); K = "Foil"
    for i in range(4):
        z, y = Z[i], DY[i]; o.main((.16, .4, .27), (.2, -.48 + y, z), G, (0, 0, .1), "Block", K, vif=.3); o.main((.34, .1, .26), (-.38, -.12 + y, z), G, g="Block", m=K, vif=.4)
        o.losange("main", (.42, -.5 + y, z), .36, G, K, .6, .14, R=np.array(tour(0, 0, 0, 0, 0, -.6)[3:]).reshape(3, 3) @ np.array(tour(0, 0, 0, pi / 4)[3:]).reshape(3, 3)); o.losange(f"mainArc{i + 1}", (.47, -.53 + y, z), .24, BLANC, NE, .6, .16, R=np.array(tour(0, 0, 0, 0, 0, -.6)[3:]).reshape(3, 3) @ np.array(tour(0, 0, 0, pi / 4)[3:]).reshape(3, 3))
    o.main((.5, .12, .44), (-.12, .06, -.58), G, (.42, 0, .1), "Block", K, vif=.4); o.etoile("main", (.56, -.02, 0), .5, G, K, 8, plat=.1, larg=.24); o.etoile("mainArc5", (.6, -.02, 0), .36, BLANC, NE, 8, plat=.12, larg=.24)
    o.manche(W, a=.94, b=1.2); o.bord(G, K, 1.1, 1.38); o.anneau(.05, 1.42, .6, W)
    for i, (x, z, a) in enumerate(tours(8, .54)): o.bras((.1, .84, .07), (x, .06, z), G, (.25 * (-1) ** i, -a, -.13), "Block", K, vif=.4)
    for i, (x, z, a) in enumerate(tours(4, .67)): Q = np.array(tour(0, 0, 0, 0, -a)[3:]).reshape(3, 3) @ np.array(tour(0, 0, 0, pi / 4)[3:]).reshape(3, 3); o.losange("bras", (x, .5, z), .46, G, K, .62, .14, R=Q); o.losange(f"brasArc{i % 2 + 1}", (x * 1.06, .5, z * 1.06), .32, BLANC, NE, .62, .18, R=Q)
    for s in (-1, 1):  # ailes
        for k in range(6):
            t = k / 5; d = np.array([0, -1.15 + 1.25 * t, s * (.55 + .75 * t)]); d /= np.linalg.norm(d); l = 1.0 - .52 * t; p = np.array([.02, .26 + .05 * k, s * .6])
            Q = o.repere(d); Q = np.stack([[1., 0, 0], d, np.cross([1., 0, 0], d)], 1); o.bras((.12, l, .25), p + d * l * .5, W if k % 2 else ombre(G, 1.1), R=Q, m=SP if k % 2 else K, fondu=.02); o.bras((.16, l * .55, .2), p + d * l * .26, ombre(G, 1.1) if k % 2 else W, R=Q, m=K if k % 2 else SP, fondu=.02)
    o.cercle("halo", 1.1, -.2, (1, .86, .4), NE, .075, 32, haut=.06, incl=.28)
    for i in range(6): a = i / 6 * 2 * pi; o.cristal(f"haloArc{i + 1}", (math.cos(a) * 1.3, -.2 + math.sin(a) * .34, math.sin(a) * 1.3), (.1, -1, 0), .36, .17, BLANC, NE)

DESSINS = {f.__name__: f for f in (bandes, cuir, pierre, bambou, fer, jade, sakura, argile, corail, glace, vapeur, cyber, magma, amethyste, ogre, foudre, astres, mecha, phenix, dragon, cosmos, prisme, titan, supreme)} | {"or": royal}

def gant(nom):
    o = Atelier(GANTS[nom]); DESSINS[nom](o)
    return sculpter(o.f, 4600 if nom == "supreme" else 3600, False, .5, membres=True, marge=.03)

LISTE = {"gant-" + k: (lambda n=k: gant(n)) for k in GANTS}
