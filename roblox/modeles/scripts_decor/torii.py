from deco import *
A.vider()
deg = dict(bas=A.LAQUE_OMBRE, hauteur=(-4, 13))
rougeV = M("rougeV", A.LAQUE, motif=veines("z"), usure=.35, **deg); rougeH = M("rougeH", A.LAQUE, motif=veines("x"), usure=.35)
noir = M("noir", NOIRE, usure=.5); toit = M("toit", A.TUILE, trait=.045, usure=.5); dore = M("or", OR, trait=.03, usure=0)
pierre = M("pierre", A.PIERRE_CHAUDE, motif=fissures(), trait=.05, bas=A.rgb(120, 78, 100), hauteur=(0, 1.6)); paille = M("paille", PAILLE, trait=0, ao=.5, usure=0)
paillef = M("paillef", PAILLE, trait=.03, ao=.6, usure=0); lien = M("lien", A.LAQUE, trait=0, usure=0)
papier = M("papier", A.CREME, trait=.03, ao=.4, usure=0); encre = M("encre", EC, trait=0, ombrage=False, pinceau=0, usure=0)
p = []
XB, XH, H = 12.7, 11.9, 20.2      # pied, tete, hauteur des piliers
px = lambda z: XB+(XH-XB)*z/H
for s in (-1, 1):
    # pilier galbe
    prof = [(1.16, .7), (1.13, 3), (1.10, 8), (1.04, 14), (.98, H)]
    o = tour("pilier", prof, rougeV, 18); p.append(deplace(o, lambda v: Vector((v.x+s*px(v.z), v.y, v.z))))
    # gaine laquee du pied, bord festonne
    p.append(tour("gaine", [(1.30, 1.1), (1.36, 1.5), (1.28, 3.2), (1.34, 3.35), (1.34, 3.6), (1.1, 3.75)], noir, 18, (s*px(2), 0, 0)))
    p.append(tour("jonc", [(1.2, 2.72), (1.44, 2.78), (1.44, 3.0), (1.2, 3.06)], dore, 18, (s*px(3), 0, 0)))
    p += caillou("socle", 2.2, 1.3, pierre, (s*(XB+.1), 0, 0), 5+s, fente=16 if s > 0 else 158, ecart=2)
    # chapeau de pilier (daiwa)
    p.append(tour("daiwa", [(1.0, H-.75), (1.32, H-.62), (1.38, H-.1), (1.2, H)], noir, 18, (s*XH, 0, 0)))
    # eclats au pied
    for i, (dx, dy, r) in enumerate(((2.1, -1.5, .5), (1.3, -2.35, .3), (-.6, 2.4, .36))): p += sans_contour(caillou("eclat", r, r*.9, pierre, (s*(XB+dx), dy, 0), 20+i+s, cotes=6, irreg=.2, evase=.6, biseau=0))
ZN = 17.9
p.append(poutre("nuki", [(-15.2, ZN-.72, ZN+.72, .52, .52, 0), (-13, ZN-.75, ZN+.75, .52, .52, 0), (0, ZN-.68, ZN+.68, .5, .5, 0), (13, ZN-.75, ZN+.75, .52, .52, 0), (15.2, ZN-.72, ZN+.72, .52, .52, 0)], rougeH, .08))
for s in (-1, 1):
    p.append(A.boite("bout", (s*15.25, 0, ZN), (.42, 1.22, 1.62), noir, biseau=.08))
    for d in (-1, 1):   # coins de serrage
        p.append(A.boite("coin", (s*(px(ZN)+d*1.35), 0, ZN+.95), (.62, 1.5, .5), noir, rot=(0, d*9, 0), biseau=.07))
rel = lambda x, L, m: m*abs(x/L)**2.7
def linteau(nom, L, z, h, b, t, m, mat, n=13, d=.45):
    s = []
    for i in range(n):
        x = L*(2*i/(n-1)-1); r = rel(x, L, m); s.append((x, z+r, z+h+r*1.14, b, t, d*(x/L)**5))
    return poutre(nom, s, mat, .08)
