-- La végétation et les falaises des biomes. Les versions sculptées dans Blender (src/modeles) servent dès
-- qu'elles sont prêtes ; sinon chaque plante est dessinée avec des formes simples, comme avant.
-- Ces dessins sont aussi la matière première des sculptures : outils/sculpture/exporter.luau.
local Bestiaire = require(script.Parent.Bestiaire)
local Maillages = require(script.Parent.Maillages)
local piece = Bestiaire.piece

local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local BLANC = Color3.new(1, 1, 1)

local Flore = { VARIANTES = 4 }

---------------------------------------------------------------- végétation. Chaque dessin est posé sur cf, taille e.
local PLANTES = {}
type Pinceau = { parent: Instance, origine: CFrame, pieces: { BasePart } }

local feuillage = Enum.Material.SmoothPlastic -- celui du biome en cours de dessin
local function boules(p, cf: CFrame, e: number, liste, a: Color3, b: Color3, neon: boolean?)
	for i, q in liste do
		local o = piece(p, V(q[4], q[5] or q[4] * 0.8, q[4]) * e, cf * CF(V(q[1], q[2], q[3]) * e), if i % 2 == 0 then b else a, nil, neon)
		if not neon and o.Size.X > 2 then
			o.Material = feuillage
		end
	end
end
local FEUILLAGE = { { 0, 9.6, 0, 8.4, 5.4 }, { 3, 8.2, 0.8, 5.6, 4 }, { -3.2, 8.4, 0.6, 5.8, 4.2 }, { 0.6, 8, 3, 5.2, 3.8 }, { 0.2, 8.2, -3, 5.4, 3.8 }, { 1.2, 11.6, 0.4, 5, 3.4 } }

function PLANTES.cerisiers(p, cf, e, b, a)
	piece(p, V(1.5, 8, 1.5) * e, cf * CF(0, 3.6 * e, 0) * A(0, 0, 0.12), b.tronc)
	piece(p, V(0.8, 4.4, 0.8) * e, cf * CF(1.3 * e, 6 * e, 0) * A(0, 0, -0.75), b.tronc)
	piece(p, V(2.6, 1.2, 2.6) * e, cf * CF(0, 0.3 * e, 0), b.tronc)
	boules(p, cf, e, FEUILLAGE, b.plante, b.plante2)
end
function PLANTES.savane(p, cf, e, b, a)
	if a() < 0.6 then -- acacia plat
		piece(p, V(1, 7.6, 1) * e, cf * CF(0, 3.4 * e, 0) * A(0, 0, 0.18), b.tronc)
		piece(p, V(0.6, 4, 0.6) * e, cf * CF(1 * e, 5.8 * e, 0) * A(0, 0, -0.8), b.tronc)
		boules(p, cf, e, { { -0.6, 7.7, 0, 10, 2.2 }, { 1.6, 9, 0.4, 7.4, 2 }, { -2.6, 9.2, -0.4, 5, 1.6 } }, b.plante, b.plante2)
	else -- hautes herbes
		for i = 0, 8 do
			local t = i * 2.4
			piece(p, V(0.36, 3 + a() * 1.6, 0.36) * e, cf * CF(math.cos(t) * i * 0.17 * e, 1.4 * e, math.sin(t) * i * 0.17 * e) * A(math.sin(t) * 0.3, 0, -math.cos(t) * 0.3), if i % 2 == 0 then b.plante2 else b.sol2)
		end
	end
