"""python3 ville.py [nom…] : allège les modèles Blender du village (modeles/) et les écrit pour le jeu.
Chaque maillage est soudé, débarrassé de ses miettes, réduit, puis repeint : la couleur de la texture d'origine est lue près de chaque coin de triangle."""
import glob, io, os, sys, time, traceback
import numpy as np
from multiprocessing import Pool
ICI = os.path.dirname(os.path.abspath(__file__)); SRC = os.path.join(ICI, "../../src/modeles"); GLB = "/mnt/project-files/jeu/modeles"
sys.path.insert(0, ICI + "/../../modeles")
# triangles visés par modèle (hors lueurs)
BUDGET = dict(MaisonA=5400, MaisonB=5400, Pagode=8100, Boutique=9000, PavillonVIP=7500, PavillonVIPHaut=5500, Torii=1700, ToriiGeant=2200, EtalA=2600, EtalB=2600, EtalC=2600, GrandArbre=5200, SakuraA=1900,
    SakuraB=1500, SakuraC=1300, Erable=1300, Pin=1200, MontagneA=1700, MontagneB=1700, Fuji=1200, Bassin=1500, Bambous=1700, LanternePapier=1900, LanternePierre=700, LanterneCiel=260, LionA=1700, LionB=1700, Dragon=2400,
    ChatFortune=2900, Trone=1300, Bonsai=1300, LustreLanternes=1300, TasPiecesA=500, TasPiecesB=900, TasPiecesC=1300, NuageA=420, NuageB=420, NuageC=420, Coffre=1100, Comptoir=1300, Banniere=900,
    Barriere=320, Guirlande=800, Banc=350, Tonneau=900, Caisse=450, SacRiz=600, Jarre=360, Brasero=800, PanneauVIP=1800, Paravent=1100, PorteArmes=1000, TableBasse=900, TapisVIP=700,
    Socle=250, Buisson=600, HerbeTouffe=420, Roseaux=700, RocherA=360, RocherB=300, RocherC=200, BambouSol=900, PlaceRonde=900,
    AbriEtable=8300, AbriPortail=3600, AbriMur=700, AbriSocle=520, AbriFoin=1300, Pont=1500,
    PetalesSolA=190, PetalesSolB=140, PetalesSolC=220, PetalesSolD=110)
LUEURS = 260
CLAIR = dict(AbriEtable=.7, AbriPortail=.75, AbriMur=.72, AbriSocle=.75, AbriFoin=.75, Buisson=.5, HerbeTouffe=.65, Roseaux=.65, Bambous=.7, SakuraA=.68, SakuraB=.68, SakuraC=.68, GrandArbre=.68, Erable=.95)
# part du budget gardée pour les motifs peints
PEINTURE = dict(TapisVIP=.8, Paravent=.7, EtalA=.4, EtalB=.3, EtalC=.4, Banniere=.45, Caisse=.4, Jarre=.4, LanterneCiel=.5, PlaceRonde=.4, Banc=.3, Fuji=.4, LanternePapier=.55, PavillonVIP=.25)
def vers_srgb(c): return np.where(c <= .0031308, c * 12.92, 1.055 * np.maximum(c, 1e-9) ** (1 / 2.4) - .055)

def apaiser_tronc(c):  # écorce bordeaux : brun chaud
    l = c.mean(-1, keepdims=True); return np.clip(l * np.array([1.62, 1.12, .8]) * 1.12, 0, 1)

