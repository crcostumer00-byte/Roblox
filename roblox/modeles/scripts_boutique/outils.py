"""Outils de la boutique et du marche (complete atelier.py sans le modifier)."""
import sys, os, math, random
RACINE = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, RACINE); os.chdir(RACINE)
import atelier as A, bpy, bmesh
from mathutils import Vector, Matrix
pi, sin, cos = math.pi, math.sin, math.cos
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
    for x in (o if isinstance(o, list) else [o]): pose_attr(x, "sc", [1.0]*len(x.data.vertices))
    return o

# ================================================================ boutique
R3 = lambda x=0, y=0, z=0: Matrix.Rotation(math.radians(z), 4, "Z") @ Matrix.Rotation(math.radians(y), 4, "Y") @ Matrix.Rotation(math.radians(x), 4, "X")
T3 = lambda *p: Matrix.Translation(Vector(p[0] if len(p) == 1 else p))
VIOLET = A.rgb(112, 62, 128); OR_OMBRE = A.rgb(176, 92, 40); OR_CLAIR = A.rgb(255, 228, 130)

class Lot:
    """Accumule beaucoup de petites pieces dans un seul maillage (rapide). Faces deja orientees."""
    def __init__(s): s.v, s.f, s.t, s.r = [], [], [], []
    def met(s, v, f, M=None, teinte=0.0, rang=None):
        k = len(s.v); s.v += [tuple(M @ Vector(p)) if M else tuple(p) for p in v]
        if M and M.determinant() < 0: f = [tuple(reversed(q)) for q in f]
        s.f += [tuple(i+k for i in q) for q in f]; s.t += [teinte]*len(v); s.r += list(rang) if rang else [0.0]*len(v); return s
    def boite(s, c, t, M=None, rot=(0, 0, 0), teinte=0.0, b=0.0):
        """b > 0 : aretes chanfreinees sur le dessus et le dessous (44 triangles au lieu de 12)."""
        x, y, z = (q/2 for q in t); m = T3(c) @ R3(*rot); m = M @ m if M else m
        if not b:
            v = [(-x, -y, -z), (x, -y, -z), (x, y, -z), (-x, y, -z), (-x, -y, z), (x, -y, z), (x, y, z), (-x, y, z)]
            return s.met(v, [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], m, teinte)
        o = lambda a, c, h: [(-a+b, -c, h), (a-b, -c, h), (a, -c+b, h), (a, c-b, h), (a-b, c, h), (-a+b, c, h), (-a, c-b, h), (-a, -c+b, h)]
        v = o(x, y, -z)+o(x, y, z); f = [tuple(range(7, -1, -1)), tuple(range(8, 16))]+[(i, (i+1) % 8, 8+(i+1) % 8, 8+i) for i in range(8)]
        return s.met(v, f, m, teinte)
    def tour(s, prof, n=8, M=None, teinte=0.0, phase=0.0, bas=True, haut=True):
        """prof de bas en haut (rayon, z)."""
        v = [(r*cos(2*pi*k/n+phase), r*sin(2*pi*k/n+phase), z) for r, z in prof for k in range(n)]; m = len(prof)
        f = [(i*n+k, i*n+(k+1) % n, (i+1)*n+(k+1) % n, (i+1)*n+k) for i in range(m-1) for k in range(n)]
        if bas: f.append(tuple(range(n-1, -1, -1)))
        if haut: f.append(tuple(range((m-1)*n, m*n)))
        return s.met(v, f, M, teinte)
    def grille(s, P, M=None, teinte=0.0, rang=None, envers=False, ferme=False):
        """P[i][j] : nappe de points ; face visible = di x dj."""
        n = len(P[0]); v = [p for l in P for p in l]; f = []
        for i in range(len(P)-1):
            for j in range(n if ferme else n-1):
                q = (i*n+j, (i+1)*n+j, (i+1)*n+(j+1) % n, i*n+(j+1) % n); f.append(q[::-1] if envers else q)
        return s.met(v, f, M, teinte, rang)
    def fil(s, pts, r, n=5, teinte=0.0, M=None):
        P, R = reperes(pts); an = []
        for i, (p, (t, a, b)) in enumerate(zip(P, R)):
            q = r[i] if hasattr(r, "__len__") else r
            an.append([p+a*(q*cos(2*pi*k/n))+b*(q*sin(2*pi*k/n)) for k in range(n)])
        k = len(s.v); v = [p for a in an for p in a]; m = len(an)
        f = [(i*n+j, i*n+(j+1) % n, (i+1)*n+(j+1) % n, (i+1)*n+j) for i in range(m-1) for j in range(n)]+[tuple(range(n-1, -1, -1)), tuple(range((m-1)*n, m*n))]
        return s.met(v, f, M, teinte)
    def objet(s, nom, mat, biseau=0, recalc=False):
        me = bpy.data.meshes.new(nom); me.from_pydata(s.v, [], s.f); me.update()
        o = bpy.data.objects.new(nom, me); bpy.context.collection.objects.link(o)
        if recalc:
            b = bmesh.new(); b.from_mesh(me); bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(me); b.free()
        pose_attr(o, "teinte", s.t); pose_attr(o, "rang", s.r)
        return A._pose(o, nom, mat, biseau, 1)

