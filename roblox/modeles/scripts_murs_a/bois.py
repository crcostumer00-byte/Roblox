from commun import *
A.vider(); R = random.Random(13)
B1, B2, B3, B4 = rgb(200, 138, 78), rgb(168, 110, 66), rgb(228, 172, 106), rgb(144, 92, 62); FIL = rgb(92, 44, 42); FER = rgb(62, 50, 74); COEUR = rgb(74, 34, 38)
# --- planches : (centre x, largeur, hauteur, y, inclinaison, teinte, noeuds [(dx, z, r)])
LARG = [2.55, 2.0, 2.9, 2.2, 2.45, 1.85, 2.7, 1.95]; k = 18.1/sum(LARG); LARG = [l*k for l in LARG]
HAUT = [11.9, 12.7, 11.3, 12.9, 12.1, 11.5, 12.6, 11.8]; TEIN = [B1, B3, B2, B1, B4, B3, B1, B2]
NOE = [[(.35, 7.6, .42)], [(-.2, 4.2, .34), (.25, 10.9, .26)], [(-.5, 9.3, .5), (.55, 1.4, .3)], [(.3, 6.4, .46)], [(-.4, 4.9, .4), (.4, 11.1, .28)], [(.1, 8.3, .36)], [(-.45, 6.0, .52), (.6, 9.2, .28)], [(.1, 1.7, .32), (-.2, 11.0, .28)]]
T = Toile(-9.3, 9.3, 0, 13.4)
def fil_du_bois(t, x0, x1, z0, z1, noeuds, r, coul=FIL, pas=.27, vert=True):
    """Lignes de fil qui contournent les noeuds, d'epaisseur variable ; cernes et coeur des noeuds."""
    P = (lambda a, b: (a, b)) if vert else (lambda a, b: (b, a)); g = r.random()*50; n = max(2, int((x1-x0)/pas)); m = int((z1-z0)/.16)
    for i in range(n+1):
        x = x0+(x1-x0)*(i+r.uniform(-.25, .25))/n; pts = []
        for j in range(m+1):
            z = z0+(z1-z0)*j/m; dx = .16*(noise.noise((x*.5+g, z*.28, 0)))+.05*noise.noise((x*2+g, z*.9, 3))
            for a, b, q in noeuds:
                d = x-a; s = 1 if d >= 0 else -1; dx += s*q*1.15*math.exp(-abs(d)/(q*1.5))*math.exp(-((z-b)/(q*1.9))**2)
            pts.append((x+dx, z))
        j = 0
        while j < m:     # le trait se leve de temps en temps
            L = r.randint(8, 34); c = pts[j:j+L]; c = [p for p in c if x0-.05 < p[0] < x1+.05 and all(((p[0]-a)/q)**2+((p[1]-b)/(q*1.25))**2 > .9 for a, b, q in noeuds)]
            w = r.choice((.05, .06, .07, .11))
            if len(c) > 2: h = len(c)//2; t.ligne([P(*p) for p in c[:h+1]], coul, .02, w); t.ligne([P(*p) for p in c[h:]], coul, w, .02)
            j += L+r.randint(1, 7)
    for a, b, q in noeuds:
        for f, w in ((1.0, .07), (.68, .05)): pts = [P(a+q*f*math.cos(u*math.pi/14), b+q*f*1.25*math.sin(u*math.pi/14)*(1+.06*math.sin(u*.9+a))) for u in range(29)]; t.ligne(pts, coul, w)
        pts = [P(a+q*.38*math.cos(u*math.pi/10), b+q*.5*math.sin(u*math.pi/10)) for u in range(20)]; t.poly(pts, COEUR)
x = -9.05; PL = []
for i, l in enumerate(LARG):
    PL.append((x+l/2, l)); r = random.Random(i+3); cx = x+l/2
    if r.random() < .9:     # bandes plus claires / plus sombres peintes
        for _ in range(3): bx = r.uniform(x+.2, x+l-.5); z = r.uniform(.5, 9); w = r.uniform(.2, .45); T.poly([(bx, z), (bx+w*.5, z-.7), (bx+w, z+.2), (bx+w*.9, z+3), (bx+w*.4, z+3.9), (bx+.05, z+2.8)], A.assombrir(TEIN[i], r.choice((.84, 1.16)), (1, .97, .95)))
    fil_du_bois(T, x+.1, x+l-.1, 0, 13.3, [(cx+a, b, q) for a, b, q in NOE[i]], r); x += l
