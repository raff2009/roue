--!strict
-- MAP 5, le château en ruine : une grande tour brisée sur sa butte, une enceinte à moitié tombée,
-- un hameau et son moulin près de la rivière ; plus loin, un bourg, une abbaye et ses vignes, un champ de bataille, une forêt noire
-- et le camp de l'armée.
local Maths = require(script.Parent.Parent.Commun.Maths)
local Cite = require(script.Parent.Cite)
local Alentours = require(script.Parent.Alentours)
local MapConfig = require(script.Parent.Parent.Config.MapConfig)
local V = Vector3.new
local rgb = Color3.fromRGB
local M = Enum.Material


local Map = {
	id = "chateau", taille = 3072, graine = 43, rayonJeu = 1240,
	depart = CFrame.new(-16, 152.4, 316),
	departRaid = CFrame.new(-16, 152.4, 316),
	apparitions = { V(-300, 0, -120), V(300, 0, -90), V(0, 0, -330), V(0, 0, 330), V(-250, 0, 280), V(260, 0, 300), V(-180, 0, -380), V(700, 0, 120), V(-760, 0, 60), V(80, 0, 820), V(-560, 0, -760), V(620, 0, -640) },
	arrivees = { V(-500, 0, -100), V(500, 0, -100), V(-120, 0, -500), V(120, 0, 500), V(-400, 0, 360), V(400, 0, -380) },
	objectif = V(0, 0, 96), porte = V(0, 0, 138),
	boss = V(0, 0, -300),
	reperes = { "Grande tour", "Porte en ruine", "Moulin", "Bourg", "Abbaye", "Champ de bataille", "Camp", "Forêt noire" },
	couleurs = { Grass = rgb(106, 142, 60), LeafyGrass = rgb(90, 126, 54), Ground = rgb(128, 100, 72), Mud = rgb(88, 70, 52), Sand = rgb(170, 146, 108), Rock = rgb(138, 128, 114), Cobblestone = rgb(150, 138, 120) },
	eau = {} :: { any },
	terrain = true,
}

local BOURG = { x = 720, z = 210, r = 210 }
local ABBAYE = { x = 90, z = 800, r = 170 }
local BATAILLE = { x = -760, z = 60, r = 260 }
local CAMP = { x = -470, z = 640, r = 120 }
local NOIRE = { x = -430, z = -760, r = 330 }
local VIGNES = { x = 420, z = 760, r = 190 }

local function riviere(x: number): number
	return -210 + math.sin(x / 170) * 60 - x * 0.12
end
local function loin(p: any, x: number, z: number): number
	local dx, dz = x - p.x, z - p.z
	return math.sqrt(dx * dx + dz * dz)
end
-- Les chemins : une spirale de terre autour de la butte, puis des routes vers chaque lieu.
local ROUTES = { { 0, 150, 90, 640 }, { 130, 60, 520, 200 }, { -130, 40, -520, 60 }, { -100, 120, -470, 540 }, { 520, 200, 420, 620 }, { -90, -140, -300, -520 }, { -520, 60, -470, 540 } }
local function chemin(x: number, z: number): number
	local r = math.sqrt(x * x + z * z)
	local d = math.abs(math.sin(math.atan2(z, x) * 1.5 + r / 190)) * (if r < 560 then r * 0.62 else 1e5)
	for _, q in ROUTES do
		local dx, dz = q[3] - q[1], q[4] - q[2]
		local t = math.clamp(((x - q[1]) * dx + (z - q[2]) * dz) / (dx * dx + dz * dz), 0, 1)
		local ex, ez = x - q[1] - dx * t, z - q[2] - dz * t
		d = math.min(d, math.abs(math.sqrt(ex * ex + ez * ez) + Maths.onde(x, z, 60, 4) * 9))
	end
	return d
end
Map.rue = chemin

