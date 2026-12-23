"""Boutique de change. PART=Murs|Interieur|Toit|Enseigne : peint une partie (fichier temporaire) ; PART=Tout : assemble, exporte, rend."""
from outils import *
from pieces import ronde
PART = os.environ.get("PART", "Tout"); TMP = os.environ.get("TMPB", "/tmp/claude-0/-home-claude/f7f3da40-264d-5f35-a6d9-d792524a7fb5/scratchpad/boutique"); R = random.Random(2)
neuf(9); E_ = A.ENCRE_CHAUDE
for n in ("sombre", "sombrex", "sombrey", "bois", "boisx", "boisy", "laque", "noir", "or_"): M(n, trait=.05, ao=1.6 if n != "or_" else .5)
def rangees(N, c):   # tuiles : joints en travers + dos eclaire
    c = nuance(A.TUILE_CLAIRE, .85)(N, c); c = N.mel(N.math("MULTIPLY", N.seuil(N.bruit(.35, 2), .56, .02), .35), c, A.rgb(122, 74, 130)); return N.mel(N.math("MULTIPLY", lignes(N, attribut(N, "rang"), .85, .13), .85), c, A.rgb(34, 22, 62))
M("tuile", motif=rangees, trait=.05, ao=1.0, usure=.6); TU = M("tuile")
platre = A.matiere("platre", A.rgb(222, 160, 108), motif=deuxtons(A.rgb(206, 138, 96), .5, .55, (1, 1, .5)), bas=A.rgb(196, 104, 60), haut=A.rgb(196, 120, 130), hauteur=(1, 22), trait=0, ao=2.2, encre=E_)
I = dict(ombrage=False, encre=E_, trait=.05, ao=2.0)
boisI = A.matiere("boisI", A.rgb(206, 124, 74), motif=nuance(A.rgb(158, 86, 60), .8, veines("z", .65)), usure=.5, **I); boisIx = A.matiere("boisIx", A.rgb(192, 110, 68), motif=nuance(A.rgb(146, 76, 58), .8, veines("x", .65)), usure=.5, **I); boisIy = A.matiere("boisIy", A.rgb(160, 88, 62), motif=nuance(A.rgb(122, 64, 56), .8, veines("y", .65)), usure=.5, **I)
solI = A.matiere("solI", A.rgb(226, 148, 88), motif=nuance(A.rgb(188, 112, 70), .9, veines("x", .7)), usure=.4, **I); plafI = A.matiere("plafI", A.rgb(146, 78, 62), motif=nuance(A.rgb(116, 60, 58), .8, veines("x", .6)), **I)
def gv(L, P, vers, rang=None, teinte=0.0):
    a, b, c = Vector(P[0][0]), Vector(P[1][0]), Vector(P[0][1]); n = (b-a).cross(c-a); L.grille(P, rang=rang, teinte=teinte, envers=n.dot(Vector(vers)) < 0)
def bx(L, a, b, t=0.0, c=0.0):   # boite par ses coins
    L.boite([(p+q)/2 for p, q in zip(a, b)], [abs(q-p) for p, q in zip(a, b)], teinte=t, b=c)
SOL, W, D, HP = .7, 14.5, 9.5, 12.0          # plancher, demi-largeur, demi-profondeur, plafond
UW, UD, HU = 12.5, 7.8, 19.6                 # etage
OX, OY0, OY1 = 9.3, -8.9, -1.5               # ouverture en facade (18.6 de large) et sur le cote
Bz, Bx, By, Pl, La, No, Or, Pi = (Lot() for _ in range(8)); lueur = Lot()

# ================================================================ murs
def mur(q, w, z0, z1, fen=None, soub=0, n=(4, 4), dedans=True, planches=True):
    """pan de mur local : u selon x, dehors = -y. fen = (u, z bas, largeur, hauteur)."""
    def bq(L, u0, u1, y0, y1, a, b, t=0.0, c=0.0): L.boite(((u0+u1)/2, (y0+y1)/2, (a+b)/2), (u1-u0, y1-y0, b-a), q, teinte=t, b=c)
    h = w/2
    if fen:
        fu, fz, fw, fh = fen; a, b = fu-fw/2, fu+fw/2
        for u0, u1, k0, k1 in ((-h, a, z0, z1), (b, h, z0, z1), (a, b, z0, fz), (a, b, fz+fh, z1)):
            if u1-u0 > .02 and k1-k0 > .02: bq(Pl, u0, u1, -.18, .18, k0, k1)
        for s in (-1, 1):
            if s > 0 and not dedans: continue
            y = s*.10; yo = s*.34; ya, yb = sorted((s*.12, yo)); X_ = Bx if s < 0 else IX; Z_ = Bz if s < 0 else IZ
            bq(X_, a-.32, b+.32, ya, sorted((s*.12, s*.5))[1] if s > 0 else yb, fz-.28, fz, .7) if s > 0 else bq(X_, a-.32, b+.32, -.55, -.12, fz-.28, fz, .7, .04); bq(X_, a-.25, b+.25, ya, yb, fz+fh, fz+fh+.26, .7)
            for u in (a-.12, b+.12): bq(Z_, u-.13, u+.13, ya, yb, fz, fz+fh, .5)
            for i in range(1, n[0]): u = a+fw*i/n[0]; bq(Z_, u-.045, u+.045, *sorted((s*.12, s*.22)), fz, fz+fh, .9)
            for i in range(1, n[1]): z = fz+fh*i/n[1]; bq(X_, a, b, *sorted((s*.12, s*.20)), z-.045, z+.045, .9)
            v = [(a, y, fz), (b, y, fz), (b, y, fz+fh), (a, y, fz+fh)]; lueur.met(v, [(0, 1, 2, 3) if s < 0 else (3, 2, 1, 0)], q)
    else: bq(Pl, -h, h, -.18, .18, z0, z1)
    if soub:        # bardage de planches a clins
        m = max(3, int(w/1.0))
        for i in range(m): u = -h+w*(i+.5)/m; bq(Bz, u-w/m/2+.02, u+w/m/2-.02, -.33-R.uniform(0, .04), -.15, z0, z0+soub-.02, R.random())
        bq(Bx, -h, h, -.46, -.15, z0+soub, z0+soub+.26, .6, .03); bq(Bx, -h, h, -.42, -.15, z0+.0, z0+.3, .6)
        if dedans:
            for i in range(m): u = -h+w*(i+.5)/m; bq(IZ, u-w/m/2+.02, u+w/m/2-.02, .15, .30, z0, z0+soub-.02, R.random())
            bq(IX, -h, h, .15, .42, z0+soub, z0+soub+.24, .6)
    bq(Bx, -h, h, -.34, -.15, z1-.35, z1, .5)
