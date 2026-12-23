"""Construit le decor (carte/Carte.model.json). Usage : python3 outils/generer_carte.py"""
import json, math, random, os
random.seed(7)
ENCRE, PAPIER, ROUGE = (18,16,20), (250,246,234), (226,38,46)
NB, PAS = 8, 40

def rot(rx=0, ry=0, rz=0):
    rx, ry, rz = map(math.radians, (rx, ry, rz))
    cx,sx,cy,sy,cz,sz = math.cos(rx),math.sin(rx),math.cos(ry),math.sin(ry),math.cos(rz),math.sin(rz)
    m = lambda a,b: [[sum(a[i][k]*b[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
    return m(m([[cy,0,sy],[0,1,0],[-sy,0,cy]], [[1,0,0],[0,cx,-sx],[0,sx,cx]]), [[cz,-sz,0],[sz,cz,0],[0,0,1]])

def part(nom, pos, taille, couleur, mat="SmoothPlastic", r=(0,0,0), classe="Part", forme=None, collision=True, enfants=(), **plus):
    p = {"Size": list(taille), "CFrame": {"CFrame": {"position": list(pos), "orientation": rot(*r)}},
         "Color": [round(c/255,4) for c in couleur], "Material": mat, "Anchored": True, "CanCollide": collision, **plus}
    if classe == "Part": p.update(TopSurface="Smooth", BottomSurface="Smooth")
    if forme: p["Shape"] = forme
    return {"Name": nom, "ClassName": classe, "Properties": p, "Children": list(enfants)}

def groupe(nom, enfants, classe="Folder", **k):
    return {"Name": nom, "ClassName": classe, "Children": enfants, **k}

def contour():
    return {"Name": "Contour", "ClassName": "Highlight", "Properties": {"FillTransparency": 1, "OutlineColor": [c/255 for c in ENCRE], "OutlineTransparency": 0, "DepthMode": "Occluded"}}

emplacements, decor, sol = [], [], []
largeur = NB*PAS + 60
sol.append(part("Sol", (0,-1,-40), (largeur,2,260), PAPIER))
sol.append(part("BordEncre", (0,-2.2,-40), (largeur+3,2,263), ENCRE))
for i in range(NB):
    x = (i+1-(NB+1)/2)*PAS
    e = [part("Repere", (x,0.5,0), (18,1,1), ROUGE, Transparency=1, collision=False, CanQuery=False, CanTouch=False),
         # empeche de traverser le mur ; invisible
         part("Barriere", (x,8,-1.6), (PAS,16,1), ROUGE, Transparency=1, CollisionGroup="Murs", CanQuery=False, CanTouch=False),
         part("Tatami", (x,0.03,13), (24,0.1,24), (222,214,170), "Fabric"),
         part("TatamiBord", (x,0.0,13), (25,0.1,25), ENCRE),
         part("LigneFrappe", (x,0.1,5), (18,0.06,0.35), ROUGE),
         part("Seuil", (x,0.02,0), (20,0.14,3.4), ENCRE)]
    torii = []
    for s in (-1,1):
        torii += [part("Pilier", (x+s*11.4,8,0), (16,1.9,1.9), ROUGE, "Wood", (0,0,90), forme="Cylinder"),
                  part("Pied", (x+s*11.4,0.9,0), (1.8,2.5,2.5), ENCRE, r=(0,0,90), forme="Cylinder")]
    torii += [part("Linteau", (x,13.8,0), (25,1.1,1.4), ROUGE, "Wood"),
              part("Kasagi", (x,16.4,0), (29,1.3,2.2), ROUGE, "Wood"),
              part("Toit", (x,17.3,0), (31,0.6,2.8), ENCRE),
              part("Plaque", (x,15.1,0.9), (3,2.6,0.4), PAPIER, enfants=[
                  {"Name":"Texte","ClassName":"SurfaceGui","Properties":{"Face":"Back","SizingMode":"PixelsPerStud","PixelsPerStud":50},
                   "Children":[{"Name":"Kanji","ClassName":"TextLabel","Properties":{"Size":{"UDim2":[[1,0],[1,0]]},"BackgroundTransparency":1,"Text":"拳","TextScaled":True,"TextColor3":[c/255 for c in ENCRE]}}]}])]
    e.append(groupe("Torii", torii+[contour()], "Model"))
    emplacements.append(groupe(str(i+1), e, attributes={"Proprio": 0, "IdMur": 0}))
    # lignes de vitesse peintes au sol derriere le mur
    for k in range(9):
        a = (k-4)*7
        l = 34+random.random()*46
        d = 6+l/2
        decor.append(part("Trait", (x+math.sin(math.radians(a))*d, 0.04, -math.cos(math.radians(a))*d), (0.25+random.random()*0.5,0.06,l), ENCRE, r=(0,-a,0), collision=False, CastShadow=False))

# soleil rouge geant et montagnes a l'encre
decor.append(part("Soleil", (0,95,-520), (2,300,300), ROUGE, "Neon", (0,90,0), forme="Cylinder", collision=False, CastShadow=False))
for k in range(13):
    x = (k-6)*78+random.uniform(-20,20); h = random.uniform(60,130); l = random.uniform(55,85); z = -400+random.uniform(-40,40)
    for s in (-1,1):
        for nom,c,g,dz in (("Encre",ENCRE,5,-4),("Montagne",(214,210,204),0,0)):
            decor.append(part(nom, (x+s*(l+g)/2, h/2-20, z+dz), (6,h+g*2,l+g), c, r=(0,-90 if s>0 else 90,0), classe="WedgePart", collision=False, CastShadow=False))
        decor.append(part("Neige", (x+s*l*0.16, h*0.84-20+0.4, z+3.4), (1,h*0.32,l*0.32), (255,255,255), r=(0,-90 if s>0 else 90,0), classe="WedgePart", collision=False, CastShadow=False))
# nuages ronds cernes de noir
nuages = []
for k in range(16):
    x,y,z = random.uniform(-420,420), random.uniform(75,170), random.uniform(-360,-230)
    boules = []
    for j in range(5):
        t = random.uniform(14,30)
        boules.append(part("Boule",(x+(j-2)*13,y+random.uniform(-3,5),z),(t,t,t),(255,255,255),forme="Ball",collision=False,CastShadow=False))
    if k % 2: nuages.append(groupe("Nuage", boules+[contour()], "Model"))
    else: nuages.append(groupe("Nuage", boules, "Model"))
# lanternes le long de l'allee
lanternes = []
for i in range(NB+1):
    x = (i-NB/2)*PAS
    lanternes.append(groupe("Lanterne", [
        part("Poteau",(x,4,27),(0.6,8,0.6),ENCRE),
        part("Papier",(x,9,27),(2.6,3.2,2.6),(255,196,120),"Neon",CastShadow=False),
        part("Chapeau",(x,10.9,27),(3.4,0.6,3.4),ENCRE), part("Base",(x,7.2,27),(3,0.4,3),ENCRE)], "Model"))
depart = part("Depart",(0,0.25,60),(24,0.5,12),ROUGE,classe="SpawnLocation",Neutral=True,Duration=0)
carte = {"ClassName":"Folder","Children":[groupe("Emplacements",emplacements),groupe("Sol",sol),groupe("Decor",decor),groupe("Nuages",nuages),groupe("Lanternes",lanternes),depart]}
sortie = os.path.join(os.path.dirname(__file__),"..","carte","Carte.model.json")
json.dump(carte, open(sortie,"w"), ensure_ascii=False, separators=(",",":"))
print("carte ecrite", os.path.getsize(sortie))
