import re,json,shutil,glob,os
S=os.path.dirname(os.path.abspath(__file__)); R="/home/claude/roblox/roblox/"
o=[]
bx,bz=-20,-170  # emplacement choisi
for m,x,y,z,c,e in re.findall(r'\{ "(\w+)", ([-\d.]+), ([-\d.]+), ([-\d.]+), ([-\d.]+), ([-\d.]+) \}',open(R+"src/partage/Plan.luau").read()):
    x,y,z=float(x)-bx,float(y)-.5,float(z)-bz
    if m in("Ciel","Soleil") : continue
    d=(x*x+z*z)**.5
    if d<46 or m in("Fuji","MontagneA","MontagneB") : o.append([m,x,y,z,float(c),float(e)])
os.makedirs(S+"/m",exist_ok=True); ok=set()
for m in {q[0] for q in o}:
    for f in glob.glob(R+"modeles/sortie/*/"+m+".glb"): shutil.copy(f,S+"/m/"); ok.add(m)
shutil.copy(R+"modeles/sortie/murs/brique.glb",S+"/m/Mur.glb")
json.dump([q for q in o if q[0] in ok],open(S+"/scene.json","w")); print(len(o),sorted(ok))
