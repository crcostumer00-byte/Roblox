"""Colosses D : robot démoniaque (9e), seigneur kraken (7e), scorpion de sang (4d), reine araignée (6d), faucheur cosmique (10d)."""
import numpy as np
from contextlib import contextmanager
from colosse import monstre, NOIR, h, mel

# ---------------------------------------------------------------- outils du fichier
def couche(k, a, b, large, ep, c, bout=1., neon=False, plat=(0, 0, 1), m=None, c2=None, evase=None):
    """Planche de a vers b : large dans le plan, ep selon la direction plat. bout : rapport de largeur en b."""
    a, b = np.array(a, float), np.array(b, float); e = b - a; l = np.linalg.norm(e); e /= l; w = np.cross(e, plat); w /= np.linalg.norm(w); p = np.cross(w, e)
    k.L.append((k.o + k.R @ ((a + b) / 2), k.R @ np.stack([w, e, p], 1), np.array([large, l, ep]) / 2, h(c), m, None if c2 is None else h(c2), neon, None if bout == 1 else (1, bout), None))
def lame(k, a, b, w, e, c, plat=(0, 0, 1), ventre=.32):
    """Lame de lumière : s'élargit puis finit en pointe."""
    a, b = np.array(a, float), np.array(b, float); m = a + (b - a) * ventre; couche(k, a, m, w * .55, e, c, 1.8, True, plat); couche(k, m, b, w, e * .9, c, .04, True, plat)
def anneau(k, x, y, z, r, n, g, ep, c, neon=False, a0=0, plein=1.12):
    """Couronne de n boîtes dans un plan z = cste."""
    for i in range(n): a = 2 * np.pi * i / n + a0; k.b(x + r * np.cos(a), y + r * np.sin(a), z, g, 2 * r * np.sin(np.pi / n) * plein, ep, c, (0, 0, np.degrees(a)), neon=neon)

def anneau_y(k, x, y, z, r, n, g, ep, c, neon=False, a0=0, plein=1.12):
    """Couronne de n boîtes dans un plan y = cste."""
    for i in range(n): a = 2 * np.pi * i / n + a0; k.b(x + r * np.cos(a), y, z + r * np.sin(a), g, ep, 2 * r * np.sin(np.pi / n) * plein, c, (0, -np.degrees(a), 0), neon=neon)
@contextmanager
def osm(k, nom, p):
    """Os articulé au point p du monde ; dedans, on continue de dessiner en coordonnées du monde."""
    with k.os(nom, tuple(k.R.T @ (np.array(p, float) - k.o))):
        o, R = k.o, k.R; k.o, k.R = np.zeros(3), np.eye(3); yield k; k.o, k.R = o, R
@contextmanager
def le_long(k, a, b, dos=(0, 1, 0)):
    """Repère posé en a, y vers b, le devant (-z) du côté dos. Rend la longueur."""
    a, b = np.array(a, float), np.array(b, float); e = b - a; l = np.linalg.norm(e); e /= l; x = np.cross(dos, e); x /= np.linalg.norm(x); z = np.cross(x, e); o, R = k.o, k.R
    k.o, k.R = o + R @ a, R @ np.stack([x, e, z], 1); yield l; k.o, k.R = o, R
def courbe(P, n):
    """n + 1 points régulièrement espacés sur la courbe lisse qui passe par P."""
    P = np.array(P, float); t = np.linspace(0, len(P) - 1, 160); i = np.minimum(t.astype(int), len(P) - 2); f = (t - i)[:, None]; G = lambda j: P[np.clip(j, 0, len(P) - 1)]
    Q = .5 * (2 * G(i) + (G(i + 1) - G(i - 1)) * f + (2 * G(i - 1) - 5 * G(i) + 4 * G(i + 1) - G(i + 2)) * f ** 2 + (3 * G(i) - G(i - 1) - 3 * G(i + 1) + G(i + 2)) * f ** 3)
    L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1))]; return np.stack([np.interp(np.linspace(0, L[-1], n + 1), L, Q[:, j]) for j in range(3)], 1)
def boule(k, x, y, z, l, ha, p, c, n=7, r=(0, 0, 0)):
    """Grosse boule par étages : deux boîtes croisées par étage. c : liste de couleurs, une par étage à tour de rôle."""
    with k.en(x, y, z, r):
        for i in range(n):
            u = (i + .5) / n * 2 - 1; w = np.sqrt(1 - (abs(u) - .5 / n) ** 2 * .96) if n > 1 else 1
            for a, b in ((1, .62), (.62, 1), (.86, .86)): k.b(0, u * ha / 2, 0, l * w * a, ha / n * 1.04, p * w * b, c[i % len(c)], px=9)

@contextmanager
def echelle(k, c, s):
    """Agrandit s fois, autour du point c du monde, tout ce qu'on dessine dedans (boîtes, os, marques)."""
    n, os0, mq = len(k.L), set(k.squelette), set(k.marques); yield k; c = np.array(c, float)
    k.L[n:] = [(c + (b[0] - c) * s, b[1], b[2] * s, *b[3:]) for b in k.L[n:]]
    for a in set(k.squelette) - os0: p, o, R = k.squelette[a]; k.squelette[a] = (p, c + (o - c) * s, R)
    for a in set(k.marques) - mq: o, p = k.marques[a]; k.marques[a] = (o, (c + (np.array(p) - c) * s).tolist())
def noeud(k, p, t, c):
    """Articulation légère : deux cubes croisés."""
    k.b(*p, t, t, t, c, px=9); k.b(*p, t * 1.2, t * .7, t * 1.2, c, (0, 45, 0), px=9)

# ================================================================ 9e : robot de guerre démoniaque
V, V2, V3, FER, ACIER, SANG, CYAN, ROUGE = "#36245e", "#4c3488", "#6c52b0", "#292738", "#504e66", "#7e1f30", "#28e4ea", "#ff2a26"

