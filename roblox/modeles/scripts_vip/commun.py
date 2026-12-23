"""Outils du groupe VIP (pavillon d'or) : lots de pieces rapides, balayages, toits, motifs peints, production."""
import sys, os, math, random
ICI = os.path.dirname(os.path.abspath(__file__)); RACINE = os.path.dirname(ICI); sys.path.insert(0, RACINE); os.chdir(RACINE)
import atelier as A, bpy, bmesh
from mathutils import Vector as V, Matrix, Euler
pi, sin, cos, sqrt = math.pi, math.sin, math.cos, math.sqrt
POLICE = "/usr/share/fonts/opentype/ipafont-gothic/ipag.ttf"; TMP = os.path.join(RACINE, "scripts_vip", "_peintures"); os.makedirs(TMP, exist_ok=True)
rgb, EN = A.rgb, A.ENCRE_CHAUDE
OR, OR_CLAIR, OR_OMBRE, OR_VIEUX = rgb(242,176,56), rgb(255,232,140), rgb(168,84,34), rgb(206,132,48)
LAQUE, LAQUE_F, NUIT, NUIT_C = rgb(200,40,38), rgb(132,24,42), rgb(46,42,104), rgb(84,80,164)

# ------------------------------------------------------------------ motifs
def attr(N, nom): return N.n("Attribute", "Fac", attribute_name=nom)
def val(N, sock): return N.math("ADD", sock, 0.0)
def lignes(N, v, pas, larg, doux=.02):
    f = N.math("ABSOLUTE", N.math("SUBTRACT", N.math("FRACT", N.math("DIVIDE", v, pas)), .5)); return N.seuil(f, .5-larg/pas/2, doux)
def mult(N, f, c, k): return N.mel(f, c, N.n("Mix", 2, {0: 1.0, 6: c, 7: tuple(k)}, data_type="RGBA", blend_type="MULTIPLY"))
def normale(N): return N.n("SeparateXYZ", None, {0: N.n("NewGeometry", "Normal")}).outputs
def m_or(N, c):
    """metal dore : reflets francs selon l'orientation, rayures fines."""
    n = normale(N); r = N.math("ADD", N.math("ADD", N.math("MULTIPLY", n[2], .8), N.math("MULTIPLY", n[0], -.45)), N.math("MULTIPLY", N.math("SUBTRACT", N.bruit(1.1, 2), .5), .7))
    c = N.mel(N.math("SUBTRACT", 1.0, N.seuil(r, -.35, .04)), c, OR_VIEUX)
    b = N.math("MULTIPLY", N.seuil(r, .42, .03), N.math("SUBTRACT", 1.0, N.seuil(r, .70, .03))); return N.mel(b, c, OR_CLAIR)
def m_laque(reflet, veine=.7, axe="z"):
    et = {"z": (1,1,.1), "x": (.1,1,1), "y": (1,.1,1)}[axe]
    def f(N, c):
        l = N.math("ABSOLUTE", N.math("SUBTRACT", N.bruit(1.4, 2, et), .5)); c = mult(N, N.math("SUBTRACT", 1.0, N.seuil(l, .010, .006)), c, (veine, veine*.9, veine))
        n = normale(N); r = N.math("ADD", N.math("ADD", N.math("MULTIPLY", n[2], .6), N.math("MULTIPLY", n[0], -.6)), N.math("MULTIPLY", N.math("SUBTRACT", N.bruit(.8, 2, et), .5), .9))
        return N.mel(N.math("MULTIPLY", N.math("MULTIPLY", N.seuil(r, .40, .05), N.math("SUBTRACT", 1.0, N.seuil(r, .62, .05))), .75), c, reflet)
    return f
def m_bois(axe="x", force=.62):
    et = {"z": (1,1,.09), "x": (.09,1,1), "y": (1,.09,1)}[axe]
    def f(N, c):
        i = attr(N, "id"); c = mult(N, N.math("MULTIPLY", i, .9), c, (.70,.62,.72))
        b = N.bruit(1.5, 3, et); l = N.math("ABSOLUTE", N.math("SUBTRACT", N.math("FRACT", N.math("MULTIPLY", b, 4.0)), .5))
        return mult(N, N.math("SUBTRACT", 1.0, N.seuil(l, .045, .03)), c, (force, force*.88, force))
    return f
