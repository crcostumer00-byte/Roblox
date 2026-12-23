from commun import *
A.vider()
ROSES = [A.rgb(112,48,130), A.FLEUR_OMBRE, A.rgb(180,90,176), A.FLEUR, A.rgb(242,152,196), A.FLEUR_CLAIRE, A.rgb(255,204,190)]
VIOLETS = [A.rgb(78,42,124), A.rgb(98,56,158), A.rgb(138,80,192), A.rgb(178,112,216), A.rgb(210,148,230), A.rgb(238,184,234), A.rgb(255,204,206)]
def ecorce(lon):
    def f(N, c):
        v = N.n("CombineXYZ", 0, {0: N.math("MULTIPLY", lit(N, "cote"), 2.1), 1: N.math("MULTIPLY", lit(N, "sinus"), 2.1), 2: N.math("MULTIPLY", lit(N, "long"), lon)}); b = N.n("TexNoise", 0, {"Vector": v, "Scale": 1.5, "Detail": 3.0})
        c = N.mel(N.seuil(b, .53, .015), c, A.rgb(136,72,62)); c = N.mel(N.seuil(b, .62, .015), c, A.rgb(188,108,76)); c = N.mel(N.seuil(b, .42, .015), A.rgb(66,32,50), c)
        l = N.math("ABSOLUTE", N.math("SUBTRACT", N.n("TexNoise", 0, {"Vector": v, "Scale": 2.6, "Detail": 1.0}), .5)); return N.mel(N.seuil(l, .012, .004), A.ENCRE_CHAUDE, c)
    return f
