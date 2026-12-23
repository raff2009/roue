--!strict
-- Les cités fortifiées : une enceinte en U très haute, une grande porte au sud, un mur droit au nord,
-- un canal au milieu et des rangées de maisons qui suivent la courbe du mur.
-- Rempart, Quartiers et VilleHaute appellent ce fichier avec leurs propres réglages.
local Maths = require(script.Parent.Parent.Commun.Maths)
local V = Vector3.new
local rgb = Color3.fromRGB
local M = Enum.Material
local pi = math.pi

local Cite = {}

function Cite.creer(q: any): any
	local R: number = q.rayon -- rayon de l'enceinte
	local FOND = 330 -- le mur droit est à z = -FOND
	local HAUT = 180 -- hauteur du mur
	local EP = 30 -- épaisseur du mur
	local canal: number? = q.canal -- demi-largeur du canal, ou nil
	local bassin: number = q.bassin or 0 -- demi-largeur du port
	local EAU = -5

	local Map = {
		id = q.id, taille = 1700, graine = q.graine,
		depart = CFrame.new(0, HAUT + 8, R - 50),
		departRaid = CFrame.new(0, HAUT + 8, R - 50),
		apparitions = q.apparitions, arrivees = q.arrivees,
		objectif = V(0, 0, R - 40), porte = V(0, 0, R),
		boss = q.boss, reperes = q.reperes, ambiance = q.ambiance, nuit = nil,
		eau = {} :: { any }, terrain = true, rayonJeu = R + 60,
	}

	-- Distance au mur, comptée vers l'intérieur : positive dans la ville.
	local function dedans(x: number, z: number): number
		local cote = if z > 0 then R - math.sqrt(x * x + z * z) else R - math.abs(x)
		return math.min(cote, z + FOND)
	end
	local function dansCanal(x: number, z: number): number
		if not canal then
			return 99
		end
		local large = if z > 96 and z < 300 then bassin else canal
		local d = math.abs(x) - (large :: number)
		if z > 300 then
			d = math.max(d, z - 300)
		end
		if z < -FOND - 200 then
			d = math.abs(x - math.sin((z + FOND + 200) / 90) * 60) - (canal :: number)
		end
		return d
	end

	function Map.hauteur(x: number, z: number): number
		local d = dedans(x, z)
		if dansCanal(x, z) < 0 then
			return -18
		end
		if d > -20 then
			return 0
		end
		local loin = -d - 20
		local y = Maths.onde(x, z, 150, 4) * 12 * Maths.doux(loin / 160)
		local r = math.sqrt(x * x + z * z)
		if r > 660 then
			y += (r - 660) * 0.28 * (0.6 + 0.7 * math.abs(Maths.onde(x, z, 210, 9)))
		end
		if math.abs(x) < 26 and z > 0 then
			y *= Maths.doux(math.abs(x) / 26)
		end
		return y
	end

	local CHAMPS = { M.Grass, M.LeafyGrass, M.Ground, M.Grass, M.Sand, M.LeafyGrass, M.Grass }
	function Map.matiere(x: number, z: number, pente: number): Enum.Material
		if dedans(x, z) > -18 then
			return if dansCanal(x, z) < 0 then M.Pebble elseif q.pave then q.pave else M.Cobblestone
		end
		if z > 0 and math.abs(x + math.sin(z / 60) * 8) < 11 then
			return M.Ground
		end
		if pente > 0.7 then
			return M.Rock
		end
		local r = math.sqrt(x * x + z * z)
		if r < 760 then -- champs en damier de travers
			local u, w = x * 0.94 + z * 0.34, z * 0.94 - x * 0.34
			local i, j = math.floor(u / 74), math.floor(w / 96)
			if (u % 74) < 5 or (w % 96) < 5 then
				return M.LeafyGrass
			end
			return CHAMPS[(i * 7 + j * 13) % #CHAMPS + 1]
		end
		return M.LeafyGrass
	end

	if canal then
		table.insert(Map.eau, { cf = CFrame.new(0, EAU - 6, -FOND / 2 + 48), t = V(canal * 2, 12, FOND + 96) })
		table.insert(Map.eau, { cf = CFrame.new(0, EAU - 6, 198), t = V(bassin * 2, 12, 204) })
	end

	-- Le tracé en U : s avance le long de la rangée de rayon r. Renvoie la position et la normale vers le mur.
	local function longueurU(r: number): number
		return 2 * (FOND - 26) + pi * r
	end
	local function pointU(r: number, s: number): (Vector3, Vector3)
		local L = FOND - 26
		if s < L then
			return V(-r, 0, -L + s), V(-1, 0, 0)
		elseif s < L + pi * r then
			local a = (s - L) / r
			local n = V(-math.cos(a), 0, math.sin(a))
			return n * r, n
		end
		return V(r, 0, -(s - L - pi * r)), V(1, 0, 0)
	end

	-- Zones sans maison : places, caserne, église, port, rues qui traversent.
	local zones: { { number } } = table.clone(q.zones)
	table.insert(zones, { -64, 64, 300, R }) -- place de la porte
	if canal then
		table.insert(zones, { -(canal + 26), canal + 26, -FOND, 96 })
		table.insert(zones, { -(bassin + 26), bassin + 26, 90, 320 })
	end
	local function libre(x: number, z: number, l: number, r: number): boolean
		for _, b in zones do
			if x > b[1] - 13 and x < b[2] + 13 and z > b[3] - 13 and z < b[4] + 13 then
				return false
			end
		end
		if z > 0 then
			local a = math.atan2(z, -x)
			for _, ra in q.rayons do
				if math.abs(Maths.ecartAngle(a, math.rad(ra))) * r < q.rue * 0.42 + l / 2 then
					return false
				end
			end
		else
			for _, zr in q.traverses do
				if math.abs(z - zr) < q.rue * 0.42 + l / 2 then
					return false
				end
			end
		end
		return true
	end

	function Map.construire(Kit: any): Model
		local k = Kit.nouveau(q.nomModele, q.graine)
		local h = k.h
		local P = Kit.PIERRES
		local NU = Kit.NU
		local mur, murClair = q.mur or rgb(190, 176, 150), rgb(206, 194, 170)

		-- 1. L'enceinte
		local e = k:dossier("Enceinte", nil, true)
		local function pan(a: Vector3, b: Vector3, contrefort: boolean)
			local milieu, dir = (a + b) / 2, (b - a)
			local base = CFrame.lookAt(milieu, b)
			local l = dir.Magnitude
			k:bloc(e, base * CFrame.new(0, HAUT / 2 - 10, 0), V(EP, HAUT + 20, l + 3), M.Limestone, mur, { nom = "Mur", tag = "Obstacle" })
			k:bloc(e, base * CFrame.new(0, HAUT + 0.6, 0), V(EP + 6, 3.4, l + 4), M.Limestone, murClair, { nom = "Chemin" })
			for _, s in { -1, 1 } do
				k:bloc(e, base * CFrame.new(s * (EP / 2 + 2), HAUT + 4, 0), V(1.8, 4, l + 3), M.Limestone, murClair, { nom = "Parapet" })
				k:bloc(e, base * CFrame.new(s * 2.6, HAUT + 2.6, 0), V(0.5, 0.5, l + 1), M.Metal, rgb(108, 98, 90), NU)
			end
			for i = -1, 1 do
				k:bloc(e, base * CFrame.new(0, HAUT + 2.4, i * l / 3), V(8, 0.4, 1.6), M.Wood, rgb(94, 72, 54), NU)
			end
			if contrefort then
				for _, s in { -1, 1 } do
					k:bloc(e, CFrame.lookAt(a, b) * CFrame.new(s * (EP / 2 + 3), HAUT / 2 - 12, 0) * CFrame.Angles(0, 0, s * 0.03), V(12, HAUT + 14, 15), M.Limestone, murClair, { nom = "Contrefort" })
				end
			end
		end
		local pas = 14
		local debut = math.asin(46 / R) -- la porte occupe le bas de l'arc
		for i = 0, pas - 1 do
			for _, c in { -1, 1 } do
				local a0, a1 = debut + (pi / 2 - debut) * i / pas, debut + (pi / 2 - debut) * (i + 1) / pas
				pan(V(c * math.sin(a0) * R, 0, math.cos(a0) * R), V(c * math.sin(a1) * R, 0, math.cos(a1) * R), i > 0 and i % 2 == 0)
			end
		end
		for i = 0, 5 do
			for _, c in { -1, 1 } do
				pan(V(c * R, 0, -FOND * i / 6), V(c * R, 0, -FOND * (i + 1) / 6), i % 2 == 0)
			end
		end
		local ouvert = if canal then canal + 8 else 0
		for i = 0, 11 do
			for _, c in { -1, 1 } do
				local x0, x1 = ouvert + (800 - ouvert) * i / 12, ouvert + (800 - ouvert) * (i + 1) / 12
				pan(V(c * x0, 0, -FOND), V(c * x1, 0, -FOND), i % 2 == 0 and i > 0)
			end
		end
		-- Guérites à toit rouge et canons sur le chemin de ronde
		for i, s in { -1.2, -0.75, 0.75, 1.2 } do
			local n = V(math.sin(s), 0, math.cos(s))
			local g = k:dossier("Guerite", e)
			local cf = CFrame.lookAt(n * R, V(0, 0, 0)) + V(0, HAUT, 0)
			k:bloc(g, cf * CFrame.new(0, 9, 8), V(20, 16, 14), M.Limestone, murClair)
			for _, a in { 0, 180 } do
				k:coin(g, cf * CFrame.new(0, 21, 8) * CFrame.Angles(0, math.rad(a), 0) * CFrame.new(0, 0, -4.6), V(24, 8, 9.2), M.ClayRoofTiles, Kit.TUILES[1 + i % 3])
			end
		end
		for _, s in { -1.45, -1, -0.5, -0.28, 0.28, 0.5, 1, 1.45 } do
			local n = V(math.sin(s), 0, math.cos(s))
			local g = k:dossier("Canon", e)
			local cf = CFrame.lookAt(n * (R + 7), n * (R + 60)) + V(0, HAUT + 2, 0)
			k:bloc(g, cf * CFrame.new(0, 1.6, 1), V(5, 2, 7), M.Wood, rgb(92, 68, 50))
			k:cyl(g, cf * CFrame.new(0, 3.6, -1.6) * CFrame.Angles(math.rad(82), 0, 0), 2.6, 11, M.Metal, rgb(58, 58, 62))
			for _, c in { -1, 1 } do
				k:cyl(g, cf * CFrame.new(c * 2.9, 1.6, 1.8) * CFrame.Angles(0, 0, math.rad(90)), 4, 0.8, M.Wood, rgb(78, 58, 44))
			end
		end

		-- 2. La grande porte du sud
		do
			local g = k:dossier("Porte", nil, true)
			local lp, hp = 60, 112
			for _, c in { -1, 1 } do
				k:bloc(g, CFrame.new(c * 48, HAUT / 2 + 1, R), V(32, HAUT + 26, EP + 22), M.Limestone, murClair, { nom = "Tour", tag = "Obstacle" })
				k:bloc(g, CFrame.new(c * 48, HAUT + 15, R), V(37, 4, EP + 27), M.Limestone, P[3])
				for _, a in { 0, 180 } do
					k:coin(g, CFrame.new(c * 48, HAUT + 22, R) * CFrame.Angles(0, math.rad(a), 0) * CFrame.new(0, 0, -15), V(38, 10, 30), M.ClayRoofTiles, Kit.TUILES[2])
				end
				k:bloc(g, CFrame.new(c * 48, 12, R + 42), V(34, 24, 28), M.Limestone, P[1], { tag = "Obstacle", nom = "Poste" })
				for _, a in { 0, 180 } do
					k:coin(g, CFrame.new(c * 48, 28, R + 42) * CFrame.Angles(0, math.rad(a), 0) * CFrame.new(0, 0, -8), V(38, 8, 16), M.ClayRoofTiles, Kit.TUILES[1])
				end
				k:banniere(g, CFrame.new(c * 48, HAUT - 10, R - EP / 2 - 11.4), 18, 62)
			end
			k:bloc(g, CFrame.new(0, (HAUT + hp + 26) / 2, R), V(lp + 6, HAUT - hp - 26, EP + 4), M.Limestone, mur, { nom = "Linteau", tag = "Obstacle" })
			k:bloc(g, CFrame.new(0, HAUT + 0.6, R), V(lp + 6, 3.4, EP + 8), M.Limestone, murClair)
			for _, c in { -1, 1 } do
				k:bloc(g, CFrame.new(0, HAUT + 4, R + c * (EP / 2 + 3)), V(lp + 6, 4, 1.8), M.Limestone, murClair)
			end
			for i = 0, 8 do -- arc de pierre
				local a = pi * (i + 0.5) / 9
				k:bloc(g, CFrame.new(math.cos(a) * 34, hp - 6 + math.sin(a) * 33, R) * CFrame.Angles(0, 0, a - pi / 2), V(13.4, 9, EP + 10), M.Limestone, murClair, { nom = "Arc" })
			end
			for _, c in { -1, 1 } do -- vantaux de bois cloutés
				k:bloc(g, CFrame.new(c * 15.2, (hp + 24) / 2 - 1, R), V(30, hp + 24, 8), M.WoodPlanks, rgb(98, 70, 50), { nom = "Vantail", tag = "Obstacle" })
				for _, f in { -1, 1 } do
					for _, y in { 0.12, 0.5, 0.86 } do
						k:bloc(g, CFrame.new(c * 15.2, (hp + 20) * y, R + f * 4.6), V(28, 5, 1.4), M.Metal, rgb(66, 60, 56), NU)
					end
					for _, s in { 0.31, 0.68 } do
						k:bloc(g, CFrame.new(c * 15.2, (hp + 20) * s, R + f * 4.4) * CFrame.Angles(0, 0, c * (if s < 0.5 then 0.95 else -0.95)), V(3.4, 48, 1.2), M.Wood, rgb(74, 54, 42), NU)
					end
				end
			end
			k:bloc(g, CFrame.new(0, 0.2, R + 40), V(70, 1.4, 60), M.Cobblestone, P[2])
			k:bloc(g, CFrame.new(0, 0.1, R - 52), V(110, 1, 76), M.Cobblestone, P[2])
		end

		-- Belvédère de départ : une avancée de bois au-dessus de la porte, face à toute la ville
		do
			local g = k:dossier("Belvedere", nil, true)
			local bois, sombre = rgb(150, 112, 74), rgb(98, 70, 50)
			local y, z0, z1 = HAUT + 6.4, R - 17, R - 34
			local pointe = R - 54
			k:bloc(g, CFrame.new(0, y, (z0 + z1) / 2), V(44, 1.6, z0 - z1), M.WoodPlanks, bois, { nom = "Plancher" })
			k:bloc(g, CFrame.new(0, y, (z1 + pointe) / 2), V(17, 1.6, z1 - pointe), M.WoodPlanks, rgb(160, 120, 80), { nom = "Pointe" })
			k:bloc(g, CFrame.new(0, y - 1.7, z1 + 1.2), V(44.6, 2, 2), M.Wood, sombre)
			k:bloc(g, CFrame.new(0, y - 1.7, pointe + 1.4), V(17.6, 2, 2), M.Wood, sombre)
			k:bloc(g, CFrame.new(0, HAUT + 4.4, R - 12) * CFrame.Angles(math.rad(20), 0, 0), V(18, 0.8, 12), M.WoodPlanks, rgb(160, 120, 80), { nom = "Rampe" })
			for _, c in { -1, 1 } do
				k:barre(g, V(c * 18, y - 1.4, z1 + 4), V(c * 18, HAUT - 26, R - EP / 2 - 2), 2.2, M.Wood, sombre)
				k:barre(g, V(c * 7, y - 1.4, pointe + 3), V(c * 7, HAUT - 34, R - EP / 2 - 2), 1.8, M.Wood, sombre)
				for i = 0, 1 do
					k:bloc(g, CFrame.new(c * 21.2, y + 2.6, z1 + 1.5 + i * 13), V(1, 5, 1), M.Wood, sombre)
				end
				k:bloc(g, CFrame.new(c * 21.2, y + 4.4, (z0 + z1) / 2), V(0.4, 0.4, z0 - z1 - 2), M.Fabric, rgb(176, 158, 124), NU)
			end
		end

		-- 3. Le canal, ses quais, ses ponts et le port
		if canal then
			local c0 = canal :: number
			local g = k:dossier("Canal", nil)
			local function quai(x: number, z0: number, z1: number)
				local s = math.sign(x)
				local m = k:dossier("Quai", g)
				for z = z0, z1 - 1, 56 do
					local l = math.min(56, z1 - z)
					k:bloc(m, CFrame.new(x + s * 2.4, -8, z + l / 2), V(5, 17, l + 0.4), M.Limestone, P[1], { nom = "Quai" })
					k:bloc(m, CFrame.new(x + s * 0.6, 1.4, z + l / 2), V(1.6, 2.4, l), M.Limestone, P[2])
				end
			end
			for _, s in { -1, 1 } do
				quai(s * c0, -FOND + 14, 96)
				quai(s * bassin, 96, 300)
				k:bloc(g, CFrame.new(s * (c0 + bassin) / 2, -8, 97), V(bassin - c0 + 6, 17, 5), M.Limestone, P[1])
				for z = -FOND + 40, 80, 46 do
					k:arbre(nil, V(s * (c0 + 11), 0, z), Maths.tirer(h, 18, 24))
				end
				-- Pontons et barques
				for i = 0, 1 do
					local z = 140 + i * 78
					local m = k:dossier("Ponton", g)
					k:bloc(m, CFrame.new(s * (bassin - 8), -1.6, z), V(17, 1.4, 12), M.WoodPlanks, rgb(140, 108, 76))
					for _, u in { -1, 1 } do
						k:cyl(m, CFrame.new(s * (bassin - 15), -5, z + u * 5), 1.6, 12, M.Wood, Kit.BOIS)
					end
					local b = CFrame.new(s * (bassin - 24), EAU + 1.4, z + 14) * CFrame.Angles(0, s * 0.12, 0)
					k:bloc(m, b, V(10, 3.4, 26), M.WoodPlanks, rgb(122, 86, 58))
					k:bloc(m, b * CFrame.new(0, 1.2, 0), V(8, 1.8, 23), M.Wood, rgb(84, 60, 44))
					for _, u in { 0, 180 } do
						k:coin(m, b * CFrame.Angles(0, math.rad(u), 0) * CFrame.new(0, 0, -16) * CFrame.Angles(0, 0, pi), V(10, 3.4, 7), M.WoodPlanks, rgb(122, 86, 58))
					end
				end
			end
			k:bloc(g, CFrame.new(0, -8, 301), V(bassin * 2 + 10, 17, 5), M.Limestone, P[1])
			k:bloc(g, CFrame.new(0, 1.4, 300.6), V(bassin * 2, 2.4, 1.6), M.Limestone, P[2])
			for _, z in q.ponts do
				local l = (if z > 96 then bassin else c0) + 7
				k:pont(nil, V(-l, 3, z), V(l, 3, z), 20, 4, P[2])
			end
			k:grue(nil, CFrame.new(bassin + 17, 0, 262) * CFrame.Angles(0, pi / 2, 0), 40, 34)
			for i = 1, 9 do
				k:bloc(nil, CFrame.new(-(bassin + 12 + (i % 3) * 7), 2.6 + (if i > 7 then 5 else 0), 226 + (i % 4) * 8) * CFrame.Angles(0, i * 0.7, 0), V(5.4, 5.2, 5.4), M.WoodPlanks, rgb(150 + i * 3, 112, 74))
			end
			-- Porte d'eau dans le mur du nord
			local n = k:dossier("PorteEau", nil, true)
			for _, s in { -1, 1 } do
				k:bloc(n, CFrame.new(s * (c0 + 20), HAUT / 2 + 4, -FOND), V(26, HAUT + 34, EP + 16), M.Limestone, murClair, { tag = "Obstacle" })
				for _, a in { 0, 180 } do
					k:coin(n, CFrame.new(s * (c0 + 20), HAUT + 26, -FOND) * CFrame.Angles(0, math.rad(a), 0) * CFrame.new(0, 0, -13), V(31, 9, 26), M.ClayRoofTiles, Kit.TUILES[1])
				end
			end
			k:bloc(n, CFrame.new(0, (HAUT + 52) / 2, -FOND), V(c0 * 2 + 16, HAUT - 48, EP), M.Limestone, mur, { tag = "Obstacle" })
			k:bloc(n, CFrame.new(0, HAUT + 0.6, -FOND), V(c0 * 2 + 16, 3.4, EP + 6), M.Limestone, murClair)
			for x = -c0 + 4, c0 - 4, 7 do
				k:bloc(n, CFrame.new(x, 18, -FOND + 4), V(1.6, 72, 1.6), M.Metal, rgb(70, 66, 64), { nom = "Grille" })
			end
			k:bloc(n, CFrame.new(0, 18, -FOND + 4), V(c0 * 2, 72, 0.6), M.SmoothPlastic, rgb(20, 22, 26), { a = 0.35, nom = "Ombre", tag = "Obstacle" })
			k:bloc(n, CFrame.new(0, 0, -FOND + 17), V(c0 * 1.7, 12, 1.4), M.Glass, rgb(196, 226, 232), { coll = false, a = 0.45, tag = "Cascade" })
		end

		-- 4. Les rangées de maisons
		local prof: number = q.prof
		local premiere: number = q.premiere
		local r = premiere
		local rang = 0
		while r < R - EP / 2 - prof * 0.6 - 12 do
			for cote = 0, 1 do
				local rr = r + cote * (prof + 1.5)
				if rr < R - EP / 2 - prof / 2 - 10 then
					local s, L = 4, longueurU(rr)
					while s < L - 14 do
						local l = Maths.tirer(h, q.largeur[1], q.largeur[2])
						local p, n = pointU(rr, s + l / 2)
						if libre(p.X, p.Z, l, rr) then
							local vers = if cote == 0 then -n else n
							local simple = rang >= 2 and Maths.tirer(h) < 0.55
							k:maison(nil, CFrame.lookAt(p, p + vers), l, prof, Maths.tirerEntier(h, q.etages[1], q.etages[2]), q.style, simple)
							s += l + 0.6
						else
							s += 9
						end
					end
				end
			end
			-- Arbres dans la rue suivante, de loin en loin
			local ra = r + prof * 1.5 + q.rue * 0.5
			if ra < R - 40 then
				for i = 1, q.arbres do
					local p = pointU(ra + Maths.tirer(h, -0.36, 0.36) * q.rue, longueurU(ra) * (i - 0.5 + Maths.tirer(h, -0.3, 0.3)) / q.arbres)
					if libre(p.X, p.Z, 0, 1e6) then
						k:arbre(nil, p, Maths.tirer(h, 18, 27))
					end
				end
			end
			r += prof * 2 + 1.5 + q.rue
			rang += 1
		end
		Map.rues = premiere

		-- 5. Bâtiments propres à chaque ville
		q.decor(k, Map, { R = R, FOND = FOND, HAUT = HAUT, h = h, pointU = pointU, longueurU = longueurU })

		-- 6. La campagne autour du mur
		for _ = 1, 150 do
			local a, d = Maths.tirer(h, 0, pi * 2), Maths.tirer(h, R + 50, 800)
			local x, z = math.sin(a) * d, math.cos(a) * d
			if dedans(x, z) < -46 and math.abs(x) > 26 and dansCanal(x, z) > 14 then
				local y = Map.hauteur(x, z)
				local u = Maths.tirer(h)
				if u < 0.62 then
					local ht = Maths.tirer(h, 26, 46)
					k:cyl(nil, CFrame.new(x, y + 4, z), 2.4, 12, M.Wood, rgb(98, 74, 52), NU)
					k:boule(nil, CFrame.new(x, y + ht * 0.55, z), V(ht * 0.26, ht, ht * 0.26), M.LeafyGrass, rgb(62, 92, 48), { coll = false, req = true })
				elseif u < 0.86 then
					k:arbre(nil, V(x, y, z), Maths.tirer(h, 22, 34))
				else
					k:bloc(nil, CFrame.new(x, y + 1, z) * CFrame.Angles(Maths.tirer(h, 0, 3), Maths.tirer(h, 0, 3), 0), V(Maths.tirer(h, 10, 22), Maths.tirer(h, 7, 14), Maths.tirer(h, 10, 20)), M.Rock, rgb(160, 150, 138))
				end
			end
		end
		for i, c in { { -620, 300 }, { 640, 260 }, { -300, 650 }, { 330, 640 } } do
			for j = 0, 3 do
				local x, z = c[1] + (j % 2) * 40, c[2] + math.floor(j / 2) * 36
				k:maison(nil, CFrame.new(x, Map.hauteur(x, z) - 1, z) * CFrame.Angles(0, i + j * 0.9, 0), 24, 18, 1, q.style, true)
			end
		end

		-- 7. Ravitaillement : sur le mur, sur les places et sur le port
		for _, s in { -1.25, -0.62, -0.14, 0.62, 1.25 } do
			k:caisse(nil, V(math.sin(s) * R, HAUT + 2.4, math.cos(s) * R), s)
		end
		for _, x in { -330, 330 } do
			k:caisse(nil, V(x, HAUT + 2.4, -FOND))
		end
		for _, p in q.caisses do
			k:caisse(nil, p)
		end
		return k.racine
	end
	return Map
end

-- Église à flèche. cf = centre au sol, entrée vers -Z.
function Cite.eglise(k: any, cf: CFrame, haut: number, toit: Color3)
	local g = k:dossier("Eglise", nil, true)
	local c, c2 = rgb(206, 198, 180), rgb(186, 176, 158)
	k:bloc(g, cf * CFrame.new(0, 21, 14), V(34, 46, 74), M.Limestone, c, { tag = "Obstacle", nom = "Nef" })
	for _, a in { 0, 180 } do
		k:coin(g, cf * CFrame.new(0, 54, 14) * CFrame.Angles(0, math.rad(90 + a), 0) * CFrame.new(0, 0, -9.6), V(78, 22, 19.2), M.Slate, toit)
	end
	for _, s in { -1, 1 } do
		k:bloc(g, cf * CFrame.new(s * 24, 10, 16), V(15, 24, 62), M.Limestone, c2, { tag = "Obstacle", nom = "BasCote" })
		k:coin(g, cf * CFrame.new(s * 24, 26, 16) * CFrame.Angles(0, s * pi / 2 * -1, 0) * CFrame.new(0, 0, 0), V(64, 9, 17), M.Slate, toit)
		for i = 0, 4 do
			k:bloc(g, cf * CFrame.new(s * 31.8, 13, -8 + i * 12.4), V(3, 30, 3.4), M.Limestone, c, { nom = "Contrefort" })
			k:bloc(g, cf * CFrame.new(s * 17.1, 34, -10 + i * 12.4), V(0.6, 12, 4), M.Glass, rgb(92, 116, 150), { coll = false, ombre = false })
		end
	end
	k:bloc(g, cf * CFrame.new(0, haut * 0.3 - 2, -28), V(26, haut * 0.6 + 4, 26), M.Limestone, c, { tag = "Obstacle", nom = "Clocher" })
	for _, s in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		k:bloc(g, cf * CFrame.new(s[1] * 12, haut * 0.32, -28 + s[2] * 12), V(4, haut * 0.66, 4), M.Limestone, c2)
		k:bloc(g, cf * CFrame.new(s[1] * 12, haut * 0.68, -28 + s[2] * 12), V(2, 10, 2), M.Limestone, c)
	end
	k:bloc(g, cf * CFrame.new(0, haut * 0.6 + 1, -28), V(30, 3, 30), M.Limestone, c2)
	for i = 0, 7 do -- flèche
		local f = 1 - i / 8
		k:bloc(g, cf * CFrame.new(0, haut * (0.61 + 0.048 * i + 0.024), -28) * CFrame.Angles(0, if i % 2 == 0 then 0 else pi / 4, 0), V(20 * f + 1, haut * 0.052, 20 * f + 1), M.Slate, toit)
	end
	k:bloc(g, cf * CFrame.new(0, haut * 1.02, -28), V(1, haut * 0.1, 1), M.Metal, rgb(176, 160, 120))
	for _, s in { -1, 1 } do
		k:bloc(g, cf * CFrame.new(s * 5.4, haut * 0.5, -41.2), V(5, 13, 0.6), M.SmoothPlastic, rgb(34, 32, 36), { coll = false, ombre = false })
	end
	k:bloc(g, cf * CFrame.new(0, haut * 0.5, -41.4), V(3, 4, 1), M.Metal, rgb(190, 150, 84), { coll = false, tag = "Cloche" })
	k:cyl(g, cf * CFrame.new(0, 32, -41.2) * CFrame.Angles(pi / 2, 0, 0), 12, 0.8, M.Glass, rgb(120, 96, 140), { coll = false, ombre = false })
	k:bloc(g, cf * CFrame.new(0, 7, -41.3), V(9, 14, 0.8), M.WoodPlanks, rgb(90, 62, 44), { coll = false })
end

-- Marché : étals à toile claire.
function Cite.marche(k: any, centre: Vector3, nx: number, nz: number)
	local g = k:dossier("Marche", nil)
	local toiles = { rgb(232, 224, 204), rgb(170, 52, 44), rgb(216, 206, 182), rgb(196, 160, 96) }
	for i = 0, nx - 1 do
		for j = 0, nz - 1 do
			local cf = CFrame.new(centre + V((i - (nx - 1) / 2) * 15, 0, (j - (nz - 1) / 2) * 15))
			local c = toiles[(i * 3 + j) % #toiles + 1]
			k:bloc(g, cf * CFrame.new(0, 2, 0), V(9, 3, 4), M.WoodPlanks, rgb(150, 112, 74))
			k:bloc(g, cf * CFrame.new(0, 8, -0.4) * CFrame.Angles(0.2, 0, 0), V(11, 0.4, 7), M.Fabric, c, { coll = false })
			for _, s in { -1, 1 } do
				k:bloc(g, cf * CFrame.new(s * 5, 4, 2.6), V(0.5, 8, 0.5), M.Wood, rgb(92, 64, 44), { coll = false, ombre = false })
			end
		end
	end
end

-- Fontaine ronde avec une colonne.
function Cite.fontaine(k: any, pos: Vector3, d: number)
	local g = k:dossier("Fontaine", nil)
	k:cyl(g, CFrame.new(pos + V(0, 1.4, 0)), d, 3.6, M.Limestone, rgb(206, 198, 180), { tag = "Obstacle" })
	k:cyl(g, CFrame.new(pos + V(0, 3.1, 0)), d - 3, 0.6, M.Glass, rgb(86, 150, 176), { coll = false, a = 0.2 })
	k:cyl(g, CFrame.new(pos + V(0, 8, 0)), 3, 14, M.Limestone, rgb(196, 186, 166))
	k:cyl(g, CFrame.new(pos + V(0, 12, 0)), d * 0.36, 1.2, M.Limestone, rgb(206, 198, 180))
	k:cyl(g, CFrame.new(pos + V(0, 8, 0)), d * 0.3, 8, M.Glass, rgb(206, 232, 238), { coll = false, a = 0.7, tag = "Cascade" })
end

-- Aile de grand bâtiment : long corps à deux étages et toit à deux pentes. Façade vers -Z.
function Cite.aile(k: any, g: Instance, cf: CFrame, l: number, p: number, haut: number, c: Color3, toit: Color3, mat: Enum.Material)
	k:bloc(g, cf * CFrame.new(0, haut / 2 - 2, 0), V(l, haut + 4, p), M.Limestone, c, { tag = "Obstacle", nom = "Aile" })
	for _, a in { 0, 180 } do
		k:coin(g, cf * CFrame.new(0, haut + 6, 0) * CFrame.Angles(0, math.rad(a), 0) * CFrame.new(0, 0, -(p + 4) / 4), V(l + 3, 12, (p + 4) / 2), mat, toit)
	end
	local n = math.floor(l / 9)
	for _, f in { -1, 1 } do
		for y = 9, haut - 5, 11 do
			k:bloc(g, cf * CFrame.new(0, y, f * p / 2), V(l * 0.94, 4.6, 0.4), M.Glass, rgb(70, 82, 98), { coll = false, ombre = false })
			for i = 1, n - 1 do
				k:bloc(g, cf * CFrame.new(-l / 2 + l * i / n, y, f * (p / 2 + 0.1)), V(l / n * 0.52, 5.6, 0.5), M.Limestone, c, { coll = false, ombre = false })
			end
		end
	end
end

return Cite