def m_image(chemin, axes, orig, taille, fond=None, inverse=False, avant=None, axe_n=None):
    """projette une peinture (PNG) sur un plan : axes 'xz', 'xy'...  orig = coin bas gauche, taille = (l, h)."""
    def f(N, c):
        img = bpy.data.images.load(chemin, check_existing=True); a = N.axes(); i, j = ("xyz".index(q) for q in axes)
        u = N.math("DIVIDE", N.math("SUBTRACT", a[i], orig[0]), taille[0]); w = N.math("DIVIDE", N.math("SUBTRACT", a[j], orig[1]), taille[1])
        if inverse: u = N.math("SUBTRACT", 1.0, u)
        x = N.n("TexImage", None, {0: N.n("CombineXYZ", 0, {0: u, 1: w})}, image=img, extension="EXTEND"); return N.mel(x.outputs[1], c, x.outputs[0])
    return f
def m_pierre(N, c):
    c = N.mel(N.seuil(N.bruit(3.5, 2), .60, .03), c, tuple(x*.84 for x in A.PIERRE_CHAUDE)); c = N.mel(N.seuil(N.bruit(4.5, 1), .70, .02), c, rgb(206,168,160))
    v = N.n("TexVoronoi", 0, {"Vector": N.pos(), "Scale": .35}, feature="DISTANCE_TO_EDGE"); return N.mel(N.math("MULTIPLY", N.math("SUBTRACT", 1.0, N.seuil(v, .008, .004)), N.seuil(N.bruit(.5, 1), .5)), c, rgb(92,58,86))

# matieres courantes (encre coloree)
def mat(nom, c, **k): k.setdefault("encre", EN); k.setdefault("trait", .03); return A.matiere(nom, c, **k)
def or_(nom="or", **k): k.setdefault("ombre", OR_OMBRE); k.setdefault("motif", m_or); k.setdefault("pinceau", 0); k.setdefault("ao", .5); return mat(nom, OR, **k)
def laque(nom="laque", c=LAQUE, axe="z", **k): k.setdefault("motif", m_laque(rgb(244,112,84), axe=axe)); k.setdefault("usure", .35); return mat(nom, c, **k)
def nuit(nom="nuit", c=NUIT, axe="z", **k): k.setdefault("motif", m_laque(NUIT_C, axe=axe)); k.setdefault("usure", .45); return mat(nom, c, **k)
def bois(nom="bois", c=A.BOIS_SOMBRE, axe="x", **k): k.setdefault("motif", m_bois(axe)); k.setdefault("usure", .4); return mat(nom, c, **k)