def apaiser(c, nom):
    """Les modèles ont été peints sous un couchant violet : on ramène leurs violets vers le bleu ardoise, la roche vers le gris vert, les fleurs vers le rose clair."""
    c = np.clip(c, 0, 1); M, m = c.max(-1), c.min(-1); d = np.maximum(M - m, 1e-6); r, g, b = c[..., 0], c[..., 1], c[..., 2]
    h = np.where(M == r, ((g - b) / d) % 6, np.where(M == g, (b - r) / d + 2, (r - g) / d + 4)) / 6; s = d / np.maximum(M, 1e-6); v = M
    if "Sakura" in nom or nom == "GrandArbre" or "Petales" in nom:
        k = np.clip((h - .72) / .04, 0, 1) * np.clip((s - .12) / .1, 0, 1) * np.clip((v - .36) / .1, 0, 1); h = h + k * (.925 - h) * .85; s = s * (1 - .28 * k); v = v + k * (1 - v) * .52
        if np.median(b[M > .1]) < .32: return apaiser_tronc(c)
    elif "Montagne" in nom or "Rocher" in nom or nom == "Fuji":
        k = np.clip((h - .55) / .06, 0, 1); s = s * (1 - .72 * k); h = h + k * (.58 - h) * .6; v = v + k * (1 - v) * .16
    elif nom in ("PlaceRonde", "Socle"): k = (h > .55).astype(float); h = h + k * (.1 - h); s = s * .55; v = v + (1 - v) * .28
    elif "Nuage" in nom: s = s * .45; v = v + (1 - v) * .55
    else:
        k = np.clip((h - .64) / .04, 0, 1) * np.clip((.88 - h) / .06, 0, 1) * np.clip((s - .1) / .1, 0, 1); h = h - k * (h - .612) * .8; s = s * (1 - .12 * k); v = v + k * (1 - v) * .06
    i = np.floor(h * 6).astype(int) % 6; f = h * 6 - np.floor(h * 6); p, q, t = v * (1 - s), v * (1 - s * f), v * (1 - s * (1 - f))
    return np.stack([np.choose(i, x) for x in ((v, q, p, p, t, v), (t, v, v, q, p, p), (p, p, t, v, v, q))], -1)

def lire(fichier):
    import glb
    from PIL import Image
    j, B = glb.lire(fichier); r = []
    def acces(i):
        a = j["accessors"][i]; n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]; t = {5123: "<u2", 5125: "<u4", 5126: "<f4", 5121: "u1"}[a["componentType"]]
        x = np.frombuffer(bytes(glb.vue(j, B, a["bufferView"])), t, a["count"] * n); return x.reshape(-1, n) if n > 1 else x
    for nd in j["nodes"]:
        if "mesh" not in nd or "_Contour" in nd["name"]: continue
        p = j["meshes"][nd["mesh"]]["primitives"][0]; m = j["materials"][p["material"]]; q = m["pbrMetallicRoughness"]
        v = acces(p["attributes"]["POSITION"]) + np.array(nd.get("translation", [0, 0, 0])); t = acces(p["indices"]).reshape(-1, 3).astype(int)
        lueur = nd["name"].endswith("_Lueur"); im = glb.image_de(j, nd)
        if im is not None:
            I = np.asarray(Image.open(io.BytesIO(bytes(glb.vue(j, B, j["images"][im]["bufferView"])))).convert("RGB"), float) / 255; uv = acces(p["attributes"]["TEXCOORD_0"])
        else:
            c = m.get("emissiveFactor", [0, 0, 0]) if lueur and max(m.get("emissiveFactor", [0])) > 0 else q.get("baseColorFactor", [1, 1, 1, 1]); I, uv = vers_srgb(np.array(c[:3], float)), None
        r.append((nd["name"], lueur, v.astype(float), t, I, uv))
    return r

def erable():
    """Un sakura en habit d'automne : les violets et les roses de la texture deviennent des orangés."""
    L = lire(f"{GLB}/nature/SakuraB.glb"); r = []
    for nom, lueur, v, t, I, uv in L:
        l = I.mean(2, keepdims=True); k = np.clip((I[..., 2:] - I[..., 1:2]) * 6, 0, 1); f = np.clip((l - .25) * 1.9, 0, 1)
        r.append((nom, lueur, v, t, I * (1 - k) + k * (np.array([.72, .2, .16]) * (1 - f) + np.array([1, .66, .3]) * f), uv))
    return r

