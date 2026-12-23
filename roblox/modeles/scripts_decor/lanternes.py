from deco import *
hexa = lambda a: cos(pi/6)/cos((a % (pi/3))-pi/6)
hx = lambda a, r, z: (r*hexa(a), z)
coin = lambda a: abs(1-(a % (pi/3))/(pi/6))**3        # 1 aux angles, 0 au milieu des cotes
def mousse(N, c):
    c = fissures(.7, .02, .52)(N, c)
    nz = N.n("SeparateXYZ", 2, {0: N.n("NewGeometry", "Normal")})
    m = N.math("MULTIPLY", N.seuil(nz, .45, .03), N.seuil(N.bruit(.8, 2), .56, .012))
    return N.mel(m, c, A.rgb(120, 126, 66))
def pierre():
    A.vider(); P = M("pierre", A.PIERRE_CHAUDE, motif=mousse, trait=.04, ao=.8, bas=A.rgb(112, 66, 96), hauteur=(-.5, 3.5), usure=.6); lum = []
    noir = M("noir", NOIRE, trait=0, usure=0); feu = P
    p = [tour("kiso", [(1.5, 0), (1.52, .3), (1.42, .42)], P, 6, biseau=.05, phase=.03, forme=None)]
    p.append(tour("lotus", [(1.22, .38), (1.3, .6), (1.0, .86), (.62, .98)], P, 24, etoile=.07, dents=8))
    p.append(tour("sao", [(.60, .9), (.50, 1.15), (.46, 1.6), (.58, 1.68), (.60, 1.84), (.48, 1.92), (.47, 2.3), (.58, 2.55)], P, 14))
    p.append(tour("chudai", [(.55, 2.45), (.8, 2.6), (1.2, 2.86), (1.28, 2.9), (1.28, 3.14), (1.14, 3.22)], P, 6, biseau=.04))
    f = tour("feu", [(.80, 3.2), (.80, 4.45)], feu, 6); lum.append(f)
    for z in (3.2, 4.24): p.append(tour("cadre", [(.78, z), (.98, z), (.98, z+.18), (.78, z+.18)], P, 6))
    for k in range(6):
        a = k*pi/3; p.append(A.boite("montant", (.88*cos(a), .88*sin(a), 3.8), (.2, .2, 1.1), P, rot=(0, 0, k*60), biseau=.04))
        a += pi/6; r = .80*cos(pi/6)+.03
        for d in (-.13, .13): p.append(A.boite("barreau", (r*cos(a)-d*sin(a), r*sin(a)+d*cos(a), 3.8), (.05, .055, .9), noir, rot=(0, 0, math.degrees(a)), biseau=0))
        p.append(A.boite("barreau", (r*cos(a), r*sin(a), 3.8), (.05, .7, .055), noir, rot=(0, 0, math.degrees(a)), biseau=0))
    def kasa(a, r, z):
        f = min(1, r/1.7)**2.2*coin(a); return (r*hexa(a)*(1+.06*f), z+.30*f+.22)
    p.append(tour("kasa", [(.8, 4.2), (1.55, 4.17), (1.72, 4.24), (1.74, 4.42), (1.25, 4.60), (.8, 4.84), (.5, 5.08), (.34, 5.2)], P, 36, forme=kasa))
    for k in range(6):  # volutes relevees aux angles
        a = k*pi/3; q = [(1.5, 4.62), (1.72, 4.72), (1.93, 4.90), (1.98, 5.12), (1.84, 5.25), (1.70, 5.16)]
        p.append(tuyau("volute", [(r*cos(a), r*sin(a), z+.22) for r, z in q], [.12, .15, .15, .13, .11, .07], P, 6))
    p.append(tour("joyau", [(.30, 5.34), (.46, 5.44), (.46, 5.54), (.27, 5.62), (.40, 5.78), (.42, 5.94), (.30, 6.12), (.12, 6.27), (.02, 6.44)], P, 14))
    bpy.context.view_layer.update()
    for o in p+lum: o.data.transform(o.matrix_world); o.matrix_world = Matrix(); deplace(o, lambda v: Vector((v.x, v.y, v.z*.88)))
    tourne(p+lum, pi/6)
    fini("LanternePierre", p, dict(cible=(1, -1, 2.7), distance=14, azimut=20, hauteur=8, perso=(4.2, 0, 0)), contour=.045, lisse=40, lueurs=lum)
