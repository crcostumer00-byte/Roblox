"""Écriture d'un modèle pour le jeu (lu par src/client/Maillages.luau) et pour les rendus."""
import base64, struct, numpy as np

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
        bas, haut = v.min(0), v.max(0); s = np.maximum(haut - bas, .05); m = (bas + haut) / 2
        q = np.round(np.clip((v - m) / s + .5, 0, 1) * 65535).astype("<u2")
        volume += np.einsum("ij,ij->", v[t[:, 0]], np.cross(v[t[:, 1]], v[t[:, 2]]))
        assert len(v) < 60000 and len(t) < 20000 and t.max() < len(v)
        b += [mot(nom), mot(mat), bytes(np.round(np.clip(c, 0, 1) * 255).astype("u1")), struct.pack("<6f", *m, *s), struct.pack("<HH", len(v), len(t)),
              q.tobytes(), np.round(teintes * 255).astype("u1").tobytes(), t.astype("<u2").tobytes()]
        total += len(t)
    assert volume > 0, "faces à l'envers"  # Roblox ne dessine que la face avant
    x = base64.b64encode(b"".join(b)).decode()
    assert len(x) < 195000, (chemin, len(x))  # limite d'un StringValue
    open(chemin, "w").write(x)
    return total, len(x)
