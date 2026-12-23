from commun import *
A.vider(); R = random.Random(21)
K1, K2, K3 = rgb(214, 156, 94), rgb(196, 136, 78), rgb(228, 176, 114); FONCE = rgb(128, 76, 50); CLAIR = rgb(244, 204, 146); ENC = rgb(74, 34, 46); SCOTCH = rgb(250, 212, 140)
ROUGE = A.LAQUE
# x0, z0, x1, z1, y, profondeur, rotation, teinte, scotch
CAISSES = [(-9, 0, -2.5, 4.7, -.05, 1.15, 0, K2, "v"), (-2.5, 0, 3.1, 3.55, .05, 1.0, 0, K1, "h"), (3.1, 0, 9, 4.6, -.08, 1.2, 0, K3, "v"), (-2.55, 3.55, 3.0, 4.65, -.1, 1.15, .4, K3, "2"),
    (-8.9, 4.7, -3.5, 8.5, .08, .95, -.8, K3, "h"), (-3.45, 4.65, 4.1, 9.0, -.1, 1.2, .5, K1, "v"), (4.2, 4.6, 8.85, 8.0, .05, 1.0, -1.2, K2, "v"),
    (-8.6, 8.5, -3.9, 11.9, -.05, 1.1, 1.6, K1, "v"), (4.35, 7.95, 9.0, 11.8, -.05, 1.1, 1.2, K1, "h")]
T = Toile(-9.3, 9.3, 0, 13.2)
def fleches(t, x, z, h, c, l=None):
    l = l or h*.42
    for s in (-1, 1): cx = x+s*l*.75; t.poly([(cx-l*.2, z), (cx+l*.2, z), (cx+l*.2, z+h*.52), (cx+l*.55, z+h*.52), (cx, z+h), (cx-l*.55, z+h*.52), (cx-l*.2, z+h*.52)], c)
    t.poly([(x-l*1.5, z-h*.2), (x+l*1.5, z-h*.2), (x+l*1.5, z-h*.09), (x-l*1.5, z-h*.09)], c)
def verre_(t, x, z, h, c):
    t.poly([(x-h*.27, z+h), (x+h*.27, z+h), (x+h*.2, z+h*.55), (x+h*.05, z+h*.42), (x+h*.05, z+h*.1), (x+h*.22, z+h*.08), (x+h*.22, z), (x-h*.22, z), (x-h*.22, z+h*.08), (x-h*.05, z+h*.1), (x-h*.05, z+h*.42), (x-h*.2, z+h*.55)], c)
    t.ligne([(x+h*.02, z+h), (x-h*.06, z+h*.84), (x+h*.06, z+h*.74), (x-h*.02, z+h*.6)], CLAIR, h*.05)
def parapluie(t, x, z, h, c):
    r = h*.5; t.poly([(x+r*math.cos(math.pi*i/12), z+h*.45+r*.95*math.sin(math.pi*i/12)) for i in range(13)]+[(x-r+r*2*(i+.5)/8, z+h*(.45+(.07 if i % 2 == 0 else 0))) for i in range(8)], c)
    t.ligne([(x, z+h*.5), (x, z+h*.1), (x+h*.05, z), (x+h*.14, z), (x+h*.18, z+h*.1)], c, h*.06)
