from commun import *
A.vider()
CLAIR, FEU, BRAISE = A.rgb(255,234,184), A.LUEUR, A.LUEUR_ROUGE
def aplat(nom, c, **k): return A.matiere(nom, c, trait=0, ombrage=False, ao=.001, pinceau=0, **k)
def face(d=12, az=18, h=6): return dict(cible=(0,0,0), distance=d, azimut=az, hauteur=h, perso=False, sol=False)
def etoile(n, R, creux, rnd, ph=0, ecart=.35, ry=1.0):
    p = []
    for i in range(n):
        a = 2*math.pi*(i+rnd.uniform(-.18, .18))/n+ph; g = R*(1-ecart*((i*5) % 3)/2-rnd.uniform(0, .08)); b = 2*math.pi*(i+.5)/n+ph; c = R*creux*rnd.uniform(.85, 1.12)
        p += [(g*math.cos(a), g*math.sin(a)*ry), (c*math.cos(b), c*math.sin(b)*ry)]
    return p
def lentille(nom, sec, mat, ferme=False):
    """sec : (centre 3D interieur, centre 3D exterieur, demi-epaisseur) ; section en losange, attribut 'bande' 0 dedans, 1 dehors."""
    s, f = [], []; n = len(sec)
    for a, b, e in sec: a, b = V(a), V(b); m = a+(b-a)*.42; s += [a, m+V((0,-e,0)), b, m+V((0,e,0))]
    for i in range(n if ferme else n-1):
        for j in range(4): f.append((4*i+j, 4*i+(j+1) % 4, 4*((i+1) % n)+(j+1) % 4, 4*((i+1) % n)+j))
    if not ferme: f += [(3, 2, 1, 0), tuple(4*(n-1)+j for j in range(4))]
    o = A.maillage(nom, s, f, mat); attribut(o, "bande", lambda p, i: (0, .42, 1, .42)[i % 4]); return o
def feu(N, c):
    b = N.math("ADD", lit(N, "bande"), N.math("MULTIPLY", N.math("SUBTRACT", N.bruit(1.6, 2), .5), .30)); c = N.mel(N.seuil(b, .34, .015), c, FEU); return N.mel(N.seuil(b, .66, .015), c, BRAISE)
def choc():
    rnd = random.Random(5); o = [A.profil("c1", etoile(14, 3.0, .52, rnd, .1), .20, aplat("braise", BRAISE), biseau=0), A.profil("c2", etoile(13, 2.15, .55, rnd, .35, .28), .38, aplat("feu", FEU), biseau=0), A.profil("c3", etoile(10, 1.25, .58, rnd, .2, .25), .54, aplat("clair", CLAIR), biseau=0)]
    for i in range(9):                    # traits de vitesse detaches
        a = 2*math.pi*(i+.5+rnd.uniform(-.2, .2))/9; r0 = rnd.uniform(2.35, 2.6); r1 = r0+rnd.uniform(.35, .75); w = .07; c, s = math.cos(a), math.sin(a); o.append(A.profil("t", [(c*r0, s*r0), (c*(r0+r1)/2-s*w, s*(r0+r1)/2+c*w), (c*r1, s*r1), (c*(r0+r1)/2+s*w, s*(r0+r1)/2-c*w)], .16, aplat("clair2", CLAIR), biseau=0))
    produire("Fx_Choc", o, contour=.055, texture=256, integre=True, lisse=20, vues=[face(11), face(11, 65, 10)])
def onde():
    rnd = random.Random(8); n = 88; S = []; dent = [rnd.random() for _ in range(n)]
    for i in range(n):
        a = 2*math.pi*i/n; c, s = math.cos(a), math.sin(a); larg = .62+.26*math.sin(a*3+1)+.14*math.sin(a*7); pic = (i % 2)*(.16+.42*dent[i]**2); re = 2.42+pic; ri = 2.42-larg*.72-(i % 4 == 2)*.20*dent[i]; S.append(((c*ri, 0, s*ri), (c*re, 0, s*re), .10+.10*larg))
    o = [lentille("onde", S, A.matiere("onde", CLAIR, motif=feu, trait=0, ombrage=False, ao=.001, pinceau=0), True)]
    for i in range(12):
        a = 2*math.pi*(i+rnd.uniform(-.3, .3))/12; r = rnd.uniform(2.9, 3.0)-.06; q = rnd.uniform(.08, .17); o.append(A.profil("e", [(math.cos(a)*r*.94+q*math.cos(b+a), math.sin(a)*r*.94+q*math.sin(b+a)*.8) for b in (0, 1.9, 3.6)], .12, aplat("eclat", FEU), biseau=0))
    produire("Fx_Onde", o, contour=.05, texture=512, integre=True, lisse=20, vues=[face(11), face(11, 65, 10)])