def pin():
    """Pin japonais : tronc tordu, nuages d'aiguilles aplatis."""
    import bpy
    h = np.random.default_rng(5); V, T, C, n = [], [], [], 0
    def ajouter(v, t, c):
        nonlocal n; V.append(v); T.append(t + n); C.append(c); n += len(v)
    def tube(P, R):
        a = np.arange(7) / 7 * 2 * np.pi; v = np.concatenate([p + r * np.stack([np.cos(a), np.zeros(7), np.sin(a)], 1) for p, r in zip(P, R)]); t = []
        for i in range(len(P) - 1):
            for j in range(7): a0, b0 = i * 7 + j, i * 7 + (j + 1) % 7; t += [(a0, a0 + 7, b0), (b0, a0 + 7, b0 + 7)]
        ajouter(v, np.array(t), np.tile([.40, .25, .24], (len(v), 1)) * h.uniform(.8, 1.25, (len(v), 1)))
    axe = np.array([[0, -.6, 0], [.5, 3, .2], [1.5, 6, .3], [1.1, 9, -.2], [.1, 12, 0], [.2, 15, .1]]); tube(axe, [1.15, .8, .66, .5, .34, .12])
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3); me = bpy.context.object.data
    S = np.array([x.co[:] for x in me.vertices])[:, [0, 2, 1]]; F = np.array([p.vertices[:] for p in me.polygons])[:, ::-1]
    for x, y, z, l, e in ((4.6, 6.6, .9, 3.5, 1.0), (-3.2, 8.4, -1.2, 3.3, 1.0), (1.2, 10, 3, 3, .95), (2.9, 11.6, -1.4, 2.9, .95), (-1.4, 13, .7, 2.7, .95), (.3, 15.3, 0, 2.5, 1.15)):
        i = np.argmin(abs(axe[:, 1] - y + 1.4)); tube([axe[i], (axe[i] + [x, y, z]) / 2 + [0, -.2, 0], np.array([x, y, z])], [.34, .26, .15])
        a, b = h.uniform(0, 6, 2); g = 1 + .16 * np.sin(S[:, 0] * 5 + a) * np.sin(S[:, 2] * 5 + b) + .07 * np.sin(S @ [9, 7, 8] + a); v = S * g[:, None] * [l, e, l * .86]; v[:, 1] = np.where(v[:, 1] < 0, v[:, 1] * .45, v[:, 1])
        u = np.clip((v[:, 1:2] / e + .4) / 1.4, 0, 1) * h.uniform(.85, 1.15, (len(v), 1)); ajouter(v + [x, y, z], F, np.array([.10, .25, .24]) * (1 - u) + np.array([.42, .60, .30]) * u)
    V, T, C = np.vstack(V), np.vstack(T), np.vstack(C)
    return [("Pin", False, V, T, None, None, C)]

def pavage(graine):
    """Carré de 12 studs de pierres irrégulières. Les bords se raccordent d'un carré à l'autre, quelle que soit la graine."""
    from scipy.spatial import Voronoi
    P, n = 12., 5; pas = P / n; h, g = np.random.default_rng(7), np.random.default_rng(graine); S = []
    for i in range(n):
        for j in range(n):
            a, b = h.uniform(-.3, .3, 2), g.uniform(-.32, .32, 2); S.append(np.array([i + .5, j + .5]) + (a if i in (0, n - 1) or j in (0, n - 1) else b))
    S = np.array(S) * pas; T = np.vstack([S + [x * P, y * P] for x, y in [(0, 0)] + [(x, y) for x in (-1, 0, 1) for y in (-1, 0, 1) if x or y]]); R = Voronoi(T); V, F, C = [], [], []
    for k in range(n * n):
        q = R.vertices[R.regions[R.point_region[k]]]; m = q.mean(0); q = q[np.argsort(np.arctan2(*(q - m).T[::-1]))]; q = m + (q - m) * (1 - .09 / np.maximum(np.linalg.norm(q - m, axis=1, keepdims=True), .3))
        e, z = len(q), g.uniform(.13, .22); base = np.array([(.80, .74, .66), (.74, .68, .64), (.84, .77, .68), (.70, .66, .65), (.78, .70, .62)][g.integers(5)]) * g.uniform(.95, 1.04)
        haut = m + (q - m) * .84; b = len(V); V += [(x, 0, y) for x, y in q] + [(x, z, y) for x, y in haut]
        for i in range(e):
            j = (i + 1) % e
            for t, c in (((b + i, b + e + i, b + j), (.62, .8, .8)), ((b + j, b + e + i, b + e + j), (.62, .8, .8))): F.append(t); C.append([base * (.62 if x < b + e else .95) for x in t])
        for i in range(1, e - 1): F.append((b + e, b + e + i + 1, b + e + i)); C.append([base * g.uniform(.96, 1.05) for _ in range(3)])
    V = np.array(V) - [P / 2, 0, P / 2]; return [("pave", "SmoothPlastic", V, np.array(F), np.clip(np.array(C), 0, 1))]

