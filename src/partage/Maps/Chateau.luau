--!strict
-- MAP 5, le château en ruine : une grande tour brisée sur sa butte, une enceinte à moitié tombée,
-- un hameau et son moulin près de la rivière. Au couchant en rang C, de nuit avec lune et torches en B et A.
local Maths = require(script.Parent.Parent.Commun.Maths)
local V = Vector3.new
local rgb = Color3.fromRGB
local M = Enum.Material


local Map = {
	id = "chateau", taille = 1500, graine = 43, rayonJeu = 620,
	depart = CFrame.new(-16, 152.4, 316),
	departRaid = CFrame.new(-16, 152.4, 316),
	apparitions = { V(-300, 0, -120), V(300, 0, -90), V(0, 0, -330), V(0, 0, 330), V(-250, 0, 280), V(260, 0, 300), V(-180, 0, -380) },
	arrivees = { V(-500, 0, -100), V(500, 0, -100), V(-120, 0, -500), V(120, 0, 500), V(-400, 0, 360), V(400, 0, -380) },
	objectif = V(0, 0, 96), porte = V(0, 0, 138),
	boss = V(0, 0, -300),
	reperes = { "Grande tour", "Porte en ruine", "Moulin" },
	ambiance = { heure = 17.7, latitude = 24, densite = 0.3, decalage = 0.25, brume = rgb(240, 200, 158), ciel = rgb(150, 116, 118), brillance = 2.8, teinte = rgb(255, 240, 216), contraste = 0.1, saturation = 0.16, voile = 1.8, exposition = 0.05 },
	nuit = { heure = 0.4, latitude = 24, densite = 0.36, decalage = 0.1, brume = rgb(96, 112, 156), ciel = rgb(52, 58, 88), brillance = 2, teinte = rgb(214, 226, 255), contraste = 0.14, saturation = -0.04, voile = 0.8, exposition = 0.35 },
	eau = {} :: { any },
	terrain = true,
}

local function riviere(x: number): number
	return -210 + math.sin(x / 170) * 60 - x * 0.12
end

function Map.hauteur(x: number, z: number): number
	local y = Maths.onde(x, z, 150, 2) * 20 + Maths.onde(x, z, 62, 6) * 5
	local r = math.sqrt(x * x + z * z)
	y = y * Maths.doux((r - 90) / 130) + 26 * (1 - Maths.doux((r - 105) / 190)) -- butte de la tour
	local d = math.abs(z - riviere(x))
	if d < 52 then
		local lit = -16
		y = lit + (y - lit) * Maths.doux(math.max(0, d - 12) / 40)
	end
	if r > 540 then
		y += (r - 540) * 0.4
	end
	return y
end

function Map.matiere(x: number, z: number, pente: number): Enum.Material
	local d = math.abs(z - riviere(x))
	if d < 20 then
		return M.Pebble
	elseif d < 28 then
		return M.Sand
	elseif pente > 0.7 then
		return M.Rock
	elseif math.abs(math.sin(math.atan2(z, x) * 1.5 + math.sqrt(x * x + z * z) / 190)) < 0.045 then
		return M.Ground -- chemins de terre
	end
	return M.Grass
end

for x = -740, 720, 20 do
	table.insert(Map.eau, { cf = CFrame.new(x + 10, -14, riviere(x + 10)), t = V(26, 9, 66) })
end

