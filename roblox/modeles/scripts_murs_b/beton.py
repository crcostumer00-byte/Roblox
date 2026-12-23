from commun import *
A.vider()
rgb = A.rgb
GRIS = rgb(166,162,188)
def bet(N, c):
    c = coulures(N, c, rgb(120,104,144), seuil=.60, ech=1.1, long=.07)
    c = coulures(N, c, rgb(176,96,62), seuil=.715, ech=1.6, long=.055)
    c = mouchete(N, c, rgb(118,86,106), ech=1.5, r=.11, dens=.46)
    return fissures(N, c, A.ENCRE_CHAUDE, ech=.24, larg=.007, masque=.54, ech_m=.35)
beton = M("beton", GRIS, motif=bet, trait=.05, ao=1.0, pinceau=.09, usure=.5, bas=rgb(112,92,140), hauteur=(-2, 5))
beton2 = M("beton2", rgb(140,136,166), motif=bet, trait=.05, ao=1.0, pinceau=.09, usure=.5, bas=rgb(112,92,140), hauteur=(-2, 5))
coeur = M("coeur", rgb(112,82,104), motif=lambda N, c: mouchete(N, c, rgb(206,172,160), ech=2.6, r=.24, dens=.3), trait=.05, ao=.6)
trou = M("trou", rgb(54,28,50), trait=0, ao=.01, ombrage=False, pinceau=0)
bague = M("bague", rgb(214,184,166), trait=.045, ao=.3)
rouille = M("rouille", rgb(196,92,44), motif=lambda N, c: N.mel(N.seuil(N.math("FRACT", N.math("MULTIPLY", N.n("VectorMath", "Value", {0: N.pos(), 1: (1, .7, 1)}, operation="DOT_PRODUCT"), 3.2)), .62, .03), c, rgb(120,48,34)), trait=0, ao=.2)
bd = M("bd", GRIS, motif=lambda N, c: mouchete(N, c, rgb(118,86,106), ech=1.7, r=.15, dens=.42), trait=.05, ao=.01, ombrage=False, usure=.5)
cod = M("cod", rgb(118,86,108), motif=lambda N, c: mouchete(N, c, rgb(206,172,160), ech=2.8, r=.26, dens=.25), trait=.05, ao=.01, ombrage=False)
rd = M("rd", rgb(200,94,44), motif=lambda N, c: N.mel(N.seuil(N.math("FRACT", N.math("MULTIPLY", N.n("VectorMath", "Value", {0: N.pos(), 1: (1, .7, 1)}, operation="DOT_PRODUCT"), 3.2)), .62, .03), c, rgb(120,48,34)), trait=0, ao=.01, ombrage=False)
mou = M('mousse', A.MOUSSE, ombre=rgb(58,66,58), trait=.03, ao=.5)
def fer(pts, mat=rouille, r=.13, cotes=6):
    """Fer a beton : tube leger a section hexagonale."""
    P = [Vector(q) for q in pts]; v, f = [], []; n = len(P)
    for i, q in enumerate(P):
        t = (P[min(i+1, n-1)]-P[max(i-1, 0)]).normalized(); w = t.cross(Vector((0, 1, 0.01))).normalized(); s = t.cross(w)
        v += [q+(w*math.cos(k*math.tau/cotes)+s*math.sin(k*math.tau/cotes))*r for k in range(cotes)]
    for i in range(n-1): f += [(i*cotes+k, i*cotes+(k+1) % cotes, (i+1)*cotes+(k+1) % cotes, (i+1)*cotes+k) for k in range(cotes)]
    f += [tuple(range(cotes)), tuple(range(n*cotes-1, (n-1)*cotes-1, -1))]
    return A.maillage("fer", v, f, mat, 0)
def banche(x, z, s=-1):
    y = s*.93
    return [A.cylindre("bague", (x, y, z), .40, .22, bague, rot=(90, 0, 0), cotes=12, biseau=0), A.cylindre("trou", (x, y+s*.02, z), .25, .24, trou, rot=(90, 0, 0), cotes=10, biseau=0)]
