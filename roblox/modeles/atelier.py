"""Atelier Blender commun : style manga cuit dans une seule texture par modele, pret pour Roblox.

Unites : 1 unite Blender = 1 stud. Z vers le haut, FACE DU MODELE vers -Y, origine au pied (0,0,0).
Lancer : /opt/blender_env/bin/python mon_script.py

  import atelier as A
  A.vider()
  rouge = A.matiere("rouge", A.ROUGE)
  o = A.boite("poutre", (0,0,5), (10,1,1), rouge, biseau=0.1)
  torii = A.finaliser("Torii", [o, ...])      # liste [modele, contour noir]
  A.exporter(torii, "sortie/torii.glb")
  A.rendu("rendus/torii.png", cible=(0,0,6), distance=30)
"""
import bpy, bmesh, math, os
from mathutils import Vector, Matrix

def rgb(r, g, b): return (r/255, g/255, b/255)
ENCRE, PAPIER, ROUGE = rgb(18,16,20), rgb(250,246,234), rgb(226,38,46)
JAUNE, ROSE, BOIS = rgb(255,208,52), rgb(255,170,190), rgb(150,88,52)
PIERRE, HERBE, NUIT = rgb(176,172,170), rgb(126,176,84), rgb(48,54,92)
# --- palette "coucher de soleil" (a preferer) : jamais de blanc pur ni de noir pur
OCRE, OCRE_OMBRE, SABLE_CHAUD = rgb(214,140,66), rgb(150,78,52), rgb(236,178,98)
LAQUE, LAQUE_OMBRE = rgb(206,44,38), rgb(112,24,46)
TUILE, TUILE_CLAIRE = rgb(62,48,104), rgb(98,80,150)
BOIS_SOMBRE, BOIS_CHAUD, BOIS_CLAIR = rgb(92,48,44), rgb(150,84,54), rgb(208,140,88)
FLEUR, FLEUR_CLAIRE, FLEUR_OMBRE = rgb(222,120,190), rgb(255,184,206), rgb(134,66,160)
CREME, OR, LUEUR, LUEUR_ROUGE = rgb(244,214,170), rgb(240,178,60), rgb(255,196,96), rgb(255,122,64)
PIERRE_CHAUDE, MOUSSE, ENCRE_CHAUDE = rgb(166,134,142), rgb(98,116,62), rgb(52,22,44)
LUMIERE = Vector((-0.45, -0.65, 0.75)).normalized()   # d'ou vient la lumiere peinte

def vider():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"; s.cycles.device = "CPU"; s.cycles.samples = 16
    s.render.threads_mode = "FIXED"; s.render.threads = int(os.environ.get("FILS", 2))
    s.view_settings.view_transform = "Standard"
    s.world = bpy.data.worlds.new("Monde"); s.world.use_nodes = True

def _lin(c): return tuple((x/12.92 if x <= .04045 else ((x+.055)/1.055)**2.4) for x in c[:3]) + (1,)
def assombrir(c, f=0.62, teinte=(0.92, 0.86, 1.1)): return tuple(min(1, x*f*t) for x, t in zip(c, teinte))

