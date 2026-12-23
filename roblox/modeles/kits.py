"""Assemble les modeles en 5 fichiers a importer dans Studio et ecrit ce que Roblox doit savoir :
src/partage/Catalogue.luau (chaque maillage : modele, centre, taille, couleur) et src/partage/Plan.luau (positions).
Usage : python3 kits.py [dossier de sortie]. Repere glTF = repere Roblox : (x, z, -y) depuis Blender."""
import sys, os, glob, math, struct, io
import glb, plan
SORTIE = sys.argv[1] if len(sys.argv) > 1 else "/mnt/project-files/jeu/kits/"
KITS = (("1_Decor", "decor"), ("2_Nature", "nature"), ("3_Boutique", "boutique"), ("4_VIP", "vip"), ("5_Murs", "murs"))
SANS = {"Pont", "LanterneTable"}          # modeles non utilises
def srgb(c): return [round(255*(12.92*v if v <= .0031308 else 1.055*v**(1/2.4)-.055)) for v in c[:3]]

class Kit:
    def __init__(s): s.B = bytearray(); s.j = {"asset": {"version": "2.0", "generator": "kits.py"}, "scene": 0, "scenes": [{"nodes": []}], **{k: [] for k in ("nodes", "meshes", "accessors", "bufferViews", "materials", "images", "textures")}, "samplers": [{"magFilter": 9729, "minFilter": 9987}]}; s.x = s.z = s.rang = 0
    def octets(s, d, cible=None):
        while len(s.B) % 4: s.B.append(0)
        s.j["bufferViews"].append({"buffer": 0, "byteOffset": len(s.B), "byteLength": len(d), **({"target": cible} if cible else {})}); s.B += d; return len(s.j["bufferViews"])-1
    def ajouter(s, n, m): s.j[n].append(m); return len(s.j[n])-1
    def acces(s, d, cible, **k): return s.ajouter("accessors", {"bufferView": s.octets(d, cible), **k})
    def maillage(s, nom, prim, mat, place): s.j["scenes"][0]["nodes"].append(s.ajouter("nodes", {"name": nom, "translation": place, "mesh": s.ajouter("meshes", {"name": nom, "primitives": [{**prim, "material": mat}]})}))
    def case(s, lo, hi):          # range les modeles cote a cote dans le kit
        l, p = hi[0]-lo[0]+4, hi[2]-lo[2]+4
        if s.x and s.x+l > 420: s.x, s.z, s.rang = 0, s.z+s.rang, 0
        d = [s.x-lo[0], 0, s.z-lo[2]]; s.x += l; s.rang = max(s.rang, p); return d

def ajouter_modele(K, nom, fichier, cat):
    j, B = glb.lire(fichier); L = []
    for nd in j["nodes"]:
        if "mesh" not in nd: continue
        assert not any(q in nd for q in ("rotation", "scale", "matrix")), nd["name"]
        ps = j["meshes"][nd["mesh"]]["primitives"]; assert len(ps) == 1, nd["name"]; a = j["accessors"][ps[0]["attributes"]["POSITION"]]; t = nd.get("translation", [0, 0, 0])
        L.append((nd, ps[0], [q+v for q, v in zip(a["min"], t)], [q+v for q, v in zip(a["max"], t)], t))
    d = K.case([min(q[2][i] for q in L) for i in range(3)], [max(q[3][i] for q in L) for i in range(3)])
    for nd, p, lo, hi, t in L:
        at = {}
        for sem in ("POSITION", "NORMAL", "TEXCOORD_0"):      # les couleurs de sommets ne servaient qu'a Blender
            if sem in p["attributes"]:
                a = j["accessors"][p["attributes"][sem]]; x = glb.vue(j, B, a["bufferView"]); at[sem] = K.acces(x, 34962, **{k: a[k] for k in ("componentType", "count", "type", "min", "max") if k in a})
        a = j["accessors"][p["indices"]]; ind = K.acces(glb.vue(j, B, a["bufferView"]), 34963, componentType=a["componentType"], count=a["count"], type="SCALAR")
        m = j["materials"][p["material"]]; q = m["pbrMetallicRoughness"]; im = glb.image_de(j, nd); lueur = nd["name"].endswith("_Lueur"); c = m.get("emissiveFactor") if lueur and m.get("emissiveFactor", [0, 0, 0]) != [0, 0, 0] else q.get("baseColorFactor", [1, 1, 1, 1])
        mq = {"metallicFactor": 0, "roughnessFactor": 1, "baseColorFactor": [*c[:3], 1] if im is None else [1, 1, 1, 1]}
        if im is not None:
            x = glb.vue(j, B, j["images"][im]["bufferView"]); mq["baseColorTexture"] = {"index": K.ajouter("textures", {"sampler": 0, "source": K.ajouter("images", {"name": nd["name"], "mimeType": "image/png", "bufferView": K.octets(x)})})}
        K.maillage(nd["name"], {"attributes": at, "indices": ind}, K.ajouter("materials", {"name": nd["name"], "doubleSided": lueur, "pbrMetallicRoughness": mq}), [x+y for x, y in zip(d, t)])
        assert nd["name"] not in cat, nd["name"]; cat[nd["name"]] = (nom, [(x+y)/2 for x, y in zip(lo, hi)], [y-x for x, y in zip(lo, hi)], srgb(c) if im is None else None, [(x+y)/2+z for x, y, z in zip(lo, hi, d)])