IX, IY, IZ = Lot(), Lot(), Lot(); IF, IC, IO, IL = Lot(), Lot(), Lot(), Lot()
def pilier(x, y, z0, z1, e, L=None, laque=False, rue=True):
    L = L or Bz
    if laque:
        La.boite((x, y, (z0+z1)/2), (e, e, z1-z0), b=.09); No.boite((x, y, z0+.55), (e+.16, e+.16, 1.1), b=.05); Or.boite((x, y, z0+1.16), (e+.2, e+.2, .14)); Or.boite((x, y, z1-1.3), (e+.12, e+.12, .16)); No.boite((x, y, z1-.85), (e+.1, e+.1, .75), b=.04)
    else: L.boite((x, y, (z0+z1)/2), (e, e, z1-z0), teinte=R.uniform(.3, .9), b=.06)
Q = lambda x, y, r: T3(x, y, 0) @ R3(z=r)
# soubassement de pierre, marches
for s in (-1, 1):
    for (n, L_) in ((12, 2*W+1.6),):
        for i in range(n): w = L_/n; Pi.boite((-L_/2+w*(i+.5), s*(D+.45), SOL/2-.02+R.uniform(-.02, .02)), (w-.05, .9, SOL-.04), teinte=R.random(), b=.07 if s < 0 else 0)
    for i in range(7): w = (2*D)/7; Pi.boite((s*(W+.42), -D+w*(i+.5), SOL/2-.02), (.86, w-.05, SOL-.04), teinte=R.random(), b=.07 if s > 0 else 0)
for i in range(7): w = 19.6/7; Pi.boite((-9.8+w*(i+.5), -D-1.75, .18), (w-.06, 1.7, .36), teinte=R.random(), b=.07)
for i in range(3): w = 8.2/3; Pi.boite((W+1.7, OY0-.2+w*(i+.5), .18), (1.7, w-.06, .36), teinte=R.random(), b=.07)
# rez-de-chaussee
mur(Q(-(W+OX)/2, -D, 0), W-OX-.6, SOL, HP, (0, 5.0, 3.5, 4.2), 3.6, (4, 5)); mur(Q((W+OX)/2, -D, 0), W-OX-.6, SOL, HP, (0, 5.0, 3.5, 4.2), 3.6, (4, 5))
for y in (-6.3, 0, 6.3): mur(Q(-W, y, -90), 5.7, SOL, HP, (0, 5.0, 3.9, 4.0) if y else None, 3.6, (4, 4))
for y in (1.95, 7.1): mur(Q(W, y, 90), 5.2 if y > 3 else 6.2, SOL, HP, (0, 5.0, 3.6, 4.0), 3.6, (4, 4))
for x in (-10, 0, 10): mur(Q(x, D, 180), 9.4, SOL, HP, (0, 5.0, 4.0, 4.2) if x else None, 3.6, (4, 4))
for x, y in ((-W, -D), (-W, D), (W, D), (-W, -3.15), (-W, 3.15), (W, 4.75), (-5, D), (5, D)): pilier(x, y, SOL-.1, HP+.3, .85)
for x, y in ((-OX, -D), (OX, -D), (W, -D), (W, OY1)): pilier(x, y, SOL-.1, HP+.3, 1.0, laque=True)
# grand linteau et corbeaux
for (a, b) in (((-W-.5, -D-.55, HP-.75), (W+.6, -D+.35, HP+.15)), ((-W-.5, D-.35, HP-.6), (W+.5, D+.45, HP+.15))): bx(Bx, a, b, .4, .08)
for s in (-1, 1): bx(By, (s*W-.42, -D-.4, HP-.72), (s*W+.45, D+.4, HP+.12), .4, .08)
for s in (-1, 1):
    for L_, p in ((Bx, [(s*(OX-.5), HP-.75), (s*(OX-2.6), HP-.75), (s*(OX-2.2), HP-1.1), (s*(OX-1.3), HP-1.35), (s*(OX-.9), HP-1.9), (s*(OX-.5), HP-2.4)]),):
        v = [(x, y, z) for y in (-D-.25, -D+.25) for x, z in p]; m = len(p); f = [tuple(range(m)), tuple(range(2*m-1, m-1, -1))]+[(m+i, m+(i+1) % m, (i+1) % m, i) for i in range(m)]; L_.met(v, [g[::-1] for g in f] if s > 0 else f, None, .8)
