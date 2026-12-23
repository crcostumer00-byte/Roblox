"""PavillonVIP : pavillon d'or. Chaque morceau est cuit a part (argument), puis 'assemble' reunit tout dans un seul GLB.
Axes : sol interieur a z = 2, murs a |x| = 24 et |y| = 18, porte de face |x| < 6, z 2 a 14."""
from commun import *
import peintures as PT
ZS, WX, WY = 2.0, 24.0, 18.0
# ---- toits : fonctions communes a tous les morceaux
class Toit:
    """versants a 45 degres en plan : demi-cotes L(t) = L0 - k t, profil z(t) concave, coins releves."""
    def __init__(s, lx, ly, k, z0, h, rel, ext, a=.42): s.lx, s.ly, s.k, s.z0, s.h, s.rel, s.ext, s.a = lx, ly, k, z0, h, rel, ext, a
    def X(s, t): return s.lx-s.k*t
    def Y(s, t): return s.ly-s.k*t
    def z(s, t): return s.z0+s.h*(s.a*t+(1-s.a)*t*t)
    def t_de(s, z): c = 1-s.a; q = (z-s.z0)/s.h; return (-s.a+sqrt(s.a*s.a+4*c*max(q, 0)))/(2*c)
    def p(s, cote, u, t):
        """cote 0 = face (-y), 1 = droite, 2 = arriere, 3 = gauche ; u de -1 a 1 le long de l'egout."""
        L, D = (s.X(t), s.Y(t)) if cote % 2 == 0 else (s.Y(t), s.X(t)); q = abs(u); e = s.ext*q**5*(1-t)**2; a = L*u+math.copysign(e, u); d = D+e; z = s.z(t)+s.rel*q**3.6*max(0, 1-t)**1.6
        return V({0: (a, -d, z), 1: (d, a, z), 2: (-a, d, z), 3: (-d, -a, z)}[cote])
BAS = Toit(28.6, 22.6, 11.6, 18.3, 7.7, 2.6, 1.3); HAUT = Toit(22.6, 16.6, 16.6, 30.9, 7.3, 2.6, 1.3); TB = .50
KW, KH, KZ, KY = 10.4, 4.3, 18.75, -25.2
def kara(x):
    """profil du fronton ondule de l'entree."""
    q = min(1, abs(x)/KW); return KZ+KH*(.5+.5*cos(pi*q**1.12))+.75*q**7
def chi(x, w=6.4, h=5.0, z=32.8): q = min(1, abs(x)/w); return z+h*(1-q)**1.32*.9+h*.1*(1-q)+.55*q**6
def m_tuile():
    f = lambda N, c: N.mel(N.math("MULTIPLY", lignes(N, attr(N, "v"), 1.15, .17), .85), N.mel(N.math("MULTIPLY", N.seuil(N.bruit(.9, 2, (1, 1, 2)), .56, .04), .6), c, rgb(98, 70, 156)), rgb(34, 22, 62))
    return mat("tuile", A.TUILE, trait=0, ao=.9, haut=rgb(118, 88, 172), hauteur=(17, 42), pinceau=0, motif=f)
def m_rang(): return mat("rang", rgb(76, 60, 126), trait=0, ao=.5, haut=rgb(128, 98, 182), hauteur=(17, 42), pinceau=0, motif=lambda N, c: N.mel(N.math("MULTIPLY", lignes(N, attr(N, "v"), 1.15, .12), .8), c, rgb(38, 26, 70)))
DEMI = [(-.30, -.05), (-.21, .20), (.21, .20), (.30, -.05)]
def rang(R, D, pts, hor, disque=True, k=1.0, attrs=None):
    """rangee de tuiles rondes le long de pts (de l'egout au faite), hor = direction horizontale en travers."""
    P = [V(p) for p in pts]; h = V(hor).normalized(); v, f, w = [], [], []; n = len(P); L = 0
    for i, p in enumerate(P):
        t = (P[min(i+1, n-1)]-P[max(i-1, 0)]).normalized(); up = h.cross(t); up = -up if up.z < 0 else up; L += (p-P[i-1]).length if i else 0
        for a, b in DEMI: v.append(p+h*(a*k)+up*(b*k)); w.append(L)
    for i in range(n-1): f += [(i*4+j, i*4+j+1, i*4+j+5, i*4+j+4) for j in range(3)]
    f = [g if ((v[g[1]]-v[g[0]]).cross(v[g[3]]-v[g[0]])).z > 0 else tuple(reversed(g)) for g in f]; R.ajoute(v, f, None, w)
    if disque: t = (P[0]-P[1]).normalized(); D.tour([(.37*k, -.14), (.31*k, .14)], 7, P[0]+V((0, 0, .07*k)), axe=t, bouts='fin')
def chaine(lot, pts, la, ha, n=None, bas=.15):
    """arete de toit : bandeau maconne coiffe d'un jonc."""
    P = lisse_pts(pts, n) if n else [V(p) for p in pts]; g = lambda z, t: interp(z, t) if hasattr(z, "__len__") else z; m = len(P); an = []; R = reperes(P, (0, 0, 1))
    for i, (p, (t, h, b)) in enumerate(zip(P, R)): l, e = g(la, i/(m-1)), g(ha, i/(m-1)); an.append([p+b*x*l+h*y for x, y in ((-1.25, -bas), (1.25, -bas), (1.25, e*.45), (.95, e*.5), (.95, e*.8), (.55, e*1.12), (-.55, e*1.12), (-.95, e*.8), (-.95, e*.5), (-1.25, e*.45))])
    lot.lofte(an, ident=.5)
def versants(T, S, R, D, B, E, C, tmax, u_face=None, dt=5, sous=None, debut=None, pas=1.42, rows=True):
    """S nappe, R rangs, D disques, B bandeau d'egout, E sous-face et chevrons, C bouts dores."""
    us = [-1, -.97, -.92, -.84, -.72, -.55, -.35, -.12, .12, .35, .55, .72, .84, .92, .97, 1]
    for c in range(4):
        d = debut if (c == 0 and debut) else (lambda x: 0); lar = T.lx if c % 2 == 0 else T.ly
        if c == 0 and debut: uu = [-1, -.95, -.86, -.72, -.55, -.42, -.3, -.2, -.1, 0, .1, .2, .3, .42, .55, .72, .86, .95, 1]; uu = sorted(set(uu+[-KW/lar-.012, -KW/lar+.012, KW/lar-.012, KW/lar+.012]))
        else: uu = us
        long = sqrt((T.k*tmax)**2+(T.z(tmax)-T.z0)**2)
        def F(a, b, c=c, d=d, lar=lar): u = 2*a-1; t0 = d(u*lar); return T.p(c, u, t0+(tmax-t0)*b)
        n0 = len(S.v); S.grille(F, 0, dt, us=[(q+1)/2 for q in uu], vs=[(i/dt) for i in range(dt+1)], ep=.45); S.w[n0:] = [x*long for x in S.w[n0:]]
        # egout : bandeau bleu nuit et filet d'or
        bord = [T.p(c, u, 0)+V((0, 0, -.2)) for u in us]
        if c == 0 and debut: segs = [[T.p(c, u, 0)+V((0,0,-.2)) for u in uu if u <= -KW/lar], [T.p(c, u, 0)+V((0,0,-.2)) for u in uu if u >= KW/lar]]
        else: segs = [bord]
        for q in segs: B.ruban(q, .16, .34); C.ruban([p+V((0, 0, -.42)) for p in q], .22, .09)
        m = int(2*lar/pas); hor = {0: (1,0,0), 1: (0,1,0), 2: (1,0,0), 3: (0,1,0)}[c]
        for i in range(m+1):
            x = -lar+.45+(2*lar-.9)*i/m; tm = min(tmax, (lar-abs(x))/T.k-.012) if T.k else tmax; t0 = d(x)
            if tm > t0+.02 and rows:
                k = 1+int(3.6*(tm-t0)/tmax); pts = []
                for j in range(k+1): t = t0+(tm-t0)*j/k; pts.append(T.p(c, max(-1, min(1, x/(T.X(t) if c % 2 == 0 else T.Y(t)))), t))
                rang(R, D, pts, hor)
            # chevrons, bouts dores
            if t0 < .01:
                y = x+(2*lar-.9)/m/2
                if abs(y) < lar-.3:
                    te = min(sous, (lar-abs(y))/T.k-.02); P = [T.p(c, y/(T.X(t) if c % 2 == 0 else T.Y(t)), t)+V((0, 0, -.72)) for t in (.012, max(.03, te))]
                    E.ruban(P, .17, .22, bouts=False) if False else E.lofte([[p+V((0,0,1)).cross((P[0]-P[1]).normalized())*a+V((0,0,b)) for a, b in ((.17,.2), (.17,-.22), (-.17,-.22), (-.17,.2))] for p in P], bouts=False); v = (P[0]-P[1]).normalized(); C.plaque([(-.19,-.24), (.19,-.24), (.19,.24), (-.19,.24)], .1, (P[0]+v*.03, V((0,0,1)).cross(v), (0,0,1)), dos=False)
