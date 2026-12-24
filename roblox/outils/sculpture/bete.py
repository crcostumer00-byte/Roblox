"""Atelier des créatures : boîtes dessinées à la main, pelages et matières peints en gros pixels, visages, bras, jambes et baskets.
Repère : y en haut, sol à y = 0, le visage vers -z. Couleurs « #rrggbb »."""
import os
os.environ.setdefault('OPENBLAS_NUM_THREADS', '1')
import zlib, numpy as np
from contextlib import contextmanager
from cubes import boite, eclairer, rectangles, reunir_sommets
from monstres import rot

def h(c): return np.array([int(c[i:i + 2], 16) / 255 for i in (1, 3, 5)]) if isinstance(c, str) else np.array(c, float)
def mel(a, b, k): return h(a) * (1 - k) + h(b) * k
BLANC, NOIR, OR, PEAU = "#fffaf0", "#1c1826", "#ffc53a", "#f2b48c"

class Bete:
    def __init__(s, nom): s.L, s.o, s.R, s.r = [], np.zeros(3), np.eye(3), np.random.default_rng(zlib.crc32(nom.encode()))
    @contextmanager
    def en(s, x=0, y=0, z=0, r=(0, 0, 0)):
        """Repère local : tête penchée, bras levé, etc."""
        o, R = s.o, s.R; s.o, s.R = o + R @ np.array([x, y, z], float), R @ rot(*r); yield s; s.o, s.R = o, R
    def b(s, x, y, z, l, ha, p, c, r=(0, 0, 0), m=None, c2=None, neon=False, haut=None, px=None):
        """Boîte centrée en x, y, z. m : motif, c2 : sa deuxième couleur, haut : (axe, rapport) pour l'effiler."""
        s.L.append((s.o + s.R @ np.array([x, y, z], float), s.R @ rot(*r), np.array([l, ha, p], float) / 2, h(c), m, None if c2 is None else h(c2), neon, haut, px)); return s
    def d(s, x, y, z, l, ha, p, c, r=(0, 0, 0), **k):
        """La même des deux côtés."""
        s.b(x, y, z, l, ha, p, c, r, **k); return s.b(-x, y, z, l, ha, p, c, (r[0], -r[1], -r[2]), **k)
    # ------------------------------------------------ visages (posés sur un plan z, tournés vers -z)
    def yeux(s, y, z, e=.5, t=.62, genre="fou", iris=NOIR, paupiere="#e8a0a0", x=0):
        for c in (-1, 1):
            X = x + c * e
            if genre == "lunettes": s.b(X, y, z - .06, t * 1.45, t * .95, .16, NOIR); s.b(X - .12, y + t * .18, z - .15, t * .5, t * .2, .04, "#8fb4ff"); continue
            if genre == "mignon":
                s.b(X, y, z - .05, t * .72, t * 1.05, .12, iris); s.b(X - t * .14, y + t * .26, z - .12, t * .26, t * .3, .05, BLANC); s.b(X + t * .14, y - t * .28, z - .12, t * .16, t * .16, .05, BLANC); continue
            if genre == "neon": s.b(X, y, z - .06, t * .9, t * .62, .14, iris, neon=True); s.b(X, y, z - .02, t * 1.15, t * .9, .1, NOIR); continue
            s.b(X, y, z, t * 1.16, t * 1.16, .12, NOIR); s.b(X, y, z - .08, t, t, .12, "#ffffff")
            q = dict(fou=(c * .16, c * .12, .34), blase=(0, -.12, .44), rage=(-c * .14, -.05, .4), triste=(0, .12, .5), choc=(0, 0, .2), louche=(-c * .24, 0, .36))[genre]
            s.b(X + q[0] * t, y + q[1] * t, z - .16, t * q[2] * 1.5, t * q[2] * 1.5, .06, iris); s.b(X + q[0] * t - t * .08, y + q[1] * t + t * .1, z - .2, t * .14, t * .14, .04, "#ffffff")
            if genre == "blase": s.b(X, y + t * .34, z - .16, t * 1.2, t * .5, .14, paupiere)
            if genre == "rage": s.b(X, y + t * .62, z - .16, t * 1.3, t * .28, .2, NOIR, (0, 0, c * 24))
            if genre == "triste": s.b(X, y + t * .74, z - .1, t * 1.1, t * .2, .16, NOIR, (0, 0, -c * 20))
    def joues(s, y, z, e, c="#ff8fa0", t=.36): s.d(e, y, z, t, t * .55, .08, c)
    def bouche(s, y, z, l=.9, genre="dents", x=0):
        if genre == "ligne": s.b(x, y, z, l, .1, .08, NOIR); return
        if genre == "sourire": s.b(x, y, z, l * .7, .11, .08, NOIR); [s.b(x + c * l * .42, y + .1, z, l * .2, .11, .08, NOIR, (0, 0, c * 30)) for c in (-1, 1)]; return
        if genre == "o": s.b(x, y, z, l * .5, l * .6, .08, NOIR); s.b(x, y - l * .14, z - .03, l * .3, l * .2, .06, "#ff6a7c"); return
        ha = l * .5; s.b(x, y, z, l, ha, .1, "#4a1424")
        s.b(x, y - ha * .3, z - .03, l * .6, ha * .3, .1, "#ff6a7c")
        n = max(3, int(l / .22)); w = l / n
        for i in range(n):
            X = x - l / 2 + (i + .5) * w; s.b(X, y + ha * .36, z - .05, w * .86, ha * .34, .08, BLANC)
            if genre == "crocs" and i % 2 == 0: s.b(X, y + ha * .1, z - .05, w * .5, ha * .4, .08, BLANC)
        if genre == "langue": s.b(x + l * .15, y - ha * .75, z - .1, l * .42, ha * .9, .12, "#ff6a7c"); s.b(x + l * .15, y - ha * .7, z - .17, .05, ha * .7, .03, "#d8485e")
    # ------------------------------------------------ membres
    def basket(s, x, z, c="#ff3b4e", c2=BLANC, e=1.0, cap=0):
        with s.en(x, 0, z, (0, cap, 0)):
            s.b(0, .1 * e, -.16 * e, .66 * e, .2 * e, 1.2 * e, c2); s.b(0, .06 * e, -.16 * e, .7 * e, .06 * e, 1.24 * e, mel(c2, NOIR, .25)); s.b(0, .36 * e, -.08 * e, .58 * e, .36 * e, .98 * e, c); s.b(0, .28 * e, -.6 * e, .56 * e, .24 * e, .28 * e, c2)
            s.b(0, .6 * e, .16 * e, .5 * e, .22 * e, .52 * e, c); [s.b(0, (.56 + k * .05) * e, (-.36 + k * .15) * e, .4 * e, .06 * e, .07 * e, c2, (25, 0, 0)) for k in range(3)]
            [s.b(q * .3 * e, .36 * e, -.02 * e, .05 * e, .1 * e, .5 * e, c2, (22, 0, 0)) for q in (-1, 1)]
    def jambe(s, x, z, y, c=PEAU, chaussure="#ff3b4e", semelle=BLANC, e=1.0, chaussette=True, m=None, c2=None, cap=0):
        s.basket(x, z, chaussure, semelle, e, cap); bas = .62 * e; s.b(x, (bas + y) / 2, z + .14 * e, .36 * e, max(y - bas, .1), .38 * e, c, m=m, c2=c2)
        if chaussette: s.b(x, bas + .16 * e, z + .14 * e, .44 * e, .3 * e, .46 * e, BLANC); s.b(x, bas + .2 * e, z + .14 * e, .46 * e, .08 * e, .48 * e, chaussure)
    def jambes(s, x, y, c=PEAU, chaussure="#ff3b4e", z=0, e=1.0, pas=.18, cap=8, **k):
        s.jambe(x, z - pas, y, c, chaussure, e=e, cap=-cap, **k); s.jambe(-x, z + pas, y, c, chaussure, e=e, cap=cap, **k)
    def bras(s, x, y, z, c, geste="bas", l=.9, g=.36, main=None, m=None, c2=None):
        """x négatif : gauche. Gestes : bas, hanche, leve, muscle, avant, large."""
        c0 = -1 if x < 0 else 1; A = dict(bas=(0, 8, 0, 10), hanche=(0, 50, 0, -55), leve=(0, 150, 0, 170), muscle=(0, 88, 0, 178), avant=(62, 8, 88, 0), large=(0, 78, 0, 86))[geste]; main = main or c
        p = np.array([x, y, z], float)
        for i in (0, 1):
            a, b = np.radians(A[i * 2]), np.radians(A[i * 2 + 1]); u = np.array([c0 * np.sin(b) * np.cos(a), -np.cos(b) * np.cos(a), -np.sin(a)]); q = p + u * l; g2 = g * (1.3 if geste == "muscle" and i == 0 else 1)
            s.b(*((p + q) / 2), g2, l + g * .4, g2, c, (-A[i * 2], 0, c0 * A[i * 2 + 1]), m=m, c2=c2); p = q
        s.b(*(p + u * g * .5), g * 1.35, g * 1.35, g * 1.35, main, (-A[2], 0, c0 * A[3])); s.b(*(p + u * g * .5 + np.array([-c0 * g * .6, 0, -g * .3])), g * .4, g * .7, g * .5, main, (-A[2], 0, c0 * A[3])); return p + u * g * .6
    def patte(s, x, z, y, g, c, pied=None, m=None, c2=None): s.b(x, y / 2, z, g, y, g, c, m=m, c2=c2); s.b(x, g * .22, z - g * .14, g * 1.2, g * .44, g * 1.35, pied or c); [s.b(x + q * g * .36, g * .16, z - g * .84, g * .26, g * .3, g * .12, mel(pied or c, BLANC, .4)) for q in (-1, 0, 1)]
    # ------------------------------------------------ accessoires
    def chaine(s, y, z, l, c=OR, pend=True):
        for i in range(-3, 4): s.b(i * l / 6, y - (1 - (i / 3) ** 2) * l * .3, z, l * .15, .16, .12, c, (0, 0, i * 14))
        if pend: s.b(0, y - l * .3 - .3, z - .04, .42, .42, .12, c); s.b(0, y - l * .3 - .3, z - .11, .2, .2, .06, "#ff3b4e")
    def casquette(s, y, l, c, z=0, visiere=-1, c2=BLANC): s.b(0, y, z, l, l * .34, l, c); s.b(0, y + l * .19, z, l * .74, l * .1, l * .74, c); s.b(0, y - l * .1, z + visiere * l * .68, l * .8, .12, l * .46, c2); s.b(0, y + l * .27, z, .18, .1, .18, c2)
    def couronne(s, y, l, z=0): s.b(0, y, z, l, l * .24, l, OR); [s.b(a * l * .42, y + l * .26, z + b * l * .42, l * .2, l * .34, l * .2, OR, haut=(1, .4)) for a in (-1, 0, 1) for b in (-1, 0, 1) if a or b]; [s.b(a * l * .3, y, z - l * .5, l * .13, l * .13, .08, c) for a, c in ((-1, "#ff3b4e"), (0, "#3aa0ff"), (1, "#44d07a"))]
    def roue(s, x, y, z, d, g=.34, jante="#d8dce6"):
        for a in (0, 45): s.b(x, y, z, g, d * .8, d * .8, "#24222c", (a, 0, 0))
        s.b(x, y, z, g * 1.1, d * .46, d * .46, jante, (20, 0, 0)); s.b(x, y, z, g * 1.24, d * .16, d * .16, "#ff3b4e", (20, 0, 0))
    def fils(s, pts, g, c, m=None, c2=None, bout=None, neon=False):
        """Tuyau ou cou : boîtes le long d'une courbe."""
        P = np.array(pts, float); t = np.linspace(0, len(P) - 1, 60); i = np.minimum(t.astype(int), len(P) - 2); f = (t - i)[:, None]; G = lambda j: P[np.clip(j, 0, len(P) - 1)]
        Q = .5 * (2 * G(i) + (G(i + 1) - G(i - 1)) * f + (2 * G(i - 1) - 5 * G(i) + 4 * G(i + 1) - G(i + 2)) * f ** 2 + (3 * G(i) - G(i - 1) - 3 * G(i + 1) + G(i + 2)) * f ** 3)
        L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1))]; bout = bout or g; n = max(3, int(round(L[-1] / ((g + bout) / 2 * .85))))
        for k in range(n):
            a, b = [np.array([np.interp(u * L[-1] / n, L, Q[:, j]) for j in range(3)]) for u in (k, k + 1)]; e = b - a; l = np.linalg.norm(e); e /= l; w = np.array([1., 0, 0]) if abs(e[0]) < .9 else np.array([0, 1., 0]); u = np.cross(e, w); u /= np.linalg.norm(u); w = np.cross(u, e)
            R = np.stack([w, e, u], 1); R = R if np.linalg.det(R) > 0 else np.stack([-w, e, u], 1); q = g + (bout - g) * (k + .5) / n
            s.L.append((s.o + s.R @ ((a + b) / 2), s.R @ R, np.array([q, l * 1.12, q]) / 2, h(c), m, None if c2 is None else h(c2), neon, None, None))
    # ------------------------------------------------ fabrication
    def finir(s): return peindre(s.L, s.r)

