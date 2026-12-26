--!strict
--!native
-- Pose une map : les constructions viennent de ServerStorage > Maps, le terrain est calculé.
local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")
local Vertige = game:GetService("ReplicatedStorage").Vertige
local Cartes = require(Vertige.Commun.Cartes)
local MapConfig = require(Vertige.Config.MapConfig)
local Reseau = require(Vertige.Commun.Reseau)
local Navigation = require(script.Parent.Navigation)
local Etat = require(script.Parent.Etat)
local Carte = {}

local PAS = 4 -- taille d'une case de terrain
Carte.actuelle = nil :: any
Carte.modele = nil :: Model?
Carte.maisons = {} :: { [Model]: { cf: CFrame, taille: Vector3, toit: any } }
Carte.explosions = 0 -- explosions du Colossal dans cette mission
local grands: { BasePart } = {} -- les hauts murs, qui ne tombent jamais

local NOMS: { [string]: string } = { rempart = "Rempart", foret = "Foret", quartiers = "Quartiers", villehaute = "VilleHaute", chateau = "Chateau", essai = "Essai" }

local BLOC = 64 -- cases par morceau de terrain
local COTE = BLOC * PAS
local AIR = Enum.Material.Air

-- Un morceau de sol. Au centre, chaque case est calculée ; dans les alentours, une case sur `saut`, et le reste entre les deux :
-- les collines y sont assez douces pour qu'on ne voie aucune différence.
local function morceau(map: any, x0: number, z0: number, saut: number, souffler: () -> ())
	local T = workspace.Terrain
	local large = BLOC + 1
	local hauts = table.create(large * large, 0)
	if saut == 1 then
		for i = 0, BLOC do
			for k = 0, BLOC do
				hauts[i * large + k + 1] = map.hauteur(x0 + (i + 0.5) * PAS, z0 + (k + 0.5) * PAS)
			end
			souffler()
		end
	else
		local n = BLOC // saut + 1
		local gros = table.create((n + 1) * (n + 1), 0)
		for i = 0, n do
			for k = 0, n do
				gros[i * (n + 1) + k + 1] = map.hauteur(x0 + (i * saut + 0.5) * PAS, z0 + (k * saut + 0.5) * PAS)
			end
		end
		for i = 0, BLOC do
			local a = i // saut
			local u = i / saut - a
			for k = 0, BLOC do
				local b = k // saut
				local w = k / saut - b
				local q = a * (n + 1) + b + 1
				local h0, h1 = gros[q], gros[q + n + 1]
				local h2, h3 = gros[q + 1], gros[q + n + 2]
				local g, d = h0 + (h1 - h0) * u, h2 + (h3 - h2) * u
				hauts[i * large + k + 1] = g + (d - g) * w
			end
		end
	end
	local hs = table.create(BLOC * BLOC, 0)
	local ms = table.create(BLOC * BLOC, AIR)
	local min, max = math.huge, -math.huge
	local pasMat = if saut == 1 then 1 else 2
	for i = 0, BLOC - 1 do
		for k = 0, BLOC - 1 do
			local q = i * large + k + 1
			local y = hauts[q]
			hs[i * BLOC + k + 1] = y
			min, max = math.min(min, y), math.max(max, y)
			if i % pasMat == 0 and k % pasMat == 0 then
				local pente = math.max(math.abs(hauts[q + large] - y), math.abs(hauts[q + 1] - y)) / PAS
				ms[i * BLOC + k + 1] = map.matiere(x0 + (i + 0.5) * PAS, z0 + (k + 0.5) * PAS, pente)
			else
				ms[i * BLOC + k + 1] = ms[(i - i % pasMat) * BLOC + (k - k % pasMat) + 1]
			end
		end
		souffler()
	end
	local y0 = math.floor((min - 12) / PAS) * PAS
	local ny = math.ceil((max - y0) / PAS) + 1
	local mats, occ = table.create(BLOC), table.create(BLOC)
	for i = 1, BLOC do
		local mi, oi = table.create(ny), table.create(ny)
		for j = 1, ny do
			local mj, oj = table.create(BLOC, AIR), table.create(BLOC, 0)
			local base = y0 + (j - 1) * PAS
			for k = 1, BLOC do
				local n = (i - 1) * BLOC + k
				local plein = math.clamp((hs[n] - base) / PAS, 0, 1)
				if plein > 0 then
					mj[k] = ms[n]
					oj[k] = plein
				end
			end
			mi[j], oi[j] = mj, oj
		end
		mats[i], occ[i] = mi, oi
	end
	T:WriteVoxels(Region3.new(Vector3.new(x0, y0, z0), Vector3.new(x0 + COTE, y0 + ny * PAS, z0 + COTE)), PAS, mats, occ)
	souffler()
