"""Outils communs du decor (complete atelier.py sans le modifier)."""
import sys, os, math, random
RACINE = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, RACINE); os.chdir(RACINE)
import atelier as A, bpy, bmesh
from mathutils import Vector, Matrix
pi, sin, cos = math.pi, math.sin, math.cos
def _pose_rapide(o, nom, mat, biseau, segments=2):
    """Meme resultat que atelier._pose, sans operateur bpy (tres lent quand la scene compte des milliers de pieces)."""
    o.name = nom; o.data.materials.clear(); o.data.materials.append(mat)
    if tuple(o.scale) != (1, 1, 1): o.data.transform(Matrix.Diagonal((*o.scale, 1))); o.scale = (1, 1, 1)
    if biseau: m = o.modifiers.new("b", "BEVEL"); m.width = biseau; m.segments = segments; m.limit_method = "ANGLE"
    return o
A._pose = _pose_rapide
POLICE = "/usr/share/fonts/opentype/ipafont-gothic/ipag.ttf"
OR = A.OR; NOIRE = A.rgb(62, 34, 54); PAILLE = A.rgb(218, 162, 92); EC = A.ENCRE_CHAUDE
VIOLET = A.rgb(128, 74, 116); PLATRE = A.rgb(226, 172, 124); LAQUE2 = A.rgb(178, 34, 36)
def M(nom, c, **k):
    """matiere version couchant : encre chaude, trait fin, aretes usees."""
    k = {"encre": EC, "trait": .035, "usure": .45, "ao": .8, **k}; return A.matiere(nom, c, **k)
def bois(nom, c, axe, **k): return M(nom, c, motif=veines(axe, .62), **k)

# ---------------------------------------------------------------- motifs
def veines(axe="z", force=.55, ech=1.6, larg=.008):
    et = {"z": (1, 1, .12), "x": (.12, 1, 1), "y": (1, .12, 1)}[axe]
    def f(N, c):
        l = N.math("ABSOLUTE", N.math("SUBTRACT", N.bruit(ech, 2, et), .5))
        fonce = N.n("Mix", 2, {0: 1.0, 6: c, 7: (force, force*.85, force)}, data_type="RGBA", blend_type="MULTIPLY")
        return N.mel(N.math("SUBTRACT", 1.0, N.seuil(l, larg, larg/2)), c, fonce)
    return f
def fissures(ech=.5, larg=.02, quantite=.52, encre=A.ENCRE_CHAUDE):
    """fines fissures dessinees, seulement par endroits."""
    def f(N, c):
        d = N.n("VectorMath", 0, {0: N.n("TexNoise", "Color", {"Vector": N.pos(), "Scale": 1.2}), 1: (.7,)*3}, operation="MULTIPLY")
        p = N.n("VectorMath", 0, {0: N.pos(), 1: d}, operation="ADD")
        v = N.n("TexVoronoi", 0, {"Vector": p, "Scale": ech}, feature="DISTANCE_TO_EDGE")
        masque = N.seuil(N.bruit(.6, 1), quantite, .02)
        t = N.math("MULTIPLY", N.math("SUBTRACT", 1.0, N.seuil(v, larg, larg*.4)), masque)
        # mouchetis de pierre
        m = N.seuil(N.bruit(5.0, 1), .70, .02)
        c = N.mel(m, c, A.assombrir(A.PIERRE_CHAUDE, .8)); return N.mel(t, c, encre)
    return f
def attribut(N, nom): return N.n("Attribute", "Fac", attribute_name=nom)
def lignes(N, v, pas, larg):
    """1 sur les traits espaces de pas."""
    f = N.math("ABSOLUTE", N.math("SUBTRACT", N.math("FRACT", N.math("DIVIDE", v, pas)), .5))
    return N.seuil(f, .5-larg/pas/2, .02)
def rangs(pas=1.3, larg=.16):
    def f(N, c): return N.mel(lignes(N, attribut(N, "rang"), pas, larg), c, EC)
    return f
def pose_attr(o, nom, valeurs):
    a = o.data.attributes.new(nom, "FLOAT", "POINT"); a.data.foreach_set("value", list(valeurs)); return o

