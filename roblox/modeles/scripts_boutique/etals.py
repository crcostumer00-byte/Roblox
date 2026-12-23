from outils import *
R = random.Random(11)
def rayures(c2, pas=2.0, frange=None):
    def f(N, c):
        g = N.math("FRACT", N.math("DIVIDE", attribut(N, "rang"), pas)); c = N.mel(N.math("MULTIPLY", N.seuil(g, .5, .015), 1.0), c, c2)
        l = N.math("ABSOLUTE", N.math("SUBTRACT", N.bruit(1.1, 1, (1, .5, .5)), .5)); return N.mel(N.math("MULTIPLY", N.math("SUBTRACT", 1.0, N.seuil(l, .02, .012)), .35), c, A.ENCRE_CHAUDE)
    return f
def toile(nom, prof, x0, x1, mat, m=25, creux=.16, points=(), feston=0):
    """bache tendue : prof = [(y, z)...] d'arriere en avant, les 'feston' derniers points pendent en languettes."""
    L = Lot(); n = len(prof); P = []; rg = []
    for i in range(m):
        t = i/(m-1); x = x0+(x1-x0)*t; s = abs(sin(t*pi*3)); col = []
        for j, (y, z) in enumerate(prof):
            u = j/(n-1); d = creux*(1-s)*0+creux*s*sin(pi*min(1, u*1.0))*.9
            w = .05*sin(i*1.7+j)*(u > .1); dz = 0
            if feston and j == n-1: dz = .30*abs(sin(t*pi*(m-1)/2+0))**.6-.30
            col.append((x+(.03*sin(j*2.1) if 0 < i < m-1 else 0), y+w*.5, z-d+dz+w*.4)); rg.append(x)
        P.append(col)
    L.grille(P, rang=rg, envers=True); o = L.objet(nom, mat); s = o.modifiers.new("s", "SOLIDIFY"); s.thickness = .07; s.offset = 0; return o
def etabli(W, D, H, y=0, mat="clairx", jupe=None):
    """comptoir en planches : plateau, cadre, panneaux, plinthe."""
    L = Lot(); V = Lot(); F = Lot(); C = Lot()
    for i in range(5): L.boite((R.uniform(-.06, .06), y-D/2-.1+(D+.2)*(i+.5)/5, H-.11), (W+.5+R.uniform(-.15, .15), (D+.2)/5-.03, .22), teinte=R.random(), b=.03)
    n = 13
    for i in range(n): x = -W/2+(W)*(i+.5)/n; V.boite((x, y-D/2+.12+R.uniform(-.015, .015), H/2-.1), (W/n-.03, .14, H-.3), teinte=R.random(), b=.02)
    for s in (-1, 1):
        for i in range(4): V.boite((s*(W/2-.1), y-D/2+.3+(D-.3)*(i+.5)/4, H/2-.1), (.14, (D-.3)/4-.03, H-.3), teinte=R.random(), b=.02)
        for yy in (-D/2+.08, D/2-.08): C.boite((s*(W/2-.05), y+yy, H/2-.1), (.34, .34, H-.2), teinte=.7, b=.04)
    for z in (.2, H-.42): F.boite((0, y-D/2+.0, z), (W+.1, .16, .26), teinte=.5, b=.03); F.boite((0, y-D/2+.02, z), (W+.1, .1, .2))
    F.boite((0, y+D/2-.4, H*.45), (W-.4, .7, .14), teinte=.3)
    return [L.objet("plateau", M(mat)), V.objet("panneaux", M("bois")), F.objet("lisses", M("sombrex")), C.objet("coins", M("sombre"))]
def charpente(xs, yf, yb, hf, hb, zf, zb, r=.17, faite=None):
    """quatre bambous plantes, traverses brelees. zf, zb : hauteur des traverses avant et arriere."""
    B = M("bambou"); K = M("lien"); o = []; X = xs[1]
    for i, (x, y, h) in enumerate(((xs[0], yf, hf), (xs[1], yf, hf*.985), (xs[0], yb, hb), (xs[1], yb, hb*1.015))):
        d = .06*(-1)**i; o.append(bambou([(x, y, 0), (x+d*.5, y, h*.5), (x-d, y, h)], r, B, 1.75, 8, i+3)); z = zf if y == yf else zb
        o.append(noeud_croix((x, y-r*.9, z), r*1.12, K, .062)); o.append(ligature((x, y, .5), (0, 0, 1), r*1.05, K, 3, .055, 7))
    for z, y, g in ((zf, yf, 21), (zb, yb, 22)): o.append(bambou([(xs[0]-.75, y-r*1.8, z-.06), (0, y-r*1.8, z+.05), (xs[1]+.75, y-r*1.8, z-.04)], r*.86, B, 1.9, 8, g))
    for i, x in enumerate(xs): s = -1 if i == 0 else 1; o.append(bambou([(x+s*r*1.8, yf-.7, zf+(zf-zb)*.7/(yb-yf)+.12), (x+s*r*1.8, yb+.6, zb+.12+(zb-zf)*.6/(yb-yf))], r*.8, B, 1.6, 8, 31+i))
    return o
def banniere(x, y, z, w, h, texte, mat="rouge", rot=0, taille=.8):
    """nobori etroit pendu a une barre."""
    L = Lot(); m = 9; P = [[(-w/2+w*i/4+.03*sin(j*1.3+i), -.05*sin(j*.9+i*.5)*(j/m), -h*j/(m-1)) for j in range(m)] for i in range(5)]; L.grille(P, envers=True); t = L.objet("banniere", M(mat)); s = t.modifiers.new("s", "SOLIDIFY"); s.thickness = .06; s.offset = 0
    T_ = Lot(); T_.fil([(-w/2-.15, 0, .06), (w/2+.15, 0, .06)], .05, 6); T_.fil([(-w/2, 0, .06), (0, 0, .38), (w/2, 0, .06)], .02, 4); D = Lot(); D.boite((0, -.045, -h+.12), (w-.05, .05, .1)); D.boite((0, -.045, -.12), (w-.05, .05, .06))
    q = T3(x, y, z) @ R3(z=rot); return pose([t, T_.objet("barre", M("sombrex")), D.objet("lisere", M("or_"))], q)+[sans_contour(pose([plat(kanji(texte, taille, .05, M("creme"), (0, -.1, -h/2+.02), vertical=True, res=1, gras=.008))], q))[0]]
