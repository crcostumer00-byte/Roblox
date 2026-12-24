"""Les abris des créatures : étable, portail, muret, socle, coin du foin. python3 scripts_abris/abris.py [nom…]"""
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "../scripts_decor"))
from batiment import *
def sortir(nom, p, lum=None, tex=1024): return A.exporter([o for o in fini(nom, p, {}, contour=0, lueurs=lum or None, exporte=False, texture=tex, lisse=40)], f"sortie/abris/{nom}.glb")
def paille_eparse(p, m, x0, x1, y0, y1, z, n, R):
    for _ in range(n):
        x, y, a, l = R.uniform(x0, x1), R.uniform(y0, y1), R.uniform(0, pi), R.uniform(.5, 1.1)
        p.append(pave(-l, l, -.07, .07, 0, .07, m, Matrix.Translation((x, y, z)) @ Matrix.Rotation(a, 4, "Z"), nom="brin"))
def botte(p, m, x, y, z, a, l=1.7, e=1.0, h=1.25):
    """Botte de foin liée de deux cordes."""
    T = Matrix.Translation((x, y, z)) @ Matrix.Rotation(a, 4, "Z"); p.append(pave(-l, l, -e, e, 0, h*1.3, m["paille"], T, bis=.18, nom="botte"))
    for s in (-.5, .5): p.append(pave(s*l-.09, s*l+.09, -e-.05, e+.05, -.02, h*1.3+.05, m["rouge"], T, nom="lien"))

