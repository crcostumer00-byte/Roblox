-- Mise en scène propre à chaque attaque : ce qui se passe pendant le mouvement, puis au contact.
-- Les instants sont ceux des poses de Partage/Attaques. sol : pied du joueur, le torii vers -z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Partage").Config)
local Effets = require(script.Parent.Effets)
local C = Config.COULEURS

local rgb = Color3.fromRGB
local BLANC = Color3.new(1, 1, 1)
local TERRE = rgb(150, 104, 76)
local PLAT = CFrame.Angles(math.pi / 2, 0, 0) -- couche un anneau sur le sol

local COULEURS = {
	Eclair = rgb(120, 214, 255),
	Toupie = rgb(255, 120, 190),
	Dragon = rgb(80, 220, 190),
	Pluie = C.jaune,
	Meteore = rgb(255, 120, 40),
	Seisme = rgb(214, 150, 90),
	Final = C.rouge,
}

-- 1 légère, 2 moyenne, 3 spéciale
local RANGS = { Eclair = 1, Toupie = 2, Dragon = 2, Pluie = 2, Meteore = 3, Seisme = 3, Final = 3 }

-- Ralenti d'anime des coups trop rapides pour être vus
local RYTHMES = { Eclair = 0.36, Toupie = 0.7, Dragon = 0.62, Pluie = 0.9 }

local Spectacle = {}

type Contexte = { personnage: Model, sol: CFrame, couleur: Color3, trainee: Color3, vivant: () -> boolean }

local function main(c: Contexte, nom: string): BasePart?
	local p = c.personnage:FindFirstChild(nom)
	return if p and p:IsA("BasePart") then p else nil
end
local function sillages(c: Contexte, noms: { string }, duree: number)
	for _, nom in noms do
		local p = main(c, nom)
		if p then
			Effets.sillage(p, c.trainee, duree)
		end
	end
end
local function poussiere(c: Contexte, n: number, taille: number)
	Effets.nuages((c.sol * CFrame.new(0, 0.4, 0)).Position, Vector3.zero, n, C.papier, taille)
end

-- { instant, action }
local DEROULE: { [string]: { any } } = {
	Eclair = {
		{ 0.05, function(c) sillages(c, { "RightHand" }, 0.2) end },
		{ 0.1, function(c) Effets.remanence(c.personnage, c.couleur, 0.06, 2) end },
	},
	Toupie = {
		{ 0.12, function(c) sillages(c, { "RightHand", "LeftHand" }, 0.5) end },
		{ 0.22, function(c) Effets.remanence(c.personnage, c.couleur, 0.3, 5) end },
		{ 0.26, function(c) Effets.onde(c.sol * CFrame.new(0, 1, 0) * PLAT, 1, 6, c.couleur, 0.4) end },
		{ 0.4, function(c) Effets.onde(c.sol * CFrame.new(0, 3.4, -0.6) * PLAT, 1, 7, BLANC, 0.4) end },
	},
	Dragon = {
		{ 0.3, function(c) sillages(c, { "RightHand" }, 0.6) end },
		{ 0.36, function(c) poussiere(c, 9, 1.1) end },
		{ 0.38, function(c) Effets.remanence(c.personnage, c.couleur, 0.36, 5) end },
		{ 0.47, function(c) -- anneaux qui montent avec le poing
			for i = 0, 3 do
				task.delay(i * 0.07, Effets.onde, c.sol * CFrame.new(0, 2 + i * 2.6, -1.5) * PLAT, 0.8, 5 - i * 0.6, if i % 2 == 0 then c.couleur else BLANC, 0.45)
			end
		end },
	},
	Pluie = {
		{ 0.2, function(c) sillages(c, { "RightHand", "LeftHand" }, 1.2) end },
		{ 1.22, function(c) Effets.remanence(c.personnage, c.couleur, 0.1, 3) end },
	},
	Meteore = {
		{ 0.28, function(c) poussiere(c, 12, 1.4) end },
		{ 0.3, function(c) Effets.onde(c.sol * CFrame.new(0, 0.3, 0.6) * PLAT, 1, 9, BLANC, 0.5) end },
		{ 1.08, function(c) sillages(c, { "RightHand", "RightFoot", "LeftFoot" }, 0.4) end },
		{ 1.12, function(c) Effets.remanence(c.personnage, c.couleur, 0.24, 6) end },
	},
	Seisme = {
		{ 0.5, function(c) Effets.onde(c.sol * CFrame.new(0, 0.3, 0.4) * PLAT, 9, 1, c.couleur, 0.5) end },
		{ 0.96, function(c) Effets.onde(c.sol * CFrame.new(0, 0.3, 0.4) * PLAT, 12, 1, BLANC, 0.4) end },
		{ 1.34, function(c) sillages(c, { "RightHand" }, 0.2) end },
		{ 1.36, function(c) Effets.remanence(c.personnage, c.couleur, 0.06, 2) end },
	},
	Final = {
		{ 0.62, function(c) Effets.onde(c.sol * CFrame.new(0, 3, 0.6) * PLAT, 9, 0.6, c.couleur, 0.45) end },
		{ 0.85, function(c) Effets.onde(c.sol * CFrame.new(0, 3, 0.6) * PLAT, 11, 0.6, BLANC, 0.45) end },
		{ 1.1, function(c) Effets.onde(c.sol * CFrame.new(0, 3, 0.6) * PLAT, 13, 0.6, c.couleur, 0.45) end },
		{ 1.5, function(c) sillages(c, { "RightHand" }, 0.25) end },
		{ 1.52, function(c) Effets.remanence(c.personnage, c.couleur, 0.1, 4) end },
	},
}

