from commun import *
A.vider()
rgb = A.rgb
S, Mo, C = rgb(34,18,48), rgb(48,30,72), rgb(98,68,142)
LAVE, BRAISE = rgb(255,112,36), rgb(196,44,34)
T = dict(hasard=.22, lum=.5, base=.34)
def verre(N, c):
    c = reflets(N, c, rgb(176,142,212), pas=3.0, large=.13, masque=.50, sens=(.8, .3, .55), ech=.5)
    y = N.math("ADD", N.math("ABSOLUTE", N.axes()[1]), N.math("MULTIPLY", N.math("SUBTRACT", N.bruit(1.8, 2), .5), .25))
    y = N.math("ADD", y, N.math("MULTIPLY", N.seuil(N.axes()[2], 11.2, .2), 2.0))      # pas de braise sur les sommets
    c = N.mel(N.seuil(y, .93, .012), BRAISE, c); return N.mel(N.seuil(y, .77, .012), LAVE, c)      # flancs eclaires par la lave
obs = M("obs", Mo, motif=facettes(S, Mo, C, .36, .74, verre), ombrage=False, ao=.35, pinceau=0, trait=.045, encre=rgb(168,128,206))
sol = M("socle", Mo, motif=facettes(S, Mo, C, .36, .74), ombrage=False, ao=.5, pinceau=0, trait=.045, encre=rgb(168,128,206))
DT = dict(hasard=.45, lum=.3, base=.45)
od = M("od", Mo, motif=facettes(S, Mo, C, .36, .76, lambda N, c: reflets(N, c, rgb(176,142,212), pas=1.6, large=.16, masque=.48, ech=.7)), ombrage=False, ao=.01, pinceau=0, trait=.05, encre=rgb(168,128,206))
def flammes(N, c): return N.mel(N.seuil(N.bruit(2.0, 2), .54, .01), c, rgb(255,196,72))
lave = M("lave", LAVE, motif=flammes, ombrage=False, ao=.01, pinceau=0, trait=.05, encre=BRAISE)
def rocher(poly, k, avant, arriere, haut):
    n = len(poly); g = (sum(q[0] for q in poly)/n, sum(q[1] for q in poly)/n); pts = []
    def anneau(y, ret, jit=0): # retrait constant depuis le bord
        for q in poly:
            d = math.hypot(q[0]-g[0], q[1]-g[1]); t = max(.1, 1-ret/d); pts.append((g[0]+(q[0]-g[0])*t+u(-jit, jit), y+(u(-.12, .12) if jit else 0), g[1]+(q[1]-g[1])*t+u(-jit, jit)))
    anneau(-.70, k); anneau(.70, k)
    if haut: pts.append((g[0]+u(-.4, .4), 0, max(q[1] for q in poly)+u(.5, 1.6)))
    anneau(-avant, k+.38, .14); anneau(arriere, k+.38, .14)
    pts.append((g[0]+u(-.4, .4), -avant-u(.12, .4), g[1]+u(-.3, .5)))
    return coque("roche", pts, obs, biseau=.035, plat=3, tons=T)
