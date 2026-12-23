from commun import *
A.vider(); R = random.Random(9)
G, GC, GF, GX = rgb(255, 92, 150), rgb(255, 160, 184), rgb(206, 36, 116), rgb(255, 214, 200); BRI = rgb(255, 246, 234)
BOSSES = [(-6.3, 8.4, 2.9, 2.5), (-1.9, 9.2, 2.6, 2.2), (2.5, 8.6, 2.6, 2.5), (6.6, 8.9, 2.5, 2.3), (-6.6, 3.7, 2.6, 2.5), (-2.3, 4.5, 2.8, 2.6), (2.5, 3.9, 2.6, 2.3), (6.7, 4.2, 2.5, 2.5)]
T = Toile(-9.3, 9.3, 0, 13)
def reflet(t, x, z, r, rz, c=BRI, ep=.34):
    """Reflet manga : grand croissant en haut a gauche + goutte."""
    a = [math.radians(d) for d in range(98, 178, 6)]; n = len(a); e = [ep*math.sin(math.pi*(i+.35)/(n-.3))**.6 for i in range(n)]
    t.poly([(x+r*math.cos(q), z+rz*math.sin(q)) for q in a]+[(x+(r-w)*math.cos(q), z+(rz-w)*math.sin(q)) for q, w in reversed(list(zip(a, e)))], c)
    q = math.radians(186); t.rond(x+(r-ep*.5)*math.cos(q), z+(rz-ep*.5)*math.sin(q), ep*.42, c)
def bulle(t, x, z, r):
    t.rond(x, z, r, GC, bord=GF, l=max(.05, r*.14)); t.rond(x+r*.12, z-r*.14, r*.68, G); t.rond(x-r*.36, z+r*.38, r*.24, BRI)
def melange(a, b, k): return tuple(x+(y-x)*k for x, y in zip(a, b))
def agrume(t, x, z, r, c, rot):
    """Rondelle d'agrume prise dans la gelee : couleurs fondues dans le rose."""
    t.rond(x, z, r, melange(c, G, .30), rz=r*.94); t.rond(x, z, r*.86, melange(rgb(255, 236, 190), G, .30), rz=r*.8)
    for i in range(8):
        a = [math.radians(rot+i*45+d) for d in (5, 14, 23, 32, 40)]; t.poly([(x+r*.12*math.cos(a[2]), z+r*.12*math.sin(a[2]))]+[(x+r*.77*math.cos(q), z+r*.72*math.sin(q)) for q in a], melange(c, G, .34))
for x, z, r, c, k in ((-5.0, 6.6, 1.5, A.OR, 0), (4.5, 5.9, 1.65, rgb(255, 140, 40), 12), (.2, 3.4, 1.35, A.OR, 30), (.4, 9.6, 1.2, rgb(255, 140, 40), 20), (-7.5, 2.3, 1.05, rgb(255, 140, 40), 5), (7.6, 9.4, 1.0, A.OR, 9)): agrume(T, x, z, r, c, k)
for i in range(40):
    x, z = R.uniform(-8.2, 8.2), 1.2+9.6*R.random()**1.2; r = R.choice((.12, .16, .2, .28, .38, .5)); bulle(T, x, z, r)
for x, z, r, rz in BOSSES: reflet(T, x, z*11.5/12.1, r*.78, rz*.8, ep=.62)
for i in range(9): x = -8+i*2+R.uniform(-.4, .4); T.ligne([(x, .55+R.uniform(-.1, .1)), (x+R.uniform(.4, 1.0), .5)], GX, .16, .08)
def chair(t):
    def f(N, c):
        z = N.axes()[2]; ny = N.n("SeparateXYZ", 1, {0: N.n("NewGeometry", "Normal")}); q = N.math("ADD", N.math("ABSOLUTE", ny), N.math("MULTIPLY", N.math("SUBTRACT", N.bruit(.7, 1), .5), .22))
        c = N.mel(N.math("SUBTRACT", 1, N.seuil(q, .72, .03)), c, GC)               # bords translucides : liseré clair
        c = N.mel(N.math("SUBTRACT", 1, N.seuil(q, .40, .03)), c, GX)
        return t.sur(N, c) if t else c
    return f
