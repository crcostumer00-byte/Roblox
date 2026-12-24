-- L'énergie du coup, en briques : un poing géant s'assemble pièce par pièce autour de la main, puis pousse l'air devant lui.
-- Tout est dessiné par le code et déplacé d'un bloc à chaque image. Plastique mat, rien ne brille.
local RunService = game:GetService("RunService")

local Effets = require(script.Parent.Effets)
local Maillages = require(script.Parent.Maillages)
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local BLANC = Color3.new(1, 1, 1)
local PI = math.pi

local Energie = {}

local function doux(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

-- Couleur de plastique : la teinte reste, sans être criarde.
function Energie.franc(c: Color3, valeur: number): Color3
	local h, s = c:ToHSV()
	return Color3.fromHSV(h, math.min(s, 0.66), valeur)
end
local franc = Energie.franc

export type Morceau = { taille: Vector3, cf: CFrame, couleur: Color3, nx: number?, nz: number? }

-- Le poing, tourné vers -z : paume, dos à plots, quatre doigts repliés dont les plots regardent devant, pouce, manchette.
function Energie.poing(couleur: Color3, nuit: number): { Morceau }
	local vif, clair, moyen, ombre = franc(couleur, 0.9 * nuit), franc(couleur, 0.98 * nuit):Lerp(BLANC, 0.22 * nuit), franc(couleur, 0.74 * nuit), franc(couleur, 0.5 * nuit)
	local r: { Morceau } = { { taille = V(5.7, 4.8, 4.6), cf = CF(0, 0, 0.4), couleur = moyen } }
	local function brique(taille: Vector3, cf: CFrame, c: Color3, nx: number, nz: number) -- taille sans les plots
		table.insert(r, { taille = V(taille.X, taille.Y * 1.2, taille.Z), cf = cf * CF(0, taille.Y * 0.1, 0), couleur = c, nx = nx, nz = nz })
	end
	brique(V(5.6, 1, 4.2), CF(0, 2.9, 0.7), vif, 4, 4)
	for i = 0, 3 do
		local x, haut = -2.22 + i * 1.48, if i == 0 or i == 3 then -0.2 else 0
		brique(V(1.38, 1.1, 2.8), CF(x, 2.5 + haut, -2.2), clair, 1, 2)
		brique(V(1.38, 1.2, 2.6), CF(x, 0.7 + haut, -2.9) * A(-PI / 2, 0, 0), vif, 1, 2)
		brique(V(1.34, 0.9, 1.7), CF(x, -1.5 + haut, -2.5) * A(-PI / 2, 0, 0), moyen, 1, 1)
	end
	brique(V(3.6, 1, 1.4), CF(-0.9, -1.3, -3.5) * A(0, 0, 0.12) * A(0, PI / 2, 0) * A(0, -PI / 2, 0), clair, 1, 1)
	table.insert(r, { taille = V(3.6, 3.2, 1.6), cf = CF(0, 0, 3.4), couleur = ombre })
	brique(V(4.4, 1.3, 3.9), CF(0, 0, 4.6) * A(PI / 2, 0, 0), clair, 4, 4) -- manchette : ses plots regardent derrière
	return r
end

-- Fabrique les morceaux du poing, à la taille e. Renvoie les pièces, dans le même ordre.
function Energie.monter(parent: Instance, morceaux: { Morceau }, e: number): { BasePart }
	local pieces = {}
	for i, x in morceaux do
		local o: BasePart
		if x.nx then
			o = Maillages.brique(x.nx, x.nz :: number, x.taille * e, x.couleur)
		else
			o = Instance.new("Part")
			o.Material = Enum.Material.SmoothPlastic
			o.Anchored, o.CanCollide, o.CanTouch, o.CanQuery, o.CastShadow = true, false, false, false, false
			o.Size, o.Color = x.taille * e, x.couleur
		end
		o.CFrame = CF(0, -60, 0)
		o.Parent = parent
		pieces[i] = o
	end
	return pieces
end

---------------------------------------------------------------- outils
-- Fait vivre une scène : maj(t) à chaque image, jusqu'à ce qu'elle renvoie vrai.
local function animer(m: Model, maj: (number) -> boolean?)
	local t, lien = 0, nil
	lien = RunService.Heartbeat:Connect(function(dt)
		t += dt
		if not m.Parent or maj(t) then
			lien:Disconnect()
			m:Destroy()
		end
	end)
end
local function deplacer(pieces, cadres)
	workspace:BulkMoveTo(pieces, cadres, Enum.BulkMoveMode.FireCFrameChanged)
end

---------------------------------------------------------------- la charge
-- main : la main qui frappe (sa taille) ; sol : pied du joueur, le torii vers -z ; rang 1 à 3.
-- Renvoie { poing = fonction(taille voulue du poing géant), exploser = fonction(), finir = fonction() }.
function Energie.charger(main: BasePart, sol: CFrame, couleur: Color3, rang: number)
	local m = Instance.new("Model")
	m.Name = "Energie"
	-- briques posées au sol, qui se soulèvent et tournent lentement autour du joueur
	local vif, clair, terre = franc(couleur, 0.9), franc(couleur, 0.98):Lerp(BLANC, 0.3), rgb(186, 160, 132)
	local pieces, vols, cadres = {}, {}, {}
	for i = 1, 8 + rang * 4 do
		local e = 0.4 + i % 4 * 0.12
		local large = 1 + i % 2
		local o = Maillages.brique(large, large, V(large, 1, large) * e, if i % 3 == 0 then clair elseif i % 3 == 1 then vif else terre)
		o.Parent = m
		pieces[i] = o
		vols[i] = { a = i * 2.4, r = 3.2 + i % 5 * 0.7, h = 0.8 + i % 6 * 0.75, depart = i * 0.05 }
	end
	-- le poing géant : chaque morceau vient d'un endroit du sol et prend sa place
	local morceaux = Energie.poing(couleur, 1)
	local doigts, places = Energie.monter(m, morceaux, 0.02), {}
	m.Parent = workspace

	local voulu, taille, naissance = 0, 0, nil :: number?
	local eclate = nil :: number?
	local fini = false
	-- il flotte devant le joueur, manchette tournée vers lui : le coup le frappe et le lance, jamais dans le corps
	local hauteur = 3.4 * math.clamp(main.Size.X, 0.7, 1.4)
	local depart = os.clock()
	animer(m, function(t)
		local oeil = workspace.CurrentCamera.CFrame.Position
		local part = if eclate then doux((t - eclate) / 0.5) else 0
		for i, x in vols do
			local u = doux((t - x.depart) / 1)
			local a = x.a + t * 0.5
			local r = x.r + part * 5
			cadres[i] = sol * CF(math.cos(a) * r, x.h * u * (1 - part) + math.sin(t * 1.4 + i) * 0.12 * u - 0.5 * (1 - u) - part, math.sin(a) * r) * A(0, a + t * 0.3, 0.12 * math.sin(t + i))
			if (cadres[i].Position - oeil).Magnitude < 8.5 then -- jamais devant l'objectif
				cadres[i] = CF(0, -60, 0)
			end
		end
		deplacer(pieces, cadres)
		taille += (voulu - taille) * (if eclate then 0.1 else 0.12)
		if taille > 0.02 then
			naissance = naissance or t
			local file = if eclate then (t - eclate) * 40 else 0 -- au contact, il part devant : c'est lui l'onde
			local vue = sol * CF(0, hauteur + math.sin(t * 1.6) * 0.1, -2.7 - taille * 5.2 - file)
			local range = if eclate then 1 - doux((t - eclate - 0.45) / 0.3) else 1
			for i, x in morceaux do
				local u = if eclate then 1 else doux((t - naissance :: number - i * 0.035) / 0.4)
				local a = i * 2.4
				local loin = sol * CF(math.cos(a) * 5, 0.4, math.sin(a) * 5)
				doigts[i].Size = x.taille * taille * (0.25 + 0.75 * u) * math.max(0.02, range)
				places[i] = loin:Lerp(vue * CF(x.cf.Position * taille) * x.cf.Rotation, u)
			end
			deplacer(doigts, places)
		end
		return fini or (eclate ~= nil and t - eclate > 0.8)
	end)
	return {
		poing = function(e: number)
			voulu = e
		end,
		exploser = function()
			if not eclate then
				eclate = os.clock() - depart
				voulu = 1.3
			end
		end,
		finir = function()
			fini = true
		end,
	}
end

---------------------------------------------------------------- le contact
-- face : point d'impact, +z vers le joueur. force 0 à 1.
function Energie.impact(face: CFrame, sol: CFrame, couleur: Color3, rang: number, force: number)
	local vif, clair = franc(couleur, 0.9), franc(couleur, 0.98):Lerp(BLANC, 0.3)
	local grand = (0.8 + 0.4 * force) * (0.85 + rang * 0.2)
	Effets.couronne(face.Position, face.LookVector * -1, grand * 1.4, vif)
	for i = 1, 1 + rang do -- des anneaux de briques, l'un derrière l'autre dans l'axe du coup
		task.delay(i * 0.09, Effets.onde, face * CF(0, 0, -i * 3), 1, (3.6 + i * 1.4) * grand, if i % 2 == 0 then clair else vif, 0.5)
	end
	Effets.onde(sol * CF(0, 0.4, 0) * A(PI / 2, 0, 0), 2, 11 * grand, rgb(206, 182, 150), 0.6)
	Effets.particules("etincelles", 8 + rang * 6, face, vif)
	Effets.particules("cailloux", 6 + rang * 4, sol * CF(0, 0.4, -1), rgb(186, 160, 132))
end

return Energie
