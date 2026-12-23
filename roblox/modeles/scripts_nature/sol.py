from commun import *
A.vider()
ENC = A.ENCRE_CHAUDE
# ---------------------------------------------------------------- rochers
def mousse(N, c):
    n = N.n("NewGeometry", "Normal"); x = N.a.nodes.new("ShaderNodeSeparateXYZ"); N.met(x.inputs[0], n); h = N.math("ADD", x.outputs[2], N.math("MULTIPLY", N.math("SUBTRACT", N.bruit(1.1, 3), .5), 1.0))
    c = N.mel(N.seuil(N.bruit(.8, 2, (1, .6, 2.6)), .56, .01), c, A.rgb(126,96,120)); c = N.mel(N.seuil(N.bruit(2.6, 2), .66, .01), c, A.rgb(196,158,150))
    return N.mel(N.seuil(h, .98, .02), N.mel(N.seuil(h, .74, .02), c, A.MOUSSE), A.rgb(146,150,72))
def m_roche(H, nom="roche"): return A.matiere(nom, A.rgb(152,130,146), motif=mousse, trait=.03+.003*H, ao=.3+.12*H, pinceau=.12, encre=ENC, bas=A.rgb(150,92,78), haut=A.rgb(134,118,158), hauteur=(0, H), usure=.5)
def bloc(c, t, rnd, mat, coupes=11, penche=0, seg=2, enfonce=0):
    bpy.ops.mesh.primitive_cube_add(size=2, location=(0,0,0)); o = bpy.context.object; b = bmesh.new(); b.from_mesh(o.data)
    for i in range(coupes):
        a = i*2.39996+rnd.random(); z = rnd.uniform(-.25, .95); d = V((math.cos(a)*math.sqrt(1-z*z), math.sin(a)*math.sqrt(1-z*z), z)); r = bmesh.ops.bisect_plane(b, geom=b.verts[:]+b.edges[:]+b.faces[:], plane_co=d*rnd.uniform(.74, .98), plane_no=d, clear_outer=True)
        ar = [e for e in r["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
        if ar: bmesh.ops.contextual_create(b, geom=ar)
    bmesh.ops.remove_doubles(b, verts=b.verts, dist=.09); bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(o.data); b.free(); o.name = "roc"; o.data.materials.append(mat)
    for v in o.data.vertices: p = v.co; v.co = V((c[0]+(p.x+penche*(p.z+1)*.5)*t[0]*.5, c[1]+p.y*t[1]*.5, max(0, c[2]+(p.z+1)*.5*t[2])))
    m = o.modifiers.new("b", "BEVEL"); m.width = min(t)*.045; m.segments = seg; m.limit_method = "ANGLE"; m.angle_limit = math.radians(18); return o
def rocher(nom, blocs, graine, H):
    rnd = random.Random(graine); m = m_roche(H); o = [bloc(*b[:2], rnd, m, *b[2:]) for b in blocs]
    def enc(e):
        for k in range(len(blocs)*7):
            c, t = blocs[k % len(blocs)][:2]; a = -math.pi/2+rnd.uniform(-1.5, 1.5)+(math.pi if k % 3 == 0 else 0); z = c[2]+t[2]*rnd.uniform(.35, .85); L = t[2]*rnd.uniform(.15, .34); d = V((math.cos(a), math.sin(a), 0)); u = V((-d.y, d.x, 0)); s = rnd.choice((-1, 1)); p = V((c[0], c[1], z))+d*max(t)
            for q in range(1+(k % 2)*2): e.trait([p+u*(q*.17*max(1, H*.25)+s*.022*L*math.sin(i*1.3)+s*i*L*.035)+V((0, 0, -L*(1-.25*q)*i/12)) for i in range(13)], .04+.010*H, -d, forme=ATTAQUE, saut=H*.12)
    produire(nom, o, contour=.05, texture=1024 if H > 4 else 512, encre=enc, lisse=20, vues=[dict(cible=(0,0,H*.45), distance=H*3.4+2, azimut=20, hauteur=12, perso=(H*.75+1.6,0,0))])
R = {"RocherA": ([((-.2,.2,0),(4.4,3.8,7.2),12,.12),((2.3,-.5,0),(3.2,3,3.9),10,-.1),((-2.5,-.7,0),(2.6,2.5,2.6),9,.1),((.5,-2,0),(2,1.6,1.3),8)], 3, 7),
     "RocherB": ([((0,0,0),(5.4,3.6,3.3),12,.08),((2.7,.4,0),(2.6,2.6,1.9),9),((-2,-1.5,0),(2,1.6,1.2),9)], 14, 3.5),
     "RocherC": ([((0,0,0),(2.5,2.2,1.9),11,.1),((1.3,-.6,0),(1.2,1.1,.8),9)], 8, 2)}
# ---------------------------------------------------------------- petales et fleurs a plat
PET = [A.rgb(190,84,150), A.FLEUR, A.rgb(246,150,186), A.FLEUR_CLAIRE, A.rgb(255,206,196)]
class Plat:
    """Accumule des petites formes plates colorees par sommet."""
    def __init__(self): self.s, self.f, self.t = [], [], []
    def forme(self, p, u, w, n, pts, faces, cols): b = len(self.s); self.s += [p+u*x+w*y+n*z for x, y, z in pts]; self.f += [tuple(b+i for i in g) for g in faces]; self.t += cols
    def petale(self, p, a, q, t, n=V((0,0,1)), creux=.12):
        u, w = repere(n, (0,1,0)); u, w = u*math.cos(a)+w*math.sin(a), w*math.cos(a)-u*math.sin(a); c = lambda d: melange(PET, t+d)
        self.forme(p, u, w, n, [(k*q, l*q, h*q) for k, l, h in ((0,0,0),(.38,-.36,creux),(.86,-.34,creux*1.6),(.84,0,creux*.4),(1.0,.12,creux),(.82,.36,creux*1.6),(.36,.34,creux))], [(0,1,3),(1,2,3),(0,3,6),(3,4,5),(3,5,6)], [c(-.32), c(-.05), c(.12), c(-.12), c(.14), c(.12), c(-.05)])
    def fleur(self, p, a, q, t, n=V((0,0,1)), creux=.12):
        u, w = repere(n, (0,1,0))
        for i in range(5): self.petale(p, a+i*1.2566, q*(.94+.12*((i*7) % 3)/2), t+.05*(i % 2), n, creux)
        self.forme(p+n*q*.10, u, w, n, [(math.cos(i*1.2566)*q*.16, math.sin(i*1.2566)*q*.16, 0) for i in range(5)], [(0,1,2,3,4)], [A.rgb(255,196,96)]*5)
    def disque(self, p, q, col, bord, a0=0, fente=.45, n=11, z=.05):
        pts = [(0,0,0)]+[(math.cos(a0+fente/2+(6.283-fente)*i/n)*q, math.sin(a0+fente/2+(6.283-fente)*i/n)*q, z*(1 if i % 2 else .4)) for i in range(n+1)]
        self.forme(p, V((1,0,0)), V((0,1,0)), V((0,0,1)), pts, [(0,i+1,i+2) for i in range(n)], [col]+[bord if i % 2 else melange((col, bord), .5) for i in range(n+1)])
    def objet(self, nom, mat): return libre(nom, self.s, self.f, mat, self.t)
def petales(nom, graine, L, ry, nf, np):
    rnd = random.Random(graine); P = Plat(); pris = []
    def place(e):
        for _ in range(60):
            a = rnd.random()*6.283; r = L/2*rnd.random()**.75*.92; p = V((math.cos(a)*r, math.sin(a)*r*ry, 0))
            if all((p-q).length > e+f for q, f in pris): break
        pris.append((p, e)); return p
    for i in range(nf): q = rnd.uniform(.42, .62); P.fleur(place(q*.8)+V((0,0,.05)), rnd.random()*6, q, rnd.uniform(.5, .8))
    for i in range(np): q = rnd.uniform(.26, .46); n = V((rnd.gauss(0,.16), rnd.gauss(0,.16), 1)).normalized(); P.petale(place(q*.42)+V((0,0,.06)), rnd.random()*6.28, q, rnd.uniform(.35, .85), n, .16)
    produire(nom, [P.objet("p", peinture())], contour=0, texture=256, lisse=60, vues=[dict(cible=(0,0,0), distance=13, azimut=10, hauteur=42, perso=(0,L*.62,0))])
PE = {"PetalesSolA": (1, 8, .72, 7, 74), "PetalesSolB": (2, 7.4, .6, 4, 60), "PetalesSolC": (3, 8.4, .5, 9, 84), "PetalesSolD": (4, 6.4, .85, 3, 46)}
# ---------------------------------------------------------------- bassin
def bord(a): return V((math.cos(a)*(14.6+1.5*math.sin(2*a+.6)+.8*math.sin(3*a+2)), math.sin(a)*(9.7+.9*math.sin(3*a)+.7*math.cos(2*a+1)), 0))
def bassin():
    rnd = random.Random(17); n = 96; B = [bord(2*math.pi*i/n) for i in range(n)]; NIV = .42
    # eau : anneaux concentriques, distance au bord en attribut
    ks = (0, .3, .55, .75, .88, .96, 1.06); som = [V((0,0,NIV))]+[V((b.x*k, b.y*k, NIV)) for k in ks[1:] for b in B]; fac = [(0, 1+i, 1+(i+1) % n) for i in range(n)]
    for j in range(len(ks)-2):
        for i in range(n): a, b = 1+j*n, 1+(j+1)*n; fac.append((a+i, b+i, b+(i+1) % n, a+(i+1) % n))
    def me(N, c):
        x, y, z = N.axes(); d = N.math("ADD", lit(N, "prof"), N.math("MULTIPLY", N.math("SUBTRACT", N.bruit(.35, 2), .5), .32))
        c = N.mel(N.seuil(d, .60, .012), c, A.rgb(30,98,112)); c = N.mel(N.seuil(d, .80, .012), c, A.rgb(48,124,126)); c = N.mel(N.seuil(d, .945, .008), c, A.rgb(122,176,156))
        r = N.bruit(.42, 2, (.32, 1.7, 1)); ref = N.math("MULTIPLY", N.seuil(r, .605, .008), N.seuil(N.bruit(.12, 1), .46, .03))       # reflets du couchant, etires
        c = N.mel(N.math("MULTIPLY", ref, .92), c, A.rgb(236,140,74)); c = N.mel(N.math("MULTIPLY", N.seuil(r, .69, .008), N.seuil(N.bruit(.12, 1), .46, .03)), c, A.rgb(255,204,120))
        o = N.math("ABSOLUTE", N.math("SUBTRACT", N.bruit(.55, 1, (.45, 1.5, 1)), .5)); c = N.mel(N.math("MULTIPLY", N.math("SUBTRACT", 1.0, N.seuil(o, .012, .004)), .75), c, A.rgb(86,158,150))
        for cx, cy, R in ((-5, 1.5, 2.6), (6.2, -3, 2.0)):                       # ronds dans l'eau
            q = N.math("SQRT", N.math("ADD", N.math("POWER", N.math("SUBTRACT", x, cx), 2.0), N.math("POWER", N.math("MULTIPLY", N.math("SUBTRACT", y, cy), 1.0), 2.0)))
            for k in (1, .62, .28): c = N.mel(N.math("MULTIPLY", N.math("SUBTRACT", 1.0, N.seuil(N.math("ABSOLUTE", N.math("SUBTRACT", q, R*k)), .055, .02)), .8), c, A.rgb(214,168,160))
        return c
    eau = A.matiere("eau", A.rgb(20,68,92), motif=me, trait=0, ombrage=False, ao=.01, pinceau=0); o = A.maillage("eau", som, fac, eau)
    attribut(o, "prof", lambda c, i: 0 if i == 0 else ks[1+(i-1)//n]/1.0); eo = normales_douces(A.finaliser("Bassin_Eau", [o], contour=0, texture=1024)[0])
    if eo.data.attributes.get("prof"): eo.data.attributes.remove(eo.data.attributes["prof"])
    # berge et rochers
    terre = A.matiere("berge", A.OCRE_OMBRE, motif=lambda N, c: N.mel(N.seuil(N.bruit(.9, 3), .54, .01), c, A.rgb(120,62,54)), trait=0, ao=.8, pinceau=.1, haut=A.OCRE, hauteur=(0, .9)); m = m_roche(1.8); som, fac = [], []; pr = ((1.0, .1), (1.035, .55), (1.07, .72), (1.12, .5), (1.165, 0))
    for k, z in pr: som += [V((b.x*k+.0, b.y*(k+(k-1)*.5), max(0, z+(.12*noise.noise(b*.5) if z else 0)))) for b in B]
    for j in range(len(pr)-1): fac += [(j*n+i, j*n+(i+1) % n, (j+1)*n+(i+1) % n, (j+1)*n+i) for i in range(n)]
    P = [doux(libre("berge", som, [tuple(f) for f in fac], terre))]
    if P[0].data.polygons[0].normal.z < 0: P[0].data.flip_normals()
    a = 0; k = 0
    while a < 6.283-.10:
        gros = k % 5 == 0; t = rnd.uniform(2.2, 3.0) if gros else rnd.uniform(1.35, 2.3); b = bord(a); q = bord(a+.05)-b; L = V((b.x*1.055, b.y*1.075, 0)); h = t*rnd.uniform(.72, 1.0) if gros else t*rnd.uniform(.5, .82)
        x = bloc((0,0,0), (t*1.12, t*.9, h), rnd, m, 8, rnd.uniform(-.1, .1), 1); x.location = L+V((0,0,.05)); x.rotation_euler = (0, 0, math.atan2(q.y, q.x)+rnd.uniform(-.3, .3)); P.append(x)
        if k % 3 == 1: s = rnd.uniform(.5, .8); x = bloc((0,0,0), (s*1.2, s, s*.7), rnd, m, 7, 0, 1); x.location = V((b.x*(1.12), b.y*1.18, 0)); P.append(x)
        a += t*1.0/((bord(a+.01)-b).length/.01); k += 1
    # nenuphars, lotus, carpes, petales
    F = Plat(); pads = [(-9,-3.6,1.5),(-7.2,-4.9,1.1),(-10.6,-1.8,1.0),(-6.4,-2.9,.8),(8.6,3.6,1.6),(6.6,4.8,1.1),(10.4,2.0,1.1),(7.3,2.2,.75),(1.2,5.6,1.3),(-.8,6.2,.9),(2.8,4.4,.7),(9.6,-3.6,1.2),(11,-2.0,.8),(-2.2,-6.2,1.1),(-.4,-6.9,.75)]
    for i, (x, y, r) in enumerate(pads): F.disque(V((x, y, NIV+.05+.012*(i % 4))), r, (A.rgb(74,112,66), A.rgb(96,128,62), A.rgb(58,96,72))[i % 3], (A.rgb(150,160,78), A.rgb(178,160,84))[i % 2], i*2.1)
    for x, y, r in ((-8.6,-3.4,.62),(8.2,3.9,.70),(1.5,5.3,.5),(10.2,-3.3,.46)):    # lotus en coupe
        for et, (nb, inc, q) in enumerate(((8, .25, 1.15), (6, .75, 1.0), (4, 1.15, .8))):
            for i in range(nb):
                a = i*6.283/nb+et*.4; d = V((math.cos(a), math.sin(a), 0)); u = (d*math.cos(inc)+V((0,0,1))*math.sin(inc)); nn = (V((0,0,1))*math.cos(inc)-d*math.sin(inc)); w = nn.cross(u); p = V((x, y, NIV+.14))
                for sg in (1, -1): F.forme(p+nn*.012*sg, u*r*q, w*r*q, nn*r, [(.05,0,0),(.55,-.3,.10),(1.05,0,.16),(.55,.3,.10),(.55,0,-.02)], [(0,1,4),(1,2,4),(2,3,4),(3,0,4)] if sg > 0 else [(1,0,4),(2,1,4),(3,2,4),(0,3,4)], [melange(PET, v) for v in (.1, .6, .98, .6, .35)])
    corps = [(-1,0),(-.72,.17),(-.3,.25),(.15,.21),(.5,.09),(.62,.05)]; cx = [c[0] for c in corps]
    for x, y, a, q, c1, c2 in ((-1.5,-1.2,.5,1.35,A.rgb(232,104,52),A.CREME),(2.6,.6,2.7,1.15,A.CREME,A.rgb(226,76,46)),(.4,2.4,-1.1,1.0,A.rgb(240,150,56),A.rgb(214,70,44))):   # carpes koi
        u = V((math.cos(a), math.sin(a), 0)); w = V((-u.y, u.x, 0)); f = lambda s: .16*math.sin(s*2.6+1); pts = []; cols = []
        for s, l in corps: pts += [(-s, f(s)-l, 0), (-s, f(s), .05), (-s, f(s)+l, 0)]; c = c2 if -.8 < s < -.45 or 0 < s < .3 else c1; cols += [melange((c, A.rgb(120,60,70)), .3), c, melange((c, A.rgb(120,60,70)), .3)]
        fs = [(3*i+j, 3*i+3+j, 3*i+4+j, 3*i+1+j) for i in range(5) for j in (0, 1)]; k = len(pts); pts += [(-1.05, f(1.05)-.28, .02), (-.86, f(.9), .02), (-1.05, f(1.0)+.28, .02), (.35, f(-.3)-.52, .0), (.35, f(-.3)+.52, .0)]; cols += [c1, c2, c1, c2, c2]; fs += [(15,k,k+1),(15,k+1,17),(17,k+1,k+2),(3,k+3,6),(5,8,k+4)]
        F.forme(V((x, y, NIV+.03)), u*q, w*q, V((0,0,1)), pts, fs, cols)
    for i in range(34): b = bord(rnd.random()*6.283)*rnd.uniform(.35, .93); F.petale(V((b.x, b.y, NIV+.04)), rnd.random()*6, rnd.uniform(.26, .42), rnd.uniform(.4, .9), creux=.08)
    fl = F.objet("flottants", peinture())
    b = bmesh.new(); b.from_mesh(fl.data)                    # tout ce qui est a plat doit regarder vers le haut
    bmesh.ops.reverse_faces(b, faces=[f for f in b.faces if f.normal.z < -.85]); b.to_mesh(fl.data); b.free()
    fo = normales_douces(A.finaliser("Bassin_Flottants", [fl], contour=0, texture=512, lisse=60)[0]); r = A.finaliser("Bassin", P, contour=.04, texture=1024, lisse=25)
    finir("Bassin", r+[eo, fo], [dict(cible=(0,-1,0), distance=48, azimut=12, hauteur=28, perso=(-19,-6,0)), dict(cible=(-5,-3,.5), distance=18, azimut=20, hauteur=24, perso=False)])
# ---------------------------------------------------------------- bambous
def tige_mat(nom, H): return A.matiere(nom, A.rgb(116,124,60), motif=lambda N, c: N.mel(N.seuil(lit(N, "cote"), .72, .03), N.mel(N.seuil(lit(N, "cote"), -.45, .03), N.mel(N.math("MULTIPLY", N.seuil(N.bruit(1.4, 2, (2, 2, .3)), .58, .01), .6), c, A.rgb(92,104,56)), A.rgb(72,82,58)) if False else N.mel(N.seuil(lit(N, "cote"), -.35, .03), A.rgb(76,88,58), N.mel(N.math("MULTIPLY", N.seuil(N.bruit(1.4, 2, (2, 2, .3)), .57, .01), .7), c, A.rgb(150,142,68))), A.rgb(188,168,88)), trait=.02, ao=.6, pinceau=0, encre=ENC, bas=A.rgb(150,92,52), haut=A.rgb(150,150,70), hauteur=(0, H))
VERTS = [A.rgb(34,48,56), A.rgb(48,72,56), A.rgb(76,100,58), A.rgb(118,130,62), A.rgb(172,162,78), A.rgb(226,184,104)]
def bambous():
    rnd = random.Random(12); vert = tige_mat("tige", 16); noeud = A.matiere("noeud", A.rgb(196,164,96), trait=.02, ao=.3, pinceau=0, encre=ENC); objs = []; som, fac, tei, nor = [], [], [], []
    def feuille(p, d, l, w):
        d = V(d).normalized(); u = V((0,0,1)).cross(d); u = (u if u.length > .01 else V((1,0,0))).normalized(); n = d.cross(u); n = n if n.z > 0 else -n; t = .16+.42*p.z/17+.22*max(-.3, V((d.x, d.y, .3)).normalized().dot(SOLEIL))+rnd.uniform(-.12, .14)
        for sg in (1, -1):
            b = len(som); P = []
            for a, k in ((0, 0), (.30, 1), (.66, .78), (1, 0)):
                c = p+d*l*a+V((0,0,-1))*l*.42*a*a+n*.012*sg
                P += [c] if not k else [c-u*w*k-V((0,0,.18*w*k)), c+n*.12*w*k, c+u*w*k-V((0,0,.18*w*k))]
            som.extend(P); tei.extend([melange(VERTS, t+x+(0 if sg > 0 else -.12)) for x in (-.16, -.03, .10, -.06, .02, .13, 0, .16)]); nor.extend([(n*sg+V((d.x, d.y, .4))*.5).normalized()]*8)
            F = [(0,2,1),(0,3,2),(1,2,5,4),(2,3,6,5),(4,5,7),(5,6,7)]; fac.extend([tuple(b+i for i in (f if sg < 0 else f[::-1])) for f in F])
    tiges = [(-2.6,.5,14.4,.36,-.16),(-1.5,-.6,16.2,.42,-.05),(-.3,.7,13,.34,.02),(.7,-.3,15.6,.42,.05),(1.9,.6,14,.37,.12),(2.9,-.4,10.6,.32,.2),(-3.4,-.7,9,.29,-.24),(.2,-1.3,7.2,.27,.1)]
    for x, y, h, r, p in tiges:
        Q = lambda z: V((x+p*z*(.35+.65*z/h), y+.1*p*z, z)); z = 0; k = 0; d0 = rnd.uniform(-.5, .4)
        while z < h*.94:
            z1 = min(z+1.45+.09*k+(d0 if k == 0 else 0), h); q = r*(1-.45*z/h); objs.append(balayage("t", [Q(z), Q((z+z1)/2), Q(z1)], [(q*1.06, q*1.06), (q*.9, q*.9), (q*1.04, q*1.04)], vert, haut=(0,1,0), cotes=8, anneaux=4, bouts=(False, False))); objs.append(A.cylindre("n", Q(z1), q*1.25, .13, noeud, cotes=8, biseau=0))
            if z1 > h*.38:
                for e in range(2 if z1 < h*.7 else 4):
                    a = k*2.4+e*2.2+x; c = Q(z1); d = V((math.cos(a), math.sin(a)*.8, rnd.uniform(.25, 1.1))).normalized(); l = rnd.uniform(.8, 1.9); objs.append(balayage("b", [c, c+d*l*.5, c+d*l], [(.06,.06),(.03,.03)], vert, cotes=4, anneaux=3, bouts=(False, False)))
                    for g in range(5): aa = a+(g-2)*.55; feuille(c+d*l*(.55+.11*g), (math.cos(aa), math.sin(aa)*.9, rnd.uniform(-.6, .3)), rnd.uniform(1.5, 2.5), .27)
            z = z1; k += 1
    f = libre("feuilles", som, fac, peinture(), tei, nor); fo = normales_douces(A.finaliser("Bambous_Feuilles", [f], contour=0, texture=1024, lisse=60)[0]); r = A.finaliser("Bambous", objs, contour=.035, texture=1024, lisse=50); normales_douces(r[0])
    finir("Bambous", r+[fo], [dict(cible=(0,0,8), distance=33, azimut=10, hauteur=5, perso=(6,-3,0)), dict(cible=(0,0,11), distance=16, azimut=30, hauteur=5, perso=False)])
def bambou_sol():
    """Trois tiges coupees, posees au sol et liees par une corde."""
    rnd = random.Random(4); v = tige_mat("tige", 1.5); nd = A.matiere("noeud", A.rgb(190,156,88), trait=.02, ao=.3, pinceau=0, encre=ENC); co = A.matiere("coupe", A.rgb(226,182,110), trait=.02, ao=.2, pinceau=0, encre=ENC); cr = A.matiere("creux", A.rgb(84,44,44), trait=0, ao=.2, pinceau=0); cd = A.matiere("corde", A.rgb(206,150,86), trait=.02, ao=.2, encre=ENC, motif=lambda N, c: N.mel(N.seuil(N.math("SINE", N.math("MULTIPLY", N.math("ADD", N.axes()[0], N.axes()[2]), 34)), .3, .1), c, A.rgb(156,96,62))); o = []
    for x0, y0, x1, y1, z, r in ((-6.2,-.75,6.0,-.35,.42,.40),(-5.2,.35,6.6,.5,.40,.38),(-5.8,-.1,5.0,.15,1.02,.36)):
        a, b = V((x0,y0,z)), V((x1,y1,z)); n = 7; t0 = 0; d = (b-a).normalized(); L = (b-a).length
        ts = [0]+[min(1, (i+rnd.uniform(-.15, .15))/n) for i in range(1, n)]+[1]
        for i in range(n):
            q = r*(1-.08*i/n); p, s = a+(b-a)*ts[i], a+(b-a)*ts[i+1]; o.append(balayage("t", [p, (p+s)/2, s], [(q*1.05, q*1.05), (q*.92, q*.92), (q*1.05, q*1.05)], v, haut=(0,0,1), cotes=10, anneaux=4, bouts=(False, False)))
            if i: o.append(balayage("n", [p-d*.09, p, p+d*.09], [(q*1.10, q*1.10), (q*1.22, q*1.22), (q*1.10, q*1.10)], nd, cotes=10, anneaux=3, bouts=(False, False)))
        for e, s in ((a, -1), (b, 1)):
            q = r*1.05*(1 if s < 0 else .93); o.append(balayage("c", [e-d*.05*s, e+d*.06*s], [(q, q), (q, q)], co, cotes=10, anneaux=2, bouts=(False, False))); o.append(balayage("k", [e, e+d*.075*s], [(q*.62, q*.62), (q*.62, q*.62)], cr, cotes=8, anneaux=2, bouts=(False, False)))
    for x in (-3.2, -2.95, 3.1, 3.35):
        P = [(x+.05*math.sin(t*2), .02+.98*math.cos(t)*(1 if math.sin(t) < .2 else .72), .74+.76*math.sin(t)) for t in [i*6.283/12 for i in range(13)]]; o.append(balayage("cd", [(p[0], p[1], max(.09, p[2])) for p in P], [(.10,.10),(.10,.10)], cd, haut=(1,0,0), cotes=6, anneaux=22, bouts=(False, False)))
    o.append(balayage("bout", [(3.2,-.6,1.2),(3.5,-1.0,.7),(3.9,-1.5,.1),(4.7,-1.8,.09)], [(.09,.09),(.07,.07)], cd, cotes=6, anneaux=10))
    r = A.finaliser("BambouSol", o, contour=.04, texture=1024, lisse=45); normales_douces(r[0]); finir("BambouSol", r, [dict(cible=(0,0,.8), distance=19, azimut=25, hauteur=20, perso=(0,3.4,0))])
# ---------------------------------------------------------------- herbes, buisson, roseaux
def brins(liste, cols, H, rnd, cotes=5, anneaux=8):
    """liste (x, y, azimut, hauteur, portee, largeur)."""
    m = peinture(); o = []
    for x, y, a, h, l, w in liste:
        c, s = math.cos(a), math.sin(a); j = rnd.uniform(-.1, .1); b = balayage("h", [(x, y, 0), (x+c*l*.18, y+s*l*.18, h*.42), (x+c*l*.52, y+s*l*.52, h*.82), (x+c*l*1.05, y+s*l*1.05, h*rnd.uniform(.86, 1.06))], [(w*.75,w*.3),(w,w*.34),(w*.72,w*.26),(.001,.001)], m, haut=(c, s, .4), cotes=cotes, anneaux=anneaux, expo=1.5, bouts=(False, False), pointe=True)
        teinte(b, lambda p: melange(cols, .05+.80*(max(p.z, 0)/H)**.9+j+.10*(c*SOLEIL.x+s*SOLEIL.y))); o.append(b)
    return o
def herbe():
    rnd = random.Random(2); L = [(math.cos(i*2.4)*(.08+.036*i), math.sin(i*2.4)*(.08+.036*i), i*2.4+rnd.uniform(-.2, .2), 2.7-.085*i+rnd.uniform(-.25, .3), .25+.10*i, .20) for i in range(20)]
    produire("HerbeTouffe", brins(L, VERTS, 2.7, rnd), contour=.03, texture=512, vues=[dict(cible=(0,0,1.2), distance=8, azimut=15, hauteur=12, perso=(3.4,1,0))])
def roseaux():
    rnd = random.Random(9); L = []
    for i in range(34): r = .12+.045*i; a = i*2.4; L.append((math.cos(a)*r, math.sin(a)*r*.7, a+rnd.uniform(-.5, .5), rnd.uniform(3.6, 6.6)*(1-.008*i), rnd.uniform(.5, 1.9), .15))
    o = brins(L, [A.rgb(40,62,60), A.rgb(64,92,62), A.rgb(104,122,62), A.rgb(160,150,72), A.rgb(224,180,98)], 6.6, rnd); m = peinture()
    for i in range(7):
        a = i*2.1+.4; x, y = math.cos(a)*rnd.uniform(.2, .9), math.sin(a)*rnd.uniform(.1, .6); h = rnd.uniform(4.2, 7.2); p = rnd.uniform(-.09, .09); q = lambda z: V((x+p*z*z*.12, y, z))
        for A0, B0, w, c0, c1 in ((0, h, .05, A.rgb(88,104,58), A.rgb(188,160,84)), (h, h+1.05, .145, A.rgb(78,38,44), A.rgb(150,80,54)), (h+1.05, h+1.55, .03, A.rgb(170,130,70), A.rgb(236,190,110))):
            b = balayage("q", [q(A0), q((A0+B0)/2), q(B0)], [(w, w), (w*.9, w*.9)], m, haut=(0,1,0), cotes=7, anneaux=4, bouts=(w > .1, True), rond=.5); teinte(b, lambda v: melange((c0, c1), (v.z-A0)/(B0-A0)*.7+.35*(-(v.x-q(v.z).x)/w*.5+.2))); o.append(b)
    for b in o:
        for v in b.data.vertices: v.co.z = max(v.co.z, 0)
    produire("Roseaux", o, contour=.03, texture=1024, vues=[dict(cible=(0,0,4), distance=18, azimut=12, hauteur=8, perso=(4.5,0,0))])
def buisson():
    rnd = random.Random(6); am = etoffe([((0,0,1.5),1.75,.80),((1.35,-.3,1.05),1.15,.82),((-1.3,.2,1.1),1.25,.84),((.1,-1.0,.9),1.05,.85)], rnd, (4, 5), (.36, .5))
    noy, pa = feuillage(am, rnd, peinture(), VERTS, .235, densite=2.3, forme="feuille", franges=.4, sombre=A.rgb(26,34,46), detail=1, zmin=.12, etend=(0, 3.3)); F = Plat()
    for p, n in semis(noy[0], 9, rnd, lambda p, n: n.z > .2): F.petale(p*1.0+n*.42, rnd.random()*6, .34, rnd.uniform(.5, .9), n)
    for o in noy:
        for v in o.data.vertices: v.co.z = max(v.co.z, 0)
    o = normales_douces(A.finaliser("Buisson", noy+[pa, F.objet("pet", peinture("p2"))], contour=0, texture=1024, lisse=180)[0]); finir("Buisson", [o], [dict(cible=(0,0,1.6), distance=11, azimut=15, hauteur=10, perso=(4.4,.5,0))])
def fx_petale():
    m = peinture(); s = []; n = 18; L = []
    for i in range(n):
        t = 2*math.pi*i/n; x = math.cos(t); L.append((.25*x-(.085 if i == 0 else .02 if i in (1, n-1) else 0), .20*math.sin(t)*(1+.35*x)*(.55+.45*min(1, (x+1)*1.6))))
    for z in (.010, -.010):
        for k in (1, .55):
            for x, y in L: s.append(V((x*k, y*k, .05+z+1.5*(x*k)**2+1.6*(y*k)**2)))
        s.append(V((0, 0, .05+z)))
    fac = []; q = 2*n+1
    for c in (0, 1):
        g = [(i, (i+1) % n, n+(i+1) % n, n+i) for i in range(n)]+[(n+i, n+(i+1) % n, 2*n) for i in range(n)]; fac += [tuple(c*q+v for v in (f if c == 0 else f[::-1])) for f in g]
    fac += [((i+1) % n, i, q+i, q+(i+1) % n) for i in range(n)]; o = A.maillage("p", s, fac, m); teinte(o, lambda p: melange(PET, .30+1.35*(p.x+.25)-.5*max(0, .05-abs(p.y))*4))
    produire("Fx_Petale", [doux(o)], contour=0, texture=256, integre=True, lisse=70, vues=[dict(cible=(0,0,.08), distance=1.6, azimut=25, hauteur=40, perso=False)])
F = {"Bassin": bassin, "Bambous": bambous, "BambouSol": bambou_sol, "HerbeTouffe": herbe, "Roseaux": roseaux, "Buisson": buisson, "Fx_Petale": fx_petale}
for n in choisis([*F, *R, *PE]): F[n]() if n in F else rocher(n, *R[n]) if n in R else petales(n, *PE[n])