def tablier(w, h, x, y, z, mat, texte=None, taille=1.2, bandes=()):
    """toile drapee devant le comptoir, bas en festons, passepoil dore, grand texte."""
    m = 25; L = Lot(); f = lambda i, j: Vector((x-w/2+w*i/(m-1), y-.05-.07*(1+sin(i*pi/2))*(j/4)**.7, z-h*j/4*(1-.07*(1-abs(((i % 8)-4)/4))) ))
    P = [[f(i, j) for j in range(5)] for i in range(m)]; L.grille(P, envers=True); G = Lot(); G.fil([P[i][4]+Vector((0, -.03, .05)) for i in range(m)], .05, 4); G.fil([P[i][0]+Vector((0, -.04, -.10)) for i in range(m)], .045, 4)
    o = [L.objet("tablier", mat), G.objet("passepoil", M("or_"))]
    if texte: k = plat(kanji(texte, taille, .04, M("creme"), (x, y-.24, z-h*.48), res=1, gras=.01)); o.append(sans_contour(k))
    n = len(texte or "")*taille/2+.7; C = Lot()
    for s in (-1, 1):
        for r in (.46, .30): C.fil([(x+s*(n+.35)+r*cos(a*pi/8), y-.22, z-h*.48+r*sin(a*pi/8)) for a in range(17)], .045, 4)
    o.append(sans_contour(C.objet("cercles", A.matiere("cremeT", A.CREME, trait=0, ombrage=False, ao=.02)))); return o
