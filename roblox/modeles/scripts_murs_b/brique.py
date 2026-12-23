from commun import *
A.vider()
rgb = A.rgb
MORT = rgb(214,168,128)
CREUX = rgb(140,86,82)
def usure(N, c):
    c = mouchete(N, c, rgb(98,28,44), ech=1.7, r=.14, dens=.5)
    return fissures(N, c, A.ENCRE_CHAUDE, ech=.55, larg=.014, masque=.6)
tein = [M(f"b{i}", c, motif=usure, trait=.045, pinceau=.14, ao=.35, usure=.55, bas=rgb(150,44,60), hauteur=(-1, 7)) for i, c in enumerate((rgb(206,74,52), rgb(188,58,48), rgb(228,104,66), rgb(150,46,50)))]
def empreintes(N, c):   # la place des briques tombees reste marquee dans le mortier
    x, y, z = N.axes(); h = 12/9; k = N.math("FLOOR", N.math("DIVIDE", z, h)); fz = N.math("FRACT", N.math("DIVIDE", z, h))
    fx = N.math("FRACT", N.math("ADD", N.math("DIVIDE", N.math("ADD", x, 9.0), 3.0), N.math("ADD", 10.0, N.math("MULTIPLY", N.math("MODULO", k, 2.0), .5))))
    jx, jz = (N.math("ADD", N.math("SUBTRACT", .5, N.math("ABSOLUTE", N.math("SUBTRACT", f, .5))), N.math("MULTIPLY", N.math("SUBTRACT", N.bruit(1.6, 2), .5), t)) for f, t in ((fx, .06), (fz, .12)))
    c = N.mel(et(N, N.seuil(jx, .055, .006), N.seuil(jz, .12, .012)), c, CREUX)
    return mouchete(N, c, rgb(112,62,72), ech=1.6, r=.16, dens=.45)
mort = M("mortier", MORT, motif=empreintes, trait=0, ao=.6)
mou = M("mousse", A.MOUSSE, ombre=rgb(58,66,58), trait=.03, ao=.5)
td = [M(f"d{i}", c, motif=lambda N, c: mouchete(N, c, rgb(98,28,44), ech=2.4, r=.2, dens=.45), trait=.05, pinceau=.14, ao=.01, ombrage=False, usure=.5) for i, c in enumerate((rgb(206,74,52), rgb(188,58,48), rgb(228,104,66)))]
cd = M("casse", rgb(244,142,96), trait=.06, ao=.01, ombrage=False)     # coeur clair de la brique cassee
md = M("mortd", MORT, trait=.06, ao=.01, ombrage=False)
def teinte(): return R.choices(tein, (5, 4, 3, 1.5))[0]
def mur():
    p = []; RG, H = 9, 12/9; L = 3.0; J = .2
    manque = {(6, 1), (6, 2), (5, 2), (2, 5), (8, 0), (8, 4)}; sort = {(4, 4): .38, (1, 1): .36, (7, 4): .38, (3, 0): .36, (6, 5): .4, (2, 3): .3}
    demi = {(5, 2)}
    for r in range(RG):
        z = r*H+H/2; x = -9 if r % 2 == 0 else -9-L/2; i = 0
        while x < 8.9:
            a, b = max(x, -9), min(x+L, 9)
            if r % 2 and a == -9: a += u(0, .15)
            if (r, i) not in manque:
                s = sort.get((r, i), 0); lg = b-a-J
                p.append(pave("brique", ((a+b)/2, -s, z+(0 if r else .02)), (lg, 1.62+u(-.14, .2), H-J), teinte(), rot=(u(-1, 1), u(-1.6, 1.6), u(-1.5, 1.5)*(2.2 if s else 1)), jeu=.05, biseau=.1))
            x += L; i += 1
    # briques posees de travers en haut, morceau reste dans un trou
    p.append(pave("brique", (-7.55, -.1, 11.35), (2.5, 1.5, 1.1), tein[2], rot=(4, -9, 14), biseau=.1))
    p.append(pave("brique", (-1.2, -.15, 12.38), (2.7, 1.45, 1.05), tein[0], rot=(0, 4, -12), biseau=.1))
    p.append(coque("reste", [(-4.4, -.5, 7.05), (-3.2, -.45, 7.05), (-3.6, -.6, 7.6), (-4.4, -.55, 7.95), (-4.4, .3, 7.05), (-3.3, .3, 7.05), (-4.4, .3, 7.9)], tein[3]))
    # ame de mortier : bas en escalier la ou il manque des briques
    p.append(prof("mortier", [(-8.85, 0), (8.85, 0), (8.85, 11.6), (6.3, 11.6), (5.9, 10.75), (3.2, 10.72), (2.9, 11.8), (-5.9, 11.75), (-6.3, 10.75), (-8.85, 10.72)], 1.22, mort, biseau=0))
    p += [mousse(*q, mou) for q in ((-7.9, -.75, 10.62, 1.5), (-6.7, -.72, 10.7, .9), (4.4, -.6, 10.72, 1.7), (-4.0, -.62, 6.72, 1.1), (7.4, -.7, 2.72, 1.6), (-3.2, -.9, .12, 1.7), (3.4, -.9, .1, 1.2), (8.3, -.85, .15, 1.5), (4.3, .7, 10.7, 1.2), (-2, .85, .12, 1.6))]
    return p
def brique_cassee(l=1.5, m=0):
    """Brique entiere d'un cote, cassure claire en dents de l'autre."""
    h, e = .5, .65
    c = [pave("b", (-l*.25, 0, 0), (l, e*2, h*2), td[m], jeu=.03, biseau=.07)]
    x = -l*.25+l/2-.05
    c.append(coque("c", [(x, y, z) for y in (-e*.96, e*.96) for z in (-h*.94, h*.94)]+[(x+.55, -.35, -.3), (x+.35, .4, -.35), (x+.7, .1, .1), (x+.25, -.4, .4), (x+.3, .45, .3)], cd))
    return c
debris = [
    lambda: [pave("b", (0, 0, 0), (2.7, 1.3, 1.1), td[0], jeu=.05, biseau=.1)],
    lambda: brique_cassee(1.6, 1),
    lambda: [coque("b", [(-.9, -.5, -.5), (.6, -.55, -.5), (.95, .4, -.5), (-.7, .6, -.5), (-.85, -.45, .5), (-.1, -.5, .55), (.1, .35, .5), (-.7, .5, .45)], td[2], biseau=.05),
             coque("c", [(.02, -.52, .5), (.12, .38, .45), (.62, -.5, -.42), (.95, .38, -.42), (.75, -.1, .25)], cd)],
    lambda: [pave("b", (-.5, 0, .62), (2.3, 1.25, 1.0), td[2], rot=(0, 2, 0), jeu=.04, biseau=.09), pave("b", (.45, .05, -.62), (2.3, 1.25, 1.0), td[1], rot=(0, -2, 4), jeu=.04, biseau=.09), pave("m", (0, 0, 0), (2.2, 1.0, .34), md, jeu=.08, biseau=0)],
    lambda: [roche("b", (0, 0, 0), (1.5, 1.2, 1.1), md, n=10, biseau=.04, plat=10), pave("b", (.35, -.1, .42), (1.0, 1.0, .6), td[0], rot=(6, 14, 20), jeu=.08, biseau=.07)],
]
lancer("brique", mur, debris)