end
function PLANTES.jungle(p, cf, e, b, a)
	if a() < 0.55 then -- palmier
		for i = 0, 4 do
			piece(p, V(1.15 - i * 0.1, 2.4, 1.15 - i * 0.1) * e, cf * CF((i * i * 0.09) * e, (1 + i * 1.9) * e, 0) * A(0, 0, -0.07 * i), b.tronc)
		end
		for i = 0, 6 do
			local f = cf * CF(1.5 * e, 9.6 * e, 0) * A(0, i / 7 * math.pi * 2, 0)
			piece(p, V(1.7, 0.4, 5) * e, f * CF(0, 0.3 * e, 2 * e) * A(0.2, 0, 0), if i % 2 == 0 then b.plante else b.plante2)
			piece(p, V(1.2, 0.36, 2.8) * e, f * CF(0, -0.8 * e, 4.4 * e) * A(0.75, 0, 0), if i % 2 == 0 then b.plante else b.plante2)
		end
		boules(p, cf, e, { { 1.1, 9, 0.7, 1.1, 1.1 }, { 1.9, 8.9, 0.4, 1.1, 1.1 }, { 1.5, 8.9, -0.6, 1.1, 1.1 } }, rgb(255, 150, 60), rgb(255, 190, 70))
	else -- grosses feuilles et fleur
		for i = 0, 6 do
			piece(p, V(1.9, 0.4, 4) * e, cf * A(0, i / 7 * math.pi * 2, 0) * CF(0, 1.4 * e, 1.5 * e) * A(-0.7, 0, 0), if i % 2 == 0 then b.plante2 else b.plante)
		end
		piece(p, V(1.6, 1.6, 1.6) * e, cf * CF(0, 2.6 * e, 0), rgb(255, 84, 140))
		piece(p, V(0.9, 0.9, 0.9) * e, cf * CF(0, 3.3 * e, 0), rgb(255, 220, 90))
	end
end
function PLANTES.desert(p, cf, e, b, a)
	if a() < 0.6 then -- cactus fleuri
		piece(p, V(2, 7.6, 2) * e, cf * CF(0, 3.6 * e, 0), b.plante)
		for _, s in { -1, 1 } do
			local y = 3.2 + s * 0.6
			piece(p, V(2.2, 1.1, 1.1) * e, cf * CF(s * 1.4 * e, y * e, 0), b.plante)
			piece(p, V(1.1, 2.8, 1.1) * e, cf * CF(s * 2.2 * e, (y + 1.1) * e, 0), b.plante2)
			piece(p, V(0.8, 0.7, 0.8) * e, cf * CF(s * 2.2 * e, (y + 2.6) * e, 0), rgb(255, 120, 170))
		end
		piece(p, V(1.3, 1, 1.3) * e, cf * CF(0, 7.4 * e, 0), rgb(255, 210, 80))
	else -- cheminée de fée
		for i, q in { { 4.4, 2.6 }, { 3.4, 2.6 }, { 2.7, 2.6 }, { 4.2, 1.8 } } do
			piece(p, V(q[1], q[2], q[1]) * e, cf * CF(0, (1 + (i - 1) * 2) * e, 0) * A(0, i * 0.7, 0), if i % 2 == 0 then b.mousse else b.roche, "tube")
		end
	end
end
function PLANTES.neige(p, cf, e, b, a)
	piece(p, V(1.2, 3, 1.2) * e, cf * CF(0, 1.2 * e, 0), b.tronc, "tube")
	for i = 0, 3 do
		local t = 7 - i * 1.55
		piece(p, V(t, 2.6, t) * e, cf * CF(0, (3 + i * 1.75) * e, 0), b.plante)
		piece(p, V(t * 0.86, 1.5, t * 0.86) * e, cf * CF(0, (3.75 + i * 1.75) * e, 0), b.plante2)
	end
