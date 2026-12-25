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

def alleger(v, t, k, but, grand, fin=None):
    arbre = BVHTree.FromPolygons(v.tolist(), t.tolist()); V, T = remplir(v, t, grand, fin or (44 if grand < 9 and np.ptp(v[:, 1]) < grand * .3 else 110))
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

def morceaux(v, t):
    """Numéro du morceau (brique, planche, tuile) de chaque triangle."""
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    _, i = np.unique(np.round(v, 3), axis=0, return_inverse=True); a = i.ravel()[t]; n = a.max() + 1
    c = connected_components(coo_matrix((np.ones(len(a) * 2), (np.r_[a[:, 0], a[:, 1]], np.r_[a[:, 1], a[:, 2]])), (n, n)), directed=False)[1][a[:, 0]]
    return np.unique(c, return_inverse=True)[1].ravel()

CUBE = np.array([[x, y, z] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]) / 2
FACES = np.array([[0, 1, 3], [0, 3, 2], [4, 6, 7], [4, 7, 5], [0, 4, 5], [0, 5, 1], [2, 3, 7], [2, 7, 6], [0, 2, 6], [0, 6, 4], [1, 5, 7], [1, 7, 3]])
def boite(p, t):
    """La plus petite boîte autour d'un morceau, couchée sur l'une de ses faces ; et la part de la boîte qu'il remplit."""
    A = p[t]; n = np.cross(A[:, 1] - A[:, 0], A[:, 2] - A[:, 0]); s = np.linalg.norm(n, axis=1); n = n[np.argsort(-s)[:8]] / np.maximum(s[np.argsort(-s)[:8]], 1e-9)[:, None]; mieux = None
    for i in range(len(n)):
        for j in range(i + 1, len(n)):
            y = n[j] - n[i] * (n[i] @ n[j]); l = np.linalg.norm(y)
            if l < .5: continue
            R = np.stack([n[i], y / l, np.cross(n[i], y / l)]); q = p @ R.T; a, b = q.min(0), q.max(0); vol = np.prod(np.maximum(b - a, .01))
            if mieux is None or vol < mieux[0] * .999: mieux = (vol, R, (a + b) / 2, b - a)
    if mieux is None: return None, 0
    vol, R, m, d = mieux; plein = abs(np.einsum("ij,ij->", A[:, 0] - p.mean(0), np.cross(A[:, 1] - p.mean(0), A[:, 2] - p.mean(0)))) / 6
    return (CUBE * d * (1 - .04 * (1 - min(plein / vol, 1))) + m) @ R, plein / vol

def rayons(v, cote=46):
    """Regards posés sur l'objet depuis quatorze directions, de la hauteur d'un joueur à celle d'un vol."""
    m, r = (v.min(0) + v.max(0)) / 2, np.linalg.norm(np.ptp(v, axis=0)) / 2; O, D = [], []
    for h, k in ((.12, 6), (.55, 6), (1.2, 2)):
        for i in range(k):
            a = (i + h) * 2 * np.pi / k; d = -np.array([np.cos(a) * np.cos(h), np.sin(h), np.sin(a) * np.cos(h)]); x = np.cross(d, [0, 1, 0]); x /= np.linalg.norm(x); y = np.cross(x, d)
            q = (v - m) @ np.stack([x, y], 1); lo, hi = q.min(0), q.max(0); g = np.stack(np.meshgrid(np.linspace(lo[0], hi[0], cote), np.linspace(lo[1], hi[1], cote)), -1).reshape(-1, 2)
            O.append(m + g @ np.stack([x, y]) - d * r * 1.5); D.append(np.repeat(d[None], len(g), 0))
    return np.vstack(O), np.vstack(D)
def voir(v, t, R):
    arbre = BVHTree.FromPolygons(v.tolist(), t.tolist()); qui, loin = np.full(len(R[0]), -1), np.full(len(R[0]), 1e9)
    for i, (o, d) in enumerate(zip(*R)):
        q = arbre.ray_cast(Vector(o), Vector(d))
        if q[2] is not None: qui[i], loin[i] = q[2], q[3]
    return qui, loin
