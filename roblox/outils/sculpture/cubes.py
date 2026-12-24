"""Style du jeu : tout est fait de boîtes à faces plates, une couleur franche par face, motifs peints en gros pixels.
cubiser(formes) : créatures, plantes, falaises, géants, gants (formes simples -> boîtes chanfreinées).
batir(morceaux) : village (modèles Blender -> chaque poutre, tuile ou planche devient une boîte).
cailler(points) : feuillages, rochers, montagnes (petits cubes réunis en grandes faces)."""
import os
os.environ.setdefault('OPENBLAS_NUM_THREADS', '1')
import numpy as np

SOLEIL = np.array([-.35, .8, .45])
def eclairer(n):
    """Une lumière simple et constante : dessus clair, côtés moyens, dessous sombre. Bien lisible même à l'ombre."""
    return 1 + .07 * np.maximum(n[..., 1], 0) - .24 * np.maximum(-n[..., 1], 0) - .05 * np.abs(n[..., 0]) - .02 * np.maximum(n[..., 2], 0)

# ---------------------------------------------------------------- une boîte
COINS = np.array([[x, y, z] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)], float)
def boite(o, R, h, e, gardes=None, haut=None):
    """Boîte de demi-tailles h, arêtes coupées de e. Rend sommets séparés par face, triangles, normales locales de chaque face, rang de face (0-5) ou -1 pour un chanfrein.
    haut : (axe, rapport) rétrécit le bout + de cet axe."""
    P, T, N, Q = [], [], [], []
    def face(pts, n, q):
        pts = np.array(pts); m = np.cross(pts[1] - pts[0], pts[2] - pts[0])
        if m @ n < 0: pts = pts[::-1]
        b = len(P); P.extend(pts); T.extend([(b, b + i, b + i + 1) for i in range(1, len(pts) - 1)]); N.append((n / np.linalg.norm(n), len(pts))); Q.append((q, len(pts) - 2))
    c = h - e
    for a in range(3):
        u, v = (a + 1) % 3, (a + 2) % 3
        for s in (-1, 1):
            if gardes is not None and not gardes[a * 2 + (s > 0)]: continue
            p = []
            for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1)): x = np.zeros(3); x[a] = s * h[a]; x[u] = i * c[u]; x[v] = j * c[v]; p.append(x)
            n = np.zeros(3); n[a] = s; face(p, n, a * 2 + (s > 0))
    if e > 1e-4:
        for a in range(3):  # douze arêtes
            u, v = (a + 1) % 3, (a + 2) % 3
            for i in (-1, 1):
                for j in (-1, 1):
                    if gardes is not None and not (gardes[u * 2 + (i > 0)] and gardes[v * 2 + (j > 0)]): continue
                    p = []
                    for k, w in ((-1, 0), (1, 0), (1, 1), (-1, 1)): x = np.zeros(3); x[a] = k * c[a]; x[u] = i * (h[u] if w == 0 else c[u]); x[v] = j * (c[v] if w == 0 else h[v]); p.append(x)
                    n = np.zeros(3); n[u], n[v] = i, j; face(p, n, -1)
        for s in COINS:
            if gardes is not None and not all(gardes[a * 2 + (s[a] > 0)] for a in range(3)): continue
            p = []
            for a in range(3): x = s * c; x[a] = s[a] * h[a]; p.append(x)
            face(p, s, -1)
    P = np.array(P, float).reshape(-1, 3)
    if haut and len(P):
        a, k = haut; f = 1 + (k - 1) * (P[:, a] / h[a] + 1) / 2; b = [i for i in range(3) if i != a]; P[:, b] *= f[:, None]
    n = np.vstack([np.tile(x, (k, 1)) for x, k in N]) if N else np.zeros((0, 3)); q = np.concatenate([[x] * k for x, k in Q]) if Q else np.zeros(0)
    return P @ R.T + o, np.array(T, int).reshape(-1, 3), n @ R.T, q.astype(int)

