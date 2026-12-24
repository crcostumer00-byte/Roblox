"""10e dragon cosmique (le monstre ultime), 5e vouivre de glace, 3e serpent à plumes, 6e hydre à cinq têtes. Aides communes d'abord."""
import numpy as np
from contextlib import contextmanager
from colosse import monstre
from bete import h, mel
CERNE = "#24202c"

@contextmanager
def droit(k, nom, p=(0, 0, 0), r=(0, 0, 0)):
    """Os nom articulé en p (repère courant) mais tourné de r degrés par rapport au MONDE : tête droite au bout d'un cou penché, patte d'aplomb."""
    from monstres import rot
    M = k.R.T @ rot(*r); b = np.arcsin(np.clip(M[0, 2], -1, 1)); a = np.arctan2(-M[1, 2], M[2, 2]); c = np.arctan2(-M[0, 1], M[0, 0])
    with k.os(nom, p, tuple(np.degrees([a, b, c]))): yield k
def corne2(k, pts, g, c, bout, n=None, fin=.12, **q):
    """Corne dont le dernier tronçon est d'une autre couleur (pointe d'or, de cristal)."""
    k.corne(pts[:-1], g, c, g * .55, n, **q); a, b = np.array(pts[-2], float), np.array(pts[-1], float); k.pointe(a - (b - a) * .12, b, g * .62, bout, fin)
def oeil(k, x, y, z, t, c, coeur=None, lacet=28, colere=20, arcade=CERNE):
    """Œil fendu, tourné vers l'extérieur, sous une arcade lourde. Se dessine des deux côtés."""
    for q in (-1, 1):
        with k.en(q * x, y, z, (0, -q * lacet, 0)):
            k.b(0, 0, 0, t * 1.55, t * 1.0, .4, CERNE, (0, 0, q * colere)); k.b(0, 0, -.2, t * 1.15, t * .5, .2, c, (0, 0, q * colere), neon=True); k.b(-q * t * .06, 0, -.28, t * .2, t * .54, .16, coeur or CERNE, (0, 0, q * 4), neon=bool(coeur))
            k.b(0, t * .56, -.25, t * 1.85, t * .46, .7, arcade, (0, 0, q * colere))
def lire(P, u): P = np.array(P, float); t = u * (len(P) - 1); i = min(int(t), len(P) - 2); return P[i] + (P[i + 1] - P[i]) * (t - i)
def aile(k, cote, doigts, os_, griffe, couleur, g=.6, pli=1, bandes=6, cols=3, creux=.24, astres=None, pouce=1., lueur=None):
    """Aile de dragon à toile en mosaïque : couleur(p) donne la teinte de chaque tuile, le bas est festonné. Comme k.aile (os aile2 compris). astres(k, p, repere) : décor posé sur une tuile."""
    M = np.array([cote, 1, 1]); D = [np.array(d, float) * M for d in doigts]; P = D[0][0].copy(); L = "G" if cote < 0 else "D"
    def os_griffu(d, g0): k.corne([tuple(x) for x in d], g0, os_, g0 * .45, 3); a = d[-1] - d[-2]; a /= np.linalg.norm(a); k.pointe(tuple(d[-1] - a * .3), tuple(d[-1] + a * 1.5 + np.array([0, -.35, 0])), g0 * .62, griffe, .1); k.b(*d[1], g0 * 1.2, g0 * 1.2, g0 * 1.2, os_, (0, 0, 45)); lueur and k.fente([tuple(x + np.array([0, 0, -g0 * .42])) for x in d], g0 * .42, lueur)
    def toile(A, B):
        for c in range(cols):
            fin = .99 - creux * np.sin(np.pi * (c + .5) / cols)
            for j in range(bandes):
                u0, u1 = [.06 + (fin - .06) * x / bandes for x in (j, j + 1)]; q = [lire(A, u) * (1 - v) + lire(B, u) * v for u in (u0, u1) for v in (c / cols, (c + 1) / cols)]
                m0, m1 = (q[0] + q[1]) / 2, (q[2] + q[3]) / 2; e = q[1] - q[0] + q[3] - q[2]; l0, l1 = np.linalg.norm(q[1] - q[0]), np.linalg.norm(q[3] - q[2]); e /= np.linalg.norm(e); v = m1 - m0; H = np.linalg.norm(v); w = np.cross(e, v); w /= np.linalg.norm(w); v = np.cross(w, e)
                R = np.stack([e, v, w], 1); o = (m0 + m1) / 2; f = max(l1 / max(l0, .05), 1.) if l0 > .2 else 3.; l0 = max(l0, l1 / f); ep = .2 * 2 / (1 + f)
                k.L.append((k.o + k.R @ o, k.R @ R, np.array([l0 * 1.03, H * 1.04, ep]) / 2, h(couleur(o * M)), None, None, False, (1, f), None))
                if astres: astres(k, o, R, H, j)
    k.corne([(0, 0, 0), tuple(P * [.5, .42, .5]), tuple(P)], g * 1.9, os_, g * 1.3, 4); k.b(*(P * [.5, .42, .5]), g * 2, g * 2, g * 2, os_, (0, 0, -30 * cote))
    for d in D[pli + 1:]: os_griffu(d, g * .8)
    for i in range(pli, len(D) - 1): toile(D[i], D[i + 1])
    with k.os("aile2" + L, tuple(P)):
        with k.en(*(-P)):
            bloc(k, *P, g * 2.1, g * 2.1, g * 2.1, os_)
            for d in D[:pli + 1]: os_griffu(d, g)
            for i in range(pli): toile(D[i], D[i + 1])
            k.corne([tuple(P + np.array(x) * M * pouce) for x in ((0, .3, 0), (.1, 1.5, -.4), (-.5, 2.7, -1.2))], g * 1.1, griffe, .1, 4)
def anneau(k, r, g, p, n, c, neon=False, a0=0, m=None):
    """Couronne de n boîtes dans le plan x, y du repère."""
    for i in range(n): a = a0 + 360 / n * i; t = np.radians(a); k.b(np.cos(t) * r, np.sin(t) * r, 0, g, 2 * r * np.tan(np.pi / n) * 1.06, p, c, (0, 0, a), neon=neon, m=m)
def rayons(k, r0, r1, g, n, c, neon=False, a0=0, alterne=1.):
    for i in range(n): t = np.radians(a0 + 360 / n * i); r = r1 if i % 2 == 0 else r0 + (r1 - r0) * alterne; k.pointe((np.cos(t) * r0, np.sin(t) * r0, 0), (np.cos(t) * r, np.sin(t) * r, 0), g, c, .1, neon=neon)
def echelle(k, f):
    """Tout le monstre à l'échelle f : boîtes, os et marques."""
    k.L[:] = [(b[0] * f, b[1], b[2] * f, *b[3:]) for b in k.L]; k.squelette = {n: (a, o * f, R) for n, (a, o, R) in k.squelette.items()}; k.marques = {n: (o, [x * f for x in p]) for n, (o, p) in k.marques.items()}
def membre(k, a, b, g0, g1, c, m=None, c2=None): k.pointe(a, b, g0, c, g1 / g0, m=m, c2=c2)

def bloc(k, x, y, z, l, ha, p, c, r=(0, 0, 0), t=.72, **q):
    """Masse légère : trois boîtes croisées au lieu de quatre."""
    for a, b, d in ((1, t, t * 1.08), (t, 1, t), (t * 1.06, t * 1.06, 1)): k.b(x, y, z, l * a, ha * b, p * d, c, r, **q)
def alleger(k, px=1.3):
    """Ombres peintes en plus gros pixels sur les boîtes unies : moins de triangles, même dessin."""
    k.L[:] = [b if b[4] or b[6] or b[8] else (*b[:8], px) for b in k.L]

# ================================================================ 10e : le dragon cosmique
N, N2, N3, V, OM, ON, VN, ET = "#282433", "#363046", "#433a5e", "#4f2a92", "#d9992c", "#ffb42e", "#a349ff", "#cfe0ff"
def nebuleuse(p):
    """Violet profond, nuages bleus et roses : bruit doux de la place de la tuile."""
    x, y, z = p; a = np.sin(x * .9 + y * .55 + 1) + np.sin(y * 1.1 - x * .5 + 2.2) + .6 * np.sin(x * 2.1 + y * 1.7); b = np.sin(x * .7 - y * .9 + .4) + .7 * np.sin(y * 1.9 + x * 1.3 + 4); s = lambda v, i, j: float(np.clip((v - i) / (j - i), 0, 1))
    c = mel("#33256e", "#8433dc", s(a, -1.6, .9)); c = mel(c, "#3d74f5", .85 * s(b, .3, 1.5)); c = mel(c, "#de78ff", .8 * s(a, 1.0, 2.3)); return mel(c, "#8cc8ff", .55 * s(a + b, 2., 3.6))