function Map.construire(Kit: any): Model
	local k = Kit.nouveau("Chateau", Map.graine)
	local h = k.h
	local P = Kit.PIERRES
	local H = Map.hauteur
	local lierre = rgb(104, 122, 58)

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
		for n = 1, 9 do
			local a = Maths.tirer(h, 0.4, 4.6)
			local y = sol + Maths.tirer(h, 14, 120)
			k:boule(t, CFrame.new(math.cos(a) * 38, y, math.sin(a) * 38) * CFrame.Angles(0, -a, 0), V(4, Maths.tirer(h, 22, 48), 13), M.LeafyGrass, lierre, { coll = false, req = false })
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
		k:boule(g, CFrame.new(x + 12, y + ht * 0.4, z) , V(4, ht * 0.6, 14), M.LeafyGrass, lierre, { coll = false, req = false })
		for n = 1, 4 do
			local bx, bz = x + Maths.tirer(h, -30, 30), z + Maths.tirer(h, -30, 30)
			k:bloc(g, CFrame.new(bx, H(bx, bz) + 2, bz) * CFrame.Angles(n, n * 2, 0.3), V(9, 7, 8), M.Limestone, P[3])
		end
	end
	for i = 1, 30 do
		local a, d = i * 2.399, 190 + (i * 37) % 390
		local x, z = math.cos(a) * d, math.sin(a) * d
		if math.abs(z - riviere(x)) > 50 then
			local y, ht = H(x, z), Maths.tirer(h, 70, 104)
			local g = k:dossier("GrandPin", nil)
			k:cyl(g, CFrame.new(x, y + ht * 0.42, z), 7.4, ht * 0.9, M.Wood, rgb(116, 84, 60), { tag = "Obstacle" })
			for n = 1, 4 do
				local b = n * 1.7 + i
				k:boule(g, CFrame.new(x + math.cos(b) * 13, y + ht * (0.72 + n * 0.07), z + math.sin(b) * 13), V(38 - n * 3, 13, 34 - n * 3), M.LeafyGrass, rgb(84, 104, 52), { coll = false, req = true })
			end
		end
	end
	k:moulin(nil, CFrame.new(-330, H(-330, -30), -30) * CFrame.Angles(0, 0.7, 0), 66, 34)

	-- Hameau au bord de l'eau
	for i, q in { { -250, -90, 0.3 }, { -286, -40, 1.1 }, { -212, -52, -0.4 }, { -252, 0, 2.6 }, { 214, 208, 0.6 }, { 256, 236, -0.8 }, { 214, 262, 2.2 }, { -330, -96, 0.9 } } do
		k:maison(nil, CFrame.new(q[1], H(q[1], q[2]) - 0.5, q[2]) * CFrame.Angles(0, q[3], 0), 24 + i % 3 * 3, 21, 1 + i % 2)
	end
	-- Ponts de pierre
	for _, x in { -180, 60, 300 } do
		local z = riviere(x)
		local y = math.max(H(x, z - 52), H(x, z + 52)) + 3
		k:pont(nil, V(x, y, z - 56), V(x, y, z + 56), 18, 5, rgb(176, 160, 132))
	end
	-- Cyprès, bosquets, rochers, clôtures
	for _ = 1, 74 do
		local x, z = Maths.tirer(h, -540, 540), Maths.tirer(h, -540, 540)
		local r = math.sqrt(x * x + z * z)
		if r > 160 and r < 560 and math.abs(z - riviere(x)) > 46 then
			local y = H(x, z)
			local u = Maths.tirer(h)
			if u < 0.42 then
				k:arbre(nil, V(x, y, z), Maths.tirer(h, 22, 38), rgb(116, 124, 56))
			elseif u < 0.7 then
				local ht = Maths.tirer(h, 34, 58)
				k:cyl(nil, CFrame.new(x, y + 5, z), 3, 16, M.Wood, rgb(98, 74, 52))
				k:boule(nil, CFrame.new(x, y + ht * 0.55, z), V(13, ht, 13), M.LeafyGrass, rgb(74, 96, 50), { coll = false, req = true })
			else
				k:bloc(nil, CFrame.new(x, y + 2, z) * CFrame.Angles(Maths.tirer(h, 0, 3), Maths.tirer(h, 0, 3), 0), V(Maths.tirer(h, 10, 26), Maths.tirer(h, 8, 18), Maths.tirer(h, 10, 22)), M.Rock, rgb(158, 144, 130))
			end
		end
	end
	-- Torches, allumées la nuit
	for i = 0, 17 do
		local a = i / 18 * math.pi * 2
		local r = if i % 2 == 0 then 118 else 176
		local x, z = math.cos(a) * r, math.sin(a) * r
		if math.abs(z - riviere(x)) > 40 then
			k:cyl(nil, CFrame.new(x, H(x, z) + 6, z), 1.2, 14, M.Wood, Kit.BOIS)
			k:bloc(nil, CFrame.new(x, H(x, z) + 14, z), V(2.4, 2.4, 2.4), M.Neon, rgb(255, 160, 72), { coll = false, ombre = false, tag = "Torche" })
		end
	end
	k:caisse(nil, V(-14, 238, 12))
	for _, q in { { -120, 60 }, { 120, -60 }, { 300, 120 }, { -340, -170 } } do
		k:caisse(nil, V(q[1], H(q[1], q[2]), q[2]))
	end
	return k.racine
end

return Map