# ------------------------------------------------------------------ courbes
def lisse_pts(pts, n):
    P = [V(p) for p in pts]; P = [2*P[0]-P[1]]+P+[2*P[-1]-P[-2]]; r = []; m = len(pts)-1
    for i in range(n):
        t = i/(n-1)*m; k = min(int(t), m-1); t -= k; a, b, c, d = P[k:k+4]; r.append(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return r
def interp(vals, t):
    x = max(0, min(1, t))*(len(vals)-1); k = min(int(x), len(vals)-2); f = x-k; a, b = vals[k], vals[k+1]
    return a+(b-a)*f if not hasattr(a, "__len__") else tuple(p+(q-p)*f for p, q in zip(a, b))
def reperes(P, haut=None, ferme=False):
    n = len(P); T = [((P[(i+1) % n]-P[i-1]) if ferme else (P[min(i+1, n-1)]-P[max(i-1, 0)])).normalized() for i in range(n)]
    h = V(haut or ((0,0,1) if abs(T[0].z) < .9 else (0,1,0))); R = []
    for t in T: h = (h-t*h.dot(t)).normalized() if not haut else (V(haut)-t*V(haut).dot(t)).normalized(); R.append((t, h.copy(), t.cross(h)))
    return R
def spirale(cx, cz, r, tours=1.4, depart=0, sens=1, n=22, r0=.12):
    return [(cx+r*(1-(1-r0)*i/(n-1))*cos(depart+sens*2*pi*tours*i/(n-1)), cz+r*(1-(1-r0)*i/(n-1))*sin(depart+sens*2*pi*tours*i/(n-1))) for i in range(n)]

# ------------------------------------------------------------------ lots : beaucoup de pieces, un seul objet
class Lot:
    def __init__(self, mat, biseau=0, graine=1, seg=1): self.m, self.b, self.seg = mat, biseau, seg; self.v, self.f, self.i, self.u, self.w = [], [], [], [], []; self.R = random.Random(graine)
    def ajoute(self, v, f, u=None, w=None, ident=None):
        k = len(self.v); x = self.R.random() if ident is None else ident; self.v += [V(p) for p in v]; self.f += [tuple(k+j for j in g) for g in f]
        self.i += [x]*len(v); self.u += list(u) if u else [0]*len(v); self.w += list(w) if w else [0]*len(v); return self
    def boite(self, c, t, rot=(0,0,0), haut=None, **k):
        """haut : facteurs (x, y) du dessus (tronc de pyramide)."""
        M = Matrix.Translation(c) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4(); h = haut or (1, 1); q = []
        for z in (-.5, .5):
            for x, y in ((-.5,-.5), (.5,-.5), (.5,.5), (-.5,.5)): e = h if z > 0 else (1, 1); q.append(M @ V((x*t[0]*e[0], y*t[1]*e[1], z*t[2])))
        return self.ajoute(q, [(3,2,1,0), (4,5,6,7), (0,1,5,4), (1,2,6,5), (2,3,7,6), (3,0,4,7)], **k)
    def lofte(self, an, bouts=True, boucle=False, us=None, **k):
        n, m = len(an[0]), len(an); v = [p for a in an for p in a]; f = []
        for i in range(m if boucle else m-1): j = (i+1) % m; f += [(i*n+q, i*n+(q+1) % n, j*n+(q+1) % n, j*n+q) for q in range(n)]
        if bouts and not boucle: f += ([] if bouts == 'fin' else [tuple(reversed(range(n)))])+[tuple(range((m-1)*n, m*n))]
        us = us or [i/(m-1) for i in range(m)]; return self.ajoute(v, f, [us[i] for i in range(m) for _ in range(n)], [q/n for _ in range(m) for q in range(n)], **k)
    def tour(self, prof, cotes=16, c=(0,0,0), etoile=0, dents=0, phase=0, axe=None, forme=None, bouts=True, **k):
        """solide tourne, prof = [(rayon, z)]. axe = direction du z local."""
        Q = V((0,0,1)).rotation_difference(V(axe).normalized()) if axe else None; an = []
        for r, z in prof:
            a = []
            for q in range(cotes):
                t = 2*pi*q/cotes+phase; rr, zz = r*(1+etoile*cos(dents*t)), z
                if forme: rr, zz = forme(t, rr, zz)
                p = V((rr*cos(t), rr*sin(t), zz)); a.append(V(c)+(Q @ p if Q else p))
            an.append(a)
        return self.lofte(an, bouts, **k)
    def tuyau(self, pts, r, cotes=8, haut=None, n=None, plat=1, ferme=False, **k):
        """r : nombre, liste interpolee ou fonction(t). plat : ecrasement selon la binormale. n : lissage."""
        P = lisse_pts(pts, n) if n else [V(p) for p in pts]; R = reperes(P, haut, ferme); m = len(P); an = []
        for i, (p, (t, h, b)) in enumerate(zip(P, R)):
            x = r(i/(m-1)) if callable(r) else interp(r, i/(m-1)) if hasattr(r, "__len__") else r
            an.append([p+h*(x*cos(2*pi*q/cotes))+b*(x*plat*sin(2*pi*q/cotes)) for q in range(cotes)])
        return self.lofte(an, not ferme, ferme, **k)
    def ruban(self, pts, la, ep, haut=(0,0,1), n=None, ferme=False, **k):
        """section rectangle : la = demi-largeur (binormale), ep = demi-epaisseur (haut)."""
        P = lisse_pts(pts, n) if n else [V(p) for p in pts]; R = reperes(P, haut, ferme); m = len(P); an = []; g = lambda z, t: interp(z, t) if hasattr(z, "__len__") else z
        for i, (p, (t, h, b)) in enumerate(zip(P, R)): l, e = g(la, i/(m-1)), g(ep, i/(m-1)); an.append([p-b*l-h*e, p+b*l-h*e, p+b*l+h*e, p-b*l+h*e])
        return self.lofte(an, not ferme, ferme, **k)
    def plaque(self, pts, ep, base=None, bombe=0, dos=None, plat=False, **k):
        """polygone (a, b) epaissi, face vers -Y par defaut. base = (origine, axe a, axe b) ; bombe : la face avant recule vers les bords."""
        o, a, b = [V(q) for q in (base or ((0,0,0), (1,0,0), (0,0,1)))]; n = a.cross(b).normalized(); m = len(pts); s = 0.0
        for i in range(m): s += pts[i][0]*pts[(i+1) % m][1]-pts[(i+1) % m][0]*pts[i][1]
        if s < 0: pts = list(reversed(pts))
        av = [o+a*p[0]+b*p[1]+n*ep/2 for p in pts]; ar = [o+a*p[0]+b*p[1]-n*ep/2 for p in pts]
        if plat: return self.ajoute(av, [tuple(range(m))], **k)     # simple face (petale)
        if not bombe: return self.ajoute(av+ar, [tuple(range(m))]+([] if dos is False else [tuple(range(2*m-1, m-1, -1))])+[(i, m+i, m+(i+1) % m, (i+1) % m) for i in range(m)], **k)
        cx = sum(p[0] for p in pts)/m; cy = sum(p[1] for p in pts)/m; c = [o+a*(cx+(p[0]-cx)*.72)+b*(cy+(p[1]-cy)*.72)+n*(ep/2+bombe) for p in pts]
        return self.ajoute(av+ar+c, [tuple(range(2*m, 3*m))]+([tuple(range(2*m-1, m-1, -1))] if dos else [])+[(i, m+i, m+(i+1) % m, (i+1) % m) for i in range(m)]+[(2*m+i, i, (i+1) % m, 2*m+(i+1) % m) for i in range(m)], **k)
    def grille(self, F, nu, nv, ep=0, us=None, vs=None, **k):
        """nappe F(u, v) dans [0,1]² ; ep = epaisseur vers le bas (F renvoie un point) -> coque fermee."""
        us = us or [i/nu for i in range(nu+1)]; vs = vs or [j/nv for j in range(nv+1)]; nu, nv = len(us)-1, len(vs)-1
        P = [[V(F(u, v)) for u in us] for v in vs]; h = [p for r in P for p in r]; w = nu+1; f = [(j*w+i, j*w+i+1, (j+1)*w+i+1, (j+1)*w+i) for j in range(nv) for i in range(nu)]
        U = [u for _ in vs for u in us]; W = [v for v in vs for _ in us]
        if ep:
            d = V(ep) if hasattr(ep, "__len__") else V((0,0,-ep)); b = len(h); h2 = [p+d for p in h]; f += [tuple(b+x for x in reversed(g)) for g in f]
            bord = [i for i in range(w)]+[j*w+nu for j in range(1, nv+1)]+[nv*w+i for i in range(nu-1, -1, -1)]+[j*w for j in range(nv-1, 0, -1)]
            f += [(bord[i], b+bord[i], b+bord[(i+1) % len(bord)], bord[(i+1) % len(bord)]) for i in range(len(bord))]; h += h2; U += U; W += W
        return self.ajoute(h, f, U, W, **k)
    def boule(self, c, r, t=(1,1,1), cotes=12, rangs=7, rot=None, **k):
        M = Euler([math.radians(a) for a in rot]).to_matrix() if rot else Matrix.Identity(3); an = []
        for i in range(rangs+1):
            a = pi*(i/rangs); a = min(max(a, .06), pi-.06); an.append([V(c)+M @ V((r*t[0]*sin(a)*cos(2*pi*q/cotes), r*t[1]*sin(a)*sin(2*pi*q/cotes), -r*t[2]*cos(a))) for q in range(cotes)])
        return self.lofte(an, **k)
    def pointe(self, base, bout, r, cotes=6, plie=None, n=5, r1=.02, plat=1, haut=None, **k):
        """corne, croc, griffe : plie = vecteur de courbure."""
        a, b = V(base), V(bout); p = V(plie or (0,0,0)); return self.tuyau([a+(b-a)*(i/n)+p*(4*(i/n)*(1-i/n)) for i in range(n+1)], lambda t: r*(1-t)**.8+r1, cotes, plat=plat, haut=haut, **k)
    def symetrie(self, axe=0):
        n = len(self.v); g = [V((-p.x if axe == 0 else p.x, -p.y if axe == 1 else p.y, p.z)) for p in self.v]; self.f += [tuple(n+x for x in reversed(q)) for q in self.f]
        self.v += g; self.i += self.i; self.u += self.u; self.w += self.w; return self
    def transforme(self, M, depuis=0):
        for i in range(depuis, len(self.v)): self.v[i] = M @ self.v[i] if not callable(M) else V(M(self.v[i]))
        return self
    fixe = False      # True : garder le sens des faces tel quel (nappes ouvertes)
    def objet(self, nom="lot", sc=False, lisse=True):
        if not self.v: return None
        if self.fixe: me = bpy.data.meshes.new(nom); me.from_pydata([tuple(p) for p in self.v], [], self.f); me.update(); o = bpy.data.objects.new(nom, me); bpy.context.collection.objects.link(o); A._pose(o, nom, self.m, 0)
        else: o = A.maillage(nom, self.v, self.f, self.m, 0)
        for n, x in (("id", self.i), ("u", self.u), ("v", self.w)): a = o.data.attributes.new(n, "FLOAT", "POINT"); a.data.foreach_set("value", [float(q) for q in x])
        if sc: a = o.data.attributes.new("sc", "FLOAT", "POINT"); a.data.foreach_set("value", [1.0]*len(self.v))
        if self.b: m = o.modifiers.new("b", "BEVEL"); m.width = self.b; m.segments = self.seg; m.limit_method = "ANGLE"; m.angle_limit = math.radians(40)
        if lisse:
            for p in o.data.polygons: p.use_smooth = True     # le noeud Bevel et la lumiere peinte suivent la forme lisse
            bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.shade_smooth_by_angle(angle=math.radians(38))
        return o
def objets(*lots, sc=()): return [x for x in [l.objet(f"l{i}", l in sc) for i, l in enumerate(lots)] if x]

def fusion(objs, mat, voxel=.12, tris=5000, lisse=3, plat=None):
    """union organique (voxels), lissee puis decimee."""
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]; bpy.ops.object.convert(target="MESH")
    if len(objs) > 1: bpy.ops.object.join()
    o = bpy.context.object; m = o.modifiers.new("r", "REMESH"); m.mode = "VOXEL"; m.voxel_size = voxel
    m = o.modifiers.new("s", "SMOOTH"); m.factor = .5; m.iterations = lisse; bpy.ops.object.convert(target="MESH"); o = bpy.context.object; n = A.triangles(o)
    if n > tris: m = o.modifiers.new("d", "DECIMATE"); m.ratio = tris/n; bpy.ops.object.convert(target="MESH"); o = bpy.context.object
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if plat is not None:
        for v in o.data.vertices: v.co.z = max(v.co.z, plat)
    o.data.materials.clear(); o.data.materials.append(mat)
    for p in o.data.polygons: p.use_smooth = True; p.material_index = 0
    return o