for x in (-OX, OX, W): Or.boite((x, -D-.60, HP-.3), (1.1, .06, .5)); Or.tour([(.2, 0), (.1, .1)], 8, T3(x, -D-.62, HP-.3) @ R3(x=90))
for i in range(9): Or.tour([(.14, 0), (.07, .08)], 6, T3(-7.4+i*1.85, -D-.55, HP-.3) @ R3(x=90))
# etage
for x in range(5): mur(Q(-10+5*x, -UD, 0), 4.6, HP+.6, HU, (0, 15.2, 3.3, 2.7), 0, (4, 3), dedans=False)
for x in (-7.5, 0, 7.5): mur(Q(x, UD, 180), 7.1, HP+.6, HU, (0, 15.2, 3.6, 2.5), 0, (4, 3), dedans=False)
for s in (-1, 1):
    for y in (-3.9, 3.9): mur(Q(s*UW, y, 90*s), 7.4, HP+.6, HU, (0, 15.2, 4.2, 2.7), 0, (5, 3), dedans=False)
    for y in (-UD, 0, UD): pilier(s*UW, y, HP+.5, HU, .62)
for x in (-7.5, -2.5, 2.5, 7.5): pilier(x, -UD, HP+.5, HU, .5)
for x in (-3.75, 3.75): pilier(x, UD, HP+.5, HU, .5)
for z in (14.35, 18.35): bx(Bx, (-UW-.35, -UD-.36, z), (UW+.35, -UD+.1, z+.34), .5); bx(Bx, (-UW-.3, UD-.1, z), (UW+.3, UD+.32, z+.3), .5); [bx(By, (s*UW-.32, -UD, z), (s*UW+.32, UD, z+.32), .5) for s in (-1, 1)]
# balcon laque
bx(Bx, (-UW-1.2, -UD-1.35, 14.1), (UW+1.2, -UD, 14.36), .3)
for s in (-1, 1): bx(By, (s*UW, -UD-1.3, 14.1), (s*(UW+1.2), UD*.4, 14.34), .3)
for z, e in ((14.85, .13), (15.75, .2)):
    La.boite((0, -UD-1.25, z), (2*UW+3.4 if e > .15 else 2*UW+2.2, e, e)); [La.boite((s*(UW+1.1), -UD/2+1.2-1.25/2-.2, z), (e, UD*1.4+1.3+(.9 if e > .15 else 0), e)) for s in (-1, 1)]
for i in range(13): x = -UW-1.1+(2*UW+2.2)*i/12; La.boite((x, -UD-1.25, 15.0), (.2, .2, 1.5)); (Or.tour([(.10, 0), (.17, .1), (.12, .26), (.02, .4)], 6, T3(x, -UD-1.25, 15.8)) if i % 3 == 0 else None)
for s in (-1, 1):
    for i in range(1, 6): La.boite((s*(UW+1.1), -UD-1.25+i*1.95, 15.0), (.2, .2, 1.5))
for i in range(36): x = -UW-.8+(2*UW+1.6)*i/35; La.boite((x, -UD-1.25, 14.62), (.07, .07, .5))

# ================================================================ toits
To, Ri, Go, Ro = Lot(), Lot(), Lot(), Lot()      # nappes, tuiles rondes, dorures, faitages
So = Lot()                                       # sous-face
PAS = 1.13
class Pan:
    """couronne de toit entre l'egout (Lx, Ly) et un rectangle haut (ix, iy) ; z = prof(t) ; coins releves."""
    def __init__(s, Lx, Ly, ix, iy, prof, leve, m=6): s.Lx, s.Ly, s.ix, s.iy, s.prof, s.leve, s.m = Lx, Ly, ix, iy, prof, leve, m
    def z(s, u, t): return s.prof(t)+s.leve*abs(u)**4*(1-t)**1.6
    def av(s, x, t, d=0): w = s.Lx+(s.ix-s.Lx)*t; return Vector((x, -(s.Ly+(s.iy-s.Ly)*t), s.z(min(1, abs(x)/w), t)+d))
    def co(s, y, t, d=0): w = s.Ly+(s.iy-s.Ly)*t; return Vector((s.Lx+(s.ix-s.Lx)*t, y, s.z(min(1, abs(y)/w), t)+d))
    def pose(s):
        n = 18; m = s.m; ts = [i/m for i in range(m+1)]; ec = .42
        lg = lambda f: [0]+[sum((f(0, ts[j+1])-f(0, ts[j])).length for j in range(i)) for i in range(1, m+1)]
        for sg in (1, -1):
            for f, L0, L1, F in ((s.av, s.Lx, s.ix, lambda p: Vector((p.x*sg, p.y*sg, p.z))), (s.co, s.Ly, s.iy, lambda p: Vector((p.x*sg, p.y*sg, p.z)))):
                l = lg(f); us = [-1+2*i/n for i in range(n+1)]; w = lambda t: L0+(L1-L0)*t
                gv(To, [[F(f(u*w(t), t)) for t in ts] for u in us], (0, 0, 1), rang=[l[j] for _ in us for j in range(m+1)])
                gv(So, [[F(f(u*w(t), t, -ec)) for t in ts[::2]] for u in us[::2]], (0, 0, -1))
                gv(Ro, [[F(f(u*w(0), 0, d)) for d in (-ec, .06)] for u in us], F(f(0, 0))-F(f(0, .3)), teinte=.3)     # chant de rive
                k = int((L0-.35)/PAS)
                for i in range(-k, k+1):
                    a = i*PAS; te = 1 if abs(a) <= L1 else (L0-abs(a))/(L0-L1)
                    if te < .08: continue
                    mm = max(1, math.ceil(m*te)); P = []; rg = []; ax = Vector((1, 0, 0)) if f == s.av else Vector((0, 1, 0))
                    for j in range(mm+1):
                        t = te*j/mm; c = f(a, t); P.append([F(c+ax*b+Vector((0, 0, h))) for b, h in ((-.25, -.03), (-.15, .22), (.15, .22), (.25, -.03))]); r_ = t*l[-1]; rg += [r_]*4
                    gv(Ri, P, (0, 0, 1) if False else (Vector(P[0][1])-Vector(P[0][0])).cross(Vector((0, 0, 1))).cross(Vector(P[0][1])-Vector(P[0][0])), rang=rg, teinte=R.random()*.7)
                    c = F(f(a, 0)); d = F(f(a, 0))-F(f(a, .2)); d.z = 0; Go.tour([(.27, -.05), (.24, .09)], 6, T3(c+Vector((0, 0, .06))) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4(), R.random()*.5, bas=False)
                    # chevron
                    p0, p1 = f(a, .02, -ec-.14), f(a, min(te, .62)*.98, -ec-.14); q = [F(p+ax*b+Vector((0, 0, h))) for p in (p0, p1) for b, h in ((-.12, -.13), (.12, -.13), (.12, .13), (-.12, .13))]
                    fa = [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (3, 2, 6, 7), (0, 3, 7, 4)]; nn = (Vector(q[1])-Vector(q[0])).cross(Vector(q[3])-Vector(q[0])); ok = nn.dot(Vector(q[0])-Vector(q[4])) > 0; Bc.met(q, fa if ok else [g[::-1] for g in fa], None, R.random()*.6)
            for s2 in (1, -1):          # aretiers releves
                P = [s.av(s.Lx+(s.ix-s.Lx)*t, t, .22) for t in ts]; P = [Vector((p.x*sg, p.y*s2, p.z)) for p in P]; d = (P[0]-P[1]).normalized()
                P = [P[0]+d*1.0+Vector((0, 0, .75)), P[0]+d*.55+Vector((0, 0, .28))]+P; Ro.fil(P, [.14, .30]+[.36]*len(ts), 6, .5); Go.tour([(.34, 0), (.40, .1), (.22, .22)], 8, T3(P[2]+Vector((0, 0, .30))) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4())
                Go.tour([(.1, -.15), (.22, 0), (.02, .5)], 6, T3(P[0]) @ (P[0]-P[1]).normalized().to_track_quat("Z", "Y").to_matrix().to_4x4())