def tatami():
    """Estrade d'entraînement de 24 studs : huit nattes de paille à liserés bleus dans un cadre de bois."""
    V, F, C = [], [], []; g = np.random.default_rng(4)
    def dalle(x1, z1, x2, z2, y1, y2, c, biseau=.05):
        b, c = len(V), np.array(c); V.extend([(x1, y1, z1), (x2, y1, z1), (x2, y1, z2), (x1, y1, z2), (x1 + biseau, y2, z1 + biseau), (x2 - biseau, y2, z1 + biseau), (x2 - biseau, y2, z2 - biseau), (x1 + biseau, y2, z2 - biseau)])
        for q, k in [((b + i, b + 4 + i, b + 4 + (i + 1) % 4, b + (i + 1) % 4), .72) for i in range(4)] + [((b + 4, b + 7, b + 6, b + 5), 1.)]: F.extend([(q[0], q[1], q[2]), (q[0], q[2], q[3])]); C.extend([[c * k] * 3] * 2)
    bois, u = (.50, .27, .20), 5.65
    for a in (-1, 1): dalle(*sorted((a * 12, a * 11.3))[:1], -12, max(a * 12, a * 11.3), 12, 0, .44, bois); dalle(-11.3, min(a * 12, a * 11.3), 11.3, max(a * 12, a * 11.3), 0, .4, (.56, .31, .22))
    dalle(-11.3, -11.3, 11.3, 11.3, 0, .16, (.30, .22, .22), 0)
    for i, k, l, p in ((0, 0, 2, 1), (2, 0, 1, 2), (3, 0, 1, 2), (0, 1, 1, 2), (1, 1, 1, 2), (2, 2, 2, 1), (0, 3, 2, 1), (2, 3, 2, 1)):
        x, z, e = i * u - 11.3 + .08, k * u - 11.3 + .08, g.uniform(.96, 1.04); X, Z = x + l * u - .16, z + p * u - .16; n = 14
        for j in range(n):  # bandes de paille tressée, en travers
            c = np.array((.86, .80, .54) if j % 2 else (.80, .75, .49)) * e
            if l > p: dalle(x + (X - x) * j / n, z + .5, x + (X - x) * (j + 1) / n, Z - .5, .1, .36, c, 0)
            else: dalle(x + .5, z + (Z - z) * j / n, X - .5, z + (Z - z) * (j + 1) / n, .1, .36, c, 0)
        for s in (0, 1):
            if l > p: dalle(x, [z, Z - .5][s], X, [z + .5, Z][s], .1, .38, (.22, .32, .58))
            else: dalle([x, X - .5][s], z, [x + .5, X][s], Z, .1, .38, (.22, .32, .58))
    return [("tatami", "SmoothPlastic", np.array(V, float), np.array(F), np.clip(np.array(C), 0, 1))]