@monstre("9e")
def robot(k):
    with echelle(k, (0, 0, 0), 0.99):  # sous les 20 unités de haut
        k.masse(0, 8.2, .2, 3.6, 2.2, 2.8, FER, m="metal"); k.b(0, 7.3, -1.35, 2.2, 2.6, .8, V, (-6, 0, 0), haut=(1, 1.7)); k.b(0, 8.6, -1.6, 1.3, .8, .7, V3); k.d(1.75, 8.4, -.8, 1.3, 1.5, 1.6, V2, (0, -18, 10)); k.b(0, 7.6, -1.85, .5, 1.1, .2, CYAN, neon=True); k.b(0, 7.4, 1.4, 2.4, 2.0, .8, V, haut=(1, 1.4))
        for x in (-1, 1):  # jambes : cuisse, genou, tibia évasé
            with k.en(x * 1.9, 7.9, .2, (0, x * -14, x * 10)):
                k.masse(0, -.1, 0, 2.2, 2.2, 2.3, ACIER); k.b(0, -1.8, 0, 2.1, 3.0, 2.3, FER, m="metal"); k.b(0, -1.7, -1.25, 2.2, 2.5, .8, V, (4, 0, 0), haut=(1, 1.15)); k.b(x * 1.15, -1.6, .1, .8, 2.5, 2.2, V2, (0, 0, x * 4)); k.b(0, -1.2, -1.75, 1.2, 1.0, .4, V3)
                k.masse(0, -3.5, 0, 2.2, 1.7, 2.4, ACIER); k.b(0, -3.4, -1.45, 1.5, 1.6, .9, V3, (0, 0, 45)); k.pointe((0, -3.4, -1.7), (0, -3.0, -3.1), .9, ACIER); k.d(1.2, -3.5, .1, .5, 1.1, 1.1, FER)
                k.b(0, -5.4, .1, 2.2, 3.2, 2.4, FER, m="metal"); k.b(0, -5.3, -1.2, 2.6, 3.0, .9, V, (-3, 0, 0), haut=(1, .75)); k.b(0, -5.0, -1.75, 1.2, 2.0, .5, V2); k.b(x * 1.3, -5.4, .3, .9, 2.8, 2.2, V2, (0, 0, x * 5), haut=(1, .8)); k.b(x * -1.2, -5.5, .2, .6, 2.4, 2.0, V); k.b(0, -5.0, 1.4, 1.8, 2.4, .9, V); k.fente([(x * .95, -4.4, -1.66), (x * .95, -6.1, -1.72)], .22, CYAN)
            with k.en(x * 3.15, 0, .2, (0, x * -14, 0)):
                k.b(0, 1.35, .1, 2.2, 1.1, 2.6, ACIER); k.b(0, .55, -.2, 3.3, 1.1, 3.8, FER, m="metal"); k.b(0, 1.25, -1.1, 2.5, .9, 1.9, V, (14, 0, 0)); k.b(0, .75, 1.7, 1.8, 1.4, 1.2, V2)
                for i in (-1, 0, 1): k.b(i * 1.05, .5, -2.3, .92, .95, 1.4, V2 if i else V3, (0, i * -8, 0)); k.pointe((i * 1.1, .4, -2.8), (i * 1.25, .12, -4.0), .55, ACIER)
        with k.os("torse", (0, 8.9, .2), (6, 0, 0)):
            k.masse(0, .7, 0, 3.0, 2.6, 2.5, FER, m="metal"); [k.b(0, .2 + i * .75, -1.25 - i * .12, 1.9 + i * .3, .55, .6, (ACIER, V, ACIER)[i]) for i in range(3)]; k.d(1.35, .9, -.5, .6, 2.0, 1.4, V, (0, 0, -8))
            k.masse(0, 3.6, .1, 6.4, 3.9, 4.1, V, m="metal"); k.b(0, 5.2, .2, 4.6, 1.2, 3.4, FER)
            for x in (-1, 1):
                k.b(x * 2.15, 4.3, -1.9, 2.7, 1.9, 1.3, V2, (12, x * -18, x * -10), m="metal"); k.b(x * 2.0, 5.0, -2.2, 1.9, .5, 1.0, V3, (12, x * -18, x * -10)); k.b(x * 1.95, 2.5, -1.75, 2.2, 1.5, 1.0, V, (-12, x * -16, x * 24)); k.b(x * 2.85, 3.5, -2.2, .9, .7, .5, SANG, (0, x * -18, x * -10)); k.b(x * 2.75, 1.5, 0, .9, 2.0, 2.2, FER, (0, 0, x * -24))
                k.fente([(x * 1.35, 1.9, -2.35), (x * 2.5, 2.6, -2.2)], .26, CYAN); k.fente([(x * 1.5, 4.5, -2.6), (x * 2.9, 5.0, -2.1)], .2, CYAN); k.pointe((x * 1.9, 5.3, 1.2), (x * 2.5, 7.3, 2.0), .75, ACIER)
            # le réacteur : couronne de fer, disque de lumière
            anneau(k, 0, 3.4, -2.45, 1.35, 8, .55, .9, ACIER); anneau(k, 0, 3.4, -2.75, 1.05, 8, .3, .5, FER, a0=np.pi / 8); [k.b(0, 3.4, -2.6, 1.95, 1.95, .5, CYAN, (0, 0, a), neon=True) for a in (0, 45)]; k.b(0, 3.4, -2.9, .7, .7, .3, "#c8ffff", (0, 0, 22), neon=True); [k.pointe((q * .95, 3.4 + p * .95, -2.8), (q * 1.55, 3.4 + p * 1.55, -3.0), .5, V3) for q in (-1, 1) for p in (-1, 1)]; k.marque("coeur", 0, 3.4, -3.2)
            k.b(0, 3.8, 2.1, 4.0, 3.4, 1.3, FER, m="metal"); k.b(0, 4.2, 2.8, 1.8, 2.6, .7, V2)
            with k.os("tete", (0, 5.4, -.9), (-8, 0, 0)):
                k.b(0, .3, .2, 1.9, 1.5, 1.9, ACIER); k.masse(0, 2.0, -.4, 2.9, 2.8, 3.1, V, m="metal"); k.b(0, 3.0, -.6, .8, 1.1, 2.9, V3, (6, 0, 0)); k.d(.95, 3.0, -.7, 1.0, .7, 2.3, V2, (6, 0, -20)); k.b(0, .95, -1.0, 1.7, .9, 1.7, ROUGE, neon=True)
                k.regard(2.0, -1.95, .74, .82, ROUGE, colere=22, cerne=FER); k.d(.8, 2.6, -2.05, 1.5, .5, 1.0, V3, (8, 0, 22)); k.pointe((0, 3.1, -2.1), (0, 1.5, -2.75), .75, V3, .5); k.b(0, 1.45, -2.05, 1.5, .55, .9, FER); k.d(1.3, 1.2, -1.1, .7, 1.9, 1.7, V2, (0, -10, 8)); k.pointe((1.45, .8, -1.5), (1.5, -.4, -2.4), .55, ACIER); k.pointe((-1.45, .8, -1.5), (-1.5, -.4, -2.4), .55, ACIER)
                k.dents(-.68, .68, 1.25, -2.35, 5, .62, "#b9b4c6", g=.36); k.dents_cote(.85, 1.25, -2.0, -1.2, 2, .5, "#b9b4c6"); k.marque("gueule", 0, .8, -2.7)
                for x in (-1, 1): k.corne([(x * 1.0, 2.9, .1), (x * 2.3, 3.3, .1), (x * 2.8, 4.5, -.3), (x * 2.3, 5.7, -.9)], 1.2, ACIER, .12, 6, anneaux=FER); k.pointe((x * 1.2, 2.3, .6), (x * 2.7, 2.9, 1.7), .7, V3)
                with k.os("machoire", (0, .95, -.7), (-24, 0, 0)):
                    k.b(0, -.35, -.9, 1.8, .6, 1.9, FER); k.b(0, -.45, -1.7, 1.4, .8, .7, V2); k.dents(-.58, .58, -.1, -1.75, 4, .55, "#b9b4c6", bas=False, g=.34); k.pointe((0, -.7, -1.8), (0, -1.7, -2.3), .6, ACIER)
            for x, L in ((-1, "G"), (1, "D")):
                with k.os("bras" + L, (x * 3.9, 4.5, .1), (10 if x > 0 else 4, 0, x * (17 if x > 0 else 25))):
                    k.masse(0, 0, 0, 2.4, 2.4, 2.6, ACIER); k.masse(x * .7, .5, 0, 3.5, 3.0, 3.8, V, (0, 0, x * -10), m="metal"); k.b(x * .9, 1.8, 0, 2.6, .8, 3.0, V2, (0, 0, x * -16)); k.b(x * 2.0, .2, 0, .8, 2.2, 3.0, V2, (0, 0, x * 8)); k.b(x * 1.0, .3, -2.0, 2.0, 1.6, .6, V3, (0, 0, x * -10)); k.b(x * 2.3, -.9, 0, .6, 1.3, 2.4, V3, (0, 0, x * 14)); k.b(x * 1.0, .3, -2.32, 1.2, .3, .2, CYAN, (0, 0, x * -10), neon=True)
                    [k.pointe((x * (1.0 + .9 * i), 2.0 - .3 * i, q * .8), (x * (1.5 + 1.5 * i), 3.6 - .7 * i, q * 1.2), .75, ACIER) for i in (0, 1) for q in (-1, 1)]
                    k.b(x * .1, -2.0, 0, 1.8, 3.0, 2.0, FER, m="metal"); k.b(x * .7, -2.1, -.2, 1.1, 1.8, 1.9, V)
                    if x > 0:  # le canon
                        with k.os("avantD", (0, -3.7, 0), (36, 0, -8)):
                            k.masse(0, 0, 0, 2.2, 2.0, 2.2, ACIER); k.b(0, -1.6, 0, 2.9, 3.0, 3.1, FER, m="metal"); k.b(0, -1.5, -1.55, 2.4, 2.9, .8, V, haut=(1, .8)); k.d(1.5, -1.5, 0, .8, 2.7, 2.6, V2); k.b(0, -1.4, -2.0, 1.3, 1.7, .5, V3); k.b(0, -1.9, 1.5, 1.7, 2.3, .8, V)
                            anneau_y(k, 0, -3.2, 0, 1.35, 8, .5, .6, ACIER); [k.b(0, -4.5, 0, 2.0, 2.6, 2.0, FER, (0, a, 0)) for a in (0, 45)]
                            for i in range(6): a = np.pi / 3 * i; k.b(1.2 * np.cos(a), -4.4, 1.2 * np.sin(a), .5, 2.0, .75, ROUGE, (0, -np.degrees(a), 0), neon=True)
                            [k.b(0, y, 0, 2.95, .3, 2.95, FER, (0, a, 0)) for y in (-3.9, -4.8) for a in (0, 45)]
                            anneau_y(k, 0, -6.2, 0, 1.12, 8, .6, 1.7, FER); anneau_y(k, 0, -6.9, 0, 1.25, 8, .6, .5, ACIER); k.b(0, -6.3, 0, 1.7, 1.3, 1.7, ROUGE, neon=True); [k.pointe((1.3 * np.cos(a), -6.6, 1.3 * np.sin(a)), (1.75 * np.cos(a), -8.1, 1.75 * np.sin(a)), .55, V3) for a in np.arange(4) * np.pi / 2 + np.pi / 4]
                            k.marque("orbe", 0, -7.4, 0)
                    else:  # la main à griffes
                        with k.os("avantG", (0, -3.7, 0), (30, 0, 6)):
                            k.masse(0, 0, 0, 2.1, 1.9, 2.1, ACIER); k.b(0, -1.9, 0, 2.5, 3.2, 2.6, FER, m="metal"); k.b(0, -1.8, -1.4, 2.6, 3.0, .9, V, haut=(1, .75)); k.b(x * 1.35, -1.9, 0, .9, 3.2, 2.7, V2, haut=(1, .8)); k.b(0, -1.7, -1.95, 1.3, 1.9, .4, V3); k.b(x * -1.2, -2.0, 0, .6, 2.4, 2.0, V); k.fente([(.8, -1.0, -1.85), (.8, -2.8, -2.0)], .24, CYAN)
                            [k.pointe((x * 1.6, -.9 - i * .9, .4), (x * 3.0, -.3 - i * .9, 1.1), .7, ACIER) for i in range(3)]
                            with k.os("mainG", (0, -3.7, 0), (-22, 0, 0)):
                                k.masse(0, -.5, 0, 2.0, 1.6, 2.5, ACIER); k.b(x * .7, -.7, 0, .8, 1.5, 2.5, V)
                                for i in range(4): z = -1.05 + i * .7; k.b(x * .3, -1.7, z * 1.15, .75, 1.2, .55, FER, (0, 0, x * 8)); k.b(x * .3, -2.5, z * 1.25, .68, .9, .5, ACIER, (0, 0, x * -10)); k.corne([(x * .3, -2.8, z * 1.3), (x * .1, -3.9, z * 1.4), (x * -.9, -4.9, z * 1.45)], .55, FER, .07, 3)
                                k.b(x * -1.0, -.9, -1.2, .7, 1.0, .7, FER, (20, 0, x * -30)); k.corne([(x * -1.2, -1.2, -1.4), (x * -1.7, -2.2, -2.0), (x * -1.5, -3.2, -2.3)], .55, FER, .07, 3); k.marque("main", 0, -2.8, 0)
            for x, L in ((-1, "G"), (1, "D")):  # les ailes : un support de fer et des lames d'énergie en éventail
                with k.os("aile" + L, (x * 1.8, 4.6, 2.2)):
                    k.masse(0, 0, 0, 1.6, 1.8, 1.8, FER); couche(k, (0, 0, .2), (x * 3.4, 2.0, 1.2), 1.4, 1.3, FER, .8, m="metal"); k.masse(x * 3.4, 2.0, 1.2, 1.9, 1.9, 1.6, ACIER); k.b(x * 2.6, 2.0, .8, 2.2, 1.2, .9, V2, (0, x * -14, x * 30))
                    for (bx, by), w in (((11.4, 6.0), 1.6), ((11.0, 2.4), 1.2), ((9.8, -.8), 1.1), ((7.2, -4.4), 1.05), ((7.4, 6.6), 1.0)):
                        a = np.array([x * 3.4, 2.0, 1.4]); b = np.array([x * bx, by, 2.6]); e = (b - a) / np.linalg.norm(b - a); lame(k, a + e * 1.6, b, w, .34, CYAN); couche(k, a, a + e * 2.7, w * .78, .75, FER, .6); couche(k, a + e * 1.2, a + e * 2.0, w * .9, .9, V2, .8)
                    lame(k, (x * .9, -.6, .5), (x * 2.6, -6.4, 1.4), 1.0, .34, CYAN); couche(k, (x * .3, .2, .3), (x * 1.3, -1.9, .7), .9, .8, FER, .7)

