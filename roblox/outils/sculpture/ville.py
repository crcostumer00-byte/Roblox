"""python3 ville.py [nom…] : allège les modèles Blender du village (modeles/) et les écrit pour le jeu.
Chaque maillage est soudé, débarrassé de ses miettes, réduit, puis repeint : la couleur de la texture d'origine est lue près de chaque coin de triangle."""
import glob, io, os, sys, time, traceback
import numpy as np
from multiprocessing import Pool
ICI = os.path.dirname(os.path.abspath(__file__)); SRC = os.path.join(ICI, "../../src/modeles"); GLB = "/mnt/project-files/jeu/modeles"
sys.path.insert(0, ICI + "/../../modeles")
# triangles visés par modèle (hors lueurs)
BUDGET = dict(MaisonA=7600, MaisonB=7600, Pagode=9000, Boutique=11500, PavillonVIP=9500, PavillonVIPHaut=10500, Torii=1700, ToriiGeant=3400, EtalA=2600, EtalB=2600, EtalC=2600, GrandArbre=6800, SakuraA=1900,
    SakuraB=1500, SakuraC=1300, Erable=1300, MontagneA=1700, MontagneB=1700, Fuji=1200, Bassin=1500, Bambous=1700, LanternePapier=1900, LanterneCiel=260, LionA=1700, LionB=1700, Dragon=2400,
    ChatFortune=2900, Trone=1300, Bonsai=1300, LustreLanternes=1300, TasPiecesA=500, TasPiecesB=900, TasPiecesC=1300, NuageA=420, NuageB=420, NuageC=420, Coffre=1100, Comptoir=1300, Banniere=900,
    Barriere=320, Guirlande=800, Banc=350, Tonneau=900, Caisse=450, SacRiz=1200, Jarre=360, Brasero=800, PanneauVIP=1800, Paravent=1100, PorteArmes=1000, TableBasse=900, TapisVIP=700,
    Socle=250, Buisson=600, HerbeTouffe=420, Roseaux=700, RocherA=360, RocherB=300, RocherC=200, BambouSol=900, PlaceRonde=900,
    AbriEtable=8300, AbriPortail=3600, AbriMur=700, AbriSocle=520, AbriFoin=1300, Pont=1500,
    PetalesSolA=190, PetalesSolB=140, PetalesSolC=220, PetalesSolD=110)
LUEURS = 260
# petits cubes au lieu de boîtes : côté d'un cube, en studs, pour les morceaux dont le nom contient le mot (« » : tous)
CUBES = dict(SakuraA=("Feuillage", 1.5), SakuraB=("Feuillage", 1.35), SakuraC=("Feuillage", 1.25), Erable=("Feuillage", 1.35), GrandArbre=("Feuillage", 2.4), Buisson=("", .5), MontagneA=("", 7.), MontagneB=("", 7.), Fuji=("", 9.),
    RocherA=("", .9), RocherB=("", .7), RocherC=("", .5), NuageA=("", 2.6), NuageB=("", 2.6), NuageC=("", 2.6), Dragon=("", .5), Bonsai=("", .3))
STATUES = dict(Dragon=5, Bonsai=6)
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
        if "Bambou" not in nom: k = np.clip((h - .112) / .02, 0, 1) * np.clip((.2 - h) / .02, 0, 1) * np.clip((s - .5) / .12, 0, 1); h = h + k * (.122 - h) * .85; v = v + k * (1 - v) * .55  # or franc, pas olive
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

def pavage(graine):
    """Carré de 12 studs de tuiles lisses 2 x 4, posées en rangs décalés comme sur une plaque de jeu. Les bords se raccordent d'un carré à l'autre."""
    from cubes import boite
    g = np.random.default_rng(graine); V, F, C = [], [], []; n = 0
    for i in range(6):
        x = [0, 4, 8, 12] if i % 2 == 0 else [0, 2, 6, 10, 12]
        for a, b in zip(x, x[1:]):
            h = .2; P, T, N, _ = boite(np.array([(a + b) / 2 - 6, h / 2, i * 2 + 1 - 6]), np.eye(3), np.array([(b - a) / 2 - .05, h / 2, .95]), .05, [1, 1, 0, 1, 1, 1])
            base = np.array([(.72, .68, .62), (.66, .63, .59), (.76, .71, .63), (.62, .60, .58)][g.choice(4, p=(.4, .3, .2, .1))])
            c = np.where(N[:, 1:2] > .9, 1, np.where(N[:, 1:2] > .3, 1.08, .62)); V.append(P); F.append(T + n); n += len(P); C.append(np.repeat((base * c[T[:, 0]])[:, None], 3, 1))
    return [("pave", "SmoothPlastic", np.vstack(V), np.vstack(F), np.clip(np.vstack(C), 0, 1))]

