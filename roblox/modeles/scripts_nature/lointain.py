from commun import *
A.vider()
def versant(N, c, coul, s=.3, force=.6, axe=(-.86, -.35, .1), flou=.35):
    """Face tournee vers le couchant : aplat chaud a bord net."""
    d = N.n("VectorMath", "Value", {0: N.n("NewGeometry", "Normal"), 1: axe}, operation="DOT_PRODUCT")
    return N.mel(N.math("MULTIPLY", N.seuil(N.math("ADD", d, N.math("MULTIPLY", N.math("SUBTRACT", N.bruit(.09, 2), .5), flou)), s, .015), force), c, coul)
def bandes(N, c, v, liste, doux=.4):
    for s, co in liste: c = N.mel(N.seuil(v, s, doux), A.rgb(*co), c)
    return c
b1 = lambda x, y=0, z=0: noise.noise(V((x, y, z)))
# ---------------------------------------------------------------- mont Fuji
H, R = 120, 131
def profil_z(r): r = max(r, 0); return H*((1-r)**2.15*.86+(1-r)*.14)
def cretes(a): return .5*math.sin(a*9+1.2*math.sin(a*2))+.35*math.sin(a*17+2)+.4*b1(math.cos(a)*3, math.sin(a)*3)
def pt(r, a, sur=0):
    e = r*(1-r)*4; rr = R*(.085+.915*r)*(1+.045*math.sin(a*3+.6)*r); z = profil_z(r)+cretes(a+r*.25)*3.4*e+(sur if r < 1 else 0)
    if r < .06: z += 2.2*(math.sin(a*5+1)*.6+math.sin(a*3))*(1-r/.06)
    return V((math.cos(a)*rr, math.sin(a)*rr*.72, z))
def dents(a):
    t = lambda k, p: abs(((a*k/(2*math.pi)+p) % 1)*2-1)
    return .15+.17*t(13, .2)**1.3+.10*t(29, .4)+.05*b1(math.cos(a)*2.5+5, math.sin(a)*2.5)
def fuji():
    def motif(N, c):
        x, y, z = N.axes(); an = N.n("Math", 0, {0: y, 1: x}, operation="ARCTAN2")
        b = N.math("ADD", z, N.math("ADD", N.math("MULTIPLY", N.bruit(.035, 2), 24), N.math("MULTIPLY", N.math("SINE", N.math("MULTIPLY", an, 23)), 1.6)))
        c = bandes(N, c, b, ((70, (112,72,148)), (54, (138,86,156)), (41, (164,102,160)), (29, (188,120,164)), (19, (206,138,168))))
        c = versant(N, c, A.rgb(236,136,140), .34, .62)
        v = N.n("CombineXYZ", 0, {0: N.math("MULTIPLY", an, 19), 1: N.math("MULTIPLY", z, .035), 2: 0}); l = N.math("ABSOLUTE", N.math("SUBTRACT", N.n("TexNoise", 0, {"Vector": v, "Scale": 1.0, "Detail": 1.0}), .5))
        return N.mel(N.math("MULTIPLY", N.math("MULTIPLY", N.math("SUBTRACT", 1.0, N.seuil(l, .024, .006)), N.seuil(z, 24, 9)), .6), c, A.rgb(70,38,108))
    def mn(N, c):
        x, y, z = N.axes(); an = N.n("Math", 0, {0: y, 1: x}, operation="ARCTAN2"); c = versant(N, c, A.rgb(255,206,178), .30, .9)
        v = N.n("CombineXYZ", 0, {0: N.math("MULTIPLY", an, 15), 1: N.math("MULTIPLY", z, .03), 2: 3}); l = N.math("ABSOLUTE", N.math("SUBTRACT", N.n("TexNoise", 0, {"Vector": v, "Scale": 1.0, "Detail": 1.0}), .5))
        return N.mel(N.math("MULTIPLY", N.math("SUBTRACT", 1.0, N.seuil(l, .03, .006)), .55), c, A.rgb(178,112,172))
    roc = A.matiere("roc", A.rgb(88,56,132), motif=motif, trait=0, ao=6, pinceau=0, ombrage=False); neige = A.matiere("neige", A.rgb(236,166,190), motif=mn, trait=0, ao=2, pinceau=0, ombrage=False)
    na, nr = 120, 20; som = [pt((j/nr)**1.25, 2*math.pi*i/na) for j in range(nr+1) for i in range(na)]; q = len(som)
    fac = [(j*na+i, j*na+(i+1) % na, (j+1)*na+(i+1) % na, (j+1)*na+i) for j in range(nr) for i in range(na)]; som.append(V((0, 0, H-6))); fac += [(q, (i+1) % na, i) for i in range(na)]
    o1 = doux(A.maillage("fuji", som, fac, roc)); na, nr = 200, 6; som = []; ep = 1.5
    for j in range(nr+1):
        for i in range(na): a = 2*math.pi*i/na; som.append(pt(dents(a)*j/nr, a, ep*(1 if j < nr else .75)))
    for i in range(na): a = 2*math.pi*i/na; som.append(pt(dents(a)*1.01, a, -2.5))
    fac = [(j*na+i, j*na+(i+1) % na, (j+1)*na+(i+1) % na, (j+1)*na+i) for j in range(nr+1) for i in range(na)]; q = len(som); som.append(V((0, 0, H-4))); fac += [(q, (i+1) % na, i) for i in range(na)]
    o2 = doux(A.maillage("neige", som, fac, neige))
    produire("Fuji", [o1, o2], contour=0, lisse=40, vues=[dict(cible=(0,0,52), distance=400, azimut=0, hauteur=2, perso=False), dict(cible=(0,0,45), distance=430, azimut=35, hauteur=18, perso=False)])
