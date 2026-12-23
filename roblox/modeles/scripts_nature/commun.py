"""Outils du groupe NATURE / EFFETS : volumes organiques, balayages, traits d'encre en relief, production."""
import sys, os, math, random
ICI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(ICI))
import atelier as A, bpy, bmesh
from mathutils import Vector as V, Matrix, noise
from mathutils.bvhtree import BVHTree
RACINE = os.path.dirname(ICI)

def choisis(noms):
    """Modeles demandes en arguments (tous par defaut)."""
    d = [a for a in sys.argv[1:] if not a.startswith("-")]
    return [n for n in noms if not d or n in d]

def doux(o):
    for p in o.data.polygons: p.use_smooth = True
    return o
def actif(o):
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
def applique(o): actif(o); bpy.ops.object.convert(target="MESH"); return bpy.context.object
def joint(objs):
    objs = [applique(o) for o in objs]
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1: bpy.ops.object.join()
    return bpy.context.object

def fusion(nom, objs, mat, voxel=.2, tris=3000, lisse=2, plat=None):
    """Union organique : voxels, lissage, decimation. plat = z du plan de coupe eventuel."""
    o = joint(objs); o.name = nom
    m = o.modifiers.new("r", "REMESH"); m.mode = "VOXEL"; m.voxel_size = voxel
    if lisse: m = o.modifiers.new("s", "SMOOTH"); m.factor = .5; m.iterations = lisse
    o = applique(o); n = A.triangles(o)
    if n > tris: m = o.modifiers.new("d", "DECIMATE"); m.ratio = tris/n; o = applique(o)
    actif(o); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if plat is not None:
        for v in o.data.vertices: v.co.z = max(v.co.z, plat)
    o.data.materials.clear(); o.data.materials.append(mat)
    return doux(o)
def soude(o, d=.0005):
    b = bmesh.new(); b.from_mesh(o.data); bmesh.ops.remove_doubles(b, verts=b.verts, dist=d); bmesh.ops.dissolve_degenerate(b, edges=b.edges, dist=1e-5); b.to_mesh(o.data); b.free(); return o

def deplace(o, f):
    """f(co Vector, normale) -> nouvelle position."""
    o.data.update(); ns = [v.normal.copy() for v in o.data.vertices]
    for v, n in zip(o.data.vertices, ns): v.co = f(v.co.copy(), n)
    o.data.update(); return o