def place_ronde():
    """Un huitième de la place ronde : trois marches de briques rayonnantes, deux tons de pierre."""
    V, T, K = [], [], []; W = np.pi / 4
    for r0, r1, y in ((8.6, 31, 2.0), (31, 38, 1.33), (38, 44.6, .66)):
        nr = int(round((r1 - r0) / 3.6))
        for i in range(nr):
            a0, a1 = r0 + (r1 - r0) * i / nr, r0 + (r1 - r0) * (i + 1) / nr; m = max(1, int(round((a0 + a1) / 2 * W / 5.2)))
            for q in range(m):
                for x0, x1 in ([(q, q + 1)] if i % 2 == 0 else [(q, q + .5), (q + .5, q + 1)] if q == 0 or m == 1 else [(q, q + 1)]):
                    t0, t1 = (x0 / m - .5) * W, (x1 / m - .5) * W; j = .05; b = len(V); c = np.array([(.74, .68, .62), (.67, .61, .58), (.79, .73, .65)][(i * 2 + q) % 3]) * (1 if y > 1.9 else .95 if y > 1 else .9)
                    for h, e in ((y - .7, 0), (y - .06, 0), (y, .06)):
                        for r, t in ((a0 + j + e, t0 + (j + e) / a0), (a1 - j - e, t0 + (j + e) / a1), (a1 - j - e, t1 - (j + e) / a1), (a0 + j + e, t1 - (j + e) / a0)): V.append((r * np.sin(t), h, -r * np.cos(t)))
                    for s0, l in ((0, .66), (4, 1.07)):
                        for k in range(4): u = (k + 1) % 4; T += [(b + s0 + k, b + s0 + 4 + k, b + s0 + 4 + u), (b + s0 + k, b + s0 + 4 + u, b + s0 + u)]; K += [c * l] * 2
                    T += [(b + 8, b + 11, b + 10), (b + 8, b + 10, b + 9)]; K += [c] * 2
    V, T, K = np.array(V), np.array(T), np.array(K); n = normales(V, T); m = V[T].mean(1)
    if n[(np.abs(n[:, 1]) > .9)][:, 1].mean() < 0: T = T[:, ::-1]
    return [("corps", "SmoothPlastic", V, T, np.repeat(np.clip(K, 0, 1)[:, None], 3, 1))]

def lanterne():
    """Lanterne de pierre : assises carrées, foyer allumé, toit en gradins."""
    from cubes import caisses
    p, q, r = (.70, .68, .67), (.62, .60, .61), (.77, .75, .73); m = (.46, .58, .34)
    L = [(0, 0, 0, 3.3, .45, 3.3, q), (0, .45, 0, 2.6, .4, 2.6, p), (0, .85, 0, 1.15, 1.5, 1.15, r), (0, 2.35, 0, 2.2, .4, 2.2, p), (0, 3.75, 0, 3.7, .32, 3.7, q), (0, 4.07, 0, 2.9, .3, 2.9, p), (0, 4.37, 0, 2.0, .3, 2.0, r), (0, 4.67, 0, 1.1, .25, 1.1, p), (0, 4.92, 0, .55, .6, .55, r), (.7, 4.06, -.9, 1.1, .1, .8, m), (-1.3, 4.36, .6, .7, .08, .9, m)]
    L += [(x * .78, 2.75, z * .78, .34, 1, .34, q) for x in (-1, 1) for z in (-1, 1)] + [(x * 1.75, 4.0, z * 1.75, .4, .34, .4, r) for x in (-1, 1) for z in (-1, 1)]
    return [("corps", "SmoothPlastic", *caisses(L)), ("lueur", "Neon", *caisses([(0, 2.75, 0, 1.35, 1, 1.35, (1, .78, .36))]))]

