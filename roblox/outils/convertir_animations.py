"""Convertit des clips glTF (Universal Animation Library, Quaternius, CC0) en
poses R15 pour Roblox. Usage : python3 convertir_animations.py fichier.glb sortie.luau

Principe : rotation monde de chaque os par rapport a la pose en T, ramenee a la pose
de repos R15 (bras le long du corps), puis exprimee par rapport a la piece parente.
"""
import json, struct, sys
import numpy as np

FPS = 30
CLIPS = {"Direct": "Punch_Cross", "Jab": "Punch_Jab"}
# piece R15 : (articulation, piece parente, os glTF)
PIECES = [
    ("LowerTorso", "Root", None, "pelvis"),
    ("UpperTorso", "Waist", "LowerTorso", "spine_03"),
    ("Head", "Neck", "UpperTorso", "Head"),
    ("RightUpperArm", "RightShoulder", "UpperTorso", "upperarm_r"),
    ("RightLowerArm", "RightElbow", "RightUpperArm", "lowerarm_r"),
    ("RightHand", "RightWrist", "RightLowerArm", "hand_r"),
    ("LeftUpperArm", "LeftShoulder", "UpperTorso", "upperarm_l"),
    ("LeftLowerArm", "LeftElbow", "LeftUpperArm", "lowerarm_l"),
    ("LeftHand", "LeftWrist", "LeftLowerArm", "hand_l"),
    ("RightUpperLeg", "RightHip", "LowerTorso", "thigh_r"),
    ("RightLowerLeg", "RightKnee", "RightUpperLeg", "calf_r"),
    ("RightFoot", "RightAnkle", "RightLowerLeg", "foot_r"),
    ("LeftUpperLeg", "LeftHip", "LowerTorso", "thigh_l"),
    ("LeftLowerLeg", "LeftKnee", "LeftUpperLeg", "calf_l"),
    ("LeftFoot", "LeftAnkle", "LeftLowerLeg", "foot_l"),
]

def q2m(q):
    x, y, z, w = np.asarray(q, float) / np.linalg.norm(q)
    return np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)],
                     [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)],
                     [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]])

def m2q(m):
    k = np.array([[m[0,0]-m[1,1]-m[2,2], 0, 0, 0],
                  [m[0,1]+m[1,0], m[1,1]-m[0,0]-m[2,2], 0, 0],
                  [m[0,2]+m[2,0], m[1,2]+m[2,1], m[2,2]-m[0,0]-m[1,1], 0],
                  [m[2,1]-m[1,2], m[0,2]-m[2,0], m[1,0]-m[0,1], m.trace()]]) / 3
    w, v = np.linalg.eigh(k)
    q = v[:, -1]
    return q if q[3] >= 0 else -q

class Glb:
    def __init__(self, chemin):
        b = open(chemin, "rb").read()
        n = struct.unpack("<I", b[12:16])[0]
        self.j = json.loads(b[20:20+n]); self.bin = b[28+n:]
        self.noeuds = self.j["nodes"]
        self.nom = {x.get("name"): i for i, x in enumerate(self.noeuds)}
        self.parent = {c: i for i, x in enumerate(self.noeuds) for c in x.get("children", [])}

    def acc(self, i):
        a = self.j["accessors"][i]; v = self.j["bufferViews"][a["bufferView"]]
        t = {5126: "f4", 5123: "u2", 5121: "u1", 5122: "i2", 5120: "i1"}[a["componentType"]]
        n = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}[a["type"]]
        o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        assert v.get("byteStride", 0) in (0, n * np.dtype(t).itemsize)
        r = np.frombuffer(self.bin, "<" + t, a["count"] * n, o).reshape(-1, n).astype(float)
        if a.get("normalized"):
            r = np.maximum(r / {"i2": 32767, "u2": 65535, "i1": 127, "u1": 255}[t], -1)
        return r

    def clip(self, nom):
        a = next(x for x in self.j["animations"] if x["name"] == nom)
        pistes = {}
        for c in a["channels"]:
            s = a["samplers"][c["sampler"]]
            pistes[(c["target"]["node"], c["target"]["path"])] = (self.acc(s["input"])[:, 0], self.acc(s["output"]))
        return pistes, max(t[-1] for t, _ in pistes.values())

    def local(self, i, pistes, t):
        n = self.noeuds[i]
        p = np.array(n.get("translation", [0, 0, 0]), float); q = np.array(n.get("rotation", [0, 0, 0, 1]), float)
        for chemin in ("translation", "rotation"):
            if (i, chemin) in pistes:
                ts, vs = pistes[(i, chemin)]
                k = int(np.clip(np.searchsorted(ts, t) - 1, 0, max(len(ts) - 2, 0)))
                k2 = min(k + 1, len(ts) - 1)
                u = 0 if k2 == k else np.clip((t - ts[k]) / (ts[k2] - ts[k]), 0, 1)
                a, b = vs[k], vs[k2]
                if chemin == "rotation" and a @ b < 0: b = -b
                v = a + (b - a) * u
                if chemin == "rotation": q = v / np.linalg.norm(v)
                else: p = v
        return q2m(q), p

    def monde(self, nom, pistes, t):
        i = self.nom[nom]; R, p = self.local(i, pistes, t)
        while i in self.parent:
            i = self.parent[i]; R2, p2 = self.local(i, pistes, t)
            R, p = R2 @ R, R2 @ p + p2
        return R, p

