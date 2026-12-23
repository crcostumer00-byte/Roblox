from outils import *
def ronde(L, r, e, Mx, teinte=0, n=12, bas=False):
    """piece ronde a trou carre ; le listel est peint grace a l'attribut 'rang' (0 au centre, 1 au bord)."""
    h, c, m = e/2, r*.27, n//4; ph = -pi*.75
    cer = lambda q, z: [(q*cos(2*pi*k/n+ph), q*sin(2*pi*k/n+ph), z) for k in range(n)]
    car = lambda q, z: [(-q, -q, z), (q, -q, z), (q, q, z), (-q, q, z)]
    v = cer(r, -h)+cer(r, h)+car(c, h)+car(c, -h); f = [(k, (k+1) % n, n+(k+1) % n, n+k) for k in range(n)]
    def couronne(b, d, inv):
        g = []
        for s in range(4):
            k0 = round(s*n/4); k1 = round((s+1)*n/4); mi = (k0+k1)//2
            for k in range(k0, k1): g.append((b+k, b+(k+1) % n, d+(s if k < mi else (s+1) % 4)))
            g.append((b+mi, d+(s+1) % 4, d+s))
        return [q[::-1] for q in g] if inv else g
    f += couronne(n, 2*n, False)+[(2*n+i, 2*n+4+i, 2*n+4+(i+1) % 4, 2*n+(i+1) % 4) for i in range(4)]
    if bas: f += couronne(0, 2*n+4, True)
    L.met(v, f, Mx, teinte, [.98]*n+[1.0]*n+[.36]*8)
def koban(L, r, e, Mx, teinte=0, n=12, bas=False):
    """grande piece ovale."""
    o = lambda q, z: [(q*.62*cos(2*pi*k/n)*(1+.10*abs(cos(2*pi*k/n))), q*sin(2*pi*k/n), z) for k in range(n)]
    h = e/2; v = o(r, -h)+o(r, h)+[(0, 0, h), (0, 0, -h)]
    f = [(k, (k+1) % n, n+(k+1) % n, n+k) for k in range(n)]+[(n+k, n+(k+1) % n, 2*n) for k in range(n)]
    if bas: f += [((k+1) % n, k, 2*n+1) for k in range(n)]
    L.met(v, f, Mx, teinte, [.98]*n+[1.0]*n+[0, 0])
def tas(rx, ry, h, nb, r, graine, piles=3, decal=(0, 0, 0), e=.17, n=10, puiss=1.0):
    """butte : coeur bossele couvert de pieces posees sur la pente, piles autour."""
    R = random.Random(graine); L = Lot(); D = Vector(decal)
    def H(x, y):   # butte principale bombee + epaulement sur le cote
        a = h*max(0, 1-((x/rx)**2+(y/ry)**2)**.72)**.95; u, w = x-rx*.42, y+ry*.25
        return max(a, h*.50*max(0, 1-((u/rx/.56)**2+(w/ry/.6)**2)**.9)**.75)
    def nor(x, y): d = .15; return Vector((H(x-d, y)-H(x+d, y), H(x, y-d)-H(x, y+d), 2*d)).normalized()
    an = []
    for i in range(9):
        q = 1.0-i/8*.98; an.append([(rx*q*cos(2*pi*k/20)*.98, ry*q*sin(2*pi*k/20)*.98, max(0, H(rx*q*.98*cos(2*pi*k/20), ry*q*.98*sin(2*pi*k/20))-.02)) for k in range(20)])
    c = Lot(); c.met([p for a in an for p in a], [(i*20+k, i*20+(k+1) % 20, (i+1)*20+(k+1) % 20, (i+1)*20+k) for i in range(8) for k in range(20)]+[tuple(range(160, 180))], T3(D), 1.0)
    pts = []; k = 0; nb0 = nb
    while len(pts) < nb and k < 40000:    # semis regulier : distance minimale entre pieces
        k += 1; a = R.uniform(0, 2*pi); q = R.random()**.5*1.02; x, y = rx*q*cos(a), ry*q*sin(a); z = H(x, y)
        dm = r*(1.05 if k < 8000 else .8 if k < 20000 else .55)
        if all((x-u)**2+(y-w)**2+(z-t)**2 > dm*dm for u, w, t in pts): pts.append((x, y, z))
    for x, y, z in pts:
        N = nor(x, y); N = (N+Vector((R.gauss(0, .2), R.gauss(0, .2), .15))).normalized()
        if R.random() < .06: N = (N+Vector((R.uniform(-1, 1), R.uniform(-1, 1), 0))*1.3).normalized()
        q = N.to_track_quat("Z", "Y").to_matrix().to_4x4() @ R3(z=R.uniform(0, 360)); s = r*R.uniform(.85, 1.12)
        p = D+Vector((x, y, max(z, .06)))+N*(R.uniform(.02, .16)*r)
        low = min((q @ Vector((s*cos(t), s*sin(t), 0))).z for t in (0, 1, 2, 3, 4, 5, 6)); p.z = max(p.z, D.z-low+.03) if z < r*.5 else p.z
        (koban if R.random() < .42 else ronde)(L, s, e, T3(p) @ q, R.random()**2*.9, n, bas=N.z < .6)
    for i in range(piles):   # piles bien rangees au pied
        a = 2*pi*(i+R.uniform(-.2, .2))/piles-1.9; x, y = rx*1.0*cos(a), ry*1.0*sin(a); m = R.randint(3, 7)
        for j in range(m): ronde(L, r*.95, e*1.35, T3(D+Vector((x+R.gauss(0, .05*r), y+R.gauss(0, .05*r), e*1.35*(j+.5)))) @ R3(z=R.uniform(0, 90)), R.random()*.6, n)
    return [L.objet("pieces", M("or_"))], [c.objet("coeur", M("or_"))]