def etoiles(k, o, R, H, j):
    u = k.r.uniform()
    def carre(t, c, ep=.42, a=np.pi / 4, l=1): S = np.array([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1]]); k.L.append((k.o + k.R @ (o + d), k.R @ R @ S, np.array([t * l, t, ep]) / 2, h(c), None, None, True, None, None))
    d = R[:, 0] * k.r.uniform(-.5, .5) + R[:, 1] * k.r.uniform(-.3, .3) * H
    if u < .07 and j > 0: carre(.15, ET, .6, 0, 5.4); carre(.15, ET, .64, np.pi / 2, 5.4); carre(.34, ET, .7)
    elif u < .34: carre(k.r.uniform(.18, .3), ET if u < .25 else ON)

@monstre("10e")
def dragon_cosmique(k):
    def epine(a, b, g): a, b = np.array(a, float), np.array(b, float); m = a + (b - a) * .62; k.pointe(a, m, g, N3, .6); k.pointe(m - (b - a) * .06, b, g * .56, OM, .1)
    # ---- ventre et croupe : la partie fixe du corps
    bloc(k, 0, 6.9, 1.6, 5.2, 5.0, 6.0, N); bloc(k, 0, 6.7, 4.8, 5.8, 5.0, 4.8, N); k.b(0, 4.5, 1.6, 3.0, .7, 6.0, V, m="taches", c2="#8f49e6"); [k.b(0, 4.35, -.6 + i * 1.5, 3.3, .7, .5, N2) for i in range(4)]
    for i in range(4): k.b(0, 9.3 - i * .12, .2 + i * 1.6, 2.6, .8, 1.5, N2, (-10, 0, 0)); epine((0, 9.3 - i * .1, .1 + i * 1.6), (0, 11.4 - i * .25, 1.2 + i * 1.7), .8); [k.pointe((q * 1.5, 8.9 - i * .1, .4 + i * 1.6), (q * 2.3, 10.0 - i * .2, 1.2 + i * 1.6), .55, N3) for q in (-1, 1)]
    for q in (-1, 1): k.b(q * 2.55, 7.2, 1.5, .5, 2.6, 2.6, V, (0, 0, q * 6), m="taches", c2="#8f49e6"); [k.b(q * 2.7, 7.4 - i * .1, .3 + i * 1.3, .5, 3.2, .5, N2, (18, 0, q * 6)) for i in range(3)]
    # ---- pattes arrière puis avant : cuisse, jarret, pied large, quatre griffes d'or
    for x, L in ((-1, "G"), (1, "D")):
        def pied(px, pz, y0, e=1.):
            k.b(px, y0 + .75, pz - .1, 2.4 * e, 1.5, 2.7 * e, N2); k.b(px, y0 + .5, pz - .9 * e, 3.0 * e, .95, 1.9 * e, N); k.b(px, y0 + 1.25, pz - .6, 1.9 * e, .7, 2.0, N3, (-14, 0, 0))
            for i in range(4): X = px + (i - 1.5) * .8 * e; k.corne([(X, y0 + .62, pz - 1.6 * e), (X, y0 + .82, pz - 2.4 * e), (X, y0 + .06, pz - 3.3 * e)], .62, OM, .1, 3)
            k.pointe((px, y0 + .9, pz + 1.0), (px, y0 + .5, pz + 2.1), .6, OM)
        with k.os(f"patte{L}2", (x * 2.5, 7.4, 4.8)):
            y0 = -7.4; bloc(k, x * .5, -1.2, -.1, 3.0, 5.0, 4.2, N, (-12, 0, x * 6)); k.b(x * 1.75, -1.0, -.3, .8, 3.0, 2.6, N2, (-12, 0, x * 6)); k.b(x * 2.1, -1.0, -.3, .5, 1.8, 1.5, V, (-12, 0, x * 6), m="taches", c2="#8f49e6"); [epine((x * 1.5, .6 - i * 1.1, 1.2), (x * 2.5, 1.4 - i * 1.1, 2.7), .62) for i in range(2)]
            membre(k, (x * .9, -2.6, -1.0), (x * 1.3, -5.0, 1.2), 2.5, 1.8, N2, "metal"); bloc(k, x * 1.0, -3.0, -1.2, 2.3, 1.9, 1.9, N3); epine((x * 1.0, -2.7, -1.9), (x * 1.3, -2.2, -3.1), .7); k.b(x * 1.3, -5.0, 1.0, 1.8, 1.8, 1.8, N, (30, 0, 0)); membre(k, (x * 1.3, -4.8, 1.0), (x * 1.5, y0 + .8, .1), 1.7, 2.0, N); pied(x * 1.5, 0, y0)
        with k.os(f"patte{L}1", (x * 2.7, 8.4, -2.6)):
            y0 = -8.4; bloc(k, x * .5, -.8, 0, 3.0, 4.2, 3.8, N, (0, 0, x * 8)); k.b(x * 1.6, -.5, -.2, .9, 2.8, 2.7, N2, (8, 0, x * 10)); k.b(x * 2.0, -.6, -.3, .5, 1.7, 1.6, V, (8, 0, x * 10), m="taches", c2="#8f49e6"); k.fente([(x * .1, 1.0, -2.0), (x * .9, -.1, -2.12), (x * .4, -1.0, -2.1), (x * 1.0, -2.0, -1.9)], .2, VN); epine((x * 1.6, 1.0, .2), (x * 3.0, 2.3, .8), .8); epine((x * 1.9, -.4, 1.2), (x * 3.0, .3, 2.2), .65)
            membre(k, (x * .8, -1.6, .3), (x * 1.3, -4.4, .9), 2.6, 1.9, N, "metal"); bloc(k, x * 1.3, -4.2, .8, 2.1, 1.8, 2.1, N3); epine((x * 1.3, -4.0, 1.4), (x * 1.6, -3.4, 3.0), .8); membre(k, (x * 1.3, -4.0, .7), (x * 1.6, y0 + 1.0, -.9), 1.9, 2.2, N2, "metal")
            k.b(x * 1.55, -5.6, -.95, 1.5, 2.2, .7, N3, (24, 0, 0)); k.fente([(x * 1.2, -4.7, -.95), (x * 1.8, -5.4, -1.25), (x * 1.3, -6.0, -1.5), (x * 1.7, -6.5, -1.7)], .2, VN); pied(x * 1.6, -1.0, y0, 1.08)
    # ---- queue : enroulée vers la droite, dressée, hérissée d'or
    def anneau_queue(k, i, n, a, l, g0, g1):
        s = 1 if k.R[1, 1] >= 0 else -1; g = (g0 + g1) / 2; k.b(0, 0, -l / 2, g1, g1 * .86, l * 1.16, N, haut=(2, g0 / g1)); k.b(0, s * g * .42, -l * .45, g * .7, g * .3, l * .8, N2); k.b(0, -s * g * .4, -l / 2, g * .7, g * .2, l * 1.05, V)
        for j in (0, 1): z = -l * (.15 + .5 * j); epine((0, s * g * .45, z), (0, s * (g * .45 + 1.5), z + .5), g * .3); [k.pointe((q * g * .4, s * g * .2, z), (q * (g * .5 + .8), s * g * .5, z + .3), g * .26, N3) for q in (-1, 1) if j]
    with k.chaine("queue", [(0, 6.6, 6.4), (.2, 4.6, 8.8), (1.4, 3.0, 10.6), (3.6, 2.4, 11.5), (5.8, 3.4, 11.2), (7.2, 5.4, 10.4)], 3.2, .9, anneau_queue):
        bloc(k, 0, 0, 0, 1.3, 1.3, 1.3, N2); [epine((0, 0, 0), p, .75) for p in ((0, .2, -2.9), (1.5, .3, -1.9), (-1.5, .3, -1.9), (0, 1.6, -1.6), (0, -1.5, -1.6))]; k.marque("queue", 0, 0, -1.5)
    # ---- poitrail : le soleil d'or
    with k.os("torse", (0, 7.4, -1.2)):
        bloc(k, 0, .4, -1.2, 5.8, 5.8, 5.0, N); k.b(0, 2.6, -1.4, 3.4, 1.8, 3.4, N2, (30, 0, 0)); [k.b(q * 1.9, .9, -2.8, 1.9, 3.4, 1.5, N2, (6, -q * 26, q * -8)) for q in (-1, 1)]
        [k.fente([(q * 1.6, 2.6, -3.35), (q * 2.3, 1.4, -3.5), (q * 1.8, .2, -3.75), (q * 2.2, -1.2, -3.3)], .2, VN) for q in (-1, 1)]; k.b(0, .5, -3.6, 2.9, 3.4, .8, V, (8, 0, 0), m="taches", c2="#8f49e6"); [k.b(0, -1.6 - i * .55, -3.1 + i * .7, 2.4, .6, 1.2, N3 if i % 2 else V, (30, 0, 0)) for i in range(3)]
        with k.en(0, .7, -4.15, (8, 0, 0)): anneau(k, 1.25, .3, .5, 10, OM); k.b(0, 0, -.1, 1.25, 1.25, .5, ON, neon=True); k.b(0, 0, -.12, 1.25, 1.25, .5, ON, (0, 0, 45), neon=True); k.b(0, 0, -.4, .6, .6, .2, "#ffb42e", (0, 0, 22), neon=True); rayons(k, 1.3, 2.6, .42, 8, ON, True, 90, .5); k.marque("coeur", 0, 0, -.8)
        for i in range(3): k.b(0, 2.9 - i * .2, -.6 + i * 1.0, 2.4, .8, 1.1, N3, (-8, 0, 0))
        # ---- cou en S, crête d'or
        def cou(k, i, n, a, l, g0, g1):
            g = (g0 + g1) / 2; k.b(0, 0, -l / 2, g1, g1, l * 1.25, N, haut=(2, g0 / g1)); k.b(0, g * .2, -l / 2, g * 1.12, g * .5, l * .8, N2); bloc(k, 0, 0, 0, g0, g0, g0 * .9, N)
            for j in (0, 1): z = -l * (.2 + .5 * j); k.b(0, -g * .47, z, g * .66, g * .24, l * .46, V if j else N3, (-14, 0, 0)); epine((0, g * .42, z), (0, g * .5 + 1.9, z + .9), .72); [k.pointe((q * g * .5, g * .2, z), (q * (g * .5 + 1.0), g * .45, z + .7), .5, N3) for q in (-1, 1)]
        with k.chaine("cou", [(0, 2.6, -1.8), (0, 5.0, -3.0), (0, 7.4, -3.6)], 3.3, 2.5, cou):
            with droit(k, "tete", (0, 0, 0), (-7, 0, 0)):
                # l'anneau d'or : nimbe à deux cercles et douze rayons
                with k.en(0, 2.0, 2.0): anneau(k, 3.7, .32, .34, 20, ON, True); anneau(k, 3.1, .18, .26, 16, OM); rayons(k, 3.8, 5.4, .46, 8, ON, True, 90, .5); k.marque("orbe")
                bloc(k, 0, .4, .2, 2.9, 2.7, 2.8, N); bloc(k, 0, 1.0, -1.8, 4.0, 3.0, 3.8, N); k.b(0, 2.45, -1.8, 2.5, .7, 3.0, N2, (-12, 0, 0)); k.b(0, 2.6, -2.6, 1.1, .7, 2.2, N3, (-16, 0, 0))
                k.b(0, .35, -5.2, 1.9, 1.2, 3.9, N2, (-3, 0, 0), haut=(2, 1.35)); k.b(0, 1.15, -4.9, 1.0, .5, 3.8, N3, (-9, 0, 0)); k.b(0, .55, -7.0, 2.1, 1.25, .9, N); k.d(.55, .8, -7.46, .4, .28, .12, VN, (0, 0, 20), neon=True); epine((0, 1.0, -6.7), (0, 2.5, -6.9), .75)
                [k.b(q * 1.75, .1, -2.2, .9, 2.0, 2.8, N2, (0, q * -6, 0)) for q in (-1, 1)]; [k.b(q * 1.05, .9, -5.0, .4, .5, 3.2, N, (-4, q * -8, 0)) for q in (-1, 1)]
                k.b(0, -.35, -5.0, 1.7, .4, 4.2, "#3b1c66"); k.b(0, -.7, -2.5, 2.2, 2.0, 1.2, VN, neon=True); k.dents(-.85, .85, -.1, -7.2, 4, .95, OM, g=.46); k.dents_cote(1.08, -.15, -6.3, -3.6, 4, .85, OM, g=.44); k.marque("gueule", 0, -.8, -6.8)
                oeil(k, 1.35, 1.55, -3.6, 1.15, VN, ET, 30, 22, N2); oeil(k, .62, 2.55, -3.45, .62, VN, None, 12, 24, N3); oeil(k, 2.15, .75, -2.7, .66, VN, None, 55, 18, N3)
                for q in (-1, 1):  # couronne de cornes : cinq paires, pointes d'or
                    corne2(k, [(q * .8, 2.3, -1.6), (q * 1.3, 4.0, -1.0), (q * 1.6, 5.4, -.4), (q * 1.5, 7.2, -.6)], 1.15, N3, OM, 4); corne2(k, [(q * 1.6, 2.0, -1.6), (q * 3.0, 3.1, -1.2), (q * 3.9, 4.3, -1.0), (q * 4.3, 5.8, -1.4)], .95, N3, OM, 4)
                    corne2(k, [(q * 1.9, 1.0, -1.2), (q * 3.2, 1.6, -.6), (q * 4.5, 2.6, -.8)], .8, N3, OM, 2); corne2(k, [(q * 1.9, .1, -1.4), (q * 2.9, .1, -.7), (q * 4.0, .6, -.6)], .7, N3, OM, 2); corne2(k, [(q * 1.7, -.7, -1.6), (q * 2.4, -1.2, -.9), (q * 3.2, -1.3, -.4)], .6, N3, OM, 2); epine((q * .5, 2.6, -2.8), (q * .7, 3.9, -2.4), .55)
                with k.os("machoire", (0, -.75, -1.6), (-33, 0, 0)):
                    bloc(k, 0, -.1, -.2, 3.2, 1.4, 1.8, N); k.b(0, -.35, -3.0, 1.6, .7, 4.6, N2, haut=(2, 1.5)); k.b(0, -.55, -4.9, 1.5, .9, 1.0, N); k.b(0, .02, -2.7, 1.3, .2, 3.6, "#3b1c66"); k.b(0, .2, -2.6, .7, .25, 3.4, VN, (4, 0, 0), neon=True)
                    k.dents(-.6, .6, -.05, -5.2, 3, .85, OM, False, g=.42); k.dents_cote(.95, -.05, -4.4, -1.6, 4, .8, OM, False, g=.4); epine((0, -.8, -4.7), (0, -2.3, -5.0), .7); [k.pointe((q * .7, -.6, -2.2 - i * 1.3), (q * 1.1, -1.6, -1.9 - i * 1.3), .5, N3) for q in (-1, 1) for i in range(2)]
        for x, L in ((-1, "G"), (1, "D")):  # ailes : la toile est la nébuleuse
            with k.os("aile" + L, (x * 2.0, 2.6, .6)):
                bloc(k, 0, 0, 0, 2.2, 2.2, 2.4, N2); P = (4.2, 8.0, 1.2)
                aile(k, x, [[P, (7.8, 9.2, 2.4), (10.8, 7.4, 4.4)], [P, (8.2, 4.2, 3.8), (10.5, -.8, 6.2)], [P, (5.8, 2.0, 4.4), (6.9, -3.8, 7.4)], [(2.4, 3.9, .7), (2.5, -.2, 3.6), (2.4, -3.6, 6.4)]], N2, OM, nebuleuse, .74, astres=etoiles)
    alleger(k); echelle(k, .98)

