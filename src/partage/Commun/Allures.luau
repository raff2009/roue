--!strict
-- Comment les titans marchent, courent et galopent.
-- La course vient de l'animation fournie avec tes modèles (Course.luau). La marche suit les courbes connues de la
-- marche humaine : talon d'abord, bassin et épaules qui tournent en sens opposé, bras en retard sur le buste.
-- Chaque titan a son style : mêmes jambes, mais une façon de bouger à lui.
local Course = require(script.Parent.Course)
local Reglages = require(script.Parent.Parent.Config.TitanAnimConfig)
local Allures = {}
local V = Vector3.new

-- Le caractère de chaque titan (bras, buste, foulée...) se règle dans Config/TitanAnimConfig.
export type Style = Reglages.Style
Allures.Styles = Reglages.Styles

-- Un cycle : N images de trois angles (radians) par os. L'image 1 est le moment où le talon droit touche le sol.
export type Cycle = { n: number, os: { [string]: { Vector3 } }, moyenne: { [string]: Vector3 } }
local N = 24
local D = math.pi / 180
local function finir(os: { [string]: { Vector3 } }, n: number): Cycle
	local moyenne = {}
	for nom, t in os do
		local m = Vector3.zero
		for _, a in t do
			m += a
		end
		moyenne[nom] = m / n
	end
	return { n = n, os = os, moyenne = moyenne }
end

-- Marche. phi = 0 : talon droit au sol ; 0,5 : talon gauche.
local function marche(): Cycle
	local os: { [string]: { Vector3 } } = {}
	local function poser(nom: string, f: (number) -> (number, number, number))
		local t = {}
		for i = 0, N - 1 do
			local x, y, z = f(i / N * 2 * math.pi)
			t[i + 1] = V(x, y, z) * D
		end
		os[nom] = t
	end
	local cos, sin = math.cos, math.sin
	poser("bassin", function(p)
		return 1.2 * cos(2 * p - 0.6), 6 * cos(p), 4.2 * sin(p + 0.35)
	end)
	poser("colonne", function(p)
		return -0.8 * cos(2 * p - 0.9), -5 * cos(p - 0.1), -3 * sin(p + 0.25)
	end)
	poser("buste", function(p)
		return -0.8 * cos(2 * p - 1.2), -7.5 * cos(p - 0.2), -2.4 * sin(p + 0.1)
	end)
	poser("cou", function(p)
		return 0.7 * cos(2 * p - 1.5), 3.2 * cos(p - 0.25), 0.8 * sin(p)
	end)
	poser("tete", function(p)
		return 0.9 * cos(2 * p - 1.8), 3.2 * cos(p - 0.35), 0.5 * sin(p - 0.2)
	end)
	for _, c in { "G", "D" } do
		local s, d = if c == "D" then 1 else -1, if c == "D" then 0 else math.pi
		poser("epaule" .. c, function(p)
			return -21 * cos(p + d - 0.28) + 2, -4 * s * cos(p + d - 0.3), s * (4 + 1.6 * cos(2 * p))
		end)
		poser("coude" .. c, function(p)
			return 9 - 10 * cos(p + d - 0.75), 0, 0 -- l'avant-bras suit avec du retard
		end)
		poser("poignet" .. c, function(p)
			return 5 * cos(p + d - 1.3), 0, 0
		end)
	end
	return finir(os, N)
end

local function course(): Cycle
	local os: { [string]: { Vector3 } } = {}
	local n = 19
	for nom, t in Course do
		if string.sub(nom, 1, 6) ~= "hanche" and string.sub(nom, 1, 5) ~= "genou" and string.sub(nom, 1, 8) ~= "cheville" and string.sub(nom, 1, 6) ~= "orteil" then
			local r = {}
			for i = 0, n - 1 do
				local x = (i + 14.3) % n -- l'image 14,3 de l'original est le contact du pied droit
				local a, b, f = math.floor(x), (math.floor(x) + 1) % n, x % 1
				local va, vb = V(t[a * 3 + 1], t[a * 3 + 2], t[a * 3 + 3]), V(t[b * 3 + 1], t[b * 3 + 2], t[b * 3 + 3])
				r[i + 1] = va:Lerp(vb, f) * (D / 10)
			end
			os[nom] = r
		end
	end
	return finir(os, n)
end

-- Galop : la colonne se plie et se détend comme un ressort. phi = 0 : pied droit au sol.
local function galop(force: number): Cycle
	local os: { [string]: { Vector3 } } = {}
	local function poser(nom: string, a: number, dephase: number, lateral: number?)
		local t = {}
		for i = 0, N - 1 do
			local p = i / N * 2 * math.pi
			t[i + 1] = V(a * math.cos(p - dephase), (lateral or 0) * math.cos(p), (lateral or 0) * 0.6 * math.sin(p)) * D * force
		end
		os[nom] = t
	end
	poser("bassin", 9, 0.4, 3)
	poser("colonne", -13, 0.7, -3)
	poser("buste", -9, 1.1, -3)
	poser("cou", 8, 1.4)
	poser("tete", 6, 1.8)
	return finir(os, N)
end
Allures.Marche = marche()
Allures.Course = course()
Allures.Galop = galop(1)
Allures.Trot = galop(0.35)

-- Angles d'un os à un moment du cycle ; `force` agrandit le mouvement autour de sa position moyenne.
function Allures.angles(c: Cycle, nom: string, phase: number, force: number): Vector3
	local t = c.os[nom]
	if not t then
		return Vector3.zero
	end
	local x = (phase % 1) * c.n
	local i = math.floor(x)
	local a, b = t[i % c.n + 1], t[(i + 1) % c.n + 1]
	local m = c.moyenne[nom]
	return m + (a:Lerp(b, x - i) - m) * force
end

-- Chemin du pied levé, vu depuis le corps : avance (0 = départ, 1 = arrivée) et hauteur (part de la jambe).
local PAS_AVANCE = { 0, 0.02, 0.10, 0.25, 0.44, 0.63, 0.80, 0.93, 1.01, 1.02, 1 }
local PAS_HAUT = { 0, 0.045, 0.085, 0.105, 0.1, 0.085, 0.07, 0.062, 0.055, 0.035, 0 }
local COURSE_AVANCE = { 0, -0.19, -0.30, -0.37, -0.33, -0.21, -0.02, 0.17, 0.28, 0.32, 0.40, 0.53, 0.71, 0.87, 1 } -- mesuré sur ta course
local COURSE_HAUT = { 0, 0.05, 0.15, 0.29, 0.45, 0.59, 0.68, 0.70, 0.64, 0.51, 0.36, 0.22, 0.10, 0.02, 0 }
local function lire(t: { number }, s: number): number
	local x = math.clamp(s, 0, 1) * (#t - 1)
	local i = math.min(math.floor(x), #t - 2)
	return t[i + 1] + (t[i + 2] - t[i + 1]) * (x - i)
end
function Allures.pied(s: number, courir: number): (number, number)
	local a, h = lire(PAS_AVANCE, s), lire(PAS_HAUT, s)
	return a + (lire(COURSE_AVANCE, s) - a) * courir, h + (lire(COURSE_HAUT, s) * 0.85 - h) * courir
end

return Allures