if __name__ == "__main__":
    if voulu("Piece"):
        neuf(); L = Lot(); r = .75; n = 28
        prof = [(r*.80, .055), (r*.84, .085), (r*.96, .085), (r, .055), (r, -.055), (r*.96, -.085), (r*.84, -.085), (r*.80, -.055)]
        v = []; f = []; c = r*.24
        # profil ferme : champ, listel, tranche, listel du carre, trou
        def carre(a, q):   # rayon du carre arrondi a l'angle a
            return q/max(abs(cos(a)), abs(sin(a)))
        for k in range(n):
            a = 2*pi*k/n+pi/4
            for q, y in prof: v.append((q*cos(a), y, r+q*sin(a)))
            for q, y in ((c*1.45, -.055), (c*1.40, -.085), (c, -.085), (c, .085), (c*1.40, .085), (c*1.45, .055)): q = carre(a, q); v.append((q*cos(a), y, r+q*sin(a)))
        m = 14
        for k in range(n):
            for j in range(m): f.append((k*m+j, k*m+(j+1) % m, ((k+1) % n)*m+(j+1) % m, ((k+1) % n)*m+j))
        L.met(v, f); p = [L.objet("piece", A.matiere("orp", A.OR, OR_OMBRE, motif=reflets, usure=.7, ao=.12, trait=.012, encre=A.ENCRE_CHAUDE), recalc=True)]
        g = A.matiere("grav", A.rgb(168, 84, 38), trait=0, ombrage=False, pinceau=0, ao=.02)
        for s in (-1, 1):
            for t, x, z in (("福", 0, 1), ("宝", 0, -1), ("大", 1, 0), ("金", -1, 0)): p.append(grave(t, .30, .05, g, (x*r*.555*(1 if s < 0 else -1), s*.055, r+z*r*.555), (0, 0, 0 if s < 0 else 180)))
        fini("Piece", p, dict(cible=(0, 0, .75), distance=4.2, azimut=28, hauteur=10, perso=False), contour=.03, texture=512)
    def dresse(objs, x, y, z, rx=0, ry=0, rz=0): return pose(objs, T3(x, y, z) @ R3(rx, ry, rz))
    def liasse(c, l, n, rot=0):      # koban empiles, tenus par une bande de papier
        L = Lot(); B = Lot(); q = T3(c) @ R3(z=rot)
        for i in range(n): koban(L, l, .1, q @ T3(0, 0, .11*i+.06) @ R3(z=(i*37 % 7)-3), (i % 3)*.3)
        w = l*.72; h = n*.11+.05; B.grille([[(-w, -l*.2, 0), (-w, l*.2, 0)], [(-w, -l*.2, h), (-w, l*.2, h)], [(w, -l*.2, h), (w, l*.2, h)], [(w, -l*.2, 0), (w, l*.2, 0)]], q); return [L.objet("liasse", M("or_")), B.objet("bande", M("creme"))]
    V = dict(azimut=20)
    for nom, a, vue in (("TasPiecesA", dict(rx=1.45, ry=1.25, h=1.2, nb=66, r=.35, graine=4, piles=2, e=.1), dict(cible=(0, 0, .7), distance=9, azimut=20, hauteur=22, perso=(-3, 1.5, 0))),
                        ("TasPiecesB", dict(rx=2.7, ry=2.3, h=2.5, nb=165, r=.48, graine=8, piles=4, e=.13), dict(cible=(0, 0, 1.4), distance=15, azimut=20, hauteur=20, perso=(-5, 1.5, 0))),
                        ("TasPiecesC", dict(rx=4.7, ry=4.0, h=5.2, nb=300, r=.68, graine=15, piles=6, e=.17), dict(cible=(0, 0, 2.8), distance=25, azimut=20, hauteur=16, perso=(-7.5, 0, 0)))):
        if not voulu(nom): continue
        neuf(); p, c = tas(**a); p += c
        if nom == "TasPiecesA": p += dresse(grand_koban(1.35, "", n=20, detail=1), .1, -.55, 1.12, -24, 14, 12)
        if nom == "TasPiecesB": p += dresse(grand_koban(2.3, "千両", n=24, res=1), -.5, -.35, 2.65, -14, -13, -8) + bourse((1.75, -1.75, 0), .82, "violet", 25) + liasse((-2.0, -1.95, 0), .55, 5, 60)
        if nom == "TasPiecesC":
            p += dresse(grand_koban(3.6, "千両", n=28, res=1), -.2, -.5, 5.3, -12, -12, -6) + dresse(grand_koban(2.5, "大吉", n=24, res=1), 2.7, -2.0, 2.9, -26, 17, 24) + bourse((-3.3, -3.0, 0), 1.15, "violet", -30) + bourse((3.9, -2.8, 0), .95, "rouge", 35, graine=3)
            p += liasse((-1.2, -4.35, 0), .8, 6, 75) + liasse((.9, -4.45, 0), .8, 4, 100)
        fini(nom, p, vue, contour=.025 if nom == "TasPiecesA" else .035)
