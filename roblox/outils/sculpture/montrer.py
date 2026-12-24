"""python3 montrer.py sortie.png id… : rendu Blender (Cycles) d'une planche de modèles."""
import colorsys, sys, os, math, numpy as np, bpy
from mathutils import Vector
ICI = os.path.dirname(os.path.abspath(__file__)); sortie, ids = sys.argv[1], sys.argv[2:]
bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene
def matiere(neon):
    m = bpy.data.materials.new("m"); m.use_nodes = True; N, L = m.node_tree.nodes, m.node_tree.links; b = N["Principled BSDF"]
    a = N.new("ShaderNodeVertexColor"); a.layer_name = "c"; L.new(a.outputs[0], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = .65
    if neon: L.new(a.outputs[0], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = 1.2
    return m
M = [matiere(False), matiere(True)]
col = int(os.environ.get("COL", min(5, len(ids)))); e = float(os.environ.get("PAS", 6.4)); rang = math.ceil(len(ids) / col)
for i, n in enumerate(ids):
    d = np.load(f"{ICI}/sortie/{n}.npz"); a = math.radians(float(os.environ.get("TOUR", 32)))
    for k in range(int(d["n"])):
        v, t, neon = d[f"v_{k}"], d[f"t_{k}"], str(d[f"mat_{k}"]) == "Neon"
        if n.startswith("gant"):
            v = (v * [1.45, 1, 1.45] + [0, .676, 0]) if str(d[f"nom_{k}"])[:4] == "bras" else v * [1.26, 1.2, 1.26]
            v = v * [1, -1, -1] + [0, 1.25, 0]  # comme dans la boutique : poing vers le haut
        v = np.stack([-v[:, 0], v[:, 2], v[:, 1]], 1) * float(os.environ.get("ECHELLE", 1))  # Roblox (y en haut, face -z) vers Blender
        if n.startswith("v-"): v = v * [-1, -1, 1] * (e * .8 / max(np.ptp(np.vstack([d[f"v_{q}"] for q in range(int(d["n"]))]), axis=0)))
        R = np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]])
        v = v @ R.T + np.array([(i % col - (col - 1) / 2) * e, (i // col) * e * 1.15, 0])
        me = bpy.data.meshes.new(n); me.from_pydata(v.tolist(), [], t.tolist()); me.shade_smooth()
        if f"k_{k}" in d:  # village : une couleur par coin, arêtes vives au-delà de 40°
            me.set_sharp_from_angle(angle=.7); c = d[f"k_{k}"].reshape(-1, 3); A = me.color_attributes.new("c", "FLOAT_COLOR", "CORNER")
            lin = np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4); A.data.foreach_set("color", np.hstack([lin, np.ones((len(c), 1))]).ravel())
            o = bpy.data.objects.new(n, me); me.materials.append(M[neon]); S.collection.objects.link(o); continue
        c = d[f"s_{k}"] * d[f"c_{k}"]
        if "Arc" in str(d[f"nom_{k}"]): c = c * colorsys.hsv_to_rgb((int(str(d[f"nom_{k}"]).split("Arc")[1]) * .13) % 1, .62, 1)
        A = me.color_attributes.new("c", "FLOAT_COLOR", "POINT")
        lin = np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4); A.data.foreach_set("color", np.hstack([lin, np.ones((len(c), 1))]).ravel())
        o = bpy.data.objects.new(n, me); me.materials.append(M[neon]); S.collection.objects.link(o)
def lampe(genre, pos, force, coul, taille=8):
    l = bpy.data.lights.new("l", genre); l.energy, l.color = force, coul
    if genre == "AREA": l.size = taille
    o = bpy.data.objects.new("l", l); o.location = pos; o.rotation_euler = (-Vector(pos)).to_track_quat("-Z", "Y").to_euler(); S.collection.objects.link(o)
lampe("SUN", (-6, -9, 10), 3.2, (1, .9, .78)); lampe("SUN", (9, 5, 4), 1.4, (.75, .6, 1))
bpy.ops.mesh.primitive_plane_add(size=400); p = bpy.context.object; m = bpy.data.materials.new("s"); m.use_nodes = True; m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (.62, .36, .3, 1); p.data.materials.append(m)
W = bpy.data.worlds.new("w"); S.world = W; W.use_nodes = True; W.node_tree.nodes["Background"].inputs[0].default_value = (.95, .72, .72, 1); W.node_tree.nodes["Background"].inputs[1].default_value = .65
c = bpy.data.cameras.new("c"); o = bpy.data.objects.new("c", c); S.collection.objects.link(o); S.camera = o; c.type = "ORTHO"
c.ortho_scale = max(col * e, 1) * 1.03; b = Vector((0, (rang - 1) * e * .575, float(os.environ.get("HAUT", 1.9)))); o.location = b + Vector((0, -40, 22)); o.rotation_euler = (b - o.location).to_track_quat("-Z", "Y").to_euler()
S.render.engine = "CYCLES"; S.cycles.samples = int(os.environ.get("ECH", 24)); S.cycles.use_denoising = False; S.view_settings.view_transform = "Standard"
L = int(os.environ.get("LARGE", 1600)); S.render.resolution_x = L; S.render.resolution_y = int(L * (rang * e * .56 + e * .75) / (col * e)); S.render.filepath = os.path.abspath(sortie); bpy.ops.render.render(write_still=True)