function Map.hauteur(x: number, z: number): number
	local y = Maths.onde(x, z, 150, 2) * 20 + Maths.onde(x, z, 62, 6) * 5
	local r = math.sqrt(x * x + z * z)
	y = y * Maths.doux((r - 90) / 130) + 26 * (1 - Maths.doux((r - 105) / 190)) -- butte de la tour
	for _, p in { BOURG, ABBAYE, CAMP } do
		local l = loin(p, x, z)
		if l < p.r + 90 then
			y *= 0.2 + 0.8 * Maths.doux((l - p.r * 0.75) / (p.r * 0.25 + 90))
		end
	end
	local l = loin(BATAILLE, x, z)
	if l < BATAILLE.r then -- trous d'obus et talus
		y += math.min(0, Maths.onde(x, z, 26, 12) + 0.35) * 9 * Maths.doux((BATAILLE.r - l) / 60)
	end
	local d = math.abs(z - riviere(x))
	if d < 52 then
		local lit = -16
		y = lit + (y - lit) * Maths.doux(math.max(0, d - 12) / 40)
	end
	return y
end

local function champ(x: number, z: number): (string, number, number)
	local u, w = x * 0.94 + z * 0.34, z * 0.94 - x * 0.34
	local i, j = math.floor(u / 118), math.floor(w / 92)
	local a, b = u % 118, w % 92
	return ({ "ble", "pre", "labour", "pre", "pre" })[(i * 7 + j * 13) % 5 + 1], math.min(a, 118 - a, b, 92 - b), u
end
Map.champ = champ

function Map.quartier(x: number, z: number): string
	if loin(BOURG, x, z) < BOURG.r + 10 then
		return "ville"
	elseif loin(BATAILLE, x, z) < BATAILLE.r then
		return "detruit"
	elseif loin(NOIRE, x, z) < NOIRE.r then
		return "foret"
	elseif loin(VIGNES, x, z) < VIGNES.r then
		return "vignes"
	elseif math.abs(z - riviere(x)) < 44 then
		return "rive"
	elseif x * x + z * z < 300 * 300 then
		return "chateau"
	end
	return "champs"
end

function Map.matiere(x: number, z: number, pente: number): Enum.Material
	local d = math.abs(z - riviere(x))
	local n, fin = Maths.onde(x, z, 27, 5), Maths.onde(x, z, 11, 8)
	if d < 20 then
		return if n > 0 then M.Mud else M.Sand
	elseif d < 28 + n * 3 then
		return M.Sand
	elseif pente > 0.75 then
		return M.Rock
	end
	if chemin(x, z) < 8 + n * 2 then
		return M.Ground
	end
	local q = Map.quartier(x, z)
	if q == "ville" then
		local l = loin(BOURG, x, z)
		return if l < 60 + n * 8 then M.Cobblestone elseif n + fin * 0.4 > 0.1 then M.Grass else M.Ground
	elseif q == "detruit" then
		return if n + fin * 0.5 > 0.3 then M.Grass elseif n < -0.3 then M.Mud else M.Ground
	elseif q == "vignes" then
		return if ((x * 0.8 + z * 0.6) % 13) < 5 then M.Ground else M.Grass
	elseif q == "champs" and x * x + z * z > 420 * 420 then
		local quoi, bord, u = champ(x, z)
		if bord > 5 and quoi == "labour" then
			return if (u % 9) < 4.5 then M.Mud else M.Ground
		elseif bord > 5 and quoi == "ble" then
			return M.Ground
		end
	end
	return if n > 0.36 then M.LeafyGrass else M.Grass
end

-- Autour : collines et landes, le mur invisible, puis l'horizon. La rivière finit dans un lac de chaque côté.
local LOIN = MapConfig.Etendue.Riviere
Alentours.etendre(Map, {
	bord = 1170,
	routes = { math.pi / 2, 0.12, math.pi * 0.94, -math.pi * 0.36, -math.pi * 0.72 },
	riviere = function(x: number, z: number): number
		return math.max(math.abs(z - riviere(x)) - 22, math.abs(x) - LOIN)
	end,
	fond = -16,
	lacs = { { LOIN + 60, riviere(LOIN), 250 }, { -LOIN - 60, riviere(-LOIN), 230 } },
})

for x = -LOIN, LOIN, 20 do
	table.insert(Map.eau, { cf = CFrame.new(x + 10, -14, riviere(x + 10)), t = V(26, 9, 66) })
end