def lisser_pts(pts, n):
    """Catmull-Rom : n points reguliers en parametre."""
    P = [V(p) for p in pts]; P = [2*P[0]-P[1]] + P + [2*P[-1]-P[-2]]; r = []; m = len(pts)-1
    for i in range(n):
        t = i/(n-1)*m; k = min(int(t), m-1); t -= k; a, b, c, d = P[k:k+4]
        r.append(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return r
def interp(vals, t):
    x = t*(len(vals)-1); k = min(int(x), len(vals)-2); f = x-k; a, b = vals[k], vals[k+1]
    return a+(b-a)*f if not hasattr(a, "__len__") else tuple(p+(q-p)*f for p, q in zip(a, b))

def balayage(nom, pts, tailles, mat, haut=(0,0,1), cotes=12, anneaux=16, expo=2.0, courbe=True, bouts=(True, True), rond=.5, pointe=False, vrille=0, relief=None):
    """Section superellipse (demi-largeur, demi-hauteur) le long d'un chemin ; bouts arrondis. haut fixe l'orientation."""
    P = lisser_pts(pts, anneaux) if courbe else [V(p) for p in pts]; n = len(P); som, fac = [], []
    T = [(P[min(i+1, n-1)]-P[max(i-1, 0)]).normalized() for i in range(n)]; H = V(haut); cadres = []
    h = (H-T[0]*H.dot(T[0])).normalized()
    for i in range(n):
        h = (h-T[i]*h.dot(T[i])).normalized(); cadres.append((P[i], T[i], T[i].cross(h), h, interp(tailles, i/(n-1))))
    anneauxL = []
    def capuchon(c, s):
        p, t, d, h, (a, b) = c; r = []
        for k in (.92, .72, .38): e = math.sqrt(1-k*k); r.append((p+t*s*min(a, b)*rond*2*e, t, d, h, (a*k, b*k)))
        return r
    L = (list(reversed(capuchon(cadres[0], -1))) if bouts[0] else []) + cadres + (capuchon(cadres[-1], 1) if bouts[1] else [])
    for q, (p, t, d, h, (a, b)) in enumerate(L):
        for j in range(cotes):
            x = 2*math.pi*(j+.5)/cotes; tt = q/(len(L)-1); g = relief(x, tt) if relief else 1; x += vrille*2*math.pi*tt; c, s = math.cos(x)*g, math.sin(x)*g
            som.append(p+d*a*math.copysign(abs(c)**(2/expo), c)+h*b*math.copysign(abs(s)**(2/expo), s))
    m = len(L)
    for i in range(m-1):
        for j in range(cotes): k = (j+1) % cotes; fac.append((i*cotes+j, i*cotes+k, (i+1)*cotes+k, (i+1)*cotes+j))
    for i, s in ((0, -1), (m-1, 1)):
        p, t, _, _, (a, b) = L[i]; q = len(som); som.append(p+t*s*min(a, b)*.12)
        fac += [(q, i*cotes+j, i*cotes+(j+1) % cotes) for j in range(cotes)]
    o = doux(A.maillage(nom, som, fac, mat)); q = m*cotes
    attribut(o, "cote", lambda c, i: math.cos(2*math.pi*(i % cotes+.5)/cotes) if i < q else 0)   # -1..1 en travers
    attribut(o, "sinus", lambda c, i: math.sin(2*math.pi*(i % cotes+.5)/cotes) if i < q else 0)
    attribut(o, "long", lambda c, i: (i//cotes)/(m-1) if i < q else (0 if i == q else 1))        # 0..1 le long
    return soude(o, .004) if pointe else o

def attribut(o, nom, f):
    """Valeur flottante par sommet, lisible dans un motif avec lit()."""
    a = o.data.attributes.new(nom, "FLOAT", "POINT")
    for i, v in enumerate(o.data.vertices): a.data[i].value = f(v.co, i)
    return o
def lit(N, nom): return N.n("Attribute", "Fac", attribute_name=nom)

def spirale(cx, cz, r, tours=1.4, depart=0, sens=1, n=26, r0=.12):
    """Volute dans le plan (x, z), de l'exterieur vers le centre."""
    return [(cx+r*(1-(1-r0)*i/(n-1))*math.cos(depart+sens*2*math.pi*tours*i/(n-1)), cz+r*(1-(1-r0)*i/(n-1))*math.sin(depart+sens*2*math.pi*tours*i/(n-1))) for i in range(n)]

FUSEAU = lambda t: max(.06, math.sin(math.pi*t))**.7
ATTAQUE = lambda t: max(.06, min(1, t*8)*(1-t))**.6          # gros depart, pointe filee
class Encre:
    """Traits d'encre en relief, poses sur la surface du modele fini. Nets a toute distance, sans texture."""
    def __init__(self, o):
        o.data.calc_loop_triangles(); self.o = o; self.som, self.fac = [], []
        self.arbre = BVHTree.FromPolygons([v.co for v in o.data.vertices], [t.vertices for t in o.data.loop_triangles])
    def rayon(self, p, d=(0,1,0), loin=2000):
        r = self.arbre.ray_cast(V(p)-V(d)*loin, V(d)); return (r[0], r[1]) if r[0] else None
    def proche(self, p): r = self.arbre.find_nearest(V(p)); return (r[0], r[1])
    def trait(self, pts, large, d=None, forme=FUSEAU, saut=None, haut=.45):
        """pts 3D. d : direction de projection ; None = point le plus proche. saut : coupe si l'ecart depasse cette valeur."""
        suite, groupe = [], []; n = len(pts); saut = saut or 1e9
        for i, p in enumerate(pts):
            h = self.rayon(p, d) if d else self.proche(p)
            if h and groupe and (h[0]-groupe[-1][0]).length > saut: suite.append(groupe); groupe = []
            if h: groupe.append((h[0], h[1], i/(n-1)))
            elif groupe: suite.append(groupe); groupe = []
        suite.append(groupe)
        for g in suite:
            if len(g) < 3: continue
            b = len(self.som)
            for i, (p, nn, t) in enumerate(g):
                nm = (g[max(i-1, 0)][1]+nn+g[min(i+1, len(g)-1)][1]).normalized()
                tg = (g[min(i+1, len(g)-1)][0]-g[max(i-1, 0)][0]).normalized(); s = tg.cross(nm).normalized(); w = large/2*forme(t)*(1+.18*math.sin(i*1.9))
                self.som += [p-s*w-nm*w*.25, p+nm*max(w*haut, large*.08), p+s*w-nm*w*.25]
            for i in range(len(g)-1):
                a = b+i*3; self.fac += [(a, a+1, a+4, a+3), (a+1, a+2, a+5, a+4)]
    def pose(self, r):
        """Ajoute l'encre au contour (r[1]), ou au modele lui-meme si le contour est integre."""
        if not self.fac: return r
        cible = r[-1]; me = bpy.data.meshes.new("encre"); me.from_pydata([tuple(v) for v in self.som], [], self.fac); me.update()
        b = bmesh.new(); b.from_mesh(me)
        for i, f in enumerate(b.faces): pass
        b.to_mesh(me); b.free(); uv = me.uv_layers.new(name="UV")
        for x in uv.data: x.uv = (.995, .995)
        me.materials.append(cible.data.materials[0]); e = bpy.data.objects.new("encre", me); bpy.context.collection.objects.link(e)
        # sens des faces : vers l'exterieur
        k = 0; bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table()
        inv = [f for f in bm.faces if f.normal.dot(self.proche(f.calc_center_median())[1]) < 0]
        bmesh.ops.reverse_faces(bm, faces=inv); bm.to_mesh(me); bm.free()
        bpy.ops.object.select_all(action="DESELECT"); e.select_set(True); cible.select_set(True); bpy.context.view_layer.objects.active = cible
        bpy.ops.object.join(); return r

def semis(o, n, rnd, ok=lambda p, nn: True, essais=4000):
    """n points (position, normale) disperses sur la surface de o, espaces de facon homogene."""
    o.data.calc_loop_triangles(); arb = BVHTree.FromPolygons([v.co for v in o.data.vertices], [t.vertices for t in o.data.loop_triangles])
    c = sum((v.co for v in o.data.vertices), V())/len(o.data.vertices); c = o.matrix_world @ c; R = max(o.dimensions); r = []
    e = R/math.sqrt(max(n, 1))*1.1
    for k in range(essais):
        d = V((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, 1))).normalized(); h = arb.ray_cast(c+d*R*2+V((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1)))*R*.3, -d)
        if h[0] and ok(h[0], h[1]) and all((h[0]-p).length > e for p, _ in r): r.append((h[0], h[1]))
        if k % 400 == 399: e *= .85
        if len(r) >= n: break
    return r
def repere(n, haut=(0,0,1)):
    n = V(n).normalized(); u = V(haut).cross(n)
    if u.length < .01: u = V((1, 0, 0)).cross(n)
    u.normalize(); return u, n.cross(u)
def finir(nom, r, vues=None):
    """Export et rendus d'une liste d'objets deja finalises."""
    for m in bpy.data.materials:
        if m.name == "_Contour": next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = A._lin(A.ENCRE_CHAUDE)
    t = {o.name: A.triangles(o) for o in r}; pts = [v.co for o in r for v in o.data.vertices]; d = [max(p[i] for p in pts)-min(p[i] for p in pts) for i in range(3)]
    assert max(t.values()) < 20000, t
    print(f"BILAN {nom} | {t} | {d[0]:.1f} x {d[1]:.1f} x {d[2]:.1f} | bas {min(p.z for p in pts):.2f}", flush=True)
    A.exporter(r, f"{RACINE}/sortie/nature/{nom}.glb")
    for i, v in enumerate(vues or []): A.rendu(f"{RACINE}/rendus/nature/{nom}{'' if i == 0 else '_'+str(i+1)}.png", **{"echantillons": 10, "taille": (960, 640) if i == 0 else (720, 480), **v})
    for o in r: bpy.data.objects.remove(o)
def produire(nom, objs, contour=.05, texture=1024, encre=None, integre=False, lisse=50, vues=None, **k):
    """finaliser + traits + export + rendu."""
    e = Encre(objs[0]) if encre and integre else None        # contour integre : on trace sur la forme nue
    r = A.finaliser(nom, objs, contour=contour, texture=texture, integre=integre, lisse=lisse)
    if encre: e = e or Encre(r[0]); encre(e); e.pose(r)
    finir(nom, r, vues)

# ------------------------------------------------------------------ feuillage en pastilles
def melange(cols, t):
    t = min(.9999, max(0, t))*(len(cols)-1); k = int(t); f = t-k; return tuple(a+(b-a)*f for a, b in zip(cols[k], cols[k+1]))
def libre(nom, som, fac, mat, teintes=None, normales=None):
    """Maillage ouvert : garde le sens des faces. teintes = couleur par sommet (lue par peinture()), normales = ombrage doux."""
    me = bpy.data.meshes.new(nom); me.from_pydata([tuple(v) for v in som], [], fac); me.update(); o = bpy.data.objects.new(nom, me); bpy.context.collection.objects.link(o); me.materials.append(mat)
    if teintes:
        a = me.attributes.new("teinte", "FLOAT_COLOR", "POINT")
        for i, c in enumerate(teintes): a.data[i].color = A._lin(c)
    if normales:
        a = me.attributes.new("nrm", "FLOAT_VECTOR", "POINT")
        for i, c in enumerate(normales): a.data[i].vector = c
    return o
def teinte(o, f):
    a = o.data.attributes.new("teinte", "FLOAT_COLOR", "POINT")
    for i, v in enumerate(o.data.vertices): a.data[i].color = A._lin(f(v.co))
    return o
def peinture(nom="peinture"):
    """Matiere qui affiche la couleur par sommet telle quelle."""
    return A.matiere(nom, A.FLEUR, motif=lambda N, c: N.n("Attribute", "Color", attribute_name="teinte"), trait=0, ombrage=False, ao=.001, pinceau=0)
def normales_douces(o):
    """Apres finaliser : ombrage du volume, pas de chaque pastille."""
    a = o.data.attributes.get("nrm")
    if a:
        o.data.normals_split_custom_set_from_vertices([(V(x.vector).normalized() if V(x.vector).length > .1 else v.normal) for x, v in zip(a.data, o.data.vertices)])
    for n in ("nrm", "teinte", "cote", "sinus", "long"):
        if o.data.attributes.get(n): o.data.attributes.remove(o.data.attributes[n])
    return o
SOLEIL = V((-.75, -.5, .42)).normalized()
def feuillage(amas, rnd, mat, cols, r, densite=1.0, forme="rond", franges=.18, noyau=.84, sombre=None, detail=2, zmin=0, etend=None, pendants=0):
    """amas : liste (centre, rayon, aplatissement). Noyaux sombres + pastilles tournees vers l'exterieur. Renvoie [noyaux, pastilles]."""
    am = [(V(c), R, h) for c, R, h in amas]; z0, z1 = etend or (min(c.z-R*h for c, R, h in am), max(c.z+R*h for c, R, h in am)); som, fac, tei, nor = [], [], [], []; noy = []
    dedans = lambda p, k, s: any(i != k and ((p.x-c.x)**2+(p.y-c.y)**2+((p.z-c.z)/h)**2) < (R*s)**2 for i, (c, R, h) in enumerate(am))
    def ton(p, d): return .10+.40*(p.z-z0)/(z1-z0)+.26*d.z+.26*max(-.4, d.dot(SOLEIL))+.30*noise.noise(p*(.42/r**.5))+rnd.uniform(-.065, .065)
    def pastille(p, n, q, d, t):
        u, w = repere(n); a = rnd.random()*6.28; u, w = u*math.cos(a)+w*math.sin(a), w*math.cos(a)-u*math.sin(a); b = len(som)
        if forme == "feuille":
            L = [(0, -1.3, -.25), (.42, -.2, 0), (0, 1.5, -.55), (-.42, -.2, 0), (0, -.1, .16)]; F = [(4, 0, 1), (4, 1, 2), (4, 2, 3), (4, 3, 0)]
        elif rnd.random() < .7: L = [(math.cos(i*1.0472), math.sin(i*1.0472), -.22*abs(math.sin(i*1.0472))) for i in range(6)]; F = [(0, 1, 5), (1, 2, 4, 5), (2, 3, 4)]
        else: L = [(math.cos(i*1.2566), math.sin(i*1.2566), (-.3 if i in (1, 4) else 0)) for i in range(5)]; F = [(0, 1, 2), (0, 2, 3), (0, 3, 4)]
        for x, y, z in L:
            v = p+(u*x+w*y+n*z)*q; som.append(v); tei.append(melange(cols, t+.10*(v-p).dot(V((-.3, -.2, 1)))/q)); nor.append((d*.8+n*.35+V((0, 0, .12))).normalized())
        fac.extend(tuple(b+i for i in f) for f in F)
    for k, (c, R, h) in enumerate(am):
        o = A.boule("noyau", c, R*noyau, mat, taille=(1, 1, h), detail=detail if R > 4.6*r else 1)
        actif(o); bpy.ops.object.transform_apply(location=True); fo = sombre or cols[0]
        teinte(o, lambda p: melange((fo, cols[0], cols[1], cols[2]), .12+.42*((p.z-c.z)/(R*h)*.5+.5)+.34*max(0, (p-c).normalized().dot(SOLEIL))+.25*noise.noise(p*.6))); a = o.data.attributes.new("nrm", "FLOAT_VECTOR", "POINT")
        for i, v in enumerate(o.data.vertices): a.data[i].vector = (v.co-c).normalized()
        bb = bmesh.new(); bb.from_mesh(o.data); ins = {v for v in bb.verts if dedans(v.co, k, noyau*.90)}     # faces enfouies : inutiles
        bmesh.ops.delete(bb, geom=[f for f in bb.faces if all(v in ins for v in f.verts)], context="FACES"); bb.to_mesh(o.data); bb.free()
        noy.append(doux(o)); n = int(densite*4*math.pi*R*R*(.45+.55*h)/(math.pi*r*r))
        for i in range(n):
            z = 1-2*(i+.5)/n; a = i*2.39996+rnd.random()*.5; s = math.sqrt(1-z*z); d = V((s*math.cos(a), s*math.sin(a), z)); fr = rnd.random() < franges
            p = c+V((d.x, d.y, d.z*h))*R*(rnd.uniform(1.02, 1.12) if fr else rnd.uniform(.93, 1.04)); dn = V((d.x, d.y, d.z/h)).normalized()
            if p.z < zmin or dedans(p, k, .93): continue
            al = V((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, .7))); nn = (dn+al*(.75 if fr else .30)).normalized()
            if nn.dot(dn) < 0: nn = -nn if fr and rnd.random() < .5 else dn
            pastille(p, nn, r*rnd.uniform(.72, 1.2), dn, ton(p, dn))
        for i in range(int(pendants*R)):                 # grappes qui pendent sous la masse
            a = rnd.random()*6.28; q = rnd.uniform(.55, .95); d = V((math.cos(a), math.sin(a), -.2)); p = c+V((d.x*R*q, d.y*R*q, -R*h*math.sqrt(max(0, 1-q*q))*.95))
            if dedans(p, k, .8): continue
            for j in range(rnd.randint(4, 8)): pastille(p+V((rnd.uniform(-.75, .75)*r*(1-j*.09), rnd.uniform(-.75, .75)*r*(1-j*.09), -j*r*.72)), (d+V((0, 0, .1))+V((rnd.uniform(-.4, .4), rnd.uniform(-.4, .4), 0))).normalized(), r*(1-.07*j), d, ton(p, d)+.03*j)
    return noy, libre("pastilles", som, fac, mat, tei, nor)
def etoffe(amas, rnd, n=(4, 6), k=(.42, .62)):
    """Ajoute des bosses secondaires autour de chaque masse."""
    r = list(amas)
    for c, R, h in amas:
        m = rnd.randint(*n); ph = rnd.random()*6
        for i in range(m): a = ph+i*6.283/m; z = rnd.uniform(-.15, .75); s = math.sqrt(1-z*z); r.append((tuple(V(c)+V((s*math.cos(a), s*math.sin(a), z*h))*R*.80), R*rnd.uniform(*k), min(.95, h*1.12)))
    return r
