from commun import *
A.vider()
rgb = A.rgb
ENC = rgb(58,20,98); ECLAT = rgb(228,200,255)
def fam(nom, s, m, c, **k):
    r = lambda N, q: reflets(N, q, ECLAT, pas=k.get("pas", 2.6), large=.15, masque=.50, sens=(.8, .3, .5), ech=.55)
    return M(nom, m, motif=facettes(s, m, c, .36, .74, r), ombrage=False, ao=k.get("ao", .8), pinceau=0, trait=.05, encre=ENC, bas=k.get("bas"), hauteur=(-1, 6))
V = (rgb(108,48,196), rgb(168,92,246), rgb(220,160,255)); P = (rgb(146,44,190), rgb(206,88,240), rgb(240,164,255)); B = (rgb(78,56,192), rgb(122,104,244), rgb(184,176,255))
mv, mp, mb = (fam(n, *c, bas=rgb(112,32,150)) for n, c in (("mv", V), ("mp", P), ("mb", B)))
dv, dp, db = (fam(n, *c, ao=.01, pas=1.5) for n, c in (("dv", V), ("dp", P), ("db", B)))
roc = M("roc", rgb(84,52,112), motif=facettes(rgb(58,34,86), rgb(84,52,112), rgb(128,88,150)), ombrage=False, ao=.7, pinceau=0, trait=.05, encre=ENC)
rocd = M("rocd", rgb(84,52,112), motif=facettes(rgb(58,34,86), rgb(84,52,112), rgb(128,88,150)), ombrage=False, ao=.01, pinceau=0, trait=.05, encre=ENC)
T = dict(hasard=.16, lum=.52, base=.4); K = dict(plat_y=.5, tons=T, effile=.86)
def mur():
    p = [dalle("fond", 7, 4, 17.2, 9.4, .24, .05, roc, tons=T)]
    p[0].location.y = .3
    x = -8.05; i = 0
    while x < 8.3:   # grande palissade de cristaux
        r = (1.25, .9, 1.4, 1.05, 1.2)[i % 5]; L = 10.9+(1.5, .3, 1.9, .9, 1.2, .1, 1.7)[i % 7]
        p.append(pointe("g", (x, u(-.05, .15), -.02), (u(-.035, .035), 0, 1), L, r, (mv, mb, mv, mp, mb)[i % 5], tete=.2, biseau=.04, **K)); x += r*1.36; i += 1
    for x, vx, L, r, m in ((-7.4, -.12, 7.6, 1.0, mp), (-5.2, .12, 5.2, .85, mv), (-3.3, -.2, 8.2, 1.05, mb), (-1.2, .05, 6.0, .9, mp), (1.2, .22, 8.8, 1.15, mv), (3.4, -.12, 4.9, .8, mb), (5.2, .1, 7.2, 1.0, mp), (7.5, .1, 6.3, 1.0, mv)):
        p.append(pointe("m", (x, -.62, -.02), (vx, -.015, 1), L, r, m, tete=.26, biseau=.04, **K))
    for x, vx, L, r, m in ((-8.4, -.2, 3.0, .6, mb), (-6.2, -.35, 2.7, .55, mv), (-4.2, .4, 2.6, .5, mp), (-2.2, -.4, 2.9, .6, mv), (-.1, .3, 2.4, .5, mb), (2.3, .45, 2.8, .55, mp), (4.4, -.35, 2.3, .5, mv), (6.3, .3, 3.1, .6, mb), (8.4, .15, 2.4, .55, mp)):
        p.append(pointe("p", (x, -.98, .1), (vx, -.05, 1), L, r, m, cotes=5, tete=.35, **K))
    for x, vx, L, r, m in ((-6.5, -.1, 6.5, .95, mv), (-2.5, .12, 7.6, 1.0, mp), (1.5, -.1, 5.6, .95, mb), (5.5, .1, 7.2, 1.0, mv)): p.append(pointe("d", (x, .6, -.02), (vx, .01, 1), L, r, m, tete=.26, **K))
    for x in (-8, -5.7, -3.2, -.9, 1.3, 3.6, 6, 8): p.append(roche("r", (x+u(-.2, .2), -.45, .25), (2.6, 1.7, u(.9, 1.4)), roc, n=11, plat=10, tons=T))
    return p
def lueur():
    return [pointe("l", (x, y, z), (vx, -.08, 1), L, r, mp, cotes=5, tete=.4, plat_y=.6) for x, y, z, vx, L, r in ((-6.3, -.75, .3, .1, 4.2, .55), (-4.3, -.7, .3, -.1, 6.6, .6), (-2.3, -.8, .3, .12, 4.0, .5), (.1, -.72, .3, -.06, 7.2, .66), (2.4, -.78, .3, -.05, 4.3, .52), (4.3, -.7, .3, .05, 6.8, .6), (6.4, -.78, .3, -.02, 4.6, .55), (-5, .85, .3, 0, 4.4, .4), (3.4, .85, .3, 0, 4.8, .4))], rgb(255,132,236)
TD = dict(hasard=.35, lum=.4, base=.5)
debris = [
    lambda: [pointe("e", (0, 0, 0), (.15, 0, 1), 3.1, .62, dv, tete=.3, talon=True, biseau=.03, tons=TD)],
    lambda: [pointe("e", (-.2, 0, 0), (-.3, 0, 1), 2.5, .6, dp, tete=.32, talon=True, tons=TD), pointe("e", (.2, .05, 0), (.5, .1, 1), 1.9, .5, dv, tete=.35, talon=True, tons=TD)],
    lambda: [roche("r", (0, 0, 0), (2.0, 1.5, .9), rocd, n=10, plat=10, tons=TD)]+[pointe("e", (x, y, 0), v, L, r, m, cotes=5, tete=.38, tons=TD) for x, y, v, L, r, m in ((0, 0, (.05, 0, 1), 2.1, .48, dv), (-.45, -.1, (-.6, -.1, 1), 1.6, .4, db), (.5, 0, (.65, .1, 1), 1.5, .4, dp), (.1, -.35, (.15, -.7, 1), 1.1, .34, dv))],
    lambda: [coque("e", [(-1.2, -.2, -.5), (.6, -.3, -.75), (1.5, 0, .2), (.3, -.25, .7), (-.8, .25, .35), (.2, .35, -.4), (.7, .3, .4)], dp, biseau=.03, tons=TD)],
    lambda: [coque("e", [(math.cos(a)*.95, math.sin(a)*.9, -.7) for a in (i*math.tau/6 for i in range(6))]+[(math.cos(a)*.9, math.sin(a)*.86, .3+.55*math.cos(a+.8)) for a in (i*math.tau/6 for i in range(6))], db, biseau=.04, tons=TD)],
]
lancer("cristal", mur, debris, contour=.09, lueur=lueur)
