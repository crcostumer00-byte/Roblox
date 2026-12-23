"""Interieur VIP, petites pieces : TapisVIP, TableBasse, Brasero, Bonsai, LustreLanternes."""
from commun import *
import peintures as PT
def tapis():
    W, H = 22, 14; f = PT.tapis(W, H); R = random.Random(2)
    def ourlet(N, c):   # peinture sur le dessus seulement
        z = normale(N)[2]; return N.mel(N.seuil(z, .5), c, m_image(f, "xy", (-W/2, -H/2), (W, H))(N, c))
    T = Lot(mat("tapis", LAQUE_F, motif=ourlet, trait=0, ao=.2, pinceau=0, ombrage=False)); G = Lot(or_("frange", trait=0)); C = Lot(or_("jonc", trait=0))
    ond = lambda x, y: .16+.05*sin(x*.9+y*.5)*max(0, (abs(x)-9)/2)
    T.grille(lambda u, v: ((u-.5)*W, (v-.5)*H, ond((u-.5)*W, 0)), 22, 1, .14)
    for s in (-1, 1):
        C.tuyau([(s*W/2, -H/2+H*i/8, .1) for i in range(9)], .13, 6)
        for i in range(34):
            y = -H/2+.2+(H-.4)*i/33; l = R.uniform(.75, .95); G.plaque([(-.16, 0), (.16, 0), (.2, -l*.8), (.05, -l), (-.16, -l*.85)], .1, ((s*(W/2+.05), y, .07), (0, 1, 0), (-s, R.uniform(-.12, .12), 0)))
    produire("TapisVIP", objets(T, G, C), contour=0, vues={"": dict(cible=(0, 0, 0), distance=30, azimut=15, hauteur=42, perso=(6, 2, 0))})
