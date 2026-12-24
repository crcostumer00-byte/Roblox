"""Sculpture : transforme des formes simples (boules, blocs, tubes) en vrais modèles lisses.
1. les formes d'une même couleur sont fondues ensemble (champ de distance, puis maillage) ;
2. Blender allège le maillage ; 3. ombres douces, dégradés et touches de pinceau sont peints sur les sommets.
Résultat : une liste de pièces (nom, matière, couleur, sommets, faces, teintes). La couleur d'un sommet dans le jeu est
couleur de la pièce x teinte : même sans les teintes, le modèle garde ses bonnes couleurs."""
import numpy as np, bpy, bmesh, math
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from skimage.measure import marching_cubes

OMBRE = np.array([0.66, 0.56, 0.82])  # teinte des ombres : violet doux du couchant
NEUTRE = np.array([0.62, 0.58, 0.68])  # ombres des gants : leurs matières restent reconnaissables
CHAUD = np.array([0.84, 0.56, 0.58])  # ombres de la peau et des couleurs vives


class Forme:
    def __init__(s, f, taille, cf, couleur, mat="SmoothPlastic", nom="", fondu=None, vif=.38, oeil=False):
        s.f, s.t, s.c, s.mat, s.nom, s.fondu, s.vif, s.oeil = f, np.array(taille, float), tuple(round(float(x), 3) for x in couleur), mat, nom, fondu, vif, oeil
        s.o, s.R = np.array(cf[:3], float), np.array(cf[3:12], float).reshape(3, 3)
        d = np.abs(s.R) @ (s.t / 2)
        s.bas, s.haut, s.mince = s.o - d, s.o + d, s.t.min()

    def dist(s, P):
        q = (P - s.o) @ s.R
        r = s.t / 2
        if s.f == "Sphere":
            k0 = np.linalg.norm(q / r, axis=-1)
            k1 = np.linalg.norm(q / (r * r), axis=-1)
            return np.where(k1 > 1e-9, k0 * (k0 - 1) / np.maximum(k1, 1e-9), -r.min())
        if s.f == "Cylinder":  # axe x
            a = np.stack([np.abs(q[..., 0]) - r[0], np.hypot(q[..., 1], q[..., 2]) - r[1]], -1)
            e = min(r) * .25
            return np.linalg.norm(np.maximum(a + e, 0), axis=-1) + np.minimum(a.max(-1) + e, 0) - e
        e = r.min() * s.vif  # bloc aux arêtes adoucies
        a = np.abs(q) - r + e
        return np.linalg.norm(np.maximum(a, 0), axis=-1) + np.minimum(a.max(-1), 0) - e


def union(formes, P):
    d = None
    for f in formes:
        e = f.dist(P)
        if d is None:
            d, m = e, f.mince
            continue
        k = f.fondu if f.fondu is not None else min(f.mince, m) * .42
        m = max(m, f.mince)
        h = np.maximum(k - np.abs(d - e), 0) / k if k > 0 else 0
        d = np.minimum(d, e) - h * h * k * .25
    return d


def amas(formes):
    """Regroupe les formes qui se touchent."""
    reste, r = list(formes), []
    while reste:
        g = [reste.pop(0)]
        i = 0
        while i < len(g):
            for f in reste[:]:
                if np.all(f.bas < g[i].haut) and np.all(f.haut > g[i].bas):
                    g.append(f); reste.remove(f)
            i += 1
        r.append(sorted(g, key=lambda f: -f.t.prod()))
    return r


def boule(f, fin):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=fin, radius=1)
    v = np.array([x.co for x in bm.verts]); t = np.array([[x.index for x in g.verts] for g in bm.faces])
    bm.free()
    return (v * (f.t / 2)) @ f.R.T + f.o, t