def ecart(a, ka, b, kb, grand):
    """Part des regards qui voient autre chose : trou, bosse, ou autre couleur."""
    (qa, da), (qb, db) = a, b; vu = (qa >= 0) | (qb >= 0); forme = np.abs(da - db) > grand * .03; deux = (qa >= 0) & (qb >= 0)
    teinte = np.zeros(len(qa)); teinte[deux] = np.abs(ka[qa[deux]] - kb[qb[deux]]).max(1); return (np.where(forme, 1.7, np.minimum(teinte * 1.6, .8)))[vu].mean()

def briques(v, t, k):
    """Chaque morceau devient une simple boîte (arêtes vives, couleur moyenne) quand il en a la forme, sinon il reste entier."""
    c = morceaux(v, t); V, T, K, C, n = [], [], [], [], 0
    A = v[t]; aire = np.linalg.norm(np.cross(A[:, 1] - A[:, 0], A[:, 2] - A[:, 0]), axis=1) + 1e-9; ordre = np.argsort(c, kind="stable"); bornes = np.r_[0, np.cumsum(np.bincount(c))]
    for j in range(len(bornes) - 1):
        i = ordre[bornes[j]:bornes[j + 1]]; u, inv = np.unique(t[i], return_inverse=True); p, q, z = v[u], inv.reshape(-1, 3), k[i]; b, plein = boite(p, q) if len(q) > 12 or len(q) >= 6 else (None, 0)
        if b is not None and len(q) > 12 and plein > .62:
            N = np.cross(b[FACES[:, 1]] - b[FACES[:, 0]], b[FACES[:, 2]] - b[FACES[:, 0]]); F_ = FACES if np.einsum("ij,ij->", N, b[FACES[:, 0]] - b.mean(0)) > 0 else FACES[:, ::-1]
            n0 = np.cross(p[q[:, 1]] - p[q[:, 0]], p[q[:, 2]] - p[q[:, 0]]); n1 = np.cross(b[F_[:, 1]] - b[F_[:, 0]], b[F_[:, 2]] - b[F_[:, 0]]); w = np.maximum(n1 @ n0.T / np.maximum(np.linalg.norm(n1, axis=1), 1e-9)[:, None], 0) ** 2 + 1e-9
            p, q, z = b, F_, w @ z / w.sum(1, keepdims=True)
        V.append(p); T.append(q + n); K.append(z); C.append(np.full(len(q), j)); n += len(p)
    return np.vstack(V), np.vstack(T), np.vstack(K), np.concatenate(C)

