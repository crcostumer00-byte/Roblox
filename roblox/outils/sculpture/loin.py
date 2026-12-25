"""python3 loin.py [nom…] : version légère de chaque décor, montrée de loin (Maillages.poser). Écrit src/modeles/loin-<nom>.txt.
Lit les modèles déjà livrés : pas besoin de les resculpter. Une seule pièce pour tout le corps, une par lumière, sans les plots."""
import sys, os, glob, base64, struct, numpy as np, bpy
from mathutils.bvhtree import BVHTree
from mathutils import Vector
import format as F
ICI = os.path.dirname(os.path.abspath(__file__)); MODELES = os.path.join(ICI, "../../src/modeles")

def lire(chemin):
    """Même lecture que src/client/Maillages.luau : liste de (nom, matière, sommets, triangles, couleur par triangle). Les plots sont ignorés."""
    b = base64.b64decode(open(chemin).read()); o = 0
    def u(f):
        nonlocal o; r = struct.unpack_from("<" + f, b, o); o += struct.calcsize("<" + f); return r if len(r) > 1 else r[0]
    def octets(n):
        nonlocal o; r = np.frombuffer(b, "u1", n, o); o += n; return r
    def mot(): return octets(u("B")).tobytes().decode()
    def nombres(n):
        k = (n + 1) // 2; q = octets(k * 3).reshape(-1, 3).astype(int); x = q[:, 0] + q[:, 1] * 256 + q[:, 2] * 65536
        return np.stack([x % 4096, x // 4096], 1).ravel()[:n]
    r = []
    for _ in range(u("H")):
        nom, mat, c = mot(), mot(), octets(3) / 255; centre, taille = np.array(u("3f")), np.array(u("3f")); n, f = u("HH")
        palette = n == 0
        if palette:
            n, f = f, u("H")
            if n == 0:
                rr, h, ns, nt = u("ffHH"); octets(ns * 24); octets(nt * 3); nombres(f * 3); octets(f * 2); continue
            nb = u("H"); P = octets((nb % 32768) * 3).reshape(-1, 3) / 255
        v = (nombres(n * 3).reshape(-1, 3) / 4095 - .5) * taille + centre
        if not palette: S = octets(n * 3).reshape(-1, 3) / 255
        t = (octets(f * 6).view("<u2") if n > 4096 else nombres(f * 3)).reshape(-1, 3).astype(int)
        if palette: k = P[octets(f)] if nb >= 32768 else P[octets(f * 3).reshape(-1, 3)].mean(1)
        else: k = S[t].mean(1)
        r.append((nom, mat, v, t, k * c))
    return r

def remplir(v, t, grand, fin):
    """Coque pleine et fermée : le modèle rempli sur une grille, puis maillé. Un maillage fermé s'allège sans se déchirer."""
    from scipy import ndimage as nd; from skimage.measure import marching_cubes
    pas = grand / fin; bas = v.min(0) - pas * 3; forme = np.ceil((v.max(0) - bas) / pas).astype(int) + 4; G = np.zeros(forme, bool)
    A = v[t]; aire = np.linalg.norm(np.cross(A[:, 1] - A[:, 0], A[:, 2] - A[:, 0]), axis=1) / 2; n = np.ceil(aire / pas ** 2 * 9).astype(int) + 6; j = np.repeat(np.arange(len(t)), n)
    h = np.random.default_rng(1); x, y = np.sqrt(h.random(len(j))), h.random(len(j)); P = A[j, 0] * (1 - x)[:, None] + A[j, 1] * (x * (1 - y))[:, None] + A[j, 2] * (x * y)[:, None]
    i = np.vstack([v, P]); i = np.floor((i - bas) / pas).astype(int); G[i[:, 0], i[:, 1], i[:, 2]] = True
    dehors = nd.label(~nd.binary_dilation(G, iterations=1))[0]; dehors = dehors == dehors[0, 0, 0]; plein = ~nd.binary_dilation(dehors, iterations=1) | G  # petits trous bouchés
    D = nd.gaussian_filter(plein.astype(np.float32), .55); V, T, _, _ = marching_cubes(D, .5, spacing=(pas,) * 3); return V + bas + pas * .5, T

def alleger(v, t, k, but, grand):
    arbre = BVHTree.FromPolygons(v.tolist(), t.tolist()); V, T = remplir(v, t, grand, 44 if grand < 9 and np.ptp(v[:, 1]) < grand * .3 else 110)
    c = np.cross(V[T[:, 1]], V[T[:, 2]]); T = T if np.einsum("ij,ij->", V[T[:, 0]], c) > 0 else T[:, ::-1]
    m = bpy.data.meshes.new("m"); m.from_pydata(V.tolist(), [], T.tolist()); o = bpy.data.objects.new("m", m); bpy.context.scene.collection.objects.link(o)
    d = o.modifiers.new("d", "DECIMATE"); d.ratio = min(1, but / len(T)); e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); e.calc_loop_triangles()
    V = np.array([x.co for x in e.vertices]); T = np.array([x.vertices for x in e.loop_triangles]).reshape(-1, 3); bpy.data.objects.remove(o); bpy.data.meshes.remove(m)
    N = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]); l = np.linalg.norm(N, axis=1); T, N = T[l > 1e-7], N[l > 1e-7] / l[l > 1e-7][:, None]
    n0 = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); n0 /= np.maximum(np.linalg.norm(n0, axis=1, keepdims=True), 1e-9)
    K = np.zeros((len(T), 3))
    for i, q in enumerate(T):  # couleur : moyenne de l'ancien maillage sous le nouveau triangle, faces tournées du même côté
        A = V[q]; s = 0; w = 0
        for a, b in ((.34, .33), (.7, .15), (.15, .7), (.15, .15)):
            p = A[0] * a + A[1] * b + A[2] * (1 - a - b)
            for _, _, j, dist in arbre.find_nearest_range(Vector(p), grand * .016)[:24] or [arbre.find_nearest(Vector(p))]:
                if j is None: continue
                x = max(float(n0[j] @ N[i]), 0) + .02; x /= (dist + grand * .004); s = s + k[j] * x; w += x
        K[i] = s / w if w else k.mean(0)
    u, inv = np.unique(T, return_inverse=True); return V[u], inv.reshape(-1, 3), K

