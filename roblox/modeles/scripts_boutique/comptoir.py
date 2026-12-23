from outils import *
from pieces import ronde, koban, tas
R = random.Random(5)
def pile(L, x, y, z, n, r=.3, e=.11, k=False):
    for j in range(n): (koban if k else ronde)(L, r, e, T3(x+R.gauss(0, .02), y+R.gauss(0, .02), z+e*(j+.5)) @ R3(z=R.uniform(0, 90) if not k else R.uniform(-6, 6)), R.random()*.6, 12)
def balance(c, s=1.0):
    """balance de changeur : colonne laquee, fleau dore, plateaux charges de pieces."""
    F = Lot(); B = Lot(); C = Lot(); t = -9
    B.boite((0, 0, .09), (1.5, .8, .18), b=.05); B.boite((0, 0, .24), (1.1, .56, .14), b=.03); B.tour([(.16, .3), (.10, .42), (.085, 1.2), (.12, 1.3), (.07, 1.42), (.075, 2.35), (.13, 2.42), (.13, 2.5)], 10)
    q = T3(0, -.13, 2.36) @ R3(y=t); F.fil([q @ Vector((x, 0, z)) for x, z in ((-1.35, .12), (-1.2, .0), (-.7, .08), (0, .13), (.7, .08), (1.2, .0), (1.35, .12))], [.03, .05, .06, .085, .06, .05, .03], 6)
    F.tour([(.12, -.06), (.12, .06)], 10, T3(0, -.18, 2.45) @ R3(x=90)); F.fil([(0, -.2, 2.45), (.0, -.2, 2.05)], [.04, .01], 4); F.tour([(.05, 2.5), (.12, 2.56), (.05, 2.66), (.09, 2.76), (.01, 2.92)], 8)
    for sx in (-1, 1):
        p = q @ Vector((sx*1.2, 0, 0)); zz = p.z-1.35
        F.tour([(.12, .0), (.38, .05), (.55, .17), (.58, .19), (.53, .17), (.30, .09)], 14, T3(p.x, p.y, zz))
        for a in range(3): F.fil([p, (p.x+.55*cos(a*2.09+.5), p.y+.55*sin(a*2.09+.5), zz+.18)], .016, 3)
        n = 6 if sx > 0 else 2
        for i in range(n): ronde(C, .24, .08, T3(p.x+.15*cos(i*2.4)*(i > 0), p.y+.15*sin(i*2.4)*(i > 0), zz+.15+.05*i) @ R3(R.uniform(-12, 12), R.uniform(-12, 12), i*31), R.random()*.7, 8)
    return pose([F.objet("fleau", M("or_")), B.objet("socleb", M("laque")), C.objet("pieces", M("or_"))], T3(c) @ Matrix.Scale(s, 4))
def boulier(c, rz=0, rx=0):
    W, D = 2.5, .95; B = Lot(); P = Lot(); T = Lot()
    for s in (-1, 1): B.boite((0, s*D/2, .10), (W+.14, .13, .22), b=.02); B.boite((s*W/2, 0, .10), (.13, D, .20), b=.02)
    B.boite((0, .16, .11), (W, .06, .16)); T.boite((0, 0, .015), (W, D, .03))
    for i in range(9):
        x = -W/2+.25+i*(W-.5)/8; B.fil([(x, -D/2, .12), (x, D/2, .12)], .018, 3); k = R.randint(0, 4)
        for y in [.31]+[-.38+j*.115+(.10 if j >= k else 0) for j in range(4)]: P.tour([(.04, -.05), (.105, 0), (.04, .05)], 6, T3(x, y, .12) @ R3(x=90), R.random(), bas=False, haut=False)
    return pose([B.objet("cadre", M("sombrex")), P.objet("perles", M("laque")), T.objet("fond", M("clairx"))], T3(c) @ R3(rx, 0, rz))