def table():
    L = Lot(laque(axe="x"), .06); N = Lot(nuit(axe="x"), .07); O = Lot(or_(), .02); ox = Lot(or_("orfin", trait=0))
    # plateau aux bouts releves
    N.lofte([[(x, -2.1*k, 1.62+r), (x, 2.1*k, 1.62+r), (x, 2.1*k, 1.86+r), (x, -2.1*k, 1.86+r)] for x, r, k in [(3.6*t, .30*abs(t)**6, 1-.03*abs(t)**6) for t in [i/8-1 for i in range(17)]]])
    L.boite((0, 0, 1.5), (6.4, 3.6, .26)); O.boite((0, 0, 1.36), (6.55, 3.75, .1))
    for s in (-1, 1): O.tuyau([(-3.5+7*i/12, s*2.12, 1.75+.30*abs(i/6-1)**6) for i in range(13)], .06, 6); O.tuyau([(s*3.62, -2.1+4.2*i/2, 2.05) for i in range(3)], .1, 6)
    # tablier festonne et pieds galbes
    for s in (-1, 1):
        a = [(-3.0, 1.4), (3.0, 1.4), (2.9, .95)]+[(2.6*cos(pi*i/12), .88+.26*abs(sin(3*pi*i/12))) for i in range(13)]+[(-2.9, .95)]; L.plaque(a, .16, ((0, s*1.7, 0), (-s, 0, 0), (0, 0, 1)))
        b = [(-1.5, 1.4), (1.5, 1.4), (1.4, .95), (.8, 1.15), (0, 1.0), (-.8, 1.15), (-1.4, .95)]; L.plaque(b, .16, ((s*3.05, 0, 0), (0, s, 0), (0, 0, 1)))
        nuage(ox, (0, s*1.82, 1.17), 1.0, .3, base=((-s, 0, 0), (0, 0, 1)), cotes=4)
        for t in (-1, 1):
            L.tuyau([(s*3.0, t*1.6, 1.45), (s*3.25, t*1.8, 1.05), (s*3.15, t*1.72, .5), (s*3.35, t*1.9, .12)], [.34, .36, .2, .3], 8, n=8); O.boule((s*3.38, t*1.92, .17), .27, (1, 1, .75), 8, 5); fleur(ox, (s*3.42, t*2.0, 1.12), .24, .06, base=((t*.7*s*-1*-1 if False else -t*.7, s*.7, 0), (0, 0, 1)))
    # plateau a the, theiere, tasses
    z = 1.88; pl = Lot(laque("plat", LAQUE_F, trait=.02)); pl.tour([(1.2, 0), (1.32, .12), (1.36, .2), (1.24, .2), (1.18, .1)], 24, (.1, .1, z)); ox.tour([(1.33, .18), (1.4, .2), (1.36, .25), (1.27, .22)], 24, (.1, .1, z))
    th = Lot(mat("grès", rgb(70, 62, 132), motif=lambda N, c: N.mel(N.seuil(N.math("ADD", N.axes()[2], N.math("MULTIPLY", N.bruit(2.5, 2), .5)), 2.62, .03), c, rgb(126, 92, 176)), trait=.02, usure=.4)); c = (-.25, .2, z+.12)
    th.tour([(.34, 0), (.62, .12), (.74, .38), (.66, .66), (.42, .82), (.3, .84)], 14, c); th.tour([(.38, .82), (.36, .9), (.2, .98)], 14, c); ox.tour([(.05, .95), (.1, 1.02), (.13, 1.1), (.05, 1.18)], 8, c); ox.tour([(.36, .80), (.43, .83), (.36, .88)], 14, c)
    th.tuyau([(c[0]-.62, .2, c[2]+.35), (c[0]-.92, .2, c[2]+.5), (c[0]-1.08, .2, c[2]+.82)], [.17, .11, .08], 8, n=6); ox.tuyau([(c[0]-.42, .2, c[2]+.76), (c[0]-.4, .2, c[2]+1.35), (c[0], .2, c[2]+1.58), (c[0]+.4, .2, c[2]+1.35), (c[0]+.42, .2, c[2]+.76)], .055, 6, n=12)
    tas = Lot(mat("tasse", rgb(232, 186, 132), trait=.02, usure=.4)); the = Lot(mat("the", rgb(150, 156, 62), trait=0, ombrage=False, ao=.05))
    for x, y in ((.75, .5), (.85, -.3), (-2.3, .9), (2.4, 1.0), (-2.1, -1.0), (2.3, -1.1)):
        k = z if abs(x) > 1.2 else z+.12
        if abs(x) > 1.2: ox.tour([(.38, 0), (.42, .05), (.3, .07)], 12, (x, y, k)); k += .06
        tas.tour([(.14, 0), (.16, .06), (.26, .2), (.29, .4), (.25, .4), (.2, .22)], 12, (x, y, k)); ox.tour([(.285, .38), (.31, .4), (.27, .43)], 12, (x, y, k)); the.tour([(.24, .3), (.2, .335)], 12, (x, y, k))
    # assiette de patisseries : boules roses, feuilles
    tas.tour([(.3, 0), (.55, .1), (.62, .16), (.5, .12)], 16, (.1, -1.25, z)); D = Lot(mat("dango", rgb(238, 132, 164), trait=.02)); D2 = Lot(mat("matcha", rgb(140, 164, 84), trait=.02))
    for i in range(3): (D, D2, tas)[i].boule((-.12+.24*i, -1.3+.12*(i % 2), z+.28), .17, cotes=9, rangs=6)
    for i in range(2): (D2, D)[i].boule((.0+.26*i, -1.1, z+.42), .17, cotes=9, rangs=6)
    # coussins
    K = Lot(mat("cous", LAQUE, trait=.02, ao=.6, haut=rgb(236, 92, 80), hauteur=(.1, .8), motif=lambda N, c: N.mel(N.seuil(N.n("TexVoronoi", 0, {"Vector": N.pos(), "Scale": 2.2}, feature="F1"), .17, .02), OR, c))); K2 = Lot(mat("cous2", rgb(98, 52, 140), trait=.02, ao=.6, motif=lambda N, c: N.mel(N.seuil(N.n("TexVoronoi", 0, {"Vector": N.pos(), "Scale": 2.2}, feature="F1"), .17, .02), rgb(255, 184, 206), c)))
    li = Lot(laque("lien", trait=0))
    for i, (x, y, r) in enumerate(((0, -3.75, 4), (0, 3.75, -5), (-5.15, 0, 8), (5.15, 0, -6))):
        q = K if i < 2 else K2; w = 1.45; n0 = len(q.v); no, nl = len(ox.v), len(li.v); e = lambda u, v: (1-abs(u)**5)*(1-abs(v)**5); sup = lambda s: (lambda a, b: ((2*a-1)*w*(1-.07*(1-(2*b-1)**2)), (2*b-1)*w*(1-.07*(1-(2*a-1)**2)), .34+s*(.34*max(0, e(2*a-1, 2*b-1))**.5*(1-.35*max(0, 1-((2*a-1)**2+(2*b-1)**2)*4)))))
        us = [0, .06, .18, .35, .45, .5, .55, .65, .82, .94, 1]; A0 = Lot(None); A0.grille(sup(1), 8, 8, us=us, vs=us); A1 = Lot(None); A1.grille(sup(-1), 8, 8, us=us, vs=us)
        q.ajoute(A0.v, A0.f); q.ajoute(A1.v, [tuple(reversed(g)) for g in A1.f])
        ox.tuyau([(w*a, w*b, .34) for a, b in ((-1,-1), (0,-.93), (1,-1), (.93,0), (1,1), (0,.93), (-1,1), (-.93,0))], .07, 5, ferme=True); fleur(ox, (0, 0, .62), .2, .08, base=((1,0,0), (0,1,0)))
        for a in (-1, 1):
            for b in (-1, 1): ox.pointe((w*a, w*b, .34), (w*a*1.25, w*b*1.25, .08), .06, 5, n=2, r1=.13); li.boule((w*a*1.04, w*b*1.04, .32), .12, cotes=6, rangs=4)
        M = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(math.radians(r), 4, "Z"); q.transforme(M, n0); ox.transforme(M, no); li.transforme(M, nl)
    produire("TableBasse", objets(L, N, O, ox, pl, th, tas, the, D, D2, K, K2, li, sc=(ox, ox)), contour=.035, vues={"": dict(cible=(0, 0, 1), distance=19, azimut=22, hauteur=26, perso=(8, 1, 0))})
