from batiment import *
def commun_base(p, m, w, d):
    R = random.Random(3)     # soubassement en pierres
    for s, L, D in (("x", w, d), ("y", d, w)):
        n = round(L*2/3.2)
        for k in (-1, 1):
            c = [-L-.35]+[-L+2*L*i/n+R.uniform(-.35, .35) for i in range(1, n)]+[L+.35]
            for a, b in zip(c, c[1:]):
                h = .95+R.uniform(-.08, .08); q = (a+.03, b-.03); r = tuple(sorted((k*(D-.6), k*(D+.35+R.uniform(0, .12)))))
                p.append(pave(*(q+r if s == "x" else r+q), 0, h, m["pierre"], bis=.10))
def maisonA():
    A.vider(); m = palette(); p, lum = [], []; W, D, U, V = 12.6, 7.6, 11.6, 6.4      # demi-dimensions rez / etage
    commun_base(p, m, W, D); Z1 = 10.6
    p.append(pave(-W+.05, W-.05, -D+.05, D-.05, .5, Z1+.4, m["platre"], nom="corps")); p.append(pave(-U+.05, U-.05, -V+.05, V-.05, Z1, 17.6, m["platre"], nom="corps"))
    # --- rez-de-chaussee, face : boutique a claire-voie, porte, vitrine
    f = Mur(p, lum, m, "f", D); X = [-12.3, -7.6, -2.6, 2.6, 7.6, 12.3]; f.poteaux(X, .9, Z1, .8, .5)
    for z in (1.15, 9.1, 10.4): f.lisse(-W-.2, W+.2, z, .55, .6)
    f.pave(-7.2, -3.0, 0, .3, 1.4, 3.6, "px"); f.lisse(-7.3, -2.9, 3.7, .35, .7); f.treillis(-7.2, -3.0, 3.85, 8.8, .52)
    f.pave(-11.9, -8.0, 0, .3, 1.4, 3.6, "px"); f.fen(-9.95, 4.2, 2.6, 3.4, 3, 3)
    f.porte(0, 1.35, 4.5, 7.4, 2); f.pave(3.0, 7.2, 0, .3, 1.4, 3.6, "px"); f.lisse(2.9, 7.3, 3.7, .35, .7); f.treillis(3.0, 7.2, 3.85, 8.8, .52)
    f.pave(8.0, 11.9, 0, .3, 1.4, 3.6, "px"); f.fen(9.95, 4.2, 2.6, 3.4, 3, 3)
    p += [pave(-3.4, 3.4, -D-2.6, -D-.2, 0, .55, m["pierre"], bis=.12), pave(-11.8, -3.9, -D-2.0, -D-.3, 1.0, 1.35, m["bx"], bis=.05), pave(3.9, 11.8, -D-2.0, -D-.3, 1.0, 1.35, m["bx"], bis=.05)]   # seuil et banquettes
    for x in (-11.3, -7.8, -4.4, 4.4, 7.8, 11.3): p.append(pave(x-.17, x+.17, -D-1.8, -D-1.46, 0, 1.05, m["bv"]))
    noren(p, m, (0, -D-.75, 8.9), 5.0, 2.5, 4, "indigo", "茶処"); 
    # --- cotes et arriere
    for c in "dg":
        s = Mur(p, lum, m, c, W); s.poteaux((-7.3, -2.5, 2.5, 7.3), .9, Z1, .7, .4); [s.lisse(-D, D, z, .5, .45) for z in (1.15, 5.2, 9.4, 10.5)]
        s.pave(-7, 7, 0, .22, 1.35, 5.0, s.pl); s.fen(0, 5.9, 3.0, 2.6, 3, 2, 1.0); s.barre(-7.0, 5.4, -2.9, 9.2, .38, .3, m["bcv"], .1); s.barre(7.0, 5.4, 2.9, 9.2, .38, .3, m["bcv"], .1)
        u = Mur(p, lum, m, c, U); u.poteaux((-6.1, 0, 6.1), Z1, 17.4, .6, .4); [u.lisse(-V, V, z, .45, .42) for z in (12.6, 16.7)]; u.fen(-3.05, 13.4, 2.4, 2.3, 2, 2); u.fen(3.05, 13.4, 2.4, 2.3, 2, 2)
    b = Mur(p, lum, m, "a", D); b.poteaux((-12.3, -4, 4, 12.3), .9, Z1, .7, .35); [b.lisse(-W, W, z, .5, .4) for z in (1.15, 5.2, 10.4)]; b = Mur(p, lum, m, "a", V); b.poteaux((-11.3, 0, 11.3), Z1, 17.4, .6, .35)
    # --- auvent sur trois cotes
    def S(u, t): q = abs(u)**3*(1-t)**1.5; return Vector((u*(15.2-2.4*t)*(1+.03*q), -(12.2-4.6*t)*(1+.03*q), 9.0+2.3*courbe_toit(t, .4)+.7*q))
    pan(p, S, 15.2, 12.8, m["tuile"], m["couvre"], pas=1.05, r=.25, nt=3, ep=.28, chev=1.4, mchev=m["by"], tchev=.8)
    for c in (1, 3):
        R = Matrix.Rotation(c*pi/2, 3, "Z")
        def T(u, t, R=R): q = abs(u)**3*(1-t)**1.5; return R @ Vector((u*(12.2-4.6*t)*(1+.03*q), -(15.2-2.4*t)*(1+.03*q), 9.0+2.3*courbe_toit(t, .4)+.7*q))
        pan(p, T, 12.2, 7.6, m["tuile"], m["couvre"], pas=1.05, r=.25, nt=3, ep=.28, chev=1.9, mchev=m["bx"], tchev=.8)
        s = 1 if c == 1 else -1
    for s in (-1, 1): arretier(p, [S(s, i/4*.999)+Vector((0, 0, .05)) for i in range(5)], .5, .42, m["faite"])
    p.append(pave(-12.9, 12.9, -D-.15, -D+.5, 11.15, 11.6, m["faite"]))
    for x in (-11.9, -4.2, 4.2, 11.9):      # jambes de force
        p.append(barre((x, -D-.3, 6.9), (x, -D-3.5, 9.25), .34, .4, m["by"])); p.append(pave(x-.22, x+.22, -D-3.9, -D-.3, 9.0, 9.35, m["by"]))
    for x in (-9.6, -5.4, 5.4, 9.6): lampion(p, lum, (x, -D-3.6, 7.5), .62, 1.35, m["orange"], m["noir"], 8, 4, attache=.8)
    # --- etage : balcon rouge, baies allumees, volets
    u = Mur(p, lum, m, "f", V); u.poteaux((-11.3, -6.9, -2.6, 2.6, 6.9, 11.3), Z1, 17.5, .6, .4); [u.lisse(-U, U, z, .45, .45) for z in (16.8, 11.5)]
    for x in (-9.1, 9.1): u.fen(x, 12.9, 2.1, 3.0, 3, 3, .62)
    u.fen(-4.75, 12.2, 3.3, 4.0, 4, 4, None, False); u.fen(4.75, 12.2, 3.3, 4.0, 4, 4, None, False); u.fen(0, 12.2, 4.2, 4.0, 5, 4, None, False)
    balcon(p, m, -11.4, 11.4, -V, -V-2.6, 11.75, 1.9)
    # --- grand toit : croupe basse + pignon
    croupe(p, 15.9, 11.4, 12.4, 6.6, 16.6, 3.3, 1.7, m["tuile"], m["couvre"], m["faite"], m["by"], creux=.35, pas=1.1, r=.29, nu=10, nt=4, ep=.4, chev=1.35, tchev=.95)
    deuxpans(p, 12.9, 7.0, 19.55, 5.0, .5, m["tuile"], m["couvre"], m["faite"], m["by"], m["bc"], creux=.35, dos=.7, pas=1.1, r=.29, nu=8, nt=4, ep=.35)
    for s in (-1, 1):
        g = pignon(p, m, s*11.9, 6.6, 19.5, 5.0, .35, "x", s)
        for y in (-3.2, 0, 3.2): p.append(barre(g(y, 19.4, .1), g(y, 24.1-abs(y)*.98, .1), .4, .35, m["bv"]))
        p.append(barre(g(-4.6, 20.9, .15), g(4.6, 20.9, .15), .4, .5, m["by"])); 
        # ornement de pignon
        q = [(0, .6), (.8, .1), (1.25, -.5), (.75, -.75), (.55, -1.5), (0, -2.1), (-.55, -1.5), (-.75, -.75), (-1.25, -.5), (-.8, .1)]
        p.append(lofte("gegyo", [[(s*(13.3+e), y, 24.3+z) for y, z in q] for e in (0, .3)], m["or"])); oni(p, (s*13.2, 0, 25.6), (s, 0, 0), 1.0, m["faite"], m["or"])
    enseigne(p, m, (8.9+3.0, -D-4.2, 11.9), 1.7, 4.2, "甘味", "f", "rouge", "creme", "noir")
    p += [barre((-14.2, -6.4, .3), (-14.2, -6.4, 9.6), .32, .32, m["noir"])]      # descente d'eau
    q, r = trie(p); fini_multi("MaisonA", {"": q, "_Toit": r}, {"": dict(cible=(0, 0, 12.5), distance=58, azimut=28, hauteur=9, perso=(4, -13, 0)), "_face": dict(cible=(1, -7, 7.5), distance=30, azimut=-14, hauteur=3, perso=(4, -13, 0)), "_haut": dict(cible=(0, 0, 14), distance=60, azimut=150, hauteur=28, perso=False)}, lisse=40, lueurs=lum)
