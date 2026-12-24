"""Plan de la carte : une seule source pour les rendus Blender et pour Roblox.
Repere Blender : x a droite, y vers le nord (vers les murs a casser), z en haut. cap = rotation en degres autour de z.
cap 0 = facade vers le sud (-y)."""
import math, random
R = random.Random(11)
P = []   # (modele, x, y, z, cap, echelle)
def pose(m, x, y, z=0, cap=0, e=1.0): P.append((m, round(x, 2), round(y, 2), round(z, 2), round(cap % 360, 1), round(e, 3)))
S = 0.5  # dessus du sol de terre

# --- sol
for i in range(-6, 7):
    for j in range(-6, 9): pose("SolTerre", i*40, j*40)
# --- place ronde et grand arbre
for k in range(8): pose("PlaceRonde", 0, 0, S-.05, k*45)
pose("GrandArbre", 0, 0, S+.6, 20, 1.0)
for k in range(6):
    a = math.radians(k*60+30); pose("LanternePierre", 40*math.sin(a), -40*math.cos(a), S+.65, k*60+30)
for k in range(5):
    a = math.radians(k*72+10); pose("Banc", 21*math.sin(a), -21*math.cos(a), S+2.05, k*72+10)

# --- rue du marche au sud
pose("ToriiGeant", 0, -74, S)
pose("ToriiGeant", 0, -236, S, 180)
for s in (-1, 1):
    for k, (m, y) in enumerate((("MaisonA", -104), ("MaisonB", -140), ("MaisonA", -178), ("MaisonB", -214))):
        if s > 0: m = "MaisonB" if m == "MaisonA" else "MaisonA"
        pose(m, s*37, y, S, -s*90)
    for m, y in ((("EtalA", -98), ("EtalC", -134), ("EtalB", -172), ("EtalA", -206)) if s < 0 else (("EtalB", -106), ("EtalA", -142), ("EtalC", -166), ("EtalB", -200))):
        pose(m, s*16.5, y, S, -s*90)
    for y in (-84, -120, -154, -188, -222): pose("LanternePapier", s*13.5, y, S, 0 if s < 0 else 180)
    for y in (-90, -156, -224): pose("Banniere", s*21, y, S)
    for y in (-116, -190): pose("Tonneau", s*20.5, y, S, y); pose("Tonneau", s*19, y+4.6, S, 40)
    for y in (-150, -182): pose("Caisse", s*20.8, y, S, 15*s)
    pose("SacRiz", s*20, -126, S, 60*s); pose("Jarre", s*20.6, -210, S)
for y in (-90, -112, -134, -156, -178, -200, -222): pose("Guirlande", 0, y, 20 + 1.5*(y % 4 == 0), R.uniform(-9, 9))
for x, y, m in ((-24, -84, "SakuraB"), (25, -122, "SakuraA"), (-25, -160, "SakuraA"), (24, -196, "SakuraC"), (-26, -230, "SakuraC"), (27, -86, "SakuraC")): pose(m, x, y, S, R.randint(0, 359), 1.05)

# --- boutique de pieces a l'ouest de la place, facade vers la place
bx, by = -76, -6
def dans(ox, oy, cap, m, x, y, z=0, c=0, e=1.0):   # pose relative a un batiment tourne
    a = math.radians(cap); pose(m, ox + x*math.cos(a) - y*math.sin(a), oy + x*math.sin(a) + y*math.cos(a), z, cap+c, e)
