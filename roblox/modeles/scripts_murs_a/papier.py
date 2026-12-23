from commun import *
A.vider(); R = random.Random(4)
SOMBRE = A.BOIS_SOMBRE; BLANC = A.CREME; KUMI = rgb(128, 78, 52)
FIL = A.assombrir(SOMBRE, .6)
# --- peinture sur le washi : grand soleil rose, branche de cerisier a l'encre, fibres
T = Toile(-9, 9, 0, 12)
for _ in range(260):
    x, z, a, l = R.uniform(-9, 9), R.uniform(0, 12), R.uniform(0, 6.3), R.uniform(.15, .5)
    T.ligne([(x, z), (x+l*math.cos(a), z+l*math.sin(a)), (x+l*1.7*math.cos(a+.6), z+l*1.7*math.sin(a+.6))], rgb(220, 178, 126), .035)
T.rond(-3.6, 7.6, 2.75, rgb(232, 74, 60))
for i in range(5): T.poly([(-7, 5.55+i*.36), (0, 5.55+i*.36), (0, 5.55+i*.36+.03+.05*(4-i)), (-7, 5.55+i*.36+.03+.05*(4-i))], BLANC)
def branche(p, l, l2): T.ligne(p, A.ENCRE_CHAUDE, l, l2)
branche([(-9, 3.0), (-7.4, 4.1), (-6, 4.5), (-4.3, 5.7), (-2.6, 6.0), (-.9, 7.2), (.6, 7.4)], .42, .07)
branche([(-6, 4.5), (-4.8, 4.2), (-3.2, 4.4), (-1.8, 3.9)], .22, .05); branche([(-4.3, 5.7), (-4.2, 7.0), (-3.4, 8.2)], .2, .05); branche([(-7.4, 4.1), (-7.5, 5.6), (-6.7, 6.8)], .2, .05)
def fleur(x, z, r, a=0, c=A.FLEUR_CLAIRE):
    for k in range(5):
        t = a+k*2*math.pi/5; ux, uz = math.cos(t), math.sin(t); f = lambda u, w: (x+r*(ux*u-uz*w), z+r*(uz*u+ux*w))
        T.poly([f(0, 0), f(.45, -.36), f(.85, -.34), f(1.05, -.14), f(.92, 0), f(1.05, .14), f(.85, .34), f(.45, .36)], c, A.ENCRE_CHAUDE, .05)
    T.rond(x, z, r*.2, A.ROUGE)
for x, z, r in ((-1.8, 3.9, .55), (-3.3, 4.7, .6), (.6, 7.4, .6), (-.9, 7.0, .5), (-3.4, 8.3, .6), (-4.5, 6.7, .5), (-6.7, 6.9, .6), (-7.6, 5.3, .48), (-5.6, 4.9, .5), (-2.5, 6.4, .52)): fleur(x, z, r, R.random()*6)
for _ in range(14):
    x, z, a = R.uniform(-1, 8.5), R.uniform(2.4, 8), R.random()*6; u, w = math.cos(a), math.sin(a)
    T.poly([(x+.26*(u*p-w*q), z+.26*(w*p+u*q)) for p, q in ((-1, 0), (-.2, .5), (.8, .35), (.55, 0), (.8, -.35), (-.2, -.5))], A.FLEUR_CLAIRE, A.ENCRE_CHAUDE, .035)