def lion(boule):
    """Lion gardien de pierre assis (komainu) : crinière en boucles carrées, patte sur une boule ou crocs fermés."""
    from cubes import caisses
    p, q, r, s = (.74, .72, .68), (.62, .60, .58), (.84, .82, .77), (.34, .32, .33); o = (.92, .70, .28)
    L = [(0, 0, 0, 3.7, .5, 4.6, q), (0, .5, 0, 3.2, .75, 4.1, p), (0, 1.25, 0, 3.5, .3, 4.4, r), (0, .72, 2.06, 1.7, .32, .1, o)]
    L += [(0, 1.55, -.75, 2.1, 1.5, 2.3, p), (0, 2.5, -.2, 1.8, 1.9, 1.7, r)]  # croupe, poitrail
    for x in (-1, 1): L += [(x * .92, 1.55, -.35, .7, 1.15, 1.7, r), (x * .62, 1.55, 1.05, .56, 2.1, .62, p), (x * .62, 1.55, 1.3, .7, .36, .95, r), (x * 1.0, 1.55, .5, .62, .34, .7, p), (x * .98, 6.05, -.05, .5, .72, .38, q), (x * .42, 5.06, 1.52, .36, .26, .1, o), (x * .42, 5.38, 1.5, .52, .17, .2, q), (x * .36, 4.12, 1.86, .15, .26, .1, (.97, .95, .88))]
    L += [(0, 4.05, .5, 2.0, 2.1, 1.9, r), (0, 4.42, 1.6, 1.15, .62, .6, p), (0, 4.88, 1.88, .5, .24, .16, s), (0, 4.0, 1.5, 1.05, .3, .55, q), (0, 4.3, 1.6, .95, .13, .56, (.62, .22, .20))]
    for x in (-1, 1):
        for k, (y, z) in enumerate(((3.55, .55), (4.3, .1), (5.05, .25), (3.7, -.35), (4.5, -.65), (5.3, -.5))): L.append((x * 1.12, y, z, .56, .66, .66, (q, p)[k % 2]))
    L += [(x, y, -.75 - .1 * (y < 4.5), .72, .7, .5, (p, q)[(i + j) % 2]) for i, x in enumerate((-.7, 0, .7)) for j, y in enumerate((3.4, 4.2, 5.0, 5.75))] + [(x, 6.1, z, .62, .42, .62, (q, p)[(i + j) % 2]) for i, x in enumerate((-.62, 0, .62)) for j, z in enumerate((.95, .3, -.35))]
    L += [(0, 2.5, -2.0, .8, 1.5, .6, q), (0, 3.7, -2.05, 1.25, .8, .7, p), (0, 4.4, -2.0, .7, .55, .5, q)]  # queue en flamme
    if boule: L += [(.72, 1.55, 1.75, .95, .9, .85, o), (.72, 2.4, 1.45, .62, .34, .9, r)]
    return [("corps", "SmoothPlastic", *caisses(L, .08))]