# ================================================================ 5e : la vouivre de glace
B, B2, B3, P1, P2, GL, CY = "#1e3470", "#294a94", "#3a66ba", "#a3cbdf", "#7fabc8", "#c9f0fa", "#2fe4ff"
def givre(p):
    """Toile de glace : pâle près des doigts, bleue au creux, par éclats."""
    x, y, z = p; a = np.sin(x * 1.7 + y * 2.3) + np.sin(y * 1.3 - x * 2.9 + 1); return mel("#58aee6", "#b2e8fb", float(np.clip(a / 3.2 + .5, 0, 1)))
def eclats(k, o, R, H, j):
    if k.r.uniform() < .16 and j > 1: k.L.append((k.o + k.R @ o, k.R @ R @ np.array([[.8, -.6, 0], [.6, .8, 0], [0, 0, 1]]), np.array([.3, H * .95, .42]) / 2, h(CY), None, None, True, (1, .3), None))

@monstre("5e")
def vouivre(k):
    def cristal(a, b, g, neon=False): k.pointe(a, b, g, CY if neon else GL, .1, neon=neon)
    def gerbe(x, y, z, l, g, cote=0):  # trois éclats : un grand pâle, deux petits de lumière
        cristal((x, y - .2, z), (x + cote * l * .4, y + l, z + l * .55), g); cristal((x - g * .4, y - .2, z - .1), (x - g * .9, y + l * .5, z + l * .15), g * .6, True); cristal((x + g * .4, y - .2, z - .1), (x + g * .9, y + l * .5, z + l * .15), g * .6, True)
    # ---- croupe, puis pattes de rapace : cuisse énorme, jarret en arrière, trois serres
    bloc(k, 0, 7.4, 2.4, 4.8, 4.8, 5.4, B); k.b(0, 5.3, 1.2, 2.8, 1.0, 4.4, P2, (12, 0, 0)); k.b(0, 9.4, 2.6, 2.6, .8, 3.6, B2, (-8, 0, 0)); [gerbe(0, 9.6 - i * .4, 2.0 + i * 1.7, 2.0 - i * .1, .8) for i in range(2)]
    for x, L in ((-1, "G"), (1, "D")):
        with k.os(f"patte{L}1", (x * 2.4, 7.8, 1.8)):
            y0 = -7.8; bloc(k, x * .6, -1.3, -.4, 3.0, 5.2, 4.6, B, (-14, 0, x * 5)); k.b(x * 1.85, -1.0, -.5, .8, 3.4, 3.0, B2, (-14, 0, x * 5)); k.b(x * 2.2, -.7, -.5, .5, 2.0, 1.9, B3, (-14, 0, x * 5)); [cristal((x * 1.6, .6 - i * 1.2, .9), (x * 2.9, 1.7 - i * 1.2, 2.3), .7, i == 1) for i in range(3)]
            membre(k, (x * .9, -2.8, -1.4), (x * 1.2, -5.0, 1.4), 2.5, 1.6, B2); k.b(x * .95, -3.3, -2.1, 1.3, 1.9, 1.4, P1, (-20, 0, 0), haut=(1, 1.5)); k.b(x * .95, -2.2, -2.2, 2.1, .6, 1.5, B3, (-20, 0, 0)); cristal((x * .95, -3.0, -2.6), (x * 1.1, -2.2, -3.9), .7); k.b(x * 1.2, -5.0, 1.2, 1.7, 1.7, 1.7, B, (30, 0, 0)); cristal((x * 1.2, -4.8, 1.8), (x * 1.3, -4.0, 3.2), .6)
            membre(k, (x * 1.2, -4.8, 1.2), (x * 1.4, y0 + .9, -.1), 1.5, 1.9, B2); k.b(x * 1.4, y0 + .7, -.4, 2.6, 1.4, 2.7, B2); k.b(x * 1.4, y0 + .45, -1.2, 3.1, .9, 1.8, B); k.b(x * 1.4, y0 + 1.3, -.7, 1.8, .6, 1.8, B3, (-14, 0, 0))
            for i in (-1, 0, 1): k.corne([(x * 1.4 + i * 1.0, y0 + .6, -1.6), (x * 1.4 + i * 1.15, y0 + .95, -2.8), (x * 1.4 + i * 1.25, y0 + .05, -4.1)], .8, P1, .1, 3)
            k.pointe((x * 1.4, y0 + .8, .8), (x * 1.4, y0 + .3, 2.2), .7, P1)
    # ---- queue balayée vers la droite, gerbe de cristal au bout
    def tq(k, i, n, a, l, g0, g1):
        s = 1 if k.R[1, 1] >= 0 else -1; g = (g0 + g1) / 2; k.b(0, 0, -l / 2, g1, g1 * .88, l * 1.16, B, haut=(2, g0 / g1)); k.b(0, s * g * .3, -l * .45, g * .76, g * .5, l * .85, B2); k.b(0, -s * g * .4, -l / 2, g * .7, g * .24, l * 1.05, P2)
        for j in (0, 1): z = -l * (.15 + .5 * j); cristal((0, s * g * .4, z), (0, s * (g * .45 + 1.5 - i * .08), z + .7), g * .3, j == 1); [cristal((q * g * .42, 0, z), (q * (g * .5 + .9), s * .5, z + .5), g * .25) for q in (-1, 1) if j == 0]
    with k.chaine("queue", [(0, 7.0, 4.4), (.1, 5.0, 7.0), (.8, 3.2, 9.2), (2.6, 2.2, 10.8), (5.0, 2.0, 11.4), (7.2, 3.0, 10.8)], 3.0, .9, tq):
        k.b(0, 0, 0, 1.4, 1.4, 1.4, B2, (0, 0, 45)); k.marque("queue", 0, 0, -1.6); k.pointe((0, 0, 0), (0, 0, -3.4), 1.0, GL, .1, cotes=2)
        for i in range(6): a = i * np.pi / 3; cristal((0, 0, -.1), (np.cos(a) * 2.0, np.sin(a) * 2.0, -1.8 + (i % 2)), .7, i % 2 == 0)
    # ---- buste penché vers l'avant, plastron clair en lames
    with k.os("torse", (0, 7.6, 1.2)):
        bloc(k, 0, 1.4, -1.6, 5.2, 5.4, 5.2, B, (24, 0, 0)); bloc(k, 0, 3.0, -2.9, 4.8, 4.4, 4.2, B, (30, 0, 0)); k.b(0, 4.2, -.4, 2.8, .9, 3.6, B2, (34, 0, 0))
        for i in range(5): u = i / 4; k.b(0, -1.5 + u * 5.4, -3.0 - 2.1 * u + (.5 if i == 0 else 0), 3.4 - .25 * i, 1.75, 1.9, P1 if i % 2 else P2, (17, 0, 0))
        for q in (-1, 1):
            k.b(q * 2.0, 2.4, -3.7, 1.5, 3.2, 1.7, B2, (24, -q * 20, 0)); k.b(q * 2.55, .9, -1.4, .6, 3.4, 3.2, B2, (24, 0, 0)); [cristal((q * 2.2, 4.0 - i * .5, -2.2 + i * 1.2), (q * 3.6, 5.6 - i * .5, -1.4 + i * 1.4), .75, i == 1) for i in range(3)]
            k.fente([(q * 1.7, 3.6, -5.0), (q * 2.2, 2.4, -4.9), (q * 1.7, 1.2, -4.2)], .22, CY)
        gerbe(0, 5.0, -1.4, 2.2, .85); gerbe(0, 4.0, .4, 2.1, .85); k.marque("coeur", 0, 2.4, -5.2)
        # ---- cou : gorge claire, veine de lumière
        def tc(k, i, n, a, l, g0, g1):
            g = (g0 + g1) / 2; k.b(0, 0, -l / 2, g1, g1, l * 1.25, B, haut=(2, g0 / g1)); bloc(k, 0, 0, 0, g0 * .98, g0 * .98, g0 * .9, B); k.b(0, g * .24, -l / 2, g * 1.1, g * .5, l * .8, B2)
            for j in (0, 1): z = -l * (.2 + .5 * j); k.b(0, -g * .46, z, g * .74, g * .3, l * .5, P1 if (i + j) % 2 else P2, (-12, 0, 0)); cristal((0, g * .42, z), (0, g * .5 + 2.0, z + 1.2), .8, False); [cristal((q * g * .4, g * .3, z), (q * (g * .5 + .9), g * .6 + .3, z + .8), .5, True) for q in (-1, 1)]
            [k.b(q * g * .5, -g * .16, -l * .5, .2, .26, l * .55, CY, neon=True) for q in (-1, 1)]
        with k.chaine("cou", [(0, 4.0, -3.2), (0, 5.9, -4.5), (0, 7.8, -5.2)], 3.2, 2.3, tc):
            with droit(k, "tete", (0, 0, 0), (-6, 0, 0)):
                bloc(k, 0, .4, .1, 2.6, 2.5, 2.6, B); bloc(k, 0, .9, -1.7, 3.5, 2.6, 3.8, B); k.b(0, 2.05, -1.9, 2.4, .7, 3.4, B2, (-12, 0, 0)); k.b(0, 2.3, -2.9, 1.0, .6, 2.4, B3, (-18, 0, 0))
                k.b(0, .45, -5.2, 1.7, 1.1, 4.4, B2, (-3, 0, 0), haut=(2, 1.5)); k.b(0, 1.05, -4.9, .9, .5, 4.2, B3, (-9, 0, 0)); k.b(0, .5, -7.4, 1.95, 1.2, 1.0, B); k.b(0, 1.0, -7.2, 1.2, .5, .9, B2); k.d(.5, .85, -7.92, .34, .24, .12, CY, (0, 0, 25), neon=True)
                [k.b(q * 1.55, .1, -2.4, .8, 1.8, 3.0, B2, (0, q * -8, 0)) for q in (-1, 1)]; k.b(0, -.2, -5.1, 1.5, .4, 4.8, "#28506e"); k.b(0, -.6, -2.6, 2.0, 2.0, 1.4, CY, neon=True)
                k.dents(-.8, .8, 0, -7.6, 4, 1.0, "#eefaff", g=.42); k.dents_cote(1.0, 0, -6.6, -3.4, 5, .85, "#eefaff", g=.4); k.marque("gueule", 0, -.8, -7.2); oeil(k, 1.25, 1.4, -3.6, 1.15, CY, "#eaffff", 34, 22, B2)
                for q in (-1, 1):  # crinière d'éclats couchés vers l'arrière
                    for x, y, z, X, Y, Z, g, n in ((.6, 2.1, -1.8, 1.1, 4.7, 1.6, .95, 0), (1.3, 1.9, -1.4, 2.8, 4.0, 1.8, .9, 0), (1.6, 1.2, -1.2, 3.6, 2.9, 1.7, .8, 0), (1.7, .4, -1.2, 3.7, 1.0, 1.5, .75, 0), (1.5, -.5, -1.6, 3.0, -.8, .7, .65, 0), (.9, 2.1, -.8, 2.0, 3.8, 2.3, .7, 1), (1.6, 1.0, -.6, 3.2, 1.9, 2.0, .6, 1)): cristal((q * x, y, z), (q * X, Y, Z), g, bool(n))
                cristal((0, 2.2, -2.0), (0, 4.8, .9), 1.0); cristal((0, 1.0, -6.9), (0, 2.3, -6.7), .6)
                with k.os("machoire", (0, -.5, -1.7), (-31, 0, 0)):
                    bloc(k, 0, -.1, -.1, 2.9, 1.3, 1.8, B); k.b(0, -.3, -3.1, 1.5, .65, 5.0, B2, haut=(2, 1.5)); k.b(0, -.45, -5.3, 1.45, .8, .9, B); k.b(0, -.62, -3.0, 1.2, .3, 4.2, P1); k.b(0, .12, -2.8, .75, .3, 3.8, CY, (3, 0, 0), neon=True)
                    k.dents(-.55, .55, 0, -5.55, 3, .9, "#eefaff", False, g=.4); k.dents_cote(.85, 0, -4.7, -1.8, 5, .75, "#eefaff", False, g=.36); cristal((0, -.7, -5.0), (0, -2.0, -5.0), .6); [cristal((q * .8, -.4, -2.2), (q * 1.5, -1.6, -1.4), .5) for q in (-1, 1)]
        for x, L in ((-1, "G"), (1, "D")):
            with k.os("bras" + L, (x * 2.3, 2.6, -3.6), (0, 0, x * 14)):  # petits bras griffus, prêts à saisir
                bloc(k, x * .2, -.1, 0, 2.1, 2.3, 2.2, B); membre(k, (x * .2, -.4, 0), (x * .3, -2.8, .5), 1.7, 1.3, B); k.b(x * .75, -1.2, .1, .6, 1.8, 1.4, B2); cristal((x * .3, -2.4, .8), (x * .5, -2.2, 2.2), .6, True)
                with k.os("avant" + L, (x * .3, -2.8, .4), (66, 0, x * -10)):
                    k.b(0, 0, 0, 1.5, 1.5, 1.5, B, (45, 0, 0)); k.b(0, -1.5, 0, 1.2, 2.7, 1.3, B2, haut=(1, 1.2)); k.b(0, -1.4, .55, .8, 1.8, .5, B3); k.b(0, -3.0, 0, 1.6, 1.2, 1.2, B)
                    for i in range(3): X = (i - 1) * .6; k.corne([(X, -3.3, .1), (X * 1.5, -4.2, .3), (X * 1.6, -5.0, -.5)], .52, P1, .08, 3)
                    k.pointe((-x * .7, -2.9, -.3), (-x * 1.1, -3.8, -1.0), .45, P1); x > 0 and k.marque("main", 0, -4, 0)
            with k.os("aile" + L, (x * 1.7, 4.2, .2)):
                bloc(k, 0, 0, 0, 2.0, 2.0, 2.4, B2); W = (4.4, 6.0, 1.4)
                aile(k, x, [[W, (8.4, 7.2, 2.6), (11.2, 5.0, 4.2)], [W, (8.2, 2.6, 3.8), (10.4, -2.8, 5.8)], [W, (5.4, .8, 4.4), (6.4, -5.0, 6.8)], [(2.4, 3.0, 1.0), (2.4, -1.0, 3.6), (2.0, -4.2, 6.2)]], B2, GL, givre, .66, cols=4, astres=eclats, lueur=CY, pouce=.74)
    alleger(k); echelle(k, .98)