def dalle(v, t, k, nx, nz):
    """Dalle vue de loin : un dessus plat, une couleur par case, et ses quatre côtés."""
    arbre = BVHTree.FromPolygons(v.tolist(), t.tolist()); a, b = v.min(0), v.max(0); V, T, K, ys, cs = [], [], [], [], []
    for i in range(nx):
        for j in range(nz):
            c, n = np.zeros(3), 0
            for x in (.25, .5, .75):
                for z in (.25, .5, .75):
                    q = arbre.ray_cast(Vector((a[0] + (b[0] - a[0]) * (i + x) / nx, b[1] + 1, a[2] + (b[2] - a[2]) * (j + z) / nz)), Vector((0, -1, 0)))
                    if q[2] is not None: c += k[q[2]]; n += 1; ys.append(q[0][1])
            cs.append(c / n if n else k.mean(0))
    y = float(np.percentile(ys, 75))
    def carre(p, c): d = len(V); V.extend(p); T.extend([[d, d + 1, d + 2], [d, d + 2, d + 3]]); K.extend([c, c])
    X, Z = np.linspace(a[0], b[0], nx + 1), np.linspace(a[2], b[2], nz + 1)
    for i in range(nx):
        for j in range(nz): carre([[X[i], y, Z[j]], [X[i], y, Z[j + 1]], [X[i + 1], y, Z[j + 1]], [X[i + 1], y, Z[j]]], cs[i * nz + j])
    m = k.mean(0) * .8; x0, x1, z0, z1, y0 = a[0], b[0], a[2], b[2], a[1]
    for p in ([[x0, y0, z1], [x1, y0, z1], [x1, y, z1], [x0, y, z1]], [[x1, y0, z0], [x0, y0, z0], [x0, y, z0], [x1, y, z0]], [[x1, y0, z1], [x1, y0, z0], [x1, y, z0], [x1, y, z1]], [[x0, y0, z0], [x0, y0, z1], [x0, y, z1], [x0, y, z0]]): carre(p, m)
    return np.array(V, float), np.array(T), np.array(K)
