"""Atelier des monstres géants (raretés LEGENDARIO et DIVINO) : boîtes dessinées à la main, réparties sur des os que client/Squelette anime.
Repère : y en haut, sol à y = 0, la gueule vers -z, 14 à 20 unités de haut (un joueur en fait 2,5). Couleurs « #rrggbb ».

with k.os("tete", (0, 9, -2)):  ouvre un os. L'origine devient son articulation ; tout ce qu'on dessine dedans bouge avec lui,
et un os ouvert dedans est son enfant. Le nom décide du mouvement (voir NOMS).
python3 colosse.py [id…] : écrit sortie/<id>.npz et <id>.os.json, puis (briques.py) src/modeles/<id>.txt et src/client/Squelettes.luau."""
import json, os, sys, time, traceback
from contextlib import contextmanager
from multiprocessing import Pool
import numpy as np
from bete import Bete, h, mel, peindre, BLANC, NOIR, OR
ICI = os.path.dirname(os.path.abspath(__file__)); SRC = os.path.join(ICI, "../../src")
LISTE = {}
NOMS = """tete, tete2… : regarde autour, se dresse au rugissement | machoire, machoire2… : s'ouvre (enfant de sa tête)
cou1, cou2… : chaîne qui ondule | brasG brasD : balance et se lève au rugissement ; avantG avantD : coude ; mainG mainD : poignet ; pinceG pinceD : doigt mobile
aileG aileD : bat ; aile2G aile2D : bout de l'aile, en retard | queue1, queue2… : chaîne qui ondule | patteG1 patteD1 patteG2… : pattes, petit pas sur place
tent1_1, tent1_2… tent8_3 : tentacules (numéro, rang dans la chaîne) | ronde1… : tourne autour de l'axe vertical du corps
torse : respire (enfant de corps) | corps : la racine, toujours là"""
def monstre(nom):
    def f(g): LISTE[nom] = g; return g
    return f