# ================================================================ 7e : seigneur kraken
KR, KR2, KR3, BLEU, BLEU2, TURQ, ORR, CORNE, CREME, JAUNE, LUEUR = "#86182a", "#a42434", "#5e1424", "#27407e", "#3f74c4", "#1c8a84", "#c8963c", "#c4a274", "#e4d6b4", "#ffd01a", "#2ff0c4"

def tentacule(k, num, P, g0, g1, cote, n=12):
    """Trois os par tentacule ; tronçons rouges, flancs bleus, deux rangs de ventouses. cote : axe à travers le tentacule ; les ventouses sont du côté cote x tangente."""
    Q = courbe(P, n); t = np.linspace(0, 1, n + 1); G = g0 + (g1 - g0) * t ** .9; Q[:, 1] = np.maximum(Q[:, 1], G * .74 + .05); pile = []; o0, R0 = k.o, k.R; cote = np.array(cote, float)
    for i in range(n):
        a, b = Q[i], Q[i + 1]; e = b - a; l = np.linalg.norm(e); e /= l; x = cote - e * (cote @ e); x /= np.linalg.norm(x); y = np.cross(x, e); g = (G[i] + G[i + 1]) / 2
        if i % (n // 3) == 0:  # nouvel os, -z le long du tentacule
            avant = k.actuel; k._noter(avant); nm = f"tent{num}_{i // (n // 3) + 1}"; k.squelette[nm] = (avant, a.copy(), np.stack([x, np.cross(-e, x), -e], 1)); k.actuel = nm; pile.append(avant)
        k.o, k.R = (a + b) / 2, np.stack([x, y, -e], 1); L = l * 1.22  # y : le dos ; -y : les ventouses
        if np.linalg.det(k.R) < 0: k.R[:, 0] *= -1
        k.b(0, g * .06, 0, g, g * .84, L, KR3 if i % 3 == 2 else KR, px=9); k.b(0, -g * .56 + .27, 0, g * .86, .54, L, BLEU)
        if g > .9: k.b(0, g * .5, 0, g * .5, g * .22, l * .8, BLEU if i % 3 == 1 else KR3, px=9)
        for q in (-1, 1): k.b(q * g * .25, -g * .56, 0, g * .4, g * .2, min(l * .62, g * .5), CREME)
        if i in (2, 6): k.d(g * .5, 0, 0, .12, g * .22, g * .22, LUEUR, neon=True)
    a, b = Q[-2], Q[-1]; k.o, k.R = np.zeros(3), np.eye(3); k.pointe(tuple(b - (b - a) * .3), tuple(b + (b - a) * .9), G[-1] * .95, KR2, .3)
    for avant in reversed(pile): k._noter(k.actuel); k.actuel = avant
    k.o, k.R = o0, R0

@monstre("7e")
def kraken(k):
    with echelle(k, (0, 0, 0), 0.97):  # sous les 20 unités de haut
        k.masse(0, 5.6, .6, 6.2, 4.6, 6.0, KR3); k.b(0, 4.4, .4, 4.2, 3.0, 4.2, BLEU)
        # tentacules : deux enroulés devant, deux dressés, deux sur les côtés, deux derrière
        tentacule(k, 1, [(1.9, 6.4, -1.8), (3.5, 3.2, -4.2), (5.0, 1.2, -5.8), (7.6, 1.3, -6.6), (9.2, 3.4, -6.5), (8.0, 5.6, -6.3), (6.0, 5.0, -6.2), (6.2, 3.4, -6.2)], 2.75, 1.0, (0, .3, 1))
        tentacule(k, 2, [(-1.9, 6.4, -1.8), (-3.3, 3.2, -4.4), (-4.8, 1.2, -6.0), (-7.4, 1.2, -6.8), (-9.6, 3.2, -6.7), (-8.9, 5.8, -6.4), (-6.6, 6.0, -6.2), (-6.0, 4.2, -6.2), (-7.2, 3.6, -6.2)], 2.75, 1.0, (0, -.3, -1))
        tentacule(k, 3, [(2.6, 6.6, .4), (5.4, 4.6, .9), (8.4, 5.4, 1.2), (9.6, 8.6, .8), (8.8, 12.0, .3), (9.8, 15.0, 0), (12.3, 15.4, -.2), (12.8, 13.2, -.2), (11.4, 12.6, -.2)], 2.6, .95, (0, 0, 1))
        tentacule(k, 4, [(-2.6, 6.6, .4), (-5.6, 5.0, .7), (-8.2, 6.6, .9), (-8.9, 10.0, .5), (-8.2, 13.2, .2), (-9.6, 16.0, 0), (-12.0, 15.8, -.2), (-12.2, 13.6, -.2), (-10.8, 13.2, -.2)], 2.6, .95, (0, 0, -1))
        tentacule(k, 5, [(2.6, 5.8, 1.8), (5.2, 2.6, 3.0), (8.2, 1.0, 3.6), (11.2, 1.2, 3.2), (12.6, 3.4, 2.8), (11.2, 5.2, 2.6), (9.6, 4.2, 2.6)], 2.4, .9, (0, 0, 1))
        tentacule(k, 6, [(-2.6, 5.8, 1.8), (-5.2, 2.6, 3.2), (-8.2, 1.0, 4.0), (-11.4, 1.2, 3.6), (-12.7, 3.6, 3.0), (-11.0, 5.0, 2.8), (-9.8, 3.8, 2.8)], 2.4, .9, (0, 0, -1))
        tentacule(k, 7, [(1.5, 5.8, 2.8), (2.8, 2.6, 5.2), (4.2, 1.0, 7.6), (4.8, 1.2, 10.0), (4.8, 3.4, 11.4), (4.6, 5.2, 10.4), (4.4, 4.6, 8.8)], 2.4, .9, (-1, 0, 0))
        tentacule(k, 8, [(-1.5, 5.8, 2.8), (-3.0, 2.6, 5.0), (-4.8, 1.0, 7.0), (-5.8, 1.2, 9.6), (-5.8, 3.4, 10.8), (-5.4, 5.0, 9.8), (-5.2, 4.2, 8.4)], 2.4, .9, (-1, 0, 0))
        # le navire broyé, pris dans le tentacule de droite
        B, B2, VOILE = "#6b4630", "#8a5c3a", "#6a6670"
        k.pointe((5.6, .2, -8.2), (9.9, 10.6, -7.4), .75, B, .5); k.pointe((6.2, 7.2, -8.4), (11.8, 5.4, -7.4), .5, B2, .7); k.pointe((9.9, 10.4, -7.4), (11.2, 9.6, -7.0), .3, B2, .5)
        for i, (u, l) in enumerate(((-2.0, 2.6), (-.9, 1.7), (.3, 3.0), (1.5, 1.9))): k.b(8.9 + u, 6.1 - u * .3 - l / 2, -8.05, 1.15, l, .16, VOILE, (6, 0, -8 + i * 6), haut=(1, 1.5))
        with k.en(7.9, .95, -8.8, (0, 14, 10)):
            for i in range(4): k.b(-2.6 + i * 1.5, .8 + .22 * i, -.9, 1.45, 1.6 - .2 * (i % 2), .35, (B, B2)[i % 2], (-14, 0, 6)); k.b(-2.4 + i * 1.5, .8 + .2 * i, 1.0, 1.45, 1.3 + .3 * (i % 2), .35, (B2, B)[i % 2], (14, 0, -6))
            k.b(.2, .3, 0, 6.6, .45, 1.8, B); k.pointe((3.0, .8, 0), (5.2, 2.8, 0), .8, B2, .3)
        for x, z, a, l in ((4.6, -9.6, 30, 2.4), (10.8, -9.4, -40, 2.2), (6.8, -10.4, 80, 2.0), (11.6, -7.4, 10, 1.8)): k.b(x, .25, z, l, .3, .5, B2 if a > 0 else B, (0, a, 5))
        with osm(k, "torse", (0, 5.6, .4)):
            k.masse(0, 7.2, .4, 5.6, 3.0, 5.4, KR); [k.b(q * 2.3, 6.6, -1.7, 1.2, 2.6, 1.6, BLEU if q > 0 else BLEU, (-10, q * -30, q * 14)) for q in (-1, 1)]
        with k.os("tete", (0, 7.4, .4), (4, 0, 0)):
            k.masse(0, 1.6, .2, 6.0, 3.4, 5.6, KR3); k.b(0, 3.6, .2, 7.0, 3.6, 5.6, KR); k.b(0, 3.8, .6, 5.4, 3.8, 6.8, KR3); boule(k, 0, 6.4, 1.6, 8.0, 7.4, 8.4, (KR3, KR, KR2, KR), 5, (22, 0, 0))
            k.b(0, 7.6, -2.0, 1.6, 2.8, 1.0, BLEU, (32, 0, 0)); k.b(0, 5.8, -2.9, 1.2, 1.9, 1.0, BLEU2, (14, 0, 0)); [k.b(q * 1.9, 7.3, -1.7, 1.6, 2.4, .9, KR2, (34, 0, q * -12)) for q in (-1, 1)]
            for x in (-1, 1):  # orbites, arcades, joues
                k.b(x * 1.75, 3.9, -3.05, 2.7, 1.9, .7, "#2e1422", (0, 0, x * 16)); k.b(x * 1.7, 3.8, -3.4, 1.95, .74, .4, JAUNE, (0, 0, x * 20), neon=True); k.b(x * 1.62, 3.8, -3.62, .3, .9, .2, "#2e1422", (0, 0, x * 6))
                k.b(x * 1.8, 4.95, -3.3, 3.2, 1.0, 1.7, KR2, (12, 0, x * 22)); k.b(x * 1.9, 5.6, -2.7, 2.8, .9, 1.5, KR, (12, 0, x * 22)); k.b(x * 1.7, 2.75, -3.2, 1.9, .5, 1.0, KR, (0, 0, x * 14)); k.b(x * .75, 4.3, -3.6, .7, 1.2, .8, KR3, (0, 0, x * -10))
                k.b(x * 3.3, 3.4, -1.7, 1.2, 3.2, 2.6, KR, (0, 0, x * 6)); k.b(x * 3.0, 2.1, -2.5, 1.5, 1.5, 1.2, ORR, (0, x * -25, x * 10)); k.b(x * 2.4, .9, -2.4, 1.4, 1.9, 1.7, KR2, (0, 0, x * 10)); k.b(x * 3.95, 4.4, -1.0, .4, 1.1, 1.1, ORR, (45, 0, 0))
            # gueule : gouffre, crocs, bec crochu, bave
            k.b(0, 1.2, -2.0, 3.6, 2.6, 2.0, "#3a1224"); k.b(0, 1.0, -2.95, 1.5, 1.2, .5, "#a02848"); k.b(0, 2.5, -3.3, 3.4, .7, 1.2, KR); k.dents(-1.5, 1.5, 2.25, -3.65, 6, 1.0, CREME); k.dents_cote(1.7, 2.1, -3.2, -2.2, 3, .85, CREME)
            k.b(0, 3.4, -3.8, 1.9, 1.5, 1.7, CORNE, (22, 0, 0)); k.b(0, 2.95, -4.7, 1.55, 1.5, 1.4, CORNE, (48, 0, 0)); k.pointe((0, 3.0, -4.9), (0, .3, -5.75), 1.35, "#a8845a", .1); k.b(0, 3.95, -3.7, .9, .8, 1.5, "#a8845a", (22, 0, 0)); k.marque("gueule", 0, 1.0, -4.0)
            with k.os("machoire", (0, .9, -1.2), (-26, 0, 0)):
                k.b(0, -.7, -1.0, 3.5, 1.0, 2.6, KR3); k.b(0, -.6, -2.3, 2.6, 1.0, 1.0, KR2); k.b(0, -.7, -2.95, 1.3, .9, .9, CORNE); k.pointe((0, -.6, -3.1), (0, .7, -3.8), .9, CORNE); k.dents(-1.35, 1.35, -.3, -2.5, 6, .9, CREME, bas=False); k.dents_cote(1.6, -.3, -2.1, -.8, 3, .75, CREME, bas=False); k.b(0, -.15, -1.3, 1.1, .4, 2.0, "#a02848")
                for x, l in ((-1.0, 1.7), (-.45, 2.6), (.3, 1.4), (.9, 2.2)): k.pointe((x, -.8, -2.6), (x, -1.0 - l, -1.7), .36, BLEU2, .4)
                for x in (-1.5, -.7, .7, 1.5): k.corne([(x, -.9, -1.2), (x * 1.2, -2.4, -1.6), (x * 1.6, -3.4, -1.0)], .7, KR, .15, 3)
            # couronne de corail : trois rangs en éventail, cornes d'or
            for r, (n, y0, z0, ray, l, c) in enumerate(((9, 6.0, -1.3, 4.6, 2.9, TURQ), (10, 6.0, 1.2, 4.6, 3.4, BLEU2), (8, 5.4, 3.4, 4.2, 3.2, TURQ))):
                for i in range(n):
                    a = np.radians(-82 + 164 * i / (n - 1)); u = np.array([np.sin(a), np.cos(a) * 1.15, 0]); p = np.array([0, y0, z0]) + u * [ray, ray * .72, 0] * .82; L = l * (1.12 - .22 * np.cos(a)) * (1.2 if i % 2 else .9); f = p + u * L + [0, 0, .5 + .7 * r + (i % 2) * .4]; couche(k, p, f, 1.2, .55, c if i % 3 else BLEU, .25, plat=(0, .4, 1))
                    if i % 2 and r < 2: q = p + (f - p) * .5; [k.pointe(q, q + np.array([np.cos(a) * w * .9, .9, .3]), .42, c, .3) for w in (-1, 1)]
            for i in range(4): k.pointe((0, 8.6 - .15 * i, -1.9 + i * 1.3), (0, 11.2 - .3 * i, -1.7 + i * 1.9), 1.0, (BLEU2, BLEU, BLEU2, TURQ)[i], .15)
            for x in (-1, 1):
                k.corne([(x * 2.3, 6.4, -2.0), (x * 3.5, 7.4, -2.5), (x * 4.1, 9.0, -2.4), (x * 3.7, 10.2, -1.9)], .85, ORR, .1, 5); k.corne([(x * 3.2, 5.0, -1.6), (x * 4.7, 5.6, -2.0), (x * 5.5, 7.0, -1.9)], .75, ORR, .1, 4); k.corne([(x * 1.2, 7.7, -1.6), (x * 1.7, 9.2, -2.2), (x * 1.8, 10.6, -1.8)], .65, ORR, .1, 4)

# ================================================================ 4d : scorpion démoniaque
S1, S2, S3, CHI, CHI2, LAVE, LAVE2 = "#8c1820", "#ad2630", "#5c1218", "#2a2430", "#453c4c", "#ff6a14", "#ffb030"

def patte_scorpion(k, x, nom, z0, z1, z2, z3, d=0):
    A, B, C, D = (x * 2.3, 4.9, z0), (x * (6.0 + d), 8.0, z1), (x * (8.8 + d), 4.6, z2), (x * (10.4 + d), .05, z3)
    with osm(k, nom, A):
        noeud(k, A, 1.7, CHI)
        with le_long(k, A, B) as l: k.b(0, l / 2, 0, 1.15, l, 1.25, CHI, px=9); k.b(0, l * .52, -.55, 1.6, l * .6, .9, S1, px=9); k.b(0, l * .3, -.95, .4, .5, .2, LAVE, neon=True)
        noeud(k, B, 1.5, CHI2); k.pointe(B, (B[0] + x * .3, B[1] + 2.0, B[2]), .56, CHI, px=9)
        with le_long(k, B, C) as l: k.b(0, l / 2, 0, 1.2, l * 1.05, 1.2, CHI, px=9); k.b(0, l * .48, -.35, 1.75, l * .72, 1.4, S2, haut=(1, .85), px=9); k.b(0, l * .84, -.7, .6, .6, .25, LAVE, neon=True); k.pointe((0, l * .5, -1.0), (0, l * .35, -2.0), .5, CHI, px=9)
        k.b(*C, 1.35, 1.35, 1.35, CHI2, (0, 0, 45)); C2 = np.array(C); D2 = np.array(D); k.corne([C, tuple(C2 + (D2 - C2) * .5 + [x * .35, .1, 0]), D], 1.3, S3, .1, 3)

def segment_dard(k, i, n, a, l, g0, g1):
    g = (g0 + g1) / 2; k.b(0, 0, -l / 2, g * .76, g * .76, l * 1.2, CHI, px=9); k.b(0, 0, -l * .52, g, g * .8, l * .7, S1 if i % 2 else S2, px=9); k.b(0, 0, -l * .52, g * .8, g, l * .62, S1, px=9)
    k.pointe((0, g * .45, -l * .6), (0, g * 1.15, -l * .85), .6, CHI, px=9); k.d(g * .5, 0, -l * .52, .14, g * .2, l * .36, LAVE, neon=True); k.b(0, -g * .5, -l * .52, g * .2, .14, l * .44, LAVE, neon=True)

@monstre("4d")
def scorpion(k):
    # corps bas : plaques qui se recouvrent de l'avant vers l'arrière, coutures de lave
    k.b(0, 4.6, .2, 4.2, 2.2, 9.6, CHI); k.b(0, 3.6, .2, 2.8, .8, 8.0, S3)
    for i, (z, l, ha) in enumerate(((-2.8, 6.4, 3.2), (-.9, 6.6, 3.3), (1.0, 6.0, 3.1), (2.8, 5.0, 2.8), (4.3, 3.8, 2.4))):
        k.b(0, 5.4, z, l, ha * .62, 2.1, S1, (-6, 0, 0)); k.b(0, 5.6, z, l * .74, ha, 2.0, S2 if i % 2 else S1, (-6, 0, 0)); k.b(0, 5.9 + ha * .3, z + .1, l * .34, ha * .5, 1.7, CHI2, (-8, 0, 0)); k.b(0, 5.3, z + 1.0, l * .8, ha * .72, .3, LAVE, neon=True)
        k.pointe((0, 6.3 + ha * .4, z + .3), (0, 7.4 + ha * .4, z + 1.2), .56, CHI)
        for x in (-1, 1): k.b(x * l * .44, 5.0, z, .9, 1.6, 1.7, S3, (0, 0, x * -18)); k.fente([(x * l * .1, 5.75 + ha * .5, z - .8), (x * l * .22, 5.68 + ha * .5, z - .1), (x * l * .3, 5.62 + ha * .5, z + .7)], .2, LAVE)
        if i < 4: [k.pointe((x * l * .33, 5.6 + ha * .4, z + .2), (x * l * .42, 6.7 + ha * .4, z + 1.0), .55, CHI) for x in (-1, 1)]
    for x, L in ((-1, "G"), (1, "D")):
        patte_scorpion(k, x, f"patte{L}1", -2.4, -4.4, -5.8, -6.6, -.6); patte_scorpion(k, x, f"patte{L}2", -.6, -1.3, -1.9, -2.2, .6); patte_scorpion(k, x, f"patte{L}3", 1.2, 1.9, 2.4, 2.8, .4); patte_scorpion(k, x, f"patte{L}4", 2.8, 5.2, 6.8, 7.8, -.6)
    with osm(k, "tete", (0, 5.4, -3.4)):
        k.masse(0, 5.6, -4.6, 5.6, 3.6, 4.4, S1); k.b(0, 7.0, -4.6, 3.0, 1.0, 3.6, CHI2, (8, 0, 0)); k.b(0, 7.0, -6.0, 1.5, .9, 1.6, S2, (18, 0, 0)); k.b(0, 4.7, -5.6, 3.8, 1.6, 2.2, CHI)
        for x in (-1, 1):  # arcades lourdes, trois yeux de braise de chaque côté
            k.b(x * 1.35, 6.65, -6.3, 2.7, .8, 1.5, S2, (14, 0, x * 20)); k.b(x * 1.35, 5.95, -6.45, 2.4, 1.0, .5, "#2e1420", (0, 0, x * 18)); k.b(x * .95, 5.8, -6.72, 1.0, .52, .3, LAVE2, (0, 0, x * 22), neon=True); k.b(x * 1.95, 6.2, -6.62, .62, .4, .3, LAVE2, (0, 0, x * 22), neon=True); k.b(x * 2.6, 5.7, -5.9, .5, .42, .5, LAVE2, neon=True)
            k.b(x * 2.6, 5.3, -5.0, 1.1, 2.2, 2.6, S3, (0, x * -12, x * 8)); k.corne([(x * 1.9, 7.0, -4.8), (x * 3.1, 8.0, -5.6), (x * 3.3, 9.2, -6.8)], .95, CHI, .1, 4); k.pointe((x * 2.9, 5.6, -4.4), (x * 4.3, 6.2, -5.2), .75, CHI)
            # chélicères : deux crochets de feu
            k.masse(x * 1.75, 4.5, -6.4, 1.5, 1.8, 1.7, S2); k.corne([(x * 1.85, 4.2, -6.7), (x * 2.35, 2.9, -7.8), (x * 1.9, 1.6, -8.3), (x * .9, .8, -8.2)], 1.35, S1, .12, 5); k.corne([(x * 1.65, 3.4, -7.9), (x * 1.65, 2.0, -8.75), (x * .85, 1.0, -8.55)], .55, LAVE, .1, 3, neon=True)
        k.b(0, 4.2, -6.2, 1.9, 1.1, 1.0, LAVE, neon=True); k.b(0, 5.0, -6.75, 2.2, .7, .7, S2); k.dents(-.85, .85, 4.75, -7.0, 5, .75, "#e8d8b8"); k.marque("gueule", 0, 4.0, -7.4)
        with k.os("machoire", (0, 4.2, -5.2), (-22, 0, 0)): k.b(0, -.5, -.9, 2.0, .7, 2.2, S3); k.b(0, -.6, -1.8, 1.4, .8, .7, S1); k.dents(-.7, .7, -.2, -1.8, 4, .65, "#e8d8b8", bas=False)
    for x, L in ((-1, "G"), (1, "D")):  # les deux pinces levées
        A, B, C, D = (x * 2.5, 5.6, -3.6), (x * 5.4, 7.0, -6.2), (x * 7.6, 9.6, -6.6), (x * 8.0, 10.4, -6.6)
        with osm(k, "bras" + L, A):
            noeud(k, A, 2.2, CHI)
            with le_long(k, A, B) as l: k.b(0, l / 2, 0, 1.6, l, 1.7, CHI); k.b(0, l * .5, -.6, 1.9, l * .62, 1.2, S1); k.b(0, l * .5, -1.25, .4, l * .5, .2, LAVE, neon=True); k.pointe((0, l * .75, -1.0), (0, l * .7, -2.2), .6, CHI)
            with osm(k, "avant" + L, B):
                noeud(k, B, 2.0, CHI2)
                with le_long(k, B, C, (0, 0, -1)) as l: k.b(0, l / 2, 0, 1.6, l, 1.6, CHI); k.b(0, l * .5, 0, 2.2, l * .62, 1.9, S1); k.b(0, l * .5, -1.25, .36, l * .4, .2, LAVE, neon=True); [k.pointe((x * 1.0, l * u, 0), (x * 2.2, l * u - .2, 0), .6, CHI) for u in (.35, .65)]
                with k.os("main" + L, C, (6, x * -16, x * -2)):
                    k.masse(0, 0, 0, 1.9, 1.7, 1.9, CHI2); k.masse(x * .2, 1.7, 0, 3.6, 3.0, 2.7, S1); k.b(x * .5, 1.8, -1.2, 2.4, 2.2, .7, S2, (0, 0, x * -8)); k.b(x * .2, 1.0, -1.45, 1.2, .3, .3, LAVE, (0, 0, x * 14), neon=True)
                    F = [(x * .9, 2.6, 0), (x * 2.0, 4.3, 0), (x * 1.8, 6.2, 0), (x * .7, 7.7, 0), (x * -.7, 8.6, 0)]; k.corne(F, 2.3, S1, .2, 5); k.corne([(a + x * .45, b, c) for a, b, c in F[:4]], 1.5, S2, .5, 4)
                    k.fente([(x * .75, 3.0, -1.15), (x * 1.6, 4.4, -1.05), (x * 1.45, 5.9, -.85)], .28, LAVE); [k.pointe((x * u, v, 0), (x * (u + w), v + .5, .1), .56, CHI) for u, v, w in ((1.9, 1.6, 1.4), (2.6, 3.2, 1.4), (2.9, 4.8, 1.2), (2.4, 6.4, 1.0))]; [k.pointe((x * u, v, 0), (x * (u - 1.25), v + .3, 0), .55, CHI2) for u, v in ((1.5, 4.0), (1.7, 5.1), (1.6, 6.1))]
                    with k.os("pince" + L, (x * -1.0, 2.4, 0), (0, 0, x * 8)):
                        noeud(k, (0, 0, 0), 1.6, CHI2); k.corne([(0, 0, 0), (x * -1.2, 1.7, 0), (x * -1.3, 3.5, 0), (x * -.3, 5.2, 0)], 1.55, S3, .14, 5); k.corne([(x * -.5, .5, 0), (x * -1.6, 2.0, 0), (x * -1.6, 3.4, 0)], .9, CHI, .3, 3); [k.pointe((x * u, v, 0), (x * (u + 1.0), v + .3, 0), .5, CHI2) for u, v in ((-.9, 1.6), (-1.1, 2.6), (-1.1, 3.5))]; k.fente([(x * -.6, .9, -.75), (x * -1.2, 2.2, -.62), (x * -1.05, 3.4, -.5)], .22, LAVE)
                    if x > 0: k.marque("main", 0, 5, 0)
    with k.chaine("queue", [(0, 6.0, 4.4), (0, 7.8, 7.4), (0, 11.0, 8.9), (0, 14.2, 8.0), (0, 16.2, 5.4), (0, 16.3, 2.4)], 2.9, 2.0, segment_dard):
        # le bulbe et le dard de feu : -z vers l'avant, y vers le haut
        k.masse(0, -.3, -.6, 2.7, 2.7, 2.9, S1); k.b(0, .9, -.8, 1.4, .8, 2.0, S2); k.d(1.25, -.4, -.7, .3, 1.0, 1.4, LAVE, neon=True); [k.pointe((x * 1.0, .5, -.4), (x * 1.9, 1.5, .2), .6, CHI) for x in (-1, 1)]
        k.corne([(0, -.8, -1.2), (0, -2.0, -2.4), (0, -3.6, -3.2), (0, -5.4, -3.2)], 1.7, LAVE, .1, 5, neon=True); k.corne([(0, -.4, -1.8), (0, -1.6, -2.9), (0, -2.8, -3.5)], 1.0, CHI, .2, 3); k.marque("dard", 0, -5.2, -3.2)

# ================================================================ 6d : reine araignée toxique
A1, A2, A3, NU, NU2, LILAS, LILAS2, VERT = "#43246a", "#5b3390", "#311c4e", "#2c2636", "#544a5c", "#a884c4", "#84609f", "#8cff1e"

def patte_araignee(k, x, nom, P, c=(A1, A2)):
    P = [(x * a, b, z) for a, b, z in P]
    with osm(k, nom, P[0]):
        k.masse(*P[0], 1.9, 1.8, 1.8, NU)
        for i in range(2):
            with le_long(k, P[i], P[i + 1]) as l:
                k.b(0, l / 2, 0, 1.05, l * 1.04, 1.1, NU); k.b(0, l * .5, -.42, 1.45, l * .74, .95, c[i % 2], haut=(1, .85)); k.b(0, l * .3, -.95, .8, l * .3, .3, A2 if i == 0 else LILAS2)
                [k.pointe((0, l * u, -.8), (0, l * u + .5, -1.9), .5, NU2) for u in (.35, .7)]
            k.masse(*P[i + 1], 1.45, 1.45, 1.45, NU2, k=.75)
        k.pointe(P[1], (P[1][0] + x * .3, P[1][1] + 2.1, P[1][2]), .75, NU2)
        a, b = np.array(P[2]), np.array(P[3]); m = a + (b - a) * .42 + [x * .3, .15, 0]; k.corne([tuple(m), tuple(m + (b - m) * .5 + [x * .2, .1, 0]), tuple(b)], 1.1, NU2, .08, 3)
        with le_long(k, a, m) as l: k.b(0, l / 2, 0, 1.0, l * 1.15, 1.05, NU, px=9); k.b(0, l * .52, -.2, 1.4, l * .72, 1.15, c[0], haut=(1, .85), px=9); k.pointe((0, l * .5, -.7), (0, l * .75, -1.7), .5, NU2)

def pustule(k, p, t, coule=0):
    """Poche de poison posée sur la peau, qui coule parfois."""
    p = np.array(p, float); k.b(*p, t, t * .72, t * .72, VERT, neon=True); k.b(*p, t * .72, t, t * .72, VERT, neon=True); k.b(*p, t * .72, t * .72, t, VERT, neon=True)
    if coule: k.pointe(tuple(p), tuple(p + [0, -coule, 0]), t * .3, VERT, .5, neon=True)

@monstre("6d")
def reine(k):
    k.masse(0, 6.8, -1.2, 5.4, 3.6, 5.4, A1); k.b(0, 8.3, -1.4, 3.0, .9, 3.8, A2, (6, 0, 0)); k.b(0, 8.6, -2.0, 1.4, .8, 2.2, LILAS2, (6, 0, 0)); k.b(0, 5.2, -.8, 3.2, .9, 4.0, NU); k.masse(0, 7.6, 1.6, 3.0, 3.0, 3.0, NU)
    for x in (-1, 1): [k.b(x * 2.2, 7.6, -2.8 + i * 1.5, 1.5, .8, 1.3, A2 if i % 2 else A3, (0, 0, x * -32)) for i in range(3)]; k.pointe((x * 1.5, 8.6, -1.0), (x * 2.2, 10.2, -.4), .7, NU2)
    for x, L in ((-1, "G"), (1, "D")):
        patte_araignee(k, x, f"patte{L}1", [(1.9, 6.8, -2.8), (6.8, 10.6, -4.2), (10.2, 12.8, -6.8), (11.8, 8.6, -9.8)] if x < 0 else [(1.9, 6.8, -2.8), (5.6, 10.6, -5.8), (7.6, 6.0, -8.8), (8.4, .05, -10.2)])
        patte_araignee(k, x, f"patte{L}2", [(2.3, 6.8, -1.6), (7.2, 11.2, -2.8), (10.8, 5.8, -4.4), (12.6, .05, -5.2)])
        patte_araignee(k, x, f"patte{L}3", [(2.3, 6.8, -.2), (7.6, 11.4, 1.0), (11.2, 6.0, 2.0), (13.2, .05, 2.6)], (A2, A1))
        patte_araignee(k, x, f"patte{L}4", [(1.9, 6.8, .9), (6.9, 11.0, 5.0), (9.4, 5.8, 8.2), (10.4, .05, 10.0)])
    with osm(k, "torse", (0, 7.8, 1.8)):  # l'abdomen, avec le crâne peint par la nature
        boule(k, 0, 12.6, 5.9, 11.0, 10.4, 10.2, (A1, A1, A2, A1, A2, A1, A2), 7, (-14, 0, 0)); k.b(0, 8.8, 3.0, 3.4, 3.0, 4.0, A3, (40, 0, 0))
        with k.en(0, 12.6, 5.9, (-10, 0, 0)):  # -z : vers l'avant, au-dessus de la tête
            Z = -5.3; k.marque("coeur", 0, .6, Z - .8)
            k.b(0, 1.6, Z + .3, 5.6, 2.8, 1.0, LILAS); k.b(0, 3.0, Z + .75, 4.4, 1.2, 1.0, LILAS); k.b(0, .2, Z + .25, 6.0, 1.7, 1.0, LILAS); k.b(0, -1.3, Z + .35, 3.8, 1.7, 1.0, LILAS2)
            for x in (-1, 1):
                k.b(x * 1.5, .75, Z - .2, 1.9, 1.5, .35, "#2a1c38", (0, 0, x * 14)); k.b(x * 1.5, 1.75, Z - .3, 2.3, .55, .7, LILAS, (0, 0, x * 18)); k.b(x * 1.4, .7, Z - .42, .9, .3, .2, VERT, (0, 0, x * 18), neon=True); k.b(x * 2.6, -.5, Z + .1, 1.0, .8, .9, LILAS2, (0, 0, x * 30)); k.b(x * .3, -.55, Z - .3, .34, .8, .2, "#2a1c38", (0, 0, x * -16))
            [k.b(-1.5 + i * .75, -2.2, Z + .1, .6, 1.5 - .15 * abs(i - 2), .7, LILAS, haut=(1, 1.2)) for i in range(5)]; k.b(0, -1.55, Z - .12, 3.4, .22, .3, "#2a1c38")
            for x, y, z, t, co in ((3.9, 3.0, -3.0, 1.5, 1.6), (-4.2, 2.2, -3.0, 1.3, 1.8), (4.4, -1.4, -3.0, 1.2, 1.2), (-4.4, -2.0, -2.6, 1.2, 1.4), (1.9, 5.0, -1.6, 1.2, 0), (-2.2, 5.0, .4, 1.5, 0), (4.9, 1.8, 1.0, 1.4, 1.6), (-5.0, 1.0, 1.2, 1.3, 1.4), (1.2, 4.3, 3.0, 1.3, 1.2), (-2.0, 1.2, 4.8, 1.4, 1.6), (2.6, -1.0, 4.6, 1.3, 1.4), (4.6, -1.8, 2.6, 1.0, 0)): pustule(k, (x, y, z), t, co)
            for x in (-1, 1): [k.pointe((x * 3.0, 4.0 - i * .5, .2 + i * 1.6), (x * 4.1, 6.0 - i * .6, .8 + i * 2.1), .56, NU2) for i in range(3)]
            [k.pointe((0, 4.9 - i * .55, -1.0 + i * 1.9), (0, 7.0 - i * .8, -.4 + i * 2.5), .8, NU2) for i in range(3)]
    with osm(k, "tete", (0, 6.6, -3.2)):
        k.masse(0, 6.6, -4.8, 4.8, 3.6, 4.0, A1); k.b(0, 8.0, -4.8, 3.0, .9, 3.2, A2, (10, 0, 0)); k.b(0, 7.5, -6.4, 1.1, 1.3, 1.0, A2, (16, 0, 0)); k.b(0, 6.4, -6.5, 3.8, 1.9, .5, NU)
        for x in (-1, 1):
            for a, b, z, t in ((.62, 6.55, -6.85, .85), (1.55, 7.0, -6.75, .75), (.55, 5.75, -6.8, .5), (1.4, 6.05, -6.8, .55)): k.b(x * a, b, z, t, t * .62, .35, VERT, (0, 0, x * 20), neon=True)
            k.b(x * 1.3, 7.55, -6.7, 2.7, .7, 1.4, A2, (12, 0, x * 20)); k.corne([(x * 1.5, 8.2, -5.0), (x * 2.5, 9.6, -5.6), (x * 2.5, 11.0, -6.8)], 1.0, NU2, .1, 4); k.b(x * 2.35, 6.2, -5.4, .9, 2.0, 2.2, A3, (0, 0, x * 8)); k.pointe((x * 2.6, 6.8, -5.0), (x * 4.0, 7.6, -5.8), .7, NU2)
            k.masse(x * 1.25, 4.9, -6.7, 1.5, 2.0, 1.7, A2); k.corne([(x * 1.35, 4.4, -7.0), (x * 1.9, 3.0, -8.0), (x * 1.6, 1.6, -8.3), (x * .7, .7, -7.9)], 1.25, NU, .08, 5); k.b(x * 1.3, 5.3, -7.6, .8, .9, .4, LILAS2)
            k.corne([(x * 2.3, 5.2, -5.8), (x * 3.4, 4.4, -7.4), (x * 3.2, 2.8, -8.6)], .85, A1, .1, 4)
        k.b(0, 4.6, -6.0, 1.5, 1.4, 1.0, VERT, neon=True); k.b(0, 5.35, -6.9, 1.6, .55, .8, A3); k.dents(-.65, .65, 5.15, -7.2, 4, .85, "#e0d8c0"); k.marque("gueule", 0, 4.4, -7.8)
        for a, l in ((-.5, 2.2), (.1, 3.3), (.55, 1.6)): k.pointe((a, 3.7, -6.6), (a, 3.7 - l, -6.7), .34, VERT, .35, neon=True)
        with k.os("machoire", (0, 4.6, -5.4), (-24, 0, 0)): k.b(0, -.5, -.9, 1.7, .6, 2.0, A3); k.dents(-.6, .6, -.3, -1.7, 4, .7, "#e0d8c0", bas=False); k.pointe((0, -.5, -1.6), (0, -1.5, -2.2), .6, NU2)

# ================================================================ 10d : faucheur cosmique
C1, C2, C3, OSS, OSS2, FERR, VIOLET, BLEUN, OEIL = "#2e1c52", "#44287a", "#5a3796", "#a29eae", "#726e80", "#34303e", "#c63cff", "#5a8cff", "#4dff2a"

@monstre("10d")
def faucheur(k):
    r = np.random.default_rng(5)
    def pan(a, b, w, c, ep=.35, bout=.8, plat=(0, 0, 1), etoiles=1):
        """Un lambeau d'étoffe, finit en pointe, avec ses étoiles."""
        a, b = np.array(a, float), np.array(b, float); m = a + (b - a) * .72; couche(k, a, m + (b - a) * .03, w, ep, c, 1, plat=plat); couche(k, m, b, w, ep * .95, c, .25, plat=plat); e = b - a; l = np.linalg.norm(e); e = e / l; q = np.cross(e, plat); q /= np.linalg.norm(q); n = np.cross(q, e); n = n if n @ plat > 0 else -n
        for _ in range(etoiles): u = a + (m - a) * r.uniform(.15, .95) + q * r.uniform(-.32, .32) * w + n * ep * .5; t = r.uniform(.2, .34); with_neon(k, u, e, n, q, t, VIOLET if r.uniform() < .55 else BLEUN)
    def jupe(k, i, n, a, l, g0, g1):  # ici x : la droite, y : l'avant, -z : le bas
        g = (g0 + g1) / 2; k.b(0, 0, -l * (.5 if i < n - 1 else .3), g * .62, g * .5, l * (1.25 if i < n - 1 else .7), FERR); nb = 9
        for q in (0, 1):
            for j in range(nb):
                t = 2 * np.pi * (j + .5 * q + .25 * i) / nb; d = np.array([np.sin(t), np.cos(t) * .8, 0]); s = .44 + .1 * q; w = g * .42; L = l * (1.45 + r.uniform(0, .35)) if i < n - 1 else l * r.uniform(.5, .97)
                pan(d * g * s + [0, 0, .5], d * (g * (s + .05 + .05 * i)) + [0, 0, -L], w, (C1, C2, FERR, C1, C3)[(j * 2 + q + i) % 5], .3, plat=tuple(d / np.linalg.norm(d)), etoiles=1 if q else 0)
    with k.chaine("queue", [(0, 8.8, .4), (0, 6.2, .8), (0, 3.7, 1.5), (0, 1.62, 2.8)], 5.0, 5.4, jupe): pass
    with osm(k, "torse", (0, 8.6, .3)):
        k.masse(0, 9.0, .3, 3.4, 2.6, 2.6, FERR); k.b(0, 11.4, .8, 4.2, 4.6, 2.2, C1); k.b(0, 10.8, -.5, 1.0, 5.0, .8, OSS2)
        for i in range(4):  # la cage thoracique
            for x in (-1, 1): w = 2.0 - .22 * i; k.corne([(x * .3, 12.7 - i * .95, -1.35), (x * w * .8, 12.5 - i * .95, -1.25), (x * w * 1.1, 12.8 - i * .95, -.1)], .5, OSS, .4, 3)
        k.b(0, 11.6, -1.35, .7, 3.6, .5, OSS); k.b(0, 10.2, -.75, 1.2, 1.0, .6, VIOLET, neon=True); k.marque("coeur", 0, 10.4, -1.6); k.b(0, 8.7, -1.3, 2.6, .8, .8, OSS2); k.b(0, 8.6, -1.7, 1.0, 1.0, .4, OSS, (0, 0, 45))
        for x in (-1, 1):  # épaules, étole de nuit, pans du manteau
            k.masse(x * 3.0, 13.2, .3, 3.2, 2.2, 3.4, C1, (0, 0, x * -16)); k.b(x * 2.8, 14.1, .2, 3.2, .7, 3.0, C2, (0, 0, x * -22)); k.b(x * 4.2, 13.2, .2, 1.8, .6, 2.8, C3, (0, 0, x * -36)); k.b(x * 4.3, 13.9, .1, 1.7, 1.0, 2.0, OSS, (0, 0, x * -30)); k.b(x * 4.9, 13.1, .1, 1.3, .9, 1.7, OSS2, (0, 0, x * -48)); [k.pointe((x * (3.6 + i * .7), 14.2 - i * .4, .1 + q * .6), (x * (4.7 + i * 1.3), 16.0 - i * .9, .3 + q * 1.0), .8, FERR) for i in (0, 1) for q in (-1, 1)]
            pan((x * 1.5, 13.8, -1.5), (x * 2.2, 4.6, -2.7), 1.7, C2, .4, plat=(0, .1, -1), etoiles=6); pan((x * 2.7, 13.4, -1.2), (x * 3.8, 6.4, -1.9), 1.5, C1, .4, plat=(x * .4, 0, -1), etoiles=3); pan((x * 3.9, 12.9, .2), (x * 5.0, 5.4, 1.0), 2.2, C2, .4, plat=(x, 0, 0), etoiles=3); pan((x * 3.4, 13.2, 1.6), (x * 4.4, 4.0, 3.0), 2.0, C1, .4, plat=(x * .7, 0, .7), etoiles=2)
        for j in range(3): pan(((j - 1) * 1.9, 13.8, 1.9), ((j - 1) * 2.4, 3.4 + abs(j - 1) * .8, 3.6), 2.2, (C3, C2, C1)[j], .4, plat=(0, 0, 1), etoiles=3)
        for x in (-1, 0, 1): pan((x * 1.6, 9.5, 2.6), (x * 3.0 + .4, 1.4 + abs(x) * 1.2, 6.4), 2.0, (C1, C3, C2)[x + 1], .4, plat=(0, .4, 1), etoiles=3)  # traîne dans le vent
        with osm(k, "tete", (0, 14.0, -.2)), echelle(k, (0, 13.9, .3), 1.22):
            # capuche en plis, puis le crâne dedans
            k.b(0, 14.2, .2, 2.2, 1.6, 2.2, FERR); k.masse(0, 16.2, .5, 4.2, 4.0, 3.8, C1); k.b(0, 18.1, .1, 2.6, .8, 3.2, C2, (8, 0, 0)); k.b(0, 17.0, 2.2, 2.2, 2.6, 1.0, C2, (24, 0, 0)); k.pointe((0, 17.4, 1.8), (0, 16.4, 4.2), 1.6, C1, .2)
            for x in (-1, 1): couche(k, (x * 2.0, 17.6, .2), (x * 2.5, 13.9, 1.2), 1.9, .5, C2, .6, plat=(x, .2, 0)); couche(k, (x * 1.7, 17.4, 1.9), (x * 2.0, 13.6, 2.9), 1.7, .5, C3, .5, plat=(x, .2, .5)); k.b(x * 1.5, 17.6, 1.0, 1.6, .7, 2.2, C2, (14, 0, x * -34))
            for x in (-1, 1): k.b(x * 1.85, 16.2, -1.1, .7, 3.8, 1.9, C2, (0, 0, x * 5)); k.b(x * 1.2, 17.9, -1.2, 1.8, .7, 1.8, C3, (0, 0, x * -28)); couche(k, (x * 2.0, 14.9, -1.0), (x * .5, 13.0, -2.1), 1.3, .5, C3, .5, plat=(0, .3, -1)); couche(k, (x * 2.7, 14.6, .2), (x * 1.6, 12.6, -1.9), 1.6, .5, C2, .4, plat=(x * .5, .3, -1))
            k.b(0, 16.5, -1.5, 2.8, 2.2, 1.6, OSS); k.b(0, 17.3, -1.7, 2.4, 1.0, 1.6, OSS, (8, 0, 0)); k.b(0, 15.4, -1.8, 1.8, .9, 1.2, OSS2); k.d(1.15, 15.8, -1.8, .7, .8, .9, OSS2, (0, 0, 14)); k.b(0, 16.35, -2.32, 2.4, 1.0, .2, "#241c30")
            k.b(0, 15.75, -2.42, .5, .6, .2, "#241c30", haut=(1, .4)); k.b(0, 16.5, -2.45, .5, 1.0, .4, OSS)
            for x in (-1, 1): k.b(x * .72, 16.35, -2.46, .95, .42, .2, OEIL, (0, 0, x * 20), neon=True); k.b(x * .75, 16.85, -2.5, 1.5, .5, .8, OSS, (8, 0, x * 22)); k.corne([(x * 1.3, 17.0, -.8), (x * 2.7, 17.0, -1.0), (x * 3.3, 17.9, -1.3), (x * 2.7, 18.8, -1.8)], 1.1, OSS2, .14, 6, anneaux=FERR)
            k.b(0, 14.7, -1.7, 1.3, .7, .8, "#241c30"); k.dents(-.72, .72, 15.1, -2.36, 6, .55, "#d8d2c4", g=.26); k.marque("gueule", 0, 14.6, -2.9)
            with k.os("machoire", (0, 15.0, -1.0), (-16, 0, 0)): k.b(0, -.75, -.8, 1.7, .5, 1.3, OSS2); k.b(0, -.85, -1.25, 1.2, .7, .5, OSS); k.d(.8, -.35, -.5, .3, .9, .8, OSS2); k.dents(-.55, .55, -.5, -1.3, 5, .5, "#d8d2c4", bas=False, g=.24)
        # bras d'os cuirassés. À droite la faux, à gauche la main ouverte
        for x, L in ((-1, "G"), (1, "D")):
            A, B, C = (x * 4.0, 12.8, .1), ((5.0, 9.4, -.6) if x > 0 else (-5.8, 9.0, -.2)), ((6.4, 8.6, -4.0) if x > 0 else (-7.2, 5.6, -2.4))
            with osm(k, "bras" + L, A):
                k.masse(*A, 2.0, 2.0, 2.0, FERR)
                with le_long(k, A, B, (0, 0, -1)) as l: k.b(0, l / 2, 0, 1.2, l, 1.2, OSS2); k.b(0, l * .35, -.3, 1.9, l * .5, 1.5, FERR); k.b(0, l * .75, -.35, 1.5, l * .3, 1.1, OSS)
                pan((x * 4.6, 12.8, .6), (x * 5.9, 7.6, 1.6), 2.0, C2, .35, plat=(x, 0, 0), etoiles=2)
                with osm(k, "avant" + L, B):
                    k.masse(*B, 1.9, 1.9, 1.9, OSS2); k.pointe(B, tuple(np.array(B) + [x * .5, .1, 2.0]), .8, OSS)
                    with le_long(k, B, C, (0, 0, -1) if x < 0 else (0, 1, 0)) as l: k.d(.42, l / 2, 0, .6, l, .8, OSS2); k.b(0, l * .34, -.2, 2.0, l * .46, 1.6, FERR, haut=(1, .85)); k.b(0, l * .7, -.2, 1.7, l * .2, 1.4, OSS); k.b(0, l * .34, -1.1, 1.1, l * .32, .3, OSS2)
                    with osm(k, "main" + L, C):
                        k.masse(*C, 1.8, 1.6, 1.8, OSS)
                        if x > 0:
                            H, B0 = np.array([9.1, 17.2, -4.4]), np.array([5.2, 1.3, -4.6]); u = (H - B0) / np.linalg.norm(H - B0); P = B0 + u * ((np.array(C) - B0) @ u); k.pointe(tuple(B0), tuple(H), .62, FERR, 1); k.pointe(tuple(B0), tuple(B0 - u * 1.0), .8, OSS2, .2)
                            for v in (.12, .3, .58, .74, .88): q = B0 + (H - B0) * v; k.pointe(tuple(q - u * .25), tuple(q + u * .25), .95, OSS2 if v != .3 else C3, 1)
                            for i in range(4): q = P + u * (i - 1.5) * .42; k.b(q[0], q[1], q[2] - .5, 1.3, .36, .5, OSS, (0, 0, 14)); k.b(q[0] + .55, q[1], q[2] - .1, .4, .36, 1.0, OSS2, (0, 0, 14))
                            # la lame : dos de fer, tranchant de lumière
                            k.masse(*H, 1.8, 1.8, 1.5, FERR); k.b(*H, 1.0, 1.0, 1.8, OSS2, (0, 0, 45)); Q = courbe([(8.6, 17.0, -4.4), (11.0, 16.4, -4.4), (12.7, 13.6, -4.4), (13.0, 10.0, -4.4), (11.8, 6.4, -4.4), (9.6, 3.6, -4.4)], 9); W = np.interp(np.linspace(0, 1, 9), [0, .3, 1], [1.7, 1.9, .7])
                            for i in range(9):
                                a, b = Q[i], Q[i + 1]; e = (b - a) / np.linalg.norm(b - a); n = np.array([e[1], -e[0], 0]); w = W[i]
                                if i < 8: couche(k, a - e * .15 - n * w * .28, b + e * .15 - n * w * .28, w * .62, .8, FERR if i % 2 else OSS2)
                                f = .04 if i == 8 else 1; couche(k, a - e * .1 + n * w * .3, b + e * (.1 if i < 8 else 1.2) + n * w * (.3 if i < 8 else 0), w * .7, .42, VIOLET, f, neon=True)
                                if i < 7: c = (a + b) / 2; k.pointe(tuple(c - n * w * .5), tuple(c - n * w * 1.0 - e * .5), .5, FERR)
                            lame(k, tuple(H + [0, .5, 0]), (8.4, 19.9, -4.4), 1.1, .42, VIOLET); k.pointe(tuple(H + [-.5, 0, 0]), (6.6, 17.0, -4.4), .9, OSS2); k.marque("lame", 12.4, 10, -4.4)
                        else:
                            for i in range(4): z = C[2] - .75 + i * .5; k.corne([(C[0], C[1] - .5, z), (C[0] - .7, C[1] - 1.7, z - .3 + i * .15), (C[0] - .3, C[1] - 2.7, z - .5 + i * .25)], .46, OSS, .34, 3); k.pointe((C[0] - .35, C[1] - 2.6, z - .5 + i * .25), (C[0] + .7, C[1] - 3.7, z - .6 + i * .3), .42, FERR)
                            k.corne([(C[0] + .4, C[1] - .3, C[2] - .7), (C[0] + 1.0, C[1] - 1.2, C[2] - 1.3), (C[0] + 1.2, C[1] - 2.2, C[2] - 1.4)], .44, OSS, .08, 3); k.marque("main", C[0], C[1] - 2.2, C[2])
    with osm(k, "ronde1", (0, 11.9, 0)):  # l'anneau de rochers
        with k.en(0, 11.9, 0, (-9, 0, -6)):
            n = 16
            for i in range(n):
                a = 2 * np.pi * i / n; R = 7.5; k.b(R * np.cos(a), 0, R * np.sin(a), .5, .3, 3.0, OSS2 if i % 2 else C3, (0, -np.degrees(a), 0)); t = (1.9, .8, 1.1, .7, 1.5, .9, 1.2, .7)[i % 8]; rr = tuple(r.uniform(0, 90, 3)); y = r.uniform(-.2, .3)
                k.b((R + .1) * np.cos(a), y, (R + .1) * np.sin(a), t, t * .85, t * .9, "#5c5058" if i % 3 else "#74665e", rr)
                if t > 1: k.b((R + .1) * np.cos(a), y, (R + .1) * np.sin(a), t * .8, t * .95, t, "#4a4250", rr); k.b((R + .55) * np.cos(a + .16), .3, (R + .55) * np.sin(a + .16), .45, .45, .45, "#74665e", rr)
                if i % 2: k.b((R - .3) * np.cos(a + .2), .05, (R - .3) * np.sin(a + .2), .3, .36, 1.0, VIOLET if i % 4 == 1 else BLEUN, (0, -np.degrees(a + .2), 0), neon=True)
            k.marque("orbe", 7.4, 0, 0)

def with_neon(k, p, e, n, q, t, c):
    """Petite étoile de lumière posée à plat (e, n, q : ses axes)."""
    k.L.append((k.o + k.R @ p, k.R @ np.stack([q, e, np.cross(q, e)], 1), np.array([t, t, .14]) / 2, h(c), None, None, True, None, None))