def nourriture():
    neuf(4); XS = (-5.7, 5.7); o = charpente(XS, -2.75, 2.75, 8.0, 9.3, 7.35, 8.75); o += etabli(10.4, 3.4, 3.1, -.5)
    o.append(toile("toile", [(3.35, 9.15), (2.0, 8.82), (.6, 8.42), (-.9, 7.95), (-2.4, 7.62), (-3.5, 7.52), (-3.62, 7.2), (-3.66, 6.75)], -6.5, 6.5, A.matiere("toileA", A.LAQUE, motif=rayures(A.CREME, 2.17), trait=.03, ao=1.0, encre=A.ENCRE_CHAUDE), 27, feston=1))
    o += tablier(9.4, 1.75, 0, -2.34, 2.72, M("rouge"), "うまい", 1.15)
    Z = 3.1; N_ = Lot(); G = Lot(); Bz = Lot(); V = Lot(); Dk = Lot(); Cr = Lot(); S = Lot()
    # rechaud : bac de fonte, braises, grille, brochettes yakitori
    x0 = -3.1; Bz.boite((x0, -.9, Z+.35), (3.3, 1.35, .5), b=.05); Bz.boite((x0, -.9, Z+.62), (3.5, 1.5, .12), b=.03)
    for sx in (-1, 1):
        for sy in (-1, 1): Bz.boite((x0+sx*1.45, -.9+sy*.5, Z+.08), (.25, .25, .16))
    br = Lot(); br.grille([[(x0-1.5+3*i/12, -1.42+1.04*j/4, Z+.70+R.uniform(-.03, .05)) for j in range(5)] for i in range(13)])
    for i in range(9): G.fil([(x0-1.6+3.2*i/8, -1.6, Z+.80), (x0-1.6+3.2*i/8, -.2, Z+.80)], .02, 3)
    cu = A.matiere("viande", A.rgb(168, 78, 40), motif=nuance(A.rgb(116, 50, 38), 1, deuxtons(A.rgb(232, 142, 66), 3.4, .56)), trait=0, ao=.3); neg = A.matiere("negi", A.rgb(176, 184, 96), motif=nuance(A.rgb(236, 226, 160), 1), trait=0, ao=.2); Vi = Lot(); Ne = Lot()
    for i in range(6):
        x = x0-1.35+i*.54; Dk.fil([(x, -1.95, Z+.86), (x, -.1, Z+.95)], .025, 4)
        for j in range(5):
            y = -1.42+j*.27; q = T3(x, y, Z+.90+j*.013) @ R3(R.uniform(-8, 8), R.uniform(-15, 15), R.uniform(-12, 12))
            if j % 2 == 0: Vi.boite((0, 0, 0), (.38, .25, .24), q, teinte=R.random(), b=.08)
            else: Ne.tour([(.10, -.14), (.11, .14)], 7, q @ R3(y=90), .5*(j > 2))
    # plaque a takoyaki 6 x 3 et barquettes
    x1 = .55; Bz.boite((x1, -.95, Z+.16), (2.7, 1.45, .32), b=.05); bo = A.matiere("boules", A.rgb(214, 134, 58), motif=nuance(A.rgb(176, 92, 40), 1, deuxtons(A.rgb(244, 184, 96), 2.6, .55)), trait=0, ao=.3); Bo = Lot(); Sa = Lot(); Nb = Lot()
    def boule(x, y, z, r=.21, sauce=True):
        q = T3(x, y, z) @ R3(R.uniform(-15, 15), R.uniform(-15, 15), R.uniform(0, 90)); Bo.tour([(r*.80, -r*.6), (r, r*.05), (r*.72, r*.7), (r*.2, r)], 7, q, R.random(), bas=False)
        if sauce: Sa.tour([(r*.84+.02, r*.55), (r*.25, r*1.06)], 6, q, bas=False); [Nb.boite((R.uniform(-.09, .09), R.uniform(-.09, .09), r*1.05), (.09, .03, .02), q, (0, 0, R.uniform(0, 180))) for _ in range(1)]
    for i in range(6):
        for j in range(3): boule(x1-1.05+i*.42, -1.38+j*.43, Z+.40, .19, (i+j) % 3 > 0)
    for k, (x, y, rz) in enumerate(((2.75, -1.45, 10), (3.95, -1.55, -8), (3.35, -.75, 4))):
        q = T3(x, y, Z) @ R3(z=rz); w, d, h = .50, .34, .2; v = [(-w*.8, -d*.7, .01), (w*.8, -d*.7, .01), (w*.8, d*.7, .01), (-w*.8, d*.7, .01), (-w*1.1, -d, h), (w*1.1, -d, h), (w*1.1, d, h), (-w*1.1, d, h)]; f = [(3, 2, 1, 0), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]; Cr.met(v, f, q); Cr.met([(a*.96, b*.94, c+.01) for a, b, c in v], [t[::-1] for t in f[1:]]+[(3, 2, 1, 0)][:0]+[(0, 1, 2, 3)], q)
        for i in range(3):
            for j in range(2): p = q @ Vector((-.32+i*.32, -.14+j*.28, .24)); boule(p.x, p.y, p.z, .17)
        Dk.fil([q @ Vector((.1, -.1, .35)), q @ Vector((.28, -.2, .85))], .018, 4)
    # presentoir de dango piques, paniers vapeur
    Pi = Lot(); Pi.boite((3.6, .45, Z+.22), (2.9, .7, .44), b=.04, teinte=.3); dg = [Lot(), Lot(), Lot()]
    for i in range(7):
        x = 2.4+i*.4; a = R.uniform(-5, 5); q = T3(x, .45, Z+.42) @ R3(8, a, 0); Dk.fil([q @ Vector((0, 0, 0)), q @ Vector((0, 0, 1.45))], .024, 4)
        for j in range(3): dg[(j if i % 2 == 0 else 0 if i % 3 else 2)].tour([(.07, -.17), (.18, -.07), (.18, .07), (.07, .17)], 7, q @ T3(0, 0, .55+j*.36))
    for l, c, nn in zip(dg, (A.rgb(244, 140, 170), A.CREME, A.rgb(150, 170, 84)), ("dr", "dc", "dv")): o.append(l.objet("dango", A.matiere(nn, c, trait=0, ao=.3)))
    for k, (x, y, n) in enumerate(((-.4, .55, 3), (1.05, .5, 2))):
        for i in range(n): z = Z+i*.46; S.tour([(.62, z), (.62, z+.40), (.55, z+.40), (.55, z+.30)], 16, T3(x+R.uniform(-.03, .03), y, 0), .3*i); V.tour([(.635, z+.05), (.635, z+.12)], 16, T3(x, y, 0), bas=False, haut=False); V.tour([(.635, z+.29), (.635, z+.36)], 16, T3(x, y, 0), bas=False, haut=False)
        z = Z+n*.46
        if k == 0: S.tour([(.64, z-.04), (.64, z+.08), (.45, z+.2), (.1, z+.26)], 16, T3(x, y, 0), .8); S.tour([(.05, z+.24), (.12, z+.3), (.10, z+.40)], 7, T3(x, y, 0))
        else:
            for a in range(4): cx = [(.0, .0), (.27, .1), (-.2, .22), (-.1, -.27)][a]; dg[1] = Lot(); dg[1].tour([(.24, -.05), (.25, .06), (.17, .2), (.03, .27)], 9, T3(x+cx[0], y+cx[1], z-.12)); o.append(dg[1].objet("dango", bpy.data.materials["dc"]))
    # pots a sauce, louche
    for x, y, r in ((-4.75, .35, .42), (-3.9, .6, .34)): N_.tour([(r*.7, Z), (r, Z+r*.6), (r*.95, Z+r*1.3), (r*.7, Z+r*1.6), (r*.8, Z+r*1.8), (r*.65, Z+r*1.8), (r*.6, Z+r*1.5)], 12, T3(x, y, 0))
    Dk.fil([(-4.75, .35, Z+.5), (-4.45, .2, Z+1.45)], .04, 5)
    # menus pendus sous la traverse avant, lanternes, banniere
    o += banniere(-6.6, -3.1, 6.3, 1.15, 4.3, "串焼", "rouge", 0, 1.05)
    Me = Lot(); lu = []; rl = []
    for i, (x, t) in enumerate(((-3.3, "団子"), (-1.15, "焼鳥"), (1.15, "蛸焼"), (3.3, "饅頭"))):
        a = R.uniform(-3, 3); Me.boite((x, -3.0, 6.05), (.72, .05, 1.5), None, (0, a, 0), b=.02); Me.fil([(x-.0, -3.0, 6.6), (x, -3.0, 7.4)], .02, 4); o.append(grave(t, .60, .03, M("encre"), (x, -3.05, 6.03), (0, a, 0), vertical=True))
    for x in (-4.85, 4.85): a, b = lanterne((x, -3.0, 6.1), .56, 1.2); o += a; lu += b
    o += [N_.objet("pots", M("violet")), G.objet("grille", M("fer")), Bz.objet("fonte", M("noir")), br.objet("braises", A.matiere("braise", A.rgb(255, 122, 40), motif=deuxtons(A.rgb(150, 34, 40), 3.2, .5), trait=0, ombrage=False)), V.objet("liens", M("lien")), Dk.objet("piques", M("clair")), Cr.objet("barquettes", M("clairx"), recalc=False), S.objet("paniers", M("clairx")), Vi.objet("viande", cu), Ne.objet("negi", neg), Bo.objet("boules", bo), Sa.objet("sauce", A.matiere("sauce", A.rgb(92, 36, 38), motif=deuxtons(A.rgb(168, 84, 58), 4, .62), trait=0, ao=.1)), sans_contour(Nb.objet("algue", A.matiere("algue", A.rgb(112, 132, 62), trait=0, ao=.1))), Pi.objet("socle", M("boisx")), Me.objet("menus", M("creme"))]
    fini("EtalA", o, {"": dict(cible=(0, 0, 4.6), distance=27, azimut=24, hauteur=9, perso=(-9.5, -1, 0)), "_detail": dict(cible=(0, -1, 3.9), distance=14.5, azimut=12, hauteur=24, perso=False)}, contour=.04, lisse=40, lueur=lu)