def bordure():
    """Bord de rue : 12 studs de longues pierres, posées le long de x."""
    g = np.random.default_rng(3); c = np.r_[0, np.cumsum(g.uniform(.8, 1.2, 5))]; c = c / c[-1] * 12 - 6; V, F, C = [], [], []
    for a, d in zip(c, c[1:]):
        z, base, b = g.uniform(.34, .42), np.array([.66, .60, .60]) * g.uniform(.92, 1.08), len(V)
        for y, r in ((0, 0), (z - .1, 0), (z, .1)): V += [(a + .04 + r, y, -.45 + r), (d - .04 - r, y, -.45 + r), (d - .04 - r, y, .45 - r), (a + .04 + r, y, .45 - r)]
        def quad(q, f): F.extend([(q[0], q[1], q[2]), (q[0], q[2], q[3])]); C.extend([[base * x for x in (f[0], f[1], f[2])], [base * x for x in (f[0], f[2], f[3])]])
        for k in (0, 4):
            for i in range(4): j = (i + 1) % 4; quad([b + k + i, b + k + 4 + i, b + k + 4 + j, b + k + j], (.6, .9, .9, .6) if k == 0 else (.95, 1.2, 1.2, .95))
        quad([b + 8, b + 11, b + 10, b + 9], (1.08, 1.12, 1.06, 1.1))
    return [("bord", "SmoothPlastic", np.array(V, float), np.array(F), np.clip(np.array(C), 0, 1))]

def souder(v, t):
    q, i = np.unique(np.round(v, 3), axis=0, return_inverse=True); t = i.ravel()[t]
    t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]; u, i = np.unique(t, return_inverse=True)
    return q[u], i.reshape(-1, 3)

def aire(v, t): return np.linalg.norm(np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]), axis=1) / 2

def trier(v, t, but, lumiere):
    """Retire les plus petits morceaux isolés (clous, bouts de corde). Rend à part les boîtes simples, gardées telles quelles, et le reste, à réduire.
    Les croisillons devant une fenêtre allumée (lumiere) passent avant les autres petits morceaux."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    n, l = connected_components(coo_matrix((np.ones(len(t) * 2), (np.r_[t[:, 0], t[:, 1]], np.r_[t[:, 1], t[:, 2]])), (len(v), len(v))))
    f = l[t[:, 0]]; nb = np.bincount(f, minlength=n); lo, hi = np.full((n, 3), 1e9), np.full((n, 3), -1e9)
    np.minimum.at(lo, l, v); np.maximum.at(hi, l, v); s = np.sort(hi - lo, axis=1); taille = s[:, 2] * np.maximum(s[:, 1], .03)
    if lumiere is not None:
        from scipy.spatial import cKDTree
        pres = np.full(n, 9.); np.minimum.at(pres, l, cKDTree(lumiere).query(v, distance_upper_bound=.5)[0].clip(0, 9)); taille[(pres < .5) & (nb <= 12)] *= 6
    # un morceau vaut au moins 10 triangles une fois réduit : on garde les plus visibles, dans la limite de la moitié du budget
    ordre = np.argsort(-taille); garde = np.zeros(n, bool); garde[ordre[np.cumsum(np.minimum(nb[ordre], 12)) <= max(but * .75, 24)]] = True; garde[ordre[0]] = True
    simple = garde & (nb <= 12); return t[simple[f]], t[(garde & ~simple)[f]]

def reduire(v, t, but):
    if len(t) <= but: return v, t
    import bpy
    me = bpy.data.meshes.new("m"); me.from_pydata(v.tolist(), [], t.tolist()); o = bpy.data.objects.new("m", me); bpy.context.scene.collection.objects.link(o)
    m = o.modifiers.new("d", "DECIMATE"); m.ratio = but / len(t); m.use_collapse_triangulate = True
    d = bpy.context.evaluated_depsgraph_get(); e = o.evaluated_get(d).to_mesh(); e.calc_loop_triangles()
    V = np.empty(len(e.vertices) * 3); e.vertices.foreach_get("co", V); T = np.empty(len(e.loop_triangles) * 3, int); e.loop_triangles.foreach_get("vertices", T)
    o.evaluated_get(d).to_mesh_clear(); bpy.data.objects.remove(o); return souder(V.reshape(-1, 3), T.reshape(-1, 3))

def pinceau(sources, nb):
    """Rend lire(points, normales) : couleur de la surface d'origine la plus proche, du même côté."""
    from scipy.spatial import cKDTree
    P, N, C = [], [], []; h = np.random.default_rng(1); total = sum(aire(v, t).sum() for _, _, v, t, *_ in sources)
    for _, _, v, t, I, uv, *sommets in sources:
        a = aire(v, t); n = max(200, int(260000 * a.sum() / total)); f = h.choice(len(t), n, p=a / a.sum()); b = h.dirichlet((1, 1, 1), n); q = t[f]
        P.append(np.einsum("ij,ijk->ik", b, v[q])); m = np.cross(v[q[:, 1]] - v[q[:, 0]], v[q[:, 2]] - v[q[:, 0]]); N.append(m / np.maximum(np.linalg.norm(m, axis=1, keepdims=True), 1e-9))
        if sommets: C.append(np.einsum("ij,ijk->ik", b, sommets[0][q]))
        elif uv is None: C.append(np.tile(I, (n, 1)))
        else: w = np.einsum("ij,ijk->ik", b, uv[q]) % 1; C.append(I[np.minimum((w[:, 1] * len(I)).astype(int), len(I) - 1), np.minimum((w[:, 0] * I.shape[1]).astype(int), I.shape[1] - 1)])
    P, N, C = map(np.concatenate, (P, N, C)); e = .12 * np.sqrt(total / nb); arbre = cKDTree(np.hstack([P, N * e * 2]))
    def lire_couleur(x, n):
        d, i = arbre.query(np.hstack([x, n * e * 2]), 10); w = 1 / (d + e * .3); return np.einsum("ij,ijk->ik", w, C[i]) / w.sum(1, keepdims=True)
    return lire_couleur