end
function PLANTES.marais(p, cf, e, b, a)
	if a() < 0.65 then -- champignon géant
		piece(p, V(1.7, 7, 1.7) * e, cf * CF(0, 3.2 * e, 0) * A(0, 0, 0.08), b.tronc)
		piece(p, V(8.4, 4, 8.4) * e, cf * CF(-0.4 * e, 7 * e, 0), b.plante)
		piece(p, V(7.6, 1.1, 7.6) * e, cf * CF(-0.4 * e, 6.1 * e, 0), b.tronc)
		for i = 0, 5 do
			piece(p, V(1.5, 0.7, 1.5) * e, cf * CF(-0.4 * e, 7 * e, 0) * A(0, i * 1.05, 0) * A(0.8, 0, 0) * CF(0, 2.7 * e, 0), b.plante2, nil, true)
		end
	else -- roseaux lumineux
		for i = 0, 5 do
			local t = i * 2.4
			local h = 3 + a() * 2.5
			piece(p, V(0.3, h, 0.3) * e, cf * CF(math.cos(t) * i * 0.24 * e, h / 2 * e, math.sin(t) * i * 0.24 * e), b.roche)
			piece(p, V(0.7, 1.3, 0.7) * e, cf * CF(math.cos(t) * i * 0.24 * e, h * e, math.sin(t) * i * 0.24 * e), b.plante2, nil, true)
		end
	end
end
function PLANTES.mer(p, cf, e, b, a)
	local g = a()
	if g < 0.5 then -- corail en branches
		local c = if g < 0.25 then b.plante else b.plante2
		piece(p, V(1.3, 4.4, 1.3) * e, cf * CF(0, 2 * e, 0), c)
		for i = 0, 4 do
			local f = cf * CF(0, (2 + i * 0.5) * e, 0) * A(0, i * 2.2, 0)
			piece(p, V(0.9, 0.9, 2.6) * e, f * CF(0, 0.5 * e, 1.1 * e) * A(-0.6, 0, 0), c)
			piece(p, V(0.8, 2.4, 0.8) * e, f * CF(0, 2 * e, 2.1 * e), c)
			piece(p, V(1.1, 0.8, 1.1) * e, f * CF(0, 3.2 * e, 2.1 * e), c:Lerp(BLANC, 0.45))
		end
	elseif g < 0.75 then -- algues
		for i = 0, 4 do
			for k = 0, 4 do
				piece(p, V(0.8, 2.2, 0.3) * e, cf * CF((i - 2) * 0.8 * e + math.sin(k * 1.3 + i) * 0.4 * e, (0.8 + k * 1.6) * e, math.cos(i * 2) * 0.8 * e) * A(0, i, math.sin(k * 1.3 + i) * 0.35), if k % 2 == 0 then rgb(48, 170, 110) else rgb(80, 206, 126))
			end
		end
	else -- coquillage perlé
		piece(p, V(5, 1.4, 4) * e, cf * CF(0, 0.5 * e, 0), rgb(255, 196, 210))
		piece(p, V(5, 1.2, 4) * e, cf * CF(0, 2.4 * e, 1.2 * e) * A(-0.9, 0, 0), rgb(255, 170, 196))
		piece(p, V(1.6, 1.6, 1.6) * e, cf * CF(0, 1.6 * e, -0.2 * e), rgb(255, 250, 240), nil, true)
	end
end
function PLANTES.volcan(p, cf, e, b, a)
	if a() < 0.55 then -- piton fumant
		for i, q in { { 7, 3 }, { 5.2, 3 }, { 3.6, 3 } } do
			piece(p, V(q[1], q[2], q[1]) * e, cf * CF(0, (0.8 + (i - 1) * 1.9) * e, 0), if i % 2 == 0 then b.sol else b.roche)
		end
		piece(p, V(2.6, 1, 2.6) * e, cf * CF(0, 6 * e, 0), b.mousse, nil, true)
		for i = 0, 2 do
			local t = i * 2.1
			piece(p, V(0.7, 4.4, 0.7) * e, cf * A(0, t, 0) * CF(0, 3.6 * e, 1.9 * e) * A(0.42, 0, 0), if i == 1 then b.plante2 else b.mousse, nil, true)
		end
	else -- arbre brûlé
		piece(p, V(1.2, 6.4, 1.2) * e, cf * CF(0, 3 * e, 0) * A(0, 0, 0.1), b.tronc)
		for i, q in { { 1.3, 5, -0.8 }, { -1.4, 5.8, 0.9 }, { 0.2, 7, 0.1 } } do
			piece(p, V(0.6, 3.4, 0.6) * e, cf * CF(q[1] * e, q[2] * e, 0) * A(0, 0, q[3]), b.tronc)
			piece(p, V(0.9, 0.9, 0.9) * e, cf * CF(q[1] * 2 * e, (q[2] + 1.2) * e, 0), if i == 2 then b.plante2 else b.plante, nil, true)
		end
	end