Bc = Lot()
Z0, HT, LY = 19.1, 6.5, 11.6; ix, iy, OV = 10.2, 5.4, 1.1; zy = lambda y: Z0+HT*((LY-abs(y))/LY)**1.32; T1 = (LY-iy)/LY
haut = Pan(16.6, LY, ix, iy, lambda t: Z0+HT*(t*T1)**1.32, 1.5, 6); haut.pose()
bas = Pan(17.0, 12.1, UW+.15, UD+.15, lambda t: 11.95+2.35*t**1.2, 1.0, 4); bas.pose()
# partie haute a deux pans
GX = ix+OV; ys = [iy*(1-i/5) for i in range(6)]
for s in (-1, 1):
    l = [0]; 
    for a, b in zip(ys, ys[1:]): l.append(l[-1]+((a-b)**2+(zy(a)-zy(b))**2)**.5)
    l = [q+6.9 for q in l]
    gv(To, [[(x, s*y, zy(y)+.02) for y in ys] for x in (-GX, GX)], (0, 0, 1), rang=l*2); gv(So, [[(x, s*y, zy(y)-.4) for y in ys] for x in (-GX, -ix, ix, GX)], (0, 0, -1))
    k = int((GX-.3)/PAS)
    for i in range(-k, k+1):
        P = [[Vector((i*PAS+b, s*y, zy(y)+h)) for b, h in ((-.25, -.03), (-.15, .24), (.15, .24), (.25, -.03))] for y in ys]; gv(Ri, P, (0, -s*0, 1) if False else (Vector((1, 0, 0))).cross(P[1][0]-P[0][0])*(1 if Vector((1, 0, 0)).cross(P[1][0]-P[0][0]).z > 0 else -1), rang=[q for q in l for _ in range(4)], teinte=R.random()*.7)
bo = Lot(); go2 = Lot()
for s in (-1, 1):      # pignons : planches de rive, mur, pendentif
    yy = [iy*(-1+i/5) for i in range(11)]; x = s*(GX+.02)
    q = [[(x, y, zy(y)+.10), (x+s*.22, y, zy(y)+.10), (x+s*.22, y, zy(y)-.85-.25*(1-abs(y)/iy)), (x, y, zy(y)-.85-.25*(1-abs(y)/iy))] for y in yy]
    La.grille(q, ferme=True, envers=s < 0); b = len(La.v)-44; La.f += [(b, b+1, b+2, b+3) if s > 0 else (b+3, b+2, b+1, b), (b+43, b+42, b+41, b+40) if s > 0 else (b+40, b+41, b+42, b+43)]
    go2.fil([(x+s*.24, y, zy(y)-.72-.25*(1-abs(y)/iy)) for y in yy], .07, 4); Ro.fil([(x+s*.0, y, zy(y)+.24) for y in yy], .30, 6, .4)
    v = [(s*ix, y, zy(y)-.35) for y in yy]; w = [(s*ix, -iy, zy(iy)-.6), (s*ix, iy, zy(iy)-.6)]; f = tuple(range(11))+(12, 11); Pl.met(v+w, [f if s < 0 else f[::-1]])
    for i in range(-3, 4): y = i*1.25; bx(Bz, (s*ix, y-.13, zy(iy)-.5), (s*(ix+.2), y+.13, zy(y)-.5), .5)
    for z in (zy(iy)+.6, zy(iy)+1.9): yw = LY-LY*((z+.5-Z0)/HT)**(1/1.32); bx(By, (s*ix, -yw, z-.15), (s*(ix+.28), yw, z+.15), .3)
    P = [(0, .15), (.55, -.1), (1.05, -.05), (1.15, -.55), (.75, -.85), (.45, -1.25), (.2, -1.3), (0, -1.75)]; P = P+[(-a, b) for a, b in P[-2:0:-1]]; zc = zy(0)-1.0; n = len(P)
    v = [(x+s*e, a, zc+b) for e in (.24, .44) for a, b in P]; f = [tuple(range(n)), tuple(range(2*n-1, n-1, -1))]+[(n+i, n+(i+1) % n, (i+1) % n, i) for i in range(n)]; go2.met(v, f if s > 0 else [g[::-1] for g in f]); La.tour([(.3, 0), (.2, .14)], 8, T3(x+s*.44, 0, zc-.45) @ R3(y=90*s))
