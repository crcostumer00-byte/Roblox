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
    """Les gros feuillages deviennent des amas de cubes, clairs en haut, foncés en bas."""
    import numpy as np
    from sculpter import Forme
    r = np.random.default_rng(sum(map(ord, nom))); s = []
    for x in f:
        s.append(x)
        if x.f != "Sphere" or x.mat in ("Neon", "SmoothPlastic") or x.t.max() <= 3: continue
        for d in ((1, .1, .3), (-1, 0, -.4), (.35, -.1, 1), (-.3, .05, -1), (.25, .75, .2), (-.35, .7, -.25), (.1, -.7, .5)):
            d = np.array(d) + r.normal(0, .12, 3); e = r.uniform(.34, .5) * x.t; q = 1 + .13 * d[1] + r.uniform(-.05, .05)
            s.append(Forme("Block", np.maximum(e, .5), [*(x.o + x.R @ (d * x.t * .36)), *x.R.ravel()], np.clip(np.array(x.c) * q, 0, 1), x.mat, x.nom))
    return s

def faire(nom):
    try:
        import numpy as np, falaises, gants, monstres
        from sculpter import sculpter
        from format import ecrire, reunir
        d = time.time()
        import cubes
        a_part = falaises.LISTE | gants.LISTE | monstres.LISTE
        if nom in a_part: r = a_part[nom]()
        else:
            g = D[nom]["genre"]
            f = formes(nom)
            if g == "plante": f = feuiller(nom, f)
            r = cubes.cubiser(f)
        r = reunir(r, nom[0].isdigit())
        n = ecrire(f"{SRC}/{nom}.txt", r)
        np.savez_compressed(f"{ICI}/sortie/{nom}.npz", n=len(r), **{f"{k}_{i}": x for i, p in enumerate(r) for k, x in zip(("nom", "mat", "c", "v", "t", "s"), p)})
        return nom, len(r), *n, round(time.time() - d, 1)
    except Exception:
        return nom, "ECHEC", traceback.format_exc()

if __name__ == "__main__":
    import falaises, monstres
    os.makedirs(SRC, exist_ok=True)
    tous = [*falaises.LISTE, *monstres.LISTE, *(n for n in D if D[n]["genre"] != "creature")]  # créatures : brainrot.py
    noms = [n for n in tous if not sys.argv[1:] or any(n.startswith(x) for x in sys.argv[1:])]
    with Pool(4) as p:
        for x in p.imap_unordered(faire, noms): print(*x, flush=True)