def nuance(autre, force=1.0, base=None):
    """melange selon l'attribut 'teinte' de chaque piece, puis motif base."""
    def f(N, c):
        c = N.mel(N.math("MULTIPLY", attribut(N, "teinte"), force), c, autre)
        return base(N, c) if base else c
    return f
def deuxtons(autre, ech=.8, s=.55, etire=(1, 1, 1), base=None, doux=.03):
    def f(N, c):
        c = N.mel(N.seuil(N.bruit(ech, 2, etire), s, doux), c, autre); return base(N, c) if base else c
    return f
def reflets(N, c):   # or : coups de lumiere peints
    n = N.n("NewGeometry", "Normal"); v = N.n("VectorMath", 0, {0: N.n("VectorMath", 0, {0: N.pos(), 1: (.9, .5, 1.1)}, operation="MULTIPLY"), 1: N.n("VectorMath", 0, {0: n, 1: (1.3, 1.3, 1.3)}, operation="MULTIPLY")}, operation="ADD")
    b = N.n("TexNoise", 0, {"Vector": v, "Scale": 1.1, "Detail": 1.0})
    c = N.mel(N.math("MULTIPLY", attribut(N, "teinte"), .75), c, A.rgb(222, 128, 44))
    c = N.mel(N.math("SUBTRACT", 1.0, N.seuil(b, .40, .02)), c, A.rgb(216, 132, 44))
    c = N.mel(N.seuil(b, .60, .015), c, OR_CLAIR); g = attribut(N, "rang")   # listel des pieces
    return N.mel(N.math("MULTIPLY", N.seuil(g, .74, .015), N.math("SUBTRACT", 1.0, N.seuil(g, .82, .015))), c, A.rgb(150, 74, 40))

