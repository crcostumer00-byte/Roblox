"""Aides communes aux murs 8 a 14 (glace, brique, beton, acier, obsidienne, cristal, or).
SEUL=mur ou SEUL=debris : ne fait qu'une moitie (essais, pas d'export)."""
import sys, os, math, random
ICI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(ICI))
import atelier as A
import bpy, bmesh
from mathutils import Vector, Matrix, Euler
SEUL = os.environ.get("SEUL", "")
R = random.Random(7)
def u(a, b): return R.uniform(a, b)

def M(nom, couleur, **k):
    k.setdefault("encre", A.ENCRE_CHAUDE); return A.matiere(nom, couleur, **k)
# ------------------------------------------------------------ tons par facette
def tonner(o, hasard=.35, lum=.38, base=.5):
    """Donne a chaque face un ton 0..1 (lumiere + hasard), lu par le motif facettes()."""
    me = o.data; a = me.attributes.get("ton") or me.attributes.new("ton", "FLOAT", "FACE")
    for p in me.polygons:
        a.data[p.index].value = base + lum*p.normal.dot(A.LUMIERE) + u(-hasard, hasard)
    return o
def ton(N): return N.n("Attribute", 2, attribute_name="ton")
def facettes(sombre, moyen, clair, s1=.35, s2=.72, suite=None):
    def f(N, c):
        t = ton(N); r = N.mel(N.seuil(t, s1, .001), sombre, moyen); r = N.mel(N.seuil(t, s2, .001), r, clair)
        return suite(N, r) if suite else r
    return f
def et(N, a, b): return N.math("MULTIPLY", a, b)
def non(N, a): return N.math("SUBTRACT", 1.0, a)
def reflets(N, c, coul, pas=3.4, large=.16, masque=.5, sens=(.75, .3, .62), ech=.35):
    """Bandes obliques nettes, comme un reflet de vitre dessine au feutre."""
    t = N.n("VectorMath", "Value", {0: N.pos(), 1: tuple(x/pas for x in sens)}, operation="DOT_PRODUCT")
    fr = N.math("FRACT", N.math("ADD", t, 100.0))
    b1 = non(N, N.seuil(N.math("ABSOLUTE", N.math("SUBTRACT", fr, .4)), large/2, .008))
    b2 = non(N, N.seuil(N.math("ABSOLUTE", N.math("SUBTRACT", fr, .4+large*1.0)), large/7, .008))
    return N.mel(et(N, N.math("MAXIMUM", b1, b2), N.seuil(N.bruit(ech, 1), masque, .01)), c, coul)
def fissures(N, c, coul, ech=.35, larg=.02, masque=.5, tord=.6, ech_m=.3):
    """Reseau de fissures dessinees (voronoi deforme), seulement par endroits."""
    b = N.n("TexNoise", 1, {"Vector": N.pos(), "Scale": .9, "Detail": 3.0})
    v = N.n("VectorMath", 0, {0: N.n("VectorMath", 0, {0: b, 1: (tord*2,)*3}, operation="MULTIPLY"), 1: N.pos()}, operation="ADD")
    d = N.n("TexVoronoi", "Distance", {"Vector": v, "Scale": ech}, feature="DISTANCE_TO_EDGE")
    return N.mel(et(N, non(N, N.seuil(d, larg, larg*.3)), N.seuil(N.bruit(ech_m, 1), masque, .02)), c, coul)
def coulures(N, c, coul, seuil=.6, ech=1.3, long=.1):
    return N.mel(N.seuil(N.bruit(ech, 2, (1, 1, long)), seuil, .012), c, coul)
def mouchete(N, c, coul, ech=2.2, r=.16, dens=.55):
    d = N.n("TexVoronoi", "Distance", {"Vector": N.pos(), "Scale": ech})
    return N.mel(et(N, non(N, N.seuil(d, r, .03)), N.seuil(N.bruit(.8, 1), dens, .02)), c, coul)

# ------------------------------------------------------------ formes
def coque(nom, points, mat, biseau=0, plat=4, tons=None):
    """Enveloppe convexe d'un nuage de points : roches, eclats, cristaux."""
    me = bpy.data.meshes.new(nom); b = bmesh.new()
    for p in points: b.verts.new(p)
    r = bmesh.ops.convex_hull(b, input=b.verts)
    bmesh.ops.delete(b, geom=[g for g in set(r["geom_interior"]+r["geom_unused"]) if isinstance(g, bmesh.types.BMVert)], context="VERTS")
    bmesh.ops.dissolve_limit(b, angle_limit=math.radians(plat), verts=b.verts, edges=b.edges)
    bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(me); b.free()
    o = bpy.data.objects.new(nom, me); bpy.context.collection.objects.link(o)
    A._pose(o, nom, mat, biseau, 1)
    if tons is not None: tonner(o, **tons)
    return o
def roche(nom, centre, taille, mat, n=14, biseau=0, tons=None, plat=4):
    pts = []
    for i in range(n):   # points sur une sphere, un peu irreguliers
        z = 1-2*(i+.5)/n; a = i*2.39996+u(-.35, .35); r = math.sqrt(1-z*z); k = u(.8, 1.12)
        pts.append([c+t/2*k*q for c, t, q in zip(centre, taille, (r*math.cos(a), r*math.sin(a), z))])
    return coque(nom, pts, mat, biseau, plat, tons)
