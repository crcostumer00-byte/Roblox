"""Interieur VIP, mobilier d'apparat : Trone, Paravent, PorteArmes."""
from commun import *
import peintures as PT
def trone():
    L, N = Lot(laque(axe="x"), .05), Lot(nuit(axe="x"), .05); Ls, Ns = Lot(laque("laqueS")), Lot(nuit("nuitS")); G, GF = Lot(or_()), Lot(or_("orfin", trait=0, ao=.25)); K = Lot(mat("coussin", rgb(150, 26, 50), trait=.02, ao=.6, motif=lambda N, c: N.mel(N.seuil(N.n("TexVoronoi", 0, {"Vector": N.pos(), "Scale": 1.7}, feature="F1"), .19, .02), OR, c))); V2 = Lot(mat("violet", rgb(104, 58, 150), trait=.02, ao=.6))
    # estrade a deux gradins
    N.boite((0, 0, .22), (9.2, 7.2, .44)); L.boite((0, .1, .62), (8.6, 6.6, .4)); N.boite((0, .2, 1.02), (8.0, 6.0, .4))
    for z, w, d, y in ((.44, 9.05, 7.05, 0), (.82, 8.45, 6.45, .1), (1.22, 7.85, 5.85, .2)): GF.ruban([(-w/2, y-d/2, z), (w/2, y-d/2, z), (w/2, y+d/2, z), (-w/2, y+d/2, z)], .07, .06, ferme=True)
    for q in (-1, 1): [nuage(GF, (q*x, -3.23, .60), 1.5, .38, sens=q, n=9, cotes=4) for x in (1.5, 3.3)]; [ferrure(G, (q*4.45, y, .22), .8, .34, ((0, q, 0), (0,0,1))) for y in (-3, 3)]; [ferrure(G, (q*x, -3.62, .22), .8, .34) for x in (1.4, 4.0)]
    fleur(G, (0, -3.24, .62), .24, .1, 6)
    # assise : tablier decoupe, pieds en volutes
    Z = 1.22; L.boite((0, .2, Z+1.55), (5.6, 3.9, .3)); G.boite((0, .2, Z+1.36), (5.75, 4.05, .1)); N.boite((0, .3, Z+1.05), (5.0, 3.3, .6))
    for s, w, b in ((1, 5.4, ((0,-1.62,0), (1,0,0), (0,0,1))), (1, 3.7, ((2.68,.2,0), (0,1,0), (0,0,1))), (1, 3.7, ((-2.68,.2,0), (0,-1,0), (0,0,1)))): h = w/2; Ls.plaque([(-h, Z+1.3), (h, Z+1.3), (h*.96, Z+.85)]+[(h*.8*cos(pi*i/12), Z+.72+.34*abs(sin(1.5*pi*i/12))) for i in range(13)]+[(-h*.96, Z+.85)], .2, b)
    fleur(G, (0, -1.76, Z+1.08), .36, .14, 6); [nuage(GF, (q*1.35, -1.74, Z+1.06), 1.3, .42, sens=q, n=10, cotes=4) for q in (-1, 1)]; [nuage(GF, (q*2.80, .2, Z+1.05), 1.6, .42, base=((0, q, 0), (0,0,1)), n=9, cotes=4) for q in (-1, 1)]
    for s in (-1, 1):
        for y in (-1.6, 2.0):
            Ls.tuyau([(s*2.6, y, Z+1.45), (s*2.95, y-.18*(1 if y < 0 else -1), Z+1.0), (s*2.7, y, Z+.45), (s*3.05, y-.2*(1 if y < 0 else -1), Z+.14)], [.40, .44, .26, .34], 9, n=10); G.boule((s*3.08, y-.22*(1 if y < 0 else -1), Z+.2), .34, (1,1,.65), 9, 5)
        # accoudoirs en vague terminee par une volute
        P = [(s*2.75, 1.9, Z+3.5), (s*2.95, .9, Z+3.25), (s*2.95, -.3, Z+2.95), (s*3.0, -1.3, Z+3.1), (s*3.02, -1.85, Z+2.75), (s*3.0, -1.7, Z+2.3), (s*3.0, -1.35, Z+2.45)]; Ls.tuyau(P, [.26, .3, .3, .32, .3, .22, .1], 9, n=20); G.tuyau([(x+s*0, y, z+.28) for x, y, z in P[:4]], [.05, .08, .08, .03], 5, n=9)
        for y in (-.7, .35, 1.3): Ls.tour([(.14, Z+1.7), (.2, Z+2.0), (.12, Z+2.35), (.2, Z+2.7), (.14, Z+3.1)], 8, (s*2.9, y, 0)); G.tour([(.17, Z+2.28), (.23, Z+2.35), (.17, Z+2.42)], 8, (s*2.9, y, 0), bouts=False)
        G.boule((s*3.02, -1.55, Z+2.62), .2, (1.7, 1, 1), 8, 5); pompon(K, GF, (s*3.05, -2.0, Z+2.45), 1.0, .24, 10)
    # coussins
    def coussin(q, w, d, h, c, o=None, rx=0):
        e = lambda a, b: max(0, (1-abs(a)**5)*(1-abs(b)**5))**.5; us = [0, .06, .2, .4, .6, .8, .94, 1]; M = Matrix.Translation(c) @ Matrix.Rotation(math.radians(rx), 4, "X"); i, j = len(q.v), len(GF.v)
        for s in (1, -1): A0 = Lot(None); A0.grille(lambda u, v: ((2*u-1)*w*(1-.06*(1-(2*v-1)**2)), (2*v-1)*d*(1-.06*(1-(2*u-1)**2)), s*h*e(2*u-1, 2*v-1)), 7, 7, us=us, vs=us); q.ajoute(A0.v, A0.f if s > 0 else [tuple(reversed(g)) for g in A0.f])
        GF.tuyau([(w*a, d*b, 0) for a, b in ((-1,-1), (0,-.94), (1,-1), (.94,0), (1,1), (0,.94), (-1,1), (-.94,0))], .07, 5, ferme=True)
        for a in (-1, 1):
            for b in (-1, 1): GF.pointe((w*a, d*b, 0), (w*a*1.12, d*b*1.12, -h*.9), .05, 5, n=2, r1=.12)
        q.transforme(M, i); GF.transforme(M, j)
    coussin(K, 2.35, 1.75, .42, (0, .1, Z+2.12)); coussin(V2, 1.7, .85, .38, (0, 1.35, Z+3.0), rx=68)
    # dossier : grand eventail d'or a plis
    f = PT.eventail(); C0 = (0, 2.05, Z+2.35); FA = Lot(mat("eventail", OR, trait=0, ao=.25, ombrage=False, pinceau=0, motif=m_image(f, "xz", (-6.2, C0[2]), (12.4, 6.2)))); R0, R1, A0, A1 = .9, 5.35, math.radians(9), math.radians(171); np_ = 13
    def F(u, v): a = A0+(A1-A0)*u; k = u*np_*2; pli = 1-abs((k % 2)-1); r = R0+(R1-R0)*v; r *= 1+(.035*pli if v > .99 else 0); return (r*cos(a), C0[1]+(.02+.26*v)*(pli-.5)*1.0, C0[2]+r*sin(a))
    FA.grille(F, np_*2, 2, (0, .12, 0), vs=[0, .5, 1])
    for i in range(np_+1):    # brins laques
        a = A0+(A1-A0)*i/np_; u = V((cos(a), 0, sin(a))); t = V((-sin(a), 0, cos(a))); p = V(C0); g = i in (0, np_); q = Ls if not g else N
        w0, w1 = (.09, .13) if not g else (.22, .34); q.lofte([[p+u*r+t*(x*w)+V((0, y, 0)) for x, y in ((-1, -.26-e), (1, -.26-e), (1, .16), (-1, .16))] for r, w, e in (((.25, w0, .05), (1.2, w0, .02), (2.1, w0*.7, .0)) if not g else ((.25, w0, .05), (2.0, w0, .02), (R1+.35, w1, .02)))])
        if not g: Ls.lofte([[p+u*r+t*(x*w)+V((0, y, 0)) for x, y in ((-1, .22), (1, .22), (1, .36), (-1, .36))] for r, w in ((.25, .09), (R1+.12, .06))])
        if not g: G.boule(p+u*(R1+.16), .15, cotes=7, rangs=4)
        else: [fleur(GF, p+u*r+V((0, -.32, 0)), .2, .08, 5) for r in (1.6, 3.0, 4.4)]
    # pivot, couronnement, montants arriere
    G.tour([(1.05, -.2), (1.05, .12), (.8, .28), (.7, .16), (.3, .3)], 18, (0, C0[1]-.25, C0[2]), axe=(0,-1,0)); fleur(G, (0, C0[1]-.55, C0[2]+.02), .5, .16, 6); L.boite((0, 2.35, Z+2.0), (3.0, .5, 2.2)); N.boite((0, 2.58, Z+2.0), (2.4, .1, 1.6)); fleur(G, (0, 2.66, Z+2.0), .6, .14, 8, ((-1,0,0), (0,0,1))); [Ls.tuyau([(s*2.5, 2.2, Z+1.3), (s*2.75, 2.35, Z+3.0), (s*3.3, 2.4, Z+4.5), (s*3.2, 2.4, Z+5.6), (s*3.65, 2.4, Z+6.3)], [.28, .24, .2, .18, .05], 8, n=14) for s in (-1, 1)]
    zc = C0[2]+R1; flamme(G, (0, C0[1]-.1, zc+.05), 1.35, 1.35, .3); fleur(G, (0, C0[1]-.32, zc+.5), .36, .12, 6); [nuage(G, (s*1.15, C0[1]-.1, zc+.08), 1.5, .62, sens=s, n=11, cotes=5) for s in (-1, 1)]
    # dos de l'eventail : barre laquee
    L.boite((0, 2.42, Z+4.1), (6.2, .22, .34)); [fleur(GF, (x, 2.55, Z+4.1), .22, .08, 5, ((-1,0,0), (0,0,1))) for x in (-2.4, 0, 2.4)]
    produire("Trone", objets(L, N, Ls, Ns, G, GF, K, V2, FA), contour=.045, vues={"": dict(cible=(.6, 0, 4.7), distance=22.5, azimut=18, hauteur=9, perso=(7, 0, 0)), "_dos": dict(cible=(0, 0, 4.7), distance=20, azimut=160, hauteur=9, perso=False)})
