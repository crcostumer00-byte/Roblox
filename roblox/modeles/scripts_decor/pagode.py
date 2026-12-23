from batiment import *
A.vider(); m = palette(); lum = []; G = {"_Bas": [], "_Milieu": [], "_Haut": []}
m["tuile"] = M("tuileP", A.TUILE, motif=rangs(1.6, .2), trait=0, usure=0, ao=1.5, haut=A.rgb(92, 60, 132), hauteur=(0, 70)); m["couvre"] = M("couvreP", A.rgb(76, 60, 126), motif=rangs(1.6, .2), trait=0, usure=0, ao=.5)
NIV = [(10.2, 18.2, 12.6), (9.0, 16.6, 12.2), (7.9, 15.0, 11.9), (6.8, 13.4, 11.5), (5.7, 12.0, 11.2)]     # demi-corps, demi-toit, hauteur d'etage
z = 2.4; p = G["_Bas"]
# socle de pierre a deux gradins et escaliers
for r, a, b in ((14.2, 0, 1.2), (12.8, 1.2, 2.4)):
    n = 4
    for c in range(4):
        R = Matrix.Rotation(c*pi/2, 4, "Z")
        for i in range(n): p.append(pave(-r+2*r*i/n+.04, -r+2*r*(i+1)/n-.04, -r, -r+2.4, a, b-.02*(i % 2), m["pierre"], R, .14))
    p.append(pave(-r+2, r-2, -r+2, r-2, a, b-.1, m["pierre"]))
for i in range(4): p.append(pave(-3.2, 3.2, -15.9+i*.65, -12.6, i*.6, (i+1)*.6, m["pierre"]))
for s in (-1, 1): p.append(A.profil("limon", [(0, 0), (3.4, 0), (3.4, 2.7), (2.7, 2.7), (0, .7)], .8, m["pierre"], .08)); p[-1].data.transform(Matrix.Translation((s*3.6, -16.1, 0)) @ Matrix.Rotation(pi/2, 4, "Z"))
for e, (w, rt, h) in enumerate(NIV):
    p = G["_Bas" if e < 2 else "_Milieu" if e < 4 else "_Haut"]; hm = h-3.6; z1 = z+hm
    p.append(pave(-w+.05, w-.05, -w+.05, w-.05, z-1.2, z1+1.2, m["platre"], nom="corps"))
    for c in "fdga":
        u = Mur(p, lum, m, c, w); X = [-w+.3, -w*.36, w*.36, w-.3]
        for x in X: p.append(barre(u.pt(x, .15, z-.3), u.pt(x, .15, z1+.6), .75, .75, m["laque"]))
        for q, k in ((z+.25, .5), (z1-.45, .6), (z1+.35, .5)): u.lisse(-w-.1, w+.1, q, k, .6)
        if e == 0 and c == "f": u.porte(0, z+.3, w*.72-.9, 6.6, 2)
        else: u.fen(0, z+1.6, w*.72-1.7, hm-3.0, 4, 3, None, False, "bcv", .16)
        l = w*.64-1.5
        for s in (-1, 1): u.fen(s*w*.68, z+2.4, l-.3, hm-4.3, 2, 3, None, False, "bcv", .16); u.pave(s*w*.68-l/2-.2, s*w*.68+l/2+.2, 0, .25, z+.5, z+1.9, u.pl)
        # consoles sous le toit
        for x in X+[0]:
            for k, (o, zz) in enumerate(((1.2, -.1), (2.3, .5))): u.pave(x-.26, x+.26, 0, o, z1+zz, z1+zz+.45, "laque" if k else "or")
        u.pave(-w-2.2, w+2.2, 1.9, 2.4, z1+.95, z1+1.35, "laque")
        # garde-corps
        if e or c != "f":
            b = 2.35 if e else 1.9; H = 1.9; a1 = w+b; seg = [(-a1, a1)]
        else: b = 1.9; H = 1.9; a1 = w+b; seg = [(-a1, -3.9), (3.9, a1)]
        if e: u.pave(-a1-.2, a1+.2, 0, b+.25, z-.35, z+.02, "bx")
        for a, d in seg:
            n = max(1, round((d-a)/4.2))
            for i in range(n+1): x = a+(d-a)*i/n; u.pave(x-.2, x+.2, b-.2, b+.2, z, z+H+.3, "laque"); u.pave(x-.26, x+.26, b-.26, b+.26, z+H+.3, z+H+.55, "or")
            for q, k in ((H-.1, .17), (H*.55, .1), (.35, .12)): u.pave(a-.4, d+.4, b-k, b+k, z+q-k, z+q+k, "laque")
        # lampions sous l'egout
        for x in ((-.86, -.43, 0, .43, .86) if e < 4 else (-.84, 0, .84)):
            if x == -.86 or x == -.84: continue
            q = u.pt(x*rt*.97, rt*.955-w, z1+.65+abs(x)**3*1.3); lampion(p, lum, q, .52, 1.1, m["orange"], m["noir"], 6, 3, attache=.7)
    top = NIV[e+1][0]+2.4 if e < 4 else 1.6
    zt = z1+1.15; ht = 3.0 if e < 4 else 6.6
    croupe(p, rt, rt, top, top, zt, ht, 2.9-.2*e, m["tuile"], m["couvre"], m["faite"], m["by"], creux=.5 if e < 4 else .62, evase=.07, pas=1.45, r=.36, nu=10, nt=3 if e < 4 else 6, ep=.45, chev=2.3, tchev=.85 if e < 4 else .4, l=.85, hh=.75)
    # clochettes d'or aux quatre coins
    for sx in (-1, 1):
        for sy in (-1, 1): c = rt*1.05; p.append(tour("cloche", [(.12, .5), (.3, .42), (.36, -.1), (.5, -.35), (.1, -.3)], m["or"], 6, (sx*c, sy*c, zt+2.9-.2*e-1.35)))
    z += h
# fleche (sorin)
zf = z1+1.15+6.6; p.append(tour("fleche", [(2.1, zf-.5), (2.2, zf+.2), (1.7, zf+.5), (1.5, zf+1.0), (2.0, zf+1.3), (1.2, zf+1.9), (.35, zf+2.2), (.3, zf+9.4), (.2, zf+10.2)], m["or"], 10))
for i in range(7): r = 1.45-.13*i; y = zf+2.9+i*.86; p.append(tour("anneau", [(r*.55, y), (r, y-.05), (r, y+.28), (r*.55, y+.25)], m["or"], 10))
p.append(tour("flamme", [(.25, zf+9.2), (.75, zf+9.5), (.35, zf+10.0), (.3, zf+10.3), (.62, zf+10.7), (.5, zf+11.2), (.05, zf+12.2)], m["or"], 8))
print("[Pagode] sommet", round(zf+12.2, 1))
fini_multi("Pagode", G, {"": dict(cible=(0, 0, 39), distance=135, azimut=28, hauteur=2, perso=(6, -20, 0)), "_detail": dict(cible=(0, -6, 17), distance=58, azimut=-22, hauteur=-3, perso=(6, -20, 0))}, lueurs=lum, lisse=40)
