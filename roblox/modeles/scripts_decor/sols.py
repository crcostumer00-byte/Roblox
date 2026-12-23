from deco import *
def tatami():
    A.vider(); R = random.Random(11)
    # pavage de nattes 4 x 8 sans croix a quatre coins (cellules de 4)
    n = 6; g = [[0]*n for _ in range(n)]; nattes = []
    def croix():
        for i in range(1, n):
            for j in range(1, n):
                q = (g[i-1][j-1], g[i-1][j], g[i][j-1], g[i][j])
                if all(q) and len(set(q)) == 4: return True
    def pose(k):
        c = next(((i, j) for i in range(n) for j in range(n) if not g[i][j]), None)
        if not c: return True
        i, j = c; d = [(0, 1), (1, 0)]; R.shuffle(d)
        for a, b in d:
            if i+a < n and j+b < n and not g[i+a][j+b]:
                g[i][j] = g[i+a][j+b] = k; nattes.append((i, j, a, b))
                if not croix() and pose(k+1): return True
                g[i][j] = g[i+a][j+b] = 0; nattes.pop()
        return False
    assert pose(1); print("[tatami]", len(nattes), "nattes")
    def natte(sens, ton):   # sens 0 : grand cote selon x
        long, court = ("x", "y") if sens == 0 else ("y", "x")
        def f(N, c):
            a = N.axes(); u, w = a[sens], a[1-sens]          # u le long, w en travers
            # brins de jonc : fins traits d'encre verte, interrompus
            b = lignes(N, u, .42, .05); m = N.seuil(N.bruit(1.1, 2, (.5, 1, 1) if sens else (1, .5, 1)), .47, .02)
            c = N.mel(N.math("MULTIPLY", b, m), c, A.assombrir(ton, .74, (1, .98, .9)))
            # distance au bord dans la natte (demi-largeur 2)
            o = attribut(N, "rang"); return c
        return f
    p = []; tons = [A.rgb(204, 178, 98), A.rgb(190, 164, 86), A.rgb(216, 188, 112)]
    mats = {(s, i): M(f"natte{s}{i}", t, motif=natte(s, t), trait=.03, ao=.25, pinceau=.05, usure=.25) for s in (0, 1) for i, t in enumerate(tons)}
    def galon(sens):
        def f(N, c):
            a = N.axes(); u, w = a[sens], a[1-sens]
            fu = N.math("SUBTRACT", N.math("FRACT", N.math("DIVIDE", u, .8)), .5); fw = N.math("SUBTRACT", N.math("ABSOLUTE", attribut(N, "rang")), 0)
            d = N.math("ADD", N.math("MULTIPLY", N.math("ABSOLUTE", fu), .8), N.math("MULTIPLY", fw, 1.0))
            return N.mel(N.seuil(d, .15, .02), OR, c)
        return f
    gal = [M(f"galon{s}", A.rgb(84, 40, 92), motif=galon(s), trait=.03, ao=.2, pinceau=0, usure=0) for s in (0, 1)]
    cadre = M("cadre", A.BOIS_SOMBRE, motif=veines("x"))
    p.append(A.boite("assise", (0, 0, .14), (24, 24, .28), cadre, biseau=.05))
    C = 4*23.5/24; GL = .34
    for i, j, a, b in nattes:
        s = 0 if a else 1; k = R.randrange(3); h = .40; J = .035
        x0, x1 = -11.75+i*C+J, -11.75+(i+a+1)*C-J; y0, y1 = -11.75+j*C+J, -11.75+(j+b+1)*C-J
        cx, cy, lx, ly = (x0+x1)/2, (y0+y1)/2, x1-x0, y1-y0
        z = .385; p.append(A.boite("natte", (cx, cy, z/2+.05), (lx, ly-2*GL, z-.1) if s == 0 else (lx-2*GL, ly, z-.1), mats[(s, k)], biseau=.03))
        for d in (-1, 1):
            if s == 0: o = A.boite("galon", (cx, cy+d*(ly-GL)/2, .23), (lx, GL, .34), gal[0], biseau=0)
            else: o = A.boite("galon", (cx+d*(lx-GL)/2, cy, .23), (GL, ly, .34), gal[1], biseau=0)
            # coupe mediane : attribut = distance a l'axe du galon
            bm = bmesh.new(); bm.from_mesh(o.data); no = Vector((0, 1, 0)) if s == 0 else Vector((1, 0, 0))
            bmesh.ops.bisect_plane(bm, geom=bm.verts[:]+bm.edges[:]+bm.faces[:], plane_co=(0, 0, 0), plane_no=no); bm.to_mesh(o.data); bm.free()
            pose_attr(o, "rang", [abs(v.co.y if s == 0 else v.co.x) for v in o.data.vertices]); p.append(o)
    fini("Tatami", p, {"": dict(cible=(0, 0, 0), distance=36, azimut=25, hauteur=32, perso=(0, 0, .4)), "_detail": dict(cible=(-4, -6, .3), distance=13, azimut=25, hauteur=28, perso=False)}, contour=.045, lisse=35)

