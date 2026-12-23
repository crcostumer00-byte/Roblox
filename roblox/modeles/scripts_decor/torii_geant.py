from deco import *
A.vider()
deg = dict(bas=A.LAQUE_OMBRE, hauteur=(-2, 24)); ve = dict(ech=.8, larg=.007)
rougeV = M("rougeV", A.LAQUE, motif=veines("z", .6, .9), usure=.4, trait=.06, **deg); rougeH = M("rougeH", A.LAQUE, motif=veines("x", .6, .9), usure=.4, trait=.06)
noir = M("noir", NOIRE, usure=.55, trait=.05); toit = M("toit", A.TUILE, trait=.07, usure=.5, motif=rangs(1.6, .14)); dore = M("or", OR, trait=.04, usure=0)
pierre = M("pierre", A.PIERRE_CHAUDE, motif=fissures(.3, .015), trait=.06, bas=A.rgb(120, 78, 100), hauteur=(0, 3)); paille = M("paille", PAILLE, trait=0, ao=.8, usure=0)
papier = M("papier", A.CREME, trait=.04, ao=.5, usure=0); encre = M("encre", EC, trait=0, ombrage=False, pinceau=0, usure=0); orange = M("orange", A.rgb(226, 110, 44), trait=0, ombrage=False, usure=0, ao=.3)
p, lum = [], []; XB, XH, H = 18.9, 17.3, 32.0
px = lambda z: XB+(XH-XB)*z/H
for s in (-1, 1):
    o = tour("pilier", [(2.55, 5), (2.42, 12), (2.28, 22), (2.12, H)], rougeV, 22); p.append(deplace(o, lambda v: Vector((v.x+s*px(v.z), v.y, v.z))))
    g = tour("gaine", [(3.55, .9), (3.45, 1.8), (2.98, 5.2), (2.86, 7.2), (3.02, 7.35), (3.02, 7.9), (2.5, 8.1)], noir, 22); p.append(deplace(g, lambda v: Vector((v.x+s*px(v.z), v.y, v.z))))
    for z, r in ((2.6, 3.36), (6.5, 2.92)): p.append(tour("jonc", [(r-.2, z), (r+.13, z+.06), (r+.13, z+.44), (r-.2, z+.5)], dore, 22, (s*px(z), 0, 0)))
    for k in range(8):   # gros clous de la gaine
        a = 2*pi*(k+.5)/8; o = tour("clou", [(.05, 0), (.3, .02), (.2, .2), (.04, .26)], dore, 8); r = 3.1; z = 4.6
        o.data.transform(Matrix.Translation((s*px(z)+r*cos(a), r*sin(a), z)) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Rotation(pi/2-.12, 4, "Y")); p.append(o)
    p += caillou("socle", 3.75, 1.35, pierre, (s*(XB+.25), 0, 0), 15+s, cotes=13, irreg=.05, evase=.92, fente=14 if s > 0 else 160, ecart=1.6, biseau=.14)
    p.append(tour("daiwa", [(2.1, H-1.5), (2.85, H-1.2), (2.95, H-.15), (2.6, H)], noir, 22, (s*XH, 0, 0)))
ZN = 26.6
def poutrelle(z, L, h, b, m=rougeH): return poutre("nuki", [(x, z-h, z+h, b, b, 0) for x in (-L, -L*.6, 0, L*.6, L)], m, .14)
p.append(poutrelle(ZN, 21.4, 1.25, 1.0))
for s in (-1, 1):
    p.append(A.boite("bout", (s*21.5, 0, ZN), (.8, 2.5, 3.0), noir, biseau=.15))
    for d in (-1, 1): p.append(A.boite("coin", (s*(px(ZN)+d*3.0), 0, ZN+1.65), (1.3, 2.9, .9), noir, rot=(0, d*9, 0), biseau=.12))
    # consoles sculptees sous le linteau
    for d in (-1, 1):
        q = [(0, 0), (2.6, 0), (2.5, -.7), (1.7, -.9), (1.3, -1.6), (.5, -1.8), (0, -2.8)]; q = [(s*XH+d*(2.0+x), H-.05+z) for x, z in q]
        p.append(A.profil("console", q, 1.1, rougeV, .1))
    p.append(A.profil("corbeau", [(s*7.5-.8, ZN+1.2), (s*7.5+.8, ZN+1.2), (s*7.5+.6, H-1.1), (s*7.5+1.7, H-.6), (s*7.5+1.7, H+.1), (s*7.5-1.7, H+.1), (s*7.5-1.7, H-.6), (s*7.5-.6, H-1.1)], 1.2, rougeV, .1))
rel = lambda x, L, m: m*abs(x/L)**2.6
def linteau(nom, L, z, h, b, t, m, mat, n=13, d=.45, bis=.12):
    s = [(L*(2*i/(n-1)-1), ) for i in range(n)]; s = [(x, z+rel(x, L, m), z+h+rel(x, L, m)*1.14, b, t, d*(x/L)**5) for x, in s]
    o = poutre(nom, s, mat, bis); return o