def maisonB():
    A.vider(); m = palette(); p, lum = [], []; W, D, Z1 = 11.8, 9.4, 10.2; commun_base(p, m, W, D)
    p.append(pave(-W+.05, W-.05, -D+.05, D-.05, .5, 16.4, m["platre"], nom="corps")); p.append(pave(-W-.55, W+.55, -D-1.5, -D+.2, Z1-.1, 16.4, m["platre"], nom="corps"))   # etage en encorbellement
    f = Mur(p, lum, m, "f", D); f.poteaux((-11.5, -5.4, .6, 6.4, 11.5), .9, Z1, .85, .5); [f.lisse(-W-.2, W+.2, z, .55, .6) for z in (1.15, 9.3)]
    f.pave(-11.1, -5.8, 0, .3, 1.4, 3.4, "px"); f.lisse(-11.2, -5.7, 3.5, .4, 1.0); f.treillis(-11.1, -5.8, 3.7, 9.0, .5)
    f.porte(-2.4, 1.35, 5.2, 7.6, 2); f.pave(1.0, 6.0, 0, .3, 1.4, 4.4, "px"); f.fen(3.5, 5.0, 3.8, 3.4, 4, 3)
    f.pave(6.8, 11.1, 0, .06, 1.4, 9.0, "px"); f.croix(6.9, 11.0, 1.6, 4.6, .3); f.fen(8.95, 5.4, 2.0, 2.4, 2, 3)
    p.append(pave(-5.8, 1.0, -D-2.4, -D-.2, 0, .55, m["pierre"], bis=.12)); p.append(pave(-4.8, 0, -D-3.8, -D-2.4, 0, .28, m["pierre"], bis=.10)); noren(p, m, (-2.4, -D-.8, 9.0), 5.6, 2.3, 4, "rouge", "酒場")
    # auvent rouge
    def S(u, t): q = abs(u)**3*(1-t)**1.5; return Vector((u*(14.2-1.0*t)*(1+.03*q), -(14.4-4.0*t), 8.9+2.1*courbe_toit(t, .4)+.6*q))
    pan(p, S, 14.2, 13.2, m["rtuile"], m["rcouvre"], pas=1.05, r=.25, nt=3, ep=.28, chev=1.4, mchev=m["by"], tchev=.8)
    for s in (-1, 1): arretier(p, [S(s*.985, i/4*.999)+Vector((0, 0, .05)) for i in range(5)], .5, .42, m["rfaite"])
    for x in (-13.0, -5.4, 1.2, 13.0):   # poteaux d'auvent
        p.append(pave(x-.24, x+.24, -14.0, -13.52, .3, 9.0, m["laque"], bis=.05)); p += caillou("de", .5, .45, m["pierre"], (x, -13.76, 0), int(x*3)+60, cotes=7); p.append(pave(x-.2, x+.2, -14.1, -D-.3, 8.55, 8.9, m["by"]))
        for d in (-1, 1):
            if abs(x+d*1.6) < 14: p.append(barre((x, -13.76, 7.4), (x+d*1.5, -13.76, 8.7), .22, .26, m["laque"]))
    p.append(pave(-13.6, 13.6, -14.0, -13.52, 8.6, 8.95, m["laque"], bis=.05))
    for x in (-10.8, -7.8, 6.6, 9.8): lampion(p, lum, (x, -13.76, 7.35), .62, 1.35, m["orange"], m["noir"], 8, 4, attache=.6)
    # etage
    u = Mur(p, lum, m, "f", D+1.5); u.poteaux((-11.9, -7.4, -2.6, 2.6, 7.4, 11.9), 10.4, 16.4, .65, .4); [u.lisse(-W-.6, W+.6, z, .5, .5) for z in (11.3, 16.2)]
    for x in (-5, 0, 5): u.fen(x, 12.1, 3.5, 3.5, 4, 3, None, False)
    for x in (-9.65, 9.65): u.croix(x-1.9, x+1.9, 11.6, 15.9, .08)
    for i in range(9): x = -11.6+i*2.9; p.append(pave(x-.24, x+.24, -D-2.0, -D+.2, 9.75, 10.25, m["by"], bis=.05))
    # cotes, arriere
    for c in "dg":
        s = Mur(p, lum, m, c, W); s.poteaux((-9.1, -3.2, 3.2, 9.1), .9, 16.2, .7, .4); [s.lisse(-D, D, z, .5, .45) for z in (1.15, 5.2, 10.2, 15.9)]; s.pave(-8.9, 8.9, 0, .22, 1.35, 5.0, s.pl)
        s.fen(0, 6.1, 3.2, 2.8, 3, 2, 1.0); s.fen(-6.1, 11.7, 2.6, 2.6, 3, 2); s.fen(6.1, 11.7, 2.6, 2.6, 3, 2); s.croix(-2.8, 2.8, 10.6, 15.6, .05)
    b = Mur(p, lum, m, "a", D); b.poteaux((-11.5, -4, 4, 11.5), .9, 16.2, .7, .35); [b.lisse(-W, W, z, .5, .4) for z in (1.15, 5.2, 10.2, 15.9)]
    # grand toit, pignon sur rue
    lx, ex, z, h, cr = 13.2, 15.8, 14.4, 11.2, .42
    deuxpans(p, lx, ex, z, h, 1.5, m["tuile"], m["couvre"], m["faite"], m["bx"], m["laque"], creux=cr, axe="y", dos=1.3, pas=1.1, r=.29, nu=8, nt=7, ep=.4, chev=1.7, tchev=.28)
    for s, y in ((-1, -D-1.5), (1, D)):
        U = abs(y)/lx; g = pignon(p, m, y, ex, z, h, cr, "y", s, demi=12.2 if s < 0 else 11.7, lev=1.5, dos=1.3, u=U)
        q = lambda x: z+h*courbe_toit(1-abs(x)/ex, cr)+1.3*U**3*(1-abs(x)/ex)-.4
        for x in ((-7.6, -5.0, -2.5, 0, 2.5, 5.0, 7.6) if s < 0 else (-5, 0, 5)): p.append(barre(g(x, 16.2, .12), g(x, q(x), .12), .42, .4, m["bv"]))
        p.append(barre(g(-6.8, 19.0, .2), g(6.8, 19.0, .2), .45, .55, m["bx"])); p.append(barre(g(-3.6, 21.6, .2), g(3.6, 21.6, .2), .4, .5, m["bx"]))
        if s < 0:
            v = Mur(p, lum, m, "f", D+1.5)
            for x in (-3.75, -1.25, 1.25, 3.75): v.l.append(pave(x-.95, x+.95, 0, .12, 16.7, 18.6, m["creme"], v.M)); v.pave(x-.95, x+.95, .1, .2, 17.6, 17.72, "bx")
            for x in (-3.75, -1.25, 1.25, 3.75): v.pave(x-.06, x+.06, .1, .2, 16.7, 18.6, "bv")
            for d in (-1, 1): p.append(barre(g(d*3.0, 19.4, .15), g(d*.4, 21.4, .15), .32, .35, m["bcv"]))
    q = [(0, .9), (1.1, .2), (1.9, -.7), (1.2, -1.0), (1.5, -1.8), (.7, -1.9), (0, -3.0), (-.7, -1.9), (-1.5, -1.8), (-1.2, -1.0), (-1.9, -.7), (-1.1, .2)]
    p.append(lofte("gegyo", [[(x, -lx-.55-e, z+h-.9+b) for x, b in q] for e in (0, .35)], m["or"]))
    for s in (-1, 1): oni(p, (0, s*(lx+.3), z+h+1.6), (0, s, 0), 1.25, m["faite"], m["or"])
    # boule de cedre (signe des maisons de sake), enseigne, tonneaux
    o = A.boule("sugi", (3.5, -12.2, 7.0), .95, m["vert"], detail=2); p.append(o); p.append(pave(3.44, 3.56, -12.26, -12.14, 7.8, 9.1, m["paille"])); lame = tour("chap", [(1.0, 7.75), (.75, 8.1), (.1, 8.45)], m["bc"], 8, (3.5, -12.2, 0)); p.append(lame)
    enseigne(p, m, (-13.0, -14.6, 12.6), 1.7, 4.4, "銘酒", "l", "indigo", "creme", "noir"); p.append(pave(-13.2, -12.8, -15.2, -10.9, 15.2, 15.6, m["by"]))
    for x, y, z0 in ((8.0, -D-1.5, 0), (10.3, -D-1.4, 0), (9.1, -D-1.4, 2.2)):
        p.append(tour("tonneau", [(.85, z0), (1.05, z0+.7), (1.08, z0+1.2), (.95, z0+2.1), (.8, z0+2.1), (.8, z0+2.0)], m["paille"], 12, (x, y, 0)))
        for q in (.35, 1.75): p.append(tour("cercle", [(.9, z0+q-.1), (1.08, z0+q-.1), (1.08, z0+q+.1), (.9, z0+q+.1)], m["indigo"], 12, (x, y, 0)))
        p.append(kanji("酒", 1.05, .12, m["encre"], (x, y-1.12, z0+1.08), gras=.012, res=1))
    q, r = trie(p); fini_multi("MaisonB", {"": q, "_Toit": r}, {"": dict(cible=(0, 0, 13), distance=60, azimut=-28, hauteur=9, perso=(5.5, -15.5, 0)), "_face": dict(cible=(0, -9, 7.5), distance=31, azimut=12, hauteur=3, perso=(5.5, -16.5, 0)), "_haut": dict(cible=(0, 0, 14), distance=62, azimut=150, hauteur=28, perso=False)}, lisse=40, lueurs=lum)
for x in (sys.argv[1:] or ["maisonA", "maisonB"]): globals()[x]()