def torique(N, T, ech, detail=2.0, graine=0.0):
    """Bruit qui se raccorde tous les T studs."""
    a = N.axes(); k = 2*pi/T; r = T/(2*pi)*ech
    s = lambda i, op: N.math("MULTIPLY", N.math(op, N.math("MULTIPLY", a[i], k)), r)
    v = N.n("CombineXYZ", 0, {0: N.math("ADD", s(0, "COSINE"), graine), 1: s(0, "SINE"), 2: s(1, "COSINE")})
    return N.n("TexNoise", 0, {"Vector": v, "W": s(1, "SINE"), "Scale": 1.0, "Detail": detail}, noise_dimensions="4D")
def barriere():
    A.vider(); rV = M("rV", A.LAQUE, motif=veines("z"), ao=.6, bas=A.LAQUE_OMBRE, hauteur=(0, 2)); rH = M("rH", A.LAQUE, motif=veines("x"), ao=.6)
    noir = M("noir", NOIRE, trait=0); dore = M("or", OR, trait=.02, ao=.5, usure=0); P = M("pierre", A.PIERRE_CHAUDE, motif=fissures(.7))
    p = []
    for s in (-1, 1):
        x = s*2.5
        p += caillou("pied", .52, .3, P, (x, 0, 0), 6+s, cotes=8)
        p.append(tour("poteau", [(.27, .2), (.25, 1.2), (.235, 2.36)], rV, 12, (x, 0, 0)))
        p.append(tour("bague", [(.24, .30), (.33, .32), (.33, .62), (.24, .66)], noir, 12, (x, 0, 0)))
        p.append(tour("giboshi", [(.22, 2.28), (.34, 2.32), (.34, 2.42), (.20, 2.46), (.20, 2.52), (.31, 2.62), (.33, 2.74), (.24, 2.86), (.09, 2.94), (.02, 3.0)], dore, 12, (x, 0, 0)))
        for z in (1.0, 2.02): p.append(tour("clou", [(.02, 0), (.10, .0), (.07, .07), (.02, .08)], dore, 8)); p[-1].data.transform(Matrix.Translation((x, -.25, z)) @ Matrix.Rotation(pi/2, 4, "X"))
    # lisse haute bombee, lisse basse ; arrivent a l'horizontale aux extremites pour se raccorder
    a = lambda x: .07*cos(2*pi*x/5)
    n = 13; X = [-5+10*i/(n-1) for i in range(n)]
    p.append(lofte("lisse", [[(x, y, z+a(x)) for y, z in ((-.15, 1.92), (.15, 1.92), (.21, 2.03), (.15, 2.15), (-.15, 2.15), (-.21, 2.03))] for x in X], rH))
    p.append(poutre("basse", [(x, .90, 1.12, .12, .12, 0) for x in (-5, 0, 5)], rH, 0)); p.append(poutre("seuil", [(x, .34, .54, .12, .12, 0) for x in (-5, 0, 5)], rH, 0))
    for i in range(10):
        x = -4.5+i
        if abs(abs(x)-2.5) < .1: continue
        p.append(A.boite("balustre", (x, 0, .72), (.15, .13, .44), rV, biseau=0))
        if i in (0, 3, 6, 9) or 1: p.append(tour("fleuron", [(.09, 1.08), (.13, 1.2), (.07, 1.42), (.08, 1.62), (.17, 1.86), (.14, 1.98)], noir if i % 2 else rV, 6, (x, 0, 0)))
    fini("Barriere", p, dict(cible=(0, 0, 1.4), distance=14, azimut=22, hauteur=12, perso=(0, 2.5, 0)), contour=.045, lisse=40, texture=512)