# ---------------------------------------------------------------- formes simples
class Boite:
    def __init__(s, f):
        s.f, s.o, s.R = f, f.o.copy(), f.R; t = f.t / 2; l = np.sort(f.t)
        if f.f == "Sphere":
            long = l[2] > 1.5 * l[1]; s.h = t * np.where(f.t >= l[2] * .999, .74 if long else .85, .86)
        elif f.f == "Cylinder": s.h = t * np.array([1, .9, .9])
        else: s.h = t.copy()
        s.depart = s.o.copy()
    def aabb(s, R): return np.abs(R.T @ s.R) @ s.h

def accrocher(B):
    """Un œil ou une tache posés sur une boule doivent rester visibles sur la boîte qui la remplace : on les pousse sur la face la plus proche."""
    ordre = sorted(range(len(B)), key=lambda i: -B[i].f.t.prod())
    from sculpter import boule
    for k, i in enumerate(ordre):
        b = B[i]; mieux = None
        for j in ordre[:k]:
            p = B[j]
            if p.f.t.prod() < b.f.t.prod() * 1.6: continue
            d = float(p.f.dist(b.f.o[None])[0])
            if d < b.f.t.max() * .5 and (mieux is None or abs(d) < mieux[0]): mieux = (abs(d), p)
        if not mieux: continue
        p = mieux[1]; b.o = b.o + (p.o - p.depart); 
        S = (COINS * .577 * b.f.t / 2) @ b.f.R.T + b.f.o; A = np.vstack([np.eye(3), -np.eye(3)]) * b.f.t / 2; S = np.vstack([S, A @ b.f.R.T + b.f.o])
        sort = float(p.f.dist(S).max())
        if sort <= .004: continue
        sort = max(sort * .8, .03); q, c = p.R.T @ (b.o - p.o), b.aabb(p.R); m = None
        for a in range(3):
            for s in (-1, 1):
                x = p.h[a] + sort - (s * q[a] + c[a]); monde = p.R[:, a] * s; cout = x * (.55 if monde[2] < -.7 else 1)
                if x <= 0: m = 0; break
                if s * q[a] > 0 and (m is None or cout < m[0]): m = (cout, monde * x)
            if m == 0: break
        if m: b.o = b.o + m[1]