# ---------------------------------------------------------------- volutes dessinees dans la matiere
def volute(N, c, x, z, cx, cz, R, dep, s, coul, tours=1.5, large=.09):
    """Spirale a trait effile, calculee dans le plan (x, z)."""
    m = N.math; dx, dz = m("SUBTRACT", x, cx), m("SUBTRACT", z, cz); r = m("SQRT", m("ADD", m("MULTIPLY", dx, dx), m("MULTIPLY", dz, dz))); u = m("DIVIDE", m("SUBTRACT", 1.0, m("DIVIDE", r, R)), .88)
    th = N.n("Math", 0, {0: dz, 1: dx}, operation="ARCTAN2"); ph = m("SUBTRACT", m("MULTIPLY", m("SUBTRACT", th, dep), s/(2*math.pi)), m("MULTIPLY", u, tours)); ec = m("ABSOLUTE", m("SUBTRACT", ph, m("ROUND", ph)))
    e = m("MULTIPLY", ec, m("DIVIDE", .88*R/tours, 1.0)); w = m("MULTIPLY", m("SUBTRACT", 1.12, u), large*R*.62); d = m("SUBTRACT", w, e)
    return N.mel(m("MULTIPLY", N.seuil(d, 0, .03), m("MULTIPLY", N.seuil(u, .0, .01), m("SUBTRACT", 1.0, N.seuil(u, .97, .02)))), c, coul)
def nuage(nom, L, lobes, barres, volutes, ep=.6):
    def motif(N, c):
        x, y, z = N.axes(); w = N.math("ADD", N.math("SINE", N.math("MULTIPLY", x, .5)), N.math("SINE", N.math("MULTIPLY", x, .23)))
        c = bandes(N, c, N.math("ADD", z, N.math("MULTIPLY", w, .5)), ((5.6, (250,158,128)), (3.4, (232,122,138)), (1.4, (188,92,152))), .05); c = versant(N, c, A.rgb(255,212,142), .42, .8, (-.7, -.15, .6))
        for v in volutes: c = volute(N, c, x, z, *v, A.rgb(196,84,108))
        l = N.math("ABSOLUTE", N.math("SUBTRACT", N.bruit(.32, 1, (.22, .3, 1.6)), .5)); return N.mel(N.math("MULTIPLY", N.math("SUBTRACT", 1.0, N.seuil(l, .016, .005)), N.math("SUBTRACT", 1.0, N.seuil(z, 3.2, .3))), c, A.rgb(170,74,124))
    m = A.matiere("nuage", A.rgb(255,184,132), motif=motif, trait=0, ao=1.6, pinceau=0, ombrage=False, ombre=None); o = [A.boule("l", (x, y, z), r, m, taille=(1, ep, 1)) for x, y, z, r in lobes]
    for x0, x1, z, h in barres: o.append(balayage("b", [(x0+(x1-x0)*i/9, 0, z+.25*math.sin(i*1.3+x0)) for i in range(10)], [(h*.7,h*.45),(h*1.3,h),(h*1.5,h*1.05),(h*1.3,h),(h*.7,h*.45)], m, cotes=14, anneaux=26, rond=1))
    produire(nom, [fusion(nom, o, m, voxel=.3, tris=4800, lisse=1)], contour=0, vues=[dict(cible=(0,0,L*.13), distance=L*1.5, azimut=14, hauteur=3, perso=False)])
