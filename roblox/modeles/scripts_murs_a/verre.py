from commun import *
A.vider(); R = random.Random(11)
C = dict(ciel=rgb(116, 206, 232), clair=rgb(168, 232, 244), mer=rgb(48, 142, 206), nuit=rgb(52, 84, 172), sol=rgb(255, 178, 66), sol2=rgb(255, 122, 74), rose=rgb(250, 150, 190), neige=rgb(214, 240, 244), mont=rgb(104, 108, 206), vert=rgb(74, 196, 180))
PLOMB = rgb(58, 44, 84); REFLET = rgb(255, 250, 236)
# --- vitrail : soleil couchant, mont, vagues ; chaque piece est une couleur, chaque limite un plomb en relief
T = Toile(-9, 9, 0, 13); LIGNES = []
def piece(pts, c): T.poly(pts, c)
def plomb(pts, r=.12): LIGNES.append((pts, r))
def arc(x, z, r, a0, a1, n=10): return [(x+r*math.cos(math.radians(a0+(a1-a0)*i/n)), z+r*math.sin(math.radians(a0+(a1-a0)*i/n))) for i in range(n+1)]
T.poly([(-9, 0), (9, 0), (9, 13), (-9, 13)], C["ciel"])
SX, SZ, SR = 2.4, 7.2, 2.35
rayons = [(-9, 6.4), (-9, 9.6), (-5.6, 13), (-1.4, 13), (2.6, 13), (6.4, 13), (9, 10.6), (9, 7.6), (9, 5)]
tons = [C["ciel"], C["clair"], C["ciel"], rgb(140, 190, 240), C["clair"], C["ciel"], C["clair"], C["ciel"]]
for a, b, t in zip(rayons, rayons[1:], tons): piece([(SX, SZ), a, b]+([(-9, 13)] if a == (-9, 9.6) else [(9, 13)] if a == (6.4, 13) else []), t)
anneau = lambda r, c: T.rond(SX, SZ, r, c)
anneau(3.35, C["rose"]); anneau(SR, C["sol"]); piece([(SX-SR, SZ)]+arc(SX, SZ, SR, 180, 360)+[(SX+SR, SZ)], C["sol2"])
for p in rayons:
    d = Vector((p[0]-SX, p[1]-SZ)).normalized()
    if p == (-9, 9.6): plomb([(SX+d.x*3.35, SZ+d.y*3.35), (-2.55, 8.24)]); plomb([(-5.0, 8.76), p])   # le rayon passe derriere le mont
    elif p not in ((-9, 6.4), (9, 5)): plomb([(SX+d.x*3.35, SZ+d.y*3.35), p])
plomb(arc(SX, SZ, 3.35, -88, 204, 22)); plomb(arc(SX, SZ, SR, 0, 360, 24)); plomb([(SX-SR, SZ), (SX+SR, SZ)], .09)
for a in range(0, 200, 36): plomb([(SX+SR*math.cos(math.radians(a)), SZ+SR*math.sin(math.radians(a))), (SX+3.35*math.cos(math.radians(a)), SZ+3.35*math.sin(math.radians(a)))], .08)
# mont
M1 = [(-9, 4.2), (-6.3, 6.6), (-4.6, 9.3), (-3.3, 9.3), (-1.4, 6.6), (2.2, 4.0)]
piece([(-9, 3)]+M1+[(2.2, 3)], C["mont"]); piece([(-4, 3), (-4.1, 7.2), (-1.8, 7.2), (-1.4, 6.6), (2.2, 4), (2.2, 3)], C["nuit"])
nz = [(-5.85, 7.3), (-5.2, 6.7), (-4.6, 7.4), (-4.0, 6.6), (-3.3, 7.4), (-2.7, 6.8), (-1.9, 7.3)]
piece([(-5.85, 7.3), (-4.6, 9.3), (-3.3, 9.3), (-1.9, 7.3)]+nz[::-1], C["neige"]); plomb(M1, .14); plomb(nz, .1); plomb([(-4.0, 6.6), (-3.9, 4.5)], .1)
# vagues seigaiha en grands arcs
def vague(z, r, dx, c1, c2, c3):
    k = 0
    for i in range(-1, int(18/(2*r))+2):
        x = -9+dx+i*2*r
        T.rond(x, z, r, c1 if k % 2 else c2); T.rond(x, z, r*.62, c3); T.rond(x, z, r*.28, c1); k += 1
        a0, a1 = 0, 180
        for q, l in ((r, .12), (r*.62, .09)):
            pts = [p for p in arc(x, z, q, 0, 180, 12) if -8.7 <= p[0] <= 8.7]
            if len(pts) > 1: plomb(pts, l)