# ------------------------------------------------------------------ matieres
class Noeuds:
    """Petite aide pour ecrire des motifs : n = noeud(...), relie par valeurs ou sorties."""
    def __init__(self, mat):
        self.mat, self.a = mat, mat.node_tree
    def n(self, genre, sortie=0, entrees=None, **props):
        x = self.a.nodes.new("ShaderNode" + genre)
        for k, v in props.items(): setattr(x, k, v)
        for k, v in (entrees or {}).items(): self.met(x.inputs[k], v)
        return x.outputs[sortie] if sortie is not None else x
    def met(self, entree, v):
        if isinstance(v, bpy.types.NodeSocket): self.a.links.new(v, entree)
        elif entree.type == "RGBA" and len(v) == 3: entree.default_value = _lin(v)
        else: entree.default_value = v
    def math(self, op, a, b=0.0, c=0.0): return self.n("Math", 0, {0: a, 1: b, 2: c}, operation=op)
    def seuil(self, v, s, doux=0.02):
        """0 sous s, 1 au dessus, bord net."""
        r = self.n("MapRange", 0, {0: v, 1: s-doux, 2: s+doux, 3: 0.0, 4: 1.0}); return r
    def mel(self, f, a, b):
        x = self.a.nodes.new("ShaderNodeMix"); x.data_type = "RGBA"
        self.met(x.inputs[0], f); self.met(x.inputs[6], a); self.met(x.inputs[7], b); return x.outputs[2]
    def pos(self): return self.n("NewGeometry", "Position")
    def bruit(self, echelle=1.0, detail=2.0, etire=(1,1,1), vec=None):
        v = self.n("VectorMath", 0, {0: vec or self.pos(), 1: etire}, operation="MULTIPLY")
        return self.n("TexNoise", 0, {"Vector": v, "Scale": echelle, "Detail": detail})
    def axes(self):
        x = self.a.nodes.new("ShaderNodeSeparateXYZ"); self.met(x.inputs[0], self.pos()); return x.outputs

def matiere(nom, couleur, ombre=None, motif=None, trait=0.05, ombrage=True, ao=1.5, pinceau=0.10, encre=ENCRE, bas=None, haut=None, hauteur=(0, 10), usure=0.0):
    """Aplat + ombre nette + traits d'encre sur les aretes.
    trait   : largeur des traits d'encre (0 = aucun)   ombrage : False = pas d'ombre directionnelle (objets qui tournent)
    ao      : distance de l'ombre de contact            pinceau : variation peinte
    bas/haut : teintes peintes en degrade vertical entre hauteur[0] et hauteur[1] (ex. bas=OCRE : lumiere renvoyee par le sol)
    usure   : 0..1, liseré clair peint le long des aretes (bois et pierre peints a la main)
    motif(N, couleur) -> couleur : fonction facultative pour dessiner dessus (N = Noeuds)."""
    m = bpy.data.materials.new(nom); m.use_nodes = True
    m.node_tree.nodes.clear(); N = Noeuds(m)
    c = N.mel(1.0, couleur, couleur)
    if pinceau:
        b = N.seuil(N.bruit(0.55, 3, (1, 1, .35)), 0.56, 0.015)
        c = N.mel(N.math("MULTIPLY", b, 1.0), c, assombrir(couleur, 1-pinceau, (1, .98, 1.02)))
    if motif: c = motif(N, c)
    if bas or haut:
        g = N.n("MapRange", 0, {0: N.axes()[2], 1: float(hauteur[0]), 2: float(hauteur[1]), 3: 0.0, 4: 1.0})
        if bas: c = N.mel(N.math("MULTIPLY", N.math("SUBTRACT", 1.0, g), 0.55), c, bas)
        if haut: c = N.mel(N.math("MULTIPLY", g, 0.5), c, haut)
    fonce = N.n("Gamma", 0, {"Color": c, "Gamma": 1.25})
    fonce = N.mel(1.0, fonce, ombre) if ombre else N.n("Mix", 2, {0: 1.0, 6: fonce, 7: (0.80, 0.74, 0.92)}, data_type="RGBA", blend_type="MULTIPLY")
    norm = N.n("NewGeometry", "Normal")
    dl = N.n("VectorMath", "Value", {0: norm, 1: tuple(LUMIERE)}, operation="DOT_PRODUCT")
    grain = N.math("MULTIPLY", N.math("SUBTRACT", N.bruit(2.2, 2), 0.5), 0.35)
    clair = N.seuil(N.math("ADD", dl, grain), 0.05 if ombrage else -9, 0.03)
    contact = N.seuil(N.math("ADD", N.n("AmbientOcclusion", "AO", {"Distance": ao}, samples=12), N.math("MULTIPLY", grain, .5)), 0.55, 0.04)
    lum = N.math("MINIMUM", clair, contact)
    c = N.mel(lum, fonce, c)
    if trait:
        biseau = N.n("Bevel", 0, {"Radius": trait*1.6}, samples=8)
        d = N.n("VectorMath", "Value", {0: biseau, 1: norm}, operation="DOT_PRODUCT")
        main = N.math("MULTIPLY", N.math("SUBTRACT", N.bruit(1.3, 2), 0.5), 0.05)   # trait irregulier, fait main
        arete = N.math("SUBTRACT", 1.0, N.seuil(N.math("ADD", d, main), 0.955, 0.008))
        c = N.mel(arete, c, encre)
    if usure:
        b2 = N.n("Bevel", 0, {"Radius": max(trait, .05)*4}, samples=6)
        d2 = N.n("VectorMath", "Value", {0: b2, 1: norm}, operation="DOT_PRODUCT")
        r2 = N.math("SUBTRACT", 1.0, N.seuil(N.math("ADD", d2, N.math("MULTIPLY", grain, .12)), 0.985, 0.006))
        if trait: r2 = N.math("MULTIPLY", r2, N.math("SUBTRACT", 1.0, arete))
        c = N.mel(N.math("MULTIPLY", r2, usure), c, tuple(min(1, x*1.35+.08) for x in couleur))
    em = N.n("Emission", None, {"Color": c}); out = N.n("OutputMaterial", None)
    N.a.links.new(em.outputs[0], out.inputs[0])
    return m

