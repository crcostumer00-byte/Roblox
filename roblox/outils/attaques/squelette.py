"""Squelette R15 standard de Roblox : poses clés -> cinématique inverse -> une rotation par articulation.
Repère : origine au sol sous le joueur, x à droite, y en haut, le mur est vers -z (face du mur à z = -3.4)."""
import numpy as np

ORDRE = ["Root", "Waist", "Neck", "RightShoulder", "RightElbow", "RightWrist", "LeftShoulder", "LeftElbow", "LeftWrist",
         "RightHip", "RightKnee", "RightAnkle", "LeftHip", "LeftKnee", "LeftAnkle"]
# articulation : (pièce parente, pièce, attache sur la parente, attache sur la pièce)
ART = {
    "Root": ("HumanoidRootPart", "LowerTorso", (0, -1, 0), (0, -.2, 0)),
    "Waist": ("LowerTorso", "UpperTorso", (0, .2, 0), (0, -.8, 0)),
    "Neck": ("UpperTorso", "Head", (0, .8, 0), (0, -.6, 0)),
}
for c, s in (("Right", 1), ("Left", -1)):
    ART[c+"Shoulder"] = ("UpperTorso", c+"UpperArm", (s, .563, 0), (-.5*s, .394, 0))
    ART[c+"Elbow"] = (c+"UpperArm", c+"LowerArm", (0, -.334, 0), (0, .259, 0))
    ART[c+"Wrist"] = (c+"LowerArm", c+"Hand", (0, -.526, 0), (0, .15, 0))
    ART[c+"Hip"] = ("LowerTorso", c+"UpperLeg", (.5*s, -.2, 0), (0, .421, 0))
    ART[c+"Knee"] = (c+"UpperLeg", c+"LowerLeg", (0, -.401, 0), (0, .379, 0))
    ART[c+"Ankle"] = (c+"LowerLeg", c+"Foot", (0, -.596, 0), (0, .102, 0))
TAILLES = {"UpperTorso": (2, 1.6, 1), "LowerTorso": (2, .4, 1), "Head": (1.2, 1.2, 1.2)}
for c in ("Right", "Left"):
    TAILLES |= {c+"UpperArm": (1, 1.169, 1), c+"LowerArm": (1, 1.052, 1), c+"Hand": (1, .3, 1), c+"UpperLeg": (1, 1.217, 1), c+"LowerLeg": (1, 1.193, 1), c+"Foot": (1, .3, 1)}
BRAS, AVANT, CUISSE, TIBIA = .728, .785, .822, .975
EPAULE = .1  # l'attache du bras est décalée de .5 vers l'intérieur : l'axe du bras passe à x = 1.5

V = lambda *a: np.array(a, float)
n = lambda v: v/max(np.linalg.norm(v), 1e-9)
def eul(lacet, tang=0, roul=0):
    a, b, c = np.radians((lacet, tang, roul)); ca, sa, cb, sb, cc, sc = np.cos(a), np.sin(a), np.cos(b), np.sin(b), np.cos(c), np.sin(c)
    return np.array([[ca, 0, sa], [0, 1, 0], [-sa, 0, ca]]) @ np.array([[1, 0, 0], [0, cb, -sb], [0, sb, cb]]) @ np.array([[cc, -sc, 0], [sc, cc, 0], [0, 0, 1]])
def quat(m):
    k = np.array([[m[0, 0]-m[1, 1]-m[2, 2], 0, 0, 0], [m[0, 1]+m[1, 0], m[1, 1]-m[0, 0]-m[2, 2], 0, 0], [m[0, 2]+m[2, 0], m[1, 2]+m[2, 1], m[2, 2]-m[0, 0]-m[1, 1], 0], [m[2, 1]-m[1, 2], m[0, 2]-m[2, 0], m[1, 0]-m[0, 1], m.trace()]])/3
    q = np.linalg.eigh(k)[1][:, -1]; return q if q[3] >= 0 else -q

