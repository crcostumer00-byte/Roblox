"""Le poing géant de l'onde : un vrai poing droit, sculpté en volumes adoucis (os, muscles, plis) puis bandé comme celui d'un boxeur.
Repère du jeu : il frappe vers -z, le dos de la main en haut, le pouce à gauche. Environ 6 de large.
python3 poing.py : écrit src/modeles/poing.txt (pièces peau, bande, queue, coque) et sortie/poing.npz."""
import os, sys, numpy as np
from skimage.measure import marching_cubes
from scipy.ndimage import map_coordinates
import format
ICI = os.path.dirname(os.path.abspath(__file__)); A = lambda *x: np.array(x, float)

def capsule(P, a, b, ra, rb):
    a, b = A(*a), A(*b); d = b - a; t = np.clip(((P - a) @ d) / (d @ d), 0, 1); return np.linalg.norm(P - a - t[..., None] * d, axis=-1) - (ra + (rb - ra) * t)
def oeuf(P, c, r):  # ellipsoïde (distance approchée)
    q = (P - A(*c)) / A(*r); k = np.linalg.norm(q, axis=-1); return (k - 1) * min(r) * np.clip(k, .6, 2)
def boite(P, c, d, r, R=None):
    q = P - A(*c); q = q @ R if R is not None else q; q = np.abs(q) - A(*d) + r; return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r
def u(a, b, k): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b + (a - b) * h - k * h * (1 - h)
def tour(x=0, y=0, z=0):
    x, y, z = np.radians([x, y, z]); c, s = np.cos, np.sin
    return A([1, 0, 0], [0, c(x), -s(x)], [0, s(x), c(x)]) @ A([c(y), 0, s(y)], [0, 1, 0], [-s(y), 0, c(y)]) @ A([c(z), -s(z), 0], [s(z), c(z), 0], [0, 0, 1])

# articulations de chaque doigt, de l'index (gauche) à l'auriculaire : base (la bosse du poing), pli du milieu, pli du bout, bout ; épaisseurs
DOIGTS = [((-2.02, .92, -2.02), (-2.0, -1.02, -2.86), (-1.8, -1.42, -1.0), (-1.7, -.6, -.8), .80, .74, .62),
          ((-.66, 1.12, -2.26), (-.66, -1.08, -3.04), (-.6, -1.54, -1.04), (-.56, -.7, -.8), .83, .77, .64),
          ((.70, .96, -2.04), (.66, -1.06, -2.84), (.6, -1.5, -.96), (.56, -.7, -.7), .79, .74, .62),
          ((1.92, .62, -1.62), (1.86, -.98, -2.4), (1.7, -1.36, -.8), (1.6, -.7, -.6), .69, .65, .56)]
POUCE = ((-1.75, -.35, 2.0), (-2.86, -.9, .15), (-2.5, -1.78, -1.65), (-.72, -2.2, -2.5))
POIGNET = 3.9

def main(P):
    # paume et dos de la main
    d = boite(P, (-.05, -.25, .35), (2.35, 1.28, 2.45), 1.0, tour(-3, 0, -5))
    d = u(d, oeuf(P, (-1.55, -.95, 1.0), (1.35, 1.15, 1.95)), .6)     # base du pouce
    d = u(d, oeuf(P, (1.6, -.85, 1.2), (1.05, 1.05, 2.0)), .6)        # tranche de la main
    # poignet et avant-bras
    d = u(d, capsule(P * A(1, 1.28, 1), (0, -.1, 2.3), (0, 0, 4.4), 1.72, 1.6), .9)
    d = u(d, capsule(P * A(1, 1.16, 1), (0, 0, 4.4), (.05, .05, 9.2), 1.62, 2.35), 1.1)
    d = u(d, oeuf(P, (-.9, .55, 8.6), (1.5, 1.35, 3.2)), .8); d = u(d, oeuf(P, (1.0, -.35, 8.4), (1.4, 1.4, 3.4)), .8)
    d = u(d, oeuf(P, (1.35, .72, 3.75), (.42, .42, .5)), .45)         # os du poignet
    for i, (b, m, f, e, r0, r1, r2) in enumerate(DOIGTS):             # tendons du dos de la main
        b = A(*b); d = u(d, capsule(P, b + A(0, .35, .5), A(b[0] * .34, 1.0, 3.3), .30, .12), .42)
    # doigts repliés
    g = None
    for b, m, f, e, r0, r1, r2 in DOIGTS:
        q = capsule(P, b, m, r0 * .93, r1 * .86); q = u(q, boite(P, (A(*b) + A(*m)) / 2 + A(0, .1, -.06), (r0 * .74, .78, r0 * .74), .34, tour(16)), .3)
        q = u(q, oeuf(P, A(*b) + A(0, .12, .02), (r0 * 1.04, r0 * 1.16, r0 * 1.12)), .22)
        q = u(q, oeuf(P, A(*m) + A(0, .02, -.02), (r1 * 1.03, r1 * 1.05, r1 * 1.06)), .2); q = u(q, capsule(P, m, f, r1 * .96, r2), .22); q = u(q, capsule(P, f, e, r2, r2 * .8), .2)
        g = q if g is None else u(g, q, .07)                           # le pli entre deux doigts reste net
    d = u(d, g, .34)
    # pouce, en travers sous l'index et le majeur
    a, b, c, e = POUCE; p = u(capsule(P, a, b, .95, .80), capsule(P, b, c, .74, .72), .28); p = u(p, oeuf(P, b, (.84, .84, .86)), .25)
    p = u(p, capsule(P, c, e, .73, .58), .16); p = u(p, oeuf(P, A(*e) + A(-.25, .02, 0), (.72, .52, .60)), .2); p = u(p, oeuf(P, c, (.78, .78, .76)), .18)
    d = u(d, p, .12)
    # plis : phalanges, base du pouce, poignet
    def pli(x, c, n, l, w, h): v = P - A(*c); s = v @ (A(*n) / np.linalg.norm(n)); return x + h * np.exp(-(s / w) ** 2) * np.clip(1.3 - np.linalg.norm(v, axis=-1) / l, 0, 1)
    for b, m, f, e, r0, r1, r2 in DOIGTS:
        for k in (-.2, 0, .2): d = pli(d, A(*m) + A(0, k + .06, -.5 - abs(k) * .2), (0, 1, -.25), 1.0, .05, .05)
        d = pli(d, A(*b) + A(0, -.95, -.3), (0, 1, .1), .9, .1, .05)
    return d