class Monstre(Bete):
    def __init__(s, nom):
        super().__init__(nom); s.nom = nom; s.squelette = {"corps": (None, np.zeros(3), np.eye(3))}; s.actuel = "corps"; s.boites = []; s.marques = {}
    @contextmanager
    def os(s, nom, p=(0, 0, 0), r=(0, 0, 0)):
        """Os nom, articulé en p (repère courant), tourné de r degrés. Enfant de l'os ouvert."""
        avant = s.actuel
        with s.en(*p, r):
            if nom not in s.squelette: s.squelette[nom] = (avant, s.o.copy(), s.R.copy())
            s.actuel = nom; s._noter(avant); yield s; s._noter(nom)
        s.actuel = avant
    def _noter(s, nom):  # les boîtes dessinées depuis le dernier passage appartiennent à cet os
        n = len(s.L) - len(s.boites); s.boites += [nom] * n
    def marque(s, nom, x=0, y=0, z=0):
        """Point pour les effets : gueule, coeur, lame, dard, main… (suit l'os ouvert)."""
        s.marques[nom] = (s.actuel, (s.o + s.R @ np.array([x, y, z], float)).tolist())
    # ------------------------------------------------ volumes
    def masse(s, x, y, z, l, ha, p, c, r=(0, 0, 0), k=.7, **q):
        """Gros volume presque rond : trois boîtes croisées. k : part des côtés rabattue."""
        for a, b, d in ((1, k, k), (k, 1, k), (k, k, 1), (.88, .88, .88)): s.b(x, y, z, l * a, ha * b, p * d, c, r, **q)
        return s
    def pointe(s, a, b, g, c, bout=.12, neon=False, cotes=1, **q):
        """Pointe droite de a vers b : croc, épine, cristal."""
        a, b = np.array(a, float), np.array(b, float); e = b - a; l = np.linalg.norm(e); e = e / l; w = np.array([1., 0, 0]) if abs(e[0]) < .9 else np.array([0, 0, 1.]); u = np.cross(w, e); u /= np.linalg.norm(u); w = np.cross(e, u)
        for i in range(cotes):
            t = np.pi / 4 * i; R = np.stack([w * np.cos(t) + u * np.sin(t), e, u * np.cos(t) - w * np.sin(t)], 1)
            s.L.append((s.o + s.R @ ((a + b) / 2), s.R @ R, np.array([g, l, g]) / 2, h(c), q.get("m"), None if q.get("c2") is None else h(q["c2"]), neon, (1, bout), q.get("px")))
    def corne(s, pts, g, c, bout=.12, n=None, anneaux=None, neon=False, m=None, c2=None):
        """Corne, griffe courbe, liane : segments de plus en plus fins le long d'une courbe. anneaux : couleur des bagues."""
        P = np.array(pts, float); t = np.linspace(0, len(P) - 1, 60); i = np.minimum(t.astype(int), len(P) - 2); f = (t - i)[:, None]; G = lambda j: P[np.clip(j, 0, len(P) - 1)]
        Q = .5 * (2 * G(i) + (G(i + 1) - G(i - 1)) * f + (2 * G(i - 1) - 5 * G(i) + 4 * G(i + 1) - G(i + 2)) * f ** 2 + (3 * G(i) - G(i - 1) - 3 * G(i + 1) + G(i + 2)) * f ** 3)
        L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1))]; n = n or int(np.clip(L[-1] / (g * .9), 2, 9))
        for k in range(n):
            a, b = [np.array([np.interp(u * L[-1] / n, L, Q[:, j]) for j in range(3)]) for u in (k, k + 1)]; g0, g1 = [g + (bout - g) * (k + q) / n for q in (0, 1)]; e = (b - a) / np.linalg.norm(b - a)
            s.pointe(a - e * g0 * .18, b + e * g1 * .18, g0, c, g1 / g0, neon, m=m, c2=c2)
            if anneaux and k < n - 1: s.pointe(b - e * g1 * .16, b + e * g1 * .16, g1 * 1.22, anneaux, 1)
    def griffes(s, x, y, z, n, large, l, c, g=.42, plonge=.55, neon=False):
        """n griffes côte à côte, vers l'avant (-z) puis vers le bas."""
        for i in range(n): X = x + (i - (n - 1) / 2) * large / max(1, n - 1) if n > 1 else x; s.corne([(X, y, z), (X, y + .06 * l, z - l * .55), (X, y - l * plonge, z - l)], g, c, .08, 3, neon=neon)
    def dents(s, x0, x1, y, z, n, l, c="#f6efdc", bas=True, g=None, irreguliere=True):
        """Rangée de crocs entre x0 et x1. bas : vers le bas (mâchoire du haut)."""
        for i in range(n): u = i / max(1, n - 1); k = 1 if not irreguliere else (1.35 if i in (1, n - 2) else .75 + .25 * (i % 2)); X = x0 + (x1 - x0) * u; s.pointe((X, y, z), (X, y - l * k if bas else y + l * k, z), g or abs(x1 - x0) / n * .8, c, .1)
    def dents_cote(s, x, y, z0, z1, n, l, c="#f6efdc", bas=True, g=.3):
        """La même sur les deux flancs de la gueule."""
        for i in range(n):
            Z = z0 + (z1 - z0) * i / max(1, n - 1); k = 1.2 if i % 3 == 0 else .8
            for q in (-1, 1): s.pointe((q * x, y, Z), (q * x, y - l * k if bas else y + l * k, Z), g, c, .1)
    def regard(s, y, z, e, t, c, cerne=NOIR, colere=18, x=0):
        """Deux yeux de braise, minces et penchés vers le nez, sous une arcade lourde."""
        for q in (-1, 1): s.b(x + q * e, y, z, t * 1.5, t * .95, .3, cerne, (0, 0, q * colere)); s.b(x + q * e, y, z - .14, t * 1.12, t * .46, .22, c, (0, 0, q * colere), neon=True); s.b(x + q * e, y + t * .52, z - .22, t * 1.7, t * .42, .5, cerne, (0, 0, q * colere))
    def fente(s, pts, g, c, relief=.1):
        """Fissure de lumière posée sur une surface : traits de néon entre des points."""
        for a, b in zip(pts, pts[1:]): s.pointe(a, b, g, c, .8, neon=True)
    def aile(s, cote, doigts, c_os, c_toile, g=.6, pli=1, c2=None, bord=None, m=None, bandes=5, trous=False):
        """Aile de chauve-souris. À ouvrir dans l'os aile<G|D> : l'épaule est à l'origine. cote : -1 gauche, 1 droite (les x sont donnés pour la droite).
        doigts : liste de courbes [(x, y, z)…] du poignet vers le bout, la première est le bord d'attaque ; le poignet est leur point de départ commun.
        pli : à partir de quel doigt la toile reste sur l'os de l'épaule. Rend l'os aile2 fait."""
        M = np.array([cote, 1, 1]); D = [np.array(d, float) * M for d in doigts]; poignet = D[0][0].copy(); lettre = "G" if cote < 0 else "D"
        def lire(P, u): t = u * (len(P) - 1); i = min(int(t), len(P) - 2); return P[i] + (P[i + 1] - P[i]) * (t - i)
        s.corne([(0, 0, 0), tuple(poignet * [.45, .62, .5]), tuple(poignet)], g * 1.5, c_os, g * 1.1, 4)
        def toile(A, B, sens=1):
            for j in range(bandes):
                u0, u1 = .12 + .84 * j / bandes, .12 + .84 * (j + 1) / bandes; a, b = lire(A, (u0 + u1) / 2), lire(B, (u0 + u1) / 2); e = b - a; l = np.linalg.norm(e)
                if l < .15: continue
                if trous and s.r.uniform() < .16 and j > 1: continue
                e /= l; v = (lire(A, u1) + lire(B, u1)) / 2 - (lire(A, u0) + lire(B, u0)) / 2; H = np.linalg.norm(v); w = np.cross(e, v); w /= max(np.linalg.norm(w), 1e-6); v = np.cross(w, e); c = mel(c_toile, c2 or c_toile, j / max(1, bandes - 1))
                if j == bandes - 1:  # dernier rang : la toile finit en pointes, entre deux doigts
                    for q in (-1, 0, 1): s.L.append((s.o + s.R @ ((a + b) / 2 + e * q * l * .33 + v * H * (.12 if q else -.12)), s.R @ np.stack([e, v, w], 1), np.array([l * .35, H * (1.3 if q else .8), .16]) / 2, h(c), m, None, False, (1, .3), None))
                else: s.L.append((s.o + s.R @ ((a + b) / 2), s.R @ np.stack([e, v, w], 1), np.array([l * 1.02, H * 1.04, .16]) / 2, h(c), m, None, False, None, None))
                if bord and j == bandes - 1:
                    for q in (-1, 1): s.L.append((s.o + s.R @ ((a + b) / 2 + e * q * l * .33 + v * H * .72), s.R @ np.stack([e, v, w], 1), np.array([l * .16, H * .5, .24]) / 2, h(bord), None, None, True, (1, .1), None))
        for i in range(len(D) - 1, pli, -1):
            s.corne([tuple(x) for x in D[i]], g * .8, c_os, .16, 4)
        for i in range(pli, len(D) - 1): toile(D[i], D[i + 1])
        with s.os("aile2" + lettre, tuple(poignet)):
            with s.en(*(-poignet)):
                s.masse(*poignet, g * 1.7, g * 1.7, g * 1.7, c_os)
                for i in range(pli + 1): s.corne([tuple(x) for x in D[i]], g * .9, c_os, .16, 5)
                for i in range(pli): toile(D[i], D[i + 1])
                s.corne([tuple(poignet), tuple(poignet + np.array([cote * .3, 1.1, -.5]) * g * 1.6), tuple(poignet + np.array([cote * -.1, 1.9, -1.4]) * g * 1.6)], g * .8, "#efe6cf", .08, 3)
    def chaine(s, nom, pts, g, bout, dessin):
        """Queue, cou, tentacule : un os par segment entre les points. dessin(k, i, n, a, l, g0, g1) dessine le segment, posé le long de -z (a = 0) jusqu'à z = -l.
        Le dernier os reste ouvert : utiliser « with k.chaine(...) » pour y accrocher la tête ou le dard."""
        return s._chaine(nom, [np.array(p, float) for p in pts], g, bout, dessin)
    @contextmanager
    def _chaine(s, nom, P, g, bout, dessin):
        pile = []; n = len(P) - 1; R0 = np.eye(3); base = np.zeros(3)
        for i in range(n):
            e = P[i + 1] - P[i]; l = np.linalg.norm(e); e /= l; z = -e; x = np.cross([0, 1., 0], z); x = np.array([1., 0, 0]) if np.linalg.norm(x) < .05 else x / np.linalg.norm(x); y = np.cross(z, x); R = np.stack([x, y, z], 1)
            if x[0] < -.2: R[:, :2] *= -1  # le dessus reste du même côté quand la chaîne se retourne
            p = R0.T @ (P[i] - base); base = P[i]; loc = R0.T @ R; R0 = R; avant = s.actuel; o, Ro = s.o, s.R
            s.o, s.R = o + Ro @ p, Ro @ loc; s._noter(avant); nm = f"{nom}{i + 1}"; s.squelette[nm] = (avant, s.o.copy(), s.R.copy()); s.actuel = nm; pile.append((avant, o, Ro))
            dessin(s, i, n, 0, l, g + (bout - g) * i / n, g + (bout - g) * (i + 1) / n)
        s.o = s.o + s.R @ np.array([0, 0, -l])
        yield s
        s._noter(s.actuel)
        for avant, o, Ro in reversed(pile): s.actuel, s.o, s.R = avant, o, Ro
    # ------------------------------------------------ fabrication
    def finir(s):
        s._noter("corps"); r = []
        for nom in s.squelette:
            L = [b for b, o in zip(s.L, s.boites) if o == nom]
            if L: r += [(nom, *p[1:]) for p in peindre(L, s.r, .5, (.28, .5, .1))]
        return r