def mailler(g, bruit=None, fin=False):
    if len(g) == 1 and g[0].f == "Sphere" and not bruit:
        return boule(g[0], 2 if g[0].t.max() < .75 else 3)
    bas, haut = np.min([f.bas for f in g], 0), np.max([f.haut for f in g], 0)
    pas = float(np.clip(min(f.mince for f in g) / (4 if not fin else 5), .03 if not fin else .012, .09 if not fin else .04))
    pas = max(pas, float(((haut - bas + .3).prod() / 2.2e6) ** (1 / 3)))
    bas, haut = bas - pas * 3, haut + pas * 3
    axes = [np.arange(bas[i], haut[i] + pas, pas) for i in range(3)]
    G = np.stack(np.meshgrid(*axes, indexing="ij"), -1).astype(np.float32)
    v, t, _, _ = marching_cubes(union(g, G) + (bruit(G) if bruit else 0), 0, spacing=(pas,) * 3)
    return v + bas, t


def alleger(v, t, but, lisse=3):
    if len(t) <= but:
        return v, t
    m = bpy.data.meshes.new("m"); m.from_pydata(v.tolist(), [], t.tolist())
    o = bpy.data.objects.new("m", m); bpy.context.scene.collection.objects.link(o)
    s = o.modifiers.new("s", "SMOOTH"); s.factor, s.iterations = .5, lisse
    d = o.modifiers.new("d", "DECIMATE"); d.ratio = but / len(t)
    r = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    r.calc_loop_triangles()
    V = np.array([x.co for x in r.vertices]); T = np.array([x.vertices for x in r.loop_triangles])
    bpy.data.objects.remove(o); bpy.data.meshes.remove(m)
    return V, T


def normales(v, t):
    n = np.zeros_like(v); f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
    for i in range(3): np.add.at(n, t[:, i], f)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)


def aire(v, t):
    return np.linalg.norm(np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]), axis=1).sum() / 2


def rayons(n=26):
    i = np.arange(n) + .5; p = np.arccos(1 - i / n); a = math.pi * (1 + 5 ** .5) * i
    return np.stack([np.cos(a) * np.sin(p), np.sin(a) * np.sin(p), np.cos(p)], 1)


def rattacher(formes):
    """Une pièce posée tout près du corps sans le toucher est poussée jusqu'à lui (pas de défense qui flotte)."""
    for g in amas(formes) if len(formes) > 1 else []:
        autres = [f for f in formes if f not in g]
        if not autres:
            continue
        P = np.vstack([boule(f, 2)[0] for f in g])
        d = union(autres, P); i = int(d.argmin())
        if .0 < d[i] < .7:
            e = .02; G = np.array([union(autres, P[i] + e * v) - union(autres, P[i] - e * v) for v in np.eye(3)]).ravel()
            for f in g:
                m = -G / max(np.linalg.norm(G), 1e-9) * (d[i] + .06)
                f.o, f.bas, f.haut = f.o + m, f.bas + m, f.haut + m


