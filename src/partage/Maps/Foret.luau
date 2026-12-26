--!strict
-- MAP 2, la forêt géante, un matin de brume. Des arbres immenses entre lesquels on slalome, un torrent, un lac,
-- un hameau de bûcherons dans sa clairière, un marais noyé, un vieux fort en ruine et un ravin.
local Maths = require(script.Parent.Parent.Commun.Maths)
local Cite = require(script.Parent.Cite)
local Alentours = require(script.Parent.Alentours)
local MapConfig = require(script.Parent.Parent.Config.MapConfig)
local V = Vector3.new
local rgb = Color3.fromRGB
local M = Enum.Material

local Map = {
	id = "foret", taille = 3072, graine = 27, rayonJeu = 1240,
	depart = CFrame.new(-150, 95.6, 416), departRaid = CFrame.new(-150, 95.6, 416),
	apparitions = { V(-300, 0, -260), V(300, 0, -300), V(0, 0, -420), V(-420, 0, 40), V(430, 0, 60), V(-150, 0, -90), V(110, 0, 90), V(-60, 0, 210), V(820, 0, -200), V(-860, 0, 120), V(-500, 0, 800), V(480, 0, 800) },
	arrivees = { V(-700, 0, -200), V(700, 0, -220), V(-200, 0, -620), V(480, 0, -520), V(-730, 0, 160), V(720, 0, 200) },
	objectif = V(-40, 0, 330), porte = V(-40, 0, 372),
	boss = V(-40, 0, 120),
	reperes = { "Promontoire", "Grand tronc", "Torrent", "Lac", "Hameau", "Marais", "Vieux fort", "Ravin" },
	couleurs = { Grass = rgb(92, 140, 56), LeafyGrass = rgb(76, 122, 50), Ground = rgb(112, 86, 60), Mud = rgb(74, 62, 46), Sand = rgb(150, 138, 110), Rock = rgb(126, 124, 114) },
	eau = {} :: { any }, terrain = true,
}

local LAC = { x = 250, z = -830, r = 190 }
local MARAIS = { x = -720, z = 430, r = 250 }
local HAMEAU = { x = 690, z = 170, r = 180 }
local FORT = { x = -760, z = -330, r = 120 }
local CAMP = { x = -160, z = 890, r = 100 }

local function torrent(z: number): number
	return 232 + math.sin(z / 150) * 62 + math.sin(z / 61) * 16
end
-- Le chemin arrive du sud, puis se sépare en deux autour du grand tronc ; une piste fait le tour de la forêt.
local function chemin(x: number, z: number): number
	local d
	if z > 150 then
		d = math.abs(x - (-40 + math.sin(z / 70) * 26))
	else
		local t = (150 - z) / 260
		local ecart = math.sin(math.min(t, 1) * math.pi * 0.8) * 150 + math.max(0, t - 1) * 30
		local c = -40 + math.sin(150 / 70) * 26
		d = math.min(math.abs(x - (c - ecart)), math.abs(x - (c + ecart * 0.86)))
	end
	local r, a = math.sqrt(x * x + z * z), math.atan2(z, x)
	return math.min(d, math.abs(r - 730 - math.sin(a * 3 + 1) * 46))
end
Map.rue = chemin
-- Promontoire rocheux d'où l'on part.
local function falaise(x: number, z: number): number
	local dx, dz = (x + 190) / 130, (z - 500) / 78
	return 1 - math.sqrt(dx * dx + dz * dz) + Maths.onde(x, z, 46, 3) * 0.12
end
-- Le ravin, au nord-ouest.
local function ravin(x: number, z: number): number
	if x > -140 or x < -1060 then
		return 999
	end
	return math.abs(z - (-640 + math.sin(x / 150) * 74)) + math.max(0, x + 260) * 0.5 + math.max(0, -x - 940) * 0.5
end
local function loin(p: any, x: number, z: number): number
	local dx, dz = x - p.x, z - p.z
	return math.sqrt(dx * dx + dz * dz)