_cache = {}
def M(nom, **k):
    """matieres courantes, creees a la demande (apres neuf())."""
    if nom in _cache: return _cache[nom]
    E = A.ENCRE_CHAUDE; h = HAUT[0]
    P = dict(
        bois=dict(couleur=A.BOIS_CHAUD, motif=nuance(A.BOIS_SOMBRE, .7, veines("z", .6)), usure=.6, bas=A.OCRE),
        boisx=dict(couleur=A.BOIS_CHAUD, motif=nuance(A.BOIS_SOMBRE, .7, veines("x", .6)), usure=.6, bas=A.OCRE),
        boisy=dict(couleur=A.BOIS_CHAUD, motif=nuance(A.BOIS_SOMBRE, .7, veines("y", .6)), usure=.6, bas=A.OCRE),
        sombre=dict(couleur=A.rgb(108, 58, 50), motif=nuance(A.rgb(74, 38, 46), .7, veines("z", .6)), usure=.7, bas=A.rgb(170, 92, 54)),
        sombrex=dict(couleur=A.rgb(108, 58, 50), motif=nuance(A.rgb(74, 38, 46), .7, veines("x", .6)), usure=.7, bas=A.rgb(170, 92, 54)),
        sombrey=dict(couleur=A.rgb(108, 58, 50), motif=nuance(A.rgb(74, 38, 46), .7, veines("y", .6)), usure=.7, bas=A.rgb(170, 92, 54)),
        clair=dict(couleur=A.BOIS_CLAIR, motif=nuance(A.BOIS_CHAUD, .6, veines("z", .72)), usure=.5),
        clairx=dict(couleur=A.BOIS_CLAIR, motif=nuance(A.BOIS_CHAUD, .6, veines("x", .72)), usure=.5),
        clairy=dict(couleur=A.BOIS_CLAIR, motif=nuance(A.BOIS_CHAUD, .6, veines("y", .72)), usure=.5),
        laque=dict(couleur=A.LAQUE, ombre=A.rgb(136, 26, 48), usure=.5), or_=dict(couleur=A.OR, ombre=OR_OMBRE, motif=reflets, usure=.7, ao=.6, trait=.025),
        grav=dict(couleur=A.rgb(138, 52, 36), trait=0, ombrage=False, pinceau=0, ao=.02), noir=dict(couleur=A.rgb(66, 40, 62), usure=.6), fer=dict(couleur=A.rgb(92, 76, 112), usure=.8, trait=.02),
        corde=dict(couleur=A.rgb(226, 178, 104), ombre=A.rgb(160, 98, 62), trait=0, ao=.5), lien=dict(couleur=A.rgb(196, 144, 92), ombre=A.rgb(122, 70, 60), trait=0, ao=.4),
        bambou=dict(couleur=A.rgb(146, 146, 66), ombre=A.rgb(92, 82, 62), motif=nuance(A.rgb(186, 160, 78), .9, deuxtons(A.rgb(172, 170, 84), 1.2, .56, (1, 1, .15))), usure=.4, trait=.025, bas=A.OCRE),
        creme=dict(couleur=A.CREME, ombre=A.rgb(206, 146, 128), trait=.025), encre=dict(couleur=E, trait=0, ombrage=False, pinceau=0, ao=.05),
        violet=dict(couleur=A.rgb(104, 58, 142), ombre=A.rgb(66, 36, 104), motif=deuxtons(A.rgb(124, 72, 158), .9), trait=.025),
        rouge=dict(couleur=A.LAQUE, ombre=A.rgb(136, 26, 48), motif=deuxtons(A.rgb(224, 66, 46), .9), trait=.025),
        tuile=dict(couleur=A.TUILE, ombre=A.rgb(42, 30, 78), motif=nuance(A.TUILE_CLAIRE, 1), usure=.5, trait=.03),
        pierre=dict(couleur=A.PIERRE_CHAUDE, motif=nuance(A.rgb(136, 104, 126), 1, fissures(.5, .02, .55, E)), usure=.5, bas=A.OCRE))[nom]
    P = {**dict(trait=.03, encre=E, ao=1.0, hauteur=(0, h)), **P, **k}; c = P.pop("couleur"); P.pop("ombre", 0)   # une ombre imposee effacerait les motifs
    _cache[nom] = A.matiere(nom, c, **P); return _cache[nom]
HAUT = [6]
def neuf(hauteur=6):
    """scene vide ; hauteur = hauteur sur laquelle le sol ocre se reflete."""
    A.vider(); _cache.clear(); HAUT[0] = hauteur
    n = bpy.data.materials.new("_Contour"); n.use_nodes = True; n.use_backface_culling = True   # trait exterieur : encre chaude, pas noir
    p = next(x for x in n.node_tree.nodes if x.type == "BSDF_PRINCIPLED"); p.inputs["Base Color"].default_value = A._lin(A.ENCRE_CHAUDE); p.inputs["Roughness"].default_value = 1

