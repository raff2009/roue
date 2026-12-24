--!strict
-- Comment les titans marchent, courent et galopent.
-- La course vient de l'animation fournie avec tes modèles (Course.luau). La marche suit les courbes connues de la
-- marche humaine : talon d'abord, bassin et épaules qui tournent en sens opposé, bras en retard sur le buste.
-- Chaque titan a son style : mêmes jambes, mais une façon de bouger à lui.
local Course = require(script.Parent.Course)
local Allures = {}
local V = Vector3.new

export type Style = {
	bras: number, -- ampleur des bras (1 = humain)
	coude: number, -- coudes déjà pliés au repos, en degrés
	buste: number, -- rotation des épaules
	hanches: number, -- rotation et bascule du bassin
	roulis: number, -- balancement d'un côté à l'autre
	penche: number, -- penché en avant en marchant, en degrés
	pencheCourse: number, -- en plus quand il court
	foulee: number, -- longueur des pas
	large: number, -- écart des pieds en plus, en part de la taille
	leve: number, -- hauteur des pieds
	bas: number, -- jambes fléchies en permanence, en part de la taille
	lourd: number, -- lenteur à changer d'allure (1 = normal, 2 = très lourd)
	doigts: number, -- doigts pliés au repos, en degrés
	course: { number }, -- vitesses, en tailles par seconde, où la marche devient course
	quatre: boolean?, -- à quatre pattes
	bizarre: number?, -- gestes désordonnés des déviants
	posture: { [string]: Vector3 }?, -- petite allure propre, en degrés
	tangue: number?, -- titube
	dandine: number?, -- la tête balance d'un côté à l'autre, en radians
}
local function style(o: any): Style
	local s: any = { bras = 1, coude = 14, buste = 1, hanches = 1, roulis = 1, penche = 3, pencheCourse = 0, foulee = 1, large = 0, leve = 1, bas = 0, lourd = 1, doigts = 20, course = { 0.55, 1.15 } }
	for k, v in o do
		s[k] = v
	end
	return s
end
Allures.Styles = {
	-- Titans jouables et boss
	assaillant = style({ bras = 1.15, coude = 24, buste = 1.25, penche = 5, pencheCourse = 5, doigts = 58, posture = { colonne = V(-3, 0, 0), buste = V(-4, 0, 0), cou = V(5, 0, 0) } }), -- court le buste en avant
	cuirasse = style({ bras = 0.7, coude = 20, buste = 0.7, hanches = 0.7, roulis = 1.3, large = 0.018, lourd = 1.5, foulee = 0.92, doigts = 44, posture = { colonne = V(-3, 0, 0), epauleG = V(0, 0, -9), epauleD = V(0, 0, 9) } }), -- lourd, stable
	feminin = style({ bras = 1.05, coude = 12, buste = 0.9, hanches = 1.35, roulis = 0.7, penche = 1, foulee = 1.08, lourd = 0.75, doigts = 18, posture = { cou = V(-2, 0, 0) } }), -- athlète, fluide
	colossal = style({ bras = 0.75, coude = 10, buste = 0.8, roulis = 1.9, penche = 5, foulee = 0.85, large = 0.012, leve = 0.9, lourd = 2.4, course = { 0.9, 1.9 }, posture = { colonne = V(-4, 0, 0), buste = V(-4, 0, 0), cou = V(6, 0, 0), epauleG = V(0, 0, -7), epauleD = V(0, 0, 7) } }), -- très lent, chaque pas pèse
	marteau = style({ bras = 0.55, coude = 16, buste = 0.7, hanches = 0.9, roulis = 0.5, penche = 0, foulee = 1.05, lourd = 0.9, doigts = 40, posture = { buste = V(3, 0, 0), cou = V(-3, 0, 0) } }), -- droit, élégant
	bestial = style({ bras = 0.9, coude = 16, buste = 1.3, roulis = 1.7, penche = 9, pencheCourse = 10, large = 0.03, bas = 0.018, lourd = 1.3, foulee = 0.8, doigts = 34, posture = { colonne = V(-5, 0, 0), buste = V(-6, 0, 0), cou = V(8, 0, 0) } }), -- voûté, bras lourds
	machoire = style({ quatre = true, bras = 1, coude = 30, foulee = 1, lourd = 0.6, doigts = 30, course = { 0.7, 1.4 } }), -- à quatre pattes, vif
	-- Titans ennemis des missions
	normal = style({ bras = 0.55, coude = 8, buste = 0.85, roulis = 1.7, penche = 5, pencheCourse = 5, foulee = 0.86, large = 0.006, leve = 0.8, lourd = 1.7, doigts = 14, course = { 0.5, 0.95 }, dandine = 0.17 }), -- bras qui pendent, tête qui balance
	rapide = style({ bras = 1.5, coude = 16, buste = 1.35, hanches = 1.25, penche = 8, pencheCourse = 9, foulee = 1.12, leve = 1.1, lourd = 0.8, course = { 0.6, 1.1 }, doigts = 8, dandine = 0.06 }), -- sprinteur, bras qui s'agitent
	quatre = style({ quatre = true, coude = 30, doigts = 16, lourd = 0.7, course = { 0.7, 1.4 } }), -- mains et pieds au sol
	deviant = style({ bras = 1.5, coude = 6, buste = 1.6, hanches = 1.5, roulis = 1.8, penche = -4, pencheCourse = -8, foulee = 1.05, leve = 1.5, lourd = 0.8, bizarre = 1, doigts = 4, dandine = 0.1 }), -- désordonné, cambré
	deviant_bras = style({ bras = 0.3, coude = 4, buste = 0.6, hanches = 1.3, penche = 14, pencheCourse = 12, foulee = 1.1, leve = 1.3, lourd = 0.7, bizarre = 0.4, doigts = 6, course = { 0.5, 1 }, posture = { epauleG = V(-66, 0, -16), epauleD = V(-66, 0, 16), cou = V(14, 0, 0), tete = V(10, 0, 0) } }), -- court les bras en arrière
	deviant_penche = style({ bras = 0.8, coude = 20, buste = 0.7, hanches = 1.8, roulis = 2.2, penche = 6, foulee = 0.95, leve = 1.7, lourd = 0.7, bizarre = 0.7, doigts = 20, tangue = 0.8, course = { 0.5, 1 }, posture = { bassin = V(0, 0, 4), colonne = V(-4, 0, 14), buste = V(-6, 8, 18), cou = V(6, -4, -22), tete = V(4, 0, -16), epauleG = V(20, 0, -20), coudeG = V(70, 0, 0) } }), -- court le corps tordu sur le côté
} :: { [string]: Style }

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