# faitage : trois assises, rang de pieces d'or, acroteres
ZF = zy(0); xs = [(-1+i/6)*(GX+.25) for i in range(13)]; cf = lambda x: .55*(abs(x)/GX)**3
for h0, h1, w, L_ in ((-.15, .45, .62, Ro), (.45, .60, .72, go2), (.60, 1.15, .50, Ro), (1.15, 1.45, .62, Ro)):
    q = [[(x, -w, ZF+h0+cf(x)), (x, w, ZF+h0+cf(x)), (x, w, ZF+h1+cf(x)), (x, -w, ZF+h1+cf(x))] for x in xs]; L_.grille(q, ferme=True, envers=True, teinte=.35 if h0 < .5 else .7); b = len(L_.v)-52; L_.f += [(b+3, b+2, b+1, b)[::1], (b+48, b+49, b+50, b+51)]
for i in range(-9, 10):
    for s in (-1, 1): go2.tour([(.23, 0), (.23, .08), (.1, .12)], 8, T3(i*1.18, s*.5, ZF+.87+cf(i*1.18)) @ R3(x=90*s if s < 0 else -90) if s > 0 else T3(i*1.18, -.5, ZF+.87+cf(i*1.18)) @ R3(x=90), .2, bas=False)
for s in (-1, 1):      # poissons d'or, queue vers le ciel
    q = T3(s*(GX-.5), 0, ZF+1.35+cf(GX-.5)) @ Matrix.Diagonal((s, 1, 1, 1)); C = [(-1.7, .25), (-1.35, .50), (-.85, .55), (-.30, .62), (.12, .98), (.25, 1.55), (.10, 2.1), (-.12, 2.5)]; rr = [.16, .40, .55, .55, .47, .36, .24, .14]
    go2.fil([q @ Vector((x, 0, z)) for x, z in C], rr, 8)
    for a in (-34, -8, 20): u = q @ T3(-.10, 0, 2.4) @ R3(y=a); go2.met([(-.12, -.05, 0), (.12, -.05, 0), (.34, -.03, .75), (.0, -.02, 1.15), (-.30, -.03, .75), (-.12, .05, 0), (.12, .05, 0), (.34, .03, .75), (.0, .02, 1.15), (-.30, .03, .75)], [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)]+[(5+i, 5+(i+1) % 5, (i+1) % 5, i) for i in range(5)], u)
    for i in range(5): x, z = C[2+i]; go2.boite((x+.42*(i > 1)+.05, 0, z+.52-(.45 if i > 2 else 0)), (.34, .1, .42), q, (0, 30+i*18, 0))
    for e in (-1, 1): go2.met([(-.9, e*.45, .5), (-.3, e*.5, .35), (-.5, e*1.05, .75), (-1.1, e*.85, .95)], [(0, 1, 2, 3)], q); go2.met([(-.9, e*.45, .46), (-.3, e*.5, .31), (-.5, e*1.05, .71), (-1.1, e*.85, .91)], [(3, 2, 1, 0)], q); No.tour([(.10, 0), (.06, .06)], 6, q @ T3(-1.38, e*.36, .62) @ R3(x=-90*e))
# auvent chantourne (karahafu) au-dessus de l'entree
KW, KZ, KH, KY0, KY1 = 6.6, 12.75, 2.75, -13.3, -8.0; kz = lambda x: KZ+KH*(.5+.5*cos(pi*min(1, abs(x)/KW*1.08)))**.85+.75*(abs(x)/KW)**5
kx = [KW*(-1+i/12) for i in range(25)]; kl = [0]
for a, b in zip(kx, kx[1:]): kl.append(kl[-1]+((a-b)**2+(kz(a)-kz(b))**2)**.5)
gv(To, [[(x, y, kz(x)) for y in (KY0, KY1)] for x in kx], (0, 0, 1), rang=[q for q in kl for _ in (0, 1)]); gv(So, [[(x, y, kz(x)-.5) for y in (KY0, KY1)] for x in kx[::2]], (0, 0, -1))
for i in range(6):
    y = KY0+.35+i*.95; P = [[Vector((x, y+b, kz(x)+h)) for b, h in ((-.25, -.03), (-.15, .22), (.15, .22), (.25, -.03))] for x in kx]; Ri.grille(P, rang=[q for q in kl for _ in range(4)], teinte=R.random()*.7, envers=False)
    for s in (-1, 1): Go.tour([(.27, -.05), (.24, .09)], 6, T3(s*KW, y, kz(KW)+.06) @ R3(y=90*s), .2, bas=False)