def bruit(P, r, f):
    """Bruit doux en 3D : il se prolonge d'une face à l'autre."""
    k = 0
    for _ in range(5): w = r.normal(0, f, 3); k = k + np.sin(P @ w + r.uniform(0, 6.3))
    return k / 2.2
def motif(P, N, c, m, c2, r, H, W):
    """Couleur de chaque pixel. P : dans la boîte, W : dans le monde, N : normale locale, H : demi-tailles."""
    n = len(P); K = np.tile(c, (n, 1)); g = lambda x: np.clip(c * x, 0, 1); c2 = c * .72 if c2 is None else c2
    if m == "poil": q = bruit(W * [1, .45, 1], r, 3.4); K[q > .55] = g(1.07); K[q < -.6] = g(.9)
    elif m == "ecaille": q = (np.floor(P[:, 0] / .3 + 50) + np.floor(P[:, 1] / .3 + 50) + np.floor(P[:, 2] / .3 + 50)) % 2; K[q == 0] = g(.88); K[(q == 1) & (bruit(W, r, 2) > .8)] = g(1.12)
    elif m == "plume": q = np.floor(W[:, 1] / .3 + 50) % 2; K[q == 0] = g(.9); K[bruit(W, r, 3) > .9] = c2
    elif m == "taches": K[bruit(W, r, 2.4) > .35] = c2
    elif m == "rayures": q = np.sin(W[:, 2] * 4.4 + bruit(W, r, 1.3) * 1.4 + W[:, 1] * .5); K[(q > .35) & ~((N[:, 1] < -.5))] = c2
    elif m == "rayures_y": K[np.sin(W[:, 1] * 5.2 + bruit(W, r, 1.2)) > .3] = c2
    elif m == "cellules":
        G = W[:, None] - np.array([[x, y, z] for x in np.arange(-2.4, 2.5, .8) for y in np.arange(0, 8.1, .8) for z in np.arange(-2.4, 2.5, .8)])[None]
        S = r.uniform(-.3, .3, (G.shape[1], 3)); D = np.sort(np.linalg.norm(G - S[None], axis=2), 1); K[D[:, 1] - D[:, 0] > .13] = c2
    elif m == "metal": b = (np.abs(P) > H - .2).sum(1) >= 2; K[b] = g(.84); K[bruit(W, r, 1.2) > .8] = g(1.08)
    elif m == "bois": q = np.floor(P[:, 1] / .34 + 50) % 2; K[q == 0] = g(.86); K[bruit(P * [.4, 3, .4], r, 2) > .8] = g(1.1)
    elif m == "damier": q = (np.floor(P[:, 0] / .42 + 50) + np.floor(P[:, 1] / .42 + 50) + np.floor(P[:, 2] / .42 + 50)) % 2; K[q == 0] = c2
    elif m == "brique": j = np.floor(P[:, 1] / .34 + 50); q = (np.floor((P[:, 0] + P[:, 2]) / .7 + j * .5 + 50) + j) % 3; K[q == 0] = g(.84); K[q == 1] = g(1.08)
    elif m == "miettes": q = r.uniform(0, 1, n); K[q > .88] = c2; K[q < .1] = g(.93)
    elif m == "etoiles": q = r.uniform(0, 1, n); K[q > .93] = c2; K[bruit(W, r, 1.4) > .7] = g(1.25)
    elif m == "lave": q = np.abs(bruit(W, r, 1.7)); K[q < .16] = c2
    elif m == "disco": q = r.integers(0, 4, n); K[q == 0] = g(.7); K[q == 1] = g(1.2); K[q == 2] = c2
    elif m == "glace": q = bruit(W * [1, .4, 1], r, 2); K[q > .5] = g(1.1); K[q < -.5] = c2
    return np.clip(K, 0, 1)