def socle():
    A.vider(); R = random.Random(9); P = M("pierre", A.PIERRE_CHAUDE, motif=fissures(.42, .02, .5), trait=.045, ao=.5, usure=.6); P2 = M("pierre2", A.rgb(186, 146, 138), motif=fissures(.42, .02, .55), trait=.045, ao=.5, usure=.6)
    fond = M("joint", A.rgb(70, 34, 58), trait=0, pinceau=0, usure=0); p = [A.boite("fond", (0, 0, .2), (25.4, 5.4, .4), fond, biseau=0)]
    def bloc(x0, x1, y0, y1, m, dehors=0):
        j = .045; w = lambda: R.uniform(-.05, .05); t = .11
        b = [(x0+j, y0+j), (x1-j+0, y0+j), (x1-j, y1-j), (x0+j, y1-j)]; k = R.uniform(-.12, .12)*0
        base = []                 # contour a coins casses, legerement irregulier
        for i, (x, y) in enumerate(b):
            a, c = Vector(b[i-1]), Vector(b[(i+1) % 4]); q = Vector((x, y)); r = R.uniform(.10, .30)
            base += [q+(a-q).normalized()*r, q+(c-q).normalized()*R.uniform(.10, .30)]
        c0 = sum(base, Vector((0, 0)))/8; an = []
        for d, z in ((0.0, 0), (0, .42), (.075, .5)): an.append([(*(q-Vector((math.copysign(d, q.x-c0.x), math.copysign(d, q.y-c0.y)))), z) for q in base])
        p.append(lofte("bloc", an, m))
    # rang de bordure en longues pierres, coeur en dalles
    def coupes(a, b, n):
        c = [a+(b-a)*i/n for i in range(n+1)]; return [q+(R.uniform(-.55, .55) if 0 < i < n else 0) for i, q in enumerate(c)]
    for y0, y1, n, m in ((-3, -1.35, 6, P2), (-1.35, 1.35, 7, P), (1.35, 3, 6, P2)):
        c = coupes(-13, 13, n)
        for a, b in zip(c, c[1:]): bloc(a, b, y0, y1, m if R.random() < .75 else (P if m is P2 else P2))
    fini("Socle", p, dict(cible=(0, 0, 0), distance=36, azimut=22, hauteur=24, perso=(0, 0, .5)), contour=.05, lisse=30)

