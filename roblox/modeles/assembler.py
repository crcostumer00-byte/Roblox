"""Rend la carte depuis plan.py. Usage : assembler.py vue [vue...]"""
import sys, glob, math, os, bpy
import atelier as A, plan
from mathutils import Matrix
VUES = {  # oeil, cible, focale
 "place": ((3, -62, 8.5), (-6, 30, 17), 22), "rue": ((2, -226, 8), (-1, -90, 13), 24), "boutique": ((-38, -26, 9), (-78, -2, 11), 24),
 "vip": ((40, -24, 9), (90, -2, 15), 23), "murs": ((-38, 122, 9), (-14, 190, 15), 22), "haut": ((40, -330, 210), (0, 40, 0), 26),
 "vip_int": ((69, -4, 7.5), (104, -4, 8.5), 17), "boutique_int": ((-65, -10, 6.5), (-84, -4, 5.5), 17)}
A.vider(); s = bpy.context.scene; s.render.threads = int(os.environ.get("FILS", 4))
utiles = {p[0] for p in plan.P}; base = {}
for f in glob.glob("sortie/*/*.glb"):
    n = os.path.basename(f)[:-4]
    if n in utiles or "/murs/" in f:
        o = [x for x in A.importer(f) if x.type == "MESH"]; base[n] = o
manque = utiles - set(base); assert not manque, manque
def poser(objs, M):
    for o in objs:
        c = bpy.data.objects.new(o.name, o.data); s.collection.objects.link(c); c.matrix_world = M @ o.matrix_world
        if "_Contour" in o.name: c.visible_shadow = c.visible_diffuse = False
for m, x, y, z, cap, e in plan.P: poser(base[m], Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(cap), 4, "Z") @ Matrix.Scale(e, 4))
for i, m in enumerate(("sable", "papier", "glace", "verre", "gelee", "obsidienne", "cristal", "or")):
    poser([o for o in base[m] if o.name.startswith("Mur_")], Matrix.Translation(((i-3.5)*40, plan.YM, .9)))
for l in base.values():
    for o in l: bpy.data.objects.remove(o)
A.rendu("/tmp/vide.png", sol=False, perso=False, taille=(16, 16), echantillons=1)   # prepare les materiaux
l = bpy.data.lights.new("soleil", "SUN"); l.energy = 3.4; l.angle = .02; l.color = (1, .70, .44); o = bpy.data.objects.new("soleil", l); s.collection.objects.link(o)
from mathutils import Vector
o.rotation_euler = Vector((-.8, .25, .42)).to_track_quat("Z", "Y").to_euler()
w = s.world.node_tree; bg = w.nodes["Background"]; bg.inputs[1].default_value = 1.05   # ciel : orange a l'horizon, violet en haut
for m, x, y, z, cap, e in plan.P:   # halos chauds des lanternes
    if m in ("LanternePapier", "LanternePierre", "LustreLanternes", "Guirlande", "Brasero", "Comptoir"):
        p = bpy.data.lights.new("p", "POINT"); p.energy = {"Guirlande": 5000, "LustreLanternes": 5000}.get(m, 2200); p.color = (1, .55, .22); p.shadow_soft_size = .6; p.use_shadow = m == "Guirlande"
        o = bpy.data.objects.new("p", p); s.collection.objects.link(o); o.location = (x, y, z + {"Guirlande": -7, "LustreLanternes": -1, "Comptoir": 9}.get(m, 6))
g, sx, rp = w.nodes.new("ShaderNodeTexCoord"), w.nodes.new("ShaderNodeSeparateXYZ"), w.nodes.new("ShaderNodeValToRGB")
w.links.new(g.outputs["Generated"], sx.inputs[0]); w.links.new(sx.outputs[2], rp.inputs[0]); w.links.new(rp.outputs[0], bg.inputs[0])
e = rp.color_ramp.elements; e[0].position, e[0].color = 0, A._lin(A.rgb(255, 176, 120)); e[1].position, e[1].color = .7, A._lin(A.rgb(96, 62, 130))
x = e.new(.12); x.color = A._lin(A.rgb(240, 138, 130)); x = e.new(.32); x.color = A._lin(A.rgb(178, 96, 146))
s.cycles.samples = int(os.environ.get("ECH", 24)); s.cycles.max_bounces = 3; s.cycles.transparent_max_bounces = 16
try: s.cycles.use_denoising = True; s.cycles.denoiser = "OPENIMAGEDENOISE"
except Exception as ex: print("sans debruitage", ex)
s.view_layers[0].use_pass_mist = False
s.render.resolution_x, s.render.resolution_y = (int(v) for v in os.environ.get("TAILLE", "960x540").split("x"))
for v in sys.argv[1:]:
    oeil, cible, f = VUES[v]; cam = bpy.data.cameras.new(v); cam.lens = f; cam.clip_end = 5000; c = bpy.data.objects.new(v, cam); s.collection.objects.link(c)
    c.location = oeil; c.rotation_euler = (Vector(cible)-Vector(oeil)).to_track_quat("-Z", "Y").to_euler(); s.camera = c
    s.render.filepath = os.path.abspath(f"rendus/carte_{v}.png"); bpy.ops.render.render(write_still=True); print("rendu", v)
