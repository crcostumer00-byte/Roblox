import atelier as A
A.vider()
def veines(N, c):   # fil du bois dessine
    b = N.bruit(1.6, 2, (1, 1, .12)); l = N.math("ABSOLUTE", N.math("SUBTRACT", b, .5))
    return N.mel(N.math("SUBTRACT", 1.0, N.seuil(l, .008, .004)), c, A.assombrir(A.ROUGE, .55))
rouge = A.matiere("rouge", A.ROUGE, motif=veines); noir = A.matiere("noir", A.rgb(44,40,52), trait=0)
pierre = A.matiere("pierre", A.PIERRE); corde = A.matiere("corde", A.rgb(226,190,120)); papier = A.matiere("papier", A.PAPIER)
p = []
for s in (-1, 1):
    p += [A.cylindre("pilier", (s*11.4, 0, 7.6), 1.0, 15, rouge, rot=(0, -s*2, 0), rayon2=.85),
          A.cylindre("anneau", (s*11.6, 0, 1.5), 1.25, 1.6, noir), A.cylindre("socle", (s*11.65, 0, .4), 1.7, .8, pierre, biseau=.15)]
p.append(A.boite("nuki", (0, 0, 12.6), (26, .9, 1.2), rouge))
for s in (-1, 1): p.append(A.boite("cale", (s*10.4, -.5, 13.4), (.5, .5, .7), noir))
def courbe(l, b, h, m=.7): # linteau aux bouts releves
    xs = [i/8*l-l/2 for i in range(9)]; r = lambda x: m*abs(2*x/l)**2.6
    return [(x, b+r(x)) for x in xs] + [(x*1.02, b+h+r(x)*1.15) for x in reversed(xs)]
p += [A.profil("shimaki", courbe(29, 15, 1.1), 1.5, rouge), A.profil("kasagi", courbe(32, 16.1, 1), 2.2, rouge), A.profil("toit", courbe(33, 17.1, .5), 2.9, noir)]
p += [A.boite("cadre", (0, -.7, 14), (2.6, .5, 3), noir), A.boite("plaque", (0, -.95, 14), (2, .25, 2.4), papier)]
import math
p.append(A.tube("shimenawa", [(x, -1.0, 11.4-1.6*math.cos(x/9.6*math.pi/2)) for x in (-9.6, -6, -3, 0, 3, 6, 9.6)], [.25,.42,.55,.6,.55,.42,.25], corde))
for x in (-5.5, 0, 5.5):
    z = 11-1.6*math.cos(x/9.6*math.pi/2); p.append(A.profil("shide", [(x-.4,z),(x+.4,z),(x+.4,z-.7),(x+.9,z-.7),(x+.5,z-1.6),(x+1,z-1.6),(x+.3,z-2.6),(x-.1,z-1.5),(x+.2,z-1.5),(x-.4,z-.8)], .1, papier, biseau=0, y=-1.35))
t = A.finaliser("Torii", p)
A.exporter(t, "sortie/exemple_torii.glb"); A.rendu("rendus/exemple_torii.png", cible=(0,0,8.5), distance=42)
