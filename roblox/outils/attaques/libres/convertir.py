"""Animations libres de droits -> squelette R15 du jeu, puis écriture de src/partage/Mouvements.luau (sources : voir README.md de ce dossier).
Usage : python3 convertir.py dossier_des_sources
On recopie l'orientation de chaque os par rapport à sa pose en T ; le bassin est ensuite recalé pour que les semelles touchent le sol."""
import json, os, pickle, sys
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from squelette import ORDRE, TAILLES, pieces, quat

IPS = 30
I3 = np.eye(3)
F = np.diag([-1., 1, -1])                                   # les modèles glb regardent +z, Roblox -z
ZY = np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0.]])          # squelettes enregistrés couchés
BL = np.array([[-1, 0, 0], [0, 0, 1], [0, 1, 0.]])          # Blender -> Roblox
rz = lambda s: np.array([[0, -s, 0], [s, 0, 0], [0, 0, 1.]])  # bras en T -> bras le long du corps
norme = lambda m: m/np.linalg.norm(m, axis=0)
def mat(q):
    x, y, z, w = np.array(q)/np.linalg.norm(q)
    return np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)], [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)], [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]])
PERE = {"Root": None, "Waist": "Root", "Neck": "Waist"}
for c in ("Right", "Left"): PERE |= {c+"Shoulder": "Waist", c+"Elbow": c+"Shoulder", c+"Wrist": c+"Elbow", c+"Hip": "Root", c+"Knee": c+"Hip", c+"Ankle": c+"Knee"}

class Glb:
    """noms : os pour bassin, torse, tête, bras, avant-bras, main, cuisse, tibia, pied, puis suffixes droite et gauche"""
    def __init__(s, f, noms, couche):
        d = json.load(open(f)); s.n, s.clips, s.noms = d["noeuds"], d["clips"], noms; s.pere = {e: i for i, x in enumerate(s.n) for e in x["enfants"]}; s.i = {x["nom"]: i for i, x in enumerate(s.n)}
        s.repos = {}
        for p in d["peaux"]:
            for k, o in enumerate(p["os"]):
                m = np.linalg.inv(np.array(p["ibm"][16*k:16*k+16]).reshape(4, 4).T); s.repos[o] = (ZY if couche else I3) @ norme(m[:3, :3])
        s.jambe = np.linalg.norm(s.monde(None, 0)[noms[6]+noms[9]][1]-s.monde(None, 0)[noms[7]+noms[9]][1])+np.linalg.norm(s.monde(None, 0)[noms[7]+noms[9]][1]-s.monde(None, 0)[noms[8]+noms[9]][1])
    def duree(s, c): return max(max(x["t"]) for x in s.clips[c])
    def monde(s, clip, t):
        loc, W = {}, {}
        for c in s.clips[clip] if clip else []:
            T = np.array(c["t"]); v = np.array(c["v"]).reshape(-1, 4 if c["quoi"] == "rotation" else 3); i = int(np.clip(np.searchsorted(T, t, "right")-1, 0, max(len(T)-2, 0))); j = min(i+1, len(T)-1)
            u = 0 if T[j] == T[i] else np.clip((t-T[i])/(T[j]-T[i]), 0, 1); a, b = v[i], v[j]
            if len(a) == 4 and a @ b < 0: b = -b
            loc[c["noeud"], c["quoi"]] = a+(b-a)*u
        def f(i):
            if i not in W:
                x = s.n[i]; A = mat(loc.get((i, "rotation"), x["r"]))*np.array(loc.get((i, "scale"), x["s"])); P = f(s.pere[i]) if i in s.pere else (I3, np.zeros(3)); W[i] = (P[0] @ A, P[1]+P[0] @ np.array(loc.get((i, "translation"), x["t"])))
            return W[i]
        return {x["nom"]: (norme(f(i)[0]), f(i)[1]) for i, x in enumerate(s.n)}
    def pose(s, clip, t):
        W = s.monde(clip, t); N = s.noms
        D = lambda o: F @ W[o][0] @ s.repos[s.i[o]].T @ F.T
        G = {"Root": D(N[0]), "Waist": D(N[1]), "Neck": D(N[2])}
        for c, su, z in (("Right", N[9], 1), ("Left", N[10], -1)):
            for a, k, C in (("Shoulder", 3, rz(z)), ("Elbow", 4, rz(z)), ("Wrist", 5, rz(z)), ("Hip", 6, I3), ("Knee", 7, I3), ("Ankle", 8, I3)): G[c+a] = D(N[k]+su) @ C
        return G, F @ W[N[0]][1]/s.jambe*1.8