def mur():
    p = [prof("ame", [(-8.7, 0), (8.7, 0), (8.7, 9.2), (7.6, 9.6), (6.9, 10.4), (6.1, 10.7), (5.6, 11.6), (-8.7, 11.7)], 1.35, coeur, biseau=.05)]
    g = .13   # trois colonnes, deux rangs de panneaux massifs
    X = (-9, -3.1, 3.0, 9); Z = (.75, 6.5, 12)
    casse = {(2, 1): [(X[2]+g, Z[1]+g), (X[3]-.05, Z[1]+g), (X[3]-.05, 8.6), (8.3, 8.95), (7.75, 8.75), (7.15, 9.7), (6.35, 9.95), (5.95, 10.9), (5.3, 11.05), (4.9, 12.05), (X[2]+g, 12.05)],
             (0, 0): [(X[0]+.05, 2.3), (-8.3, 2.05), (-7.9, 1.35), (-7.2, 1.2), (-6.9, Z[0]), (X[1]-g, Z[0]), (X[1]-g, Z[1]-g), (X[0]+.05, Z[1]-g)]}
    for i in range(3):
        for j in range(2):
            a, b, c, d = X[i]+g, X[i+1]-g, Z[j]+(g if j else 0), Z[j+1]-(g if not j else 0)
            pts = casse.get((i, j)) or [(a, c), (b, c), (b, d+u(0, .15)), (a, d+u(0, .15))]
            ep = 1.86+(.16 if (i+j) % 2 else 0)
            p.append(prof("panneau", pts, ep, beton if (i+j) % 2 else beton2, biseau=.13))
            for x in (a+1.05, b-1.05):
                for z in (c+1.2, d-1.2):
                    if (i, j) == (2, 1) and x > 6 and z > 9: continue
                    if (i, j) == (0, 0) and x < -7 and z < 3: continue
                    for s in (-1, 1): p += banche(x, z, s)
    p.append(prof("semelle", [(-9.2, 0), (9.2, 0), (9.05, .8), (-9.05, .8)], 2.5, beton, biseau=.14))
    # fers tordus qui sortent de l'angle casse
    for pts in ([(5.6, -.3, 10.6), (6.0, -.3, 11.6), (6.1, -.35, 12.3), (6.6, -.5, 12.9)], [(6.6, .3, 9.8), (6.9, .3, 11), (6.8, .25, 11.9), (6.3, .1, 12.4)], [(7.4, -.3, 9.0), (7.8, -.35, 10.2), (8.4, -.5, 11.0), (8.5, -.8, 11.7)],
                [(8.2, .3, 8.4), (8.5, .3, 9.5), (8.45, .25, 10.6)], [(8.2, -.1, 8.0), (8.9, -.1, 8.5), (9.3, -.3, 9.3)]):
        p.append(fer(pts))
    p += [fer([(-9.1, -.95, 1.7), (-8.0, -.98, 1.72), (-7.0, -.95, 1.68)][::-1], r=.1), fer([(-8.5, -.9, .8), (-8.45, -.98, 1.5), (-8.5, -.9, 2.3)], r=.1)]
    p += [roche("gravat", (x, y, z), t, m, n=9, biseau=.05, plat=12) for x, y, z, t, m in ((-8.2, -1.15, .95, (1.2, .8, .8), beton), (-7.1, -1.2, .95, (.7, .6, .5), coeur), (7.9, -1.1, .98, (1.0, .7, .7), beton2))]
    p += [mousse(*q, mou) for q in ((-5.4, -1.12, .85, 1.7), (-3.2, -1.0, .8, 1.1), (3.1, -1.05, .84, 1.6), (1.6, -1.1, .82, .8), (8.6, -1.05, .8, 1.2), (6.3, -.75, 10.35, 1.0), (-3.1, -.75, 6.5, .9), (-2, 1.1, .8, 1.5))]
    return p
def bloc(pts, casse, b=.07): return [coque("b", pts, bd, biseau=b), coque("c", casse, cod)]
debris = [
    lambda: bloc([(-1.3, -.7, -.9), (.7, -.7, -1), (1.1, .7, -.9), (-1.3, .7, -.9), (-1.3, -.7, .9), (.2, -.7, .95), (.5, .7, .9), (-1.3, .7, .9)], [(.65, -.62, -.92), (1.05, .62, -.82), (.15, -.62, .85), (.45, .62, .82), (1.2, -.2, -.2), (.95, .2, .5)])
             + [fer([(.3, 0, .1), (1.1, 0, .15), (1.6, -.1, .5), (1.75, -.2, 1.05)], rd, .12), fer([(.3, .2, -.5), (1.3, .2, -.55), (1.9, .15, -.9)], rd, .12)],
    lambda: [prof("b", [(-1.5, -.9), (.9, -1.0), (1.5, -.2), (.8, .3), (.9, .95), (-.4, .8), (-1.0, 1.15), (-1.6, .5)], .95, bd, biseau=.09), A.cylindre("bague", (-.35, -.48, 0), .42, .2, bd, rot=(90, 0, 0), cotes=10, biseau=0), A.cylindre("trou", (-.35, -.52, 0), .25, .2, trou, rot=(90, 0, 0), cotes=8, biseau=0)],
    lambda: [roche("b", (0, 0, 0), (1.9, 1.6, 1.5), cod, n=12, biseau=.05, plat=14)],
    lambda: [prof("b", [(-1.0, -.5), (.9, -.6), (1.15, .1), (.8, .55), (-.85, .6), (-1.15, .05)], 1.1, bd, biseau=.1), fer([(-.9, 0, 0), (-1.4, 0, .1), (-1.65, .1, .6), (-1.4, .2, 1.0)], rd, .12), fer([(1.0, 0, 0), (1.65, .1, .05)], rd, .12)],
    lambda: [coque("b", [(-.7, -.6, -.6), (.8, -.5, -.6), (.1, .7, -.6), (-.5, -.4, .3), (.5, -.35, .5), (0, .35, .75)], bd, biseau=.06), fer([(0, 0, .3), (.1, -.1, 1.0), (.5, -.2, 1.35)], rd, .1)],
]
lancer("beton", mur, debris)
