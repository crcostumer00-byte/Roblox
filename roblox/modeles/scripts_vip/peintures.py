"""Peintures originales dessinees par programme (tapis, paravent, caissons, fresques). Aucun fichier exterieur."""
import math, random, os
from PIL import Image, ImageDraw, ImageFont, ImageFilter
pi, sin, cos = math.pi, math.sin, math.cos
ICI = os.path.dirname(os.path.abspath(__file__)); TMP = os.path.join(ICI, "_peintures"); os.makedirs(TMP, exist_ok=True)
OR, OR_C, OR_F, OR_O = (240,178,60), (255,222,128), (214,140,52), (160,82,36)
ROUGE, ROUGE_F, NUIT, NUIT_C, NUIT_F = (196,40,40), (126,24,44), (50,46,112), (92,88,172), (34,26,72)
CREME, ENCRE, ROSE, ROSE_C, MAUVE = (246,218,172), (56,24,46), (226,122,176), (255,190,206), (132,70,158)
VERT, VERT_C, VERT_F = (62,98,84), (112,146,92), (38,58,72)
class Toile:
    """dessin en unites libres (w x h), origine en bas a gauche, surechantillonne 2x."""
    def __init__(s, w, h, px=1024, fond=OR):
        s.w, s.h = w, h; s.k = px*2/max(w, h); s.im = Image.new("RGB", (round(w*s.k), round(h*s.k)), fond); s.d = ImageDraw.Draw(s.im); s.o = (0, 0)
    def p(s, q): return ((q[0]+s.o[0])*s.k, s.im.height-(q[1]+s.o[1])*s.k)
    def poly(s, pts, c, trait=None, l=.05):
        q = [s.p(x) for x in pts]; s.d.polygon(q, fill=c)
        if trait: s.ligne(list(pts)+[pts[0]], trait, l)
    def ligne(s, pts, c, l=.05):
        """l : largeur, ou fonction(t) pour un trait au pinceau."""
        P = [s.p(x) for x in pts]; n = len(P)
        if callable(l):
            for i in range(n-1):
                m = max(1, int(math.dist(P[i], P[i+1])/2))
                for j in range(m):
                    t = (i+j/m)/(n-1); r = l(t)*s.k/2; x = P[i][0]+(P[i+1][0]-P[i][0])*j/m; y = P[i][1]+(P[i+1][1]-P[i][1])*j/m; s.d.ellipse((x-r, y-r, x+r, y+r), fill=c)
        else: s.d.line(P, fill=c, width=max(1, round(l*s.k)), joint="curve")
    def rond(s, c, r, coul, trait=None, l=.05, ry=None):
        x, y = s.p(c); a, b = r*s.k, (ry or r)*s.k; s.d.ellipse((x-a, y-b, x+a, y+b), fill=coul, outline=trait, width=max(1, round(l*s.k)) if trait else 0)
    def rect(s, x, y, w, h, c, trait=None, l=.05): s.poly([(x, y), (x+w, y), (x+w, y+h), (x, y+h)], c, trait, l)
    def texte(s, t, c, taille, coul, gras=.02):
        f = ImageFont.truetype("/usr/share/fonts/opentype/ipafont-gothic/ipag.ttf", round(taille*s.k)); s.d.text(s.p(c), t, font=f, fill=coul, anchor="mm", stroke_width=round(gras*taille*s.k), stroke_fill=coul)
    def grain(s, coul, n, tmin, tmax, graine=1, zone=None):
        R = random.Random(graine); x0, y0, w, h = zone or (0, 0, s.w, s.h)
        for _ in range(n): r = R.uniform(tmin, tmax); s.rond((x0+R.random()*w, y0+R.random()*h), r, coul, ry=r*R.uniform(.5, 1))
    def garde(s, nom): f = os.path.join(TMP, nom+".png"); s.im.resize((s.im.width//2, s.im.height//2), Image.LANCZOS).save(f); return f
def teinte(R): f = R.uniform(.93, 1.05); return tuple(min(255, int(c*f)) for c in OR)
def cr(pts, n=40):
    P = [tuple(2*a-b for a, b in zip(pts[0], pts[1]))]+list(pts)+[tuple(2*a-b for a, b in zip(pts[-1], pts[-2]))]; r = []; m = len(pts)-1
    for i in range(n):
        t = i/(n-1)*m; k = min(int(t), m-1); t -= k; a, b, c, d = P[k:k+4]; r.append(tuple(.5*(2*b[j]+(c[j]-a[j])*t+(2*a[j]-5*b[j]+4*c[j]-d[j])*t*t+(3*b[j]-a[j]-3*c[j]+d[j])*t**3) for j in (0, 1)))
    return r
def ecailles(T, x0, y0, w, h, r, c1, c2, c3):
    """seigaiha : vagues en eventails."""
    ny = int(h/(r*.5))+3; nx = int(w/(2*r))+3
    for j in range(ny, -2, -1):
        for i in range(-1, nx):
            c = (x0+i*2*r+(r if j % 2 else 0), y0+j*r*.5-r*.5)
            for k, q in ((1, c2), (.90, c1), (.66, c2), (.56, c3), (.32, c2), (.22, c1)): T.rond(c, r*k, q)
def fleur(T, c, r, c1, c2, trait, petales=5, rot=0, l=.05, coeur=OR):
    for k in range(petales):
        a = rot+2*pi*k/petales+pi/2; u = (cos(a), sin(a)); v = (-u[1], u[0]); g = pi/petales; q = []
        for x, y in ((.12, 0), (.45, .8), (.8, 1.0), (1.0, .55), (.88, 0), (1.0, -.55), (.8, -1.0), (.45, -.8)): b = y*math.tan(g)*.62; q.append((c[0]+r*(x*u[0]+b*v[0]), c[1]+r*(x*u[1]+b*v[1])))
        T.poly(cr(q+[q[0]], 26), c1, trait, l); T.ligne([(c[0]+r*.2*u[0], c[1]+r*.2*u[1]), (c[0]+r*.6*u[0], c[1]+r*.6*u[1])], c2, l*1.6)
    T.rond(c, r*.17, coeur, trait, l)
def nuage(T, x, y, l, h, c, trait=None, e=.06, graine=0):
    """bande de brume stylisee aux bouts ronds, trois etages."""
    R = random.Random(graine)
    for i, (dx, lg) in enumerate(((0, 1), (R.uniform(-.25, .25), .72), (R.uniform(-.3, .3), .42))):
        yy = y+i*h*.62; L = l*lg; X = x+dx*l*.5; pts = [(X-L/2+h/2*cos(a), yy+h/2*sin(a)) for a in [pi/2+pi*k/12 for k in range(13)]]+[(X+L/2+h/2*cos(a), yy+h/2*sin(a)) for a in [-pi/2+pi*k/12 for k in range(13)]]; T.poly(pts, c, trait, e)
def volute(T, x, y, r, c, l, s=1, tours=1.5, dep=0):
    T.ligne([(x+s*r*(1-.85*t/30)*cos(dep+2*pi*tours*t/30), y+r*(1-.85*t/30)*sin(dep+2*pi*tours*t/30)) for t in range(31)], c, l)

def tapis(W, H):
    T = Toile(W, H, 1024, ROUGE_F); b = .35
    T.rect(b, b, W-2*b, H-2*b, OR); T.rect(b+.18, b+.18, W-2*b-.36, H-2*b-.36, NUIT)
    m = 1.0   # frise de grecques arrondies
    def frise(n, f):
        for i in range(n): f((i+.5)/n)
    for y in (m, H-m): frise(int(W/1.05), lambda t: (T.rond((m+t*(W-2*m), y), .36, OR), T.rond((m+t*(W-2*m), y), .26, NUIT), T.rond((m+t*(W-2*m), y), .13, ROSE)))
    for x in (m, W-m): frise(int(H/1.05), lambda t: (T.rond((x, m+t*(H-2*m)), .36, OR), T.rond((x, m+t*(H-2*m)), .26, NUIT), T.rond((x, m+t*(H-2*m)), .13, ROSE)))
    e = 1.65; T.rect(e, e, W-2*e, H-2*e, OR); e += .16; T.rect(e, e, W-2*e, H-2*e, ROUGE)
    # losanges discrets
    for i in range(-20, 60):
        T.ligne([(e+i*1.2, e), (e+i*1.2+H-2*e, H-e)], (178,34,40), .06); T.ligne([(e+i*1.2, e), (e+i*1.2-H+2*e, H-e)], (178,34,40), .06)
    T.rect(0, 0, 0, 0, ROUGE)
    S = Toile(W, H, 1024, NUIT); ecailles(S, 0, 0, W, H, .8, NUIT, OR_F, NUIT_C)
    # angles en vagues
    M = Image.new("L", T.im.size, 0); D = ImageDraw.Draw(M); R = 4.2
    for x in (e, W-e):
        for y in (e, H-e):
            q = [T.p((x+(1 if x < W/2 else -1)*R*r*cos(a), y+(1 if y < H/2 else -1)*R*r*sin(a))) for a, r in [(k/40*pi/2, 1+.09*abs(sin(k/40*pi*2.5))) for k in range(41)]]+[T.p((x, y))]; D.polygon(q, fill=255)
    T.im.paste(S.im, (0, 0), M)
    for x in (e, W-e):
        for y in (e, H-e): T.ligne([(x+(1 if x < W/2 else -1)*R*r*cos(a), y+(1 if y < H/2 else -1)*R*r*sin(a)) for a, r in [(k/40*pi/2, 1+.09*abs(sin(k/40*pi*2.5))) for k in range(41)]], OR, .18)
    for z in (0, .02):   # retablir le cadre exterieur recouvert par les traits
        pass
    # medaillon
    c = (W/2, H/2); R0 = min(W, H)*.30
    def lobe(r, n, a): return [(c[0]+r*(1+a*abs(sin(n*t/2)))*cos(t), c[1]+r*(1+a*abs(sin(n*t/2)))*sin(t)) for t in [2*pi*k/160 for k in range(161)]]
    T.poly(lobe(R0*1.12, 12, .10), OR); T.poly(lobe(R0*1.06, 12, .10), NUIT_F); T.poly(lobe(R0*.93, 12, .10), OR_F); T.poly(lobe(R0*.89, 12, .10), NUIT)
    for k in range(12): a = 2*pi*k/12; volute(T, c[0]+R0*.74*cos(a), c[1]+R0*.74*sin(a), R0*.13, OR, .09, 1 if k % 2 else -1, 1.3, a)
    T.rond(c, R0*.58, ROUGE, OR, .14); fleur(T, c, R0*.54, OR, OR_O, ROUGE_F, 8, 0, .07, ROUGE); fleur(T, c, R0*.27, ROSE_C, ROSE, ROUGE_F, 5, .3, .05, OR)
    # rameaux de fleurs de part et d'autre
    for s in (-1, 1):
        x0 = c[0]+s*(R0*1.25)
        T.ligne(cr([(x0, c[1]), (x0+s*1.3, c[1]+.9), (x0+s*2.6, c[1]+.2), (x0+s*3.9, c[1]+.9)], 40), OR, lambda t: .2*(1-t)+.05); T.ligne(cr([(x0, c[1]), (x0+s*1.3, c[1]-.9), (x0+s*2.6, c[1]-.2), (x0+s*3.9, c[1]-.9)], 40), OR, lambda t: .2*(1-t)+.05)
        for dx, dy, r in ((1.3, 1.1, .75), (2.7, -.2, .85), (3.9, 1.1, .55), (1.3, -1.2, .65), (3.9, -1.2, .6)): fleur(T, (x0+s*dx, c[1]+dy), r, OR_C if r > .7 else ROSE_C, OR_O, ROUGE_F, 5, dx, .05, ROUGE)
    return T.garde("tapis")
def eventail(W=12.4, H=6.2):
    """eventail du trone : or, soleil, vagues et pins ; centre en bas au milieu."""
    T = Toile(W, H, 1024, OR); c = (W/2, 0); R = random.Random(5)
    for r, q in ((6.4, (250,196,84)), (5.5, OR), (4.6, (250,200,96)), (3.6, OR)): T.rond(c, r, q)
    T.rond((W/2, 3.5), 1.45, (255,206,150), OR_F, .1); T.rond((W/2, 3.5), 1.22, (255,240,200), (244,206,140), .06)      # lune pleine
    for x, y, l, h, g in ((3.6,3.6,2.3,.4,1), (8.9,3.7,2.3,.4,2), (6.9,4.75,2.0,.34,3), (5.2,2.55,2.2,.34,4)): nuage(T, x, y, l, h, OR_C, OR_F, .05, g)
    for s in (-1, 1):
        X = lambda x: W/2+s*x*.80; pin(T, [(X(5.6),.7), (X(4.6),1.7), (X(4.9),2.6), (X(3.9),3.3)], .4); pin(T, [(X(4.7),1.9), (X(3.4),2.1)], .2)
        for x, y, r in ((3.9,3.4,.55), (4.9,2.45,.46), (3.3,2.15,.5), (5.4,1.55,.36)): aiguilles(T, X(x), y, r)
    S = Toile(W, H, 1024, NUIT); ecailles(S, 0, 0, W, H, .42, NUIT, OR_F, NUIT_C); M = Image.new("L", T.im.size, 0); ImageDraw.Draw(M).polygon([T.p((c[0]+2.0*r*cos(a), 2.0*r*sin(a))) for a, r in [(pi*k/80, 1+.07*sin(k*.9)) for k in range(81)]]+[T.p((0,0))], fill=255); T.im.paste(S.im, (0, 0), M); T.ligne([(c[0]+2.0*r*cos(a), 2.0*r*sin(a)) for a, r in [(pi*k/80, 1+.07*sin(k*.9)) for k in range(81)]], CREME, .12)
    T.ligne([(c[0]+5.2*cos(pi*k/80), 5.2*sin(pi*k/80)) for k in range(81)], ROUGE, .42); T.ligne([(c[0]+4.92*cos(pi*k/80), 4.92*sin(pi*k/80)) for k in range(81)], NUIT, .1)
    T.ligne(cr([(W/2-2.5,4.05), (W/2-1.8,4.2), (W/2-.7,4.35), (W/2+.5,3.8), (W/2+1.3,3.9)], 40), (92,48,50), lambda t: .2*(1-t)+.05); T.ligne(cr([(W/2-.7,4.35), (W/2,4.6), (W/2+.7,4.5)], 20), (92,48,50), lambda t: .1*(1-t)+.03)
    for x, y, q in ((-1.75,4.35,.3), (-1.0,4.15,.24), (-.35,4.35,.3), (.25,3.95,.34), (.85,3.72,.24), (1.35,3.95,.32), (.65,4.52,.26), (.05,4.68,.22)): fleur(T, (W/2+x, y), q, ROSE_C, ROSE, ENCRE, 5, x, .025)
    return T.garde("eventail")
def revers(W=19.2, H=7.6):
    T = Toile(W, H, 1024, ROUGE_F); ecailles(T, 0, 0, W, H, .62, ROUGE_F, (176,60,50), (150,30,46)); return T.garde("revers")
if __name__ == "__main__": print(tapis(22, 14))

def pin(T, pts, l, c=(92,48,50), c2=(140,82,64)):
    """tronc de pin au pinceau."""
    q = cr(pts, 50); T.ligne(q, ENCRE, lambda t: l*(1.12-.85*t)+.03); T.ligne(q, c, lambda t: l*(1-.85*t)); T.ligne([(x-l*.16, y+l*.1) for x, y in q], c2, lambda t: l*.35*(1-.85*t))
def aiguilles(T, x, y, r, c=VERT, c2=VERT_C, fond=VERT_F):
    """coussin d'aiguilles en eventail."""
    for dx, k in ((-.9, .75), (.9, .75), (0, 1)):
        cx, rr = x+dx*r, r*k; P = [(cx+rr*1.15*cos(a), y+rr*.85*sin(a)*(1+.05*(i % 2))) for i, a in enumerate([pi*j/18 for j in range(19)])]; P = [(cx-rr*1.1, y-rr*.12)]+P[::-1]+[(cx+rr*1.1, y-rr*.12)]; T.poly(P, c, fond, r*.07)
        for j in range(1, 12): a = pi*j/12; T.ligne([(cx+rr*.15*cos(a), y+rr*.05), (cx+rr*1.0*cos(a), y+rr*.72*sin(a))], c2 if j % 2 else fond, r*.05)
def grue(T, x, y, s, sens=1, vol=True):
    """grue originale en vol : aile haute, aile basse, long cou."""
    P = lambda q: [(x+sens*a*s, y+b*s) for a, b in q]; BL, GR, NO = (255,236,204), (226,186,170), (58,34,72)
    for w in (((-.1,.1), (-.5,.9), (-1.3,1.75), (-1.0,1.15), (-1.45,1.25), (-.95,.75), (-1.2,.7), (-.55,.25)), ((.2,.05), (.45,.9), (.2,1.9), (.75,1.35), (.7,1.75), (.95,1.0), (1.05,1.2), (.85,.35), (.5,.0))): T.poly(P(cr(list(w), 40)), BL, ENCRE, .05*s)
    for a, b in (((-1.3,1.75), (-.72,.85)), ((-1.45,1.25), (-.7,.62)), ((.2,1.9), (.5,.95)), ((.7,1.75), (.72,.85))): T.ligne(P([a, b]), NO, lambda t: s*(.17*(1-t)+.02))
    T.poly(P(cr([(-.9,-.12), (-.4,.12), (.2,.18), (.75,.1), (.9,.02), (.4,-.2), (-.3,-.25), (-.9,-.12)], 40)), BL, ENCRE, .05*s); T.poly(P([(-.75,.0), (-1.35,.05), (-1.2,-.12), (-1.4,-.25), (-.8,-.2)]), NO)
    T.ligne(P(cr([(.75,.05), (1.15,.12), (1.5,.0), (1.95,.12)], 20)), ENCRE, lambda t: s*(.22-.08*t)); T.ligne(P(cr([(.75,.05), (1.15,.12), (1.5,.0), (1.95,.12)], 20)), BL, lambda t: s*(.15-.06*t)); T.ligne(P(cr([(1.2,.06), (1.5,-.03), (1.78,.04)], 12)), NO, s*.06)
    T.rond(P([(1.97,.14)])[0], .1*s, BL, ENCRE, .03*s); T.rond(P([(1.98,.19)])[0], .065*s, (214,44,44)); T.poly(P([(2.05,.16), (2.42,.1), (2.05,.08)]), (214,150,70), ENCRE, .03*s)
    for d in (0, .07): T.ligne(P([(-.7,-.12-d), (-1.75,-.32-d*2)]), NO, .05*s)
def vague(T, x, y, l, h, s=1, c=NUIT, c2=NUIT_C, ec=CREME):
    """grande vague enroulee avec griffes d'ecume."""
    P = lambda q: [(x+s*a*l, y+b*h) for a, b in q]; q = cr([(-1,0), (-.6,.12), (-.2,.5), (.1,.92), (.45,1.0), (.72,.82), (.74,.60), (.6,.52), (.48,.62), (.42,.4), (.5,.15), (.8,0)], 70); T.poly(P(q), c, ENCRE, .05)
    for k in range(1, 5): f = 1-k*.17; T.ligne(P([(a*f+.16*k*.45*(1 if a < .2 else .6), b*f) for a, b in q[4:44]]), c2, lambda t: .13*(1-t*.6))
    for i in range(12):
        a, b = q[26+i*2]; r = h*(.075 if i % 2 else .055); T.rond(P([(a, b)])[0], r*1.25, ENCRE); T.rond(P([(a, b)])[0], r, ec)
    for i in range(9): a = .5+.05*i; T.rond(P([(a+.1*sin(i*2), 1.05+.12*sin(i*1.7))])[0], h*(.018+.012*(i % 3)), ec)
def paravent():
    W, H = 19.2, 7.6; T = Toile(W, H, 1536, OR)
    # feuilles d'or carrees
    R = random.Random(3)
    for i in range(24):
        for j in range(10): T.rect(i*.8, j*.8, .8, .8, teinte(R))
    for i in range(25): T.ligne([(i*.8, 0), (i*.8, H)], (222,158,56), .02)
    for j in range(10): T.ligne([(0, j*.8), (W, j*.8)], (222,158,56), .02)
    T.rond((12.6, 5.0), 1.75, (222,64,44), (160,36,44), .08); T.rond((12.6, 5.0), 1.5, (234,92,54))
    for x, y, l, h, g, c in ((11.2, 3.9, 4.6, .55, 1, OR_C), (15.3, 6.6, 4.0, .5, 2, OR_C), (6.6, 6.7, 3.6, .5, 3, OR_C), (16.6, 3.6, 3.2, .45, 4, (250,206,150)), (1.2, 3.3, 3.0, .45, 5, (250,206,150))): nuage(T, x, y, l, h, c, OR_F, .05, g)
    # montagnes lointaines
    T.poly(cr([(8.2,1.2), (10,2.4), (11,2.1), (12.4,3.2), (13.8,2.0), (15,2.6), (16.8,1.2)], 50), (176,104,160), None); T.poly(cr([(9.6,1.0), (11.6,2.0), (13.2,1.6), (15,1.9), (17.6,1.0)], 50), (134,74,150), None)
    # vagues
    for x, y, l, h, s in ((10.6,.7,2.4,2.0,1), (17.4,.6,2.6,2.7,-1), (14.0,.5,2.6,2.2,1)): vague(T, x, y, l, h, s)
    ec = Toile(W, H, 1536, NUIT); ecailles(ec, 0, 0, W, H, .55, NUIT, NUIT_C, (70,64,142))
    M = Image.new("L", T.im.size, 0); D = ImageDraw.Draw(M); bord = [(x/10, 1.1+.22*sin(x/10*1.4)+.1*sin(x/10*3.1)-max(0, 7.5-x/10)*.09) for x in range(0, 193)]; D.polygon([T.p(p) for p in bord+[(W,0), (0,0)]], fill=255); T.im.paste(ec.im, (0, 0), M); T.ligne(bord, CREME, .12); T.ligne([(x, y-.12) for x, y in bord], ENCRE, .04)
    # rocher et pin
    T.poly(cr([(-.2,-.2), (-.2,1.7), (.9,2.1), (1.9,1.5), (3.0,1.7), (4.2,.9), (5.2,.9), (6.0,-.2)], 40), (124,82,124), ENCRE, .07); T.poly(cr([(-.2,1.2), (.8,1.7), (1.6,1.2), (2.6,1.35), (3.6,.7), (2.0,.9), (.6,1.0), (-.2,1.2)], 40), (178,124,150))
    pin(T, [(1.6,1.4), (2.2,2.6), (1.5,3.6), (2.3,4.7), (3.4,5.3), (4.4,6.3)], .62); pin(T, [(1.75,3.3), (3.4,3.4), (5.0,3.0), (6.4,3.3)], .32); pin(T, [(2.2,4.6), (1.2,5.4), (.4,5.7)], .26); pin(T, [(3.2,5.2), (4.8,4.9), (6.2,5.1)], .24)
    for x, y, r in ((.6,5.75,.85), (4.5,6.35,.95), (2.6,6.0,.75), (6.3,5.15,.85), (4.9,4.8,.7), (6.6,3.35,.85), (4.7,3.05,.75), (3.1,3.5,.6), (1.0,4.1,.6)): aiguilles(T, x, y, r)
    grue(T, 9.6, 5.3, .95, 1); grue(T, 15.6, 4.9, .72, -1); grue(T, 9.1, 3.5, .55, 1)
    for x, y in ((8.4,2.4), (17.8,5.6), (13.9,3.4), (7.7,4.6), (10.8,6.9), (18.4,2.9)): fleur(T, (x, y), .16, ROSE_C, ROSE, ENCRE, 5, x, .02)
    return T.garde("paravent")
def fresque():
    """grand panneau derriere le trone : soleil, pins jumeaux, brume, vagues."""
    W, H = 28, 12.4; T = Toile(W, H, 1024, OR); R = random.Random(8)
    for i in range(20):
        for j in range(9): T.rect(i*1.4, j*1.4, 1.4, 1.4, teinte(R), (222,156,56), .03)
    c = (W/2, 7.2)
    for r, q in ((7.2, (246,190,78)), (5.9, (252,202,98)), (4.9, (246,190,78))): T.rond(c, r, q)      # halo de brume, sans rayons
    T.rond(c, 4.1, OR_C, OR_F, .14); T.rond(c, 3.6, (214,52,44), (150,30,44), .16); T.rond(c, 3.1, (228,80,50))
    for x, y, l, h, g in ((9.5,5.2,6,.8,1), (19,8.6,6,.8,2), (4,9.8,5,.7,3), (24.5,10.6,4.5,.7,6), (17.5,4.4,5,.7,5)): nuage(T, x, y, l, h, OR_C, OR_F, .08, g)
    for s in (-1, 1):
        X = lambda x: W/2+s*(14-x)
        T.poly([(X(x), y) for x, y in cr([(-.3,-.3), (-.3,2.6), (1.5,3.2), (3.2,2.2), (5,2.3), (7,1.0), (9,-.3)], 40)], (112,70,122), ENCRE, .1); T.poly([(X(x), y) for x, y in cr([(-.3,2.0), (1.4,2.6), (3,1.7), (4.6,1.8), (6,.9), (3,1.1), (-.3,2.0)], 40)], (176,120,150))
        pin(T, [(X(2.4),2.3), (X(3.4),4.4), (X(2.2),6.2), (X(3.4),8.2), (X(5.6),9.6)], 1.0); pin(T, [(X(2.7),5.6), (X(5.2),5.9), (X(7.6),5.2)], .5); pin(T, [(X(3.0),7.8), (X(1.4),9.0)], .4)
        for x, y, r in ((1.2,9.1,1.3), (5.9,9.8,1.5), (3.4,10.2,1.2), (7.8,5.3,1.4), (5.2,6.0,1.1), (1.0,5.6,1.0)): aiguilles(T, X(x), y, r)
    S = Toile(W, H, 1024, NUIT); ecailles(S, 0, 0, W, H, .9, NUIT, OR_F, NUIT_C); M = Image.new("L", T.im.size, 0); bord = [(x/10, 1.0+.35*sin(x/10*.9)+.15*sin(x/10*2.3)) for x in range(0, 281)]; ImageDraw.Draw(M).polygon([T.p(p) for p in bord+[(W,0), (0,0)]], fill=255); T.im.paste(S.im, (0, 0), M); T.ligne(bord, CREME, .2)
    grue(T, 9.2, 8.4, 1.2, 1); grue(T, 19.4, 6.7, 1.0, -1)
    return T.garde("fresque")
def caissons(nx, ny, c, L, H):
    """plafond : une fleur ou une volute par caisson. c = (l, h) d'un caisson."""
    T = Toile(L, H, 1024, OR_F); R = random.Random(4); F = (NUIT, ROUGE, VERT_F, (110,50,130)); P = ((ROSE_C, ROSE), (OR_C, OR_O), ((250,190,120), (214,90,50)), ((190,170,240), NUIT_C))
    for i in range(nx):
        for j in range(ny):
            x, y = (i+.5)*c[0], (j+.5)*c[1]; r = min(c)*.5; k = (i+2*j) % 4; T.rect(i*c[0], j*c[1], c[0], c[1], F[k]); T.rond((x, y), r*.90, OR); T.rond((x, y), r*.84, F[k]); a, b = P[(i+j) % 4]
            for q in range(4): t = pi/4+q*pi/2; volute(T, x+r*1.04*cos(t), y+r*1.04*sin(t), r*.16, OR, .1, 1 if q % 2 else -1, 1.2, t)
            if (i+j) % 2: fleur(T, (x, y), r*.74, a, b, ENCRE, 8, 0, .07); fleur(T, (x, y), r*.38, P[(i+j+1) % 4][0], b, ENCRE, 5, .2, .05)
            else:
                fleur(T, (x, y), r*.52, a, b, ENCRE, 5, 0, .07)
                for q in range(5): t = 2*pi*q/5+pi/2+pi/5; T.poly([(x+r*(.62+.16*cos(z))*cos(t+.16*sin(z)/.62), y+r*(.62+.16*cos(z))*sin(t+.16*sin(z)/.62)) for z in [2*pi*w/12 for w in range(12)]], (116,150,92), ENCRE, .05)
    return T.garde("caissons")
def frise(L=48, H=3):
    """bande haute des murs : nuees d'or sur bleu nuit, grues et fleurs."""
    T = Toile(L, H, 1536, NUIT); ecailles(T, 0, 0, L, H, .75, NUIT, (62,56,130), (74,68,146))
    for i in range(8): x = 3+i*6; nuage(T, x, .55+.25*(i % 2), 3.6, .5, OR, OR_O, .06, i); (grue(T, x+3, 1.55, .55, 1 if i % 2 else -1) if i % 2 else fleur(T, (x+3, 1.6), .62, ROSE_C, ROSE, ENCRE, 5, i, .05))
    return T.garde("frise")
def eventail(W=12.4, H=6.2):
    """eventail du trone : or, soleil, vagues et pins ; centre en bas au milieu."""
    T = Toile(W, H, 1024, OR); c = (W/2, 0); R = random.Random(5)
    for r, q in ((6.4, (250,196,84)), (5.5, OR), (4.6, (250,200,96)), (3.6, OR)): T.rond(c, r, q)
    T.rond((W/2, 3.5), 1.45, (255,206,150), OR_F, .1); T.rond((W/2, 3.5), 1.22, (255,240,200), (244,206,140), .06)      # lune pleine
    for x, y, l, h, g in ((3.6,3.6,2.3,.4,1), (8.9,3.7,2.3,.4,2), (6.9,4.75,2.0,.34,3), (5.2,2.55,2.2,.34,4)): nuage(T, x, y, l, h, OR_C, OR_F, .05, g)
    for s in (-1, 1):
        X = lambda x: W/2+s*x*.80; pin(T, [(X(5.6),.7), (X(4.6),1.7), (X(4.9),2.6), (X(3.9),3.3)], .4); pin(T, [(X(4.7),1.9), (X(3.4),2.1)], .2)
        for x, y, r in ((3.9,3.4,.55), (4.9,2.45,.46), (3.3,2.15,.5), (5.4,1.55,.36)): aiguilles(T, X(x), y, r)
    S = Toile(W, H, 1024, NUIT); ecailles(S, 0, 0, W, H, .42, NUIT, OR_F, NUIT_C); M = Image.new("L", T.im.size, 0); ImageDraw.Draw(M).polygon([T.p((c[0]+2.0*r*cos(a), 2.0*r*sin(a))) for a, r in [(pi*k/80, 1+.07*sin(k*.9)) for k in range(81)]]+[T.p((0,0))], fill=255); T.im.paste(S.im, (0, 0), M); T.ligne([(c[0]+2.0*r*cos(a), 2.0*r*sin(a)) for a, r in [(pi*k/80, 1+.07*sin(k*.9)) for k in range(81)]], CREME, .12)
    T.ligne([(c[0]+5.2*cos(pi*k/80), 5.2*sin(pi*k/80)) for k in range(81)], ROUGE, .42); T.ligne([(c[0]+4.92*cos(pi*k/80), 4.92*sin(pi*k/80)) for k in range(81)], NUIT, .1)
    T.ligne(cr([(W/2-2.5,4.05), (W/2-1.8,4.2), (W/2-.7,4.35), (W/2+.5,3.8), (W/2+1.3,3.9)], 40), (92,48,50), lambda t: .2*(1-t)+.05); T.ligne(cr([(W/2-.7,4.35), (W/2,4.6), (W/2+.7,4.5)], 20), (92,48,50), lambda t: .1*(1-t)+.03)
    for x, y, q in ((-1.75,4.35,.3), (-1.0,4.15,.24), (-.35,4.35,.3), (.25,3.95,.34), (.85,3.72,.24), (1.35,3.95,.32), (.65,4.52,.26), (.05,4.68,.22)): fleur(T, (W/2+x, y), q, ROSE_C, ROSE, ENCRE, 5, x, .025)
    return T.garde("eventail")
def revers(W=19.2, H=7.6):
    T = Toile(W, H, 1024, ROUGE_F); ecailles(T, 0, 0, W, H, .62, ROUGE_F, (176,60,50), (150,30,46)); return T.garde("revers")
if __name__ == "__main__": print(paravent(), fresque(), caissons(8, 6, (5.875, 5.833), 47, 35), frise(), eventail(), revers())