NU = {
 "NuageA": (46, [(-9.5,0,4.6,3.4),(-4.2,-.4,6.8,4.7),(3.2,.3,8.6,5.6),(9.4,-.3,6,3.9),(13.6,.2,4,2.6),(-13,.2,3.2,2.2),(-1,-1,4.4,3.4),(6,-1,4.4,3.2)], [(-22,12,2.7,1.35),(-12,21,1.2,1.2),(4,24,3.4,.95),(-17,-3,.4,.8)],
   [(-4.6,7.2,3.5,2.7,-1),(3.3,9.3,4.4,.5,1),(-10.2,5,2.4,2.8,-1),(10,6.3,2.8,.3,1)]),
 "NuageB": (32, [(-6,.2,3.6,2.8),(-.8,-.3,5.6,4.2),(4.8,.3,3.9,3),(8.2,0,2.6,1.8),(2,-.9,3.2,2.6)], [(-15,9,1.9,1.05),(-7,15,.7,.9),(6,16,2.6,.7)], [(-1,6.2,3.2,2.5,-1),(5.3,4.5,2.1,.3,1),(-6.6,4,1.9,2.8,-1)]),
 "NuageC": (62, [(-17,.2,3.4,2.6),(-12,-.3,5.2,3.8),(-6.6,.3,3.6,2.8),(6,-.2,3.8,2.9),(11.6,.3,6.4,4.6),(17.6,-.2,4.4,3.2),(21.8,.2,2.8,2),(-9,-.8,3,2.6),(14.5,-.8,3.6,3)], [(-30,3,2,1.15),(-20,24,1,1.1),(8,31,2.6,1),(-24,-8,.1,.65),(-4,8,3,.9)],
   [(-12.3,5.7,2.9,2.6,-1),(11.7,7,3.5,.5,1),(18.2,4.8,2.3,.3,1),(-17.2,3.8,1.8,2.8,-1)])}