# ================================================================ 3e : le serpent à plumes
E1, E2, E3, OE, OC, RG, RV, JA, FE = "#1b5c3a", "#25774a", "#339660", "#c98f2b", "#e8b445", "#8f1f2b", "#c23338", "#25f0b8", "#ff5a2a"
def plume(k, a, b, l, c, bout, plat=(0, 0, 1), ep=.26, part=.62):
    """Plume plate de a vers b : la hampe, puis la pointe d'une autre couleur."""
    a, b, n = (np.array(v, float) for v in (a, b, plat)); e = b - a; L = np.linalg.norm(e); e /= L; w = np.cross(e, n); w /= np.linalg.norm(w); n = np.cross(w, e); R = k.R @ np.stack([w, e, n], 1); m = a + e * L * part
    for p, q, g, co, t in ((a, m, l, c, 1.15), (m - e * .1, b, l * 1.15, bout, .28)): k.L.append((k.o + k.R @ ((p + q) / 2), R, np.array([g, np.linalg.norm(q - p), ep]) / 2, h(co), None, None, False, (1, t), None))
def tube(k, pts, g, bout, dessin):
    """Comme k.chaine mais d'une seule pièce (os ouvert) : les anneaux posés au sol. Le dessus reste vers le haut."""
    P = [np.array(p, float) for p in pts]; n = len(P) - 1
    for i in range(n):
        z = P[i] - P[i + 1]; l = np.linalg.norm(z); z /= l; x = np.cross([0, 1., 0], z); x /= np.linalg.norm(x); o, R = k.o, k.R; k.o = o + R @ P[i]; k.R = R @ np.stack([x, np.cross(z, x), z], 1); dessin(k, i, n, 0, l, g + (bout - g) * i / n, g + (bout - g) * (i + 1) / n); k.o, k.R = o, R