def slash():
    rnd = random.Random(3); m = A.matiere("slash", CLAIR, motif=lambda N, c: N.mel(N.seuil(N.math("SUBTRACT", 1.0, lit(N, "bande")), .30, .015), c, N.mel(N.seuil(N.math("ADD", N.math("SUBTRACT", 1.0, lit(N, "bande")), N.math("MULTIPLY", N.math("SUBTRACT", N.bruit(1.4, 2), .5), .4)), .68, .015), FEU, BRAISE)), trait=0, ombrage=False, ao=.001, pinceau=0); o = []
    def arc(R, a0, a1, w, e, n=34, dz=-2.4, frange=0):
        S = []
        for i in range(n+1):
            t = i/n; a = math.radians(a0+(a1-a0)*t); k = max(.012, math.sin(math.pi*t**.72))**1.15; c, s = math.cos(a), math.sin(a); ri = R-w*k*(1-frange*(i % 4 == 1 or i in (10, 19))*(.15+.6*rnd.random())*(t > .2)); S.append(((c*ri, 0, s*ri*.8+dz), (c*R, 0, s*R*.8+dz), max(.004, e*k)))
        return lentille("arc", S, m)
    o.append(arc(4.15, 172, 8, 1.15, .17, frange=.9)); o.append(arc(2.72, 150, 52, .24, .07, 18)); o.append(arc(2.32, 128, 34, .16, .05, 16)); o.append(arc(4.55, 120, 40, .13, .05, 16))
    for x in o: soude(x, .002)
    produire("Fx_Slash", o, contour=.05, texture=512, integre=True, lisse=20, vues=[face(13), face(13, 65, 10)])
def fissure():
    rnd = random.Random(11); noir = aplat("trou", A.rgb(62,26,46)); lave = aplat("lave", BRAISE); vif = aplat("vif", FEU); B = []; n = 9
    for i in range(n):                    # branches en zigzag : axe et demi-largeurs
        a = 2*math.pi*(i+rnd.uniform(-.25, .25))/n; L = 4.0*(1 if i % 3 == 0 else rnd.uniform(.58, .86)); P = []; k = 6
        for j in range(k+1): t = j/k; b = a+(.11*(1 if j % 2 else -1)*rnd.uniform(.5, 1.1) if 0 < j < k else 0); P.append((V((math.cos(b), math.sin(b), 0))*(.55+(L-.55)*t), .46*(1-t)**.8*(1 if j % 2 else .72)+.012))
        B.append((a, P))
    def pate(nom, f, r0, ep, mat, z):     # contour unique : centre + branches
        g, h = [], []; s, fc = [], []
        for a, P in B:
            q = len(s); m = P[:max(3, int(len(P)*(1 if f > .9 else .72)))]
            for j, (p, w) in enumerate(m):
                d = (m[min(j+1, len(m)-1)][0]-m[max(j-1, 0)][0]).normalized(); u = V((-d.y, d.x, 0)); w = w*f*(1 if j < len(m)-1 else .03); s += [p-u*w, p+u*w]
            c = V((math.cos(a), math.sin(a), 0))*.0; s.append(c); fc.append((len(s)-1, q, q+1)); fc += [(q+2*j, q+2*j+2, q+2*j+3, q+2*j+1) for j in range(len(m)-1)]
        k = len(s); 
        for i in range(18): a = 2*math.pi*i/18; r = r0*(1 if i % 2 else .74); s.append(V((math.cos(a)*r, math.sin(a)*r, 0)))
        fc.append(tuple(range(k, k+18))); o = libre(nom, [v+V((0,0,z)) for v in s], fc, mat); 
        for p in o.data.polygons:
            if p.normal.z < 0: p.flip()
        return o
    o = [pate("trou", 1, .95, 0, noir, .03), pate("lave", .52, .60, 0, lave, .05)]; p0 = [(.62*(1 if i % 2 else .45)*math.cos(i*.571+.2), .62*(1 if i % 2 else .45)*math.sin(i*.571+.2), .075) for i in range(11)]; o.append(libre('vif', p0+[(0, 0, .075)], [(i, (i+1) % 11, 11) for i in range(11)], vif))
    terre = A.matiere("terre", A.OCRE, trait=0, ombrage=False, ao=.25, pinceau=.12); m2 = A.matiere("tranche", A.OCRE_OMBRE, trait=0, ombrage=False, ao=.25, pinceau=0)
    for i in range(n):                    # plaques de sol soulevees entre les fissures
        a0, a1 = B[i][0], B[(i+1) % n][0]+(6.283 if i == n-1 else 0); am = (a0+a1)/2; r = rnd.uniform(1.55, 1.95); l = rnd.uniform(.7, 1.15); da = (a1-a0)*.27; P = [V((math.cos(b)*q, math.sin(b)*q, 0)) for b, q in ((am-da*.55, r), (am+da*.5, r*1.03), (am+da, r+l*.7), (am+da*.1, r+l), (am-da*.95, r+l*.62))]; h = rnd.uniform(.28, .50); d = V((math.cos(am), math.sin(am), 0))
        H = [p+V((0, 0, .05+h*max(0, 1-((p.dot(d))-r)/l))) for p in P]; k = len(P); x = A.maillage("plaque", H+[V((p.x, p.y, 0)) for p in P], [tuple(range(k)), tuple(range(2*k-1, k-1, -1))]+[(j, (j+1) % k, k+(j+1) % k, k+j) for j in range(k)], terre); x.data.materials.append(m2)
        for p in x.data.polygons: p.material_index = 0 if p.normal.z > .5 else 1
        o.append(x)
    for x in o:
        for v in x.data.vertices: v.co.x *= 1.19; v.co.y *= 1.15
    produire("Fx_Fissure", o, contour=.04, texture=512, integre=True, lisse=20, vues=[dict(cible=(0,0,.2), distance=14, azimut=20, hauteur=35, perso=(-3.5,3.5,0))])