def chat():
    """Chat porte-bonheur : patte levée, collier à grelot, pièce d'or, coussin rouge sur socle laqué."""
    from cubes import caisses
    b, c, n, r, f, o, d = (.97, .94, .88), (.88, .84, .79), (.17, .15, .19), (.80, .17, .16), (.55, .11, .13), (.98, .77, .24), (.80, .56, .13); u = (.93, .52, .22)
    L = [(0, 0, 0, 7, .5, 7, f), (0, .5, 0, 6.6, .28, 6.6, o), (0, .78, 0, 6.2, .8, 6.2, r), (0, 1.4, 0, 5.6, .25, 5.6, (.9, .26, .22))]
    L += [(x * 2.95, .78, z * 2.95, .55, .62, .55, o) for x in (-1, 1) for z in (-1, 1)]
    L += [(0, 1.6, -.2, 4.3, 3.5, 3.5, b), (0, 1.6, 1.4, 3.1, 2.9, .5, (1, .98, .94)), (1.5, 2.6, -.9, 1.6, 1.7, 2.4, u), (-1.2, 1.6, -1.8, 1.5, 1.4, .8, n)]
    L += [(0, 4.95, 0, 4.0, .42, 3.4, r), (0, 4.45, 1.85, .72, .72, .5, o), (0, 4.55, 2.12, .4, .12, .06, n)]
    L += [(0, 5.3, 0, 4.7, 2.9, 3.6, b), (0, 5.62, 1.85, 1.5, .8, .3, (1, .98, .94)), (0, 6.2, 2.02, .42, .26, .14, (.93, .45, .48)), (1.25, 7.55, -.2, 2.25, .68, 3.25, u), (-1.7, 7.5, -.9, 1.35, .74, 1.85, n)]
    for x, t in ((-1, n), (1, u)): L += [(x * 1.6, 8.15, .1, 1.3, .62, .8, t), (x * 1.72, 8.75, .1, .8, .6, .7, t), (x * 1.6, 8.2, .5, .7, .6, .1, (.95, .6, .6)), (x * 1.2, 6.55, 1.82, .62, .62, .1, n), (x * 1.32, 6.88, 1.88, .22, .22, .06, (1, 1, 1)), (x * 1.75, 6.05, 1.82, .5, .24, .08, (.96, .66, .62)), (x * 2.55, 5.98, 1.2, .5, .1, .1, n), (x * 2.55, 6.28, 1.2, .5, .1, .1, n)]
    L += [(x * 1.35, 1.6, 2.1, 1.35, .75, 1.5, b) for x in (-1, 1)] + [(x * 1.35 + k, 1.6, 2.88, .12, .4, .06, c) for x in (-1, 1) for k in (-.25, .25)]
    L += [(-2.55, 3.6, .7, 1.1, 1.3, 1.1, b), (-2.8, 4.7, .9, 1.05, 2.6, 1.05, b), (-2.8, 7.2, 1.05, 1.3, 1.2, 1.3, (1, .98, .94)), (-2.8, 7.5, 1.74, .6, .5, .08, (.95, .6, .6)), (2.1, 3.1, 1.3, 1.0, 1.0, 1.7, b)]
    L += [(.85, 1.95, 2.15, 1.9, 2.7, .42, o), (.85, 1.75, 2.15, 1.3, 3.1, .38, d), (.85, 2.35, 2.38, .28, 1.9, .06, d), (.85, 3.55, 2.38, 1.1, .24, .06, d), (.85, 2.85, 2.38, .8, .24, .06, d)]
    L += [(2.5, .5, 3.35, .75, .3, .6, o), (-2.2, .5, 3.35, .9, .22, .6, d), (-2.3, .72, 3.35, .7, .22, .55, o)]
    return [("corps", "SmoothPlastic", *caisses(L, .06))]

def lanterne_rue():
    """Lanterne de papier carrée pendue à une potence."""
    from cubes import caisses
    b, n, p, q, r = (.36, .24, .19), (.24, .16, .15), (.66, .63, .62), (.56, .53, .54), (.78, .18, .15)
    L = [(0, 0, 0, 2.3, .5, 2.3, q), (0, .5, 0, 1.7, .5, 1.7, p), (0, 1, 0, .62, 7.9, .62, b), (0, 1, 0, .82, .7, .82, n), (.2, 8.35, 0, 1.2, .3, .95, n), (1.25, 8.0, 0, 3.4, .42, .46, b), (.72, 7.2, 0, .32, .9, .34, n), (2.9, 7.75, 0, .3, .95, .56, n), (2.32, 7.42, 0, .14, .6, .14, n)]
    L += [(2.32, 7.0, 0, 2.1, .32, 2.1, n), (2.32, 7.3, 0, 1.3, .2, 1.3, r), (2.32, 3.75, 0, 2.1, .32, 2.1, n), (2.32, 3.55, 0, 1.2, .2, 1.2, r), (2.32, 2.55, 0, .3, 1.0, .3, r)]
    L += [(2.32 + x * 1.32, 4.05, z * 1.32, .2, 2.95, .2, n) for x in (-1, 1) for z in (-1, 1)]
    for s in (-1, 1): L += [(2.32, 4.5, s * 1.33, 1.5, 2.1, .1, n), (2.32, 4.72, s * 1.37, .26, 1.66, .1, (1, .74, .3)), (2.32, 5.75, s * 1.37, 1.06, .26, .1, (1, .74, .3)), (2.32, 5.05, s * 1.37, 1.06, .26, .1, (1, .74, .3))]
    return [("corps", "SmoothPlastic", *caisses(L, .06)), ("lueur", "Neon", *caisses([(2.32, 4.05, 0, 2.55, 2.95, 2.55, (1, .52, .2))], .05))]