def kanji(texte, taille, epais, mat, c=(0,0,0), gras=.02, vertical=False, res=2, sc=True, base=None):
    """texte en relief, face -Y (ou base = (axe a, axe b))."""
    k = bpy.data.curves.new("k", "FONT"); k.font = bpy.data.fonts.load(POLICE, check_existing=True); k.body = "\n".join(texte) if vertical else texte; k.size = taille; k.extrude = epais/2; k.offset = gras*taille; k.resolution_u = res; k.align_x = "CENTER"; k.space_line = 1.0
    o = bpy.data.objects.new("k", k); bpy.context.collection.objects.link(o); bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o; bpy.ops.object.convert(target="MESH"); o = bpy.context.object
    b = bmesh.new(); b.from_mesh(o.data); bmesh.ops.remove_doubles(b, verts=b.verts, dist=taille*.004); xs = [v.co.x for v in b.verts]; ys = [v.co.y for v in b.verts]; mx, my = (min(xs)+max(xs))/2, (min(ys)+max(ys))/2
    a1, a2 = [V(q) for q in (base or ((1,0,0), (0,0,1)))]; n = a1.cross(a2)
    for v in b.verts: v.co = V(c)+a1*(v.co.x-mx)+a2*(v.co.y-my)+n*v.co.z
    bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(o.data); b.free(); A._pose(o, "k", mat, 0)
    if sc: a = o.data.attributes.new("sc", "FLOAT", "POINT"); a.data.foreach_set("value", [1.0]*len(o.data.vertices))
    return o

