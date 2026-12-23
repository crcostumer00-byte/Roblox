"""Morceaux de maison communs : murs a colombages, fenetres allumees, volets, noren, enseignes, balcons."""
from deco import *
def planches(axe, pas=1.0, larg=.09):
    """Joints de planches peints. axe : 'x','y' (planches debout) ou 'z' (bardage)."""
    i = "xyz".index(axe); v = veines("x" if axe == "z" else "z", .7)
    def f(N, c): return N.mel(lignes(N, N.math("ADD", N.axes()[i], 100.0), pas, larg), v(N, c), EC)
    return f
def platre(N, c):   # enduit tache, eclats
    c = N.mel(N.seuil(N.bruit(.35, 3), .54, .02), c, A.rgb(206, 146, 108)); return N.mel(N.seuil(N.bruit(1.7, 2, (1, 1, .5)), .66, .01), c, A.rgb(182, 118, 96))
def palette():
    q = dict(haut=A.rgb(96, 50, 90)); m = {}
    m["bv"] = M("bv", A.BOIS_SOMBRE, motif=veines("z", .6), bas=A.rgb(150, 82, 48), hauteur=(0, 14)); m["bx"] = M("bx", A.BOIS_SOMBRE, motif=veines("x", .6)); m["by"] = M("by", A.BOIS_SOMBRE, motif=veines("y", .6))
    m["bc"] = M("bc", A.BOIS_CHAUD, motif=veines("x", .62)); m["bcv"] = M("bcv", A.BOIS_CHAUD, motif=veines("z", .62))
    m["px"] = M("px", A.BOIS_CHAUD, motif=planches("x"), bas=A.rgb(190, 112, 58), hauteur=(0, 13), usure=.2); m["py"] = M("py", A.BOIS_CHAUD, motif=planches("y"), bas=A.rgb(190, 112, 58), hauteur=(0, 13), usure=.2)
    m["pz"] = M("pz", A.rgb(128, 70, 52), motif=planches("z", .8), usure=.2)
    m["platre"] = M("platre", PLATRE, motif=platre, bas=A.SABLE_CHAUD, haut=A.rgb(178, 108, 124), hauteur=(2, 26), usure=0, ao=2.0)
    m["tuile"] = M("tuile", A.TUILE, motif=rangs(1.25, .15), trait=.0, usure=0, ao=1.2, haut=A.rgb(84, 58, 128), hauteur=(8, 30)); m["couvre"] = M("couvre", A.rgb(74, 58, 122), motif=rangs(1.25, .15), trait=0, usure=0, ao=.5)
    m["faite"] = M("faite", A.TUILE_CLAIRE, trait=.05, usure=.5); m["rtuile"] = M("rtuile", A.rgb(150, 44, 50), motif=rangs(1.1, .14), trait=0, usure=0); m["rcouvre"] = M("rcouvre", A.rgb(176, 58, 52), motif=rangs(1.1, .14), trait=0, usure=0, ao=.5); m["rfaite"] = M("rfaite", A.rgb(196, 78, 60), trait=.05, usure=.4)
    m["laque"] = M("laque", A.LAQUE, usure=.4); m["noir"] = M("noir", NOIRE, usure=.4); m["or"] = M("or", OR, trait=.03, usure=0); m["pierre"] = M("pierre", A.PIERRE_CHAUDE, motif=fissures(.5), trait=.05, bas=A.rgb(136, 86, 90), hauteur=(0, 1.5))
    m["indigo"] = M("indigo", A.rgb(74, 54, 138), trait=.03, usure=0, ao=.6); m["rouge"] = M("rouge", LAQUE2, trait=.03, usure=0, ao=.6); m["creme"] = M("creme", A.CREME, trait=0, usure=0, ao=.2); m["encre"] = M("encre", EC, trait=0, ombrage=False, pinceau=0, usure=0)
    m["orange"] = M("orange", A.rgb(226, 110, 44), trait=0, ombrage=False, usure=0, ao=.3); m["paille"] = M("paille", PAILLE, trait=0, usure=0, ao=.4); m["vert"] = M("vert", A.MOUSSE, trait=0, usure=0, motif=lambda N, c: N.mel(N.seuil(N.bruit(3, 2), .52), c, A.rgb(134, 142, 70)))
    m["ombre"] = M("ombre", A.rgb(58, 30, 44), trait=0, usure=0, pinceau=0)
    return m