def banniere():
    """Grande bannière droite : bandes nettes et poing dessiné en carrés."""
    from cubes import caisses
    b, n, r, s, e, o = (.42, .28, .2), (.2, .24, .42), (.76, .15, .15), (.62, .1, .12), (.97, .92, .82), (.98, .77, .24)
    L = [(-2, 0, 0, 1.5, .5, 1.5, (.56, .53, .54)), (-2, .5, 0, .36, 12, .36, b), (-2, 12.5, 0, .5, .42, .5, o), (0, 11.95, 0, 4.1, .28, .28, b), (2.0, 11.9, 0, .22, .38, .38, o)]
    L += [(.1, 11.0, 0, 3.5, .95, .16, n), (.1, 10.75, 0, 3.5, .25, .2, o), (.1, 3.6, .02, 3.5, 7.2, .14, r), (.1, 3.35, 0, 3.5, .25, .2, o), (.1, 2.45, 0, 3.5, .9, .16, n), (-.8, 1.9, 0, 1.0, .55, .14, n), (1.0, 1.9, 0, 1.0, .55, .14, n), (.1, 4.0, .02, 2.9, .3, .17, s), (.1, 10.0, .02, 2.9, .3, .17, s)]
    L += [(-1.75, y, 0, .5, .3, .3, n) for y in (3.0, 5.6, 8.2, 10.8)]
    poing = ("XX.XX.XX.XX",) * 4 + ("...........", "XXXXXXXX.XX", "XXXXXXXX.XX", ".XXXXXXXXXX", "..XXXXXXXX.", "..XXXXXXXX.", "...........", "..XXXXXXXX.")
    for i, l in enumerate(poing):
        for j, c in enumerate(l):
            if c == "X": L.append((.1 + (j - 5) * .26, 8.75 - i * .3, .02, .26, .3, .24, e))
    return [("corps", "SmoothPlastic", *caisses(L, 0))]

def tas(rayon, haut, joyaux, graine):
    """Tas d'or : lingots et pièces carrées empilés en gradins, quelques gemmes."""
    from cubes import caisses
    g = np.random.default_rng(graine); o, d, c = np.array([(.98, .77, .24), (.90, .64, .16), (1, .86, .42)]); L = []; pas = max(.42, haut / 9); y = 0.
    while y < haut * .92:
        k = rayon * (1 - y / haut) ** .8; n = max(1, int(5.2 * k / (pas * 1.7)))
        if k > pas: L.append((0, y, 0, k * 1.35, pas, k * 1.35, d, g.uniform(0, 90)))
        for i in range(n): a = 6.283 * i / n + g.uniform(-.2, .2); q = k * g.uniform(.72, 1); L.append((np.cos(a) * q, y - (pas * .2 if y else 0), np.sin(a) * q, pas * 2.5, pas * g.uniform(.85, 1.15), pas * 1.35, (o, d, c, o)[g.integers(4)] * g.uniform(.94, 1.03), g.uniform(0, 180), .82))
        y += pas * .92
    L.append((0, y - pas * .3, 0, pas * 2, pas, pas * 1.2, c, 30, .82))
    for i in range(int(6 + rayon * 3)): a, q = g.uniform(0, 6.28), rayon * g.uniform(1, 1.18); L.append((np.cos(a) * q, 0, np.sin(a) * q, pas * 1.2, .24, pas * 1.2, (o, c)[i % 2], g.uniform(0, 90)))
    for i, (x, t) in enumerate(joyaux): a = i * 2.4 + .6; L += [(np.cos(a) * rayon * .8, haut * x, np.sin(a) * rayon * .8, pas * 1.5, pas * 1.5, pas * 1.5, t, 35 * i), (np.cos(a) * rayon * .8, haut * x + pas * 1.5, np.sin(a) * rayon * .8, pas * .9, pas * .35, pas * .9, np.clip(np.array(t) * 1.35 + .08, 0, 1), 35 * i)]
    return [("corps", "SmoothPlastic", *caisses(L, .05))]