def bambou(pts, r, mat, noeud=1.7, n=7, graine=0):
    n = min(n, 7) if r > .12 else 5
    """tige le long de pts (droite ou courbe), noeuds saillants."""
    P = [Vector(p) for p in pts]; L = [0]
    for a, b in zip(P, P[1:]): L.append(L[-1]+(b-a).length)
    def en(l):
        for i in range(len(P)-1):
            if l <= L[i+1] or i == len(P)-2: return P[i].lerp(P[i+1], (l-L[i])/(L[i+1]-L[i]))
    R = random.Random(graine); s = [(0, r*.98)]; l = R.uniform(.4, 1)*noeud
    while l < L[-1]-.25: s += [(l-.08, r*.93), (l, r*1.17), (l+.07, r*.98)]; l += noeud*R.uniform(.85, 1.15)
    s.append((L[-1], r*.95)); o = Lot(); o.fil([en(a) for a, _ in s], [b for _, b in s], n, R.random()); return o.objet("bambou", mat)
def ligature(c, axe, r, mat, tours=4, e=.09, n=9):
    n = min(n, 7); tours = min(tours, 3); e *= 1.25
    """corde enroulee autour d'un axe au point c."""
    a = Vector(axe).normalized(); u = a.orthogonal().normalized(); w = a.cross(u); L = Lot(); m = n*tours
    L.fil([Vector(c)+u*(r*cos(2*pi*i/n))+w*(r*sin(2*pi*i/n))+a*((i/m-.5)*tours*e*1.7) for i in range(m+1)], e, 4); return L.objet("ligature", mat)
def noeud_croix(c, r, mat, e=.1, axes=((1, 0, 0), (0, 0, 1))):
    """brelage en croix de deux bambous + deux bouts qui pendent."""
    a, b = (Vector(x).normalized() for x in axes); d = a.cross(b); L = Lot(); c = Vector(c)
    for s in (-1, 1):
        for k in range(2):
            q = (a*s+b).normalized(); t = (a*-s+b).normalized(); o = q*((k-.5)*e*2.3)
            L.fil([c+o+t*(r*1.45*cos(2*pi*i/7))+d*(r*1.75*sin(2*pi*i/7)) for i in range(8)], e*1.25, 4)
    L.fil([c-d*r*1.7, c-d*r*1.9+Vector((.12, 0, -.35)), c-d*r*1.7+Vector((.2, 0, -.8))], [e, e*.9, e*.6], 3); L.fil([c-d*r*1.7, c-d*r*1.95+Vector((-.16, 0, -.25)), c-d*r*1.75+Vector((-.22, 0, -.62))], [e, e*.9, e*.6], 3)
    return L.objet("brelage", mat)
def lanterne(c, r, h, rouge=True, texte=None):
    """lanterne ronde plissee : renvoie (objets peints, objets qui brillent)."""
    x, y, z = c; n = 5; pf = []
    for i in range(2*n+1): t = i/(2*n); pf.append((r*(.62+.38*sin(pi*(.08+.84*t))**.7)+(.035*r if i % 2 else 0), (t-.5)*h))
    b = Lot(); b.tour(pf, 10, T3(c), bas=False, haut=False); lu = b.objet("papier", M("creme"))
    p = Lot(); q = Lot()
    for s in (-1, 1):
        k = r*.72; e = sorted([(k*.7, s*h*.5), (k, s*h*.47), (k, s*h*.57), (k*.7, s*h*.6)], key=lambda g: g[1]); p.tour(e, 10, T3(c))
    for i in range(5):   # nervures
        a = 2*pi*i/5+.26; p.fil([(x+(g[0]*1.03)*cos(a), y+(g[0]*1.03)*sin(a), z+g[1]) for g in pf[::2]], r*.05, 3)
    p.fil([(x, y, z+h*.55), (x, y, z+h*.85)], r*.06, 4); q.tour([(r*.05, -.95*h), (r*.24, -.92*h), (r*.13, -.66*h), (r*.05, -.58*h)], 5, T3(c))
    o = [p.objet("coiffe", M("laque" if rouge else "noir")), q.objet("gland", M("or_"))]
    return o, [lu]