# ---------------------------------------------------------------- formes
def lofte(nom, anneaux, mat, biseau=0, bouts=True, boucle=False, attr=None):
    """anneaux = liste de listes de points (meme nombre). attr = valeur 'rang' par anneau."""
    n = len(anneaux[0]); v = [p for a in anneaux for p in a]; f = []
    m = len(anneaux)
    for i in range(m if boucle else m-1):
        j = (i+1) % m
        f += [(i*n+k, i*n+(k+1) % n, j*n+(k+1) % n, j*n+k) for k in range(n)]
    if bouts and not boucle: f += [tuple(range(n)), tuple(range((m-1)*n, m*n))]
    o = A.maillage(nom, v, f, mat, biseau)
    if attr: pose_attr(o, "rang", [attr[i] for i in range(m) for _ in range(n)])
    return o
def tour(nom, prof, mat, cotes=16, centre=(0, 0, 0), biseau=0, etoile=0, dents=0, phase=0, forme=None):
    """Solide tourne : prof = [(rayon, z)...]. etoile : amplitude de cannelures (dents). forme(a, r, z)->(r, z)."""
    an = []
    for r, z in prof:
        ring = []
        for k in range(cotes):
            a = 2*pi*k/cotes+phase; rr, zz = r*(1+etoile*cos(dents*a)), z
            if forme: rr, zz = forme(a, rr, zz)
            ring.append((centre[0]+rr*cos(a), centre[1]+rr*sin(a), centre[2]+zz))
        an.append(ring)
    return lofte(nom, an, mat, biseau)
def reperes(pts):
    """Tangente / normale / binormale sans torsion le long d'une courbe."""
    P = [Vector(p) for p in pts]; T = [(P[min(i+1, len(P)-1)]-P[max(i-1, 0)]).normalized() for i in range(len(P))]
    n = Vector((0, 0, 1)) if abs(T[0].z) < .9 else Vector((0, 1, 0)); R = []
    for t in T:
        n = (n-t*n.dot(t)).normalized(); R.append((t, n.copy(), t.cross(n)))
    return P, R
def tuyau(nom, pts, rayons, mat, cotes=8, attr=None):
    P, R = reperes(pts); an = []
    for i, (p, (t, n, b)) in enumerate(zip(P, R)):
        r = rayons[i] if hasattr(rayons, "__len__") else rayons
        an.append([p+n*(r*cos(2*pi*k/cotes))+b*(r*sin(2*pi*k/cotes)) for k in range(cotes)])
    return lofte(nom, an, mat, attr=attr)
def corde(nom, pts, rayon, mat, pas=2.2, brins=3, cotes=7, boucle=False):
    """Corde vraiment torsadee : brins en helice. rayon(s) = enveloppe, pas = longueur d'un tour."""
    P, R = reperes(pts); L = [0]
    for a, b in zip(P, P[1:]): L.append(L[-1]+(b-a).length)
    r = [rayon(l/L[-1]) if callable(rayon) else rayon for l in L]; o = []
    for s in range(brins):
        q = [p+(n*cos(l/pas*2*pi+s*2*pi/brins)+b*sin(l/pas*2*pi+s*2*pi/brins))*(x*.46) for p, (t, n, b), l, x in zip(P, R, L, r)]
        o.append(tuyau(nom, q, [x*.60 for x in r], mat, cotes))
    return o
def poutre(nom, secs, mat, biseau=.06):
    """secs = [(x, z_bas, z_haut, demi_prof_bas, demi_prof_haut, decal_x_haut)]"""
    return lofte(nom, [[(x, -b, z0), (x, b, z0), (x+d, h, z1), (x+d, -h, z1)] for x, z0, z1, b, h, d in secs], mat, biseau)
