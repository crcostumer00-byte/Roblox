-- Anime les monstres géants : chaque pièce suit un os (Squelettes, écrit par outils/sculpture/colosse.py), et le nom de l'os
-- dit comment il bouge. Au repos le monstre respire, regarde autour de lui, ondule ; de temps en temps il se ramasse puis rugit.
-- Tout est continu : des sinus, un bruit doux et des fondus, jamais de saut d'une image à l'autre.
--!native
local RunService = game:GetService("RunService")
local Squelettes = require(script.Parent.Squelettes)
local CF, A = CFrame.new, CFrame.Angles
local sin, cos = math.sin, math.cos

local Squelette = {}

-- L'heure des images : elle avance exactement comme la caméra. L'horloge du processeur, elle, tremble de quelques millisecondes
-- d'une image à l'autre, et cela se voit sur un monstre de quarante studs.
local heure = os.clock()
RunService:BindToRenderStep("HeureMonstres", Enum.RenderPriority.First.Value, function(dt)
	heure += math.min(dt, 0.1)
end)
function Squelette.heure(): number
	return heure
end

type Os = { nom: string, parent: number, repos: CFrame, lien: CFrame, genre: string, rang: number, cote: number, chaine: number }
export type Corps = {
	id: string, os: { Os }, echelle: number, phase: number, cri: number, prochain: number, calme: boolean, poses: { CFrame }, liens: { { os: number, cf: CFrame } }, haut: number,
	regard: number, tourne: number, suite: { (Corps, CFrame, number, number) -> () }, auCri: { (CFrame) -> () }, attente: number, cadre: CFrame?, volant: boolean, vedette: boolean?,
}

function Squelette.existe(id: string): boolean
	return Squelettes[id] ~= nil
end

-- « tent3_2 » -> tent, rang 2, chaîne 3 ; « aile2G » -> aile2, côté -1 ; « queue4 » -> queue, rang 4 ; « tete2 » -> tete, rang 2
local function lireNom(nom: string): (string, number, number, number)
	local chaine, rang = nom:match("^tent(%d+)_(%d+)$")
	if chaine then
		return "tent", tonumber(rang) :: number, 0, tonumber(chaine) :: number
	end
	local base, cote, n = nom:match("^(%l+%d?)([GD])(%d*)$")
	if base then
		return base, tonumber(n) or 1, if cote == "G" then -1 else 1, 0
	end
	local genre, i = nom:match("^(%l+)(%d*)$")
	return genre or nom, tonumber(i) or 1, 0, 0
end