def papier():
    A.vider()
    CX, CZ, RL, HL = 2.35, 5.35, 1.45, 3.1
    noir = M("noir", NOIRE, trait=.03); dore = M("or", OR, trait=0, usure=0); lum = []; cercle = M("cercle", A.rgb(132, 24, 40), trait=0, usure=0, ombrage=False)
    bois_ = M("bois", A.BOIS_SOMBRE, motif=veines("z")); P = M("pierre", A.PIERRE_CHAUDE, motif=fissures(.7), trait=.04, bas=A.rgb(112, 66, 96), hauteur=(-.2, 1.2))
    encre = M("encre", EC, trait=0, ombrage=False, pinceau=0, usure=0); fil = M("fil", LAQUE2, trait=0, ao=.3, usure=0); paille = M("paille", PAILLE, trait=0, ao=.3, usure=0)
    p = caillou("pied", 1.05, .75, P, (0, 0, 0), 3, cotes=9) + caillou("pied2", .72, .5, P, (0, 0, .6), 8, cotes=8)
    B = [(0, 0, .5), (.05, 0, 2), (-.05, 0, 3.6), (-.12, 0, 5.2), (0, 0, 6.8), (.35, 0, 8.0), (1.05, 0, 8.75), (1.9, 0, 8.95), (2.6, 0, 8.75), (3.0, 0, 8.3), (2.95, 0, 7.9), (2.7, 0, 7.85)]
    p.append(A.tube("mat", B, [.27, .25, .23, .22, .21, .20, .18, .16, .14, .12, .10, .07], bois_, 8))
    p.append(A.tube("bras", [(-.05, 0, 6.1), (.5, 0, 6.5), (.95, 0, 7.3), (1.1, 0, 8.65)], [.09, .11, .11, .09], bois_, 8))
    for z in (1.6, 6.0, 7.0): p += corde("ligature", [(.03*(z < 3)-.06*(z > 3 and z < 6.5)+(.05 if z > 6.5 else 0)+.27*cos(2*pi*i/10), .27*sin(2*pi*i/10), z+i*.028) for i in range(21)], .13, paille, pas=.5, brins=1, cotes=5)
    # lanterne plissee
    prof, rg = [], []; n = 11
    for i in range(2*n+1):
        t = i/(2*n); r = RL*(.60+.40*sin(pi*(.06+.88*t))**.62)+(0 if i % 2 == 0 else .07); prof.append((r, (t-.5)*HL)); rg.append(i/2+.5)
    k = 18; o = lofte("lanterne", [[(CX+r*cos(2*pi*j/k), r*sin(2*pi*j/k), CZ+z) for j in range(k)] for r, z in prof], fil); lum.append(o)
    for r, z in prof[2:-1:2]: p.append(lofte("cercle", [[(CX+q*cos(2*pi*j/k), q*sin(2*pi*j/k), CZ+z+h) for j in range(k)] for q, h in ((r+.0, -.055), (r+.05, -.035), (r+.05, .035), (r+.0, .055))], cercle, bouts=False))
    for s in (-1, 1):
        z = CZ+s*HL/2; p.append(tour("coiffe", sorted([(.8, z-s*.1), (1.03, z-s*.06), (1.03, z+s*.26), (.8, z+s*.32)], key=lambda q: q[1]), noir, 18, (CX, 0, 0)))
        p.append(tour("filet", [(.95, z+s*.1-.05), (1.09, z+s*.1-.05), (1.09, z+s*.1+.05), (.95, z+s*.1+.05)], dore, 18, (CX, 0, 0)))
    p.append(A.tube("anse", [(CX-.75, 0, CZ+HL/2+.2), (CX-.6, 0, CZ+HL/2+.75), (CX, 0, CZ+HL/2+1.05), (CX+.6, 0, CZ+HL/2+.75), (CX+.75, 0, CZ+HL/2+.2)], .06, noir, 6))
    p.append(A.tube("fil", [(CX, 0, CZ+HL/2+.95), (CX, 0, 8.9)], .05, noir, 6))
    def enroule(v):
        t = min(1, max(0, (v.z-CZ)/HL+.5)); r = RL*(.60+.40*sin(pi*(.06+.88*t))**.62)+.09; a = v.x/RL; e = r+(-v.y); return Vector((CX+e*sin(a), -e*cos(a), v.z))
    q = sans_contour(kanji("拳", 2.15, .12, encre, (0, 0, CZ), gras=.018, res=1, decoupe=("x", .3), deforme=enroule)); p.append(q)
    p += tourne(copie([q]), pi, (CX, 0, 0))
    p += pompon((CX, 0, CZ-HL/2-.5), .95, .27, fil, dore, 12)
    fini("LanternePapier", p, dict(cible=(1.1, 0, 4.6), distance=19, azimut=18, hauteur=8, perso=(-3.5, 0, 0)), contour=.05, lisse=45, lueurs=lum, couleur=A.LUEUR_ROUGE)
