from commun import *
A.vider()
rgb = A.rgb
S, Mo, C, E = rgb(222,140,36), rgb(255,200,48), rgb(255,224,84), rgb(255,246,160)
def brille(pas, ech): return lambda N, c: reflets(N, c, E, pas=pas, large=.14, masque=.47, sens=(.8, .3, .5), ech=ech)
T = dict(hasard=.16, lum=.5, base=.42)
def dore(nom, ao=.6, pas=3.1, ech=.5, **k): return M(nom, Mo, motif=facettes(S, Mo, C, .34, .72, brille(pas, ech)), ombrage=False, ao=ao, pinceau=0, trait=.045, encre=rgb(96,34,40), **k)
lingot = dore("lingot", bas=rgb(224,128,40), hauteur=(-3, 6)); piece = dore("piece", ao=.4); orne = dore("orne", ao=.8, pas=2.4)
fond = M("fond", rgb(120,56,50), trait=0, ao=.8); trou = M("trou", rgb(96,40,44), trait=0, ao=.01, ombrage=False, pinceau=0)
laque = M("laque", A.LAQUE, ombre=A.LAQUE_OMBRE, trait=.05, ao=.8, usure=.4)
def gemme(nom, s, m, c, ao=.4): return M(nom, m, motif=facettes(s, m, c, .4, .7), ombrage=False, ao=ao, pinceau=0, trait=.04, encre=rgb(70,18,50))
jade = gemme("jade", rgb(26,128,108), rgb(56,190,140), rgb(160,240,190)); viol = gemme("viol", rgb(108,48,190), rgb(168,96,240), rgb(222,176,255)); rubis = gemme("rubis", rgb(170,20,52), rgb(236,48,66), rgb(255,150,130))
DT = dict(hasard=.2, lum=.45, base=.52)
ld = dore("ld", ao=.01, pas=1.5, ech=.7); rubd = gemme("rubd", rgb(170,20,52), rgb(236,48,66), rgb(255,150,130), .01)
def monnaie(c, r, mat, rot=(90, 0, 0), ep=.2, tons=T, oval=1, percee=True, cotes=10):
    """Piece ancienne a trou carre ; oval > 1 : koban."""
    o = A.cylindre("piece", c, r, ep, mat, rot=rot, cotes=cotes, biseau=0); q = [o]
    if oval != 1: o.data.transform(Matrix.Diagonal((1, oval, 1, 1)))
    o.data.transform(o.matrix_world.to_3x3().to_4x4()); o.rotation_euler = (0, 0, 0); bpy.context.view_layer.update(); tonner(o, **tons)
    if percee: q.append(pave("trou", c, (r*.52, r*.52, ep+.05), trou, rot=rot, jeu=0, biseau=0))
    return q
def facettee(c, r, mat, h=.5, n=8, s=-1, tons=dict(hasard=.35, lum=.4, base=.5)):
    x, y, z = c; return coque("gemme", [(x+math.cos(a)*r*k, y+s*d, z+math.sin(a)*r*k) for k, d in ((1, 0), (.95, h*.35), (.55, h)) for a in ((i+.5*(k < .9))*math.tau/n for i in range(n))], mat, tons=tons)