def brasero():
    B = Lot(mat("bronze", rgb(96, 62, 78), motif=lambda N, c: m_or(N, c) if False else N.mel(N.seuil(N.bruit(2, 2), .6, .03), c, rgb(116, 84, 110)), usure=.7, trait=.03, bas=A.OCRE_OMBRE, hauteur=(0, 3))); O = Lot(or_()); ox = Lot(or_("orfin", trait=0)); P = Lot(laque("base", LAQUE_F), .06); ch = Lot(mat("charbon", rgb(74, 34, 48), trait=.03))
    hx = 6; P.tour([(2.3, 0), (2.35, .3), (2.1, .42)], 8, phase=pi/8); O.tour([(2.05, .4), (2.15, .46), (2.15, .56), (1.95, .6)], 8, phase=pi/8); P.tour([(1.9, .58), (1.75, .8), (1.6, .84)], 8, phase=pi/8)
    prof = [(.9, 1.9), (1.35, 2.05), (1.75, 2.45), (1.92, 3.0), (1.86, 3.5), (1.7, 3.75), (1.78, 3.95), (2.1, 4.1), (2.16, 4.24), (2.05, 4.3), (1.85, 4.26), (1.6, 3.7), (.6, 3.5)]; B.tour(prof, 24)
    O.tour([(1.72, 3.68), (1.84, 3.72), (1.84, 3.82), (1.72, 3.86)], 24); O.tour([(2.12, 4.1), (2.26, 4.16), (2.26, 4.28), (2.0, 4.34)], 24)
    for k in range(3):   # pattes griffues a masque de nuage
        a = 2*pi*k/3+pi/2+pi; c, s = cos(a), sin(a); q = lambda r, z: (r*c, r*s, z)
        O.tuyau([q(1.55, 2.5), q(1.98, 2.15), q(1.72, 1.55), q(1.5, 1.15), q(1.72, .95)], [.42, .44, .26, .2, .3], 9, n=9)
        for d in (-.55, 0, .55): O.pointe(q(1.68, .98), (1.68*c+.42*cos(a+d), 1.68*s+.42*sin(a+d), .86), .13, 5, plie=(0, 0, .12), n=3)
        for d in (-1, 1): ox.tuyau([(V(q(1.94+.0*t, 2.55))+V((-s, c, 0))*(d*x)+V((0, 0, z))) for t, (x, z) in enumerate(spirale(.42, .1, .32, 1.3, pi, -1, 14))], [.1, .09, .05], 5)
    for k in range(6):   # medaillons
        a = 2*pi*k/6+pi/6*0+pi/6; u = V((-sin(a), cos(a), 0)); n = V((cos(a), sin(a), 0)); fleur(ox, n*1.93+V((0, 0, 3.05)), .36, .1, base=(u, V((0,0,1)))); 
        a += pi/6; u = V((-sin(a), cos(a), 0)); n = V((cos(a), sin(a), 0)); nuage(ox, n*1.93+V((0, 0, 2.95)), .62, .36, base=(u, V((0,0,1))), cotes=4)
    for s in (-1, 1):  # anses
        O.tuyau([(s*1.75, 0, 3.4), (s*2.35, 0, 3.35), (s*2.5, 0, 3.85), (s*2.3, 0, 4.5), (s*2.05, 0, 4.25)], .13, 7, n=10); an = [(s*(2.42), .42*cos(2*pi*i/14), 3.0+.42*sin(2*pi*i/14)) for i in range(14)]; O.tuyau(an, .08, 6, ferme=True, haut=(1, 0, 0))
    R = random.Random(5); br = Lot(None)
    for i in range(38):
        r = 1.45*sqrt((i+.5)/38); a = i*2.4; z = 3.95+.5*(1-r/1.6)+R.uniform(0, .1); (ch if i % 5 not in (0, 2) else br).boite((r*cos(a), r*sin(a), z), (R.uniform(.5, .75), R.uniform(.42, .55), R.uniform(.42, .55)), [R.uniform(0, 90) for _ in range(3)])
    br.m = ch.m; br.tour([(1.66, 3.8), (1.0, 4.05), (.1, 4.2)], 14)
    fl = Lot(ch.m)
    for i, (x, y, h, r, t) in enumerate(((0, 0, 2.5, .62, 0), (.55, -.25, 1.7, .45, 1), (-.6, .1, 1.9, .48, 2), (.1, .6, 1.5, .42, 3), (-.15, -.65, 1.35, .38, 4))):
        fl.tuyau([(x+.22*sin(t+q*4.2)*q, y+.2*cos(t+q*3.8)*q, 4.2+h*q) for q in [j/8 for j in range(9)]], lambda q, r=r: r*(sin(pi*min(1, q*1.05)**.62)**.9)*.98+.03, 8)
    produire("Brasero", objets(B, O, ox, P, ch), [("", [fl.objet("f")], rgb(255, 176, 66)), ("Braise", [br.objet("b")], A.LUEUR_ROUGE)], contour=.05, vues={"": dict(cible=(0, 0, 3.1), distance=17, azimut=20, hauteur=14, perso=(4.8, 1, 0))})