Ro.fil([(0, KY0-.25, kz(0)+.42), (0, KY0+.5, kz(0)+.36), (0, -10, kz(0)+.36), (0, KY1, kz(0)+.36)], [.34, .42, .42, .42], 8, .5); Go.tour([(.5, 0), (.58, .12), (.40, .2), (.2, .24)], 10, T3(0, KY0-.22, kz(0)+.42) @ R3(x=90))
fr = Lot(); fg = Lot(); y = KY0-.02
q = [[(x, y, kz(x)+.12), (x, y-.28, kz(x)+.12), (x, y-.28, kz(x)-.72+.25*(abs(x)/KW)**2), (x, y, kz(x)-.72+.25*(abs(x)/KW)**2)] for x in kx]; fr.grille(q, ferme=True, envers=True); b = len(fr.v)-100; fr.f += [(b+3, b+2, b+1, b)[::-1], (b+96, b+97, b+98, b+99)[::-1]]
for h, r_ in ((-.02, .07), (-.60, .08)): fg.fil([(x, y-.30, kz(x)+h+(.25*(abs(x)/KW)**2 if h < -.5 else 0)) for x in kx], r_, 4)
Ro.fil([(x, KY0+.02, kz(x)+.26) for x in kx], .24, 5, .3)
# tympan : fond rouge sombre, vagues d'or, plaque
ty = Lot(); xs = [x for x in kx if abs(x) < 5.6]; zb = KZ-.35; ty.grille([[(x, -11.6, zb), (x, -11.6, max(zb+.02, kz(x)-.45))] for x in xs], envers=False)
bx(Bx, (-6.2, -12.0, zb-.45), (6.2, -11.3, zb+.05), .4, .08); [Or.boite((s*6.0, -11.65, zb-.2), (.5, .8, .6)) for s in (-1, 1)]
for s in (-1, 1):
    bx(By, (s*5.4-.25, -12.6, zb-.35), (s*5.4+.25, -8, zb), .5)
    for cx, cz, r0 in ((3.3, .25, .62), (4.35, .12, .42), (2.75, .85, .5)):
        for r in (r0, r0*.66, r0*.33): fg.fil([(s*cx+r*cos(a*pi/8), -11.68, zb+cz+r*sin(a*pi/8)) for a in range(9)], .045, 4)

# ================================================================ interieur
for i in range(12): w = 2*(D-.2)/12; IF.boite((0, -D+.2+w*(i+.5), SOL-.1), (2*W-.4, w-.035, .2), teinte=R.random())
for i in range(1, 12):
    for x in (-9+((i*37) % 11), 2+((i*23) % 9)): IF.boite((x, -D+.2+2*(D-.2)/12*(i+.5), SOL+.001), (.05, 2*(D-.2)/12-.05, .012), teinte=1)
for i in range(10): w = 2*W/10; IC.boite((-W+w*(i+.5), 0, HP+.12), (w-.04, 2*D, .2), teinte=R.random())
for x in (-9.6, -4.8, 0, 4.8, 9.6): IY.boite((x, 0, HP-.42), (.62, 2*D-.4, .85), teinte=R.random()*.6, b=.07)
for y in (-4.6, 4.6): IX.boite((0, y, HP-.1), (2*W-.5, .5, .5), teinte=.4, b=.05)
for x in (-4.8, 4.8):   # jambes de force au fond
    for s in (1,): IY.boite((x, D-1.5, HP-1.55), (.36, 2.6, .36), None, (38, 0, 0), .5)
# meuble a tiroirs de changeur
IX.boite((0, D-1.0, SOL+.2), (9.6, 1.7, .4), teinte=.8, b=.05); IX.boite((0, D-1.0, 9.0), (9.8, 1.8, .35), teinte=.6, b=.05); IF_ = IZ
IZ.boite((0, D-.75, 4.9), (9.2, 1.1, 8.0), teinte=.9)
for s in (-1, 0, 1): IZ.boite((s*4.55, D-1.05, 4.95), (.3, 1.7, 7.9), teinte=.4, b=.03)
for i in range(8):
    for j in range(6):
        x = -4.0+i*1.09+(.38 if i > 3 else 0)-.0; z = 1.62+j*.98; IX.boite((x, D-1.42, z), (.98, .28, .86), teinte=R.random()*.7, b=.03); IO.tour([(.13, 0), (.15, .05), (.08, .12)], 6, T3(x, D-1.56, z) @ R3(x=90), R.random()*.4); IL.boite((x, D-1.575, z+.27), (.42, .02, .17))
for s in (-1, 1): IX.boite((s*2.27, D-1.1, 7.45), (4.3, 1.5, .14), teinte=.3)
etg = []
for i, (x, r) in enumerate(((-3.9, .5), (-2.8, .42), (-1.6, .5), (1.0, .42), (2.1, .52), (3.6, .48))): L = Lot(); L.tour([(r*.6, 0), (r, r*.7), (r*.9, r*1.3), (r*.45, r*1.7), (r*.6, r*2.0), (r*.4, r*2.0)], 10, T3(x, D-1.15, 7.52)); etg.append(L.objet("pots", M(("violet", "rouge", "or_")[i % 3])))
# rouleau peint et etagere murale
rl = Lot(); rl.boite((-W+.36, 0, 7.0), (.06, 2.3, 5.4)); r2 = Lot(); r2.boite((-W+.42, 0, 7.0), (.04, 1.7, 3.9)); [IX.tour([(.16, -1.35), (.16, 1.35)], 8, T3(-W+.42, 0, z) @ R3(x=90)) for z in (4.3, 9.7)]
for s in (-1, 1): IO.boite((-W+.36, s*5.6*0+s*1.5, 9.75), (.3, .12, .3))
IXt = [rl.objet("rouleau", M("violet")), r2.objet("papier", M("creme"))]+[sans_contour(pose([plat(kanji("福", 1.55, .04, M("encre"), res=2)), ], T3(-W+.47, 0, 7.7) @ R3(z=90)))[0], sans_contour(pose([plat(kanji("招財", .62, .04, M("rouge"), vertical=True, res=1))], T3(-W+.47, 0, 6.05) @ R3(z=90)))[0]]

