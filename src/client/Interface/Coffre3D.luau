--!strict
-- Les coffres de la boutique, en 3D : planches, ferrures, rivets, gravures, serrure, et la lumière qui sort par les fentes.
-- Le couvercle tourne pour de vrai autour de ses charnières. Les couleurs viennent de Config/Coffres.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Coffres = require(Vertige.Config.Coffres)
local Vignettes = require(script.Parent.Vignettes)
local V, CF, A, rgb, M, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, Enum.Material, math.rad
local Coffre3D = {}

-- Taille du coffre : largeur, hauteur du bas, profondeur. Il est posé sur y = 0 et regarde vers la caméra (-Z).
local L, H, P = 3.7, 1.55, 2.4
-- Ce que Config/Coffres ne dit pas : le bois, le métal, et la décoration de chacun.
-- orne : ce qui est posé sur le couvercle.  grand : la caméra recule un peu, pour tout voir.
local STYLES: { [string]: any } = {
	coffre3 = { bois = rgb(186, 138, 88), bois2 = rgb(158, 112, 68), metal = rgb(122, 104, 84), sombre = rgb(74, 58, 44), orne = "corde" }, -- Recrue : bois clair, fer terni et cordes
	coffre1 = { bois = rgb(158, 92, 44), bois2 = rgb(126, 70, 32), metal = rgb(116, 128, 152), sombre = rgb(62, 70, 92), orne = "ecusson" }, -- Soldat : bois chaud et fer
	coffre4 = { bois = rgb(72, 80, 102), bois2 = rgb(54, 60, 80), metal = rgb(206, 214, 226), sombre = rgb(108, 116, 134), orne = "lames" }, -- Lames : tout en acier, deux lames croisées
	coffre5 = { bois = rgb(34, 96, 92), bois2 = rgb(24, 72, 74), metal = rgb(208, 158, 82), sombre = rgb(124, 82, 36), orne = "gaz" }, -- Éclaireur : bois vert, laiton, bonbonnes et bobine
	coffre2 = { bois = rgb(98, 40, 150), bois2 = rgb(70, 26, 112), metal = rgb(255, 186, 48), sombre = rgb(176, 104, 14), orne = "cornes", grand = true }, -- Titan : bois violet et or, avec des cornes
	coffre6 = { bois = rgb(244, 236, 222), bois2 = rgb(222, 208, 190), metal = rgb(255, 196, 62), sombre = rgb(186, 116, 20), orne = "couronne", grand = true }, -- Légende : bois blanc et or, une couronne
}

-- ouvrir(degrés) : 0 fermé, 100 grand ouvert.  secouer(force) : de 0 à 1.  tourner(angle) : la face montrée.
type Piece = { p: BasePart, cf: CFrame, couvercle: boolean }
export type Coffre = { o: ViewportFrame, avancer: (number) -> (), ouvrir: (number) -> (), secouer: (number) -> (), tourner: (number) -> () }

