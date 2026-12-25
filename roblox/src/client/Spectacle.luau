-- Mise en scène propre à chaque attaque : ce qui se passe pendant le mouvement, puis au contact.
-- Les instants sont ceux des poses de Partage/Attaques. sol : pied du joueur, le torii vers -z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Partage").Config)
local Attaques = require(ReplicatedStorage:WaitForChild("Partage").Attaques)
local Effets = require(script.Parent.Effets)
local Energie = require(script.Parent.Energie)
local Sillages = require(script.Parent.Sillages)
local C = Config.COULEURS

local rgb = Color3.fromRGB
local TERRE = rgb(150, 104, 76)
local PLAT = CFrame.Angles(math.pi / 2, 0, 0) -- couche un anneau sur le sol

local COULEURS = {
	Eclair = rgb(110, 178, 214),
	Toupie = rgb(224, 128, 168),
	Dragon = rgb(96, 182, 158),
	Pluie = rgb(232, 188, 84),
	Meteore = rgb(224, 128, 72),
	Seisme = rgb(196, 146, 98),
	Final = rgb(204, 84, 72),
}

-- 1 légère, 2 moyenne, 3 spéciale
local RANGS = { Eclair = 1, Toupie = 2, Dragon = 2, Pluie = 2, Meteore = 3, Seisme = 3, Final = 3 }

-- Ralenti d'anime des coups trop rapides pour être vus
local RYTHMES = { Eclair = 0.34, Toupie = 0.62, Dragon = 0.56, Pluie = 0.75, Meteore = 0.85, Seisme = 0.85, Final = 0.98 }

local Spectacle = {}

type Contexte = { nom: string, personnage: Model, sol: CFrame, couleur: Color3, trainee: Color3, vivant: () -> boolean }

local function main(c: Contexte, nom: string): BasePart?
	local p = c.personnage:FindFirstChild(nom)
	return if p and p:IsA("BasePart") then p else nil
end
local function sillages(c: Contexte, noms: { string }, duree: number)
	for _, nom in noms do
		local p = main(c, nom)
		if p then
			Sillages.membre(p, c.trainee, duree / Spectacle.rythme(c.nom))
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
	},
	Toupie = {
		{ 0.12, function(c) sillages(c, { "RightHand", "LeftHand" }, 0.5) end },
		{ 0.26, function(c) poussiere(c, 7, 0.8) end },
	},
	Dragon = {
		{ 0.3, function(c) sillages(c, { "RightHand" }, 0.6) end },
		{ 0.36, function(c) poussiere(c, 9, 1.1) end },
	},
	Pluie = {
		{ 0.2, function(c) sillages(c, { "RightHand", "LeftHand" }, 1.2) end },
	},
	Meteore = {
		{ 0.28, function(c) poussiere(c, 11, 1.3) end },
		{ 1.08, function(c) sillages(c, { "RightHand", "RightFoot", "LeftFoot" }, 0.4) end },
	},
	Seisme = {
		{ 1.34, function(c) sillages(c, { "RightHand" }, 0.2) end },
	},
	Final = {
		{ 1.1, function(c) poussiere(c, 8, 1) end },
		{ 1.5, function(c) sillages(c, { "RightHand" }, 0.25) end },
	},
}

-- vivant() : faux si l'attaque a été interrompue. trainee : couleur donnée par le gant.
function Spectacle.jouer(personnage: Model, nom: string, sol: CFrame, trainee: Color3?, vivant: () -> boolean)
	local c: Contexte = { nom = nom, personnage = personnage, sol = sol, couleur = COULEURS[nom], trainee = trainee or COULEURS[nom], vivant = vivant }
	for _, etape in DEROULE[nom] do
		task.delay(etape[1] / Spectacle.rythme(nom), function()
			if vivant() and personnage.Parent then
				etape[2](c)
			end
		end)
	end
end