class Mur:
    """Facade en repere local : a le long du mur, b vers l'exterieur, z. cote : 'f' face, 'd' droite, 'g' gauche, 'a' arriere."""
    def __init__(s, p, lum, m, cote, dist):
        s.p, s.l, s.m, s.cote = p, lum, m, cote
        s.M = {"f": Matrix(((1, 0, 0, 0), (0, -1, 0, -dist), (0, 0, 1, 0), (0, 0, 0, 1))), "d": Matrix(((0, 1, 0, dist), (1, 0, 0, 0), (0, 0, 1, 0), (0, 0, 0, 1))),
               "g": Matrix(((0, -1, 0, -dist), (-1, 0, 0, 0), (0, 0, 1, 0), (0, 0, 0, 1))), "a": Matrix(((-1, 0, 0, 0), (0, 1, 0, dist), (0, 0, 1, 0), (0, 0, 0, 1)))}[cote]
        s.h = m["bx"] if cote in "fa" else m["by"]; s.pl = m["px"] if cote in "fa" else m["py"]
    def pt(s, a, b, z): return s.M @ Vector((a, b, z))
    def pave(s, a0, a1, b0, b1, z0, z1, mat, bis=0): o = pave(a0, a1, b0, b1, z0, z1, s.m[mat] if isinstance(mat, str) else mat, s.M, bis, dos=b0 > .13 or bis > 0); s.p.append(o); return o
    def barre(s, a0, z0, a1, z1, l, e, mat, b=0): o = barre(s.pt(a0, b, z0), s.pt(a1, b, z1), l, e, mat, bis=0); s.p.append(o); return o
    def poteaux(s, xs, z0, z1, l=.7, e=.45): [s.pave(x-l/2, x+l/2, -.05, e, z0, z1, "bv") for x in xs]
    def lisse(s, a0, a1, z, h=.6, e=.55): s.pave(a0, a1, -.05, e, z-h/2, z+h/2, s.h)
    def fen(s, a, z, w, h, nx=3, nz=2, volets=None, appui=True, cadre="bcv", men=.13):
        """Fenetre allumee, base au niveau z, centree en a."""
        q = pave(a-w/2, a+w/2, 0, .10, z, z+h, s.m["creme"], s.M, nom="vitre"); s.l.append(q); c = .28; H = s.m["bc"] if s.cote in "fa" else s.h
        s.pave(a-w/2-c, a-w/2, 0, .42, z-c, z+h+c, cadre, .04); s.pave(a+w/2, a+w/2+c, 0, .42, z-c, z+h+c, cadre, .04); s.pave(a-w/2-c-.12, a+w/2+c+.12, 0, .5, z+h, z+h+c, H, .04)
        s.pave(a-w/2-c-(.25 if appui else 0), a+w/2+c+(.25 if appui else 0), 0, .75 if appui else .42, z-c, z, H, .04)
        for i in range(1, nx): x = a-w/2+w*i/nx; s.pave(x-men/2, x+men/2, .08, .24, z, z+h, "bv")
        for i in range(1, nz): y = z+h*i/nz; s.pave(a-w/2, a+w/2, .08, .2, y-men/2, y+men/2, s.h)
        if volets:       # volets de planches ouverts, avec traverses
            for d in (-1, 1):
                x0, x1 = sorted((a+d*(w/2+c+.05), a+d*(w/2+c+.05+volets))); s.pave(x0, x1, .12, .32, z-.1, z+h+.1, s.pl, .03)
                for y in (z+h*.18, z+h*.8): s.pave(x0+.06, x1-.06, .3, .42, y-.12, y+.12, s.h)
    def treillis(s, a0, a1, z0, z1, pas=.55, e=.3, mat="bv", fond=True):
        """Claire-voie de lattes (koshi) sur fond allume."""
        if fond: s.l.append(pave(a0, a1, 0, .08, z0, z1, s.m["creme"], s.M, nom="vitre"))
        n = max(2, round((a1-a0)/pas)); [s.pave(a0+(a1-a0)*i/n-.085, a0+(a1-a0)*i/n+.085, .06, e, z0, z1, mat) for i in range(1, n)]
        for k in (.33, .72): z = z0+(z1-z0)*k; s.pave(a0, a1, .05, e+.06, z-.1, z+.1, s.h)
    def porte(s, a, z0, w, h, vantaux=2):
        """Porte coulissante : panneau de papier allume en haut, planches en bas."""
        for i in range(vantaux):
            x0 = a-w/2+w*i/vantaux; x1 = x0+w/vantaux; e = .1*(i % 2); zb = z0+h*.36
            s.l.append(pave(x0+.2, x1-.2, e, e+.1, zb, z0+h-.2, s.m["creme"], s.M, nom="vitre")); s.pave(x0, x1, e, e+.12, z0, zb, s.pl)
            for q0, q1 in ((x0, x0+.24), (x1-.24, x1)): s.pave(q0, q1, e, e+.3, z0, z0+h, "bcv")
            for y in (z0+.12, zb, z0+h-.12): s.pave(x0+.2, x1-.2, e, e+.28, y-.12, y+.12, s.h)
            for k in (1, 2): x = x0+.2+(x1-x0-.4)*k/3; s.pave(x-.055, x+.055, e+.08, e+.2, zb, z0+h-.2, "bv")
            for k in (1, 2, 3): y = zb+(z0+h-.2-zb)*k/4; s.pave(x0+.2, x1-.2, e+.08, e+.19, y-.05, y+.05, s.h)
            s.pave((x1-.42) if i == 0 else x0+.28, (x1-.28) if i == 0 else x0+.42, e+.1, e+.34, zb-.9, zb-.2, "or")
    def croix(s, a0, a1, z0, z1, b=.12, l=.34):
        s.barre(a0, z0, a1, z1, l, .3, s.m["bcv"], b); s.barre(a0, z1, a1, z0, l, .3, s.m["bcv"], b)