function Map.construire(Kit: any): Model
	local k = Kit.nouveau("Chateau", Map.graine)
	local h = k.h
	local P = Kit.PIERRES
	local H = Map.hauteur

	-- La tour : des anneaux de blocs, une brèche qui s'ouvre vers le haut
	do
		local t = k:dossier("Tour", nil, true)
		local sol, rayon, etages, parAnneau = H(0, 0), 34, 17, 14
		k:cyl(t, CFrame.new(0, sol + 4, 0), 86, 14, M.Rock, rgb(150, 138, 120), { tag = "Obstacle" })
		for e = 0, etages - 1 do
			local y = sol + 12 + e * 12.4
			local breche = if e < 6 then 0 else (e - 5) * 0.115
			local r = rayon - e * 0.35
			for i = 0, parAnneau - 1 do
				local a = i / parAnneau * math.pi * 2 + (e % 2) * 0.16
				local ecart = math.abs(Maths.ecartAngle(a, 0.7))
				if ecart > breche then
					local vide = e % 4 == 2 and i % 5 == 1 -- meurtrières
					k:bloc(t, CFrame.new(math.cos(a) * r, y + (i % 2) * 0.09 + (i % 3) * 0.04, math.sin(a) * r) * CFrame.Angles(0, -a + math.pi / 2, 0), V(2 * math.pi * r / parAnneau + 0.8, if vide then 7 else 12.6, 8 + Maths.tirer(h, -0.6, 0.8)), M.Limestone, Maths.choisir(h, P), { nom = "Bloc" })
				end
			end
		end
		-- Planchers brisés et escalier intérieur
		for e = 1, 4 do
			k:cyl(t, CFrame.new(-4, sol + 12 + e * 48, 3), 52 - e * 2, 2.4, M.WoodPlanks, rgb(126, 92, 62))
		end
		for n = 0, 13 do -- couronne crénelée, sauf dans la brèche
			local a = n / 14 * math.pi * 2
			if math.abs(Maths.ecartAngle(a, 0.7)) > 1.45 then
				k:bloc(t, CFrame.new(math.cos(a) * 31, sol + 220, math.sin(a) * 31) * CFrame.Angles(0, -a + math.pi / 2, 0), V(8, 9, 7), M.Limestone, P[2])
			end
		end
		for _ = 1, 22 do
			local a = Maths.tirer(h, 0.4, 5.4)
			local y = sol + Maths.tirer(h, 14, 120)
			k:detail(t, CFrame.new(math.cos(a) * 36.4, y, math.sin(a) * 36.4) * CFrame.Angles(0, -a - math.pi / 2, 0), "mousse_mur", nil, V(0.62, Maths.tirer(h, 0.8, 1.7), 1))
		end
		-- Belvédère de départ, au sommet
		k:cyl(t, CFrame.new(-4, 236, 4), 48, 4, M.WoodPlanks, rgb(150, 112, 74))
		k:bloc(t, CFrame.new(0, 237, -30), V(14, 3, 34), M.WoodPlanks, rgb(160, 120, 80))
		k:banniere(t, CFrame.new(-30, 232, -8) * CFrame.Angles(0, math.pi / 2, 0), 14, 44)
		-- Blocs tombés
		for _ = 1, 26 do
			local a, r = Maths.tirer(h, -2.2, 0.4), Maths.tirer(h, 48, 104)
			local x, z = math.cos(a) * r, math.sin(a) * r
			k:bloc(t, CFrame.new(x, H(x, z) + 3, z) * CFrame.Angles(Maths.tirer(h, 0, 3), Maths.tirer(h, 0, 3), Maths.tirer(h, 0, 3)), V(Maths.tirer(h, 8, 16), Maths.tirer(h, 7, 12), Maths.tirer(h, 7, 10)), M.Limestone, P[3])
		end
	end

	-- Enceinte en ruine avec porte et tours basses
	do
		local e = k:dossier("Enceinte", nil, true)
		local n = 26
		for i = 0, n - 1 do
			local a = i / n * math.pi * 2
			local x, z = math.cos(a) * 138, math.sin(a) * 138
			local ht = 14 + Maths.tirer(h, 0, 20)
			if i % 6 == 0 then
				k:tour(e, CFrame.new(x, H(x, z), z), 26, 34 + Maths.tirer(h, 0, 20), P[1])
			elseif i ~= 19 and i ~= 20 and i ~= 6 and i ~= 7 then
				k:bloc(e, CFrame.new(x, H(x, z) + ht / 2 - 4, z) * CFrame.Angles(0, -a + math.pi / 2, Maths.tirer(h, -0.03, 0.03)), V(34, ht + 8, 8), M.Limestone, Maths.choisir(h, P), { tag = "Obstacle" })
				k:bloc(e, CFrame.new(x, H(x, z) + ht + 2, z) * CFrame.Angles(0, -a + math.pi / 2, 0) * CFrame.new(Maths.tirer(h, -10, 10), 0, 0), V(9, 7, 7), M.Limestone, P[2])
			end
		end
	end

	local NU = Kit.NU
	-- Tour de guet du départ : toute la ruine est en face
	do
		local g = k:dossier("TourDeGuet", nil, true)
		local cx, cz, y = -16, 325, 150
		local bois, sombre = rgb(150, 112, 74), rgb(98, 70, 50)
		k:bloc(g, CFrame.new(cx, y, cz), V(20, 1.6, 26), M.WoodPlanks, bois, { nom = "Plancher" })
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				local x, z = cx + sx * 8.4, cz + sz * 11
				local bas = H(x, z) - 6
				k:bloc(g, CFrame.new(x, (y + bas) / 2, z), V(2.4, y - bas, 2.4), M.Wood, sombre, { tag = "Obstacle" })
			end
			local x, bas = cx + sx * 8.4, H(cx, cz)
			for i = 0, 2 do -- croisillons
				local y0, y1 = bas + 6 + (y - bas - 12) * i / 3, bas + 6 + (y - bas - 12) * (i + 1) / 3
				local sens = if i % 2 == 0 then 1 else -1
				k:barre(g, V(x, y0, cz - 11 * sens), V(x, y1, cz + 11 * sens), 1.2, M.Wood, bois, NU)
				k:barre(g, V(cx - 8.4 * sens * sx, y0, cz + 11 * sx), V(cx + 8.4 * sens * sx, y1, cz + 11 * sx), 1.2, M.Wood, bois, NU)
			end
			k:bloc(g, CFrame.new(cx + sx * 9.4, y + 3, cz + 4), V(0.6, 0.6, 16), M.Wood, sombre, NU)
			k:bloc(g, CFrame.new(cx + sx * 9.4, y + 2, cz - 3.6), V(0.8, 3, 0.8), M.Wood, sombre, NU)
		end
		k:bloc(g, CFrame.new(cx, y + 3, cz + 12.4), V(19, 0.6, 0.6), M.Wood, sombre, NU)
		k:banniere(g, CFrame.new(cx, y - 4, cz + 13.4) * CFrame.Angles(0, math.pi, 0), 12, 34)
		k:caisse(g, V(cx + 6, y + 0.8, cz + 8))
	end

	-- La porte voûtée de l'enceinte, face au chemin
	do
		local g = k:dossier("PorteRuine", nil, true)
		local y = H(0, 138)
		for _, c in { -1, 1 } do
			k:bloc(g, CFrame.new(c * 21, y + 22, 138), V(18, 56, 20), M.Limestone, P[1], { tag = "Obstacle" })
			k:bloc(g, CFrame.new(c * 21, y + 53, 138), V(21, 7, 23), M.Limestone, P[2])
			for i = -1, 1 do
				k:bloc(g, CFrame.new(c * 21 + i * 7, y + 59, 128), V(4, 6, 3), M.Limestone, P[1])
			end
		end
		for i = 0, 6 do
			local a = math.pi * (i + 0.5) / 7
			k:bloc(g, CFrame.new(math.cos(a) * 14, y + 28 + math.sin(a) * 13, 138) * CFrame.Angles(0, 0, a - math.pi / 2), V(8, 7, 16), M.Limestone, P[2])
		end
		k:bloc(g, CFrame.new(0, y + 48, 138), V(26, 8, 14), M.Limestone, P[1])
	end

	-- Tours en ruine et grands pins sur les collines : les points d'accroche hors du château
	for i, q in { { -230, -70, 74 }, { 236, 40, 88 }, { -70, -330, 70 }, { 110, 300, 82 }, { -330, 250, 78 }, { 350, -300, 84 }, { 0, -480, 72 }, { -480, -40, 66 }, { 470, 170, 70 }, { 250, -160, 64 }, { -180, 390, 76 }, { -390, -280, 80 } } do
		local x, z, ht = q[1], q[2], q[3]
		local y = H(x, z)
		local g = k:dossier("TourRuine", nil, i < 5)
		k:cyl(g, CFrame.new(x, y + ht / 2 - 6, z), 26, ht + 12, M.Limestone, P[1 + i % 3], { tag = "Obstacle" })
		for n = 0, 8 do
			local a = n / 9 * math.pi * 2 + i
			local hb = Maths.tirer(h, 4, 22) * (1 + math.cos(a - i) * 0.6)
			k:bloc(g, CFrame.new(x + math.cos(a) * 11.4, y + ht + hb / 2 - 1, z + math.sin(a) * 11.4) * CFrame.Angles(0, -a + math.pi / 2, 0), V(8.6, hb, 5), M.Limestone, P[1 + n % 3])
		end
		k:cyl(g, CFrame.new(x, y + ht * 0.55, z), 28, 2.4, M.Limestone, P[3], Kit.NU)
		for q = 1, 3 do
			local a = q * 2.1 + i
			k:detail(g, CFrame.new(x + math.cos(a) * 13.4, y + ht * (0.3 + q * 0.17), z + math.sin(a) * 13.4) * CFrame.Angles(0, -a - math.pi / 2, 0), "mousse_mur", nil, V(0.36, 1.1, 1))
		end
		for n = 1, 4 do
			local bx, bz = x + Maths.tirer(h, -30, 30), z + Maths.tirer(h, -30, 30)
			k:bloc(g, CFrame.new(bx, H(bx, bz) + 2, bz) * CFrame.Angles(n, n * 2, 0.3), V(9, 7, 8), M.Limestone, P[3])
		end
	end
	for i = 1, 30 do
		local a, d = i * 2.399, 190 + (i * 37) % 390
		local x, z = math.cos(a) * d, math.sin(a) * d
		if math.abs(z - riviere(x)) > 50 then
			local y, ht = H(x, z), Maths.tirer(h, 76, 116)
			Cite.arbre(k, V(x, y - 0.6, z), if i % 3 == 0 then "chene" else "sapin", ht / 36)
		end
	end
	k:moulin(nil, CFrame.new(-330, H(-330, -30), -30) * CFrame.Angles(0, 0.7, 0), 66, 34)

	-- Hameau au bord de l'eau
	for i, q in { { -250, -90, 0.3 }, { -286, -40, 1.1 }, { -212, -52, -0.4 }, { -252, 0, 2.6 }, { 214, 208, 0.6 }, { 256, 236, -0.8 }, { 214, 262, 2.2 }, { -330, -96, 0.9 } } do
		k:modele(nil, CFrame.new(q[1], H(q[1], q[2]) - 0.8, q[2]) * CFrame.Angles(0, q[3], 0), ({ "chaumiere", "longere", "longue", "chaumiere", "grange", "deux_pignons", "chaumiere", "longere" })[i], { t = 16 + i % 3 })
	end
	-- Ponts de pierre
	for _, x in { -180, 60, 300, 640, -560, 980, -960 } do
		local z = riviere(x)
		local y = math.max(H(x, z - 52), H(x, z + 52)) + 3
		k:pont(nil, V(x, y, z - 56), V(x, y, z + 56), 18, 5, rgb(176, 160, 132))
	end
	-- Arbres, bosquets, rochers, haies : toute la campagne
	for _ = 1, 620 do
		local x, z = Maths.tirer(h, -1180, 1180), Maths.tirer(h, -1180, 1180)
		local r = math.sqrt(x * x + z * z)
		if r > 160 and r < 1190 and math.abs(z - riviere(x)) > 46 and chemin(x, z) > 14 then
			local q = Map.quartier(x, z)
			local p = V(x, H(x, z) - 0.5, z)
			local u = Maths.tirer(h)
			if q == "champs" or q == "chateau" then
				if u < 0.24 then
					Cite.arbre(k, p, Maths.choisir(h, { "chene", "hetre", "peuplier", "bouleau" }), Maths.tirer(h, 1.1, 2))
				elseif u < 0.42 then
					k:modele(nil, CFrame.new(p) * CFrame.Angles(0, u * 40, 0), "buisson", { k = Maths.tirer(h, 1.2, 2.2), t = Maths.tirerEntier(h, 1, 6) })
				elseif u < 0.56 then
					k:modele(nil, CFrame.new(p) * CFrame.Angles(0, u * 40, 0), if u < 0.49 then "rocher" else "rocher_b", { k = Maths.tirer(h, 1.2, 3.4) })
				elseif u < 0.6 and q == "champs" then
					k:modele(nil, CFrame.new(p) * CFrame.Angles(0, u * 90, 0), "foin")
				elseif u < 0.62 then
					k:noter("mouton", x, z)
				elseif u < 0.64 then
					k:noter("cheval", x, z, u * 90)
				elseif u < 0.67 then
					k:noter("oiseau", x, H(x, z), z)
				end
			end
		end
	end
	-- Des allées de peupliers le long des routes : on passe de l'un à l'autre au câble
	for _, q in ROUTES do
		local dx, dz = q[3] - q[1], q[4] - q[2]
		local l = math.sqrt(dx * dx + dz * dz)
		for i = 1, math.floor(l / 46) do
			local t = i * 46 / l
			local s = if i % 2 == 0 then 1 else -1
			local x, z = q[1] + dx * t - dz / l * 20 * s, q[2] + dz * t + dx / l * 20 * s
			if x * x + z * z > 200 * 200 and math.abs(z - riviere(x)) > 40 then
				Cite.arbre(k, V(x, H(x, z) - 0.5, z), "peuplier", Maths.tirer(h, 1.5, 2.1))
			end
		end
	end
	-- La forêt noire
	do
		local pris: { { number } } = {}
		for _ = 1, 700 do
			local x, z = NOIRE.x + Maths.tirer(h, -NOIRE.r, NOIRE.r), NOIRE.z + Maths.tirer(h, -NOIRE.r, NOIRE.r)
			local ok = loin(NOIRE, x, z) < NOIRE.r and chemin(x, z) > 30
			for _, p in pris do
				if (p[1] - x) ^ 2 + (p[2] - z) ^ 2 < 92 * 92 then
					ok = false
				end
			end
			if ok then
				table.insert(pris, { x, z })
				Cite.arbre(k, V(x, H(x, z) - 2, z), "geant", Maths.tirer(h, 1, 1.5))
			end
		end
		for i = 1, 90 do
			local a, d = i * 2.399, math.sqrt(i / 90) * NOIRE.r
			local x, z = NOIRE.x + math.cos(a) * d, NOIRE.z + math.sin(a) * d
			if chemin(x, z) > 10 then
				k:modele(nil, CFrame.new(x, H(x, z) - 0.4, z) * CFrame.Angles(0, a, 0), ({ "souche", "rocher", "buisson", "sapin", "mort", "buisson" })[1 + i % 6], { k = Maths.tirer(h, 1, 1.9), t = if i % 6 == 3 then 11 else 6 })
			end
		end
	end
	-- Le bourg : maisons, église, taverne et marché
	Cite.village(k, H, BOURG.x, BOURG.z, { n = 22, rayon = 176, modeles = { "grand_pignon", "longue", "boutique", "encorbellement", "deux_pignons", "tourelle", "etroite", "atelier" }, palettes = { 1, 2, 3, 4, 5, 6 }, marche = 5, centre = "fontaine", evite = function(x: number, z: number): boolean
		return chemin(x, z) < 24
	end })
	Cite.eglise(k, H, CFrame.new(BOURG.x + 40, 0, BOURG.z - 268) * CFrame.Angles(0, math.pi, 0), 0.8)
	k:modele(nil, CFrame.new(BOURG.x - 40, H(BOURG.x - 40, BOURG.z - 44), BOURG.z - 44) * CFrame.Angles(0, math.pi, 0), "taverne", { t = 4, persistant = true })
	k:moulin(nil, CFrame.new(BOURG.x + 250, H(BOURG.x + 250, BOURG.z + 120), BOURG.z + 120) * CFrame.Angles(0, 1.2, 0), 92, 52)
	-- L'abbaye et son cloître
	do
		Cite.eglise(k, H, CFrame.new(ABBAYE.x, 0, ABBAYE.z + 30) * CFrame.Angles(0, 0, 0), 1)
		local g = k:dossier("Cloitre", nil, true)
		local y = H(ABBAYE.x + 78, ABBAYE.z)
		local base = CFrame.new(ABBAYE.x + 84, y, ABBAYE.z + 10)
		local c, t = rgb(206, 194, 170), rgb(150, 74, 54)
		Cite.aile(k, g, base * CFrame.new(0, 0, 50), 104, 22, 24, c, t, M.ClayRoofTiles)
		Cite.aile(k, g, base * CFrame.new(52, 0, -4) * CFrame.Angles(0, math.pi / 2, 0), 86, 22, 24, c, t, M.ClayRoofTiles)
		for i = 0, 6 do
			k:cyl(g, base * CFrame.new(-44 + i * 13, 7, 34), 2.2, 14, M.Limestone, P[2])
			k:cyl(g, base * CFrame.new(36, 7, -40 + i * 12), 2.2, 14, M.Limestone, P[2])
		end
		k:modele(nil, base * CFrame.new(-4, 0, -6), "puits", { t = 19 })
		Cite.arbre(k, (base * CFrame.new(-24, 0, -26)).Position, "chene", 1.4)
		k:noter("causerie", ABBAYE.x + 74, ABBAYE.z - 8)
	end
	-- Les vignes : des rangs de piquets et de buissons bas
	for i = -7, 7 do
		for j = -4, 4 do
			local x, z = VIGNES.x + i * 24 * 0.8 - j * 36 * 0.6, VIGNES.z + i * 24 * 0.6 + j * 36 * 0.8
			if loin(VIGNES, x, z) < VIGNES.r - 10 and chemin(x, z) > 12 then
				k:modele(nil, CFrame.new(x, H(x, z) - 0.2, z) * CFrame.Angles(0, 0.93, 0), if (i + j) % 3 == 0 then "cloture" else "buisson", { k = if (i + j) % 3 == 0 then 1 else 1.1, t = 3 })
			end
		end
	end
	-- Le champ de bataille : ruines, brasiers, canons renversés, arbres morts
	for i = 1, 96 do
		local a, d = i * 2.399, math.sqrt(i / 96) * (BATAILLE.r - 16)
		local x, z = BATAILLE.x + math.cos(a) * d, BATAILLE.z + math.sin(a) * d
		if chemin(x, z) > 14 then
			local cf = CFrame.new(x, H(x, z) - 0.4, z) * CFrame.Angles(0, a, 0)
			local u = i % 12
			if u == 0 or u == 6 then
				k:modele(nil, cf, ({ "ruine_a", "ruine_b", "ruine_c" })[1 + (i // 6) % 3], { t = 7 + i % 4 })
			elseif u == 1 or u == 7 then
				Cite.arbre(k, cf.Position, "mort", Maths.tirer(h, 1.4, 2.8))
			elseif u == 2 then
				k:modele(nil, cf * CFrame.new(0, 1, 0) * CFrame.Angles(0.3, 0, 0.7), "canon")
			elseif u == 3 then
				k:bloc(nil, cf * CFrame.new(0, 1, 0), V(3, 0.6, 3), M.Slate, rgb(40, 36, 36), { coll = false, ombre = false, tag = "Fumee", nom = "Brasier" })
			elseif u < 10 then
				k:bloc(nil, cf * CFrame.new(0, 2, 0) * CFrame.Angles(i, i * 2, 0), V(Maths.tirer(h, 7, 15), Maths.tirer(h, 5, 10), Maths.tirer(h, 6, 11)), M.Limestone, P[1 + i % 3], { nom = "Bloc" })
			else
				k:barre(nil, (cf * CFrame.new(-7, 0, 0)).Position, (cf * CFrame.new(6, Maths.tirer(h, 6, 14), 0)).Position, 1.6, M.Wood, rgb(66, 52, 44))
			end
		end
	end
	for i, q in { { -700, -40, 96 }, { -850, 130, 84 }, { -640, 190, 74 } } do -- trois tours de siège brisées : les accroches du champ de bataille
		k:tour(nil, CFrame.new(q[1], H(q[1], q[2]), q[2]), 26, q[3], P[1 + i % 3], nil, true)
	end
	-- Le camp de l'armée
	do
		local x0, z0 = CAMP.x, CAMP.z
		for i = 0, 9 do
			local a = i / 10 * math.pi * 2
			local d = if i % 2 == 0 then 84 else 50
			local x, z = x0 + math.cos(a) * d, z0 + math.sin(a) * d
			local cf = CFrame.lookAt(V(x, H(x, z), z), V(x0, H(x, z), z0))
			local m = k:dossier("Tente", nil)
			for _, s in { -1, 1 } do
				k:bloc(m, cf * CFrame.new(s * 4.6, 6, 0) * CFrame.Angles(0, 0, s * 0.62), V(0.5, 15, 20), M.Fabric, if i % 3 == 0 then rgb(150, 52, 46) else rgb(198, 184, 152), { nom = "Toile" })
			end
			k:barre(m, (cf * CFrame.new(0, 11.9, -11)).Position, (cf * CFrame.new(0, 11.9, 11)).Position, 0.8, M.Wood, Kit.BOIS)
			k:modele(nil, cf * CFrame.new(10, 0, -9), ({ "caisse", "tonneau", "sacs", "canon", "wagonnet" })[1 + i % 5])
		end
		k:bloc(nil, CFrame.new(x0, H(x0, z0) + 1.6, z0), V(1.8, 1.8, 1.8), M.Neon, rgb(255, 150, 60), { coll = false, ombre = false, tag = "Torche", nom = "FeuDeCamp" })
		for _, s in { -1, 1 } do
			k:drapeau(nil, V(x0 + s * 20, H(x0 + s * 20, z0 - 90), z0 - 90), 48, 16, 10, rgb(150, 34, 36))
		end
		k:tour(nil, CFrame.new(x0 + 104, H(x0 + 104, z0 + 40), z0 + 40), 22, 62, rgb(150, 116, 80), Kit.TUILES[1], true)
		k:caisse(nil, V(x0 + 16, H(x0 + 16, z0 + 12), z0 + 12))
		k:noter("causerie", x0 + 10, z0 - 10, x0 - 14, z0 + 8)
		k:noter("cheval", x0 - 40, z0 + 80, 1, x0 - 32, z0 + 84, 1.2, x0 - 24, z0 + 88, 1.1)
		k:noter("garde", x0 - 80, H(x0 - 80, z0 - 96), z0 - 96, x0 + 80, H(x0 + 80, z0 - 96), z0 - 96)
	end
	for _, q in ROUTES do
		local dx, dz = q[3] - q[1], q[4] - q[2]
		for i = 0, 4 do
			k:noter("rue", q[1] + dx * i / 5, q[2] + dz * i / 5, q[1] + dx * (i + 1) / 5, q[2] + dz * (i + 1) / 5)
		end
	end
	-- Torches
	local feux: { { number } } = {}
	for i = 0, 17 do
		local a = i / 18 * math.pi * 2
		local r = if i % 2 == 0 then 118 else 176
		table.insert(feux, { math.cos(a) * r, math.sin(a) * r })
	end
	for _, q in ROUTES do
		local dx, dz = q[3] - q[1], q[4] - q[2]
		local l = math.sqrt(dx * dx + dz * dz)
		for i = 1, math.floor(l / 74) do
			table.insert(feux, { q[1] + dx * i * 74 / l + dz / l * 13, q[2] + dz * i * 74 / l - dx / l * 13 })
		end
	end
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		table.insert(feux, { BOURG.x + math.cos(a) * 74, BOURG.z + math.sin(a) * 74 })
		table.insert(feux, { CAMP.x + math.cos(a) * 66, CAMP.z + math.sin(a) * 66 })
	end
	for _, f in feux do
		local x, z = f[1], f[2]
		if math.abs(z - riviere(x)) > 40 then
			k:cyl(nil, CFrame.new(x, H(x, z) + 6, z), 1.2, 14, M.Wood, Kit.BOIS)
			k:bloc(nil, CFrame.new(x, H(x, z) + 14, z), V(2.4, 2.4, 2.4), M.Neon, rgb(255, 160, 72), { coll = false, ombre = false, tag = "Torche" })
		end
	end
	k:caisse(nil, V(-14, 238, 12))
	for _, q in { { -120, 60 }, { 120, -60 }, { 300, 120 }, { -340, -170 }, { BOURG.x, BOURG.z + 34 }, { ABBAYE.x - 40, ABBAYE.z - 60 }, { BATAILLE.x + 20, BATAILLE.z - 30 }, { -640, -560 }, { 300, -620 }, { 680, -420 }, { 0, 520 }, { -300, -470 } } do
		k:caisse(nil, V(q[1], H(q[1], q[2]), q[2]))
	end
	for i = 0, 7 do -- des soldats font la ronde au pied de la ruine
		local a, b = i / 8 * math.pi * 2, (i + 1) / 8 * math.pi * 2
		local xa, za, xb, zb = math.cos(a) * 122, math.sin(a) * 122, math.cos(b) * 122, math.sin(b) * 122
		k:noter("garde", xa, H(xa, za), za, xb, H(xb, zb), zb)
	end
	Alentours.construire(k, Map)
	return k:ranger()
end

return Map