def cubiser(formes, chanfrein=.09, plafond=.5, sol=True, ombre=.5, pixels=None):
    """Rend des pièces au format de format.ecrire : sommets séparés, donc faces plates."""
    from mathutils.bvhtree import BVHTree
    from mathutils import Vector
    from sculpter import rayons
    B = [Boite(f) for f in formes]; accrocher(B); r = np.random.default_rng(len(formes)); X = []
    for b in B:
        e = min(b.h.min() * 2 * chanfrein * (1.6 if b.f.f != "Block" else 1), plafond); petit = b.h.max() < .13
        X.append(boite(b.o, b.R, b.h, 0 if petit else e))
    # faces entièrement cachées dans une autre boîte : inutiles
    C, RR, H = np.array([b.o for b in B]), np.array([b.R for b in B]), np.array([b.h for b in B])
    tv, tt = [], []; n = 0
    for P, T, N, Q in X: tv.append(P); tt.append(T + n); n += len(P)
    V = np.vstack(tv); bas, haut = V[:, 1].min(), V[:, 1].max(); arbre = BVHTree.FromPolygons(V.tolist(), np.vstack(tt).tolist()); D = rayons(18); portee = max((haut - bas) * .3, .2); groupes = {}
    for i, (b, (P, T, N, Q)) in enumerate(zip(B, X)):
        M = P[T].mean(1); S = np.concatenate([P[T] * .92 + M[:, None] * .08, M[:, None]], 1) + N[T[:, 0]][:, None] * .012  # 4 points par triangle
        d = np.abs(np.einsum("tsbj,bjk->tsbk", S[:, :, None] - C[None, None], RR)) < H[None, None]
        d = d.all(-1); d[:, :, i] = False; T = T[~d.any(-1).all(1)]
        if not len(T): continue
        base = np.array(b.f.c); n = N[T[:, 0]]
        if b.f.mat == "Neon": coul = np.tile(base, (len(T), 1))
        else:
            M = P[T].mean(1); ao = {}
            f = Q[T[:, 0] * 0 + np.arange(len(T))] if len(T) == len(Q) else None
            oc = np.empty(len(T))
            for k, (m, w) in enumerate(zip(M, n)):
                cle = tuple(np.round(w, 2));
                if cle not in ao:
                    a = np.array([1, 0, 0]) if abs(w[0]) < .9 else np.array([0, 1, 0]); x = np.cross(w, a); x /= np.linalg.norm(x); s = 0
                    for v in D @ np.stack([x, np.cross(w, x), w]):
                        t = arbre.ray_cast(Vector(m + w * .02), Vector(v), portee)[3]; s += 1 if t is None else t / portee
                    ao[cle] = s / len(D)
                oc[k] = ao[cle]
            biseau = np.abs(n @ b.R).max(1) < .95
            coul = base * eclairer(n)[:, None] * (1 - ombre * .42 * (1 - np.clip(oc, 0, 1)))[:, None] * r.uniform(.985, 1.015)
            coul = np.where(biseau[:, None], coul + (1 - coul) * .13, coul)  # l'arête accroche la lumière
        cle = (b.f.nom, b.f.mat, b.f.c if b.f.mat == "Neon" else 0)
        g = groupes.setdefault(cle, [[], [], [], 0, []]); u = np.unique(T); nv = np.zeros(len(P), int); nv[u] = np.arange(len(u)); cs = np.zeros((len(u), 3))
        cs[nv[T]] = coul[:, None]; g[0].append(P[u]); g[1].append(nv[T] + g[3]); g[2].append(cs); g[3] += len(u); g[4].append(base)
    R = []
    for (nom, mat, _), (v, t, c, _, bases) in groupes.items():
        v, t, c = np.vstack(v), np.vstack(t), np.clip(np.vstack(c), 0, 1); p = np.array(bases[0]) if mat == "Neon" else np.maximum(np.quantile(c, .97, axis=0), 1e-3)
        R.append((nom, mat, np.clip(p, 0, 1), v, t, np.clip(c / np.maximum(p, 1e-3), 0, 1)))
    return R

# ---------------------------------------------------------------- réunir des cases de même couleur en rectangles
def rectangles(G):
    """G : grille d'entiers, -1 = vide. Rend (couleur, i0, j0, i1, j1)."""
    G = G.copy(); r = []; n, m = G.shape
    for i in range(n):
        for j in range(m):
            c = G[i, j]
            if c < 0: continue
            b = j + 1
            while b < m and G[i, b] == c: b += 1
            a = i + 1
            while a < n and (G[a, j:b] == c).all(): a += 1
            G[i:a, j:b] = -1; r.append((c, i, j, a, b))
    return r

def palette(X, k, graine=3):
    from scipy.cluster.vq import kmeans2
    u = np.unique(np.round(X, 3), axis=0)
    if len(u) <= k: C = u
    else: C = kmeans2(X, k, 8, minit="++", seed=graine)[0]
    return C, ((X[:, None] - C[None]) ** 2).sum(2).argmin(1)