-- vivant() : faux si l'attaque a été interrompue. trainee : couleur donnée par le gant.
function Spectacle.jouer(personnage: Model, nom: string, sol: CFrame, trainee: Color3?, vivant: () -> boolean)
	local c: Contexte = { personnage = personnage, sol = sol, couleur = COULEURS[nom], trainee = trainee or COULEURS[nom], vivant = vivant }
	for _, etape in DEROULE[nom] do
		task.delay(etape[1] / Spectacle.rythme(nom), function()
			if vivant() and personnage.Parent then
				etape[2](c)
			end
		end)
	end
end

function Spectacle.rythme(nom: string): number
	return RYTHMES[nom] or 1
end

-- Avant le coup : l'énergie se rassemble sur le personnage.
function Spectacle.concentrer(nom: string, sol: CFrame, duree: number)
	local couleur = COULEURS[nom]
	for i = 0, 3 do
		task.delay(i * duree / 4, Effets.onde, sol * CFrame.new(0, 0.3 + i * 0.9, 0) * PLAT, 11 - i, 0.8, if i % 2 == 0 then couleur else BLANC, duree * 0.55)
	end
	Effets.particules("paillettes", 16 + RANGS[nom] * 8, sol * CFrame.new(0, 0.6, 0), couleur)
	Effets.nuages((sol * CFrame.new(0, 0.3, 0)).Position, Vector3.yAxis * 3, 6 + RANGS[nom] * 2, C.papier, 1)
end

function Spectacle.couleur(nom: string): Color3
	return COULEURS[nom]
end

function Spectacle.rang(nom: string): number
	return RANGS[nom]
end

-- Contact avec l'air : l'onde part d'ici. face : point d'impact, +z vers le joueur.
function Spectacle.contact(nom: string, face: CFrame, sol: CFrame)
	local couleur, rang = COULEURS[nom], RANGS[nom]
	local devant = face * CFrame.new(0, 0, 0.4)
	Effets.onde(devant, 0.5, 4 + rang * 3, couleur, 0.35)
	task.delay(0.05, Effets.onde, devant, 0.5, 7 + rang * 4, couleur:Lerp(BLANC, 0.35), 0.45)
	for i = 1, 2 + rang do
		task.delay(i * 0.05, Effets.onde, face * CFrame.new(0, 0, -i * 4), 1, 6 + i * 3, if i % 2 == 0 then couleur:Lerp(BLANC, 0.35) else couleur, 0.5)
	end
	if nom == "Meteore" then
		Effets.particules("braises", 45, devant, couleur)
		Effets.onde(sol * CFrame.new(0, 0.3, -2) * PLAT, 1, 15, couleur, 0.6)
	elseif nom == "Seisme" then
		Effets.solFendu(sol * CFrame.new(0, 0, -0.5), 8, TERRE)
		Effets.onde(sol * CFrame.new(0, 0.3, 0) * PLAT, 1, 18, BLANC, 0.6)
	elseif nom == "Final" then
		Effets.particules("etincelles", 50, devant, couleur)
	end
end

return Spectacle