DALLES = {"v-PaveA": (9, 9), "v-PaveB": (9, 9), "v-PaveC": (9, 9), "v-Bordure": (10, 1)}

def but(n): return int(np.clip(n * .17, 90, 900))
if __name__ == "__main__":
    noms = sys.argv[1:] or sorted(os.path.basename(x)[:-4] for x in glob.glob(MODELES + "/*.txt"))
    avant = apres = 0
    for nom in noms:
        if not (nom.startswith("v-") or "-" in nom and nom.split("-")[0] in ("cerisiers", "desert", "jungle", "marais", "mer", "neige", "neon", "planete", "savane", "volcan")): continue
        l = lire(f"{MODELES}/{nom}.txt"); total = sum(len(x[3]) for x in l)
        if total < 260 and nom not in DALLES: continue  # déjà léger
        grand = np.ptp(np.vstack([x[2] for x in l]), axis=0).max(); sorties = []
        corps = [x for x in l if x[1] != "Neon"]; neon = {}
        for x in l:
            if x[1] == "Neon": neon.setdefault(tuple(np.round(x[4].mean(0), 1)), []).append(x)
        for mat, groupe in [("SmoothPlastic", corps)] + [("Neon", g) for g in neon.values()]:
            if not groupe: continue
            d = np.cumsum([0] + [len(x[2]) for x in groupe]); v = np.vstack([x[2] for x in groupe]); t = np.vstack([x[3] + k for x, k in zip(groupe, d)]); k = np.vstack([x[4] for x in groupe])
            V, T, K = dalle(v, t, k, *DALLES[nom]) if nom in DALLES else alleger(v, t, k, but(len(t)) if mat != "Neon" else max(12, int(len(t) * .15)), grand)
            sorties.append((groupe[0][0], mat, V, T, np.repeat(K[:, None], 3, 1), K.mean(0)))
        n = 0
        # la lumière garde sa couleur de pièce ; le corps est peint face par face
        b = [struct.pack("<H", len(sorties))]; mot = lambda x: struct.pack("<B", len(x.encode())) + x.encode()
        from scipy.cluster.vq import kmeans2
        for nm, mat, V, T, K, moyenne in sorties:
            bas, haut = V.min(0), V.max(0); s = np.maximum(haut - bas, .05); m = (bas + haut) / 2; q = np.round(np.clip((V - m) / s + .5, 0, 1) * 4095).astype(int)
            x = np.clip(K[:, 0], 0, 1) if mat != "Neon" else np.ones((len(T), 3)); u = np.unique(np.round(x * 255), axis=0); P = u / 255 if len(u) <= 256 else kmeans2(x, 256, 12, minit="++", seed=3)[0]
            i = ((x[:, None] - P[None]) ** 2).sum(2).argmin(1); c = moyenne if mat == "Neon" else np.ones(3)
            b += [mot(nm), mot(mat), bytes(np.round(np.clip(c, 0, 1) * 255).astype("u1")), struct.pack("<6f", *m, *s), struct.pack("<HHH", 0, len(V), len(T)), struct.pack("<H", len(P) | 32768), np.round(P * 255).astype("u1").tobytes(), F.nombres(q), F.nombres(T, len(V) > 4096), i.astype("u1").tobytes()]; n += len(T)
        if n > total * .45: print(nom, "gardé tel quel"); continue  # ne vaut pas la peine
        open(f"{MODELES}/loin-{nom}.txt", "w").write(base64.b64encode(b"".join(b)).decode()); avant += total; apres += n
        print(nom, total, "->", n, flush=True)
    print("total", avant, "->", apres)