def pignon(fz, w, y0, y1, S, R, D, B, C, n=9, dos=None, pas=1.42, ep=.42):
    """toit de fronton : profil fz(x) balaye de y0 (avant) a y1 ; dos(x) donne la profondeur utile."""
    xs = [w*(i/n*2-1) for i in range(2*n+1)] if False else [w*(i/n-1) for i in range(2*n+1)]; dos = dos or (lambda x: y1); n0 = len(S.v)
    S.grille(lambda a, b: (lambda x: V((x, y0+(dos(x)-y0)*b, fz(x))))(w*(2*a-1)), 2*n, 1, ep); S.w[n0:] = [abs(p.x)*1.15 for p in S.v[n0:]]
    m = int(abs(y1-y0)/pas)
    for s in (-1, 1):
        for i in range(m+1):
            y = y0+.5+pas*i; pts = [V((s*w*(1-j/7), y, fz(w*(1-j/7)))) for j in range(8)]; pts = [p for p in pts if y < dos(p.x)]
            if len(pts) > 1: rang(R, D, pts, (0, 1, 0), disque=len(pts) > 6)
        B.ruban([V((s*w, y0, fz(w)-.2)), V((s*w, dos(w), fz(w)-.2))], .16, .3)
def bandeau(lot, fz, w, y, ep, h0, h1, n=16, dz=-.35):
    """planche de rive qui suit le profil : h0 au centre, h1 aux bouts."""
    xs = [w*(i/n*2-1) for i in range(n+1)]; hh = lambda x: h0+(h1-h0)*(abs(x)/w)**1.5; lot.plaque([(x, fz(x)+dz) for x in xs]+[(x, fz(x)+dz-hh(x)) for x in reversed(xs)], ep, ((0, y, 0), (1,0,0), (0,0,1)))
def gegyo(lot, c, s, base=None, ep=.3):
    """pendentif de fronton, original : coeur a volutes et fleur."""
    pts = [(0,.3), (.55,.42), (1.0,.1), (1.5,.22), (1.75,-.1), (1.45,-.42), (1.05,-.3), (.95,-.7), (.55,-.75), (.5,-1.2), (0,-1.75)]; pts = pts+[(-x, z) for x, z in reversed(pts[1:-1])]; b = base or ((1,0,0), (0,0,1)); lot.plaque([(x*s, z*s) for x, z in pts], ep, (c, *b), bombe=.1); n = V(b[0]).cross(V(b[1]))
    if s > .8: fleur(lot, V(c)+n*(ep/2+.12)+V(b[1])*(-.3*s), .52*s, .16, 6, b)

class Travee:
    """repere local d'un pan de mur : x le long, d vers l'exterieur, z en hauteur."""
    def __init__(s, c, ang): s.o, s.g = V((c[0], c[1], 0)), ang; a = math.radians(ang); s.a, s.n = V((cos(a), sin(a), 0)), V((sin(a), -cos(a), 0)); s.b = (s.a, V((0,0,1)))
    def P(s, x, d, z): return s.o+s.a*x+s.n*d+V((0,0,z))
    def boite(s, lot, x, d, z, l, e, h, **k): lot.boite(s.P(x, d, z), (l, e, h), (0, 0, s.g), **k)
def pans():
    """(travee, largeur, type) des quatre murs."""
    r = [(Travee((x, -WY), 0), l, "cloche") for x, l in ((-19.75, 8.5), (-11.25, 8.5), (11.25, 8.5), (19.75, 8.5))]
    r += [(Travee((s*WX, y), 90*s), 12, "grille") for s in (-1, 1) for y in (-12, 0, 12)]; r += [(Travee((x, WY), 180), 9.6, "grille") for x in (-19.2, -9.6, 0, 9.6, 19.2)]; return r
COLS = [(sx*x, sy*WY) for sx in (-1, 1) for sy, l in ((-1, (24, 15.5, 7)), (1, (24, 14.4, 4.8))) for x in l]+[(sx*WX, y) for sx in (-1, 1) for y in (-6, 6)]
def cloche(w, h, n=7):
    """fenetre en cloche, bas evase, pointe en accolade."""
    d = cr2([(w/2*1.08, 0), (w/2*.98, h*.25), (w/2*.93, h*.55), (w/2*.80, h*.76), (w/2*.42, h*.88), (0, h)], 9); return d+[(-x, z) for x, z in reversed(d[:-1])]
