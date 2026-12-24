"""python3 outils/plan.py : réécrit la liste d'objets de src/partage/Plan.luau d'après modeles/plan.py (les collisions restent)."""
import os, re, sys
ICI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, ICI + "/../modeles")
import plan
f = ICI + "/../src/partage/Plan.luau"; s = open(f).read(); g = lambda v: f"{round(v, 3):g}"
i, j = s.index("\tobjets = {\n") + len("\tobjets = {\n"), s.index("\t},\n\tcollisions = {")
l = [f'\t\t{{ "{m}", {g(x)}, {g(z)}, {g(-y)}, {g(cap)}, {g(e)} }},\n' for m, x, y, z, cap, e in plan.P if m != "SolTerre"]  # le sol est dessiné par client/Ville
s = "-- Ecrit par outils/plan.py d'apres modeles/plan.py. Ne pas modifier a la main.\n" + s[s.index("-- objets :"):i] + "".join(l) + s[j:]; open(f, "w").write(s); print(len(l), "objets")