def banniere():
    A.vider(); L, Z0, Z1 = 1.4, 1.6, 11.2
    vent = lambda v: Vector((v.x+.28*sin(v.z*.62+.4)*(v.x+L)/2/L, v.y+(.14+.42*(v.x+L)/(2*L))*sin(v.z*.95+v.x*1.1)*min(1, (Z1-v.z)*.45+.15), v.z-.10*sin(v.x*1.6+.6)*((Z1-v.z)/9)))
    def dessin(N, c):
        a = N.axes(); x, z = N.math("ADD", a[0], 0), a[2]
        tri = N.math("MULTIPLY", N.math("ABSOLUTE", N.math("SUBTRACT", N.math("FRACT", N.math("ADD", N.math("DIVIDE", x, .933), .5)), .5)), 1.9)
        b = N.math("ADD", z, tri)
        h = N.math("SUBTRACT", z, tri)
        c = N.mel(N.seuil(b, 3.62, .015), OR, c); c = N.mel(N.seuil(b, 3.45, .015), A.rgb(76, 44, 116), c)
        c = N.mel(N.seuil(h, 9.93, .015), c, OR); return N.mel(N.seuil(h, 10.1, .015), c, A.rgb(76, 44, 116))
    tissu = M("tissu", LAQUE2, trait=.03, motif=dessin, ao=.5, usure=0, bas=A.LAQUE_OMBRE, hauteur=(-2, 12)); encre = M("encre", A.CREME, trait=0, ombrage=False, pinceau=.08, usure=0)
    bois = M("bois", A.BOIS_SOMBRE, motif=veines("z")); noir = M("noir", NOIRE, trait=0); dore = M("or", OR, trait=.02, usure=0)
    P = M("pierre", A.PIERRE_CHAUDE, motif=fissures(.7), trait=.04); rouge = M("rouge", A.rgb(104, 58, 140), trait=0, ao=.3, usure=0)
    nx, nz = 7, 26; v, f = [], []
    for c in (-1, 1):
        for j in range(nz+1):
            for i in range(nx+1):
                v.append(vent(Vector((L*(2*i/nx-1), c*.04, Z0+(Z1-Z0)*j/nz))))
    m = nx+1; o = m*(nz+1)
    for j in range(nz):
        for i in range(nx): a = j*m+i; f += [(a, a+1, a+m+1, a+m), (o+a, o+a+m, o+a+m+1, o+a+1)]
        a = j*m; b = a+nx; f += [(a, a+m, o+a+m, o+a), (b, o+b, o+b+m, b+m)]
    for i in range(nx): f += [(i, o+i, o+i+1, i+1), (nz*m+i, nz*m+i+1, o+nz*m+i+1, o+nz*m+i)]
    p = [A.maillage("tissu", v, f, tissu)]
    # 一 : vrai coup de pinceau, attaque epaisse et sortie seche
    trait = [(-1.12, .10), (-1.0, .30), (-.78, .22), (-.3, .20), (.2, .27), (.62, .40), (.82, .52), (1.12, .30), (1.05, .12), (.8, .06), (.95, -.02), (.5, -.03), (0, -.10), (-.5, -.16), (-.85, -.22), (-1.05, -.14)]
    q = A.profil("trait", trait, .16, encre, 0); b = bmesh.new(); b.from_mesh(q.data)
    for k in range(-4, 5): bmesh.ops.bisect_plane(b, geom=b.verts[:]+b.edges[:]+b.faces[:], plane_co=(k*.24, 0, 0), plane_no=(1, 0, 0))
    b.to_mesh(q.data); b.free(); p.append(sans_contour(deplace(q, lambda v: vent(v+Vector((0, 0, 8.75))))))
    p.append(sans_contour(kanji("撃", 3.0, .16, encre, (0, 0, 6.35), gras=.012, res=1, decoupe=("xz", .42), deforme=vent)))
    X = -L-.34
    p.append(tuyau("hampe", [(X, 0, .4), (X+.03, 0, 4), (X-.02, 0, 8), (X, 0, 12.0)], [.17, .15, .14, .12], bois, 8))
    p.append(tour("pointe", [(.12, 11.95), (.25, 12.02), (.25, 12.14), (.13, 12.2), (.24, 12.38), (.22, 12.55), (.02, 12.92)], dore, 10, (X, 0, 0)))
    p.append(tuyau("traverse", [(X-.3, 0, Z1+.24), (0, 0, Z1+.30), (L+.3, 0, Z1+.22)], [.09, .09, .08], bois, 6))
    for i in range(5):
        x = -L+.2+i*(2*L-.4)/4; p.append(A.boite("passant", (x, 0, Z1+.14), (.2, .24, .42), noir, biseau=0))
    for i in range(7): p.append(A.boite("passant", (X+.17, 0, 2.2+i*1.42), (.52, .36, .22), noir, biseau=0))
    p += pompon((L+.28, 0, Z1-.02), .8, .2, rouge, dore, 10)
    p += caillou("pied", .95, .62, P, (X, 0, 0), 4, cotes=9) + caillou("pied2", .55, .5, P, (X, 0, .5), 9, cotes=7)
    bpy.context.view_layer.update()
    for o in p: o.data.transform(o.matrix_world); o.matrix_world = Matrix(); o.data.transform(Matrix.Translation((.17, 0, 0)))
    fini("Banniere", p, dict(cible=(0, 0, 6.2), distance=25, azimut=22, hauteur=6, perso=(3.6, 0, 0)), contour=.05, lisse=50)