# ------------------------------------------------------------------ petits ornements reutilises
def fleur(lot, c, r, ep=.12, petales=5, base=None, creux=.62, coeur=True, plat=False):
    """rosette (fleur stylisee) en relief. base = (axe a, axe b)."""
    a, b = base or ((1,0,0), (0,0,1)); k = 3; pts = []
    for i in range(petales*k): t = 2*pi*i/(petales*k); q = abs(sin(petales*t/2)); rr = r*(creux+(1-creux)*q**.7); pts.append((rr*cos(t+pi/2), rr*sin(t+pi/2)))
    lot.plaque(pts, ep, (c, a, b), bombe=ep*.6, plat=plat)
    if coeur: n = V(a).cross(V(b)).normalized(); lot.tour([(r*.26, 0), (r*.2, ep*1.6)], 6, V(c)+n*ep*.3, axe=n)
def nuage(lot, c, l, h, ep=.15, base=None, sens=1, cotes=5, rr=.16, n=11):
    """volute de nuage : deux spirales et une queue, en jonc."""
    a, b = [V(q) for q in (base or ((1,0,0), (0,0,1)))]; P = lambda x, z: V(c)+a*(x*sens)+b*z
    for cx, r, tr, dep in ((-.12*l, .5*h, 1.25, -.4), (.22*l, .36*h, 1.15, -.2)): lot.tuyau([P(x, z) for x, z in spirale(cx, r*.95, r, tr, dep-pi*.35, 1, n, .15)], lambda t: rr*h*(1-.55*t), cotes, plat=1)
    lot.tuyau([P(x, z) for x, z in ((-.62*l, .10*h), (-.35*l, .0), (0, .03*h), (.3*l, .0), (.62*l, .12*h), (.8*l, .30*h))], [.3*rr*h, rr*h, rr*h, rr*h, .7*rr*h, .1*rr*h], cotes, n=8)
