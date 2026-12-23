"""Entree VIP : LionA (gueule ouverte), LionB (gueule fermee), PanneauVIP."""
from commun import *
def m_pelage(N, c):
    """bronze dore : ombre rousse dessous, lumiere pale dessus, bords ondules doux."""
    n = normale(N); r = N.math("ADD", N.math("ADD", N.math("MULTIPLY", n[2], .75), N.math("MULTIPLY", n[1], -.35)), N.math("MULTIPLY", N.math("SUBTRACT", N.bruit(2.0, 2), .5), .22))
    c = N.mel(N.math("SUBTRACT", 1.0, N.seuil(r, -.12, .05)), c, rgb(206, 116, 52)); return N.mel(N.math("MULTIPLY", N.seuil(r, .52, .05), .8), c, rgb(255, 206, 112))
def boucle(l, c, r, n, sens=1, dep=0, h=.45, seg=9):
    """boucle de criniere : escargot en relief oriente selon n."""
    n = V(n).normalized(); u = V((0,0,1)).cross(n); u = u.normalized() if u.length > .1 else V((1,0,0)); w = n.cross(u); P = []
    for i in range(seg): t = i/(seg-1); a = dep+sens*2*pi*1.35*t; q = r*(1-.88*t); P.append(V(c)+u*(q*.72*cos(a))+w*(q*.72*sin(a))+n*(r*h*t))
    l.tuyau(P, lambda t: r*(.40-.18*t), 5, haut=tuple(n))