papier = M("papier", BLANC, motif=lambda N, c: T.sur(N, c), trait=.045, pinceau=.04, ao=.5, sol=False, haut=rgb(226, 160, 160), hauteur=(4, 14), usure=0, ombre=rgb(196, 142, 150))
bois = M("bois", SOMBRE, motif=veines(FIL, (1, 1, .1)), trait=.05, ao=.6); boish = M("boish", SOMBRE, motif=veines(FIL, (.1, 1, 1)), trait=.05, ao=.6); kumi = M("kumi", KUMI, trait=.04, ao=.5)
nu = M("nu", rgb(255, 232, 196), trait=.045, pinceau=0, ao=.4, sol=False, usure=0, ombre=rgb(196, 142, 150))
B, H = 2.3, 11.4                                  # bas et haut de la zone de papier
PAN = [(-8.5, -2.95), (-2.95, 2.95), (2.95, 8.5)]
def mur():
    p = [A.boite("bas", (0, 0, .28), (18, .62, .56), boish, biseau=.07), A.boite("haut", (0, 0, 11.7), (18, .62, .6), boish, biseau=.07)]
    p += [A.boite("poteau", (s*8.72, 0, 6), (.56, .6, 11.6), bois, biseau=.07) for s in (-1, 1)]
    # trous : (panneau) contours dechires
    trous = [dechire([(4.2, 9.6), (5.3, 10.7), (7.0, 10.5), (7.6, 9.1), (6.9, 7.4), (5.5, 6.9), (4.5, 7.9)], .24, .5, R),
             dechire([(-.9, 9.4), (-.1, 10.3), (.9, 9.9), (.8, 8.9), (0, 8.5)], .16, .4, R),
             dechire([(6.0, 4.6), (6.9, 5.1), (7.6, 4.5), (7.0, 3.5), (6.2, 3.6)], .16, .4, R),
             dechire([(-7.4, 9.7), (-6.6, 10.2), (-6.1, 9.4), (-6.8, 8.8)], .13, .35, R),
             dechire([(1.3, 4.7), (1.75, 4.9), (2.0, 4.45), (1.6, 4.15)], .06, .3, R)]
    p.append(plaque("washi", [(-8.6, B-.2), (8.6, B-.2), (8.6, H+.1), (-8.6, H+.1)], trous, .07, papier, y=.06))
    # lambeaux qui s'enroulent vers l'avant
    def lambeau(a, b, long, tour_, der=0):
        a, b = Vector((a[0], 0, a[1])), Vector((b[0], 0, b[1])); u = b-a; n = Vector((-u.z, 0, u.x)).normalized()
        def f(s, t):
            w = 1-.86*t**1.3; q = a+u*(.5+(s-.5)*w+der*t); an = t*tour_; r = long/tour_
            return q+n*(r*math.sin(an))+Vector((0, -.0-abs(r)*(1-math.cos(an)), 0))
        return feuille("lambeau", f, 2, 6, .06, nu)
    p += [lambeau((6.9, 7.3), (5.4, 6.8), -2.0, 2.3, .1), lambeau((4.1, 9.5), (4.5, 7.8), -1.5, 2.1), lambeau((5.4, 10.75), (7.0, 10.55), 1.7, 1.5, -.1), lambeau((7.6, 9.2), (7.1, 7.7), 1.1, 2.4),
          lambeau((.85, 8.9), (0, 8.45), -1.2, 2.4), lambeau((-.9, 9.3), (-.1, 8.55), -.8, 2), lambeau((7.0, 3.45), (6.2, 3.55), -1.0, 2.4), lambeau((-7.4, 9.6), (-6.8, 8.75), -.9, 2.2), lambeau((-6.1, 9.35), (-6.7, 8.75), -.7, 2.2)]
    for k, (a, b) in enumerate(PAN):
        y = -.06 if k == 1 else .0
        p += [A.boite("montant", (x, y, 6.2), (.34, .5, 11), bois) for x in (a+.17, b-.17)]
        p += [A.boite("traverse", ((a+b)/2, y, B-.15), (b-a, .46, .36), boish), A.boite("planche", ((a+b)/2, .02, 1.3), (b-a-.3, .22, 1.7), boish)]
        p += [A.boite("moulure", ((a+b)/2, -.12, 1.3), (b-a-1.5, .1, .8), kumi, biseau=.04)]
        for i in (1, 2):
            x = a+(b-a)*i/3
            if k == 2 and i == 1: p += [A.boite("k", (x, -.12, 4.55), (.17, .2, 4.1), kumi, rot=(0, 0, 0), biseau=0), A.boite("k", (x+.03, -.12, 11.05), (.17, .2, .7), kumi, biseau=0)]
            elif k == 2: p += [A.boite("k", (x, -.12, 5.0), (.17, .2, 5.2), kumi, biseau=0), A.boite("k", (x-.17, -.25, 8.35), (.17, .2, 1.7), kumi, rot=(-9, -11, 0), biseau=0), A.boite("k", (x, -.12, 10.9), (.17, .2, .9), kumi, biseau=0)]
            else: p.append(A.boite("k", (x, -.12, (B+H)/2), (.17, .2, H-B), kumi, biseau=0))
        for j in range(1, 6):
            z = B+(H-B)*j/6
            if k == 2 and j == 4: p += [A.boite("k", (a+.75, -.13, z), (1.4, .18, .17), kumi, biseau=0), A.boite("k", (b-.5, -.13, z), (.9, .18, .17), kumi, biseau=0)]
            elif k == 2 and j == 5: p += [A.boite("k", (a+.62, -.13, z), (1.1, .18, .17), kumi, biseau=0), A.boite("k", (b-.85, -.18, z-.12), (1.5, .18, .17), kumi, rot=(0, -9, 4), biseau=0)]
            else: p.append(A.boite("k", ((a+b)/2, -.13, z), (b-a-.3, .18, .17), kumi, biseau=0))
    for x in (-3.12, 3.12): p.append(A.cylindre("poignee", (x*.93, -.3, 5.6), .17, .12, nu, rot=(90, 0, 0), cotes=10, biseau=0))
    return p
