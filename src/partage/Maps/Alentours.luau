--!strict
--!native
-- LES ALENTOURS : ce qui continue autour de chaque map, jusqu'à l'horizon.
-- Une seule description pour tout le monde : le serveur s'en sert pour le vrai sol, chaque joueur pour les arbres et le décor lointain.
-- Le centre de la map ne change pas : tout ce qui est ici commence au rayon `Map.bord`. Réglages : Config/MapConfig (parties 3 à 5).
local Vertige = script.Parent.Parent
local Maths = require(Vertige.Commun.Maths)
local C = require(Vertige.Config.MapConfig)
local Alentours = {}
local V = Vector3.new
local M = Enum.Material
local E = C.Etendue
local sqrt, abs, sin, cos, atan2, floor, max, min = math.sqrt, math.abs, math.sin, math.cos, math.atan2, math.floor, math.max, math.min
local doux, onde = Maths.doux, Maths.onde
local PI2 = math.pi * 2

function Alentours.hasard(i: number, j: number, n: number): number
	local x = sin(i * 12.9898 + j * 78.233 + n * 37.719) * 43758.5453
	return x - floor(x)
end
local hasard = Alentours.hasard

-- Ajoute les alentours à une map déjà décrite (hauteur, matiere, quartier).
-- o : { bord = rayon du centre, routes = angles des chemins, riviere = distance à la berge (négative dans l'eau), fond = son lit, lacs = où elle finit { x, z, rayon } }
function Alentours.etendre(Map: any, o: any): any
	local P = C.Paysages[Map.id]
	local g: number = Map.graine
	local bord: number = o.bord
	local limite = bord + E.Alentours
	Map.bord, Map.limite = bord, limite
	Map.taille = math.ceil((limite + E.Derriere) / 256) * 512
	Map.paysage = P

	-- Les routes : quelques chemins qui s'éloignent en ondulant, et un grand tour qui les relie.
	local routes: { number } = o.routes
	local tour = bord + E.Alentours * 0.42
	local function chemin(x: number, z: number, r: number, a: number): number
		local d = abs(r - tour - onde(x, z, 620, g + 4) * 190)
		for k, ar in routes do
			local ici = ar + sin((r - bord) / 520 + k * 1.7) * 0.055 * doux((r - bord) / 500)
			local e = (a - ici + math.pi) % PI2 - math.pi
			if abs(e) < 1.2 then
				d = min(d, abs(e) * r)
			end
		end
		return d
	end

	-- Les fermes, posées près des chemins : { x, z, rayon, angle }.
	local fermes: { { number } } = {}
	for i = 1, P.fermes do
		local a = i / P.fermes * PI2 + hasard(i, g, 1) * 0.5
		local r = bord + E.Alentours * (0.2 + 0.62 * ((i * 0.618 + hasard(i, g, 2) * 0.2) % 1))
		local mieux, mx, mz = math.huge, 0, 0
		for k = -10, 10 do -- on la rapproche du chemin le plus proche, sans la poser dessus
			local b = a + k * 0.035
			local x, z = cos(b) * r, sin(b) * r
			local d = abs(chemin(x, z, r, b) - 74)
			if o.riviere and o.riviere(x, z) < 260 then
				d += 1000
			end
			if d < mieux then
				mieux, mx, mz = d, x, z
			end
		end
		table.insert(fermes, { mx, mz, 96, hasard(i, g, 3) * PI2 })
	end
	Map.fermes = fermes
	local function ferme(x: number, z: number): number
		local d = math.huge
		for _, f in fermes do
			local dx, dz = x - f[1], z - f[2]
			d = min(d, sqrt(dx * dx + dz * dz) - f[3])
		end
		return d
	end

	-- La rivière finit dans un lac, avant le mur invisible.
	local lacs: { { number } } = o.lacs or {}
	Map.lacs = lacs
	local function lac(x: number, z: number): number
		local d = math.huge
		for _, l in lacs do
			local dx, dz = x - l[1], z - l[2]
			d = min(d, sqrt(dx * dx + dz * dz) - l[3] + onde(x, z, 90, g) * 26)
		end
		return d
	end
	local function eau(x: number, z: number): number
		local d = lac(x, z)
		return if o.riviere then min(d, o.riviere(x, z)) else d
	end

	-- Forêt (0 = rien, 1 = bois épais) et champs. Les clairières et les lisières viennent toutes seules.
	local seuil = 0.62 - P.foret * 1.3
	local function bois(x: number, z: number): number
		local r = sqrt(x * x + z * z)
		if r < bord then
			return 0
		end
		local tx, tz = x + onde(z, x, 540, g + 31) * 260, z + onde(x, z, 610, g + 37) * 260 -- on tord le dessin : il ne se répète pas
		local n = onde(tx, tz, 380, g + 2) * 0.75 + onde(tx, tz, 130, g + 9) * 0.42
		local d = doux((n - seuil) / 0.3) * doux((r - bord) / 170)
		if d <= 0 then
			return 0
		end
		d *= doux((chemin(x, z, r, atan2(z, x)) - 16) / 26)
		if r < limite then
			d *= doux((ferme(x, z) - 10) / 50) * doux((eau(x, z) - 46) / 40)
		end
		return d
	end
	Map.bois = bois
	local function cultive(x: number, z: number, r: number): boolean
		return r < limite + 3000 and onde(x, z, 460, g + 6) < P.champs * 1.5 - 0.62 and bois(x, z) < 0.05
	end

	-- Le relief : des collines douces près du centre, plus hautes derrière le mur invisible, puis les montagnes.
	local hauteur0 = Map.hauteur
	local function relief(x: number, z: number, r: number, fin: boolean): number
		local e = r - bord
		local y = 0
		local monte = doux(e / 700)
		local bosse = onde(x, z, 520, g + 7)
		y += (onde(x, z, 330, g) * 0.72 + onde(x, z, 140, g + 3) * 0.24) * E.Collines * P.collines * monte
		y += max(0, bosse) ^ 2 * E.Collines * 2.6 * P.collines * monte
		if fin then
			y *= 0.35 + 0.65 * doux(chemin(x, z, r, atan2(z, x)) / 70)
			for _, f in fermes do
				local dx, dz = x - f[1], z - f[2]
				if abs(dx) < 260 and abs(dz) < 260 then
					y *= 0.18 + 0.82 * doux((sqrt(dx * dx + dz * dz) - f[3]) / 130)
				end
			end
		end
		return y
	end
	-- Les montagnes : une chaîne qui fait le tour, avec des vallées et des sommets.
	local function montagnes(x: number, z: number, r: number): number
		local e = r - limite
		if e <= 0 then
			return 0
		end
		local y = doux(e / 2200) * (70 + max(0, onde(x, z, 900, g + 5)) * 150)
		local m = doux((e - 1500) / 3600)
		if m > 0 then
			local crete = 1 - min(1, abs(onde(x, z, 1500, g + 1)) * 1.7)
			local dents = 1 - min(1, abs(onde(x, z, 520, g + 8)) * 1.8)
			y += m * E.Montagnes * P.montagnes * (0.14 + crete * crete * (0.62 + 0.42 * onde(x, z, 2300, g + 14)) + dents * 0.2 * crete + onde(x, z, 260, g + 11) * 0.04)
		end
		return y
	end
	function Map.hauteur(x: number, z: number): number
		local r = sqrt(x * x + z * z)
		if r <= bord then
			return hauteur0(x, z)
		end
		local y = 0
		-- La forme du centre s'efface doucement : pas de ligne, pas de marche.
		if r < bord + 900 then
			y = hauteur0(x, z) * (1 - doux((r - bord - 200) / 700))
		end
		y += relief(x, z, r, r < limite + 400) + montagnes(x, z, r)
		if r < limite + 200 then
			local l = eau(x, z)
			if l < 150 then
				-- La vallée de la rivière s'élargit en s'éloignant du centre.
				local large = doux((r - bord) / 300)
				local fond = if lac(x, z) < 0 then -22 else o.fond or -13
				local creux = fond + (max(y, -4) - fond) * doux((l - 12) / 138)
				y += (creux - y) * large
			end
		end
		return y
	end

	-- Les champs : des parcelles de tailles et de cultures différentes, tournées d'un coin de campagne à l'autre.
	local CULTURES = { "ble", "pre", "labour", "ble", "potager", "pre", "ble", "pre", "potager" }
	local champ0 = Map.champ
	local function champ(x: number, z: number): (string, number, number)
		if champ0 and x * x + z * z <= bord * bord then
			return champ0(x, z)
		end
		local a = onde(x, z, 1900, g + 21) * 0.5
		local px, pz = x + onde(x, z, 170, g + 2) * 14, z + onde(x, z, 150, g + 5) * 14
		local ca, sa = cos(0.35), sin(0.35)
		local u, w = px * ca + pz * sa + a * 260, pz * ca - px * sa
		local i = floor(u / 330)
		local coupe = 0.32 + 0.36 * hasard(i, 3, g) -- la rangée est coupée en deux, jamais au même endroit
		local du = u - i * 330
		local x0, x1 = 0, 330 * coupe
		local ii = i * 2
		if du > x1 then
			x0, x1, ii = x1, 330, i * 2 + 1
		end
		local long = 120 + 90 * hasard(ii, 5, g)
		local ww = w + hasard(ii, 7, g) * 400
		local j = floor(ww / long)
		local dw = ww - j * long
		return CULTURES[1 + floor(hasard(ii, j, g + 40) * 8.999)], min(du - x0, x1 - du, dw, long - dw), if hasard(ii, j, 9) < 0.5 then u else w
	end
	Map.champ = champ

	local quartier0 = Map.quartier
	function Map.quartier(x: number, z: number): string
		local r = sqrt(x * x + z * z)
		if r <= bord then
			return quartier0(x, z)
		elseif bois(x, z) > 0.3 then
			return "foret"
		elseif r < limite and eau(x, z) < 40 then
			return "rive"
		elseif cultive(x, z, r) then
			return "champs"
		end
		return "campagne"
	end

	local matiere0 = Map.matiere
	function Map.matiere(x: number, z: number, pente: number): Enum.Material
		local r = sqrt(x * x + z * z)
		-- Le passage du centre aux alentours se fait en taches, jamais sur un cercle.
		if r <= bord + onde(x, z, 70, 3) * 60 then
			return matiere0(x, z, pente)
		end
		local n = onde(x, z, 26, 5)
		if r < limite + 220 then
			local d = eau(x, z)
			if d < 14 then
				return if n > 0.1 then M.Mud else M.Sand
			elseif d < 26 + n * 6 then
				return M.Sand
			end
		end
		if pente > 0.8 then
			return M.Rock
		elseif chemin(x, z, r, atan2(z, x)) < 8 + n * 2 then
			return M.Ground
		end
		local f = ferme(x, z)
		if f < -34 + n * 12 then
			return if n > 0.25 then M.Grass else M.Ground
		end
		local b = bois(x, z)
		if b > 0.3 then
			return if n > 0.3 then M.LeafyGrass elseif n < -0.45 then M.Ground else M.Grass
		elseif f > 20 and cultive(x, z, r) then
			local quoi, bordure, u = champ(x, z)
			if bordure < 4 + n * 2 then
				return M.LeafyGrass
			elseif quoi == "ble" then
				return M.Ground
			elseif quoi == "labour" then
				return if (u % 9) < 4.5 then M.Mud else M.Ground
			elseif quoi == "potager" then
				return if (u % 12) < 5 then M.Ground else M.LeafyGrass
			end
		end
		return if n > 0.3 then M.LeafyGrass else M.Grass
	end

	-- La couleur du paysage vu de loin (sert au décor lointain) : { rouge, vert, bleu } de 0 à 1.
	local couleurs = Map.couleurs or {}
	local function ton(nom: string, r: number, v: number, b: number): { number }
		local c = couleurs[nom]
		return if c then { c.R, c.G, c.B } else { r / 255, v / 255, b / 255 }
	end
	local HERBE, FEUILLU, TERRE, BOUE, SABLE, ROCHE, PAVE = ton("Grass", 106, 127, 63), ton("LeafyGrass", 96, 116, 58), ton("Ground", 124, 98, 70), ton("Mud", 92, 72, 54), ton("Sand", 180, 160, 120), ton("Rock", 132, 128, 122), ton("Cobblestone", 150, 146, 138)
	local vert = C.Arbres.couleurs[3]:Lerp(C.Arbres.sapins[1], 0.25 + 0.5 * P.sapins)
	local FORET = { vert.R * 0.86, vert.G * 0.86, vert.B * 0.86 }
	local BLE, EAU, NEIGE, CRETE = { 0.8, 0.72, 0.4 }, { 0.29, 0.55, 0.64 }, { 0.95, 0.96, 0.98 }, { 0.5, 0.51, 0.55 }
	function Map.couleur(x: number, z: number): (number, number, number)
		local r = sqrt(x * x + z * z)
		local c = HERBE
		local k = 1 + onde(x, z, 210, g + 12) * 0.05 -- de grandes taches un peu plus claires ou plus sombres
		if r < bord then
			local m = Map.matiere(x, z, 0)
			if (m == M.Mud or m == M.Sand) and hauteur0(x, z) < -7 then
				return EAU[1], EAU[2], EAU[3]
			end
			c = if m == M.Grass then HERBE elseif m == M.LeafyGrass then FEUILLU elseif m == M.Mud then BOUE elseif m == M.Sand then SABLE elseif m == M.Rock then ROCHE elseif m == M.Cobblestone or m == M.Pavement then PAVE else TERRE
		elseif r < limite + 220 and eau(x, z) < 4 then
			return EAU[1], EAU[2], EAU[3]
		else
			local b = if r < limite + 5200 then bois(x, z) else doux((onde(x, z, 700, g + 2) + 0.2) / 0.4)
			if b > 0.25 then
				c = FORET
			elseif r < limite + 400 and chemin(x, z, r, atan2(z, x)) < 12 then
				c = TERRE
			elseif cultive(x, z, r) then
				local quoi = champ(x, z)
				c = if quoi == "ble" then BLE elseif quoi == "labour" then TERRE elseif quoi == "potager" then FEUILLU else HERBE
			end
			-- La montagne : la roche d'abord, un peu de neige sur les sommets.
			if r > limite + 1500 then
				local y = Map.hauteur(x, z) / (E.Montagnes * P.montagnes)
				local roche = doux((y - 0.3 + onde(x, z, 160, g) * 0.08) / 0.18)
				local neige = doux((y - 0.72 + onde(x, z, 120, g + 2) * 0.1) / 0.08)
				local R, G, B = c[1] + (CRETE[1] - c[1]) * roche, c[2] + (CRETE[2] - c[2]) * roche, c[3] + (CRETE[3] - c[3]) * roche
				return (R + (NEIGE[1] - R) * neige) * k, (G + (NEIGE[2] - G) * neige) * k, (B + (NEIGE[3] - B) * neige) * k
			end
		end
		return c[1] * k, c[2] * k, c[3] * k
	end

	-- L'eau des lacs, bande par bande.
	for _, l in lacs do
		local R = l[3] + 40
		for i = -12, 12 do
			local dx = i / 12 * R
			local demi = sqrt(max(0, R * R - dx * dx))
			if demi > 10 then
				table.insert(Map.eau, { cf = CFrame.new(l[1] + dx, -12, l[2]), t = V(R / 12 + 1, 14, demi * 2) })
			end
		end
	end
	return Map
end

-------------------------------------------------------------- Les arbres
Alentours.CASE = 64 -- côté d'une case d'arbres, en studs
export type Arbre = { x: number, z: number, y: number, sorte: string, k: number, tour: number, teinte: Color3 }
local CASE = Alentours.CASE
-- Les arbres d'une case : toujours les mêmes, au même endroit, chez tous les joueurs.
function Alentours.arbres(Map: any, i: number, j: number): { Arbre }
	local l: { Arbre } = {}
	local cx, cz = (i + 0.5) * CASE, (j + 0.5) * CASE
	local r = sqrt(cx * cx + cz * cz)
	if r < Map.bord - CASE or r > Map.limite + E.Derriere - 30 then
		return l
	end
	local A = C.Arbres
	for n = 1, 3 do
		-- Trois places par case, décalées au hasard : jamais d'alignement.
		local x = (i + (n - 1) / 3 * 0.9 + hasard(i, j, n) * 0.36) * CASE
		local z = (j + hasard(i, j, n + 10)) * CASE
		local ici = sqrt(x * x + z * z)
		if ici > Map.bord + 10 then
			local d = Map.bois(x, z)
			local seul = d < 0.05
			local h = hasard(i, j, n + 20)
			local part = if seul then A.seuls * 0.33 else d * 0.92 * A.densite
			if h < part then
				local lieu = if seul then Map.quartier(x, z) else "foret"
				local pente = max(abs(Map.hauteur(x + 6, z) - Map.hauteur(x - 6, z)), abs(Map.hauteur(x, z + 6) - Map.hauteur(x, z - 6))) / 12
				if lieu ~= "rive" and pente < 0.9 and Map.matiere(x, z, 0) ~= M.Ground then
					local h2, h3, h4 = hasard(i, j, n + 30), hasard(i, j, n + 40), hasard(i, j, n + 50)
					-- Les sapins vont ensemble : des bois entiers, pas un par-ci par-là.
					local froid = onde(x, z, 300, Map.graine + 15) * 0.5 + 0.5 + (h2 - 0.5) * 0.3
					local sorte = if h3 < A.geants * (if seul then 2.4 else 1)
						then "geant"
						elseif froid < Map.paysage.sapins then "sapin"
						elseif h2 < 0.42 then "rond"
						elseif h2 < 0.74 then "haut"
						else "large"
					local k = A.taille[1] + (A.taille[2] - A.taille[1]) * h4
					local tons = if sorte == "sapin" then A.sapins else A.couleurs
					local a, b = tons[1 + floor(h4 * 97) % #tons], tons[1 + floor(h2 * 89) % #tons]
					table.insert(l, { x = x, z = z, y = Map.hauteur(x, z) - 1.2, sorte = sorte, k = k, tour = h3 * 37, teinte = a:Lerp(b, h2) })
				end
			end
		end
	end
	return l
end

-------------------------------------------------------------- Ce que la map contient vraiment : fermes et rochers
-- Appelé à la fabrication de la map, avec la boîte à outils (Maps/Kit).
function Alentours.construire(k: any, Map: any)
	local h = Maths.hasard(Map.graine * 7 + 1)
	local H = Map.hauteur
	for n, f in Map.fermes do
		local x0, z0, a0 = f[1], f[2], f[4]
		local function pose(nom: string, dx: number, dz: number, tour: number, o: any?): Model
			local x, z = x0 + cos(a0) * dx - sin(a0) * dz, z0 + sin(a0) * dx + cos(a0) * dz
			return k:modele(nil, CFrame.new(x, H(x, z) - 0.3, z) * CFrame.Angles(0, -a0 + tour, 0), nom, o)
		end
		local t = 16 + n % 3
		pose("longere", 0, -34, 0, { t = t })
		pose("grange", 46, 14, math.pi / 2, { t = 16 + (n + 1) % 3 })
		if n % 2 == 0 then
			pose("chaumiere", -48, 8, -math.pi / 2, { t = 16 + (n + 2) % 3 })
		end
		for q = 1, 5 do
			pose("foin", 18 + q * 9 + Maths.tirer(h, -2, 2), 52 + (q % 2) * 10, q * 1.3, { k = Maths.tirer(h, 1.1, 1.6) })
		end
		pose("puits", 4, 8, 0)
		pose("charrette", 22, -8, 0.7)
		pose("tonneau", -14, -18, 0)
		pose("tonneau", -17, -16, 1)
		if n % 3 == 1 then
			local x, z = x0 - cos(a0) * 74, z0 - sin(a0) * 74
			k:moulin(nil, CFrame.new(x, H(x, z), z) * CFrame.Angles(0, a0, 0), 92, 50)
		end
		for q = 1, 6 do
			local a, d = q * 1.9 + n, 60 + (q * 17) % 34
			k:noter(if q < 6 then "mouton" else "cheval", x0 + cos(a) * d, z0 + sin(a) * d, a * 57)
		end
	end
	-- De hauts rochers, seuls ou par deux : de bonnes prises pour les câbles là où il n'y a pas d'arbres.
	local poses, essais = 0, 0
	while poses < Map.paysage.rochers and essais < 900 do
		essais += 1
		local a, r = Maths.tirer(h, 0, PI2), Map.bord + 90 + (E.Alentours - 140) * sqrt(Maths.tirer(h))
		local x, z = cos(a) * r, sin(a) * r
		local lieu = Map.quartier(x, z)
		if lieu == "campagne" and Map.bois(x, z) < 0.02 and Map.matiere(x, z, 0) ~= M.Ground then
			poses += 1
			local e = Maths.tirer(h, 8, 15)
			k:modele(nil, CFrame.new(x, H(x, z) - e * 0.5, z) * CFrame.Angles(0, a * 9, 0) * CFrame.Angles(Maths.tirer(h, -0.12, 0.12), 0, Maths.tirer(h, -0.12, 0.12)), if poses % 2 == 0 then "rocher" else "rocher_b", { k = e, plein = true })
			if poses % 3 == 0 then
				local x2, z2 = x + cos(a * 5) * e * 6, z + sin(a * 5) * e * 6
				k:modele(nil, CFrame.new(x2, H(x2, z2) - 2, z2) * CFrame.Angles(0, a * 4, 0), "rocher", { k = e * 0.5, plein = true })
			end
		end
	end
end
return Alentours