gel = M("gel", G, motif=chair(T), trait=0, ao=1.1, pinceau=.12, usure=0, sol=False, bas=rgb(255, 128, 120), haut=rgb(236, 56, 150), hauteur=(0, 14), ombre=rgb(206, 40, 122))
C = Toile(-4, 2, 10, 14); C.rond(-2.45, 12.35, .2, BRI, .13); C.rond(-2.68, 12.07, .07, BRI)
cerise = M("cerise", rgb(200, 24, 40), trait=0, ao=.6, usure=0, sol=False, pinceau=0, motif=lambda N, c: C.sur(N, c)); tige = M("tige", rgb(92, 108, 48), trait=.03, ao=.3, sol=False); creme = M("creme", rgb(255, 232, 206), trait=.04, ao=.5, usure=0, sol=False)
def fondre(objs, voxel, tris, lis=6, nom="gelee"):
    """Fusionne des volumes en une seule masse molle et lisse."""
    for o in objs: appliquer(o)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]; bpy.ops.object.join(); o = bpy.context.object; o.name = nom
    m = o.modifiers.new("r", "REMESH"); m.mode = "VOXEL"; m.voxel_size = voxel; m = o.modifiers.new("s", "SMOOTH"); m.factor = .6; m.iterations = lis; appliquer(o)
    if tris: m = o.modifiers.new("d", "DECIMATE"); m.ratio = min(1, tris/A.triangles(o)); appliquer(o)
    return lisser(o, 180)
def mur():
    p = [A.boite("c", (0, 0, 5.4), (17.0, 2.5, 10.4), gel, biseau=1.0)]
    for x, z, r, rz in BOSSES: p.append(A.boule("b", (x, 0, z), 1, gel, (r*1.08, 1.62, rz*1.08)))
    for x, h, r in ((-6.6, 12.0, 2.0), (-2.2, 12.3, 1.9), (2.3, 12.0, 2.0), (6.6, 12.2, 1.9)): p.append(A.boule("t", (x, 0, h-1.9), 1, gel, (r*1.1, 1.3, 1.95)))
    for i, x in enumerate((-7.3, -4.4, -1.5, 1.4, 4.3, 7.2)): p.append(A.boule("p", (x, 0, .8), 1, gel, (2.0, 1.95, 1.0+.15*(i % 2))))
    o = fondre(p, .47, None, 3)
    vs = o.data.vertices; lo, a, b = min(v.co.z for v in vs), min(v.co.x for v in vs), max(v.co.x for v in vs); h = max(v.co.z for v in vs)
    for v in vs: z = v.co.z; v.co.x = ((v.co.x-a)/(b-a)*18-9)*(1-.022*(1+math.sin(z*1.15+.4))*.5)+.09*math.sin(z*.8)*(1-abs(v.co.x)/9); v.co.z = max(0, (z-lo-.12)/(h-lo-.12))*11.5
    o.data.update(); r = [o]
    # bulles en relief et gouttes au pied
    for x, z, s in ((-4.2, 6.3, .42), (.35, 6.9, .5), (4.6, 6.2, .36), (7.7, 6.5, .4), (-.1, 2.0, .36), (4.7, 1.9, .42), (-7.6, 6.1, .34)): 
        ok, pt, nn, _ = o.ray_cast((x, -5, z), (0, 1, 0)); r.append(lisser(A.boule("bu", pt+Vector((0, s*.12, 0)), s, bul, (1, .75, 1), 2), 180))
    for x, y, s in ((-5.2, -2.0, .3), (3.3, -2.05, .36), (6.3, -1.95, .22)): r.append(lisser(deformer(A.boule("go", (x, y, 0), s, gel, (1.3, .8, .9), 2), lambda v: (v.x, v.y, max(0, v.z))), 180))
    # cerise posee sur une noisette de creme
    zc = o.ray_cast((-2.2, 0, 20), (0, 0, -1))[1].z+.05; cx = -2.2
    r += [lisser(A.boule("cr", (cx, 0, zc-.05), 1, creme, (1.15, .85, .42), 3), 60), lisser(A.boule("ce", (cx, 0, zc+.6), .62, cerise, (1.05, 1, .95), 3), 180), A.tube("tg", [(cx, 0, zc+1.1), (cx+.15, 0, zc+1.3), (cx+.6, 0, zc+1.4), (cx+1.1, 0, zc+1.3)], [.07, .06, .06, .1], tige, cotes=6)]
    return r