def bois(nom, tronc, tailles, branches, racines, H, r0, vrille=.6, texture=1024, cotes=16, anneaux=30):
    """Tronc tordu a cannelures helicoidales, racines en contreforts, branches."""
    m = A.matiere("ecorce", A.BOIS_SOMBRE, motif=ecorce(5), trait=0, ao=r0*1.2, pinceau=0, bas=A.OCRE_OMBRE, haut=A.rgb(110,52,104), hauteur=(0, H*.75)); b = []
    f = lambda a, t: (1+.15*math.cos(4*a+1)*(1-t*.5)+.07*math.cos(7*a)+.55*max(0, 1-t*6.5)**2*(.35+max(0, math.cos(racines*a/1.0))**1.5))
    b.append(balayage("tronc", tronc, tailles, m, haut=(0,1,0), cotes=cotes, anneaux=anneaux, vrille=vrille, relief=f, bouts=(False, True)))
    for pts, ra, rb in branches: b.append(balayage("br", pts, [(ra*1.25, ra*1.25), (ra*.85, ra*.85), (rb*1.4, rb*1.4), (rb*.5, rb*.5)], m, haut=(.2,1,.1), cotes=max(6, cotes//2), anneaux=max(9, anneaux//3), vrille=.5, relief=lambda a, t: 1+.12*math.cos(3*a), rond=.3))
    for k in range(racines):
        a = 2*math.pi*k/racines+.5; x, y = tronc[0][0], tronc[0][1]; l = r0*(1.9+.5*math.sin(k*2.1)); q = lambda s, z, d=0: (x+math.cos(a+d)*s, y+math.sin(a+d)*s, z)
        b.append(balayage("rac", [q(r0*.5, r0*.85), q(r0*1.05, r0*.42), q(l*.8, r0*.13, .12), q(l*1.12, -r0*.12, .3)], [(r0*.5, r0*.5), (r0*.36, r0*.38), (r0*.24, r0*.24), (r0*.08, r0*.08)], m, cotes=max(6, cotes//2), anneaux=9))
    for o in b:
        for v in o.data.vertices: v.co.z = max(v.co.z, 0)
    return normales_douces(A.finaliser(nom+"_Tronc", b, contour=0, texture=texture, lisse=70)[0])
def feuilles(nom, amas, rnd, cols, r, etend=None, texture=1024, **k):
    p = peinture(); noy, pas = feuillage(amas, rnd, p, cols, r, etend=etend, sombre=A.assombrir(cols[0], .72), **k); return normales_douces(A.finaliser(nom, noy+[pas], contour=0, texture=texture, lisse=180)[0])
SAK = {
 "SakuraA": dict(g=5, H=22, cols=ROSES, r=.43, d=1.05, tronc=[(.8,0,0),(.4,0,2.2),(-1.3,.3,5),(-.7,-.4,7.8),(1.2,-.1,10.2),(1.1,.2,13),(.2,0,16)], tailles=[(1.7,1.7),(1.35,1.3),(1.2,1.15),(1.05,1),(.85,.8),(.55,.55),(.25,.25)],
   br=[([(-1.1,.2,6),(-3.4,0,8.2),(-5.4,-.4,9),(-7.6,-.2,11)],.62,.25),([(.7,-.1,9.4),(3.2,-.5,10.2),(5.4,-.2,10.6),(7.6,0,12.6)],.58,.22),([(1.1,.2,12),(-.8,1.8,13.6),(-2.6,2.8,15)],.42,.2),([(.6,-.1,9.8),(1.9,-2,11.6),(2.8,-3.2,13)],.4,.2),([(-3,0,7.9),(-4.2,-1.6,9.6),(-4.3,-2.7,12.8)],.32,.18)],
   amas=[((-7.6,-.1,12.2),3.6,.68),((7.6,0,13.6),3.7,.68),((.2,.4,17.4),4.7,.76),((-3.4,2.8,15),3.3,.7),((3.2,-3.2,14.2),3.1,.7),((-4,-2.8,13.6),3.1,.7),((4.6,2.6,15.2),2.8,.7)]),
 "SakuraB": dict(g=8, H=16, cols=ROSES, r=.36, d=1.3, tronc=[(-3.6,0,0),(-3.3,0,1.8),(-1.7,.2,4.2),(.9,0,6),(3.1,-.2,7.8),(4.1,0,10.4)], tailles=[(1.35,1.35),(1.1,1.05),(1,.95),(.85,.8),(.6,.55),(.25,.25)],
   br=[([(-1.5,.1,4.4),(-2.2,.2,6.6),(-3.9,.1,8.2),(-4.6,0,9.6)],.46,.2),([(1.6,0,6.4),(4.4,-.3,6.6),(7,0,7.4),(8.2,.2,8.6)],.46,.2),([(3,-.2,7.6),(2.4,-1.4,9),(1.4,-2,10)],.3,.15)],
   amas=[((4,0,12),4.0,.74),((-4.4,0,10.4),2.6,.68),((8.2,-.1,8.8),2.4,.64),((.6,1.5,11.4),2.6,.68),((1.1,-2.1,10.4),2,.66)]),
 "SakuraC": dict(g=21, H=14, cols=VIOLETS, r=.345, d=1.3, tronc=[(-.3,0,0),(-.1,.1,1.8),(.9,.2,3.6),(.5,0,5.6),(-.6,-.1,7.4),(-.5,0,9.6)], tailles=[(1.15,1.15),(.9,.85),(.8,.78),(.7,.66),(.5,.5),(.22,.22)],
   br=[([(.8,.1,4.2),(2.5,0,5.8),(3.9,-.2,6.6),(4.9,0,8)],.42,.18),([(.1,0,6.2),(-1.9,.3,7),(-3.5,.2,7.5),(-4.6,0,8.6)],.4,.18),([(-.4,0,7),(-.2,-1.4,8.2),(.2,-2,9.2)],.3,.15)],
   amas=[((-.4,.3,10.9),3.4,.78),((4.7,0,9),2.4,.68),((-4.4,0,9.3),2.3,.68),((.6,-2,9.7),1.9,.68),((1.6,2,10),2.2,.7)])}
def sakura(nom, g, H, cols, r, d, tronc, tailles, br, amas):
    rnd = random.Random(g); t = bois(nom, tronc, tailles, br, 5, H, tailles[0][0], cotes=12, anneaux=24); f = feuilles(nom+"_Feuillage", etoffe(amas, rnd), rnd, cols, r, densite=d, pendants=.8, detail=2)
    finir(nom, [t, f], [dict(cible=(0,0,H*.5), distance=H*2.1, azimut=10, hauteur=4, perso=(5.5,-5,0)), dict(cible=(0,0,H*.62), distance=H*1.1, azimut=150, hauteur=-6, perso=False)])
def grand():
    rnd = random.Random(33); H = 55; T = [(0,0,0),(.3,0,4.5),(-1.2,.4,10),(-.2,-.4,16),(1.6,.2,22),(1.2,.4,29),(0,0,37)]
    br = [([(-.8,.2,12),(-7,-1,18),(-14,-2,21),(-22,-1.5,27)],2.1,.6),([(.3,0,15),(8,-2,20.5),(15,-1,23),(23,0,29)],2.0,.6),([(1.4,.2,21),(-3,5,28),(-9,10,33),(-12,13,38)],1.6,.5),([(1.4,.2,22),(6,7,28),(12,11,32),(16,13,37)],1.6,.5),
          ([(-.4,-.2,15),(-4,-7,21),(-8,-12,26),(-11,-15,32)],1.6,.5),([(1,0,19),(4,-7,25),(9,-12,29),(12,-15,34)],1.5,.5),([(1.2,.4,28),(-2,-3,34),(-4,-4,41)],1.0,.4),([(-12,-1.8,20.4),(-16,4,25),(-20,8,30)],.9,.35),([(13,-1.3,22.4),(17,5,27),(21,8,32)],.9,.35),([(1.2,.4,28),(5,2,35),(7,3,42)],1.0,.4)]
    t = bois("GrandArbre", T, [(3.7,3.7),(3.3,3.2),(2.9,2.8),(2.6,2.5),(2.2,2.1),(1.4,1.4),(.6,.6)], br, 7, H, 3.7, vrille=.8, cotes=24, anneaux=44)
    zones = {"Gauche": [((-24,-2,30),8.4,.66),((-20,8,33),7.6,.68),((-13,-13.5,33),7.8,.7),((-15,-1,38),6.6,.7),((-31,2,27),4.6,.62)], "Droite": [((24,0,32),8.6,.66),((20.5,9,35),7.6,.68),((14,-13.5,35.5),7.8,.7),((16,0,40),6.6,.7),((31,-2,28.5),4.4,.62)],
             "Arriere": [((-11,14,40),8.6,.7),((14,13.5,41),8.2,.7),((1,16,37),6.6,.68)], "Cime": [((0,0,46),10.6,.70),((-8,-5,42),7.4,.7),((8.5,-4,43),7.4,.7),((1,-10,39.5),6.4,.68)]}
    zones = {k: etoffe(v, rnd, (5, 6), (.40, .58)) for k, v in zones.items()}; r = [t]
    for k, v in zones.items(): r.append(feuilles("GrandArbre_Feuillage"+k, v, rnd, ROSES, .74, etend=(20, 55), densite=1.35, pendants=.6, detail=2))
    finir("GrandArbre", r, [dict(cible=(0,0,28), distance=112, azimut=8, hauteur=3, perso=(9,-12,0)), dict(cible=(0,0,30), distance=60, azimut=30, hauteur=-14, perso=False), dict(cible=(0,0,30), distance=120, azimut=200, hauteur=22, perso=False)])
for n in choisis([*SAK, "GrandArbre"]): grand() if n == "GrandArbre" else sakura(n, **SAK[n])