def ongle(P):
    c, e = A(*POUCE[2]), A(*POUCE[3]); x = (e - c) / np.linalg.norm(e - c); n = A(.0, -.72, -.70); n -= x * (n @ x); n /= np.linalg.norm(n); R = np.stack([x, np.cross(n, x), n], 1)
    return np.maximum(boite(P, e + x * .16 + n * .30, (.42, .36, .34), .16, R), oeuf(P, e + x * .02, (.80, .62, .66)))

def bande(P, d):
    """Bandage : une coque sur la peau, en tours qui se chevauchent. Autour de la paume, entre le pouce et l'index, puis du poignet."""
    x, y, z = P[..., 0], P[..., 1], P[..., 2]; th = np.arctan2(y, x) / (2 * np.pi)
    def tours(axe, pas, e0, e1): f = (axe / pas) % 1; return e0 + (e1 - e0) * np.clip(np.minimum(f * 7, 1), 0, 1) * (1 - .45 * f)
    s1 = z + .5 * x * .35 + th * .0; ep = tours(z + .22 * x + .74 * th, .74, .05, .20)                   # poignet : une seule bande en hélice
    a = np.maximum(d - ep, np.maximum(2.45 - s1 * 1.0, z - 5.45 - .12 * np.sin(th * 25)))
    s2 = z - .16 * x; ep2 = tours(s2 + .1, .72, .06, .17); b = np.maximum(d - ep2, np.maximum(-1.12 - s2, s2 - 1.02))
    libre = u(capsule(P, POUCE[1], POUCE[2], 1.28, 1.2), capsule(P, POUCE[0], POUCE[1], .9, 1.28), .2); b = np.maximum(b, -libre)                                        # le pouce reste libre
    s3 = (z - 1.7) * .72 + x * .69; ep3 = tours(s3 + .4, .78, .08, .22); c = np.maximum(np.maximum(d - ep3, np.abs(s3) - .74), np.maximum(-(y - .15), np.abs(z - 1.6) - 2.0))   # la diagonale du dos
    fond = d - .22; g = np.clip(.5 + .5 * (fond - (z - 5.75)) / 1.1, 0, 1); fond = (z - 5.75) + (fond - (z - 5.75)) * g + 1.1 * g * (1 - g); fond = np.maximum(fond, 4.7 - z)   # le bandage se referme derrière
    return np.minimum(np.minimum(np.minimum(a, b), c), fond)

def morceaux(v, t, part=.04):  # sans les miettes
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    n, l = connected_components(coo_matrix((np.ones(len(t) * 2), (np.r_[t[:, 0], t[:, 1]], np.r_[t[:, 1], t[:, 2]])), (len(v),) * 2)); g = np.bincount(l[t[:, 0]], minlength=n); t = t[g[l[t[:, 0]]] > part * len(t)]
    s, i = np.unique(t, return_inverse=True); return v[s], i.reshape(-1, 3)