def terre():
    A.vider(); T = 40.0
    def motif(N, c):
        c = N.mel(N.math("MULTIPLY", N.seuil(torique(N, T, .11, 3, 0.0), .53, .05), .55), c, A.rgb(226, 156, 78))       # plages claires
        c = N.mel(N.math("MULTIPLY", N.seuil(torique(N, T, .15, 3, 5.0), .57, .04), .5), c, A.rgb(186, 108, 58))          # plages sombres
        c = N.mel(N.math("MULTIPLY", N.seuil(torique(N, T, .55, 3, 9.0), .60, .025), .45), c, A.rgb(238, 178, 104))      # touches de pinceau
        c = N.mel(N.math("MULTIPLY", N.seuil(torique(N, T, .75, 2, 13.0), .63, .02), .5), c, A.rgb(172, 94, 56))
        l = N.math("ABSOLUTE", N.math("SUBTRACT", torique(N, T, .42, 3, 17.0), .5)); m = N.seuil(torique(N, T, .30, 1, 21.0), .60, .03)
        c = N.mel(N.math("MULTIPLY", N.math("MULTIPLY", N.math("SUBTRACT", 1.0, N.seuil(l, .005, .003)), m), .75), c, A.rgb(136, 66, 50))   # craquelures
        c = N.mel(N.math("MULTIPLY", N.seuil(torique(N, T, 3.4, 0, 25.0), .80, .012), .6), c, A.rgb(150, 82, 56)); return N.mel(N.math("MULTIPLY", N.seuil(torique(N, T, 2.8, 0, 31.0), .815, .012), .55), c, A.rgb(244, 190, 120))
    m = M("terre", A.OCRE, motif=motif, trait=0, usure=0, pinceau=0, ao=.01, ombrage=False); p = [pave(-20, 20, -20, 20, 0, .5, m)]
    def nappe(t):
        import numpy as np      # fond de texture ocre + UV rentres d'un texel et demi : aucun filet sombre au raccord
        img = next(x.image for x in t[0].data.materials[0].node_tree.nodes if x.type == "TEX_IMAGE"); n = img.size[0]; q = np.empty(n*n*4, "f"); img.pixels.foreach_get(q); q = q.reshape(-1, 4)
        vide = np.abs(q[:, :3]-np.array(A.ENCRE)).max(1) < .03; q[vide, :3] = np.median(q[~vide, :3], 0); img.pixels.foreach_set(q.ravel()); img.update(); img.pack()
        uv = t[0].data.uv_layers[0].data
        for f in t[0].data.polygons:
            c = sum((uv[i].uv for i in f.loop_indices), Vector((0, 0)))/len(f.loop_indices)
            for i in f.loop_indices: d = uv[i].uv-c; uv[i].uv = c+Vector([math.copysign(max(0, abs(x)-1.5/n), x) for x in d])
        r = []
        for i in (-1, 0, 1):
            for j in (-1, 0, 1):
                if i or j: c = t[0].copy(); c.location = (i*T, j*T, 0); bpy.context.collection.objects.link(c); r.append(c)
        A.rendu("rendus/decor/SolTerre_repete.png", cible=(0, 0, 0), distance=95, azimut=20, hauteur=30, perso=(0, 0, .5)); A.rendu("rendus/decor/SolTerre_raccord.png", cible=(20, -20, 0), distance=34, azimut=30, hauteur=35, perso=(20, -20, .5))
        for c in r: bpy.data.objects.remove(c)
    fini("SolTerre", p, dict(cible=(0, 0, 0), distance=55, azimut=25, hauteur=35, perso=(0, 0, .5)), contour=0, apres=nappe)

