from outils import *
R = random.Random(7)
def paille_mat(axe="x"):
    et = {"x": (.10, 1, 1), "z": (1, 1, .10)}[axe]
    def f(N, c):
        l = N.math("ABSOLUTE", N.math("SUBTRACT", N.bruit(3.6, 1, et), .5)); c = N.mel(N.math("MULTIPLY", N.math("SUBTRACT", 1.0, N.seuil(l, .02, .01)), .8), c, A.rgb(166, 100, 58))
        return N.mel(N.math("MULTIPLY", N.seuil(N.bruit(2.6, 1, et), .60, .02), .7), c, A.rgb(250, 216, 140))
    return A.matiere("paille"+axe, A.rgb(224, 172, 96), motif=f, trait=0, ao=.8, bas=A.OCRE, hauteur=(0, 3), encre=A.ENCRE_CHAUDE)
def tonneau():
    neuf(4); H = 4.1; n = 15; L = Lot(); rr = lambda z: 1.32+.40*sin(pi*(.06+.88*z/H))
    for k in range(n):      # douves une par une
        a0, a1 = 2*pi*k/n+.018, 2*pi*(k+1)/n-.018; zb = R.uniform(0, .03); zt = H-R.uniform(0, .07); d = R.uniform(-.015, .015); v = []; m = 7
        for i in range(m):
            z = zb+(zt-zb)*i/(m-1); r = rr(z)+d; v += [(q*cos(a), q*sin(a), z) for q, a in ((r, a0), (r+.03, (a0+a1)/2), (r, a1), (r-.2, a1), (r-.2, a0))]
        f = [(i*5+j, i*5+(j+1) % 5, i*5+5+(j+1) % 5, i*5+5+j) for i in range(m-1) for j in range(5)]+[(4, 3, 2, 1, 0), tuple(m*5-5+j for j in range(5))]; L.met(v, f, None, R.random()**1.5)
    o = [L.objet("douves", M("bois"))]; F = Lot()
    for z, e in ((.55, .30), (1.35, .24), (2.75, .24), (3.52, .30)):
        F.tour([(rr(z-e/2)-.02, z-e/2), (rr(z-e/2)+.075, z-e/2+.02), (rr(z+e/2)+.075, z+e/2-.02), (rr(z+e/2)-.02, z+e/2)], 24, bas=False, haut=False)
        a = -1.1+z*.35; q = T3((rr(z)+.08)*cos(a), (rr(z)+.08)*sin(a), z) @ R3(z=math.degrees(a)) @ R3(y=90); F.tour([(.08, 0), (.05, .06)], 6, q @ T3(0, -.12, 0)); F.tour([(.08, 0), (.05, .06)], 6, q @ T3(0, .12, 0))
    o.append(F.objet("cercles", M("fer"))); C = Lot(); r = rr(H)-.2
    for i in range(5):      # couvercle : planches
        x0, x1 = -r+2*r*i/5+.02, -r+2*r*(i+1)/5-.02; g = lambda x: max(0, r*r-x*x)**.5; q = [(x, -g(x)) for x in (x0, (x0+x1)/2, x1)]+[(x, g(x)) for x in (x1, (x0+x1)/2, x0)]
        z = H-.20+R.uniform(-.02, .02); C.met([(x, y, z-.1) for x, y in q]+[(x, y, z) for x, y in q], [tuple(range(6, 12))]+[(j, (j+1) % 6, 6+(j+1) % 6, 6+j) for j in range(6)], None, R.random())
    C.boite((0, 0, H-.08), (.42, 2*r*.93, .2), None, (0, 0, 90), .8, .05); o.append(C.objet("couvercle", M("clairy")))
    o += corde("corde", [(1.74*cos(2*pi*i/40), 1.74*sin(2*pi*i/40), 3.13+.05*sin(6*pi*i/40)) for i in range(41)], .14, M("corde"), pas=.7, brins=2, cotes=5)
    # etiquette de papier + louche posee
    e = Lot(); e.grille([[((rr(z)+.10)*cos(-pi/2+a), (rr(z)+.10)*sin(-pi/2+a), z) for z in (1.52, 2.05, 2.58)] for a in (-.42, -.2, 0, .2, .42)]); et = e.objet("etiquette", M("creme")); et.modifiers.new("s", "SOLIDIFY").thickness = .04; o.append(et)
    o.append(grave("酒", .92, .05, M("encre"), (0, -rr(2)-.17, 2.05), res=2))
    P = Lot(); q = T3(.35, -.35, H+.02); P.tour([(.34, 0), (.36, .5), (.29, .5), (.27, .12)], 12, q, haut=True); P.fil([(.35+.3, -.35+.1, H+.36), (1.3, .15, H+.42), (2.15, .5, H+.50)], [.06, .055, .05], 6); o.append(P.objet("louche", M("bambou")))
    fini("Tonneau", o, dict(cible=(0, 0, 2.3), distance=13, azimut=22, hauteur=18, perso=(-4.2, 0, 0)), contour=.045)