def rang_x(o): return pose_attr(o, "rang", [v.co.x+100 for v in o.data.vertices])
p.append(linteau("shimaki", 20.6, H, 2.3, 1.7, 1.9, 1.7, rougeH)); p.append(linteau("filet", 21.4, H+2.27, .5, 2.15, 2.15, 1.85, dore, d=.1))
p.append(linteau("kasagi", 22.0, H+2.7, 2.1, 2.3, 2.7, 2.0, rougeH)); p.append(rang_x(linteau("avant-toit", 22.9, H+4.75, .75, 3.5, 3.3, 2.35, toit, d=.2)))
p.append(rang_x(linteau("faite", 22.7, H+5.45, 1.2, 3.0, 1.0, 2.5, toit, d=.4)))
o = linteau("sommet", 22.9, H+6.5, .55, .75, .6, 2.65, noir, d=.4); p.append(o)
for s in (-1, 1):
    for x in (7.2, 14.2): p.append(A.cylindre("mon", (s*x, -2.62, H+3.75+rel(x, 22, 2.0)*1.07), .82, .4, dore, rot=(83, 0, 0), cotes=16, biseau=0)); p.append(A.cylindre("mon2", (s*x, -2.78, H+3.75+rel(x, 22, 2.0)*1.07), .58, .3, noir, rot=(83, 0, 0), cotes=14, biseau=0)); p.append(A.cylindre("mon3", (s*x, -2.92, H+3.75+rel(x, 22, 2.0)*1.07), .32, .3, dore, rot=(83, 0, 0), cotes=10, biseau=0))
# plaque
Z0 = 29.6; bas, haut = Z0-4.0, Z0+4.1; K = 2.05
cadre = [(-1.5, bas+.45), (-1.95, bas), (-.7, bas-.1), (0, bas-.55), (.7, bas-.1), (1.95, bas), (1.5, bas+.45), (1.62, haut-.9), (2.15, haut+.2), (.9, haut), (0, haut+.8), (-.9, haut), (-2.15, haut+.2), (-1.62, haut-.9)]
g = lambda q: [(x*K, z) for x, z in q]
r = [A.profil("cadre", g(cadre), .9, noir, .12, -2.3), A.profil("plaque", g([(-1.32, bas+.62), (1.32, bas+.62), (1.4, haut-.62), (-1.4, haut-.62)]), .3, dore, .06, -2.75), A.profil("plaque", g([(-1.19, bas+.9), (1.19, bas+.9), (1.26, haut-.9), (-1.26, haut-.9)]), .3, papier, .04, -2.88)]
r.append(sans_contour(kanji("武", 5.3, .4, encre, (0, -3.1, Z0+.05), gras=.012)))
for o in r: deplace(o, lambda v: Vector((v.x, v.y-(v.z-bas)*.13+.2, v.z)))
p += r
# corde sous la traverse et lampions
zc = lambda x: 22.6+2.0*(x/16)**2
pts = [(-16+32*i/64, -2.6, zc(-16+32*i/64)) for i in range(65)]
p += corde("shimenawa", pts, lambda t: .5+.95*sin(pi*t)**.8, paille, pas=5.6, cotes=7)
for s in (-1, 1):
    for k in range(2):
        z = 24.0+k*1.05; c = s*px(z); q = [(c+2.75*cos(2*pi*i/28), 2.75*sin(2*pi*i/28), z+.2*sin(2*pi*i/28)) for i in range(29)]; p += corde("tour", q, .62, paille, pas=2.75*pi*2/7, brins=2, cotes=6)
for x in (-12.2, -4.2, 4.2, 12.2): 
    p.append(pave(x-.06, x+.06, -2.66, -2.54, zc(x)-2.0, zc(x), noir)); lampion(p, lum, (x, -2.6, zc(x)-3.1), 1.15, 2.3, orange, noir, 12, 5)
for x in (-8.2, 8.2, 0):
    m = 1 if x > 0 else -1; z = zc(x)-.8; w = .85
    for i, (dx, dz, h) in enumerate(((0, 0, 1.2), (.6, -1.05, 1.3), (1.2, -2.2, 1.4))):
        q = [(x+m*(dx-.6+a), z+dz+c-.12*a) for a, c in ((-w, 0), (w, 0), (w+.15, -h), (-w+.15, -h))]; p.append(A.profil("shide", q[::m], .1, papier, 0, -3.3-.14*(i % 2)))
t = fini("ToriiGeant", p, {"": dict(cible=(0, 0, 20), distance=82, azimut=22, hauteur=3, perso=(0, -6, 0)), "_detail": dict(cible=(5, -2, 29), distance=36, azimut=-16, hauteur=-14, perso=False, sol=False)}, contour=.07, lisse=50, lueurs=lum)
v = [w.co for w in t[1].data.vertices]
print("passage geant : bas mini |x|<14 =", round(min(w.z for w in v if abs(w.x) < 14), 2), " largeur =", round(2*min(abs(w.x) for w in v if w.z < 17), 2))