def place():
    """Secteur de 45 degres centre sur -Y, origine au centre : 8 copies tournees de 45 degres font la place."""
    A.vider(); R = random.Random(21); A0 = -pi/2; H = pi/8
    kw = dict(ombrage=False, trait=.05, ao=.45, usure=.55)
    cot = lambda c: (lambda N, x: N.mel(N.seuil(N.n("SeparateXYZ", 2, {0: N.n("NewGeometry", "Normal")}), .45, .05), c, fissures(.33, .014, .56)(N, x)))     # chants plus sombres et violets
    B = [M(f"bord{i}", c, motif=cot(A.rgb(118, 62, 112)), **kw) for i, c in enumerate((A.rgb(212, 170, 160), A.rgb(200, 156, 154)))]
    S = [M(f"dalle{i}", c, motif=cot(A.rgb(96, 52, 92)), **kw) for i, c in enumerate((A.rgb(182, 136, 122), A.rgb(170, 122, 118), A.rgb(194, 146, 124)))]
    F = [M(f"fonce{i}", c, motif=cot(A.rgb(84, 44, 84)), **kw) for i, c in enumerate((A.rgb(132, 84, 108), A.rgb(120, 74, 102)))]
    joint = M("joint", A.rgb(82, 42, 70), trait=0, usure=0, pinceau=0, ao=.01, ombrage=False); dore = M("or", A.rgb(214, 150, 70), trait=.03, usure=0, ombrage=False, ao=.2); p = []
    def P(r, a, z): return (r*cos(A0+a), r*sin(A0+a), z)
    def bloc(r0, r1, a0, a1, z0, z1, m, j=.05, bis=.13, seg=None, nom="bloc", ouvert=True):
        """Pierre en portion d'anneau, dessus chanfreine, sans dessous."""
        seg = seg or max(1, round((a1-a0)*r1/3.6)); an = []
        for d, z in ((0, z0), (0, z1-bis), (bis, z1)):
            q = []
            for k in range(seg+1): t = k/seg; e = (j+d)/r1; q.append(P(r1-j-d, a0+e+(a1-a0-2*e)*t, z))
            for k in range(seg, -1, -1): t = k/seg; e = (j+d)/r0; q.append(P(r0+j+d, a0+e+(a1-a0-2*e)*t, z))
            an.append(q)
        n = len(an[0]); v = [x for q in an for x in q]; f = [(i*n+k, i*n+(k+1) % n, (i+1)*n+(k+1) % n, (i+1)*n+k) for i in (0, 1) for k in range(n)]
        w = 2*n; f += [(w+k, w+k+1, w+n-2-k, w+n-1-k) for k in range(seg)]
        me = bpy.data.meshes.new(nom); me.from_pydata(v, [], f); bm = bmesh.new(); bm.from_mesh(me); bm.normal_update(); haut = [x for x in bm.faces if abs(x.normal.z) > .9]
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.normal_update()
        if sum(x.normal.z*x.calc_area() for x in bm.faces) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
        bm.to_mesh(me); bm.free(); o = bpy.data.objects.new(nom, me); bpy.context.collection.objects.link(o); p.append(A._pose(o, nom, m, 0)); return o
    def fond(r0, r1, z):
        n = 6; v = [P(r, -H+2*H*i/n, z) for r in (r0, r1) for i in range(n+1)]; me = bpy.data.meshes.new("fond"); me.from_pydata(v, [], [(i, i+1, n+2+i, n+1+i) for i in range(n)]); bm = bmesh.new(); bm.from_mesh(me); bm.normal_update()
        if bm.faces[:][0].normal.z < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
        bm.to_mesh(me); bm.free(); o = bpy.data.objects.new("fond", me); bpy.context.collection.objects.link(o); p.append(A._pose(o, "fond", joint, 0))
    def rang(r0, r1, n, z0, z1, ms, jeu=0, **k):
        c = [-H]+[-H+2*H*i/n+R.uniform(-jeu, jeu)/r1 for i in range(1, n)]+[H]
        for a, b in zip(c, c[1:]): bloc(r0, r1, a, b, z0, z1-R.choice((0, 0, .02, .035)), R.choice(ms), **k)
    # --- trois marches : bordure epaisse, puis dalles
    for (r, ri, z, nb) in ((45, 39.4, .7, 8), (39.4, 33.8, 1.4, 7), (33.8, 0, 2.1, 6)):
        rang(r-1.9, r, nb, z-.72, z, B, jeu=.25, j=.045, bis=.16, nom="bordure")
        if ri: fond(ri-.2, r-1.7, z-.09); m = (r-1.9+ri)/2; rang(m, r-1.9, 7, z-.2, z-.03, S, jeu=.5); rang(ri-.1, m, 6, z-.2, z-.03, S, jeu=.5)
    z = 2.1; fond(8.6, 32.2, z-.1)
    # --- esplanade rayonnante : cercles clairs, rayons clairs, panneaux sombres
    rang(30.4, 31.9, 6, z-.2, z-.02, F, jeu=.3); rang(19.6, 21.0, 4, z-.2, z, B, jeu=.2); rang(10.9, 12.2, 3, z-.2, z, B, jeu=.1)
    for r0, r1, nr in ((21.0, 30.4, 3), (12.2, 19.6, 2)):
        w = .75
        for a in (-H, 0, H):       # rayons ; ceux des bords sont coupes en deux par le raccord
            for i in range(nr):
                ra, rb = r0+(r1-r0)*i/nr, r0+(r1-r0)*(i+1)/nr; e0 = 0 if a == -H else -w/((ra+rb)/2); e1 = 0 if a == H else w/((ra+rb)/2); bloc(ra, rb, a+e0, a+e1, z-.2, z-.01, R.choice(B), seg=1)
        for s in (0, 1):
            a0, a1 = -H+s*H, s*H; rm = (r0+r1)/2; g = w/rm; a0 += g; a1 -= g; k = 3; h = [r0+(r1-r0)*i/k for i in range(k+1)]
            for i in range(k):
                n = (2, 1, 2)[i] if r0 > 15 else (1, 2, 1)[i]; c = [a0]+[a0+(a1-a0)*(j/n+R.uniform(-.06, .06)) for j in range(1, n)]+[a1]
                for u, v in zip(c, c[1:]): bloc(h[i], h[i+1], u, v, z-.2, z-.04, R.choice(F if i == 1 else S))
    # cabochons dores au croisement
    for r in (20.3, 11.55):
        o = tour("cabochon", [(.62, z-.05), (.6, z+.05), (.42, z+.10), (.05, z+.12)], dore, 10, P(r, 0, 0)); p.append(o)
    # margelle autour du grand arbre (rayon libre 7)
    rang(8.6, 10.9, 3, z-.2, z-.03, S, jeu=.2); rang(7.0, 8.7, 3, z-.75, z+.55, B, jeu=.1, bis=.18, nom="margelle")
    def tout(t):
        r = []
        for i in range(1, 8): c = t[0].copy(); c.rotation_euler = (0, 0, i*pi/4); bpy.context.collection.objects.link(c); r.append(c)
        A.rendu("rendus/decor/PlaceRonde_complete.png", cible=(0, 0, 0), distance=125, azimut=20, hauteur=26, perso=(0, -20, 2.1)); A.rendu("rendus/decor/PlaceRonde_marches.png", cible=(4, -36, 0), distance=34, azimut=35, hauteur=12, perso=(6, -30, 2.1))
        for c in r: bpy.data.objects.remove(c)
    fini("PlaceRonde", p, dict(cible=(0, -25, 0), distance=62, azimut=22, hauteur=38, perso=(0, -25, 2.1)), contour=0, apres=tout, lisse=25)