def caisse():
    neuf(3); W, D, H = 3.4, 2.5, 2.2; L = Lot(); K = Lot(); N_ = Lot()
    for i in range(4):
        z = .28+i*.5
        for s in (-1, 1):
            L.boite((R.uniform(-.03, .03), s*(D/2-.08), z), (W-.05, .13, .44), None, (0, R.uniform(-.8, .8), 0), R.random(), .03); K.boite((s*(W/2-.08), R.uniform(-.02, .02), z), (.13, D-.28, .44), None, (R.uniform(-.8, .8), 0, 0), R.random(), .03)
    V = Lot()
    for sx in (-1, 1):
        for sy in (-1, 1):
            V.boite((sx*(W/2-.14), sy*(D/2+.05), H/2+.03), (.34, .15, H+.12), None, (0, 0, 0), .8, .04); V.boite((sx*(W/2+.05), sy*(D/2-.18), H/2+.03), (.15, .38, H+.12), None, (0, 0, 0), .8, .04)
            for z in (.28, .78, 1.28, 1.78): N_.tour([(.055, 0), (.035, .04)], 6, T3(sx*(W/2-.14), sy*(D/2+.125), z) @ R3(x=-90*sy))
    o = [L.objet("planches", M("clairx")), K.objet("planches", M("clairy")), V.objet("montants", M("bois")), N_.objet("clous", M("fer"))]
    e = Lot(); e.boite((0, -D/2-.03, 1.18), (1.25, .08, 1.25), None, (0, -3, 0)); o += [e.objet("plaque", M("sombre")), grave("柑", .95, .05, M("or_"), (0, -D/2-.09, 1.18), (0, -3, 0), res=2)]
    for s in (-1, 1): o += corde("anse", [(s*(W/2+.12), -.55, 1.55), (s*(W/2+.28), -.42, 1.28), (s*(W/2+.32), 0, 1.12), (s*(W/2+.28), .42, 1.28), (s*(W/2+.12), .55, 1.55)], .12, M("corde"), pas=.5, brins=2, cotes=5)
    P = Lot(); an = [[(-W/2+.15+(W-.3)*i/8, -D/2+.15+(D-.3)*j/6, 1.78+.22*sin(pi*i/8)*sin(pi*j/6)+R.uniform(-.04, .04)) for j in range(7)] for i in range(9)]; P.grille(an)
    for i in range(46): a = R.uniform(0, 2*pi); x, y = R.uniform(-W/2+.25, W/2-.25), R.uniform(-D/2+.25, D/2-.25); P.fil([(x, y, 1.9), (x+.35*cos(a), y+.35*sin(a), 2.12), (x+.75*cos(a), y+.75*sin(a), 2.12+R.uniform(-.15, .12))], [.03, .03, .012], 3)
    o.append(P.objet("paille", paille_mat())); Fr = Lot(); Fe = Lot(); T = Lot()
    pl = [(x, y, 2.18) for x in (-1.02, -.34, .34, 1.02) for y in (-.62, .05, .68)]+[(x, y, 2.68) for x in (-.66, .02, .68) for y in (-.28, .38)]+[(-.2, .05, 3.12)]
    for x, y, z in pl:
        x += R.uniform(-.05, .05); y += R.uniform(-.05, .05); r = R.uniform(.35, .39); q = T3(x, y, z) @ R3(R.uniform(-35, 35), R.uniform(-35, 35), R.uniform(0, 90)); u = 10
        Fr.tour([(r*.30, -r*.78), (r*.72, -r*.60), (r, -r*.08), (r*.90, r*.42), (r*.52, r*.70), (r*.12, r*.72)], u, q, R.random()**2)
        T.tour([(.05, r*.70), (.03, r*.90)], 5, q)
        if R.random() < .55: Fe.met([(0, 0, r*.78), (.13, .2, r*.92), (0, .48, r*.86), (-.13, .2, r*.92), (0, .22, r*.84)], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], q)
    ora = A.matiere("mikan", A.rgb(246, 138, 40), motif=nuance(A.rgb(228, 92, 40), 1, deuxtons(A.rgb(255, 178, 74), 1.6, .60)), trait=0, ao=.5); ve = A.matiere("feuille", A.rgb(108, 130, 58), trait=0, ao=.3)
    f = Fe.objet("feuilles", ve); f.modifiers.new("s", "SOLIDIFY").thickness = .03; o += [Fr.objet("mikan", ora), f, T.objet("queues", ve)]
    fini("Caisse", o, dict(cible=(0, 0, 1.5), distance=11, azimut=26, hauteur=20, perso=(-4, .5, 0)), contour=.04, lisse=45)