# ================================================================ enseignes, noren, lanternes
ens = []; NO = Lot(); ON = Lot(); T_ = Lot()
def noren(q, w, n, h, textes, taille):
    pw = w/n
    for i in range(n):
        m = 7; P = []; x0 = -w/2+pw*i+.06
        for a in range(m):
            u = a/(m-1); P.append([(x0+(pw-.12)*u, -.16*sin(u*2*pi+i)*(.3+k/5)*.8-.05*k/5, -h*k/5-(.12*sin(u*pi)*(k == 5))) for k in range(6)])
        NO.grille(P, q, envers=True); NO.grille([[(x, y+.05, z) for x, y, z in c] for c in P], q); b = [P[a][5] for a in range(m)]
        ON.fil([Vector(p)+Vector((0, -.02, .10)) for p in b], .06, 4, M=q)
        if textes[i]:
            k = plat(kanji(textes[i], taille, .04, M("creme"), res=2, decoupe=("x", .3), gras=.012)); deplace(k, lambda v: Vector((v.x, v.y-.12-(.16*sin(((v.x+pw/2)/pw)*2*pi+i)*(.3+.5)*.8), v.z))); ens.append(sans_contour(pose([k], q @ T3(x0+pw/2-.06, -.02, -h*.52)))[0])
        else:
            c = q @ T3(x0+pw/2-.06, -.17, -h*.52) @ R3(x=90); r = taille*.42; ON.fil([c @ Vector((r*cos(a*pi/9), r*sin(a*pi/9), 0)) for a in range(19)], .075, 4); [ON.fil([c @ (R3(z=a*90) @ Vector(p)) for p in ((-r*.36, r*.36, 0), (r*.36, r*.36, 0))], .06, 4) for a in range(4)]
    T_.fil([(-w/2-.3, .03, .05), (w/2+.3, .03, .05)], .11, 6, M=q)
    for i in range(n+1): T_.fil([(-w/2+pw*i, 0, .05), (-w/2+pw*i, 0, .55)], .04, 4, M=q)
noren(T3(0, -D-.75, HP-.95), 2*OX-1.3, 6, 2.7, ["", "両", "", "", "替", ""], 1.75); noren(T3(W+.75, (OY0+OY1)/2+.05, HP-.95) @ R3(z=90), 6.4, 2, 2.7, ["両", "替"], 1.75)
# grande piece-enseigne dressee devant le toit
KO = T3(0, -12.55, 19.35) @ R3(-7); ens += pose(grand_koban(7.4, "両替", n=40), KO); Ch = Lot(); Cg = Lot()
for s in (-1, 1): Ch.boite((s*2.75, .35, -.4), (.42, .5, 8.4), KO, b=.06); Cg.boite((s*2.75, .35, 3.9), (.6, .66, .3), KO, b=.05); Cg.tour([(.12, 0), (.26, .16), (.2, .4), (.03, .75)], 8, KO @ T3(s*2.75, .35, 4.0)); Cg.boite((s*2.75, .35, -2.9), (.54, .62, .24), KO)
for z in (-3.55, 3.2): Ch.boite((0, .42, z), (6.2, .34, .42), KO, b=.05)
Ch.boite((0, .45, 0), (5.4, .2, .3), KO); 
for s in (-1, 1): Ch.fil([KO @ Vector((s*2.75, .5, 2.5)), Vector((s*3.4, -8.0, 21.2))], .13, 5)
cr = [(KO @ Vector((1.28*2.37*cos(a), -.05, 3.7*sin(a)))) for a in ()]
# enseigne ronde pendue au coin, potence de fer forge
PO = T3(W+.6, -D-.6, 10.0) @ R3(z=45); 
Ch2 = Lot(); Ch2.fil([(W+.2, -D-.2, 11.0), (W+1.4, -D-1.4, 11.15), (W+2.5, -D-2.5, 11.0)], .10, 6); Ch2.fil([(W+.3, -D-.3, 9.6), (W+.8, -D-.8, 10.4), (W+1.8, -D-1.8, 10.95)], .07, 5)
C2 = T3(W+1.75, -D-1.75, 9.15) @ R3(z=45); ro_ = Lot(); 
for s in (-1, 1): ronde(ro_, 1.35, .34, C2 @ R3(x=90 if s < 0 else -90), 0, 20)
Ch2.fil([(W+1.75, -D-1.75, 10.45), (W+1.75, -D-1.75, 11.1)], .06, 5)
for s in (-1, 1):
    for t_, x, z in (("金", 0, .84), ("宝", 0, -.84)): ens.append(grave(t_, .58, .04, M("grav"), C2 @ Vector((x, s*.2, z)), (0, 0, 45 if s < 0 else 225)))
# plaque du tympan
Pk = Lot(); Pk.boite((0, -11.8, 13.55), (4.3, .3, 1.75), b=.06); Pg = Lot(); Pg.boite((0, -11.97, 13.55), (3.9, .06, 1.4)); Pn = Lot(); Pn.boite((0, -12.01, 13.55), (3.7, .06, 1.2)); ens.append(grave("金福堂", 1.12, .05, M("or_"), (0, -12.07, 13.55), res=2))
# lanternes : deux grosses a l'entree, chapelet sous l'auvent
la = []; 
for x in (-OX-.0, OX): a, b = lanterne((x, -D-1.75, 8.7), 1.0, 2.1); ens += a; la += b
def lampion(c, r=.42, h=.8):
    L = Lot(); L.tour([(r*.55, -h*.45), (r*.95, -h*.2), (r, 0), (r*.95, h*.2), (r*.55, h*.45)], 8, T3(c)); la.append(L.objet("lampion", M("creme"))); Ch.tour([(r*.5, h*.42), (r*.62, h*.45), (r*.62, h*.58), (r*.3, h*.64)], 8, T3(c)); Ch.tour([(r*.3, -h*.62), (r*.62, -h*.56), (r*.62, -h*.44), (r*.5, -h*.42)], 8, T3(c)); Ch2.fil([Vector(c)+Vector((0, 0, h*.6)), Vector(c)+Vector((0, 0, h*.6+.4))], .04, 4)
    for i in range(4): a = pi/4+i*pi/2; Ch.fil([(c[0]+k*cos(a), c[1]+k*sin(a), c[2]+z) for k, z in ((r*.57, -h*.44), (r*1.0, -h*.2), (r*1.04, 0), (r*1.0, h*.2), (r*.57, h*.44))], .03, 3)