def guirlande():
    """Corde de 40 le long de X, attaches a z = 0 en x = -20 et +20 ; elle pend de 3,2."""
    A.vider(); lum, p = [], []; c = M("corde", A.rgb(120, 66, 56), trait=0, usure=.3, ao=.2); o = M("orange", A.rgb(232, 116, 44), trait=0, ombrage=False, usure=0, ao=.3, pinceau=.12); n = M("noir", NOIRE, trait=0, usure=.4); rg = M("rouge", LAQUE2, trait=0, usure=0)
    f = lambda x: -3.2*(1-(x/20)**2); pts = [(-20+40*i/96, 0, f(-20+40*i/96)) for i in range(97)]
    p += corde("corde", pts, .13, c, pas=1.1, brins=2, cotes=4)
    for s in (-1, 1): p.append(A.boule("noeud", (s*19.7, 0, f(19.7)), .26, c, (1, 1, 1.1), 1)); p.append(tuyau("brin", [(s*19.6, 0, f(19.6)), (s*19.45, -.1, f(19.6)-.5), (s*19.55, .05, f(19.6)-1.1)], [.08, .07, .03], c, 4))
    for i in range(7):
        x = -16.8+i*5.6; z = f(x); h = 1.75; y = z-1.75
        p.append(tour("noeud", [(.08, -.22), (.2, -.14), (.2, .14), (.08, .22)], c, 6, (x, 0, z))); p.append(tuyau("anse", [(x, 0, z-.1), (x, 0, y+h*.62)], [.05, .05], n, 4)); lampion(p, lum, (x, 0, y), .92, h, o, n, 12, 6, attache=0)
        p.append(tour("gland", [(.05, -.0), (.12, -.1), (.1, -.2), (.2, -.62), (.05, -.6)], rg, 6, (x, 0, y-h*.6)))
    fini("Guirlande", p, {"": dict(cible=(0, 0, -2.2), distance=42, azimut=14, hauteur=-6, perso=(0, -1, -11), sol=False), "_detail": dict(cible=(2.8, 0, -4), distance=13, azimut=20, hauteur=-4, perso=False, sol=False)}, contour=0, lisse=60, lueurs=lum, sol=False, texture=512)