def ferrure(lot, c, l, h, base=None, ep=.12):
    """applique doree chantournee."""
    pts = [(-.45,-.5), (.45,-.5), (.85,0), (.45,.5), (-.45,.5), (-.85,0)]
    lot.plaque([(x*l, z*h) for x, z in pts], ep, (c, *(base or ((1,0,0), (0,0,1)))), dos=False)
def flamme(lot, c, h, l, ep=.25, base=None):
    pts = [(-.5,.12), (-.3,0), (.3,0), (.5,.12), (.52,.36), (.38,.56), (.44,.70), (.24,.72), (.14,.86), (.02,1), (-.08,.82), (-.24,.76), (-.40,.86), (-.38,.62), (-.54,.44)]
    lot.plaque([(x*l, z*h) for x, z in pts], ep, (c, *(base or ((1,0,0), (0,0,1)))), bombe=ep*.5)
def pompon(lot, lien, c, l, r, cotes=12):
    lot.tour([(r*.5, -l*.93), (r*1.12, -l), (r*.95, -.7*l), (r*.7, -.3*l), (r*.62, -.12*l), (r*.35, 0)], cotes, c, etoile=.1, dents=cotes//2); lot.boule((c[0], c[1], c[2]+.04*l), r*.68, (1,1,.9), 8, 5)
    lien.tour([(r*.5, -.37*l), (r*.82, -.35*l), (r*.82, -.25*l), (r*.5, -.23*l)], cotes, c)
def corde(lot, pts, rayon, pas=1.2, brins=3, cotes=5, ferme=False):
    P = [V(p) for p in pts]; R = reperes(P, None, ferme); L = [0]
    for a, b in zip(P, P[1:]): L.append(L[-1]+(b-a).length)
    tot = L[-1]+((P[0]-P[-1]).length if ferme else 0); pas = tot/max(1, round(tot/pas)) if ferme else pas
    for s in range(brins): lot.tuyau([p+(h*cos(l/pas*2*pi+s*2*pi/brins)+b*sin(l/pas*2*pi+s*2*pi/brins))*(rayon*.46) for p, (t, h, b), l in zip(P, R, L)], rayon*.6, cotes, ferme=ferme)

def cadre_plat(lot, P, a, b, w):
    """filet plat rectangulaire (lot fixe). P(x, z) -> point, demi-cotes a, b, largeur w."""
    e = [(-a,-b), (a,-b), (a,b), (-a,b)]; i = [(-a+w,-b+w), (a-w,-b+w), (a-w,b-w), (-a+w,b-w)]; lot.ajoute([P(*q) for q in e+i], [(k, (k+1) % 4, 4+(k+1) % 4, 4+k) for k in range(4)])
# ------------------------------------------------------------------ production
def nettoie(r):
    if len(r) > 1:
        me = r[1].data; b = bmesh.new(); b.from_mesh(me); la = b.verts.layers.float.get("sc")
        if la: bmesh.ops.delete(b, geom=[v for v in b.verts if v[la] > .5], context="VERTS")
        b.to_mesh(me); b.free()
    for o in r:
        for n in ("sc", "id", "u", "v"):
            if n in o.data.attributes: o.data.attributes.remove(o.data.attributes[n])
def produire(nom, objs, lueurs=None, contour=.05, vues=None, texture=1024, lisse=45, ech=5, **k):
    """lueurs : liste [(suffixe, objets, couleur)]. Exporte sortie/vip/<nom>.glb et rend rendus/vip/<nom><suffixe>.png."""
    bpy.context.scene.cycles.samples = 4 if A.BROUILLON else ech; bpy.context.view_layer.update()
    if A.BROUILLON:
        d = {}
        for o in objs:
            if o: g = bpy.context.evaluated_depsgraph_get(); e = o.evaluated_get(g).data; e.calc_loop_triangles(); m = o.data.materials[0].name; d[m] = d.get(m, 0)+len(e.loop_triangles)
        print("DETAIL", nom, dict(sorted(d.items(), key=lambda q: -q[1])), flush=True)
    r = A.finaliser(nom, [o for o in objs if o], contour=contour, texture=texture, lisse=lisse, **k); nettoie(r)
    for s, l, c in lueurs or []: r += A.finaliser_lueur(nom+s, [o for o in l if o], c); nettoie([r[-1]])
    ps = [v for o in r if not o.name.endswith("_Contour") for v in o.data.vertices]; e = [max(v.co[i] for v in ps)-min(v.co[i] for v in ps) for i in range(3)]
    print(f"BILAN {nom} | {[(o.name, A.triangles(o)) for o in r]} | {e[0]:.1f} x {e[1]:.1f} x {e[2]:.1f} | bas {min(v.co.z for v in ps):.2f}", flush=True)
    A.exporter(r, f"sortie/vip/{nom}.glb")
    for s, v in (vues or {}).items(): A.rendu(f"rendus/vip/{nom}{s}.png", **v)
    return r
def planche(noms, sortie, l=3, larg=640):
    pass
def choix(d):
    n = [a for a in sys.argv[1:] if a in d] or list(d)
    for x in n: A.vider(); d[x]()