def pont():
    A.vider(); q = dict(ao=.8); rV = M("rV", A.LAQUE, motif=veines("z"), bas=A.LAQUE_OMBRE, hauteur=(-1, 5), **q); rX = M("rX", A.LAQUE, motif=veines("x"), bas=A.LAQUE_OMBRE, hauteur=(-2, 5), **q)
    pl = M("pl", A.BOIS_CHAUD, motif=veines("y", .6), **q); pl2 = M("pl2", A.rgb(170, 100, 62), motif=veines("y", .6), **q); bs = M("bs", A.BOIS_SOMBRE, motif=veines("y"), **q); noir = M("noir", NOIRE, usure=.4); dore = M("or", OR, trait=.025, usure=0, ao=.4); P = M("pierre", A.PIERRE_CHAUDE, motif=fissures(.6), trait=.045); p = []; R = random.Random(2)
    L, W, F = 12.0, 3.7, 3.6; f = lambda x: .25+F*cos(pi*x/(2*L)*.985)**1.25; pente = lambda x: math.atan((f(x+.01)-f(x-.01))/.02)
    n = 30
    for i in range(n):      # platelage : planches une a une
        x = -L+(i+.5)*2*L/n; a = pente(x); l = 2*L/n/cos(a)*.95; w = W+.25+R.uniform(-.10, .10); o = pave(-l/2, l/2, -w, w, -.14, .14, R.choice((pl, pl2)), bis=.04, nom="planche"); o.data.transform(Matrix.Translation((x, 0, f(x)+R.uniform(-.02, .02))) @ Matrix.Rotation(-a, 4, "Y")); p.append(o)
    X = [-L+2*L*i/16 for i in range(17)]
    for s in (-1, 1):
        p.append(lofte("arc", [[(x, s*W+d, f(x)+z) for d, z in ((-.22, -1.0-.25*cos(pi*x/2/L)), (.22, -1.0-.25*cos(pi*x/2/L)), (.22, -.10), (-.22, -.10))] for x in X], rX)); p.append(lofte("chapeau", [[(x, s*W+d, f(x)+z) for d, z in ((-.32, -.02), (.32, -.02), (.32, .2), (-.32, .2))] for x in X], noir))
        g = lambda z, e, h, m, nom: p.append(lofte(nom, [[(x, s*W+d, f(x)+z+v) for d, v in ((-e, -h), (e, -h), (e*1.1, h*.3), (e*.5, h), (-e*.5, h), (-e*1.1, h*.3))] for x in X], m))
        g(2.45, .2, .16, rX, "lisse"); g(1.55, .11, .11, rX, "lisse2"); g(.62, .12, .13, rX, "lisse3")
        for i in range(7):
            x = -10.8+i*3.6; b = f(x); k = i in (0, 6); r = .36 if k else .26; h = 3.5 if k else 2.85
            p.append(tour("poteau", [(r*1.08, b-.7), (r, b+.6), (r*.94, b+h)], rV, 10, (x, s*W, 0))); p.append(tour("bague", [(r*.9, b+.2), (r*1.35, b+.24), (r*1.35, b+.5), (r*.9, b+.54)], dore, 10, (x, s*W, 0)))
            u = r/.27; p.append(tour("giboshi", [(.22*u, b+h-.06), (.36*u, b+h), (.36*u, b+h+.12*u), (.2*u, b+h+.18*u), (.33*u, b+h+.36*u), (.34*u, b+h+.5*u), (.22*u, b+h+.66*u), (.02, b+h+.92*u)], dore if k else noir, 10, (x, s*W, 0)))
        for i in range(24):
            x = -L+.55+i*1.0
            if min(abs(x-(-10.8+j*3.6)) for j in range(7)) > .3: p.append(pave(x-.07, x+.07, s*W-.07, s*W+.07, f(x)+.68, f(x)+1.5, rV))
        for e in (-1, 1): p += caillou("butee", .95, .85, P, (e*(L-.2), s*W, 0), 40+s+e*3, cotes=8, evase=.85); lampe = None
    for x in (-8, -4, 0, 4, 8): p.append(pave(x-.22, x+.22, -W-.55, W+.55, f(x)-.95, f(x)-.5, bs, bis=.05))
    for s in (-1, 1):       # piles sous le pont
        for x in (-5.2, 5.2): p.append(tour("pile", [(.42, 0), (.34, f(x)-.9)], bs, 9, (x, s*2.6, 0))); p += caillou("pied", .75, .5, P, (x, s*2.6, 0), int(50+x+s), cotes=7)
    for x in (-5.2, 5.2): p.append(barre((x, -2.6, .9), (x, 2.6, f(x)-1.2), .2, .3, bs)); p.append(barre((x, 2.6, .9), (x, -2.6, f(x)-1.2), .2, .3, bs))
    fini("Pont", p, {"": dict(cible=(0, 0, 3), distance=36, azimut=28, hauteur=12, perso=(0, 0, 3.95)), "_cote": dict(cible=(0, 0, 3), distance=36, azimut=4, hauteur=2, perso=(-6, -7, 0))}, contour=.05, lisse=40)
for x in (sys.argv[1:] or ["tatami", "terre", "place", "barriere", "pont", "socle"]): globals()[x]()