class Capture:
    def __init__(s, f, repos): s.im = pickle.load(open(f, "rb")); s.repos = pickle.load(open(repos, "rb"))
    def pose(s, k):
        k = min(max(k, 0), len(s.im)-1); W = s.im[int(k)]; D = lambda o: BL @ norme(W["Neo_"+o][:3, :3]) @ norme(s.repos["Neo_"+o][:3, :3]).T @ BL.T
        G = {"Root": D("Hips"), "Waist": D("Spine2"), "Neck": D("Head")}
        for c, z in (("Right", 1), ("Left", -1)):
            for a, o, C in (("Shoulder", "Arm", rz(z)), ("Elbow", "ForeArm", rz(z)), ("Wrist", "Hand", rz(z)), ("Hip", "UpLeg", I3), ("Knee", "Leg", I3), ("Ankle", "Foot", I3)): G[c+a] = D(c+o) @ C
        return G, BL @ W["Neo_Hips"][:3, 3]/.8*1.8

def semelle(P, cote=None): return min((p+R @ (np.array((x, -1, z))*np.array(TAILLES[k])/2))[1] for k, (p, R) in P.items() if "Foot" in k and (not cote or cote in k) for x in (-1, 1) for z in (-1, 1))
def locales(G): return {a: (G[PERE[a]].T @ G[a] if PERE[a] else G[a]) for a in ORDRE}
def lisser(v, s, boucle):
    v = np.array(v, float); r = np.arange(-6, 7); w = np.exp(-r**2/(2*s*s)); w /= w.sum(); n = len(v)
    return np.array([sum(w[k]*v[(i+r[k]) % n if boucle else min(max(i+r[k], 0), n-1)] for k in range(13)) for i in range(n)])
def ry(a): c, s = np.cos(a), np.sin(a); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
def moyenne(a, b, u):
    """mélange de deux poses (quaternions)"""
    r = {}
    for k in a: p, q = quat(a[k]), quat(b[k]); q = -q if p @ q < 0 else q; r[k] = mat(p+(q-p)*u)
    return r

def clip(poses, boucle, vol=False, face=None, ampleur=0., air=None):
    """air(u) : part du corps en l'air (le jeu porte le personnage). poses : [(rotations monde, hanches)] -> images [décalage du bassin, quaternions]. vol : garder les deux pieds en l'air quand l'original vole."""
    if face is not None:  # on tourne tout pour que le geste regarde devant
        poses = [({k: face @ m for k, m in G.items()}, face @ h) for G, h in poses]
    L = [locales(G) for G, _ in poses]; H = np.array([h for _, h in poses]); bas = np.array([-semelle(pieces(np.zeros(3), l)) for l in L])
    y = bas
    if vol: brut = H[:, 1]; y = np.maximum(bas, brut+np.min(bas-brut)+.02)
    y = np.maximum(lisser(y, 1.1, boucle), bas-.03) if not vol else lisser(y, .8, boucle)
    if air: y = y*np.array([1-air(i/max(len(L)-1, 1)) for i in range(len(L))])
    xz = H[:, [0, 2]]-lisser(H[:, [0, 2]], 40, boucle) if ampleur else np.zeros((len(L), 2)); im = []; avant = None
    for i, l in enumerate(L):
        q = [quat(l[a]) for a in ORDRE]
        if avant: q = [-k if k @ a < 0 else k for k, a in zip(q, avant)]
        avant = q; im.append((np.array([np.clip(xz[i, 0]*ampleur, -.9, .9), y[i], np.clip(xz[i, 1]*ampleur, -.9, .9)]), q))
    return im

def foulee(m, c, n):
    """distance parcourue pendant un cycle, en studs : vitesse du pied posé"""
    P = []
    for i in range(n): L = locales(m.pose(c, m.duree(c)*i/n)[0]); p = pieces(np.zeros(3), L); P.append([(p[k+"Foot"][0][2], semelle(p, k)) for k in ("Right", "Left")])
    P = np.array(P); v = []
    for i in range(n):
        s = np.argmin(P[i, :, 1]); d = P[(i+1) % n, s, 0]-P[i, s, 0]
        if d > 0: v.append(d)
    return float(np.median(v)*n)

