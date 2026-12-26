--!strict
-- Les cités fortifiées : une enceinte en U très haute, une grande porte au sud, un mur droit au nord.
-- Au milieu, la vieille ville et son canal, entourés d'un vieux rempart ; autour, une couronne découpée en quartiers :
-- champs, forêt géante, quartier pauvre, artisans, quartier détruit, parc…
-- Rempart, Quartiers et VilleHaute appellent ce fichier avec leurs propres réglages.
local Maths = require(script.Parent.Parent.Commun.Maths)
local MapConfig = require(script.Parent.Parent.Config.MapConfig)
local Alentours = require(script.Parent.Alentours)
local Palettes = require(script.Parent.Parent.Commun.Palettes)
local V = Vector3.new
local rgb = Color3.fromRGB
local M = Enum.Material
local pi = math.pi

local Cite = {}
Cite.HAUT = 150 -- hauteur du grand mur, en studs : 50 mètres

-- Les modèles de maisons de chaque quartier. Deux voisines ne sont jamais identiques.
local MAISONS: { [string]: { string } } = {
	ville = { "grand_pignon", "longue", "encorbellement", "boutique", "etroite", "deux_pignons", "tourelle", "arcades", "encorbellement", "etroite" },
	pauvre = { "chaumiere", "etroite", "longere", "atelier", "longue", "chaumiere", "deux_pignons", "etroite" },
	riche = { "bourgeoise", "hotel", "manoir", "arcades", "tourelle", "bourgeoise" },
	artisans = { "atelier", "boutique", "longue", "grange", "deux_pignons", "atelier", "etroite", "grand_pignon" },
	detruit = { "ruine_a", "ruine_b", "ruine_c", "ruine_a", "ruine_b", "longue", "etroite" },
}
local GROUPES: { [string]: string } = { ville = "ville", pauvre = "pauvre", riche = "riche", artisans = "ville", detruit = "pauvre" }
-- Ce qui traîne devant les façades.
local OBJETS: { [string]: { string } } = {
	ville = { "pot", "banc", "tonneau", "pot", "caisse", "sacs", "charrette", "bois_empile", "lampadaire" },
	pauvre = { "tonneau", "caisse", "bois_empile", "sacs", "foin", "charrette", "abreuvoir", "tonneau", "puits" },
	riche = { "pot", "banc", "pot", "lampadaire", "pot", "banc" },
	artisans = { "bois_empile", "caisse", "tonneau", "charrette", "sacs", "bois_empile", "abreuvoir", "wagonnet" },
	detruit = { "caisse", "tonneau", "bois_empile" },
}
local ARBRES: { [string]: { string } } = {
	ville = { "chene", "hetre", "bouleau" }, riche = { "hetre", "peuplier", "chene" }, pauvre = { "chene", "mort", "bouleau" },
	artisans = { "chene", "bouleau" }, detruit = { "mort", "mort", "chene" },
}
-- Un arbre : modèle, teinte et taille tirés au hasard.
local TEINTES: { [string]: { number } } = { sapin = { 10, 11, 12 }, saule = { 13, 14 }, geant = { 10, 12, 1 }, chene = { 1, 2, 3, 4, 6, 7 }, hetre = { 1, 3, 5, 8 }, bouleau = { 5, 3, 7 }, peuplier = { 2, 4, 6 } }
function Cite.arbre(k: any, p: Vector3, nom: string, taille: number, parent: Instance?): Model
	local h = k.h
	return k:modele(parent, CFrame.new(p) * CFrame.Angles(0, Maths.tirer(h, 0, 6.28), 0), nom, { t = Maths.choisir(h, TEINTES[nom] or { 1 }), k = taille })
end

