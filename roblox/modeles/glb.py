"""Lecture et ecriture de GLB en Python pur (sans Blender) : images et sommets repris tels quels."""
import json, struct
def lire(f):
    b = open(f, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; return json.loads(b[20:20+n]), b[28+n:]
def ecrire(f, j, B):
    B = bytes(B) + b"\0"*(-len(B) % 4); j["buffers"] = [{"byteLength": len(B)}]; t = json.dumps(j, separators=(",", ":"), ensure_ascii=False).encode(); t += b" "*(-len(t) % 4)
    open(f, "wb").write(struct.pack("<4sII", b"glTF", 2, 28+len(t)+len(B)) + struct.pack("<I4s", len(t), b"JSON") + t + struct.pack("<I4s", len(B), b"BIN\0") + B)
def vue(j, B, i): v = j["bufferViews"][i]; o = v.get("byteOffset", 0); return B[o:o+v["byteLength"]]
def image_de(j, noeud):
    p = j["meshes"][noeud["mesh"]]["primitives"][0]; t = j["materials"][p["material"]]["pbrMetallicRoughness"].get("baseColorTexture"); return None if t is None else j["textures"][t["index"]]["source"]