def etable():
    """Longue étable ouverte : cinq stalles, 38 x 9 studs, façade vers -y."""
    A.vider(); m = palette(); p, lum = [], []; R = random.Random(4); L, D, H = 19, 4.4, 9.4
    m["laqueV"] = M("laqueV", A.LAQUE, motif=veines("z"), usure=.35, bas=A.LAQUE_OMBRE, hauteur=(-3, 9)); m["sol"] = M("sol", A.rgb(196, 146, 92), trait=0, usure=0, motif=lambda N, c: N.mel(N.seuil(N.bruit(1.3, 2), .54), c, A.rgb(222, 178, 108)))
    p.append(pave(-L+.1, L-.1, -D+.2, D, .05, .5, m["sol"])); X = [-L+.5+i*(2*L-1)/5 for i in range(6)]
    for i in range(12):  # seuil en longues pierres
        a = -L+i*2*L/12; p.append(pave(a+.04, a+2*L/12-.04, -D-.55, -D+.3, 0, .62+R.uniform(-.05, .05), m["pierre"], bis=.1))
    # mur du fond : bardage, enduit, fenêtres basses allumées
    p += [pave(-L+.3, L-.3, D-.25, D, .4, 5.6, m["px"]), pave(-L+.3, L-.3, D-.22, D-.02, 5.6, H+.6, m["platre"])]
    for z, h in ((.75, .5), (5.6, .45), (H-.1, .6)): p.append(pave(-L, L, D-.42, D+.12, z-h/2, z+h/2, m["bx"]))
    for i, x in enumerate(X):
        p.append(tour("pilier", [(.62, .5), (.6, 1.3), (.47, 1.4), (.44, H)], m["laqueV"], 10, (x, -D+.2, 0))); p.append(tour("bague", [(.5, 1.32), (.72, 1.4), (.72, 1.65), (.5, 1.72)], m["or"], 10, (x, -D+.2, 0)))
        p.append(pave(x-.4, x+.4, D-.7, D+.2, .3, H, m["bv"])); p.append(pave(x-.28, x+.28, -D-.9, D, H-.35, H+.3, m["by"]))
        for s in (-1, 1): p.append(barre((x, -D+.2, H-2.1), (x+s*1.7, -D+.2, H-.4), .34, .4, m["laqueV"]))  # aisseliers
        p.append(pave(x-.16, x+.16, -D+.5, D-.5, .5, 3.1, m["py"])); p.append(pave(x-.3, x+.3, -D+.2, D-.2, 3.05, 3.45, m["by"]))  # cloison basse
    p.append(pave(-L-.4, L+.4, -D-.15, -D+.55, H-.4, H+.35, m["laque"]))
    for a, b in zip(X, X[1:]):
        c = (a+b)/2; p += [pave(c-1.5, c+1.5, D-.5, D-.3, 6.4, 8.5, m["bv"])]; lum.append(pave(c-1.25, c+1.25, D-.56, D-.44, 6.65, 8.25, m["creme"]))
        for k in (-1, 0, 1): p.append(pave(c+k*.62-.07, c+k*.62+.07, D-.66, D-.5, 6.6, 8.3, m["bv"]))
        p.append(pave(c-1.3, c+1.3, D-.66, D-.5, 7.4, 7.54, m["bv"]))
        # litière, râtelier garni
        p.append(tour("litiere", [(2.5, 0), (2.35, .28), (1.3, .5), (.2, .55)], m["paille"], 11, (c, .2, .48), forme=lambda q, r, z: (r*(1.12+.1*sin(q*3+c)), z))); paille_eparse(p, m["paille"], a+.8, b-.8, -D+.8, D-1.2, .55, 9, R)
        for k in range(6): p.append(barre((c-1.9+k*.76, D-.5, 2.4), (c-1.9+k*.76, D-1.5, 4.5), .13, .13, m["bcv"]))
        p.append(barre((c-2.2, D-1.5, 4.5), (c+2.2, D-1.5, 4.5), .22, .22, m["bcv"])); p.append(pave(c-1.8, c+1.8, D-1.1, D-.4, 3, 4.9, m["paille"], bis=.25))
        noren(p, m, (c, -D-.05, H-.4), 5.4, 1.35, 4, "indigo" if round(c) % 2 else "rouge")
    for x in X[1:-1]: lampion(p, lum, (x, -D-1.5, H-1.9), .62, 1.35, m["orange"], m["noir"], 8, 4, attache=.8)
    deuxpans(p, L+1.6, D+3.0, H+.3, 4.6, .9, m["tuile"], m["couvre"], m["faite"], m["by"], m["laque"], creux=.45, pas=1.25, r=.3, nu=8, nt=4, ep=.34, chev=2.4, tchev=.34)
    for s in (-1, 1): pignon(p, m, s*(L-.2), D+2.6, H+.3, 4.4, .45, "x", s, "platre")
    # lanterneau : petit toit au milieu du faîtage
    z = H+4.4; p.append(pave(-5.2, 5.2, -1.5, 1.5, z-1.2, z+1.7, m["platre"]))
    for s in (-1, 1):
        lum.append(pave(-4.7, 4.7, *sorted((s*1.5, s*1.6)), z+.4, z+1.4, m["creme"]))
        for k in range(9): p.append(pave(-4.7+k*1.175-.12, -4.7+k*1.175+.12, *sorted((s*1.5, s*1.72)), z+.2, z+1.6, m["bv"]))
    deuxpans(p, 6.2, 2.9, z+1.5, 2.2, .7, m["rtuile"], m["rcouvre"], m["rfaite"], m["by"], m["laque"], creux=.4, pas=1.2, r=.26, nu=6, nt=3, ep=.28, l=.7, hh=.6)
    for s in (-1, 1): oni(p, (s*6.5, 0, z+4.2), (s, 0, 0), .55, m["or"]); oni(p, (s*(L+2), 0, H+5.9), (s, 0, 0), .8, m["faite"])
    sortir("AbriEtable", p, lum)

