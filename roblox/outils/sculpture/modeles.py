"""python3 modeles.py [début de nom…] : sculpte les modèles en parallèle, écrit src/modeles/<nom>.txt (jeu) et sortie/<nom>.npz (rendus)."""
import json, os, sys, time, traceback
from multiprocessing import Pool
ICI = os.path.dirname(os.path.abspath(__file__)); SRC = os.path.join(ICI, "../../src/modeles")
D = json.load(open(ICI + "/sortie/formes.json"))

def formes(nom):
    from sculpter import Forme
    d = D[nom]; r = []
    for p in d["pieces"]:
        fini = {"Neon": "Neon"}.get(p["m"], p["m"] if d["genre"] != "creature" else "SmoothPlastic")
        f = Forme(p["f"], p["s"], p["cf"], p["c"], fini, "")
        f.oeil = d["genre"] == "creature" and max(p["c"]) < .2 and max(p["s"]) < 1.6
        r.append(f)
    return r

def feuiller(nom, f):
    """Les gros feuillages deviennent des touffes : petites boules semées sur leur surface."""
    import numpy as np
    from sculpter import Forme, rayons
    gros = [x for x in f if x.f == "Sphere" and x.mat not in ("Neon", "SmoothPlastic") and x.t.max() > 3]
    if not gros: return f, None
    r = np.random.default_rng(sum(map(ord, nom)))
    for x in gros:
        for d in rayons(int(6 + x.t.max() * 1.8)):
            d = d + r.normal(0, .12, 3); d /= np.linalg.norm(d); e = r.uniform(1.3, 2.1) * (1.25 if x.t.max() > 6 else 1)
            p = x.o + x.R @ (d * x.t / 2 * .97)
            f.append(Forme("Sphere", (e * 1.25, e, e * 1.25), [*p, *np.eye(3).ravel()], x.c, x.mat, x.nom, .12))
    s = lambda P, a, b, c, o: np.sin(P @ np.array([a, b, c], np.float32) + o)
    relief = lambda P: (.09 * s(P, 3.1, 2.2, 1.7, 0) * s(P, -1.9, 3.3, 2.6, 1)).astype(np.float32)
    return f, lambda g: relief if g[0].mat == gros[0].mat else None

def faire(nom):
    try:
        import numpy as np, falaises, gants, monstres
        from sculpter import sculpter
        from format import ecrire, reunir
        d = time.time()
        a_part = falaises.LISTE | gants.LISTE | monstres.LISTE
        if nom in a_part: r = a_part[nom]()
        else:
            g = D[nom]["genre"]
            f = formes(nom); b = None
            if g == "plante": f, b = feuiller(nom, f)
            r = sculpter(f, bruit=b, **{"creature": dict(budget=2600), "plante": dict(budget=2400 if b else 1400, portee=3)}[g])
        r = reunir(r, nom[0].isdigit())
        n = ecrire(f"{SRC}/{nom}.txt", r)
        np.savez_compressed(f"{ICI}/sortie/{nom}.npz", n=len(r), **{f"{k}_{i}": x for i, p in enumerate(r) for k, x in zip(("nom", "mat", "c", "v", "t", "s"), p)})
        return nom, len(r), *n, round(time.time() - d, 1)
    except Exception:
        return nom, "ECHEC", traceback.format_exc()

if __name__ == "__main__":
    import falaises, monstres
    os.makedirs(SRC, exist_ok=True)
    tous = [*falaises.LISTE, *monstres.LISTE, *D]
    noms = [n for n in tous if not sys.argv[1:] or any(n.startswith(x) for x in sys.argv[1:])]
    with Pool(4) as p:
        for x in p.imap_unordered(faire, noms): print(*x, flush=True)