def cubes(v, t, k, but):
    """Un feuillage ou un rocher en cubes reste en cubes, plus gros : le modèle rempli sur une grille large, les faces voisines de même couleur réunies."""
    from scipy import ndimage as nd
    arbre = BVHTree.FromPolygons(v.tolist(), t.tolist()); bas, haut = v.min(0), v.max(0); grand = (haut - bas).max()
    A = v[t]; aire = np.linalg.norm(np.cross(A[:, 1] - A[:, 0], A[:, 2] - A[:, 0]), axis=1) / 2; h = np.random.default_rng(2)
    def essai(nb):
        forme = np.maximum(np.round((haut - bas) / (grand / nb)).astype(int), 1); pas = (haut - bas) / forme; sous = 3; fin = pas / sous; G = np.zeros(forme * sous + 4, bool)
        n = np.ceil(aire / fin.min() ** 2 * 5).astype(int) + 3
        if n.sum() > 3e6: return None
        j = np.repeat(np.arange(len(t)), n); x, y = np.sqrt(h.random(len(j))), h.random(len(j)); P = A[j, 0] * (1 - x)[:, None] + A[j, 1] * (x * (1 - y))[:, None] + A[j, 2] * (x * y)[:, None]
        i = np.clip(np.floor((P - bas) / fin + 1e-6).astype(int), 0, forme * sous - 1) + 2; G[i[:, 0], i[:, 1], i[:, 2]] = True
        d = nd.label(~G)[0]; plein = d != d[0, 0, 0]; P = nd.binary_fill_holes(nd.binary_erosion(nd.binary_dilation(plein, iterations=2), iterations=2) | plein)[2:-2, 2:-2, 2:-2].reshape(forme[0], sous, forme[1], sous, forme[2], sous).mean((1, 3, 5)) > .45; P = np.pad(P, 1); V, T, K = [], [], []
        for ax in range(3):
            o = [a for a in range(3) if a != ax]
            for sens in (0, 1):
                F_ = P & ~np.roll(P, -1 if sens else 1, ax)
                for c in range(1, forme[ax] + 1):
                    M = np.take(F_, c, ax).copy(); C = {}
                    for a, b in zip(*np.nonzero(M)):
                        p = np.zeros(3); p[ax] = c - 1 + sens; p[o[0]], p[o[1]] = a - .5, b - .5; N = np.zeros(3); N[ax] = 1 if sens else -1; q = arbre.ray_cast(Vector(bas + p * pas + N * pas[ax] * 1.2), Vector(-N), float(pas[ax] * 2.6)); q = q if q[2] is not None else arbre.find_nearest(Vector(bas + p * pas)); C[a, b] = k[q[2]]
                    for a in range(M.shape[0]):
                        for b in range(M.shape[1]):
                            if not M[a, b]: continue
                            c0 = C[a, b]; ok = lambda x, y: x < M.shape[0] and y < M.shape[1] and M[x, y] and np.abs(C[x, y] - c0).max() < .11; w = 1
                            while ok(a, b + w): w += 1
                            l = 1
                            while all(ok(a + l, b + y) for y in range(w)): l += 1
                            m = np.mean([C[a + x, b + y] for x in range(l) for y in range(w)], 0); M[a:a + l, b:b + w] = False; q = np.zeros((4, 3)); q[:, ax] = c - 1 + sens; q[:, o[0]] = np.array([0, l, l, 0]) + a - 1; q[:, o[1]] = np.array([0, 0, w, w]) + b - 1
                            f = [[0, 1, 2], [0, 2, 3]]; f = f if (sens == 1) == (ax != 1) else [[0, 2, 1], [0, 3, 2]]; d = len(V); V += list(bas + q * pas); T += [[d + x for x in g] for g in f]; K += [m, m]
        return (np.array(V), np.array(T), np.array(K)) if T else None
    mieux = None
    for nb in range(3, 26):
        r = essai(nb)
        if r is None: continue
        if len(r[1]) > but: break
        mieux = r
    return mieux