piece([(-9, 0), (9, 0), (9, 4.2), (-9, 4.2)], C["mer"])
vague(3.0, 1.8, 0, C["vert"], C["mer"], C["clair"]); T.poly([(-9, 0), (9, 0), (9, 3.0), (-9, 3.0)], C["mer"]); plomb([(-8.7, 3.0), (8.7, 3.0)], .1)
vague(.75, 1.8, 1.8, C["nuit"], C["mer"], C["clair"])
# --- grands reflets dessines, en biais
Rf = Toile(-9, 9, 0, 13)
def bande(x, l, z0=.3, z1=12.6, a=.8, casse=None):
    k = .62; segs = [(z0, z1)] if not casse else [(z0, casse), (casse+.45, z1)]
    for b, h in segs: Rf.poly([(x+b*k, b), (x+l+b*k, b), (x+l+h*k, h), (x+h*k, h)], REFLET, None); 
bande(-11.6, 1.5, 3.4, 12.7); bande(-9.5, .42, 1.4, 12.7); bande(-1.0, 1.9, .4, 12.7, casse=5.0); bande(1.6, .5, .4, 12.7, casse=8.4); bande(3.6, .22, .4, 9)
ALPHA = .68
def etincelle(t, x, z, r, c=REFLET):
    p = []
    for i in range(8): a = i*math.pi/4; q = r if i % 2 == 0 else r*.2; p.append((x+q*math.cos(a), z+q*math.sin(a)*1.25))
    t.poly(p, c)
Et = Toile(-9, 9, 0, 13)
for x, z, r in ((-6.9, 10.6, 1.0), (-5.9, 9.55, .4), (6.6, 4.3, .8), (7.4, 9.9, .55), (.2, 10.9, .5)): etincelle(Et, x, z, r)
# coins de piece : petit eclat
def motif_vitre(N, c):
    c = T.sur(N, c); b = Rf.sur(N, c); c = N.mel(ALPHA, c, b)
    v = N.seuil(N.bruit(.5, 1, (1, 1, 1)), .55, .02); c = N.mel(N.math("MULTIPLY", v, .18), c, C["clair"]); return Et.sur(N, c)
vitre = M("vitre", C["ciel"], motif=motif_vitre, trait=0, pinceau=0, ao=.35, usure=0, sol=False, ombrage=False)
plb = M("plomb", PLOMB, trait=.03, ao=.2, usure=.7, sol=False, pinceau=0); bois = M("bois", A.BOIS_SOMBRE, motif=veines(rgb(58, 28, 40), (1, 1, .12)), trait=.05, ao=.6); boish = M("boish", A.BOIS_SOMBRE, motif=veines(rgb(58, 28, 40), (.12, 1, 1)), trait=.05, ao=.6)
laiton = M("laiton", A.OR, trait=.04, ao=.5, usure=.7)
def haut(x): return 11.75+.75*(1-(x/9)**2)          # cadre bombe en haut
def barre(pts, r, y):
    """Plomb : ruban a section en toit, colle sur la vitre (leger)."""
    v = []; n = len(pts); f = []
    for i, (x, z) in enumerate(pts):
        a = Vector(pts[max(0, i-1)]); b = Vector(pts[min(n-1, i+1)]); t = (b-a).normalized(); s = Vector((-t.y, t.x))*r
        v += [(x+s.x, y*.6, z+s.y), (x+s.x*.55, y*1.75, z+s.y*.55), (x-s.x*.55, y*1.75, z-s.y*.55), (x-s.x, y*.6, z-s.y)]
    for i in range(n-1): f += [(4*i+j, 4*i+j+1, 4*i+j+5, 4*i+j+4) for j in range(3)]+[(4*i+3, 4*i, 4*i+4, 4*i+7)]
    f += [(0, 1, 2, 3), (4*n-1, 4*n-2, 4*n-3, 4*n-4)]
    return A.maillage("plomb", v, f, plb)
def coupe(pts):  # garde le plomb dans le cadre
    r = []
    for i, p in enumerate(pts):
        x = max(-8.6, min(8.6, p[0])); r.append((x, max(.45, min(haut(x)-.1, p[1]))))
    return r