def bonsai():
    R = random.Random(11)
    P = Lot(laque("socle", rgb(108, 34, 48), axe="x"), .05); O = Lot(or_()); ox = Lot(or_("orfin", trait=0))
    P.boite((0, 0, .95), (4.6, 3.0, .22)); O.boite((0, 0, .8), (4.35, 2.75, .1)); P.boite((0, 0, .66), (4.3, 2.7, .2))
    for s in (-1, 1):
        for t in (-1, 1): P.tuyau([(s*1.95, t*1.15, .75), (s*2.2, t*1.32, .5), (s*2.0, t*1.2, .25), (s*2.3, t*1.42, .08)], [.22, .22, .14, .19], 7, n=7)
        nuage(ox, (0, s*1.38, .62), 1.2, .3, base=((-s, 0, 0), (0, 0, 1)), cotes=4)
    pot = Lot(mat("pot", rgb(52, 78, 140), trait=.03, usure=.5, motif=lambda N, c: N.mel(N.seuil(N.math("ADD", N.axes()[2], N.math("MULTIPLY", N.bruit(1.8, 2), .9)), 2.05, .03), c, rgb(116, 110, 190)))); sq = lambda a: 1/((abs(cos(a))**5+abs(sin(a))**5)**.2)
    F = lambda a, r, z: (r*sq(a), z); pr = [(1.0, 1.05), (1.12, 1.25), (1.32, 1.7), (1.38, 2.0), (1.55, 2.08), (1.55, 2.25), (1.36, 2.27), (1.3, 2.1)]; k0 = 0; pot.tour(pr, 32, forme=F)
    O.tour([(1.36, 1.93), (1.46, 1.97), (1.42, 2.06), (1.3, 2.06)], 32, forme=F)
    for l, x in ((pot, 1.35), (O, 1.35)): pass
    n1 = len(O.v)-32*4; O.transforme(lambda p: (p.x*1.32, p.y*.9, p.z), n1); pot.transforme(lambda p: (p.x*1.32, p.y*.9, p.z)); 
    for s in (-1, 1): ox.tuyau([(x, s*1.27*.98-s*.0, z) for x, z in [(-.9, 1.62), (-.4, 1.5), (0, 1.66), (.4, 1.5), (.9, 1.62)]], .06, 5, n=12); fleur(ox, (0, s*1.22, 1.62), .26, .12, base=((-s, 0, 0), (0, 0, 1)))
    M = Lot(mat("mousse", A.MOUSSE, trait=0, motif=lambda N, c: N.mel(N.seuil(N.bruit(3, 2), .52, .02), c, rgb(146, 150, 74)))); M.boule((0, 0, 2.05), 1, (1.65, 1.1, .42), 16, 7); M.boule((.9, -.3, 2.2), .5, (1, .8, .5), 10, 5)
    ro = Lot(mat("roche", A.PIERRE_CHAUDE, motif=m_pierre, usure=.4)); ro.boule((-1.15, -.45, 2.4), .42, (1, .8, 1.1), 7, 4, rot=(0, 15, 20)); ro.boule((-.75, -.65, 2.3), .26, (1, .9, .8), 6, 4)
    ecorce = lambda N, c: N.mel(lignes(N, N.math("ADD", attr(N, "v"), N.math("MULTIPLY", N.bruit(1.4, 2), .35)), .125, .035), c, rgb(70, 32, 48)); T = Lot(mat("tronc", rgb(142, 84, 68), motif=ecorce, trait=0, bas=rgb(110, 60, 90), hauteur=(2, 6)))
    tr = [(.15, .1, 2.2), (.65, 0, 2.8), (.55, -.1, 3.5), (-.35, 0, 4.0), (-.65, .15, 4.6), (-.05, .1, 5.3), (.35, 0, 5.9), (.15, 0, 6.5)]; T.tuyau(tr, [.62, .48, .42, .38, .32, .26, .19, .1], 12, n=26)
    for i in range(6): a = i*pi/3+.3; T.tuyau([(.2+.25*cos(a), .1+.25*sin(a), 2.75), (.25+.62*cos(a), .1+.55*sin(a), 2.42), (.3+1.05*cos(a+.2), .1+.8*sin(a+.2), 2.28)], [.24, .17, .05], 7, n=6)
    br = [((.6, -.05, 3.3), (1.5, -.2, 3.6), (2.3, -.1, 3.75)), ((-.4, 0, 4.1), (-1.4, .1, 4.3), (-2.4, 0, 4.6)), ((-.5, .1, 4.8), (.5, -.4, 4.95), (1.6, -.4, 5.1)), ((.0, .1, 5.3), (-.8, -.3, 5.7), (-1.3, -.3, 6.0)), ((-.3, 0, 4.0), (-.3, .8, 4.2), (-.1, 1.4, 4.5))]
    for b in br: T.tuyau(b, [.2, .14, .07], 7, n=8)
    fe = mat("fleurs", A.FLEUR, trait=0, ao=.7, bas=None, haut=A.FLEUR_CLAIRE, hauteur=(3.2, 7.6), pinceau=0, ombre=A.FLEUR_OMBRE, motif=lambda N, c: N.mel(N.seuil(N.n("TexVoronoi", 0, {"Vector": N.pos(), "Scale": 3.2}, feature="F1"), .34, .03), rgb(255, 196, 216), c))
    bl = []
    for (x, y, z), r in (((2.45, -.1, 4.05), 1.05), ((-2.5, 0, 4.95), 1.25), ((1.75, -.4, 5.45), 1.05), ((-1.35, -.3, 6.3), 1.0), ((.15, 0, 7.0), 1.35), ((-.1, 1.5, 4.8), .95)):
        for i in range(9):
            a = i*2.4; q = 0 if i == 0 else .62; s = R.uniform(.42, .58); bl.append(A.boule("b", (x+r*q*1.15*cos(a), y+r*q*.95*sin(a), z+R.uniform(-.05, .12)*r+(.25*r if i == 0 else 0)), r*s, fe, (1.1, 1.1, .8), 2))
    F0 = fusion(bl, fe, .11, 4500, 1)
    pe = Lot(mat("petale", rgb(255, 184, 206), trait=0, ao=.2)); pe.fixe = True; from mathutils.bvhtree import BVHTree; F0.data.calc_loop_triangles(); arb = BVHTree.FromPolygons([v.co for v in F0.data.vertices], [t.vertices for t in F0.data.loop_triangles]); vs = F0.data.vertices
    for i in range(260):   # fleurs posees sur le feuillage
        v = vs[R.randrange(len(vs))]; n = v.normal.copy()
        if n.z < -.2: continue
        u = V((0,0,1)).cross(n); u = u.normalized() if u.length > .05 else V((1,0,0)); a = R.random()*6; u2 = u*cos(a)+n.cross(u)*sin(a); fleur(pe, v.co+n*.03, R.uniform(.17, .27), .05, base=(u2, n.cross(u2)), coeur=False, creux=.45, plat=True)
    for i in range(7): a = R.random()*6; fleur(pe, (2.6*R.uniform(-1, 1)*.7, 1.2*R.uniform(-1, 1), 1.09 if i < 3 else 2.5), .12, .03, base=((cos(a), sin(a), 0), (-sin(a), cos(a), 0)), coeur=False, plat=True)
    produire("Bonsai", objets(P, O, ox, pot, M, ro, T, pe, sc=(pe,))+[F0], contour=.045, vues={"": dict(cible=(0, 0, 4), distance=17, azimut=18, hauteur=12, perso=(5, 1, 0))})
