-- Fenêtre « Mes créatures » : enclos (qui rapporte) et sac.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Partage = ReplicatedStorage:WaitForChild("Partage")
local Biomes = require(Partage.Biomes)
local Config = require(Partage.Config)
local Creatures = require(Partage.Creatures)
local Economie = require(Partage.Economie)
local Interface = require(script.Parent.Interface)
local Portrait = require(script.Parent.Portrait)
local K = Interface.COULEURS
local creer, cadre, texte = Interface.creer, Interface.cadre, Interface.texte
local px = UDim2.fromOffset
local moi = Players.LocalPlayer
local GAUCHE = Enum.TextXAlignment.Left

local MesCreatures = { surAction = nil } -- (action, rang)

local fenetre = Interface.fenetre("MesCreatures", "Mes créatures", K.violet, 424, 484, { icone = "patte", droite = true })
local corps = fenetre.corps
Interface.boutonCreatures.Activated:Connect(function()
	Interface.ouvrir("MesCreatures")
end)
local function agir(action: string, rang: number?)
	if MesCreatures.surAction then
		MesCreatures.surAction(action, rang)
	end
end

local bMeilleures = Interface.bouton({ Name = "Meilleures", Position = px(0, 352), Size = px(194, 52) }, corps, K.vert, "LES MEILLEURES")
bMeilleures.Activated:Connect(function()
	agir("meilleures")
end)
local bToutVendre, tToutVendre = Interface.bouton({ Name = "ToutVendre", Position = px(202, 352), Size = px(194, 52) }, corps, K.rouge, "")
local confirme = 0
bToutVendre.Activated:Connect(function() -- deux clics : on ne vend pas tout le sac par erreur
	if os.clock() - confirme < 3 then
		confirme = 0
		agir("toutVendre")
	else
		confirme = os.clock()
		tToutVendre.Text = "SÛR ? ENCORE !"
		task.delay(3, function()
			if confirme ~= 0 and os.clock() - confirme >= 2.9 then
				confirme = 0
				MesCreatures.maj()
			end
		end)
	end
end)

local liste = creer("ScrollingFrame", { Name = "Liste", BackgroundTransparency = 1, BorderSizePixel = 0, Position = px(0, 34), Size = px(398, 308), CanvasSize = px(0, 0), ScrollBarThickness = 8, ScrollBarImageColor3 = K.gris }, corps)
local tEnclos = texte({ Position = px(4, 0), Size = px(390, 26), Text = "", TextXAlignment = GAUCHE }, corps, 2.6)
local tSac = texte({ Size = px(380, 26), Text = "", TextXAlignment = GAUCHE }, liste, 2.5)

type Ligne = { cadre: Frame, rang: number, sac: boolean, action: TextButton, tAction: TextLabel, vendre: TextButton, texteVendre: TextLabel, portrait: boolean }
local lignes: { [string]: Ligne } = {} -- « 3b:1:0#2 » : la deuxième créature identique

local function creerLigne(c: Creatures.Creature): Ligne
	local r = Creatures.raretes[Biomes.parId[c.id].rarete]
	local f = cadre({ Size = px(380, 78), BackgroundColor3 = K.fond2 }, liste, 9, 3)
	Interface.degrade(f, 190)
	Interface.degrade(cadre({ Position = px(7, 7), Size = px(64, 64), BackgroundColor3 = r.couleur }, f, 8, 2.5), 150)
	texte({ Position = px(80, 6), Size = px(192, 24), Text = Creatures.nom(c), TextColor3 = r.couleur, TextXAlignment = GAUCHE }, f, 2)
	local taille = Creatures.tailles[c.taille].nom
	texte({ Position = px(80, 31), Size = px(192, 16), Text = r.nom .. (if taille ~= "" then "  •  " .. taille else ""), TextXAlignment = GAUCHE }, f, 1.5)
	texte({ Position = px(80, 49), Size = px(192, 22), Text = `+${Economie.format(Creatures.revenu(c))}/s`, TextColor3 = K.argent, TextXAlignment = GAUCHE }, f, 2)
	local a, ta = Interface.bouton({ Name = "Action", Position = px(280, 7), Size = px(92, 30) }, f, K.bleu, "", { plots = false })
	local v, tv = Interface.bouton({ Name = "Vendre", Position = px(280, 42), Size = px(92, 30) }, f, K.rouge, "$" .. Economie.format(Creatures.revenu(c) * Config.VENTE), { plots = false })
	local l: Ligne = { cadre = f, rang = 0, sac = false, action = a, tAction = ta, vendre = v, texteVendre = tv, portrait = false }
	a.Activated:Connect(function()
		agir(if l.sac then "poser" else "retirer", l.rang)
	end)
	v.Activated:Connect(function()
		agir("vendre", l.rang)
	end)
	return l
end

local passage = 0
function MesCreatures.maj()
	if not fenetre.cadre.Visible then
		return
	end
	passage += 1
	local ici = passage
	local enclos, sac = Creatures.lire(moi:GetAttribute("Enclos")), Creatures.lire(moi:GetAttribute("Sac"))
	local places = moi:GetAttribute("Places") or Config.PLACES_DEPART
	tEnclos.Text = `ENCLOS {#enclos}/{places}   +${Economie.format(Creatures.total(enclos))}/s`
	tSac.Text = `SAC {#sac}/{Config.SAC_MAX}`
	if confirme == 0 then
		tToutVendre.Text = `VENDRE : ${Economie.format(Creatures.total(sac) * Config.VENTE)}`
	end
	bToutVendre.Visible = #sac > 0

	local gardees, compte, aPeindre = {}, {}, {}
	local y = 3
	local function poser(c, rang: number, dansSac: boolean)
		local cle = Creatures.ecrire({ c })
		compte[cle] = (compte[cle] or 0) + 1
		local k = cle .. "#" .. compte[cle]
		local l = lignes[k] or creerLigne(c)
		lignes[k], gardees[k] = l, true
		l.rang, l.sac = rang, dansSac
		l.cadre.Position = px(4, y)
		l.tAction.Text = if dansSac then "POSER" else "RETIRER"
		l.action.BackgroundColor3 = if not dansSac then K.gris elseif #enclos < places then K.bleu else K.fond
		l.vendre.Visible = dansSac
		if not l.portrait then
			table.insert(aPeindre, { l, c })
		end
		y += 86
	end
	for i, c in enclos do
		poser(c, i, false)
	end
	y += 4
	tSac.Position = px(4, y)
	y += 32
	for i, c in sac do
		poser(c, i, true)
	end
	liste.CanvasSize = px(0, y)
	for k, l in lignes do
		if not gardees[k] then
			l.cadre:Destroy()
			lignes[k] = nil
		end
	end
	task.spawn(function() -- portraits : quelques-uns par image
		for i, q in aPeindre do
			if ici ~= passage then
				return
			end
			if not q[1].portrait then
				q[1].portrait = true
				Portrait.creature(q[2], { Position = px(7, 7), Size = px(64, 64), ZIndex = 2 }, q[1].cadre)
			end
			if i % 4 == 0 then
				task.wait()
			end
		end
	end)
end
fenetre.maj = MesCreatures.maj

return MesCreatures