def kanji(texte, taille, epais, mat, centre=(0, 0, 0), gras=.02, vertical=False, res=2, decoupe=None, deforme=None):
    """Texte en maillage, face vers -Y. decoupe = pas horizontal des coupes (pour deformer). deforme(Vector)->Vector."""
    c = bpy.data.curves.new("kanji", "FONT"); c.font = bpy.data.fonts.load(POLICE, check_existing=True)
    c.body = "\n".join(texte) if vertical else texte; c.size = taille; c.extrude = epais/2; c.offset = gras*taille; c.resolution_u = res
    c.align_x = "CENTER"; c.space_line = .98
    o = bpy.data.objects.new("kanji", c); bpy.context.collection.objects.link(o)
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.object.convert(target="MESH"); o = bpy.context.object
    b = bmesh.new(); b.from_mesh(o.data); bmesh.ops.remove_doubles(b, verts=b.verts, dist=taille*.004)
    xs = [v.co.x for v in b.verts]; ys = [v.co.y for v in b.verts]; mx, my = (min(xs)+max(xs))/2, (min(ys)+max(ys))/2
    for v in b.verts: v.co = Vector((v.co.x-mx, -v.co.z, v.co.y-my))
    if decoupe:
        axes, pas = decoupe
        for ax in axes:
            e = max(abs(v.co["xyz".index(ax)]) for v in b.verts); k = -e+pas
            while k < e:
                no = Vector((ax == "x", 0, ax == "z")); bmesh.ops.bisect_plane(b, geom=b.verts[:]+b.edges[:]+b.faces[:], plane_co=no*k, plane_no=no); k += pas
    bmesh.ops.triangulate(b, faces=[f for f in b.faces if len(f.verts) > 4])
    for v in b.verts:
        q = v.co+Vector(centre); v.co = deforme(q) if deforme else q
    bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(o.data); b.free()
    return A._pose(o, "kanji", mat, 0)
def deplace(o, f):
    for v in o.data.vertices: v.co = f(v.co.copy())
    o.data.update(); return o
def tourne(objs, angle, centre=(0, 0, 0)):
    bpy.context.view_layer.update()
    M = Matrix.Translation(centre) @ Matrix.Rotation(angle, 4, "Z") @ Matrix.Translation(-Vector(centre))
    for o in objs: o.data.transform(M @ o.matrix_world); o.matrix_world = Matrix()
    return objs
def copie(objs):
    r = []
    for o in objs: c = o.copy(); c.data = o.data.copy(); bpy.context.collection.objects.link(c); r.append(c)
    return r
def caillou(nom, r, h, mat, centre, graine, cotes=11, evase=.86, irreg=.09, fente=None, ecart=1, biseau=.09):
    """Socle de pierre taille a la main ; fente = angle (degres) du plan de coupe : la pierre s'ouvre en deux."""
    R = random.Random(graine); k = [1+R.uniform(-irreg, irreg) for _ in range(cotes)]; ph = R.random()
    an = []
    for i, (e, z) in enumerate(((1.0, 0), (1.04, .35), (.98, .72), (evase, 1))):
        an.append([(r*e*k[j]*cos(2*pi*(j+ph)/cotes), r*e*k[j]*sin(2*pi*(j+ph)/cotes), h*(z+(R.uniform(-.06, .06) if 0 < i < 3 else 0))) for j in range(cotes)])
    o = lofte(nom, an, mat); res = []
    if fente is None: res = [o]
    else:
        a = math.radians(fente); no = Vector((cos(a), sin(a), .18)).normalized()
        for s in (-1, 1):
            c = o.copy(); c.data = o.data.copy(); bpy.context.collection.objects.link(c); b = bmesh.new(); b.from_mesh(c.data)
            # fente en zigzag : on coupe, on bouche, on ecarte
            g = bmesh.ops.bisect_plane(b, geom=b.verts[:]+b.edges[:]+b.faces[:], plane_co=Vector((0, 0, h/2)), plane_no=no*s, clear_inner=True)
            bmesh.ops.holes_fill(b, edges=[e for e in b.edges if e.is_boundary]); bmesh.ops.recalc_face_normals(b, faces=b.faces)
            for v in b.verts:
                v.co += Vector((no.x, no.y, 0))*s*(.05+.10*v.co.z/h)*ecart; v.co.z = max(0, v.co.z-(.10*ecart*v.co.z/h if s > 0 else 0))
            b.to_mesh(c.data); b.free(); res.append(c)
        bpy.data.objects.remove(o)
    for x in res:
        x.data.transform(Matrix.Translation(centre))
        if not biseau: continue
        m = x.modifiers.new("b", "BEVEL"); m.width = biseau; m.segments = 1; m.limit_method = "ANGLE"
    return res
