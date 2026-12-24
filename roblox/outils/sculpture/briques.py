"""python3 briques.py [nom…] : habille les modèles déjà sculptés (sortie/*.npz) en jeu de construction et écrit src/modeles.
Dessus : un plot tous les `pas` studs, là où il tient et où rien ne le couvre. Murs : assises de briques décalées, joints sombres.
Les modèles d'origine (sortie) ne changent pas : on peut relancer avec d'autres réglages."""
import glob, os, sys, time, traceback
os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")
import numpy as np
from multiprocessing import Pool
ICI = os.path.dirname(os.path.abspath(__file__)); SRC = os.path.join(ICI, "../../src/modeles"); sys.path.insert(0, ICI)

def normale(v, t):
    n = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); a = np.linalg.norm(n, axis=1); return n / np.maximum(a, 1e-12)[:, None], a / 2

def reperer(n):
    """Deux axes dans le plan de normale n : u à plat, w dans la pente."""
    u = np.cross([0, 1., 0], n) if abs(n[1]) < .999 else np.array([1., 0, 0]); u = u / np.linalg.norm(u); return u, np.cross(n, u)

def dans(P, A, B, C, marge=1e-4):
    """Points P (m, 2) dans les triangles (k, 2) : (m, k)."""
    def cote(a, b): return (b[None, :, 0] - a[None, :, 0]) * (P[:, None, 1] - a[None, :, 1]) - (b[None, :, 1] - a[None, :, 1]) * (P[:, None, 0] - a[None, :, 0])
    x, y, z = cote(A, B), cote(B, C), cote(C, A); return ((x >= -marge) & (y >= -marge) & (z >= -marge)) | ((x <= marge) & (y <= marge) & (z <= marge))

