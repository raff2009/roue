--!strict
--!native
-- Pose une map : les constructions viennent de ServerStorage > Maps, le terrain est calculé.
local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")
local Vertige = game:GetService("ReplicatedStorage").Vertige
local Cartes = require(Vertige.Commun.Cartes)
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

local function terrain(map: any)
	local T = workspace.Terrain
	T:Clear()
	T.WaterColor = Color3.fromRGB(40, 104, 118)
	T.WaterTransparency = 0.45
	T.WaterReflectance = 0.6
	T.WaterWaveSize = 0.08
	T.WaterWaveSpeed = 7
	local demi = math.ceil(map.taille / 2 / PAS) * PAS -- aligné sur les cases du terrain
	local bloc = 64 -- cases par morceau
	local cote = bloc * PAS
	local AIR = Enum.Material.Air
	local debut = os.clock()
	for x0 = -demi, demi - 1, cote do
		for z0 = -demi, demi - 1, cote do
			-- Hauteurs du morceau, avec une case de plus pour connaître la pente au bord
			local large = bloc + 1
			local hauts = table.create(large * large, 0)
			for i = 0, bloc do
				for k = 0, bloc do
					hauts[i * large + k + 1] = map.hauteur(x0 + (i + 0.5) * PAS, z0 + (k + 0.5) * PAS)
				end
			end
			local hs = table.create(bloc * bloc, 0)
			local ms = table.create(bloc * bloc, AIR)
			local min, max = math.huge, -math.huge
			for i = 0, bloc - 1 do
				for k = 0, bloc - 1 do
					local q = i * large + k + 1
					local y = hauts[q]
					local pente = math.max(math.abs(hauts[q + large] - y), math.abs(hauts[q + 1] - y)) / PAS
					hs[i * bloc + k + 1] = y
					ms[i * bloc + k + 1] = map.matiere(x0 + (i + 0.5) * PAS, z0 + (k + 0.5) * PAS, pente)
					min, max = math.min(min, y), math.max(max, y)
				end
				if os.clock() - debut > 0.02 then -- on rend la main souvent : le serveur ne se fige jamais
					task.wait()
					debut = os.clock()
				end
			end
			local y0 = math.floor((min - 12) / PAS) * PAS
			local ny = math.ceil((max - y0) / PAS) + 1
			local mats, occ = table.create(bloc), table.create(bloc)
			for i = 1, bloc do
				local mi, oi = table.create(ny), table.create(ny)
				for j = 1, ny do
					local mj, oj = table.create(bloc, AIR), table.create(bloc, 0)
					local base = y0 + (j - 1) * PAS
					for k = 1, bloc do
						local n = (i - 1) * bloc + k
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
			T:WriteVoxels(Region3.new(Vector3.new(x0, y0, z0), Vector3.new(x0 + cote, y0 + ny * PAS, z0 + cote)), PAS, mats, occ)
			if os.clock() - debut > 0.02 then
				task.wait()
				debut = os.clock()
			end
		end
	end
	for _, e in map.eau do
		T:FillBlock(e.cf, e.t, Enum.Material.Water)
	end
	-- Couleurs du sol propres à chaque map
	for matiere, couleur in map.couleurs or {} do
		T:SetMaterialColor((Enum.Material :: any)[matiere], couleur)
	end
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
	Navigation.preparer(map.rayonJeu + 60, map.hauteur, obstacles, map.objectif)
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
	Carte.explosions = 0
	for _, a in { "Ciel", "BruleCentre", "BruleRayon" } do
		workspace:SetAttribute(a, nil)
	end
	Carte.actuelle = nil
	workspace.Terrain:Clear()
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