B = lambda m, x, y, z=0, c=0, e=1.0: dans(bx, by, 90, m, x, y, S+z, c, e)
B("Boutique", 0, 0)
B("Comptoir", 0, 2.4, .7); B("TasPiecesB", -9.5, 5.6, .7); B("TasPiecesA", 9.8, 5.8, .7, 40); B("Coffre", 10.6, -.8, .7, -70); B("Coffre", -11, -1, .7, 60)
B("ChatFortune", -14.5, -17); B("TasPiecesC", 15, -18, 0, 30, .8); B("TasPiecesA", -8.5, -16, 0, 80); B("LanternePapier", 9, -17, 0, 180); B("Banniere", -21, -14); B("Banniere", 21.5, -12)
# --- pavillon VIP a l'est
vx, vy = 88, -4
V = lambda m, x, y, z=0, c=0, e=1.0: dans(vx, vy, -90, m, x, y, S+z, c, e)
V("PavillonVIP", 0, 0)
V("LionA", -10.5, -31); V("LionB", 10.5, -31); V("Brasero", -17, -31); V("Brasero", 17, -31); V("PanneauVIP", 0, -26.5, 14.6)
V("TapisVIP", 0, -6, 2.05, 90); V("Trone", 0, 13.4, 3.56); V("Dragon", 0, 1, 11.2); V("LustreLanternes", -14, -6, 9.2); V("LustreLanternes", 14, -6, 9.2)
V("TableBasse", -14.5, -5, 2.05); V("TableBasse", 14.5, -5, 2.05, 180); V("Paravent", -20.6, 3, 2.05, 90, .8); V("Paravent", 20.6, 3, 2.05, -90, .8); V("PorteArmes", 12.6, 14.6, 3.56); V("Bonsai", -12.6, 14.4, 3.56)
# --- bassins, pagode, maisons autour de la place
pose("Bassin", -58, 52, S-.2, 25); pose("Bassin", 60, 54, S-.2, 160); pose("Bassin", 56, -58, S-.2, 200)
pose("Pagode", -112, 66, S, 45); pose("Pagode", 128, 68, S, -40, .82)
for x, y, c, m in ((-86, -52, 60, "MaisonB"), (-126, -26, 90, "MaisonA"), (-150, 24, 90, "MaisonB"), (92, -58, -60, "MaisonA"), (152, -40, -90, "MaisonB"), (158, 24, -90, "MaisonA")): pose(m, x, y, S, c)
for x, y, m, e in ((-40, -62, "SakuraA", 1.3), (38, -64, "SakuraC", 1.25), (-84, 40, "SakuraC", 1.4), (-52, 78, "SakuraA", 1.5), (52, 80, "SakuraB", 1.5), (90, 44, "SakuraA", 1.5), (-104, -64, "SakuraA", 1.4), (112, -70, "SakuraB", 1.4), (-58, -34, "SakuraB", 1.1), (60, -36, "SakuraC", 1.1), (-150, 74, "SakuraA", 1.6), (166, 66, "SakuraA", 1.6)): pose(m, x, y, S, R.randint(0, 359), e)
for x, y in ((-76, 60), (78, 62), (74, -52), (-130, 40), (132, 40)): pose("Bambous", x, y, S, R.randint(0, 359))
for x, y in ((-42, 46), (44, 45), (-70, 38), (74, 44), (42, -50), (-46, -46)): pose("Roseaux" if R.random() < .5 else "HerbeTouffe", x, y, S, R.randint(0, 359))
for k in range(16):
    a = k/16*math.tau + .2; r = R.uniform(49, 56)
    if abs(math.sin(a)) < .35 or abs(math.cos(a)) < .3: continue
    pose(R.choice(("Buisson", "RocherB", "RocherC", "HerbeTouffe", "Buisson")), r*math.sin(a), r*math.cos(a), S, R.randint(0, 359))