def masque(genre, q, o, D):
    """masque sculpte dans un disque de points ; traits poses sur la surface. D = lots partages (traits, ors...)."""
    f = {"renard": lambda x, z: .30*max(0, 1-(x/.30)**2-((z+.12)/.42)**2), "demon": lambda x, z: .13*max(0, 1-(x/.25)**2-((z-.05)/.2)**2)+.10*max(0, 1-((abs(x)-.3)/.24)**2-((z+.08)/.2)**2), "tengu": lambda x, z: .08*max(0, 1-((abs(x)-.3)/.24)**2-((z+.08)/.2)**2), "okame": lambda x, z: .13*max(0, 1-((abs(x)-.32)/.28)**2-((z+.14)/.27)**2), "chat": lambda x, z: .16*max(0, 1-(x/.27)**2-((z+.2)/.2)**2)}[genre]
    larg = {"renard": lambda z: .60*(1-.42*max(0, -z/.8)), "demon": lambda z: .66*(1-.10*max(0, -z/.8)), "tengu": lambda z: .62*(1-.16*max(0, -z/.8)), "okame": lambda z: .62, "chat": lambda z: .68}[genre]; ht = .82 if genre != "chat" else .66
    def surf(x, z, d=0): k = min(1, (x/larg(z))**2+(z/ht)**2); return Vector((x, -.40*(1-k)**.55-f(x, z)-d, z))
    L = Lot(); n = 18; an = []
    for t in (1.0, .93, .78, .58, .36, .16): an.append([tuple(surf(larg(t*ht*sin(a))*t*cos(a), t*ht*sin(a))) for a in [2*pi*k/n for k in range(n)]])
    v = [p for a in an for p in a]+[tuple(surf(0, 0))]; m = len(an); L.met(v, [(i*n+k, i*n+(k+1) % n, (i+1)*n+(k+1) % n, (i+1)*n+k) for i in range(m-1) for k in range(n)]+[((m-1)*n+k, (m-1)*n+(k+1) % n, m*n) for k in range(n)], q)
    tr = lambda nom, pts, r: D[nom].fil([q @ surf(x, z, .015) for x, z in pts], r, 4); co = lambda nom, pts, r=.05: D[nom].fil([q @ Vector(p) for p in pts], r, 6)
    def tache(nom, cx, cz, a, h, rot=0, d=.02): D[nom].met([surf(cx, cz, d)]+[surf(cx+a*cos(t)*cos(rot)-h*sin(t)*sin(rot), cz+a*cos(t)*sin(rot)+h*sin(t)*cos(rot), d) for t in [2*pi*k/10 for k in range(10)]], [(0, 1+k, 1+(k+1) % 10) for k in range(10)], q)
    for s in (-1, 1):
        if genre in ("renard", "chat"):
            L.met([(s*.12, -.12, ht*.78), (s*.60, -.10, ht*.55), (s*.52, -.05, ht*(1.62 if genre == "renard" else 1.45)), (s*.34, .08, ht*.72)], [(0, 1, 2), (1, 3, 2), (3, 0, 2)] if s > 0 else [(1, 0, 2), (3, 1, 2), (0, 3, 2)], q); D["rouge"].met([(s*.24, -.14, ht*.82), (s*.52, -.13, ht*.72), (s*.50, -.10, ht*(1.42 if genre == "renard" else 1.28))], [(0, 1, 2) if s > 0 else (1, 0, 2)], q)
        if genre == "renard": tache("encre", s*.27, .10, .16, .045, s*.45); tr("rouge", [(s*.12, .02), (s*.26, .18), (s*.44, .27)], [.02, .035, .012]); tr("rouge", [(s*.16, -.30), (s*.34, -.26), (s*.44, -.12)], [.01, .03, .01]); tr("rouge", [(s*.10, .36), (s*.05, .54)], [.035, .01])
        if genre == "demon":
            co("or", [(s*.26, -.22, .62), (s*.34, -.34, .84), (s*.36, -.30, 1.08), (s*.30, -.16, 1.28)], [.13, .11, .07, .015]); tache("or", s*.26, .14, .14, .11, 0, .03); tache("encre", s*.24, .13, .05, .06, 0, .06); tr("encre", [(s*.06, .22), (s*.22, .33), (s*.46, .42)], [.07, .06, .03]); co("creme", [(s*.22, -.36, -.42), (s*.24, -.44, -.28), (s*.23, -.42, -.12)], [.06, .05, .01])
        if genre == "tengu": tache("or", s*.26, .15, .13, .09, 0, .03); tache("encre", s*.25, .14, .05, .055, 0, .05); [tr("creme", [(s*.10, .27+i*.045), (s*.28, .38+i*.06), (s*.48, .36+i*.09)], [.05, .05, .01]) for i in range(2)]; tr("creme", [(s*.05, -.20), (s*.24, -.26), (s*.44, -.18)], [.05, .06, .01])
        if genre == "okame": tr("encre", [(s*.14, .10), (s*.27, .16), (s*.40, .09)], [.015, .04, .015]); tache("encre", s*.24, .42, .10, .055); tache("rose", s*.36, -.14, .13, .12, 0, .015)
        if genre == "chat": tr("encre", [(s*.16, .06), (s*.30, .17), (s*.44, .06)], [.02, .045, .02]); [tr("encre", [(s*.36, -.16-i*.10), (s*.58, -.12-i*.13)], [.02, .008]) for i in range(2)]; tache("rose", s*.44, -.10, .09, .07, 0, .015); tr("encre", [(0, -.24), (s*.10, -.33), (s*.22, -.28)], [.02, .028, .012])
    if genre == "renard": tache("encre", 0, -.24, .07, .05, 0, .03); tr("encre", [(-.16, -.40), (0, -.36), (.16, -.40)], [.012, .025, .012]); tache("rouge", 0, .52, .05, .10)
    if genre == "demon": tr("encre", [(-.34, -.30), (0, -.38), (.34, -.30)], [.03, .07, .03]); tr("creme", [(-.24, -.35), (0, -.41), (.24, -.35)], .025)
    if genre == "tengu": co("tengu", [(0, -.36, .02), (0, -.75, .0), (0, -1.10, .06)], [.13, .10, .085]); tr("encre", [(-.2, -.36), (0, -.40), (.2, -.36)], [.012, .03, .012])
    if genre == "okame": tache("rouge", 0, -.36, .10, .07, 0, .025); [L.tour([(.10, 0), (.02, .02)], 6, q @ T3(0, -.1, 2))] if False else None; tr("encre", [(-.50, .42), (-.2, .66), (0, .74), (.2, .66), (.50, .42)], [.05, .10, .11, .10, .05])
    if genre == "chat": tache("rouge", 0, -.18, .06, .045, 0, .03); tache("or", 0, .40, .10, .12)
    o.append(L.objet("masque", {"renard": D["m_creme"], "demon": D["m_demon"], "tengu": D["m_rouge"], "okame": D["m_creme"], "chat": D["m_chat"]}[genre]))
