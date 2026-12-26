--!strict
--!native
-- LE PAYSAGE VU DE LOIN d'une map : hauteurs, couleurs et silhouettes, rangés dans un petit fichier.
-- Préparé d'avance par outils/paysages ; si les réglages de Config/MapConfig ont changé depuis, le jeu le refait lui-même, en plus simple.
local C = require(script.Parent.Parent.Config.MapConfig)
local Paysage = {}
local floor, sqrt, max, min = math.floor, math.sqrt, math.max, math.min
local VERSION = 3 -- à augmenter quand le calcul change

Paysage.PRES = 4096 -- demi-largeur de la partie proche (sous le vrai sol)
Paysage.TUILE = 2048 -- largeur d'une grande dalle : la plus grande pièce permise par Roblox
export type Forme = { sorte: number, cf: CFrame, t: Vector3, c: Color3, t0: number }
export type Donnees = {
	pasPres: number, nPres: number, pres: { number }, pasLoin: number, nLoin: number, loin: { number },
	demi: number, imagePres: buffer, imageLoin: buffer, imageTeintes: buffer, formes: { Forme },
}

-- L'empreinte des réglages : deux paysages de même empreinte sont identiques.
function Paysage.empreinte(Map: any): number
	local mots = { tostring(VERSION), Map.id, tostring(Map.graine), tostring(Map.bord) }
	for _, t in { C.Etendue, Map.paysage } :: { { [string]: number } } do
		local cles: { string } = {}
		for k in t do
			table.insert(cles, k)
		end
		table.sort(cles)
		for _, k in cles do
			table.insert(mots, string.format("%s%.3f", k, t[k]))
		end
	end
	local h = 5381
	for _, m in mots do
		for i = 1, #m do
			h = (h * 33 + string.byte(m, i)) % 4294967296
		end
	end
	return h
end