def pose(objs, mat):
    """applique une matrice (position, echelle) a des objets."""
    bpy.context.view_layer.update()
    for o in objs:
        bpy.ops.object.select_all(action="DESELECT")
        if o.modifiers: o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.convert(target="MESH")
        o.data.transform(mat @ o.matrix_world); o.matrix_world = Matrix()
    return objs
def plat(o):
    """ne garde que la face avant d'un texte (trois fois moins de triangles)."""
    b = bmesh.new(); b.from_mesh(o.data); b.normal_update(); bmesh.ops.delete(b, geom=[f for f in b.faces if f.normal.y > -.5], context="FACES"); b.to_mesh(o.data); b.free(); return o
def grave(texte, taille, epais, mat, centre, rot=(0, 0, 0), vertical=False, gras=.008, res=1):
    return sans_contour(pose([plat(kanji(texte, taille, epais, mat, gras=gras, vertical=vertical, res=res))], T3(centre) @ R3(*rot)))[0]

def ovale(a, q=1.0, w=.64): return (q*w*cos(a)*(1+.09*abs(cos(a))), q*sin(a))
def grand_koban(h, texte="千両", n=32, dos=False, detail=1, res=2):
    """grande piece ovale debout, face -Y, hauteur h, centree sur (0,0,0) : bord roule, champ martele, poincons, texte."""
    r = h/2; e = h*.045; L = Lot(); sec = [(.90, .55), (.925, .95), (.965, 1.12), (.995, .8), (1.0, 0), (.995, -.8), (.965, -1.12), (.925, -.95), (.90, -.55)]
    v = []; rg = []; f = []; m = len(sec)
    for k in range(n):
        for q, y in sec: x, z = ovale(2*pi*k/n, r*q); v.append((x, -y*e, z))
    for k in range(n):
        for j in range(m-1): f.append((k*m+j, k*m+j+1, ((k+1) % n)*m+j+1, ((k+1) % n)*m+j))
    f += [tuple(k*m for k in range(n)), tuple(k*m+m-1 for k in range(n-1, -1, -1))]
    def martele(N, c):
        z = N.axes()[2]; x = N.axes()[0]; c = reflets(N, c)
        t = N.math("MULTIPLY", lignes(N, N.math("ADD", z, N.math("MULTIPLY", N.bruit(3, 1), h*.02)), h*.034, h*.007), N.seuil(N.bruit(10/h, 1, (1, 1, 6)), .47, .02))
        return N.mel(N.math("MULTIPLY", t, .55), c, A.rgb(190, 104, 40))
    k = "koban%.2f" % h
    if k not in _cache: _cache[k] = A.matiere(k, A.OR, motif=martele, usure=.8, ao=h*.05, trait=min(.05, h*.006), encre=A.ENCRE_CHAUDE)
    o = [L.met(v, f).objet("koban", _cache[k], recalc=True)]
    G = M("grav")
    for s in ((-1, 1) if dos else (-1,)):
        R = (0, 0, 0 if s < 0 else 180); y = s*(e*.55+h*.006)
        if texte: o.append(grave(texte, h*(.30 if len(texte) > 1 else .42), h*.022, G, (0, y, 0), R, vertical=True, gras=.012, res=res))
        if detail:      # poincons en eventail haut et bas
            P = Lot()
            for z, u in ((.37, 1), (-.37, -1)):
                pts = [(0, y, h*(z-u*.045))]+[(h*.105*cos(a), y, h*(z-u*.045)+u*h*.085*sin(a)) for a in [pi*.12+pi*.76*i/6 for i in range(7)]]
                for q in range(1, 7): P.fil([pts[0], pts[q]], h*.005, 4)
                P.fil(pts[1:], h*.006, 4); P.fil([pts[1], pts[0], pts[7]], h*.006, 4)
            o.append(sans_contour(P.objet("poincon", G)))
    return o