RC, NB = 950, 26                 # ciel : demi-sphere en bandes de couleur, orange a l'horizon, violet en haut
def ciel(K, cat):
    ARR = ((-.06, (255, 178, 118)), (0, (255, 176, 120)), (.12, (240, 138, 130)), (.32, (178, 96, 146)), (.7, (96, 62, 130)), (1, (62, 44, 104)))
    def teinte(h):
        for (a, c), (b, e) in zip(ARR, ARR[1:]):
            if h <= b: return [c[i]+(e[i]-c[i])*(h-a)/(b-a) for i in range(3)]
    lin = lambda v: (v/255/12.92 if v <= 10.3 else ((v/255+.055)/1.055)**2.4); H = [-.05+1.05*(i/NB)**1.7 for i in range(NB+1)]; H[-1] = .9999; d = K.case([-RC, 0, -RC], [RC, RC, RC]); N = 64
    for b in range(NB):
        P, I = [], []
        for h in (H[b]-.0015, H[b+1]): r = math.sqrt(1-h*h); P += [(RC*r*math.cos(k/N*math.tau), RC*h, RC*r*math.sin(k/N*math.tau)) for k in range(N)]
        for k in range(N): a, c = k, (k+1) % N; I += [a, c, a+N, c, c+N, a+N]
        lo, hi = [min(p[i] for p in P) for i in range(3)], [max(p[i] for p in P) for i in range(3)]; c = teinte((H[b]+H[b+1])/2); nom = f"Ciel_{b+1:02d}_Lueur"
        # normales vers l'interieur ; double face pour ne dependre d'aucun sens
        at = {"POSITION": K.acces(b"".join(struct.pack("<3f", *p) for p in P), 34962, componentType=5126, count=len(P), type="VEC3", min=lo, max=hi), "NORMAL": K.acces(b"".join(struct.pack("<3f", *(-v/RC for v in p)) for p in P), 34962, componentType=5126, count=len(P), type="VEC3")}
        K.maillage(nom, {"attributes": at, "indices": K.acces(struct.pack(f"<{len(I)}H", *I), 34963, componentType=5123, count=len(I), type="SCALAR")}, K.ajouter("materials", {"name": nom, "doubleSided": True, "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": 1, "baseColorFactor": [*(lin(v) for v in c), 1]}}), d)
        cat[nom] = ("Ciel", [(x+y)/2 for x, y in zip(lo, hi)], [y-x for x, y in zip(lo, hi)], [round(v) for v in c], [(x+y)/2+z for x, y, z in zip(lo, hi, d)])

