"""8e : le démon des forges. Sert d'exemple pour les autres : lire en même temps que colosse.py."""
from colosse import monstre, segment, NOIR
N, N2, R, F, F2, CORNE = "#2b2630", "#3d3540", "#6e2a22", "#ff7a1e", "#ffb52e", "#5a3a34"

@monstre("8e")
def demon(k):
    # bassin et jambes de bouc : posées, elles ne bougent pas (os corps)
    k.masse(0, 7.0, .3, 4.0, 2.4, 3.0, N, m="metal"); k.b(0, 6.3, -1.3, 1.6, 2.0, .6, R, (-8, 0, 0), haut=(1, 1.4)); k.b(0, 7.6, -1.5, 3.4, .6, .5, CORNE); k.b(0, 7.6, -1.8, .9, .9, .3, F, (0, 0, 45), neon=True)
    for x in (-1, 1):
        with k.en(x * 1.9, 6.6, .2, (0, x * -12, x * 9)):
            k.masse(0, -1.5, -.3, 2.4, 3.6, 2.6, N, (-14, 0, 0), m="metal"); k.b(0, -1.6, -1.7, 1.5, 2.2, .5, N2, (-14, 0, 0)); k.b(0, -3.2, -.7, 1.9, .5, 2.0, R)  # cuisse
            k.b(0, -4.2, .1, 1.7, 2.6, 1.8, N2, (24, 0, 0), m="brique"); k.pointe((0, -3.3, -1.3), (0, -3.0, -2.5), .8, CORNE); k.fente([(.5, -3.6, -1.0), (.2, -4.4, -.75), (.5, -5.0, -.4)], .24, F)
            k.b(0, -5.9, -.4, 2.1, 1.3, 2.7, N); k.d(.52, -6.0, -1.8, .9, 1.0, .9, CORNE, haut=(2, 1.0)); k.b(0, -5.2, -.3, 2.0, .3, 2.3, F, neon=True)
    # queue en chaîne : chaque segment est dessiné par segment(), la pointe de feu s'accroche au dernier os
    with k.chaine("queue", [(0, 6.6, 1.6), (.4, 5.0, 3.6), (1.2, 3.4, 5.4), (2.6, 2.6, 6.8), (4.0, 3.2, 7.6), (4.6, 4.6, 7.8)], 1.5, .6, segment(N, m="metal", epine=CORNE, neon=F)):
        k.marque("queue"); k.pointe((0, 0, 0), (0, 0, -2.0), 1.1, F, neon=True, cotes=2); k.pointe((0, 0, -.2), (.9, .4, -1.2), .6, F2, neon=True); k.pointe((0, 0, -.2), (-.9, .4, -1.2), .6, F2, neon=True)
    with k.os("torse", (0, 8.0, .2), (8, 0, 0)):
        k.masse(0, 1.0, 0, 3.8, 2.4, 2.7, N, m="metal"); k.masse(0, 3.4, -.1, 6.2, 3.4, 3.8, N, m="metal")
        for x in (-1, 1):
            k.b(x * 1.35, 3.6, -1.95, 2.3, 1.9, .9, N2, (6, x * 14, 0), m="metal"); k.b(x * .75, 1.5, -1.45, 1.1, .8, .5, N2); k.b(x * .75, .6, -1.4, 1.0, .7, .5, N2)
            k.fente([(x * .3, 2.4, -2.1), (x * 1.2, 2.35, -2.1), (x * 2.3, 2.7, -1.8)], .3, F); k.fente([(x * 1.5, 1.9, -1.5), (x * 1.55, .9, -1.45), (x * 1.0, .1, -1.4)], .24, F)
            k.masse(x * 2.9, 5.0, .2, 2.6, 1.7, 2.9, R, (0, 0, x * -16), m="brique"); [k.pointe((x * (2.2 + i * .75), 5.5 - i * .2, .3 + j * .8), (x * (2.5 + i * 1.0), 7.0 - i * .35, .5 + j * 1.1), .62, CORNE) for i in range(3) for j in (-1, .6)]
        k.fente([(0, 5.0, -1.9), (.1, 4.2, -2.35), (-.1, 3.4, -2.4), (0, 2.6, -2.2), (0, 1.0, -1.65), (0, .2, -1.6)], .42, F); k.b(0, 3.3, -2.35, 1.0, 1.0, .4, F2, (0, 0, 45), neon=True); k.marque("coeur", 0, 3.3, -2.6)
        k.b(0, 4.6, 1.7, 3.6, 2.6, .8, R, m="brique"); [k.pointe((0, 5.0 - i * 1.3, 1.9), (0, 5.6 - i * 1.3, 3.3), .7, CORNE) for i in range(3)]
        with k.os("tete", (0, 5.4, -.9), (-6, 0, 0)):
            k.b(0, .3, .1, 2.0, 1.4, 2.0, N); k.masse(0, 1.8, -.6, 2.7, 2.2, 2.8, N, m="metal"); k.b(0, .2, -1.2, 1.3, .9, 1.6, F2, neon=True); k.b(0, 2.6, -1.4, 2.5, .9, 1.5, R, (10, 0, 0)); k.b(0, 1.15, -2.2, 1.6, .9, 1.1, N2); k.b(0, 1.5, -2.85, 1.0, .5, .3, N)
            k.regard(1.95, -2.05, .72, .72, F2, colere=20); k.b(0, .55, -2.0, 1.4, .4, 1.4, F, neon=True); k.dents(-.62, .62, .85, -2.62, 5, .62); k.dents_cote(.72, .85, -2.4, -1.3, 3, .5); k.marque("gueule", 0, .5, -2.8)
            for x in (-1, 1):
                k.corne([(x * 1.0, 2.6, -.7), (x * 2.5, 2.9, -.9), (x * 3.1, 4.2, -1.3), (x * 2.5, 5.7, -1.5), (x * 1.9, 6.6, -1.1)], 1.15, CORNE, .16, 8, anneaux=R); k.pointe((x * 1.2, 1.7, -.3), (x * 2.6, 2.2, .3), .7, R)
            [k.pointe((0, 2.9 - i * .5, -.6 + i * .7), (0, 4.0 - i * .4, .2 + i * .9), .7, F, neon=True) for i in range(3)]
            with k.os("machoire", (0, .75, -.8), (-20, 0, 0)):
                k.b(0, -.35, -1.0, 1.7, .6, 2.0, N2); k.b(0, -.5, -1.75, 1.2, .7, .7, N); k.dents(-.55, .55, -.1, -1.8, 4, .55, bas=False); k.dents_cote(.66, -.1, -1.6, -.5, 3, .45, bas=False); k.pointe((0, -.7, -1.8), (0, -1.9, -2.1), .6, CORNE)
        for x, L in ((-1, "G"), (1, "D")):  # bras : épaule, coude, poignet ; à gauche l'épée
            with k.os("bras" + L, (x * 3.4, 4.3, .1), (4, 0, x * 16)):
                k.masse(0, -.2, 0, 2.3, 2.3, 2.4, N); k.b(0, -1.7, 0, 1.6, 2.8, 1.7, N, m="metal"); k.b(x * .5, -1.6, -.3, 1.0, 1.8, 1.5, N2)
                with k.os("avant" + L, (0, -3.1, 0), (38 if L == "G" else 22, 0, x * -8)):
                    k.masse(0, 0, 0, 1.7, 1.5, 1.7, N2); k.b(0, -1.6, 0, 2.1, 2.7, 2.1, R, m="brique", haut=(1, .85)); k.b(0, -.6, 0, 2.3, .4, 2.3, CORNE); k.b(0, -2.7, 0, 2.2, .4, 2.2, CORNE); [k.pointe((x * .9, -1.0 - i * .8, .3), (x * 2.1, -.7 - i * .8, .8), .6, CORNE) for i in range(3)]
                    k.fente([(x * -.2, -.9, -1.1), (x * .3, -1.6, -1.1), (x * -.2, -2.4, -1.1)], .24, F)
                    with k.os("main" + L, (0, -3.1, 0), (-30 if L == "G" else 0, 0, 0)):
                        k.masse(0, -.6, 0, 1.6, 1.5, 1.7, N)
                        if L == "D":
                            for i in range(4): k.corne([(-.3 + 0 * i, -1.1, -.7 + i * .45), (-.5, -1.9, -.8 + i * .5), (-1.0, -2.6, -.9 + i * .55)], .5, N2, .2, 3); k.pointe((-1.0, -2.5, -.9 + i * .55), (-1.5, -3.2, -1.0 + i * .55), .36, CORNE)
                            k.marque("main", 0, -1.6, 0)
                        else:
                            for i in range(3): k.b(.1, -.7, -.75 + i * .6, 1.8, 1.0, .5, N2)
                            # l'épée : tenue selon z, la lame part vers l'avant et vers le bas
                            with k.en(0, -.7, 0, (-40, 20, 0)):
                                k.b(0, 0, 1.0, .6, .6, 3.6, R, m="rayures"); k.b(0, 0, 3.0, 1.0, 1.0, 1.0, CORNE, (0, 0, 45)); k.b(0, 0, -1.0, .8, 3.2, .8, CORNE); [k.pointe((0, q * 1.4, -1.0), (0, q * 2.3, -1.8), .7, CORNE) for q in (-1, 1)]
                                k.b(0, 0, -5.4, .5, 1.5, 8.4, N, m="metal"); k.b(0, 0, -5.4, .3, 2.1, 8.4, F, neon=True); k.pointe((0, 0, -9.4), (0, 0, -11.6), 1.7, F2, neon=True); [k.pointe((0, q * .8, -2.4 - i * 1.7), (0, q * 1.7, -3.4 - i * 1.7), .8, F2, neon=True) for q in (-1, 1) for i in range(4)]; k.marque("lame", 0, 0, -8)
        for x, L in ((-1, "G"), (1, "D")):  # ailes déchirées : coordonnées données pour la droite, relatives à l'épaule
            with k.os("aile" + L, (x * 1.6, 4.4, 1.7)):
                P = (3.6, 4.6, 1.8)
                k.aile(x, [[P, (7.6, 6.6, 2.0), (11.6, 4.4, 2.4)], [P, (7.4, 3.4, 2.6), (10.6, -.6, 3.0)], [P, (5.8, .8, 2.8), (7.4, -4.4, 3.2)], [(1.8, 2.4, 1.0), (2.4, -.6, 2.0), (2.6, -4.6, 2.6)]], CORNE, "#8e2418", .62, pli=1, c2="#3a1414", bord=F, bandes=5, trous=True)
