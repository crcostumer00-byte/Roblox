-- Règles, équilibrage et sauvegarde.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local F = require("./faux")
local roblox, charger, dossier, moi = F.roblox, F.charger, F.dossier, F.moi
local CF, V3 = roblox.CFrame, roblox.Vector3
local function M(n) return charger("src/partage/" .. n) end
local Config, Eco, Bio, Cre, Obj = M("Config"), M("Economie"), M("Biomes"), M("Creatures"), M("Objets")
local Pal, Pre = M("Paliers"), M("Premium")
local alea = math.random

---------------------------------------------------------------- 1. règles
do
	assert(#Bio.liste == 10 and #Bio.creatures == 50)
	for i = 2, 10 do assert(Bio.liste[i].seuil > Bio.liste[i - 1].seuil) end
	assert(Bio.position(0) == 1 and Bio.position(59) == 1 and Bio.position(60) == 2 and Bio.position(1e30) == 10)
	-- mieux placé = toujours plus loin
	local avant = 0
	for d = 0.3, 0, -0.01 do
		local p = Eco.portee(1000, Eco.precision(d), 1, 1)
		assert(p >= avant); avant = p
	end
	assert(Eco.precision(0) == 1 and Eco.precision(1) == 0 and Eco.verdict(1) == "PARFAIT" and Eco.verdict(0) == "RATÉ")
	local b1, b2 = Bio.position(Eco.portee(5000, 0.3, 1, 1)), Bio.position(Eco.portee(5000, 1, 1, 1))
	assert(b2 >= b1 + 2, "la précision doit changer de biome")
	assert(Eco.portee(10, 1, 0, 1) < Eco.portee(10, 1, 1, 1))
	-- textes des créatures
	local l = Cre.lire("3b:1:0,1a:1:1,zz:1:1,10e:4:4")
	assert(#l == 2 and Cre.ecrire(l) == "1a:1:1,10e:4:4")
	local e, s = Cre.meilleures({ l[1] }, { l[2] }, 1); assert(e[1] == l[2] and s[1] == l[1])
	-- plus de chance = plus de raretés
	local function moyenne(ch) local t = 0 for _ = 1, 4000 do t += Bio.parId[Cre.tirer(3, ch, alea).id].rarete end return t / 4000 end
	assert(moyenne(50) > moyenne(1) + 0.35)
	local des, produit = Eco.lancer(4, 2, alea); local k = 1; for _, d in des do k *= d.mult end
	assert(#des == 4 and des[1].dore and not des[3].dore and k == produit)
	for h = 0, 600, 7 do local _, reste = Eco.evenement(h); assert(reste > 0 and reste <= 300) end
	assert(Eco.bonusIndex("1a,1b,1c,1d,1e,2a") == 1.1)
	print("format", Eco.format(9.5), Eco.format(999), Eco.format(1530), Eco.format(2e6), Eco.format(3.2e12))
	-- 25 gants : quatre par rareté et un suprême, prix et bonus qui montent
	local n = {}
	for i, g in Obj.gants do
		n[g.rarete] = (n[g.rarete] or 0) + 1
		local avant = Obj.gants[i - 1]
		assert(not avant or g.prix > avant.prix and g.portee >= avant.portee and g.des >= avant.des and g.rarete >= avant.rarete and Obj.raretes[g.rarete], g.id)
	end
	assert(#Obj.gants == 25 and table.concat(n, ",") == "4,4,4,4,4,4,1")
	-- achats
	local a = { Pieces = 100, Attaques = "", Attaque = "Eclair", Gants = "", Gant = "" }
	assert(not Obj.acheter("attaque", "Final", a) and not Obj.acheter("x", "Toupie", a) and not Obj.acheter("gant", 5, a))
	local r = Obj.acheter("gant", "bandes", a); assert(r.Pieces == 0 and r.Gant == "bandes")
	for c, v in r do a[c] = v end
	assert(Obj.acheter("gant", "bandes", a).Gant == "" and Obj.acheter("attaque", "Eclair", a).Attaque == "Eclair")
	local bonus, nb = Obj.bonus("Eclair,Toupie", "cuir"); assert(math.abs(bonus - 1.2 * 1.05) < 1e-9 and nb == 2)
end
do -- quêtes du jour, série, gains hors ligne, classement
	local Q = M("Quetes")
	local vus = {}
	for j = 20000, 20400 do
		local q = Q.duJour(j)
		assert(#q == 3 and q[1].id ~= q[2].id and q[2].id ~= q[3].id and q[1].id ~= q[3].id)
		for _, x in q do vus[x.id] = true; assert(x.but > 0 and not x.texte:find("{")) end
	end
	local n = 0; for _ in vus do n += 1 end; assert(n == #Q.genres, "genres jamais tirés")
	local tout = {}; for _, g in Q.genres do tout[g.id] = 1e3 end
	local j, t = 20500, nil
	assert(not Q.reclamer(t, j, 1, 10) and not Q.reclamer(t, j, 4, 10) and not Q.reclamer("n'importe quoi", j, 0 / 0, 1) and not Q.reclamer(t, j, "x", 1) and not Q.reclamer(t, j, 1.5, 1))
	for serie = 1, 9 do
		t = Q.avancer(t, j, tout)
		assert(not Q.reclamer(t, j, 4, 10), "coffre trop tôt")
		for i = 1, 3 do
			local s, c, a = Q.reclamer(t, j, i, 10); assert(s and c == Q.primes[i].cristaux and a == 10 * 60 * Q.primes[i].minutes)
			t = s; assert(not Q.reclamer(t, j, i, 10), "deux fois la même récompense")
		end
		local s, c = Q.reclamer(t, j, 4, 10); assert(s and c == Q.COFFRE + math.min(serie, Q.SERIE_MAX), "coffre " .. c)
		t = s; assert(Q.lire(t, j).serie == serie and Q.ecrire(Q.lire(t, j)) == t and not Q.reclamer(t, j, 4, 10))
		j += 1
	end
	assert(Q.lire(t, j).serie == 9 and Q.lire(t, j).faits[1] == 0 and Q.lire(t, j + 1).serie == 0)
	assert(Q.absence(60, 100) == 0 and Q.absence(3600, 100) == 36000 and Q.absence(1e9, 1) == Config.ABSENCE_MAX * Config.ABSENCE_PART)
	assert(Q.absence(-500, 100) == 0 and Q.duree(5 * 3600 + 12 * 60) == "5 H 12")
	local c = Q.lireClassement(Q.ecrireClassement({ { id = 7, nom = "A_b:,c", valeur = 4.2e15 }, { id = -1, nom = "z", valeur = 0 } }))
	assert(#c == 2 and c[1].nom == "A_bc" and c[1].valeur == 4.2e15 and c[2].id == -1)
end
for _, l in { Cre.raretes, Cre.tailles, Cre.teintes } do -- taux de base : 100 % en tout, et la chance ne fait que monter les plus rares
	local s = 0; for _, q in l do s += q.taux end; assert(math.abs(s - 100) < 1e-6, "somme des taux " .. s)
	local a = Cre.taux(l, 1); for c = 1, 6 do local b = Cre.taux(l, 10 ^ c); assert(b[#l] > a[#l] and b[1] < a[1]); a = b end
end
do -- vrais taux de drop : la formule affichée donne ce que le tirage donne
	local function proche(a, b, n) return math.abs(a - b) < 4.5 * math.sqrt(b * (1 - b) / n) + 1e-4 end
	for _, q in { { 1, 0, 1 }, { 4, 2, 1.24 }, { 9, 9, 4 } } do
		local attendu, tailles, n, vus, vt = Eco.taux(Cre.raretes, q[1], q[2], q[3]), Eco.taux(Cre.tailles, q[1], q[2], q[3]), 40000, { 0, 0, 0, 0, 0 }, { 0, 0, 0, 0 }
		local s = 0; for _, p in attendu do s += p end; assert(math.abs(s - 1) < 1e-9, "somme " .. s)
		for _ = 1, n do
			local _, ch = Eco.lancer(q[1], q[2], alea); local c = Cre.tirer(3, ch * q[3], alea)
			local r = Bio.parId[c.id].rarete; vus[r] += 1; vt[c.taille] += 1
		end
		for i, p in attendu do assert(proche(vus[i] / n, p, n), `rareté {i} : {vus[i] / n} au lieu de {p}`) end
		for i, p in tailles do assert(proche(vt[i] / n, p, n), `taille {i} : {vt[i] / n} au lieu de {p}`) end
		local t = {}; for i, p in attendu do t[i] = Eco.pourcent(p) end; print("taux", q[1], q[2], q[3], table.concat(t, "  "))
	end
	assert(Eco.pourcent(1) == "100 %" and Eco.pourcent(0) == "0 %" and Eco.pourcent(0.1995) == "20 %" and Eco.pourcent(0.0246) == "2,5 %" and Eco.pourcent(0.00005) == "0,005 %", Eco.pourcent(0.0246) .. Eco.pourcent(0.00005))
	-- paliers : la barre avance seulement si l'onde atteint le monde en cours, le surplus passe au suivant
	local t, f = Pal.ajouter("", 6, 1); assert(#Pal.lire(t) == 10 and Pal.lire(t)[1] == 6 and #f == 0 and Pal.ecrire(Pal.lire(t)) == t)
	t, f = Pal.ajouter("100,98", 30, 3); assert(Pal.lire(t)[2] == 100 and Pal.lire(t)[3] == 28 and #f == 2 and f[1].monde == 2 and f[1].palier == 4 and f[2].palier == 1)
	t, f = Pal.ajouter("100,98", 30, 2); assert(Pal.lire(t)[2] == 100 and Pal.lire(t)[3] == 0 and #f == 1)
	t, f = Pal.ajouter("100,98", 30, 1); assert(Pal.lire(t)[2] == 98 and #f == 0)
	assert(Pal.points(1, 1) == 6 and Pal.points(0, 5) == 33 and Pal.chance("100,50") == 1 + 6 * Pal.CHANCE and Pal.enCours(Pal.lire("100,3")) == 2)
	t = string.rep("100,", 12); assert(Pal.enCours(Pal.lire(t)) == nil and #select(2, Pal.ajouter(t, 30, 10)) == 0 and Pal.total(Pal.lire("100")) == 10 and Pal.lire("999,abc,-4")[1] == 100 and Pal.lire(nil)[10] == 0)
end
-- équilibrage : achats dès que possible. passes : bonus Robux (Premium.effets) ; surcharge : le pouvoir, dès qu'il est prêt ;
-- lots : argent acheté, en secondes de revenu, une fois au milieu de la partie. Renvoie les minutes jusqu'au dernier biome et jusqu'au dernier monde fini.
local function jouer(habilete, passes, surcharge, lots)
	local prochaine, achete = if surcharge then 0 else math.huge, false
	local a = { Pieces = 0, Attaques = "Eclair", Attaque = "Eclair", Gants = "", Gant = "" }
	local portee, man, places, enclos, index, t, loin = Config.PORTEE_DEPART, 1, Config.PLACES_DEPART, {}, {}, 0, 1
	local mondes, finis, tirs, tLoin = "", {}, 0, nil
	while t < 12 * 3600 and (loin < 10 or Pal.enCours(Pal.lire(mondes))) do
		local dt = 20 * 0.4 + 11
		portee += 20 * Eco.mannequins[man].gain * passes.entrainement
		t += dt; a.Pieces += Cre.total(enclos) * dt * passes.argent
		local bonus, nb = Obj.bonus(a.Attaques, a.Gant)
		local p = math.clamp(habilete + (alea() - 0.5) * 0.5, 0, 1)
		local fort = 1; if t >= prochaine then fort = Pre.parId.surcharge.portee; prochaine = t + Pre.parId.surcharge.recharge end
		if lots and not achete and loin >= 5 then achete = true; a.Pieces += Cre.total(enclos) * lots end
		local b = Bio.position(Eco.portee(portee, p, 1, fort * bonus * Eco.bonusIndex(table.concat(index, ","))))
		loin = math.max(loin, b); tirs += 1; if loin == 10 then tLoin = tLoin or t end; a.Pieces += Eco.prime(b) * passes.argent
		local _, chance = Eco.lancer(nb, 0, alea)
		local c = Cre.tirer(b, chance * Pal.chance(mondes) * passes.chance, alea)
		local franchis; mondes, franchis = Pal.ajouter(mondes, Pal.points(p, Bio.parId[c.id].rarete), b)
		for _, f in franchis do a.Pieces += select(2, Pal.prime(f)); if f.palier == 4 then table.insert(finis, `{f.monde}:{math.floor(t / 60)}`) end end
		if not table.find(index, c.id) then table.insert(index, c.id) end
		local sac; enclos, sac = Cre.meilleures(enclos, { c }, places)
		a.Pieces += Cre.total(sac) * Config.VENTE
		while true do
			local choix = {}
			local m, pl = Eco.mannequins[man + 1], Eco.places[places]
			if m then table.insert(choix, { m.prix, function() man += 1; a.Pieces -= m.prix end }) end
			if pl then table.insert(choix, { pl, function() places += 2; a.Pieces -= pl end }) end
			for g, liste in { attaque = Obj.attaques, gant = Obj.gants } do
				for _, o in liste do
					if not Obj.lire(g, if g == "attaque" then a.Attaques else a.Gants)[o.id] then
						table.insert(choix, { o.prix, function() for q, v in Obj.acheter(g, o.id, a) do a[q] = v end end }); break
					end
				end
			end
			table.sort(choix, function(x, y) return x[1] < y[1] end)
			if choix[1] and choix[1][1] <= a.Pieces then choix[1][2]() else break end
		end
	end
	print(`  adresse {habilete} : biome {loin} en {math.floor((tLoin or t) / 60)} min, {tirs} tirs ; mondes finis (monde:minute) {table.concat(finis, " ")}`)
	assert(not Pal.enCours(Pal.lire(mondes)), "monde jamais fini")
	assert(loin == 10, "dernier biome hors de portée")
	return tLoin / 60, t / 60
end
do -- payer fait gagner du temps, sans rendre le jeu gratuit injouable
	local rien, tout = { argent = 1, entrainement = 1, chance = 1 }, nil
	do
		local j = F.joueur(50); local t = ""; for _, o in Pre.offres do t = Pre.ajouter(t, o.id) end
		j:SetAttribute("Passes", t); tout = Pre.effets(j, 0)
		assert(tout.argent == 2.25 and tout.entrainement == 2 and tout.chance == 2 and not tout.pluie)
	end
	local cas = { { "gratuit", rien }, { "tous les passes", tout }, { "passes et surcharge", tout, true }, { "passes, surcharge et 4 h 15 de revenu achetées", tout, true, 4.25 * 3600 } }
	local bilan = {}
	for i, c in cas do
		print(c[1]); local s1, s2, n = 0, 0, 0
		for _, h in { 0.45, 0.65, 0.85 } do for _ = 1, 3 do local x, y = jouer(h, c[2], c[3], c[4]); s1 += x; s2 += y; n += 1 end end
		bilan[i] = { s1 / n, s2 / n }
	end
	for i, c in cas do print(string.format("%-46s dernier monde atteint en %3d min, tous finis en %3d min, x%.1f plus vite", c[1], bilan[i][1], bilan[i][2], bilan[1][1] / bilan[i][1])) end
	local gain = bilan[1][1] / bilan[#cas][1]
	assert(gain > 1.3 and gain < 4, "avantage payant " .. gain)
end

do -- offres Robux : textes sûrs, possession, équipement, lots
	local ids = {}
	for _, o in Pre.offres do
		assert(not ids[o.id] and o.robux >= 1 and o.texte ~= "" and (o.genre ~= "aura" and o.genre ~= "onde" or not (o.argent or o.chance or o.entrainement or o.portee)), o.id); ids[o.id] = true
		assert(o.produit == 0 or type(o.produit) == "number"); assert(not (o.chance or o.genre == "lot" or o.id == "double") or o.hasard, o.id .. " : hasard pas signalé")
	end
	assert(Pre.ajouter("temps,faux,sac", "vip") == "vip,temps" and Pre.ajouter("vip", "vip") == "vip" and next(Pre.lire(nil)) == nil)
	local j = F.joueur(51); j:SetAttribute("Aura", "a_arc"); assert(not Pre.equipe(j, "aura")); j:SetAttribute("Passes", "a_arc"); assert(Pre.equipe(j, "aura").id == "a_arc")
	j:SetAttribute("Pouvoir", "a_arc"); assert(not Pre.equipe(j, "pouvoir"), "une aura n'est pas un pouvoir")
	j:SetAttribute("PluieFin", 10); assert(Pre.effets(j, 5).argent == 3 and Pre.effets(j, 11).argent == 1)
	assert(Pre.contenu(Pre.parId.sac, 0) == 900 and select(2, Pre.contenu(Pre.parId.cristaux30, 1e9)) == 30)
end


---------------------------------------------------------------- 2. sauvegarde
do
	local donnees = {}
	F.services.DataStoreService = { GetDataStore = function() return {
		GetAsync = function(_, k) return donnees[k] end,
		UpdateAsync = function(_, k, f) donnees[k] = f(donnees[k]) end,
	} end }
	local S = charger("src/serveur/Sauvegarde")
	local j = F.joueur(1); S.charger(j)
	assert(j:GetAttribute("Portee") == 10 and j:GetAttribute("Attaque") == "Eclair" and j:GetAttribute("Enclos") == "")
	j:SetAttribute("Enclos", "1a:1:1,2c:2:1"); j:SetAttribute("Pieces", 12); S.enregistrer(j)
	j = F.joueur(1); S.charger(j); assert(j:GetAttribute("Enclos") == "1a:1:1,2c:2:1" and j:GetAttribute("Pieces") == 12)
	assert(j:GetAttribute("GainAbsence") == 0 and j:GetAttribute("Quitte") == nil)
	-- deux heures plus tard : l'enclos a rapporté, une seule fois, et les quêtes sont gardées
	j:SetAttribute("Quetes", "0;1,0,2;0000;0;0"); S.enregistrer(j); F.heure += 7200
	j = F.joueur(1); S.charger(j)
	local attendu = math.floor(Cre.total(Cre.lire("1a:1:1,2c:2:1")) * 7200 * Config.ABSENCE_PART)
	assert(math.abs(j:GetAttribute("GainAbsence") - attendu) < attendu * 0.01 and j:GetAttribute("Pieces") == 12 + j:GetAttribute("GainAbsence") and j:GetAttribute("Quetes") == "0;1,0,2;0000;0;0")
	S.enregistrer(j); j = F.joueur(1); S.charger(j); assert(j:GetAttribute("GainAbsence") == 0)
	j:SetAttribute("Pieces", 12); S.enregistrer(j)
	j:SetAttribute("Essai", true); j:SetAttribute("Pieces", 1e9); S.enregistrer(j); assert(donnees.joueur_1.Pieces == 12)
	donnees.joueur_1 = { Pieces = -5, Mannequin = 99, Places = 7.5, Des = 1e9, Gant = "or", Gants = "cuir,faux", Attaque = "Final", Attaques = 3, Enclos = string.rep("1a:1:1,", 40), Sac = "zz:9:9" }
	j = F.joueur(1); S.charger(j)
	assert(j:GetAttribute("Gant") == "" and j:GetAttribute("Gants") == "cuir" and j:GetAttribute("Attaque") == "Eclair" and j:GetAttribute("Pieces") == 0)
	assert(Eco.mannequins[j:GetAttribute("Mannequin")] and #Cre.lire(j:GetAttribute("Enclos")) <= j:GetAttribute("Places") and j:GetAttribute("Des") <= Eco.DES_MAX and not j:GetAttribute("Sac"):find("zz"))
	donnees = {}
end

print("RÈGLES : bonnes")