def collisions():
    """boites invisibles {x, y, z, largeur, hauteur, profondeur} tirees des sommets a hauteur de joueur ; les batiments visitables sont decrits dans Carte.luau."""
    BOITE = {"MaisonA", "MaisonB", "Pagode", "EtalA", "EtalB", "EtalC", "Tonneau", "Caisse", "SacRiz", "Jarre", "Banc", "Barriere", "LanternePierre", "Comptoir", "Coffre", "TasPiecesB", "TasPiecesC", "ChatFortune", "LionA", "LionB", "Brasero", "Trone", "PorteArmes", "Bonsai", "TableBasse", "Paravent", "RocherA", "RocherB", "Bambous"}
    TRONC = {"SakuraA", "SakuraB", "SakuraC", "GrandArbre"}; DEUX = {"Torii", "ToriiGeant"}; R = {}
    for f in glob.glob("sortie/*/*.glb"):
        n = os.path.basename(f)[:-4]
        if n not in BOITE | TRONC | DEUX: continue
        j, B = glb.lire(f); V = []
        for nd in j["nodes"]:
            if "mesh" not in nd or "_Contour" in nd["name"] or (n in TRONC and "Tronc" not in nd["name"]): continue
            a = j["accessors"][j["meshes"][nd["mesh"]]["primitives"][0]["attributes"]["POSITION"]]; d = glb.vue(j, B, a["bufferView"]); V += struct.iter_unpack("<3f", d[:12*a["count"]])
        haut = max(v[1] for v in V); bande = (1, 5) if n in TRONC else (2, 9) if n in DEUX else (.4, 7)
        W = [v for v in V if bande[0] <= v[1] <= bande[1]] or V; h = min(haut, 30)
        def boite(W, k=1.0):
            q = [(sorted(v[i] for v in W)[int(.01*len(W))], sorted(v[i] for v in W)[int(.99*(len(W)-1))]) for i in (0, 2)]; return [(q[0][0]+q[0][1])/2, h/2, (q[1][0]+q[1][1])/2, (q[0][1]-q[0][0])*k, h, (q[1][1]-q[1][0])*k]
        R[n] = [boite([v for v in W if v[0] < 0]), boite([v for v in W if v[0] > 0])] if n in DEUX else [boite(W, .8 if n in TRONC else .7 if n in ("RocherA", "RocherB", "Bambous") else .96)]
    return R

if __name__ == "__main__":
    os.makedirs(SORTIE, exist_ok=True); cat = {}; rang = {}; g = lambda v: f"{round(v, 3):g}"; l3 = lambda t: ", ".join(g(v) for v in t); utiles = {p[0] for p in plan.P}
    for nom, dos in KITS:
        K = Kit()
        for f in sorted(glob.glob(f"sortie/{dos}/*.glb")):
            n = os.path.basename(f)[:-4]
            if n in SANS or n.startswith("PavillonVIP_"): continue
            ajouter_modele(K, n if dos != "murs" else "Mur_"+n, f, cat)
        if dos == "nature": ciel(K, cat)
        for n in cat: rang.setdefault(n, int(nom[0]))
        glb.ecrire(os.path.join(SORTIE, nom+".glb"), K.j, K.B); print(nom, len(K.j["nodes"]), "maillages", round(len(K.B)/1e6, 1), "Mo")
    entete = "-- Fichier ecrit par modeles/kits.py. Ne pas modifier a la main.\n"
    with open("../src/partage/Catalogue.luau", "w") as f:
        f.write(entete+"-- nom du maillage = { kit, modele, centre dans le modele (3), taille (3), centre dans le kit (3), couleur (3, si sans image) }\nreturn {\n")
        for n, (m, c, t, col, k) in cat.items(): f.write(f'\t["{n}"] = {{ kit = {rang[n]}, "{m}", {l3(c)}, {l3(t)}, {l3(k)}{", "+l3(col) if col else ""} }},\n')
        f.write("}\n")
    with open("../src/partage/Plan.luau", "w") as f:
        f.write(entete+"-- objets : { modele, x, y, z, cap en degres, echelle } ; collisions : { x, y, z, largeur, hauteur, profondeur }\nreturn {\n\tobjets = {\n")
        for m, x, y, z, cap, e in plan.P: assert any(v[0] == m for v in cat.values()), m; f.write(f'\t\t{{ "{m}", {g(x)}, {g(z)}, {g(-y)}, {g(cap)}, {g(e)} }},\n')
        f.write('\t\t{ "Ciel", 0, 0, 0, 0, 1 },\n\t},\n\tcollisions = {\n')
        for n, b in sorted(collisions().items()): f.write(f"\t\t{n} = {{ "+", ".join("{ "+l3(q)+" }" for q in b)+" },\n")
        f.write("\t},\n}\n")
