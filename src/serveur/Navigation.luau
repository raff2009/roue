--!strict
--!native
-- Trouve un chemin aux titans : la map est découpée en cases de 10 studs. À partir de la cible,
-- on calcule combien de cases il faut pour y aller, et chaque titan descend vers le plus petit nombre.
local Navigation = {}
local CASE = 10
local N = 0
local origine = 0
local murs: { [number]: { boolean } } = {} -- 1 = petits titans, 2 = grands titans
local pleins: { boolean } = {} -- les vrais obstacles seulement, sans les endroits où l'on ne peut pas aller à pied
local bord = 0 -- le mur invisible : au-delà de la grille et jusqu'à lui, la campagne est libre
type Champ = { t: number, ne: number, i: number, j: number, d: buffer }
local champs: { [string]: Champ } = {}
local file: buffer = buffer.create(4) -- réutilisée à chaque calcul
local calculs, momentCalcul = 0, 0
local CALCULS = 2 -- champs calculés au plus par image : le serveur ne ralentit jamais d'un coup (1 sur les grandes maps)
local SUIVI = 0.7 -- secondes avant de recalculer le chemin vers une cible qui bouge
local hauteur: (number, number) -> number = function()
	return 0
end
local MARGES = { 3.5, 8 }

local function numero(x: number, z: number): (number, number)
	return math.floor((x - origine) / CASE), math.floor((z - origine) / CASE)
end
local function index(i: number, j: number): number
	return j * N + i + 1
end

-- Note les cases bouchées par une pièce, en tenant compte de sa rotation.
local function poser(cf: CFrame, taille: Vector3, valeur: boolean)
	for couche, marge in MARGES do
		local hx, hz = taille.X / 2 + marge, taille.Z / 2 + marge
		local r = cf.RightVector
		local b = cf.LookVector
		local ex = math.abs(r.X) * hx + math.abs(b.X) * hz
		local ez = math.abs(r.Z) * hx + math.abs(b.Z) * hz
		local p = cf.Position
		local i0, j0 = numero(p.X - ex, p.Z - ez)
		local i1, j1 = numero(p.X + ex, p.Z + ez)
		for j = math.max(0, j0), math.min(N - 1, j1) do
			for i = math.max(0, i0), math.min(N - 1, i1) do
				local dx = origine + (i + 0.5) * CASE - p.X
				local dz = origine + (j + 0.5) * CASE - p.Z
				if math.abs(dx * r.X + dz * r.Z) <= hx and math.abs(dx * b.X + dz * b.Z) <= hz then
					murs[couche][index(i, j)] = valeur
					if couche == 1 then
						pleins[index(i, j)] = valeur
					end
				end
			end
		end
	end
end

-- Une maison vient de tomber : ses cases redeviennent libres.
function Navigation.liberer(cf: CFrame, taille: Vector3)
	poser(cf, taille, false)
	champs = {}
end

function Navigation.sol(x: number, z: number): number
	return hauteur(x, z)
end

function Navigation.bouchee(x: number, z: number, couche: number): boolean
	local i, j = numero(x, z)
	if i < 0 or j < 0 or i >= N or j >= N then
		return x * x + z * z > bord * bord
	end
	return murs[couche][index(i, j)]
end
local function hors(x: number, z: number): boolean
	local i, j = numero(x, z)
	return i < 0 or j < 0 or i >= N or j >= N
end
-- Un vrai obstacle à cet endroit ? (dehors, derrière un mur de ville, la place est libre même si aucun titan ne peut y venir à pied)
local function plein(x: number, z: number): boolean
	local i, j = numero(x, z)
	if i < 0 or j < 0 or i >= N or j >= N then
		return x * x + z * z > bord * bord
	end
	return pleins[index(i, j)]
end

-- Case libre la plus proche d'un point.
function Navigation.proche(x: number, z: number, couche: number): (number, number)
	local i, j = numero(x, z)
	i, j = math.clamp(i, 0, N - 1), math.clamp(j, 0, N - 1)
	for r = 0, 14 do
		local mi, mj, md = -1, -1, math.huge
		for dj = -r, r do
			for di = -r, r do
				if math.max(math.abs(di), math.abs(dj)) == r then
					local a, b = i + di, j + dj
					if a >= 0 and b >= 0 and a < N and b < N and not murs[couche][index(a, b)] then
						local d = di * di + dj * dj
						if d < md then
							mi, mj, md = a, b, d
						end
					end
				end
			end
		end
		if mi >= 0 then
			return mi, mj
		end
	end
	return i, j
end

-- Ferme tout ce qu'on ne peut pas atteindre à pied depuis le cœur de la map (dehors, cours fermées).
local function isoler(centre: Vector3, couche: number)
	local m = murs[couche]
	local i, j = Navigation.proche(centre.X, centre.Z, couche)
	local vu = table.create(N * N, false)
	local file = { index(i, j) }
	vu[file[1]] = true
	local tete = 1
	while tete <= #file do
		local q = file[tete]
		tete += 1
		local x = (q - 1) % N
		for _, r in { if x > 0 then q - 1 else 0, if x < N - 1 then q + 1 else 0, q - N, q + N } do
			if r >= 1 and r <= N * N and not vu[r] and not m[r] then
				vu[r] = true
				table.insert(file, r)
			end
		end
	end
	for q = 1, N * N do
		if not vu[q] then
			m[q] = true
		end
	end