end

function Map.hauteur(x: number, z: number): number
	local y = Maths.onde(x, z, 90, 3) * 6 + Maths.onde(x, z, 210, 8) * 14
	local c = chemin(x, z)
	if c < 30 then
		y = y * (0.55 + 0.45 * Maths.doux(c / 30))
	end
	local d = math.abs(x - torrent(z))
	if d < 50 then
		y -= (1 - Maths.doux(math.max(0, d - 8) / 42)) * 30
	end
	local l = loin(LAC, x, z)
	if l < LAC.r + 90 then
		y = -34 + (y + 34) * Maths.doux((l - LAC.r * 0.6) / (LAC.r * 0.4 + 90))
	end
	l = loin(MARAIS, x, z)
	if l < MARAIS.r + 90 then
		local fond = -8 + Maths.onde(x, z, 34, 9) * 3.4
		y = fond + (y - fond) * Maths.doux((l - MARAIS.r + 40) / 130)
	end
	for _, p in { HAMEAU, FORT, CAMP } do
		l = loin(p, x, z)
		if l < p.r + 70 then
			y *= 0.25 + 0.75 * Maths.doux((l - p.r * 0.7) / (p.r * 0.3 + 70))
		end
	end
	local v = ravin(x, z)
	if v < 60 then
		y -= (1 - Maths.doux((v - 14) / 40)) * 44
	end
	local f = falaise(x, z)
	if f > -0.05 then
		y += (92 - y) * Maths.doux((f + 0.05) / 0.16)
	end
	return y
end

function Map.quartier(x: number, z: number): string
	if loin(MARAIS, x, z) < MARAIS.r + 10 then
		return "marais"
	elseif loin(HAMEAU, x, z) < HAMEAU.r then
		return "hameau"
	elseif loin(LAC, x, z) < LAC.r + 40 or math.abs(x - torrent(z)) < 42 then
		return "rive"
	end
	return "foret"
end

function Map.matiere(x: number, z: number, pente: number): Enum.Material
	local d = math.abs(x - torrent(z))
	local n = Maths.onde(x, z, 21, 5)
	if d < 20 then
		return if n > 0.1 then M.Sand else M.Mud
	elseif pente > 0.8 or (d < 38 and pente > 0.4) then
		return M.Rock
	end
	local l = loin(LAC, x, z)
	if l < LAC.r + 8 + n * 10 then
		return if l < LAC.r * 0.9 then M.Mud else M.Sand
	end
	l = loin(MARAIS, x, z)
	if l < MARAIS.r + n * 26 then
		return if n > 0.12 then M.LeafyGrass else M.Mud
	end
	if chemin(x, z) < 7.5 + n * 2 then
		return M.Ground
	end
	l = loin(HAMEAU, x, z)
	if l < HAMEAU.r * 0.95 + n * 14 then
		return if n > 0.35 then M.Grass elseif l < 44 or n < -0.2 then M.Ground else M.Grass
	end
	local o = Maths.onde(x, z, 44, 5)
	return if o > 0.3 then M.LeafyGrass elseif o < -0.45 and n < 0 then M.Ground else M.Grass
end

-- Autour : une forêt presque sans fin, le mur invisible, puis l'horizon. Le torrent finit dans un lac de chaque côté.
local LOIN = MapConfig.Etendue.Riviere
Alentours.etendre(Map, {
	bord = 1170,
	routes = { math.pi / 2, 0.2, math.pi * 1.02, -math.pi * 0.42 },
	riviere = function(x: number, z: number): number
		return math.max(math.abs(x - torrent(z)) - 18, math.abs(z) - LOIN)
	end,
	fond = -14,
	lacs = { { torrent(LOIN), LOIN + 60, 240 }, { torrent(-LOIN), -LOIN - 60, 260 } },
})