def bourse(c, r, mat="violet", rot=0, couche=0, graine=1):
    """bourse de tissu serree par un cordon, ecusson dore."""
    R = random.Random(graine); L = Lot(); n = 16; pf = [(.45, 0), (.86, .08), (1.04, .42), (1.0, .80), (.78, 1.16), (.42, 1.42), (.27, 1.52), (.30, 1.60), (.52, 1.86), (.60, 1.98), (.50, 1.96), (.22, 1.70)]
    P = []
    for i, (q, z) in enumerate(pf):
        pl = .02+.10*max(0, (z-.7)/1.2); P.append([(r*q*(1+pl*cos(8*2*pi*k/n))*cos(2*pi*k/n), r*q*(1+pl*cos(8*2*pi*k/n))*sin(2*pi*k/n), r*(z+(.05*cos(4*pi*k/n) if i > 7 else 0))) for k in range(n)])
    L.grille([[P[i][k] for i in range(len(pf))] for k in range(n)]+[[P[i][0] for i in range(len(pf))]]); L.f.append(tuple(k*len(pf) for k in range(n-1, -1, -1)))
    o = [L.objet("bourse", M(mat), recalc=False)]; K = Lot()
    for z in (1.50, 1.58): K.fil([(r*.33*cos(2*pi*k/12), r*.33*sin(2*pi*k/12), r*z) for k in range(13)], r*.06, 5)
    for s in (-1, 1): K.fil([(s*r*.05, -r*.33, r*1.54), (s*r*.34, -r*.56, r*1.5), (s*r*.56, -r*.76, r*1.25), (s*r*.62, -r*.86, r*1.02)], r*.05, 5); K.tour([(r*.05, -.22*r), (r*.12, -.18*r), (r*.07, 0)], 6, T3(s*r*.62, -r*.88, r*1.0))
    o.append(K.objet("cordon", M("or_")))
    if not couche: o.append(grave("金", r*.75, r*.05, M("or_"), (0, -r*1.03, r*.55), (4, 0, 0)))
    return pose(o, T3(c) @ R3(z=rot) @ (T3(0, 0, r*.85) @ R3(x=couche) if couche else Matrix()))

SEUL = os.environ.get("SEUL")
def voulu(nom): return not SEUL or nom in SEUL.split(",")
def fini(nom, objs, vue=None, contour=.05, lueur=None, rend=True, echelle=1, **k):
    """finalise, exporte, rend. lueur = objets qui brillent. vue = dict ou {suffixe: dict}."""
    if A.BROUILLON:
        from collections import Counter
        c = Counter(); d = bpy.context.evaluated_depsgraph_get()
        for o in objs: e = o.evaluated_get(d).data; e.calc_loop_triangles(); c[o.name.split(".")[0]] += len(e.loop_triangles)
        print("[detail]", nom, dict(c.most_common(14)))
    t = A.finaliser(nom, objs, contour=contour, **k)
    if len(t) > 1:
        b = bmesh.new(); b.from_mesh(t[1].data); la = b.verts.layers.float.get("sc")
        if la: bmesh.ops.delete(b, geom=[v for v in b.verts if v[la] > .5], context="VERTS")
        for v in b.verts: v.co.z = max(v.co.z, .02)
        b.to_mesh(t[1].data); b.free()
    for o in t:
        for n in ("sc", "rang", "teinte"):
            if n in o.data.attributes: o.data.attributes.remove(o.data.attributes[n])
    if lueur: t += A.finaliser_lueur(nom, lueur)
    if echelle != 1:
        for o in t: o.data.transform(Matrix.Scale(echelle, 4))
    if rend: sort(nom, t, vue)
    return t
def sort(nom, t, vue):
    A.exporter(t, f"sortie/boutique/{nom}.glb")
    ch = os.environ.get("VUES")
    for suf, v in (vue.items() if "distance" not in vue else [("", vue)]):
        if ch is None or suf in ch.split(","): A.rendu(f"rendus/boutique/{nom}{suf}.png", **v)