def noren(p, m, c, w, h, pans=4, tissu="indigo", texte=None):
    """Rideau de boutique fendu, legerement souleve. c = milieu de la tringle (face -Y)."""
    x, y, z = c; p.append(pave(x-w/2-.3, x+w/2+.3, y-.09, y+.09, z-.09, z+.09, m["bc"])); l = w/pans
    for i in range(pans):
        x0 = x-w/2+i*l+.03; x1 = x0+l-.06; hh = h*(1+.06*((i*7) % 3-1)); an = []
        for j in range(4):
            t = j/3; dy = -.22*sin(t*2.6+i)*t-.12*t; an.append([(x0+.05*t*(i % 2), y+dy-.04, z-hh*t), (x1-.05*t, y+dy-.04-.10*t, z-hh*t), (x1-.05*t, y+dy+.04-.10*t, z-hh*t), (x0+.05*t*(i % 2), y+dy+.04, z-hh*t)])
        p.append(lofte("noren", an, m[tissu]))
    if texte:
        n = len(texte)
        for i, ch in enumerate(texte): p.append(kanji(ch, min(h*.78, w/n*.8), .12, m["creme"], (x+(i-(n-1)/2)*w/n, y-.44, z-h*.52), gras=.01, res=1))
def enseigne(p, m, c, w, h, texte, cote="f", fond="bcv", tint="encre", cadre="noir", taille=None):
    """Panneau vertical ; cote 'f' de face, 'l' perpendiculaire a la rue (lisible des deux cotes)."""
    q = [pave(-w/2, w/2, -.16, .16, -h/2, h/2, m[fond], bis=.05)]
    for s in (-1, 1): q += [pave(s*w/2-.14, s*w/2+.14, -.24, .24, -h/2-.1, h/2+.1, m[cadre], bis=.04), pave(-w/2-.25, w/2+.25, -.26, .26, s*h/2-.15, s*h/2+.15, m[cadre], bis=.04)]
    q.append(A.profil("chapeau", [(-w/2-.5, h/2+.1), (w/2+.5, h/2+.1), (w/2+.3, h/2+.35), (0, h/2+.75), (-w/2-.3, h/2+.35)], .8, m["faite"], 0))
    n = len(texte); T = taille or min(w*.82, h/n*.86)
    for i, ch in enumerate(texte):
        z = h/2-(i+.5)*h/n
        if cote == "f": q.append(kanji(ch, T, .44, m[tint], (0, 0, z), gras=.012, res=1)); continue
        for tour_ in (0, pi):      # un texte par face, sinon il se lit a l'envers de l'autre cote
            o = kanji(ch, T, .12, m[tint], (0, -.17, z), gras=.012, res=1); o.data.transform(Matrix.Rotation(tour_, 4, "Z")); q.append(o)
    R = Matrix.Translation(c) @ (Matrix.Rotation(-pi/2, 4, "Z") if cote == "l" else Matrix())
    for o in q: o.data.transform(R)
    p += q