# --- vers les murs, au nord
pose("ToriiGeant", 0, 84, S)
for s in (-1, 1):
    pose("LanternePierre", s*14, 62, S)
    for y in range(128, 370, 24): pose("LanternePierre", s*10, y, S, 0, 1.2); pose(("Buisson", "RocherC")[y//24 % 2], s*16, y+12, S, y*7, 1.4)
YM = 380; XT = (-290, -182, -74, 74, 182, 290)      # les 6 toriis, une allee au milieu ; memes valeurs dans outils/generer_carte.py
for i, x in enumerate(XT):
    pose("Torii", x, YM, S, 0, 2); pose("Socle", x, YM, S-.08, 0, 2); pose("Tatami", x, YM-30.8, S-.02, 0, 2)
    if i:   # entre deux toriis : un jardin
        c = (x+XT[i-1])/2
        for d in ((0,) if c else (-34, 34)):
            pose("LanternePierre", c+d-13, YM-52, S, 0, 1.8); pose("LanternePierre", c+d+13, YM-52, S, 0, 1.8); b = 22 if c else 12; pose("Banniere", c+d-b, YM-4, S, 0, 1.7); pose("Banniere", c+d+b, YM-4, S, 0, 1.7)
            pose(("SakuraA", "SakuraC", "SakuraB")[i % 3], c+d, YM-26, S, 60*i, 1.25); pose("Bambous", c+d-15, YM-14, S, 90*i, 1.2); pose("RocherB", c+d+13, YM-16, S, 40*i, 1.6)
            pose(("SakuraC", "SakuraA")[i % 2], c+d, YM-171, S, 70*i, 1.15); pose("Buisson", c+d-9, YM-172, S, 40*i, 1.3); pose("RocherC", c+d+8, YM-173, S, 90*i, 1.3); pose("Buisson", c+d+3, YM-120, S, 50*i, 1.2); pose("RocherC", c+d-3, YM-118, S, 20*i, 1.2)  # au pied des enclos, entre deux chemins
            for m, a, b in (("Buisson", -9, -40), ("Buisson", 10, -37), ("HerbeTouffe", -4, -46), ("Buisson", 16, -30), ("Roseaux", -17, -30)): pose(m, c+d+a, YM+b, S, a*31, 1.3)
for k in range(9):
    x = (k-4)*40; pose(("SakuraA", "SakuraC", "SakuraB")[k % 3], x+R.uniform(-6, 6), YM+104+R.uniform(-8, 8), S, R.randint(0, 359), 1.7)
for x in range(-160, 161, 32): pose(R.choice(("RocherA", "Buisson", "RocherB", "HerbeTouffe")), x+R.uniform(-8, 8), YM+88, S, R.randint(0, 359), 1.6)
# --- petales, bambou coupe
for k in range(46):
    a, r = R.uniform(0, math.tau), R.uniform(12, 66); x, y = r*math.sin(a), r*math.cos(a)
    z = S + (2.0 if r < 31 else 1.33 if r < 38 else .66 if r < 44 else 0)
    if r > 46 or r < 30: pose("PetalesSol"+R.choice("ABCD"), x, y, z+.03, R.randint(0, 359))
for k in range(26): pose("PetalesSol"+R.choice("ABCD"), R.uniform(-13, 13), R.uniform(-230, -80), S+.03, R.randint(0, 359))
pose("BambouSol", -14, -114, S, 25)
# --- ciel et lointain
pose("Fuji", 60, 800, -6, 0, 2.3); pose("Soleil", -120, 860, 20, 0, 1.0)
for x, y, m, e in ((-300, 430, "MontagneA", 1.7), (-200, 500, "MontagneB", 1.6), (290, 440, "MontagneB", 1.8), (380, 330, "MontagneA", 1.6), (-390, 250, "MontagneB", 1.6), (-400, 20, "MontagneA", 1.5), (410, 60, "MontagneB", 1.6), (-370, -210, "MontagneA", 1.5), (370, -230, "MontagneA", 1.6), (-160, -440, "MontagneB", 1.7), (120, -460, "MontagneA", 1.8)):
    x *= 1.5; y *= 1.5; e *= 1.35
    pose(m, x, y, -4, -math.degrees(math.atan2(x, y)), e)
for x, y, z, m, e in ((-210, 420, 120, "NuageA", 2.2), (90, 470, 190, "NuageC", 2.4), (270, 380, 130, "NuageB", 2.6), (-60, 520, 84, "NuageC", 1.8), (-330, 160, 120, "NuageC", 2), (340, 120, 140, "NuageA", 2.2), (-260, -260, 130, "NuageB", 2.6), (240, -320, 120, "NuageC", 2.2), (0, -420, 150, "NuageA", 2.4)):
    x *= 1.35; y *= 1.35; z *= 1.15; e *= 1.3
    pose(m, x, y, z, -math.degrees(math.atan2(x, y)), e)
for k in range(26):
    a, r = R.uniform(0, math.tau), R.uniform(26, 95); pose("LanterneCiel", r*math.sin(a), r*math.cos(a), R.uniform(30, 70), R.randint(0, 359), 1.3)