def guirlande(p0, p1, n, creux):
    P = [Vector(p0).lerp(Vector(p1), i/16)-Vector((0, 0, creux*sin(pi*i/16))) for i in range(17)]; Ch2.fil(P, .05, 4)
    for i in range(n): t = (i+.5)/n; p = Vector(p0).lerp(Vector(p1), t)-Vector((0, 0, creux*sin(pi*t))); lampion((p.x, p.y, p.z-.85))
guirlande((-16.2, -11.9, 12.3), (-6.3, -12.9, 12.4), 4, .5); guirlande((6.3, -12.9, 12.4), (16.2, -11.9, 12.3), 4, .5); guirlande((16.8, -11.2, 12.3), (16.8, 11.2, 12.3), 6, .6)
for x in (-7.2, 0, 7.2): a, b = lanterne((x, -1.2, 9.6), .8, 1.7); la += b; LI = a; etg += a; IL.fil([(x, -1.2, 11.0), (x, -1.2, 11.6)], .04, 4)
# ================================================================ assemblage
def groupe():
    return dict(
      Murs=[Bz.objet("montants", M("sombre")), Bx.objet("traverses", M("sombrex")), By.objet("poutresy", M("sombrey")), Bc.objet("chevrons", M("bois")), So.objet("sousface", M("sombrex")), Pl.objet("platre", platre), La.objet("laque", M("laque")), No.objet("noir", M("noir")), Or.objet("ferrures", M("or_")), Pi.objet("pierre", M("pierre"))],
      Interieur=[IX.objet("iboisx", boisIx), IY.objet("iboisy", boisIy), IZ.objet("ibois", boisI), IF.objet("sol", solI), IC.objet("plafond", plafI), IO.objet("boutons", M("or_")), IL.objet("etiquettes", M("creme"))]+etg+IXt,
      Toit=[To.objet("nappe", TU), Ri.objet("rondes", TU), Go.objet("abouts", M("or_")), Ro.objet("faitages", M("tuile")), go2.objet("dorures", M("or_"))],
      Enseigne=ens+[NO.objet("noren", M("rouge")), ON.objet("galons", M("creme")), T_.objet("tringles", M("bambou")), Ch.objet("cadre", M("laque")), Cg.objet("epis", M("or_")), Ch2.objet("fers", M("noir")), ro_.objet("ronde", M("or_")), Pk.objet("plaque", M("noir")), Pg.objet("filet", M("or_")), Pn.objet("fondp", M("rouge")), fr.objet("fronton", M("laque")), fg.objet("vagues", M("or_")), ty.objet("tympan", A.matiere("tymp", A.rgb(122, 30, 48), trait=0, ao=1.2))])
os.makedirs(TMP, exist_ok=True)
VUES = {"": dict(cible=(0, 0, 13.0), distance=80, azimut=28, hauteur=9, perso=(-3, -14, 0)), "_facade": dict(cible=(0, -8, 8.5), distance=44, azimut=6, hauteur=4, perso=(-5.5, -13, 0)), "_interieur": dict(cible=(-1, 3, 5.4), distance=12.5, azimut=22, hauteur=3, focale=17, perso=(-7, 3, SOL*.95)), "_arriere": dict(cible=(0, 0, 13), distance=84, azimut=215, hauteur=18, perso=False)}
if PART == "Tout":
    A.vider(); neuf(9); t = []
    for n in ("Murs", "Interieur", "Toit", "Enseigne", "Lueur"): t += A.importer(f"{TMP}/{n}.glb")
    print("total", [(o.name, A.triangles(o)) for o in t]); 
    xs = [o.matrix_world @ Vector(c) for o in t for c in o.bound_box]; print("dimensions", [round(max(p[i] for p in xs)-min(p[i] for p in xs), 2) for i in range(3)])
    for o in t: o.data.transform(Matrix.Scale(.95, 4) @ o.matrix_world); o.matrix_world = Matrix()
    v = dict(VUES); vi = v.pop("_interieur"); sort("Boutique", t, v)
    if os.environ.get("VUES") is None or "_interieur" in os.environ["VUES"]:     # lampes chaudes comme les PointLight a poser dans Roblox
        for x in (-7.2, 0, 7.2):
            for y, e in ((-1.2, 420), (5, 260)): l = bpy.data.lights.new("lampe", "POINT"); l.energy = e*3; l.color = (1, .66, .34); l.shadow_soft_size = .6; lo = bpy.data.objects.new("lampe", l); lo.location = (x, y, 7.2); bpy.context.scene.collection.objects.link(lo)
        A.rendu("rendus/boutique/Boutique_interieur.png", **vi)
else:
    g = groupe(); lu = A.finaliser_lueur("Boutique", [lueur.objet("fenetres", M("creme"))]+la)
    for k, v in g.items():
        n = sum(A.triangles(o) for o in v); print("[total]", k, n, {o.name: A.triangles(o) for o in v if A.triangles(o) > 400})
    if PART == "Compte": raise SystemExit
    for k in PART.split(","):
        # les autres parties restent en place : elles comptent pour l'ombre de contact
        t = A.finaliser("Boutique_"+k, g[k], contour=0, lisse=40)
        for o in t:
            for n in ("sc", "rang", "teinte"):
                if n in o.data.attributes: o.data.attributes.remove(o.data.attributes[n])
        A.exporter(t, f"{TMP}/{k}.glb")
    A.exporter(lu, f"{TMP}/Lueur.glb")