def queue():
    """L'air entraîné derrière le poing : une flamme torsadée qui part du poignet et s'effile. Le jeu la rend translucide."""
    n, m = 34, 27; v, k = [], []
    for i in range(n):
        s = i / (n - 1); z = 4.9 + 12 * s; r = 1.62 * (1 + .10 * np.sin(np.pi * min(1, s * 4))) * (1 - s ** 1.5) ** .9 + .01
        for j in range(m):
            a = 2 * np.pi * j / m; g = max(0, np.cos(3 * a - 2.6 * s * np.pi)); q = r * (.84 + .26 * g ** 1.5 * min(1, s * 5)); v.append((q * np.cos(a), q * .9 * np.sin(a) + .02, z)); c = .72 + .28 * g; k.append((c, c, c))
    t = [x for i in range(n - 1) for j in range(m) for x in ((i * m + j, i * m + (j + 1) % m, (i + 1) * m + j), (i * m + (j + 1) % m, (i + 1) * m + (j + 1) % m, (i + 1) * m + j))]
    return np.array(v), np.array(t), np.array(k)

def grille(bas, haut, pas): L = [np.arange(b, h + pas, pas) for b, h in zip(bas, haut)]; return L, np.stack(np.meshgrid(*L, indexing="ij"), -1)

def maille(F, L, pas, budget, bas):
    v, t, _, _ = marching_cubes(F, 0, spacing=(pas,) * 3); v, t = morceaux(v + bas, t); n = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
    if np.einsum("ij,ij->", v[t[:, 0]], n) < 0: t = t[:, ::-1]
    import bpy
    m = bpy.data.meshes.new("m"); m.from_pydata(v.tolist(), [], t.tolist()); o = bpy.data.objects.new("o", m); bpy.context.collection.objects.link(o); bpy.context.view_layer.objects.active = o; o.select_set(True)
    if len(t) > budget: q = o.modifiers.new("d", "DECIMATE"); q.ratio = budget / len(t); q.use_collapse_triangulate = True
    q = o.modifiers.new("t", "TRIANGULATE"); e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); v = np.array([x.co[:] for x in e.vertices]); t = np.array([x.vertices[:] for x in e.polygons]); bpy.data.objects.remove(o); return v, t

def normales(v, t):
    n = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); N = np.zeros_like(v); [np.add.at(N, t[:, i], n) for i in range(3)]; return N / np.maximum(np.linalg.norm(N, axis=1), 1e-9)[:, None]

def ombre(F, bas, pas, v, n):  # creux plus sombres : distance au volume lue le long de la normale
    r = np.zeros(len(v))
    for d, w in ((.12, .2), (.3, .3), (.65, .3), (1.2, .2)): r += w * np.clip(map_coordinates(F, ((v + n * d - bas) / pas).T, order=1, mode="nearest") / d, 0, 1)
    return r

def sculpter():
    pas = .062; bas, haut = A(-4.2, -3.7, -4.3), A(3.4, 2.7, 6.6); L, P = grille(bas, haut, pas); d = main(P).astype("f4"); w = bande(P, d).astype("f4"); on = ongle(P).astype("f4")
    fin = np.maximum(d, P[..., 2] - 5.2); tout = np.minimum(np.minimum(fin, w), on); r = []
    v, t = maille(np.pad(fin, 1, constant_values=1), L, pas, 7400, bas - pas); n = normales(v, t); o = ombre(tout, bas, pas, v, n)
    k = np.repeat((.40 + .60 * o)[:, None], 3, 1); k *= A(1, .93, .90) ** ((1 - o)[:, None] * 2.2)       # creux chauds
    for D in DOIGTS:                                                                                     # bosses et plis un peu plus rouges
        for q, R, f in ((D[0], .95, .85), (D[1], .8, .7)): g = np.exp(-(np.linalg.norm(v - A(*q) - A(0, .25, -.35), axis=1) / R) ** 2)[:, None]; k *= 1 - g * f * A(.02, .16, .15)
    lum = np.clip(n @ (A(-.3, .9, .3) / np.linalg.norm(A(-.3, .9, .3))), 0, 1)[:, None]; k *= .93 + .07 * lum; r.append(("peau", "SmoothPlastic", (1, 1, 1), v, t, np.clip(k, 0, 1)))
    v, t = maille(np.pad(w, 1, constant_values=1), L, pas, 6300, bas - pas); n = normales(v, t); o = ombre(tout, bas, pas, v, n); r.append(("bande", "SmoothPlastic", (1, 1, 1), v, t, np.clip(np.repeat((.42 + .60 * o)[:, None], 3, 1), 0, 1)))
    v, t = maille(np.pad(on, 1, constant_values=1), L, pas, 260, bas - pas); r.append(("ongle", "SmoothPlastic", (1, 1, 1), v, t, np.full((len(v), 3), .97)))
    v, t, k = queue(); r.append(("queue", "SmoothPlastic", (1, 1, 1), v, t, k)); return r

if __name__ == "__main__":
    r = sculpter(); os.makedirs(ICI + "/sortie", exist_ok=True)
    np.savez_compressed(ICI + "/sortie/poing.npz", n=len(r), **{f"{a}_{i}": x for i, p in enumerate(r) for a, x in zip(("nom", "mat", "c", "v", "t", "k"), p)})
    f = ICI + "/../../src/modeles/poing.txt"; print(format.ecrire(f, [(a, b, A(*c), v, t, k) for a, b, c, v, t, k in r]), [(p[0], len(p[4])) for p in r])