def enseigne():
    """Grande pièce d'or carrée au-dessus de la porte de la boutique."""
    from cubes import caisses
    o, d, c, r = (.98, .77, .24), (.84, .58, .14), (1, .88, .46), (.62, .1, .12); L = []
    for l, h, z, k in ((3.4, 6.4, .8, d), (5.0, 5.4, .8, d), (6.0, 3.6, .8, d), (3.0, 5.7, 1.0, o), (4.4, 4.8, 1.0, o), (5.3, 3.1, 1.0, o)): L.append((0, 18.4 - h / 2, 11.75, l, h, z, k))
    L += [(0, 17.45, 11.75, 1.9, 1.9, 1.3, d), (0, 17.7, 11.75, 1.4, 1.4, 1.4, r)]
    L += [(x, 18.4 + y - h / 2, 11.75, l, h, 1.24, c) for x, y, l, h in ((0, 1.9, 1.5, .4), (0, -1.9, 1.5, .4), (1.95, 0, .4, 1.5), (-1.95, 0, .4, 1.5), (0, 1.9, .4, 1.1), (0, -1.9, .4, 1.1))]
    return caisses(L, .04)

def panneau_vip():
    """Panneau VIP suspendu : lettres d'or en gros pixels sur fond bleu nuit, cadre rouge, petit toit."""
    from cubes import caisses
    o, d, c, r, n, t = (.98, .77, .24), (.84, .58, .14), (1, .88, .46), (.76, .15, .15), (.17, .2, .38), (.27, .33, .56)
    L = [(0, .55, 0, 9.6, 4.7, .7, r), (0, .95, .1, 8.8, 3.9, .7, d), (0, 1.12, .14, 8.46, 3.56, .7, n)]
    lettres = ("XX...XX.XXX.XXXXX.", "XX...XX.XXX.XX..XX", "XX...XX.XXX.XX..XX", ".XX.XX..XXX.XXXXX.", ".XX.XX..XXX.XX....", "..XXX...XXX.XX....", "...X....XXX.XX....")
    for i, l in enumerate(lettres):
        j = 0
        while j < 18:
            if l[j] == "X":
                k = j
                while k < 18 and l[k] == "X": k += 1
                L.append(((j + k) / 2 * .4 - 3.6, 3.98 - i * .4, .5, (k - j) * .4, .4, .5, c if i == 0 else o)); j = k
            else: j += 1
    L += [(0, 5.25, 0, 10.0, .3, 1.5, o), (0, 5.55, 0, 10.5, .4, 1.6, t), (0, 5.95, 0, 9.2, .3, 1.0, t), (0, 6.25, 0, 8.6, .22, .5, o), (0, 5.8, .55, 1.3, 1.3, .5, o), (0, 6.05, .66, .8, .8, .5, r)]
    L += [(x * 5.0, 5.9, 0, .45, .55, .8, o) for x in (-1, 1)] + [(x * 3, 6.3, 0, .3, 1.5, .3, r) for x in (-1, 1)] + [(x * 3.9, 0, 0, .5, .55, .5, r) for x in (-1, 1)] + [(x * 4.35, y, .42, .32, .32, .3, o) for x in (-1, 1) for y in (.8, 4.68)]
    return [("corps", "SmoothPlastic", *caisses(L, .05))]