mats = {c: M(f"p{j}", c, motif=lambda N, k: T.sur(N, k), trait=.055, ao=.8, usure=.65, pinceau=.14) for j, c in enumerate((B1, B2, B3, B4))}
H = Toile(-9.6, 9.6, 0, 13.4); TR = [(2.75, 1.45, -.8), (9.0, 1.35, .7)]
for z, h, a in TR: fil_du_bois(H, z-h/2+.1, z+h/2-.1, -9.2, 9.2, [(z+.15, 4.3 if z < 5 else -4.6, .36)], random.Random(int(z)), pas=.24, vert=False)
trav = M("trav", rgb(136, 84, 58), motif=lambda N, c: H.sur(N, c), trait=.055, ao=.9, usure=.75); fer = M("fer", FER, trait=.04, ao=.3, usure=.9, pinceau=0, sol=False); bout = M("bout", rgb(222, 158, 98), trait=.05, ao=.5, usure=.4)
def planche(cx, l, h, y, inc, mat, g, ep=.86):
    r = random.Random(g); n = 9; zs = [h*i/n for i in range(n+1)]; L = [(cx-l/2+.05+r.uniform(-.0, .11), z) for z in zs]; D = [(cx+l/2-.05-r.uniform(-.0, .11), z) for z in zs]
    # sommet : coupe de travers avec fente ou pointe cassee
    a = r.uniform(-.25, .25); L[-1] = (L[-1][0], h-.3+a); D[-1] = (D[-1][0], h-.3-a); f = cx+r.uniform(-.2, .2)*l; p = r.uniform(.7, 1.7)
    haut = [(cx-l*.3, h-.05+a*.6), (f-.13, h-.02), (f-.02, h-p), (f+.10, h-.12), (cx+l*.33, h-.1-a*.6)] if g % 3 else [(cx-l*.34, h-.45), (cx-l*.2, h+.05), (cx-.05*l, h-.5), (cx+.12*l, h-.02), (cx+.3*l, h-.55)]
    e = A.profil("planche", L[::-1][::-1]+haut+D[::-1], ep, mat, biseau=.07, y=y); 
    for m in e.modifiers: m.segments = 1
    appliquer(e); M_ = Matrix.Translation((cx, 0, 0)) @ Matrix.Rotation(math.radians(inc), 4, 'Y') @ Matrix.Translation((-cx, 0, 0)); e.data.transform(M_)
    for v in e.data.vertices: v.co.z = max(0, v.co.z); v.co.x = max(-9, min(9, v.co.x)); v.co.y += .05*math.sin(v.co.z*.6+g)
    return e
def clou(x, z, y, r=.2):
    o = tour("clou", [(r*1.0, 0), (r*1.05, .06), (r*.75, .15), (r*.3, .18)], fer, 8); o.data.transform(Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(90), 4, 'X')); return lisser(o, 50)
def poutre(z, h, a, y, ep):
    n = 12; r = random.Random(int(z*7)); xs = [-8.95+17.9*i/n for i in range(n+1)]
    pts = [(x, z-h/2+r.uniform(-.05, .07)) for x in xs]+[(9.0, z-.1), (8.85, z+.15)]+[(x, z+h/2+r.uniform(-.07, .05)) for x in reversed(xs)]+[(-8.8, z+.2), (-9.0, z-.12)]
    o = A.profil("trav", pts, ep, trav, biseau=.09, y=y); appliquer(o); o.data.transform(Matrix.Translation((0, 0, z)) @ Matrix.Rotation(math.radians(a), 4, 'Y') @ Matrix.Translation((0, 0, -z))); return o
def mur():
    p = [planche(cx, l, HAUT[i], [.0, .1, -.06, .08, -.02, .1, -.04, .06][i], [.2, -.5, .4, -.3, .6, -.4, .2, -.3][i], mats[TEIN[i]], i+1) for i, (cx, l) in enumerate(PL)]
    p.append(A.boite("fond", (0, .15, 5.4), (17.6, .3, 10.6), M("fond", rgb(66, 32, 40), trait=0, pinceau=0, sol=False, usure=0), biseau=0))
    for z, h, a in TR:
        p.append(poutre(z, h, a, -.62, .46))
        for i, (cx, l) in enumerate(PL):
            for s in (-1, 1): zz = z-math.tan(math.radians(a))*cx; q = random.Random(i*7+s+int(z)); p.append(clou(cx+s*l*.24+q.uniform(-.1, .1), zz+s*.28+q.uniform(-.08, .08), -.84, .19))
    # planche clouee en biais pour reparer, ferrures aux angles, clou tordu
    o = A.profil("rep", [(-3.4, 5.1), (-3.0, 4.75), (-2.7, 5.0), (3.0, 5.0), (3.3, 5.3), (3.1, 5.6), (3.5, 5.9), (3.2, 6.2), (-2.9, 6.2), (-3.2, 5.9), (-3.0, 5.6)], .34, repar, biseau=.06, y=-.6); appliquer(o); m = Matrix.Translation((3.6, 0, 5.8)) @ Matrix.Rotation(math.radians(-13), 4, 'Y') @ Matrix.Translation((0, 0, -5.6)); o.data.transform(m); p.append(o)
    for a, b in ((-2.5, 5.85), (-2.3, 5.3), (2.4, 5.9), (2.6, 5.35)): v = m @ Vector((a, 0, b)); p.append(clou(v.x, v.z, -.76, .17))
    for z, h, a in TR:
        for s in (-1, 1): zz = z-math.tan(math.radians(a))*s*8.4; p.append(A.boite("fer", (s*8.35, -.6, zz), (.5, .62, h+.22), fer, biseau=.05, rot=(0, a, 0)))
    for a, b, q, i in [(PL[i][0]+d, b, q, i) for i in range(8) for d, b, q in NOE[i] if q > .38]:   # bourrelet des gros noeuds
        o = tour("bour", [(q*1.0, 0), (q*.95, .09), (q*.6, .10), (q*.42, .02)], mats[TEIN[i]], 12); o.data.transform(Matrix.Translation((a, -.36+[.0, .1, -.06, .08, -.02, .1, -.04, .06][i]-.05*math.sin(b*.6), b)) @ Matrix.Rotation(math.radians(90), 4, 'X') @ Matrix.Scale(1.25, 4, (0, 1, 0))); p.append(lisser(o, 50))
    return p