def masques():
    neuf(4); XS = (-5.7, 5.7); o = charpente(XS, -2.75, 2.75, 8.2, 8.2, 7.5, 7.5); o += etabli(10.4, 2.8, 2.9, -.9)
    # toit de toile a deux pans sur bambou faitier
    B = M("bambou"); 
    for i, x in enumerate(XS): s = -1 if i == 0 else 1; o.append(bambou([(x+s*.1, 0, 7.3), (x+s*.1, 0, 9.15)], .15, B, 1.4, 8, 50+i)); o.append(ligature((x+s*.1, 0, 7.45), (0, 0, 1), .19, M("lien"), 4, .06, 8)); o.append(noeud_croix((x+s*.1, -.12, 9.0), .17, M("lien"), .06))
    o.append(bambou([(-6.7, 0, 9.05), (0, 0, 8.98), (6.7, 0, 9.05)], .17, B, 1.9, 8, 60)); mt = A.matiere("toileB", A.rgb(96, 52, 140), motif=rayures(A.rgb(126, 78, 168), 2.17), trait=.03, ao=1.0, encre=A.ENCRE_CHAUDE)
    o.append(toile("toile", [(3.72, 6.72), (3.68, 7.15), (3.5, 7.46), (2.4, 7.80), (1.2, 8.45), (.25, 9.16), (0, 9.26), (-.25, 9.16), (-1.2, 8.45), (-2.4, 7.80), (-3.5, 7.46), (-3.68, 7.22), (-3.72, 6.86)], -6.5, 6.5, mt, 27, creux=.0, feston=1))
    G = Lot(); G.fil([(-6.5+13*i/36, -3.77, 7.02+.012*sin(i)) for i in range(37)], .05, 4)
    D = {k: Lot() for k in ("rouge", "encre", "or", "creme", "rose", "tengu")}; D["m_creme"] = A.matiere("mcreme", A.CREME, trait=0, ao=.25, pinceau=.05); D["m_rouge"] = A.matiere("mrouge", A.LAQUE, motif=deuxtons(A.rgb(226, 74, 52), 1.4), trait=0, ao=.25); D["m_demon"] = A.matiere("demon", A.rgb(74, 78, 158), motif=deuxtons(A.rgb(104, 104, 186), 1.6, .56), trait=0, ao=.25); D["m_chat"] = A.matiere("mchat", A.rgb(236, 150, 72), motif=deuxtons(A.CREME, 1.1, .5), trait=0, ao=.25)
    # claie de fond ou pendent les masques
    for i, z in enumerate((4.7, 6.2)): o.append(bambou([(-5.6, 1.15, z), (5.6, 1.15, z+.05)], .10, B, 1.5, 6, 70+i))
    for i, x in enumerate((-5.3, 5.3)): o.append(bambou([(x, 1.25, 0), (x, 1.25, 7.2)], .13, B, 1.5, 7, 80+i)); 
    for i, x in enumerate((-5.3, 5.3)):
        for z in (4.7, 6.2): o.append(ligature((x, 1.12, z), (1, 0, .6), .20, M("lien"), 2, .05, 7))
    li = Lot(); gs = ["renard", "demon", "okame", "tengu", "chat"]
    for i, (x, z, g) in enumerate([(-4.3+i*2.15, 5.62, gs[i]) for i in range(5)]+[(-.75+i*1.7, 4.12, gs[(i+3) % 5]) for i in range(3)]):
        s = 1.18 if z > 5 else 1.0; masque(g, T3(x, .92, z) @ R3(-6, 0, R.uniform(-8, 8)) @ Matrix.Scale(s, 4), o, D)
        for k in (-1, 1): li.fil([(x+k*.55, 1.0, z+.1), (x, 1.15, 4.72 if z < 5 else 6.22)], .02, 3)
    o += tablier(9.4, 1.7, 0, -2.44, 2.52, M("violet"), "祭", 1.3)
    # comptoir : eventails ronds dans des supports, eventails plies ouverts, moulins a vent
    Z = 2.9; Ev = Lot(); Ma = Lot(); Mo = Lot(); Su = Lot(); cols = [("rouge", A.LAQUE, A.OR), ("viol", A.rgb(112, 64, 150), A.FLEUR_CLAIRE), ("creme2", A.CREME, A.LAQUE), ("bleu", A.rgb(64, 70, 150), A.CREME)]
    def uchiwa(x, y, z, k, rx=-14, rz=0, r=.62):
        q = T3(x, y, z) @ R3(rx, 0, rz); n = 18; v = [(r*cos(2*pi*i/n)*(1.02), e, r*.95*sin(2*pi*i/n)) for e in (-.03, .03) for i in range(n)]; L = Lot(); rg = [1.0]*(2*n)
        L.met(v+[(0, -.03, 0), (0, .03, 0)], [(i, (i+1) % n, 2*n) for i in range(n)]+[(n+(i+1) % n, n+i, 2*n+1) for i in range(n)]+[(n+i, n+(i+1) % n, (i+1) % n, i) for i in range(n)], q, 0, rg+[0, 0]); nm, c1, c2 = cols[k]
        def mo(N, c, c2=c2, k=k):
            g = attribut(N, "rang")
            if k == 0: return N.mel(N.math("MULTIPLY", N.seuil(g, .34, .02), N.math("SUBTRACT", 1.0, N.seuil(g, .60, .02))), c, c2)
            if k == 1: return N.mel(N.seuil(N.n("TexVoronoi", 0, {"Vector": N.pos(), "Scale": 3.2}), .30, .03), c2, c)
            if k == 2: return N.mel(N.seuil(g, .55, .02), c2, c)
            return N.mel(lignes(N, g, .25, .07), c, c2)
        mm = bpy.data.materials.get("uchi"+nm) or A.matiere("uchi"+nm, c1, motif=mo, trait=.02, ao=.3, encre=A.ENCRE_CHAUDE); o.append(L.objet("uchiwa", mm)); Ma.fil([q @ Vector((0, 0, -r*.95)), q @ Vector((0, 0, -r*2.0))], .045, 5); Ma.fil([q @ Vector((-r*.62, -.04, -r*.62)), q @ Vector((0, -.05, -r*.80)), q @ Vector((r*.62, -.04, -r*.62))], .025, 4)
    Su.boite((-3.1, -1.1, Z+.22), (3.7, .95, .44), b=.04, teinte=.2)
    for i in range(4): uchiwa(-4.5+i*.82, -.95, Z+1.18, i, -10, R.uniform(-8, 8), .54)
    for i in range(3): uchiwa(-4.1+i*.82, -1.42, Z+.92, (i+2) % 4, -16, R.uniform(-8, 8), .48)
    for k, (x, y, rz, c) in enumerate(((.3, -1.55, 4, A.LAQUE), (1.95, -1.45, -6, A.rgb(104, 58, 142)), (1.1, -.55, 0, A.rgb(60, 72, 150)))):   # eventails plies sur presentoirs
        n = 14; ce = Vector((x, y, Z+.16)); q = T3(ce) @ R3(-14, 0, rz); g = []
        for i in range(n+1): a = pi*.95-pi*.90*i/n; d = .035*(-1)**i; g.append([(r*cos(a), d*r, r*sin(a)) for r in (.38, .74, 1.08)])
        L = Lot(); L.grille(g, q, rang=[t for _ in range(n+1) for t in (0, .5, 1)]); col = [A.OR, A.FLEUR_CLAIRE, A.CREME][k]
        e = L.objet("eventail", A.matiere("ev%d" % k, c, motif=lambda N, c_, col=col: N.mel(N.math("ADD", N.seuil(attribut(N, "rang"), .86, .02), N.math("SUBTRACT", 1.0, N.seuil(attribut(N, "rang"), .10, .02))), N.mel(N.seuil(N.bruit(2.4, 1), .60, .02), c_, col), col), trait=0, ao=.2)); e.modifiers.new("s", "SOLIDIFY").thickness = .03; o.append(e)
        for i in range(0, n+1, 2): a = pi*.95-pi*.90*i/n; Ma.fil([q @ Vector((0, 0, 0)), q @ Vector((1.05*cos(a), -.045, 1.05*sin(a)))], .02, 3)
        Su.boite((x, y+.08, Z+.06), (.8, .4, .12), None, (0, 0, rz), b=.02)
    Bq = Lot(); Bq.tour([(.42, Z), (.50, Z+.1), (.54, Z+.75), (.46, Z+.75)], 14, T3(4.35, -1.1, 0)); fl = [Lot(), Lot(), Lot()]     # moulins a vent
    for i, (dx, dy, h) in enumerate(((-.42, -.15, 1.45), (.05, -.35, 1.95), (.45, .1, 1.6), (-.1, .2, 2.2), (.62, -.3, 2.0))):
        p = Vector((4.35+dx*1.5, -1.1+dy, Z+h)); Ma.fil([(4.35+dx*.4, -1.1+dy*.4, Z+.2), p], .03, 4); q = T3(p) @ R3(-5, 0, R.uniform(-12, 12)) @ R3(y=R.uniform(0, 90))
        for a in range(4): u = q @ R3(y=90*a); fl[i % 3].met([(0, -.05, 0), (.36, -.03, .02), (.42, -.03, .38), (.05, -.16, .30)], [(0, 1, 2, 3)], u); fl[i % 3].met([(0, -.04, 0), (.36, -.02, .02), (.42, -.02, .38), (.05, -.15, .30)], [(3, 2, 1, 0)], u)
        G.tour([(.07, 0), (.03, .05)], 6, q @ T3(0, -.12, 0) @ R3(x=90))
    for l, c_ in zip(fl, (A.rgb(226, 62, 52), A.rgb(150, 92, 190), A.rgb(255, 196, 96))): o.append(sans_contour(l.objet("ailes", A.matiere("aile%d" % int(c_[2]*255), c_, trait=0, ao=.03, pinceau=0, ombrage=False))))
    for s, x in ((1, -6.25), (1, 6.25)): pass
    o += banniere(6.65, -3.1, 6.2, 1.15, 4.2, "面屋", "rouge", 0, 1.05); lu = []
    for x in (-5.0, 5.0): a, b = lanterne((x, -3.05, 6.3), .52, 1.1); o += a; lu += b
    # enseigne centrale decoupee
    E = A.profil("enseigne", [(-1.5, 7.15), (-1.7, 7.75), (-1.3, 8.25), (-.5, 8.35), (0, 8.6), (.5, 8.35), (1.3, 8.25), (1.7, 7.75), (1.5, 7.15), (0, 7.0)], .18, M("noir"), .04, -3.72); o.append(E); o.append(grave("お面", 1.0, .07, M("or_"), (0, -3.85, 7.72), res=2))
    o += [li.objet("ficelles", M("lien")), Ma.objet("manches", M("clair")), Su.objet("supports", M("noir")), Bq.objet("baquet", M("bois")), G.objet("dorures", M("or_"))]
    for k, m_ in (("rouge", "rouge"), ("encre", "encre"), ("or", "or_"), ("creme", "creme"), ("tengu", "rouge")): o.append(D[k].objet("traits_"+k, M(m_))); sans_contour(o[-1]) if k == "encre" else None
    o.append(D["rose"].objet("traits_rose", A.matiere("roseM", A.rgb(244, 128, 120), trait=0, ombrage=False, ao=.05)))
    fini("EtalB", o, {"": dict(cible=(0, 0, 4.6), distance=27, azimut=-22, hauteur=7, perso=(9.5, -1, 0)), "_detail": dict(cible=(0, -.5, 4.6), distance=15, azimut=-6, hauteur=6, perso=False)}, contour=.035, lisse=45, lueur=lu)

