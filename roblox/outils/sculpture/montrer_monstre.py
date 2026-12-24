"""python3 montrer_monstre.py sortie.png id [tour] : un monstre comme sur sa planche (fond sombre, trois quarts en contre-plongée, face, profil, silhouette d'un joueur). ~15 s."""
import sys, os, math, numpy as np, bpy
from mathutils import Vector
from PIL import Image
ICI = os.path.dirname(os.path.abspath(__file__)); sortie, n = sys.argv[1:3]; tour = float(sys.argv[3]) if len(sys.argv) > 3 else 32
bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene
def matiere(neon):
    m = bpy.data.materials.new("m"); m.use_nodes = True; N, L = m.node_tree.nodes, m.node_tree.links; b = N["Principled BSDF"]; a = N.new("ShaderNodeVertexColor"); a.layer_name = "c"; L.new(a.outputs[0], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = .5
    if neon: L.new(a.outputs[0], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = 1.1
    return m
M = [matiere(False), matiere(True)]; d = np.load(f"{ICI}/sortie/{n}.npz"); O = []; V = []
for k in range(int(d["n"])):
    v, t = d[f"v_{k}"], d[f"t_{k}"]; v = np.stack([-v[:, 0], v[:, 2], v[:, 1]], 1); V.append(v); me = bpy.data.meshes.new(n); me.from_pydata(v.tolist(), [], t.tolist()); me.shade_flat()
    c = d[f"k_{k}"].reshape(-1, 3); A = me.color_attributes.new("c", "FLOAT_COLOR", "CORNER"); lin = np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4); A.data.foreach_set("color", np.hstack([lin, np.ones((len(c), 1))]).ravel())
    o = bpy.data.objects.new(n, me); me.materials.append(M[str(d[f"mat_{k}"]) == "Neon"]); S.collection.objects.link(o); O.append(o)
V = np.vstack(V); bas, haut = V.min(0), V.max(0); H = haut[2]; R = max(H * .62, np.abs(V[:, :2]).max() * .86)
def boite(p, t, c):
    bpy.ops.mesh.primitive_cube_add(size=1, location=p); o = bpy.context.object; o.scale = t; m = bpy.data.materials.new("x"); m.use_nodes = True; m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*c, 1); o.data.materials.append(m); return o
joueur = [boite((0, 0, .5), (.5, .25, 1), (.5, .5, .55)), boite((0, 0, 1.5), (1, .3, 1), (.7, .1, .1)), boite((0, 0, 2.25), (.5, .5, .5), (.9, .7, .5))]
def lampe(dirc, force, coul):
    l = bpy.data.lights.new("l", "SUN"); l.energy, l.color, l.angle = force, coul, .05; o = bpy.data.objects.new("l", l); o.rotation_euler = (-Vector(dirc)).to_track_quat("-Z", "Y").to_euler(); S.collection.objects.link(o)
lampe((-6, -9, 9), 3.4, (1, .93, .85)); lampe((8, 7, 6), 3.0, (.7, .78, 1)); lampe((6, -8, 2), .8, (1, .8, .7))
bpy.ops.mesh.primitive_plane_add(size=600); p = bpy.context.object; m = bpy.data.materials.new("s"); m.use_nodes = True; m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (.045, .045, .055, 1); p.data.materials.append(m)
W = bpy.data.worlds.new("w"); S.world = W; W.use_nodes = True; W.node_tree.nodes["Background"].inputs[0].default_value = (.12, .12, .15, 1); W.node_tree.nodes["Background"].inputs[1].default_value = 1.
c = bpy.data.cameras.new("c"); cam = bpy.data.objects.new("c", c); S.collection.objects.link(cam); S.camera = cam; c.lens = 50
S.render.engine = "CYCLES"; S.cycles.samples = 10; S.cycles.use_denoising = False; S.view_settings.view_transform = "Standard"; S.render.threads_mode = "FIXED"; S.render.threads = 2
def vue(a, l, h, pres, f):
    a = math.radians(a); D = R * 3.15 * pres; b = Vector((0, 0, H * .47)); cam.location = b + Vector((math.sin(a) * D, -math.cos(a) * D, D * (-.05 if l > 700 else .08))); cam.location.z = max(cam.location.z, 1); cam.rotation_euler = (b - cam.location).to_track_quat("-Z", "Y").to_euler()
    q = Vector((math.cos(a), math.sin(a), 0)) * R * .95 + Vector((math.sin(a), -math.cos(a), 0)) * R * .3
    for o, z in zip(joueur, (.5, 1.5, 2.25)): o.location = (q.x, q.y, z)
    S.render.resolution_x, S.render.resolution_y = l, h; S.render.filepath = f; bpy.ops.render.render(write_still=True); return Image.open(f).convert("RGB")
im = Image.new("RGB", (1200, 760)); t = os.path.abspath(sortie)[:-4]; im.paste(vue(tour, 780, 760, 1., t + "_a.png"), (0, 0)); im.paste(vue(0, 418, 379, 1.15, t + "_b.png"), (782, 0)); im.paste(vue(-90, 418, 379, 1.15, t + "_c.png"), (782, 381)); im.save(sortie)
for x in "abc": os.remove(f"{t}_{x}.png")
