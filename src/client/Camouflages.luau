--!strict
--!native
--!optimize 2
-- Les camouflages vivants des lames : chaque motif de Config/Camouflages est peint point par point dans une petite image, qui change sans arrêt.
-- Une seule image par motif, partagée par toutes les lames qui le portent : ça ne coûte presque rien.
-- Les images de l'animation sont préparées une par une, puis rejouées en boucle.
local AssetService = game:GetService("AssetService")
local RunService = game:GetService("RunService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Config = require(Vertige.Config.Camouflages)
local Camouflages = {}
local L, H, N = Config.Largeur, Config.Hauteur, Config.Images
local HAUT = 18.4 -- longueur de la lame, comptée en largeurs de lame : les dessins gardent leurs proportions

-------------------------------------------------------------- Bruit doux qui se répète : l'animation boucle sans couture
local HASARD: { number } = table.create(512)
do
	local r = Random.new(20261226)
	for i = 1, 512 do
		HASARD[i] = r:NextNumber()
	end
end
local function tirage(x: number, y: number): number
	return HASARD[(x * 57 + y * 131) % 512 + 1]
end
-- `tour` : le dessin recommence après ce nombre de cases, en y.
local function bruit(x: number, y: number, tour: number, graine: number): number
	local x0, y0 = math.floor(x), math.floor(y)
	local u, v = x - x0, y - y0
	u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
	local y1 = (y0 + 1) % tour + graine
	y0 = y0 % tour + graine
	local a, b, c, d = tirage(x0, y0), tirage(x0 + 1, y0), tirage(x0, y1), tirage(x0 + 1, y1)
	return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v
end

local TAU = math.pi * 2
type Couleurs = { { number } }
-- Une couleur entre toutes celles du motif. k : de 0 (première) à 1 (dernière).
local function teinte(c: Couleurs, k: number): (number, number, number)
	local n = #c
	if n == 1 then
		return c[1][1], c[1][2], c[1][3]
	end
	local p = math.clamp(k, 0, 1) * (n - 1)
	local i = math.min(math.floor(p), n - 2)
	local f = p - i
	local a, b = c[i + 1], c[i + 2]
	return a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f, a[3] + (b[3] - a[3]) * f
end

-------------------------------------------------------------- Les motifs. x : de 0 (tranchant) à 1 (dos). y : de 0 (pointe) à 18,4 (garde). p : de 0 à 1, l'instant de la boucle.
type Motif = (number, number, number, Couleurs, number) -> (number, number, number)
local MOTIFS: { [string]: Motif } = {
	-- Métal brossé, avec un reflet qui file le long de la lame.
	metal = function(x, y, p, c)
		local brosse = bruit(x * 14, y * 0.7, 64, 3) * 0.16
		local reflet = math.exp(-((y - x * 1.4 - (p * 1.5 - 0.2) * HAUT) / 1.1) ^ 2) * 0.55
		return teinte(c, 0.36 + brosse + (if x < 0.4 then 0.28 - x * 0.4 else 0) + reflet)
	end,
	-- Les flammes montent de la garde vers la pointe.
	feu = function(x, y, p, c)
		local a = bruit(x * 2.6 + 0.7, y * 0.75 + p * 14, 14, 11)
		local b = bruit(x * 5.4, y * 1.5 + p * 28, 28, 47)
		local bord = 1 - math.abs(x - 0.45) * 0.9
		return teinte(c, (a * 0.75 + b * 0.4) * 1.05 * bord + (y / HAUT - 0.5) * 0.45 + 0.02)
	end,
	-- Une roche noire dont les fissures coulent et respirent.
	lave = function(x, y, p, c)
		local o = bruit(x * 1.5 + 3, y * 0.6 + p * 4, 4, 91) * 1.4
		local a = 1 - math.abs(bruit(x * 2.4 + o, y * 1.0 + o, 64, 23) * 2 - 1)
		local b = 1 - math.abs(bruit(x * 5 + o, y * 2.2, 64, 61) * 2 - 1)
		local f = a ^ 5 * 0.95 + b ^ 9 * 0.45
		local bat = 0.82 + 0.18 * math.sin(p * TAU + y * 0.7)
		return teinte(c, 0.12 + 0.12 * bruit(x * 9, y * 4, 128, 7) + f * bat)
	end,
	-- Des reflets d'eau qui dansent.
	eau = function(x, y, p, c)
		local a = 1 - math.abs(bruit(x * 2.2 + math.sin(p * TAU) * 0.35, y * 1.1 + p * 8, 8, 17) * 2 - 1)
		local b = 1 - math.abs(bruit(x * 2.7 + 5, y * 1.3 - p * 8, 8, 71) * 2 - 1)
		local v = a * b
		return teinte(c, 0.14 + 0.24 * bruit(x * 1.4, y * 0.5 + p * 4, 4, 5) + v ^ 3 * 0.85)
	end,
	-- De vrais arcs électriques, jamais deux fois au même endroit.
	eclair = function(x, y, p, c, i)
		local v = 0
		for k = 1, 2 do
			local g = math.floor(i / 2) * 37 + k * 101
			local centre = 0.5 + (bruit(y * 1.1, g % 97, 1024, g % 211) - 0.5) * 1.5 + (bruit(y * 4.5, 3, 1024, g % 157) - 0.5) * 0.45
			local d = math.abs(x - centre)
			local fort = if bruit(y * 0.35, g % 53, 1024, 9) > 0.38 then 1 else 0.18
			v += fort * (0.05 / (d + 0.05) + 0.22 * math.exp(-d * 5))
		end
		return teinte(c, 0.06 + v * 0.8)
	end,
	-- De la mousse, des feuilles et une veine de sève qui circule.
	verdure = function(x, y, p, c)
		local r, g, b = teinte(c, 0.1 + 0.3 * bruit(x * 6, y * 3, 128, 13))
		for q = 0, 1 do
			local e = 1.15 - q * 0.35
			local cx, cy = math.floor(x / e * 2 + q * 0.5), math.floor(y / e + q * 0.5)
			local h1, h2 = tirage(cx + q * 7, cy), tirage(cx + 31, cy + q * 13)
			local fx = (x / e * 2 + q * 0.5 - cx - 0.5) * 0.5
			local fy = y / e + q * 0.5 - cy - 0.5
			local angle = h1 * TAU + math.sin(p * TAU + h2 * TAU) * 0.22
			local co, si = math.cos(angle), math.sin(angle)
			local lx, ly = fx * co + fy * si, fy * co - fx * si
			local large = 0.2 * (1 - (lx / 0.46) ^ 2)
			if math.abs(lx) < 0.46 and math.abs(ly) < large then
				local veine = if math.abs(ly) < 0.025 then 0.14 else 0
				r, g, b = teinte(c, 0.36 + h2 * 0.32 + veine - math.abs(ly) * 0.5)
			end
		end
		local seve = math.exp(-((y - (1 - p) * HAUT * 1.3 + HAUT * 0.15) / 0.8) ^ 2) * math.exp(-((x - 0.5 - math.sin(y * 1.3) * 0.2) / 0.1) ^ 2)
		local s = c[#c]
		return r + (s[1] - r) * seve, g + (s[2] - g) * seve, b + (s[3] - b) * seve
	end,
	-- De la glace taillée, avec des éclats qui s'allument.
	givre = function(x, y, p, c)
		local d1, d2, qui = 9, 9, 0
		local X, Y = x * 2.2, y * 1.1
		local ix, iy = math.floor(X), math.floor(Y)
		for a = -1, 1 do
			for b = -1, 1 do
				local h1, h2 = tirage(ix + a + 5, iy + b), tirage(ix + a, iy + b + 77)
				local d = (ix + a + h1 - X) ^ 2 + (iy + b + h2 - Y) ^ 2
				if d < d1 then
					d1, d2, qui = d, d1, h1
				elseif d < d2 then
					d2 = d
				end
			end
		end
		local arete = 1 - math.clamp((math.sqrt(d2) - math.sqrt(d1)) * 9, 0, 1)
		local eclat = math.max(0, math.sin(p * TAU + qui * 40)) ^ 8
		return teinte(c, 0.22 + qui * 0.42 + arete * 0.6 + eclat * 0.4)
	end,
	-- Des taches de camouflage qui glissent lentement.
	taches = function(x, y, p, c)
		local o = math.sin(p * TAU) * 0.35
		local a = bruit(x * 1.5 + 2 + o, y * 0.75, 64, 33) * 0.7 + bruit(x * 3.4, y * 1.7 + o, 64, 81) * 0.3
		local k = if a < 0.4 then 0 elseif a < 0.52 then 1 elseif a < 0.64 then 2 else 3
		local q = c[math.min(#c, k + 1)]
		local grain = 0.92 + 0.12 * bruit(x * 12, y * 12, 256, 3)
		return q[1] * grain, q[2] * grain, q[3] * grain
	end,
	-- L'acier plié des vieux forgerons : des vagues qui ondulent.
	damas = function(x, y, p, c)
		local o = bruit(x * 1.6, y * 0.8, 64, 19) * 7 + math.sin(p * TAU + y * 0.5) * 0.5
		local v = 0.5 + 0.5 * math.sin(o * 2.4 + x * 5 + y * 1.1)
		local reflet = math.exp(-((y - (p * 1.5 - 0.2) * HAUT) / 1.4) ^ 2) * 0.4
		return teinte(c, v * v * 0.8 + 0.08 + reflet)
	end,
	-- Un liquide toxique où montent des bulles.
	bulles = function(x, y, p, c)
		local k = 0.16 + 0.34 * bruit(x * 2 + math.sin(p * TAU) * 0.3, y * 0.7 + p * 4, 4, 41)
		for q = 0, 1 do
			local tour = 16
			local Y = y * (0.9 + q * 0.6) + p * tour
			local cy = math.floor(Y)
			local h1, h2 = tirage(q * 9 + 3, cy % tour + 200 + q * 40), tirage(q * 9 + 5, cy % tour + 300)
			local d = math.sqrt((x - 0.15 - h1 * 0.7) ^ 2 + ((Y - cy - 0.5) / (0.9 + q * 0.6)) ^ 2)
			local rayon = 0.1 + h2 * 0.2
			if d < rayon then
				k += 0.14 + (d / rayon) ^ 4 * 0.6
			end
		end
		return teinte(c, k)
	end,
	-- Des pétales de cerisier qui tombent le long de la lame.
	petales = function(x, y, p, c)
		local r, g, b = teinte(c, 0.05 + 0.3 * bruit(x * 1.8, y * 0.5, 64, 29))
		for q = 0, 2 do
			local tour, e = 12, 1.05 + q * 0.3
			local Y = y / e - p * tour + q * 0.4
			local cy = math.floor(Y)
			local n = cy % tour
			local h1, h2 = tirage(q * 11 + 1, n + 60), tirage(q * 11 + 4, n + 160)
			local fx, fy = x - 0.1 - h1 * 0.8, (Y - cy - 0.5) * e
			local angle = h2 * TAU + p * TAU
			local co, si = math.cos(angle), math.sin(angle)
			local lx, ly = fx * co + fy * si, fy * co - fx * si
			local d = (lx / 0.27) ^ 2 + (ly / 0.15) ^ 2
			if d < 1 and not (lx > 0.16 and math.abs(ly) < 0.05) then
				r, g, b = teinte(c, 0.66 + h2 * 0.2 + (1 - d) * 0.14)
			end
		end
		return r, g, b
	end,
	-- De l'or liquide.
	["or"] = function(x, y, p, c)
		local o = bruit(x * 1.4 + 1, y * 0.55 + p * 4, 4, 51) * 3 + bruit(x * 3, y * 1.2 - p * 8, 8, 15)
		local v = 0.5 + 0.5 * math.sin(o * 3.2 + x * 2)
		return teinte(c, 0.2 + v ^ 1.6 * 0.72 + math.max(0, math.sin(o * 6)) ^ 12 * 0.3)
	end,
	-- Une nébuleuse et ses étoiles qui scintillent.
	galaxie = function(x, y, p, c)
		local a = bruit(x * 1.7 + math.sin(p * TAU) * 0.25, y * 0.55 + p * 3, 3, 63) * 0.65 + bruit(x * 4, y * 1.5, 64, 27) * 0.35
		local r, g, b = teinte(c, (a - 0.28) * 1.25)
		local cx, cy = math.floor(x * 5), math.floor(y * 4)
		local h1 = tirage(cx + 9, cy + 41)
		if h1 > 0.8 then
			local d = math.sqrt((x * 5 - cx - 0.5) ^ 2 + (y * 4 - cy - 0.5) ^ 2)
			local s = math.clamp(1 - d * 2.4, 0, 1) * (0.35 + 0.65 * math.max(0, math.sin(p * TAU + h1 * 90)))
			r, g, b = r + (1 - r) * s, g + (1 - g) * s, b + (1 - b) * s
		end
		return r, g, b
	end,
	-- Toutes les couleurs, en vagues.
	aurore = function(x, y, p)
		local t = (y / HAUT * 1.0 + bruit(x * 1.4, y * 0.4, 64, 37) * 0.35 - p) % 1
		local v = 0.72 + 0.28 * bruit(x * 3, y * 0.9 + p * 6, 6, 77)
		local function f(d: number): number
			return (0.58 + 0.42 * math.cos(TAU * (t + d))) * v
		end
		return f(0) + 0.06, f(0.67) + 0.06, f(0.33) + 0.06
	end,
	-- Une fumée noire bordée de violet.
	ombre = function(x, y, p, c)
		local a = bruit(x * 2.2 + 1, y * 0.8 + p * 8, 8, 43)
		local b = bruit(x * 4.5, y * 1.8 + p * 16, 16, 87)
		local v = 1 - math.abs((a * 0.7 + b * 0.3) * 2 - 1)
		return teinte(c, 0.1 + v ^ 6 * 0.9 + (if x < 0.12 then 0.3 else 0))
	end,
}
Camouflages.Motifs = MOTIFS

-------------------------------------------------------------- Une image vivante par motif
type Vivant = { id: string, image: any, contenu: any, images: { buffer }, n: number, pos: number, porteurs: { [BasePart]: boolean }, vu: number, fiche: any, couleurs: Couleurs, derniere: number?, chantier: buffer?, ligne: number }
local vivants: { [string]: Vivant } = {}
local impossible = false -- Roblox refuse les images modifiables : les lames gardent alors une couleur unie

type Fiche = { fiche: any, couleurs: Couleurs }
function Camouflages.fiche(id: string): Fiche?
	local f = Config.Liste[id]
	if not f then
		return nil
	end
	local couleurs: Couleurs = {}
	for _, c in f.couleurs do
		table.insert(couleurs, { c.R, c.G, c.B })
	end
	return { fiche = f, couleurs = couleurs }
end
-- Une image du motif, point par point. i : de 1 à Images. de, a : seulement ces lignes (pour ne jamais ralentir le jeu).
local function peindre(v: Fiche, i: number, dans: buffer?, de: number?, a: number?): buffer
	local b = dans or buffer.create(L * H * 4)
	local f = MOTIFS[v.fiche.motif] or MOTIFS.metal
	local c = v.couleurs
	local p = (i - 1) / N
	local o = (de or 0) * L * 4
	for ligne = de or 0, a or H - 1 do
		local y = (ligne + 0.5) / H * HAUT
		for col = 0, L - 1 do
			local x = (col + 0.5) / L
			local r, g, bl = f(x, y, p, c, i)
			-- Le fil de la lame accroche la lumière.
			local fil = if x < 0.09 then 0.3 else 0
			buffer.writeu8(b, o, math.clamp((r + (1 - r) * fil) * 255, 0, 255) // 1)
			buffer.writeu8(b, o + 1, math.clamp((g + (1 - g) * fil) * 255, 0, 255) // 1)
			buffer.writeu8(b, o + 2, math.clamp((bl + (1 - bl) * fil) * 255, 0, 255) // 1)
			buffer.writeu8(b, o + 3, 255)
			o += 4
		end
	end
	return b
end
Camouflages.peindre = peindre

local function ecrire(v: Vivant, b: buffer)
	v.image:WritePixelsBuffer(Vector2.zero, Vector2.new(L, H), b)
end
local function vivant(id: string): Vivant?
	local v = vivants[id]
	if v or impossible then
		return v
	end
	local f = Camouflages.fiche(id)
	if not f then
		return nil
	end
	local ok = pcall(function()
		local image = (AssetService :: any):CreateEditableImage({ Size = Vector2.new(L, H) })
		assert(image, "pas de place")
		local n: Vivant = { id = id, image = image, contenu = Content.fromObject(image), images = {}, n = 0, pos = 1, porteurs = setmetatable({}, { __mode = "k" }) :: any, vu = os.clock(), fiche = f.fiche, couleurs = f.couleurs, ligne = 0 }
		n.images[1] = peindre(f, 1)
		n.n = 1
		ecrire(n, n.images[1])
		vivants[id] = n
	end)
	if not ok then
		impossible = true
		warn("VERTIGE : ce Roblox refuse les images animées. Les lames gardent une couleur unie.")
	end
	return vivants[id]
end

-- La couleur moyenne d'un camouflage, pour les endroits sans image.
function Camouflages.couleur(id: string): Color3
	local f = Config.Liste[id] or Config.Liste.acier
	local c = f.couleurs
	return if f.motif == "aurore" then Color3.fromRGB(255, 120, 200) elseif #c > 2 then (c[2] :: Color3):Lerp(c[3], 0.45) else (c[1] :: Color3):Lerp(c[#c], 0.6)
end
function Camouflages.trainee(id: string): Color3
	return (Config.Liste[id] or Config.Liste.acier).trainee
end

-- Peint une pièce de lame. Elle suit le motif tant qu'elle existe.
function Camouflages.poser(p: BasePart, id: string)
	local f = Config.Liste[id] or Config.Liste.acier
	p.Color = Camouflages.couleur(id)
	p.Material = if (f.lueur or 0) > 0.6 then Enum.Material.SmoothPlastic else Enum.Material.Metal
	p.Reflectance = if f.motif == "metal" or f.motif == "damas" or f.motif == "or" then 0.1 else 0
	if not p:IsA("MeshPart") then
		return
	end
	local v = vivant(id)
	if v then
		local ok = pcall(function()
			(p :: any).TextureContent = v.contenu
			p.Color = Color3.new(1, 1, 1)
		end)
		if ok then
			p:SetAttribute("Camouflage", id) -- pour les images de contrôle
			v.porteurs[p] = true
			v.vu = os.clock()
			p.Destroying:Connect(function()
				v.porteurs[p] = nil
			end)
		end
	end
end

-------------------------------------------------------------- Particules le long de la lame
local ETINCELLE, FUMEE, FEU = "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/smoke_main.dds", "rbxasset://textures/particles/fire_main.dds"
local function suite(...: number): NumberSequence
	local p, c = { ... }, {}
	for i = 1, #p, 2 do
		table.insert(c, NumberSequenceKeypoint.new(p[i], p[i + 1]))
	end
	return NumberSequence.new(c)
end
-- { image, quantité, taille, transparence, vie, vitesse, accélération, lumière }
local GRAINS: { [string]: { any } } = {
	flamme = { FEU, 16, suite(0, 0.34, 0.4, 0.42, 1, 0.05), suite(0, 0.45, 0.3, 0.35, 1, 1), NumberRange.new(0.22, 0.42), NumberRange.new(0.2, 0.8), Vector3.new(0, 5, 0), 0.9 },
	braise = { ETINCELLE, 9, suite(0, 0.12, 1, 0), suite(0, 0, 1, 1), NumberRange.new(0.5, 1.1), NumberRange.new(0.3, 1.2), Vector3.new(0, 3.5, 0), 1 },
	etincelle = { ETINCELLE, 8, suite(0, 0.16, 0.5, 0.1, 1, 0), suite(0, 0, 1, 1), NumberRange.new(0.1, 0.28), NumberRange.new(0.5, 3), Vector3.zero, 1 },
	goutte = { ETINCELLE, 6, suite(0, 0.09, 1, 0.05), suite(0, 0.15, 1, 1), NumberRange.new(0.35, 0.7), NumberRange.new(0, 0.3), Vector3.new(0, -9, 0), 0.4 },
	feuille = { ETINCELLE, 2.5, suite(0, 0.12, 1, 0.08), suite(0, 0.1, 0.8, 0.3, 1, 1), NumberRange.new(0.8, 1.5), NumberRange.new(0.1, 0.5), Vector3.new(0, -1.2, 0), 0.2 },
	flocon = { ETINCELLE, 5, suite(0, 0.08, 1, 0.03), suite(0, 0, 1, 1), NumberRange.new(0.6, 1.2), NumberRange.new(0.1, 0.4), Vector3.new(0, -0.8, 0), 0.8 },
	bulle = { ETINCELLE, 5, suite(0, 0.04, 0.8, 0.13, 1, 0), suite(0, 0.2, 1, 0.6), NumberRange.new(0.4, 0.9), NumberRange.new(0.1, 0.4), Vector3.new(0, 1.6, 0), 0.7 },
	petale = { ETINCELLE, 3, suite(0, 0.13, 1, 0.08), suite(0, 0.05, 0.8, 0.2, 1, 1), NumberRange.new(0.9, 1.7), NumberRange.new(0.1, 0.5), Vector3.new(0, -1, 0), 0.4 },
	etoile = { ETINCELLE, 5, suite(0, 0, 0.3, 0.17, 1, 0), suite(0, 0, 1, 0.4), NumberRange.new(0.4, 0.9), NumberRange.new(0, 0.2), Vector3.zero, 1 },
	fumee = { FUMEE, 7, suite(0, 0.18, 1, 0.5), suite(0, 0.7, 0.4, 0.75, 1, 1), NumberRange.new(0.4, 0.8), NumberRange.new(0.1, 0.4), Vector3.new(0, 0.9, 0), 0 },
}
-- Les particules et la lumière d'un camouflage, sur une pièce qui a la forme de la lame.
function Camouflages.habiller(p: BasePart, id: string, sansLumiere: boolean?)
	local f = Config.Liste[id]
	if not f then
		return
	end
	local g = f.effet and GRAINS[f.effet]
	if g then
		local e = Instance.new("ParticleEmitter")
		e.Name = "Camouflage"
		e.Texture, e.Rate, e.Size, e.Transparency, e.Lifetime, e.Speed, e.Acceleration, e.LightEmission = g[1], g[2], g[3], g[4], g[5], g[6], g[7], g[8]
		e.LightInfluence = if g[8] > 0.5 then 0 else 1
		local c = f.couleurs
		e.Color = if f.motif == "aurore" then ColorSequence.new(Color3.fromRGB(255, 170, 230), Color3.fromRGB(140, 220, 255)) elseif f.effet == "fumee" then ColorSequence.new(c[2], c[1]) else ColorSequence.new(c[#c], c[math.max(1, #c - 1)])
		e.SpreadAngle = Vector2.new(180, 180)
		e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-60, 60)
		e.LockedToPart = false
		e.Shape = Enum.ParticleEmitterShape.Box
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		e.Parent = p
	end
	if f.lueur and not sansLumiere then
		local l = Instance.new("PointLight")
		l.Name = "Camouflage"
		l.Color, l.Range, l.Brightness, l.Shadows = f.trainee, 7, f.lueur, false
		l.Parent = p
	end
end

-------------------------------------------------------------- La vie : à chaque image de l'animation
local reste = 0
local PAS = math.ceil(H / 5) -- lignes peintes par image de jeu
-- Prépare la suite d'un motif, un petit morceau à la fois : jamais de saccade.
local function preparer()
	for _, v in vivants do
		if v.n < N and next(v.porteurs) then
			local b = v.chantier or buffer.create(L * H * 4)
			v.chantier = b
			local fin = math.min(H - 1, v.ligne + PAS - 1)
			peindre({ fiche = v.fiche, couleurs = v.couleurs }, v.n + 1, b, v.ligne, fin)
			v.ligne = fin + 1
			if v.ligne >= H then
				v.n += 1
				v.images[v.n] = b
				v.chantier, v.ligne = nil, 0
				v.pos = v.n
				ecrire(v, b)
			end
			return
		end
	end
end
function Camouflages.avancer(dt: number)
	preparer()
	reste += dt
	local pas = 1 / Config.Cadence
	if reste < pas then
		return
	end
	reste = math.min(reste - pas, pas)
	local cam = workspace.CurrentCamera
	local oeil = if cam then cam.CFrame.Position else Vector3.zero
	for id, v in vivants do
		local proche, porte = false, false
		for p in v.porteurs do
			porte = true
			proche = proche or p:IsDescendantOf(game) and (not p:IsDescendantOf(workspace) or (p.Position - oeil).Magnitude < Config.Distance)
		end
		if porte then
			v.vu = os.clock()
		elseif os.clock() - v.vu > 30 then
			-- Plus personne ne le porte : sa place est rendue.
			vivants[id] = nil
			v.image:Destroy()
			continue
		end
		if proche and v.n == N then
			v.pos += v.fiche.vitesse or 1
			if v.pos >= N + 1 then
				v.pos -= N
			end
			local i = math.floor(v.pos)
			if i ~= v.derniere then
				v.derniere = i
				ecrire(v, v.images[i])
			end
		end
	end
end
function Camouflages.demarrer()
	RunService.Heartbeat:Connect(Camouflages.avancer)
end

return Camouflages