def livre(c, l=1.0, p=1.4, e=.28, rz=0, mat="violet", titre=None, ouvert=False):
    A_ = Lot(); Pg = Lot(); F = Lot(); q = T3(c) @ R3(z=rz)
    if ouvert:
        for s in (-1, 1):
            g = [[(s*x, y, z) for y in (-p/2, p/2)] for x, z in ((0, .06), (.12, .19), (.35, .24), (.7, .20), (l, .09))]; Pg.grille(g, q, envers=s < 0); Pg.grille([[(s*x, y0, z), (s*x, y0, .03)] for x, z in ((0, .06), (.12, .19), (.35, .24), (.7, .20), (l, .09)) for y0 in (-p/2,)], q, envers=s > 0)
            Pg.boite((s*(l+.0), 0, .06), (.02, p, .06), q)
            for i in range(5): x = .2+i*.16; F.boite((s*x, R.uniform(-.05, .05), .245-.05*abs(x-.4)), (.035, p*R.uniform(.45, .75), .015), q)
        A_.boite((0, 0, .015), (2*l+.12, p+.1, .03), q)
        return [A_.objet("couv", M(mat)), Pg.objet("pages", M("creme")), sans_contour(F.objet("ecriture", M("encre")))]
    A_.boite((0, 0, .03), (l, p, .05), q); A_.boite((0, 0, e), (l, p, .05), q); Pg.boite((.02, 0, e/2+.01), (l-.08, p-.08, e-.05), q)
    for i in range(4): F.boite((-l/2+.1, -p/2+.2+i*(p-.4)/3, e/2+.015), (.22, .03, e+.05), q)
    o = [A_.objet("couv", M(mat)), Pg.objet("pages", M("creme")), sans_contour(F.objet("ficelle", M("or_")))]
    if titre: E = Lot(); E.boite((.14, 0, e+.03), (.34, p*.72, .03), q); o += [E.objet("titre", M("creme")), sans_contour(pose([plat(kanji(titre, p*.21, .02, M("encre"), vertical=True, res=1, gras=.004))], q @ T3(.14, 0, e+.055) @ R3(x=-90)))[0]]
    return o