p.append(linteau("shimaki", 15.6, H, 1.35, .85, .95, .95, rougeH))
p.append(linteau("filet", 16.6, H+1.33, .3, 1.12, 1.12, 1.08, dore, d=.1))
p.append(linteau("kasagi", 17.4, H+1.6, 1.25, 1.2, 1.4, 1.2, rougeH))
p.append(linteau("avant-toit", 18.2, H+2.84, .42, 1.85, 1.75, 1.42, toit, d=.2))
p.append(linteau("faite", 18.0, H+3.24, .55, 1.5, .45, 1.52, toit, d=.35))
for s in (-1, 1):
    for x in (5.6, 11.0): # ecussons dores sur le linteau
        z = H+2.2+rel(x, 17.4, 1.2)*1.07; o = A.cylindre("mon", (s*x, -1.36, z), .43, .2, dore, rot=(90-6, 0, 0), cotes=12, biseau=0); p.append(o)
# plaque : cadre chantourne, penchee vers le spectateur
def pl(pts, e, mat, y, b=.06, nom="plaque"): return A.profil(nom, pts, e, mat, b, y)
Z0 = 19.15
bas, haut = Z0-2.35, Z0+2.45
K = 1.22
cadre = [(-1.5, bas+.25), (-1.95, bas), (-.7, bas-.05), (0, bas-.3), (.7, bas-.05), (1.95, bas), (1.5, bas+.25), (1.62, haut-.5), (2.15, haut+.1), (.9, haut), (0, haut+.45), (-.9, haut), (-2.15, haut+.1), (-1.62, haut-.5)]
g = lambda q: [(x*K, z) for x, z in q]
r = [pl(g(cadre), .5, noir, -1.35, .07, "cadre"), pl(g([(-1.32, bas+.36), (1.32, bas+.36), (1.4, haut-.36), (-1.4, haut-.36)]), .2, dore, -1.62, .04), pl(g([(-1.19, bas+.52), (1.19, bas+.52), (1.26, haut-.52), (-1.26, haut-.52)]), .2, papier, -1.70, .03)]
r.append(sans_contour(kanji("拳", 3.25, .24, encre, (0, -1.86, Z0+.05), gras=.012)))
bpy.context.view_layer.update()
for o in r:
    o.data.transform(o.matrix_world); o.matrix_world = Matrix(); deplace(o, lambda v: Vector((v.x, v.y-(v.z-bas)*.13+.1, v.z)))
p += r
# corde sacree
zc = lambda x: 15.55+1.15*(x/11.2)**2
pts = [(-11.2+22.4*i/60, -1.28-.25*cos(pi*i/60-pi/2), zc(-11.2+22.4*i/60)) for i in range(61)]
p += corde("shimenawa", pts, lambda t: .30+.52*sin(pi*t)**.8, paille, pas=3.3, cotes=8)
for s in (-1, 1):
    for k in range(2):
        z = 16.35+k*.62; c = s*px(z)
        q = [(c+1.22*cos(2*pi*i/16), 1.22*sin(2*pi*i/16), z+.1*sin(2*pi*i/16)) for i in range(17)]
        p += corde("tour", q, .36, paille, pas=1.28*pi*.6, brins=2, cotes=5)
for x in (-7.6, -2.6, 2.6, 7.6):    # shide : papier plie en trois pans
    z = zc(x)-.45; w = .55; y = -1.62; an = [(0, 0, .72), (.38, -.62, .8), (.76, -1.3, .86)]
    for i, (dx, dz, h) in enumerate(an):
        m = 1 if x > 0 else -1; b = [(-w, 0), (w, .0), (w+.12, -h), (-w+.12, -h)]
        q = [(x+m*(dx-.38+a), z+dz+c-.12*a) for a, c in b]
        if m < 0: q.reverse()
        o = A.profil("shide", q, .07, papier, 0, y-.09*(i % 2)); p.append(o)
for x in (-5.1, 0, 5.1): p += pompon((x, -1.5, zc(x)-.62), 1.75, .56, paillef, lien)
D = globals().get("D", 1)
t = fini("Torii", p, {"": dict(cible=(0, 0, 11.5), distance=50, azimut=22), "_detail": dict(cible=(1, -1, 18), distance=19, azimut=-14, hauteur=-4, perso=False, sol=False)}, contour=.08, lisse=50)
v = [w.co for w in t[1].data.vertices]
print("passage : bas mini |x|<10 =", round(min(w.z for w in v if abs(w.x) < 10), 2), " largeur mini sous 12.4 =", round(2*min(abs(w.x) for w in v if w.z < 12.4), 2))