def portail():
    """Portail couvert, passage de 10 studs, façade vers -y."""
    A.vider(); m = palette(); p, lum = [], []; H = 10
    m["laqueV"] = M("laqueV", A.LAQUE, motif=veines("z"), usure=.35, bas=A.LAQUE_OMBRE, hauteur=(-3, 9))
    for s in (-1, 1):
        x = s*5.9; p += caillou("base", 1.15, .8, m["pierre"], (x, 0, 0), 8+s, cotes=9); p.append(tour("pilier", [(.78, .7), (.74, 2), (.68, H)], m["laqueV"], 12, (x, 0, 0)))
        p.append(tour("gaine", [(.9, .75), (.95, 1.1), (.92, 2.3), (.75, 2.5)], m["noir"], 12, (x, 0, 0))); p.append(tour("jonc", [(.8, 2.5), (1.0, 2.56), (1.0, 2.8), (.8, 2.86)], m["or"], 12, (x, 0, 0)))
        for d in (-1, 1): p.append(barre((x, d*1.9, 0), (x, d*.5, 6.6), .5, .5, m["bv"])); p.append(pave(x-.4, x+.4, *sorted((d*1.5, d*2.4)), 0, .45, m["pierre"], bis=.08))
        p.append(pave(x-.24, x+.24, -2.6, 2.6, H-1.1, H-.5, m["by"])); lampion(p, lum, (s*4.0, -1.2, H-2.9), .85, 1.9, m["orange"], m["noir"], 8, 4, attache=.8)
    for z, l, h in ((H-2.3, 7.2, .7), (H-.2, 7.9, .9)): p.append(pave(-l, l, -.42, .42, z-h/2, z+h/2, m["laque"], bis=.06)); [p.append(pave(*sorted((s*l, s*(l+.2))), -.5, .5, z-h/2-.08, z+h/2+.08, m["or"])) for s in (-1, 1)]
    p += [pave(-1.5, 1.5, -.95, -.5, H-2.75, H+.55, m["noir"], bis=.06), pave(-1.25, 1.25, -1.05, -.9, H-2.5, H+.3, m["creme"])]; p.append(kanji("獣", 2.3, .14, m["encre"], (0, -1.1, H-1.1), gras=.012))
    p += corde("shimenawa", [(-5+i*10/30, -.75, H-2.9-.9*sin(pi*i/30)) for i in range(31)], lambda t: .16+.2*sin(pi*t), m["paille"], pas=2, brins=2, cotes=6)
    deuxpans(p, 9.4, 3.9, H+.3, 3.1, 1.0, m["tuile"], m["couvre"], m["faite"], m["by"], m["laque"], creux=.4, pas=1.15, r=.28, nu=8, nt=4, ep=.32, chev=1.5, tchev=.32)
    for s in (-1, 1): pignon(p, m, s*7.4, 3.4, H+.3, 2.9, .4, "x", s, "platre"); oni(p, (s*9.9, 0, H+5.0), (s, 0, 0), .75, m["or"])
    sortir("AbriPortail", p, lum)

def muret():
    """Muret de 8 studs : pierres, enduit, chapeau de tuiles."""
    A.vider(); m = palette(); p = []; R = random.Random(9); L = 4
    for z0, z1, n in ((0, .62, 4), (.6, 1.15, 5)):
        c = [-L]+[-L+2*L*i/n+R.uniform(-.3, .3) for i in range(1, n)]+[L]
        for a, b in zip(c, c[1:]): p.append(pave(a+.03, b-.03, -.62-R.uniform(0, .1), .62+R.uniform(0, .1), z0, z1, m["pierre"], bis=.1))
    p.append(pave(-L, L, -.42, .42, 1.1, 3.2, m["platre"]))
    for x in (-L+.28, 0): p.append(pave(x-.28, x+.28, -.54, .54, 1.1, 3.3, m["bv"]))
    p.append(pave(-L, L, -.5, .5, 3.0, 3.35, m["bx"]))
    for s in (-1, 1): pan(p, lambda u, t, s=s: Vector((s*u*L, -s*1.25*(1-t), 3.3+.85*courbe_toit(t, .3))), L, L, m["tuile"], m["couvre"], pas=.8, r=.2, nu=1, nt=2, ep=.2)
    p.append(pave(-L, L, -.3, .3, 4.1, 4.5, m["faite"], bis=.08)); sortir("AbriMur", p, tex=512)