end

function Navigation.preparer(rayon: number, h: (number, number) -> number, obstacles: { BasePart }, centre: Vector3, limite: number?)
	N = math.ceil(rayon * 2 / CASE)
	bord = (limite or 0) - 25
	origine = -N * CASE / 2
	hauteur = h
	champs = {}
	file = buffer.create(N * N * 4)
	murs = { table.create(N * N, false), table.create(N * N, false) }
	pleins = table.create(N * N, false)
	CALCULS = if N > 150 then 1 else 2
	local debut = os.clock()
	local function souffler()
		if os.clock() - debut > 0.02 then
			task.wait()
			debut = os.clock()
		end
	end
	for _, p in obstacles do
		local t, cf = p.Size, p.CFrame
		if p:IsA("Part") and p.Shape == Enum.PartType.Cylinder then
			if math.abs(cf.RightVector.Y) > 0.7 then -- cylindre debout
				cf = CFrame.new(cf.Position)
				t = Vector3.new(t.Y * 0.86, t.X, t.Y * 0.86)
			end
		end
		local bas = cf.Position.Y - t.Y / 2
		if bas < h(cf.Position.X, cf.Position.Z) + 45 then
			poser(cf, t, true)
		end
	end
	-- Les pentes trop raides arrêtent les petits titans.
	local avant: { number } = {}
	for i = 0, N do
		avant[i + 1] = h(origine + (i + 0.5) * CASE, origine + 0.5 * CASE)
	end
	for j = 0, N - 1 do
		souffler()
		local ligne = table.create(N + 1, 0)
		for i = 0, N do
			ligne[i + 1] = h(origine + (i + 0.5) * CASE, origine + (j + 1.5) * CASE)
		end
		local ici = avant
		avant = ligne
		for i = 0, N - 1 do
			local y = ici[i + 1]
			local ecart = math.max(math.abs(ici[i + 2] - y), math.abs(ligne[i + 1] - y))
			if ecart > 14 then
				murs[1][index(i, j)] = true
				if ecart > 26 then
					murs[2][index(i, j)] = true
				end
			end
		end
	end
	isoler(centre, 1)
	souffler()
	isoler(centre, 2)
end

function Navigation.pointLibre(p: Vector3, couche: number): Vector3
	if not Navigation.bouchee(p.X, p.Z, couche) then
		return Vector3.new(p.X, hauteur(p.X, p.Z), p.Z)
	end
	if hors(p.X, p.Z) and bord > 0 then
		local r = math.sqrt(p.X * p.X + p.Z * p.Z)
		local x, z = p.X / r * (bord - 5), p.Z / r * (bord - 5)
		return Vector3.new(x, hauteur(x, z), z)
	end
	local i, j = Navigation.proche(p.X, p.Z, couche)
	local x, z = origine + (i + 0.5) * CASE, origine + (j + 0.5) * CASE
	return Vector3.new(x, hauteur(x, z), z)
end

-- Toutes les cases où un titan peut marcher.
function Navigation.libres(couche: number): { Vector3 }
	local liste: { Vector3 } = {}
	for j = 0, N - 1 do
		for i = 0, N - 1 do
			if not murs[couche][index(i, j)] then
				table.insert(liste, Vector3.new(origine + (i + 0.5) * CASE, 0, origine + (j + 0.5) * CASE))
			end
		end
	end
	return liste
end

-- Ligne droite sans obstacle entre deux points ?
function Navigation.libre(a: Vector3, b: Vector3, couche: number): boolean
	local dx, dz = b.X - a.X, b.Z - a.Z
	local d = math.sqrt(dx * dx + dz * dz)
	local n = math.ceil(d / (CASE * 0.6))
	for k = 1, n do
		if Navigation.bouchee(a.X + dx * k / n, a.Z + dz * k / n, couche) then
			return false
		end
	end
	return true
end

-- Cercle sans obstacle autour d'un point ?
function Navigation.degage(p: Vector3, rayon: number): boolean
	for k = 0, 11 do
		local a = k / 12 * math.pi * 2
		if plein(p.X + math.cos(a) * rayon, p.Z + math.sin(a) * rayon) or plein(p.X + math.cos(a) * rayon * 0.5, p.Z + math.sin(a) * rayon * 0.5) then
			return false
		end
	end
	return not plein(p.X, p.Z)
end