# ---------------------------------------------------------------- petits cubes
def cailler(P, C, pas, teintes=7, bruit=.05, plein=True, graine=1, bas=None, lisse=0):
    """P, C : points semés sur la surface et leurs couleurs. Remplit le volume de cubes de côté `pas`."""
    from scipy.ndimage import binary_fill_holes
    o = P.min(0) - pas * .5; o[1] = (bas if bas is not None else P[:, 1].min()); I = np.floor((P - o) / pas).astype(int); I = np.maximum(I, 0); n = I.max(0) + 1
    K = np.zeros(n + 2, bool); som = np.zeros((*(n + 2), 3)); nb = np.zeros(n + 2); J = tuple((I + 1).T); np.add.at(som, J, C); np.add.at(nb, J, 1)
    seuil = max(1, np.median(nb[nb > 0]) * .22); K = nb >= seuil
    if plein:
        K[:, 0] = K[:, 1]; K = binary_fill_holes(K)
        for a in range(3): pass
    if lisse:  # plages de couleur nettes : chaque cube prend l'avis de ses voisins
        from scipy.ndimage import gaussian_filter as g
        nb = g(nb, lisse); som = np.stack([g(som[..., a], lisse) for a in range(3)], -1)
    K[:, 0] = False; r = np.random.default_rng(graine); moy = C.mean(0); coul = np.where(nb[..., None] > 1e-3, som / np.maximum(nb, 1e-3)[..., None], moy)
    coul = coul * (1 + bruit * r.normal(0, 1, K.shape))[..., None]; idx = np.argwhere(K); X = np.clip(coul[K], 0, 1); pal, q = palette(X, teintes); Q = np.full(K.shape, -1); Q[K] = q
    V, T, F = [], [], []
    for a in range(3):
        u, v = (a + 1) % 3, (a + 2) % 3
        for s in (-1, 1):
            if a == 1 and s < 0: vus = 1
            W = np.moveaxis(Q, (a, u, v), (0, 1, 2)); Z = np.moveaxis(K, (a, u, v), (0, 1, 2)); nrm = np.zeros(3); nrm[a] = s; l = eclairer(nrm)
            for i in range(1, W.shape[0] - 1):
                G = np.where(Z[i] & ~Z[i + s], W[i], -1)
                if (G >= 0).any():
                    for c, i0, j0, i1, j1 in rectangles(G):
                        p = []
                        for x, y in ((i0, j0), (i1, j0), (i1, j1), (i0, j1)): w = np.zeros(3); w[a] = i + (s > 0); w[u] = x; w[v] = y; p.append((w - 1) * pas + o)
                        if s < 0: p = p[::-1]
                        b = len(V); V.extend(p); T.extend([(b, b + 1, b + 2), (b, b + 2, b + 3)]); F.extend([np.clip(pal[c] * l, 0, 1)] * 2)
    return np.array(V), np.array(T), np.repeat(np.array(F)[:, None], 3, 1)

# ---------------------------------------------------------------- village
def semer(v, t, I, uv, densite, r, plafond=400000):
    a = np.linalg.norm(np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]), axis=1) / 2
    n = np.maximum(3, np.ceil(a * densite)).astype(int); n = np.maximum(3, (n * min(1, plafond / n.sum())).astype(int)); k = np.repeat(np.arange(len(t)), n); b = r.dirichlet((1, 1, 1), len(k)); b[np.cumsum(n) - 1] = (1, 0, 0); b[np.cumsum(n) - 2] = (0, 1, 0); b[np.cumsum(n) - 3] = (0, 0, 1)
    P = np.einsum("ij,ijk->ik", b, v[t[k]]); N = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); N = N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    if uv is None: C = np.tile(np.asarray(I, float).reshape(-1, 3)[0], (len(k), 1))
    else:
        b2 = b * .94 + .02; q = np.einsum("ij,ijk->ik", b2, uv[t[k]]); hh, ll = I.shape[:2]; C = I[(np.floor((q[:, 1] % 1) * hh)).astype(int) % hh, (np.floor((q[:, 0] % 1) * ll)).astype(int) % ll]
    return P, N[k], C, k, np.repeat(a / n, n)

def cadrer(P, N, W):
    """Boîte orientée d'un groupe de points : axes pris sur les plus grandes faces."""
    r = np.random.default_rng(0); i = r.choice(len(P), min(36, len(P)), replace=False); cand = np.vstack([np.eye(3), N[i]]); s = (np.abs(cand @ N.T) ** 12) @ W; s[:3] *= 1.12
    a = cand[s.argmax()]; c2 = cand - (cand @ a)[:, None] * a; l = np.linalg.norm(c2, axis=1); c2 = c2[l > .35] / l[l > .35, None]; m = (np.abs(N @ a) < .7)
    if m.any(): s2 = (np.abs(c2 @ N[m].T) ** 12) @ W[m]; s2 *= 1 + .1 * (np.abs(c2).max(1) > .999); b = c2[s2.argmax()]
    else: b = c2[np.abs(c2).max(1).argmax()]
    R = np.stack([a, b, np.cross(a, b)], 1); q = P @ R; lo, hi = q.min(0), q.max(0); h = (hi - lo) / 2; o = (hi + lo) / 2
    e = (h - np.abs(q - o)).min(1); return R @ o, R, h, float((e * W).sum() / W.sum() + .35 * np.quantile(e, .9) + max(0, .68 - W.sum() / (8 * (h[0] * h[1] + h[1] * h[2] + h[2] * h[0]) + 1e-9)) * 2 * np.sort(h)[1]), q - o