def lustre():
    O = Lot(or_()); ox = Lot(or_("orfin", trait=0)); L = Lot(laque()); N = Lot(nuit()); li = Lot(laque("lien", trait=0)); lu = Lot(L.m); C = Lot(or_("chaine", trait=0))
    def lanterne(c, r, h, n=6, gros=False):
        x, y, z = c; F = lambda t, q, s: (q*(cos(pi/n)/cos((t % (2*pi/n))-pi/n)), s)
        lu.tour([(r*.72, 0), (r*.98, h*.22), (r, h*.6), (r*.8, h)], n, (x, y, z))
        for k in range(n):
            a = 2*pi*k/n; q = lambda f, s: (x+f*r*cos(a), y+f*r*sin(a), z+s*h); L.tuyau([q(.74, 0), q(1.02, .22), q(1.04, .6), q(.83, 1)], .07*r+.02, 4)
            a2 = a+pi/n; g = cos(pi/n)
            for s, f in ((.22, .99), (.6, 1.01))[:2 if gros else 1]: b = a+2*pi/n; L.tuyau([(x+f*r*cos(a), y+f*r*sin(a), z+s*h), (x+f*r*cos(b), y+f*r*sin(b), z+s*h)], .035*r+.012, 4)
            if gros: fleur(ox, (x+r*g*1.02*cos(a2), y+r*g*1.02*sin(a2), z+h*.42), r*.24, .06, base=((-sin(a2), cos(a2), 0), (0, 0, 1)))
        N.tour([(r*.6, -h*.12), (r*.85, -h*.06), (r*.85, h*.02), (r*.7, h*.05)], n, (x, y, z)); O.tour([(r*.82, -h*.05), (r*.93, -h*.03), (r*.93, h*.02), (r*.8, h*.03)], n, (x, y, z))
        # toit de lanterne, coins releves
        N.tour([(r*.85, h*.98), (r*1.42, h*.97), (r*1.45, h*1.03), (r*.9, h*1.16), (r*.45, h*1.32), (r*.2, h*1.38)], 2*n, (x, y, z), forme=lambda t, q, s: (q*(1 if round(t/(pi/n)) % 2 == 0 else .82), s+(h*.12*(q/r/1.45)**3 if round(t/(pi/n)) % 2 == 0 else 0)))
        for k in range(n): a = 2*pi*k/n; ox.tuyau([(x+f*r*cos(a), y+f*r*sin(a), z+s*h) for f, s in ((.5, 1.33), (1.0, 1.19), (1.42, 1.19), (1.62, 1.32))], lambda t: (.05+.05*t**3)*r+.015, 4)
        O.boule((x, y, z+h*1.42), r*.2, (1, 1, 1.1), 6, 4); pompon(ox, li, (x, y, z-h*.2), h*.62, r*.24, 8)
    # lanterne maitresse, couronne et six satellites
    lanterne((0, 0, 1.7), 1.35, 2.3, 8, True); Z = 5.6
    O.tuyau([(3.3*cos(2*pi*i/30), 3.3*sin(2*pi*i/30), Z) for i in range(30)], .16, 6, ferme=True); L.tuyau([(3.3*cos(2*pi*i/30), 3.3*sin(2*pi*i/30), Z-.34) for i in range(30)], .20, 6, ferme=True); O.tuyau([(3.3*cos(2*pi*i/30), 3.3*sin(2*pi*i/30), Z-.66) for i in range(30)], .1, 6, ferme=True)
    for k in range(6):
        a = 2*pi*k/6; c, s = cos(a), sin(a); u = V((-s, c, 0)); n = V((c, s, 0))
        L.tuyau([n*.5+V((0,0,Z-.3)), n*2+V((0,0,Z+.0)), n*3.3+V((0,0,Z-.3)), n*4.3+V((0,0,Z-.25)), n*4.75+V((0,0,Z+.45))], [.2, .17, .2, .17, .1], 8, n=12); O.tuyau([n*(4.75+x)+V((0,0,Z+.55+z)) for x, z in spirale(-.28, 0, .32, 1.2, 0, 1, 14)], [.12, .1, .06], 6)
        lanterne(tuple(n*4.35+V((0, 0, Z-3.0))), .72, 1.35, 6); C.tuyau([n*4.35+V((0,0,Z-1.05)), n*4.35+V((0,0,Z-.3))], .05, 5)
        nuage(ox, n*3.52+V((0, 0, Z-.3)), 1.1, .62, base=(u, (0, 0, 1)), cotes=5)
        a += pi/6; n = V((cos(a), sin(a), 0)); u = V((-sin(a), cos(a), 0)); fleur(ox, n*3.5+V((0,0,Z-.3)), .5, .16, base=(u, (0,0,1))); flamme(ox, n*3.3+V((0,0,Z+.1)), .95, .8, .12, (u, (0,0,1)))
        P = [n*3.3+V((0,0,Z+.1)), n*2.0+V((0,0,Z+1.1)), n*.7+V((0,0,Z+2.4))]; Q = lisse_pts(P, 10)
        for i in range(9): m = (Q[i]+Q[i+1])/2; t = (Q[i+1]-Q[i]).normalized(); b = t.cross(u).normalized(); w = u if i % 2 else b; C.tuyau([m+t*(.26*cos(q*pi/2))+w*(.1*sin(q*pi/2)) for q in range(4)], .04, 3, ferme=True, haut=tuple(t.cross(w)))
    O.tour([(.12, 4.5), (.3, 4.9), (.55, 5.2), (.6, 5.5), (.3, 5.9), (.22, 6.6), (.4, 7.1), (.75, 7.7), (.8, 7.95), (.35, 8.15), (.16, 8.4), (.16, 9.2)], 14); N.tour([(.5, 9.6), (1.5, 9.7), (1.6, 9.9), (.4, 9.9)], 16, etoile=.05, dents=8); O.tour([(.16, 9.0), (.5, 9.3), (.95, 9.6), (.9, 9.72), (.3, 9.72)], 12)
    o = objets(O, ox, L, N, li, C, sc=(C,)); dz = 0
    produire("LustreLanternes", o, [("", [lu.objet("lu")], A.LUEUR)], contour=.03, vues={"": dict(cible=(0, 0, 4.9), distance=23, azimut=12, hauteur=-6, sol=False, perso=False)})
choix(dict(tapis=tapis, table=table, brasero=brasero, bonsai=bonsai, lustre=lustre))