if __name__ == "__main__":
    S = sys.argv[1]; Q = ("Hips", "Chest", "Head", "UpperArm", "LowerArm", "Wrist", "UpperLeg", "LowerLeg", "Foot", ".R", ".L")
    A = Glb(S+"/adv.json", Q, True); B = Glb(S+"/astro.json", (Q[0], "Torso", *Q[2:5], "LowerArm", *Q[6:]), True)
    kata, danse = Capture(S+"/135_02.pkl", S+"/base.pkl"), Capture(S+"/85_14.pkl", S+"/base.pkl")
    C = {}
    def cycle(m, c, vol):
        d = m.duree(c); n = round(d*IPS); dz = [(lambda p: p["RightFoot"][0][2]-p["LeftFoot"][0][2])(pieces(np.zeros(3), locales(m.pose(c, d*i/n)[0]))) for i in range(n)]
        k = int(np.argmin(dz)); return clip([m.pose(c, d*((i+k) % n)/n) for i in range(n)], True, vol), foulee(m, c, n)  # image 0 : pied droit devant
    une = lambda m, c, a=0, b=None, v=1: [m.pose(c, min(t, m.duree(c))) for t in np.arange(a, (b or m.duree(c))+1e-6, v/IPS)]
    n = round(A.duree("Idle_Neutral")*IPS); C["Repos"] = (clip([A.pose("Idle_Neutral", A.duree("Idle_Neutral")*i/n) for i in range(n)], True), True, 0)
    for nom, c, v, f in (("Marche", "Walk", False, 6.2), ("Course", "Run", True, 11.5)): C[nom] = (cycle(A, c, v)[0], True, f)  # foulée réglée à l'œil : les jambes d'un R15 sont trop courtes pour la vraie
    C["Saut"] = (clip(une(B, "Jump"), False, air=lambda u: min(1, u*2.5)), False, 0)
    n = round(B.duree("Jump_Idle")*IPS); C["Chute"] = (clip([B.pose("Jump_Idle", B.duree("Jump_Idle")*i/n) for i in range(n)], True, air=lambda u: 1), True, 0)
    C["Reception"] = (clip(une(B, "Jump_Land"), False, air=lambda u: max(0, 1-u*4)), False, 0)
    for nom, c in (("PoingD", "Punch_Right"), ("PoingG", "Punch_Left"), ("PiedD", "Kick_Right"), ("PiedG", "Kick_Left")): C[nom] = (clip(une(A, c), False), False, 0)
    def mocap(m, a, b, pas=1, ampleur=.5):
        G = m.pose(a)[0]["Root"]; av = G @ np.array([0, 0, -1.]); face = ry(-np.arctan2(-av[0], -av[2])); fin = 12
        P = [m.pose(k) for k in range(a, b, pas)]; P = [(P[i][0] if i < len(P)-fin else moyenne(P[i][0], P[i-len(P)+fin][0], 0), P[i][1]) for i in range(len(P))]
        im = clip(P, False, False, face, ampleur); im0 = im[0]  # la fin revient au début
        for i in range(fin):
            u = (i+1)/fin; u = u*u*(3-2*u); d, q = im[len(im)-fin+i]; im[len(im)-fin+i] = (d+(im0[0]-d)*u, [k+((z if k @ z >= 0 else -z)-k)*u for k, z in zip(q, im0[1])])
        return im
    C["Kata"] = (mocap(kata, 126, 470), True, 0); C["Danse"] = (mocap(danse, 14, 292), True, 0)
    f3 = lambda x: ("%.3f" % x).rstrip("0").rstrip(".").replace("0.", ".", 1) if 5e-4 <= abs(x) < 1 else ("%.3f" % x).rstrip("0").rstrip(".") if abs(x) >= 5e-4 else "0"
    T = ["-- GENERE par outils/attaques/libres/convertir.py : ne pas modifier a la main. Animations libres de droits, sources dans outils/attaques/libres/README.md.",
         "-- Par clip : boucle, foulee (studs par cycle), puis une chaîne : décalage du bassin (3) et un quaternion (4) par articulation, image après image.", "return {", f"\tips = {IPS},", "\tclips = {"]
    for nom, (im, b, fo) in C.items():
        print(nom, len(im), "images", "foulée %.2f" % fo, "bassin y %.2f..%.2f" % (min(i[0][1] for i in im), max(i[0][1] for i in im)))
        T.append(f"\t\t{nom} = {{ boucle = {'true' if b else 'false'}, foulee = {fo:.2f}, images = \""+" ".join(f3(x) for d, q in im for x in (*d, *(v for k in q for v in k/np.linalg.norm(k))))+"\" },")
    T += ["\t},", "}", ""]; f = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../src/partage/Mouvements.luau"); open(f, "w").write("\n".join(T)); print(os.path.getsize(f)//1024, "Ko")
    pickle.dump({k: v[0] for k, v in C.items()}, open(S+"/r15.pkl", "wb"))
