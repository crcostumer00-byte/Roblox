from commun import *
A.vider(); R = random.Random(7)
SABLE = rgb(252, 218, 138); MOUILLE = rgb(216, 164, 94); GRAIN = rgb(184, 128, 66); CLAIR = rgb(255, 240, 188)
def grains(mouille=True, fin=1.0):
    def f(N, c):
        if mouille:   # sable mouille en bas, limite ondulee
            z = N.axes()[2]; w = N.math("MULTIPLY", N.math("SUBTRACT", N.bruit(.55, 2), .5), 2.6)
            c = N.mel(N.seuil(N.math("ADD", z, w), 2.0, .03), MOUILLE, c)
        for ech, s, ton in ((2.6*fin, .15, GRAIN), (1.9*fin, .13, CLAIR), (4.2*fin, .13, GRAIN)):
            v = N.n("TexVoronoi", None, {"Vector": N.pos(), "Scale": ech}); zone = N.seuil(N.bruit(.45*ech/3, 1), .5, .02)
            pt = N.math("MULTIPLY", N.math("SUBTRACT", 1, N.seuil(v.outputs[0], s*1.6, .03)), zone); c = N.mel(pt, c, ton)
        return c
    return f
sable = M("sable", SABLE, motif=grains(), trait=.05, ao=1.0, pinceau=.08, usure=.5, haut=rgb(250, 190, 120), hauteur=(5, 14))
creux = M("creux", rgb(92, 44, 52), trait=.05, pinceau=0, ao=.5)
coq = M("coq", rgb(255, 214, 206), trait=.06, ao=.5, pinceau=0); coq2 = M("coq2", rgb(255, 150, 140), trait=.05, ao=.5, pinceau=0)
etoile = M("etoile", rgb(255, 112, 62), trait=.06, ao=.5, pinceau=0); bois = M("bois", rgb(206, 160, 104), trait=.04); FL = Toile(-7.2, -5.4, 11.9, 13.3); FL.texte(-6.3, 12.58, "砂", .62, A.CREME, 4, .05); drap = M("drap", A.LAQUE, motif=lambda N, c: FL.sur(N, c, dos=False), sol=False, trait=.05, pinceau=0, ao=.4); blanc = M("blanc", A.CREME, trait=.05, pinceau=0, ao=.4)
def pate(o, amp=.13, g=1, coupe=0):
    """Rend la forme molle et irreguliere, comme moulee a la main."""
    if coupe:
        appliquer(o); b = bmesh.new(); b.from_mesh(o.data); bmesh.ops.subdivide_edges(b, edges=[e for e in b.edges if e.calc_length() > coupe], cuts=2, use_grid_fill=True); b.to_mesh(o.data); b.free()
    return bruiter(o, amp, .8, g)
def bloc(c, t, g, fruit=.92, amp=.1, biseau=.16, mat=sable, rot=0):
    o = A.boite("bloc", c, t, mat, rot=(0, rot, 0), biseau=biseau); zb = c[2]-t[2]/2
    return bruiter(deformer(o, lambda v: (c[0]+(v.x-c[0])*(1-(1-fruit)*(v.z-zb)/t[2]), c[1]+(v.y-c[1])*(1-(1-fruit)*(v.z-zb)/t[2]), v.z)), amp, .9, g)
def creneaux(cx, cy, z, r, n, g, t=(.62, .55, .8), ph=0):
    return [bruiter(appliquer(A.boite("cr", (cx+r*math.cos(a), cy+r*math.sin(a), z+t[2]/2-.1), t, sable, rot=(0, 0, math.degrees(a)+90), biseau=.1)), .07, 1.2, g+i) for i in range(n) for a in [2*math.pi*(i+ph)/n]]
def tourelle(cx, r, etages, g, y=0):
    """Tour en pates de seau empilees : chaque etage s'evase vers le bas, avec un bourrelet."""
    z = 0; p = []
    for i, (h, f) in enumerate(etages):
        ra = r*f; o = tour("tour", [(ra*1.0, z), (ra*1.0, z+.12), (ra*.9, z+h-.42), (ra*1.02, z+h-.34), (ra*1.02, z+h-.04), (ra*.94, z+h)], sable, 18, (cx, y, 0)); z += h
        p.append(lisser(bruiter(o, .1, .9, g+i), 38))
    return p, z, ra
