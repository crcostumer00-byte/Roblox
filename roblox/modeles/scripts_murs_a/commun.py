"""Outils partages par les scripts de murs 1 a 7 (au dessus de atelier.py)."""
import sys, os, math, random, tempfile, time
ICI = os.path.dirname(os.path.abspath(__file__)); MODELES = os.path.dirname(ICI)
sys.path.insert(0, MODELES); os.chdir(MODELES)
import bpy, bmesh
import atelier as A
from mathutils import Vector, Matrix, noise
from mathutils.geometry import tessellate_polygon
from PIL import Image, ImageDraw, ImageFont
rgb = A.rgb
POLICE = os.path.join(bpy.utils.resource_path('LOCAL'), "datafiles/fonts/Noto Sans CJK Regular.woff2")

# ---------------------------------------------------------------- dessin 2D projete sur le modele
class Toile:
    """Toile transparente en studs (x, z) ; .sur(N, c) la projette de face sur la matiere."""
    def __init__(s, x0, x1, z0, z1, ppu=56):
        s.b = (x0, x1, z0, z1); s.k = ppu*2; s.im = Image.new("RGBA", (int((x1-x0)*s.k), int((z1-z0)*s.k)), (0, 0, 0, 0)); s.d = ImageDraw.Draw(s.im); s.img = None
    def p(s, pts): return [((x-s.b[0])*s.k, (s.b[3]-z)*s.k) for x, z in pts]
    def c(s, c, a=1): return tuple(int(v*255) for v in c[:3]) + (int(a*255),)
    def poly(s, pts, c, bord=None, l=.06):
        s.d.polygon(s.p(pts), fill=s.c(c))
        if bord: s.ligne(list(pts)+[pts[0]], bord, l)
    def ligne(s, pts, c, l=.06, l2=None):
        """Trait au pinceau : largeur l -> l2, bouts ronds."""
        q = s.p(pts); n = len(q)
        if l2 is None:
            s.d.line(q, fill=s.c(c), width=max(1, int(l*s.k)), joint="curve")
            for x, y in (q[0], q[-1]): r = l*s.k/2; s.d.ellipse((x-r, y-r, x+r, y+r), fill=s.c(c))
            return
        for i in range(n-1):
            m = max(2, int(math.dist(q[i], q[i+1])/3))
            for j in range(m+1):
                t = (i+j/m)/(n-1); r = (l+(l2-l)*t)*s.k/2; x = q[i][0]+(q[i+1][0]-q[i][0])*j/m; y = q[i][1]+(q[i+1][1]-q[i][1])*j/m
                s.d.ellipse((x-r, y-r, x+r, y+r), fill=s.c(c))
    def rond(s, x, z, r, c, rz=None, bord=None, l=.06):
        rz = rz or r; pts = [(x+r*math.cos(a*math.pi/32), z+rz*math.sin(a*math.pi/32)) for a in range(64)]
        if c: s.poly(pts, c)
        if bord: s.ligne(pts+[pts[0]], bord, l)
    def texte(s, x, z, t, h, c, rot=0, gras=.05):
        f = ImageFont.truetype(POLICE, int(h*s.k)); w = f.getbbox(t, stroke_width=int(gras*h*s.k)); m = int(max(w[2]-w[0], w[3]-w[1])*1.5)+8
        im = Image.new("RGBA", (m, m), (0,0,0,0)); ImageDraw.Draw(im).text((m/2, m/2), t, font=f, fill=s.c(c), anchor="mm", stroke_width=int(gras*h*s.k), stroke_fill=s.c(c))
        im = im.rotate(rot, Image.BICUBIC); px, py = s.p([(x, z)])[0]; s.im.alpha_composite(im, (max(0, int(px-m/2)), max(0, int(py-m/2))))
    def image(s):
        if not s.img:
            f = tempfile.mktemp(".png"); s.im.resize((s.im.width//2, s.im.height//2), Image.LANCZOS).save(f)
            s.img = bpy.data.images.load(f); s.img.pack(); os.remove(f)
        return s.img
    def sur(s, N, c, dos=True, avant=True):
        x0, x1, z0, z1 = s.b
        v = N.n("VectorMath", 0, {0: N.pos(), 1: (-x0, 0, -z0)}, operation="ADD")
        v = N.n("VectorMath", 0, {0: v, 1: (1/(x1-x0), 1, 1/(z1-z0))}, operation="MULTIPLY")
        sp = N.n("SeparateXYZ", None, {0: v}); co = N.n("CombineXYZ", 0, {0: sp.outputs[0], 1: sp.outputs[2]})
        t = N.n("TexImage", None, {0: co}, image=s.image(), extension="CLIP")
        f = t.outputs[1]
        ny = N.n("SeparateXYZ", 1, {0: N.n("NewGeometry", "Normal")})
        if not dos: f = N.math("MULTIPLY", f, N.seuil(N.math("MULTIPLY", ny, -1), .2, .05))
        if not avant: f = N.math("MULTIPLY", f, N.seuil(ny, .2, .05))
        return N.mel(f, c, t.outputs[0])

def facettes(N, c, ton, ech=1.7, s=.52, graine=0):
    """Donne un 2e ton a une partie des facettes (selon leur orientation, sans lumiere fixe) : relief des debris qui tournent."""
    v = N.n("VectorMath", 0, {0: N.n("NewGeometry", "Normal"), 1: (graine*3.1, graine*5.7, graine)}, operation="ADD")
    return N.mel(N.seuil(N.n("TexNoise", 0, {"Vector": v, "Scale": ech, "Detail": 0}), s, .01), c, ton)
def veines(ton, etire, ech=1.4, l=.010, detail=2):
    """Fil du bois dessine a l'encre ; etire = petit nombre sur l'axe de la planche."""
    def f(N, c):
        b = N.bruit(ech, detail, etire); d = N.math("ABSOLUTE", N.math("SUBTRACT", b, .5)); d2 = N.math("ABSOLUTE", N.math("SUBTRACT", b, .61))
        return N.mel(N.math("SUBTRACT", 1, N.seuil(N.math("MINIMUM", d, d2), l, l*.4)), c, ton)
    return f

def M(nom, couleur, **k):
    """A.matiere avec les reglages de la version 2 du style : encre chaude, aretes usees, lumiere ocre renvoyee par le sol."""
    k.setdefault("encre", A.ENCRE_CHAUDE); k.setdefault("usure", .4 if k.get("ombrage", True) else .3)
    if k.pop("sol", True) and k.get("ombrage", True): k.setdefault("bas", A.assombrir(couleur, .72, (1.12, .86, .86))); k.setdefault("hauteur", (0, 5))
    return A.matiere(nom, couleur, **k)

# ---------------------------------------------------------------- formes
def lisser(o, angle=40):
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(angle)); return o
def boite1(*a, **k):
    """Boite a biseau simple (economie de triangles pour les debris)."""
    o = A.boite(*a, **k)
    for m in o.modifiers: m.segments = 1
    return o
def appliquer(o):
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.object.convert(target="MESH"); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); return o
def bruiter(o, amp=.05, ech=1.0, graine=0, axes=(1,1,1)):
    appliquer(o)
    for v in o.data.vertices:
        d = noise.noise_vector(v.co*ech+Vector((graine*7.3, graine*3.1, graine))); v.co += Vector(a*b for a, b in zip(d, axes))*amp
    o.data.update(); return o