def lion(nom, ouvert, s):
    dore = mat("dore", rgb(238, 158, 62), ombre=rgb(158, 74, 44), trait=.035, ao=.9, pinceau=0, bas=rgb(196, 84, 60), hauteur=(1, 5), motif=m_pelage)
    P = Lot(mat("pierre", A.PIERRE_CHAUDE, motif=m_pierre, usure=.6, trait=.04), .07); L = Lot(laque("socle", LAQUE_F, axe="x"), .05); G, GF = Lot(or_()), Lot(or_("orfin", trait=0)); C = Lot(mat("criniere", rgb(62, 54, 134), trait=.02, ao=.35, haut=rgb(128, 84, 176), hauteur=(2, 7), pinceau=0, motif=m_laque(rgb(120, 110, 206)))); R = Lot(laque("rouge")); Y = Lot(mat("oeil", rgb(255, 232, 150), trait=0, ombrage=False)); E = Lot(mat("encre", EN, trait=0, ombrage=False, pinceau=0)); D = Lot(mat("dent", A.CREME, trait=.02, ao=.2)); BO = Lot(mat("bouche", rgb(150, 26, 44), trait=0, ao=.5))
    TR = Lot(mat('truffe', rgb(120, 52, 58), trait=.02, ao=.2, usure=.5))
    # piedestal a trois etages
    P.boite((0, .1, .28), (4.4, 5.2, .56), haut=(.97, .97)); L.boite((0, .1, .92), (3.7, 4.5, .74)); P.boite((0, .1, 1.42), (4.1, 4.9, .3)); G.boite((0, .1, .6), (3.95, 4.75, .1)); G.boite((0, .1, 1.25), (3.9, 4.7, .1))
    for a, w, d in (((1,0,0), 3.7, V((0,-2.18,.92))), ((-1,0,0), 3.7, V((0,2.38,.92))), ((0,1,0), 4.5, V((1.88,.1,.92))), ((0,-1,0), 4.5, V((-1.88,.1,.92)))): b = (a, (0,0,1)); [nuage(GF, d+V(a)*(q*w*.24), 1.05, .42, base=b, sens=q, n=8, cotes=3) for q in (-1, 1)]; fleur(GF, d, .27, .1, 6, b)
    Z = 1.57; m = dore; o = []; tu = lambda pts, r, n=9: (lambda l: (l.tuyau(pts, r, 10, n=n), l.objet("t"))[1])(Lot(m)); b = lambda c, r, t=(1,1,1): o.append(A.boule("b", c, r, m, t, 2))
    # corps
    o.append(tu([(0, 1.35, Z+.8), (0, .75, Z+1.6), (0, .1, Z+2.4), (0, -.35, Z+3.1)], [1.0, 1.08, 1.1, .9])); b((0, -.5, Z+2.05), .98, (1.02, .95, 1.1)); b((0, -.3, Z+2.9), .85)
    for q in (-1, 1):
        b((q*.92, .95, Z+.85), .95, (.72, 1.12, 1.0)); b((q*1.02, .2, Z+.42), .5, (.8, 1.5, .8)); b((q*1.1, -.42, Z+.22), .42, (1, 1.35, .62))
        for k in (-1, 0, 1): b((q*1.1+k*.22, -.86, Z+.2), .17, (1, 1.3, 1))
        haut = q == s; e = (q*.98, -1.55, Z+.98) if haut else (q*.80, -1.15, Z+.25)
        o.append(tu([(q*.70, -.55, Z+2.35), (q*.88, -.95, Z+1.7), (q*.86, -1.05 if not haut else -1.2, Z+1.15), e], [.52, .42, .35, .36])); b((e[0], e[1]-.24, e[2]-.02), .43, (1, 1.2, .62))
        for k in (-1, 0, 1): b((e[0]+k*.24, e[1]-.64, e[2]-.05), .18, (1, 1.3, 1)); D.pointe((e[0]+k*.24, e[1]-.80, e[2]-.02), (e[0]+k*.25, e[1]-1.02, e[2]-.2), .08, 5, plie=(0, -.02, .06), n=3); D.pointe((q*1.1+k*.22, -1.0, Z+.2), (q*1.1+k*.23, -1.22, Z+.04), .08, 5, plie=(0, -.02, .06), n=3)
    # boule brodee sous la patte
    c = (s*1.0, -1.75, Z+.42); R.boule(c, .46, cotes=14, rangs=8)
    for k in range(3): a = k*pi/3; GF.tuyau([V(c)+V((cos(a)*cos(t), sin(a)*cos(t), sin(t)))*.47 for t in [2*pi*i/16 for i in range(16)]], .035, 4, ferme=True, haut=(-sin(a), cos(a), 0))
    GF.tuyau([V(c)+V((cos(t), sin(t), 0))*.47 for t in [2*pi*i/16 for i in range(16)]], .035, 4, ferme=True)
    corps = fusion(o, dore, .10, 3000, 3); o = []
    # tete, un peu tournee vers l'allee
    H = V((0, -.72, Z+3.75)); K = Matrix.Translation(H) @ Matrix.Rotation(math.radians(14*-s), 4, "Z"); n0 = [len(l.v) for l in (G, GF, C, R, Y, E, D, BO, TR)]; j = -.42 if ouvert else -.12
    b((0, .05, .1), 1.12, (1.05, .95, .92)); b((0, -.72, .02), .72, (1.18, .95, .62)); 
    for q in (-1, 1): b((q*.42, -1.15, -.05), .42, (1.05, .85, .82)); b((q*.72, -.55, -.12), .48); b((q*.45, -.72, .48), .36, (1.3, .9, .7))
    b((0, -1.18, .22), .36, (1.25, .9, .75)); o.append(tu([(0, -.2, .62), (0, -.8, .52), (0, -1.2, .3)], [.42, .30, .26], 6))
    b((0, -.72, -.50+j), .56, (1.22, 1.05, .42)); b((0, -.1, -.45+j*.5), .7, (1.1, .9, .7)); b((0, -1.1, -.48+j), .36, (1.2, .8, .5))
    tete = fusion(o, dore, .075, 3200, 3)
    if ouvert:
        BO.boule((0, -.62, -.42), .62, (1.05, .95, .55), 12, 6); BO.tuyau([(0, -.4, -.66), (0, -.95, -.66), (0, -1.32, -.60)], [.3, .28, .12], 8, n=6, plat=1, haut=(0,0,1))
        for q in (-1, 1):
            D.pointe((q*.46, -1.26, -.28), (q*.50, -1.30, -.72), .14, 6, plie=(0, -.05, 0), n=3); D.pointe((q*.42, -1.18, -.78), (q*.42, -1.26, -.42), .11, 6, n=3)
            for y in (-.95, -.68): D.pointe((q*.66, y, -.36), (q*.66, y, -.58), .1, 5, n=2)
        for x in (-.22, 0, .22): D.boite((x, -1.42, -.36), (.19, .12, .18), haut=(1, 1)); D.boite((x, -1.36, -.72), (.16, .1, .15))
    else:
        E.tuyau([(q*x, y, z) for q, x, y, z in ((-1,.86,-.72,-.42), (-1,.62,-1.24,-.30), (-1,.3,-1.52,-.38), (1,0,-1.50,-.28), (1,.3,-1.52,-.38), (1,.62,-1.24,-.30), (1,.86,-.72,-.42))], [.02, .055, .06, .06, .06, .055, .02], 6, n=22)
        for q in (-1, 1): D.pointe((q*.50, -1.36, -.52), (q*.52, -1.46, -.12), .11, 6, plie=(q*.04, -.05, 0), n=3)
    for q in (-1, 1):
        E.boule((q*.47, -1.08, .33), .285, (1.2, .75, .92), 12, 6); Y.boule((q*.47, -1.13, .32), .25, (1.15, .75, .9), 12, 7); E.boule((q*.42, -1.295, .31), .12, (.85, .5, 1.3), 8, 5); E.boule((q*.17, -1.60, .14), .085, (1.3, .6, .8), 7, 4)
    TR.boule((0, -1.50, .22), .27, (1.25, .5, .62), 10, 6)
    for q in (-1, 1):
        # sourcils-flammes et moustaches roulees
        G.tuyau([(q*.08, -1.42, .34), (q*.42, -1.40, .57), (q*.82, -1.10, .74), (q*1.12, -.72, 1.22)], [.13, .21, .18, .03], 7, n=9); G.tuyau([(q*.45, -1.18, .88), (q*.72, -.98, 1.05), (q*.82, -.8, 1.38)], [.14, .13, .02], 6, n=6); G.tuyau([(q*.3, -1.0, .84), (q*.42, -.85, 1.12), (q*.4, -.7, 1.4)], [.13, .11, .02], 6, n=6)
        boucle(G, (q*.80, -1.02, -.02), .27, (q*.8, -1, .1), q, pi/2, seg=9)
        # oreilles
        C.tuyau([(q*.85, -.1, .85), (q*1.28, -.15, 1.05), (q*1.62, -.2, .92)], [.30, .26, .03], 8, n=7, plat=.55); R.tuyau([(q*.98, -.24, .90), (q*1.25, -.28, 1.0), (q*1.48, -.27, .93)], [.14, .15, .02], 6, n=5, plat=.5)
        # barbe
        for x, z, h in ((.22, -.62+j, .62), (.55, -.52+j, .55)): C.tuyau([(q*x, -.98+x*.35, z), (q*(x+.05), -1.05+x*.3, z-h*.55), (q*(x+.16), -.95+x*.3, z-h)], [.17, .15, .02], 6, n=6)
    # criniere : rangs de boucles autour de la face, de la nuque et du dos
    k = 0
    for ry, n, r, x0, zz in ((-.28, 11, .37, 1.12, 1.06), (.28, 11, .43, 1.22, 1.12), (.82, 9, .42, 1.0, .98)):
        for i in range(n):
            a = -.32*pi+(1.64*pi)*i/(n-1); v = V((cos(a)*x0, ry, sin(a)*zz+.08)); boucle(C, v, r, (cos(a), .35*(ry > 0)-.12, sin(a)), 1 if cos(a) > 0 else -1, k*.9); k += 1
    boucle(C, (0, 1.12, .35), .5, (0, 1, .15)); boucle(C, (-.5, 1.08, -.1), .38, (-.3, 1, 0), -1); boucle(C, (.5, 1.08, -.1), .38, (.3, 1, 0))
    G.tuyau([(0, -.72, .84), (0, -.5, 1.28), (0, -.1, 1.72)], [.19, .19, .03], 7, n=6)    # houppe
    for l, i in zip((G, GF, C, R, Y, E, D, BO, TR), n0): l.transforme(K, i)
    tete.data.transform(K)
    # dos de criniere, touffes des pattes
    for x, y, z, r, n in ((-.55, .62, 3.0, .42, (-.6, .8, .4)), (.55, .62, 3.0, .42, (.6, .8, .4)), (0, .95, 2.6, .44, (0, 1, .5)), (-.92, -.05, 2.75, .40, (-1, .1, .3)), (.92, -.05, 2.75, .40, (1, .1, .3)), (-1.18, .85, 1.35, .42, (-1, .1, .4)), (1.18, .85, 1.35, .42, (1, .1, .4)), (-1.12, 1.25, .72, .34, (-1, .3, 0)), (1.12, 1.25, .72, .34, (1, .3, 0))): boucle(C, (x, y, Z+z), r, n, 1 if x >= 0 else -1, z)
    for q in (-1, 1):
        for t in (0, 1): C.tuyau([(q*(.98+.12*t), -.78+t*.22, Z+1.5-.35*t), (q*(1.22+.1*t), -.5+t*.2, Z+1.6-.35*t), (q*(1.3+.1*t), -.15+t*.2, Z+1.95-.4*t)], [.16, .13, .02], 6, n=6)
    for x, y, z, r in ((0, 1.52, 2.05, .46), (-.52, 1.32, 2.25, .38), (.52, 1.32, 2.25, .38), (0, 1.95, 1.4, .42), (-.62, 1.62, 1.6, .36), (.62, 1.62, 1.6, .36)): boucle(C, (x, y, Z+z), r, (x*.8, 1, .35), 1 if x >= 0 else -1, z*2)
    # queue en flammes
    for x, y, h, dx, r in ((0, 1.75, 3.9, 0, .42), (-.42, 1.8, 3.0, -.75, .33), (.42, 1.8, 3.0, .75, .33), (-.3, 2.0, 2.0, -.95, .26), (.3, 2.0, 2.0, .95, .26)):
        C.tuyau([(x*.5, y-.2, Z+.6), (x+dx*.35, y+.22, Z+.35+h*.35), (x+dx*.95, y+.12, Z+.35+h*.68), (x+dx*.72, y-.12, Z+.35+h)], [r*.7, r*1.05, r*.8, .03], 8, n=10, plat=.75)
    boucle(C, (0, 2.12, Z+1.2), .46, (0, 1, .1)); 
    # collier, grelot, pompons
    q = [(1.02*cos(t), -.42+.98*sin(t), Z+2.72+.32*sin(t)) for t in [2*pi*i/20 for i in range(20)]]; R.tuyau(q, .15, 7, ferme=True); GF.tuyau([V(p)+V((0,0,.14)) for p in q], .05, 4, ferme=True)
    G.boule((0, -1.55, Z+2.18), .30, cotes=12, rangs=8); E.boite((0, -1.82, Z+2.05), (.3, .08, .06)); [pompon(R, GF, (d*.55, -1.36, Z+2.38), .62, .16, 8) for d in (-1, 1)]
    ob = objets(P, L, G, GF, C, R, Y, E, D, BO, TR, sc=(GF, Y, E))+[corps, tete]
    produire(nom, ob, contour=.05, vues={"": dict(cible=(0, 0, 3.6), distance=16.5, azimut=20*s, hauteur=6, perso=(s*5, 1, 0)), "_dos": dict(cible=(0, 0, 3.6), distance=16.5, azimut=150*s, hauteur=10, perso=False)} if ouvert else {"": dict(cible=(0, 0, 3.6), distance=16.5, azimut=20*s, hauteur=6, perso=(s*5, 1, 0))})