def coquille(x, y, z, s, g=0, rot=0):
    p = []; n = 7
    for i in range(n):
        a = math.radians(-66+132*i/(n-1)+rot); L = s*(1.0-.12*abs(i-3)/3)
        d = Vector((math.sin(a), 0, math.cos(a))); m = Vector((x, y, z))+d*L*.52
        o = A.boule("cote", (0, 0, 0), 1, coq if i % 2 == 0 else coq2, (s*.17, s*.17, L*.56), 2); o.rotation_euler = (0, a, 0); o.location = m; p.append(lisser(appliquer(o), 60))
    p.append(A.boite("talon", (x-s*.08*math.sin(math.radians(rot)), y, z-s*.02), (s*.6, s*.24, s*.26), coq2, rot=(0, rot, 0), biseau=.08)); return p
def etoile_mer(x, y, z, r, rot=10, e=.26):
    v = [(x, y-e, z)]; k = 10
    for i in range(k): a = math.radians(rot+i*36); q = r if i % 2 == 0 else r*.45; v.append((x+q*math.sin(a), y-(.02 if i % 2 == 0 else .06), z+q*math.cos(a)))
    v += [(a, y+.15, c) for a, b, c in v[1:]]; f = [(0, 1+i, 1+(i+1) % k) for i in range(k)]+[(1+i, 1+(i+1) % k, 1+k+(i+1) % k, 1+k+i) for i in range(k)]+[tuple(range(1+k, 1+2*k))]
    return [A.maillage("etoile", v, f, etoile)]
def arche(x, z, l, h, y, e, mat, n=8):
    pts = [(x-l/2, z)]+[(x-l/2*math.cos(math.pi*i/n), z+h-l/2+l/2*math.sin(math.pi*i/n)) for i in range(n+1)]+[(x+l/2, z)]
    return A.profil("arche", pts, e, mat, biseau=0, y=y)
def mur():
    p = []
    # talus de sable au pied : gros tas mous
    for x, r, h, y in ((-7.3, 2.0, .9, -.5), (-4.0, 1.7, .8, -.9), (3.6, 1.9, .9, -.8), (7.2, 1.9, 1.05, -.4), (0, 1.6, .35, -1.0), (-5.6, 2, .8, .7), (0, 2.4, .9, .6), (5.5, 2.2, .8, .7)):
        o = A.boule("tas", (x, y, 0), 1, sable, (r, 1.25, h), 3); deformer(o, lambda v: (max(-9, min(9, v.x)), v.y, max(0, v.z))); p.append(lisser(bruiter(o, .1, .9, x, (1, 1, .6)), 50))
    # courtine : mur bas + etage en retrait, donjon central
    p += [pate(bloc((0, 0, 3.6), (14.5, 2.5, 7.2), 3, .96, 0, .25), .16, 3, 3), pate(bloc((0, .1, 7.9), (13.5, 2.0, 2.2), 4, .97, 0, .2), .13, 4, 3), pate(bloc((0, 0, 9.0), (6.2, 2.5, 3.6), 5, .92, 0, .2), .13, 5, 2.4)]
    p.append(bloc((0, -.05, 7.15), (13.6, 2.75, .42), 6, 1, .07, .14)); p.append(bloc((0, -.05, 10.65), (6.3, 2.8, .45), 7, 1, .07, .14))
    for i, x in enumerate((-4.9, -3.85, 3.85, 4.9)): p.append(bloc((x, -.45, 9.25), (.78, .8, .95), 10+i, .85))
    for i, x in enumerate((-2.5, -.85, .85, 2.5)): p.append(bloc((x, 0, 11.35), (1.05, 2.1, 1.15), 20+i, .84, rot=R.uniform(-4, 4)))
    for s in (-1, 1):
        q, z, r = tourelle(s*7.05, 1.93, [(4.6, 1.0), (4.0, .9), (2.6, .8)] if s < 0 else [(4.4, 1.0), (3.7, .9), (2.3, .8)], 30+s*4); p += q
        p += creneaux(s*7.05, 0, z, r*.78, 6, 40+s*8, ph=.25)
        if s < 0:  # drapeau de papier plante sur la tour
            p += [A.cylindre("mat", (s*7.05, 0, z+.75), .07, 1.9, bois, cotes=6, biseau=0)]
            p.append(feuille("drapeau", lambda u, v: Vector((-7.0+u*1.35, -.05+.14*math.sin(u*6), z+1.05+v*.8*(1-.0*u)-.1*u)), 5, 1, .07, drap))
        else:
            p.append(lisser(bruiter(tour("cone", [(r*.55, z-.1), (.05, z+1.55)], sable, 12, (s*7.05, 0, 0)), .06, 1, 3), 50))
        for zz in (2.6, 6.5): p += [arche(s*7.05, zz-.6, .62, 1.35, -1.72 if zz < 4 else -1.55, .3, creux)]
    # porte et fenetres
    p += [arche(0, .1, 3.7, 5.0, -1.3, .45, sable, 10), arche(0, 0, 2.7, 4.35, -1.45, .32, creux, 10)]
    p += [arche(x, 4.1, .75, 1.6, -1.2, .3, creux) for x in (-3.6, 3.6)]+[arche(x, 8.2, .7, 1.5, -1.2, .3, creux) for x in (-1.75, 1.75)]
    p += coquille(0, -1.45, 5.35, 1.35)+etoile_mer(-3.55, -1.32, 1.95, .95, 12)+coquille(3.4, -1.7, .75, .95, rot=24)
    p += etoile_mer(0, -1.3, 9.2, .62, 4, .2)
    # petites empreintes : galets colles en frise
    for i, x in enumerate((-4.7, -3.9, -3.1, -2.3, 2.3, 3.1, 3.9, 4.7)): p.append(lisser(A.boule("galet", (x, -1.27, 6.45), .2, blanc if i % 2 else coq2, (1.1, .6, 1), 2), 60))
    # coulures d'effondrement
    return p
