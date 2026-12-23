--!strict
--!native
-- Trouve un chemin aux titans : la map est découpée en cases de 10 studs. À partir de la cible,
-- on calcule combien de cases il faut pour y aller, et chaque titan descend vers le plus petit nombre.
local Navigation = {}
local CASE = 10
local N = 0
local origine = 0
local murs: { [number]: { boolean } } = {} -- 1 = petits titans, 2 = grands titans
local champs: { [string]: { t: number, d: { number } } } = {}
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
		return true
	end
	return murs[couche][index(i, j)]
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

function Navigation.preparer(rayon: number, h: (number, number) -> number, obstacles: { BasePart }, centre: Vector3)
	N = math.ceil(rayon * 2 / CASE)
	origine = -N * CASE / 2
	hauteur = h
	champs = {}
	murs = { table.create(N * N, false), table.create(N * N, false) }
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
	for j = 0, N - 1 do
		for i = 0, N - 1 do
			local x, z = origine + (i + 0.5) * CASE, origine + (j + 0.5) * CASE
			local y = h(x, z)
			local ecart = math.max(math.abs(h(x + CASE, z) - y), math.abs(h(x, z + CASE) - y))
			if ecart > 14 then
				murs[1][index(i, j)] = true
				if ecart > 26 then
					murs[2][index(i, j)] = true
				end
			end
		end
	end
	isoler(centre, 1)
	isoler(centre, 2)
end

function Navigation.pointLibre(p: Vector3, couche: number): Vector3
	if not Navigation.bouchee(p.X, p.Z, couche) then
		return Vector3.new(p.X, hauteur(p.X, p.Z), p.Z)
	end
	local i, j = Navigation.proche(p.X, p.Z, couche)
	local x, z = origine + (i + 0.5) * CASE, origine + (j + 0.5) * CASE
	return Vector3.new(x, hauteur(x, z), z)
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
		if Navigation.bouchee(p.X + math.cos(a) * rayon, p.Z + math.sin(a) * rayon, 1) or Navigation.bouchee(p.X + math.cos(a) * rayon * 0.5, p.Z + math.sin(a) * rayon * 0.5, 1) then
			return false
		end
	end
	return not Navigation.bouchee(p.X, p.Z, 1)
end

local function champ(x: number, z: number, couche: number): { number }
	local ci, cj = Navigation.proche(x, z, couche)
	local cle = couche .. "_" .. ci .. "_" .. cj
	local c = champs[cle]
	local t = os.clock()
	if c then
		c.t = t
		return c.d
	end
	local n = 0
	for k, v in champs do
		n += 1
		if t - v.t > 3 then
			champs[k] = nil
		end
	end
	local d = table.create(N * N, 65535)
	local file = table.create(N * N, 0)
	local m = murs[couche]
	local tete, queue = 1, 1
	local s = index(ci, cj)
	d[s] = 0
	file[1] = s
	while tete <= queue do
		local q = file[tete]
		tete += 1
		local v = d[q] + 1
		local i = (q - 1) % N
		if i > 0 and d[q - 1] > v and not m[q - 1] then
			d[q - 1] = v
			queue += 1
			file[queue] = q - 1
		end
		if i < N - 1 and d[q + 1] > v and not m[q + 1] then
			d[q + 1] = v
			queue += 1
			file[queue] = q + 1
		end
		if q > N and d[q - N] > v and not m[q - N] then
			d[q - N] = v
			queue += 1
			file[queue] = q - N
		end
		if q <= N * (N - 1) and d[q + N] > v and not m[q + N] then
			d[q + N] = v
			queue += 1
			file[queue] = q + N
		end
	end
	champs[cle] = { t = t, d = d }
	return d
end

-- Direction à suivre pour aller de `a` vers `b` en contournant les obstacles. nil : aucun chemin.
function Navigation.direction(a: Vector3, b: Vector3, couche: number): Vector3?
	local plat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	if plat.Magnitude < CASE or Navigation.libre(a, b, couche) then
		return if plat.Magnitude > 0.1 then plat.Unit else nil
	end
	local d = champ(b.X, b.Z, couche)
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
		local meilleur, bi, bj = d[index(mi, mj)], mi, mj
		for dj = -1, 1 do
			for di = -1, 1 do
				local p, q = mi + di, mj + dj
				if (di ~= 0 or dj ~= 0) and p >= 0 and q >= 0 and p < N and q < N then
					local v = d[index(p, q)]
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
		return if d[index(i, j)] >= 65535 then nil else plat.Unit
	end
	local v = Vector3.new(origine + (mi + 0.5) * CASE - a.X, 0, origine + (mj + 0.5) * CASE - a.Z)
	return if v.Magnitude > 0.1 then v.Unit else nil
end

-- Longueur du chemin en studs, ou nil si la cible est hors d'atteinte.
function Navigation.longueur(a: Vector3, b: Vector3, couche: number): number?
	local d = champ(b.X, b.Z, couche)
	local i, j = Navigation.proche(a.X, a.Z, couche)
	local v = d[index(i, j)]
	return if v >= 65535 then nil else v * CASE
end

return Navigation