def panneau():
    L, N, G, GF = Lot(laque(axe="x"), .05), Lot(nuit(axe="x"), .05), Lot(or_()), Lot(or_("orfin", trait=0)); li = Lot(laque("lien", trait=0)); H = 3.2
    X = lambda w, h: [(-w, .35), (-w*.93, 0), (-w*.45, .02), (-w*.2, -.18), (0, -.3), (w*.2, -.18), (w*.45, .02), (w*.93, 0), (w, .35), (w*.955, h*.5), (w, h-.3), (w*.93, h), (-w*.93, h), (-w, h-.3), (-w*.955, h*.5)]
    zz = 1.2; b = lambda y: ((0, y, zz), (1,0,0), (0,0,1)); L.plaque(X(4.1, 3.9), .55, b(0)); N.plaque([(x*.90, .24+z*.88) for x, z in X(4.1, 3.9)], .72, b(0))
    for y, k in ((-.40, 1), (.40, -1)): G.tuyau([(x*.90, y, zz+.24+z*.88) for x, z in X(4.1, 3.9)], .085, 5, ferme=True, haut=(0, 1, 0)); 
    # lettres VIP taillees, pleins et delies
    y = -.42; e = .26; B = b(y); z0 = 1.42
    def pl(p): G.plaque([(x, z+z0-0) for x, z in p], e, B, bombe=.09)
    pl([(-2.95,1.95), (-1.85,1.95), (-1.95,1.80), (-1.45,.62), (-.98,1.78), (-1.15,1.95), (-.42,1.95), (-.58,1.78), (-1.40,-.08), (-1.72,-.08), (-2.72,1.78)])
    pl([(-.12,1.95), (.92,1.95), (.92,1.80), (.68,1.72), (.68,.18), (.92,.08), (.92,-.06), (-.12,-.06), (-.12,.08), (.12,.18), (.12,1.72), (-.12,1.80)])
    pl([(1.22,1.95), (2.0,1.95), (2.0,-.06), (1.22,-.06), (1.22,.08), (1.44,.18), (1.44,1.72), (1.22,1.80)]); ar = [(1.9+.98*cos(a), 1.33+.60*sin(a)) for a in [pi/2-pi*i/12 for i in range(13)]]; ai = [(1.95+.42*cos(a), 1.34+.30*sin(a)) for a in [pi/2-pi*i/12 for i in range(13)]]
    n0 = len(G.v); v = [V((x, y-e/2-.05*(t), z+z0+zz)) for t, p in ((1, ar), (1, ai)) for x, z in p]+[V((x, y+e/2, z+z0+zz)) for p in (ar, ai) for x, z in p]; n = 13; f = []
    for i in range(n-1): f += [(i, i+1, n+i+1, n+i), (i, 2*n+i, 2*n+i+1, i+1), (n+i, n+i+1, 3*n+i+1, 3*n+i)]
    f += [(0, n, 3*n, 2*n), (n-1, 3*n-1, 4*n-1, 2*n-1)]; G.ajoute(v, f+[(2*n+i, 3*n+i, 3*n+i+1, 2*n+i+1) for i in range(n-1)])
    ka = [kanji("特別", 1.18, .2, G.m, (0, -.43, zz+.70), gras=.035, res=2, sc=False)]; [nuage(GF, (s*2.3, -.42, zz+.62), 1.2, .5, sens=s, n=11, cotes=4) for s in (-1, 1)]
    ka.append(kanji("特別", 1.5, .2, G.m, (0, .43, zz+1.9), gras=.035, res=2, sc=False, base=((-1,0,0), (0,0,1)))); [nuage(GF, (s*2.3, .42, zz+1.8), 1.5, .7, base=((-1,0,0), (0,0,1)), sens=-s, n=11, cotes=4) for s in (-1, 1)]
    # petit toit galbe, fleche-flamme, ferrures d'angle
    zt = lambda x: zz+3.95+.42*abs(x/4.7)**2.6; xs = [4.7*(i/8-1) for i in range(17)]
    N.lofte([[(x, -.75, zt(x)), (x, .75, zt(x)), (x, .62, zt(x)+.24), (x, .2, zt(x)+.52), (x, -.2, zt(x)+.52), (x, -.62, zt(x)+.24)] for x in xs]); L.lofte([[(x*.93, -.5, zt(x)-.22), (x*.93, .5, zt(x)-.22), (x*.93, .5, zt(x)+.02), (x*.93, -.5, zt(x)+.02)] for x in xs])
    for y in (-.77, .77): GF.tuyau([(x, y, zt(x)+.03) for x in xs], .065, 5)
    G.tuyau([(x, 0, zt(x)+.56) for x in xs], .13, 6); 
    for s in (-1, 1): G.tuyau([(s*(4.62+x), 0, zt(4.7)+.55+z) for x, z in ((0, 0), (.3, .12), (.48, .42), (.3, .66), (.12, .5))], [.17, .16, .13, .1, .04], 7, n=10)
    flamme(G, (0, 0, zz+4.35), 1.35, 1.3, .3); fleur(G, (0, -.22, zz+4.85), .4, .14, 6)
    for x in (-3.55, 3.55):
        for z in (.55, 3.45): fleur(G, (x, -.42, zz+z), .27, .1, 5)
    # suspentes et pompons
    for s in (-1, 1):
        corde(li, [(s*3.0, 0, zz+4.3+1.9*i/8) for i in range(9)], .15, .7, 2, 5); G.tuyau([(s*3.0+.22*cos(a), 0, zz+6.3+.22*sin(a)) for a in [2*pi*i/12 for i in range(12)]], .07, 5, ferme=True, haut=(0,1,0)); pompon(li, GF, (s*3.3, -.05, zz-.15), 1.05, .26, 10); li.tuyau([(s*3.3, -.05, zz-.1), (s*3.3, -.05, zz+.3)], .06, 5)
    produire("PanneauVIP", objets(L, N, G, GF, li)+ka, contour=.04, lisse=40, vues={"": dict(cible=(0, 0, 3.9), distance=17, azimut=14, hauteur=3, sol=False, perso=False)})
choix(dict(LionA=lambda: lion("LionA", True, 1), LionB=lambda: lion("LionB", False, -1), PanneauVIP=panneau))