def sacriz():
    neuf(4); pa = paille_mat(); pz = paille_mat("z"); o = []
    for x0, z0, y0, rt in ((0, .98, -1.02, 2), (.12, .98, 1.02, -3), (.05, 2.68, 0, 1)):
        l = 1.95; r = 1.02; q = T3(x0, y0, z0) @ R3(z=rt) @ R3(y=90); B = Lot()
        pf = [(.62, -l), (.90, -l+.08), (1.0, -l+.35), (.96, -1.1), (1.04, -.72), (.97, -.36), (1.05, 0), (.97, .36), (1.04, .72), (.96, 1.1), (1.0, l-.35), (.90, l-.08), (.62, l)]
        def bal(g): return g
        B.tour([(a*r, z) for a, z in pf], 20, q @ Matrix.Diagonal((.95, 1.02, 1, 1))); o.append(B.objet("balle", pa)); E = Lot()
        for s in (-1, 1):       # fonds ronds : tresse en spirale et houppe
            E.tour([(r*.86, 0), (r*.84, .10), (r*.70, .13), (r*.66, .07), (r*.50, .10), (r*.46, .05), (r*.25, .09), (.02, .14)], 16, q @ T3(0, 0, s*(l-.02)) @ (R3(x=180) if s < 0 else Matrix()))
        o.append(E.objet("fond", pz)); 
        for d in (-1.32, -.55, .55, 1.32):
            k = 26; rc = r*1.03; pts = [q @ Vector((rc*.96*cos(2*pi*i/k), rc*1.02*sin(2*pi*i/k), d)) for i in range(k+1)]; o += corde("lien", pts, .115, M("corde"), pas=.62, brins=2, cotes=4)
        nd = Lot()
        for d in (-.55, .55):
            c = q @ Vector((0, 0, d)); c = Vector((c.x, c.y-.98*r if z0 < 2 else c.y-.55*r, z0+(.35 if z0 < 2 else .92)*r)); nd.fil([c+Vector((-.24, 0, -.1)), c+Vector((-.1, -.14, .1)), c+Vector((.1, -.14, -.1)), c+Vector((.24, 0, .1))], .085, 5)
            for s in (-1, 1): nd.fil([c+Vector((0, -.08, 0)), c+Vector((s*.16, -.16, -.24)), c+Vector((s*.2, -.12, -.52))], [.07, .06, .03], 4)
        o.append(nd.objet("noeuds", M("lien")))
    e = Lot(); e.boite((.05, -1.02, 2.62), (1.0, .1, 1.05), None, (-16, 0, 0), 0, .05); o += [e.objet("plaque", M("clair")), grave("米", .85, .05, M("encre"), (.05, -1.085, 2.61), (-16, 0, 0), res=2)]
    # boisseau de riz devant
    B = Lot(); q = T3(1.25, -2.75, 0) @ R3(z=14); G = Lot()
    for i in range(4): B.boite((0, 0, 0), (1.06, .12, .72), q @ R3(z=90*i) @ T3(.06, -.53, .38), teinte=.3*(i % 2), b=.02)
    B.boite((0, 0, .06), (1.0, 1.0, .1), q); G.grille([[(-.5+i/6, -.5+j/6, .52+.45*max(0, 1-((i-3)**2+(j-3)**2)/14)) for j in range(7)] for i in range(7)], q)
    riz = A.matiere("riz", A.rgb(250, 230, 196), motif=deuxtons(A.rgb(222, 180, 140), 9, .56), trait=0, ao=.4); o += [B.objet("boisseau", M("clairx")), G.objet("riz", riz)]
    fini("SacRiz", o, dict(cible=(0, -.3, 1.9), distance=13.5, azimut=28, hauteur=18, perso=(-4.6, 0, 0)), contour=.04, lisse=45)