def segment(c, ventre=None, m="ecaille", c2=None, epine=None, bague=None, neon=None):
    """Dessin prêt à l'emploi pour chaine() : tronçon carré, ventre clair dessous, épine dessus."""
    def f(k, i, n, a, l, g0, g1):
        g = (g0 + g1) / 2; k.b(0, 0, -l / 2, g, g * .8, l * 1.12, c, m=m, c2=c2, haut=None); k.b(0, 0, -l / 2, g * .8, g, l * 1.04, c, m=m, c2=c2)
        if ventre: k.b(0, -g * .42, -l / 2, g * .62, g * .26, l * 1.06, ventre)
        if bague: k.b(0, 0, -l * .12, g * 1.12, g * 1.12, l * .16, bague)
        if neon: k.d(g * .5, 0, -l / 2, .1, g * .16, l * .5, neon, neon=True)
        if epine: k.pointe((0, g * .4, -l * .55), (0, g * 1.05, -l * .2), g * .42, epine, .1)
    return f

def charger():
    import importlib
    for f in sorted(os.listdir(ICI)):
        if f.startswith("colosses_") and f.endswith(".py"): importlib.import_module(f[:-3])

def faire(nom):
    try:
        d = time.time(); k = Monstre(nom); LISTE[nom](k); r = k.finir(); os.makedirs(ICI + "/sortie", exist_ok=True)
        np.savez_compressed(f"{ICI}/sortie/{nom}.npz", n=len(r), **{f"{a}_{i}": x for i, p in enumerate(r) for a, x in zip(("nom", "mat", "v", "t", "k"), p)}); v = np.vstack([p[2] for p in r])
        json.dump({"os": [(n, a, o.tolist(), R.tolist()) for n, (a, o, R) in k.squelette.items()], "marques": k.marques, "bas": v.min(0).tolist(), "haut": v.max(0).tolist()}, open(f"{ICI}/sortie/{nom}.os.json", "w"))
        return nom, len(k.L), "boîtes", len(k.squelette), "os", len(r), "pièces", sum(len(p[3]) for p in r), "triangles, de", np.round(v.min(0), 1), "à", np.round(v.max(0), 1), round(time.time() - d, 1), "s"
    except Exception: return nom, "ECHEC", traceback.format_exc()

