-- Règles, équilibrage et sauvegarde.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local F = require("./faux")
local roblox, charger, dossier, moi = F.roblox, F.charger, F.dossier, F.moi
local CF, V3 = roblox.CFrame, roblox.Vector3
local function M(n) return charger("src/partage/" .. n) end
local Config, Eco, Bio, Cre, Obj = M("Config"), M("Economie"), M("Biomes"), M("Creatures"), M("Objets")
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
	assert(moyenne(50) > moyenne(1) + 0.8)
	local des, produit = Eco.lancer(4, 2, alea); local k = 1; for _, d in des do k *= d.mult end
	assert(#des == 4 and des[1].dore and not des[3].dore and k == produit)
	for h = 0, 600, 7 do local _, reste = Eco.evenement(h); assert(reste > 0 and reste <= 300) end
	assert(Eco.bonusIndex("1a,1b,1c,1d,1e,2a") == 1.1)
	print("format", Eco.format(9.5), Eco.format(999), Eco.format(1530), Eco.format(2e6), Eco.format(3.2e12))
	-- achats
	local a = { Pieces = 100, Attaques = "", Attaque = "Eclair", Gants = "", Gant = "" }
	assert(not Obj.acheter("attaque", "Final", a) and not Obj.acheter("x", "Toupie", a) and not Obj.acheter("gant", 5, a))
	local r = Obj.acheter("gant", "bandes", a); assert(r.Pieces == 0 and r.Gant == "bandes")
	for c, v in r do a[c] = v end
	assert(Obj.acheter("gant", "bandes", a).Gant == "" and Obj.acheter("attaque", "Eclair", a).Attaque == "Eclair")
	local bonus, nb = Obj.bonus("Eclair,Toupie", "cuir"); assert(math.abs(bonus - 1.2 * 1.1) < 1e-9 and nb == 3)
end
-- équilibrage : trois niveaux d'adresse, achats dès que possible
for _, habilete in { 0.45, 0.65, 0.85 } do
	local a = { Pieces = 0, Attaques = "Eclair", Attaque = "Eclair", Gants = "", Gant = "" }
	local portee, man, places, enclos, index, t, loin = Config.PORTEE_DEPART, 1, Config.PLACES_DEPART, {}, {}, 0, 1
	while t < 8 * 3600 and loin < 10 do
		local dt = 20 * 0.4 + 11
		portee += 20 * Eco.mannequins[man].gain
		t += dt; a.Pieces += Cre.total(enclos) * dt
		local bonus, nb = Obj.bonus(a.Attaques, a.Gant)
		local p = math.clamp(habilete + (alea() - 0.5) * 0.5, 0, 1)
		local b = Bio.position(Eco.portee(portee, p, 1, bonus * Eco.bonusIndex(table.concat(index, ","))))
		loin = math.max(loin, b); a.Pieces += Eco.prime(b)
		local _, chance = Eco.lancer(nb, 0, alea)
		local c = Cre.tirer(b, chance, alea)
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
	print(`adresse {habilete} : biome {loin} en {math.floor(t / 60)} min`)
	assert(loin == 10, "dernier biome hors de portée")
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
	j:SetAttribute("Essai", true); j:SetAttribute("Pieces", 1e9); S.enregistrer(j); assert(donnees.joueur_1.Pieces == 12)
	donnees.joueur_1 = { Pieces = -5, Mannequin = 99, Places = 7.5, Des = 1e9, Gant = "or", Gants = "cuir,faux", Attaque = "Final", Attaques = 3, Enclos = string.rep("1a:1:1,", 40), Sac = "zz:9:9" }
	j = F.joueur(1); S.charger(j)
	assert(j:GetAttribute("Gant") == "" and j:GetAttribute("Gants") == "cuir" and j:GetAttribute("Attaque") == "Eclair" and j:GetAttribute("Pieces") == 0)
	assert(Eco.mannequins[j:GetAttribute("Mannequin")] and #Cre.lire(j:GetAttribute("Enclos")) <= j:GetAttribute("Places") and j:GetAttribute("Des") <= Eco.DES_MAX and not j:GetAttribute("Sac"):find("zz"))
	donnees = {}
end

print("RÈGLES : bonnes")