end

local solPose = "" -- la map dont le sol est déjà en place, intact
local chantier = 0 -- change à chaque nouvelle map : un chantier dépassé s'arrête
Carte.solAutour = true -- les essais le coupent pour aller plus vite
Carte.fini = true -- faux tant que le sol des alentours n'est pas entièrement posé
-- Pose le sol : le centre d'abord (la mission peut commencer), puis les alentours, du plus près au plus loin, pendant qu'on joue.
local function terrain(map: any)
	local T = workspace.Terrain
	if solPose == map.id then
		return
	end
	chantier += 1
	local moi = chantier
	solPose = ""
	Carte.fini = false
	T:Clear()
	T.WaterColor = Color3.fromRGB(40, 104, 118)
	T.WaterTransparency = 0.45
	T.WaterReflectance = 0.6
	T.WaterWaveSize = 0 -- aucun vent : l'eau est calme
	T.WaterWaveSpeed = 0
	-- Couleurs du sol propres à chaque map
	for matiere, couleur in map.couleurs or {} do
		T:SetMaterialColor((Enum.Material :: any)[matiere], couleur)
	end
	local debut = os.clock()
	local budget = 0.02
	local function souffler()
		if os.clock() - debut > budget then -- on rend la main souvent : le serveur ne se fige jamais
			task.wait()
			debut = os.clock()
		end
	end
	local demi = math.ceil(map.taille / 2 / COTE)
	local rayon = map.limite + MapConfig.Etendue.Derriere
	local centre, autour = {}, {}
	for i = -demi, demi - 1 do
		for k = -demi, demi - 1 do
			local x0, z0 = i * COTE, k * COTE
			-- Le coin du morceau le plus proche du centre : hors du cercle, rien à poser.
			local dx, dz = math.max(0, math.max(x0, -x0 - COTE)), math.max(0, math.max(z0, -z0 - COTE))
			local d = math.sqrt(dx * dx + dz * dz)
			if d < map.bord + 60 then
				table.insert(centre, { x0, z0, d })
			elseif d < rayon and Carte.solAutour then
				table.insert(autour, { x0, z0, d })
			end
		end
	end
	local function eaux(proche: boolean)
		for _, e in map.eau do
			local p = e.cf.Position
			if (p.X * p.X + p.Z * p.Z < (map.bord + 200) ^ 2) == proche then
				T:FillBlock(e.cf, e.t, Enum.Material.Water)
				souffler()
			end
		end
	end
	for _, m in centre do
		morceau(map, m[1], m[2], 1, souffler)
	end
	eaux(true)
	task.spawn(function()
		table.sort(autour, function(a, b)
			return a[3] < b[3]
		end)
		budget = 0.006
		debut = os.clock()
		for _, m in autour do
			morceau(map, m[1], m[2], 4, souffler)
			if chantier ~= moi then
				return
			end
		end
		eaux(false)
		if chantier == moi then
			Carte.fini = true
			if Carte.actuelle == map and Carte.explosions == 0 then
				solPose = map.id
			end
		end
	end)
end

-- Rayon contre la map seulement (constructions et terrain).
local filtre = RaycastParams.new()
filtre.FilterType = Enum.RaycastFilterType.Include
filtre.IgnoreWater = true