@monstre("3e")
def serpent_a_plumes(k):
    def glyphe(x, y, z, t, r=(0, 0, 0), n=0):  # signes de jade : œil carré, crochet, barre
        with k.en(x, y, z, r):
            if n % 3 == 0: k.b(0, 0, 0, t, .12, t, JA, neon=True); k.b(0, -.04, 0, t * .55, .16, t * .55, E1); k.b(0, -.08, 0, t * .24, .16, t * .24, JA, neon=True)
            elif n % 3 == 1: k.b(-t * .3, 0, 0, t * .24, .12, t, JA, neon=True); k.b(.05, 0, -t * .4, t * .8, .12, t * .22, JA, neon=True); k.b(t * .3, 0, .05, t * .24, .12, t * .5, JA, neon=True)
            else: [k.b(q * t * .25, 0, 0, t * .22, .12, t * .85, JA, (0, q * 32, 0), neon=True) for q in (-1, 1)]
    # ---- les anneaux au sol : un tour complet, puis la queue remonte par-dessus
    def anneau_sol(k, i, n, a, l, g0, g1):
        g = (g0 + g1) / 2; k.b(0, 0, -l / 2, g, g * .7, l * 1.3, E1); k.b(0, 0, -l / 2, g * .74, g, l * 1.24, E2 if i % 2 else E1); k.b(0, g * .43, -l * .5, g * .5, g * .22, l * .72, E3, (6, 0, 0)); [k.b(q * g * .4, g * .3, -l * .5, g * .34, g * .34, l * .74, E3 if i % 2 else E2, (6, 0, q * -45)) for q in (-1, 1)]
        for q in (-1, 1): k.b(q * g * .49, -g * .24, -l / 2, .3, g * .16, l * 1.24, OE)
        if g > 3: [glyphe(q * (g * .5 + .02), g * .06, -l / 2, 1.1, (0, 0, q * 90), i) for q in (-1, 1) if q > 0 or i % 3 == 0]
        k.pointe((0, g * .45, -l * .3), (0, g * .5 + 1.1, .3), .6, RV if i % 2 else OC)
    cercle = lambda t, R, y: (R * np.sin(np.radians(t)), y, 2.7 - R * np.cos(np.radians(t)))
    tube(k, [cercle(t, 6.1, 1.78) for t in np.linspace(12, 338, 13)], 3.55, 3.4, anneau_sol); tube(k, [cercle(t, R, y) for t, R, y in ((338, 6.0, 1.8), (366, 5.0, 2.7), (394, 4.3, 3.9), (424, 3.9, 4.3), (456, 3.8, 4.2))], 3.0, 2.3, anneau_sol)
    # ---- serres au pied du cou
    for q in (-1, 1):
        membre(k, (q * 1.6, 3.4, -3.8), (q * 3.0, 1.0, -5.6), 2.2, 1.7, E2); k.b(q * 2.6, 2.4, -5.3, 1.5, 1.7, 1.0, E3, (30, q * -14, 0)); k.b(q * 3.1, .55, -6.0, 2.2, 1.1, 2.0, E1, (0, q * -12, 0)); k.b(q * 3.1, 1.1, -5.9, 1.7, .4, 1.6, OE, (0, q * -12, 0))
        for i in (-1, 0, 1): k.corne([(q * 3.2 + i * .72, .55, -6.8), (q * 3.3 + i * .85, .75, -7.6), (q * 3.35 + i * .95, .06, -8.5)], .58, OC, .1, 3)
    # ---- bout de la queue : éventail de plumes
    def tq(k, i, n, a, l, g0, g1): g = (g0 + g1) / 2; k.b(0, 0, -l / 2, g, g * .8, l * 1.2, E1); k.b(0, 0, -l / 2, g * .75, g, l * 1.1, E2); k.masse(0, 0, 0, g0, g0, g0, E1); k.b(0, 0, -l * .8, g * 1.1, g * 1.1, .4, OE)
    with k.chaine("queue", [cercle(456, 3.8, 4.2), (2.6, 4.6, 6.6), (.6, 5.6, 8.4), (-1.0, 7.2, 9.6)], 2.3, 1.2, tq):
        k.marque("queue", 0, 0, -3); k.b(0, 0, 0, 1.5, 1.5, 1.0, OE)
        with droit(k, "queue4", (0, 0, 0)):
            for i in range(9): t = np.radians(-14 + i * 26); u = np.array([np.cos(t), np.sin(t), .35]); plume(k, u * .4, u * (5.0 if i % 2 else 4.1), 1.1, RV if i % 2 else E3, OC)
            for i in range(6): t = np.radians(10 + i * 32); u = np.array([np.cos(t), np.sin(t), -.15]); plume(k, u * .3 + [0, 0, -.35], u * 2.8 + [0, 0, -.35], .95, RG, RV)
    # ---- le buste dressé comme un cobra : dos d'écailles, plastron gravé bordé d'or
    def tc(k, i, n, a, l, g0, g1):
        g = (g0 + g1) / 2; bloc(k, 0, 0, 0, g0 * .98, g0 * .9, g0 * .8, E1); k.b(0, 0, -l / 2, g1, g1 * .78, l * 1.2, E1, haut=(2, g0 / g1)); k.b(0, g * .1, -l / 2, g1 * .78, g1 * .9, l * 1.12, E2, haut=(2, g0 / g1))
        for j in range(2):
            z = -l * (.24 + .5 * j); k.b(0, g * .46, z, g * .56, .5, l * .44, E3, (12, 0, 0)); [k.b(q * g * .47, g * .12, z, .5, g * .5, l * .42, E3 if (i + j) % 2 else E2, (12, 0, q * 10)) for q in (-1, 1)]
            k.b(0, -g * .42, z, g * .6, .5, l * .52, E2, (-7, 0, 0)); [k.b(q * g * .37, -g * .42, z, g * .19, .72, l * .5, OE if j else OC, (-7, 0, 0)) for q in (-1, 1)]; [k.b(q * g * .13, -g * .42 - .3, z + l * .15, g * .34, .16, .2, OC, (0, q * -28, 0)) for q in (-1, 1)]; glyphe(0, -g * .42 - .3, z - l * .06, g * .3, (-7, 0, 0), i * 2 + j)
            k.pointe((0, g * .45, z), (0, g * .5 + 1.5, z + 1.0), .75, RV if j else OC)
        if i == 2:
            for x, L in ((-1, "G"), (1, "D")): ailes(x, L, g, l)
    def ailes(x, L, g, l):  # trois rangs de plumes : longues à bout d'or, rouges, vertes
        S = np.array([x, 1, 1])
        def rang(O, T, a0, a1, l0, l1, n):
            for i in range(n):
                u = i / (n - 1); p = np.array(O) * (1 - u) + np.array(T) * u; t = np.radians(a0 + (a1 - a0) * u); e = np.array([np.cos(t), np.sin(t), .48]); L_ = l0 + (l1 - l0) * u
                plume(k, p * S, (p + e * L_) * S, 1.12, E2 if i % 2 else E3, OC if i % 2 else OE, ep=.24, part=.66); plume(k, (p + [0, 0, -.28]) * S, (p + e * L_ * .68 + [0, 0, -.28]) * S, 1.05, RV if i % 2 else RG, RG if i % 2 else RV, ep=.26, part=.7); plume(k, (p + [0, .1, -.58]) * S, (p + e * L_ * .36 + [0, 0, -.55]) * S, 1.2, E3 if i % 2 else E2, E1, ep=.3, part=.7)
        with droit(k, "aile" + L, (x * g * .36, g * .16, -l * .5)):
            P, T = (4.6, 4.0, .9), (8.2, 3.7, 2.6); k.masse(0, 0, 0, 2.0, 2.0, 2.0, E2); k.corne([(0, 0, 0), (x * 2.2, 1.6, .4), (x * P[0], P[1], P[2])], 1.7, E1, 1.5, 4); k.corne([(x * .4, .7, -.3), (x * 2.2, 2.3, .0), (x * P[0], P[1] + .5, P[2] - .2)], 1.0, E3, .9, 3); rang((1.2, .5, .5), (4.4, 3.4, 1.0), -78, -72, 3.6, 6.6, 6)
            with k.os("aile2" + L, (x * P[0], P[1], P[2])):
                with k.en(-x * P[0], -P[1], -P[2]):
                    k.masse(x * P[0], P[1], P[2], 2.0, 2.0, 2.0, E3); k.corne([(x * P[0], P[1], P[2]), (x * 6.6, 4.4, 1.3), (x * T[0], T[1], T[2])], 1.5, E1, .9, 4); k.b(x * 6.3, 4.8, 1.2, 2.6, .5, 1.3, E3, (0, 0, x * -4)); rang((4.7, 3.5, 1.0), (8.2, 3.6, 2.6), -78, -14, 7.4, 4.3, 8)
                    k.corne([(x * 4.6, 4.7, .6), (x * 4.5, 5.8, .1), (x * 3.9, 6.6, -.8)], .8, OC, .1, 4); k.fente([(x * 5.2, 5.05, .3), (x * 6.4, 5.15, .5), (x * 7.4, 4.8, .9)], .22, JA)
    with k.os("torse", (0, 2.2, -2.6)):
        k.masse(0, -.1, 0, 4.0, 3.8, 4.0, E1)
        with k.chaine("cou", [(0, 0, 0), (0, 2.7, -2.0), (0, 5.8, -2.2), (0, 8.9, -1.0), (0, 11.4, -.9)], 3.9, 2.9, tc):
            k.marque("coeur", 0, -1.6, 2)
            with droit(k, "tete", (0, 0, 0), (-8, 0, 0)):
                bloc(k, 0, .4, .1, 3.2, 3.0, 3.0, E1); bloc(k, 0, .9, -1.8, 4.2, 2.9, 4.0, E1); k.b(0, 2.2, -1.9, 3.0, .7, 3.4, E2, (-10, 0, 0)); k.b(0, 2.5, -2.4, 1.3, .6, 3.0, E3, (-14, 0, 0)); k.b(0, 2.75, -2.0, .5, .5, 2.6, OC, (-14, 0, 0))
                k.b(0, .55, -5.2, 2.5, 1.35, 3.8, E2, (-4, 0, 0), haut=(2, 1.35)); k.b(0, 1.3, -4.9, 1.3, .5, 3.6, E3, (-9, 0, 0)); k.b(0, .65, -7.0, 2.7, 1.4, 1.0, E1); k.b(0, 1.35, -6.9, 1.9, .5, .9, E3); k.d(.7, .95, -7.52, .42, .3, .12, JA, (0, 0, 25), neon=True); [k.b(q * 1.38, .1, -5.2, .3, .4, 3.9, OE, (-3, q * -5, 0)) for q in (-1, 1)]; k.b(0, .02, -7.3, 2.8, .32, .6, OE)
                [k.b(q * 1.85, .0, -2.4, .9, 2.0, 3.0, E2, (0, q * -8, 0)) for q in (-1, 1)]; [glyphe(q * 2.36, .1, -2.4, .9, (0, q * -8, q * -90), 1) for q in (-1, 1)]
                k.b(0, -.2, -5.0, 2.2, .4, 4.4, "#7a1622"); k.b(0, -.7, -2.8, 2.4, 2.1, 1.2, FE, neon=True); k.dents(-1.1, 1.1, -.05, -7.2, 5, 1.05, g=.46); k.dents_cote(1.3, -.05, -6.2, -3.4, 4, .85, g=.44); [k.corne([(q * .85, .1, -6.9), (q * .9, -1.0, -7.1), (q * .85, -2.1, -6.8)], .55, "#f6efdc", .08, 3) for q in (-1, 1)]; k.marque("gueule", 0, -.9, -6.8)
                oeil(k, 1.55, 1.5, -3.75, 1.2, JA, "#e8fff6", 34, 22, E3); [k.b(q * 1.7, 2.35, -3.7, 2.1, .3, .6, OC, (0, q * -34, q * 22)) for q in (-1, 1)]
                # couronne de plumes : deux rangs en soleil derrière le crâne
                for i in range(15): t = np.radians(-32 + i * 244 / 14); u = np.array([np.cos(t) * 1.05, np.sin(t), 0]); d = 5.3 if i % 2 == 0 else 4.5; plume(k, u * 1.1 + [0, .7, -.4], u * d + [0, .7, 1.6], 1.05, RV if i % 2 == 0 else RG, OC if i % 2 == 0 else OE, (0, .0, 1), .28, .55)
                for i in range(12): t = np.radians(-22 + i * 224 / 11); u = np.array([np.cos(t) * 1.05, np.sin(t), 0]); plume(k, u * 1.2 + [0, .8, -1.2], u * 3.2 + [0, .8, .1], .95, E3 if i % 2 else E2, RV if i % 2 else OC, (0, 0, 1), .3, .6)
                with k.os("machoire", (0, -.55, -1.7), (-31, 0, 0)):
                    bloc(k, 0, -.1, -.1, 3.4, 1.4, 1.9, E1); k.b(0, -.35, -3.0, 2.2, .7, 4.8, E2, haut=(2, 1.4)); k.b(0, -.5, -5.0, 2.1, .95, 1.0, E1); k.b(0, .02, -2.8, 1.8, .2, 4.0, "#7a1622"); [k.b(q * 1.2, -.1, -3.0, .25, .35, 4.4, OE, (0, q * -4, 0)) for q in (-1, 1)]
                    k.b(0, .2, -2.8, .9, .3, 3.0, RV, (6, 0, 0)); [k.pointe((0, .4, -4.0), (q * .7, .9, -6.2), .4, RV) for q in (-1, 1)]; k.dents(-.85, .85, -.05, -5.3, 4, .95, None or "#f6efdc", False, g=.44); k.dents_cote(1.15, -.05, -4.4, -1.8, 4, .75, "#f6efdc", False, g=.4)
                    k.corne([(0, -.9, -4.9), (0, -2.2, -5.0), (0, -3.4, -4.6)], .85, OC, .1, 4); [plume(k, (q * .6, -.8, -4.0), (q * 1.0, -2.3, -3.2), .5, RG, OC, (1, 0, 0)) for q in (-1, 1)]
    alleger(k)