B2 = Toile(-9.3, 9.3, 0, 13)
for x, z, s in ((-4.2, 6.3, .42), (.35, 6.9, .5), (4.6, 6.2, .36), (7.7, 6.5, .4), (-.1, 2.0, .36), (4.7, 1.9, .42), (-7.6, 6.1, .34)): B2.rond(x-s*.35, z+s*.38, s*.24, BRI); B2.rond(x+s*.12, z-s*.5, s*.4, GX, s*.14)
bul = M("bul", GC, motif=lambda N, c: B2.sur(N, c, dos=False), trait=.05, encre=GF, ao=.3, pinceau=0, usure=0, sol=False)
# --- debris
def dg(nom, refl, bul_=()):
    t = Toile(-2.2, 2.2, -2.2, 2.2)
    for b in bul_: bulle(t, *b)
    for r in refl: reflet(t, *r)
    return M(nom, G, motif=chair(t), ombrage=False, trait=0, pinceau=.08, ao=.3, usure=0, ombre=rgb(240, 70, 134))
def blob(sph, mat, tris=230, v=.13, base=None):
    o = fondre([A.boule("b", c, 1, mat, t if isinstance(t, tuple) else (t,)*3, 2) for c, t in sph], v, tris, 4, "blob"); return [deformer(o, base) if base else o]
D = [lambda: blob([((0, 0, 0), (1.15, .95, .9)), ((.75, .1, .45), .6), ((-.8, -.1, -.35), .6)], dg("g1", [(-.1, .05, .85, .7, BRI, .26)], [(.5, -.25, .2), (-.3, -.4, .13), (.95, .4, .14)])),
     lambda: blob([((0, 0, -.45), .82), ((.05, 0, .25), .52), ((.2, 0, .8), .34), ((.42, 0, 1.2), .2), ((.6, 0, 1.5), .13)], dg("g2", [(0, -.45, .62, .62, BRI, .22)], [(.3, -.7, .15)]), v=.1),
     lambda: blob([((0, 0, -.35), (1.5, 1.05, .34)), ((-.5, 0, 0), .55), ((1.05, .3, .1), .42), ((.35, -.4, .05), .36), ((-1.2, .3, -.1), .36), ((1.35, .35, .55), .22)], dg("g3", [(-.5, .05, .45, .42, BRI, .17), (1.05, .15, .32, .3, BRI, .12)], [(.3, -.3, .13)])),
     lambda: [bruiter(lisser(appliquer(A.boite("cube", (0, 0, 0), (1.9, 1.5, 1.6), dg("g4", [(0, 0, .82, .66, BRI, .24)], [(.45, -.3, .22), (-.2, -.45, .12), (.5, .4, .12)]), rot=(4, 12, 0), biseau=.42)), 180), .18, .8, 3)],
     lambda: blob([((-1.0, 0, .1), .62), ((-.35, 0, -.15), .4), ((.2, 0, -.2), .3), ((.75, 0, -.05), .44), ((1.25, .1, .2), .34)], dg("g5", [(-1.0, .1, .45, .45, BRI, .17), (.8, -.02, .3, .3, BRI, .12)], [(-.85, -.2, .12)]), v=.1)]
terminer("gelee", mur, D, contour=.12, lisse=180)