Q = Toile(-9.6, 9.6, 0, 13.4); QM = Toile(-3.7, 3.7, -1, 1)
repar = M("repar", B3, motif=veines(FIL, (.12, 1, 1), 1.6), trait=.055, ao=.6, usure=.7, pinceau=.1)
# --- debris : planches cassees en echardes
def dt(nom, c, noeuds=(), g=1, l=.6):
    t = Toile(-2.2, 2.2, -2.2, 2.2); fil_du_bois(t, -l, l, -2.1, 2.1, noeuds, random.Random(g), pas=.24)
    return M(nom, c, motif=lambda N, k: t.sur(N, k), ombrage=False, trait=.05, ao=.4, pinceau=.12, usure=.6)
clair = M("clair", rgb(240, 186, 122), motif=veines(rgb(170, 96, 60), (1, 1, .1), 2.2), ombrage=False, trait=.05, ao=.3, pinceau=0, usure=.3); dfer = M("dfer", FER, ombrage=False, trait=.03, ao=.2, pinceau=0, usure=.8)
def casse(l, z0, z1, g, mat, dents=.6, ep=.42, bas=True, n=5):
    """Planche aux bouts en echardes ; les pointes sont en bois clair (interieur)."""
    r = random.Random(g); X = lambda i: -l/2+l*i/n
    def bord(z, s): 
        q = []
        for i in range(n): q += [(X(i)+(0 if i == 0 else .03), z-s*r.uniform(.0, .35)*dents), (X(i+.5)+r.uniform(-.05, .05), z+s*r.uniform(.35, 1.3)*dents)]
        return q+[(l/2, z-s*.2*dents)]
    h = bord(z1, 1); b = bord(z0, -1) if bas else [(-l/2, z0), (l/2, z0+.08)]
    def cote(z): return .04*math.sin(z*5+g)
    o = A.profil("p", b+h[::-1], ep, mat, biseau=0); o.data.materials.append(clair)
    for f in o.data.polygons: c = f.center; f.material_index = 1 if abs(f.normal.y) < .5 and abs(f.normal.x) < .995 else 0
    return o
def pose(o, rot=0, dep=(0, 0, 0), ax='Y'): appliquer(o); o.data.transform(Matrix.Translation(dep) @ Matrix.Rotation(math.radians(rot), 4, ax)); return o
def pointe(o): # amincit les bouts : echardes en biseau
    for v in o.data.vertices: v.co.y *= 1-.45*max(0, abs(v.co.z)-.75)
    return o
def e1(): return [pose(pointe(casse(1.25, -1.0, .9, 3, dt("w1", B1, [(.12, -.1, .27)], 2), .62)), 14)]
def e2():
    o = pose(casse(.95, -1.1, 1.1, 8, dt("w2", B3, (), 5, .5), .55, .36), 62); q = pose(casse(.7, -.6, .9, 11, dt("w3", B4, (), 6, .4), .45, .32, n=4), -20, (0, -.34, 0)); c = tour("c", [(.17, 0), (.17, .06), (.06, .14)], dfer, 6); c.data.transform(Matrix.Translation((.02, -.5, .1)) @ Matrix.Rotation(math.radians(90), 4, 'X')); return [o, q, c]
def e3(): return [pose(pointe(casse(.55, -.85, .85, 15, dt("w4", B3, (), 9, .3), .95, .36, n=3)), -38)]
def e4():   # planche fendue en V, encore tenue a la base
    m = dt("w5", B2, [(-.25, -.5, .2)], 12, .6); a = casse(.62, -1.1, 1.1, 17, m, .5, .4, n=3); b = casse(.55, -1.05, .7, 19, m, .5, .4, n=3); return [pose(a, -13, (-.38, 0, 0)), pose(b, 17, (.38, .05, -.05))]
def e5(): # gros bloc de traverse avec clou tordu
    o = casse(1.1, -.55, .65, 23, dt("w6", B4, (), 14, .55), .5, .8); c = [cordon("clou", [(.2, -.3, .1), (.22, -.62, .12), (.3, -.85, .22), (.42, -.98, .42)], .06, dfer, 5), boite1("t", (.45, -1.0, .47), (.26, .1, .24), dfer, rot=(35, 0, 20), biseau=0)]
    return [pose(q, 74 if False else 80) if False else q for q in [pose(o, 0)]+c]
terminer("bois", mur, [e1, e2, e3, e4, e5], contour=.11, lisse=30)