def decouper(P, N, W, ids, tol, prof=0):
    """Arbre de boîtes de plus en plus fines : (boîte, erreur, enfants). On le coupe ensuite à la finesse voulue (feuilles)."""
    o, R, h, e, q = cadrer(P[ids], N[ids], W[ids]); moi = (o, R, h, ids)
    if e <= tol or prof >= 7 or len(ids) < 40: return moi, e, ()
    mieux = None
    for a in np.argsort(-h):
        if h[a] < h.max() * .3: continue
        g = q[:, a] < 0; A, B = ids[g], ids[~g]
        if len(A) < 12 or len(B) < 12: continue
        x, y = [cadrer(P[z[::p]], N[z[::p]], W[z[::p]] * p)[3] for z, p in ((z, max(1, len(z) // 300)) for z in (A, B))]; s = (x * W[A].sum() + y * W[B].sum()) / W[ids].sum()
        if mieux is None or s < mieux[0]: mieux = (s, A, B)
    if mieux is None or mieux[0] > e * .93 and e < tol * 5: return moi, e, ()
    return moi, e, (decouper(P, N, W, mieux[1], tol, prof + 1), decouper(P, N, W, mieux[2], tol, prof + 1))

def raffiner(arbres, cible, k, dur=.2):
    """Part d'une boîte par morceau, puis coupe toujours celle qui se trompe le plus, jusqu'au nombre de triangles voulu.
    Rend une liste de boîtes par morceau ; un pignon ou un coin garde sa vraie forme quand elle coûte moins (None)."""
    import heapq
    n = 0; r = [[] for _ in arbres]; tas = []; compte = 0; total = [0] * len(arbres)
    for i, (arbre, W, tri, lueur) in enumerate(arbres): heapq.heappush(tas, (-arbre[1] * W[arbre[0][3]].sum() ** .75, compte, i, arbre)); compte += 1; n += 8
    garde = set()
    while tas:
        p, _, i, (moi, e, enfants) = heapq.heappop(tas)
        if i in garde: continue
        tri, lueur = arbres[i][2:]
        if e > .035 * k and not lueur and tri <= (90 if e > .12 * k else 26) and total[i] < 1: garde.add(i); r[i] = None; n += tri - 8; continue
        if enfants and (n < cible and e > .015 * k or e > dur * k):
            for f in enfants: heapq.heappush(tas, (-f[1] * arbres[i][1][f[0][3]].sum() ** .75, compte, i, f)); compte += 1
            n += 8; total[i] += 1
        else: r[i].append(moi)
    return r

def ilots(v, t):
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    u, i = np.unique(np.round(v, 3), axis=0, return_inverse=True); f = i.ravel()[t]
    k, l = connected_components(coo_matrix((np.ones(len(f) * 2), (np.r_[f[:, 0], f[:, 1]], np.r_[f[:, 1], f[:, 2]])), (len(u),) * 2)); return l[f[:, 0]], k

def batir(morceaux, budget, pixel=.3, fin=0., vif=1.12, teinte=None):
    """morceaux : (v, t, image ou couleur, uv, lueur). Rend (sommets, triangles, couleurs par coin) du corps et des lueurs."""
    r = np.random.default_rng(5); lots = []
    taille = max(np.ptp(np.vstack([m[0] for m in morceaux]), axis=0)); aires = sum((np.linalg.norm(np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]), axis=1)).sum() / 2 for v, t, *_ in morceaux)
    dens = np.clip(110000 / aires, 5, 160)
    for v, t, I, uv, lueur in morceaux:
        P, N, C, k, W = semer(v, t, I, uv, dens, r); l, n = ilots(v, t); lp = l[k]; ordre = np.argsort(lp, kind="stable"); bornes = np.r_[0, np.cumsum(np.bincount(lp, minlength=n))]
        lots += [(P, N, C, W, ordre[bornes[i]:bornes[i + 1]], lueur, (v, t[l == i])) for i in range(n) if bornes[i + 1] > bornes[i]]
    k = max(taille / 24, .25); lots = [l for l in lots if l[5] or l[3][l[4]].sum() > (.12 * k) ** 2 * 6]; lots.sort(key=lambda l: -l[3][l[4]].sum() * (3 if l[5] else 1)); lots = lots[:max(12, int(budget * .6 / 8))]; arbres = [(decouper(l[0], l[1], l[3], l[4], .015 * k), l[3], len(l[6][1]), l[5]) for l in lots]; cible = budget
    dur = .2
    for essai in range(6):
        B, brut = [], []
        for (P, N, C, W, ids, lueur, (v, t)), F in zip(lots, raffiner(arbres, cible, k, dur)):
            if F is None: brut.append((v, t, ids, N, C)); continue
            B += [(o, R, np.maximum(h, .02 * max(taille / 24, .15)), g, P, N, C, lueur) for o, R, h, g in F]
        X = faces(B, morceaux, pixel, vif)
        for v, t, ids, N, C in brut:  # pignons, coins : la vraie forme, une couleur par orientation
            n = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); a = np.linalg.norm(n, axis=1); t, n = t[a > 1e-7], n[a > 1e-7] / a[a > 1e-7, None]
            if not len(t): continue
            pres = (n @ N[ids].T) > .8; c = np.array([np.median(C[ids][m], 0) if m.sum() > 2 else np.median(C[ids], 0) for m in pres]); c = ton(c, vif) * eclairer(n)[:, None]
            V, T, K = X[0]; X[0] = (np.vstack([V, v[t].reshape(-1, 3)]), np.vstack([T, np.arange(len(t) * 3).reshape(-1, 3) + len(V)]), np.vstack([K, np.repeat(np.clip(c, 0, 1)[:, None], 3, 1)]))
        n = sum(len(x[1]) for x in X)
        if budget * .8 < n < budget * 1.1 or (n < budget and essai): break
        if n > budget: m = max(12, int(len(lots) * .82)); lots, arbres = lots[:m], arbres[:m]; dur *= 1.5
        cible = cible * min(1.3, max(.7, budget / n)); pixel *= 1.25 if n > budget * 1.3 else 1
    X = [(*reunir_sommets(V, T), K) for V, T, K in X]
    return X, len(brut), len(B)

def reunir_sommets(V, T):
    if not len(V): return V, T
    u, i, r = np.unique(np.round(V, 3), axis=0, return_index=True, return_inverse=True); return V[i], r.ravel()[T]

def faces(B, morceaux, pixel, vif):
    C, RR, H = np.array([b[0] for b in B]).reshape(-1, 3), np.array([b[1] for b in B]).reshape(-1, 3, 3), np.array([b[2] for b in B]).reshape(-1, 3); bas = min(m[0][:, 1].min() for m in morceaux); sortie = {False: [[], [], []], True: [[], [], []]}
    rayon = np.linalg.norm(H, axis=1)
    G = np.array([(x, y) for x in (-.86, 0, .86) for y in (-.86, 0, .86)])
    for i, (o, R, h, ids, P, N, K, lueur) in enumerate(B):
        pres = np.flatnonzero((np.linalg.norm(C - o, axis=1) < rayon + rayon[i] + .1) & (np.arange(len(B)) != i)); q = (P[ids] - o) @ R; n = N[ids] @ R; tout = np.median(K[ids], 0)
        for a in range(3):
            u, v = (a + 1) % 3, (a + 2) % 3
            for s in (-1, 1):
                w = R[:, a] * s; S = np.zeros((9, 3)); S[:, a] = s * h[a]; S[:, u] = G[:, 0] * h[u]; S[:, v] = G[:, 1] * h[v]; S = S @ R.T + o + w * .015 * max(1, h.max() * .1)
                if w[1] < -.9 and S[:, 1].max() < bas + .1: continue
                d = np.abs(np.einsum("sbj,bjk->sbk", S[:, None] - C[pres][None], RR[pres])) < H[pres][None]; d = d.all(-1)
                if d.any(1).all(): continue
                V, T, F = sortie[lueur]
                def quad(x0, y0, x1, y1, c):
                    p = []
                    for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1)): e = np.zeros(3); e[a] = s * h[a]; e[u] = x; e[v] = y; p.append(R @ e + o)
                    if s * np.linalg.det(R) < 0: p.reverse()
                    b = len(V); V.extend(p); T.extend([(b, b + 1, b + 2), (b, b + 2, b + 3)]); F.extend([c] * 2)
                if lueur: quad(-h[u], -h[v], h[u], h[v], tout); continue
                g = (n[:, a] * s > .55) & (h[a] - s * q[:, a] < max(h[a] * .7, .1)); c = K[ids][g]; l = eclairer(w)
                if len(c) < 3: quad(-h[u], -h[v], h[u], h[v], ton(tout, vif) * l); continue
                m = np.median(c, 0); e = np.abs(c - m).max(1); fort = (e > .2).mean()
                if fort > .1 and h[u] > pixel * 1.2 and h[v] > pixel * 1.2 and len(c) > 40:  # motif peint : gros pixels
                    nu, nv = [int(np.clip(round(2 * x / pixel), 2, 40)) for x in (h[u], h[v])]; I = np.clip(((q[g][:, u] / h[u] + 1) / 2 * nu).astype(int), 0, nu - 1); J = np.clip(((q[g][:, v] / h[v] + 1) / 2 * nv).astype(int), 0, nv - 1)
                    pal, k = palette(c, 4); vote = np.zeros((nu, nv, len(pal))); np.add.at(vote, (I, J, k), 1); M = np.where(vote.sum(2) > 0, vote.argmax(2), np.bincount(k).argmax())
                    tot = vote.sum(); su, sv = vote.sum(1), vote.sum(0)  # rayures : bandes nettes au lieu d'une grille
                    if su.max(1).sum() > tot * .76: M = su.argmax(1)[:, None]; nv = 1
                    elif sv.max(1).sum() > tot * .76: M = sv.argmax(1)[None]; nu = 1
                    for x, i0, j0, i1, j1 in rectangles(M): quad(-h[u] + 2 * h[u] * i0 / nu, -h[v] + 2 * h[v] * j0 / nv, -h[u] + 2 * h[u] * i1 / nu, -h[v] + 2 * h[v] * j1 / nv, ton(pal[x], vif) * l)
                else: quad(-h[u], -h[v], h[u], h[v], ton(m, vif) * l)
    return [(np.array(V), np.array(T, int), np.repeat(np.clip(np.array(F), 0, 1)[:, None], 3, 1)) if V else (np.zeros((0, 3)), np.zeros((0, 3), int), np.zeros((0, 3, 3))) for V, T, F in (sortie[False], sortie[True])]

def ton(c, vif):
    """Couleur franche : un peu plus saturée."""
    m = c.mean(-1, keepdims=True); return np.clip(m + (c - m) * vif, 0, 1)

def caisses(L, arete=.07):
    """Modèle dessiné à la main : liste de (x, y du bas, z, largeur, hauteur, profondeur, couleur, cap en degrés, rapport du haut)."""
    V, T, K = [], [], []; n = 0
    for x, y, z, l, h, p, c, *q in L:
        a = np.radians(q[0] if q else 0); R = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]]); e = min(l, h, p) * arete
        P, t, N, _ = boite(np.array([x, y + h / 2, z], float), R, np.array([l, h, p]) / 2, e, None, (1, q[1]) if len(q) > 1 else None)
        c = np.array(c, float) * eclairer(N[t[:, 0]])[:, None]; V.append(P); T.append(t + n); n += len(P); K.append(np.repeat(np.clip(c, 0, 1)[:, None], 3, 1))
    return (*reunir_sommets(np.vstack(V), np.vstack(T)), np.vstack(K))