function Cite.creer(q: any): any
	local R: number = q.rayon -- rayon du grand mur
	local R0: number = q.coeur -- rayon de la vieille ville
	local FOND: number = q.fond or 660 -- le mur droit du nord est à z = -FOND
	local FOND0 = 330 -- et celui du vieux rempart à z = -FOND0
	local HAUT = Cite.HAUT
	local EP = 30 -- épaisseur du mur
	local canal: number? = q.canal -- demi-largeur du canal, ou nil
	local bassin: number = q.bassin or 0 -- demi-largeur du port
	local EAU = -5

	local Map = {
		id = q.id, taille = 3072, graine = q.graine,
		depart = CFrame.new(0, HAUT + 8, R - 50),
		departRaid = CFrame.new(0, 113, R0 + 6),
		apparitions = q.apparitions, arrivees = q.arrivees,
		objectif = V(0, 0, R - 40), porte = V(0, 0, R),
		boss = q.boss, reperes = q.reperes, mur = q.mur or rgb(190, 176, 150),
		eau = {} :: { any }, terrain = true, rayonJeu = R + 60, couleurs = q.couleurs,
	}

	-- Distance au mur, comptée vers l'intérieur : positive dans la ville.
	local function dedans(x: number, z: number): number
		local cote = if z > 0 then R - math.sqrt(x * x + z * z) else R - math.abs(x)
		return math.min(cote, z + FOND)
	end
	-- La même chose pour la vieille ville.
	local function dedans0(x: number, z: number): number
		local cote = if z > 0 then R0 - math.sqrt(x * x + z * z) else R0 - math.abs(x)
		return math.min(cote, z + FOND0)
	end
	-- Au nord de la vieille ville, le canal redevient une rivière qui serpente.
	local function lit(z: number): number
		if z > -FOND0 then
			return 0
		elseif z > -FOND then
			return math.sin((z + FOND0) / 88) * 62 * Maths.doux((-FOND0 - z) / 70) * Maths.doux((z + FOND) / 70)
		end
		return math.sin((z + FOND) / 120) * 90 * Maths.doux((-FOND - z) / 120)
	end
	local function dansCanal(x: number, z: number): number
		if not canal then
			return 999
		end
		local d = math.abs(x - lit(z)) - (if z > 96 and z < 300 then bassin else canal :: number)
		if z > 300 then
			d = math.max(d, z - 300)
		end
		return d
	end

	-- Les quartiers de la couronne : { angle de départ, angle de fin, sorte }, 0 au sud, 90 à l'est, 180 au nord.
	local secteurs: { { any } } = q.secteurs
	local function quartier(x: number, z: number): string
		if dedans(x, z) < -16 then
			return "campagne"
		elseif dedans0(x, z) > 0 then
			return q.vieille
		end
		local a = math.deg(math.atan2(x, z)) + Maths.onde(x, z, 90, 11) * 3
		for _, s in secteurs do
			if a >= s[1] and a < s[2] then
				return s[3]
			end
		end
		return secteurs[1][3]
	end
	Map.quartier = quartier

	-- Les grandes rues : des rayons dans l'arrondi, des traverses entre les murs droits.
	local rayons2: { number } = q.rayons2 or {}
	local traverses2: { number } = q.traverses2 or {}
	local function rue(x: number, z: number): number
		local d = 1e6
		if z > 0 then
			local a = math.atan2(z, -x)
			local r = math.sqrt(x * x + z * z)
			for _, ra in q.rayons do
				d = math.min(d, math.abs(Maths.ecartAngle(a, math.rad(ra))) * r)
			end
			if r > R0 then
				for _, ra in rayons2 do
					d = math.min(d, math.abs(Maths.ecartAngle(a, math.rad(ra))) * r)
				end
				d = math.min(d, math.abs(x))
			end
		else
			for _, zr in q.traverses do
				d = math.min(d, math.abs(z - zr))
			end
			for _, zr in traverses2 do
				d = math.min(d, math.abs(z - zr))
			end
		end
		-- Le tour de la vieille ville.
		return math.min(d, math.abs(dedans0(x, z) + 58))
	end
	Map.rue = rue
	-- Distance au milieu de la rue circulaire la plus proche : les avenues plantées de la ville haute.
	local periode = q.prof * 2 + 1.5 + q.rue
	local function mail(x: number, z: number): number
		local r = if z > 0 then math.sqrt(x * x + z * z) else math.abs(x)
		local d = (r - q.premiere - q.prof * 1.5 - 1.5 - q.rue / 2) % periode
		return math.min(d, periode - d)
	end

	-- Les endroits qui doivent rester bien plats : { x, z, rayon }.
	local plats: { { number } } = table.clone(q.plats or {})
	table.insert(plats, { 0, R - 60, 96 })
	table.insert(plats, { 0, (R0 + R) / 2, 100 })
	table.insert(plats, { 0, R0 + 10, 70 })
	-- Les secteurs les plus vallonnés.
	local HOULE: { [string]: number } = { champs = 9, foret = 12, parc = 7, detruit = 3, pauvre = 2 }
	local function relief(x: number, z: number, d: number): number
		local d0 = dedans0(x, z)
		local amplitude = 3 + 3 * Maths.doux(-d0 / 120)
		if d0 < -20 then
			local a = math.deg(math.atan2(x, z))
			for _, s in secteurs do
				local plus = HOULE[s[3]]
				if plus and a > s[1] and a < s[2] then
					amplitude += plus * Maths.doux(math.min(a - s[1], s[2] - a) / 12) * Maths.doux((-d0 - 40) / 120)
				end
			end
		end
		local y = (Maths.onde(x, z, 170, q.graine) * 0.68 + Maths.onde(x, z, 66, q.graine + 5) * 0.32) * amplitude
		y *= Maths.doux((d - 30) / 80)
		y *= Maths.doux((math.abs(d0) - 14) / 40) * 0.8 + 0.2
		if canal then
			y *= Maths.doux((dansCanal(x, z) - 26) / 90)
		end
		for _, p in plats do
			local dx, dz = x - p[1], z - p[2]
			local loin = p[3] + 60
			if math.abs(dx) < loin and math.abs(dz) < loin then
				y *= Maths.doux((math.sqrt(dx * dx + dz * dz) - p[3]) / 60)
			end
		end
		return y
	end

	function Map.hauteur(x: number, z: number): number
		local d = dedans(x, z)
		local c = dansCanal(x, z)
		if d > -20 then
			if c < 0 then
				return if z < -FOND0 - 16 then -13 else -18
			end
			local y = relief(x, z, d)
			if z < -FOND0 - 16 and c < 34 then -- berges en pente douce
				y = -13 + (y + 13) * Maths.doux(c / 34)
			end
			return y
		end
		local loin = -d - 20
		local y = (Maths.onde(x, z, 150, 4) * 0.7 + Maths.onde(x, z, 61, 2) * 0.3) * 16 * Maths.doux(loin / 160)
		if math.abs(x) < 26 and z > 0 then
			y *= Maths.doux(math.abs(x) / 26)
		end
		if c < 34 then
			y = -13 + (math.max(-13, y) + 13) * Maths.doux(c / 34)
		end
		return y
	end

	-- Les champs : un damier de travers. Renvoie la culture et la distance au bord de la parcelle.
	local CULTURES = { "ble", "pre", "labour", "ble", "potager", "pre", "labour" }
	local function champ(x: number, z: number): (string, number, number)
		local u, w = x * 0.94 + z * 0.34, z * 0.94 - x * 0.34
		local i, j = math.floor(u / 118), math.floor(w / 92)
		local a, b = u % 118, w % 92
		return CULTURES[(i * 7 + j * 13) % #CULTURES + 1], math.min(a, 118 - a, b, 92 - b), u
	end
	Map.champ = champ
	local function sol_champ(x: number, z: number): Enum.Material
		local quoi, bord, u = champ(x, z)
		if bord < 4 + Maths.onde(x, z, 19, 3) * 2 then
			return M.LeafyGrass
		elseif quoi == "ble" then
			return M.Ground
		elseif quoi == "labour" then
			return if (u % 9) < 4.5 then M.Mud else M.Ground
		elseif quoi == "potager" then
			return if (u % 12) < 5 then M.Ground else M.LeafyGrass
		end
		return M.Grass
	end

	function Map.matiere(x: number, z: number, pente: number): Enum.Material
		local d = dedans(x, z)
		local c = dansCanal(x, z)
		local n = Maths.onde(x, z, 31, 5)
		local fin = Maths.onde(x, z, 11, 8)
		if c < 0 then
			return if n > 0.1 then M.Mud else M.Sand
		end
		if z < -FOND0 - 16 and c < 40 then -- berges
			return if c < 13 + n * 4 then M.Sand elseif c < 20 + n * 5 then M.Mud else M.Grass
		end
		local g = quartier(x, z)
		local v = rue(x, z) + n * 3
		if d > -18 then
			if g == "ville" or g == "riche" or g == "marche" then
				if d < 26 and n > -0.1 and v > 24 then
					return M.Grass -- le pied du mur
				end
				if q.mails and v > 24 and mail(x, z) < 9 and d > 40 and x * x + (z - 60) * (z - 60) > 130 * 130 then
					return if mail(x, z) > 7.4 then M.Sand else M.Grass -- terre-plein planté au milieu de l'avenue
				end
				local large = Maths.onde(x, z, 74, 2)
				if v > 20 and large + fin * 0.35 > 0.52 then
					return if fin > 0.2 then M.Ground else M.Grass
				end
				return if q.pave and large < 0.1 then q.pave else M.Cobblestone
			elseif g == "artisans" then
				if v < 13 then
					return if n > 0.42 then M.Ground else M.Cobblestone
				end
				return if n + fin * 0.4 > 0.3 then M.Grass elseif n < -0.25 then M.Mud else M.Ground
			elseif g == "pauvre" then
				if v < 9 and n < 0.3 then
					return M.Cobblestone
				end
				return if n + fin * 0.4 > 0.45 then M.Grass elseif n < -0.05 then M.Mud else M.Ground
			elseif g == "detruit" then
				return if v < 13 and n < 0.35 then M.Cobblestone elseif n + fin * 0.5 > 0.35 then M.Grass elseif fin < -0.4 then M.Rock else M.Ground
			elseif g == "parc" then
				if v < 8 or math.abs(Maths.onde(x, z, 105, 6)) < 0.05 then
					return M.Sand
				end
				return if n > 0.35 then M.LeafyGrass else M.Grass
			elseif g == "foret" then
				if v < 7 then
					return M.Ground
				end
				return if pente > 0.75 then M.Rock elseif n > 0.25 then M.LeafyGrass elseif n < -0.4 then M.Ground else M.Grass
			end
			return if v < 7 then M.Ground else sol_champ(x, z)
		end
		if z > 0 and math.abs(x + math.sin(z / 60) * 8) < 11 then
			return M.Ground
		elseif pente > 0.85 then
			return M.Rock
		elseif math.sqrt(x * x + z * z) < R + 260 then
			return sol_champ(x, z)
		end
		return if n > 0.2 then M.LeafyGrass else M.Grass
	end

	if canal then
		local c0 = canal :: number
		table.insert(Map.eau, { cf = CFrame.new(0, EAU - 6, (96 - FOND0 - 10) / 2), t = V(c0 * 2, 12, FOND0 + 106) })
		table.insert(Map.eau, { cf = CFrame.new(0, EAU - 6, 198), t = V(bassin * 2, 12, 204) })
		for z = -MapConfig.Etendue.Riviere, -FOND0 - 16, 12 do
			table.insert(Map.eau, { cf = CFrame.new(lit(z + 6), EAU - 6, z + 6), t = V(c0 * 2 + 44, 12, 12) })
		end
	end
	for _, e in q.bassins or {} do -- pièces d'eau des parcs : { x, z, demi-largeur, demi-longueur }
		table.insert(Map.eau, { cf = CFrame.new(e[1], -3.4, e[2]), t = V(e[3] * 2, 4, e[4] * 2) })
	end
	if q.bassins then
		local avant = Map.hauteur
		function Map.hauteur(x: number, z: number): number
			for _, e in q.bassins do
				if math.abs(x - e[1]) < e[3] and math.abs(z - e[2]) < e[4] then
					return -7
				end
			end
			return avant(x, z)
		end
	end

	-- Autour : la campagne, le mur invisible, puis l'horizon.
	local loinRiviere = -MapConfig.Etendue.Riviere
	Alentours.etendre(Map, {
		bord = R + 230,
		routes = q.routes or { pi / 2, pi * 0.06, pi * 0.96, -pi * 0.3, -pi * 0.68 },
		riviere = if canal then function(x: number, z: number): number
			return if z < -FOND then math.max(math.abs(x - lit(z)) - (canal :: number) - 14, loinRiviere - z) else 999
		end else nil,
		lacs = if canal then { { lit(loinRiviere), loinRiviere - 60, 250 } } else { { -R * 1.9, -R * 1.2, 230 } },
	})

	-- Le tracé en U : s avance le long de la rangée de rayon r. Renvoie la position et la normale vers le mur.
	local L = FOND - 34
	local function longueurU(r: number): number
		return 2 * L + pi * r
	end
	local function pointU(r: number, s: number): (Vector3, Vector3)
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
	table.insert(zones, { -72, 72, R0 - 170, R }) -- la grande avenue de la porte
	if canal then
		table.insert(zones, { -(canal + 26), canal + 26, -FOND0, 96 })
		table.insert(zones, { -(bassin + 26), bassin + 26, 90, 320 })
	end
	local function libre(x: number, z: number, marge: number): boolean
		for _, b in zones do
			if #b == 3 then
				local dx, dz = x - b[1], z - b[2]
				if dx * dx + dz * dz < (b[3] + marge) ^ 2 then
					return false
				end
			elseif x > b[1] - marge and x < b[2] + marge and z > b[3] - marge and z < b[4] + marge then
				return false
			end
		end
		return true
	end
	local LARGE = q.rue * 0.42
	local function constructible(x: number, z: number, l: number): boolean
		if not libre(x, z, 13) or dedans(x, z) < 42 then
			return false
		end
		local d0 = dedans0(x, z)
		if d0 < 34 and d0 > -80 and (q.vieuxMur or d0 < 0) then
			return false
		end
		if z < -FOND0 and dansCanal(x, z) < 58 then
			return false
		end
		-- Les rues qui traversent gardent leur largeur.
		if z > 0 then
			local a, r = math.atan2(z, -x), math.sqrt(x * x + z * z)
			for _, liste in { q.rayons, if r > R0 then rayons2 else {} } do
				for _, ra in liste do
					if math.abs(Maths.ecartAngle(a, math.rad(ra))) * r < LARGE + l / 2 then
						return false
					end
				end
			end
		else
			for _, liste in { q.traverses, traverses2 } do
				for _, zr in liste do
					if math.abs(z - zr) < LARGE + l / 2 then
						return false
					end
				end
			end
		end
		return true
	end

	function Map.construire(Kit: any): Model
		local k = Kit.nouveau(q.nomModele, q.graine)
		k.mur = Map.mur
		local h = k.h
		local P = Kit.PIERRES
		local NU = Kit.NU
		local H = Map.hauteur
		local mur, murClair = Map.mur, (Map.mur :: Color3):Lerp(rgb(226, 216, 194), 0.4)

		-- 1. LE GRAND MUR ----------------------------------------------------------------------------------
		local e = k:dossier("Enceinte", nil, true)
		local numero = 0
		local function pan(a: Vector3, b: Vector3, contrefort: boolean, dehors: boolean?)
			local milieu, dir = (a + b) / 2, (b - a)
			local base = CFrame.lookAt(milieu, b)
			local l = dir.Magnitude
			numero += 1
			k:bloc(e, base * CFrame.new(0, HAUT / 2 - 10, 0), V(EP, HAUT + 20, l + 3), M.Limestone, mur, { nom = "Mur", tag = "Obstacle" })
			k:bloc(e, base * CFrame.new(0, HAUT + 0.6, 0), V(EP + 6, 3.4, l + 4), M.Limestone, murClair, { nom = "Chemin" })
			for _, s in { -1, 1 } do
				k:bloc(e, base * CFrame.new(s * (EP / 2 + 2), HAUT + 4, 0), V(1.8, 4, l + 3), M.Limestone, murClair, { nom = "Parapet" })
				k:bloc(e, base * CFrame.new(s * 2.6, HAUT + 2.6, 0), V(0.5, 0.5, l + 1), M.Metal, rgb(108, 98, 90), NU)
			end
			for i = -1, 1 do
				k:bloc(e, base * CFrame.new(0, HAUT + 2.4, i * l / 3), V(8, 0.4, 1.6), M.Wood, rgb(94, 72, 54), NU)
			end
			-- Les gros blocs en relief, les fissures, la mousse et les réparations, des deux côtés
			for _, s in { -1, 1 } do
				local face = base * CFrame.Angles(0, s * pi / 2, 0) * CFrame.new(0, 0, -EP / 2)
				k:detail(e, face, if (numero + s) % 3 == 0 then "pan_mur_b" else "pan_mur", nil, V(l / 48, 1, 1), 3)
				if not dehors then
					local u = Maths.tirer(h)
					if u < 0.3 then
						k:detail(e, face * CFrame.new(Maths.tirer(h, -l * 0.3, l * 0.3), Maths.tirer(h, 60, 168), -0.9), "fissure", nil, V(1.2, Maths.tirer(h, 0.8, 1.5), 1))
					end
					if u > 0.45 then
						k:detail(e, face * CFrame.new(Maths.tirer(h, -l * 0.25, l * 0.25), Maths.tirer(h, 28, 120), -0.9), "mousse_mur", nil, V(Maths.tirer(h, 0.8, 1.3), Maths.tirer(h, 0.8, 1.6), 1))
					end
					if u > 0.8 then -- pierres plus claires : une brèche rebouchée
						k:bloc(e, face * CFrame.new(Maths.tirer(h, -8, 8), Maths.tirer(h, 24, 130), -0.5) * CFrame.Angles(0, 0, Maths.tirer(h, -0.1, 0.1)), V(Maths.tirer(h, 14, 22), Maths.tirer(h, 12, 20), 2.6), M.Brick, murClair:Lerp(rgb(170, 140, 118), 0.4), { coll = false, ombre = false, nom = "Reparation" })
					end
				end
			end
			if contrefort then
				for _, s in { -1, 1 } do
					k:bloc(e, CFrame.lookAt(a, b) * CFrame.new(s * (EP / 2 + 3), HAUT / 2 - 12, 0) * CFrame.Angles(0, 0, s * 0.03), V(12, HAUT + 14, 15), M.Limestone, murClair, { nom = "Contrefort" })
				end
			end
			-- En haut : torches, drapeaux, caisses, wagonnets
			if not dehors then
				local g = base * CFrame.new(0, HAUT + 2.3, 0)
				if numero % 3 == 0 then
					k:drapeau(e, (g * CFrame.new(-EP / 2 - 1.6, 0, 0)).Position, 26, 11, 6.5, if numero % 2 == 0 then rgb(150, 34, 36) else rgb(38, 40, 48))
				elseif numero % 3 == 1 then
					k:modele(e, g * CFrame.new(EP / 2 - 3, 0, Maths.tirer(h, -14, 14)) * CFrame.Angles(0, Maths.tirer(h, 0, 3), 0), if numero % 2 == 0 then "caisse" else "tonneau")
				elseif numero % 4 == 0 then
					k:modele(e, g * CFrame.new(0, 0.4, Maths.tirer(h, -12, 12)), "wagonnet")
				end
				if numero % 2 == 0 then
					k:torche(e, g * CFrame.new(-EP / 2 - 0.4, 3, 6) * CFrame.Angles(0, -pi / 2, 0))
				end
				local p, w = (base * CFrame.new(-7, HAUT + 2.3, l / 2)).Position, (base * CFrame.new(-7, HAUT + 2.3, -l / 2)).Position
				k:noter("garde", p.X, p.Y, p.Z, w.X, w.Y, w.Z)
			end
		end
		local pas = math.floor(R / 34)
		local debut = math.asin(46 / R) -- la porte occupe le bas de l'arc
		for i = 0, pas - 1 do
			for _, c in { -1, 1 } do
				local a0, a1 = debut + (pi / 2 - debut) * i / pas, debut + (pi / 2 - debut) * (i + 1) / pas
				pan(V(c * math.sin(a0) * R, 0, math.cos(a0) * R), V(c * math.sin(a1) * R, 0, math.cos(a1) * R), i > 0 and i % 2 == 0)
			end
		end
		for i = 0, 11 do
			for _, c in { -1, 1 } do
				pan(V(c * R, 0, -FOND * i / 12), V(c * R, 0, -FOND * (i + 1) / 12), i % 2 == 0)
			end
		end
		local ouvert = if canal then (canal :: number) + 8 else 0
		local nord = math.floor(R / 54)
		for i = 0, nord + 7 do -- le grand mur du nord continue bien au-delà de la ville
			for _, c in { -1, 1 } do
				local large = (R - ouvert) / nord
				local x0, x1 = ouvert + large * i, ouvert + large * (i + 1)
				if i >= nord then
					x0, x1 = R + (i - nord) * 74, R + (i + 1 - nord) * 74
				end
				pan(V(c * x0, 0, -FOND), V(c * x1, 0, -FOND), i % 2 == 0 and i > 0, i >= nord)
			end
		end
		-- Guérites à toit rouge et canons sur le chemin de ronde
		for i, s in { -1.35, -1.05, -0.75, -0.4, 0.4, 0.75, 1.05, 1.35 } do
			local n = V(math.sin(s), 0, math.cos(s))
			local g = k:dossier("Guerite", e)
			local cf = CFrame.lookAt(n * R, V(0, 0, 0)) + V(0, HAUT, 0)
			k:bloc(g, cf * CFrame.new(0, 9, 8), V(20, 16, 14), M.Limestone, murClair)
			for _, a in { 0, 180 } do
				k:coin(g, cf * CFrame.new(0, 21, 8) * CFrame.Angles(0, math.rad(a), 0) * CFrame.new(0, 0, -4.6), V(24, 8, 9.2), M.ClayRoofTiles, Kit.TUILES[1 + i % 3])
			end
		end
		for i = -9, 9 do
			if i ~= 0 then
				local s = i * 0.163
				local n = V(math.sin(s), 0, math.cos(s))
				k:modele(e, CFrame.lookAt(n * (R + 8), n * (R + 60)) + V(0, HAUT + 2.3, 0), "canon")
			end
		end
		for i = -4, 4 do
			if i ~= 0 then
				k:modele(e, CFrame.new(i * R / 4.6, HAUT + 2.3, -FOND - 8), "canon")
			end
		end

		-- 2. LA GRANDE PORTE DU SUD ------------------------------------------------------------------------
		do
			local g = k:dossier("Porte", nil, true)
			local lp, hp = 60, 112
			for _, c in { -1, 1 } do
				k:bloc(g, CFrame.new(c * 48, HAUT / 2 + 1, R), V(32, HAUT + 26, EP + 22), M.Limestone, murClair, { nom = "Tour", tag = "Obstacle" })
				for _, f in { 0, pi } do
					k:detail(g, CFrame.new(c * 48, 0, R) * CFrame.Angles(0, f, 0) * CFrame.new(0, 0, -EP / 2 - 11), "pan_mur_b", nil, V(32 / 48, 1, 1), 3)
				end
				k:bloc(g, CFrame.new(c * 48, HAUT + 15, R), V(37, 4, EP + 27), M.Limestone, P[3])
				for _, a in { 0, 180 } do
					k:coin(g, CFrame.new(c * 48, HAUT + 22, R) * CFrame.Angles(0, math.rad(a), 0) * CFrame.new(0, 0, -15), V(38, 10, 30), M.ClayRoofTiles, Kit.TUILES[2])
				end
				k:bloc(g, CFrame.new(c * 48, 12, R + 42), V(34, 24, 28), M.Limestone, P[1], { tag = "Obstacle", nom = "Poste" })
				for _, a in { 0, 180 } do
					k:coin(g, CFrame.new(c * 48, 28, R + 42) * CFrame.Angles(0, math.rad(a), 0) * CFrame.new(0, 0, -8), V(38, 8, 16), M.ClayRoofTiles, Kit.TUILES[1])
				end
				k:banniere(g, CFrame.new(c * 48, HAUT - 10, R - EP / 2 - 11.4), 18, 62)
				k:torche(g, CFrame.new(c * 33.4, 16, R - EP / 2 - 11.2))
				k:torche(g, CFrame.new(c * 62, 16, R - EP / 2 - 11.2))
				-- Les chaînes qui relèvent la herse
				for i = 0, 3 do
					k:detail(g, CFrame.new(c * 25, hp + 20 - i * 20, R - EP / 2 - 5), "chaine", nil, V(1.6, 1, 1.6))
				end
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
					for _, y in { 0.12, 0.32, 0.5, 0.68, 0.86 } do
						k:bloc(g, CFrame.new(c * 15.2, (hp + 20) * y, R + f * 4.6), V(28, 5, 1.4), M.Metal, rgb(66, 60, 56), NU)
						for i = 0, 4 do
							k:bloc(g, CFrame.new(c * (4 + i * 5.6), (hp + 20) * y, R + f * 5.5) * CFrame.Angles(0, 0, pi / 4), V(1.6, 1.6, 0.8), M.Metal, rgb(96, 88, 80), NU)
						end
					end
					for _, s in { 0.21, 0.41, 0.59, 0.77 } do
						k:bloc(g, CFrame.new(c * 15.2, (hp + 20) * s, R + f * 4.4) * CFrame.Angles(0, 0, c * (if s < 0.5 then 0.95 else -0.95)), V(3.4, 30, 1.2), M.Wood, rgb(74, 54, 42), NU)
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
				k:torche(g, CFrame.new(c * 21.2, y + 5, z1 + 1.5))
				k:modele(g, CFrame.new(c * 17, y + 0.8, z0 - 4) * CFrame.Angles(0, c, 0), if c == 1 then "caisse" else "tonneau")
			end
		end

		-- 3. LE CANAL, SES QUAIS, SES PONTS ET LE PORT -----------------------------------------------------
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
				quai(s * c0, -FOND0 - 16, 96)
				quai(s * bassin, 96, 300)
				k:bloc(g, CFrame.new(s * (c0 + bassin) / 2, -8, 97), V(bassin - c0 + 6, 17, 5), M.Limestone, P[1])
				for z = -FOND0 + 40, 80, 46 do
					Cite.arbre(k, V(s * (c0 + 11), 0, z), if (z // 46) % 3 == 0 then "saule" else "hetre", Maths.tirer(h, 0.7, 0.9))
					k:modele(nil, CFrame.new(s * (c0 + 7), 0, z + 22) * CFrame.Angles(0, s * pi / 2, 0), if (z // 46) % 2 == 0 then "banc" else "lampadaire")
				end
				-- Pontons et barques
				for i = 0, 1 do
					local z = 140 + i * 78
					local m = k:dossier("Ponton", g)
					k:bloc(m, CFrame.new(s * (bassin - 8), -1.6, z), V(17, 1.4, 12), M.WoodPlanks, rgb(140, 108, 76))
					for _, u in { -1, 1 } do
						k:cyl(m, CFrame.new(s * (bassin - 15), -5, z + u * 5), 1.6, 12, M.Wood, Kit.BOIS)
					end
					k:barque(CFrame.new(s * (bassin - 24), EAU + 0.2, z + 14) * CFrame.Angles(0, s * 0.12, 0))
					k:barque(CFrame.new(s * (bassin - 17), EAU + 0.2, z + 40) * CFrame.Angles(0, s * -0.2, 0))
					for n = 0, 3 do
						k:modele(m, CFrame.new(s * (bassin + 6 + n * 4), 0, z - 8 + (n % 2) * 5) * CFrame.Angles(0, n, 0), if n % 2 == 0 then "tonneau" else "caisse")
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
				k:modele(nil, CFrame.new(-(bassin + 12 + (i % 3) * 5), if i > 7 then 4 else 0, 226 + (i % 4) * 5) * CFrame.Angles(0, i * 0.7, 0), if i % 4 == 0 then "sacs" else "caisse")
			end
			-- La rivière du nord : ponts de pierre, roseaux, saules et barques
			for _, z in q.ponts2 or {} do
				local x, l = lit(z), c0 + 34
				k:pont(nil, V(x - l, H(x - l, z) + 2, z), V(x + l, H(x + l, z) + 2, z), 20, 4, P[2])
			end
			for z = -FOND + 40, -FOND0 - 44, 34 do
				for _, s in { -1, 1 } do
					local x = lit(z) + s * (c0 + 15)
					for n = 1, 2 do
						local rx, rz = x + Maths.tirer(h, -2, 3) * s, z + Maths.tirer(h, -15, 15)
						k:modele(nil, CFrame.new(rx, math.max(H(rx, rz), EAU - 2), rz) * CFrame.Angles(0, n * 2, 0), "roseau", { k = Maths.tirer(h, 0.9, 1.3) })
					end
					if Maths.tirer(h) < 0.45 then
						local ax = lit(z) + s * (c0 + 40)
						Cite.arbre(k, V(ax, H(ax, z), z), if Maths.tirer(h) < 0.7 then "saule" else "bouleau", Maths.tirer(h, 0.9, 1.35))
					elseif Maths.tirer(h) < 0.3 then
						local ax = lit(z) + s * (c0 + 22)
						k:modele(nil, CFrame.new(ax, H(ax, z), z) * CFrame.Angles(0, z, 0), "rocher", { k = Maths.tirer(h, 0.8, 1.8) })
					end
				end
			end
			k:barque(CFrame.new(lit(-520) + 8, EAU + 0.2, -520) * CFrame.Angles(0, 0.5, 0))
			-- Portes d'eau : la grande dans le mur du nord
			local n = k:dossier("PorteEau", nil, true)
			for _, s in { -1, 1 } do
				k:bloc(n, CFrame.new(s * (c0 + 20), HAUT / 2 + 4, -FOND), V(26, HAUT + 34, EP + 16), M.Limestone, murClair, { tag = "Obstacle" })
				k:detail(n, CFrame.new(s * (c0 + 20), 0, -FOND + EP / 2 + 8) * CFrame.Angles(0, pi, 0), "pan_mur_b", nil, V(26 / 48, 1, 1), 3)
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

		-- 4. LE VIEUX REMPART --------------------------------------------------------------------------------
		-- Trois fois moins haut, ouvert à chaque grande rue ; des morceaux sont tombés.
		if q.vieuxMur then
			local ruine: number = q.vieuxMur
			local g0 = k:dossier("VieuxRempart", nil, true)
			local vieux = mur:Lerp(rgb(150, 138, 118), 0.45)
			local function passe(p: Vector3): boolean
				if canal and math.abs(p.X) < (canal :: number) + 26 and p.Z < 0 then
					return true
				elseif math.abs(p.X) < 62 and p.Z > 0 then
					return true
				end
				if p.Z > 0 then
					local a = math.atan2(p.Z, -p.X)
					for _, liste in { q.rayons, rayons2 } do
						for _, ra in liste do
							if math.abs(Maths.ecartAngle(a, math.rad(ra))) * R0 < 44 then
								return true
							end
						end
					end
				elseif p.Z > -FOND0 + 20 then
					for _, zr in q.traverses do
						if math.abs(p.Z - zr) < 44 then
							return true
						end
					end
				else
					for _, x in q.portes0 or { -230, 230 } do
						if math.abs(p.X - x) < 46 then
							return true
						end
					end
				end
				return false
			end
			local points: { Vector3 } = {}
			for z = -FOND0, -1, 33 do
				table.insert(points, V(-R0, 0, z))
			end
			local n = math.floor(pi * R0 / 34)
			for i = 0, n do
				local a = pi * i / n
				table.insert(points, V(-math.cos(a) * R0, 0, math.sin(a) * R0))
			end
			for z = -33, -FOND0, -33 do
				table.insert(points, V(R0, 0, z))
			end
			for x = R0 - 34, -R0, -34 do
				table.insert(points, V(x, 0, -FOND0))
			end
			table.insert(points, V(-R0, 0, -FOND0))
			local avant = true
			for i = 1, #points - 1 do
				local a, b = points[i], points[i + 1]
				local milieu = (a + b) / 2
				local ferme = passe(milieu)
				if ferme ~= avant then -- une tour de chaque côté des ouvertures
					local p = if ferme then a else b
					k:tour(g0, CFrame.new(p.X, H(p.X, p.Z), p.Z), 19, Maths.tirer(h, 58, 74), vieux, if Maths.tirer(h) < 0.6 then Maths.choisir(h, Kit.TUILES) else nil)
				end
				avant = ferme
				if not ferme then
					local base = CFrame.lookAt(milieu, b)
					local y = H(milieu.X, milieu.Z)
					local haut = if Maths.tirer(h) < ruine then Maths.tirer(h, 12, 34) else 46
					local l = (b - a).Magnitude
					k:bloc(g0, base * CFrame.new(0, y + haut / 2 - 5, 0), V(11, haut + 10, l + 1.4), M.Limestone, vieux, { nom = "VieuxMur", tag = "Obstacle" })
					k:detail(g0, (base + V(0, y, 0)) * CFrame.Angles(0, -pi / 2, 0) * CFrame.new(0, 0, -5.5), "pan_mur", nil, V(l / 48, haut / 60, 0.7), 1)
					k:detail(g0, (base + V(0, y, 0)) * CFrame.Angles(0, pi / 2, 0) * CFrame.new(0, 0, -5.5), "pan_mur_b", nil, V(l / 48, haut / 60, 0.7), 1)
					if haut == 46 then
						k:bloc(g0, base * CFrame.new(0, y + haut + 0.4, 0), V(14, 2, l + 1.6), M.Limestone, vieux:Lerp(rgb(214, 204, 182), 0.4), { nom = "Chemin" })
						for j = -1, 1 do
							for _, s in { -1, 1 } do
								k:bloc(g0, base * CFrame.new(s * 6, y + haut + 3.4, j * l / 3), V(1.8, 4.4, l / 5.4), M.Limestone, vieux, { nom = "Creneau", ombre = false })
							end
						end
					else
						k:bloc(g0, base * CFrame.new(1, y + haut + 1, l * 0.2) * CFrame.Angles(0.1, 0.1, 0.12), V(8, 7, l * 0.36), M.Limestone, vieux)
						for _ = 1, 3 do
							local gx, gz = milieu.X + Maths.tirer(h, -19, 19), milieu.Z + Maths.tirer(h, -19, 19)
							k:bloc(g0, CFrame.new(gx, H(gx, gz) + 1.6, gz) * CFrame.Angles(Maths.tirer(h, 0, 3), Maths.tirer(h, 0, 3), 0), V(Maths.tirer(h, 5, 10), Maths.tirer(h, 4, 7), Maths.tirer(h, 4, 8)), M.Limestone, vieux)
						end
					end
					if Maths.tirer(h) < 0.4 then
						k:detail(g0, (base + V(0, y, 0)) * CFrame.Angles(0, pi / 2, 0) * CFrame.new(0, Maths.tirer(h, 20, 40), -6.2), "mousse_mur", nil, V(1, 0.9, 1))
					end
				end
			end
		end
		-- La vieille porte, au bout de l'avenue : c'est de sa terrasse qu'on part pour les raids
		do
			local g = k:dossier("VieillePorte", nil, true)
			local ton = mur:Lerp(rgb(160, 146, 124), 0.35)
			for _, c in { -1, 1 } do
				k:bloc(g, CFrame.new(c * 49, 50, R0), V(28, 116, 30), M.Limestone, ton, { nom = "Tour", tag = "Obstacle" })
				for _, f in { 0, pi } do
					k:detail(g, CFrame.new(c * 49, 0, R0) * CFrame.Angles(0, f, 0) * CFrame.new(0, 0, -15), "pan_mur_b", nil, V(28 / 48, 0.9, 1), 2)
					k:detail(g, CFrame.new(c * 49, 0, R0) * CFrame.Angles(0, f + pi / 2, 0) * CFrame.new(0, 0, -14), "pan_mur", nil, V(30 / 48, 0.9, 1), 2)
				end
				for _, f in { -1, 1 } do
					for i = -1, 1 do
						k:bloc(g, CFrame.new(c * 49 + i * 10, 110.6, R0 + f * 14), V(6, 6, 3), M.Limestone, ton)
					end
				end
				k:banniere(g, CFrame.new(c * 49, 92, R0 - 15.8), 13, 44)
				k:torche(g, CFrame.new(c * 49, 18, R0 - 15.4))
				k:drapeau(g, V(c * 60, 108, R0 + 10), 26, 13, 8, rgb(150, 34, 36))
			end
			k:bloc(g, CFrame.new(0, 98, R0), V(72, 16, 24), M.Limestone, ton, { nom = "Linteau" })
			for i = 0, 6 do
				local a = pi * (i + 0.5) / 7
				k:bloc(g, CFrame.new(math.cos(a) * 35, 72 + math.sin(a) * 22, R0) * CFrame.Angles(0, 0, a - pi / 2), V(15, 7, 25), M.Limestone, murClair, { nom = "Arc" })
			end
			k:bloc(g, CFrame.new(0, 107, R0 + 2), V(74, 2, 30), M.Limestone, murClair, { nom = "Terrasse" })
			k:bloc(g, CFrame.new(0, 106.6, R0 - 21), V(16, 1.6, 20), M.WoodPlanks, rgb(160, 120, 80), { nom = "Pointe" })
			for _, c in { -1, 1 } do
				k:barre(g, V(c * 6, 105.6, R0 - 29), V(c * 6, 92, R0 - 12), 1.6, M.Wood, rgb(98, 70, 50))
			end
			k:caisse(g, V(22, 108, R0 + 8), pi)
		end

		-- 5. LES RANGÉES DE MAISONS --------------------------------------------------------------------------
		local prof: number = q.prof
		local rang, r = 0, q.premiere :: number
		local total = 0
		while r < R - EP / 2 - prof * 0.6 - 20 do
			for cote = 0, 1 do
				local rr = r + cote * (prof + 1.5)
				local s, fin = 4, longueurU(rr)
				local a1, a2, a3 = "", "", ""
				while s < fin - 14 do
					local centre = pointU(rr, s + 14)
					local g = quartier(centre.X, centre.Z)
					if g == "marche" then
						g = "ville"
					end
					local liste = MAISONS[g]
					if not liste then
						s += 24 -- champs, forêt, parc : rien n'est aligné ici
						continue
					end
					local nom = Maths.choisir(h, liste)
					for _ = 1, 8 do
						if nom ~= a1 and nom ~= a2 and nom ~= a3 then
							break
						end
						nom = Maths.choisir(h, liste)
					end
					if Maths.tirer(h) < (q.ruines or 0.02) then
						nom = Maths.choisir(h, { "ruine_a", "ruine_b", "ruine_c" })
					end
					local l, pm = k.emprise(nom)
					if string.sub(nom, 1, 5) == "ruine" then
						pm = prof -- les gravats débordent sur la rue
					end
					if pm > prof + 2.5 then
						s += 0.5
						continue
					end
					local p, n = pointU(rr, s + l / 2)
					if constructible(p.X, p.Z, l) then
						local vers = if cote == 0 then -n else n
						local tordu = if g == "pauvre" or g == "detruit" then Maths.tirer(h, -0.09, 0.09) else 0
						local ici = p + vers * ((prof - pm) / 2 - (if tordu ~= 0 then Maths.tirer(h, 0, 2.5) else 0))
						local y = H(ici.X, ici.Z)
						local cf = CFrame.lookAt(ici, ici + vers) * CFrame.Angles(0, tordu, 0) + V(0, y - 0.3, 0)
						local groupe = Palettes.Groupes[if nom == "chaumiere" or nom == "longere" or nom == "grange" then "campagne" else GROUPES[g]]
						k:modele(nil, cf, nom, { t = Maths.choisir(h, groupe) })
						total += 1
						a3, a2, a1 = a2, a1, nom
						-- Un ou deux objets contre la façade
						if Maths.tirer(h) < 0.5 and string.sub(nom, 1, 5) ~= "ruine" then
							local o = Maths.choisir(h, OBJETS[g])
							local place = cf * CFrame.new(Maths.tirer(h, -0.4, 0.4) * l, 0.3, -pm / 2 - (if o == "charrette" or o == "puits" then 7 elseif o == "lampadaire" then 5 else 3.4))
							local pp = place.Position
							k:modele(nil, place - V(0, pp.Y - H(pp.X, pp.Z), 0), o, { t = Maths.tirerEntier(h, 1, 5) })
						end
						s += l + (if g == "pauvre" or g == "detruit" then Maths.tirer(h, 2, 8) elseif Maths.tirer(h) < 0.14 then 9 else 0.8)
					else
						s += 8
					end
				end
			end
			-- La rue suivante : arbres, lampadaires et trajets des habitants
			local ra = r + prof * 1.5 + 1.5 + q.rue * 0.5
			if ra < R - 50 then
				local long = longueurU(ra)
				local avant: Vector3? = nil
				for i = 0, math.floor(long / 46) do
					local p = pointU(ra, math.min(long, i * 46))
					local g = quartier(p.X, p.Z)
					local bon = dedans(p.X, p.Z) > 30 and dansCanal(p.X, p.Z) > 8 and MAISONS[g] ~= nil and math.abs(dedans0(p.X, p.Z)) > 16
					if bon and avant and g ~= "detruit" then
						k:noter("rue", avant.X, avant.Z, p.X, p.Z)
					end
					avant = if bon then p else nil
					if bon and q.mails and i % 2 == 1 and rue(p.X, p.Z) > 22 and libre(p.X, p.Z, 6) then
						local face = CFrame.lookAt(p, pointU(ra + 10, math.min(long, i * 46))) + V(0, H(p.X, p.Z), 0)
						k:modele(nil, face * CFrame.new(0, 0, -11), "lampadaire")
						k:modele(nil, face * CFrame.new(9, 0, -9), "banc")
						k:modele(nil, face * CFrame.new(-9, 0, 9) * CFrame.Angles(0, pi, 0), "banc")
						for n = -1, 1 do
							k:modele(nil, face * CFrame.new(n * 13, -0.2, 0) * CFrame.Angles(0, n + i, 0), "buisson", { k = 1.3, t = 1 + (i + n) % 6 })
						end
					end
					if bon and Maths.tirer(h) < q.arbres then
						local lateral = if q.mails then Maths.tirer(h, -2, 2) else Maths.tirer(h, 0.2, 0.36) * q.rue * (if i % 2 == 0 then 1 else -1)
						local t = pointU(ra + lateral, math.min(long, i * 46 + Maths.tirer(h, -12, 12)))
						if libre(t.X, t.Z, 4) and rue(t.X, t.Z) > 16 then
							Cite.arbre(k, V(t.X, H(t.X, t.Z), t.Z), Maths.choisir(h, ARBRES[g] or ARBRES.ville), Maths.tirer(h, 0.75, 1.1) * (if q.mails then 1.35 else 1))
						end
					end
				end
			end
			r += prof * 2 + 1.5 + q.rue
			rang += 1
		end
		Map.maisons = total

		-- Le boulevard qui fait le tour de la vieille ville : arbres, bancs, lanternes, quelques étals
		do
			local rb = R0 + 24
			local long = longueurU(rb)
			for i = 0, math.floor(long / 30) do
				local p, n = pointU(rb, i * 30)
				local g = quartier(p.X, p.Z)
				if p.Z > -FOND0 - 30 and p.Z < R0 + 40 and math.abs(p.X) > 84 and rue(p.X, p.Z) > 17 and dansCanal(p.X, p.Z) > 30 and libre(p.X, p.Z, 4) then
					local face = CFrame.lookAt(p, p + n) + V(0, H(p.X, p.Z), 0)
					local u = i % 5
					if g == "detruit" then
						k:modele(nil, face, if u < 2 then "mort" elseif u == 2 then "rocher" else "caisse", { k = 1.2 })
					elseif u == 0 or u == 3 then
						Cite.arbre(k, face.Position, Maths.choisir(h, ARBRES[g] or { "chene", "hetre" }), Maths.tirer(h, 1.05, 1.4))
					elseif u == 1 then
						k:modele(nil, face, "lampadaire")
					elseif u == 2 then
						k:modele(nil, face, if MAISONS[g] then "banc" else "bois_empile")
					elseif MAISONS[g] and i % 10 == 4 then
						k:modele(nil, face, if i % 20 == 4 then "etal" else "etal_b", { t = 1 + i % 6 })
						local m = (face * CFrame.new(0, 0, 3.4)).Position
						k:noter("etal", m.X, m.Z, (select(2, face:ToEulerAnglesYXZ())))
					else
						k:modele(nil, face, "charrette")
					end
				end
			end
		end

		-- 6. LA GRANDE AVENUE, DE LA VIEILLE PORTE À LA GRANDE PORTE -----------------------------------------
		do
			local za, zb = R0 + 40, R - 110
			local centre = (R0 + R) / 2
			for i = 0, math.floor((zb - za) / 44) do
				local z = za + i * 44
				for _, s in { -1, 1 } do
					if math.abs(z - centre) > 92 then
						if i % 2 == 0 then
							Cite.arbre(k, V(s * 44, H(s * 44, z), z), if i % 4 == 0 then "chene" else "hetre", Maths.tirer(h, 0.95, 1.2))
						else
							k:modele(nil, CFrame.new(s * 40, H(s * 40, z), z) * CFrame.Angles(0, s * pi / 2, 0), "lampadaire")
							k:modele(nil, CFrame.new(s * 46, H(s * 46, z), z) * CFrame.Angles(0, s * pi / 2, 0), "banc")
						end
					end
				end
				k:noter("rue", 24, z, 24, z + 44, -24, z, -24, z + 44)
			end
			-- L'esplanade : une grande place dégagée, assez large pour un raid
			k:modele(nil, CFrame.new(0, 0, centre), "fontaine", { k = 1.5 })
			for i = 0, 11 do
				local a = i / 12 * pi * 2 + 0.26
				local x, z = math.cos(a) * 96, centre + math.sin(a) * 96
				if math.abs(x) > 30 then
					local m = k:dossier("Mat", nil)
					k:bloc(m, CFrame.new(x, H(x, z) + 30, z), V(2.6, 64, 2.6), M.Wood, Kit.BOIS, { tag = "Obstacle", nom = "Mat" })
					k:drapeau(m, V(x, H(x, z) + 34, z), 28, 14, 9, if i % 2 == 0 then rgb(150, 34, 36) else rgb(36, 46, 66))
				end
			end
			k:noter("causerie", 20, centre + 22, -26, centre - 18, 30, centre - 30)
			k:noter("oiseau", -40, 0, centre + 30, 46, 0, centre - 34)
		end

		-- 7. LES CHAMPS, LA FORÊT, LE PARC, LES RUINES --------------------------------------------------------
		local couronne = Cite.couronne(k, Map, { R = R, R0 = R0, FOND = FOND, FOND0 = FOND0, h = h, H = H, dedans = dedans, dedans0 = dedans0, quartier = quartier, rue = rue, libre = libre, dansCanal = dansCanal, champ = champ })
		Map.couronne = couronne

		-- 8. BÂTIMENTS PROPRES À CHAQUE VILLE ------------------------------------------------------------------
		q.decor(k, Map, { R = R, R0 = R0, FOND = FOND0, HAUT = HAUT, h = h, H = H, pointU = pointU, longueurU = longueurU, libre = libre, quartier = quartier })

		-- 9. LA CAMPAGNE AUTOUR DU MUR ------------------------------------------------------------------------
		for _ = 1, 210 do
			local a, d = Maths.tirer(h, 0, pi * 2), Maths.tirer(h, R + 46, R + 420)
			local x, z = math.sin(a) * d, math.cos(a) * d
			if dedans(x, z) < -46 and math.abs(x) > 26 and dansCanal(x, z) > 30 and math.abs(z + FOND) > 40 then
				local u = Maths.tirer(h)
				local p = V(x, H(x, z) - 0.4, z)
				if u < 0.5 or d > R + 260 then
					Cite.arbre(k, p, "sapin", Maths.tirer(h, 1.1, 1.9))
				elseif u < 0.86 then
					Cite.arbre(k, p, Maths.choisir(h, { "chene", "hetre", "peuplier", "bouleau" }), Maths.tirer(h, 1, 1.5))
				else
					k:modele(nil, CFrame.new(p) * CFrame.Angles(0, u * 40, 0), if u < 0.93 then "rocher" else "rocher_b", { k = Maths.tirer(h, 1.5, 3) })
				end
			end
		end
		for i, c in { { -R - 170, 300 }, { R + 160, 260 }, { -480, R - 60 }, { 520, R - 90 } } do
			for j = 0, 4 do
				local x, z = c[1] + (j % 2) * 46, c[2] + math.floor(j / 2) * 42
				if dedans(x, z) < -30 then
					k:modele(nil, CFrame.new(x, H(x, z) - 0.6, z) * CFrame.Angles(0, i + j * 0.9, 0), ({ "chaumiere", "longere", "grange", "chaumiere", "longue" })[j + 1], { t = 16 + (i + j) % 3 })
				end
			end
		end

		-- 10. RAVITAILLEMENT : sur le mur, sur les places et sur le port ----------------------------------------
		for _, s in { -1.4, -1, -0.5, -0.1, 0.5, 1, 1.4 } do
			k:caisse(nil, V(math.sin(s) * R, HAUT + 2.4, math.cos(s) * R), s)
		end
		for _, x in { -0.72, -0.3, 0.3, 0.72 } do
			k:caisse(nil, V(x * R, HAUT + 2.4, -FOND), pi)
		end
		for _, p in q.caisses do
			k:caisse(nil, V(p.X, p.Y + H(p.X, p.Z), p.Z), p.X)
		end
		Alentours.construire(k, Map)
		return k:ranger()
	end
	return Map
end

-- La couronne : tout ce qui n'est pas aligné en rues. Parcourt une grille et remplit chaque case selon son quartier.
function Cite.couronne(k: any, Map: any, o: any): any
	local h, H = o.h, o.H
	local R, FOND = o.R, o.FOND
	local pris: { { number } } = {}
	local function place(x: number, z: number, r: number): boolean
		for _, p in pris do
			local dx, dz = x - p[1], z - p[2]
			if dx * dx + dz * dz < (r + p[3]) ^ 2 then
				return false
			end
		end
		return o.libre(x, z, r)
	end
	local function poser(nom: string, x: number, z: number, a: number, q: any?): Model
		return k:modele(nil, CFrame.new(x, H(x, z) - 0.3, z) * CFrame.Angles(0, a, 0), nom, q)
	end
	local compte = { fermes = 0, geants = 0, ruines = 0 }

	-- Fermes, d'abord : elles prennent la meilleure place.
	for _ = 1, 260 do
		local x, z = Maths.tirer(h, -R, R), Maths.tirer(h, -FOND, R)
		if o.quartier(x, z) == "champs" and o.dedans(x, z) > 100 and o.dedans0(x, z) < -110 and o.dansCanal(x, z) > 96 and o.rue(x, z) > 56 and place(x, z, 62) and compte.fermes < 5 then
			compte.fermes += 1
			table.insert(pris, { x, z, 118 })
			local base = CFrame.new(x, 0, z) * CFrame.Angles(0, Maths.tirer(h, 0, 6.28), 0)
			local function la(nom: string, dx: number, dz: number, a: number, t: number?, e: number?)
				local p = (base * CFrame.new(dx, 0, dz)).Position
				local lacet = select(2, base:ToEulerAnglesYXZ())
				poser(nom, p.X, p.Z, lacet + a, { t = t, k = e })
			end
			local t = 16 + compte.fermes % 3
			la("longere", 0, 30, 0, t)
			la("grange", -40, -4, pi / 2, t)
			la("puits", 14, 4, 0.4, t)
			la("charrette_foin", -12, -14, 0.8)
			la("abreuvoir", 24, -14, 0.2)
			la("bois_empile", 24, 22, pi / 2)
			la("foin", 34, 2, 0)
			la("foin", 42, 10, 1)
			la("tonneau", -16, 16, 0)
			for i = 0, 5 do
				la("cloture", -20 + i * 10, -34, 0)
				if i < 5 then
					la("cloture", 45, -29 + i * 10, pi / 2)
				end
			end
			local arbre = (base * CFrame.new(-30, 0, 34)).Position
			Cite.arbre(k, V(arbre.X, H(arbre.X, arbre.Z), arbre.Z), "chene", 1.6)
			local c = (base * CFrame.new(8, 0, -8)).Position
			k:noter("poule", c.X, c.Z)
			local v = (base * CFrame.new(26, 0, -6)).Position
			k:noter("cheval", v.X, v.Z, x)
			local m = (base * CFrame.new(10, 0, -62)).Position
			k:noter("mouton", m.X, m.Z)
			k:noter("causerie", c.X + 12, c.Z)
			if compte.fermes % 2 == 1 then
				local w = (base * CFrame.new(78, 0, 40)).Position
				if o.libre(w.X, w.Z, 24) and o.dedans(w.X, w.Z) > 40 then
					k:moulin(nil, CFrame.new(w.X, H(w.X, w.Z), w.Z) * CFrame.Angles(0, Maths.tirer(h, 0, 6), 0), 92, 52)
					table.insert(pris, { w.X, w.Z, 30 })
				end
			end
		end
	end

	-- Puis une grille de 30 studs.
	for gx = -R, R, 30 do
		for gz = -FOND, R, 30 do
			local x, z = gx + Maths.tirer(h, -13, 13), gz + Maths.tirer(h, -13, 13)
			local g = o.quartier(x, z)
			if o.dedans(x, z) < 26 or o.dedans0(x, z) > -22 or o.dansCanal(x, z) < 40 then
				continue
			end
			local v = o.rue(x, z)
			local u = Maths.tirer(h)
			if g == "foret" then
				-- Troncs géants, espacés pour voler entre eux
				if v > 32 and place(x, z, 44) and o.dedans(x, z) > 44 then
					table.insert(pris, { x, z, 48 })
					compte.geants += 1
					Cite.arbre(k, V(x, H(x, z) - 1.5, z), "geant", Maths.tirer(h, 0.86, 1.14))
				elseif v > 12 and place(x, z, -14) and u < 0.5 then
					if u < 0.14 then
						poser("rocher", x, z, u * 30, { k = Maths.tirer(h, 1, 2.6) })
					elseif u < 0.24 then
						poser("souche", x, z, u * 30, { k = Maths.tirer(h, 1, 1.7) })
					elseif u < 0.36 then
						Cite.arbre(k, V(x, H(x, z) - 0.4, z), "sapin", Maths.tirer(h, 0.8, 1.5))
					else
						poser("buisson", x, z, u * 30, { k = Maths.tirer(h, 1, 1.8), t = Maths.tirerEntier(h, 1, 6) })
					end
				end
			elseif g == "champs" then
				local quoi, bord = o.champ(x, z)
				if v < 22 and v > 11 and u < 0.62 and place(x, z, 6) then
					-- Les allées de peupliers le long des chemins : on passe de l'un à l'autre au câble
					Cite.arbre(k, V(x, H(x, z) - 0.4, z), "peuplier", Maths.tirer(h, 1.3, 1.9))
				elseif v > 24 and bord < 14 and u < 0.42 and place(x, z, 0) then
					if u < 0.16 then
						poser("buisson", x, z, u * 40, { k = Maths.tirer(h, 1.2, 2), t = Maths.tirerEntier(h, 1, 6) })
					elseif u < 0.3 then
						Cite.arbre(k, V(x, H(x, z) - 0.4, z), Maths.choisir(h, { "chene", "hetre", "peuplier" }), Maths.tirer(h, 1.1, 1.8))
					else
						for i = 0, 2 do
							poser("cloture", x + i * 9.6 * 0.94, z - i * 9.6 * 0.34, 0.347)
						end
					end
				elseif v > 24 and quoi == "ble" and u < 0.1 and place(x, z, 0) then
					poser("foin", x, z, u * 60)
				elseif v > 24 and quoi == "pre" and u < 0.05 and place(x, z, 0) then
					k:noter("mouton", x, z)
				elseif v > 24 and quoi == "pre" and u < 0.08 and place(x, z, 0) then
					k:noter("cheval", x, z, u * 90)
				end
			elseif g == "parc" then
				if v > 16 and u < 0.34 and place(x, z, 10) then
					table.insert(pris, { x, z, 10 })
					Cite.arbre(k, V(x, H(x, z) - 0.4, z), Maths.choisir(h, { "chene", "hetre", "bouleau", "peuplier", "chene" }), Maths.tirer(h, 1.2, 2))
				elseif v > 8 and u < 0.62 and place(x, z, 2) then
					poser(if u < 0.44 then "buisson" elseif u < 0.52 then "banc" elseif u < 0.57 then "lampadaire" else "rocher_b", x, z, u * 40, { t = Maths.tirerEntier(h, 1, 6) })
				elseif u > 0.95 and place(x, z, 4) then
					k:noter("causerie", x, z)
				elseif u > 0.92 then
					k:noter("oiseau", x, H(x, z), z)
				end
			elseif g == "detruit" then
				if v > 14 and u < 0.2 and place(x, z, 0) then
					compte.ruines += 1
					local m = k:dossier("Gravats", nil)
					for i = 1, 5 do
						local a, d = i * 2.4 + u * 9, Maths.tirer(h, 1, 9)
						local px, pz = x + math.cos(a) * d, z + math.sin(a) * d
						if i < 4 then
							k:bloc(m, CFrame.new(px, H(px, pz) + 0.6, pz) * CFrame.Angles(Maths.tirer(h, 0, 3), a, Maths.tirer(h, 0, 3)), V(Maths.tirer(h, 3, 7), Maths.tirer(h, 2, 5), Maths.tirer(h, 3, 6)), if i == 3 then M.Brick else M.Limestone, if i == 3 then rgb(138, 88, 70) else rgb(168, 158, 142))
						else
							k:bloc(m, CFrame.new(px, H(px, pz) + 3, pz) * CFrame.Angles(Maths.tirer(h, -0.7, 0.7), a, 0), V(1, 1, Maths.tirer(h, 12, 20)), M.Wood, rgb(58, 46, 40), { coll = false })
						end
					end
					if u < 0.07 then
						k:bloc(m, CFrame.new(x, H(x, z) + 2, z), V(3, 0.6, 3), M.Slate, rgb(40, 36, 36), { coll = false, ombre = false, tag = "Fumee", nom = "Brasier" })
					end
				end
			elseif v > 16 and v < 30 and u < 0.05 and place(x, z, 4) and o.dedans(x, z) > 44 then
				poser("lampadaire", x, z, u * 60)
			end
		end
	end
	return compte
end

-- Le marché : des étals serrés, des marchands et des clients. Les étals se font face deux par deux.
function Cite.marche(k: any, H: any, centre: Vector3, nx: number, nz: number, angle: number?)
	local h = k.h
	local base = CFrame.new(centre) * CFrame.Angles(0, angle or 0, 0)
	for i = 0, nx - 1 do
		for j = 0, nz - 1 do
			local dos = j % 2 == 0
			local cf = base * CFrame.new((i - (nx - 1) / 2) * 15, 0, (j - (nz - 1) / 2) * 13) * CFrame.Angles(0, if dos then pi else 0, 0)
			local p = cf.Position
			local sol = H(p.X, p.Z)
			k:modele(nil, cf + V(0, sol, 0), if (i + j) % 2 == 0 then "etal" else "etal_b", { t = Maths.tirerEntier(h, 1, 6) })
			local m = (cf * CFrame.new(0, 0, 3.4)).Position
			local lacet = select(2, cf:ToEulerAnglesYXZ())
			k:noter("etal", m.X, m.Z, lacet)
			if (i + j) % 3 == 0 then
				k:modele(nil, cf * CFrame.new(6.6, sol, 1) * CFrame.Angles(0, i, 0), Maths.choisir(h, { "tonneau", "caisse", "sacs" }))
			end
		end
		local a, b = (base * CFrame.new((i - (nx - 1) / 2) * 15 + 7, 0, -nz * 6.5)).Position, (base * CFrame.new((i - (nx - 1) / 2) * 15 + 7, 0, nz * 6.5)).Position
		k:noter("rue", a.X, a.Z, b.X, b.Z)
	end
	local c = (base * CFrame.new(nx * 8.4, 0, 4)).Position
	k:noter("causerie", c.X, c.Z)
	k:noter("poule", c.X, c.Z + 14)
	k:noter("oiseau", c.X, H(c.X, c.Z), c.Z - 14)
	k:modele(nil, CFrame.new(c.X + 10, H(c.X + 10, c.Z), c.Z) * CFrame.Angles(0, 1, 0), "charrette")
	k:noter("cheval", c.X + 16, c.Z + 8, 1)
end

-- L'église : entrée vers -Z, on peut y entrer. `k` plus grand que 1 la rend plus haute.
function Cite.eglise(k: any, H: any, cf: CFrame, taille: number?)
	local p = cf.Position
	k:modele(nil, cf + V(0, H(p.X, p.Z), 0), "eglise", { t = 19, k = taille, persistant = true })
	local a = (cf * CFrame.new(0, 0, -84)).Position
	k:noter("causerie", a.X, a.Z)
	k:noter("oiseau", a.X + 18, H(a.X, a.Z), a.Z)
end

-- La caserne et sa cour d'entraînement. Façade vers -Z : la cour est devant.
function Cite.caserne(k: any, H: any, cf: CFrame, t: number?)
	local base = cf + V(0, H(cf.X, cf.Z), 0)
	local lacet = select(2, cf:ToEulerAnglesYXZ())
	k:modele(nil, base, "caserne", { t = t or 20, persistant = true })
	local g = k:dossier("Cour", nil)
	k:bloc(g, base * CFrame.new(0, -0.3, -64), V(120, 0.9, 84), M.Sand, rgb(196, 172, 132), { nom = "Cour" })
	for i = 0, 9 do -- poteaux d'entraînement
		local p = base * CFrame.new(-34 + (i % 5) * 13, 0, -70 - math.floor(i / 5) * 20)
		k:bloc(g, p * CFrame.new(0, 4, 0), V(1.2, 8, 1.2), M.Wood, k.BOIS)
		k:bloc(g, p * CFrame.new(0, 6, 0), V(6, 1, 1), M.Wood, k.BOIS)
	end
	-- Tour de guet
	local tour = base * CFrame.new(48, 0, -88)
	for _, s in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		k:barre(g, (tour * CFrame.new(s[1] * 6, 0, s[2] * 6)).Position, (tour * CFrame.new(s[1] * 3.4, 46, s[2] * 3.4)).Position, 1.6, M.Wood, k.BOIS)
	end
	k:bloc(g, tour * CFrame.new(0, 46, 0), V(13, 1.4, 13), M.WoodPlanks, rgb(140, 104, 72))
	k:bloc(g, tour * CFrame.new(0, 56, 0), V(14, 1.4, 14), M.WoodPlanks, rgb(120, 84, 58))
	for _, s in { -1, 1 } do
		k:bloc(g, tour * CFrame.new(s * 5.6, 51, 0), V(1, 9, 1), M.Wood, k.BOIS)
	end
	for i, x in ({ { "canon", -50, -96, 0 }, { "canon", -38, -98, 0.1 }, { "caisse", 40, -30, 0.4 }, { "caisse", 44, -34, 1 }, { "tonneau", 38, -35, 0 }, { "charrette", 52, -48, 2 }, { "abreuvoir", -54, -40, pi / 2 }, { "foin", -56, -56, 0 }, { "bois_empile", -52, -26, 0 }, { "wagonnet", 30, -96, 1 } } :: { { any } }) do
		k:modele(g, base * CFrame.new(x[2], 0.1, x[3]) * CFrame.Angles(0, x[4], 0), x[1], { t = i })
	end
	local v, w = (base * CFrame.new(-46, 0, -46)).Position, (base * CFrame.new(10, 0, -40)).Position
	k:noter("cheval", v.X, v.Z, lacet, v.X + 5, v.Z + 4, lacet)
	k:noter("causerie", w.X, w.Z)
	local a, b = (base * CFrame.new(-56, 0, -104)).Position, (base * CFrame.new(56, 0, -104)).Position
	k:noter("garde", a.X, H(a.X, a.Z), a.Z, b.X, H(b.X, b.Z), b.Z)
	for _, s in { -1, 1 } do
		local p = (base * CFrame.new(s * 58, 0, -106)).Position
		k:drapeau(g, p, 40, 14, 9, rgb(150, 34, 36))
	end
	local c = (base * CFrame.new(18, 0.2, -34)).Position
	k:caisse(g, c, lacet)
end

-- Aile de grand bâtiment : long corps à deux étages et toit à deux pentes. Façade vers -Z.
function Cite.aile(k: any, g: Instance, cf: CFrame, l: number, p: number, haut: number, c: Color3, toit: Color3, mat: Enum.Material)
	k:bloc(g, cf * CFrame.new(0, haut / 2 - 2, 0), V(l, haut + 4, p), M.Limestone, c, { tag = "Obstacle", nom = "Aile" })
	for _, a in { 0, 180 } do
		k:coin(g, cf * CFrame.new(0, haut + 6, 0) * CFrame.Angles(0, math.rad(a), 0) * CFrame.new(0, 0, -(p + 4) / 4), V(l + 3, 12, (p + 4) / 2), mat, toit)
	end
	k:bloc(g, cf * CFrame.new(0, haut - 0.6, 0), V(l + 2.4, 1.8, p + 2.4), M.Limestone, c:Lerp(rgb(255, 255, 255), 0.25), { nom = "Corniche" })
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

-- Un village : des maisons autour d'une place, un puits, des étals, des habitants et des bêtes.
-- o : { n = maisons, rayon, modeles, palettes, marche = nombre d'étals, sans = angles à laisser libres }
function Cite.village(k: any, H: any, x0: number, z0: number, o: any)
	local h = k.h
	local avant = ""
	for i = 0, o.n - 1 do
		local couronne = if i >= o.n * 0.45 then 1 else 0
		local parTour = if couronne == 0 then math.ceil(o.n * 0.45) else o.n - math.ceil(o.n * 0.45)
		local rang = if couronne == 0 then i else i - math.ceil(o.n * 0.45)
		local a = rang / parTour * pi * 2 + couronne * 0.3 + Maths.tirer(h, -0.05, 0.05)
		local r = o.rayon * (0.52 + couronne * 0.48) + Maths.tirer(h, -5, 5)
		local x, z = x0 + math.cos(a) * r, z0 + math.sin(a) * r
		local nom = Maths.choisir(h, o.modeles)
		while nom == avant and #o.modeles > 1 do
			nom = Maths.choisir(h, o.modeles)
		end
		avant = nom
		if not (o.evite and o.evite(x, z)) then
			local cf = CFrame.lookAt(V(x, 0, z), V(x0, 0, z0)) * CFrame.Angles(0, Maths.tirer(h, -0.2, 0.2), 0)
			k:modele(nil, cf + V(0, H(x, z) - 0.6, 0), nom, { t = Maths.choisir(h, o.palettes) })
			local d = (cf * CFrame.new(Maths.tirer(h, -8, 8), 0, -17)).Position
			k:modele(nil, CFrame.new(d.X, H(d.X, d.Z), d.Z) * CFrame.Angles(0, a, 0), Maths.choisir(h, { "tonneau", "bois_empile", "caisse", "sacs", "pot", "banc", "charrette" }), { t = i % 5 + 1 })
		end
		local b = a + pi * 2 / parTour
		local w = r - 26
		if couronne == 1 or o.rayon * 0.52 > 40 then
			k:noter("rue", x0 + math.cos(a) * w, z0 + math.sin(a) * w, x0 + math.cos(b) * w, z0 + math.sin(b) * w)
		end
	end
	k:modele(nil, CFrame.new(x0, H(x0, z0), z0), o.centre or "puits", { t = o.palettes[1] })
	for i = 0, 5 do
		local a = i / 6 * pi * 2 + 0.4
		local x, z = x0 + math.cos(a) * o.rayon * 0.24, z0 + math.sin(a) * o.rayon * 0.24
		k:modele(nil, CFrame.new(x, H(x, z), z) * CFrame.Angles(0, -a, 0), if i % 2 == 0 then "lampadaire" else "banc")
	end
	if o.marche then
		Cite.marche(k, H, V(x0 + o.rayon * 0.2, 0, z0 - o.rayon * 0.16), o.marche, 1, 0.3)
	end
	k:noter("causerie", x0 - 12, z0 + 9)
	k:noter("poule", x0 + 16, z0 + 14)
	k:noter("chat", x0 - 20, z0 - 12)
	k:noter("cheval", x0 + 22, z0 - 6, 0.6)
	k:noter("oiseau", x0 - 6, H(x0, z0), z0 - 24)
end

return Cite
