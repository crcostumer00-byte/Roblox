from commun import *
A.vider()
rgb = A.rgb
def use(N, c):
    c = coulures(N, c, rgb(176,86,58), seuil=.655, ech=1.5, long=.07)
    r = N.n("VectorMath", "Value", {0: N.pos(), 1: (.5, .2, .85)}, operation="DOT_PRODUCT")   # rayures fines
    ray = et(N, N.seuil(N.math("FRACT", N.math("MULTIPLY", r, .9)), .975, .004), N.seuil(N.bruit(.8, 1), .55, .01))
    return N.mel(ray, c, rgb(214,196,214))
def danger(N, c):
    x, y, z = N.axes(); f = N.math("FRACT", N.math("ADD", N.math("DIVIDE", N.math("ADD", x, z), 1.7), 50.0))
    c = N.mel(N.seuil(f, .5, .008), c, rgb(52,28,52)); return N.mel(N.seuil(N.bruit(2.6, 3), .635, .008), c, rgb(138,120,148))
K = dict(trait=.05, usure=.6, bas=rgb(120,74,104), hauteur=(-2, 7))
plaque = M("plaque", rgb(168,158,196), motif=use, ao=.9, **K); plaque2 = M("plaque2", rgb(140,130,176), motif=use, ao=.9, **K)
cadre = M("cadre", rgb(84,72,116), motif=use, ao=.9, **K); jaune = M("jaune", rgb(246,180,48), motif=danger, trait=.05, ao=.8)
rivet = M("rivet", rgb(196,176,196), ombre=rgb(96,78,124), trait=.03, ao=.35); rouge = M("rouge", A.LAQUE, ombre=A.LAQUE_OMBRE, trait=.05, ao=.7, usure=.5)
sombre = M("sombre", rgb(54,40,74), trait=0, ao=.5)
D = dict(trait=.05, usure=.6, ao=.01, ombrage=False)
pd = M("pd", rgb(168,158,196), motif=use, **D); jd = M("jd", rgb(246,180,48), motif=danger, trait=.05, ao=.01, ombrage=False); rd = M("rd", rgb(196,176,196), trait=.04, ao=.01, ombrage=False)
pf = M("pf", rgb(96,84,130), motif=use, **D); lr = M("lr", A.LAQUE, **D)
def oct(x0, x1, z0, z1, c=.35): return [(x0+c, z0), (x1-c, z0), (x1, z0+c), (x1, z1-c), (x1-c, z1), (x0+c, z1), (x0, z1-c), (x0, z0+c)]
def mur():
    p = [prof("fond", [(-8.6, .3), (8.6, .3), (8.6, 11.6), (-8.6, 11.6)], .7, sombre, biseau=0)]
    # cadre massif : montants evases, linteau a pans, seuil raye
    for s in (-1, 1):
        q = [(9.0, 0), (9.0, 11.3), (8.3, 12.1), (7.3, 12.1), (7.3, 1.2), (6.9, .9), (6.9, 0)]
        p.append(prof("montant", [(s*a, b) for a, b in q], 1.6, cadre, biseau=.13))
        for z in (2.0, 3.6, 5.2, 6.8, 8.4, 10.0, 11.3):
            for d in (0, 1): p.append(dome("r", (s*8.15, .78 if d else -.78, z), .25, rivet, dos=d))
    p.append(prof("linteau", [(-7.6, 10.7), (7.6, 10.7), (7.6, 12.1), (2.6, 12.1), (2.0, 12.75), (-2.0, 12.75), (-2.6, 12.1), (-7.6, 12.1)], 1.5, cadre, biseau=.12))
    p.append(prof("seuil", [(-7.3, 0), (7.3, 0), (7.3, 1.35), (-7.3, 1.35)], 1.56, jaune, biseau=.12))
    for x in (-6.6, -4.7, -2.8, 2.8, 4.7, 6.6):
        for d in (0, 1): p.append(dome("r", (x, .73 if d else -.73, 11.4), .23, rivet, dos=d))
    # deux battants : plaques de tailles et d'epaisseurs differentes
    for s in (-1, 1):
        for x0, x1, z0, z1, ep, m in ((1.0, 7.2, 1.45, 4.3, 1.08, plaque2), (1.0, 4.2, 4.45, 8.0, 1.18, plaque), (4.35, 7.2, 4.45, 8.0, 1.04, plaque2), (1.0, 7.2, 8.15, 10.6, 1.12, plaque)):
            if s < 0 and z0 == 4.45: x0, x1 = (1.0, 5.0) if x0 == 1.0 else (5.15, 7.2)
            pts = oct(x0, x1, z0, z1, .28); p.append(prof("plaque", [(s*a, b) for a, b in pts], ep+u(-.04, .04), m, biseau=.07))
            nx = max(2, round((x1-x0)/1.45))
            for i in range(nx+1):
                x = s*(x0+.34+(x1-x0-.68)*i/nx)
                for z in (z0+.34, z1-.34):
                    p.append(dome("r", (x, -ep/2, z), .15, rivet, cotes=6))
                    if i % 2 == 0: p.append(dome("r", (x, ep/2, z), .15, rivet, cotes=6, dos=True))
        p.append(prof("joint", [(s*.06, 1.45), (s*.9, 1.45), (s*.9, 10.65), (s*.06, 10.65)], 1.36, jaune, biseau=.09))    # bandes de danger au centre
        for z in (3.0, 9.2):   # verrous horizontaux
            for d in (-1, 1):
                p.append(A.cylindre("barre", (s*3.9, d*.62, z), .34, 6.2, plaque if d < 0 else cadre, rot=(0, 90, 0), cotes=8, biseau=0))
                for x in (1.7, 4.0, 6.3): p.append(pave("collier", (s*x, d*.62, z), (.55, .76, 1.15), cadre, jeu=.02, biseau=.07))
        p.append(coque("gond", [(s*a, b, c) for a in (6.8, 7.7) for b in (-.9, -.4) for c in (5.6, 6.9)], cadre, biseau=.09))
    # volant central
    c = (0, -1.0, 6.1)
    p += [A.cylindre("platine", (0, -.66, 6.1), 1.75, .42, cadre, rot=(90, 0, 0), cotes=12, biseau=.07), A.cylindre("platine", (0, .66, 6.1), 1.5, .3, cadre, rot=(90, 0, 0), cotes=10, biseau=0),
          tore("volant", (0, -1.12, 6.1), 2.0, .24, rouge, n=20, m=6)]
    for i in range(5):
        a = math.tau*i/5+.3; p.append(pave("rayon", (math.cos(a)*1.05, -1.1, 6.1+math.sin(a)*1.05), (1.75, .2, .34), rouge, rot=(0, -math.degrees(a), 0), jeu=.01, biseau=.04))
    for i in range(10):
        a = math.tau*i/10; p.append(dome("r", (math.cos(a)*1.45, -.86, 6.1+math.sin(a)*1.45), .13, rivet, cotes=6))
    p.append(A.cylindre("moyeu", (0, -1.08, 6.1), .62, .5, rivet, rot=(90, 0, 0), cotes=8, rayon2=.5, biseau=.06))
    return p