def normales(V, T): n = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]); return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)

def coins(V, T, lire_couleur, u=.3):
    c = V[T].mean(1); n = normales(V, T); return np.stack([lire_couleur(V[T[:, k]] * (1 - u) + c * u, n) for k in range(3)], 1)

def raffiner(V, T, lire_couleur, but):
    """Coupe les arêtes au milieu desquelles la peinture change (rayures, motifs, enseignes), jusqu'au nombre de triangles voulu."""
    for _ in range(9):
        manque = but - len(T)
        if manque < but * .02: break
        K = coins(V, T, lire_couleur, .12); n = normales(V, T); g = V[T].mean(1); E = {}
        A = np.sort(np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]), 1); err = []
        for a, b in ((0, 1), (1, 2), (2, 0)):
            m = (V[T[:, a]] + V[T[:, b]]) / 2 * .9 + g * .1; l = np.linalg.norm(V[T[:, a]] - V[T[:, b]], axis=1); c = lire_couleur(m, n)
            err.append((np.abs(c - (K[:, a] + K[:, b]) / 2).sum(1) + .25 * np.abs(K[:, a] - K[:, b]).sum(1)) * l)
        U, i = np.unique(A, axis=0, return_inverse=True); i = i.ravel(); w = np.zeros(len(U)); np.maximum.at(w, i, np.concatenate(err))
        pris = np.argsort(-w)[:max(4, int(min(manque / 2, len(U) * .12)))]; pris = pris[w[pris] > .02 * np.median(np.linalg.norm(V[U[:, 0]] - V[U[:, 1]], axis=1))]
        if not len(pris): break
        num = np.full(len(U), -1); num[pris] = len(V) + np.arange(len(pris)); V = np.vstack([V, (V[U[pris, 0]] + V[U[pris, 1]]) / 2]); M = num[i].reshape(3, -1).T; R = []
        for (a, b, c), (x, y, z) in zip(T.tolist(), M.tolist()):
            q = (x >= 0) + (y >= 0) + (z >= 0)
            if q == 0: R.append((a, b, c)); continue
            if q == 3: R += [(a, x, z), (x, b, y), (z, y, c), (x, y, z)]; continue
            while x < 0 or (q == 2 and y < 0): a, b, c, x, y, z = b, c, a, y, z, x
            R += [(a, x, c), (x, b, c)] if q == 1 else [(x, b, y), (a, x, y), (a, y, c)]
        T = np.array(R)
    return V, T