def ciel():
    A.vider(); lum, p = [], []; n = 16; car = lambda a, r: r/(abs(cos(a))**3.2+abs(sin(a))**3.2)**(1/3.2)      # carre tres arrondi
    pap = M("pap", A.rgb(238, 140, 62), trait=0, ombrage=False, usure=0, ao=.2); boisc = M("bois", A.BOIS_CHAUD, trait=.02, ao=.3); R = [(.60, .12), (.74, .5), (.88, 1.1), (.94, 1.7), (.86, 2.15), (.55, 2.42), (.02, 2.5)]
    lum.append(lofte("sac", [[(car(2*pi*k/n, r)*cos(2*pi*k/n), car(2*pi*k/n, r)*sin(2*pi*k/n), z) for k in range(n)] for r, z in R], pap))
    for k in range(4):   # quatre baguettes sur les angles, sous le papier
        a = pi/4+k*pi/2; q = [(car(a, r)+.015, z) for r, z in R[:-1]]; p.append(lofte("arete", [[(r*cos(a)-d*sin(a), r*sin(a)+d*cos(a), z) for r, d in ((r0-.04, -.045), (r0+.025, -.03), (r0+.025, .03), (r0-.04, .045))] for r0, z in q], pap))
    for r0, z, h, m in ((.61, .06, .13, boisc), (.735, .52, .05, pap), (.945, 1.62, .05, pap)): p.append(lofte("cercle", [[(car(2*pi*k/n, r)*cos(2*pi*k/n), car(2*pi*k/n, r)*sin(2*pi*k/n), y) for k in range(n)] for r, y in ((r0-.04, z), (r0+.03, z), (r0+.03, z+h), (r0-.04, z+h))], m, boucle=True))
    for a in (0, pi/2): p.append(tuyau("fil", [(.6*cos(a), .6*sin(a), .10), (-.6*cos(a), -.6*sin(a), .10)], .025, boisc, 4))
    p.append(tour("coupelle", [(.06, 0), (.16, .04), (.17, .14), (.05, .16)], boisc, 8)); lum.append(tour("flamme", [(.1, .15), (.13, .26), (.07, .4), (.01, .55)], pap, 6))
    en = M("encre", A.rgb(176, 56, 44), trait=0, ombrage=False, pinceau=0, usure=0); k = kanji("願", .98, .06, en, (0, 0, 1.10), gras=.008, res=1, decoupe=("xz", .25))
    def colle(v):
        i = max(0, min(len(R)-2, next((i for i in range(len(R)-1) if v.z < R[i+1][1]), 0))); t = (v.z-R[i][1])/(R[i+1][1]-R[i][1]); r = R[i][0]+(R[i+1][0]-R[i][0])*t; a = -pi/2+v.x/r; q = car(a, r)+.012-v.y; return Vector((q*cos(a), q*sin(a), v.z))
    p.append(deplace(k, colle))
    fini("LanterneCiel", p, dict(cible=(0, 0, 1.25), distance=7, azimut=24, hauteur=-8, perso=False, sol=False), contour=0, lisse=50, lueurs=lum, sol=False, texture=512)
for x in (sys.argv[1:] or ["pierre", "papier", "banniere", "guirlande", "ciel"]): globals()[x]()