def pin():
    """Pin taillé : tronc coudé, plateaux de feuillage étagés."""
    from cubes import caisses
    g = np.random.default_rng(11); e, L = (.46, .32, .25), []
    for y, x, z, l in ((0, 0, 0, 2.1), (2.2, .35, .1, 1.7), (4.4, .95, .25, 1.45), (6.6, 1.45, .25, 1.25), (8.8, 1.2, 0, 1.05), (11, .6, -.1, .85), (13.2, .2, 0, .65)): L.append((x, y, z, l, 2.35, l, np.array(e) * g.uniform(.92, 1.08)))
    for s in ((1.1, 0, 0), (-1, 0, .6), (0, 0, -1.1)): L.append((*s, 1.1, .7, 1.1, e, 20))
    for x, y, z, l in ((4.4, 6.3, .8, 6.6), (-3.2, 8.2, -1.1, 6.2), (1.3, 9.9, 3, 5.6), (3.1, 11.5, -1.4, 5.4), (-1.5, 13, .7, 5), (.3, 15, 0, 4.4)):
        d = np.hypot(x, z); L.append((x / 2 + .4, y - .7, z / 2, abs(x) + .3, .5, .5, e, 0)); c = np.array([.30, .50, .27]) * g.uniform(.92, 1.1)
        L += [(x, y - .3, z, l, .75, l * .8, c * .78), (x + .2, y + .4, z, l * .8, .7, l * .64, c), (x - .2, y + 1.05, z + .1, l * .5, .6, l * .42, c * 1.16)]
        for _ in range(3): a = g.uniform(0, 6.28); L.append((x + np.cos(a) * l * .44, y - .1, z + np.sin(a) * l * .34, l * .3, .75, l * .3, c * g.uniform(.85, 1.1)))
    return [("corps", "SmoothPlastic", *caisses(L, 0))]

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
    """Bord de rue : 12 studs de briques 1 x 3, deux gris en alternance, posées le long de x."""
    from cubes import caisses
    return [("bord", "SmoothPlastic", *caisses([(i * 3 - 4.5, 0, 0, 2.94, .5, .95, ((.60, .57, .58), (.70, .67, .66))[i % 2]) for i in range(4)], .06))]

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
        import cubes
        if nom not in GARDER:
            mot, pas = CUBES.get(nom, ("?", 0)); petits = [x for x in L if mot in x[0] and not x[1]]; reste = [x for x in L if not any(x is y for y in petits)]
            if petits:
                r = np.random.default_rng(3); S = [cubes.semer(x[2], x[3], x[4], x[5], 40 / pas ** 2, r, 900000) for x in petits]
                v, t, k = cubes.cailler(np.vstack([a[0] for a in S]), np.vstack([a[2] for a in S]), pas, bruit=.0 if nom in STATUES else .04, lisse=.8 if nom in STATUES else 0, teintes=STATUES.get(nom, 7)); v, t = cubes.reunir_sommets(v, t); pieces.append(("corps", "SmoothPlastic", v, t, cubes.ton(k, 1.1)))
            if nom == "Boutique":
                def garde(x):
                    l, n = cubes.ilots(x[2], x[3]); p = [x[2][x[3][l == i]].reshape(-1, 3) for i in range(n)]
                    ok = np.array([not (np.abs(q[:, 0]).max() < 2.6 and q[:, 1].min() > 14.8 and q[:, 2].min() > 10.9) for q in p]); return (*x[:3], x[3][ok[l]], *x[4:])
                reste = [garde(x) if x[0].endswith("Enseigne") else x for x in reste]
            if reste:
                X = cubes.batir([(x[2], x[3], x[4], x[5], x[1]) for x in reste], max(300, BUDGET[nom] - sum(len(p[3]) for p in pieces)))[0]
                if len(X[0][1]): pieces.append(("corps", "SmoothPlastic", *X[0]))
                if nom == "Boutique": a, b = pieces[-1], enseigne(); pieces[-1] = (*a[:2], np.vstack([a[2], b[0]]), np.vstack([a[3], b[1] + len(a[2])]), np.vstack([a[4], b[2]]))
                if len(X[1][1]): pieces.append(("lueur", "Neon", *X[1]))
            if len(pieces) > 1 and pieces[1][1] == pieces[0][1]:  # une seule pièce par matière
                a, b = pieces[:2]; pieces[:2] = [(a[0], a[1], np.vstack([a[2], b[2]]), np.vstack([a[3], b[3] + len(a[2])]), np.vstack([a[4], b[4]]))]
            return finir(nom, pieces, d)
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

GARDER = ("Socle", "Bassin")  # déjà plats
FAITS = dict(Erable=erable)
DIRECTS = dict(PaveA=lambda: pavage(1), PaveB=lambda: pavage(2), PaveC=lambda: pavage(5), Bordure=bordure, PlaceRonde=place_ronde, Tatami=tatami, Pin=pin, LanternePierre=lanterne, LionA=lambda: lion(True), LionB=lambda: lion(False), ChatFortune=chat, LanternePapier=lanterne_rue, PanneauVIP=panneau_vip, Banniere=banniere, TasPiecesA=lambda: tas(1.4, 1.7, [(.3, (.2, .5, .9))], 1), TasPiecesB=lambda: tas(2.4, 3.6, [(.25, (.82, .16, .2)), (.4, (.2, .5, .9))], 2), TasPiecesC=lambda: tas(4.4, 6.9, [(.2, (.2, .5, .9)), (.35, (.82, .16, .2)), (.5, (.2, .7, .45)), (.1, (.62, .32, .82))], 3))
if __name__ == "__main__":
    os.makedirs(ICI + "/sortie", exist_ok=True)
    with Pool(4, maxtasksperchild=8) as p:
        for x in p.imap_unordered(faire, [n for n in dict.fromkeys([*BUDGET, *DIRECTS]) if not sys.argv[1:] or n in sys.argv[1:]]): print(*x, flush=True)
