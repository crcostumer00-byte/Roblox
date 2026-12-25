// glb -> json : noeuds, pose de repos (matrices inverses du squelette) et clips décompressés
import fs from "fs"; import { MeshoptDecoder as M } from "meshoptimizer";
await M.ready;
const [,, f, out, ...noms] = process.argv; const b = fs.readFileSync(f); const n = b.readUInt32LE(12); const j = JSON.parse(b.subarray(20, 20+n)); const bin = b.subarray(20+n+8);
const cache = {};
function vue(i) { if (cache[i]) return cache[i]; const v = j.bufferViews[i], x = v.extensions?.EXT_meshopt_compression;
  if (x) { const t = new Uint8Array(x.count*x.byteStride); M.decodeGltfBuffer(t, x.count, x.byteStride, bin.subarray(x.byteOffset||0, (x.byteOffset||0)+x.byteLength), x.mode, x.filter); return cache[i] = [t, x.byteStride]; }
  const o = v.byteOffset||0; return cache[i] = [new Uint8Array(bin.subarray(o, o+v.byteLength)), v.byteStride]; }
const TC = {SCALAR:1,VEC2:2,VEC3:3,VEC4:4,MAT4:16}, T = {5120:[1,"getInt8",127],5121:[1,"getUint8",255],5122:[2,"getInt16",32767],5123:[2,"getUint16",65535],5126:[4,"getFloat32",1]};
function acc(i) { const a = j.accessors[i], [d, s0] = vue(a.bufferView), c = TC[a.type], [o, g, m] = T[a.componentType], s = s0||c*o, w = new DataView(d.buffer, d.byteOffset, d.byteLength), r = [];
  for (let k = 0; k < a.count; k++) for (let q = 0; q < c; q++) { let x = w[g]((a.byteOffset||0)+k*s+q*o, true); if (a.normalized) x = Math.max(x/m, -1); r.push(+x.toFixed(6)); } return r; }
const r = { noeuds: j.nodes.map(x => ({ nom: x.name, enfants: x.children||[], t: x.translation||[0,0,0], r: x.rotation||[0,0,0,1], s: x.scale||[1,1,1], m: x.matrix })), peaux: (j.skins||[]).map(s => ({ os: s.joints, ibm: acc(s.inverseBindMatrices) })), clips: {} };
for (const a of j.animations) { const c = a.name.split("|").pop(); if (noms.length && !noms.includes(c)) continue; r.clips[c] = a.channels.map(h => ({ noeud: h.target.node, quoi: h.target.path, t: acc(a.samplers[h.sampler].input), v: acc(a.samplers[h.sampler].output) })); }
fs.writeFileSync(out, JSON.stringify(r));