def pompon(centre, l, r, mat, lien, cotes=16):
    x, y, z = centre
    return [tour("pompon", [(r*.35, 0), (r*.62, -.12*l), (r*.7, -.3*l), (r*.95, -.7*l), (r*1.12, -l), (r*.5, -l*.93)], mat, cotes, (x, y, z), etoile=.10, dents=cotes/2),
            tour("noeud", [(r*.3, .2*l), (r*.62, .13*l), (r*.70, .03*l), (r*.6, -.08*l), (r*.3, -.12*l)], mat, 10, (x, y, z)),
            tour("lien", [(r*.5, -.27*l), (r*.80, -.25*l), (r*.80, -.35*l), (r*.5, -.37*l)], lien, 12, (x, y, z))]
def sans_contour(o):
    """Marque un objet : pas de coque noire (petits details, kanji)."""
    for x in (o if isinstance(o, list) else [o]): pose_attr(x, "sc", [1.0]*len(x.data.vertices))
    return o
def fini(nom, objs, vue, contour=.05, apres=None, sol=True, lueurs=None, couleur=A.LUEUR, exporte=True, **k):
    if os.environ.get("BROUILLON"):
        from collections import Counter
        c = Counter(); d = bpy.context.evaluated_depsgraph_get()
        for o in objs: e = o.evaluated_get(d).data; e.calc_loop_triangles(); c[o.name.split(".")[0]] += len(e.loop_triangles)
        print("[detail]", nom, dict(c.most_common(12)))
    l = A.finaliser_lueur(nom, lueurs, couleur) if lueurs else []      # presentes pendant la cuisson : elles comptent dans l'ombre de contact
    for o in l: o.hide_render = True
    bpy.context.scene.cycles.samples = 9      # les noeuds AO et Bevel echantillonnent deja 8 a 12 fois
    t = A.finaliser(nom, objs, contour=contour, **k)
    for o in l: o.hide_render = False
    if len(t) > 1:
        me = t[1].data; b = bmesh.new(); b.from_mesh(me); la = b.verts.layers.float.get("sc")
        if la: bmesh.ops.delete(b, geom=[v for v in b.verts if v[la] > .5], context="VERTS")
        if sol:      # le trait se pose au sol au lieu de passer dessous
            for v in b.verts: v.co.z = max(v.co.z, .02)
        b.to_mesh(me); b.free()
        n = bpy.data.materials["_Contour"]; next(x for x in n.node_tree.nodes if x.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = A._lin(EC)
    t = t+l
    for o in t:
        for n in ("sc", "rang", "teinte"):
            if n in o.data.attributes: o.data.attributes.remove(o.data.attributes[n])
    if apres: apres(t)
    if not exporte: return t
    livre(nom, t, vue); return t
def livre(nom, t, vue):
    A.exporter(t, f"sortie/decor/{nom}.glb"); choix = os.environ.get("VUES")
    for suffixe, v in (vue.items() if "distance" not in vue else [("", vue)]):
        if choix is None or suffixe in choix.split(","): A.rendu(f"rendus/decor/{nom}{suffixe}.png", **{"echantillons": 14, **v})

# ---------------------------------------------------------------- charpente et toits
def pave(x0, x1, y0, y1, z0, z1, mat, M=None, bis=0, nom="pave", dos=True):
    """Boite legere par ses bornes, avec matrice facultative. bis = chanfrein a un segment."""
    v = [Vector((x, y, z)) for z in (z0, z1) for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1))]
    if M: v = [M @ q for q in v]
    f = [(3, 2, 1, 0), (4, 5, 6, 7), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]+([(0, 1, 5, 4)] if dos else [])     # dos = face y0 (contre le mur)
    if M and M.to_3x3().determinant() < 0: f = [q[::-1] for q in f]
    me = bpy.data.meshes.new(nom); me.from_pydata([tuple(q) for q in v], [], f); me.update(); o = bpy.data.objects.new(nom, me); bpy.context.collection.objects.link(o); A._pose(o, nom, mat, 0)
    if bis: m = o.modifiers.new("b", "BEVEL"); m.width = bis; m.segments = 1; m.limit_method = "ANGLE"
    return o
