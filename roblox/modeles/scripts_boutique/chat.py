from outils import *
from mathutils.bvhtree import BVHTree
from mathutils import noise
def fusion(prims, voxel, lisse, cible):
    """soude des boules et capsules en une seule forme douce."""
    bpy.ops.object.select_all(action="DESELECT")
    for o in prims: o.select_set(True)
    bpy.context.view_layer.objects.active = prims[0]; bpy.ops.object.join(); o = bpy.context.object
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    m = o.modifiers.new("r", "REMESH"); m.mode = "VOXEL"; m.voxel_size = voxel; m.use_smooth_shade = True
    m = o.modifiers.new("s", "SMOOTH"); m.factor = .5; m.iterations = lisse
    bpy.ops.object.convert(target="MESH"); o = bpy.context.object
    m = o.modifiers.new("d", "DECIMATE"); m.ratio = min(1, cible/A.triangles(o)); bpy.ops.object.convert(target="MESH"); return bpy.context.object
if __name__ == "__main__":
    neuf(5); Z = 1.42
    X = A.rgb(255, 255, 255); poil = A.CREME; roux = A.rgb(226, 122, 48); brun = A.rgb(98, 50, 66)
    TACHES = [((1.55, -.6, 7.7), 1.55, roux), ((-1.75, .2, 7.9), 1.12, brun), ((1.9, .9, 3.4), 1.35, brun), ((-1.6, 1.3, 2.9), 1.5, roux), ((.2, 2.1, 5.2), 1.3, roux), ((-1.5, -2.4, 1.0), .72, brun), ((-2.6, -.9, 5.0), .72, roux), ((.3, 1.7, 7.6), .8, brun)]
    def robe(N, c):
        w = N.math("MULTIPLY", N.math("SUBTRACT", N.bruit(1.3, 2), .5), 1.1)
        for p, r, col in TACHES:
            d = N.n("VectorMath", "Value", {0: N.pos(), 1: (p[0], p[1], p[2]+Z)}, operation="DISTANCE")
            c = N.mel(N.seuil(N.math("ADD", d, w), r, .02), col, c)
        for s in (-1, 1):    # joues roses, en pointilles d'encre douce
            d = N.n("VectorMath", "Value", {0: N.pos(), 1: (s*1.62, -1.62, 5.52+Z)}, operation="DISTANCE"); c = N.mel(N.math("MULTIPLY", N.seuil(d, .46, .05), 1.0), N.mel(.62, c, A.rgb(240, 96, 84)), c)
        # meches de poil dessinees
        l = N.math("ABSOLUTE", N.math("SUBTRACT", N.bruit(1.7, 1, (1, 1, .25)), .5)); m = N.math("MULTIPLY", N.math("SUBTRACT", 1.0, N.seuil(l, .010, .005)), N.seuil(N.bruit(.9, 1), .56, .02))
        return N.mel(N.math("MULTIPLY", m, .5), c, A.rgb(170, 92, 78))
    peau = A.matiere("robe", poil, motif=robe, trait=0, ao=1.1, bas=A.rgb(226, 150, 84), hauteur=(Z, 6), encre=A.ENCRE_CHAUDE, pinceau=.05)
    b = lambda c, r, t=(1, 1, 1): A.boule("b", c, r, peau, t, 4 if r > 1 else 3); cap = lambda pts, r: A.tube("c", pts, r, peau, 16)
    P = [b((0, .25, 2.35), 1, (2.25, 1.95, 2.3)), b((0, -.35, 2.0), 1, (1.95, 1.75, 1.8)), b((0, .1, 3.9), 1, (1.6, 1.4, 1.2)),
         b((0, -.2, 6.05), 1, (2.42, 1.95, 1.82)), b((-1.05, -.85, 5.5), 1, (1.25, 1.1, 1.0)), b((1.05, -.85, 5.5), 1, (1.25, 1.1, 1.0)), b((-.36, -2.02, 5.45), .50), b((.36, -2.02, 5.45), .50), b((0, -1.9, 5.1), .42)]
    for s in (-1, 1):
        P += [cap([(s*1.3, -.15, 7.0), (s*1.62, -.12, 7.8), (s*1.88, -.12, 8.5), (s*1.98, -.12, 8.82)], [1.0, .66, .30, .10])]
        P += [b((s*1.55, -.6, 1.05), 1, (1.05, 1.35, 1.05)), cap([(s*1.35, -1.2, .55), (s*1.42, -1.9, .52), (s*1.45, -2.45, .58)], [.55, .58, .56]), b((s*1.46, -2.5, .62), .66)]
    P += [cap([(-1.35, -.35, 3.75), (-2.25, -.75, 4.0), (-2.95, -1.05, 4.9), (-3.0, -1.25, 6.1), (-2.92, -1.5, 6.75)], [.80, .74, .62, .56, .58]), b((-2.88, -1.6, 7.0), 1, (.76, .66, .80))]
    P += [cap([(1.3, -.4, 3.75), (2.05, -.9, 3.5), (2.2, -1.75, 2.85), (1.65, -2.45, 2.5), (1.1, -2.72, 2.42)], [.76, .70, .58, .52, .52]), b((1.02, -2.78, 2.42), .58, (1.1, .8, 1))]
    corps = fusion(P, .085, 7, 6800); bv = BVHTree.FromObject(corps, bpy.context.evaluated_depsgraph_get())
    def devant(x, z, d=0.0, y0=-6):   # point de la surface vu de face
        h = bv.ray_cast(Vector((x, y0, z)), Vector((0, 1, 0))); q, n = (h[0], h[1]) if h[0] else (Vector((x, -.3, z)), Vector((0, -1, 0)))
        return q+n*d
    def autour(a, z, d=0.0):
        u = Vector((cos(a), sin(a), 0)); h = bv.ray_cast(u*6+Vector((0, 0, z)), -u); return h[0]+u*d if h[0] else u*1.5+Vector((0, 0, z))
    E = A.matiere("trait", A.ENCRE_CHAUDE, trait=0, ombrage=False, pinceau=0, ao=.02); rose = A.matiere("rose", A.rgb(244, 140, 140), A.rgb(204, 88, 104), trait=0, ao=.2, encre=A.ENCRE_CHAUDE)
    o = [corps]; T = Lot()
    def traitf(pts, r, d=.03): T.fil([devant(x, z, d) for x, z in pts], r, 6)
    def plaque(pts, mat, d=.03, nom="plaque", rangs=(.0, .5, 1.0), centre=None):   # decalque epouse la surface
        cx, cz = centre or (sum(p[0] for p in pts)/len(pts), sum(p[1] for p in pts)/len(pts)); L = Lot(); n = len(pts)
        g = [devant(cx, cz, d)]+[devant(cx+(x-cx)*q, cz+(z-cz)*q, d if q < .99 else d*.2) for q in rangs[1:] for x, z in pts]
        f = [(0, 1+(k+1) % n, 1+k) for k in range(n)]+[(1+i*n+k, 1+i*n+(k+1) % n, 1+(i+1)*n+(k+1) % n, 1+(i+1)*n+k) for i in range(len(rangs)-2) for k in range(n)]
        L.met(g, f, None, 0, [0]+[q for q in rangs[1:] for _ in pts]); return sans_contour(L.objet(nom, mat, recalc=False))
    el = lambda cx, cz, a, h, n=18, r=0: [(cx+a*cos(t)*cos(r)-h*sin(t)*sin(r), cz+a*cos(t)*sin(r)+h*sin(t)*cos(r)) for t in [-2*pi*k/n for k in range(n)]]
    # oeil droit du chat (a gauche) : clin d'oeil ; l'autre grand ouvert, iris dore
    arc = [(-1.02+.62*cos(pi*(1-i/10)), 6.12+.42*sin(pi*i/10)) for i in range(11)]; traitf(arc, [.05, .085, .11, .12, .125, .125, .125, .12, .11, .085, .05], .02)
    for i, (dx, dz) in enumerate(((-.26, -.02), (-.24, .14))): traitf([(-1.62, 6.2+i*.12), (-1.62+dx, 6.2+i*.12+dz)], [.07, .02])
    o.append(plaque(el(1.0, 6.22, .62, .60), E, .05, "oeil")); o.append(plaque(el(1.0, 6.20, .53, .52), M("or_"), .085, "iris")); o.append(plaque(el(1.0, 6.2, .20, .44), E, .11, "pupille"))
    o.append(plaque(el(.80, 6.42, .15, .17, 12), M("creme"), .135, "eclat")); o.append(plaque(el(1.22, 5.98, .07, .08, 8), M("creme"), .135, "eclat"))
    traitf([(1.0+.68*cos(t), 6.24+.62*sin(t)) for t in [pi*.98-pi*.93*i/9 for i in range(10)]], [.05, .08, .1, .115, .12, .12, .12, .115, .1, .06], .03)
    for i in range(2): traitf([(1.60, 6.42+i*.14), (1.86, 6.52+i*.2)], [.07, .02])
    for s in (-1, 1): o.append(plaque(el(s*.80, 7.05, .30, .15, 12, s*.35), E, .05, "sourcil"))
    # museau
    nz = [(-.24, 5.80), (.0, 5.84), (.24, 5.80), (.16, 5.66), (0, 5.56), (-.16, 5.66)]; o.append(A.boule("nez", devant(0, 5.72, .02), .2, M("rouge"), (1.25, .7, .85), 2))
    for s in (-1, 1): traitf([(0, 5.55), (s*.03, 5.38), (s*.16, 5.22), (s*.36, 5.17), (s*.56, 5.24), (s*.70, 5.42), (s*.74, 5.52)], [.05, .055, .06, .06, .055, .045, .03])
    bo = [(-.30, 5.16), (0, 5.24), (.30, 5.16), (.27, 4.98), (.12, 4.84), (-.12, 4.84), (-.27, 4.98)]; o.append(plaque(bo, A.matiere("bouche", A.rgb(132, 26, 44), trait=0, ombrage=False, ao=.02), .05, "bouche")); o.append(plaque(el(0, 4.93, .16, .09, 10), rose, .08, "langue")); traitf([bo[i] for i in (0, 6, 5, 4, 3, 2)], .035, .05)
    for s in (-1, 1):
        for i, (dz, dl) in enumerate(((.34, .0), (.02, .25), (-.32, .05))):
            q = devant(s*1.02, 5.52+i*-.13, 0); T.fil([q, q+Vector((s*.9, -.42, dz*.45)), q+Vector((s*(1.75+dl), -.25, dz*1.0-.05)), q+Vector((s*(2.35+dl), .1, dz*1.35-.22))], [.045, .04, .03, .012], 5)
        for dx, dz in ((.55, 5.52), (.72, 5.66), (.42, 5.36)): T.fil([devant(s*dx, dz, -.02), devant(s*dx, dz, .035)], [.045, .03], 6)
        # oreille : creux rose + touffe
        o.append(plaque([(s*x, z) for x, z in ((1.12, 7.52), (1.42, 7.98), (1.74, 8.42), (1.90, 8.55), (1.94, 8.3), (1.92, 7.9), (1.86, 7.42), (1.5, 7.36))][::1 if s > 0 else -1][::1], rose, .03, "oreille"))
        # doigts des pattes arriere
        for d in (-.22, .0, .22): T.fil([Vector((s*1.46+d*1.05, -3.0+abs(d)*.55, .95)), Vector((s*1.46+d*1.15, -3.18+abs(d)*.5, .68)), Vector((s*1.46+d*1.1, -3.15+abs(d)*.5, .42))], [.03, .045, .03], 5)
    # patte levee : coussinets et doigts
    def coussin(x, z, a, h): o.append(plaque(el(x, z, a, h, 14), rose, .06, "coussinet", (.0, .75, 1.0)))
    coussin(-2.88, 6.78, .34, .26)
    for dx, dz in ((-.45, 7.12), (-.17, 7.34), (.15, 7.35), (.44, 7.14)): coussin(-2.88+dx, dz, .125, .16)
    for dx in (-.3, -.01, .3): T.fil([devant(-2.88+dx, 7.42-abs(dx)*.25, .015), devant(-2.88+dx*1.02, 7.60-abs(dx)*.3, .015), Vector((-2.88+dx*.95, -1.62, 7.83-abs(dx)*.35))], [.02, .04, .03], 5)
    for dz in (-.2, .02, .24): T.fil([Vector((.56, -3.12, 2.42+dz)), Vector((.72, -3.30, 2.42+dz)), Vector((.98, -3.33, 2.43+dz*.95))], [.03, .045, .02], 5)
    o.append(sans_contour(T.objet("trait", E)))
    # collier : grosse torsade rouge, grelot, noeud ; bavoir festonne
    zc = lambda a: 4.42+.16*sin(a); n = 56; q = [autour(2*pi*i/n, zc(2*pi*i/n), .13) for i in range(n+1)]
    for i in range(n+1):
        a = 2*pi*i/n; r = sum(Vector((q[(i+j) % n].x, q[(i+j) % n].y)).length for j in range(-5, 6))/11; q[i] = Vector((r*cos(a), r*sin(a), zc(a)))
    o += corde("collier", q, .23, M("rouge"), pas=1.5, brins=2, cotes=6)
    def torse(x, z, d):
        y = 0
        for (cy, cz), (a, b_, c_) in (((.25, 2.35), (2.25, 1.95, 2.3)), ((-.35, 2.0), (1.95, 1.75, 1.8)), ((.1, 3.9), (1.6, 1.4, 1.2))):
            k = 1-(x/a)**2-((z-cz)/c_)**2
            if k > 0: y = min(y, cy-b_*k**.5)
        return Vector((x, y-d-.06, z))
    bv2 = []; m = 13
    for i in range(6):
        t = i/5; bv2.append([torse((-1+2*j/(m-1))*(1.22-.10*t**2), 4.16-1.75*t-(.16*abs(sin(j/(m-1)*pi*4)) if i == 5 else 0)*1.0+.16*((-1+2*j/(m-1))**2)*(1.7*t), .07+.03*t) for j in range(m)])
    B = Lot(); B.grille(bv2, envers=False); bav = B.objet("bavoir", M("violet"), recalc=False); m2 = bav.modifiers.new("s", "SOLIDIFY"); m2.thickness = .05; m2.offset = 1; o.append(bav)
    G = Lot(); G.fil([p+Vector((0, -.05, 0)) for p in [bv2[i][0] for i in range(6)]+bv2[5]+[bv2[i][-1] for i in range(5, -1, -1)]], .055, 5); o.append(G.objet("galon", M("or_")))
    c = Vector((0, -2.28, 4.02)); c.y = devant(0, 4.0).y-.42; g = Lot(); g.tour([(.05, -.52), (.30, -.44), (.48, -.22), (.54, -.03), (.58, -.03), (.58, .05), (.54, .05), (.47, .26), (.28, .46), (.10, .52), (.10, .62)], 16, T3(c)); o.append(g.objet("grelot", M("or_")))
    k = Lot(); k.fil([c+Vector((.0, -.55, -.16)), c+Vector((0, -.42, -.36)), c+Vector((0, -.2, -.49))], .05, 5); k.fil([c+Vector((-.2, -.5, -.16)), c+Vector((.2, -.5, -.16))], .05, 5); o.append(sans_contour(k.objet("fente", E)))
    # grande piece tenue contre le ventre
    o += pose(grand_koban(3.7, "千万両", n=36), T3(-.15, -2.78, 1.95) @ R3(-7, -9, -4))
    # queues jumelles baguees
    def bague(N, c):
        g = attribut(N, "rang"); w = N.math("MULTIPLY", N.math("SUBTRACT", N.bruit(2, 1), .5), .06); g = N.math("ADD", g, w)
        for a, b, col in ((.22, .32, roux), (.44, .54, brun), (.64, .72, roux), (.80, 1.2, brun)): c = N.mel(N.math("MULTIPLY", N.seuil(g, a, .006), N.math("SUBTRACT", 1.0, N.seuil(g, b, .006))), c, col)
        return c
    mq = A.matiere("queue", poil, motif=bague, trait=0, ao=.8, encre=A.ENCRE_CHAUDE)
    for s in (-1, 1):
        ctl = [(s*.5, 1.6, .7), (s*1.4, 2.35, .65), (s*2.6, 2.4, 1.3), (s*3.35, 2.0, 2.6), (s*3.0, 1.7, 3.9), (s*2.75, 1.6, 4.9), (s*3.25, 1.5, 5.75), (s*3.95, 1.45, 5.75), (s*4.0, 1.45, 5.2)]
        if s < 0: ctl = [(x*(1 if i < 4 else 1.06), y, z*(1.0 if i < 4 else .9)) for i, (x, y, z) in enumerate(ctl)]
        cv = A.tube("q", ctl, .1, mq, 8); bpy.data.objects.remove(cv)
        P3 = [Vector(p) for p in ctl]; pts = []      # Catmull-Rom
        for i in range(len(P3)-1):
            p0, p1, p2, p3 = P3[max(0, i-1)], P3[i], P3[i+1], P3[min(len(P3)-1, i+2)]
            for j in range(5): t = j/5; pts.append(.5*((2*p1)+(p2-p0)*t+(2*p0-5*p1+4*p2-p3)*t*t+(3*p1-p0-3*p2+p3)*t**3))
        pts.append(P3[-1]); N_ = len(pts); r = [.36+.16*sin(pi*min(1, i/N_*1.15)) if i < N_-4 else .40*(1-((i-N_+5)/4.6)**2)**.5 for i in range(N_)]
        o.append(tuyau("queue", pts, r, mq, 12, attr=[i/(N_-1) for i in range(N_)]))
        j = int(N_*.60); d = (pts[j+1]-pts[j]).normalized(); an = Lot(); an.tour([(r[j]+.0, -.12), (r[j]+.13, -.09), (r[j]+.13, .09), (r[j], .12)], 14, T3(pts[j]) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()); o.append(an.objet("anneau", M("or_")))
    # fleur de cerisier a l'oreille
    F = Lot(); F2 = Lot(); fc = devant(-1.35, 7.35, .12); nr = Vector((-.25, -1, .35)).normalized(); Q = T3(fc) @ nr.to_track_quat("Z", "Y").to_matrix().to_4x4()
    for i in range(5):
        a = i*72; pt = [(0, .05, .05), (-.22, .30, .12), (-.27, .52, .16), (-.12, .70, .13), (0, .60, .12), (.12, .70, .13), (.27, .52, .16), (.22, .30, .12)]
        F.met(pt+[(0, .4, .02)], [(8, k, (k+1) % 8)[::-1] for k in range(8)], Q @ R3(z=a))
    F2.tour([(.16, .05), (.16, .15), (.08, .22)], 8, Q)
    for i in range(5): F2.fil([(0, .1, .12), (0, .3, .22)], [.02, .035], 4, M=Q @ R3(z=36+i*72))
    fl = A.matiere("fleur", A.FLEUR_CLAIRE, A.FLEUR, trait=.02, encre=A.rgb(150, 50, 110), ombrage=False); x = F.objet("fleur", fl, recalc=True); x.modifiers.new("s", "SOLIDIFY").thickness = .05; o += [x, F2.objet("coeur", M("or_"))]
    pose(o, T3(0, .55, Z))
    # coussin et estrade
    def carre(a, p=5): return (abs(cos(a))**p+abs(sin(a))**p)**(-1/p)
    n = 48; pf = [(2.7, 0), (3.25, .10), (3.52, .40), (3.25, .72), (2.7, .88), (1.8, .84), (.8, .74)]
    def cou(a, r, z): cn = max(0, carre(a)-1)/.32; return r*(carre(a)*(1-.05*sin(2*a)**2))*(1+.03*cn), z+(.10*cn if r > 2 else 0)+.03*cos(8*a)*(r > 3)
    o.append(tour("coussin", pf, M("violet"), n, (0, 0, .82), forme=cou)); W = Lot(); W.fil([(*[(3.55*carre(a)*(1-.05*sin(2*a)**2)*(1+.03*max(0, carre(a)-1)/.32))*u for u in (cos(a), sin(a))], 1.23+.10*max(0, carre(a)-1)/.32+.03*cos(8*a)) for a in [2*pi*i/n for i in range(n+1)]], .085, 5)
    for i in range(4): a = pi/4+i*pi/2; ra = 3.55*carre(a)*.97; W.tour([(.10, -.78), (.26, -.72), (.20, -.35), (.12, -.2), (.2, -.1), (.2, .06), (.08, .14)], 8, T3(ra*cos(a), ra*sin(a), 1.25))
    o.append(W.objet("ganse", M("or_")))
    def est(a, r, z): return r*carre(a, 9), z
    o.append(tour("estrade", [(4.05, 0), (4.05, .22), (3.72, .34), (3.72, .62), (3.95, .70), (3.95, .84), (3.7, .86)], M("laque"), n, forme=est)); W = Lot()
    for z, r in ((.16, 4.08), (.77, 3.98)): W.fil([(r*carre(a, 9)*cos(a), r*carre(a, 9)*sin(a), z) for a in [2*pi*i/n for i in range(n+1)]], .05, 4)
    for i in range(4):
        for d in (-2.4, -.8, .8, 2.4): W.tour([(.15, 0), (.15, .07), (.08, .1)], 6, R3(z=90*i) @ T3(d, -3.73, .48) @ R3(x=90))
    o.append(W.objet("filets", M("or_")))
    from pieces import ronde, koban
    R = random.Random(3); C = Lot()
    for x, y, m in ((-3.2, -4.5, 4), (3.1, -4.55, 6), (3.9, -4.2, 3), (-2.45, -4.75, 2), (2.45, -4.95, 1)):
        for j in range(m): ronde(C, .42, .15, T3(x+R.gauss(0, .03), y+R.gauss(0, .03), .075+.15*j) @ R3(z=R.uniform(0, 90)), R.random()*.6, 12)
    koban(C, .55, .12, T3(-3.75, -4.35, .42) @ R3(-68, 0, -20), 0, 14, True); o.append(C.objet("pieces", M("or_")))
    fini("ChatFortune", o, {"": dict(cible=(0, -.5, 4.7), distance=26, azimut=14, hauteur=8, perso=(-6.5, 0, 0)), "_visage": dict(cible=(-.2, -.5, 7.2), distance=13, azimut=8, hauteur=3, perso=False), "_dos": dict(cible=(0, 0, 4.7), distance=26, azimut=-150, hauteur=14, perso=False)}, contour=.055, lisse=50, echelle=.92)