-- Distance de chaque case jusqu'à un point. `cle` : une cible qui bouge garde son champ un instant au lieu d'en créer un par case.
-- nil : trop de calculs dans la même image, il faut réessayer un peu plus tard.
local function champ(x: number, z: number, couche: number, cle: string?): buffer?
	local ci, cj = Navigation.proche(x, z, couche)
	local nom = if cle then couche .. cle else couche .. "_" .. ci .. "_" .. cj
	local c = champs[nom]
	local t = os.clock()
	if c then
		c.t = t
		if (c.i == ci and c.j == cj) or t - c.ne < SUIVI then
			return c.d
		end
	end
	if t - momentCalcul > 0.012 then
		calculs, momentCalcul = 0, t
	end
	if calculs >= CALCULS then
		return if c then c.d else nil
	end
	calculs += 1
	for k, v in champs do
		if t - v.t > 3 then
			champs[k] = nil
		end
	end
	local total = N * N
	local d = if c then c.d else buffer.create(total * 2)
	buffer.fill(d, 0, 255) -- 65535 : hors d'atteinte
	local m = murs[couche]
	local tete, queue = 0, 1
	local s = index(ci, cj) - 1
	buffer.writeu16(d, s * 2, 0)
	buffer.writeu32(file, 0, s)
	while tete < queue do
		local q = buffer.readu32(file, tete * 4)
		tete += 1
		local v = buffer.readu16(d, q * 2) + 1
		local i = q % N
		if i > 0 and buffer.readu16(d, q * 2 - 2) > v and not m[q] then
			buffer.writeu16(d, q * 2 - 2, v)
			buffer.writeu32(file, queue * 4, q - 1)
			queue += 1
		end
		if i < N - 1 and buffer.readu16(d, q * 2 + 2) > v and not m[q + 2] then
			buffer.writeu16(d, q * 2 + 2, v)
			buffer.writeu32(file, queue * 4, q + 1)
			queue += 1
		end
		if q >= N and buffer.readu16(d, (q - N) * 2) > v and not m[q - N + 1] then
			buffer.writeu16(d, (q - N) * 2, v)
			buffer.writeu32(file, queue * 4, q - N)
			queue += 1
		end
		if q + N < total and buffer.readu16(d, (q + N) * 2) > v and not m[q + N + 1] then
			buffer.writeu16(d, (q + N) * 2, v)
			buffer.writeu32(file, queue * 4, q + N)
			queue += 1
		end
	end
	champs[nom] = { t = t, ne = t, i = ci, j = cj, d = d }
	return d
end

-- Direction à suivre pour aller de `a` vers `b` en contournant les obstacles. nil : aucun chemin.
function Navigation.direction(a: Vector3, b: Vector3, couche: number, cle: string?): Vector3?
	local plat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	if plat.Magnitude < CASE or Navigation.libre(a, b, couche) then
		return if plat.Magnitude > 0.1 then plat.Unit else nil
	end
	-- Dans la campagne, il n'y a rien à contourner : tout droit, jusqu'à la grille ou jusqu'à la cible.
	if hors(a.X, a.Z) then
		return plat.Unit
	end
	local d = champ(b.X, b.Z, couche, cle)
	if not d then
		return plat.Unit
	end
	local i, j = numero(a.X, a.Z)
	i, j = math.clamp(i, 0, N - 1), math.clamp(j, 0, N - 1)
	if murs[couche][index(i, j)] then
		i, j = Navigation.proche(a.X, a.Z, couche)
		local v = Vector3.new(origine + (i + 0.5) * CASE - a.X, 0, origine + (j + 0.5) * CASE - a.Z)
		return if v.Magnitude > 1 then v.Unit else nil
	end
	-- On regarde quelques cases plus loin sur le chemin, pour des virages ronds.
	local mi, mj = i, j
	for _ = 1, 4 do
		local meilleur, bi, bj = buffer.readu16(d, index(mi, mj) * 2 - 2), mi, mj
		for dj = -1, 1 do
			for di = -1, 1 do
				local p, q = mi + di, mj + dj
				if (di ~= 0 or dj ~= 0) and p >= 0 and q >= 0 and p < N and q < N then
					local v = buffer.readu16(d, index(p, q) * 2 - 2)
					if v < meilleur and (di == 0 or dj == 0 or (not murs[couche][index(mi + di, mj)] and not murs[couche][index(mi, mj + dj)])) then
						meilleur, bi, bj = v, p, q
					end
				end
			end
		end
		if bi == mi and bj == mj then
			break
		end
		local x, z = origine + (bi + 0.5) * CASE, origine + (bj + 0.5) * CASE
		if (mi ~= i or mj ~= j) and not Navigation.libre(a, Vector3.new(x, 0, z), couche) then
			break
		end
		mi, mj = bi, bj
	end
	if mi == i and mj == j then
		return if buffer.readu16(d, index(i, j) * 2 - 2) >= 65535 then nil else plat.Unit
	end
	local v = Vector3.new(origine + (mi + 0.5) * CASE - a.X, 0, origine + (mj + 0.5) * CASE - a.Z)
	return if v.Magnitude > 0.1 then v.Unit else nil
end

-- Longueur du chemin en studs, ou nil si la cible est hors d'atteinte.
function Navigation.longueur(a: Vector3, b: Vector3, couche: number): number?
	calculs = 0 -- une mesure demandée exprès passe toujours
	local d = champ(b.X, b.Z, couche) :: buffer
	local i, j = Navigation.proche(a.X, a.Z, couche)
	local v = buffer.readu16(d, index(i, j) * 2 - 2)
	return if v >= 65535 then nil else v * CASE
end

return Navigation