def cr2(p, n): return [(q.x, q.y) for q in lisse_pts([(a, b, 0) for a, b in p], n)]
def fenetre(t, w, l, F, K, G, z=6.9, h=6.0, e=.62):
    """l lueur, F cadre, K lattis, G or."""
    W = w-3.0
    if False: pass
    l.boite(t.P(0, 0, z+h/2), (W, e, h), (0, 0, t.g))
    for s in (-1, 1): t.boite(F, s*W/2, 0, z+h/2, .42, e+.5, h+.4); 
    for q in (0, h): t.boite(F, 0, 0, z+q, W+1.0, e+.56, .42)
    n = max(3, round(W/1.15)); 
    for i in range(1, n): x = -W/2+W*i/n; gros = (n % 2 == 0 and i == n//2); t.boite(K, x, 0, z+h/2, .26 if gros else .13, e+.26, h)
    for q in (.16, .32, .68, .84): t.boite(K, 0, 0, z+h*q, W, e+.2, .13)

def socle():
    R = random.Random(7); st = mat("pierre", A.PIERRE_CHAUDE, motif=m_pierre, usure=.55, trait=.04, bas=A.OCRE_OMBRE, hauteur=(0, 1.6)); P = Lot(st, .1); Q = Lot(st)
    LQ, NU, G = Lot(laque(axe="x"), .05), Lot(nuit(axe="x"), .05), Lot(or_(ao=.3)); GF = Lot(or_("orfin", trait=0, ao=.2))
    f = lambda N, c: N.mel(lignes(N, N.axes()[1], 1.25, .07), m_bois("x", .72)(N, mult(N, N.math("MULTIPLY", N.n("TexWhiteNoise", 0, {1: N.math("FLOOR", N.math("DIVIDE", N.math("ADD", N.axes()[1], .625), 1.25))}, noise_dimensions="1D"), .8), c, (.74, .62, .74))), rgb(48, 20, 40))
    plancher = Lot(mat("plancher", rgb(158, 74, 50), trait=0, ao=.8, motif=f, ombrage=False)); pont = Lot(mat("pont", rgb(150, 78, 56), trait=.03, motif=m_bois("x"), usure=.35)); pont2 = Lot(mat("pont2", rgb(150, 78, 56), trait=.03, motif=m_bois("y"), usure=.35))
    # soubassement de pierres taillees, fruit vers le bas
    def mur(a, b, n):
        a, b = V(a), V(b); t = (b-a).normalized(); L = (b-a).length; x = 0; ns = []; 
        while x < L-.1: l = min(L-x, R.uniform(1.7, 3.1)); l = L-x if L-x-l < 1.1 else l; ns.append((x, l)); x += l
        for x, l in ns: P.boite(a+t*(x+l/2)+V(n)*R.uniform(-.06, .08)+V((0, 0, .62)), (l-.05, 1.3, 1.26), (0, 0, math.degrees(math.atan2(t.y, t.x))), haut=(1, .72))
    BX, BY = 27.4, 21.4; mur((-BX, -BY, 0), (-8, -BY, 0), (0,-1,0)); mur((8, -BY, 0), (BX, -BY, 0), (0,-1,0)); mur((-BX, BY, 0), (BX, BY, 0), (0,1,0))
    for s in (-1, 1): mur((s*BX, -BY, 0), (s*BX, BY, 0), (s,0,0))
    Q.boite((0, 0, .75), (2*BX-.6, 2*BY-.6, 1.4))
    # veranda : poutre de rive laquee, lames, bouts dores
    for s in (-1, 1):
        LQ.boite((0, s*(BY-.05), 1.55), (2*BX+.3, .8, .5)); LQ.boite((s*(BX-.05), 0, 1.55), (.8, 2*BY+.3, .5))
        n = 30
        for i in range(n): x = -BX+(2*BX)*(i+.5)/n; pont2.boite((x, s*(BY+WY+.3)/2, 1.86), (2*BX/n-.06, BY-WY+.6, .28))
        n = 20
        for i in range(n): y = -WY+.4+(2*WY-.8)*(i+.5)/n; pont.boite((s*(BX+WX+.3)/2, y, 1.86), (BX-WX+.6, (2*WY-.8)/n-.06, .28))
        for i in range(11): x = -BX+1.2+(2*BX-2.4)*i/10; G.boite((x, s*(BY+.38), 1.55), (.5, .1, .56)) if s > 0 or abs(x) > 8 else None
        for i in range(9): y = -BY+1.2+(2*BY-2.4)*i/8; G.boite((s*(BX+.38), y, 1.55), (.1, .5, .56))
    # escalier de face
    for i in range(4): P.boite((0, -21.2-.55*(3-i)-.5, .25+.25*i), (15.2, 1.6+.0*i, .5+.5*i)); GF.boite((0, -22.52-.55*(3-i), .5+.5*i-.02), (15.0, .06, .1))
    for s in (-1, 1):
        LQ.plaque([(-21.0, 0), (-21.0, 2.7), (-21.9, 2.7), (-24.5, 1.2), (-25.1, 1.0), (-25.1, 0)], .9, ((s*8.0, 0, 0), (0, 1, 0), (0, 0, 1))); G.ruban([(s*8, -21, 2.74), (s*8, -21.9, 2.74), (s*8, -24.5, 1.24), (s*8, -25.15, 1.04)], .5, .07); G.tour([(.55, .9), (.62, 1.1), (.4, 1.25), (.55, 1.6), (.38, 1.95), (.08, 2.35)], 10, (s*8, -24.75, .1))
    # garde-corps
    def garde(a, b, n, bout=True):
        a, b = V(a), V(b); t = (b-a)
        for i in range(n+1):
            p = a+t*(i/n); LQ.boite(p+V((0,0,3.1)), (.42, .42, 2.3)); G.boite(p+V((0,0,2.2)), (.54, .54, .3)); G.tour([(.24, 4.2), (.34, 4.3), (.26, 4.42), (.36, 4.62), (.28, 4.86), (.05, 5.12)], 7, p)
        for z, q, l in ((4.05, .2, LQ), (3.3, .13, LQ), (2.55, .13, LQ)): l.tuyau([a+V((0,0,z)), b+V((0,0,z))], q, 6, ident=.2)
        for i in range(n): p = a+t*((i+.5)/n); LQ.boite(p+V((0,0,2.95)), (.16, .16, .7)); fleur(GF, p+V((0,0,3.67)), .26, .12, 5, (t.normalized(), (0,0,1)), coeur=False)
    GX, GY = BX-.45, BY-.45; garde((-GX, -GY, 0), (-9.2, -GY, 0), 4); garde((9.2, -GY, 0), (GX, -GY, 0), 4); garde((-GX, GY, 0), (GX, GY, 0), 9)
    for s in (-1, 1): garde((s*GX, -GY, 0), (s*GX, GY, 0), 7)
    # sol interieur : parquet, bordure laque et or
    plancher.boite((0, 0, 1.8), (47.6, 35.6, .4)); IX, IY = 23.3, 17.3
    for s in (-1, 1):
        for l, w, z, e in ((NU, 1.1, 2.03, 0), (GF, .16, 2.05, 1.25), (GF, .16, 2.05, -.05)):
            yv = -IY+.6+e-.0; l.boite((s*(IX-.6-e), (yv+5.4)/2, z-.05), (w if l is NU else w, 5.4-yv, .12)); 
    for w, y, l, z in ((1.1, -IY+.6, NU, 2.03), (.16, -IY+1.85, GF, 2.05), (.16, -IY+.55-.0, GF, 2.06)): 
        for s in (-1, 1): l.boite((s*(IX+5.6)/2 if l is NU else s*(IX+5.6)/2, y, z-.05), (IX-6.6, w, .12))
    # estrade a deux niveaux et tatamis bordes de brocart
    YE = 6.0; tat = Lot(mat("tatami", rgb(214, 172, 84), trait=0, ao=.3, ombrage=False, motif=lambda N, c: mult(N, N.math("MULTIPLY", lignes(N, N.axes()[0], .16, .05, .2), .5), N.mel(N.math("MULTIPLY", attr(N, "id"), .5), c, rgb(196, 148, 72)), (.86, .76, .72))))
    LQ.boite((0, (YE+17.6)/2, 2.7), (47.2, 17.6-YE, 1.3)); NU.boite((0, (YE+17.6)/2+.1, 3.32), (47.2, 17.6-YE+.5, .22)); G.boite((0, YE-.2, 3.32), (47.0, .16, .26))
    for i in range(14): x = -21.8+43.6*i/13; (GF.plaque([(-1.3, -.36), (1.3, -.36), (1.3, .36), (-1.3, .36)], .06, ((x, YE-.02, 2.68), (1,0,0), (0,0,1))), NU.boite((x, YE-.05, 2.68), (2.3, .12, .5)), nuage(GF, (x-.1, YE-.14, 2.62), 1.0, .36, cotes=3, n=8)) if abs(x) > 6 else None
    for i in range(8):
        for j in range(2):
            x = -20.3+5.8*i; y = YE+2.75+5.2*j; tat.boite((x, y, 3.47), (5.7, 5.0, .16)); 
            for s in (-1, 1): NU.boite((x, y+s*2.42, 3.485), (5.7, .3, .17))
            GF.boite((x+2.9, y, 3.49), (.07, 5.0, .12)) if i < 7 else None
    NU.boite((0, YE-1.0, 2.35), (12.2, 2.0, .7)); LQ.boite((0, YE-1.02, 2.63), (11.8, 1.9, .16)); G.boite((0, YE-2.02, 2.6), (12.2, .14, .16))
    produire("PavillonVIP_Socle", objets(P, Q, LQ, NU, G, GF, plancher, pont, pont2, tat), contour=0, vues={"": dict(cible=(0, 0, 1), distance=78, azimut=22, hauteur=30, perso=(0, -10, 2))})

def murs():
    LQ, LX, NU, G, GF = Lot(laque(ao=2.0)), Lot(laque("laqueH", axe="x", ao=1.2)), Lot(nuit()), Lot(or_(ao=.4)), Lot(or_("orfin", trait=0, ao=.2)); K = Lot(mat("lattis", rgb(74, 30, 44), trait=0, usure=.4)); lu = Lot(LQ.m); br = Lot(laque("console", rgb(178, 34, 40)))
    GP = Lot(or_('plat', trait=0, ao=.2)); GP.fixe = True
    slab = Lot(mat("panneau", rgb(150, 28, 44), trait=.03, ao=1.6, motif=m_laque(rgb(188, 52, 58)), bas=rgb(96, 24, 56), hauteur=(2, 20)))
    for x, y in COLS:
        LQ.tour([(.82, 2), (.76, 19.2)], 12, (x, y, 0)); G.tour([(1.08, 2), (.97, 2.6), (.97, 3.4), (.78, 3.6)], 8, (x, y, 0), bouts=False); G.tour([(.78, 16.3), (.97, 16.45), (.97, 17.05), (.78, 17.2)], 8, (x, y, 0), bouts=False)
        NU.boite((x, y, 17.75), (2.0, 2.0, .7), haut=(1.25, 1.25))
        ds = [V((0, -1 if y < 0 else 1, 0))] if abs(y) > 17 else []; ds += [V((1 if x > 0 else -1, 0, 0))] if abs(x) > 23.5 else []
        if len(ds) == 2: ds.append((ds[0]+ds[1])*.95)
        for d in ds:    # consoles en gradins
            a = math.degrees(math.atan2(d.y, d.x)); k = d.length
            for i, (l, z) in enumerate(((1.5, 18.15), (2.5, 18.75))): br.boite(V((x, y, z))+d*(l/2), (l*k, .42, .42), (0, 0, a)); br.boite(V((x, y, z+.32))+d*(l-.15), (.62, .62, .26), (0, 0, a)); GF.boite(V((x, y, z))+d*(l+.03/k), (.08, .48, .48), (0, 0, a))
            if len(ds) == 1: t = V((-d.y, d.x, 0)); br.boite(V((x, y, 18.75))+d*1.4, (.42, 2.8, .42), (0, 0, a)); [br.boite(V((x, y, 19.05))+d*1.4+t*(s*1.2), (.55, .55, .22), (0, 0, a)) for s in (-1, 1)]
    for t, w, ty in pans():
        t.boite(slab, 0, 0, 10.6, w, .5, 17.4)
        for z, h, e, l in ((2.25, .5, 1.1, NU), (6.2, .5, .95, LX), (14.35, .8, 1.15, LX), (18.6, .9, 1.0, LX)): t.boite(l, 0, 0, z, w, e, h)
        for sg in (-1, 1):
            T = t if sg > 0 else Travee(t.P(0, 0, 0), t.g+180); d = .25; n = 2 if w < 9 else 3; q = (w-2.2)/n
            for i in range(n):      # lambris : caissons nuit a filet d'or, fleur au centre
                x = -(w-2.2)/2+q*(i+.5); NU.plaque([(-q/2+.12, -1.45), (q/2-.12, -1.45), (q/2-.12, 1.45), (-q/2+.12, 1.45)], .16, (T.P(x, d+.08, 4.22), *T.b), bombe=.1)
                if sg > 0: a = q/2-.5; cadre_plat(GP, lambda u, v: T.P(x+u, d+.20, 4.22+v), a, 1.05, .11); fleur(GP, T.P(x, d+.22, 4.22), .8, .1, 6, T.b, coeur=False, plat=True)
            for s in (-1, 1): ferrure(G, T.P(s*(w/2-1.15), .6, 14.35), .55, .62, T.b); 
            if sg > 0: ferrure(G, T.P(0, .6, 14.35), .8, .62, T.b); [nuage(GF, T.P(x, .32, 16.45), 2.2, .85, base=T.b, sens=1 if x < 0 else -1, cotes=3, n=7) for x in (-(w/2-2.3), w/2-2.3)]; fleur(GP, T.P(0, .32, 16.5), 1.0, .12, 6, T.b, coeur=False, plat=True); fleur(GF, T.P(0, .34, 16.5), .45, .1, 5, T.b)
        if ty == "grille": fenetre(t, w, lu, LX, K, G)
        else:    # fenetres en cloche : cadre dore, cadre laque, lueur
            f = cloche(4.6, 6.2); lu.plaque(f, .7, (t.P(0, 0, 6.95), *t.b)); 
            for r, e, lo in ((.30, .46, NU), (.13, .56, G)): lo.tuyau([t.P(x*(1.08 if lo is NU else 1.0), 0, 6.95+(z*(1.06 if lo is NU else 1.0) if z else 0)) for x, z in f], r, 4 if lo is G else 6, haut=tuple(t.n), plat=1) if lo is NU else [lo.tuyau([t.P(x, sg*.42, 6.95+z) for x, z in f], .14, 3, haut=tuple(t.n)) for sg in (-1, 1)]
            t.boite(NU, 0, 0, 6.75, 6.0, 1.1, .4)
            for x in (-1.5, -.75, 0, .75, 1.5): h = 6.2*(.99-.10*(abs(x)/2.3)**.8-.22*(abs(x)/2.3)**5) if x else 6.1; t.boite(K, x, 0, 6.95+h*.485, .14 if x else .24, .92, h*.95)
            for z in (1.3, 2.6, 3.9): t.boite(K, 0, 0, 6.95+z, 4.4, .88, .13)
    # entree : montants, linteau, imposte sculptee, tympan sous le fronton
    for s in (-1, 1): NU.boite((s*6.45, -WY, 8.2), (.9, 1.5, 12.4)); [G.boite((s*6.45, -WY, z), (1.02, 1.62, .5)) for z in (2.5, 8, 13.4)]
    LX.boite((0, -WY, 14.55), (14, 1.3, 1.1)); NU.boite((0, -WY, 15.3), (13.4, 1.5, .4)); LX.boite((0, -WY, 18.6), (14, 1.0, .9)); slab.boite((0, -WY, 17), (13.6, .5, 3.4))
    for s in (-1, 1):
        for x in (-4.8, 0, 4.8): ferrure(G, (x, -WY+s*.67, 14.55), 1.0, .8, ((-s,0,0), (0,0,1)))
        for x in (-3.6, 3.6): nuage(GF, (x, -WY+s*.34, 16.6), 3.2, 1.8, base=((-s,0,0), (0,0,1)), sens=1 if x < 0 else -1, n=9, rr=.17, cotes=4)
        fleur(G, (0, -WY+s*.32, 17.0), 1.15, .2, 8, ((-s,0,0), (0,0,1)))
    xs = [KW*(i/10-1)*.98 for i in range(21)]; slab.plaque([(x, 18.4) for x in (xs[0], xs[-1])]+[(x, kara(x)-.3) for x in reversed(xs)], .5, ((0, -WY-.5, 0), (1,0,0), (0,0,1)))
    produire("PavillonVIP_Murs", objets(LQ, LX, NU, G, GF, GP, K, br, slab), [("", [lu.objet("lu")], A.LUEUR)], contour=0, vues={"": dict(cible=(0, 0, 9), distance=78, azimut=22, hauteur=12, perso=(0, -27, 0))})

def porche(LQ, LX, NU, G, GF, br):
    """avant-corps de l'entree, cuit avec le toit bas."""
    # porche : deux piliers, poutre cintree, sculpture de nuees et soleil
    for s in (-1, 1):
        x = s*8.9; LQ.tour([(.85, 2), (.85, 10), (.78, 17.6)], 12, (x, -20.6, 0)); G.tour([(1.02, 2), (1.1, 2.2), (.98, 2.5), (.98, 3.9), (.88, 4.3)], 10, (x, -20.6, 0)); G.tour([(.82, 14.2), (1.0, 14.3), (1.0, 15), (.82, 15.1)], 12, (x, -20.6, 0)); NU.boite((x, -20.6, 17.6), (2.1, 2.1, .8), haut=(1.3, 1.3)); br.boite((x, -21.6, 18.2), (.5, 5.6, .5)); GF.boite((x, -24.42, 18.2), (.58, .08, .58)); LX.boite((x, -19.3, 16), (.6, 2.6, 1.1))
        nuage(G, (s*10.4, -20.6, 16.2), 1.5, .9, sens=s, n=10); LX.lofte([[(s*(8.9+q), -20.6+e, 15.7+k*h*.5+.25*q) for e, k in ((-.3,-1), (.3,-1), (.3,1), (-.3,1))] for q, h in ((0, 1.2), (1.2, .9), (2.0, .5))])
    P = [(-8.9, 15.6), (-5.5, 16.15), (0, 16.4), (5.5, 16.15), (8.9, 15.6)]; LX.ruban([(x, -20.6, z) for x, z in P], .42, [.6, .75, .8, .75, .6], n=13); G.ruban([(x, -20.6, z-.72) for x, z in P], .46, .07, n=13)
    for sg in (-1, 1): [nuage(GF, (s*5.6, -20.6+sg*.46, 16.15), 2.4, .8, base=((-sg,0,0), (0,0,1)), sens=-s*sg, n=8, cotes=3) for s in (-1, 1)]
    soleil = Lot(or_("soleil", trait=.03)); soleil.tour([(1.6, -.15), (1.6, .1), (1.3, .25), (1.2, .12), (.9, .2)], 20, (0, -20.7, 19.0), axe=(0,-1,0)); fleur(LX, (0, -21.0, 19.0), 1.0, .2, 8)
    for s in (-1, 1):
        for dx, dz, h in ((2.5, 17.7, 1.7), (4.6, 17.5, 1.3), (6.4, 17.25, .9), (3.0, 19.3, 1.3)): nuage(G, (s*dx, -20.7, dz), h*1.5, h, sens=-s, n=9, cotes=4, rr=.18)
    LX.ruban([(x, -20.7, kara(x)-1.35) for x in [KW*.86*(i/10-1) for i in range(21)]], .4, .28)
    return soleil

def plafond():
    CX, CY, NX, NY, IX, IY, ZP = 47/8, 35/6, 8, 6, 23.5, 17.5, 19.9; PT.caissons(NX, NY, (CX, CY), 47, 35); fr = PT.frise()
    im = Lot(mat("caissons", NUIT, trait=0, ao=.3, ombrage=False, pinceau=0, motif=m_image(PT.TMP+"/caissons.png", "xy", (-IX, -IY), (47, 35)))); im.fixe = True
    BX, BY = Lot(laque("poutreX", LAQUE_F, axe="x", ombrage=False, ao=.5)), Lot(laque("poutreY", LAQUE_F, axe="y", ombrage=False, ao=.5)); G, GF = Lot(or_(ombrage=False, ao=.4)), Lot(or_("orfin", trait=0, ombrage=False, ao=.2)); LQ, NU = Lot(laque(ombrage=False)), Lot(nuit(ombrage=False))
    im.ajoute([(-IX, -IY, ZP), (IX, -IY, ZP), (IX, IY, ZP), (-IX, IY, ZP)], [(3, 2, 1, 0)])
    for i in range(NX+1): BY.boite((-IX+CX*i, 0, ZP-.3), (.55, 35, .6)); GF.boite((-IX+CX*i, 0, ZP-.62), (.2, 35, .06))
    for j in range(NY+1): BX.boite((0, -IY+CY*j, ZP-.32), (47, .55, .6)); GF.boite((0, -IY+CY*j, ZP-.65), (47, .2, .06))
    for i in range(1, NX):
        for j in range(1, NY): fleur(G, (-IX+CX*i, -IY+CY*j, ZP-.68), .62, .14, 4, ((1,0,0), (0,-1,0)))
    # frise peinte et corniche
    F = [Lot(mat("frise"+a, NUIT, trait=0, ao=.3, ombrage=False, pinceau=0, motif=m_image(fr, a+"z", (-24, 15.0), (48, 3)))) for a in "xy"]
    for l in F: l.fixe = True
    for s in (-1, 1): F[0].ajoute([(-s*q*IX, s*(IY-.2), z) for q, z in ((1, 15.0), (-1, 15.0), (-1, 17.9), (1, 17.9))], [(0, 1, 2, 3)]); F[1].ajoute([(s*(IX-.2), s*q*IY, z) for q, z in ((1, 15.0), (-1, 15.0), (-1, 17.9), (1, 17.9))], [(0, 1, 2, 3)]); [ (NU.boite((0, s*(IY-.25), z), (47, .5+e, h)), NU.boite((s*(IX-.25), 0, z), (.5+e, 35, h)), G.boite((0, s*(IY-.52-e/2), z), (47, .08, .14)), G.boite((s*(IX-.52-e/2), 0, z), (.08, 35, .14))) for z, h, e in ((18.2, .7, .5), (14.95, .3, 0))]
    # quatre colonnes interieures laquees, volutes de nuages
    for x in (-13, 13):
        for y in (-7, 4.4):
            LQ.tour([(1.05, 2), (1.05, 10), (.98, 18.6)], 16, (x, y, 0)); NU.tour([(1.75, 2), (1.8, 2.25), (1.5, 2.5)], 16, (x, y, 0)); G.tour([(1.4, 2.45), (1.5, 2.6), (1.2, 2.9), (1.2, 3.9), (1.32, 4.05), (1.08, 4.2)], 16, (x, y, 0)); G.tour([(1.02, 15.2), (1.22, 15.35), (1.22, 16.2), (1.02, 16.35)], 16, (x, y, 0)); NU.boite((x, y, 17.9), (2.6, 2.6, .8), haut=(1.3, 1.3))
            for k in range(3):
                a0 = 2*pi*k/3+pi/2; 
                for z, m in ((8.2, 1), (12.4, 0)): a = a0+m*pi/3; n = V((cos(a), sin(a), 0)); u = V((-sin(a), cos(a), 0)); nuage(GF, V((x, y, z))+n*1.06, 1.0, .8, base=(u, (0,0,1)), n=9, cotes=3, rr=.15)
            for d in (-1, 1): BY.boite((x, y+d*1.6, 17.2), (.6, 2.2, .7)); GF.boite((x, y+d*2.72, 17.2), (.7, .08, .8)); BX.boite((x+d*1.6, y, 17.2), (2.2, .6, .7)); GF.boite((x+d*2.72, y, 17.2), (.08, .7, .8))
    for y in (-7, 4.4): BX.boite((0, y, 18.55), (47, .8, .9)); GF.boite((0, y, 18.06), (47, .84, .08))
    for x in (-13, 13): BY.boite((x, 0, 18.5), (.8, 35, .85))
    # fresque derriere le trone, encadree
    for s in (-1, 1): NU.boite((s*14.4, 16.8, 9.1), (1.0, .8, 11.4)); [G.boite((s*14.4, 16.78, z), (1.14, .94, .5)) for z in (3.8, 9, 14.3)]; G.boite((s*13.86, 16.74, 9), (.12, .3, 10.9))
    NU.boite((0, 16.8, 14.75), (30.4, 1.0, .8)); G.boite((0, 16.74, 14.3), (27.8, .3, .12)); fleur(G, (0, 16.25, 14.75), .9, .2, 8); [nuage(G, (s*4.2, 16.28, 14.65), 2.6, .7, sens=s, n=10) for s in (-1, 1)]; [ferrure(G, (s*9.5, 16.28, 14.75), .8, .6) for s in (-1, 1)]
    o = objets(im, BX, BY, G, GF, LQ, NU, F[0], F[1])
    produire("PavillonVIP_Plafond", o, contour=0, vues={"": dict(cible=(0, 4, 11), distance=36, azimut=12, hauteur=-6, focale=26, sol=False, perso=(5, 0, 2))})

def fresque():
    """panneau peint derriere le trone : maillage a part pour garder une peinture nette (36 pixels par stud)."""
    fp = Lot(mat("fresque", OR, trait=0, ao=.3, ombrage=False, pinceau=0, motif=m_image(PT.fresque(), "xz", (-14, 3.5), (28, 10.9)))); fp.fixe = True
    fp.ajoute([(-14, 16.8, 3.5), (14, 16.8, 3.5), (14, 16.8, 14.4), (-14, 16.8, 14.4)], [(0, 1, 2, 3)]); produire("PavillonVIP_Fresque", objets(fp), contour=0)

def bas_t0(x):
    """le versant de face s'arrete sous le fronton ondule."""
    return BAS.t_de(kara(x)-.35) if abs(x) < KW else 0
def toitbas():
    S, R, D = Lot(m_tuile()), Lot(m_rang()), Lot(or_("disque", trait=0, ao=.2)); R.fixe = True; B, E, C = Lot(nuit("rive", trait=0)), Lot(laque("chevron", rgb(170, 34, 42), trait=0, ao=1.2)), Lot(or_("filet", trait=0, ao=.2)); H = Lot(m_rang()); G = Lot(or_(ao=.4)); LX = Lot(laque("hafu", axe="x"))
    versants(BAS, S, R, D, B, E, C, 1.0, sous=.42, debut=bas_t0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            c, u = {(-1,-1): (0,-1), (1,-1): (0,1), (1,1): (2,-1), (-1,1): (2,1)}[(sx, sy)]; P = [BAS.p(c, u, t) for t in (.10, .2, .35, .5, .7, .9, 1.0)]; chaine(H, P, .34, [.95, .8, .75, .75, .75, .75, .75], n=11)
            P = [BAS.p(c, u, t)+V((0, 0, .15)) for t in (.0, .05, .10)]; chaine(H, [P[0]+V((sx*.35, sy*.35, .35)), P[1]+V((0, 0, .05)), P[2]], .24, [.35, .55, .62]); 
    # fronton ondule de l'entree
    pignon(kara, KW, KY, -14.4, S, R, D, B, C, n=10, dos=lambda x: -(BAS.Y(BAS.t_de(kara(x)-.4)))+.3 if kara(x) > 18.7 else -21.5)
    chaine(H, [(0, KY-.1, kara(0)+.15), (0, -20, kara(0)+.12), (0, -15.2, kara(0)+.12)], .42, .8)
    bandeau(LX, kara, KW+.1, KY-.02, .34, 1.15, .75, 20); bandeau(G, kara, KW+.15, KY-.18, .1, .22, .2, 20, dz=-.3); bandeau(G, lambda x: kara(x)-(1.0+(-.38)*(abs(x)/KW)**1.5), KW-.05, KY-.18, .1, .16, .14, 20)
    gegyo(G, (0, KY-.25, kara(0)-1.35), 1.05); [gegyo(G, (s*5.3, KY-.22, kara(5.3)-1.2), .62) for s in (-1, 1)]; [ferrure(G, (s*KW*.93, KY-.2, kara(KW*.93)-.72), .7, .5) for s in (-1, 1)]
    for i in range(9): y = KY+.7+i*.72; E.tuyau([(x, y, kara(x)-.62) for x in [KW*.95*(q/7-1) for q in range(15)]], .16, 4)
    LQ, NU, GF, br = Lot(laque(ao=2)), Lot(nuit()), Lot(or_('orfin', trait=0, ao=.2)), Lot(laque('console', rgb(178, 34, 40))); so = porche(LQ, LX, NU, G, GF, br)
    # noshi : bandeau au pied de l'etage
    for s in (-1, 1): H.boite((0, s*11.05, 26.0), (34.6, .9, .7)); H.boite((s*17.05, 0, 26.0), (.9, 22.6, .7))
    produire("PavillonVIP_ToitBas", objets(S, R, D, B, E, C, H, G, LX, LQ, NU, GF, br, so), contour=0, lisse=50, vues={"": dict(cible=(0, 0, 20), distance=82, azimut=24, hauteur=20, perso=(0, -27, 0)), "_b": dict(cible=(0, -18, 18), distance=36, azimut=-20, hauteur=-10, perso=(0, -27, 0))})

def toithaut():
    S, R, D = Lot(m_tuile()), Lot(m_rang()), Lot(or_("disque", trait=0, ao=.2)); R.fixe = True; B, E, C = Lot(nuit("rive", trait=0)), Lot(laque("chevron", rgb(170, 34, 42), trait=0, ao=1.2)), Lot(or_("filet", trait=0, ao=.2)); H = Lot(m_rang()); G = Lot(or_(ao=.4)); LQ, LX, NU = Lot(laque(ao=1.5)), Lot(laque("hafu", axe="x")), Lot(nuit()); K = Lot(mat("lattis", rgb(74, 30, 44), trait=0)); lu = Lot(LQ.m)
    slab = Lot(mat("panneau", rgb(150, 28, 44), trait=.03, ao=1.6, motif=m_laque(rgb(188, 52, 58))))
    gold = Lot(mat('feuille', OR, ombre=OR_OMBRE, trait=.03, ao=1.6, pinceau=0, motif=lambda N, c: N.mel(N.math('MAXIMUM', lignes(N, N.math('ADD', N.axes()[0], N.axes()[1]), 1.3, .05), lignes(N, N.axes()[2], 1.3, .05)), N.mel(N.seuil(N.bruit(.7, 2), .55, .03), c, OR_VIEUX), OR_OMBRE)))
    # etage : balcon, colonnes, fenetres
    EX, EY = 15.6, 9.6; gold.boite((0, 0, 29.8), (2*EX, 2*EY, 7.2)); NU.boite((0, 0, 26.6), (36.2, 24.2, .4)); G.boite((0, 0, 26.42), (36.5, 24.5, .16))
    fac = [(Travee((0, -EY), 0), 2*EX, 5), (Travee((0, EY), 180), 2*EX, 5), (Travee((EX, 0), 90), 2*EY, 3), (Travee((-EX, 0), 270), 2*EY, 3)]
    for t, L, n in fac:
        q = L/n
        for i in range(n+1): LQ.tour([(.5, 26.7), (.46, 33.1)], 8, t.P(-L/2+q*i, 0, 0)) if i < n else None; [G.boite(t.P(-L/2+q*i, .46, z), (.7, .2, .4), (0, 0, t.g)) for z in (27.1, 31.9)]
        LX.boite(t.P(0, 0, 32.3), (L+.8, 1.0, .5), (0, 0, t.g)); LX.boite(t.P(0, 0, 27.7), (L, .7, .3), (0, 0, t.g))
        for i in range(n):
            x = -L/2+q*(i+.5); W, h = q-1.7, 3.7; lu.boite(t.P(x, .02, 29.85), (W, .5, h), (0, 0, t.g))
            for s in (-1, 1): t.boite(NU, x+s*W/2, .1, 29.85, .26, .7, h+.3); t.boite(NU, x, .1, 29.85+s*h/2, W+.5, .72, .26)
            for j in range(1, 4): t.boite(K, x-W/2+W*j/4, .22, 29.85, .13, .3, h)
            for z in (-.7, .7): t.boite(K, x, .2, 29.85+z, W, .3, .13)
        # garde-corps
        a = {0: (17.6, 11.6), 180: (17.6, 11.6), 90: (11.6, 17.6), 270: (11.6, 17.6)}[t.g]; T = Travee((0, 0), t.g); m = 7 if t.g in (0, 180) else 5
        for i in range(m): x = -a[0]+2*a[0]*i/m; LQ.boite(T.P(x, a[1], 27.6), (.3, .3, 1.7), (0, 0, t.g)); G.tour([(.2, 28.4), (.27, 28.7), (.04, 29.05)], 5, T.P(x, a[1], 0))
        for z, r in ((28.3, .15), (27.75, .09), (27.2, .09)): LQ.boite(T.P(0, a[1], z), (2*a[0]+(1.2 if z > 28 else 0), 2*r, 2*r), (0, 0, t.g))
    # grand toit
    versants(HAUT, S, R, D, B, E, C, TB, sous=.40, dt=3)
    zt = HAUT.z; XG = 15.9; XM = 14.2
    for sy in (-1, 1):
        n0 = len(S.v); S.grille(lambda a, b: V((XG*(2*a-1), sy*HAUT.Y(TB-.03+(1.03-TB)*b), zt(TB-.03+(1.03-TB)*b)+.03-.45*max(0, 1-b*5))), 6, 5, .5); S.w[n0:] = [11+x*12 for x in S.w[n0:]]
        for i in range(23): x = -XG+.35+(2*XG-.7)*i/22; rang(R, D, [(x, sy*HAUT.Y(t), zt(t)+.03) for t in [TB-.02+(.97-TB+.02)*j/3 for j in range(4)]], (1, 0, 0), disque=abs(x) > XM)
    for sx in (-1, 1):
        for sy in (-1, 1):
            c, u = {(-1,-1): (0,-1), (1,-1): (0,1), (1,1): (2,-1), (-1,1): (2,1)}[(sx, sy)]; P = [HAUT.p(c, u, t) for t in (.07, .15, .25, .37, TB)]; chaine(H, P, .32, [.9, .75, .7, .7, .7], n=8); Q = [HAUT.p(c, u, t)+V((0,0,.15)) for t in (0, .035, .07)]; chaine(H, [Q[0]+V((sx*.35, sy*.35, .35)), Q[1]+V((0,0,.05)), Q[2]], .24, [.35, .55, .62])
            chaine(H, [(sx*(XG-1.5), sy*HAUT.Y(t), zt(t)+.1) for t in (TB-.04, .65, .8, .97)], .3, .65)
        # pignons lateraux
        gt = [TB-.02+(1.0-TB+.02)*i/6 for i in range(7)]; b = ((0, sx, 0), (0, 0, 1)); prof = [(-HAUT.Y(t), zt(t)) for t in gt]; prof += [(-y, z) for y, z in reversed(prof[:-1])]
        slab.plaque([(y*sx, z-.3) for y, z in prof], .4, ((sx*(XM-.1), 0, 0), *b)); n = len(prof)
        for l, e, h0, h1, dx in ((LX, .3, .1, 1.05, 0), (G, .12, .06, .28, .18), (G, .12, .92, 1.1, .18)): l.plaque([(y*sx, z-h0) for y, z in prof]+[(y*sx*.985, z-h1-.12*(i in (0, n-1))) for i, (y, z) in reversed(list(enumerate(prof)))], e, ((sx*(XG+.02+dx), 0, 0), *b))
        gegyo(G, (sx*(XG+.35), 0, zt(1)-1.3), 1.15, b); [gegyo(G, (sx*(XG+.3), s*4.6, zt(1-4.6/16.6)-1.15), .6, b) for s in (-1, 1)]
        for y in (-4.5, -3, -1.5, 0, 1.5, 3, 4.5): h = zt(1-abs(y)/16.6)-zt(TB)-1.0; G.boite((sx*(XM+.15), y, zt(TB)+h/2), (.14, .16, h))
        for z in (.9, 2.0): L = 2*16.6*(1-HAUT.t_de(zt(TB)+z+.9)); G.boite((sx*(XM+.15), 0, zt(TB)+z), (.16, L, .16))
        LX.boite((sx*(XM+.2), 0, zt(TB)+.15), (.5, 16.4, .5))
    # faitage
    zr = lambda x: zt(1)+.05+.75*abs(x/16.6)**3; P = [(16.6*(i/8-1), 0, zr(16.6*(i/8-1))) for i in range(17)]; chaine(H, P, .62, 1.7, bas=.4); [C.ruban([(x, s*.80, z+.62) for x, _, z in P], .05, .1) for s in (-1, 1)]; [G.tour([(.4, 0), (.3, .16)], 8, (x, s*.6, zr(x)+1.12), axe=(0, s, 0), bouts='fin') for s in (-1, 1) for x in [-14+28*i/8 for i in range(9)]]
    # lucarnes chidori, devant et derriere
    n1 = [len(l.v) for l in (S, R, D, B, C, H, LX, G, slab)]; ls = (S, R, D, B, C, H, LX, G, slab); YF = -13.6; dos = lambda x: -(HAUT.Y(min(.99, HAUT.t_de(chi(x)-.35))))+.2
    pignon(chi, 6.4, YF, -5, S, R, D, B, C, n=6, dos=dos); chaine(H, [(0, YF-.1, chi(0)+.15), (0, dos(0)-.3, chi(0)+.1)], .4, .8); bandeau(LX, chi, 6.45, YF, .32, 1.1, .8, 12); bandeau(G, chi, 6.5, YF-.17, .1, .24, .2, 12, dz=-.3); bandeau(G, lambda x: chi(x)-1.05+.25*(abs(x)/6.4), 6.3, YF-.17, .1, .16, .14, 12); gegyo(G, (0, YF-.25, chi(0)-1.5), .95)
    slab.plaque([(-5.6, 31.8), (5.6, 31.8)]+[(x, chi(x)-.4) for x in (5.6, 4.2, 2.8, 1.4, 0, -1.4, -2.8, -4.2, -5.6)], .3, ((0, YF+1.0, 0), (1,0,0), (0,0,1))); soleil = fleur(G, (0, YF+.8, 34.2), 1.0, .2, 8)
    for x in (-3, -2, 2, 3): h = chi(x)-1.3-32.9; G.boite((x, YF+.8, 32.9+h/2), (.16, .14, h))
    for l, k in zip(ls, n1):    # copie arriere (demi-tour)
        v = l.v[k:]; fs = [g for g in l.f if g[0] >= k]; b = len(l.v)-k; l.f += [tuple(i+b for i in g) for g in fs]; l.v += [V((-p.x, -p.y, p.z)) for p in v]; l.i += l.i[k:]; l.u += l.u[k:]; l.w += l.w[k:]
    produire("PavillonVIP_ToitHaut", objets(S, R, D, B, E, C, H, G, LQ, LX, NU, K, slab, gold), [("", [lu.objet("lu")], A.LUEUR)], contour=0, lisse=50, vues={"": dict(cible=(0, 0, 32), distance=66, azimut=26, hauteur=14, sol=False, perso=False)})

def carpe(lot, L2, c, h, s):
    """poisson-flamme dore du faite, original : corps cambre, nageoires en flammes. s = cote ou pointe la queue."""
    x, y, z = c; q = lambda a, b: (x+s*a*h, y, z+b*h); P = [q(-.34, .12), q(-.10, .12), q(.10, .30), q(.12, .56), q(.0, .80), q(-.12, .98)]
    lot.tuyau(P, [.13*h, .19*h, .17*h, .12*h, .07*h, .03*h], 9, n=13, plat=.8); 
    for a in (-1, 1): L2.boule((x-s*.27*h, y+a*.12*h, z+.2*h), .035*h, cotes=6, rangs=4); lot.pointe((x+s*0, y+a*.12*h, z+.16*h), (x+s*.16*h, y+a*.36*h, z+.02*h), .07*h, 5, plat=.4, n=3)
    b = ((1,0,0), (0,0,1)); f = lambda pts, e: lot.plaque([(s*u*h, w*h) for u, w in pts], e, ((x, y, z), *b), bombe=e*.3, dos=True)
    f([(-.12,.95), (-.42,1.02), (-.34,1.16), (-.5,1.3), (-.2,1.24), (-.08,1.42), (.02,1.2), (.24,1.26), (.12,1.08), (.2,.94), (-.02,.9)], .07*h); f([(.18,.16), (.36,.2), (.28,.32), (.42,.44), (.26,.48), (.34,.66), (.18,.62), (.14,.76), (.04,.7), (.1,.4)], .06*h); lot.tuyau([q(-.30, .20), q(-.42, .24), q(-.50, .16)], [.05*h, .04*h, .01*h], 5); lot.tuyau([q(-.32, .04), q(-.42, .0), q(-.46, .06)], [.06*h, .04*h, .01*h], 5)
def ornements():
    G, GF, NU, LQ = Lot(or_(ao=.6)), Lot(or_("orfin", trait=0, ao=.3)), Lot(nuit()), Lot(laque()); lu = Lot(LQ.m); li = Lot(laque("lien", trait=0))
    zf = HAUT.z(1)+.05+.75
    for s in (-1, 1): carpe(G, NU, (s*15.0, 0, zf+1.25), 3.7, s); fleur(G, (s*17.0, 0, zf+.7), 1.05, .4, 6, ((0, s, 0), (0, 0, 1))); flamme(G, (s*16.75, 0, zf+1.2), 1.6, 1.8, .4, ((0, s, 0), (0, 0, 1)))
    # joyau-flamme central
    z = HAUT.z(1)+1.7; NU.boite((0, 0, z+.2), (2.4, 1.9, .7), haut=(.8, .8)); G.tour([(.9, z+.5), (1.0, z+.7), (.5, z+.9), (.75, z+1.25), (.62, z+1.8), (.28, z+2.2), (.04, z+2.7)], 12); [flamme(G, (s*.75, 0, z+.7), 1.7, .9, .2, ((1,0,0), (0,0,1))) for s in (-1, 1)]
    # tuiles d'angle : tetes de nuage, clochettes ; lanternes sous l'egout bas
    for T, k in ((BAS, 1.0), (HAUT, .9)):
        for sx in (-1, 1):
            for sy in (-1, 1):
                c, u = {(-1,-1): (0,-1), (1,-1): (0,1), (1,1): (2,-1), (-1,1): (2,1)}[(sx, sy)]; d = V((sx, sy, 0)).normalized(); e = V((-d.y, d.x, 0)); p = T.p(c, u, .10 if T is BAS else .07); flamme(G, p+d*.35+V((0,0,.1)), 2.1*k, 1.5*k, .35, (e, (0,0,1))); fleur(G, p+d*.62+V((0,0,.75*k)), .5*k, .16, 6, (e, (0,0,1)))
                p = T.p(c, u, 0)+d*.2+V((0,0,.65)); G.tuyau([p-d*.2, p+d*.5+V((0,0,.25)), p+d*.95+V((0,0,.95)), p+d*.6+V((0,0,1.4)), p+d*.3+V((0,0,1.15))], [.26*k, .24*k, .2*k, .14*k, .07*k], 7, n=10)
                p = T.p(c, u, .02)+V((0,0,-.6)); GF.tuyau([p, p+V((0,0,-.9))], .05, 4); G.tour([(.42*k, -2.0), (.46*k, -1.9), (.33*k, -1.4), (.26*k, -1.0), (.08, -.85)], 9, p); GF.plaque([(-.22,-2.9), (.22,-2.9), (.14,-2.1), (-.14,-2.1)], .06, (p, d, (0,0,1)), dos=True)
    def lanterne(c, r=.8, h=1.9):
        n = 6; lu.tour([(r*(.62+.38*sin(pi*(.08+.84*i/n))**.7)*(1 if i % 2 else 1.05), h*(i/n-.5)) for i in range(n+1)], 8, c)
        for s in (-1, 1): NU.tour(sorted([(r*.55, s*h*.5-.02), (r*.74, s*h*.49), (r*.74, s*h*.58), (r*.5, s*h*.62)], key=lambda q: q[1]), 10, c); G.tour([(r*.77, s*h*.535-.05), (r*.77, s*h*.535+.05)], 10, c, bouts=False) if False else None
        for z in (-.2, .2): li.tour([(r*1.0, h*z-.03), (r*1.045, h*z), (r*1.0, h*z+.03)], 8, c)
        GF.tuyau([V(c)+V((0,0,h*.6)), V(c)+V((0,0,h*.6+.75))], .05, 4); pompon(GF, li, (c[0], c[1], c[2]-h*.68), .9, .2, 6)
    for c, us in ((0, (-.86, -.64, .64, .86)), (1, (-.75, -.25, .25, .75)), (3, (-.75, -.25, .25, .75)), (2, (-.8, -.4, 0, .4, .8))):
        for u in us: lanterne(BAS.p(c, u, .09)+V((0,0,-2.6)))
    for s in (-1, 1): lanterne((s*6.3, -23.4, kara(6.3)-3.7), 1.0, 2.4)
    # corde sacree rouge et or sous le fronton, noeuds
    P = [(x, -21.35, 15.55-1.25*(1-(x/8.4)**2)) for x in [8.4*(i/12-1) for i in range(25)]]; corde(li, P, .3, 1.6, 2, 5); [pompon(G, li, (x, -21.4, 15.2-1.25*(1-(x/8.4)**2)), 1.3, .36, 10) for x in (-5.4, 5.4)]
    # frise de nuees dorees sur le bandeau d'etage, phenix-soleil du fronton
    for s in (-1, 1):
        for x in (-12.5, -7.5, -2.5, 2.5, 7.5, 12.5): nuage(GF, (x, s*11.55, 25.95), 2.0, .62, base=((-s,0,0), (0,0,1)), sens=1 if x < 0 else -1, n=8, cotes=3)
        for y in (-7.5, -2.5, 2.5, 7.5): nuage(GF, (s*17.55, y, 25.95), 2.0, .62, base=((0,s,0), (0,0,1)), sens=1 if y < 0 else -1, n=8, cotes=3)
    flamme(G, (0, KY-.25, kara(0)+.35), 2.5, 2.6, .5); fleur(G, (0, KY-.62, kara(0)+1.25), .75, .2, 6)
    flamme(G, (0, -13.85, chi(0)+.3), 2.0, 1.9, .4); fleur(G, (0, -14.12, chi(0)+1.0), .55, .16, 6); flamme(G, (0, 13.85, chi(0)+.3), 2.0, 1.9, .4, ((-1,0,0), (0,0,1)))
    produire("PavillonVIP_Ornements", objets(G, GF, NU, LQ, li), [("", [lu.objet("lu")], rgb(255, 170, 74))], contour=0, vues={"": dict(cible=(0, 0, 26), distance=80, azimut=24, hauteur=10, perso=(0, -27, 0))})
def choix_seul(d):
    if len(sys.argv) < 2: sys.exit("morceau a preciser : "+" ".join(d))
    choix(d)
NOMS = ("Socle", "Murs", "Plafond", "Fresque", "ToitBas", "ToitHaut", "Ornements")
def assemble():
    T = []
    for n in NOMS: T += A.importer(f"sortie/vip/PavillonVIP_{n}.glb")
    for o in T: o.name = o.name.split(".")[0]
    b = [o.matrix_world @ V(c) for o in T for c in o.bound_box]; print("BILAN PavillonVIP", [(o.name, A.triangles(o)) for o in T], [round(max(p[i] for p in b)-min(p[i] for p in b), 1) for i in range(3)], sum(A.triangles(o) for o in T))
    A.exporter(T, "sortie/vip/PavillonVIP.glb"); vues(T)
def vues(T=None):
    """VUES=face,entree,arriere,interieur : rendus de controle a partir du GLB assemble."""
    T = T or A.importer("sortie/vip/PavillonVIP.glb"); q = (os.environ.get("VUES") or "face,entree,arriere,interieur").split(","); r = lambda s, **k: A.rendu(f"rendus/vip/PavillonVIP{s}.png", **k) if (s[1:] or "face") in q else None
    r("", cible=(0, 0, 19.5), distance=100, azimut=24, hauteur=9, perso=(5, -29, 0)); r("_entree", cible=(0, -16, 12), distance=42, azimut=-14, hauteur=1, perso=(3, -27, 0)); r("_arriere", cible=(0, 0, 19), distance=100, azimut=208, hauteur=18, perso=(0, 27, 0))
    if "interieur" in q: interieur(T, r)
def interieur(T, r):
    """vue interieure : on ajoute l'eclairage que feront les lanternes du jeu."""
    for c, e in (((0, -2, 13), 5200), ((-16, 0, 12), 2200), ((16, 0, 12), 2200), ((0, 12, 10), 2600)): l = bpy.data.lights.new("p", "POINT"); l.energy = e; l.color = (1, .78, .52); l.shadow_soft_size = 2; o = bpy.data.objects.new("p", l); o.location = c; bpy.context.scene.collection.objects.link(o)
    r("_interieur", cible=(0, 6, 9.0), distance=22, azimut=8, hauteur=1, focale=20, sol=False, perso=(5, -1, 2), echantillons=64)
choix_seul(dict(Socle=socle, Murs=murs, Plafond=plafond, Fresque=fresque, ToitBas=toitbas, ToitHaut=toithaut, Ornements=ornements, assemble=assemble, vues=vues))
