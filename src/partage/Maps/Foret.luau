--!strict
-- MAP 2, la forêt géante : prairie fleurie, troncs immenses aux racines évasées, chemin de terre
-- qui fourche, torrent turquoise entre les rochers. On slalome de tronc en tronc.
local Maths = require(script.Parent.Parent.Commun.Maths)
local V = Vector3.new
local rgb = Color3.fromRGB
local M = Enum.Material

local Map = {
	id = "foret", taille = 1500, graine = 27, rayonJeu = 620,
	depart = CFrame.new(-150, 95.6, 416), departRaid = CFrame.new(-150, 95.6, 416),
	apparitions = { V(-300, 0, -260), V(300, 0, -300), V(0, 0, -420), V(-420, 0, 40), V(430, 0, 60), V(-150, 0, -90), V(110, 0, 90), V(-60, 0, 210) },
	arrivees = { V(-500, 0, -200), V(500, 0, -220), V(-200, 0, -520), V(180, 0, -520), V(-530, 0, 160), V(520, 0, 200) },
	objectif = V(-40, 0, 330), porte = V(-40, 0, 372),
	boss = V(-40, 0, 120),
	reperes = { "Promontoire", "Grand tronc", "Torrent" },
	ambiance = { heure = 9.4, latitude = 36, densite = 0.32, decalage = 0.12, brume = rgb(178, 208, 196), ciel = rgb(124, 150, 126), brillance = 3.2, teinte = rgb(248, 255, 240), contraste = 0.1, saturation = 0.2, voile = 1.6, exposition = 0.12, rayons = 0.24 },
	nuit = nil, eau = {} :: { any }, terrain = true,
}

local function torrent(z: number): number
	return 232 + math.sin(z / 150) * 62 + math.sin(z / 61) * 16
end
-- Le chemin arrive du sud, puis se sépare en deux autour du grand tronc.
local function chemin(x: number, z: number): number
	if z > 150 then
		return math.abs(x - (-40 + math.sin(z / 70) * 26))
	end
	local t = (150 - z) / 260
	local ecart = math.sin(math.min(t, 1) * math.pi * 0.8) * 150 + math.max(0, t - 1) * 30
	local c = -40 + math.sin(150 / 70) * 26
	return math.min(math.abs(x - (c - ecart)), math.abs(x - (c + ecart * 0.86)))
end
-- Promontoire rocheux d'où l'on part.
local function falaise(x: number, z: number): number
	local dx, dz = (x + 190) / 130, (z - 500) / 78
	return 1 - math.sqrt(dx * dx + dz * dz) + Maths.onde(x, z, 46, 3) * 0.12
end

function Map.hauteur(x: number, z: number): number
	local y = Maths.onde(x, z, 90, 3) * 6 + Maths.onde(x, z, 210, 8) * 12
	local c = chemin(x, z)
	if c < 30 then
		y = y * (0.55 + 0.45 * Maths.doux(c / 30))
	end
	local d = math.abs(x - torrent(z))
	if d < 50 then
		y -= (1 - Maths.doux(math.max(0, d - 8) / 42)) * 30
	end
	local f = falaise(x, z)
	if f > -0.05 then
		y += (92 - y) * Maths.doux((f + 0.05) / 0.16)
	end
	local r = math.sqrt(x * x + z * z)
	if r > 580 then
		y += (r - 580) * 0.4
	end
	return y
end

function Map.matiere(x: number, z: number, pente: number): Enum.Material
	local d = math.abs(x - torrent(z))
	if d < 20 then
		return M.Pebble
	elseif pente > 0.8 or (d < 38 and pente > 0.4) then
		return M.Rock
	elseif chemin(x, z) < 7.5 then
		return M.Ground
	elseif Maths.onde(x, z, 44, 5) > 0.3 then
		return M.LeafyGrass
	end
	return M.Grass
end

for z = -740, 720, 20 do
	table.insert(Map.eau, { cf = CFrame.new(torrent(z + 10), Map.hauteur(torrent(z + 10), z + 10) + 2.4, z + 10), t = V(52, 9, 28) })
end