# ================================================================ 6e : l'hydre des marais
M1, M2, M3, OL, OL2, U1, U2, U3, BR, BR2, AC, AC2 = "#26382e", "#34503c", "#47694a", "#6a6d38", "#85854a", "#432673", "#5c349c", "#7547bd", "#94652f", "#bd8a45", "#66f51e", "#c4ff4a"
@contextmanager
def fil_a_plomb(k, x, y, z):
    """Repère d'aplomb à cet endroit : la bave pend droit quelle que soit la mâchoire."""
    o, R = k.o, k.R; k.o, k.R = o + R @ np.array([x, y, z], float), np.eye(3); yield k; k.o, k.R = o, R
def cou_courbe(k, nom, pts, g, bout, dessin, n=8, coupure=.5):
    """Cou courbe sur deux os (nom1, nom2) : anneaux le long d'une courbe lisse, dos vers l'arrière. Rend un contexte ouvert au bout, sur le second os."""
    P = np.array(pts, float); t = np.linspace(0, len(P) - 1, 80); i = np.minimum(t.astype(int), len(P) - 2); f = (t - i)[:, None]; G = lambda j: P[np.clip(j, 0, len(P) - 1)]
    Q = .5 * (2 * G(i) + (G(i + 1) - G(i - 1)) * f + (2 * G(i - 1) - 5 * G(i) + 4 * G(i + 1) - G(i + 2)) * f ** 2 + (3 * G(i) - G(i - 1) - 3 * G(i + 1) + G(i + 2)) * f ** 3); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1))]
    S = [np.array([np.interp(u * L[-1] / n, L, Q[:, j]) for j in range(3)]) for u in range(n + 1)]; m = int(round(n * coupure))
    def repere(a, b): z = (a - b) / np.linalg.norm(a - b); x = np.cross([0, 1., 1.], z); x /= np.linalg.norm(x); return np.stack([x, np.cross(z, x), z], 1)
    def anneaux(o, R, j0, j1):
        for j in range(j0, j1): k.o, k.R = o + R @ S[j], R @ repere(S[j], S[j + 1]); dessin(k, j, n, 0, np.linalg.norm(S[j + 1] - S[j]), g + (bout - g) * j / n, g + (bout - g) * (j + 1) / n)
    @contextmanager
    def ouvrir():
        from monstres import rot
        o, R, avant = k.o, k.R, k.actuel; k._noter(avant)
        for r, (j0, j1) in enumerate(((0, m), (m, n))):
            nm = f"{nom}{r + 1}"; k.squelette[nm] = (k.actuel, o + R @ S[j0], R @ repere(S[j0], S[j1])); k.actuel = nm; anneaux(o, R, j0, j1); k._noter(nm)
        k.o, k.R = o + R @ S[-1], R @ repere(S[-2], S[-1]); yield k
        k._noter(k.actuel); k.actuel, k.o, k.R = avant, o, R
    return ouvrir()