def comptoir():
    neuf(3.5); W, D, H = 12, 3.0, 3.5; L = Lot(); X = Lot(); O = Lot(); Q = Lot(); Fn = Lot()
    X.boite((0, 0, .16), (W-.3, D-.2, .32), b=.05, teinte=.8); X.boite((0, 0, H-.38), (W-.35, D-.25, .18), b=.03, teinte=.6)
    Q.boite((0, -.05, H-.16), (W+.35, D+.35, .30), b=.08)      # plateau laque
    O.boite((0, -D/2-.245, H-.16), (W+.1, .05, .10)); 
    for s in (-1, 1): O.boite((s*(W/2+.19), -.05, H-.16), (.05, D+.1, .10))
    xs = (-5.75, -2.6, 2.6, 5.75)
    for x in xs:
        for y in (-D/2+.15, D/2-.15): L.boite((x*.985, y, H/2-.1), (.42, .42, H-.4), b=.04, teinte=.4)
        for z in (.45, H-.62): O.boite((x*.985, -D/2-.06, z), (.48, .05, .26)); O.tour([(.07, 0), (.04, .05)], 6, T3(x*.985, -D/2-.08, z) @ R3(x=90))
    Fn.boite((0, 0, H/2-.1), (W-.5, D-.55, H-.5))
    for s in (-1, 1):       # panneaux a claire-voie serree
        x0, x1 = s*2.85, s*5.45
        for i in range(9): x = x0+(x1-x0)*i/8; L.boite((x, -D/2+.14, H/2-.1), (.13, .13, H-.7), teinte=R.random()*.5)
        for z in (.95, 2.45): X.boite(((x0+x1)/2, -D/2+.12, z), (2.9, .14, .14), teinte=.5)
        for i in range(6): L.boite((s*(W/2-.12), -D/2+.5+i*.4, H/2-.1), (.12, .13, H-.7), teinte=.3)
        for z in (.95, 2.45): O.boite((s*(W/2-.10), 0, z), (.12, D-.5, .10))
    # panneau central laque : grande piece en relief, vagues dorees
    Q.boite((0, -D/2+.18, H/2-.1), (4.7, .2, H-.72), b=.03); pc = Lot(); ronde(pc, .98, .22, T3(0, -D/2-.02, H/2-.08) @ R3(x=90), 0, 24)
    for s in (-1, 1):
        for i, (cx, cz) in enumerate(((1.35, .62), (1.95, .62), (1.65, .95), (2.1, 1.1))):
            for r in (.30, .19, .09): O.fil([(s*cx+r*cos(a*pi/7), -D/2+.05, cz+r*sin(a*pi/7)) for a in range(8)], .025, 4)
    for z, w in ((.42, 4.5), (H-.62, 4.5)): O.boite((0, -D/2+.06, z), (w, .05, .07))
    pc = pc.objet("ecu", M("or_"))
    o = [L.objet("montants", M("bois")), X.objet("traverses", M("boisx")), Q.objet("laque", M("laque")), Fn.objet("fond", M("noir")), pc]
    for t, x, z in (("両", 0, .64), ("替", 0, -.64), ("金", .64, 0), ("宝", -.64, 0)): o.append(grave(t, .42, .04, M("grav"), (x, -D/2-.14, H/2-.08+z)))
    Z = H-.01
    o += balance((-3.6, -.1, Z), 1.12); o += livre((-1.0, -.15, Z), .85, 1.35, ouvert=True, mat="noir")
    o += livre((1.35, .55, Z), 1.15, 1.6, .34, 80, "violet", None)+livre((1.4, .55, Z+.36), 1.1, 1.5, .30, 96, "rouge")+livre((1.38, .5, Z+.68), 1.0, 1.45, .26, 6, "violet", "大福帳")
    o += boulier((1.45, -1.0, Z), 7)
    C = Lot(); pile(C, 3.35, -1.0, Z, 7); pile(C, 3.95, -1.1, Z, 4); pile(C, 3.65, -.45, Z, 10); pile(C, 4.35, -.55, Z, 5, .42, .1, True); pile(C, -1.95, -1.2, Z, 3); pile(C, -5.4, -1.0, Z, 6); pile(C, -5.45, -.35, Z, 3)
    for x, y in ((3.0, -1.3), (4.6, -1.3), (-2.4, -1.35), (-4.95, -1.25)): ronde(C, .3, .1, T3(x, y, Z+.05) @ R3(z=x*50), .2, 12)
    # pinceaux dans leur pot, pierre a encre
    V = Lot(); V.tour([(.26, 0), (.30, .06), (.27, .55), (.31, .62), (.25, .62), (.22, .3)], 12, T3(-1.0, 1.05, Z)); br = Lot()
    for i, (a, b) in enumerate(((.12, .05), (-.14, .08), (.02, -.12))): br.fil([(-1.0, 1.05, Z+.1), (-1.0+a*1.8, 1.05+b, Z+1.35)], .035, 5); br.tour([(.035, 0), (.08, .10), (.05, .24), (.005, .36)], 6, T3(-1.0+a*1.8, 1.05+b, Z+1.33), 1.0)
    N_ = Lot(); N_.boite((-2.25, -.35, Z+.07), (.6, .85, .14), b=.03); o += [V.objet("pot", M("violet")), br.objet("pinceaux", M("clair")), N_.objet("encrier", M("noir")), C.objet("pieces", M("or_"))]
    # tirelire et lanterne en bout de comptoir
    T = Lot(); T.boite((4.9, .55, Z+.45), (1.3, 1.1, .9), b=.05, teinte=.2); T.boite((4.9, .55, Z+.95), (1.42, 1.22, .14), b=.03, teinte=.8); o.append(T.objet("tirelire", M("boisx"))); U = Lot(); U.boite((4.9, .5, Z+1.03), (.55, .1, .03)); o.append(sans_contour(U.objet("fente", M("encre")))); FF = Lot()
    for s in (-1, 1): FF.boite((4.9+s*.5, .55, Z+.46), (.12, 1.16, .94)); FF.boite((4.9+s*.5, .55, Z+1.03), (.12, 1.26, .03))
    o.append(FF.objet("ferrures", M("fer"))); o.append(grave("銭", .55, .04, M("or_"), (4.9, -.04, Z+.45), res=2))
    f, lu = lanterne((-5.0, .75, Z+.78), .52, 1.05); bb = Lot(); bb.tour([(.45, 0), (.5, .08), (.38, .14), (.3, .2)], 12, T3(-5.0, .75, Z)); f = [x for x in f if "gland" not in x.name]; o += f+[bb.objet("pied", M("noir"))]
    fini("Comptoir", o, {"": dict(cible=(0, 0, 2.6), distance=24, azimut=18, hauteur=16, perso=(-8.6, 0, 0)), "_detail": dict(cible=(1.2, -.5, 3.9), distance=13, azimut=8, hauteur=26, perso=False)}, contour=.04, lisse=40, lueur=lu)