def pointe(nom, base, vers, long, rayon, mat, cotes=6, effile=.8, tete=.28, plat_y=1, biseau=0, tons=None, talon=False, tour=None):
    """Cristal : prisme effile a pointe decentree, partant de base dans la direction vers. talon = pointu aussi derriere."""
    d = Vector(vers).normalized(); q = d.to_track_quat("Z", "Y").to_matrix(); b = Vector(base); tour = u(0, 1) if tour is None else tour
    an = [(i+tour+u(-.16, .16))*math.tau/cotes for i in range(cotes)]; dec = Vector((u(-.35, .35), u(-.35, .35), 0))*rayon
    pts = [Vector((math.cos(a), math.sin(a), 0))*rayon*effile for a in an]
    pts += [Vector((math.cos(a), math.sin(a), 0))*rayon + Vector((0, 0, long*(1-tete)+u(-.10, .10)*long*tete)) for a in an]
    pts.append(dec+Vector((0, 0, long)))
    if talon: pts.append(Vector((0, 0, -rayon*u(.5, 1.1))))
    pts = [b+Vector((v.x, v.y*plat_y, v.z)) for v in (q @ p for p in pts)]
    return coque(nom, pts, mat, biseau, 1, tons)
def pave(nom, centre, taille, mat, rot=(0, 0, 0), jeu=.05, biseau=.07, haut=1, haut_y=None, tons=None, seg=1):
    """Boite aux coins irreguliers ; haut < 1 : dessus plus petit (lingot)."""
    hy = haut if haut_y is None else haut_y; e = Euler([math.radians(a) for a in rot]).to_matrix(); pts = []
    for z in (-1, 1):
        for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            kx, ky = (haut, hy) if z > 0 else (1, 1)
            v = Vector((x*taille[0]/2*kx, y*taille[1]/2*ky, z*taille[2]/2)) + Vector((u(-jeu, jeu), u(-jeu, jeu), u(-jeu, jeu)))
            pts.append(Vector(centre)+e @ v)
    o = A.maillage(nom, pts, [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], mat, 0)
    if biseau: m = o.modifiers.new("b", "BEVEL"); m.width = biseau; m.segments = seg; m.limit_method = "ANGLE"
    if tons is not None: tonner(o, **tons)
    return o
def dome(nom, centre, rayon, mat, h=.55, cotes=8, dos=False):
    """Tete de rivet tournee vers -Y (ou +Y si dos), sans fond."""
    x, y, z = centre; s = 1 if dos else -1; v = []
    for k, (r, p) in enumerate(((1, -.2), (.95, h*.5), (.55, h))):
        v += [(x+math.cos(i*math.tau/cotes)*rayon*r, y+s*p*rayon, z+math.sin(i*math.tau/cotes)*rayon*r) for i in range(cotes)]
    f = [(k*cotes+i, k*cotes+(i+1) % cotes, (k+1)*cotes+(i+1) % cotes, (k+1)*cotes+i) for k in range(2) for i in range(cotes)]
    f = [q if not dos else q[::-1] for q in f]
    top = tuple(range(2*cotes, 3*cotes)); f.append(top if not dos else top[::-1])
    me = bpy.data.meshes.new(nom); me.from_pydata(v, [], f); me.update()
    o = bpy.data.objects.new(nom, me); bpy.context.collection.objects.link(o); return A._pose(o, nom, mat, 0)
def dalle(nom, nx, nz, l, h, ep, relief, mat, bord=.35, jeu=.3, tons=None):
    """Bloc a facettes : grille irreguliere devant et derriere."""
    v, f = [], []; bx = {}
    for c in (0, 1):
        for j in range(nz+1):
            for i in range(nx+1):
                x, z = (i/nx-.5)*l, j/nz*h; bi, bj = i in (0, nx), j in (0, nz)
                if c == 0:
                    dx = -math.copysign(u(0, bord), x) if bi else u(-jeu, jeu)*l/nx; dz = 0 if j == 0 else (u(-bord, 0) if j == nz else u(-jeu, jeu)*h/nz); bx[i, j] = (x+dx, z+dz)
                y = ep/2 + (0 if bi or bj else u(0, relief)); v.append((bx[i, j][0], -y if c == 0 else y, bx[i, j][1]))
    n = (nx+1)*(nz+1)
    for j in range(nz):
        for i in range(nx):
            a, b, d, e = j*(nx+1)+i, j*(nx+1)+i+1, (j+1)*(nx+1)+i+1, (j+1)*(nx+1)+i
            for t in (((a, b, d), (a, d, e)) if R.random() < .5 else ((a, b, e), (b, d, e))): f += [t, tuple(n+k for k in reversed(t))]
    bords = [i for i in range(nx+1)] + [j*(nx+1)+nx for j in range(1, nz+1)] + [nz*(nx+1)+i for i in range(nx-1, -1, -1)] + [j*(nx+1) for j in range(nz-1, 0, -1)]
    for a, b in zip(bords, bords[1:]+bords[:1]): f.append((b, a, n+a, n+b))
    o = A.maillage(nom, v, f, mat, 0)
    if tons is not None: tonner(o, **tons)
    return o