end
function PLANTES.neon(p, cf, e, b, a)
	local h = 8 + a() * 9
	local c = if a() < 0.5 then b.plante else b.plante2
	piece(p, V(5.4, h, 5.4) * e, cf * CF(0, h / 2 * e, 0), b.roche, "bloc")
	piece(p, V(5.7, 0.35, 5.7) * e, cf * CF(0, h * e, 0), c, "bloc", true)
	piece(p, V(5.7, 0.35, 5.7) * e, cf * CF(0, h * 0.3 * e, 0), c, "bloc", true)
	for i = 0, math.floor(h / 2) - 2 do
		for x = -1, 1 do
			if a() < 0.75 then
				piece(p, V(0.9, 0.9, 5.6) * e, cf * CF(x * 1.5 * e, (i * 2 + 2) * e, 0), if a() < 0.7 then rgb(255, 226, 130) else c, "bloc", true)
			end
		end
	end
	piece(p, V(0.3, 3, 0.3) * e, cf * CF(1.4 * e, (h + 1.5) * e, 1 * e), b.tronc, "bloc")
	piece(p, V(0.8, 0.8, 0.8) * e, cf * CF(1.4 * e, (h + 3) * e, 1 * e), rgb(255, 70, 90), nil, true)
end
function PLANTES.planete(p, cf, e, b, a)
	if a() < 0.6 then -- arbre à bulles
		piece(p, V(1.2, 7, 1.2) * e, cf * CF(0, 3.2 * e, 0) * A(0, 0, -0.16), b.tronc)
		boules(p, cf, e, { { 0.6, 7.6, 0, 6.6, 3 }, { -1.4, 9, 0.6, 4.4, 2.4 }, { 2.2, 9.4, -0.4, 3.6, 2.2 } }, b.plante, b.plante2)
		for i = 0, 3 do
			piece(p, V(0.8, 0.8, 0.8) * e, cf * CF(0.6 * e, 5.6 * e, 0) * A(0, i * 1.57, 0) * CF(0, 0, 2 * e), rgb(255, 120, 220), nil, true)
		end
	else -- cristaux
		for i, q in { { 0, 5.4, 0 }, { 1.4, 3.6, 0.35 }, { -1.3, 3.2, -0.35 }, { 0.3, 2.6, 0 } } do
			piece(p, V(1.5, q[2], 1.5) * e, cf * CF(q[1] * e, q[2] * 0.42 * e, (i - 2) * 0.5 * e) * A(0, 0.7 * i, -q[3]), if i % 2 == 0 then b.mousse else rgb(200, 130, 255), "bloc", i % 2 == 0)
		end
	end
end


-- Dessin en formes simples. a : tirage au hasard.
function Flore.dessiner(p: Pinceau, cf: CFrame, e: number, b, a: () -> number)
	feuillage = b.matieres[4]
	PLANTES[b.decor](p, cf, e, b, a)
end

-- Plante du biome b : une des variantes sculptées, ou le dessin simple.
function Flore.planter(p: Pinceau, cf: CFrame, e: number, b, a: () -> number)
	local choix = {}
	for v = 1, Flore.VARIANTES do -- seuls les dessins différents sont sculptés
		if Maillages.modele(`{b.decor}-{v}`) then
			table.insert(choix, `{b.decor}-{v}`)
		end
	end
	local v = math.min(math.floor(a() * #choix), #choix - 1) + 1
	if #choix == 0 or not Maillages.poser(p, choix[v], cf, V(e, e, e)) then
		Flore.dessiner(p, cf, e, b, a)
	end
end

return Flore
