"""Écriture d'un modèle pour le jeu (lu par src/client/Maillages.luau) et pour les rendus."""
import base64, struct, numpy as np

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