def jarre():
    neuf(4); col = lambda a: .28*sin(a*3+1)+.20*sin(a*5+.4)+.12*sin(a*9)
    pf = [(.92, 0), (1.0, .06), (1.02, .16), (1.30, .55), (1.62, 1.15), (1.78, 1.85), (1.70, 2.45), (1.38, 2.92), (1.05, 3.12), (.98, 3.26), (1.02, 3.40), (1.20, 3.50), (1.22, 3.62), (1.10, 3.68), (.92, 3.62), (.88, 3.3)]
    def email(N, c):     # coulures d'email : bord ondule suivant l'angle, goutte claire
        ax = N.axes(); an = N.math("ARCTAN2", ax[1], ax[0]); w = N.math("ADD", N.math("MULTIPLY", N.math("SINE", N.math("ADD", N.math("MULTIPLY", an, 5), 1)), .30), N.math("MULTIPLY", N.math("SINE", N.math("MULTIPLY", an, 9)), .22)); h = N.math("ADD", ax[2], w)
        c = N.mel(N.math("MULTIPLY", lignes(N, ax[2], .22, .03), .45), c, A.rgb(98, 48, 48)); c = N.mel(N.seuil(h, 1.93, .02), c, A.rgb(74, 46, 116)); c = N.mel(N.seuil(h, 2.0, .015), c, A.rgb(92, 78, 168)); c = N.mel(N.seuil(h, 2.45, .02), c, A.rgb(70, 54, 132))
        d = N.math("MULTIPLY", N.seuil(h, 2.0, .015), N.seuil(N.bruit(1.4, 1, (1, 1, .5)), .62, .015)); return N.mel(d, c, A.rgb(150, 128, 206))
    ter = A.matiere("terre", A.rgb(176, 96, 66), motif=email, trait=.03, usure=.5, encre=A.ENCRE_CHAUDE, bas=A.OCRE, hauteur=(0, 2), ao=.8); o = [tour("jarre", pf, ter, 32)]
    A_ = Lot()
    for s in (-1, 1): A_.fil([(s*1.05, 0, 3.10), (s*1.42, 0, 3.24), (s*1.78, 0, 3.02), (s*1.86, 0, 2.66), (s*1.68, 0, 2.40)], [.13, .14, .14, .14, .12], 8)
    o.append(A_.objet("anses", ter)); C = Lot(); C.tour([(1.02, 3.66), (1.06, 3.70), (1.06, 3.84), (1.0, 3.88)], 24); C.boite((0, 0, 3.96), (.34, 1.55, .20), None, (0, 0, 20), .9, .04); C.boite((0, 0, 4.12), (.24, .8, .2), None, (0, 0, 20), .5, .05); o.append(C.objet("couvercle", M("clairx")))
    o += corde("corde", [(1.12*cos(2*pi*i/28), 1.12*sin(2*pi*i/28), 3.24+.03*sin(4*pi*i/28)) for i in range(29)], .13, M("corde"), pas=.5, brins=2, cotes=5); N_ = Lot(); c = Vector((.2, -1.2, 3.22))
    for s in (-1, 1): N_.fil([c, c+Vector((s*.22, -.14, .12)), c+Vector((s*.38, -.12, -.04)), c+Vector((s*.18, -.1, -.10)), c], .06, 5); N_.fil([c, c+Vector((s*.10, -.16, -.3)), c+Vector((s*.18, -.32, -.72))], [.06, .055, .03], 5)
    o.append(N_.objet("noeud", M("corde"))); e = Lot(); e.grille([[(x, -(1.77-(.16*(z-1.8)**2))*cos(x/1.75)-.03, z) for z in (1.05, 1.45, 1.85, 2.2)] for x in (-.55, -.28, 0, .28, .55)]); et = e.objet("etiquette", M("rouge")); et.modifiers.new("s", "SOLIDIFY").thickness = .05; o.append(et); o.append(grave("宝", .85, .06, M("or_"), (0, -1.80, 1.66), (5, 0, 0), res=2))
    fini("Jarre", o, dict(cible=(0, 0, 2), distance=12, azimut=20, hauteur=16, perso=(-4, 0, 0)), contour=.045, lisse=50)