def deformer(o, f):
    appliquer(o)
    for v in o.data.vertices: v.co = Vector(f(v.co))
    o.data.update(); return o
def plaque(nom, contour, trous, ep, mat, y=0, pli=None):
    """Polygone (x, z) avec trous, epaissi en Y ; pli(x, z) -> decalage y."""
    boucles = [contour]+list(trous); pts = [p for b in boucles for p in b]; n = len(pts); f = pli or (lambda x, z: 0)
    tri = tessellate_polygon([[Vector((x, z, 0)) for x, z in b] for b in boucles])
    v = [(x, y-ep/2+f(x, z), z) for x, z in pts]+[(x, y+ep/2+f(x, z), z) for x, z in pts]
    fc = [tuple(t) for t in tri]+[tuple(i+n for i in reversed(t)) for t in tri]; k = 0
    for b in boucles:
        m = len(b); fc += [(k+i, k+(i+1) % m, n+k+(i+1) % m, n+k+i) for i in range(m)]; k += m
    return A.maillage(nom, v, fc, mat)
def feuille(nom, f, nu, nv, ep, mat, garde=None):
    """Surface f(u, v) en (0..1)^2 -> point 3D, epaissie : papier, lambeaux, carton souple."""
    v = [f(i/nu, j/nv) for j in range(nv+1) for i in range(nu+1)]
    fc = [(j*(nu+1)+i, j*(nu+1)+i+1, (j+1)*(nu+1)+i+1, (j+1)*(nu+1)+i) for j in range(nv) for i in range(nu) if not garde or garde(i, j)]
    o = A.maillage(nom, v, fc, mat); m = o.modifiers.new("s", "SOLIDIFY"); m.thickness = ep; m.offset = 0; m.use_even_offset = False
    return appliquer(o)
def cordon(nom, pts, r, mat, cotes=6):
    """Tuyau econome : une couronne par point, sans subdivision (cordes, liens)."""
    P = [Vector(p) for p in pts]; v = []; n = len(P); prec = None; rr = r if hasattr(r, "__len__") else [r]*n
    for i, p in enumerate(P):
        t = (P[min(n-1, i+1)]-P[max(0, i-1)]).normalized(); a = prec if prec else (Vector((0, 0, 1)) if abs(t.z) < .9 else Vector((1, 0, 0)))
        a = (a-t*a.dot(t)).normalized(); prec = a; b = t.cross(a); v += [p+(a*math.cos(2*math.pi*k/cotes)+b*math.sin(2*math.pi*k/cotes))*rr[i] for k in range(cotes)]
    f = [(i*cotes+k, i*cotes+(k+1) % cotes, (i+1)*cotes+(k+1) % cotes, (i+1)*cotes+k) for i in range(n-1) for k in range(cotes)]+[tuple(range(cotes)), tuple(range(len(v)-cotes, len(v)))]
    return lisser(A.maillage(nom, v, f, mat), 60)