# ------------------------------------------------------------------ formes
def _pose(o, nom, mat, biseau, segments=2):
    o.name = nom; o.data.materials.clear(); o.data.materials.append(mat)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if biseau:
        m = o.modifiers.new("b", "BEVEL"); m.width = biseau; m.segments = segments; m.limit_method = "ANGLE"
    return o
def boite(nom, centre, taille, mat, rot=(0,0,0), biseau=0.06):
    bpy.ops.mesh.primitive_cube_add(size=1, location=centre, rotation=[math.radians(a) for a in rot])
    o = bpy.context.object; o.scale = taille; return _pose(o, nom, mat, biseau)
def cylindre(nom, centre, rayon, hauteur, mat, rot=(0,0,0), rayon2=None, cotes=20, biseau=0.06):
    bpy.ops.mesh.primitive_cone_add(vertices=cotes, radius1=rayon, radius2=rayon if rayon2 is None else rayon2, depth=hauteur, location=centre, rotation=[math.radians(a) for a in rot])
    return _pose(bpy.context.object, nom, mat, biseau)
def boule(nom, centre, rayon, mat, taille=(1,1,1), detail=3):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=detail, radius=rayon, location=centre)
    o = bpy.context.object; o.scale = taille; return _pose(o, nom, mat, 0)
def maillage(nom, sommets, faces, mat, biseau=0):
    """Forme libre a partir de sommets et de faces (tuples d'indices)."""
    me = bpy.data.meshes.new(nom); me.from_pydata([tuple(v) for v in sommets], [], faces); me.update()
    o = bpy.data.objects.new(nom, me); bpy.context.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    b = bmesh.new(); b.from_mesh(me); bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(me); b.free()
    return _pose(o, nom, mat, biseau)
def profil(nom, points, epaisseur, mat, biseau=0.06, y=0):
    """Polygone dessine en (x, z), epaissi selon Y, centre sur y."""
    n = len(points); e = epaisseur/2
    v = [(p[0], y-e, p[1]) for p in points] + [(p[0], y+e, p[1]) for p in points]
    f = [tuple(range(n)), tuple(range(2*n-1, n-1, -1))] + [(i, (i+1) % n, n+(i+1) % n, n+i) for i in range(n)]
    return maillage(nom, v, f, mat, biseau)