def lanterne_table():
    neuf(3); B = Lot(); F = Lot(); D = Lot(); pap = Lot()
    B.boite((0, 0, .10), (1.75, 1.75, .12), None, (0, 0, 0), .5, .05); B.boite((0, 0, .24), (1.4, 1.4, .18), None, (0, 0, 0), 0, .05)
    for a in range(4): B.boite((0, 0, 0), (.42, .42, .10), R3(z=90*a+45) @ T3(1.02, 0, .05), teinte=.5, b=.04)
    w0, w1, z0, z1 = .56, .70, .36, 2.05
    for a in range(4):
        q = R3(z=90*a); B.fil([q @ Vector((-w0-.03, -w0-.03, z0-.05)), q @ Vector((-w1-.03, -w1-.03, z1+.02))], .085, 4); ww = lambda t: w0+(w1-w0)*t
        for t in (.03, .97): B.boite((0, -ww(t)-.03, z0+(z1-z0)*t), (2*ww(t)+.1, .12, .12), q, b=.02)
        for t in (.36, .68): F.boite((0, -ww(t)-.02, z0+(z1-z0)*t), (2*ww(t), .05, .045), q)
        for d in (-.33, .33): F.fil([q @ Vector((d*w0*1.0, -w0-.02, z0)), q @ Vector((d*w1*1.0, -w1-.02, z1))], .03, 4)
        pap.met([(-w0, -w0, z0), (w0, -w0, z0), (w1, -w1, z1), (-w1, -w1, z1)], [(0, 1, 2, 3)], q)
    # petit toit galbe a quatre pans
    n = 24; an = [];
    for r, z in ((.80, 2.02), (1.16, 2.06), (1.20, 2.14), (.86, 2.30), (.55, 2.52), (.36, 2.74), (.26, 2.78)):
        ring = []
        for k in range(n): a = 2*pi*k/n; c = 1/max(abs(cos(a)), abs(sin(a))); cn = ((c-1)/.414)**2; ring.append((r*c*cos(a)*.93, r*c*sin(a)*.93, z+.18*cn*(r > .8)*(r/1.2)))
        an.append(ring)
    o = [lofte("toit", an, M("tuile"))]; D.tour([(.26, 2.76), (.32, 2.82), (.18, 2.90), (.24, 3.02), (.17, 3.16), (.03, 3.32)], 10)
    for a in range(4): D.fil([R3(z=90*a) @ Vector(p) for p in ((.30, .30, 2.80), (.52, .52, 2.58), (.82, .82, 2.38), (1.12, 1.12, 2.36), (1.22, 1.22, 2.48))], [.05, .05, .055, .06, .04], 5)
    D.fil([(-.20, 0, 3.16), (-.36, 0, 3.4), (0, 0, 3.72), (.36, 0, 3.4), (.20, 0, 3.16)], .04, 5)
    o += [B.objet("cadre", M("laque")), F.objet("croisillons", M("noir")), D.objet("dorures", M("or_"))]
    fini("LanterneTable", o, dict(cible=(0, 0, 1.7), distance=9, azimut=28, hauteur=12, perso=(-3.2, 0, 0)), contour=.035, texture=512, echelle=.82, lueur=[pap.objet("lueur", M("creme"))])