-- Un seul plan par attaque, lent, chacun sous son angle : { angle de départ et d'arrivée (0 : derrière le joueur, positif : à sa
-- droite), hauteur, distance, champ }.
local PLANS = {
	Eclair = { 0.95, 1.2, 1.6, 10, 54 }, Toupie = { -1.2, -0.7, 2.6, 11.5, 56 }, Dragon = { 1.5, 0.95, 0.6, 13, 60 }, Pluie = { -0.6, -1.15, 2.2, 10.5, 54 },
	Meteore = { 0.8, 1.4, 1, 16, 62 }, Seisme = { -1.5, -1.05, 3.4, 13, 56 }, Final = { 1.75, 1, 1.4, 12, 52 },
}
-- Caméra d'une attaque. sol : pied du joueur, le torii vers -z ; e : taille du personnage ; horloge() : instant du mouvement, nil à la fin.
function Spectacle.camera(nom: string, personnage: Model, sol: CFrame, e: number, horloge: () -> number?): (number) -> (CFrame?, number?)
	local p, duree, touches = PLANS[nom], Attaques.attaques[nom].duree, Attaques.attaques[nom].touches
	local contact, choc, depuis = touches[#touches], 0, os.clock()
	local tete = personnage:FindFirstChild("Head") :: BasePart
	local haut = 3.4 * e
	return function(dt)
		local t = horloge()
		if not t then
			return nil
		end
		local u = math.clamp(t / duree, 0, 1)
		u = u * u * (3 - 2 * u)
		if t >= contact then -- le choc repousse la caméra, qui se penche un peu
			choc += (1 - choc) * (1 - math.exp(-dt * 9))
		end
		local elan = math.clamp(t / contact, 0, 1) -- elle se rapproche pendant le geste
		haut += (sol:PointToObjectSpace(tete.Position).Y - 1.1 * e - haut) * math.min(1, dt * 5) -- suit les bonds, avec du retard
		local milieu = sol * CFrame.new(0, haut, -2.8 * e)
		local angle = p[1] + (p[2] - p[1]) * u
		local loin = (p[4] * (1 - 0.14 * elan * elan) + 3.2 * choc) * e
		local vie = os.clock() - depuis -- jamais tout à fait immobile, comme une caméra à l'épaule
		local vue = CFrame.lookAt((milieu * CFrame.new(math.sin(angle) * loin, (p[3] - 0.5 * choc) * e + math.noise(vie * 0.7, 1) * 0.25, math.cos(angle) * loin)).Position, milieu.Position)
		return vue * CFrame.Angles(0, math.noise(vie * 0.6, 5) * 0.012, (if p[1] > 0 then -0.055 else 0.055) * elan * elan), p[5] + 6 * choc
	end
end

-- Pendant l'élan : même côté et même angle que le plan de l'attaque, d'un peu plus loin et plus haut. v de 0 à 1 ; à 1, la vue
-- est exactement la première de Spectacle.camera : la caméra ne traverse jamais le joueur.
function Spectacle.approche(nom: string, sol: CFrame, e: number, v: number): (CFrame, number)
	local p, r = PLANS[nom], 1 - v
	local milieu = sol * CFrame.new(0, 3.4 * e, -2.8 * e)
	local angle, loin = p[1] * (1 - 0.5 * r), p[4] + 3.5 * r
	return CFrame.lookAt((milieu * CFrame.new(math.sin(angle) * loin * e, (p[3] + 2.6 * r) * e, math.cos(angle) * loin * e)).Position, milieu.Position), p[5] + 4 * r
end

function Spectacle.rythme(nom: string): number
	return RYTHMES[nom] or 1
end

-- Avant le coup : la poussière s'écarte sous ses appuis.
function Spectacle.concentrer(_: string, sol: CFrame, _: number)
	Effets.sol = sol.Position.Y
	Effets.nuages((sol * CFrame.new(0, 0.3, 0)).Position, Vector3.zero, 6, C.papier, 0.8)
end

function Spectacle.couleur(nom: string): Color3
	return COULEURS[nom]
end

function Spectacle.rang(nom: string): number
	return RANGS[nom]
end

-- Contact avec l'air : l'onde part d'ici. face : point d'impact, +z vers le joueur.
function Spectacle.contact(nom: string, face: CFrame, sol: CFrame, force: number?)
	local couleur, rang = COULEURS[nom], RANGS[nom]
	Energie.impact(face, sol, couleur, rang, force or 0.6)
	local devant = face * CFrame.new(0, 0, 0.4)
	if nom == "Seisme" or nom == "Meteore" then -- seules les attaques qui frappent le sol le soulèvent
		Effets.solSouleve(sol * CFrame.new(0, 0, -0.5), 10, TERRE)
	end
	if nom == "Meteore" then
		Effets.particules("braises", 16, devant, couleur)
	elseif nom == "Seisme" then
		Effets.onde(sol * CFrame.new(0, 0.3, 0) * PLAT, 1, 26, couleur, 0.7)
	elseif nom == "Final" then
		Effets.particules("etincelles", 14, devant, couleur)
	end
end

return Spectacle