def mur():
    p = []; gr = []
    # espace incline et etire : les cellules deviennent de grands eclats obliques, de tailles tres inegales
    va = lambda x, z: (x*1.45+z*.42*math.copysign(1, 1), z*.62-x*.12); det = 1.45*.62+.42*.12
    vient = lambda a, b: ((.62*a-.42*b)/det, (1.45*b+.12*a)/det)
    for x, z in ((-7.6, 9.6), (-7.9, 4.6), (-5.2, 2.0), (-4.5, 7.6), (-2.3, 10.6), (-1.7, 4.6), (-.4, 1.3), (.9, 8.2), (2.6, 4.0), (3.9, 10.2), (4.7, 6.9), (5.6, 1.6), (7.3, 5.0), (7.9, 9.9), (8.3, 1.6), (-8.4, 1.3), (-2.9, 7.3), (6.3, 9.0)): gr.append(va(x, z))
    for q in cellules(gr, [va(*c) for c in ((-9, 0), (9, 0), (9, 11.4), (-9, 11.4))]):
        q = [vient(*c) for c in q]
        if len(q) > 2:
            r = [] # sommets trop proches fusionnes
            for v in q:
                if not r or math.hypot(v[0]-r[-1][0], v[1]-r[-1][1]) > .35: r.append(v)
            p.append(rocher(r, R.choice((.1, .16, .22, .32)), u(1.0, 1.25), u(1.0, 1.1), max(v[1] for v in q) > 11.3))
    for x, y, vx, L, r in ((-8.4, -.7, -.12, 3.6, .8), (-6.9, -1.0, .2, 2.0, .7), (8.3, -.75, .1, 4.4, .85), (6.7, -1.0, -.2, 2.3, .7), (3.2, -1.05, .15, 1.5, .6), (-2.6, -1.05, -.2, 1.4, .6), (-8.5, .8, -.05, 4.5, .7), (8.4, .8, .1, 3.0, .7)):
        p.append(pointe("pic", (x, y, -.02), (vx, 0, 1), L, r, sol, cotes=5, tete=.7, plat_y=.6, tons=T))
    return p
def lueur(): return [prof("lave", [(-8.7, .25), (8.7, .25), (8.7, 10.8), (-8.7, 10.8)], 1.44, lave, biseau=0)], LAVE
debris = [
    lambda: [pointe("e", (0, 0, 0), (.25, 0, 1), 2.9, .8, od, cotes=5, tete=.62, plat_y=.65, talon=True, biseau=.03, tons=DT)],
    lambda: [roche("c", (0, 0, 0), (1.7, 1.35, 1.35), lave, n=12, plat=8), coque("e", [(-1.2, -.6, -.8), (.9, -.7, -.85), (1.1, .6, -.7), (-1.0, .7, -.8), (-.9, -.6, -.15), (.7, -.65, -.3), (.9, .5, -.2), (-.8, .6, -.1)], od, biseau=.03, tons=DT),
             coque("e", [(-.9, -.6, .25), (.6, -.7, .1), (1.0, .4, .2), (-.6, .6, .3), (-.3, -.3, 1.1), (.45, .1, .95)], od, biseau=.03, tons=DT)],
    lambda: [coque("e", [(-1.3, -.55, -.7), (-.15, -.6, -.95), (.1, -.5, 1.0), (-.7, -.5, .8), (-1.2, .5, -.6), (-.1, .55, -.8), (.05, .5, .9), (-.8, .5, .6), (-.7, -.85, 0)], od, biseau=.03, tons=DT),
             pave("c", (.15, 0, 0), (.6, .8, 1.35), lave, jeu=.08, biseau=0), coque("e", [(.3, -.6, -.9), (1.3, -.45, -.5), (1.0, -.4, .7), (.45, -.5, .9), (.35, .5, -.8), (1.2, .4, -.4), (.9, .4, .6), (.45, .5, .8), (.8, -.8, .1)], od, biseau=.03, tons=DT)],
    lambda: [roche("e", (0, 0, 0), (1.9, 1.5, 1.4), od, n=10, biseau=.03, plat=12, tons=DT)],
    lambda: [coque("e", [(-1.5, -.25, -.4), (-.4, -.4, -.7), (1.6, -.1, .1), (.2, -.35, .6), (-1.0, .3, .3), (.1, .4, -.5), (.4, .3, .4)], od, biseau=.03, tons=DT), coque("l", [(-.9, -.38, -.05), (.3, -.52, .05), (.9, -.33, .15), (.2, -.5, .22), (-.3, -.46, -.18), (0, 0, 0)], lave)],
]
lancer("obsidienne", mur, debris, contour=.08, lueur=lueur)
