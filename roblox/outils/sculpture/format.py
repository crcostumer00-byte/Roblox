"""Écriture d'un modèle pour le jeu (lu par src/client/Maillages.luau) et pour les rendus."""
import base64, struct, numpy as np

def nombres(q, grand=False):
    """Suite de nombres sous 4096 : deux nombres sur trois octets. grand : deux octets par nombre."""
    q = np.asarray(q).ravel()
    if grand: return q.astype("<u2").tobytes()
    q = np.append(q, 0) if len(q) % 2 else q; a, b = q[::2].astype(int), q[1::2].astype(int)
    return np.stack([a & 255, a >> 8 | (b & 15) << 4, b >> 4], 1).astype("u1").tobytes()

def reunir(pieces, yeux=False):
    """Réunit les pièces de même nom et de même matière : fabriquer une pièce coûte cher au jeu, sa taille non.
    Plusieurs couleurs : elles vont toutes sur les sommets et la pièce est blanche. La lumière (Neon) reste par couleur."""
    g = {}
    for nom, mat, c, v, t, s in pieces:
        if yeux and mat == "Neon" and min(c) > .85: mat = "SmoothPlastic"  # reflet des yeux
        g.setdefault((nom, mat, tuple(c) if mat == "Neon" else 0), []).append((np.array(c), v, t, s))
    r = []
    for (nom, mat, _), l in g.items():
        seul = len(l) == 1; n = np.cumsum([0] + [len(x[1]) for x in l])
        r.append((nom, mat, l[0][0] if seul else np.ones(3), np.vstack([x[1] for x in l]), np.vstack([x[2] + k for x, k in zip(l, n)]), np.vstack([x[3] if seul else x[3] * x[0] for x in l])))
    return r

def ecrire(chemin, pieces):
    b = [struct.pack("<H", len(pieces))]
    mot = lambda x: struct.pack("<B", len(x.encode())) + x.encode()
    total = volume = 0
    for nom, mat, c, v, t, teintes in pieces:
        if isinstance(v, dict): b.append(enregistrer_plots(nom, mat, v, c)); total += len(v["o"]) * 22; continue
        bas, haut = v.min(0), v.max(0); s = np.maximum(haut - bas, .05); m = (bas + haut) / 2
        q = np.round(np.clip((v - m) / s + .5, 0, 1) * 4095).astype(int)
        volume += np.einsum("ij,ij->", v[t[:, 0]], np.cross(v[t[:, 1]], v[t[:, 2]]))
        assert len(v) < 60000 and len(t) < 20000 and t.max() < len(v)
        b += [mot(nom), mot(mat), bytes(np.round(np.clip(c, 0, 1) * 255).astype("u1")), struct.pack("<6f", *m, *s), struct.pack("<HH", len(v), len(t)),
              nombres(q), np.round(teintes * 255).astype("u1").tobytes(), nombres(t, len(v) > 4096)]
        total += len(t)
    assert volume > 0, "faces à l'envers"  # Roblox ne dessine que la face avant
    x = base64.b64encode(b"".join(b)).decode()
    assert len(x) < 195000, (chemin, len(x))  # limite d'un StringValue
    open(chemin, "w").write(x)
    return total, len(x)

def enregistrer_plots(nom, mat, P, base=(1, 1, 1)):
    """Plots de brique : le jeu ne reçoit que leur place, leur sens et leur couleur, il dessine le cylindre lui-même (Maillages.lire).
    P : dict(o centres au ras de la plaque, w normales, u axes, k couleurs, r rayon, h hauteur)."""
    from scipy.cluster.vq import kmeans2
    mot = lambda x: struct.pack("<B", len(x.encode())) + x.encode(); o, r, h = P["o"], P["r"], P["h"]
    bas, haut = o.min(0) - max(r, h), o.max(0) + max(r, h); s = haut - bas; m = (bas + haut) / 2; q = np.round((o - m) / s * 4095 + 2047.5).clip(0, 4095).astype(int)
    S, i = np.unique(np.round(np.c_[P["w"], P["u"]], 2), axis=0, return_inverse=True); assert len(S) <= 256 and len(o) < 65000
    x = np.clip(P["k"], 0, 1); u = np.unique(np.round(x * 255), axis=0); C = u / 255 if len(u) <= 256 else kmeans2(x, 256, 12, minit="++", seed=3)[0]; j = ((x[:, None] - C[None]) ** 2).sum(2).argmin(1)
    return b"".join([mot(nom), mot(mat), bytes(np.round(np.clip(base, 0, 1) * 255).astype("u1")), struct.pack("<6f", *m, *s), struct.pack("<HHH", 0, 0, len(o)), struct.pack("<ffHH", r, h, len(S), len(C)), S.astype("<f4").tobytes(), np.round(C * 255).astype("u1").tobytes(), nombres(q), i.ravel().astype("u1").tobytes(), j.astype("u1").tobytes()])

def ecrire_coins(chemin, pieces):
    """Modèles du village : une couleur par coin de triangle, prise dans une palette. Le jeu calcule les arêtes vives (Maillages.fabriquer).
    pieces : (nom, matière, sommets, triangles, couleurs [triangle, coin, rvb])."""
    from scipy.cluster.vq import kmeans2
    mot = lambda x: struct.pack("<B", len(x.encode())) + x.encode(); b = [struct.pack("<H", len(pieces))]; total = 0
    for nom, mat, v, t, k in pieces:
        if isinstance(v, dict): b.append(enregistrer_plots(nom, mat, v)); total += len(v["o"]) * 22; continue
        bas, haut = v.min(0), v.max(0); s = np.maximum(haut - bas, .05); m = (bas + haut) / 2; q = np.round(np.clip((v - m) / s + .5, 0, 1) * 4095).astype(int)
        x = np.clip(k.reshape(-1, 3), 0, 1); u = np.unique(np.round(x * 255), axis=0)
        P = u / 255 if len(u) <= 256 else kmeans2(x, 256, 12, minit="++", seed=3)[0]
        i = np.concatenate([((c[:, None] - P[None]) ** 2).sum(2).argmin(1) for c in np.array_split(x, max(1, len(x) // 4000))])
        assert len(v) < 60000 and len(t) < 20000; plat = (i.reshape(-1, 3) == i[::3, None]).all()  # faces unies : une couleur par triangle
        b += [mot(nom), mot(mat), b"\xff" * 3, struct.pack("<6f", *m, *s), struct.pack("<HHH", 0, len(v), len(t)), struct.pack("<H", len(P) | (32768 if plat else 0)), np.round(P * 255).astype("u1").tobytes(), nombres(q), nombres(t, len(v) > 4096), (i[::3] if plat else i).astype("u1").tobytes()]
        total += len(t)
    x = base64.b64encode(b"".join(b)).decode(); assert len(x) < 195000, (chemin, len(x)); open(chemin, "w").write(x); return total, len(x)