def banc():
    neuf(3); L = Lot(); W = 6.4; P = Lot(); H = 2.0
    for i in range(4): L.boite((R.uniform(-.05, .05), -.78+i*.52, H), (W+R.uniform(-.08, .08), .48, .20), None, (0, 0, 0), R.random(), .04)
    for s in (-1, 1):
        for y in (-.75, .75): P.fil([(s*2.5, y*1.12, 0), (s*2.35, y, H-.1)], [.17, .14], 8, .4)
        P.boite((s*2.38, 0, H-.20), (.26, 2.2, .22), None, (0, 0, 0), .8, .04); P.boite((s*2.44, 0, .72), (.18, 1.7, .22), None, (0, 0, 0), .8, .03)
    X = Lot(); X.boite((0, 0, .75), (5.2, .20, .24), None, (0, 0, 0), .6, .03); o = [L.objet("assise", M("clairx")), P.objet("pieds", M("bois")), X.objet("traverse", M("boisx"))]
    # tapis de feutre rouge qui retombe, bord dore
    pr = [(-1.24, 1.12), (-1.24, 1.55), (-1.17, 2.02), (-1.02, 2.16), (-.5, 2.16), (0, 2.16), (.5, 2.16), (1.02, 2.16), (1.17, 2.02), (1.24, 1.55), (1.24, 1.12)]; m = 17; T = Lot(); g = []
    for i in range(m):
        x = -2.05+4.1*i/(m-1); w = .055*sin(i*1.9); g.append([(x+(.05*sin(j*3+i) if z < 1.8 else 0), y+(w*(1.9-z)*1.3 if y < 0 else -w*(1.9-z)*1.3)*(z < 1.9), z-(.05*sin(i*1.3) if z < 1.3 else 0)) for j, (y, z) in enumerate(pr)])
    T.grille(g); t = T.objet("tapis", M("rouge")); s = t.modifiers.new("s", "SOLIDIFY"); s.thickness = .06; s.offset = 1; G = Lot(); up = Vector((0, 0, .02))
    for k in (0, -1): G.fil([Vector(g[i][k])+Vector((0, -.03 if k == 0 else .03, .10)) for i in range(m)], .05, 4)
    for sy, yy, zz in ((1, -1.31, 1.55),):      # ecussons dores
        for x in (-1.25, 0, 1.25):
            q = T3(x, yy, zz) @ R3(x=90-4); G.fil([q @ Vector((.21*cos(a*pi/7), .21*sin(a*pi/7), 0)) for a in range(15)], .03, 4)
            for a in range(4): G.boite((0, .125, 0), (.09, .09, .04), q @ R3(z=90*a+45))
    o += [t, G.objet("galon", M("or_"))]
    # plateau : the et brochettes de dango
    U = Lot(); U.tour([(.72, 2.24), (.80, 2.36), (.74, 2.36), (.68, 2.28)], 18, T3(.9, -.1, -.02)); o.append(U.objet("plateau", M("noir"))); th = Lot(); th.tour([(.14, 0), (.24, .10), (.27, .34), (.22, .34), (.20, .26)], 10, T3(1.18, -.30, 2.26)); th.tour([(.14, 0), (.24, .10), (.27, .34), (.22, .34), (.20, .26)], 10, T3(-1.3, .25, 2.18)); o.append(th.objet("tasse", M("violet")))
    dg = [Lot(), Lot(), Lot()]; b = Lot()
    for k, (yy, rz) in enumerate(((-.05, 18), (.2, 8))):
        q = T3(.72, yy, 2.42) @ R3(z=rz); b.fil([(-.5, 0, 0), (.85, 0, 0)], .03, 4, M=q)
        for i in range(3): dg[i].tour([(.07, -.20), (.18, -.11), (.21, .02), (.17, .14), (.05, .20)], 8, q @ T3(-.38+i*.38, 0, 0))
    for l, c, nn in zip(dg, (A.rgb(244, 140, 170), A.CREME, A.rgb(150, 170, 84)), ("dr", "dc", "dv")): o.append(l.objet("dango", A.matiere(nn, c, trait=0, ao=.3)))
    o.append(b.objet("pique", M("clairx")))
    fini("Banc", o, dict(cible=(0, 0, 1.4), distance=13, azimut=26, hauteur=20, perso=(-5, 0, 0)), contour=.04, lisse=45)
if __name__ == "__main__":
    for n, f in (("Tonneau", tonneau), ("Caisse", caisse), ("SacRiz", sacriz), ("Jarre", jarre), ("LanterneTable", lanterne_table), ("Banc", banc)):
        if voulu(n): f()