def barre(a, b, l, h, mat, nom="barre", bis=0):
    """Piece de bois droite de a vers b, section l x h."""
    a, b = Vector(a), Vector(b); t = (b-a).normalized(); up = Vector((0, 0, 1)) if abs(t.z) < .95 else Vector((0, 1, 0)); s = t.cross(up).normalized(); u = s.cross(t)
    o = lofte(nom, [[q+s*(i*l/2)+u*(j*h/2) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for q in (a, b)], mat)
    if bis: m = o.modifiers.new("b", "BEVEL"); m.width = bis; m.segments = 1; m.limit_method = "ANGLE"
    return o
def pan(p, S, ex, rx, mt, mc, pas=1.2, r=.3, nu=8, nt=5, ep=.35, chev=None, mchev=None, tchev=.45, tmax=1.0, gueule=True):
    """Pan de toit. S(u, t) -> Vector (u -1..1, t 0 = egout, 1 = faite). ex/rx : demi-largeurs en bas / en haut (tuiles a x constant).
    mt : tuiles, mc : couvre-joints. chev : pas des chevrons sous l'egout."""
    g = lambda q: Vector(q); D = Vector((0, 0, -ep)); n = nu+1; v = []; f = []; rg = []; L = [0]
    for j in range(nt): L.append(L[-1]+(S(0, (j+1)/nt)-S(0, j/nt)).length)
    for c in (0, 1):
        for j in range(nt+1):
            for i in range(n): v.append(S(2*i/nu-1, j/nt)+D*c); rg.append(L[j])
    m = n*(nt+1)
    for j in range(nt):
        for i in range(nu): a = j*n+i; f += [(a, a+1, a+n+1, a+n), (m+a, m+a+n, m+a+n+1, m+a+1)]
        a = j*n; b = a+nu; f += [(a, a+n, m+a+n, m+a), (b, m+b, m+b+n, b+n)]
    for i in range(nu): f += [(i, m+i, m+i+1, i+1), (nt*n+i, nt*n+i+1, m+nt*n+i+1, m+nt*n+i)]
    p.append(pose_attr(A.maillage("pan", v, f, mt), "rang", rg))
    N = int(2*ex/pas); X = lambda t: ex+(rx-ex)*t
    V, F, G = [], [], []
    for k in range(N+1):
        x = (k-N/2)*pas
        if abs(x) > ex-.25*pas: continue
        tm = tmax if ex-rx < .01 else min(tmax, (ex-abs(x))/(ex-rx))
        if tm < .08: continue
        q = max(1, round(nt*tm)); b0 = len(V)
        for j in range(q+1):
            t = tm*j/q; c = S(max(-1, min(1, x/X(t))), t); e = .01; u = x/X(t)
            du = (S(min(1, u+e), t)-S(max(-1, u-e), t)).normalized(); dt = (S(u, min(1, t+e))-S(u, max(0, t-e))).normalized(); no = du.cross(dt).normalized()
            if no.z < 0: no = -no
            rr = r*(1.22 if j == 0 else 1); c = c-dt*(.12 if j == 0 else 0); V += [c-du*rr-no*.06, c-du*rr*.62+no*rr*.75, c+du*rr*.62+no*rr*.75, c+du*rr-no*.06]; G += [t*L[-1]+.0]*4
        for j in range(q):
            a = b0+j*4; F += [(a+i, a+i+1, a+5+i, a+4+i) for i in range(3)]
        F.append((b0+3, b0+2, b0+1, b0))
    if V:
        o = bpy.data.meshes.new("tuiles"); o.from_pydata([tuple(q) for q in V], [], F); o.update(); ob = bpy.data.objects.new("tuiles", o); bpy.context.collection.objects.link(ob); A._pose(ob, "tuiles", mt if not mc else mc, 0)
        # orientation vers le haut
        bm = bmesh.new(); bm.from_mesh(o); bm.normal_update()
        up = sum(x.normal.z*x.calc_area() for x in bm.faces)
        if up < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
        bm.to_mesh(o); bm.free(); p.append(pose_attr(ob, "rang", G))
    if chev:
        K = int(2*ex/chev)
        for k in range(K+1):
            x = (k-K/2)*chev
            if abs(x) > ex*.97: continue
            tm = tchev if ex-rx < .01 else min(tchev, (ex-abs(x))/(ex-rx))
            if tm < .1: continue
            a, b = S(x/X(.02), .02)+D*1.0, S(x/X(tm), tm)+D*1.0; q = Vector((0, 0, -.14)); p.append(barre(a+q, b+q, .24, .28, mchev, "chevron"))
def arretier(p, pts, l, h, mat, bout=True, orn=None):
    """Couvre-arete en tuiles empilees le long de pts ; bout releve."""
    P = [Vector(q) for q in pts]; an = []
    for i, q in enumerate(P):
        t = (P[min(i+1, len(P)-1)]-P[max(0, i-1)]).normalized(); s = t.cross(Vector((0, 0, 1))).normalized(); u = s.cross(t); k = 1.25 if i == 0 and bout else 1
        an.append([q+s*(a*l/2*k)+u*(b*h*k) for a, b in ((-1, -.25), (1, -.25), (1, .45), (.55, .55), (.45, .95), (-.45, .95), (-.55, .55), (-1, .45))])
    p.append(lofte("arretier", an, mat))
def courbe_toit(t, creux=.5): return t*(1-creux)+creux*t*t
def croupe(p, ex, ey, rx, ry, z, h, lev, mt, mc, mf, mchev, creux=.55, evase=.05, cotes=(0, 1, 2, 3), l=.6, hh=.55, **k):
    """Toit a quatre pans, coins releves. (ex, ey) egout, (rx, ry) haut."""
    def S4(c):
        a, b, ra, rb = (ex, ey, rx, ry) if c % 2 == 0 else (ey, ex, ry, rx); R = Matrix.Rotation(c*pi/2, 3, "Z")
        def S(u, t):
            q = abs(u)**3.2*(1-t)**1.6; e = 1+evase*q
            return R @ Vector((u*(a+(ra-a)*t)*e, -(b+(rb-b)*t)*e, z+h*courbe_toit(t, creux)+lev*q))
        return S, a, ra
    for c in cotes:
        S, a, ra = S4(c); pan(p, S, a, ra, mt, mc, **{"mchev": mchev, **k})
        n = 7; arretier(p, [S(1, (i/n)**1.2*.999)+Vector((0, 0, .05)) for i in range(n+1)], l, hh, mf)
def deuxpans(p, lx, ey, z, h, lev, mt, mc, mf, mchev, mbois, creux=.45, debord=0, axe="x", l=.9, hh=.8, dos=.8, **k):
    """Toit a deux pans, faite selon X (demi-longueur lx), egouts a +-ey. axe='y' : pignon face a la rue."""
    R = Matrix.Rotation(pi/2, 3, "Z") if axe == "y" else Matrix.Identity(3); Ss = []
    for c in (0, 1):
        s = 1-2*c
        def S(u, t, s=s):
            q = abs(u)**3; return R @ Vector((s*u*lx*(1+.035*(1-t)*q), -s*ey*(1-t)*(1+.03*q), z+h*courbe_toit(t, creux)+lev*q*(1-t)**1.5+dos*q*t))
        pan(p, S, lx, lx, mt, mc, **{"mchev": mchev, **k}); Ss.append(S)
        for u in (-1, 1):       # planche de rive courbe, sous les tuiles
            n = 7; e = []
            for i in range(n+1):
                t = i/n; q = S(u, t); d = R @ Vector((s*u, 0, 0)); hb = .95+.35*(1-t)**3; e.append([q-d*.32+Vector((0, 0, -.12)), q+d*.12+Vector((0, 0, -.12)), q+d*.12+Vector((0, 0, -hb)), q-d*.32+Vector((0, 0, -hb))])
            p.append(lofte("rive", e, mbois))
            arretier(p, [S(u*.985, (i/n)*.999)+Vector((0, 0, .05)) for i in range(n+1)], .55, .42, mf)
    n = 8; F = [Ss[0](2*i/n-1, 1)+Vector((0, 0, .02)) for i in range(n+1)]
    arretier(p, F, l, hh, mf, bout=False); arretier(p, [q+Vector((0, 0, hh*.8)) for q in F], l*.62, hh*.6, mf, bout=False)
    return Ss, F
def oni(p, c, dirx, s, mat, dore=None):
    """Tuile faitiere : bouclier a cornes. dirx = Vector vers l'exterieur."""
    d = Vector(dirx).normalized(); a = d.cross(Vector((0, 0, 1))); c = Vector(c)
    pts = [(-.9, -.6), (.9, -.6), (1.0, .1), (.75, .55), (1.15, 1.35), (.5, .95), (0, 1.25), (-.5, .95), (-1.15, 1.35), (-.75, .55), (-1.0, .1)]
    e = [[c+a*(x*s)+Vector((0, 0, z*s))+d*(w*s) for x, z in pts] for w in (-.2, .25)]
    p.append(lofte("oni", e, mat))
    if dore: p.append(lofte("onior", [[c+a*(.38*s*cos(q*pi/4))+Vector((0, 0, .2*s+.38*s*sin(q*pi/4)))+d*(w*s) for q in range(8)] for w in (.2, .36)], dore))
def lampion(p, lum, c, r, h, mor, mnoir, cotes=8, rangs=4, forme=.62, attache=.3):
    """Petit lampion raye : fuseaux lumineux (lum) et fuseaux orange peints (p) alternes."""
    c = Vector(c); R = [(r*(.52+.48*sin(pi*(.04+.92*i/rangs))**forme), h*(i/rangs-.5)) for i in range(rangs+1)]
    for k in range(cotes):
        a0, a1 = 2*pi*k/cotes, 2*pi*(k+1)/cotes; v = []; f = []
        for q, z in R: v += [c+Vector((q*cos(a0), q*sin(a0), z)), c+Vector((q*cos(a1), q*sin(a1), z))]
        f = [(2*i, 2*i+1, 2*i+3, 2*i+2) for i in range(rangs)]
        me = bpy.data.meshes.new("fuseau"); me.from_pydata([tuple(x) for x in v], [], f); me.update(); o = bpy.data.objects.new("fuseau", me); bpy.context.collection.objects.link(o); A._pose(o, "fuseau", mor, 0); (lum if k % 2 == 0 else p).append(o)
    for s in (-1, 1):
        if cotes <= 6: k = r*.42; p.append(pave(c.x-k, c.x+k, c.y-k, c.y+k, *sorted((c.z+s*h*.44, c.z+s*h*.60)), mnoir)); continue
        p.append(tour("bord", sorted([(r*.40, s*h*.60), (r*.60, s*h*.58), (r*.60, s*h*.46)], key=lambda q: q[1]), mnoir, 6 if cotes <= 8 else 12, c))
    if attache: p.append(pave(c.x-.04, c.x+.04, c.y-.04, c.y+.04, c.z+h*.58, c.z+h*.58+attache, mnoir))
TOIT = {"pan", "tuiles", "chevron", "arretier", "rive", "gegyo", "oni", "onior"}
def fini_multi(nom, groupes, vue, lueurs=None, contour=0, **k):
    """Un modele en plusieurs maillages (une texture chacun) ; chacun voit les autres pour l'ombre de contact."""
    l = A.finaliser_lueur(nom, lueurs) if lueurs else []
    for o in l: o.hide_render = True
    t = []
    for suf, objs in groupes.items(): t += fini(nom+suf, objs, vue, contour=contour, exporte=False, **k)
    for o in l: o.hide_render = False
    livre(nom, t+l, vue); return t+l
def trie(p, noms=TOIT):
    a = [o for o in p if o.name.split(".")[0] in noms]; s = set(a); return [o for o in p if o not in s], a