fleches(T, -7.4, 1.05, 2.1, ENC); T.texte(-4.1, 2.0, "取扱", 1.25, ENC, 0, .07); T.texte(-4.1, .85, "注意", 1.0, ROUGE, 0, .07)
verre_(T, -1.4, .6, 1.0, ENC); parapluie(T, 1.9, .55, 1.1, ENC); T.rond(.25, 1.05, .52, None, bord=ROUGE, l=.1); T.texte(.25, 1.05, "拳", .68, ROUGE, 8, .06)
fleches(T, 7.6, 1.0, 1.9, ROUGE); parapluie(T, 4.4, 1.0, 1.7, ENC)
T.texte(-6.2, 7.55, "ワレモノ", .95, ROUGE, -1, .08); fleches(T, -5.0, 5.35, 1.0, ENC); verre_(T, -7.3, 5.15, 1.1, ENC)
fleches(T, -1.9, 5.7, 2.3, ENC); T.texte(2.45, 7.1, "天地", 1.35, ENC, 1, .07); T.texte(2.45, 5.6, "無用", 1.35, ENC, 1, .07)
T.texte(5.35, 6.2, "本", 1.3, ENC, -4, .06); verre_(T, 7.7, 5.4, 1.5, ENC); T.texte(-7.55, 9.7, "夏", 1.1, ENC, 3, .06); fleches(T, -5.1, 9.3, 1.35, ROUGE)
fleches(T, 7.55, 8.7, 1.45, ENC); T.texte(5.45, 9.3, "大", 1.3, ROUGE, 2, .07)
# dechirures : la couche du dessus est arrachee, on voit les cannelures
def arrache(t, x, z, l, h, r):
    pts = [(x+l/2*math.cos(a)*q, z+h/2*math.sin(a)*q) for a, q in ((i*math.pi/7, r.uniform(.68, 1.1)) for i in range(14))]
    m = Toile(*t.b); m.poly(pts, CLAIR)
    for i in range(int(l*1.3/.17)): xx = x-l*.65+i*.17; m.ligne([(xx, z-h), (xx, z+h)], rgb(190, 128, 76), .065)
    masque = Toile(*t.b); masque.poly(pts, (1, 1, 1)); v = Image.new("RGBA", t.im.size, (0, 0, 0, 0)); t.im.paste(Image.composite(m.im, v, masque.im.getchannel("A")), (0, 0), masque.im.getchannel("A")); t.d = ImageDraw.Draw(t.im); t.ligne(pts+[pts[0]], FONCE, .07)
arrache(T, -3.6, 4.0, 1.7, 1.0, R); arrache(T, 6.0, 3.7, 1.7, .9, R); arrache(T, -2.7, 8.55, 1.1, .8, R); arrache(T, 8.4, 11.0, 1.1, 1.1, R); arrache(T, -8.3, 5.4, .9, 1.2, R)
def kraft(N, c):   # fines cannelures verticales + fibres
    x = N.axes()[0]; f = N.math("ABSOLUTE", N.math("SUBTRACT", N.math("FRACT", N.math("MULTIPLY", x, 2.1)), .5)); l = N.math("MULTIPLY", N.math("SUBTRACT", 1, N.seuil(f, .07, .03)), N.seuil(N.bruit(.6, 2), .5, .05))
    return N.mel(N.math("MULTIPLY", l, .35), c, FONCE)
mats = {k: M("k%d" % i, k, motif=lambda N, c: T.sur(N, kraft(N, c), dos=False), trait=.05, ao=.9, usure=.6, pinceau=.09) for i, k in enumerate((K1, K2, K3))}
rabat = M("rabat", K3, motif=kraft, trait=.05, ao=.7, usure=.6); dedans = M("dedans", rgb(110, 62, 48), trait=.03, pinceau=0, ao=.5, sol=False)
def ruban_motif(N, c):
    v = N.seuil(N.bruit(1.1, 1, (1, 1, 1)), .55, .02); return N.mel(N.math("MULTIPLY", v, .5), c, rgb(255, 232, 180))
scotch = M("scotch", SCOTCH, motif=ruban_motif, trait=.035, ao=.25, pinceau=0, usure=0, sol=False)
F = Toile(-9.3, 9.3, 0, 13.2)
for i in range(9): F.texte(-8.1+i*1.75, 2.32, "割物", .36, A.CREME, 0, .05)
for z in range(6): F.texte(.52, 5.2+z*.75, "注", .42, A.CREME, 0, .05)
scotchr = M("scotchr", ROUGE, motif=lambda N, c: F.sur(N, c, dos=False), trait=.035, ao=.25, pinceau=0, usure=.3, sol=False)
rouge = M("rouge", ROUGE, trait=.05, ao=.4, usure=.3, sol=False); D = Toile(.6, 4.8, 9, 13.2); DX, DZ = 2.65, 11.55
D.rond(DX, DZ+.1, .72, A.CREME, .56, bord=ENC, l=.07)
for s in (-1, 1): D.rond(DX+s*.3, DZ+.16, .15, ENC); D.rond(DX+s*.27, DZ+.21, .05, A.CREME); D.ligne([(DX+s*.12, DZ+.4), (DX+s*.36, DZ+.52), (DX+s*.58, DZ+.38)], ENC, .13)
D.ligne([(DX-.2, DZ-.2), (DX, DZ-.27), (DX+.2, DZ-.2)], ENC, .07); D.ligne([(DX-.7, DZ-.55), (DX-.4, DZ-.75), (DX, DZ-.8), (DX+.4, DZ-.75), (DX+.7, DZ-.55)], A.OR, .1)
daruma = M("daruma", ROUGE, motif=lambda N, c: D.sur(N, c, dos=False), trait=0, ao=.5, usure=0, sol=False)
def tourne(o, c, a):
    appliquer(o); m = Matrix.Translation(c) @ Matrix.Rotation(math.radians(a), 4, 'Y') @ Matrix.Translation(-Vector(c)); o.data.transform(m); return o