# ---------------------------------------------------------------- pics dans la brume
def pics(nom, liste, L, graine):
    """liste (x, y, rayon, hauteur, penche) ."""
    rnd = random.Random(graine)
    def motif(N, c):
        z = N.math("ADD", N.axes()[2], N.math("MULTIPLY", N.math("SUBTRACT", N.bruit(.07, 3), .5), 30)); c = bandes(N, c, z, ((66, (106,68,146)), (51, (130,82,156)), (37, (158,98,160)), (25, (184,116,164)), (15, (204,136,168))))
        c = versant(N, c, A.rgb(232,128,140), .45, .62, flou=.12); c = versant(N, c, A.rgb(74,44,118), .42, .42, (.9, -.25, -.1), .12); l = N.math("ABSOLUTE", N.math("SUBTRACT", N.bruit(.16, 2, (1, 1, .13)), .5))
        return N.mel(N.math("MULTIPLY", N.math("MULTIPLY", N.math("SUBTRACT", 1.0, N.seuil(l, .018, .005)), N.seuil(N.axes()[2], 26, 10)), .6), c, A.rgb(62,34,98))
    lobes = []; n = 13                       # mer de nuages : festons tout autour de la base
    for i in range(n):
        a = 2*math.pi*(i+rnd.uniform(-.2, .2))/n; r = rnd.uniform(6.5, 10.5) if math.sin(a) < .3 else 7; lobes.append((math.cos(a)*L*.52, 3+math.sin(a)*17, r*.25, r))
    for i in range(8): a = -math.pi*(i+.5)/8+rnd.uniform(-.1, .1); r = rnd.uniform(6, 9); lobes.append((math.cos(a)*L*rnd.uniform(.2, .4), 1+math.sin(a)*13, 3+r*.45, r))
    devant = []                              # volutes : seulement sur les festons de devant, sans chevauchement
    for l in sorted([l for l in lobes if l[1] < -6], key=lambda l: l[1]):
        if all(math.hypot(l[0]-m[0], l[2]-m[2]) > (l[3]+m[3])*.60 for m in devant): devant.append(l)
    def mb(N, c):
        x, y, z = N.axes(); c = bandes(N, c, N.math("ADD", z, N.math("MULTIPLY", N.math("SINE", N.math("MULTIPLY", x, .23)), 1.0)), ((8.5, (222,146,168)), (3.6, (204,130,168))), .08); c = versant(N, c, A.rgb(246,176,160), .55, .8, (-.7, -.2, .6), .1)
        for i, (a, b, cz, r) in enumerate(devant): c = volute(N, c, x, z, a, cz+r*.12, r*.52, .6 if i % 2 else 2.5, 1 if i % 2 else -1, A.rgb(182,100,152), 1.35)
        return c
    m = A.matiere("lavis", A.rgb(82,52,128), motif=motif, trait=0, ao=6, pinceau=0, ombrage=False); br = A.matiere("brume", A.rgb(222,144,166), motif=mb, trait=0, ao=2, pinceau=0, ombrage=False)
    pin = A.matiere("pin", A.rgb(70,48,108), motif=lambda N, c: versant(N, c, A.rgb(150,78,124), .45, .8, (-.7, -.2, .6)), trait=0, ao=2, pinceau=0, ombrage=False); objs, pins = [], []; na, nr = 34, 34
    def surf(k, t, a):
        x, y, r, h, p = liste[k]; n = 5+k % 2; s = t*n+.9*b1(math.cos(a)*.9+k*3, math.sin(a)*.9, graine)+.3*math.sin(a*2+k); q = math.floor(s); f = s-q
        t2 = min(1, max(0, (q+f**5)/n))*.8+t*.2; f = (1-t2**2.2)**.8*(.58+.42*(1-t2))+.10*(1-t); g = 1+.42*b1(math.cos(a)*1.4+k*7, math.sin(a)*1.4, t*2.2+graine)+.10*math.sin(a*6+k+t*2); rr = r*max(f*g, .02)
        return V((x+p*t*t*h+math.cos(a)*rr, y+math.sin(a)*rr*.8, h*t+1.5*math.sin(a*2+k)*t))
    for k, (x, y, r, h, p) in enumerate(liste):
        som = [surf(k, j/nr, 2*math.pi*i/na) for j in range(nr+1) for i in range(na)]; fac = [(j*na+i, j*na+(i+1) % na, (j+1)*na+(i+1) % na, (j+1)*na+i) for j in range(nr) for i in range(na)]
        q = len(som); som.append(V((x+p*h-r*.05, y, h+1.6))); fac += [(nr*na+i, nr*na+(i+1) % na, q) for i in range(na)]
        o = A.maillage("pic", som, fac, m); md = o.modifiers.new("d", "DECIMATE"); md.ratio = min(1, (.3+.7*h/95)*.42); objs.append(applique(o))
        for e in range(1+int(h/26)):
            a = -math.pi/2+rnd.choice((-1, 1))*rnd.uniform(.5, 1.5); t = rnd.uniform(.42, .86) if e else .97; c = surf(k, t, a); u = 1.9+rnd.random()*1.1; s = 1 if math.cos(a) > 0 else -1
            for d in ((s*1.2, 0, 1.2, 1.6), (s*2.9, -.3, .5, 1.15), (-s*.3, .2, 2.4, 1.1)): pins.append(A.boule("pin", c+V(d[:3])*u, d[3]*u, pin, taille=(1.15, .8, .48), detail=2))
    b = [fusion("brume", [A.boule("l", (x, y, z), r, br, taille=(1.25, .8, .62)) for x, y, z, r in lobes], br, voxel=.8, tris=4200, lisse=1, plat=0)]
    produire(nom, objs+pins+b, contour=0, lisse=22, vues=[dict(cible=(0,0,45), distance=L*3.2, azimut=8, hauteur=3, perso=False)])
MO = {"MontagneA": ([(0,0,17,92,.03),(-17,5,12,64,-.05),(16,6,12,55,.06),(-8,-9,8,36,-.04),(27,2,8,33,.05)], 74, 2),
      "MontagneB": ([(-8,2,14,90,-.05),(10,1,12,70,.09),(-22,5,9,45,-.05),(22,6,9,38,.08)], 64, 9)}
def soleil():
    n = 220; pts = []; m = peinture()
    for i in range(n): a = 2*math.pi*i/n; c, s = math.cos(a), math.sin(a); r = 99+1.0*b1(c*2, s*2)+.8*b1(c*9, s*9, 3)-1.2*max(0, b1(c*22, s*22, 8)-.2); pts.append((r*c, 100+r*s))
    finir("Soleil", A.finaliser_lueur("Soleil", [A.profil("s", pts, 2, m, biseau=0)], couleur=A.rgb(255,158,62)), [dict(cible=(0,0,100), distance=300, azimut=0, hauteur=1, perso=False, sol=False)])
for n in choisis(["Fuji", *MO, *NU, "Soleil"]): pics(n, *MO[n]) if n in MO else nuage(n, *NU[n]) if n in NU else (fuji if n == "Fuji" else soleil)()