def paravent():
    f, rv = PT.paravent(), PT.revers(); n, w, H, a = 6, 3.16, 7.6, math.radians(13); X = [w*cos(a)*(i-n/2) for i in range(n+1)]; Y = [(.5*w*sin(a) if i % 2 else -.5*w*sin(a)) for i in range(n+1)]; Lx = X[-1]-X[0]; z0 = .42
    I = Lot(mat("peinture", OR, trait=0, ao=.2, ombrage=False, pinceau=0, motif=m_image(f, "xz", (-Lx/2, z0-.05), (Lx, H)))); I.fixe = True; D = Lot(mat("revers", LAQUE_F, trait=0, ao=.2, ombrage=False, pinceau=0, motif=m_image(rv, "xz", (-Lx/2, z0-.05), (Lx, H)))); D.fixe = True
    L, G, GF = Lot(laque("cadre", rgb(110, 24, 42)), .035), Lot(or_()), Lot(or_("orfin", trait=0, ao=.2))
    for i in range(n):
        p, q = V((X[i], Y[i], 0)), V((X[i+1], Y[i+1], 0)); c = (p+q)/2; t = (q-p).normalized(); g = math.degrees(math.atan2(t.y, t.x)); no = V((t.y, -t.x, 0)); h = w/2-.03
        for l, s in ((I, 1), (D, -1)): v = [c+t*(x*(h-.1))+no*(s*.05)+V((0, 0, z)) for x, z in ((-1, z0), (1, z0), (1, z0+H-.1), (-1, z0+H-.1))]; l.ajoute(v, [(0, 1, 2, 3)] if s > 0 else [(3, 2, 1, 0)])
        for s in (-1, 1): L.boite(c+t*(s*(h-.09))+V((0, 0, z0+H/2-.12)), (.18, .22, H+.5), (0, 0, g)); GF.boite(c+t*(s*(h-.21))+V((0, 0, z0+H/2)), (.07, .16, H-.1), (0, 0, g))
        for z in (z0-.02, z0+H-.03): L.boite(c+V((0, 0, z)), (2*h, .24, .2), (0, 0, g)); GF.boite(c+V((0, 0, z+(.13 if z < 2 else -.13))), (2*h-.3, .16, .07), (0, 0, g))
        # chapeau galbe, ferrures d'angle et de milieu sur les deux faces, pieds
        L.lofte([[c+t*x+no*y+V((0, 0, z0+H+.05+e*(1-(x/h)**2)*.32+dz)) for y, dz, e in ((-.12, 0, 0), (.12, 0, 0), (.1, .12, 1), (-.1, .12, 1))] for x in [h*(k/4-1) for k in range(9)]])
        for s in (-1, 1):
            b = (t*s, V((0,0,1)))
            for k in (-1, 1):
                for z, m in ((z0+.05, 1), (z0+H-.1, -1)): o = c+no*(s*.13)+b[0]*(k*(h-.02))+V((0, 0, z-.06*m)); GF.plaque([(0, 0), (-k*.78, 0), (-k*.62, m*.2), (-k*.34, m*.24), (-k*.24, m*.34), (-k*.2, m*.62), (0, m*.78)], .06, (o, *b), dos=False)
            fleur(GF, c+no*(s*.13)+V((0, 0, z0+H+.15)), .2, .08, 5, b)
        for s in (-1, 1): G.boite(c+t*(s*(h-.09))+V((0, 0, .13)), (.26, .3, .26), (0, 0, g))
    for i in range(1, n):
        for z in (1.4, 4.2, 7.0): G.tour([(.09, -.28), (.09, .28)], 7, (X[i], Y[i]+(.06 if Y[i] > 0 else -.06), z))
    produire("Paravent", objets(I, D, L, G, GF), contour=.045, vues={"": dict(cible=(0, 0, 4.1), distance=25, azimut=10, hauteur=6, perso=(11, 0, 0)), "_dos": dict(cible=(0, 0, 4.1), distance=25, azimut=165, hauteur=8, perso=False)})