def fumee(nom, lobes, graine):
    def mo(N, c):
        z = N.math("ADD", N.axes()[2], N.math("MULTIPLY", N.math("SUBTRACT", N.bruit(1.1, 2), .5), .9)); c = N.mel(N.seuil(z, .38, .02), c, A.rgb(252,216,160)); return N.mel(N.seuil(z, -.52, .02), A.rgb(176,104,92), c)
    m = A.matiere("fumee", A.rgb(228,164,108), motif=mo, trait=.05, ombrage=False, ao=.55, pinceau=0); o = fusion(nom, [A.boule("l", c, r, m) for *c, r in lobes], m, voxel=.075, tris=2200, lisse=1); g = sum((V(l[:3]) for l in lobes), V())/len(lobes)
    def enc(e):
        pris = []
        for i, (*c, r) in sorted(enumerate(lobes), key=lambda t: -t[1][3]):
            c = V(c); d = (c-g); d = d.normalized() if d.length > .15 else V((0,-1,0))
            for k, dd in enumerate((d, (d*.3+V((0, -1 if i % 2 else 1, .1))).normalized())):
                p = c+dd*r; h = e.rayon(p, -dd, 5)
                if not h or (h[0]-p).length > r*.22: continue      # lobe cache de ce cote
                u, w = repere(dd); s = 1 if (i+k) % 2 else -1; q = r*(.62 if k == 0 else .56)
                if any((h[0]-a).length < (q+b)*1.02 for a, b in pris): continue
                pris.append((h[0], q)); e.trait([p+(u*a+w*b)*q for a, b in spirale(0, 0, 1, 1.35, i*1.7+k, s, 26)], .105*(r/.9)**.5, -dd, forme=ATTAQUE, saut=.4)
    produire(nom, [o], contour=.06, texture=512, encre=enc, integre=True, lisse=60, vues=[face(7.5, 15, 8), face(7.5, 130, 8)])
FU = {"Fx_FumeeA": ([(0,0,.1,1.02),(-.88,-.1,-.25,.70),(.86,.1,-.2,.74),(.15,-.75,-.38,.64),(-.2,.75,-.3,.66),(-.35,-.2,.86,.62),(.55,.1,.72,.56)], 1),
      "Fx_FumeeB": ([(-.35,0,-.1,.95),(.65,-.1,.22,.80),(1.18,.1,-.38,.46),(-1.12,.1,-.42,.5),(.1,-.65,-.42,.58),(.05,.65,-.35,.60),(-.45,-.1,.72,.55)], 2),
      "Fx_FumeeC": ([(0,0,-.45,.92),(.05,-.05,.42,.80),(-.72,.05,-.62,.58),(.74,-.05,-.55,.60),(0,-.62,-.62,.52),(0,.62,-.55,.54),(.42,.1,1.0,.48),(-.40,0,.82,.42)], 3)}
F = {"Fx_Choc": choc, "Fx_Onde": onde, "Fx_Slash": slash, "Fx_Fissure": fissure}
for n in choisis([*F, *FU]): F[n]() if n in F else fumee(n, *FU[n])
