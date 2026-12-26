--!strict
-- LE DÉCOR LOINTAIN : le paysage jusqu'à l'horizon, montagnes comprises, et la silhouette de la ville quand on en est loin.
-- Rien ici n'arrête le joueur ni ne fait d'ombre. Construit chez chaque joueur : Roblox ne l'enlève donc jamais, même au bout de la map.
-- Le paysage simple passe quelques studs sous le vrai sol : de près on ne voit que le vrai, de loin l'un prend la suite de l'autre.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.MapConfig)
local Paysage = require(Vertige.Commun.Paysage)
local Cartes = require(Vertige.Commun.Cartes)
local Atelier = require(script.Parent.Atelier)
local Brulure = require(script.Parent.Brulure)
local Contexte = require(script.Parent.Contexte)
local Images = require(script.Parent.Images)
local Modeles = require(script.Parent.Modeles)
local Pieces = require(script.Parent.Pieces)
local Horizon = {}
local V = Vector3.new
local LOT = 512 -- côté d'un quartier de silhouettes
local PRES = 1050 -- plus près que ça, les vraies maisons sont là : la silhouette s'efface

Horizon.id = "" -- la map construite
Horizon.pret = false -- vrai quand tout est posé
Horizon.simple = false -- vrai si Roblox a refusé les modèles : paysage de secours
local dossier: Folder? = nil
local quartiers: { { p: MeshPart, centre: Vector3, vu: boolean } } = {}
local images: { any } = {} -- images que Roblox n'a pas voulu figer : à jeter avec le reste
local numero = 0

local function vider()
	numero += 1
	Horizon.id, Horizon.pret = "", false
	table.clear(quartiers)
	if dossier then
		dossier:Destroy()
		dossier = nil
	end
	for _, i in images do
		Atelier.jeter(i)
	end
	table.clear(images)
end