def tour(nom, prof, mat, cotes=16, centre=(0,0,0), phase=0):
    """Solide de revolution : prof = [(rayon, z), ...] ferme aux deux bouts."""
    n = cotes; v = [(r*math.cos(2*math.pi*(i+phase)/n), r*math.sin(2*math.pi*(i+phase)/n), z) for r, z in prof for i in range(n)]
    fc = [(j*n+i, j*n+(i+1) % n, (j+1)*n+(i+1) % n, (j+1)*n+i) for j in range(len(prof)-1) for i in range(n)]
    fc += [tuple(range(n)), tuple(range(len(v)-n, len(v)))]
    o = A.maillage(nom, v, fc, mat); o.location = centre; return appliquer(o)
def dechire(pts, amp=.12, pas=.35, r=random):
    """Bord dechire : ajoute des dents irregulieres le long d'une ligne fermee."""
    s = []
    for (x0, z0), (x1, z1) in zip(pts, pts[1:]+pts[:1]):
        L = math.hypot(x1-x0, z1-z0); m = max(1, round(L/pas))
        for i in range(m):
            t = (i+(r.uniform(-.25, .25) if i else 0))/m; a = r.uniform(-amp, amp) if i else 0
            s.append((x0+(x1-x0)*t-(z1-z0)/L*a, z0+(z1-z0)*t+(x1-x0)/L*a))
    return s

# ---------------------------------------------------------------- chaine complete
def _boite(objs):
    dg = bpy.context.evaluated_depsgraph_get(); lo, hi = Vector((1e9,)*3), Vector((-1e9,)*3)
    for o in objs:
        e = o.evaluated_get(dg)
        for c in e.bound_box:
            p = o.matrix_world @ Vector(c); lo = Vector(map(min, lo, p)); hi = Vector(map(max, hi, p))
    return lo, hi
def terminer(idm, mur, debris, contour=.11, lisse=35, azimut=22, dos=False, contour_debris=.06):
    """mur() et debris[i]() renvoient des listes de pieces. Cuit, controle, rend et exporte."""
    bpy.context.scene.cycles.samples = 10   # suffisant pour des aplats, cuisson plus rapide
    t0 = time.time(); seul = os.environ.get("SEUL", ""); tout = []; murs = []
    if seul != "debris":
        murs = A.finaliser("Mur_"+idm, mur(), contour=contour, lisse=lisse); tout += murs
        lo, hi = _boite(murs[:1]); print("  boite mur", [round(x, 2) for x in lo], [round(x, 2) for x in hi], round(time.time()-t0), "s")
        for o in murs: o.hide_render = True
    ds = []
    if seul != "mur":
        for i, d in enumerate(debris, 1):
            p = d(); bpy.context.view_layer.update(); lo, hi = _boite(p)
            r = A.finaliser(f"Debris_{idm}_{i}", p, contour=contour_debris, texture=256, origine=tuple((lo+hi)/2), integre=True, lisse=lisse)[0]
            r.hide_render = True; ds.append(r); n = A.triangles(r); assert 50 <= n <= 500, f"{r.name}: {n} tris"
        x = -sum(o.dimensions.x+.9 for o in ds)/2
        for o in ds: x += o.dimensions.x/2+.45; o.location = (x, -10, 0); x += o.dimensions.x/2+.45
        larg = x*2
    print("  cuisson", round(time.time()-t0), "s")
    if ds:
        for o in ds: o.hide_render = False; o.location.z = 2.1
        A.rendu(f"rendus/murs/{idm}_debris.png", cible=(0, -10, 1.9), distance=max(15, larg*1.22), azimut=8, hauteur=14, perso=False)
        for o in ds: o.location.z = 0; o.hide_render = True
    if murs:
        for o in murs: o.hide_render = False
        A.rendu(f"rendus/murs/{idm}.png", cible=(.8, 0, 6), distance=29, azimut=azimut, hauteur=9, perso=(11.5, -2, 0))
        if dos: A.rendu(f"/tmp/claude-0/-home-claude/f7f3da40-264d-5f35-a6d9-d792524a7fb5/scratchpad/mursa/{idm}_dos.png", cible=(0, 0, 6), distance=27, azimut=200, hauteur=15, perso=False)
    if not seul:
        for o in ds: o.hide_render = False
        A.exporter(tout+ds, f"sortie/murs/{idm}.glb")
    print("  total", round(time.time()-t0), "s")
