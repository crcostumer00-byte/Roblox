"""Dragon : long dragon des nuees, original. Corps balaye en vagues, ecailles peintes, tete tournee vers la salle."""
from commun import *
def dragon():
    CO = rgb(34, 116, 128); vi = rgb(86, 58, 150)
    def ecaille(N, c):
        s, a = attr(N, "u"), attr(N, "v"); LG = 118.0; NA = 9.0
        p, q = N.math("MULTIPLY", s, LG), N.math("MULTIPLY", a, NA); d1, d2 = N.math("ADD", p, N.math("MULTIPLY", q, .5)), N.math("SUBTRACT", p, N.math("MULTIPLY", q, .5))
        f1, f2 = N.math("FRACT", d1), N.math("FRACT", d2); trait = N.math("MAXIMUM", lignes(N, d1, 1.0, .12, .03), lignes(N, d2, 1.0, .12, .03))
        # pointe claire de chaque ecaille
        g1, g2 = N.math("FRACT", N.math("ADD", d1, .5)), N.math("FRACT", N.math("ADD", d2, .5)); clair = N.math("MULTIPLY", N.seuil(g1, .52, .04), N.seuil(g2, .52, .04)); c = N.mel(N.math("MULTIPLY", N.seuil(a, .42, .10), .75), c, vi); c = N.mel(N.math("MULTIPLY", clair, .55), c, rgb(104, 206, 178)); c = N.mel(N.math("MULTIPLY", trait, .85), c, rgb(22, 40, 78))
        # ventre dore a plaques
        v = N.seuil(a, .70, .008); vt = N.mel(lignes(N, N.math("MULTIPLY", s, LG*.62), 1.0, .14, .03), rgb(246, 190, 92), rgb(150, 74, 40)); c = N.mel(v, c, vt); return N.mel(N.math("MULTIPLY", N.seuil(a, .672, .006), N.math("SUBTRACT", 1.0, v)), c, rgb(110, 48, 44))
    B = Lot(mat("ecailles", CO, trait=0, ao=1.1, pinceau=0, motif=ecaille)); peau = mat("peau", CO, trait=.03, ao=.9, pinceau=0, motif=lambda N, c: N.mel(N.seuil(N.n("TexVoronoi", 0, {"Vector": N.pos(), "Scale": 2.6}, feature="F1"), .30, .03), rgb(72, 172, 160), c), bas=None)
    F = Lot(mat("flammes", rgb(214, 54, 44), trait=.025, ao=.5, pinceau=0, motif=lambda N, c: N.mel(N.seuil(attr(N, "u"), .52, .12), c, rgb(255, 158, 62)))); G, GF = Lot(or_()), Lot(or_("orfin", trait=0)); Y = Lot(mat("oeil", rgb(255, 226, 96), trait=0, ombrage=False)); E = Lot(mat("encre", EN, trait=0, ombrage=False, pinceau=0)); D = Lot(mat("dent", A.CREME, trait=.02, ao=.2)); BO = Lot(mat("bouche", rgb(158, 28, 48), trait=0, ao=.5)); lu = Lot(G.m)
    pts = [(-13.4, 1.2, 6.6), (-12.2, 2.6, 4.6), (-10.2, 2.9, 2.6), (-8.0, .9, 1.7), (-6.3, -1.9, 2.8), (-4.7, -2.7, 5.2), (-2.7, -.8, 7.2), (-.6, 2.2, 6.4), (1.0, 3.2, 3.9), (2.9, 1.8, 1.9), (4.9, -1.0, 1.9), (6.3, -2.6, 4.0), (7.4, -1.4, 6.4), (9.2, .9, 7.3), (11.0, .9, 6.5), (11.7, -1.0, 5.6), (11.5, -2.7, 5.3)]
    NS = 104; P = lisse_pts(pts, NS); R = reperes(P, (0, 0, 1)); L = [0]
    for a, b in zip(P, P[1:]): L.append(L[-1]+(b-a).length)
    T = L[-1]; ray = lambda t: interp([.10, .34, .58, .80, .96, 1.06, 1.12, 1.15, 1.15, 1.12, 1.06, 1.0, .94, .90, .90, .92], t); C = 12; an, us, vs = [], [], []
    for i, (p, (t, h, b)) in enumerate(zip(P, R)):
        r = ray(L[i]/T); ring = []
        for q in range(C): a = 2*pi*(q+.5)/C; ring.append(p+h*(r*cos(a)*(1.06 if cos(a) > 0 else .94))+b*(r*.92*sin(a))); us.append(L[i]/T); vs.append(min(a, 2*pi-a)/pi)
        an.append(ring)
    n = C; v = [p for a in an for p in a]; f = [(i*n+q, i*n+(q+1) % n, (i+1)*n+(q+1) % n, (i+1)*n+q) for i in range(NS-1) for q in range(n)]+[tuple(reversed(range(n))), tuple(range((NS-1)*n, NS*n))]; B.ajoute(v, f, us, vs)
    def au(t):   # point, tangente, haut, cote, rayon a l'abscisse t
        x = t*T; i = next((k for k in range(1, NS) if L[k] >= x), NS-1); k = (x-L[i-1])/(L[i]-L[i-1]); p = P[i-1].lerp(P[i], k); return (p, *[(R[i-1][j].lerp(R[i][j], k)).normalized() for j in range(3)], ray(t))
    # crete de flammes, couchee vers la queue
    m = 58
    for i in range(m):
        t = .035+.93*i/(m-1); p, tg, h, b, r = au(t); s = r*(1.0 if i % 2 else .78)*1.05+.12; a = p+h*(r*.92); F.tuyau([a+tg*(.42*s), a+h*(.62*s)-tg*(.18*s), a+h*(1.02*s)-tg*(.72*s)], [.40*s, .27*s, .02], 4, haut=tuple(tg), plat=.34)
    # bout de queue en panache
    p, tg, h, b, r = au(0.0)
    for k, (dh, db, lg) in enumerate(((0, 0, 2.5), (.9, .1, 1.9), (-.9, -.1, 1.9), (.35, .8, 1.7), (-.35, -.8, 1.7), (1.5, 0, 1.2), (-1.5, 0, 1.2))): d = (-tg+h*dh*.6+b*db*.6).normalized(); F.tuyau([p+tg*.5, p+d*(lg*.4)+h*(.22*dh), p+d*(lg*.75)+h*.12, p+d*lg+h*(.35+.1*dh)], [.12, .30, .22, .02], 6, n=7, plat=.6)
    # pattes griffues
    ob = []
    def patte(t, s, av, bout, tient=False):
        p, tg, h, b, r = au(t); q = p+b*(s*r*.75)-h*(r*.2); av, bout = V(av), V(bout); l = Lot(peau); l.tuyau([p+b*(s*r*.35), q, q+av, q+bout], [.62, .62, .36, .27], 9, n=10); w = q+bout; d = (bout-av).normalized(); o = [l.objet("p"), A.boule("b", tuple(w), .40, peau, (1, 1, .9), 2)]; cote = d.cross(V((0, 0, 1))); cote = cote.normalized() if cote.length > .2 else V((1, 0, 0)); up = cote.cross(d).normalized()
        for k in (-1, 0, 1):
            e = w+d*.42+cote*(k*.40)+up*(-.05); g = Lot(peau); g.tuyau([w, w+d*.30+cote*(k*.30)+up*.16, e+d*.12], [.24, .20, .15], 7, n=5); o.append(g.objet("g")); G.pointe(e+d*.08, e+d*.55-up*.42+cote*(k*.05), .15, 5, plie=d*.12+up*.10, n=4)
        G.pointe(w-d*.1-up*.2, w-d*.35-up*.62, .12, 5, plie=-d*.1, n=3); ob.append(fusion(o, peau, .10, 850, 2))
        for k in range(4): a = .35+.55*k/3; x = q+av*min(1, a*1.1); F.tuyau([x, x-tg*(.55+.1*k)+h*.18, x-tg*(1.05+.15*k)+h*(.45-.1*k)], [.2, .16, .02], 5, n=5, plat=.55)
        return w, d, up
    w, d, up = patte(.795, -1, (-.7, -1.1, -.9), (-1.5, -1.9, -.2)); perle = w+d*.95+up*.15
    patte(.775, 1, (.9, .8, -.9), (1.5, 1.2, -2.1)); patte(.40, -1, (.9, -1.0, -.8), (1.6, -1.7, -1.7)); patte(.375, 1, (-.7, 1.0, -.9), (-.2, 1.7, -2.0))
    lu.boule(perle, .62, cotes=14, rangs=9)
    for k in range(5): a = 2*pi*k/5+.4; u = V((cos(a), 0, sin(a))); t2 = V((-sin(a), 0, cos(a))); GF.tuyau([perle+u*.60, perle+u*.80+t2*.35, perle+u*1.0+t2*.55, perle+u*1.25+t2*.40], [.10, .15, .10, .01], 5, n=6, plat=.8)
    # tete
    M = Matrix.Translation(V(pts[-1])+V((0, -.35, .12))) @ Matrix.Rotation(math.radians(-24), 4, "Z") @ Matrix.Rotation(math.radians(24), 4, "X") @ Matrix.Scale(1.34, 4); n0 = [len(l.v) for l in (F, G, GF, Y, E, D, BO)]; o = []; b_ = lambda c, r, t=(1,1,1): o.append(A.boule("b", c, r, peau, t, 2)); tu = lambda p, r, n=9, plat=1: (lambda l: (l.tuyau(p, r, 10, n=n, plat=plat), o.append(l.objet("t"))))(Lot(peau))
    b_((0, .1, 0), 1.02, (1.0, 1.15, .86)); tu([(0, -.4, .12), (0, -1.3, .10), (0, -2.2, .06), (0, -2.65, .04)], [.72, .50, .42, .36], plat=1.3); b_((0, -2.6, .08), .42, (1.30, .8, .74))
    for q in (-1, 1): b_((q*.36, -2.70, .30), .20); b_((q*.52, -.72, .55), .42, (.95, 1.25, .7)); b_((q*.80, -.15, -.22), .50, (.8, 1.2, .9)); b_((q*.50, -1.5, .06), .30, (1, 1.6, .8)); tu([(q*.62, -.1, -.45), (q*.50, -1.1, -.86), (q*.34, -2.0, -1.02)], [.36, .27, .24])
    tu([(0, .1, -.55), (0, -1.0, -.98), (0, -2.15, -1.10)], [.60, .34, .30], plat=1.35); b_((0, -2.2, -1.04), .32, (1.3, .9, .75)); tu([(0, -.7, .62), (0, -1.6, .52), (0, -2.4, .56)], [.22, .20, .16]); tete = fusion(o, peau, .075, 4200, 3)
    BO.boule((0, -.75, -.42), .62, (1.05, 1.5, .52), 12, 6); BO.tuyau([(0, -1.9, -.78), (0, -1.0, -.62), (0, -.2, -.4)], [.40, .44, .4], 8, n=5, plat=1.1); F.tuyau([(0, -.8, -.55), (0, -1.6, -.68), (0, -2.35, -.62), (0, -2.85, -.92), (.05, -3.15, -.72)], [.24, .25, .22, .15, .02], 7, n=10, plat=.4 if False else 1.3)
    for q in (-1, 1):
        D.pointe((q*.46, -2.62, -.12), (q*.52, -2.72, -.80), .15, 6, plie=(q*.03, -.08, 0), n=4); D.pointe((q*.40, -2.18, -.92), (q*.46, -2.30, -.30), .13, 6, plie=(0, -.06, 0), n=4)
        for k in range(5): y = -2.25+.36*k; D.pointe((q*(.54+.02*k), y, -.16-.02*k), (q*(.56+.02*k), y-.03, -.46-.02*k), .10, 5, n=2); D.pointe((q*(.42+.03*k), y+.2, -.86+.07*k), (q*(.44+.03*k), y+.17, -.58+.07*k), .085, 5, n=2)
        Y.boule((q*.68, -1.12, .40), .32, (.85, 1.0, .95), 12, 7); E.boule((q*.82, -1.36, .39), .13, (.7, .6, 1.5), 7, 5); E.boule((q*.44, -2.86, .30), .085, (1.1, .5, .6), 6, 4)
        G.tuyau([(q*.30, -1.52, .66), (q*.60, -1.34, .76), (q*.98, -.92, .92), (q*1.35, -.25, 1.30)], [.12, .20, .19, .03], 7, n=9)     # arcade
        # bois dores a deux andouillers
        G.tuyau([(q*.42, -.05, .75), (q*.62, .35, 1.45), (q*.72, 1.05, 1.95), (q*.98, 1.75, 2.15), (q*1.05, 2.35, 2.65)], [.24, .20, .17, .12, .03], 8, n=13); G.tuyau([(q*.66, .55, 1.6), (q*1.0, .45, 2.05), (q*1.12, .55, 2.55)], [.14, .11, .02], 6, n=6); G.tuyau([(q*.82, 1.35, 2.03), (q*1.25, 1.35, 2.2), (q*1.5, 1.6, 2.55)], [.11, .09, .02], 6, n=6)
        F.tuyau([(q*.85, .15, .35), (q*1.35, .25, .55), (q*1.85, .6, .52)], [.26, .28, .02], 7, n=7, plat=.5)      # oreille
        # longues moustaches
        G.tuyau([(q*.52, -2.62, .22), (q*1.15, -3.0, .42), (q*1.85, -2.7, .0), (q*2.35, -1.9, -.65), (q*2.75, -1.4, -.25), (q*3.05, -.9, .45), (q*2.85, -.55, .8)], lambda t: .115*(1-t)**.6+.012, 6, n=22)
        # criniere de flammes
        for j, (y, z, lg, dz) in enumerate(((.35, .65, 2.1, .85), (.45, .25, 2.5, .35), (.40, -.2, 2.4, -.15), (.25, -.6, 2.0, -.6), (.75, .5, 2.7, .65), (.8, -.05, 2.9, .05))): s = q*(.62+.10*(j % 3)); F.tuyau([(s, y-.2, z), (s+q*.45, y+lg*.35, z+dz*.35+.15), (s+q*.55, y+lg*.7, z+dz*.7-.12), (s+q*.95, y+lg, z+dz+.25)], [.26, .31, .20, .02], 6, n=8, plat=.6)
        F.tuyau([(q*.7, -.35, -.62), (q*1.0, .05, -.95), (q*1.1, .65, -1.25)], [.2, .2, .02], 6, n=6, plat=.55)
    for x, y, lg in ((-.24, -2.1, .8), (.24, -2.1, .8), (0, -1.85, 1.15), (0, -2.35, .7)): F.tuyau([(x, y, -1.25), (x*1.4, y+.05, -1.3-lg*.5), (x*1.2, y+.35, -1.3-lg)], [.16, .15, .02], 6, n=6)   # barbiche
    F.tuyau([(0, -.3, .85), (0, .4, 1.35), (0, 1.3, 1.45), (0, 2.0, 1.8)], [.26, .32, .22, .02], 7, n=9, plat=.55)
    for l, i in zip((F, G, GF, Y, E, D, BO), n0): l.transforme(M, i)
    tete.data.transform(M)
    # nuees d'or qui portent le dragon
    for c, l, h, s in (((-8.2, -.9, .75), 2.8, 1.25, 1), ((4.3, -2.3, .85), 3.0, 1.3, -1), ((-1.0, 1.2, 4.7), 2.4, 1.0, 1)): nuage(G, c, l, h, sens=s, n=13, cotes=6, rr=.2)
    ob += [tete]; tout = objets(B, F, G, GF, Y, E, D, BO, sc=(GF, Y, E))+ob; LL = [lu.objet("lu")]
    bpy.context.view_layer.update(); z = min(v.co.z for o in tout for v in o.data.vertices)
    xs = [v.co.x for o in tout for v in o.data.vertices]; ys = [v.co.y for o in tout for v in o.data.vertices]; dx, dy = -(min(xs)+max(xs))/2, -(min(ys)+max(ys))/2
    for o in tout+LL: o.data.transform(Matrix.Scale(.9, 4) @ Matrix.Translation((dx, dy, -z)))
    produire("Dragon", tout, [("", LL, rgb(255, 206, 120))], contour=.05, lisse=60, vues={"": dict(cible=(0, 0, 4.6), distance=34, azimut=6, hauteur=-5, sol=False, perso=(-6, -5, -4)), "_tete": dict(cible=(9.0, -2, 5.2), distance=13, azimut=-28, hauteur=-4, sol=False, perso=False), "_dos": dict(cible=(0, 0, 4.6), distance=34, azimut=150, hauteur=25, sol=False, perso=False)})
choix(dict(Dragon=dragon))
