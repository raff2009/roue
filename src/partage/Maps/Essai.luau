--!strict
-- TERRAIN d'entraînement : un mur de départ, une longue rue, des poteaux d'accroche en boucle,
-- un village, une forêt géante, des ruines et des champs : un peu de tout pour régler le vol.
local Maths = require(script.Parent.Parent.Commun.Maths)
local Palettes = require(script.Parent.Parent.Commun.Palettes)
local Cite = require(script.Parent.Cite)
local Alentours = require(script.Parent.Alentours)
local V = Vector3.new
local rgb = Color3.fromRGB
local M = Enum.Material

local Map = {
	id = "essai", taille = 3072, graine = 5,
	depart = CFrame.new(0, 165.4, 389), departRaid = CFrame.new(0, 165.4, 389),
	apparitions = { V(-60, 0, -60), V(60, 0, -200), V(0, 0, -340), V(-240, 0, -120), V(240, 0, -120), V(-620, 0, -160), V(640, 0, 200), V(0, 0, -760), V(-520, 0, 640) },
	arrivees = { V(-60, 0, -60), V(60, 0, -200), V(0, 0, -340) },
	objectif = V(0, 0, 300), porte = V(0, 0, 400), boss = V(0, 0, -200), rayonJeu = 1240,
	reperes = { "Mur de départ", "Grand mât", "Moulin d'essai", "Village", "Forêt géante", "Ruines" },
	eau = {} :: { any }, terrain = true,
	couleurs = { Grass = rgb(106, 148, 62), LeafyGrass = rgb(90, 134, 56), Ground = rgb(134, 106, 76), Cobblestone = rgb(158, 148, 132), Rock = rgb(138, 134, 126) } :: { [string]: Color3 },
}

local FORET = { x = -700, z = -240, r = 330 }
local VILLAGE = { x = 660, z = 220, r = 170 }
local RUINES = { x = 80, z = -860, r = 190 }
local function loin(p: any, x: number, z: number): number
	local dx, dz = x - p.x, z - p.z
	return math.sqrt(dx * dx + dz * dz)
end
-- La grande rue droite, et un chemin vers chaque lieu.
function Map.rue(x: number, z: number): number
	local d = 1e6
	for _, q in { { 0, 430, 0, -720 }, { 0, 100, 560, 210 }, { 0, -120, -460, -220 }, { 660, 220, 500, -500 }, { -700, -240, -420, 620 } } do
		local dx, dz = q[3] - q[1], q[4] - q[2]
		local t = math.clamp(((x - q[1]) * dx + (z - q[2]) * dz) / (dx * dx + dz * dz), 0, 1)
		local ex, ez = x - q[1] - dx * t, z - q[2] - dz * t
		d = math.min(d, math.sqrt(ex * ex + ez * ez))
	end
	return d
end

function Map.hauteur(x: number, z: number): number
	local y = (Maths.onde(x, z, 160, 4) * 16 + Maths.onde(x, z, 61, 7) * 4) * Maths.doux((math.abs(x) - 70) / 120)
	if math.abs(z - 420) < 130 and math.abs(x) < 520 then
		y *= Maths.doux((math.abs(z - 420) - 50) / 80)
	end
	for _, p in { VILLAGE, RUINES } do
		y *= 0.25 + 0.75 * Maths.doux((loin(p, x, z) - p.r * 0.8) / 90)
	end
	return y
end

function Map.quartier(x: number, z: number): string
	if loin(FORET, x, z) < FORET.r then
		return "foret"
	elseif loin(VILLAGE, x, z) < VILLAGE.r then
		return "ville"
	elseif loin(RUINES, x, z) < RUINES.r then
		return "detruit"
	end
	return "champs"
end

function Map.matiere(x: number, z: number, pente: number): Enum.Material
	local n = Maths.onde(x, z, 24, 5)
	if math.abs(x) < 26 and math.abs(z) < 430 then
		return M.Cobblestone
	elseif Map.rue(x, z) < 8 + n * 2 then
		return M.Ground
	elseif pente > 0.7 then
		return M.Rock
	end
	local q = Map.quartier(x, z)
	if q == "ville" and (loin(VILLAGE, x, z) < 44 + n * 8 or n > 0.3) or (q == "detruit" and n < 0.1) then
		return M.Ground
	end
	return if n > 0.3 then M.LeafyGrass else M.Grass
end