-- Fabrique les pièces. Celles du couvercle sont placées autour de la charnière.
local function fabriquer(id: string): (Model, { Piece }, { BasePart })
	local s = STYLES[id] or STYLES.coffre1
	local fiche = Coffres.Liste[id]
	local accent: Color3, lueur: Color3 = fiche.couleur, fiche.lueur
	local m = Instance.new("Model")
	m.Name = id
	local pieces: { Piece } = {}
	local lumieres: { BasePart } = {}
	local couvercle = false
	local function pose(cf: CFrame, t: Vector3, c: Color3, mat: Enum.Material?, forme: string?): BasePart
		local p: BasePart
		if forme == "coin" then
			p = Instance.new("WedgePart")
		else
			local q = Instance.new("Part")
			if forme == "cyl" then
				q.Shape = Enum.PartType.Cylinder
			elseif forme == "boule" then
				q.Shape = Enum.PartType.Ball
			end
			p = q
		end
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Size, p.CFrame, p.Color, p.Material = t, cf, c, mat or M.SmoothPlastic
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = m
		table.insert(pieces, { p = p, cf = cf, couvercle = couvercle })
		return p
	end
	local function neon(cf: CFrame, t: Vector3, c: Color3?)
		table.insert(lumieres, pose(cf, t, c or lueur, M.Neon))
	end
	local function rivet(cf: CFrame, d: number)
		pose(cf, V(d, d, d), s.metal:Lerp(rgb(255, 255, 255), 0.35), M.SmoothPlastic, "boule")
	end
	-- Un losange gravé : creux sombre, puis pierre de couleur.
	local function losange(cf: CFrame, d: number, c: Color3)
		pose(cf * A(0, 0, rad(45)), V(d, d, 0.1), s.sombre)
		pose(cf * CF(0, 0, -0.04) * A(0, 0, rad(45)), V(d * 0.62, d * 0.62, 0.1), c, M.Neon)
	end

	-- 1. LE BAS. Une boîte de lumière à l'intérieur : elle brille entre les planches.
	neon(CF(0, H * 0.46, 0), V(L - 0.34, H * 0.78, P - 0.34))
	for i = 0, 2 do -- trois planches de chaque côté, séparées par une fente
		local y, h = 0.24 + i * 0.5, 0.42
		local c = if i % 2 == 0 then s.bois else s.bois2
		for _, z in { -1, 1 } do
			pose(CF(0, y + 0.02, z * (P / 2 - 0.1)), V(L - 0.2, h, 0.2), c)
			pose(CF((i - 1) * 0.7, y + 0.09, z * (P / 2)), V(0.9, 0.05, 0.03), c:Lerp(rgb(0, 0, 0), 0.28)) -- veine du bois
			pose(CF((1 - i) * 0.8, y - 0.08, z * (P / 2)), V(0.6, 0.04, 0.03), c:Lerp(rgb(0, 0, 0), 0.28))
		end
		for _, x in { -1, 1 } do
			pose(CF(x * (L / 2 - 0.1), y + 0.02, 0), V(0.2, h, P - 0.2), c)
		end
	end
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local q = CF(x * (L / 2 - 0.04), 0, z * (P / 2 - 0.04))
			pose(q * CF(0, H / 2, 0), V(0.44, H + 0.06, 0.44), s.metal, M.SmoothPlastic) -- montant
			pose(q * CF(0, 0.02, 0), V(0.62, 0.3, 0.62), s.sombre) -- pied
			pose(q * CF(0, H - 0.02, 0), V(0.56, 0.2, 0.56), s.sombre)
			for _, y in { 0.45, 0.8, 1.15 } do
				rivet(q * CF(0, y, z * 0.23), 0.17)
			end
		end
	end
	for _, z in { -1, 1 } do -- cerclage haut et bas
		pose(CF(0, H - 0.06, z * (P / 2 - 0.02)), V(L - 0.3, 0.2, 0.26), s.metal)
		pose(CF(0, 0.12, z * (P / 2 - 0.02)), V(L - 0.3, 0.18, 0.26), s.sombre)
		for i = -3, 3 do
			if math.abs(i) > 1 or z > 0 then
				rivet(CF(i * 0.42, H - 0.06, z * (P / 2 + 0.11)), 0.12)
			end
		end
	end
	for _, x in { -1, 1 } do
		pose(CF(x * (L / 2 - 0.02), H - 0.06, 0), V(0.26, 0.2, P - 0.3), s.metal)
		pose(CF(x * (L / 2 - 0.02), 0.12, 0), V(0.26, 0.18, P - 0.3), s.sombre)
		-- Une poignée de chaque côté.
		pose(CF(x * (L / 2 + 0.1), 0.86, 0), V(0.16, 0.5, 0.9), s.sombre)
		for _, z in { -0.34, 0.34 } do
			pose(CF(x * (L / 2 + 0.24), 0.9, z), V(0.24, 0.16, 0.16), s.metal)
		end
		pose(CF(x * (L / 2 + 0.36), 0.78, 0), V(0.14, 0.18, 0.86), s.metal)
		losange(CF(x * 1.05, 0.78, -P / 2 - 0.02), 0.42, accent) -- pierres gravées sur la façade
	end
	-- La plaque de la serrure.
	pose(CF(0, 0.86, -P / 2 - 0.06), V(0.94, 1, 0.16), s.sombre)
	pose(CF(0, 0.86, -P / 2 - 0.12), V(0.78, 0.84, 0.12), s.metal)
	pose(CF(0, 0.3, -P / 2 - 0.1) * A(0, 0, rad(45)), V(0.5, 0.5, 0.14), s.metal)
	for _, x in { -0.3, 0.3 } do
		for _, y in { 0.54, 1.18 } do
			rivet(CF(x, y, -P / 2 - 0.18), 0.12)
		end
	end
	neon(CF(0, 0.72, -P / 2 - 0.17), V(0.1, 0.26, 0.06)) -- trou de la clé
	table.insert(lumieres, pose(CF(0, 0.86, -P / 2 - 0.17), V(0.22, 0.22, 0.12), lueur, M.Neon, "boule"))

	-- 2. LE COUVERCLE, en demi-tonneau : des lattes posées sur un arc, avec de la lumière dessous.
	couvercle = true
	local n, rayon = 7, P / 2
	local function latte(i: number, r: number): CFrame -- la place de la latte i, tournée vers l'extérieur
		local a = rad(-90 + (i - 0.5) * 180 / n)
		return CF(0, math.cos(a) * r * 0.86, math.sin(a) * r) * A(math.atan2(math.sin(a) * 0.86, math.cos(a)), 0, 0)
	end
	local pas = 2 * rayon * math.sin(rad(90 / n))
	neon(CF(0, 0.24, 0), V(L - 0.4, 0.44, P - 0.44))
	neon(CF(0, 0.52, 0), V(L - 0.4, 0.5, P - 1.1))
	for i = 1, n do
		local c = if i % 2 == 0 then s.bois2 else s.bois
		pose(latte(i, rayon - 0.1), V(L - 0.24, 0.2, pas * 0.86), c)
		pose(latte(i, rayon - 0.1) * CF(if i % 2 == 0 then -0.5 else 0.6, 0.1, 0), V(0.8, 0.02, 0.05), c:Lerp(rgb(0, 0, 0), 0.28))
		for _, x in { -1, 1 } do
			pose(CF(x * (L / 2 - 0.05), 0, 0) * latte(i, rayon - 0.02), V(0.42, 0.28, pas * 1.06), s.metal) -- cercles de métal
			pose(CF(x * (L / 2 - 0.05), 0, 0) * latte(i, rayon + 0.03), V(0.22, 0.24, pas * 1.02), s.sombre)
			rivet(CF(x * (L / 2 - 0.05), 0, 0) * latte(i, rayon + 0.14), 0.15)
		end
		pose(latte(i, rayon - 0.03), V(0.62, 0.26, pas * 1.06), s.metal) -- l'arche du milieu
		pose(latte(i, rayon + 0.02), V(0.34, 0.24, pas * 1.02), accent)
	end
	for _, x in { -1, 1 } do -- les joues du couvercle
		for i, w in { 1, 0.93, 0.74 } do
			pose(CF(x * (L / 2 - 0.06), 0.17 + (i - 1) * 0.29, 0), V(0.2, 0.32, (P - 0.16) * w), if i == 2 then s.bois2 else s.bois)
		end
		losange(CF(x * (L / 2 + 0.06), 0.42, 0) * A(0, rad(-90 * x), 0), 0.46, accent)
	end
	for _, z in { -1, 1 } do
		pose(CF(0, 0.08, z * (P / 2 - 0.02)), V(L - 0.2, 0.2, 0.28), s.metal)
	end
	-- Le loquet, qui descend sur la serrure.
	pose(CF(0, 0.02, -P / 2 - 0.18), V(0.56, 0.52, 0.2), s.metal)
	pose(CF(0, 0.02, -P / 2 - 0.28), V(0.36, 0.32, 0.08), s.sombre)
	neon(CF(0, 0.02, -P / 2 - 0.31) * A(0, 0, rad(45)), V(0.17, 0.17, 0.08))
	if s.orne == "cornes" then
		-- Deux grandes cornes et une couronne de pointes : le coffre du Titan.
		for _, x in { -1, 1 } do
			local b = CF(x * 1.12, 0.86, -0.42)
			for i, q in { { 0.62, 0.5, 14 }, { 0.62, 0.38, 36 }, { 0.56, 0.24, 62 } } do
				b = b * A(0, 0, rad(-x * (if i == 1 then q[3] else 24))) * CF(0, q[1] * 0.5, 0)
				pose(b, V(q[2], q[1] * 1.12, q[2]), if i == 3 then rgb(255, 244, 214) else rgb(240, 222, 186):Lerp(rgb(150, 110, 70), 0.5 - i * 0.2))
				b = b * CF(0, q[1] * 0.5, 0)
			end
			pose(b * CF(0, 0.12, 0) * A(0, 0, rad(-x * 14)), V(0.13, 0.34, 0.13), rgb(255, 255, 255))
			pose(CF(x * 1.12, 0.94, -0.42) * A(0, 0, rad(-x * 14)), V(0.66, 0.22, 0.66), s.metal)
		end
		for i = -1, 1 do
			local h = if i == 0 then 0.62 else 0.42
			pose(CF(i * 0.36, 1.02 + h / 2 - 0.1, -0.1) * A(0, 0, rad(-i * 16)), V(0.24, h, 0.24), s.metal)
			pose(CF(i * 0.44, 1.02 + h, -0.1) * A(0, 0, rad(45 - i * 16)), V(0.24, 0.24, 0.24), accent, M.Neon)
		end
	elseif s.orne == "ecusson" then
		-- Un écusson et sa pierre bleue : le coffre du Soldat.
		pose(CF(0, 0.92, -0.5) * A(rad(-32), 0, 0), V(0.86, 0.2, 0.62), s.metal)
		pose(CF(0, 1.02, -0.55) * A(rad(-32), 0, 0) * A(0, rad(45), 0), V(0.36, 0.16, 0.36), accent, M.Neon)
	elseif s.orne == "corde" then
		-- Deux cordes serrées autour du couvercle, un nœud, et une planche de réparation clouée de travers : le coffre de la Recrue.
		local corde = rgb(226, 196, 134)
		for _, x in { -0.92, 0.92 } do
			for i = 1, n do
				for k, dx in { -0.09, 0.09 } do
					pose(CF(x + dx, 0, 0) * latte(i, rayon + 0.02), V(0.15, 0.16, pas * 1.08), if (i + k) % 2 == 0 then corde else corde:Lerp(rgb(0, 0, 0), 0.16))
				end
			end
			pose(CF(x, 0.86, -0.62) * A(rad(-40), 0, rad(18)), V(0.44, 0.26, 0.3), corde)
			pose(CF(x + 0.16, 0.7, -0.98) * A(rad(-64), 0, rad(24)), V(0.12, 0.12, 0.46), corde:Lerp(rgb(0, 0, 0), 0.12))
		end
		pose(CF(0, 0.98, -0.48) * A(rad(-32), rad(12), 0), V(0.74, 0.16, 0.5), s.metal)
		pose(CF(0, 1.07, -0.53) * A(rad(-32), 0, 0) * A(0, rad(45), 0), V(0.3, 0.14, 0.3), accent, M.Neon)
	elseif s.orne == "lames" then
		-- Deux longues lames croisées sur le couvercle, la garde en laiton et la poignée en cuir.
		for i, x in { -1, 1 } do
			local g = CF(0, 1.1 + i * 0.07, -0.34) * A(rad(-22), 0, 0) * A(0, rad(-x * 27), 0)
			for k = 0, 4 do -- la lame, en segments comme dans le jeu
				pose(g * CF(x * (-0.5 + k * 0.42), 0.06, 0), V(0.4, 0.06, 0.24), if k % 2 == 0 then rgb(236, 242, 250) else rgb(206, 216, 230))
			end
			pose(g * CF(x * 1.38, 0.06, 0) * A(0, rad(45), 0), V(0.17, 0.05, 0.17), rgb(236, 242, 250))
			pose(g * CF(x * -0.78, 0.06, 0), V(0.14, 0.2, 0.52), rgb(214, 162, 76))
			pose(g * CF(x * -1.14, 0.06, 0), V(0.6, 0.17, 0.2), rgb(112, 66, 38))
			pose(g * CF(x * -1.48, 0.06, 0), V(0.12, 0.22, 0.26), rgb(214, 162, 76))
		end
		pose(CF(0, 1.3, -0.4) * A(rad(-22), 0, 0) * A(0, rad(45), 0), V(0.4, 0.2, 0.4), accent, M.Neon)
	elseif s.orne == "gaz" then
		-- Deux bonbonnes couchées sur le couvercle et la bobine de câble au milieu : l'équipement tridimensionnel.
		for _, x in { -1, 1 } do
			local g = CF(x * 1.08, 1.12, -0.32)
			pose(g, V(1.1, 0.5, 0.5), rgb(226, 232, 236), M.SmoothPlastic, "cyl")
			for _, d in { -0.34, 0.34 } do
				pose(g * CF(d, 0, 0), V(0.12, 0.56, 0.56), s.metal, M.SmoothPlastic, "cyl")
			end
			pose(g * CF(x * 0.6, 0, 0), V(0.16, 0.34, 0.34), s.sombre, M.SmoothPlastic, "cyl")
			pose(g * CF(x * 0.72, 0, 0), V(0.14, 0.2, 0.2), s.metal, M.SmoothPlastic, "cyl")
			pose(g * CF(0, -0.3, 0), V(0.5, 0.22, 0.4), s.sombre)
		end
		local b = CF(0, 1.2, -0.5) * A(0, rad(90), 0) -- l'axe de la bobine regarde vers nous
		pose(b, V(0.34, 0.86, 0.86), rgb(70, 78, 84), M.SmoothPlastic, "cyl")
		for _, d in { -0.2, 0.2 } do
			pose(b * CF(d, 0, 0), V(0.09, 1.02, 1.02), s.metal, M.SmoothPlastic, "cyl")
		end
		for i = 0, 5 do
			local a = rad(i * 60)
			pose(b * CF(0.25, math.cos(a) * 0.32, math.sin(a) * 0.32), V(0.05, 0.17, 0.17), s.sombre, M.SmoothPlastic, "cyl")
		end
		pose(b * CF(0.27, 0, 0), V(0.1, 0.26, 0.26), accent, M.Neon, "cyl")
	elseif s.orne == "couronne" then
		-- Une grande couronne posée sur un coussin rouge, et des cristaux qui poussent aux deux coins : le coffre de la Légende.
		pose(CF(0, 1.06, -0.1), V(1.7, 0.26, 1.24), accent)
		pose(CF(0, 1.2, -0.1), V(1.44, 0.16, 1), accent:Lerp(rgb(255, 255, 255), 0.18))
		for i = 0, 9 do
			local a = rad(i * 36)
			local q = CF(math.sin(a) * 0.56, 1.44, -0.1 - math.cos(a) * 0.42) * A(0, -a, 0)
			pose(q, V(0.4, 0.36, 0.13), s.metal)
			pose(q * CF(0, -0.17, -0.02), V(0.42, 0.1, 0.16), s.sombre)
			if i % 2 == 0 then
				pose(q * CF(0, 0.34, 0), V(0.2, 0.42, 0.11), s.metal)
				pose(q * CF(0, 0.6, 0), V(0.2, 0.2, 0.2), rgb(255, 238, 170), M.SmoothPlastic, "boule")
				pose(q * CF(0, 0.02, -0.08) * A(0, 0, rad(45)), V(0.15, 0.15, 0.06), if i % 4 == 0 then accent else rgb(110, 232, 255), M.Neon)
			else
				pose(q * CF(0, 0.24, 0), V(0.14, 0.2, 0.1), s.metal)
			end
		end
		for _, x in { -1, 1 } do
			for _, k in { { 0, 0.62, 0.3, 10 }, { 0.24, 0.42, 0.22, 34 }, { -0.2, 0.36, 0.2, -20 } } do
				pose(CF(x * (1.42 + k[1] * 0.6), 0.82 + k[2] * 0.4, -0.34 + k[1]) * A(rad(-14), rad(30), rad(-x * k[4])), V(k[3], k[2] * 1.5, k[3]), rgb(126, 236, 255), M.Neon)
			end
		end
	end
	-- Des tas de pièces et de cristaux, qu'on voit quand il s'ouvre.
	couvercle = false
	for i = 1, 14 do
		local a, r = i * 2.4, 0.16 * i ^ 0.62
		local cf = CF(math.cos(a) * r * 1.9, H - 0.24 + (0.3 - r * 0.24), math.sin(a) * r)
		if i % 4 == 0 then
			pose(cf * A(0.4, a, 0.5), V(0.22, 0.5, 0.22), rgb(110, 232, 255), M.Neon)
		else
			pose(cf * A(i * 0.7, a, rad(62 + i * 9)), V(0.09, 0.44, 0.44), rgb(255, 196, 46), M.SmoothPlastic, "cyl")
		end
	end
	return m, pieces, lumieres