@monstre("6e")
def hydre(k):
    # ---- corps massif, dos en carapace violette et bronze, ventre olive
    bloc(k, 0, 6.6, 1.6, 6.2, 5.2, 6.4, M1); bloc(k, 0, 6.4, 5.2, 6.0, 5.2, 4.8, M1); k.b(0, 4.2, 1.8, 3.6, .8, 6.6, OL); [k.b(0, 3.95, -.4 + i * 2.1, 3.9, .54, 1.0, OL2) for i in range(3)]
    for i in range(3):
        z = .5 + i * 2.3; y = 9.3 - i * .4; k.b(0, y + .15, z, 3.0, .55, 2.1, U2 if i % 2 else U1, (-12, 0, 0)); k.pointe((0, y, z), (0, y + 2.6 - i * .2, z + 1.5), 1.1, BR2 if i % 2 else M3)
        for q in (-1, 1): k.b(q * 2.25, y - .6, z, 1.9, .55, 2.0, M2 if i % 2 else M3, (-10, 0, q * -32)); k.pointe((q * 2.4, y - .5, z), (q * 3.6, y + 1.0, z + 1.1), .8, M3 if i % 2 else BR2); k.b(q * 3.03, 6.6 - i * .1, z, .54, 2.6, 1.8, OL if i % 2 else M2, (8, 0, q * 4))
    [k.fente([(q * 3.32, 7.7, -.2), (q * 3.36, 6.8, .8), (q * 3.36, 7.2, 1.9), (q * 3.34, 6.2, 2.9)], .24, AC) for q in (-1, 1)]
    # ---- quatre pattes de colosse
    for x, L in ((-1, "G"), (1, "D")):
        for no, px, py, pz, e in ((1, 2.9, 7.4, -2.2, 1.), (2, 2.8, 7.2, 5.2, 1.06)):
            with k.os(f"patte{L}{no}", (x * px, py, pz)):
                y0 = -py; av = no == 1; bloc(k, x * .6, -1.0, 0, 3.2 * e, 4.6, 4.0 * e, M1, (0 if av else -10, 0, x * 7)); k.b(x * 2.05, -.5, -.1, .54, 2.9, 3.0, U1, (0, 0, x * 9)); k.b(x * 2.25, -.4, -.1, .54, 1.9, 2.1, U2, (0, 0, x * 9)); k.b(x * 2.5, -.4, -.1, .35, .9, 1.1, BR2, (45, 0, x * 9))
                [k.pointe((x * (1.6 + j * .3), 1.0 - j * 1.1, .3 + j * .7), (x * (3.1 + j * .2), 2.5 - j * 1.2, 1.0 + j * 1.1), .85, BR2 if j else M3) for j in range(2)]
                h1, h2 = ((x * 1.4, -4.0, .7), (x * 1.6, y0 + 1.0, -.7)) if av else ((x * 1.3, -4.2, 1.1), (x * 1.6, y0 + 1.0, .1)); membre(k, (x * .9, -1.8, -.4), h1, 2.9, 2.3, M2); k.b(x * 1.3, -3.4, -1.3 if not av else -.8, 2.3, 1.7, 1.3, OL2, (-14, 0, 0)); k.pointe((x * 1.3, -3.2, -1.6 if not av else -1.1), (x * 1.5, -2.5, -3.0 if not av else -2.4), .85, BR2); membre(k, h1, h2, 2.2, 2.6, M1)
                z = h2[2]; k.b(x * 1.6, -5.2, z - .95, 1.7, 1.6, .54, M3, (12, 0, 0)); k.b(x * 1.65, y0 + .8, z - .3, 3.0, 1.6, 3.0, M2); k.b(x * 1.65, y0 + .5, z - 1.3, 3.5, 1.0, 1.9, M1); k.b(x * 1.65, y0 + 1.5, z - .7, 2.1, .54, 2.0, U1, (-14, 0, 0))
                for i in range(3): X = x * 1.65 + (i - 1) * 1.12; k.corne([(X, y0 + .7, z - 1.9), (X * 1.02, y0 + 1.0, z - 2.9), (X * 1.04, y0 + .06, z - 3.9)], .86, BR, .1, 3)
    def tq(k, i, n, a, l, g0, g1):
        s = 1 if k.R[1, 1] >= 0 else -1; g = (g0 + g1) / 2; k.b(0, 0, -l / 2, g1, g1 * .86, l * 1.18, M1, haut=(2, g0 / g1)); k.b(0, s * g * .42, -l * .45, g * .7, .54, l * .85, U1 if i % 2 else U2); k.b(0, -s * g * .4, -l / 2, g * .7, .54, l * 1.05, OL)
        for j in (0, 1): z = -l * (.15 + .5 * j); k.pointe((0, s * g * .4, z), (0, s * (g * .45 + 1.5 - i * .15), z + .6), g * .32, BR2 if j else M3); [k.pointe((q * g * .4, 0, z), (q * (g * .5 + .9), s * .5, z + .5), g * .26, U3) for q in (-1, 1) if j]
    with k.chaine("queue", [(0, 6.4, 6.6), (0, 4.6, 9.0), (.8, 3.0, 10.8), (2.6, 2.0, 12.0), (5.0, 1.7, 12.2)], 3.7, 1.1, tq):
        k.marque("queue", 0, 0, -1.6); k.pointe((0, 0, .3), (0, 0, -2.6), 1.2, U2); [k.pointe((0, 0, 0), p, .7, BR2) for p in ((1.3, .4, -1.2), (-1.3, .4, -1.2), (0, 1.3, -.9))]
    def crane(k, e, no, bave):
        """Une tête de l'hydre, taille e, avec sa mâchoire et ses filets d'acide."""
        E = lambda *v: tuple(np.array(v) * e); B = lambda x, y, z, l, ha, p, c, r=(0, 0, 0), **q: k.b(x * e, y * e, z * e, l * e, ha * e, p * e, c, r, **q); s = "" if no == 1 else str(no); ivoire = "#efe6cf"
        bloc(k, 0, .5 * e, -1.1 * e, 3.1 * e, 2.5 * e, 3.6 * e, M1); B(0, 1.7, -1.2, 2.3, .54, 3.2, U1, (-10, 0, 0)); B(0, 1.95, -1.6, 1.2, .5, 2.4, U3, (-14, 0, 0)); B(0, .4, -4.2, 1.7, 1.1, 3.5, U1, (-4, 0, 0), haut=(2, 1.4)); B(0, 1.0, -4.0, 1.0, .5, 3.2, U3, (-9, 0, 0)); B(0, .5, -5.8, 1.9, 1.15, .9, U2)
        for q in (-1, 1):
            B(q * .5, .72, -6.28, .34, .26, .12, AC, (0, 0, q * 25), neon=True); B(q * 1.5, .0, -1.7, .54, 1.7, 2.6, M2, (0, q * -8, 0)); B(q * 1.5, .75, -1.5, .7, .54, 2.2, U2, (0, q * -8, 0))
            corne2(k, [E(q * .9, 1.6, -.9), E(q * 1.6, 2.4, .1), E(q * 2.2, 2.9, 1.4), E(q * 2.3, 3.8, 2.6)], .9 * e, BR, BR2, 2); corne2(k, [E(q * 1.4, .5, -.8), E(q * 2.3, .7, .2), E(q * 3.1, 1.3, 1.0)], .62 * e, BR, BR2, 2)
        [k.pointe(E(0, 1.8 - j * .3, -1.5 + j * 1.3), E(0, 3.3 - j * .5, -.6 + j * 1.6), .7 * e, U3) for j in range(2)]; B(0, -.15, -4.0, 1.5, .35, 3.9, "#3a2348"); B(0, -.6, -2.0, 1.8, 1.8, 1.1, AC, neon=True)
        oeil(k, 1.12 * e, 1.15 * e, -2.95 * e, 1.0 * e, AC2, None, 32, 22, U2); k.dents(-.78 * e, .78 * e, -.05 * e, -6.0 * e, 4, .95 * e, ivoire, g=.42 * e); k.dents_cote(.95 * e, -.05 * e, -4.8 * e, -3.2 * e, 2, .8 * e, ivoire, g=.42 * e); k.marque("gueule" + s, *E(0, -.8, -5.6))
        with k.os("machoire" + s, E(0, -.5, -1.2), (-32, 0, 0)):
            B(0, -.05, 0, 2.6, 1.2, 1.7, M1); B(0, -.3, -2.5, 1.5, .56, 4.2, M2, haut=(2, 1.45)); B(0, -.45, -4.2, 1.45, .85, .9, U1); B(0, .1, -2.4, .9, .3, 3.6, AC, (3, 0, 0), neon=True); k.dents(-.55 * e, .55 * e, 0, -4.45 * e, 3, .85 * e, ivoire, False, g=.42 * e); k.dents_cote(.85 * e, 0, -3.4 * e, -1.9 * e, 2, .7 * e, ivoire, False, g=.4 * e); k.pointe(E(0, -.7, -4.0), E(0, -1.8, -3.7), .55 * e, BR2)
            with fil_a_plomb(k, 0, .1 * e, -4.55 * e):  # acide : nappe, filets, goutte
                k.b(0, -.1, 0, .9 * e, .5, .5, AC, neon=True)
                for x, l in ((-.28, bave * .55), (.12, bave), (.45, bave * .35)): k.pointe((x * e, 0, -.1), (x * e, -l, -.1), .36, AC, .35, neon=True)
                k.b(.12 * e, -bave, -.1, .3, .42, .3, AC, (0, 45, 0), neon=True)
    with k.os("torse", (0, 7.0, -.6)):
        bloc(k, 0, .2, -1.4, 6.6, 5.8, 5.0, M1); k.b(0, 2.6, -.4, 4.6, 1.5, 3.4, M2, (18, 0, 0)); [k.b(q * 2.6, .8, -2.6, 1.9, 3.4, 2.2, U1, (6, q * -30, q * -8)) for q in (-1, 1)]; [k.b(q * 2.9, 1.4, -3.1, 1.3, 1.6, 1.6, U2, (6, q * -30, q * -8)) for q in (-1, 1)]
        for i in range(5): k.b(0, 1.6 - i * 1.0, -3.5 + (0, .0, .15, .55, 1.2)[i], 3.4 - abs(i - 1) * .25, 1.2, 1.2, OL2 if i % 2 else OL, (6 + i * 9, 0, 0))
        for q in (-1, 1): k.fente([(q * 1.95, 1.7, -4.0), (q * 1.8, .6, -4.1), (q * 2.1, -.5, -3.8), (q * 1.7, -1.5, -3.2)], .26, AC)
        k.b(0, .1, -4.1, 1.0, 1.0, .5, AC2, (0, 0, 45), neon=True); k.marque("coeur", 0, .1, -4.5)
        def tc(k, i, n, a, l, g0, g1):
            g = (g0 + g1) / 2; i == round(n * .5) and k.b(0, 0, 0, g0 * .96, g0 * .96, g0 * .96, M1, (45, 0, 0)); k.b(0, 0, -l / 2, g, g * .84, l * 1.34, M2 if i % 2 else M3); k.b(0, -g * .43, -l / 2, g * .72, .54, l * .95, OL2 if i % 2 else OL, (-9, 0, 0)); k.b(0, g * .46, -l / 2, g * .66, .54, l * .86, U2 if i % 2 else U1, (10, 0, 0)); k.pointe((0, g * .45, -l * .5), (0, g * .5 + 1.3, -l * .5 + 1.0), .7, U3)
        def tete(no, pts, g, bout, e, lacet, pique, bave, n=8):
            with cou_courbe(k, f"tent{no}_", pts, g, bout, tc, n):
                with droit(k, "tete" + ("" if no == 1 else str(no)), (0, 0, 0), (0, 0, 0)):
                    with k.en(0, 0, 0, (0, lacet, 0)):
                        with k.en(0, 0, 0, (pique, 0, 0)): k.b(0, .1, .1, bout * 1.05, bout * 1.05, bout * 1.05, M1, (40, 0, 0)); crane(k, e, no, bave)
        tete(1, [(0, 1.6, -1.2), (0, 4.4, -2.0), (0, 7.0, -1.0), (0, 9.0, -1.2), (0, 9.7, -3.0)], 3.3, 2.2, 1.06, 0, -10, 3.0, 7)
        for q, a, b in ((-1, 2, 4), (1, 3, 5)):
            tete(a, [(q * 1.7, 1.8, -.8), (q * 3.2, 4.0, -.9), (q * 5.0, 6.0, -.3), (q * 6.9, 7.1, -1.0), (q * 7.6, 6.9, -2.8)], 2.9, 2.0, .96, q * -20, -10, 2.6, 6)
            tete(b, [(q * 1.8, .4, -2.2), (q * 3.0, 1.8, -4.0), (q * 4.1, 3.4, -4.6), (q * 4.8, 3.7, -5.6), (q * 4.9, 2.9, -6.8)], 2.7, 1.9, .92, q * -8, -8, 2.2, 5)
    alleger(k); echelle(k, .94)
