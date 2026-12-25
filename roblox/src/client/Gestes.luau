-- Mouvements du corps libres de droits (Partage/Mouvements, fabriqué par outils/attaques/libres) : lecture et mélange.
-- Un clip est lu à sa première utilisation : { boucle, foulee, n, duree, images = { bassin = Vector3, [articulation] = CFrame } }.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Partage = ReplicatedStorage:WaitForChild("Partage")
local Attaques = require(Partage.Attaques)
local Mouvements = require(Partage.Mouvements)

local Gestes = {}
Gestes.ips = Mouvements.ips
export type Clip = { boucle: boolean, foulee: number, n: number, duree: number, images: { any } }

local lus: { [string]: Clip } = {}
function Gestes.clip(nom: string): Clip
	local c = lus[nom]
	if c then
		return c
	end
	local d = Mouvements.clips[nom]
	local v = string.split(d.images, " ")
	local par = 3 + 4 * #Attaques.articulations
	local images = {}
	for i = 0, #v / par - 1 do
		local o = i * par
		local image: any = { bassin = Vector3.new(tonumber(v[o + 1]), tonumber(v[o + 2]), tonumber(v[o + 3])) }
		for k, articulation in Attaques.articulations do
			local q = o + 4 * k
			image[articulation] = CFrame.new(0, 0, 0, tonumber(v[q]) :: number, tonumber(v[q + 1]) :: number, tonumber(v[q + 2]) :: number, tonumber(v[q + 3]) :: number)
		end
		images[i + 1] = image
	end
	c = { boucle = d.boucle, foulee = d.foulee, n = #images, duree = (if d.boucle then #images else #images - 1) / Mouvements.ips, images = images }
	lus[nom] = c
	return c
end

-- Écrit dans pose l'instant t (secondes) du clip, avec le poids voulu : 1 remplace, 0,5 fait la moyenne avec ce qui y est déjà.
function Gestes.poser(pose: { [string]: CFrame }, nom: string, t: number, poids: number, echelle: number)
	if poids <= 0.01 then
		return
	end
	local c = Gestes.clip(nom)
	local x = t * Mouvements.ips
	x = if c.boucle then x % c.n else math.clamp(x, 0, c.n - 1)
	local i = math.floor(x)
	local a, b, u = c.images[i + 1], if c.boucle then c.images[(i + 1) % c.n + 1] else c.images[math.min(i + 2, c.n)], x - i
	for _, articulation in Attaques.articulations do
		local cf = a[articulation]:Lerp(b[articulation], u)
		if articulation == "Root" then
			cf += a.bassin:Lerp(b.bassin, u) * echelle
		end
		local avant = pose[articulation]
		pose[articulation] = if poids < 0.99 and avant then avant:Lerp(cf, poids) else cf
	end
end

return Gestes