end

function Coffre3D.creer(parent: Instance, id: string, pos: UDim2, dim: UDim2): Coffre
	local v, monde, cam = Vignettes.vue(parent, pos, dim, id)
	v.Name = "Coffre"
	v.Ambient, v.LightColor, v.LightDirection = rgb(168, 160, 180), rgb(255, 246, 226), V(0.4, -0.9, 0.8)
	cam.FieldOfView, cam.CFrame = 30, if STYLES[id] and STYLES[id].grand then CFrame.lookAt(V(0, 4, -10.6), V(0, 1.82, 0)) else CFrame.lookAt(V(0, 3.7, -9.4), V(0, 1.38, 0))
	local m, pieces, lumieres = fabriquer(id)
	m.Parent = monde
	local fiche = Coffres.Liste[id]
	local lueur: Color3 = fiche.lueur
	local pivot = CF(0, H, P / 2 - 0.1)
	local t, angle, secousse, lacet = 0, 0, 0, 0.42
	local dernier = ""
	local function poser()
		local base = A(0, lacet + math.sin(t * 0.7) * 0.16, 0) * A(0, 0, math.sin(t * 47) * 0.05 * secousse) * CF(0, math.abs(math.sin(t * 31)) * 0.14 * secousse, 0)
		local cle = string.format("%.3f %.3f %.3f", t, angle, secousse)
		if cle == dernier then
			return
		end
		dernier = cle
		local haut = base * pivot * A(rad(angle), 0, 0) * CF(0, 0, -(P / 2 - 0.1))
		for _, x in pieces do
			x.p.CFrame = (if x.couvercle then haut else base) * x.cf
		end
		-- La lumière des fentes respire doucement.
		local k = 0.5 + 0.5 * math.sin(t * 2.2)
		local c = lueur:Lerp(Color3.new(1, 1, 1), 0.12 + 0.2 * k + math.min(0.5, angle / 160))
		for _, p in lumieres do
			p.Color = c
		end
	end
	poser()
	return {
		o = v,
		avancer = function(dt: number)
			t += dt
			poser()
		end,
		ouvrir = function(degres: number)
			angle = degres
		end,
		secouer = function(force: number)
			secousse = force
		end,
		tourner = function(a: number)
			lacet = a
		end,
	}
end

return Coffre3D
