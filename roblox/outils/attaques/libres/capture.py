"""Capture de mouvement FBX -> matrices des os à chaque image (à lancer dans Python avec bpy).
Usage : python3 capture.py mouvement.fbx sortie.pkl      python3 capture.py --repos Base.fbx repos.pkl"""
import bpy, pickle, sys
import numpy as np
f, out = sys.argv[-2:]
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.fbx(filepath=f)
A = next(o for o in bpy.data.objects if o.type == "ARMATURE"); M = A.matrix_world
if "--repos" in sys.argv: r = {b.name: np.array(M @ b.matrix_local) for b in A.data.bones}
else:
    s, e = map(int, (A.animation_data.action if A.animation_data else bpy.data.actions[0]).frame_range); r = []
    for k in range(s, e+1):
        bpy.context.scene.frame_set(k); r.append({b.name: np.array(M @ b.matrix) for b in A.pose.bones})
pickle.dump(r, open(out, "wb"))