def squelettes():
    """src/client/Squelettes.luau : les os de tous les monstres (place dans le parent, dans l'ordre parent puis enfant)."""
    T = ["-- Écrit par outils/sculpture/colosse.py : ne pas modifier à la main.", "-- os : { nom, rang du parent (0 : aucun), x, y, z, puis la rotation (9 nombres) }, dans le repère du monstre au repos ; marques : { nom = { rang de l'os, x, y, z } } dans le même repère.", "return {"]
    for f in sorted((f for f in os.listdir(ICI + "/sortie") if f.endswith(".os.json")), key=lambda f: (int(f.split(".")[0][:-1]), f)):
        d = json.load(open(f"{ICI}/sortie/{f}")); noms = [o[0] for o in d["os"]]; g = lambda x: ("%.3f" % x).rstrip("0").rstrip(".").replace("-0", "0") if abs(x) < 5e-4 else ("%.3f" % x).rstrip("0").rstrip(".")
        T.append(f'\t["{f.split(".")[0]}"] = {{\n\t\tos = {{')
        for n, a, o, R in d["os"]: T.append(f'\t\t\t{{ "{n}", {noms.index(a) + 1 if a else 0}, ' + ", ".join(g(x) for x in [*o, *np.array(R).ravel()]) + " },")
        T.append("\t\t},\n\t\tmarques = { " + ", ".join(f'{n} = {{ {noms.index(o) + 1}, {", ".join(g(x) for x in p)} }}' for n, (o, p) in d["marques"].items()) + (" },\n\t\tvolant = true,\n\t}," if f.startswith("10d") else " },\n\t},"))  # le faucheur flotte
    open(SRC + "/client/Squelettes.luau", "w").write("\n".join(T) + "\n}\n")

if __name__ == "__main__":
    import colosse  # même module que celui qu'importent les fichiers colosses_*.py
    colosse.charger(); noms = [n for n in colosse.LISTE if not sys.argv[1:] or n in sys.argv[1:]]
    with Pool(4) as p:
        for x in p.imap_unordered(colosse.faire, noms): print(*x, flush=True)
    colosse.squelettes()