-- pieces et places : ceux de Bestiaire.construire ; e : taille dans le monde.
function Squelette.creer(id: string, pieces: { BasePart }, places: { CFrame }, e: number): Corps
	local d = Squelettes[id]
	local os_, rangs, haut = {}, {}, 0
	for i, o in d.os do
		local cf = CFrame.new(o[3] * e, o[4] * e, o[5] * e, o[6], o[7], o[8], o[9], o[10], o[11], o[12], o[13], o[14])
		local genre, rang, cote, chaine = lireNom(o[1])
		os_[i] = { nom = o[1], parent = o[2], repos = cf, lien = if o[2] > 0 then os_[o[2]].repos:Inverse() * cf else cf, genre = genre, rang = rang, cote = cote, chaine = chaine }
		rangs[o[1]] = i
	end
	local liens = {}
	for i, l in places do
		local n = rangs[pieces[i].Name] or 1
		liens[i] = { os = n, cf = os_[n].repos:Inverse() * l }
		haut = math.max(haut, l.Position.Y + pieces[i].Size.Y / 2)
	end
	return {
		id = id, os = os_, echelle = e, phase = math.random() * 40, cri = -99, prochain = heure + 4 + math.random() * 9, calme = false, poses = table.create(#os_), liens = liens, haut = haut,
		regard = 0, tourne = 0, suite = {}, auCri = {}, attente = 0, cadre = nil, volant = d.volant == true,
	}
end

-- Lance le rugissement tout de suite (retard : dans tant de secondes).
function Squelette.rugir(s: Corps, retard: number?)
	s.cri = heure + (retard or 0)
	s.prochain = s.cri + 9 + math.random() * 7
	for _, f in s.auCri do
		task.delay((retard or 0) + 0.5, f, s.cadre or CFrame.identity)
	end
end

local function doux(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
-- Il se ramasse (0 à 0,55 s), se dresse gueule ouverte, tient, puis retombe. Renvoie l'élan et le cri, de 0 à 1.
local DUREE_CRI = 3.7
local function enveloppe(u: number): (number, number)
	if u < 0 or u > DUREE_CRI then
		return 0, 0
	end
	return doux(u / 0.5) - doux((u - 0.45) / 0.4), doux((u - 0.5) / 0.5) - doux((u - 2.5) / 1.1)
end

-- Un mouvement par genre d'os. t : horloge propre au monstre ; r : cri ; c : élan ; q : l'os ; s : le monstre.
local GESTES: { [string]: (number, number, number, Os, Corps) -> CFrame } = {
	corps = function(t, r, c, _, s)
		local h = s.haut
		local flotte = if s.volant then 0.035 * h * sin(t * 0.9) + 0.03 * h else 0
		return CF(0, flotte - h * 0.035 * c + (if s.volant then 0.05 * h * r else 0), h * 0.03 * c - h * 0.02 * r) * A(-0.05 * c + 0.05 * r + (if s.volant then 0.03 * sin(t * 0.7) else 0), 0, 0.012 * sin(t * 0.8))
	end,
	torse = function(t, r, c)
		return A(0.022 * sin(t * 1.35) - 0.13 * c + 0.13 * r, 0.03 * sin(t * 0.55), 0.015 * sin(t * 0.8 + 1))
	end,
	tete = function(t, r, c, q, s)
		local n = q.rang * 7.3
		local cap = (math.noise(t * 0.17, n) * 0.75 + s.regard * 0.6) * (1 - 0.75 * r)
		return A(0.05 * sin(t * 1.35 + n + 0.5) - 0.24 * c + 0.3 * r + math.noise(t * 2.6, n) * 0.07 * r, cap + math.noise(t * 2.2, n + 3) * 0.12 * r, math.noise(t * 0.21, n + 9) * 0.22 * (1 - r))
	end,
	machoire = function(t, r, c, q)
		local claque = math.max(0, sin(t * 0.63 + q.rang * 2)) ^ 14 -- de temps en temps, elle claque
		return A(-(0.05 + 0.05 * sin(t * 1.35 + q.rang) + 0.22 * claque) + 0.12 * c - (0.42 + 0.03 * sin(t * 6)) * r, 0, 0)
	end,
	cou = function(t, r, c, q)
		return A(0.045 * sin(t * 0.75 - q.rang * 0.6) + 0.1 * r - 0.09 * c, 0.075 * sin(t * 0.6 - q.rang * 0.5), 0.02 * sin(t * 0.5))
	end,
	bras = function(t, r, c, q)
		local s = q.cote
		return A(0.06 * sin(t * 1.35 + s * 0.7) - 0.3 * c + 0.38 * r, 0, s * (0.035 * sin(t * 1.35 + 0.8) - 0.05 * c + 0.4 * r))
	end,
	avant = function(t, r, c, q)
		return A(0.05 * sin(t * 1.35 + q.cote * 0.7 - 0.6) + 0.3 * c + 0.2 * r, 0, 0)
	end,
	main = function(t, r, c, q)
		return A(0.08 * sin(t * 1.1 + q.cote) - 0.2 * r + 0.15 * c, 0.06 * sin(t * 0.8), 0)
	end,
	pince = function(t, r, _, q) -- s'ouvre, puis claque deux fois
		local u = (t * 0.35 + q.cote * 0.2) % 1
		return A(0, q.cote * (0.1 + 0.2 * math.max(0, sin(u * math.pi * 4)) * (if u < 0.5 then 1 else 0) + 0.3 * r * math.abs(sin(t * 7))), 0)
	end,
	aile = function(t, r, c, q)
		local w = t * 1.7
		return A(0, q.cote * (0.05 * cos(w) - 0.25 * c), q.cote * (0.17 * sin(w) + 0.05 - 0.32 * c + r * (0.2 + 0.13 * sin(t * 5))))
	end,
	["aile2"] = function(t, r, c, q)
		local w = t * 1.7 - 0.9
		return A(0, q.cote * 0.06 * cos(w), q.cote * (0.15 * sin(w) - 0.16 * c + r * (0.03 + 0.08 * sin(t * 5 - 0.9)))) -- au-delà d'un quart de radian, la toile s'ouvrirait
	end,
	queue = function(t, r, c, q)
		local k = 1 + 0.12 * q.rang
		return A(0.05 * sin(t * 0.95 - q.rang * 0.45) + 0.05 * r, (0.1 * sin(t * 1.25 - q.rang * 0.55) + 0.1 * r * sin(t * 4 - q.rang * 0.6)) * k, 0)
	end,
	patte = function(t, r, c, q)
		local leve = math.max(0, sin(t * 0.9 + q.rang * 2.1 + q.cote * 1.6)) ^ 8 -- l'une après l'autre, elles se soulèvent à peine
		return A(0.07 * leve + 0.06 * c - 0.05 * r, 0, q.cote * (0.05 * leve + 0.03 * c))
	end,
	tent = function(t, r, c, q)
		local p, k = t * 1.05 + q.chaine * 1.37 - q.rang * 0.75, 1 + 0.18 * q.rang
		return A((0.12 * cos(p) + 0.16 * r * sin(t * 3.2 + q.chaine - q.rang * 0.7) - 0.05 * c) * k, 0.13 * sin(p * 0.86) * k, 0)
	end,
	ronde = function(t, r, _, q)
		return CF(0, 0.15 * sin(t + q.rang), 0) * A(0, t * (if q.rang % 2 == 1 then 0.45 else -0.6), 0)
	end,
}
local RIEN = function() return CFrame.identity end

-- Place chaque os pour l'instant t, monstre posé sur cf.
function Squelette.animer(s: Corps, cf: CFrame, maintenant: number)
	if not s.calme and maintenant > s.prochain then
		Squelette.rugir(s)
	end
	s.cadre = cf
	local c, r = enveloppe(maintenant - s.cri)
	local t = maintenant + s.phase
	local poses = s.poses
	for i, q in s.os do
		poses[i] = (if q.parent > 0 then poses[q.parent] else cf) * q.lien * (GESTES[q.genre] or RIEN)(t, r, c, q, s)
	end
	for _, f in s.suite do
		f(s, cf, t, r)
	end
end

function Squelette.cadres(s: Corps, cadres: { CFrame })
	local poses = s.poses
	for i, l in s.liens do
		cadres[i] = poses[l.os] * l.cf
	end
end

-- Un point d'effet (gueule, coeur, lame…) : la pièce qui le porte et sa place par rapport à elle, pour y fixer une attache.
function Squelette.marque(s: Corps, nom: string, pieces: { BasePart }): (BasePart?, CFrame?)
	local m = Squelettes[s.id].marques[nom]
	if not m then
		return nil, nil
	end
	for i, l in s.liens do
		if l.os == m[1] then
			return pieces[i], l.cf:Inverse() * (s.os[m[1]].repos:Inverse() * CF(m[2] * s.echelle, m[3] * s.echelle, m[4] * s.echelle))
		end
	end
	return nil, nil
end

Squelette.DUREE_CRI = DUREE_CRI
return Squelette