def socle():
    """Rond d'herbe bordé de pierres où se tient une créature."""
    A.vider(); m = palette(); p = []; R = random.Random(2); n = 11
    m["herbe"] = M("herbe", A.rgb(128, 168, 82), trait=0, usure=0, ao=.3, motif=lambda N, c: N.mel(N.seuil(N.bruit(1.6, 2), .55), N.mel(N.seuil(N.bruit(.9, 2), .5), c, A.rgb(108, 148, 72)), A.rgb(170, 196, 104)))
    p.append(tour("herbe", [(3.0, .1), (2.95, .62), (1.8, .78), (.1, .84)], m["herbe"], 18))
    for i in range(n):
        a = 2*pi*i/n; l = 2*pi*3.2/n; h = R.uniform(.62, .84); e = R.uniform(.42, .55)
        p.append(pave(-l/2+.05, l/2-.05, -e, e, 0, h, m["pierre"], Matrix.Rotation(a, 4, "Z") @ Matrix.Translation((0, -3.2, 0)) @ Matrix.Rotation(R.uniform(-.06, .06), 4, "Z"), bis=.14))
    paille_eparse(p, m["paille"], -1.6, 1.6, -1.6, 1.6, .8, 4, R)
    for k in range(9):
        a = R.uniform(0, 6.28); r = R.uniform(2, 2.8)
        for d in range(4): q = a+d*.09; p.append(barre((r*cos(q), r*sin(q), .5), (r*cos(q)*1.06+R.uniform(-.1, .1), r*sin(q)*1.06, 1.15+R.uniform(0, .3)), .1, .03, m["vert"]))
    sortir("AbriSocle", p, tex=512)

def foin():
    """Coin du foin : bottes empilées, mangeoire pleine, seau, fourche."""
    A.vider(); m = palette(); p = []; R = random.Random(6)
    for x, y, z, a in ((-2.6, 1.4, 0, .05), (1.0, 1.5, 0, -.06), (-.8, 1.5, 1.65, .12), (-2.9, -.9, 0, 1.5)): botte(p, m, x, y, z, a)
    paille_eparse(p, m["paille"], -4.4, 4, -3, 2.6, 0, 34, R)
    T = Matrix.Translation((2.2, -1.9, 0)) @ Matrix.Rotation(-.12, 4, "Z")  # mangeoire
    for s in (-1, 1): p.append(pave(-2.3, 2.3, *sorted((s*.62, s*.82)), .55, 1.6, m["px"], T)); p.append(pave(*sorted((s*2.2, s*2.42)), -.95, .95, 0, 1.75, m["bv"], T, bis=.04))
    p += [pave(-2.2, 2.2, -.7, .7, .5, .7, m["bx"], T), pave(-2.15, 2.15, -.62, .62, .7, 1.4, m["vert"], T)]
    for i in range(9): p += caillou("fruit", .26, .42, m["orange"] if i % 3 else m["rouge"], T @ Vector((-1.8+i*.45, R.uniform(-.3, .3), 1.35)), i, cotes=7, biseau=0)
    p.append(tour("seau", [(.52, 0), (.66, 1.05), (.58, 1.05), (.5, .8), (.05, .8)], m["bcv"], 10, (-1.2, -2.5, 0))); p.append(tour("cercle", [(.57, .3), (.63, .32), (.65, .48), (.6, .5)], m["noir"], 10, (-1.2, -2.5, 0)))
    p.append(barre((3.4, .3, 0), (3.0, 1.9, 6), .2, .2, m["bcv"])); [p.append(barre((3.0+d*.3, 1.9, 6), (2.95+d*.42, 2.2, 7.2), .1, .1, m["noir"])) for d in (-1, 0, 1)]; p.append(barre((2.6, 1.9, 6), (3.4, 1.9, 6), .16, .16, m["noir"]))
    sortir("AbriFoin", p, tex=512)
for x in (sys.argv[1:] or ["etable", "portail", "muret", "socle", "foin"]): globals()[x]()