def cellules(graines, poly):
    """Decoupe de Voronoi d'un polygone convexe (2D)."""
    r = []
    for i, g in enumerate(graines):
        p = list(poly)
        for j, k in enumerate(graines):
            if i == j: continue
            m = ((g[0]+k[0])/2, (g[1]+k[1])/2); d = (k[0]-g[0], k[1]-g[1]); s = lambda q: (q[0]-m[0])*d[0]+(q[1]-m[1])*d[1]; q = []
            for a, b in zip(p, p[1:]+p[:1]):
                sa, sb = s(a), s(b)
                if sa <= 0: q.append(a)
                if sa*sb < 0: t = sa/(sa-sb); q.append((a[0]+(b[0]-a[0])*t, a[1]+(b[1]-a[1])*t))
            p = q
            if not p: break
        r.append(p)
    return r
def prof(nom, points, ep, mat, biseau=.08, y=0, tons=None):
    """A.profil avec un biseau a un seul pan (leger)."""
    o = A.profil(nom, points, ep, mat, 0, y)
    if biseau: m = o.modifiers.new("b", "BEVEL"); m.width = biseau; m.segments = 1; m.limit_method = "ANGLE"
    return tonner(o, **tons) if tons is not None else o
def tore(nom, centre, R1, r, mat, n=20, m=6, a0=0, a1=360, plat=1):
    """Anneau (ou arc) dans le plan XZ."""
    plein = a1-a0 >= 360; k = n if plein else n+1; v, f = [], []
    for i in range(k):
        a = math.radians(a0+(a1-a0)*i/n)
        for j in range(m):
            b = math.tau*(j+.5)/m; q = R1+r*math.cos(b); v.append((centre[0]+q*math.cos(a), centre[1]+r*plat*math.sin(b), centre[2]+q*math.sin(a)))
    for i in range(n):
        i2 = (i+1) % k; f += [(i*m+j, i*m+(j+1) % m, i2*m+(j+1) % m, i2*m+j) for j in range(m)]
    if not plein: f += [tuple(range(m)), tuple(range(n*m, n*m+m))[::-1]]
    return A.maillage(nom, v, f, mat, 0)
def mousse(x, y, z, l, mat):
    """Touffe de mousse aplatie."""
    return roche("mousse", (x, y, z), (l, .55, l*.42), mat, n=11, plat=10)
def etoile(nom, centre, r1, r2, n, ep, mat, tour=0, biseau=0, pli=.0):
    pts = [(centre[0]+math.sin((i+tour)*math.pi/n)*(r1 if i % 2 == 0 else r2), centre[2]+math.cos((i+tour)*math.pi/n)*(r1 if i % 2 == 0 else r2)) for i in range(2*n)]
    return prof(nom, pts, ep, mat, biseau, centre[1])

# ------------------------------------------------------------ assemblage
def boite_de(objets):
    dg = bpy.context.evaluated_depsgraph_get(); mi, ma = [1e9]*3, [-1e9]*3
    for o in objets:
        e = o.evaluated_get(dg)
        for v in e.data.vertices:
            w = o.matrix_world @ v.co
            for k in range(3): mi[k] = min(mi[k], w[k]); ma[k] = max(ma[k], w[k])
    return mi, ma
def lancer(ident, mur, debris, contour=.1, angle_debris=20, azimut=22, lueur=None):
    """mur() -> liste d'objets ; debris = liste de fonctions -> liste d'objets."""
    tout, deb = [], []
    if SEUL != "mur":
        for i, f in enumerate(debris):
            obj = f(); bpy.context.view_layer.update(); mi, ma = boite_de(obj)
            r = A.finaliser(f"Debris_{ident}_{i+1}", obj, contour=.06, texture=256, origine=[(a+b)/2 for a, b in zip(mi, ma)], integre=True)
            assert A.triangles(r[0]) <= 500, "debris trop lourd"
            d = r[0]; d.location = ((i-2)*4.4, -10, d.dimensions.z/2); deb += r
    if SEUL != "debris":
        m = A.finaliser(f"Mur_{ident}", mur(), contour=contour); tout += m
        if lueur: tout += A.finaliser_lueur(f"Mur_{ident}", *lueur())
        for d in deb: d.hide_render = True
        A.rendu(f"rendus/murs/{ident}.png", cible=(0, 0, 5.6), distance=26, azimut=azimut, hauteur=7, focale=38, perso=(-6.5, -5.5, 0))
        for d in deb: d.hide_render = False
    if deb:
        for m in tout: m.hide_render = True
        A.rendu(f"rendus/murs/{ident}_debris.png", cible=(0, -10, 1.5), distance=22.5, azimut=0, hauteur=angle_debris, focale=36, taille=(1200, 480), perso=(-6.6, -5.5, 0))
        for m in tout: m.hide_render = False
    if not SEUL: A.exporter(tout+deb, f"sortie/murs/{ident}.glb")