-- Emplacement des troncs. Le plus gros est au centre de la fourche.
function Map.troncs(): { { x: number, z: number, d: number, haut: number } }
	local h = Maths.hasard(Map.graine)
	local liste = { { x = -52, z = -10, d = 66, haut = 440 } }
	for _ = 1, 5000 do
		local x, z = Maths.tirer(h, -660, 660), Maths.tirer(h, -660, 600)
		local ok = x * x + z * z < 670 * 670 and math.abs(x - torrent(z)) > 62 and chemin(x, z) > 48 and falaise(x, z) < -0.35 and not (z > 210 and math.abs(x + 40) < 190)
		for _, t in liste do
			local dx, dz = x - t.x, z - t.z
			if ok and dx * dx + dz * dz < 104 * 104 then
				ok = false
			end
		end
		if ok then
			table.insert(liste, { x = x, z = z, d = Maths.tirer(h, 34, 50), haut = Maths.tirer(h, 310, 400) })
		end
	end
	return liste
end

function Map.construire(Kit: any): Model
	local k = Kit.nouveau("Foret", Map.graine)
	local h = Maths.hasard(Map.graine + 1)
	k.h = h
	local ecorce = { rgb(176, 112, 74), rgb(160, 100, 68), rgb(188, 124, 84) }
	local mousse, feuille = rgb(112, 142, 62), { rgb(86, 130, 54), rgb(108, 148, 62), rgb(72, 112, 50) }
	local roche = rgb(146, 144, 136)
	local H = Map.hauteur

	for i, t in Map.troncs() do
		local sol = H(t.x, t.z)
		local m = k:dossier("Tronc", nil, i == 1)
		local ton = Maths.choisir(h, ecorce)
		local sombre = ton:Lerp(rgb(84, 48, 34), 0.45)
		local cf = CFrame.new(t.x, sol, t.z) * CFrame.Angles(0, Maths.tirer(h, 0, 6), 0)
		k:cyl(m, cf * CFrame.new(0, 6, 0), t.d * 1.34, 34, M.Wood, ton, { nom = "Pied", tag = "Obstacle" })
		k:cyl(m, cf * CFrame.new(0, 34, 0), t.d * 1.14, 30, M.Wood, ton, { nom = "Pied" })
		k:cyl(m, cf * CFrame.new(0, t.haut * 0.26, 0), t.d, t.haut * 0.5, M.Wood, ton, { tag = "Obstacle", nom = "Fut" })
		k:cyl(m, cf * CFrame.new(0, t.haut * 0.74, 0), t.d * 0.84, t.haut * 0.5, M.Wood, ton, { nom = "Fut" })
		local cotes = if i == 1 then 11 else 8
		for n = 0, cotes - 1 do
			local r = cf * CFrame.Angles(0, (n + Maths.tirer(h, -0.2, 0.2)) / cotes * math.pi * 2, 0)
			local ht = Maths.tirer(h, 40, 74)
			-- Racines évasées, posées sur le sol
			k:coin(m, r * CFrame.new(0, ht / 2 - 6, -t.d * 0.7), V(t.d * 0.2, ht, t.d * 0.5), M.Wood, ton)
			k:coin(m, r * CFrame.Angles(0, 0.12, 0) * CFrame.new(0, 5, -t.d * 1.06), V(t.d * 0.16, 16, t.d * 0.62), M.Wood, ton:Lerp(mousse, 0.25))
			k:bloc(m, r * CFrame.Angles(0, 0.35, 0) * CFrame.new(0, t.haut * 0.46, -t.d * 0.485) * CFrame.Angles(math.rad(1.4), 0, 0), V(t.d * 0.09, t.haut * 0.84, t.d * 0.08), M.Wood, sombre, { coll = false, req = false, ombre = false })
			if n % 3 == 0 then
				k:boule(m, r * CFrame.new(0, 3, -t.d * 1.1), V(t.d * 0.34, 11, t.d * 0.46), M.LeafyGrass, mousse, { coll = false, ombre = false, req = false })
			end
		end
		for n = 1, 3 do
			local base = cf * CFrame.new(0, t.haut * Maths.tirer(h, 0.5, 0.84), 0) * CFrame.Angles(0, n * 2.1 + i, math.rad(Maths.tirer(h, 8, 20)))
			local l = Maths.tirer(h, 34, 58)
			k:bloc(m, base * CFrame.new(l / 2 + t.d * 0.3, 0, 0), V(l, 7, 7), M.Wood, ton, { nom = "Branche" })
			k:boule(m, base * CFrame.new(l + t.d * 0.4, 6, 0), V(52, 24, 46), M.LeafyGrass, Maths.choisir(h, feuille), { coll = false, req = false })
		end
		for n = 1, 4 do
			local a = n * 1.6 + i
			k:boule(m, cf * CFrame.new(math.cos(a) * 32, t.haut + Maths.tirer(h, -20, 26), math.sin(a) * 32), V(Maths.tirer(h, 84, 122), Maths.tirer(h, 36, 54), Maths.tirer(h, 84, 116)), M.LeafyGrass, Maths.choisir(h, feuille), { coll = false, req = false })
		end
	end

	-- Buissons, rochers, touffes de fleurs blanches
	for n = 1, 330 do
		local x, z = Maths.tirer(h, -620, 620), Maths.tirer(h, -620, 640)
		local c, d = chemin(x, z), math.abs(x - torrent(z))
		if c > 12 and d > 30 then
			local y = H(x, z)
			if n % 5 == 0 then
				local s = Maths.tirer(h, 7, 20)
				k:bloc(nil, CFrame.new(x, y + s * 0.14, z) * CFrame.Angles(Maths.tirer(h, 0, 3), Maths.tirer(h, 0, 3), 0), V(s, s * 0.7, s * 0.9), M.Rock, roche)
			elseif n % 5 < 3 then
				local s = Maths.tirer(h, 9, 18)
				for j = 1, 2 do
					k:boule(nil, CFrame.new(x + j * s * 0.4, y + s * 0.26, z + (j % 2) * s * 0.4), V(s, s * 0.74, s), M.LeafyGrass, Maths.choisir(h, feuille), { coll = false, req = false })
				end
			elseif z > 120 then
				for _ = 1, 5 do
					local fx, fz = x + Maths.tirer(h, -13, 13), z + Maths.tirer(h, -13, 13)
					k:bloc(nil, CFrame.new(fx, H(fx, fz) + 0.9, fz) * CFrame.Angles(0, fx, 0), V(Maths.tirer(h, 1.4, 3), 0.7, Maths.tirer(h, 1.4, 3)), M.Fabric, rgb(250, 250, 240), Kit.NU)
				end
			end
		end
	end
	-- Rochers du torrent, cascades
	for z = -600, 640, 17 do
		for _, s in { -1, 1 } do
			local x = torrent(z) + s * Maths.tirer(h, 26, 42)
			local t = Maths.tirer(h, 11, 25)
			k:bloc(nil, CFrame.new(x, H(x, z) + 1, z + Maths.tirer(h, -6, 6)) * CFrame.Angles(Maths.tirer(h, -0.5, 0.5), Maths.tirer(h, 0, 3), Maths.tirer(h, -0.5, 0.5)), V(t, t * 0.9, t * 0.8), M.Rock, roche:Lerp(rgb(112, 112, 106), Maths.tirer(h, 0, 0.6)))
		end
	end
	for _, z in { -330, -60, 200 } do
		local x = torrent(z)
		k:bloc(nil, CFrame.new(x, H(x, z) + 6, z), V(46, 9, 2), M.Glass, rgb(210, 240, 240), { coll = false, a = 0.4, tag = "Cascade" })
		for i = -2, 2 do
			k:bloc(nil, CFrame.new(x + i * 11, H(x, z) + 3, z - 4) * CFrame.Angles(0.2, i, 0.1), V(12, 12, 9), M.Rock, roche)
		end
	end
	-- Petits ponts de bois
	for _, z in { 320, -150 } do
		local x = torrent(z)
		local y = math.max(H(x - 52, z), H(x + 52, z)) + 2
		local m = k:dossier("PontBois", nil)
		for i = 0, 12 do
			k:bloc(m, CFrame.new(x - 54 + i * 9, y + math.sin(i / 12 * math.pi) * 5, z) * CFrame.Angles(0, 0, math.cos(i / 12 * math.pi) * 0.14), V(8.4, 1.2, 15), M.WoodPlanks, rgb(150, 112, 74))
			for _, s in { -1, 1 } do
				if i % 2 == 0 then
					k:bloc(m, CFrame.new(x - 54 + i * 9, y + 4 + math.sin(i / 12 * math.pi) * 5, z + s * 7), V(1, 7, 1), M.Wood, Kit.BOIS)
				end
			end
		end
		for _, s in { -1, 1 } do
			k:bloc(m, CFrame.new(x, y + 11, z + s * 7), V(108, 1, 0.8), M.Wood, Kit.BOIS)
		end
	end
	-- Tronc couché en travers du torrent
	do
		local z = 96
		local x = torrent(z)
		local m = k:dossier("TroncCouche", nil)
		k:cyl(m, CFrame.new(x + 4, 27, z) * CFrame.Angles(0.1, 0.3, math.rad(84)), 24, 210, M.Wood, ecorce[1], { tag = "Obstacle" })
		for i = 0, 5 do
			k:boule(m, CFrame.new(x - 70 + i * 28, 38, z + 14 - i * 6), V(34, 7, 20), M.LeafyGrass, mousse, { coll = false, req = false })
		end
	end
	-- Chariot bâché au bord du chemin
	do
		local x, z = 78, -190
		local cf = CFrame.new(x, H(x, z), z) * CFrame.Angles(0, 0.7, 0)
		local m = k:dossier("Chariot", nil)
		k:bloc(m, cf * CFrame.new(0, 5, 0), V(9, 3, 18), M.WoodPlanks, rgb(136, 98, 64), { tag = "Obstacle" })
		for i = -2, 2 do
			k:cyl(m, cf * CFrame.new(0, 9, i * 3.6) * CFrame.Angles(math.pi / 2, 0, 0), 9.4, 3.6, M.Fabric, rgb(226, 216, 192))
		end
		for _, s in { { -1, -6 }, { 1, -6 }, { -1, 6 }, { 1, 6 } } do
			k:cyl(m, cf * CFrame.new(s[1] * 5.2, 3, s[2]) * CFrame.Angles(0, 0, math.pi / 2), 6, 0.9, M.Wood, Kit.BOIS)
		end
	end
	-- Poste de départ sur le promontoire, barricade à défendre au sud
	do
		local m = k:dossier("Promontoire", nil, true)
		k:bloc(m, CFrame.new(-150, 93.4, 452), V(44, 3, 36), M.WoodPlanks, rgb(150, 112, 74))
		k:bloc(m, CFrame.new(-150, 94.4, 424), V(18, 1.4, 26), M.WoodPlanks, rgb(160, 120, 80))
		for _, s in { -1, 1 } do
			k:banniere(m, CFrame.new(-150 + s * 24, 128, 452), 12, 34)
			k:bloc(m, CFrame.new(-150 + s * 24, 112, 452.6), V(1.6, 40, 1.6), M.Wood, Kit.BOIS)
		end
		local g = k:dossier("Barricade", nil, true)
		for i = -7, 7 do
			local x = -40 + i * 9
			k:cyl(g, CFrame.new(x, H(x, 372) + 16, 372 + (i % 2) * 2), 8, 44, M.Wood, rgb(142, 104, 70), { tag = "Obstacle", nom = "Pieu" })
		end
		k:bloc(g, CFrame.new(-40, H(-40, 372) + 20, 367), V(140, 5, 4), M.Wood, Kit.BOIS)
		k:bloc(g, CFrame.new(-40, H(-40, 372) + 8, 367), V(140, 5, 4), M.Wood, Kit.BOIS)
	end
	k:caisse(nil, V(-138, 95, 460))
	for _, q in { { -40, 340 }, { -150, 60 }, { 60, -120 }, { -300, -140 }, { 330, 60 }, { 40, -380 }, { -400, 200 } } do
		k:caisse(nil, V(q[1], H(q[1], q[2]), q[2]))
	end
	return k.racine
end

return Map