def tube(nom, points, rayons, mat, cotes=10):
    """Tuyau le long de points 3D ; rayons = nombre ou liste (branches, vagues, fumee...)."""
    c = bpy.data.curves.new(nom, "CURVE"); c.dimensions = "3D"; c.bevel_depth = 1; c.bevel_resolution = max(1, cotes//4-1); c.use_fill_caps = True; c.resolution_u = 4
    s = c.splines.new("NURBS"); s.points.add(len(points)-1); s.use_endpoint_u = True; s.order_u = min(4, len(points))
    for i, p in enumerate(points):
        s.points[i].co = (*p, 1); s.points[i].radius = rayons[i] if hasattr(rayons, "__len__") else rayons
    o = bpy.data.objects.new(nom, c); bpy.context.collection.objects.link(o)
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.object.convert(target="MESH"); return _pose(bpy.context.object, nom, mat, 0)

# ------------------------------------------------------------------ cuisson
def triangles(o): o.data.calc_loop_triangles(); return len(o.data.loop_triangles)

BROUILLON = bool(os.environ.get("BROUILLON"))   # BROUILLON=1 : cuisson et rendus rapides pour les essais

def finaliser_lueur(nom, objets, couleur=LUEUR, origine=(0,0,0)):
    """Parties qui brillent (fenetres, papier des lanternes) : maillage a part, sans texture, nomme <nom>_Lueur.
    Il deviendra Neon dans Roblox. A ajouter a la liste exportee."""
    bpy.ops.object.select_all(action="DESELECT")
    for o in objets: o.select_set(True)
    bpy.context.view_layer.objects.active = objets[0]
    bpy.ops.object.convert(target="MESH")
    if len(objets) > 1: bpy.ops.object.join()
    o = bpy.context.object; o.name = o.data.name = nom + "_Lueur"
    bpy.context.scene.cursor.location = origine
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    o.data.transform(Matrix.Translation(-Vector(origine))); o.location = (0, 0, 0)
    n = "_Lueur_%02x%02x%02x" % tuple(int(x*255) for x in couleur); m = bpy.data.materials.get(n)
    if not m:
        m = bpy.data.materials.new(n); m.use_nodes = True; b = next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED")
        b.inputs["Base Color"].default_value = _lin(couleur); b.inputs["Emission Color"].default_value = _lin(couleur); b.inputs["Emission Strength"].default_value = 1.15
    o.data.materials.clear(); o.data.materials.append(m)
    for p in o.data.polygons: p.material_index = 0
    print(f"[{o.name}] {triangles(o)} triangles"); return [o]

def finaliser(nom, objets, contour=0.09, texture=1024, origine=(0,0,0), lisse=35, integre=False):
    """Fusionne, deplie, peint tout dans UNE texture, ajoute le contour noir (coque inversee).
    contour : epaisseur du trait exterieur en studs (0 = aucun).
    integre : (noms en Debris_ ou Fx_) True = contour noir dans le meme maillage (debris et effets, instancies en nombre)."""
    if BROUILLON: texture = min(texture, 256)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objets: o.select_set(True)
    bpy.context.view_layer.objects.active = objets[0]
    bpy.ops.object.convert(target="MESH")
    if len(objets) > 1: bpy.ops.object.join()
    o = bpy.context.object; o.name = nom; o.data.name = nom
    bpy.context.scene.cursor.location = origine
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    o.data.transform(Matrix.Translation(-Vector(origine))); o.location = (0, 0, 0)
    for uv in list(o.data.uv_layers): o.data.uv_layers.remove(uv)
    o.data.uv_layers.new(name="UV")
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.004, area_weight=0.2)
    bpy.ops.object.mode_set(mode="OBJECT")
    if integre:
        for d in o.data.uv_layers[0].data: d.uv = d.uv*0.98
    img = bpy.data.images.new(nom, texture, texture); img.generated_color = (*ENCRE, 1)
    for m in {s.material for s in o.material_slots}:
        t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = img; m.node_tree.nodes.active = t; t.select = True
    s = bpy.context.scene; s.render.bake.margin = 6; s.render.bake.use_clear = False
    bpy.ops.object.bake(type="EMIT")
    if integre:   # coin de texture noir pour le contour
        import numpy as np
        px = np.empty(texture*texture*4, "f"); img.pixels.foreach_get(px); q = px.reshape(texture, texture, 4); k = max(3, int(texture*0.015)); q[-k:, -k:] = (*ENCRE, 1); img.pixels.foreach_set(q.ravel())
    img.pack()
    fin = bpy.data.materials.new(nom); fin.use_nodes = True; fin.use_backface_culling = True
    b = next(x for x in fin.node_tree.nodes if x.type == "BSDF_PRINCIPLED")
    t = fin.node_tree.nodes.new("ShaderNodeTexImage"); t.image = img
    fin.node_tree.links.new(t.outputs[0], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = 1
    o.data.materials.clear(); o.data.materials.append(fin)
    for p in o.data.polygons: p.material_index = 0
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(lisse))
    r = [o]
    if contour:
        c = o.copy(); c.data = o.data.copy(); bpy.context.collection.objects.link(c); c.name = c.data.name = nom + "_Contour"
        bm = bmesh.new(); bm.from_mesh(c.data)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.002); bm.normal_update()
        dep = {v: v.normal * contour * min(1.6, v.calc_shell_factor()) for v in bm.verts}
        for v, d in dep.items(): v.co += d
        bmesh.ops.reverse_faces(bm, faces=bm.faces); bm.to_mesh(c.data); bm.free()
        if integre:
            for d in c.data.uv_layers[0].data: d.uv = (0.995, 0.995)
            bpy.ops.object.select_all(action="DESELECT"); c.select_set(True); o.select_set(True)
            bpy.context.view_layer.objects.active = o; bpy.ops.object.join(); contour = 0
    if contour:
        n = bpy.data.materials.get("_Contour")
        if not n:
            n = bpy.data.materials.new("_Contour"); n.use_nodes = True; n.use_backface_culling = True
            p = next(x for x in n.node_tree.nodes if x.type == "BSDF_PRINCIPLED"); p.inputs["Base Color"].default_value = _lin(ENCRE); p.inputs["Roughness"].default_value = 1
        c.data.materials.clear(); c.data.materials.append(n); c.visible_shadow = c.visible_diffuse = False
        r.append(c)
    nb = triangles(o)
    print(f"[{nom}] {nb} triangles, taille {tuple(round(x, 2) for x in o.dimensions)}")
    assert nb < 20000, f"{nom} : {nb} triangles, la limite Roblox est 20 000"
    return r