def portearmes():
    L, N, G, GF = Lot(laque(axe="x"), .05), Lot(nuit(axe="x"), .05), Lot(or_()), Lot(or_("orfin", trait=0, ao=.2)); Ls = Lot(laque("laqueS")); T = Lot(mat("tresse", rgb(244, 206, 150), trait=0, ao=.2)); li = Lot(laque("lien", trait=0))
    N.boite((0, 0, .2), (7.4, 2.6, .4)); L.boite((0, 0, .56), (6.9, 2.2, .34)); GF.ruban([(-3.42, -1.07, .74), (3.42, -1.07, .74), (3.42, 1.07, .74), (-3.42, 1.07, .74)], .06, .05, ferme=True)
    for q in (-1, 1): nuage(GF, (q*1.7, -1.13, .54), 1.7, .34, sens=q, n=9, cotes=4); [ferrure(G, (q*3.0, s*1.32, .2), .8, .3, ((-s,0,0), (0,0,1))) for s in (-1, 1)]
    fleur(G, (0, -1.13, .56), .2, .1, 6)
    # montants : vagues decoupees qui portent les sabres
    zs = (1.75, 3.05, 4.35)
    for q in (-1, 1):
        base = ((q*2.05, 0, 0), (0, q, 0), (0, 0, 1)); s = lambda y: y*q
        pr = [(.95, .7), (.75, 1.1), (.35, 1.3), (.1, 1.62), (-.5, 1.5), (-.72, 1.62), (-.80, 1.95), (-.62, 1.98), (-.1, 1.95), (.12, 2.3), (.1, 2.85), (-.5, 2.78), (-.72, 2.9), (-.8, 3.23), (-.62, 3.26), (-.1, 3.22), (.12, 3.6), (.1, 4.15), (-.5, 4.08), (-.72, 4.2), (-.8, 4.53), (-.62, 4.56), (-.1, 4.5), (.1, 4.8), (.05, 5.2), (.42, 5.42), (.72, 5.1), (.62, 4.6), (.72, 3.8), (.6, 3.1), (.74, 2.3), (.66, 1.7), (1.0, 1.2), (1.3, .7)]
        L.plaque([(y*q, z) for y, z in pr], .36, base); G.tuyau([(q*2.05, y, z) for y, z in ((.42, 5.4), (.1, 5.75), (-.3, 5.65), (-.32, 5.3), (-.05, 5.25))], [.2, .18, .14, .1, .04], 7, n=10)
        for z in (2.2, 3.5, 4.8): fleur(G, (q*2.25, .36, z), .2, .08, 5, ((0, q, 0), (0,0,1)))
        L.plaque([(-1.0, .7), (1.35, .7), (1.2, .95), (-.85, .95)], .6, base)
    Ls.tuyau([(-2.05, .4, 1.1), (0, .4, 1.3), (2.05, .4, 1.1)], .13, 7, n=7); Ls.tuyau([(-2.05, .42, 5.0), (0, .42, 5.25), (2.05, .42, 5.0)], .13, 7, n=7); fleur(G, (0, .24, 5.24), .38, .14, 6); [nuage(G, (s*.9, .26, 5.2), 1.0, .42, sens=s, n=9, cotes=4) for s in (-1, 1)]
    fo = [("f1", rgb(196, 36, 40), rgb(246, 132, 88)), ("f2", rgb(52, 48, 124), rgb(110, 104, 200)), ("f3", rgb(106, 44, 132), rgb(214, 130, 206))]; S = []
    for k, (z, l) in enumerate(zip(zs, (7.6, 7.0, 6.2))):
        S.append(Lot(mat("fourreau%d" % k, fo[k][1], trait=.02, ao=.3, usure=.3, motif=m_laque(fo[k][2], axe="x")))); f = S[-1]; y = -.42; zz = lambda x: z+.17+.42*((x+.4)/3.8)**2; P = lambda a, b, m: [(a+(b-a)*i/m, y, zz(a+(b-a)*i/m)) for i in range(m+1)]
        x0, xt, x1 = -l/2, -l/2+l*.27, l/2; f.tuyau(P(xt+.1, x1, 10), lambda t: .19*(1-.12*t), 8, plat=.62); G.tuyau(P(x1-.25, x1+.1, 2), [.21, .2, .08], 8, plat=.7); G.tuyau(P(xt+.12, xt+.36, 1), .225, 8, plat=.7); G.tuyau(P(xt+1.3, xt+1.45, 1), .22, 8, plat=.7)
        GF.tour([(.44, -.05), (.46, 0), (.44, .05)], 8, (xt, y, zz(xt)), axe=(1, 0, zz(xt+.1)*10-zz(xt)*10), etoile=.06, dents=4)      # garde
        N2 = N if k != 1 else L; Q = P(x0, xt-.05, 6); Lot.tuyau(Ns := (S.append(Lot(nuit("poignee%d" % k, NUIT if k != 1 else LAQUE_F, trait=0))) or S[-1]), Q, .17, 8, plat=.75); G.tuyau(P(x0-.1, x0+.12, 1), .2, 8, plat=.78); G.tuyau(P(xt-.2, xt-.05, 1), .195, 8, plat=.78)
        nb = 7; d = (xt-x0-.35)/nb
        for i in range(nb):     # tresse en losanges, devant et dessus
            xa, xb = x0+.15+d*i, x0+.15+d*(i+1)
            for u, v in ((-.13, .13), (.13, -.13)): T.tuyau([(xa, y-.115, zz(xa)+u), ((xa+xb)/2, y-.15, zz((xa+xb)/2)), (xb, y-.115, zz(xb)+v)], .032, 4)
        xl = xt+1.38; corde(li, [(xl, y-.12, zz(xl)+.2), (xl-.1, y-.26, zz(xl)-.1), (xl+.15, y-.24, zz(xl)-.45), (xl+.55, y-.24, zz(xl)-.55), (xl+.8, y-.24, zz(xl)-.25), (xl+.5, y-.26, zz(xl)-.05), (xl+.2, y-.26, zz(xl)-.3)] if False else [tuple(p) for p in lisse_pts([(xl, y-.12, zz(xl)+.2), (xl-.08, y-.26, zz(xl)-.1), (xl+.12, y-.24, zz(xl)-.42), (xl+.5, y-.24, zz(xl)-.5), (xl+.75, y-.24, zz(xl)-.25), (xl+.45, y-.27, zz(xl)-.08), (xl+.12, y-.28, zz(xl)-.2)], 14)], .075, .5, 2, 4); pompon(li, GF, (xl-.02, y-.27, zz(xl)-.32), .55, .13, 7)
    produire("PorteArmes", objets(L, N, G, GF, Ls, T, li, *S), contour=.04, vues={"": dict(cible=(0, 0, 3), distance=14.5, azimut=18, hauteur=8, perso=(5.6, 1.5, 0))})
choix(dict(Trone=trone, Paravent=paravent, PorteArmes=portearmes))