def tordue(l, h, ep, courbe, mat, nx=6, dents=0):
    """Plaque pliee : courbe(x) -> y ; dents : bord droit dechire."""
    v, f = [], []; ny = 5 if dents else 1
    for c in (0, 1):
        for j in range(ny+1):
            for i in range(nx+1):
                x, z = (i/nx-.5)*l, (j/ny-.5)*h
                if i == nx and dents: x += dents*(1 if j % 2 else -1)*u(.6, 1.1)
                v.append((x, courbe(x, z)+ep*(c-.5), z))
    n = (nx+1)*(ny+1); w = nx+1
    for j in range(ny):
        for i in range(nx): a = j*w+i; f += [(a, a+1, a+w+1, a+w), (n+a+w, n+a+w+1, n+a+1, n+a)]
    b = list(range(w))+[j*w+nx for j in range(1, ny+1)]+[ny*w+i for i in range(nx-1, -1, -1)]+[j*w for j in range(ny-1, 0, -1)]
    f += [(q, p, n+p, n+q) for p, q in zip(b, b[1:]+b[:1])]
    return A.maillage("tordue", v, f, mat, 0)
def boulon(c, r, rot):
    e = Euler([math.radians(a) for a in rot]).to_matrix(); k = Vector(c)
    return [A.cylindre("tete", c, r, r*.7, rd, rot=rot, cotes=6, biseau=0), A.cylindre("tige", k+e @ Vector((0, 0, -r*1.3)), r*.5, r*2.2, pf, rot=rot, cotes=6, biseau=0)]
def d1():
    g = lambda x, z: .55*math.sin(x*1.15)+.12*z
    return [tordue(3.1, 1.9, .2, g, pd, 6)]+[dome("r", (x, g(x, z)-.1, z), .2, rd, cotes=6) for x in (-1.25, 0.0, 1.25) for z in (-.65, .65)]
def d2():
    g = lambda x, z: .5*abs(x)**1.5*.55
    return [tordue(3.0, .95, .3, g, jd, 6), dome("r", (-1.1, g(-1.1, 0)-.12, 0), .2, rd, cotes=6), dome("r", (1.1, g(1.1, 0)-.12, 0), .2, rd, cotes=6)]
def d3():
    g = lambda x, z: .35*x*z*.5-.1*x*x
    return [tordue(2.2, 2.3, .2, g, pf, 4, dents=.4)]+[dome("r", (-.8, g(-.8, z)-.1, z), .2, rd, cotes=6) for z in (-.8, 0, .8)]
debris = [d1, d2, d3, lambda: boulon((0, 0, .5), .72, (12, 20, 0)),
    lambda: [tore("v", (0, 0, 0), 1.35, .26, lr, n=7, m=6, a0=20, a1=190), pave("r", (.05, 0, .55), (1.4, .24, .34), lr, rot=(0, -70, 0), jeu=.02, biseau=.04), A.cylindre("m", (-.15, 0, -.1), .45, .5, rd, rot=(90, 0, 0), cotes=8, biseau=0)]]
lancer("acier", mur, debris)