type Trace = { P: { Vector3 }, N: { Vector3 }?, U: { Vector2 }, T: { number }, F: { number }? }
-- Fabrique une pièce avec des points, leurs couleurs et leurs triangles. `F` : l'orientation de chaque face, sinon celle des points.
local function maille(t: Trace, contenu: Content?): MeshPart
	local bas, haut = V(1, 1, 1) * math.huge, V(1, 1, 1) * -math.huge
	for _, p in t.P do
		bas, haut = bas:Min(p), haut:Max(p)
	end
	local milieu = (bas + haut) / 2
	local mesh = Atelier.maillage()
	local ids, us, ns = table.create(#t.P, 0), table.create(#t.U, 0), {} :: { number }
	for i, p in t.P do
		ids[i] = mesh:AddVertex(p - milieu)
		us[i] = mesh:AddUV(t.U[i])
		if i % 400 == 0 then
			Images.souffler()
		end
	end
	if t.N then
		for i, n in t.N do
			ns[i] = mesh:AddNormal(n)
		end
	end
	for i = 1, #t.T, 3 do
		local a, b, c = t.T[i], t.T[i + 1], t.T[i + 2]
		local f = mesh:AddTriangle(ids[a], ids[b], ids[c])
		mesh:SetFaceUVs(f, { us[a], us[b], us[c] })
		if t.N then
			mesh:SetFaceNormals(f, { ns[a], ns[b], ns[c] })
		end
		if i % 900 == 1 then
			Images.souffler()
		end
	end
	local p = Modeles.pieceFigee(mesh)
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = Color3.new(1, 1, 1)
	if contenu then
		p.TextureContent = contenu
	end
	p.Size = haut - bas
	p.CFrame = CFrame.new(milieu)
	return p
end

-- Une dalle de paysage, taillée dans une grille de hauteurs.
local function dalle(h: { number }, n: number, pas: number, demi: number, i0: number, j0: number, k: number, saut: number): Trace
	local m = k // saut
	local P, N, U, T = {}, {}, {}, {}
	local large = demi * 2
	local function y(i: number, j: number): number
		return h[math.clamp(j, 0, n - 1) * n + math.clamp(i, 0, n - 1) + 1]
	end
	for b = 0, m do
		for a = 0, m do
			local i, j = i0 + a * saut, j0 + b * saut
			local x, z = i * pas - demi, j * pas - demi
			table.insert(P, V(x, y(i, j), z))
			table.insert(N, V(y(i - 1, j) - y(i + 1, j), pas * 2, y(i, j - 1) - y(i, j + 1)).Unit)
			table.insert(U, Vector2.new((x + demi) / large, (z + demi) / large))
		end
	end
	for b = 0, m - 1 do
		for a = 0, m - 1 do
			local q = b * (m + 1) + a + 1
			for _, v in { q, q + m + 1, q + 1, q + 1, q + m + 1, q + m + 2 } do
				table.insert(T, v)
			end
		end
	end
	return { P = P, N = N, U = U, T = T }
end

-------------------------------------------------------------- Les silhouettes
local COINS = {} :: { Vector3 }
for i = 0, 7 do
	COINS[i + 1] = V(if i % 2 == 1 then 0.5 else -0.5, if i // 2 % 2 == 1 then 0.5 else -0.5, if i // 4 == 1 then 0.5 else -0.5)
end
local FACES: { [number]: { { number } } } = {
	[0] = { { 1, 5, 7, 3 }, { 2, 4, 8, 6 }, { 3, 7, 8, 4 }, { 1, 3, 4, 2 }, { 5, 6, 8, 7 } }, -- boîte sans dessous
	[1] = { { 1, 2, 8, 7 }, { 5, 6, 8, 7 }, { 1, 5, 7 }, { 2, 8, 6 } }, -- toit en pente : plein du côté +Z
	[2] = { { 1, 4, 2 }, { 2, 4, 6 }, { 1, 5, 4 }, { 5, 6, 4 } }, -- coin de toit : la pointe est en +X, -Z
}
local BALLE: { { Vector3 } } = {}
do
	local function p(a: number, b: number): Vector3
		return V(math.cos(a) * math.sin(b), math.cos(b), math.sin(a) * math.sin(b)) * 0.5
	end
	local n, m = 7, 4
	for i = 0, m - 1 do
		for j = 0, n - 1 do
			local a0, a1 = j / n * math.pi * 2, (j + 1) / n * math.pi * 2
			local b0, b1 = i / m * math.pi, (i + 1) / m * math.pi
			table.insert(BALLE, if i == 0 then { p(a0, 0), p(a1, b1), p(a0, b1) } elseif i == m - 1 then { p(a0, b0), p(a1, b0), p(a0, math.pi) } else { p(a0, b0), p(a1, b0), p(a1, b1), p(a0, b1) })
		end
	end
end
local ROND: { { Vector3 } } = {}
do
	local n = 8
	local haut = {}
	for j = 0, n - 1 do
		local a0, a1 = j / n * math.pi * 2, (j + 1) / n * math.pi * 2
		local y0, z0, y1, z1 = math.cos(a0) / 2, math.sin(a0) / 2, math.cos(a1) / 2, math.sin(a1) / 2
		table.insert(ROND, { V(-0.5, y0, z0), V(-0.5, y1, z1), V(0.5, y1, z1), V(0.5, y0, z0) })
		haut[j + 1] = V(0.5, y0, z0)
	end
	table.insert(ROND, haut)
end
local function tracer(formes: { Paysage.Forme }): Trace
	local P, N, U, T = {}, {}, {}, {}
	for _, f in formes do
		local uv = Vector2.new((f.t0 % 16 + 0.5) / 16, (f.t0 // 16 + 0.5) / 16)
		local t = V(math.max(0.5, f.t.X - 0.6), math.max(0.5, f.t.Y - 0.6), math.max(0.5, f.t.Z - 0.6)) -- un peu plus petite que la vraie
		local faces: { { Vector3 } } = if f.sorte == 3 then BALLE elseif f.sorte == 4 then ROND else {}
		if f.sorte < 3 then
			for _, ids in FACES[f.sorte] do
				local l = {}
				for _, i in ids do
					table.insert(l, COINS[i])
				end
				table.insert(faces, l)
			end
		end
		for _, face in faces do
			local l = {}
			for _, c in face do
				table.insert(l, f.cf * (c * t))
			end
			local n = (l[2] - l[1]):Cross(l[3] - l[1])
			if n.Magnitude > 1e-3 then
				n = n.Unit
				local milieu = Vector3.zero
				for _, p in l do
					milieu += p / #l
				end
				-- Toujours tournée vers dehors.
				local centre = f.cf.Position
				if f.sorte == 1 then
					centre = f.cf * (V(0, -0.2, 0.2) * t)
				elseif f.sorte == 2 then
					centre = f.cf * (V(0.1, -0.3, -0.1) * t)
				end
				local envers = n:Dot(milieu - centre) < 0
				if envers then
					n = -n
				end
				if n.Y > -0.8 then
					local d = #P
					for _, p in l do
						table.insert(P, p)
						table.insert(N, n)
						table.insert(U, uv)
					end
					for i = 2, #l - 1 do
						table.insert(T, d + 1)
						table.insert(T, d + if envers then i + 1 else i)
						table.insert(T, d + if envers then i else i + 1)
					end
				end
			end
		end
	end
	return { P = P, N = N, U = U, T = T }
end

-------------------------------------------------------------- Construction
-- Si Roblox refuse les modèles faits par le code : de grandes plaines et une chaîne de montagnes en rochers.
local function secours(d: Folder, carte: any)
	Horizon.simple = true
	local herbe = (carte.couleurs and carte.couleurs.Grass) or Color3.fromRGB(106, 127, 63)
	local n = math.floor(C.Etendue.Horizon / 2048 + 0.5)
	for i = -n, n - 1 do
		for j = -n, n - 1 do
			local p = Instance.new("Part")
			p.Name = "Plaine"
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Material, p.Color = Enum.Material.Grass, herbe
			p.Size = V(2048, 4, 2048)
			p.CFrame = CFrame.new((i + 0.5) * 2048, -44, (j + 0.5) * 2048)
			p.Parent = d
		end
	end
	Pieces.preparer("d_rocher_pierre")
	for i = 1, 46 do
		local a = i / 46 * math.pi * 2
		local r = carte.limite + 2400 + (i * 0.618 % 1) * 2200
		local x = Pieces.creer("d_rocher_pierre", Color3.fromRGB(128, 134, 146), Enum.Material.Slate)
		if x then
			x.p.Parent = d
			local k = 210 + (i * 0.382 % 1) * 160
			Pieces.poser(x, CFrame.new(math.cos(a) * r, -120, math.sin(a) * r) * CFrame.Angles(0, i * 1.9, 0), V(k, k * (0.8 + i % 3 * 0.2), k))
		end
	end
end

local function construire(id: string, carte: any, moi: number)
	local d = Instance.new("Folder")
	d.Name = "Horizon"
	d.Parent = workspace
	dossier = d
	local b = Images.lire("paysage_" .. id .. "_donnees")
	local p = if b then Paysage.lire(b, carte) else nil
	if not p then
		p = Paysage.lire(Paysage.fabriquer(carte, {}, true, Images.souffler), carte)
	end
	if not p or moi ~= numero then
		return
	end
	local grossier = Contexte.options.qualite == "basse" or not Atelier.fige
	local function peinture(bi: buffer): Content?
		local ok, contenu, garde: any = pcall(Images.contenu :: any, bi)
		if ok and garde then
			table.insert(images, garde)
		end
		return if ok then contenu else nil
	end
	local pres, loin = peinture(p.imagePres), peinture(p.imageLoin)
	-- Du plus proche au plus lointain, trois pièces à la fois.
	local travaux: { { r: number, f: () -> () } } = {}
	local function prevoir(x: number, z: number, f: () -> ())
		table.insert(travaux, { r = math.sqrt(x * x + z * z), f = f })
	end
	local PETITE = 1024
	local kp, kl = PETITE // p.pasPres, Paysage.TUILE // p.pasLoin
	local tp, tl = Paysage.PRES * 2 // PETITE, p.demi * 2 // Paysage.TUILE
	local herbe = carte.couleurs and carte.couleurs.Grass or Color3.fromRGB(106, 127, 63)
	local function poser(t: Trace, contenu: Content?, nom: string): MeshPart
		local m = maille(t, contenu)
		m.Name = nom
		if not contenu then
			m.Color = herbe
		end
		if moi == numero then
			m.Parent = d
		else
			m:Destroy()
		end
		return m
	end
	for j = 0, tp - 1 do
		for i = 0, tp - 1 do
			local bord = i == 0 or j == 0 or i == tp - 1 or j == tp - 1
			prevoir((i + 0.5) * PETITE - Paysage.PRES, (j + 0.5) * PETITE - Paysage.PRES, function()
				poser(dalle(p.pres, p.nPres, p.pasPres, Paysage.PRES, i * kp, j * kp, kp, if grossier and not bord then 2 else 1), pres, "Pres")
			end)
		end
	end
	local trou = (p.demi - Paysage.PRES) // Paysage.TUILE
	for j = 0, tl - 1 do
		for i = 0, tl - 1 do
			local x, z = (i + 0.5) * Paysage.TUILE - p.demi, (j + 0.5) * Paysage.TUILE - p.demi
			local dedans = i >= trou and j >= trou and i < tl - trou and j < tl - trou
			if not dedans and x * x + z * z < (p.demi + 900) ^ 2 then
				local colle = i >= trou - 1 and j >= trou - 1 and i <= tl - trou and j <= tl - trou
				prevoir(x, z, function()
					poser(dalle(p.loin, p.nLoin, p.pasLoin, p.demi, i * kl, j * kl, kl, if grossier and not colle then 2 else 1), loin, "Loin")
				end)
			end
		end
	end
	-- La ville, quartier par quartier.
	if #p.formes > 0 and p.imageTeintes then
		local teintes = peinture(p.imageTeintes)
		local lots: { [string]: { Paysage.Forme } } = {}
		for _, f in p.formes do
			local cle = math.floor(f.cf.X / LOT) .. " " .. math.floor(f.cf.Z / LOT)
			local l = lots[cle]
			if not l then
				l = {}
				lots[cle] = l
			end
			table.insert(l, f)
		end
		if teintes then
			for _, l in lots do
				prevoir(l[1].cf.X, l[1].cf.Z, function()
					local m = poser(tracer(l), teintes, "Silhouettes")
					m.LocalTransparencyModifier = 1
					table.insert(quartiers, { p = m, centre = m.Position, vu = false })
				end)
			end
		end
	end
	table.sort(travaux, function(x, y)
		return x.r < y.r
	end)
	local suivant, ouvriers, rates = 0, 0, 0
	for _ = 1, 3 do
		ouvriers += 1
		task.spawn(function()
			while suivant < #travaux and moi == numero and rates < 4 do
				suivant += 1
				local t = travaux[suivant]
				local ok = pcall(t.f)
				if not ok then
					rates += 1
					task.wait(0.4)
					ok = pcall(t.f)
				end
				if ok then
					rates = 0
				end
				Images.souffler()
			end
			ouvriers -= 1
		end)
	end
	while ouvriers > 0 do
		task.wait(0.05)
	end
	if moi ~= numero then
		return
	end
	if rates >= 4 then
		d:ClearAllChildren()
		table.clear(quartiers)
		secours(d, carte)
	end
	Horizon.pret = true
end

-- Prépare le paysage de cette map, sans faire attendre. Rejouer la même map ne refait rien.
function Horizon.montrer(id: string)
	if Horizon.id == id then
		if dossier then
			dossier.Parent = workspace
		end
		return
	end
	vider()
	Horizon.id = id
	local moi = numero
	task.spawn(function()
		local ok, e = pcall(function(): any
			construire(id, Cartes[id], moi)
			return nil
		end)
		if not ok then
			warn(`VERTIGE : le décor lointain n'a pas pu se construire ({e}).`)
		end
	end)
end
-- Retour à l'accueil : le paysage est gardé de côté pour la prochaine fois.
function Horizon.cacher()
	if dossier then
		dossier.Parent = nil
	end
end

local attente = 0
function Horizon.avancer(dt: number)
	attente -= dt
	local cam = workspace.CurrentCamera
	if attente > 0 or not cam or not dossier or not dossier.Parent then
		return
	end
	attente = 0.25
	local o = cam.CFrame.Position
	for _, q in quartiers do
		local t = q.p.Size
		local dx, dz = math.max(0, math.abs(o.X - q.centre.X) - t.X / 2), math.max(0, math.abs(o.Z - q.centre.Z) - t.Z / 2)
		local d = math.sqrt(dx * dx + dz * dz)
		local vu = d > (if q.vu then PRES - 60 else PRES) and Brulure.part(q.centre.X, q.centre.Z) == nil
		if vu ~= q.vu then
			q.vu = vu
			q.p.LocalTransparencyModifier = if vu then 0 else 1
		end
	end
end

return Horizon