def mur():
    xs = [-8.7+17.4*i/12 for i in range(13)]
    p = [A.profil("vitre", [(-8.7, .3), (8.7, .3)]+[(x, haut(x)) for x in reversed(xs)], .22, vitre, biseau=0)]
    for l, r in LIGNES:
        l = coupe(l)
        for y in (-.11, .11): p.append(barre(l, r, y))
    p += [A.boite("m", (s*8.72, 0, 5.95), (.56, .6, 11.9), bois, biseau=.08) for s in (-1, 1)]+[A.boite("b", (0, 0, .25), (18, .62, .5), boish, biseau=.08)]
    X = [-9+18*i/12 for i in range(13)]
    p.append(A.profil("h", [(x, haut(x)-.25) for x in X]+[(x, haut(x)+.32) for x in reversed(X)], .62, boish, biseau=.08))
    for sx in (-1, 1):      # equerres et boutons de laiton
        p += [A.profil("eq", [(sx*8.95, .05), (sx*7.5, .05), (sx*7.5, .32), (sx*8.45, .55), (sx*8.62, 1.6), (sx*8.95, 1.6)], .74, laiton, biseau=.04), A.profil("eq", [(sx*8.95, 12.0), (sx*8.95, 10.6), (sx*8.62, 10.6), (sx*8.45, 11.55), (sx*7.5, 11.85), (sx*7.5, 12.2)], .74, laiton, biseau=.04)]
    p.append(A.cylindre("bouton", (0, 0, 12.55), .42, .72, laiton, rot=(90, 0, 0), cotes=14, biseau=.05))
    return p
# --- debris : eclats pointus tailles en biseau
def dv(nom, c, c2, refl):
    t = Toile(-2, 2, -2, 2)
    for x, l in refl: t.poly([(x-2*.6, -2), (x+l-2*.6, -2), (x+l+2*.6, 2), (x+2*.6, 2)], REFLET)
    return M(nom, c, motif=lambda N, k: t.sur(N, facettes(N, k, c2, 1.9, .5, len(nom))), ombrage=False, trait=.05, pinceau=0, ao=.3, usure=.8)
v1, v2, v3 = dv("v1", C["ciel"], C["clair"], [(-.5, .4), (.15, .12)]), dv("v22", C["clair"], rgb(140, 196, 240), [(.1, .35)]), dv("v333", C["sol"], rgb(255, 206, 110), [(-.3, .3), (.2, .1)])
v4 = dv("v4444", C["mer"], C["ciel"], [(-.2, .35), (.35, .12)]); dpl = M("dpl", PLOMB, ombrage=False, trait=.03, pinceau=0, ao=.2, usure=.7)
def eclat(pts, mat, e=.24, cx=0, cz=0, k=.72, y=0):
    """Eclat a bord biseaute : face avant et arriere plus petites que la tranche."""
    n = len(pts); f1 = [(cx+(x-cx)*k, y-e/2, cz+(z-cz)*k) for x, z in pts]; f2 = [(a, y+e/2, c) for a, _, c in f1]; m = [(x, y, z) for x, z in pts]; v = f1+m+f2
    fc = [tuple(range(n)), tuple(range(2*n, 3*n))]+[(j*n+i, j*n+(i+1) % n, (j+1)*n+(i+1) % n, (j+1)*n+i) for j in (0, 1) for i in range(n)]
    return A.maillage("eclat", v, fc, mat)
E1 = [(-.75, -1.1), (.1, -1.55), (.8, -.6), (.5, .3), (.15, 1.75), (-.35, .5)]
E2 = [(-1.5, -.5), (-.4, -.75), (.5, -.45), (1.65, -.7), (.7, .25), (.35, .95), (-.3, .3), (-1.0, .45)]
E3 = [(-.35, -1.75), (.25, -.9), (.35, .2), (.05, 1.7), (-.3, .3)]
def e4():
    a = [(-1.2, -.6), (.0, -.95), (.0, .75), (-.55, 1.2)]; b = [(.0, -.95), (1.0, -1.35), (.75, -.2), (1.25, .5), (.0, .75)]
    return [eclat(a, v3, cx=-.4, cz=.1, k=.85), eclat(b, v4, cx=.55, cz=-.2, k=.85), A.boite("pl", (0, 0, -.1), (.2, .42, 2.0), dpl, biseau=0)]
def e5(): return [eclat([(-.9, -.9), (.5, -1.1), (.95, .1), (.1, 1.05), (-.6, .4)], v2, e=.3), eclat([(.2, -.9), (1.35, -.5), (.75, .1), (1.15, 1.25), (.3, .5)], v1, cx=.7, cz=0, y=.22)]
terminer("verre", mur, [lambda: [eclat(E1, v1)], lambda: [eclat(E2, v2, cx=0, cz=-.1, k=.68)], lambda: [eclat(E3, v4, k=.6)], e4, e5], contour=.1, lisse=20)