def mur():
    p = [prof("fond", [(-8.7, 0), (8.7, 0), (8.7, 11.6), (-8.7, 11.6)], .8, fond, biseau=0)]
    H = 1.5
    for r in range(8):
        z = r*H+H/2
        if r % 2 == 0:
            xs = [(-7.5+3*i, 2.94) for i in range(6)]
        else:
            n = 10; xs = [(-9+1.8*(i+.5), 1.74) for i in range(n)]
        for x, l in xs:
            cache = abs(x) < 1.6 and abs(z-6.1) < 1.6
            if cache: continue
            y = u(-.1, .08); e = 1.5 if r % 2 == 0 else 1.72
            p.append(pave("lingot", (x, y, z), (l, e, H-.05), lingot, rot=(0, u(-.8, .8), u(-1.6, 1.6)), jeu=.035, biseau=.1, haut=.86 if r % 2 == 0 else .74, haut_y=.8 if r % 2 == 0 else .92, tons=T))
            if r % 2 == 0 and math.hypot(x, z-6.1) > 4.4:   # poincon en creux dessine en relief
                p.append(pave("poincon", (x, y-e*.45, z), (1.25, .14, .5), orne, rot=(-5.5, 0, 0), jeu=.01, biseau=0, tons=T))
    # dessus : lingots poses en desordre et piles de pieces
    for x, z, l, a in ((-1.6, 12.4, 2.6, 0), (1.5, 12.4, 2.6, 2)): p.append(pave("lingot", (x, 0, z), (l, 1.35, .95), lingot, rot=(0, a, 0), biseau=.1, haut=.84, haut_y=.78, tons=T))
    for x, n in ((-7.7, 3), (-6.0, 1), (5.2, 2), (7.6, 4), (6.4, 1)):
        for i in range(n): p += monnaie((x+u(-.08, .08), u(-.1, .1), 12.1+i*.23), .68, piece, rot=(0, 0, u(0, 40)), ep=.22, percee=False)
    # ornement : soleil a douze rayons, laque rouge, rubis
    c = (0, -.98, 6.1)
    p += [etoile("soleil", (0, -.86, 6.1), 4.2, 2.75, 12, .46, orne, biseau=.08), etoile("soleil2", (0, -1.02, 6.1), 3.35, 2.3, 12, .4, laque, tour=1, biseau=.06),
          A.cylindre("disque", (0, -1.06, 6.1), 2.3, .52, orne, rot=(90, 0, 0), cotes=20, biseau=.08), A.cylindre("laque", (0, -1.12, 6.1), 1.78, .5, laque, rot=(90, 0, 0), cotes=18, biseau=0),
          tore("anneau", (0, -1.36, 6.1), 1.12, .17, orne, n=16, m=5), facettee((0, -1.3, 6.1), .98, rubis, h=.55)]
    for i in range(3): tonner(p[-6 if i == 0 else (-4 if i == 1 else -2)], **T)
    for i in range(12):
        a = math.tau*(i+.5)/12; p.append(facettee((math.cos(a)*2.03, -1.3, 6.1+math.sin(a)*2.03), .2, (jade, viol)[i % 2], h=.16, n=5))
    p.append(etoile("dos", (0, .8, 6.1), 3.6, 2.6, 12, .3, orne, biseau=0)); tonner(p[-1], **T)
    # tas de pieces au pied, plus haut dans les angles
    for x, y, n, r in ((-8.2, -.72, 9, .66), (-6.95, -.95, 5, .62), (-5.75, -.9, 3, .6), (8.1, -.72, 11, .66), (6.85, -.92, 7, .64), (5.6, -.95, 4, .6), (4.4, -.9, 2, .6)):
        for i in range(n): p += monnaie((x+u(-.09, .09), y+u(-.07, .07), .13+i*.25), r, piece, rot=(0, 0, u(0, 40)), ep=.24, percee=False)
    for i, x in enumerate((-4.6, -3.7, -2.5, -1.6, -.5, .5, 1.4, 2.4, 3.3)):   # pieces posees contre le mur
        r = (.72, .55, .66)[i % 3]; p += monnaie((x, -.98-.08*(i % 2), r*(1.3 if i % 3 == 1 else 1)*.93), r, piece, rot=(76, u(-9, 9), 0), ep=.18, oval=1.35 if i % 3 == 1 else 1, percee=i % 3 != 1, cotes=12)
    for x, y in ((-7.5, -1.2), (-3.1, -1.2), (0, -1.2), (1.9, -1.2), (4.9, -1.2), (7.4, -1.2)): p += monnaie((x, y, .12), .5, piece, rot=(u(-6, 6), u(-6, 6), 0), ep=.16, percee=False)
    for x, z, r, m in ((-6.3, .5, .42, jade), (6.2, .5, .46, viol), (-3.1, .5, .36, rubis), (3.9, .5, .36, rubis)): p.append(facettee((x, -1.2, z), r, m, h=.35, n=6))
    return p
def lueur():
    def scint(x, y, z, r):
        o = etoile("s", (x, y, z), r, r*.2, 4, .08, orne); return o
    return [scint(*q) for q in ((-1.55, -1.72, 7.5, .95), (4.6, -1.0, 9.7, .8), (-5.9, -1.0, 4.4, .65), (6.9, -1.0, 5.3, .5), (-6.9, -1.0, 10.3, .6), (1.75, -1.7, 4.75, .5))], rgb(255,238,176)
LG = dict(biseau=.09, haut=.8, haut_y=.7, tons=DT)
debris = [
    lambda: [pave("l", (0, 0, 0), (2.7, 1.25, .95), ld, **LG), pave("p", (0, -.52, 0), (1.1, .14, .36), ld, rot=(-12, 0, 0), jeu=0, biseau=0, tons=DT)],
    lambda: [pave("l", (-.15, 0, -.45), (2.5, 1.2, .85), ld, rot=(0, 0, 6), **LG), pave("l", (.2, .05, .42), (2.3, 1.15, .8), ld, rot=(0, -5, -24), **LG)],
    lambda: monnaie((0, 0, 0), 1.0, ld, rot=(80, 15, 0), ep=.3, tons=DT, cotes=12)+[tore("bord", (0, 0, 0), .92, .13, ld, n=12, m=4) if 0 else pave("z", (0, 0, 0), (.3, .1, .3), trou, jeu=0, biseau=0)],
    lambda: sum([monnaie(c, r, ld, rot=q, ep=.2, tons=DT, oval=o, percee=o == 1) for c, r, q, o in (((-.3, 0, -.35), .7, (8, 5, 0), 1), ((.35, -.1, -.1), .62, (22, 14, 20), 1.35), ((-.1, .1, .2), .66, (-12, -18, 0), 1), ((.1, -.62, .3), .55, (66, 10, 0), 1))], []),
    lambda: [tonner(prof("s", [(-1.2, -.8), (.2, -1.0), (1.1, -.5), (.75, .1), (1.5, .5), (.6, .65), (.4, 1.5), (-.15, .8), (-.8, 1.25), (-.75, .4), (-1.5, .1)], .5, ld, biseau=.07), **DT), facettee((-.1, -.24, -.05), .5, rubd, h=.35)],
]
lancer("or", mur, debris, contour=.09, lueur=lueur)