def coffre():
    neuf(3); W, D, H = 4.6, 3.0, 2.3; B = Lot(); F = Lot(); O = Lot(); I = Lot()
    for i in range(4):
        z = .42+i*.53
        for s in (-1, 1): B.boite((0, s*(D/2-.1), z), (W-.05, .2, .51), teinte=R.random(), b=.03); B.boite((s*(W/2-.1), 0, z), (.2, D-.05, .51), teinte=R.random(), b=.03)
    B.boite((0, 0, .2), (W, D, .2), teinte=.6)
    for sx in (-1, 1):
        for sy in (-1, 1):
            F.boite((sx*(W/2-.12), sy*(D/2-.12), H/2+.06), (.42, .42, H+.02), b=.05); F.tour([(.22, 0), (.34, .10), (.30, .26), (.2, .3)], 10, T3(sx*(W/2-.15), sy*(D/2-.15), 0))
            for z in (.45, 1.2, 1.95): O.tour([(.075, 0), (.045, .06)], 6, T3(sx*(W/2-.12), sy*(D/2+.09), z) @ R3(x=-90*sy)); O.tour([(.075, 0), (.045, .06)], 6, T3(sx*(W/2+.09), sy*(D/2-.12), z) @ R3(y=90*sx))
    for s in (-1, 1): F.boite((0, s*(D/2+.0), .32), (W-.2, .14, .26), b=.03); F.boite((0, s*(D/2+.0), H-.05), (W-.2, .16, .22), b=.03); F.boite((s*(W/2), 0, .32), (.14, D-.2, .26), b=.03); F.boite((s*(W/2), 0, H-.05), (.16, D-.2, .22), b=.03)
    # serrure en forme de piece
    ronde(O, .52, .14, T3(0, -D/2-.12, 1.45) @ R3(x=90), 0, 16); O.boite((0, -D/2-.08, 2.05), (.36, .12, .5), b=.03)
    for s in (-1, 1):
        O.fil([(s*(W/2+.12), -.5, 1.5), (s*(W/2+.34), -.42, 1.25), (s*(W/2+.38), 0, 1.12), (s*(W/2+.34), .42, 1.25), (s*(W/2+.12), .5, 1.5)], .075, 6)
        for y in (-.5, .5): O.tour([(.16, 0), (.12, .10)], 8, T3(s*(W/2+.05), y, 1.5) @ R3(y=90*s))
        for k in range(3): x = s*(.95+k*.34); O.fil([(x+.13*cos(a*pi/6)*(1-a/14), -D/2-.02, 1.2+.13*sin(a*pi/6)*(1-a/14)) for a in range(11)], .022, 4)
    # couvercle bombe, ouvert vers l'arriere
    Lb, Lf = Lot(), Lot(); n = 9; rx = D/2; rz = 1.05; pt = lambda t, k=1, h=0: (-D/2-D/2*0+D/2-rx*k*cos(t), rz*k*sin(t))
    q = T3(0, D/2-.05, H+.1) @ R3(x=-68)       # charniere arriere, couvercle vers le ciel
    def arc(x0, x1, k0, k1, m): 
        g = []
        for i in range(n+1): t = pi*i/n; g.append([(x0, -D/2-rx*k1*cos(t), rz*k1*sin(t)), (x1, -D/2-rx*k1*cos(t), rz*k1*sin(t)), (x1, -D/2-rx*k0*cos(t), rz*k0*sin(t)), (x0, -D/2-rx*k0*cos(t), rz*k0*sin(t))])
        m.grille(g, q, ferme=True, envers=True, teinte=R.random()*.5); b = len(m.v)-4*(n+1); m.f += [(b, b+1, b+2, b+3), (b+4*n+3, b+4*n+2, b+4*n+1, b+4*n)]
    arc(-W/2, W/2, .90, 1.0, Lb)
    for x in (-W/2+.16, -W/6, W/6, W/2-.16): arc(x-.17, x+.17, .87, 1.05, Lf)
    for i in range(1, n):
        for x in (-W/2+.16, -W/6, W/6, W/2-.16): t = pi*i/n; O.tour([(.06, 0), (.035, .05)], 5, q @ T3(x, -D/2-rx*1.05*cos(t), rz*1.05*sin(t)) @ R3(x=-(math.degrees(t)-90)))
    for s in (-1, 1):   # joues
        P = [(-D/2-rx*.95*cos(pi*i/n), rz*.95*sin(pi*i/n)) for i in range(n+1)]; v = [(s*(W/2-.05), y, z) for y, z in P]+[(s*(W/2-.22), y, z) for y, z in P]; m = n+1; f = [tuple(range(m)), tuple(range(2*m-1, m-1, -1))]; Lb.met(v, f if s < 0 else [g[::-1] for g in f], q, .3)
        Lf.boite((s*(W/2-.12), -D/2, .02), (.34, D+.12, .16), q, b=.03)
    Lf.boite((0, -D-.0, .02), (W-.2, .16, .2), q, b=.03)
    o = [B.objet("planches", M("boisx")), F.objet("ferrures", M("fer")), Lb.objet("couvercle", M("boisx"), recalc=True), Lf.objet("arceaux", M("fer"), recalc=True)]
    p, c = tas(2.05, 1.32, 1.45, 85, .36, 21, 0, (0, -.05, 2.05), .1); o += p+c
    p, c = tas(1.55, .80, .75, 46, .34, 22, 2, (-.75, -2.05, 0), .1); o += p+c
    E = Lot(); 
    for i, (x, y, z, a, b) in enumerate(((-1.1, -1.62, 2.25, -40, 10), (-.6, -1.75, 1.9, -75, 0), (-1.5, -1.72, 1.75, -80, 20), (.5, -1.62, 2.35, -28, -12), (-1.0, -1.82, 1.2, -78, -15), (1.7, -2.3, .06, 0, 0), (2.4, -1.9, .06, 0, 0), (1.2, -2.7, .06, 0, 0), (2.65, -2.6, .06, 0, 0))): (koban if i % 3 == 0 else ronde)(E, .36, .1, T3(x, y, z) @ R3(-a if a else 0, b, i*41), .2*(i % 3), 12, True)
    o += [E.objet("pieces", M("or_")), O.objet("dorures", M("or_"))]
    o += pose(grand_koban(1.9, "千両", n=24, res=1), T3(.75, .1, 3.45) @ R3(-16, 15, 8))
    # joyaux
    J = Lot(); J2 = Lot()
    for l, x, y, z, r in ((J, -.85, -.55, 3.05, .30), (J2, .1, -.95, 2.85, .24), (J, 1.5, -.75, 2.72, .24), (J2, -1.5, -.2, 2.85, .22), (J, -.2, -2.55, .75, .22)): l.tour([(.02, -r), (r, r*.15), (r*.62, r*.6)], 7, T3(x, y, z) @ R3(R.uniform(-25, 5), R.uniform(-20, 20), 10))
    o += [J.objet("rubis", A.matiere("rubis", A.rgb(214, 40, 84), motif=deuxtons(A.rgb(255, 130, 150), 3, .56), trait=.02, encre=A.ENCRE_CHAUDE, usure=.8)), J2.objet("jade", A.matiere("jade", A.rgb(64, 156, 128), motif=deuxtons(A.rgb(150, 226, 180), 3, .56), trait=.02, encre=A.ENCRE_CHAUDE, usure=.8))]
    pk = Lot()      # collier de perles qui pend
    for i in range(15): t = i/14; x = .6+1.0*t; z = 2.75-1.15*sin(pi*t)*.9 if 0 < t < 1 else 2.75; pk.tour([(.03, -.1), (.1, 0), (.03, .1)], 7, T3(x, -1.72-.05*sin(pi*t), z))
    o.append(pk.objet("perles", M("creme")))
    fini("Coffre", o, dict(cible=(0, -.3, 2.2), distance=14.5, azimut=22, hauteur=20, perso=(-4.8, .5, 0)), contour=.04, lisse=40)