for z = -640, LOIN, 20 do
	table.insert(Map.eau, { cf = CFrame.new(torrent(z + 10), Map.hauteur(torrent(z + 10), z + 10) + 2.4, z + 10), t = V(52, 9, 28) })
end
for z = -LOIN, -1060, 20 do
	table.insert(Map.eau, { cf = CFrame.new(torrent(z + 10), Map.hauteur(torrent(z + 10), z + 10) + 2.4, z + 10), t = V(52, 9, 28) })
end
for i = -10, 10 do -- le lac, rempli bande par bande
	local dx = i / 10 * (LAC.r + 6)
	local demi = math.sqrt(math.max(0, (LAC.r + 6) ^ 2 - dx * dx))
	if demi > 8 then
		table.insert(Map.eau, { cf = CFrame.new(LAC.x + dx, -21, LAC.z), t = V((LAC.r + 6) / 10 + 1, 16, demi * 2) })
	end
end
for i = -7, 7 do
	local dx = i / 7 * MARAIS.r
	local demi = math.sqrt(math.max(0, MARAIS.r ^ 2 - dx * dx))
	if demi > 8 then
		table.insert(Map.eau, { cf = CFrame.new(MARAIS.x + dx, -10.6, MARAIS.z), t = V(MARAIS.r / 7 + 1, 5, demi * 2) })
	end
end

-- Emplacement des troncs. Le plus gros est au centre de la fourche.
function Map.troncs(): { { x: number, z: number, k: number } }
	local h = Maths.hasard(Map.graine)
	local liste = { { x = -52, z = -10, k = 3 } }
	for _ = 1, 9000 do
		local x, z = Maths.tirer(h, -1240, 1240), Maths.tirer(h, -1240, 1240)
		local r2 = x * x + z * z
		local ok = r2 < 1250 * 1250 and math.abs(x - torrent(z)) > 62 and chemin(x, z) > 44 and falaise(x, z) < -0.35 and not (z > 210 and z < 480 and math.abs(x + 40) < 190)
			and loin(LAC, x, z) > LAC.r + 46 and loin(MARAIS, x, z) > MARAIS.r + 8 and loin(HAMEAU, x, z) > HAMEAU.r + 34 and loin(FORT, x, z) > FORT.r + 24 and loin(CAMP, x, z) > CAMP.r and ravin(x, z) > 78
		-- Serrés au cœur de la forêt, plus espacés vers les bords
		local ecart = if r2 < 640 * 640 then 108 else 128
		for _, t in liste do
			local dx, dz = x - t.x, z - t.z
			if ok and dx * dx + dz * dz < ecart * ecart then
				ok = false
			end
		end
		if ok then
			table.insert(liste, { x = x, z = z, k = Maths.tirer(h, 1.65, 2.3) })
		end
	end
	return liste
end