# glTF : face +Z, droite -X. Roblox : face -Z, droite +X.
Y180 = np.diag([-1.0, 1.0, -1.0])
def rotz(d):
    c, s = np.cos(np.radians(d)), np.sin(np.radians(d))
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])

def convertir(g, nom):
    pistes, duree = g.clip(nom)
    tpose, _ = g.clip("A_TPose")
    repos = {p[3]: g.monde(p[3], tpose, 0) for p in PIECES}
    hanche = repos["pelvis"][1][1]
    images, mains = [], []
    for k in range(int(round(duree * FPS)) + 1):
        t = k / FPS
        monde, image = {}, []
        for piece, _, parent, os_ in PIECES:
            R, pos = g.monde(os_, pistes, t)
            D = Y180 @ (R @ repos[os_][0].T) @ Y180
            if "Arm" in piece or "Hand" in piece:  # bras baisses -> pose en T
                D = D @ rotz(90 if piece.startswith("Right") else -90)
            monde[piece] = D
            if parent is None:
                d = Y180 @ (pos - repos[os_][1]) / hanche
                image += [round(float(v), 4) for v in d]
                L = D
            else:
                L = monde[parent].T @ D
            image += [round(float(v), 4) for v in m2q(L)]
        images.append(image)
        mains.append([-(g.monde(f"hand_{c}", pistes, t)[1] - g.monde("pelvis", pistes, t)[1])[2] for c in "rl"])
    return images, np.array(mains)

if __name__ == "__main__":
    g = Glb(sys.argv[1])
    L = ["-- GENERE par outils/convertir_animations.py : ne pas modifier a la main.",
         "-- Source : Universal Animation Library (Standard), Quaternius, licence CC0 1.0.",
         "-- Image = x, y, z du bassin (en hauteurs de hanche) puis un quaternion par articulation.",
         "return {", "\timagesParSeconde = %d," % FPS,
         "\tarticulations = { %s }," % ", ".join('"%s"' % p[1] for p in PIECES), "\tclips = {"]
    for nom, source in CLIPS.items():
        im, mains = convertir(g, source)
        av = -mains  # distance vers l'avant
        cote = int(np.argmax(av.max(0) - av[0])); contact = int(np.argmax(av[:, cote]))
        arme = int(np.argmin(av[:contact + 1, cote]))
        print(nom, source, len(im), "images ; main", "DG"[cote], "arme", arme, "contact", contact, np.round(av[:, cote], 2))
        L += ["\t\t%s = {" % nom, "\t\t\tmain = \"%s\"," % ("Right" if cote == 0 else "Left"),
              "\t\t\tarme = %.4f," % (arme / FPS), "\t\t\tcontact = %.4f," % (contact / FPS), "\t\t\timages = {"]
        L += ["\t\t\t\t{ %s }," % ", ".join("%g" % v for v in i) for i in im]
        L += ["\t\t\t},", "\t\t},"]
    L += ["\t},", "}", ""]
    open(sys.argv[2], "w").write("\n".join(L))