-- Fabrique le fichier. `simple` : dans le jeu, sur l'appareil du joueur, avec moins de points. `souffler` rend la main.
function Paysage.fabriquer(Map: any, formes: { Forme }, simple: boolean?, souffler: (() -> ())?): buffer
	local H, bois, couleur = Map.hauteur, Map.bois, Map.couleur
	local PRES = Paysage.PRES
	local demi = max(3, floor(C.Etendue.Horizon / Paysage.TUILE + 0.5)) * Paysage.TUILE
	local pasPres, pasLoin = if simple then 128 else 64, if simple then 256 else 128
	local cote = if simple then 128 else 512
	local fin = Map.limite + C.Etendue.Derriere -- où s'arrête le vrai sol
	local function repos()
		if souffler then
			souffler()
		end
	end
	-- Sous le vrai sol, on prend le point le plus bas des environs : le paysage simple ne dépasse jamais.
	local fins = if simple then 1 else 2
	local function haut(x: number, z: number, pas: number): number
		local r = sqrt(x * x + z * z)
		if r > fin + pas * 0.4 then
			return H(x, z) + bois(x, z) * 42
		end
		local y = math.huge
		for i = -fins, fins do
			for j = -fins, fins do
				y = min(y, H(x + i * pas / fins, z + j * pas / fins))
			end
		end
		return y - 5
	end
	local nPres, nLoin = PRES * 2 // pasPres + 1, demi * 2 // pasLoin + 1
	local pres, loin = table.create(nPres * nPres, 0), table.create(nLoin * nLoin, 0)
	for j = 0, nLoin - 1 do
		for i = 0, nLoin - 1 do
			local x, z = i * pasLoin - demi, j * pasLoin - demi
			if max(math.abs(x), math.abs(z)) >= PRES then
				loin[j * nLoin + i + 1] = haut(x, z, pasLoin)
			end
		end
		repos()
	end
	local decal = (demi - PRES) // pasLoin
	local r2 = pasLoin // pasPres
	for j = 0, nPres - 1 do
		for i = 0, nPres - 1 do
			local y: number
			if i == 0 or j == 0 or i == nPres - 1 or j == nPres - 1 then
				-- Au bord, exactement comme la partie lointaine : aucune fente entre les deux.
				local a, b = i / r2, j / r2
				local a0, b0 = floor(a), floor(b)
				local a1, b1 = min(a0 + 1, (nPres - 1) // r2), min(b0 + 1, (nPres - 1) // r2)
				local function v(p: number, q: number): number
					return loin[(q + decal) * nLoin + p + decal + 1]
				end
				local u, w = a - a0, b - b0
				y = (v(a0, b0) * (1 - u) + v(a1, b0) * u) * (1 - w) + (v(a0, b1) * (1 - u) + v(a1, b1) * u) * w
			else
				y = haut(i * pasPres - PRES, j * pasPres - PRES, pasPres)
			end
			pres[j * nPres + i + 1] = y
		end
		repos()
	end
	-- Les couleurs : une image pour la partie proche, une pour le fond.
	local n2 = cote * cote
	local points = table.create(n2 * 2, 0)
	local compte: { [number]: number } = {}
	for k, large in { PRES, demi } do
		local pas = large * 2 / cote
		for j = 0, cote - 1 do
			for i = 0, cote - 1 do
				local x, z = (i + 0.5) * pas - large, (j + 0.5) * pas - large
				local cle = -1
				if k == 1 or max(math.abs(x), math.abs(z)) > PRES - pas * 3 then
					local r, v, b = couleur(x, z)
					cle = floor(max(0, min(0.999, r)) * 40) * 1600 + floor(max(0, min(0.999, v)) * 40) * 40 + floor(max(0, min(0.999, b)) * 40)
					compte[cle] = (compte[cle] or 0) + 1
				end
				points[(k - 1) * n2 + j * cote + i + 1] = cle
			end
			repos()
		end
	end
	local cles: { number } = {}
	for c in compte do
		table.insert(cles, c)
	end
	table.sort(cles, function(a, b)
		return if compte[a] == compte[b] then a < b else compte[a] > compte[b]
	end)
	local function decoupe(c: number): (number, number, number)
		return c // 1600, (c // 40) % 40, c % 40
	end
	local palette, rang = {} :: { number }, { [-1] = 0 } :: { [number]: number }
	for i, c in cles do
		if i <= 256 then
			palette[i] = c
			rang[c] = i - 1
		else
			local r, v, b = decoupe(c)
			local mieux, d0 = 0, math.huge
			for k, q in palette do
				local r1, v1, b1 = decoupe(q)
				local d = (r - r1) ^ 2 + (v - v1) ^ 2 * 1.5 + (b - b1) ^ 2
				if d < d0 then
					mieux, d0 = k - 1, d
				end
			end
			rang[c] = mieux
		end
	end
	-- Les couleurs des silhouettes.
	local teintes, rangT = {} :: { Color3 }, {} :: { [string]: number }
	local peintes: { number } = {}
	for i, f in formes do
		local cle = string.format("%d %d %d", f.c.R * 24, f.c.G * 24, f.c.B * 24)
		local q = rangT[cle]
		if not q then
			if #teintes < 256 then
				table.insert(teintes, f.c)
				q = #teintes - 1
			else
				local d0 = math.huge
				q = 0
				for k, c in teintes do
					local d = (c.R - f.c.R) ^ 2 + (c.G - f.c.G) ^ 2 + (c.B - f.c.B) ^ 2
					if d < d0 then
						q, d0 = k - 1, d
					end
				end
			end
			rangT[cle] = q
		end
		peintes[i] = q
	end

	local image = 4 + 768 + n2
	local b = buffer.create(20 + (#pres + #loin) * 2 + image * 2 + 2 + 772 + 256 + #formes * 22)
	local o = 0
	local function u16(x: number)
		buffer.writeu16(b, o, x)
		o += 2
	end
	local function i16(x: number)
		buffer.writei16(b, o, max(-32767, min(32767, floor(x + 0.5))))
		o += 2
	end
	buffer.writeu32(b, 0, Paysage.empreinte(Map))
	o = 4
	u16(pasPres)
	u16(nPres)
	u16(pasLoin)
	u16(nLoin)
	u16(demi)
	u16(cote)
	o = 20
	for _, y in pres do
		i16(y * 8)
	end
	for _, y in loin do
		i16(y * 8)
	end
	for k = 0, 1 do
		u16(cote)
		u16(cote)
		for i = 1, 256 do
			local r, v, w = decoupe(palette[i] or 0)
			buffer.writeu8(b, o, floor((r + 0.5) / 40 * 255))
			buffer.writeu8(b, o + 1, floor((v + 0.5) / 40 * 255))
			buffer.writeu8(b, o + 2, floor((w + 0.5) / 40 * 255))
			o += 3
		end
		for i = 1, n2 do
			buffer.writeu8(b, o, rang[points[k * n2 + i]])
			o += 1
		end
	end
	u16(#formes)
	u16(16) -- les teintes, rangées comme une petite image de 16 sur 16
	u16(16)
	for i = 1, 256 do
		local c = teintes[i] or Color3.new()
		buffer.writeu8(b, o, floor(c.R * 255 + 0.5))
		buffer.writeu8(b, o + 1, floor(c.G * 255 + 0.5))
		buffer.writeu8(b, o + 2, floor(c.B * 255 + 0.5))
		o += 3
	end
	for i = 0, 255 do
		buffer.writeu8(b, o + i, i)
	end
	o += 256
	for i, f in formes do
		buffer.writeu8(b, o, f.sorte)
		buffer.writeu8(b, o + 1, peintes[i])
		o += 2
		i16(f.cf.X * 8)
		i16(f.cf.Y * 8)
		i16(f.cf.Z * 8)
		u16(floor(f.t.X * 8))
		u16(floor(f.t.Y * 8))
		u16(floor(f.t.Z * 8))
		local axe, angle = f.cf:ToAxisAngle()
		i16(axe.X * 32000)
		i16(axe.Y * 32000)
		i16(axe.Z * 32000)
		i16(angle * 5000)
	end
	return b
end

-- Relit le fichier. Renvoie rien s'il a été fait avec d'autres réglages.
function Paysage.lire(b: buffer, Map: any): Donnees?
	if buffer.readu32(b, 0) ~= Paysage.empreinte(Map) then
		return nil
	end
	local function u16(o: number): number
		return buffer.readu16(b, o)
	end
	local pasPres, nPres, pasLoin, nLoin, demi, cote = u16(4), u16(6), u16(8), u16(10), u16(12), u16(14)
	local o = 20
	local function hauteurs(n: number): { number }
		local l = table.create(n * n, 0)
		for i = 1, n * n do
			l[i] = buffer.readi16(b, o) / 8
			o += 2
		end
		return l
	end
	local pres, loin = hauteurs(nPres), hauteurs(nLoin)
	local taille = 4 + 768 + cote * cote
	local function image(): buffer
		local r = buffer.create(taille)
		buffer.copy(r, 0, b, o, taille)
		o += taille
		return r
	end
	local imagePres, imageLoin = image(), image()
	local n = u16(o)
	o += 2
	taille = 4 + 768 + 256
	local pal = o + 4
	local imageTeintes = image()
	local formes: { Forme } = table.create(n)
	for _ = 1, n do
		local c = pal + buffer.readu8(b, o + 1) * 3
		local function i16(k: number): number
			return buffer.readi16(b, o + k)
		end
		local axe = Vector3.new(i16(14), i16(16), i16(18))
		local tour = if axe.Magnitude > 1 then CFrame.fromAxisAngle(axe.Unit, i16(20) / 5000) else CFrame.identity
		table.insert(formes, {
			sorte = buffer.readu8(b, o), cf = CFrame.new(i16(2) / 8, i16(4) / 8, i16(6) / 8) * tour,
			t = Vector3.new(u16(o + 8), u16(o + 10), u16(o + 12)) / 8, c = Color3.fromRGB(buffer.readu8(b, c), buffer.readu8(b, c + 1), buffer.readu8(b, c + 2)),
			t0 = buffer.readu8(b, o + 1),
		})
		o += 22
	end
	return { pasPres = pasPres, nPres = nPres, pres = pres, pasLoin = pasLoin, nLoin = nLoin, loin = loin, demi = demi, imagePres = imagePres, imageLoin = imageLoin, imageTeintes = imageTeintes, formes = formes }
end

return Paysage
