from commun import *
A.vider()
rgb = A.rgb
SOMBRE, MOYEN, CLAIR, BLANC = rgb(30,98,206), rgb(74,170,246), rgb(132,220,255), rgb(188,240,255)
NEIGE, NEIGE_O = rgb(184,222,255), rgb(96,124,226)
def dessin(N, c):
    c = fissures(N, c, BLANC, ech=.30, larg=.013, masque=.53)
    return reflets(N, c, BLANC, pas=4.2, large=.17, masque=.47)
T = dict(hasard=.42, lum=.4, base=.42)
glace = M("glace", MOYEN, motif=facettes(SOMBRE, MOYEN, CLAIR, suite=dessin), ombrage=False, ao=1.1, pinceau=0, trait=.045, encre=rgb(36,48,120), bas=rgb(52,70,190), hauteur=(-3, 6))
stal = M("stal", CLAIR, motif=facettes(MOYEN, rgb(112,202,255), rgb(176,234,255), .42, .72), ombrage=False, ao=.6, pinceau=0, trait=.03, encre=rgb(36,48,120))
givre = M("givre", NEIGE, ombre=NEIGE_O, pinceau=.07, trait=.05, ao=.8)
gd = M("gd", MOYEN, motif=facettes(SOMBRE, MOYEN, CLAIR, suite=lambda N, c: reflets(N, c, BLANC, pas=1.5, large=.2, masque=.42, ech=.6)), ombrage=False, ao=.01, pinceau=0, trait=.05, encre=rgb(36,48,120))
gv = M("gv", NEIGE, ombre=NEIGE_O, ombrage=False, pinceau=0, trait=.05, ao=.5)

def bourrelet(z, h, n, sens, ep, y=0, l=17.9, creux=.9):
    """Neige : bord festonne en bas (sens=-1) ou en haut (sens=1)."""
    pts = [(-l/2, z), (-l/2+.05, z+h*.7)] ; k = 26
    haut = [(-l/2+.3+(l-.6)*i/k, z+h+.28*math.sin(i*1.1)+.18*math.sin(i*2.3+1)) for i in range(k+1)]
    bas = [(l/2-l*i/(2*n), z-(creux*u(.35, 1.2) if i % 2 else 0)) for i in range(2*n+1)][1:-1]
    return pts+haut+[(l/2-.05, z+h*.7), (l/2, z)]+bas
def mur():
    p = [dalle("bloc", 7, 4, 17.6, 11.6, .95, .7, glace, bord=.4, jeu=.32, tons=T)]
    p.append(A.profil("neige", bourrelet(11.2, .85, 13, -1, 2), 1.95, givre, biseau=.16))
    for s in (-1, 1):   # stalactites devant et derriere, en groupes
        x = -8.5
        while x < 8.6:
            groupe = abs(math.sin(x*.42+.9*s)); L = 1.0+4.2*groupe*u(.55, 1.05)
            p.append(pointe("stal", (x, s*(.68+u(-.06, .08)), 11.7), (u(-.04, .04), 0, -1), L, .2+.09*L, stal, cotes=5, effile=1.15, tete=.93, plat_y=.4, tons=dict(hasard=.12, lum=.45)))
            x += (.42+.16*L)*(1 if s < 0 else 1.9)
    # pics de glace au pied : silhouette
    for x, y, vx, L, r in ((-8.1, -.5, -.18, 4.6, .95), (-6.7, -.95, .12, 2.9, .75), (-8.6, .5, -.05, 6.4, .8), (7.9, -.6, .14, 5.6, 1.05), (6.4, -1.0, -.15, 3.1, .8), (8.6, .3, .1, 3.2, .8), (4.9, -1.05, .2, 1.8, .55), (-5.2, -1.05, -.25, 1.7, .55)):
        p.append(pointe("pic", (x*.985, y*.62, -.02), (vx, 0, 1), L, r, glace, cotes=5, tete=.55, plat_y=.62, tons=T))
    p.append(A.profil("tas", [(-9, 0), (-8.9, .5), (-7.6, .75), (-6, .35), (-4, .5), (-2, .18), (0, .28), (2, .15), (3.6, .5), (5.4, .3), (7.2, .8), (8.8, .45), (9, 0)], 2.1, givre, biseau=.12))
    return p
TD = dict(hasard=.45, lum=.25)
debris = [
    lambda: [pointe("e", (0, 0, 0), (.2, 0, 1), 2.75, .7, gd, cotes=5, tete=.6, plat_y=.7, talon=True, tons=TD, biseau=.03)],
    lambda: [coque("e", [(-1.3, -.3, -.8), (1.2, -.35, -1.1), (.7, -.25, 1.3), (-.6, -.4, .9), (-1.1, .35, -.7), (1.0, .3, -.8), (.5, .4, 1.1), (-.8, .3, .6), (.2, -.65, 0), (0, .6, .1)], gd, biseau=.03, tons=TD)],
    lambda: [roche("e", (0, 0, 0), (2.1, 1.7, 1.7), gd, n=11, biseau=.03, tons=TD, plat=12)],
    lambda: [coque("e", [(-1.4, -.5, .6), (1.5, -.5, .7), (1.2, .5, .6), (-1.3, .5, .7), (-.9, -.4, -.7), (.3, -.45, -1.1), (.9, .2, -.5), (-.5, .4, -.8)], gd, biseau=.03, tons=TD),
             prof("n", [(-1.5, .5), (-1.55, .95), (-.6, 1.15), (.5, 1.0), (1.55, 1.1), (1.6, .55), (1.1, .2), (.6, .5), (.1, .15), (-.4, .5), (-1, .1)], 1.25, gv, biseau=.1)],
    lambda: [pointe("e", (-.5, 0, 0), (-.35, .1, 1), 1.9, .5, gd, cotes=5, tete=.6, talon=True, tons=TD), pointe("e", (.1, .1, 0), (.12, 0, 1), 2.7, .6, gd, cotes=5, tete=.55, talon=True, tons=TD), pointe("e", (.6, -.1, 0), (.7, -.2, 1), 1.6, .45, gd, cotes=5, tete=.6, talon=True, tons=TD)],
]
lancer("glace", mur, debris)