def caisse(i, x0, z0, x1, z1, y, pr, rot, t, sc):
    c = Vector(((x0+x1)/2, y, (z0+z1)/2)); l, h = x1-x0-.06, z1-z0-.04; g = []
    o = A.boite("caisse", c, (l, pr, h), mats[t], biseau=0); appliquer(o); b = bmesh.new(); b.from_mesh(o.data)
    bmesh.ops.subdivide_edges(b, edges=[e for e in b.edges if e.calc_length() > pr+.05], cuts=5, use_grid_fill=True)
    for v in b.verts:   # faces bombees, coins ecrases
        u, w = (v.co.x-c.x)/(l/2), (v.co.z-c.z)/(h/2); s = 1 if v.co.y > c.y else -1
        v.co.y += s*.07*(1-u*u)*(1-w*w)*(1 if (i+s) % 3 else -1.4); k = abs(u*w)**9; q = noise.noise((u*3+i*5, w*3, s)); v.co.x -= u*k*(.1+.16*q); v.co.z -= max(0, w)*k*(.08+.12*q); v.co.x += .035*q; v.co.z += max(0, w)*(1-u*u)*-.05
    b.to_mesh(o.data); b.free(); m = o.modifiers.new("b", "BEVEL"); m.width = .07; m.segments = 1; m.limit_method = "ANGLE"; m.angle_limit = math.radians(50); g.append(lisser(o, 40))
    f, d = y-pr/2-.03, y+pr/2+.03; L = .62
    def bande(cx, cz, w, hh, mat=scotch): return [A.boite("sc", (cx, y, cz), (w, pr+.2, hh), mat, biseau=0)]
    if sc == "v":
        mat = scotchr if i == 5 else scotch; cx = c.x+(.2 if i == 5 else 0); r = random.Random(i); H = h*(1 if i == 5 else .3)
        for k, (za, zb) in enumerate(((z1-H, z1+.02),) if i == 5 else ((z1-H, z1+.02), (z0+.04, z0+h*.2))): 
            pts = [(cx-L/2, za), (cx-L/4, za+.12), (cx, za-.03), (cx+L/4, za+.1), (cx+L/2, za), (cx+L/2, zb), (cx-L/2, zb)] if k == 0 else [(cx-L/2, za), (cx+L/2, za), (cx+L/2, zb), (cx+L/4, zb-.1), (cx, zb+.03), (cx-L/4, zb-.12), (cx-L/2, zb)]
            g.append(A.profil("sc", pts, pr+.2, mat, biseau=0, y=y))
        if i != 5: g.append(A.boite("fente", (cx, y, c.z), (.05, pr+.16, h*.98), dedans, biseau=0))
    elif sc == "h": g += [A.boite("sc", (c.x, y, c.z+(.55 if i == 1 else .18 if i == 4 else 1.15 if i == 8 else -.1)), (l+.06, pr+.2, .55), scotchr if i == 1 else scotch, biseau=0)]
    elif sc == "2": g += [A.boite("sc", (c.x+s*1.7, y, c.z), (.5, pr+.2, h+.05), scotch, biseau=0) for s in (-1, 1)]+[A.boite("fente", (c.x, y, c.z+.12), (l, pr+.1, .05), dedans, biseau=0)]
    return [tourne(o, c, rot) for o in g]
def rab(p, q, y0, y1, dz, mat=rabat, e=.13):
    """Rabat : quadrilatere (bord bas p-q) qui s'ouvre vers y1 et monte de dz."""
    f = lambda u, v: Vector((p[0]+(q[0]-p[0])*u+(u-.5)*.25*v, y0+(y1-y0)*v+.05*math.sin(u*5), p[1]+(q[1]-p[1])*u+dz*v-.15*v*v))
    return feuille("rabat", f, 3, 2, e, mat)