def etagere():
    neuf(9); W, D, H = 7.6, 2.2, 8.6; L = Lot(); X = Lot(); O = Lot(); F = Lot()
    X.boite((0, 0, .2), (W+.5, D+.3, .4), b=.06, teinte=.9); X.boite((0, 0, .5), (W+.2, D+.1, .2), b=.04, teinte=.4)
    F.boite((0, D/2-.08, H/2+.3), (W, .12, H-.2))
    for x in (-W/2+.2, W/2-.2):
        for y in (-D/2+.18, D/2-.2): L.boite((x, y, H/2+.45), (.36, .34, H+.1), b=.04, teinte=.3)
        for z in (.75, 4.4, 8.1): O.boite((x, -D/2+.0, z), (.42, .05, .3))
    # tablettes decalees (chigaidana)
    T = [(-W/2+.3, W/2-.3, 2.35), (-W/2+.3, .7, 4.35), (.1, W/2-.3, 5.05), (-W/2+.3, -.6, 6.5), (-.8, W/2-.3, 7.0)]
    for x0, x1, z in T: X.boite(((x0+x1)/2, -.05, z), (x1-x0, D-.1, .2), b=.03, teinte=R.random()*.5); O.boite(((x0+x1)/2, -D/2-.01, z), (x1-x0-.1, .04, .07))
    for x, z0, z1 in ((.6, 4.35, 5.05), (.2, 4.35, 5.05), (-.7, 6.5, 7.0), (0, .6, 2.35), (1.6, 7.0, 8.5), (-1.7, 4.35, 6.5)): L.boite((x, -.05, (z0+z1)/2), (.2, D-.2, z1-z0), b=.03, teinte=.6)
    for s in (-1, 1):       # tiroirs du bas
        for z in (.98, 1.72):
            for k in (0, 1):
                x = s*(1.0+k*1.72); X.boite((x, -D/2+.08, z), (1.6, .16, .62), b=.03, teinte=.2+.5*R.random()); O.fil([(x+.22*cos(a*pi/6), -D/2-.05-.07*sin(a*pi/6), z+.05-.18*sin(a*pi/6)) for a in range(7)], .03, 5); O.tour([(.13, 0), (.09, .05)], 8, T3(x, -D/2, z+.1) @ R3(x=90))
    # fronton courbe
    pr = lambda x: .42*(abs(x)/(W/2+.8))**2.4; xs = [(-1+i/6)*(W/2+.75) for i in range(13)]
    fr = A.profil("fronton", [(x, H+.35+pr(x)) for x in xs]+[(x, H+.72+pr(x)*1.25) for x in reversed(xs)], D+.7, M("laque"), .05); f2 = A.profil("faite", [(x*1.03, H+.72+pr(x)*1.25) for x in xs]+[(x*1.04, H+.98+pr(x)*1.35) for x in reversed(xs)], D+1.0, M("tuile"), .05)
    ar = [(-1.5, H+.16), (-1.0, H-.02), (-.5, H+.04), (0, H-.16), (.5, H+.04), (1.0, H-.02), (1.5, H+.16), (1.6, H+.40), (-1.6, H+.40)]; X.boite((0, -.05, H+.28), (W+.5, D-.1, .26), b=.04, teinte=.7); O2 = A.profil("cartouche", ar, .2, M("or_"), .03, -D/2-.05)
    for s in (-1, 1): O.fil([(s*(W/2-.1), -D/2, H-.75), (s*(W/2-.55), -D/2, H-.45), (s*(W/2-1.0), -D/2, H+.02)], [.10, .08, .10], 6)
    ronde(O, .30, .1, T3(0, -D/2-.38, H+.52) @ R3(x=90), 0, 16)
    o = [L.objet("montants", M("sombre")), X.objet("tablettes", M("sombrex")), F.objet("fond", A.matiere("fondl", A.rgb(132, 34, 50), motif=deuxtons(A.rgb(150, 46, 54), .5), trait=0, ao=1.3)), fr, f2, O2]
    V = Lot(); Y = -.15; G = Lot(); Ro = Lot(); Cr = Lot(); Bo = Lot()
    # bas : piles de koban sur plateau + jarre
    for x in (-3.0, -2.5, -2.0): pile(G, x, Y-.1, 2.45, (5, 8, 4)[int((x+3)*2)], .42, .12, True)
    for x in (-3.1, -2.65, -2.2): pile(G, x, Y-.75, 2.45, (3, 2, 4)[round((x+3.1)/.45)], .24, .1)
    V.tour([(.35, 0), (.42, .06), (.72, .55), (.74, .85), (.50, 1.15), (.26, 1.30), (.24, 1.50), (.36, 1.62), (.30, 1.62)], 16, T3(-.75, Y, 2.45))
    for z in (.62, .82): G.fil([(-.75+.735*cos(a*pi/8), Y+.735*sin(a*pi/8), 2.45+z) for a in range(17)], .025, 4)
    o += pose(grand_koban(2.1, "大判", n=28, res=1), T3(1.05, -.05, 3.62) @ R3(-10)) ; Bo.boite((1.05, -.1, 2.55), (1.2, .7, .22), b=.04); Bo.boite((1.05, .25, 3.0), (.7, .12, .8))
    V2 = Lot(); V2.tour([(.30, 0), (.52, .25), (.50, .62), (.30, .84), (.22, .95), (.36, 1.22), (.34, 1.46), (.16, 1.62), (.10, 1.82), (.14, 1.86)], 14, T3(2.75, Y, 2.45)); G.objs = None     # gourde doree
    o.append(V2.objet("gourde", M("or_"))); o += corde("cordelette", [(2.75+.26*cos(i*pi/7), Y+.26*sin(i*pi/7), 3.40) for i in range(15)], .08, M("rouge"), pas=.3, brins=2, cotes=4)
    # milieu gauche : rouleaux empiles, eventail ouvert
    for i, (dx, dz) in enumerate(((-.42, 0), (0, 0), (.42, 0), (-.21, .36), (.21, .36), (0, .72))):
        x, z = -2.65+dx, 4.45+.2+dz; Ro.tour([(.19, -.75), (.19, .7)], 10, T3(x, Y, z) @ R3(x=90), 1.0*(i % 2)); Bo.tour([(.09, -.92), (.09, -.7)], 6, T3(x, Y-.02, z) @ R3(x=-90) @ T3(0, 0, 1.5)); Cr.tour([(.205, -.1), (.205, .1)], 10, T3(x, Y-.3, z) @ R3(x=90), bas=False, haut=False)
    E = Lot(); E2 = Lot(); n = 12; c = Vector((-.55, Y+.1, 4.62)); g = []
    for i in range(n+1): a = pi*.93-pi*.86*i/n; d = .05*(-1)**i; g.append([c+Vector((r*cos(a), d*r-.02, r*sin(a))) for r in (.45, .95, 1.45)])
    E.grille(g); ev = E.objet("eventail", A.matiere("evt", A.rgb(214, 60, 52), motif=lambda N, c_: N.mel(N.seuil(N.n("VectorMath", "Value", {0: N.pos(), 1: (-.55, Y+.1, 4.62)}, operation="DISTANCE"), 1.12, .02), c_, A.OR), trait=0, ao=.2)); ev.modifiers.new("s", "SOLIDIFY").thickness = .04; o.append(ev)
    for i in range(0, n+1, 2): a = pi*.93-pi*.86*i/n; E2.fil([c, c+Vector((1.42*cos(a), -.06, 1.42*sin(a)))], .022, 4)
    # milieu droit : coffret a bijoux ouvert, sabre sur presentoir
    Bo.boite((2.1, Y, 5.42), (1.7, 1.1, .5), b=.04); Bo.boite((2.1, Y+.52, 5.95), (1.7, .12, .75), None, (-14, 0, 0), b=.03); jw = Lot(); ju = Lot()
    for i in range(26): x, y = 2.1+R.uniform(-.7, .7), Y+R.uniform(-.42, .38); (ronde(G, .2, .07, T3(x, y, 5.70+R.uniform(0, .12)) @ R3(R.uniform(-30, 30), R.uniform(-30, 30), 0), R.random()*.5, 8, True))
    for i, l in enumerate((jw, ju, jw)): l.tour([(.02, -.2), (.2, .03), (.12, .13)], 7, T3(1.7+i*.42, Y-.25+.1*(i % 2), 5.93) @ R3(-20, 0, 0))
    # haut : daruma, masque-lanterne, vase a fleurs, coffret
    da = Lot(); da.tour([(.42, 0), (.66, .16), (.78, .50), (.74, .86), (.54, 1.18), (.22, 1.34), (.02, 1.36)], 16, T3(-2.45, Y, 6.6)); o.append(da.objet("daruma", M("rouge"))); vf = Lot(); vf.tour([(.05, -.03), (.44, 0), (.47, .06), (.40, .10), (.05, .11)], 14, T3(-2.45, Y-.70, 7.32) @ R3(x=78) @ Matrix.Diagonal((1, .82, 1, 1))); o.append(vf.objet("visage", M("creme"))); tr = Lot()
    for s in (-1, 1): tr.tour([(.02, 0), (.11, .01), (.11, .05), (.02, .06)], 10, T3(-2.45+s*.19, Y-.80, 7.40) @ R3(x=78)); tr.fil([(-2.45+s*.06, Y-.82, 7.58), (-2.45+s*.22, Y-.80, 7.66), (-2.45+s*.40, Y-.74, 7.56)], [.04, .055, .03], 5); tr.fil([(-2.45+s*.03, Y-.86, 7.17), (-2.45+s*.16, Y-.85, 7.20), (-2.45+s*.32, Y-.80, 7.09)], [.03, .04, .015], 5)
    o.append(sans_contour(tr.objet("traits", M("encre"))))
    for s in (-1, 1): G.fil([(-2.45+s*.25+.18*cos(a*.7)*(1-a/9), Y-.76, 6.92+.18*sin(a*.7)*(1-a/9)) for a in range(8)], .025, 4)
    V.tour([(.28, 0), (.34, .05), (.30, .3), (.44, .62), (.30, .90), (.18, 1.0), (.25, 1.1), (.2, 1.1)], 14, T3(.1, Y, 7.1)); br = Lot(); fl = Lot()
    for pts in (((.1, Y, 8.1), (.0, Y-.1, 8.35), (-.35, Y-.15, 8.45), (-.62, Y-.2, 8.3)), ((.1, Y, 8.1), (.3, Y-.1, 8.4), (.75, Y-.2, 8.42), (1.1, Y-.25, 8.2))):
        br.fil(pts, [.04, .04, .03, .015], 5)
        for p in pts[1:]:
            for k in range(3): fl.tour([(.03, -.03), (.13, .02), (.10, .06), (.02, .04)], 5, T3(p[0]+R.uniform(-.14, .14), p[1]-.06*k, p[2]+R.uniform(-.1, .1)) @ R3(70+R.uniform(-30, 30), R.uniform(-30, 30), 0), 0, R.random())
    o += [br.objet("branche", M("sombre")), sans_contour(fl.objet("fleurs", A.matiere("fleur", A.FLEUR_CLAIRE, motif=deuxtons(A.FLEUR, 3, .5), trait=0, ao=.03, ombrage=False)))]
    o += livre((2.65, Y, 7.1), 1.3, 1.2, .3, 0, "violet")+livre((2.7, Y, 7.42), 1.2, 1.15, .28, 8, "rouge"); pile(G, 2.7, Y-.1, 7.72, 4, .26, .1)
    o += [V.objet("vases", A.matiere("porcelaine", A.rgb(92, 74, 164), motif=deuxtons(A.rgb(150, 126, 210), 2.2, .56), trait=.02, usure=.6, ao=.5, encre=A.ENCRE_CHAUDE)), G.objet("ors", M("or_")), O.objet("dorures", M("or_")), Ro.objet("rouleaux", M("creme")), Cr.objet("rubans", M("rouge")), Bo.objet("supports", M("laque")), E2.objet("brins", M("noir")), jw.objet("rubis", A.matiere("rubis", A.rgb(214, 40, 84), trait=0, usure=.8)), ju.objet("jade", A.matiere("jade", A.rgb(64, 156, 128), trait=0, usure=.8))]
    fini("EtagereTresor", o, {"": dict(cible=(0, 0, 4.7), distance=25, azimut=20, hauteur=8, perso=(-6.4, 0, 0)), "_detail": dict(cible=(0, 0, 5.2), distance=14, azimut=-6, hauteur=4, perso=False)}, contour=.04, lisse=40)
if __name__ == "__main__":
    for n, f in (("Comptoir", comptoir), ("Coffre", coffre), ("EtagereTresor", etagere)):
        if voulu(n): f()