def balcon(p, m, a0, a1, y0, y1, z, h=2.2, mat="laque", pas=1.6, lam=None, lum=None, retours=True):
    """Balcon : plancher, consoles, garde-corps ; y0 cote mur (> y1 cote rue)."""
    p.append(pave(a0, a1, y1, y0, z-.35, z, m["bx"], bis=.06)); n = max(2, round((a1-a0)/3.4))
    for i in range(n+1):
        x = a0+.3+(a1-a0-.6)*i/n; p.append(pave(x-.18, x+.18, y1-.3, y0, z-.75, z-.35, m["by"])); p.append(pave(x-.19, x+.19, y1+.05, y1+.43, z, z+h+.25, m[mat], bis=.05)); p.append(tour("pomme", [(.12, 0), (.25, .06), (.25, .16), (.2, .28), (.03, .5)], m["or"], 6, (x, y1+.24, z+h+.22)))
    for q, e in ((h-.1, .17), (h*.62, .10), (.35, .12)): p.append(pave(a0-.35, a1+.35, y1+.24-e, y1+.24+e, z+q-e, z+q+e, m[mat]))
    k = max(3, round((a1-a0)/pas*2)); [p.append(pave(a0+(a1-a0)*i/k-.06, a0+(a1-a0)*i/k+.06, y1+.18, y1+.30, z+.35, z+h*.62, m[mat])) for i in range(1, k)]
    if retours:
        for x in (a0+.3, a1-.3):
            for q, e in ((h-.1, .17), (h*.62, .10), (.35, .12)): p.append(pave(x-e, x+e, y1+.2, y0, z+q-e, z+q+e, m[mat]))
            for i in (1, 2): y = y1+(y0-y1)*i/3; p.append(pave(x-.06, x+.06, y-.06, y+.06, z+.35, z+h*.62, m[mat]))
def pignon(p, m, x, ey, z, h, creux, axe, sens, mat="platre", bas=0, demi=None, lev=0, dos=0, u=0):
    """Mur triangulaire sous un toit a deux pans (memes ey, z, h, creux). x = position le long du faite."""
    # demi : demi-largeur du mur ; lev, dos, u : memes relevements que le toit, a l'abscisse u du faite
    n = 7; d0 = demi or ey; w = abs(u)**3; H = lambda t: z+h*courbe_toit(t, creux)+lev*w*(1-t)**1.5+dos*w*t-.38
    q = [(-d0*(1-i/n), H(1-d0*(1-i/n)/ey)) for i in range(n+1)]; q = q+[(-a, b) for a, b in reversed(q[:-1])]; z0 = min(b for a, b in q)-bas; q = [(a, max(b, z0)) for a, b in q]
    if bas: q = [(-ey, z0)]+q+[(ey, z0)]
    f = (lambda a, b, d: Vector((x+d*sens, a, b))) if axe == "x" else (lambda a, b, d: Vector((a, x+d*sens, b)))
    p.append(lofte("pignon", [[f(a, b, d) for a, b in q] for d in (-.3, 0)], m[mat])); return f