-- Autour : la campagne, le mur invisible, puis l'horizon.
Alentours.etendre(Map, { bord = 1170, routes = { math.pi / 2, math.pi * 0.05, math.pi * 0.95, -math.pi * 0.5, -math.pi * 0.15 }, lacs = { { 1500, -1700, 240 }, { -2300, 900, 260 } } })

function Map.construire(Kit: any): Model
	local k = Kit.nouveau("Essai", Map.graine)
	local h = k.h
	local P = Kit.PIERRES
	local H = Map.hauteur
	local m = k:dossier("Mur", nil, true)
	k:bloc(m, CFrame.new(0, 70, 440), V(760, 184, 40), M.Limestone, P[1], { tag = "Obstacle" })
	k:bloc(m, CFrame.new(0, 163, 440), V(768, 4, 48), M.Limestone, P[3])
	for x = -360, 360, 60 do
		k:bloc(m, CFrame.new(x, 66, 416), V(16, 176, 14), M.Limestone, P[2])
		k:bloc(m, CFrame.new(x + 30, 168, 462.2), V(14, 8, 4), M.Limestone, P[2])
	end
	k:bloc(m, CFrame.new(0, 163.4, 403), V(18, 3, 38), M.WoodPlanks, rgb(160, 120, 80))
	for _, s in { -1, 1 } do
		k:banniere(m, CFrame.new(s * 34, 158, 408), 16, 44)
	end
	local MODELES = { "grand_pignon", "longue", "encorbellement", "boutique", "deux_pignons", "tourelle", "atelier", "etroite", "arcades" }
	for i = 0, 15 do -- la rue
		for _, s in { -1, 1 } do
			local nom = MODELES[1 + (i * 2 + (if s == 1 then 5 else 0)) % #MODELES]
			local _, prof = k.emprise(nom)
			local z = 330 - i * 64
			local x = s * (34 + prof / 2)
			if Map.rue(x, z) > 24 then
				local cf = CFrame.lookAt(V(x, 0, z), V(0, 0, z))
				k:modele(nil, cf + V(0, H(x, z) - 0.3, 0), nom, { t = Palettes.Groupes.ville[1 + (i + (if s == 1 then 3 else 0)) % 6] })
				if i % 2 == 0 then
					k:modele(nil, CFrame.new(s * 30, H(s * 30, z), z + 18) * CFrame.Angles(0, s * math.pi / 2, 0), if i % 4 == 0 then "lampadaire" else "tonneau")
				end
			end
		end
		k:noter("rue", 20, 330 - i * 64, 20, 266 - i * 64, -20, 330 - i * 64, -20, 266 - i * 64)
	end
	for i = 0, 9 do -- portiques au-dessus de la rue
		local z = 294 - i * 100
		for _, s in { -1, 1 } do
			k:bloc(nil, CFrame.new(s * 27, 45, z), V(4, 100, 4), M.Wood, Kit.BOIS, { tag = "Obstacle" })
		end
		k:bloc(nil, CFrame.new(0, 96, z), V(62, 5, 5), M.Wood, rgb(128, 90, 60))
	end
	for i = 0, 21 do -- boucle de grands poteaux
		local a = i / 22 * math.pi * 2
		local x, z = math.cos(a) * 330, math.sin(a) * 330 - 30
		if math.abs(x) > 70 and z < 390 then
			local ht = if i % 2 == 0 then 150 else 105
			local t = k:dossier("Poteau", nil, true)
			k:cyl(t, CFrame.new(x, H(x, z) + ht / 2 - 5, z), 12, ht + 10, M.Wood, rgb(140, 96, 62), { tag = "Obstacle" })
			k:cyl(t, CFrame.new(x, H(x, z) + ht, z), 22, 3, M.WoodPlanks, rgb(162, 120, 80))
			for q = 1, 3 do
				k:cyl(t, CFrame.new(x, H(x, z) + ht * q / 4, z), 13.4, 2, M.CorrodedMetal, rgb(199, 131, 74), Kit.NU)
			end
		end
	end
	-- Tout autour : bosquets, rochers, foin, bêtes au pré
	for _ = 1, 420 do
		local x, z = Maths.tirer(h, -1160, 1160), Maths.tirer(h, -1160, 1160)
		if math.abs(x) > 100 and Map.quartier(x, z) == "champs" and Map.rue(x, z) > 14 and x * x + z * z < 1180 * 1180 and math.abs(z - 420) > 70 then
			local p = V(x, H(x, z) - 0.5, z)
			local u = Maths.tirer(h)
			if u < 0.5 then
				Cite.arbre(k, p, Maths.choisir(h, { "chene", "hetre", "peuplier", "bouleau", "sapin" }), Maths.tirer(h, 1.1, 2.1))
			elseif u < 0.9 then
				k:modele(nil, CFrame.new(p) * CFrame.Angles(0, u * 40, 0), if u < 0.66 then "buisson" elseif u < 0.78 then "rocher" elseif u < 0.86 then "rocher_b" else "foin", { k = if u < 0.86 then Maths.tirer(h, 1.2, 2.6) else 1, t = Maths.tirerEntier(h, 1, 6) })
			else
				k:noter(if u < 0.94 then "mouton" elseif u < 0.97 then "cheval" else "oiseau", x, if u < 0.97 then z else H(x, z), if u < 0.97 then u * 60 else z)
			end
		end
	end
	-- La forêt géante
	do
		local pris: { { number } } = {}
		for _ = 1, 700 do
			local x, z = FORET.x + Maths.tirer(h, -FORET.r, FORET.r), FORET.z + Maths.tirer(h, -FORET.r, FORET.r)
			local ok = loin(FORET, x, z) < FORET.r and Map.rue(x, z) > 30
			for _, p in pris do
				if (p[1] - x) ^ 2 + (p[2] - z) ^ 2 < 98 * 98 then
					ok = false
				end
			end
			if ok then
				table.insert(pris, { x, z })
				Cite.arbre(k, V(x, H(x, z) - 2, z), "geant", Maths.tirer(h, 1, 1.4))
			end
		end
	end
	Cite.village(k, H, VILLAGE.x, VILLAGE.z, { n = 13, rayon = 124, modeles = { "chaumiere", "longere", "longue", "grange", "atelier" }, palettes = { 16, 17, 18 }, marche = 4 })
	-- Les ruines
	for i = 1, 40 do
		local a, d = i * 2.399, math.sqrt(i / 40) * RUINES.r
		local x, z = RUINES.x + math.cos(a) * d, RUINES.z + math.sin(a) * d
		if Map.rue(x, z) > 22 then
			local cf = CFrame.new(x, H(x, z) - 0.4, z) * CFrame.Angles(0, a, 0)
			if i % 4 == 0 then
				k:modele(nil, cf, ({ "ruine_a", "ruine_b", "ruine_c" })[1 + (i // 4) % 3], { t = 7 + i % 4 })
			elseif i % 4 == 1 then
				Cite.arbre(k, cf.Position, "mort", Maths.tirer(h, 1.3, 2.4))
			elseif i % 4 == 2 then
				k:bloc(nil, cf * CFrame.new(0, 2, 0) * CFrame.Angles(i, i * 2, 0), V(Maths.tirer(h, 7, 14), Maths.tirer(h, 5, 9), Maths.tirer(h, 6, 11)), M.Limestone, P[1 + i % 3], { nom = "Bloc" })
			end
		end
	end
	for i, q in { { 20, -900, 92 }, { 190, -800, 74 } } do
		k:tour(nil, CFrame.new(q[1], H(q[1], q[2]), q[2]), 26, q[3], P[i], nil, true)
	end
	k:moulin(nil, CFrame.new(-210, H(-210, 120), 120) * CFrame.Angles(0, -0.8, 0), 100, 56)
	local g = k:dossier("GrandMat", nil, true)
	k:cyl(g, CFrame.new(0, 110, -420), 18, 236, M.Wood, rgb(128, 86, 56), { tag = "Obstacle" })
	k:cyl(g, CFrame.new(0, 150, -420), 46, 4, M.WoodPlanks, rgb(162, 120, 80))
	k:cyl(g, CFrame.new(0, 210, -420), 34, 4, M.WoodPlanks, rgb(162, 120, 80))
	k:banniere(g, CFrame.new(0, 206, -410) * CFrame.Angles(0, math.pi, 0), 16, 44)
	k:caisse(nil, V(20, 165, 444))
	k:caisse(nil, V(0, 152, -406))
	k:caisse(nil, V(-8, 0, 40))
	k:caisse(nil, V(VILLAGE.x + 30, H(VILLAGE.x + 30, VILLAGE.z - 20), VILLAGE.z - 20))
	k:caisse(nil, V(FORET.x, H(FORET.x, FORET.z), FORET.z))
	k:caisse(nil, V(RUINES.x, H(RUINES.x, RUINES.z + 30), RUINES.z + 30))
	Alentours.construire(k, Map)
	return k:ranger()
end

return Map