function Map.construire(Kit: any): Model
	local k = Kit.nouveau("Foret", Map.graine)
	local h = Maths.hasard(Map.graine + 1)
	k.h = h
	local roche = rgb(140, 138, 128)
	local H = Map.hauteur
	local P = Kit.PIERRES
	local function poser(nom: string, x: number, z: number, q: any?, bas: number?): Model
		return k:modele(nil, CFrame.new(x, H(x, z) - (bas or 0.3), z) * CFrame.Angles(0, Maths.tirer(h, 0, 6.28), 0), nom, q)
	end

	for i, t in Map.troncs() do
		k:modele(nil, CFrame.new(t.x, H(t.x, t.z) - 2 * t.k, t.z) * CFrame.Angles(0, Maths.tirer(h, 0, 6.28), 0), "geant", { k = t.k, t = ({ 10, 12, 1, 6 })[1 + i % 4], persistant = i == 1, nom = "Tronc" })
	end
	-- Le grand tronc porte une plateforme de guet
	do
		local m = k:dossier("GuetArbre", nil, true)
		local y = H(-52, -10)
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			k:bloc(m, CFrame.new(-52 + math.cos(a) * 32, y + 150, -10 + math.sin(a) * 32) * CFrame.Angles(0, -a, 0), V(20, 1.4, 17.4), M.WoodPlanks, rgb(150, 112, 74), { nom = "Plancher" })
			if i % 2 == 0 then
				k:barre(m, V(-52 + math.cos(a) * 38, y + 149, -10 + math.sin(a) * 38), V(-52 + math.cos(a) * 22, y + 128, -10 + math.sin(a) * 22), 1.6, M.Wood, Kit.BOIS)
			end
		end
		k:caisse(m, V(-52, y + 150.8, 24))
	end

	-- Le sous-bois : petits arbres, souches, rochers, buissons
	for n = 1, 900 do
		local x, z = Maths.tirer(h, -1180, 1180), Maths.tirer(h, -1180, 1180)
		local q = Map.quartier(x, z)
		if chemin(x, z) > 12 and q == "foret" and ravin(x, z) > 60 and falaise(x, z) < -0.2 and x * x + z * z < 1190 * 1190 then
			local u = n % 10
			if u < 2 then
				poser(if n % 4 < 2 then "rocher" else "rocher_b", x, z, { k = Maths.tirer(h, 1.2, 4) })
			elseif u == 2 then
				poser("souche", x, z, { k = Maths.tirer(h, 1, 2.2) })
			elseif u < 6 then
				poser("buisson", x, z, { k = Maths.tirer(h, 1.2, 2.4), t = Maths.tirerEntier(h, 1, 6) })
			else
				Cite.arbre(k, V(x, H(x, z) - 0.5, z), Maths.choisir(h, { "sapin", "bouleau", "hetre", "chene", "sapin", "mort" }), Maths.tirer(h, 0.9, 1.9))
			end
		end
	end
	-- Rochers du torrent, cascades, roseaux
	for z = -1180, 1180, 21 do
		if loin(LAC, torrent(z), z) > LAC.r + 20 then
			for _, s in { -1, 1 } do
				local x = torrent(z) + s * Maths.tirer(h, 26, 42)
				if Maths.tirer(h) < 0.6 then
					poser(if s == 1 then "rocher" else "rocher_b", x, z + Maths.tirer(h, -6, 6), { k = Maths.tirer(h, 1.4, 3.6) }, 1)
				elseif Maths.tirer(h) < 0.5 then
					poser("roseau", torrent(z) + s * 24, z, { k = 1.2 })
				end
			end
		end
	end
	for _, z in { -330, -60, 200, 620, 960 } do
		local x = torrent(z)
		k:bloc(nil, CFrame.new(x, H(x, z) + 6, z), V(46, 9, 2), M.Glass, rgb(210, 240, 240), { coll = false, a = 0.4, tag = "Cascade" })
		for i = -2, 2 do
			k:bloc(nil, CFrame.new(x + i * 11, H(x, z) + 3, z - 4) * CFrame.Angles(0.2, i, 0.1), V(12, 12, 9), M.Rock, roche)
		end
	end
	-- Ponts de bois sur le torrent et sur le ravin
	local function passerelle(a: Vector3, b: Vector3, y: number)
		local m = k:dossier("PontBois", nil)
		local n = math.floor((b - a).Magnitude / 9)
		local dir = CFrame.lookAt(a, b)
		for i = 0, n do
			local t = i / n
			local p = a:Lerp(b, t)
			local bosse = math.sin(t * math.pi) * 5
			local cf = CFrame.new(p.X, y + bosse, p.Z) * dir.Rotation
			k:bloc(m, cf * CFrame.Angles(math.cos(t * math.pi) * 0.14, 0, 0), V(15, 1.2, 8.4), M.WoodPlanks, rgb(150, 112, 74))
			for _, s in { -1, 1 } do
				if i % 2 == 0 then
					k:bloc(m, cf * CFrame.new(s * 7, 4, 0), V(1, 7, 1), M.Wood, Kit.BOIS)
				end
				k:bloc(m, cf * CFrame.new(s * 7, 7, 0), V(0.7, 0.7, 9.4), M.Wood, Kit.BOIS, Kit.NU)
			end
		end
	end
	for _, z in { 320, -150, 700, -520 } do
		local x = torrent(z)
		passerelle(V(x - 54, 0, z), V(x + 54, 0, z), math.max(H(x - 52, z), H(x + 52, z)) + 2)
	end
	for _, x in { -420, -800 } do
		local z = -640 + math.sin(x / 150) * 74
		passerelle(V(x, 0, z - 66), V(x, 0, z + 66), math.max(H(x, z - 66), H(x, z + 66)) + 1)
	end
	-- Tronc couché en travers du torrent
	do
		local z = 96
		local x = torrent(z)
		local m = k:dossier("TroncCouche", nil)
		k:cyl(m, CFrame.new(x + 4, 27, z) * CFrame.Angles(0.1, 0.3, math.rad(84)), 24, 210, M.Wood, rgb(138, 92, 64), { tag = "Obstacle" })
		for i = 0, 6 do
			k:detail(m, CFrame.new(x - 80 + i * 27, 38 + i * 0.6, z + 10 - i * 5) * CFrame.Angles(math.pi / 2, 0, i), "mousse_mur", nil, V(0.8, 0.5, 1))
		end
	end
	-- Chariot abandonné au bord du chemin
	poser("charrette", 78, -190)
	poser("caisse", 86, -182)
	poser("tonneau", 70, -198)

	-- Le hameau des bûcherons
	Cite.village(k, H, HAMEAU.x, HAMEAU.z, { n = 13, rayon = 122, modeles = { "chaumiere", "longere", "atelier", "longue", "grange", "chaumiere" }, palettes = { 16, 17, 18 }, marche = 4 })
	k:modele(nil, CFrame.new(HAMEAU.x - 60, H(HAMEAU.x - 60, HAMEAU.z + 160), HAMEAU.z + 160) * CFrame.Angles(0, 0.3, 0), "taverne", { t = 17, persistant = true })
	k:moulin(nil, CFrame.new(HAMEAU.x + 150, H(HAMEAU.x + 150, HAMEAU.z - 90), HAMEAU.z - 90) * CFrame.Angles(0, 0.8, 0), 96, 52)
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		local x, z = HAMEAU.x + math.cos(a) * 170, HAMEAU.z + math.sin(a) * 170
		if chemin(x, z) > 14 and i % 3 ~= 0 then
			Cite.arbre(k, V(x, H(x, z) - 0.4, z), if i % 2 == 0 then "peuplier" else "chene", Maths.tirer(h, 1.4, 2))
		end
	end

	-- Le marais : arbres morts, saules, pontons
	for i = 1, 86 do
		local a, d = i * 2.399, math.sqrt(i / 86) * MARAIS.r
		local x, z = MARAIS.x + math.cos(a) * d, MARAIS.z + math.sin(a) * d
		if i % 4 == 0 then
			Cite.arbre(k, V(x, H(x, z) - 0.8, z), "mort", Maths.tirer(h, 1.3, 2.6))
		elseif i % 4 == 1 then
			Cite.arbre(k, V(x, H(x, z) - 0.8, z), "saule", Maths.tirer(h, 1.2, 2.2))
		else
			poser("roseau", x, z, { k = Maths.tirer(h, 1.1, 1.7) })
		end
	end
	for i = -5, 5 do
		k:bloc(nil, CFrame.new(MARAIS.x + i * 20, -5.4, MARAIS.z + math.sin(i) * 9) * CFrame.Angles(0, math.cos(i) * 0.3, 0), V(21, 1, 9), M.WoodPlanks, rgb(116, 98, 76), { nom = "Ponton" })
	end
	k:barque(CFrame.new(MARAIS.x + 30, -8, MARAIS.z + 24) * CFrame.Angles(0, 0.6, 0))
	-- Des troncs brisés et très hauts : les accroches du marais
	for i = 1, 7 do
		local a = i * 0.9
		local x, z = MARAIS.x + math.cos(a) * 130, MARAIS.z + math.sin(a) * 130
		local haut = Maths.tirer(h, 90, 150)
		k:cyl(nil, CFrame.new(x, H(x, z) + haut / 2 - 6, z) * CFrame.Angles(Maths.tirer(h, -0.1, 0.1), 0, Maths.tirer(h, -0.1, 0.1)), Maths.tirer(h, 12, 18), haut, M.Wood, rgb(112, 98, 84), { tag = "Obstacle", nom = "TroncMort" })
	end

	-- Le vieux fort
	do
		local g = k:dossier("VieuxFort", nil, true)
		local x0, z0 = FORT.x, FORT.z
		k:tour(g, CFrame.new(x0, H(x0, z0), z0), 40, 118, P[1], nil, true)
		for i = 0, 17 do
			local a = i / 18 * math.pi * 2
			local x, z = x0 + math.cos(a) * 92, z0 + math.sin(a) * 92
			local ht = Maths.tirer(h, 8, 40)
			if i % 6 == 0 then
				k:tour(g, CFrame.new(x, H(x, z), z), 24, 46 + ht * 0.7, P[2], nil, true)
			elseif i % 6 ~= 3 then
				local cf = CFrame.new(x, H(x, z) + ht / 2 - 4, z) * CFrame.Angles(0, -a + math.pi / 2, 0)
				k:bloc(g, cf, V(33, ht + 8, 9), M.Limestone, P[1 + i % 3], { tag = "Obstacle", nom = "Ruine" })
				k:detail(g, CFrame.new(x, H(x, z), z) * CFrame.Angles(0, -a - math.pi / 2, 0) * CFrame.new(0, 0, -4.5), "pan_mur", nil, V(33 / 48, ht / 60, 0.8), 1)
				k:detail(g, cf * CFrame.new(0, ht * 0.3, -4.8), "mousse_mur", nil, V(0.9, 0.8, 1))
			end
			if i % 2 == 0 then
				poser("rocher", x + 10, z - 8, { k = Maths.tirer(h, 1.4, 2.6) })
			end
		end
		k:modele(nil, CFrame.new(x0 + 44, H(x0 + 44, z0 + 34), z0 + 34) * CFrame.Angles(0, 2, 0), "ruine_a", { t = 8 })
		k:modele(nil, CFrame.new(x0 - 40, H(x0 - 40, z0 + 40), z0 + 40) * CFrame.Angles(0, -1, 0), "ruine_b", { t = 9 })
	end

	-- Le camp des éclaireurs, au sud
	do
		local x0, z0 = CAMP.x, CAMP.z
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2
			local x, z = x0 + math.cos(a) * 46, z0 + math.sin(a) * 46
			local cf = CFrame.lookAt(V(x, H(x, z), z), V(x0, H(x, z), z0))
			local m = k:dossier("Tente", nil)
			for _, s in { -1, 1 } do
				k:bloc(m, cf * CFrame.new(s * 4.6, 6, 0) * CFrame.Angles(0, 0, s * 0.62), V(0.5, 15, 20), M.Fabric, rgb(198, 184, 152), { nom = "Toile" })
			end
			k:barre(m, (cf * CFrame.new(0, 11.9, -11)).Position, (cf * CFrame.new(0, 11.9, 11)).Position, 0.8, M.Wood, Kit.BOIS)
			poser(({ "caisse", "tonneau", "sacs" })[1 + i % 3], x0 + math.cos(a + 0.4) * 34, z0 + math.sin(a + 0.4) * 34)
		end
		k:bloc(nil, CFrame.new(x0, H(x0, z0) + 0.6, z0), V(4, 1, 4), M.Slate, rgb(46, 40, 38), { coll = false, tag = "Fumee" })
		k:bloc(nil, CFrame.new(x0, H(x0, z0) + 1.6, z0), V(1.6, 1.6, 1.6), M.Neon, rgb(255, 150, 60), { coll = false, ombre = false, tag = "Torche", nom = "FeuDeCamp" })
		k:drapeau(nil, V(x0 + 12, H(x0 + 12, z0 + 8), z0 + 8), 44, 15, 9, rgb(38, 78, 60))
		k:caisse(nil, V(x0 - 14, H(x0 - 14, z0 + 10), z0 + 10))
		k:noter("causerie", x0 + 9, z0 - 8)
		k:noter("cheval", x0 - 30, z0 - 20, 1, x0 - 24, z0 - 26, 1.4)
		k:noter("garde", x0 - 60, H(x0 - 60, z0 - 60), z0 - 60, x0 + 60, H(x0 + 60, z0 - 60), z0 - 60)
	end
	-- Ponton du lac
	do
		local x, z = LAC.x - LAC.r - 4, LAC.z + 20
		for i = 0, 5 do
			k:bloc(nil, CFrame.new(x + i * 11, -11, z), V(11.4, 1, 9), M.WoodPlanks, rgb(140, 108, 76), { nom = "Ponton" })
			k:cyl(nil, CFrame.new(x + i * 11, -16, z + 4), 1.4, 13, M.Wood, Kit.BOIS)
		end
		k:barque(CFrame.new(x + 60, -13.2, z + 12) * CFrame.Angles(0, 0.4, 0))
		k:barque(CFrame.new(x + 44, -13.2, z - 14) * CFrame.Angles(0, -0.3, 0))
		-- L'arbre du lac : il sort de l'eau, seul, visible de partout
		k:modele(nil, CFrame.new(LAC.x + 20, -30, LAC.z - 10), "geant", { k = 2.4, t = 1, persistant = true, nom = "Tronc" })
	end

	-- Poste de départ sur le promontoire, barricade à défendre au sud
	do
		local m = k:dossier("Promontoire", nil, true)
		k:bloc(m, CFrame.new(-150, 93.4, 452), V(44, 3, 36), M.WoodPlanks, rgb(150, 112, 74))
		k:bloc(m, CFrame.new(-150, 94.4, 424), V(18, 1.4, 26), M.WoodPlanks, rgb(160, 120, 80))
		for _, s in { -1, 1 } do
			k:banniere(m, CFrame.new(-150 + s * 24, 128, 452), 12, 34)
			k:bloc(m, CFrame.new(-150 + s * 24, 112, 452.6), V(1.6, 40, 1.6), M.Wood, Kit.BOIS)
			k:torche(m, CFrame.new(-150 + s * 24, 104, 451.6))
		end
		for i, x in { -166, -134, -164 } do
			k:modele(m, CFrame.new(x, 94.9, 458 - i * 3) * CFrame.Angles(0, i, 0), ({ "tonneau", "caisse", "sacs" })[i])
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
	for _, q in { { -40, 340 }, { -150, 60 }, { 60, -120 }, { -300, -140 }, { 330, 60 }, { 40, -380 }, { -400, 200 }, { HAMEAU.x + 30, HAMEAU.z + 30 }, { FORT.x + 26, FORT.z - 20 }, { MARAIS.x + 270, MARAIS.z }, { LAC.x - 210, LAC.z + 60 }, { 560, -420 }, { 480, 760 }, { -560, 830 }, { -420, -880 } } do
		k:caisse(nil, V(q[1], H(q[1], q[2]), q[2]))
	end
	for i = 1, 16 do -- vols d'oiseaux posés dans la forêt
		local a = i * 2.399
		local x, z = math.cos(a) * (160 + i * 58), math.sin(a) * (160 + i * 58)
		if math.abs(x - torrent(z)) > 40 then
			k:noter("oiseau", x, H(x, z), z)
		end
	end
	Alentours.construire(k, Map)
	return k:ranger()
end

return Map
