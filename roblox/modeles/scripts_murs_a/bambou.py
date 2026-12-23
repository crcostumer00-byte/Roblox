from commun import *
A.vider(); R = random.Random(5)
V1, V2, V3, V4 = rgb(122, 178, 66), rgb(92, 148, 62), rgb(164, 194, 84), rgb(214, 186, 88); PALE = rgb(236, 226, 156); CORDE = rgb(250, 214, 142); FE = rgb(74, 138, 66)
def fibre(N, c):     # stries verticales, voile clair et taches
    x = N.bruit(3.2, 1, (1, 1, .05)); l = N.math("SUBTRACT", 1, N.seuil(N.math("ABSOLUTE", N.math("SUBTRACT", x, .5)), .014, .006)); c = N.mel(N.math("MULTIPLY", l, .45), c, rgb(60, 92, 46))
    v = N.seuil(N.bruit(1.5, 2, (1, 1, .22)), .60, .02); return N.mel(N.math("MULTIPLY", v, .38), c, PALE)
def eclat(motif, cx, r):   # reflet vertical dessine sur chaque tige
    def f(N, c):
        c = motif(N, c); x, y, z = N.axes(); d = N.math("ABSOLUTE", N.math("SUBTRACT", x, cx-r*.38)); m = N.math("SUBTRACT", 1, N.seuil(d, r*.13, .02))
        m = N.math("MULTIPLY", m, N.seuil(N.bruit(.9, 1, (.2, .2, 1)), .42, .02)); return N.mel(N.math("MULTIPLY", m, .75), c, rgb(240, 240, 176))
    return f
noeud = M("noeud", PALE, trait=.05, ao=.4, usure=.5, pinceau=0); coupe = M("coupe", rgb(244, 220, 150), trait=.05, ao=.6, pinceau=0, sol=False); trou = M("trou", rgb(92, 62, 48), trait=0, pinceau=0, ao=.4, sol=False)
def torsade(N, c):
    x, y, z = N.axes(); s = N.math("FRACT", N.math("MULTIPLY", N.math("ADD", N.math("ADD", x, N.math("MULTIPLY", z, 1.0)), N.math("MULTIPLY", y, .5)), 3.4)); return N.mel(N.math("SUBTRACT", 1, N.seuil(s, .26, .05)), c, rgb(176, 112, 62))
corde = M("corde", CORDE, motif=torsade, trait=.04, ao=.5, pinceau=0, usure=0, sol=False); feuillu = M("feuillu", FE, trait=.04, ao=.4, usure=.6, sol=False); feuillu2 = M("feuillu2", rgb(140, 176, 66), trait=.04, ao=.4, usure=.6, sol=False)
def tige(cx, cy, r, z0, z1, noeuds, mat, pente=1.0, cotes=10, penche=0, sens=0, mn=None):
    """Tige creuse : entre-noeuds legerement cintres, bourrelets clairs, coupe en biseau vers l'avant."""
    mn = mn or noeud; zs = [z0]+[n for n in noeuds if z0+.3 < n < z1-.5]+[z1]; an = [(r*.98, z0)]
    for a, b in zip(zs, zs[1:]):
        if a > z0: an += [(r*1.0, a+.1)]
        an += [(r*.93, (a+b)/2)] + ([(r*1.0, b-.12)] if b < z1 else [(r*.96, b)])
    n = cotes; f, v = [], []
    dz = lambda x, y, k: pente*(y*math.cos(sens)+x*math.sin(sens))*k
    for q, z in an: v += [(q*math.cos(2*math.pi*i/n), q*math.sin(2*math.pi*i/n), z+(dz(q*math.cos(2*math.pi*i/n), q*math.sin(2*math.pi*i/n), 1) if z == z1 else 0)) for i in range(n)]
    ri = r*.68; m = len(an)
    v += [(ri*math.cos(2*math.pi*i/n), ri*math.sin(2*math.pi*i/n), z1+dz(ri*math.cos(2*math.pi*i/n), ri*math.sin(2*math.pi*i/n), 1)) for i in range(n)]
    v += [(ri*.9*math.cos(2*math.pi*i/n), ri*.9*math.sin(2*math.pi*i/n), z1-r*pente-.35) for i in range(n)]
    f = [tuple(range(n))[::-1]]+[(j*n+i, j*n+(i+1) % n, (j+1)*n+(i+1) % n, (j+1)*n+i) for j in range(m+1) for i in range(n)]+[tuple(range((m+1)*n, (m+2)*n))]
    o = A.maillage("tige", v, f, mat); o.data.materials.append(coupe); o.data.materials.append(trou)
    for p in o.data.polygons:
        i = min(p.vertices)//n; p.material_index = 1 if i == m-1 and len(p.vertices) == 4 else 2 if i >= m else 0
    piece = [lisser(o, 40)]
    for z in zs[1:-1]: piece.append(lisser(tour("noeud", [(r*.9, z-.15), (r*1.12, z-.05), (r*1.12, z+.06), (r*.9, z+.13)], mn, n), 60))
    for q in piece: q.data.transform(Matrix.Translation((cx, cy, 0)) @ Matrix.Translation((0, 0, z0)) @ Matrix.Rotation(math.radians(penche), 4, 'Y') @ Matrix.Translation((0, 0, -z0)))
    return piece