def plots(v, t, k, pas, pente=.62, plafond=None, axes=((0, 1, 0),), arbre=None):
    """v sommets, t triangles, k couleur par coin (n, 3, 3). Rend les plots pour format.enregistrer_plots."""
    import bpy
    from mathutils.bvhtree import BVHTree
    from mathutils import Vector
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    n, a = normale(v, t); haut = np.flatnonzero(((n @ np.array(axes, float).T).max(1) > pente) & (a > 1e-6)); R, H = pas * .31, pas * .2
    if not len(haut): return None
    arbre = arbre or BVHTree.FromPolygons(v.tolist(), t.tolist()); m = v[t].mean(1)
    cle = np.round(np.c_[n[haut] * 40, (n[haut] * m[haut]).sum(1) / (pas * .02)]).astype(int); _, g = np.unique(cle, axis=0, return_inverse=True); g = g.ravel()
    ordre = np.argsort(g, kind="stable"); bornes = np.r_[0, np.cumsum(np.bincount(g))]; S = []
    for i in range(len(bornes) - 1):
        ids = haut[ordre[bornes[i]:bornes[i + 1]]]
        if a[ids].sum() < pas * pas * .4: continue
        w = n[ids[0]]; u, x = reperer(w); Q = np.stack([v[t[ids]] @ u, v[t[ids]] @ x], -1)  # (k, 3, 2)
        # morceaux qui se touchent : une même plaque
        lo, hi = Q.min(1), Q.max(1); r = np.arange(len(ids))
        if len(ids) > 1:
            pr = np.flatnonzero(((lo[:, None] <= hi[None] + 1e-3) & (hi[:, None] >= lo[None] - 1e-3)).all(-1)); _, r = connected_components(coo_matrix((np.ones(len(pr)), (pr // len(ids), pr % len(ids))), (len(ids),) * 2))
        for j in range(r.max() + 1):
            z = r == j; q = Q[z]; b0, b1 = q.reshape(-1, 2).min(0), q.reshape(-1, 2).max(0); d = b1 - b0; nb = np.floor(d / pas + .12).astype(int)
            if d.min() < 2 * R * 1.05: continue
            nb = np.maximum(nb, 1)
            if nb.prod() > 20000: continue
            ecart = np.minimum(d / nb, pas * 1.25); U = (np.arange(nb[0]) - (nb[0] - 1) / 2) * ecart[0] + (b0[0] + b1[0]) / 2; W = (np.arange(nb[1]) - (nb[1] - 1) / 2) * ecart[1] + (b0[1] + b1[1]) / 2
            P = np.stack(np.meshgrid(U, W, indexing="ij"), -1).reshape(-1, 2); bord = np.array([(np.cos(y), np.sin(y)) for y in np.arange(8) / 8 * 2 * np.pi]) * R * 1.02
            A, B, C = q[:, 0], q[:, 1], q[:, 2]; ok = np.ones(len(P), bool); ou = np.zeros(len(P), int)
            for paquet in np.array_split(np.arange(len(P)), max(1, len(P) * len(q) // 2000000 + 1)):
                y = dans(P[paquet], A, B, C); ok[paquet] &= y.any(1); ou[paquet] = y.argmax(1)
            for e in bord:
                if not ok.any(): break
                f = np.flatnonzero(ok); ok[f] &= dans(P[f] + e, A, B, C, 1e-3 * pas).any(1)
            h0 = float((v[t[ids[0], 0]]) @ w)
            for f in np.flatnonzero(ok):
                o = u * P[f, 0] + x * P[f, 1] + w * h0
                if any(arbre.ray_cast(Vector(o + w * .01 * pas + (u * e[0] + x * e[1]) * .95), Vector(w), H * 1.6)[3] is not None for e in (np.zeros(2), *bord[::2])): continue
                S.append((o, w, u, x, k[ids[z][ou[f]]].mean(0)))
    if not S: return None
    if plafond and len(S) > plafond: S = [S[i] for i in np.random.default_rng(1).permutation(len(S))[:plafond]]
    return dict(zip("owuk", (np.array(x) for x in zip(*((o, w, u, c) for o, w, u, x, c in S)))), r=R, h=H)

def briques(v, t, k, pas, mini=1.7, joint=.045, ton=.035, graine=1):
    """Coupe les grands murs plats en briques décalées. Rend (v, t, k)."""
    n, a = normale(v, t); r = np.random.default_rng(graine); garde = np.ones(len(t), bool); V, T, K = [], [], []; base = len(v); L, H, J = pas * 2, pas * 1.2, pas * joint
    for i in range(len(t) - 1):
        if not garde[i] or not garde[i + 1] or abs(n[i, 1]) > .3 or n[i] @ n[i + 1] < .9999: continue
        s = set(t[i]) & set(t[i + 1])
        if len(s) != 2 or np.abs(k[i] - k[i + 1]).max() > .02: continue
        q = v[np.unique(np.r_[t[i], t[i + 1]])]
        if len(q) != 4: continue
        w = n[i]; u, x = reperer(w); p = np.c_[q @ u, q @ x]; b0, b1 = p.min(0), p.max(0); d = b1 - b0
        if abs(d.prod() - a[i] - a[i + 1]) > .01 * d.prod() or d[0] < L * mini or d[1] < H * mini: continue
        nh = max(2, int(round(d[1] / H))); h = d[1] / nh; garde[i] = garde[i + 1] = False; c = k[i].mean(0); o = w * (q[0] @ w)
        def quad(x0, y0, x1, y1, c):
            b = base + len(V); V.extend([o + u * x0 + x * y0, o + u * x1 + x * y0, o + u * x1 + x * y1, o + u * x0 + x * y1]); T.extend([(b, b + 1, b + 2), (b, b + 2, b + 3)]); K.extend([[c] * 3] * 2)
        nl = max(2, int(round(d[0] / L))); l = d[0] / nl
        for y in range(nh):
            bornes = np.arange(nl + 1) * l if y % 2 == 0 else np.r_[0, (np.arange(nl) + .5) * l, d[0]]; y0 = b0[1] + y * h
            quad(b0[0], y0, b1[0], y0 + J, c * .7)
            for x0, x1 in zip(bornes, bornes[1:]):
                quad(b0[0] + x0, y0 + J, b0[0] + x0 + J, y0 + h, c * .74); quad(b0[0] + x0 + J, y0 + J, b0[0] + x1, y0 + h, np.clip(c * (1 + r.uniform(-ton, ton)), 0, 1))
    if not V: return v, t, k
    V, T, K = np.array(V), np.array(T), np.array(K); return np.vstack([v, V]), np.vstack([t[garde], T]), np.vstack([k[garde], K])

# ---------------------------------------------------------------- réglages : écart entre deux plots, en studs du modèle
PAS = dict(MontagneA=7., MontagneB=7., Fuji=18., NuageA=2.6, NuageB=2.6, NuageC=2.6, GrandArbre=2.4, SakuraA=1.5, SakuraB=1.35, SakuraC=1.25, Erable=1.35, Buisson=1., RocherA=.9, RocherB=1.4, RocherC=.5, Dragon=.5, Bonsai=.6)
SANS = {"Socle", "PaveA", "PaveB", "PaveC", "LanterneCiel", "PetalesSolA", "PetalesSolB", "PetalesSolC", "PetalesSolD", "Tatami", "TapisVIP", "Guirlande", "HerbeTouffe", "Roseaux", "Paravent"}
SANS_MUR = {"Dragon", "Bonsai", "ChatFortune", "LionA", "LionB", "Banniere", "PanneauVIP", *SANS}

def doux(c, force):
    """Couleurs de plastique mat : un peu moins vives, jamais criardes."""
    g = c.mean(-1, keepdims=True); return np.clip(g + (c - g) * force, 0, 1)

def ville(nom, d, murs=True):
    from format import ecrire_coins
    bete = nom[0].isdigit(); monstre = bete and nom[-1] in "de"; chemin = nom; nom = nom.removeprefix("v-")
    P = [[str(d[f"nom_{i}"]), str(d[f"mat_{i}"]), d[f"v_{i}"].astype(float), d[f"t_{i}"].astype(int), doux(d[f"k_{i}"].astype(float), .92 if bete else .84)] for i in range(int(d["n"]))]; r = []; taille = np.ptp(np.vstack([p[2] for p in P]), axis=0); pas = .95 if monstre else .55 if bete else PAS.get(nom, 2. if taille.max() > 13 else 1.)
    for p in P:
        if p[1] == "Neon": r.append(tuple(p)); continue
        v, t, k = p[2:]; q = None if nom in SANS else plots(v, t, k, pas)
        if murs and not bete and nom not in SANS_MUR and nom not in PAS: v, t, k = briques(v, t, k, pas * (1.5 if nom == "PavillonVIP" else 1))
        r.append((p[0], p[1], v, t, k))
        if q is not None: r.append((p[0] if bete else "plots", p[1], q, None, None))
    if murs and sum(len(x[3]) for x in r if x[3] is not None) > 14000: return ville(chemin, d, False)
    return ecrire_coins(f"{SRC}/{chemin}.txt", r), [len(x[2]["o"]) if x[3] is None else len(x[3]) for x in r], pas

COTES_GANT = ((1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1))
def autre(nom, d):
    """Créatures, plantes, falaises, géants, gants : les plots portent le nom de leur pièce, ils suivent ses couleurs et son membre."""
    from format import ecrire
    P = [(str(d[f"nom_{i}"]), str(d[f"mat_{i}"]), doux(d[f"c_{i}"].astype(float), .88), d[f"v_{i}"].astype(float), d[f"t_{i}"].astype(int), d[f"s_{i}"].astype(float)) for i in range(int(d["n"]))]; r = list(P); gant = nom.startswith("gant-")
    import bpy
    from mathutils.bvhtree import BVHTree
    b = np.cumsum([0] + [len(p[3]) for p in P]); arbre = BVHTree.FromPolygons(np.vstack([p[3] for p in P]).tolist(), np.vstack([p[4] + x for p, x in zip(P, b)]).tolist())
    pas = .34 if gant else .55 if nom[0].isdigit() else .5 if nom.startswith("geant") else 1.6 if nom.startswith("falaise") else 1.
    for n, m, c, v, t, s in P:
        if m == "Neon" or n.startswith("halo") or "Arc" in n or n == "noir": continue
        q = plots(v, t, (s * c)[t], pas, **(dict(axes=COTES_GANT, pente=.9) if gant else {}), arbre=arbre)
        if q is not None:
            q["k"] = q["k"] / np.maximum(c, 1e-3); r.append((n, m, c, q, None, None))
    return ecrire(f"{SRC}/{nom}.txt", r), [len(x[3]["o"]) if x[4] is None else len(x[4]) for x in r], pas

def faire(f):
    nom = os.path.basename(f)[:-4]; h = time.time()
    try:
        d = np.load(f)
        if "k_0" in d: return nom, *ville(nom, d), round(time.time() - h, 1)
        return nom, *autre(nom, d), round(time.time() - h, 1)
    except Exception: return nom, "ECHEC", traceback.format_exc()

if __name__ == "__main__":
    F = sorted(glob.glob(ICI + "/sortie/*.npz"), key=os.path.getsize, reverse=True); F = [f for f in F if not sys.argv[1:] or any(os.path.basename(f).startswith(x) for x in sys.argv[1:])]
    with Pool(4) as p:
        for x in p.imap_unordered(faire, F): print(*x, flush=True)