def poteries():
    neuf(4); XS = (-5.7, 5.7); o = charpente(XS, -2.75, 2.75, 8.5, 8.0, 7.75, 7.1); o += etabli(10.4, 2.4, 2.7, .4, "clairx")
    mt = A.matiere("toileC", A.rgb(150, 38, 62), motif=rayures(A.rgb(104, 48, 118), 4.33), trait=.03, ao=1.0, encre=A.ENCRE_CHAUDE)
    o.append(toile("toile", [(3.6, 6.4), (3.5, 6.9), (3.2, 7.25), (1.8, 7.42), (.2, 7.66), (-1.4, 7.94), (-2.9, 8.22), (-4.0, 8.28), (-4.3, 8.05), (-4.36, 7.5)], -6.5, 6.5, mt, 27, creux=.35, feston=1)); G = Lot(); G.fil([(-6.5+13*i/36, -4.38, 7.95-.02*sin(i)) for i in range(37)], .05, 4)
    for i, x in enumerate((-6.05, 6.05)): o.append(bambou([(x, -2.5, 5.9), (x, -4.15, 7.98)], .11, M("bambou"), 1.2, 7, 90+i))
    # etageres en gradins sur le comptoir
    S = Lot(); Z = 2.7
    for z, y, d in ((Z+1.15, .75, 1.0), (Z+2.2, 1.3, .8)):
        S.boite((0, y, z-.08), (9.8, d, .16), b=.03, teinte=.4)
        for x in (-4.75, -1.6, 1.6, 4.75): S.boite((x, y, (Z+z)/2-.08), (.18, d-.1, z-Z), teinte=.8)
    o.append(S.objet("gradins", M("boisx")))
    def email(c1, c2, z0, terre=A.rgb(184, 108, 74), k=0):
        def f(N, c):
            w = N.math("MULTIPLY", N.math("SUBTRACT", N.bruit(2.6, 1, (1, 1, .3)), .5), .55); h = N.math("ADD", attribut(N, "rang"), w)
            e = N.mel(N.seuil(N.bruit(3.5, 1), .60, .02), c1, c2); c = N.mel(N.seuil(h, z0, .02), c, e); return N.mel(N.math("MULTIPLY", N.seuil(h, z0, .015), N.math("SUBTRACT", 1.0, N.seuil(h, z0+.07, .015))), c, A.assombrir(c1, .6))
        return A.matiere("email%d" % k, terre, motif=f, trait=.02, usure=.6, ao=.5, encre=A.ENCRE_CHAUDE)
    Ms = [email(A.rgb(66, 74, 158), A.rgb(140, 144, 214), .42, k=0), email(A.rgb(66, 140, 128), A.rgb(150, 206, 172), .45, k=1), email(A.LAQUE, A.rgb(240, 120, 70), .36, A.rgb(120, 58, 60), 2), email(A.CREME, A.rgb(226, 150, 150), .5, k=3), email(A.rgb(112, 64, 150), A.rgb(190, 130, 210), .4, k=4)]; Lx = [Lot() for _ in Ms]
    F = dict(vase=[(.30, 0), (.36, .04), (.62, .42), (.60, .75), (.30, 1.08), (.20, 1.24), (.34, 1.44), (.28, 1.42)], boule=[(.32, 0), (.38, .05), (.66, .38), (.62, .72), (.36, .92), (.40, 1.02), (.30, 1.0)], bol=[(.18, 0), (.20, .08), (.42, .22), (.52, .50), (.46, .50), (.30, .22)], jarre=[(.38, 0), (.42, .05), (.62, .50), (.68, 1.0), (.48, 1.35), (.36, 1.45), (.46, 1.60), (.36, 1.58)], sake=[(.24, 0), (.32, .05), (.38, .40), (.30, .70), (.12, .92), (.11, 1.10), (.20, 1.22), (.14, 1.22)], theiere=[(.28, 0), (.36, .05), (.54, .28), (.50, .55), (.30, .70), (.12, .74), (.10, .82), (.13, .88), (.02, .94)])
    def pot(g, x, y, z, k, s=1.0, n=8):
        p = F[g]; h = p[-1][1] or 1; L = Lx[k]; q = T3(x, y, z) @ R3(z=R.uniform(-25, 25)) @ Matrix.Scale(s, 4); L.tour(p, n, q); m = len(p)*n; hm = max(b for _, b in p); L.r[-m:] = [b/hm for _, b in p for _ in range(n)]
        if g == "theiere":
            m0 = len(L.v); L.fil([(.42, 0, .30), (.66, 0, .36), (.78, 0, .62)], [.12, .08, .06], 7, M=q); L.r[m0:] = [.9]*(len(L.v)-m0); G.fil([q @ Vector(t) for t in ((-.30, 0, .62), (-.28, 0, 1.05), (0, 0, 1.22), (.28, 0, 1.05), (.30, 0, .62))], .04*s, 5)
        if g in ("jarre", "boule") and s > .8 and k in (1, 2):
            m0 = len(L.v)
            for e in (-1, 1): L.fil([(e*.40, 0, .92*hm), (e*.66, 0, .92*hm), (e*.70, 0, .72*hm), (e*.60, 0, .62*hm)], .06, 5, M=q)
            L.r[m0:] = [.9]*(len(L.v)-m0)
    for i, (g, k, s) in enumerate((("vase", 0, 1.0), ("jarre", 2, .85), ("sake", 1, 1.05), ("sake", 1, .9), ("boule", 3, 1.0), ("vase", 4, 1.05), ("jarre", 1, .9), ("boule", 2, .95), ("vase", 0, .9), ("sake", 3, 1.05))): pot(g, -4.3+i*.955, 1.3, Z+2.2, k, s)
    for i, (g, k, s) in enumerate((("theiere", 2, 1.0), ("bol", 0, 1), ("bol", 3, 1), ("theiere", 1, 1.05), ("boule", 4, .8), ("theiere", 0, 1.0), ("bol", 2, 1), ("theiere", 3, 1.0))):
        for j in range(3 if g == "bol" else 1): pot(g, -4.2+i*1.2, .62, Z+1.15+j*.20, (k+j) % 5 if g == "bol" else k, s)
    for i, (g, k, s, n) in enumerate((("bol", 1, 1.05, 4), ("vase", 2, .8, 1), ("bol", 4, 1.0, 3), ("bol", 0, 1.1, 1), ("sake", 3, .8, 1), ("sake", 0, .8, 1), ("bol", 2, 1.0, 5), ("bol", 3, 1.1, 2), ("vase", 1, .75, 1))):
        for j in range(n): pot(g, -4.4+i*1.1, -.35+.08*(i % 2), Z+j*.20, k, s)
    # grandes jarres au sol, caisse de paille
    for x, y, k, s in ((-4.6, -1.85, 0, 1.45), (-3.0, -1.95, 2, 1.15), (4.7, -1.9, 1, 1.35), (3.35, -2.1, 4, .95), (-1.95, -2.1, 3, .7)): pot("jarre" if s > 1 else "boule", x, y, 0, k, s, 14)
    C = Lot(); P = Lot()
    for i in range(3):
        for s in (-1, 1): C.boite((.9, -1.9+s*.62, .2+i*.34), (2.0, .1, .30), teinte=R.random(), b=.02); C.boite((.9+s*.98, -1.9, .2+i*.34), (.1, 1.2, .30), teinte=R.random(), b=.02)
    for sx in (-1, 1):
        for sy in (-1, 1): C.boite((.9+sx*.86, -1.9+sy*.70, .56), (.2, .1, 1.14), teinte=.9)
    P.grille([[(-.05+1.9*i/5, -2.46+1.12*j/4, .82+R.uniform(-.05, .08)) for j in range(5)] for i in range(6)])
    for i in range(34): a = R.uniform(0, 2*pi); x, y = .9+R.uniform(-.8, .8), -1.9+R.uniform(-.45, .45); P.fil([(x, y, .85), (x+.25*cos(a), y+.25*sin(a), 1.08), (x+.6*cos(a), y+.6*sin(a), 1.02+R.uniform(-.1, .15))], [.03, .03, .012], 3)
    for x, k in ((.45, 0), (1.0, 2), (1.5, 1)): pot("sake" if k else "boule", x, -1.9, .72, k, .75)
    # carillons a vent sous la toile
    lu = []; pa = Lot()
    for i, x in enumerate((-3.2, -1.7, 1.7, 3.2)):
        z = 6.75; L = Lx[(i*2) % 5]; m0 = len(L.v); L.tour([(.30, -.30), (.36, -.10), (.28, .16), (.06, .30)], 12, T3(x, -2.95, z), bas=False); L.tour([(.06, .28), (.33, -.28)][::-1], 12, T3(x, -2.95, z), bas=True, haut=False); L.r[m0:] = [.9]*(len(L.v)-m0); G.fil([(x, -2.95, z+.28), (x, -2.95, 7.7)], .02, 3); G.fil([(x, -2.95, z), (x, -2.95, z-.75)], .015, 3); pa.boite((x, -2.95, z-1.05), (.32, .03, .75), None, (0, R.uniform(-8, 8), R.uniform(-25, 25)))
    for x in (-4.85, 4.85): a, b = lanterne((x, -3.05, 6.3), .56, 1.2); o += a; lu += b
    o += banniere(-6.75, -3.1, 6.6, 1.15, 4.5, "陶器", "violet", 0, 1.05)
    o += [l.objet("poterie", m) for l, m in zip(Lx, Ms)]+[C.objet("caisse", M("clairx")), P.objet("paille", M("corde")), pa.objet("papiers", M("rouge")), G.objet("dorures", M("or_"))]
    fini("EtalC", o, {"": dict(cible=(0, 0, 4.6), distance=27, azimut=22, hauteur=7, perso=(-9.5, -1, 0)), "_detail": dict(cible=(0, -.5, 3.6), distance=15, azimut=8, hauteur=12, perso=False)}, contour=.035, lisse=45, lueur=lu)
if __name__ == "__main__":
    for n, f in (("EtalA", nourriture), ("EtalB", masques), ("EtalC", poteries)):
        if voulu(n): f()