def feuille_b(p, a, l, w, mat, av=.3):
    """Feuille lanceolee pliee le long de la nervure."""
    p = Vector(p); d = Vector((math.cos(a), -av, math.sin(a))).normalized(); s = Vector((-math.sin(a), 0, math.cos(a)))
    def f(u, v): k = math.sin(math.pi*min(1, v*.86+.14)**.75)*w; q = p+d*l*v+s*(u-.5)*2*k*(1 if v < 1 else .05); q.y += -.05+abs(u-.5)*.22*k*2+.0; q.z -= .22*l*v*v; return q
    return feuille("feuille", f, 2, 4, .05, mat)
N = 14; PAS = 18/N; TIGES = []
for i in range(N):
    r = PAS/2*R.uniform(.97, 1.04); r = min(r, .66); x = -9+PAS*(i+.5); x = max(-9+r, min(9-r, x)); z1 = [12.2, 11.4, 12.6, 11.9, 12.9, 11.6, 12.3, 11.3, 12.5, 11.8, 12.8, 11.5, 12.4, 11.9][i]; TIGES.append((x, R.uniform(-.1, .1), r, z1-.55, R.uniform(-.5, .5)))
def mur():
    p = []
    for i, (x, y, r, z1, pen) in enumerate(TIGES):
        c = [V1, V2, V1, V3, V2, V1, V4, V2, V1, V3, V1, V2, V3, V1][i]; m = M(f"b{i}", c, motif=eclat(fibre, x, r), trait=.05, ao=.8, pinceau=.12, usure=.0)
        z = R.uniform(1.0, 2.6); ns = []
        while z < z1: ns.append(z); z += R.uniform(2.2, 3.1)
        ns = [n+(.65 if abs(n-9.35) < .5 or abs(n-2.9) < .5 else 0) for n in ns]; p += tige(x, y, r, 0, z1, ns, m, pente=1.05, penche=pen, sens=R.uniform(-.35, .35))
    mr = M("rail", rgb(170, 122, 66), motif=fibre, trait=.05, ao=.6, usure=.4)
    for k, zr in enumerate((2.9, 9.35)):      # traverse de bambou et ligatures en croix
        q = tige(0, 0, .36, -8.9, 8.8, [-6.2, -3.4, -.4, 2.7, 5.6], mr, pente=0, cotes=10)
        for o in q: o.data.transform(Matrix.Translation((0, -.82, zr)) @ Matrix.Rotation(math.radians(90), 4, 'Y')); 
        p += q
        for i in range(N-1):
            x = (TIGES[i][0]+TIGES[i+1][0])/2
            if (i+k) % 2 == 0:
                for s in (-1, 1): p.append(cordon("lien", [(x-.42, -.42, zr-s*.52), (x-.3, -1.08, zr-s*.34), (x, -1.24-.05*s, zr), (x+.3, -1.08, zr+s*.34), (x+.42, -.42, zr+s*.52)], .1, corde, cotes=6))
        for d in (-.13, .13): p.append(cordon("dos", [(-9.0, .1, zr+d)]+[(TIGES[j//2][0]+(PAS/2 if j % 2 else 0), .70+(-.14 if j % 2 else 0), zr+d) for j in range(0, 2*N-1)]+[(9.0, .1, zr+d)], .1, corde, cotes=5))
    # gros noeud au centre, bouts qui pendent
    for s in (-1, 1): p += [cordon("boucle", [(0, -1.2, 9.35), (s*.7, -1.4, 9.9), (s*1.25, -1.35, 9.55), (s*.75, -1.3, 9.1), (0, -1.25, 9.3)], .15, corde, cotes=8), cordon("bout", [(0, -1.3, 9.3), (s*.3, -1.45, 8.6), (s*.35, -1.2, 7.9), (s*.6, -1.1, 7.2)], [.14, .14, .13, .17], corde, cotes=8)]
    p.append(lisser(A.boule("noeud", (0, -1.32, 9.35), .3, corde, (1.1, .8, 1), 2), 60))
    # jeunes feuilles
    for x, z, sens in ((-7.3, 6.6, 1), (-3.4, 11.0, -1), (3.6, 6.3, 1), (6.9, 10.7, 1), (-5.2, 1.4, 1), (7.4, 4.6, -1)):
        p.append(cordon("rameau", [(x, -.5, z-.5), (x+sens*.25, -.8, z), (x+sens*.6, -.95, z+.25)], [.07, .05, .04], feuillu, cotes=5))
        for j, a in enumerate((70, 25, -20, -65)): p.append(feuille_b((x+sens*(.3+.1*j), -.85-.03*j, z+.12), math.radians(a if sens > 0 else 180-a), 1.65-.12*j, .24, feuillu if j % 2 else feuillu2))
    return p
# --- debris
def db(nom, c): return M(nom, c, motif=lambda N, k: facettes(N, fibre(N, k), A.assombrir(c, .84, (1, 1, .95)), 1.6, .52, 3), ombrage=False, trait=.05, ao=.4, pinceau=0, usure=.4)
g1, g2, g3 = db("g1", V1), db("g2", V2), db("g3", V3); dn = M("dn", PALE, ombrage=False, trait=.05, ao=.3, pinceau=0); dc = M("dc", rgb(240, 214, 142), ombrage=False, trait=.05, ao=.5, pinceau=0, motif=lambda N, c: fibre(N, c)); dco = M("dco", CORDE, motif=torsade, ombrage=False, trait=.04, ao=.3, pinceau=0, usure=0)
def tuyau(r, L, a0, a1, n, graine, mat, dents=.5, ep=.24, zs=(0, .35, .65, 1), courbe=0):
    """Troncon creux ou fendu, bouts en echardes ; exterieur vert, interieur creme."""
    q = random.Random(graine); plein = a1-a0 >= 359; m = n if plein else n+1; H = [(-L/2-q.uniform(-.3, 1)*dents*(1.5 if i % 2 else .1), L/2+q.uniform(-.3, 1)*dents*(1.5 if i % 2 == 0 else .1)) for i in range(m)]; v = []; k = len(zs)
    for rr in (r, r*(1-ep)):
        for t in zs:
            for i in range(m): a = math.radians(a0+(a1-a0)*i/n); z = H[i][0]+(H[i][1]-H[i][0])*t; v.append((rr*math.cos(a), rr*math.sin(a)+courbe*z*z, z))
    f = []; E = k*m
    for i in range(n):
        j = (i+1) % m
        for t in range(k-1): f += [(t*m+i, t*m+j, (t+1)*m+j, (t+1)*m+i), (E+t*m+j, E+t*m+i, E+(t+1)*m+i, E+(t+1)*m+j)]
        f += [(j, i, E+i, E+j), ((k-1)*m+i, (k-1)*m+j, E+(k-1)*m+j, E+(k-1)*m+i)]
    if not plein:
        for t in range(k-1): f += [(t*m, (t+1)*m, E+(t+1)*m, E+t*m), (t*m+n, E+t*m+n, E+(t+1)*m+n, (t+1)*m+n)]
    o = A.maillage("tuyau", v, f, mat); o.data.materials.append(dc)
    for p in o.data.polygons: p.material_index = 0 if all(x < E for x in p.vertices) else 1
    return o
def anneau(r, z, n=9): return tour("n", [(r*.9, z-.12), (r*1.14, z-.03), (r*1.12, z+.06), (r*.9, z+.13)], dn, n)
def tourner(L, rot): return [deformer(o, lambda v: Matrix.Rotation(math.radians(rot), 3, 'Y') @ v) for o in L]
def d1(): return tourner([tuyau(.52, 2.1, 0, 360, 9, 1, g1, .45), anneau(.52, .1)], 24)
def d2(): return tourner([deformer(tuyau(.62, 2.4, -200, 10, 6, 4, g3, .5, .2), lambda v: (v.x, v.y, v.z))], 68)
def d3(): return tourner([tuyau(.5, 2.7, -130, -50, 3, 7, g2, .45, .22, (0, .25, .5, .75, 1), .12)], -35)
def d4():
    a, b = tuyau(.36, 1.8, 0, 360, 7, 9, g1, .3, .3, (0, 1)), tuyau(.36, 1.6, 0, 360, 7, 12, g2, .3, .3, (0, 1)); a.location.x = -.36; b.location = (.36, .05, .15)
    return tourner([a, b]+[tour("c", [(.1, z-.09), (.12, z+.09)], dco, 8) for z in ()]+[cordon("l", [(.8*math.cos(t), .46*math.sin(t), z+.04*k) for k, t in enumerate([i*math.pi/3 for i in range(7)])], .1, dco, cotes=4) for z in (-.15, .1)], 15)
def d5(): return tourner([tuyau(.5, 1.0, 0, 360, 8, 21, g3, .35, .24, (0, 1)), anneau(.5, -.15, 8)]+[feuille_b((.3, -.45, .1), math.radians(a), 1.4, .24, FD, .3) for a in (30, -25)], -30)
FD = M("fd", FE, ombrage=False, trait=.04, ao=.3, pinceau=0, usure=.6)
terminer("bambou", mur, [d1, d2, d3, d4, d5], contour=.11, lisse=40, dos=True)