PARTS = {"v-Roseaux": (.12, .2)}  # planté partout : peu de feuilles suffisent de loin
PRES = ("v-Tatami", "v-Trone", "v-TapisVIP")  # motifs d'intérieur, jamais vus de loin : pas de version légère
def meilleur(v, t, k, grand, parts=(.12, .17, .24, .32, .42, .55)):
    """Le plus léger des essais qui se voit pareil ; à défaut, le plus ressemblant. Les faces que personne ne voit sont retirées."""
    c = morceaux(v, t); combien = np.bincount(c); gros = combien[c] > 150; assez = lambda j: len(np.unique(np.round(np.diff(np.unique(np.round(v[np.unique(t[c == j])][:, 0], 2))), 1))) <= 2
    if gros.mean() > .5 and np.ptp(v, axis=0).min() > .12 * grand and all(assez(j) for j in np.nonzero(combien > 150)[0]):  # feuillage, rocher, montagne, nuage : des cubes, en plus gros
        l = []
        for j in np.nonzero(combien > 150)[0]: u, inv = np.unique(t[c == j], return_inverse=True); l.append(cubes(v[u], inv.reshape(-1, 3), k[c == j], max(combien[j] * .27, 80)))
        if (~gros).any(): u, inv = np.unique(t[~gros], return_inverse=True); l.append(alleger(v[u], inv.reshape(-1, 3), k[~gros], 70, np.ptp(v[u], axis=0).max(), 60))
        if all(x is not None for x in l): d = np.cumsum([0] + [len(x[0]) for x in l]); print("  cubes", end=" "); return np.vstack([x[0] for x in l]), np.vstack([x[1] + y for x, y in zip(l, d)]), np.vstack([x[2] for x in l])
    R = rayons(v); vrai = voir(v, t, R); essais = []; V, T, K, C = briques(v, t, k); qui, _ = voir(V, T, R); vus = np.bincount(qui[qui >= 0], minlength=len(T)); par = np.bincount(C, vus)
    # une face jamais touchée peut être très fine : on la garde si sa voisine de morceau se voit et qu'elle ne regarde pas le sol
    N = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]); haut = N[:, 1] / np.maximum(np.linalg.norm(N, axis=1), 1e-9); utile = (par[C] > 0) & ((vus > 0) | (haut > -.5) & (par[C] > 25)); T, K, C = T[utile], K[utile], C[utile]; nb = np.bincount(C, minlength=len(par))
    ordre = np.argsort(-par / np.maximum(nb, 1) ** .5)
    for part in parts:
        n = min(max(int(len(t) * part), 90), 1700); r = []
        g, reste = np.zeros(len(nb), bool), n
        for j in ordre:
            if 0 < nb[j] <= reste: g[j] = True; reste -= nb[j]
        G = g[C]; u, inv = np.unique(T[G], return_inverse=True); r.append((V[u], inv.reshape(-1, 3), K[G]))
        if part in (.17, .32): r.append(alleger(v, t, k, n, grand, 90))
        fond = alleger(v, t, k, int(n * .22) + 20, grand, 70); g, reste = np.zeros(len(nb), bool), int(n * .78) - 20  # sous les plus belles briques, une coque un peu rentrée bouche les trous
        for j in ordre:
            if 0 < nb[j] <= reste: g[j] = True; reste -= nb[j]
        G = g[C]; u, inv = np.unique(T[G], return_inverse=True); N = np.cross(fond[0][fond[1][:, 1]] - fond[0][fond[1][:, 0]], fond[0][fond[1][:, 2]] - fond[0][fond[1][:, 0]]); W = np.zeros_like(fond[0])
        for a in range(3): np.add.at(W, fond[1][:, a], N)
        r.append((np.vstack([V[u], fond[0] - W / np.maximum(np.linalg.norm(W, axis=1, keepdims=True), 1e-9) * grand * .011]), np.vstack([inv.reshape(-1, 3), fond[1] + len(u)]), np.vstack([K[G], fond[2]])))
        for x in r:
            if len(x[1]): e = ecart(vrai, k, voir(x[0], x[1], R), x[2], grand); essais.append((e + part * .75, len(essais), e, x))
    m = min(essais); print("  écart %.3f" % m[2], end=" "); return m[3]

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
        if nom in PRES: continue
        l = lire(f"{MODELES}/{nom}.txt"); total = sum(len(x[3]) for x in l)
        if total < 260 and nom not in DALLES: continue  # déjà léger
        grand = np.ptp(np.vstack([x[2] for x in l]), axis=0).max(); sorties = []
        corps = [x for x in l if x[1] != "Neon"]; neon = {}
        for x in l:
            if x[1] == "Neon": neon.setdefault(tuple(np.round(x[4].mean(0), 1)), []).append(x)
        for mat, groupe in [("SmoothPlastic", corps)] + [("Neon", g) for g in neon.values()]:
            if not groupe: continue
            d = np.cumsum([0] + [len(x[2]) for x in groupe]); v = np.vstack([x[2] for x in groupe]); t = np.vstack([x[3] + k for x, k in zip(groupe, d)]); k = np.vstack([x[4] for x in groupe])
            V, T, K = dalle(v, t, k, *DALLES[nom]) if nom in DALLES else meilleur(v, t, k, grand, *[PARTS[nom]] * (nom in PARTS)) if mat != "Neon" else briques(v, t, k)[:3]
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
        if n > total * .62:
            print(nom, "gardé tel quel")
            if os.path.exists(f"{MODELES}/loin-{nom}.txt"): os.remove(f"{MODELES}/loin-{nom}.txt")
            continue  # ne vaut pas la peine
        open(f"{MODELES}/loin-{nom}.txt", "w").write(base64.b64encode(b"".join(b)).decode()); avant += total; apres += n
        print(nom, total, "->", n, flush=True)
    print("total", avant, "->", apres)