def membre(orig, cible, pole, l1, l2, sens):
    """deux os : renvoie les rotations du haut et du bas. sens = 1 pour un coude, -1 pour un genou."""
    v = cible-orig; d = np.linalg.norm(v); u = n(v); d = np.clip(d, abs(l1-l2)+.05, (l1+l2)*.9995)
    e = pole-u*(pole@u); e = n(e) if np.linalg.norm(e) > 1e-4 else n(np.cross(u, V(1, 0, .01)))
    a = np.arccos(np.clip((l1*l1+d*d-l2*l2)/(2*l1*d), -1, 1)); d1 = u*np.cos(a)+e*np.sin(a); d2 = n(u*d-d1*l1)
    x = n(np.cross(e, u))*sens
    def rep(di): y = -di; z = n(np.cross(x, y)); return np.stack([np.cross(y, z), y, z], 1)
    return rep(d1), rep(d2)

def resoudre(p):
    """p : pose { bassin, bR, tR, hR, mD, mG, cD, cG, pD, pG, fD, fG, gD, gG } -> (décalage du bassin, rotations locales)"""
    Rb, Rt, Rh = eul(*p["bR"]), eul(*p["tR"]), eul(*p["hR"]); bas = p["bassin"]
    taille = bas+Rb @ V(0, .4, 0); torse = taille+Rt @ V(0, .8, 0)
    M = {"Root": Rb, "Waist": Rt, "Neck": Rh}; L = {"Root": Rb, "Waist": Rb.T @ Rt, "Neck": Rt.T @ Rh}
    for c, s, m, co, f, r, g in (("Right", 1, "mD", "cD", "pD", "fD", "gD"), ("Left", -1, "mG", "cG", "pG", "fG", "gG")):
        ep = torse+Rt @ V(s, .563, 0); cible = torse+Rt @ p[m]
        for _ in range(4):  # l'axe du bras est à .5 de l'épaule : on corrige la cible
            A, B = membre(ep, cible, Rt @ p[co], BRAS, AVANT, 1); vrai = ep+A @ V(.5*s, -BRAS, 0)+B @ V(0, -AVANT, 0); cible = cible+(torse+Rt @ p[m]-vrai)
        L[c+"Shoulder"], L[c+"Elbow"], L[c+"Wrist"] = Rt.T @ A, A.T @ B, np.eye(3)
        ha = bas+Rb @ V(.5*s, 0, 0); Rf = eul(*p[r]); pied = p[f].copy()
        pied[1] = max(pied[1], -min((Rf @ V(x, -.252, z))[1] for x in (-.5, .5) for z in (-.5, .5)))  # la semelle reste au-dessus du sol
        A, B = membre(ha, pied, eul(p[r][0]) @ p[g], CUISSE, TIBIA, -1)
        L[c+"Hip"], L[c+"Knee"], L[c+"Ankle"] = Rb.T @ A, A.T @ B, B.T @ Rf
    return bas-V(0, 2, 0), L

def pieces(dec, L, racine=V(0, 3, 0)):
    """positions et rotations de toutes les pièces (même formule que Motor6D)"""
    P = {"HumanoidRootPart": (racine, np.eye(3))}
    for a in ORDRE:
        pa, pi, c0, c1 = ART[a]; p, R = P[pa]; R2 = R @ L[a]; o = p+R @ (V(*c0)+(dec if a == "Root" else 0)); P[pi] = (o-R2 @ V(*c1), R2)
    return P

EASE = {"lin": lambda u: u, "in": lambda u: u**2.2, "in2": lambda u: u*u, "out": lambda u: 1-(1-u)**3, "io": lambda u: u*u*(3-2*u),
        "snap": lambda u: 1-(1-u)**5, "dep": lambda u: 1+2.2*(u-1)**3+1.2*(u-1)**2, "fixe": lambda u: 0*u}