# --- debris
G = Toile(-2, 2, -2, 2)
for _ in range(40):
    x, z, a = R.uniform(-2, 2), R.uniform(-2, 2), R.uniform(0, 6.3); G.ligne([(x, z), (x+.3*math.cos(a), z+.3*math.sin(a))], rgb(216, 174, 124), .04)
G2 = Toile(-2, 2, -2, 2); G2.rond(.7, .5, 1.1, rgb(232, 74, 60)); G2.ligne([(-1.6, -.9), (-.3, -.1), (1.4, .1)], A.ENCRE_CHAUDE, .2, .06)
dp = lambda t: M("dp", BLANC, motif=lambda N, c: facettes(N, t.sur(N, c), rgb(222, 180, 152), 2.2, .5), ombrage=False, trait=.05, pinceau=0, ao=.7, ombre=rgb(190, 134, 146))
d1, d2 = dp(G), dp(G2); dk = M("dk", KUMI, ombrage=False, trait=.05, ao=.4)
def froisse(l, h, amp, g, mat, courbe=0, n=5):
    r = random.Random(g)
    def f(u, v):
        bu = u in (0, 1); bv = v in (0, 1); x = (u-.5)*l+(r.uniform(-.13, .13)*l if bu or not bv else r.uniform(-.05, .05)); z = (v-.5)*h+(r.uniform(-.15, .15)*h if bv else r.uniform(-.06, .06))
        if bu and bv: x *= .72; z *= .75
        return Vector((x, courbe*(x*x+.4*z)+r.uniform(-amp, amp), z))
    return feuille("f", f, n, n, .05, mat)
def bouchon():
    o = A.boule("b", (0, 0, 0), .85, d1, detail=2); r = random.Random(5)
    for v in o.data.vertices: v.co *= r.uniform(.66, 1.12)
    return [o]
def rouleau():
    return [feuille("r", lambda u, v: Vector(((.18+.3*u)*math.cos(u*8.2)*(1+.1*v)+(u*1.3 if u > .8 else 0)*.6, (.18+.3*u)*math.sin(u*8.2), (v-.5)*2.6*(1-.25*u)+.35*u)), 14, 2, .05, d2)]
def treillis():
    r = random.Random(8); c = dechire([(-1.1, -1.1), (1.2, -.9), (1.0, 1.2), (-1.2, .9)], .2, .8, r)
    return [plaque("p", c, [], .06, d1, y=.12), A.boite("k", (-.1, 0, 0), (.17, .17, 3.0), dk, rot=(0, 4, 0), biseau=0), A.boite("k", (.1, -.05, .25), (2.7, .15, .17), dk, rot=(0, -3, 0), biseau=0)]
def ruban():
    return [feuille("s", lambda u, v: Vector((.45*math.sin(v*6.5)+(u-.5)*.75*(1-.8*abs(v*2-1)**3), .5*math.cos(v*6.5)*1.0+(u-.5)*.3, (v-.5)*2.75+(u-.5)*.4)), 1, 14, .05, d1)]
terminer("papier", mur, [lambda: [froisse(2.6, 2.3, .28, 3, d2, .12)], bouchon, treillis, rouleau, ruban], contour=.09, lisse=30, dos=True)