def mur():
    F.texte(0, 0, "", .5, A.CREME); p = []
    for i, c in enumerate(CAISSES): p += caisse(i, *c)
    # caisse ouverte en haut au centre, avec un daruma qui depasse ; petite caisse penchee a cote
    p += caisse(20, .95, 8.95, 4.25, 10.75, 0, 1.15, 0, K3, "") + [A.boite("creux", (2.6, 0, 10.74), (2.9, .85, .1), dedans, biseau=0)]
    p += [rab((1.0, 10.72), (4.2, 10.72), -.55, -1.0, -.75), rab((1.0, 10.72), (4.2, 10.72), .55, .85, .95)]
    for s in (-1, 1): p.append(feuille("rabat", lambda u, v: Vector((2.6+s*(1.6+.75*v), -.5+1.0*u, 10.72+.75*v)), 1, 2, .13, rabat))
    o = lisser(A.boule("daruma", (DX, 0, DZ), 1, daruma, (1.12, .62, 1.05), 3), 60); p.append(o)
    p += caisse(21, -3.55, 9.0, .75, 11.55, -.02, 1.05, -1.6, K2, "h")
    p += [rab((-7.9, 11.85), (-4.6, 11.95), -.4, -.95, .55), rab((5.0, 11.75), (8.4, 11.8), .4, .7, .75)]
    # ficelle nouee autour de la grande caisse de gauche
    return p
# --- debris
def dm(nom, c, t=None, base=kraft): return M(nom, c, motif=lambda N, k: facettes(N, t.sur(N, base(N, k)) if t else base(N, k), A.assombrir(c, .86, (1, .95, .95)), 1.8, .5, 2), ombrage=False, trait=.05, ao=.5, pinceau=0, usure=.5)
t1 = Toile(-2, 2, -2, 2); fleches(t1, -.55, -.75, 1.5, ENC)
t2 = Toile(-2, 2, -2, 2); arrache(t2, .5, .3, 1.7, 1.5, R); t2.texte(-.75, -.45, "注", 1.0, ROUGE, 12, .07)
t3 = Toile(-2, 2, -2, 2); arrache(t3, 0, -.5, 1.4, .9, R)
k1, k2, k3 = dm("k_1", K1, t1), dm("k_2", K3, t2), dm("k_3", K2, t3); ks = M("ks", SCOTCH, motif=ruban_motif, ombrage=False, trait=.04, ao=.3, pinceau=0, usure=0)
def dech(pts, g, a=.13, p=.55): return dechire(pts, a, p, random.Random(g))
def coin(): return [plaque("a", dech([(-1.5, -1.2), (0.1, -1.1), (0.1, 1.2), (-1.2, .9)], 1), [], .14, k1), feuille("b", lambda u, v: Vector((.08+1.2*u*(1-.35*v), .02+.95*u, -1.05+2.2*v*(1-.3*u)+.35*u)), 3, 3, .14, k3), A.boite("s", (.02, -.02, .35), (.42, .24, .5), ks, rot=(0, 0, 20), biseau=0)]
def morceau(): return [deformer(plaque("a", dech([(-1.5, -.9), (.2, -1.15), (1.45, -.7), (1.2, .9), (.1, 1.2), (-1.2, .8)], 5, .16), [], .15, k2), lambda v: (v.x, v.y+.12*v.x*v.x, v.z))]
def accordeon():
    z = [0, .55, -.1, .5, .0]
    return [feuille("a", lambda u, v: Vector(((u-.5)*2.7, (abs(((u*4) % 2)-1)-.5)*.95+.15*v, (v-.5)*(1.7-.5*abs(u-.4))+.2*math.sin(u*9))), 4, 3, .14, k3)]
def boitine():
    o = boite1("b", (0, 0, -.2), (1.7, 1.2, 1.2), k1, rot=(0, 9, 0), biseau=.06); bruiter(o, .22, .9, 3)
    return [o, feuille("r", lambda u, v: Vector((-.8+1.6*u+.2*v, -.55-.5*v, .42-.25*u+.55*v)), 2, 1, .12, k3), feuille("r2", lambda u, v: Vector((-.75+1.6*u, .55+.35*v, .4-.25*u+.75*v)), 2, 1, .12, k3), A.boite("s", (0, 0, -.2), (.4, 1.5, 1.3), ks, rot=(0, 9, 0), biseau=0)]
def languette():
    return [feuille("a", lambda u, v: Vector(((u-.5)*(1.1-.5*v)+.25*math.sin(v*4), .55*math.sin(v*4.2), (v-.5)*3.0+.25*(u-.5))), 2, 7, .14, k2), feuille("s", lambda u, v: Vector((-.15+(u-.5)*.5+.7*v, .55*math.sin(2.1)-.12-.35*v*v, .1+1.1*v*.3+(u-.5)*.5)), 1, 3, .06, ks)]
terminer("carton", mur, [coin, morceau, accordeon, boitine, languette], contour=.1, lisse=32)