function Carte.poser(id: string): any
	Carte.retirer()
	local map = Cartes[id]
	local modele = (ServerStorage:WaitForChild("Maps") :: Folder):FindFirstChild(NOMS[id])
	if not map or not modele then
		error("Map introuvable : " .. id)
	end
	terrain(map)
	local copie = modele:Clone() :: Model
	copie.Name = "Map"
	copie.Parent = workspace
	Carte.modele = copie
	Carte.actuelle = map
	filtre.FilterDescendantsInstances = { copie, workspace.Terrain }
	local obstacles: { BasePart } = {}
	grands = {}
	for _, p in CollectionService:GetTagged("Obstacle") do
		if p:IsA("BasePart") and p:IsDescendantOf(copie) then
			table.insert(obstacles, p)
			local parent = p.Parent
			if p.Size.Y > 50 and p.Size.Magnitude > 110 and not (parent and parent:GetAttribute("D")) then
				table.insert(grands, p)
			end
		end
	end
	Navigation.preparer(map.rayonJeu + 60, map.hauteur, obstacles, map.objectif, map.limite)
	Carte.maisons = {}
	for _, m in CollectionService:GetTagged("Maison") do
		if m:IsA("Model") and m:IsDescendantOf(copie) then
			local socle = m:FindFirstChild("Socle") :: BasePart?
			if socle then
				Carte.maisons[m] = { cf = socle.CFrame, taille = socle.Size, toit = nil }
			end
		end
	end
	return map
end

function Carte.retirer()
	if Carte.modele then
		Carte.modele:Destroy()
		Carte.modele = nil
	end
	Carte.maisons = {}
	grands = {}
	if Carte.explosions > 0 then
		solPose = "" -- le cratère du Colossal : le sol sera refait
	end
	Carte.explosions = 0
	for _, a in { "Ciel", "BruleCentre", "BruleRayon" } do
		workspace:SetAttribute(a, nil)
	end
	Carte.actuelle = nil
	if solPose == "" then
		chantier += 1
		Carte.fini = true
		workspace.Terrain:Clear()
	end
end

-- Un point sur le toit d'une maison près de `p`, moins haut que `max` : { maison, point }. nil : aucun.
function Carte.toit(p: Vector3, rayon: number, max: number, min: number?): any?
	local meilleur, mieux = nil, math.huge
	for m, info in Carte.maisons do
		local v = info.cf.Position - p
		local d = math.sqrt(v.X * v.X + v.Z * v.Z)
		if d < rayon and d < mieux and d > (min or 0) then
			local haut = info.toit
			if haut == nil then
				-- Le point le plus haut au milieu de la maison, mesuré une seule fois.
				local c = info.cf.Position
				local x = Carte.rayon(Vector3.new(c.X, c.Y + 260, c.Z), Vector3.new(c.X, c.Y - 4, c.Z))
				haut = if x then x.Position else false
				info.toit = haut
			end
			if haut and haut.Y - Navigation.sol(haut.X, haut.Z) <= max then
				meilleur, mieux = { maison = m, point = haut }, d
			end
		end
	end
	return meilleur
end

-- Écroule les maisons touchées par un géant. Renvoie combien sont tombées.
function Carte.ecrouler(position: Vector3, rayon: number): number
	local n = 0
	for m, info in Carte.maisons do
		local local_ = info.cf:PointToObjectSpace(position)
		local dx = math.max(0, math.abs(local_.X) - info.taille.X / 2)
		local dz = math.max(0, math.abs(local_.Z) - info.taille.Z / 2)
		if dx * dx + dz * dz < rayon * rayon then
			n += 1
			Carte.maisons[m] = nil
			local _, t = m:GetBoundingBox()
			Etat.diffuser(Reseau.Partie, "maison", info.cf.Position, Vector3.new(info.taille.X, t.Y, info.taille.Z))
			Navigation.liberer(info.cf, info.taille)
			m:Destroy()
		end
	end
	return n
end

-- Distance jusqu'au grand mur le plus proche.
function Carte.grandMur(p: Vector3): number
	local mieux = math.huge
	for _, m in grands do
		local q = m.CFrame:PointToObjectSpace(Vector3.new(p.X, m.Position.Y, p.Z))
		local dx, dz = math.max(0, math.abs(q.X) - m.Size.X / 2), math.max(0, math.abs(q.Z) - m.Size.Z / 2)
		mieux = math.min(mieux, math.sqrt(dx * dx + dz * dz))
	end
	return mieux
end

function Carte.rayon(a: Vector3, b: Vector3): RaycastResult?
	if not Carte.modele then
		return nil
	end
	return workspace:Raycast(a, b - a, filtre)
end

return Carte