# --- debris
ds = M("ds", SABLE, motif=lambda N, c: facettes(N, grains(False, 1.9)(N, c), MOUILLE, 1.5, .56), ombrage=False, trait=.05, ao=.7, pinceau=.05)
def d_mat(nom, c): return M(nom, c, ombrage=False, trait=.05, ao=.5, pinceau=0)
def motte(t, g, amp=.35, det=2):
    o = A.boule("m", (0, 0, 0), 1, ds, t, det); return bruiter(bruiter(o, amp, .9, g), amp*.4, 2.2, g+3)
def grappe(L, g):
    '''Motte friable : plusieurs boules de sable collees, un cote casse net.'''
    p = []
    for i, (c, t) in enumerate(L): o = A.boule("m", c, 1, ds, t, 2 if i == 0 else 1); p.append(bruiter(o, .2, 1.1, g+i))
    return p
def m_creneau():
    return [bruiter(boite1("a", (0, 0, 0), (2.4, 1.3, 1.0), ds, biseau=.12), .16, .9, 2), bruiter(boite1("b", (-.65, 0, .85), (.85, 1.1, .9), ds, biseau=.1), .1, 1, 5), bruiter(boite1("c", (.75, .05, .6), (.7, 1.0, .5), ds, rot=(0, 24, 0), biseau=.1), .12, 1, 8)]
def m_coquille():
    global coq, coq2; a, b = coq, coq2; coq, coq2 = d_mat("dc", rgb(255, 214, 206)), d_mat("dc2", rgb(255, 150, 140))
    p = [motte((1.15, .75, .9), 12, .3)]; n = 5
    for i in range(n):
        an = math.radians(-56+28*i); o = A.boule("c", (0, 0, 0), 1, coq if i % 2 == 0 else coq2, (.17, .16, .5), 1); o.rotation_euler = (0, an, 0); o.location = (.45*math.sin(an), -.72, -.2+.45*math.cos(an)); p.append(appliquer(o))
    coq, coq2 = a, b; return p
def m_tour():
    o = tour("t", [(.75, -1.1), (1.05, -.9), (.98, .5), (1.12, .62), (1.12, .85), (.8, 1.0)], ds, 10); return [bruiter(deformer(o, lambda v: (v.x+(.5 if v.z < -.5 and v.x < 0 else 0), v.y, v.z+(.45*v.x if v.z < 0 else 0))), .14, 1, 6)]+[bruiter(boite1("c", (.6*math.cos(a), .6*math.sin(a), 1.2), (.5, .45, .6), ds, rot=(0, 0, math.degrees(a)), biseau=0), .06, 1, i) for i, a in enumerate((.3, 2.4, 4.2))]
def m_plaque(): return grappe([((0, 0, 0), (1.5, .5, .95)), ((-1.1, -.1, .55), (.5, .42, .45)), ((1.05, 0, -.5), (.6, .42, .4)), ((.6, -.35, .3), (.4, .3, .35))], 21)
terminer("sable", mur, [lambda: grappe([((0, 0, 0), (1.05, .85, .8)), ((.85, -.15, -.3), (.5, .5, .42)), ((-.75, -.2, .4), (.48, .45, .45)), ((.35, .1, .72), (.42, .4, .32))], 4), m_creneau, m_coquille, m_tour, m_plaque], contour=.12, lisse=38)