def sculpter(formes, budget=2600, sol=True, portee=None, bruit=None, membres=False, marge=.06, voile=OMBRE):
    """membres : pièces articulées, on garde ce qui est caché dans le membre voisin. bruit(g) : relief ajouté à un groupe."""
    if not membres:
        rattacher(formes)
    groupes = {}
    for f in formes:
        groupes.setdefault((f.nom, f.mat, f.c), []).append(f)
    blocs = []
    for cle, fs in groupes.items():
        for g in amas(fs):
            blocs.append([cle, g, *mailler(g, bruit and bruit(g), membres)])
    # ce qui est caché dans une autre couleur disparaît
    for i, b in enumerate(blocs):
        v, t = b[2], b[3]
        cache = np.zeros(len(v), bool)
        lo, hi = v.min(0), v.max(0)
        for j, a in enumerate(blocs):
            if i != j and not (membres and a[0][0][:4] != b[0][0][:4]):
                pres = [f for f in a[1] if np.all(f.bas < hi) and np.all(f.haut > lo)]
                if pres:
                    cache |= union(pres, v) < -marge
        b[3] = t[~cache[t].all(1)]
    blocs = [b for b in blocs if len(b[3])]
    S = [aire(b[2], b[3]) ** .75 for b in blocs]
    for b, s in zip(blocs, S):
        b[2], b[3] = alleger(b[2], b[3], max(28 if s < .3 else 60, int(budget * s / sum(S))), 1 if membres else 3)
    tous_v, tous_t = [], []
    for b in blocs:
        tous_t += (b[3] + len(tous_v)).tolist(); tous_v += b[2].tolist()
    bas, haut = min(v[1] for v in tous_v), max(v[1] for v in tous_v)
    if sol:
        k = len(tous_v); g = 60
        tous_v += [[-g, bas - .02, -g], [g, bas - .02, -g], [g, bas - .02, g], [-g, bas - .02, g]]; tous_t += [[k, k + 2, k + 1], [k, k + 3, k + 2]]
    arbre = BVHTree.FromPolygons(tous_v, tous_t)
    R = rayons(); portee = portee or (haut - bas) * .42
    r = {}
    for cle, g, v, t in blocs:
        u = np.unique(t); nv = np.zeros(len(v), int); nv[u] = np.arange(len(u)); v, t = v[u], nv[t]
        t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]
        nom, mat, c = cle
        base, n = np.array(c), normales(v, t)
        if mat == "Neon":
            coul = np.tile(base, (len(v), 1))
        else:
            ao = np.empty(len(v))
            for i, (p, m) in enumerate(zip(v, n)):
                a = np.array([1, 0, 0]) if abs(m[0]) < .9 else np.array([0, 1, 0])
                x = np.cross(m, a); x /= max(np.linalg.norm(x), 1e-9); y = np.cross(m, x)
                D = R @ np.stack([x, y, m]); q = Vector(p + m * .03); s = 0
                for d in D:
                    h = arbre.ray_cast(q, Vector(d), portee)[3]
                    s += 1 if h is None else min(1, h / portee)
                ao[i] = s / len(D)
            ao = np.clip((ao - .25) / .7, 0, 1) ** .85
            h = (v[:, 1] - bas) / max(haut - bas, .1)
            lum = np.clip(.5 + .5 * n[:, 1], 0, 1)
            ombre = 1 - (1 - (CHAUD if base[0] > .85 and base[0] - base[2] > .3 else NEUTRE if membres else voile)) * ((1 - ao) * .85 + (1 - lum) * .22 + (1 - h) * .16)[:, None]
            coul = base * np.clip(ombre, 0, 1)
            clair = np.clip(lum * ao - .62, 0, 1)[:, None] * .55
            coul += (np.array([1, .95, .8]) - coul) * clair * (.35 + .3 * base.max())
            touche = np.sin(v @ np.array([5.1, 3.3, 4.2])) * np.sin(v @ np.array([-3.7, 6.1, 2.9]) + 1.3)  # coups de pinceau
            coul *= 1 + .035 * touche[:, None]
            if g[0].oeil:  # œil : reflet coloré en bas
                m = (v[:, 1] - v[:, 1].min()) / max(np.ptp(v[:, 1]), .01)
                coul = base + (np.array([.42, .3, .62]) - base) * np.clip(.62 - m, 0, 1)[:, None] * 1.1
        V, T, C = r.get(cle, (np.zeros((0, 3)), np.zeros((0, 3), int), np.zeros((0, 3))))
        r[cle] = (np.vstack([V, v]), np.vstack([T, t + len(V)]), np.vstack([C, np.clip(coul, 0, 1)]))
    pieces = []
    for (nom, mat, c), (v, t, coul) in r.items():
        p = np.maximum(np.quantile(coul, .97, axis=0), 1e-3) if mat != "Neon" else np.array(c)
        pieces.append((nom, mat, np.clip(p, 0, 1), v, t, np.clip(coul / p, 0, 1)))
    return pieces