def faire(nom):
    try:
        from format import ecrire_coins
        d = time.time()
        if nom in DIRECTS: pieces = DIRECTS[nom](); return finir(nom, pieces, d)
        L = FAITS[nom]() if nom in FAITS else lire(glob.glob(f"{GLB}/*/{nom.removesuffix('Haut')}.glb")[0])
        if "Pavillon" in nom: L = [x for x in L if ("Toit" in x[0] or "Plafond" in x[0]) == nom.endswith("Haut")]  # en deux fichiers : limite d'un StringValue
        L = [x if x[1] or x[4] is None else (*x[:4], apaiser(x[4], nom), *x[5:]) for x in L]; pieces = []
        # le jeu éclaire moins que Blender : peinture éclaircie, feuillages un peu rosés
        g = CLAIR.get(nom, .82); L = [x if x[1] or x[4] is None else (*x[:4], np.clip(x[4] ** g * ([1.06, 1, .99] if "Sakura" in nom or nom == "GrandArbre" else [.85, 1.25, .75] if nom == "Buisson" else [1, 1, 1]), 0, 1), *x[5:]) for x in L]
        corps = [x for x in L if not x[1]]; tot = sum(len(x[3]) for x in corps)
        prets = []; lum = None  # points semés sur les vitres allumées
        for x in L:
            if x[1]: v, t = x[2], x[3]; f = np.random.default_rng(0).choice(len(t), 30000, p=aire(v, t) / aire(v, t).sum()); b = np.random.default_rng(2).dirichlet((1, 1, 1), 30000); lum = np.vstack([lum if lum is not None else np.empty((0, 3)), np.einsum("ij,ijk->ik", b, v[t[f]])])
        for x in corps:
            but = max(60, int(BUDGET[nom] * (1 - PEINTURE.get(nom, .15)) * len(x[3]) / tot)); v, t = souder(x[2], x[3]); a, b = trier(v, t, but, lum)
            prets += [souder(v, a)] * (len(a) > 0) + [reduire(*souder(v, b), max(int(but * .35), but - len(a)))] * (len(b) > 0)
        # un maillage par tranche de 9 000 triangles : fabriquer une pièce coûte plus cher que sa taille
        n = np.cumsum([0] + [len(v) for v, _ in prets])
        V, T = np.vstack([v for v, _ in prets]), np.vstack([t + k for (_, t), k in zip(prets, n)]); lc = pinceau(corps, len(T))
        V, T = raffiner(V, T, lc, int(BUDGET[nom])); n = len(T); pieces += [("corps", "SmoothPlastic", V, T, coins(V, T, lc))]
        for x in L:
            if x[1]:
                v, t = souder(x[2], x[3]); a, b = trier(v, t, 1e9, None); q = [souder(v, a)] * (len(a) > 0) + [reduire(*souder(v, b), LUEURS if "Pavillon" not in nom else 400)] * (len(b) > 0)
                n = np.cumsum([0] + [len(v) for v, _ in q]); t = np.vstack([t + k for (_, t), k in zip(q, n)]); pieces.append(("lueur", "Neon", np.vstack([v for v, _ in q]), t, np.tile(x[4], (len(t), 3, 1))))
        return finir(nom, pieces, d)
    except Exception: return nom, "ECHEC", traceback.format_exc()

def finir(nom, pieces, d):
    from format import ecrire_coins
    r = ecrire_coins(f"{SRC}/v-{nom}.txt", pieces)
    np.savez_compressed(f"{ICI}/sortie/v-{nom}.npz", n=len(pieces), **{f"{k}_{i}": x for i, p in enumerate(pieces) for k, x in zip(("nom", "mat", "v", "t", "k"), p)})
    return nom, "->", *r, round(time.time() - d, 1)

FAITS = dict(Erable=erable, Pin=pin)
DIRECTS = dict(PaveA=lambda: pavage(1), PaveB=lambda: pavage(2), PaveC=lambda: pavage(5), Bordure=bordure, Tatami=tatami)
if __name__ == "__main__":
    os.makedirs(ICI + "/sortie", exist_ok=True)
    with Pool(4) as p:
        for x in p.imap_unordered(faire, [n for n in [*BUDGET, *DIRECTS] if not sys.argv[1:] or n in sys.argv[1:]]): print(*x, flush=True)