def exporter(objets, chemin):
    os.makedirs(os.path.dirname(chemin) or ".", exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objets: o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.abspath(chemin), export_format="GLB", use_selection=True, export_apply=True, export_yup=True, export_animations=False)
    print("exporte", chemin, os.path.getsize(chemin)//1024, "Ko")

def importer(chemin):
    avant = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=os.path.abspath(chemin))
    r = [o for o in bpy.data.objects if o not in avant]
    for o in r:
        if o.name.split('.')[0].endswith('_Contour'): o.visible_shadow = o.visible_diffuse = False
    return r

# ------------------------------------------------------------------ rendu de controle, proche de Roblox
def rendu(chemin, cible=(0,0,5), distance=30, azimut=25, hauteur=12, focale=40, taille=(960, 640), sol=True, echantillons=24, perso=True, ciel=None, ambiance="couchant"):
    """azimut 0 = de face. perso=True pose un bonhomme gris de 5 studs pour l'echelle."""
    if os.environ.get("SANSRENDU"): return
    s = bpy.context.scene; temp = []
    if BROUILLON: taille, echantillons = (taille[0]//2, taille[1]//2), 8
    for m in bpy.data.materials:   # Roblox cache les faces arriere : on fait pareil
        if m.use_backface_culling and not m.get("arriere"):
            m["arriere"] = 1; a = m.node_tree; out = next(x for x in a.nodes if x.type == "OUTPUT_MATERIAL")
            src = out.inputs[0].links[0].from_socket; g = a.nodes.new("ShaderNodeNewGeometry"); tr = a.nodes.new("ShaderNodeBsdfTransparent"); mx = a.nodes.new("ShaderNodeMixShader")
            f = g.outputs["Backfacing"]
            if m.name.startswith(("Debris_", "Fx_")):   # contour integre : CastShadow = false dans Roblox
                lp = a.nodes.new("ShaderNodeLightPath"); u = a.nodes.new("ShaderNodeMath"); u.operation = "SUBTRACT"; u.inputs[0].default_value = 1; a.links.new(lp.outputs["Is Camera Ray"], u.inputs[1])
                x = a.nodes.new("ShaderNodeMath"); x.operation = "MAXIMUM"; a.links.new(f, x.inputs[0]); a.links.new(u.outputs[0], x.inputs[1]); f = x.outputs[0]
            a.links.new(f, mx.inputs[0]); a.links.new(src, mx.inputs[1]); a.links.new(tr.outputs[0], mx.inputs[2]); a.links.new(mx.outputs[0], out.inputs[0])
    def simple(nom, c):
        m = bpy.data.materials.new(nom); m.use_nodes = True
        next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = _lin(c); return m
    if sol: temp.append(boite("_sol", (0, 0, -0.5), (900, 900, 1), simple("_sol", OCRE if ambiance == "couchant" else PAPIER), biseau=0))
    if perso:
        g = simple("_g", rgb(150,150,156)); x = perso if isinstance(perso, tuple) else (0, -5, 0)
        for c, t in (((0,0,1), (2,1,2)), ((0,0,3), (2,1,2)), ((-1.5,0,3), (1,1,2)), ((1.5,0,3), (1,1,2)), ((0,0,4.6), (1.2,1.2,1.2))):
            temp.append(boite("_p", [a+b for a, b in zip(x, c)], t, g))
    w = s.world.node_tree.nodes["Background"]; couchant = ambiance == "couchant"
    w.inputs[0].default_value = _lin(ciel or (rgb(206,142,172) if couchant else rgb(226,236,242))); w.inputs[1].default_value = 0.72 if couchant else 0.75
    l = bpy.data.lights.new("_soleil", "SUN"); l.energy = 2.6 if couchant else 2.0; l.angle = 0.02; l.color = (1, .74, .50) if couchant else (1, 1, 1)
    lo = bpy.data.objects.new("_soleil", l); s.collection.objects.link(lo)
    lo.rotation_euler = (Vector((-.75, -.55, .42)) if couchant else LUMIERE).to_track_quat("Z", "Y").to_euler(); temp.append(lo)
    cam = bpy.data.cameras.new("_cam"); cam.lens = focale; cam.clip_end = 5000; co = bpy.data.objects.new("_cam", cam); s.collection.objects.link(co); temp.append(co)
    a, h = math.radians(azimut), math.radians(hauteur); c = Vector(cible)
    co.location = c + Vector((math.sin(a)*math.cos(h), -math.cos(a)*math.cos(h), math.sin(h)))*distance
    co.rotation_euler = (c-co.location).to_track_quat("-Z", "Y").to_euler()
    s.camera = co; s.render.resolution_x, s.render.resolution_y = taille; s.cycles.samples = echantillons; s.cycles.use_denoising = False
    s.render.filepath = os.path.abspath(chemin); os.makedirs(os.path.dirname(s.render.filepath), exist_ok=True)
    bpy.ops.render.render(write_still=True)
    for o in temp: bpy.data.objects.remove(o)