PIXEL = .3
def peindre(L, r, pixel=PIXEL, coupe=(.2, .45, .07)):
    """coupe : demi-taille mini, demi-taille maxi à partir desquelles une boîte a des arêtes coupées, et leur largeur."""
    from mathutils.bvhtree import BVHTree
    from mathutils import Vector
    C, RR, H = np.array([b[0] for b in L]), np.array([b[1] for b in L]), np.array([b[2] for b in L]); V, T, n = [], [], 0
    for o, R, d in zip(C, RR, H): P, t, *_ = boite(o, R, d, 0); V.append(P); T.append(t + n); n += len(P)
    A = BVHTree.FromPolygons(np.vstack(V).tolist(), np.vstack(T).tolist()); sortie = {}
    rayons = np.array([[0, 0, 1], [.75, 0, .66], [-.75, 0, .66], [0, .75, .66], [0, -.75, .66]])
    for i, (o, R, d, c, m, c2, neon, haut, px) in enumerate(L):
        S = sortie.setdefault(tuple(np.round(c, 3)) if neon else None, [[], [], []]); gros = d.min() > coupe[0] and d.max() > coupe[1] and not neon; e = min(d.min() * .16, coupe[2]) if gros else 0
        W, F, K = [], [], []
        def forme(q):
            if haut: a, k = haut; f = 1 + (k - 1) * (q[:, a] / d[a] + 1) / 2; b = [x for x in range(3) if x != a]; q = q.copy(); q[:, b] *= f[:, None]
            return q @ R.T + o
        if e:
            P, t, N, Q = boite(np.zeros(3), np.eye(3), d, e); t = t[Q == -1]; N = N[t[:, 0]] @ R.T; M = forme(P)
            X = M[t].mean(1); vu = ~((np.abs(np.einsum("tbj,bjk->tbk", X[:, None] - C[None], RR)) < H[None] - 1e-4).all(2) & (np.arange(len(L)) != i)[None]).any(1); t, N = t[vu], N[vu]
            for x, w in zip(t, N): a = len(W); W.extend(M[x]); F.append((a, a + 1, a + 2)); K.append(np.clip((c + (1 - c) * .16) * eclairer(w), 0, 1))
        for a in range(3):
            u, v = (a + 1) % 3, (a + 2) % 3
            for s in (-1, 1):
                w = R[:, a] * s; hu, hv = d[u] - e, d[v] - e
                if w[1] < -.9 and (o[1] - d[1] < .06): continue
                p = px or max(pixel, max(hu, hv) * 2 / 9); nu, nv = (max(1, int(round(2 * hu / p))), max(1, int(round(2 * hv / p)))) if (m or gros) and not neon else (1, 1)
                gu, gv = (np.arange(nu) + .5) / nu * 2 - 1, (np.arange(nv) + .5) / nv * 2 - 1; q = np.zeros((nu * nv, 3)); q[:, a] = s * d[a]; q[:, u] = np.repeat(gu * hu, nv); q[:, v] = np.tile(gv * hv, nu); M = forme(q)
                # coins et milieu de chaque pixel : caché seulement s'ils le sont tous
                cache = np.ones(len(q), bool); decal = np.where(np.arange(len(L)) > i, -.008, .012)  # deux faces dans le même plan : la dernière dessinée gagne
                for du, dv in ((0, 0), (.9, .9), (-.9, .9), (.9, -.9), (-.9, -.9)):
                    z = q.copy(); z[:, u] += du * hu / nu; z[:, v] += dv * hv / nv; X = forme(z)[:, None] + w * decal[None, :, None]; k = (np.abs(np.einsum("tbj,bjk->tbk", X - C[None], RR)) < H[None]).all(2); k[:, i] = False; cache &= k.any(1)
                if cache.all(): continue
                N = np.zeros((len(q), 3)); N[:, a] = s
                if neon: coul = np.tile(c, (len(q), 1))
                else:
                    coul = motif(q, N @ R.T, c, m, c2, r, d, M) if m else np.tile(c, (len(q), 1)); l = eclairer(w)
                    B = np.stack([R[:, u], R[:, v], w]); D = rayons @ B; ao = np.array([sum(1 if (x := A.ray_cast(Vector(X + w * .02), Vector(k), 1.1)[3]) is None else x / 1.1 for k in D) / 5 for X in M]); ao = np.where(ao > .8, 1, np.where(ao > .55, .9, .78))
                    coul = np.clip(coul * l * ao[:, None], 0, 1)
                cle, idx = np.unique(np.round(coul * 60), axis=0, return_inverse=True); idx = idx.ravel(); pal = np.array([coul[idx == k].mean(0) for k in range(len(cle))]); idx = np.where(cache, -1, idx)
                for k, i0, j0, i1, j1 in rectangles(idx.reshape(nu, nv)):
                    z = np.zeros((4, 3)); z[:, a] = s * d[a]; z[:, u] = np.array([i0, i1, i1, i0]) / nu * 2 * hu - hu; z[:, v] = np.array([j0, j0, j1, j1]) / nv * 2 * hv - hv; z = forme(z)
                    if s < 0: z = z[::-1]
                    b = len(W); W.extend(z); F.extend([(b, b + 1, b + 2), (b, b + 2, b + 3)]); K.extend([pal[k]] * 2)
        if F: b = sum(map(len, S[0])); S[0].append(np.array(W)); S[1].append(np.array(F) + b); S[2].append(np.array(K))
    R = []
    for cle, (v, t, k) in sortie.items():
        if v: v, t = reunir_sommets(np.vstack(v), np.vstack(t)); k = np.vstack(k); ok = (t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2]); R.append(("corps" if cle is None else "lumiere", "Neon" if cle else "SmoothPlastic", v, t[ok], np.repeat(k[ok][:, None], 3, 1)))
    return R
