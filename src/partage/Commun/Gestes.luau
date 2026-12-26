--!strict
-- Bibliothèque de gestes des titans, en poses clés. Angles en degrés : {x, y, z}.
--   x + : le membre va vers l'avant (dos : se cambre) ; y + : tourne à gauche ; z : écarte (droite +, gauche -).
-- Chaque coup a trois temps : l'élan, la frappe, le retour. Le mouvement part du bassin et
-- arrive au poignet avec un petit retard, os après os.
-- `bas` abaisse le bassin (part de la taille). `jambe` : la jambe que le geste prend à la marche.
export type Cle = { t: number, f: string, os: { [string]: { number } }, bas: number? }
export type Geste = {
	duree: number, cles: { Cle }, impacts: { number }, main: string?, jambe: string?, libre: boolean?, tenu: boolean?,
	boucle: { number }?, -- { a, b } : arrivé à b, le geste tenu reprend à a
	fenetre: number?, -- durée pendant laquelle le coup peut toucher
	muet: boolean?, -- pas de sifflement dans l'air ni d'effort de la voix
	cri: number?, -- geste de cri : secondes avant le début du son
}
local Formes = require(script.Parent.GestesFormes)
local GestesCris = require(script.Parent.GestesCris)
local Gestes = {}

local RETARD = { bassin = 0, colonne = 0.02, buste = 0.04, cou = 0.03, tete = 0.05, epaule = 0.045, coude = 0.065, poignet = 0.09, doigts = 0.03, phalange = 0.045, pouce = 0.04, hanche = 0, genou = 0.025, cheville = 0.05, orteil = 0.06 }

local OUVERTE = { doigts = { -14, 0, 0 }, phalange = { -8, 0, 0 } }
local function poing(o: any, c: string): any
	o["doigts" .. c] = { 0, 0, if c == "D" then -62 else 62 }
	o["phalange" .. c] = { 0, 0, if c == "D" then -78 else 78 }
	return o
end
local function main(o: any, c: string): any
	local s = if c == "D" then -1 else 1
	o["doigts" .. c] = { 0, 0, OUVERTE.doigts[1] * s }
	o["phalange" .. c] = { 0, 0, OUVERTE.phalange[1] * s }
	return o
end

-- Coup en trois temps : élan 0,35 s, frappe 0,15 s, retour 0,5 s.
local function coup(elan: any, frappe: any, suite: any?, o: any?): Geste
	local q = o or {}
	local a, b, c = q.elan or 0.35, q.frappe or 0.15, q.retour or 0.5
	-- Un coup de poing se donne avec les jambes : les genoux plient.
	local bras = q.main == nil or string.sub(q.main, 1, 5) == "coude"
	local basElan, basFrappe = q.basElan or (if bras then 0.03 else nil), q.basFrappe or (if bras then 0.04 else nil)
	local cles: { Cle } = {
		{ t = a, f = "doux", os = elan, bas = basElan },
		{ t = a + b, f = "accelere", os = frappe, bas = basFrappe },
	}
	if suite then
		table.insert(cles, { t = a + b + (q.suite or 0.12), f = "freine", os = suite, bas = basFrappe })
	end
	table.insert(cles, { t = a + b + c, f = "doux", os = {}, bas = 0 })
	return { duree = a + b + c, cles = cles, impacts = { a + b }, main = q.main or "poignetD", jambe = q.jambe, libre = q.libre, fenetre = q.fenetre or 0.14 }
end

local L: { [string]: Geste } = {}

L.direct = coup(
	poing(poing({ bassin = { 0, -24, 0 }, colonne = { 2, -14, 0 }, buste = { 4, -20, 0 }, epauleD = { -28, 0, 30 }, coudeD = { 118, 0, 0 }, epauleG = { 62, 0, 6 }, coudeG = { 88, 0, 0 } }, "D"), "G"),
	poing(poing({ bassin = { -6, 24, 0 }, colonne = { -8, 14, 0 }, buste = { -10, 24, 0 }, cou = { 6, -20, 0 }, tete = { 6, -20, 0 }, epauleD = { 96, 0, 56 }, coudeD = { 3, 0, 0 }, epauleG = { -6, 0, -24 }, coudeG = { 104, 0, 0 } }, "D"), "G"),
	poing(poing({ bassin = { -8, 28, 0 }, colonne = { -10, 16, 0 }, buste = { -12, 28, 0 }, cou = { 8, -24, 0 }, tete = { 6, -24, 0 }, epauleD = { 92, 0, 58 }, coudeD = { 12, 0, 0 }, epauleG = { -10, 0, -24 }, coudeG = { 100, 0, 0 } }, "D"), "G")
)
L.crochet = coup(
	poing({ bassin = { 0, -28, 0 }, colonne = { 0, -18, 0 }, buste = { 4, -30, 0 }, epauleD = { 24, 0, 82 }, coudeD = { 62, 0, 0 }, epauleG = { 58, 0, 4 }, coudeG = { 96, 0, 0 } }, "D"),
	poing({ bassin = { -4, 28, 0 }, colonne = { -4, 18, 0 }, buste = { -8, 34, 0 }, cou = { 4, -22, 0 }, tete = { 4, -24, 0 }, epauleD = { 88, 82, 34 }, coudeD = { 74, 0, 0 }, epauleG = { 0, 0, -22 }, coudeG = { 100, 0, 0 } }, "D"),
	poing({ bassin = { -4, 38, 0 }, colonne = { -6, 24, 0 }, buste = { -10, 44, 0 }, cou = { 4, -30, 0 }, tete = { 4, -34, 0 }, epauleD = { 80, 78, 4 }, coudeD = { 84, 0, 0 }, epauleG = { -8, 0, -22 }, coudeG = { 92, 0, 0 } }, "D")
)
L.uppercut = coup(
	poing({ bassin = { -8, -20, 0 }, colonne = { -14, -10, 0 }, buste = { -12, -18, -6 }, epauleD = { -26, 0, 22 }, coudeD = { 84, 0, 0 }, epauleG = { 66, 0, 0 }, coudeG = { 94, 0, 0 } }, "D"),
	poing({ bassin = { 4, 20, 0 }, colonne = { 8, 10, 0 }, buste = { 14, 22, 6 }, tete = { 10, -20, 0 }, epauleD = { 116, 0, 34 }, coudeD = { 66, 0, 0 }, epauleG = { -8, 0, -20 }, coudeG = { 86, 0, 0 } }, "D"),
	poing({ bassin = { 6, 26, 0 }, colonne = { 10, 14, 0 }, buste = { 18, 26, 8 }, tete = { 14, -24, 0 }, epauleD = { 150, 0, 30 }, coudeD = { 48, 0, 0 }, epauleG = { -12, 0, -22 }, coudeG = { 80, 0, 0 } }, "D"),
	{ basElan = 0.06, basFrappe = -0.01 }
)
L.marteau = coup(
	poing(poing({ bassin = { 6, 0, 0 }, colonne = { 12, 0, 0 }, buste = { 16, 0, 0 }, tete = { 6, 0, 0 }, epauleD = { 168, 0, 6 }, coudeD = { 52, 0, 0 }, epauleG = { 168, 0, -6 }, coudeG = { 52, 0, 0 } }, "D"), "G"),
	poing(poing({ bassin = { -14, 0, 0 }, colonne = { -26, 0, 0 }, buste = { -30, 0, 0 }, cou = { 18, 0, 0 }, epauleD = { 66, 0, -10 }, coudeD = { 8, 0, 0 }, epauleG = { 66, 0, 10 }, coudeG = { 8, 0, 0 } }, "D"), "G"),
	poing(poing({ bassin = { -16, 0, 0 }, colonne = { -30, 0, 0 }, buste = { -34, 0, 0 }, cou = { 20, 0, 0 }, epauleD = { 50, 0, -10 }, coudeD = { 14, 0, 0 }, epauleG = { 50, 0, 10 }, coudeG = { 14, 0, 0 } }, "D"), "G"),
	{ elan = 0.5, frappe = 0.17, retour = 0.6, basFrappe = 0.07, fenetre = 0.18 }
)
-- La grande main qui balaie l'air : l'attaque la plus courante des titans de mission.
L.balayage = coup(
	main({ bassin = { 0, -26, 0 }, colonne = { 0, -18, 0 }, buste = { 2, -34, 0 }, cou = { 0, 24, 0 }, tete = { 0, 22, 0 }, epauleD = { 30, 0, 96 }, coudeD = { 26, 0, 0 }, epauleG = { 24, 0, -18 }, coudeG = { 40, 0, 0 } }, "D"),
	main({ bassin = { -4, 18, 0 }, colonne = { -6, 12, 0 }, buste = { -10, 26, 0 }, cou = { 4, -26, 0 }, tete = { 2, -24, 0 }, epauleD = { 90, 60, 22 }, coudeD = { 16, 0, 0 }, epauleG = { -18, 0, -30 }, coudeG = { 30, 0, 0 } }, "D"),
	main({ bassin = { -4, 26, 0 }, colonne = { -8, 18, 0 }, buste = { -12, 36, 0 }, cou = { 4, -34, 0 }, tete = { 2, -30, 0 }, epauleD = { 78, 64, -24 }, coudeD = { 30, 0, 0 }, epauleG = { -24, 0, -34 }, coudeG = { 24, 0, 0 } }, "D"),
	{ elan = 0.65, frappe = 0.3, retour = 0.75, suite = 0.18, fenetre = 0.3 }
)
-- Le géant se penche et sa main rase le sol en grand arc : lui seul en a besoin, tout le monde est à ses pieds.
L.raser = coup(
	main({ bassin = { -16, -22, 0 }, colonne = { -18, -14, 0 }, buste = { -16, -30, 0 }, cou = { 16, 20, 0 }, tete = { 10, 18, 0 }, hancheD = { 34, 0, 10 }, genouD = { -34, 0, 0 }, chevilleD = { 14, 0, 0 }, hancheG = { 34, 0, -10 }, genouG = { -34, 0, 0 }, chevilleG = { 14, 0, 0 }, epauleD = { 34, 0, 78 }, coudeD = { 16, 0, 0 }, epauleG = { 30, 0, -22 }, coudeG = { 34, 0, 0 } }, "D"),
	main({ bassin = { -34, 10, 0 }, colonne = { -30, 8, 0 }, buste = { -26, 14, 0 }, cou = { 34, -14, 0 }, tete = { 22, -12, 0 }, hancheD = { 84, 0, 16 }, genouD = { -72, 0, 0 }, chevilleD = { 20, 0, 0 }, hancheG = { 84, 0, -16 }, genouG = { -72, 0, 0 }, chevilleG = { 20, 0, 0 }, epauleD = { 116, 0, 34 }, coudeD = { 4, 0, 0 }, epauleG = { -10, 0, -40 }, coudeG = { 26, 0, 0 } }, "D"),
	main({ bassin = { -32, 26, 0 }, colonne = { -28, 18, 0 }, buste = { -24, 32, 0 }, cou = { 32, -28, 0 }, tete = { 20, -24, 0 }, hancheD = { 70, 0, 12 }, genouD = { -56, 0, 0 }, chevilleD = { 18, 0, 0 }, hancheG = { 70, 0, -12 }, genouG = { -56, 0, 0 }, chevilleG = { 18, 0, 0 }, epauleD = { 112, 0, -8 }, coudeD = { 12, 0, 0 }, epauleG = { -20, 0, -44 }, coudeG = { 22, 0, 0 } }, "D"),
	{ elan = 0.7, frappe = 0.3, retour = 0.8, suite = 0.18, fenetre = 0.3, basElan = 0.06, basFrappe = 0.17 }
)
L.attraper = coup(
	main({ bassin = { 0, -16, 0 }, colonne = { 0, -10, 0 }, buste = { 4, -18, 0 }, epauleD = { 36, 0, 42 }, coudeD = { 96, 0, 0 }, epauleG = { 10, 0, -16 }, coudeG = { 34, 0, 0 } }, "D"),
	main({ bassin = { -8, 16, 0 }, colonne = { -12, 10, 0 }, buste = { -14, 18, 0 }, cou = { 12, -14, 0 }, tete = { 8, -16, 0 }, epauleD = { 104, 0, 44 }, coudeD = { 6, 0, 0 }, epauleG = { -20, 0, -20 }, coudeG = { 40, 0, 0 } }, "D"),
	poing({ bassin = { -8, 14, 0 }, colonne = { -12, 8, 0 }, buste = { -14, 16, 0 }, cou = { 12, -12, 0 }, tete = { 8, -14, 0 }, epauleD = { 100, 0, 40 }, coudeD = { 16, 0, 0 }, epauleG = { -20, 0, -20 }, coudeG = { 40, 0, 0 } }, "D"),
	{ elan = 0.7, frappe = 0.22, retour = 0.9, suite = 0.16, fenetre = 0.24 }
)
-- Le joueur est dans la main : le titan la ramène devant son visage.
L.tenir = {
	duree = 1, tenu = true, impacts = {}, main = "poignetD",
	cles = { { t = 0.7, f = "doux", os = poing({ buste = { 4, -8, 0 }, cou = { -8, -14, 0 }, tete = { -6, -14, 0 }, epauleD = { 25, -15, -50 }, coudeD = { 111, 0, 0 }, epauleG = { 14, 0, -14 }, coudeG = { 30, 0, 0 } }, "D") } },
}
L.broyer = coup(
	poing({ buste = { 8, -10, 0 }, epauleD = { 96, 20, 26 }, coudeD = { 96, 0, 0 }, tete = { 6, -10, 0 } }, "D"),
	main({ bassin = { -8, 14, 0 }, buste = { -18, 24, 0 }, colonne = { -10, 8, 0 }, epauleD = { 60, 0, 50 }, coudeD = { 8, 0, 0 } }, "D"), nil,
	{ elan = 0.45, frappe = 0.14, retour = 0.6 }
)
L.coup_pied = coup(
	{ bassin = { -6, -14, 0 }, colonne = { -6, 6, 0 }, buste = { -4, 10, 0 }, hancheD = { -34, 0, 6 }, genouD = { -74, 0, 0 }, epauleG = { -20, 0, -34 }, coudeG = { 30, 0, 0 }, epauleD = { 34, 0, 26 }, coudeD = { 40, 0, 0 } },
	{ bassin = { 12, 18, 0 }, colonne = { 4, -6, 0 }, buste = { 4, -10, 0 }, tete = { -10, 0, 0 }, hancheD = { 88, 0, 4 }, genouD = { -8, 0, 0 }, chevilleD = { -14, 0, 0 }, epauleG = { 52, 0, -20 }, coudeG = { 36, 0, 0 }, epauleD = { -36, 0, 34 }, coudeD = { 24, 0, 0 } },
	{ bassin = { 14, 20, 0 }, colonne = { 4, -6, 0 }, buste = { 4, -10, 0 }, tete = { -10, 0, 0 }, hancheD = { 100, 0, 2 }, genouD = { -16, 0, 0 }, chevilleD = { -14, 0, 0 }, epauleG = { 56, 0, -20 }, coudeG = { 36, 0, 0 }, epauleD = { -40, 0, 36 }, coudeD = { 24, 0, 0 } },
	{ elan = 0.6, frappe = 0.2, retour = 0.6, main = "chevilleD", jambe = "D", fenetre = 0.24 }
)
L.ecraser = coup(
	{ bassin = { 6, -4, 4 }, colonne = { -6, 0, 0 }, buste = { -8, 0, 0 }, tete = { -14, 0, 0 }, hancheD = { 92, 0, 8 }, genouD = { -96, 0, 0 }, chevilleD = { 16, 0, 0 }, epauleG = { 20, 0, -44 }, coudeG = { 34, 0, 0 }, epauleD = { -12, 0, 44 }, coudeD = { 34, 0, 0 } },
	{ bassin = { -8, 0, 0 }, colonne = { -12, 0, 0 }, buste = { -14, 0, 0 }, hancheD = { 34, 0, 4 }, genouD = { -34, 0, 0 }, epauleG = { 4, 0, -26 }, coudeG = { 40, 0, 0 }, epauleD = { 4, 0, 26 }, coudeD = { 40, 0, 0 } }, nil,
	{ elan = 0.7, frappe = 0.16, retour = 0.6, main = "chevilleD", jambe = "D", basFrappe = 0.03, fenetre = 0.16 }
)
L.morsure = coup(
	main(main({ bassin = { 4, 0, 0 }, colonne = { 8, 0, 0 }, buste = { 10, 0, 0 }, cou = { 14, 0, 0 }, tete = { 12, 0, 0 }, epauleG = { 40, 0, -40 }, coudeG = { 50, 0, 0 }, epauleD = { 40, 0, 40 }, coudeD = { 50, 0, 0 } }, "D"), "G"),
	main(main({ bassin = { -22, 0, 0 }, colonne = { -26, 0, 0 }, buste = { -24, 0, 0 }, cou = { 26, 0, 0 }, tete = { 20, 0, 0 }, epauleG = { -34, 0, -22 }, coudeG = { 40, 0, 0 }, epauleD = { -34, 0, 22 }, coudeD = { 40, 0, 0 } }, "D"), "G"), nil,
	{ elan = 0.62, frappe = 0.16, retour = 0.7, main = "tete", basFrappe = 0.06, fenetre = 0.18 }
)
-- Saut des déviants : ils se tassent, bondissent, retombent.
L.saut = {
	duree = 1.9, libre = true, impacts = { 1.35 }, main = "buste", fenetre = 0.35,
	cles = {
		{ t = 0.5, f = "doux", bas = 0.17, os = { bassin = { -20, 0, 0 }, colonne = { -14, 0, 0 }, buste = { -12, 0, 0 }, cou = { 26, 0, 0 }, epauleG = { -50, 0, -16 }, epauleD = { -50, 0, 16 }, coudeG = { 20, 0, 0 }, coudeD = { 20, 0, 0 }, hancheG = { 71, 0, -4 }, hancheD = { 71, 0, 4 }, genouG = { -102, 0, 0 }, genouD = { -102, 0, 0 }, chevilleG = { 51, 0, 0 }, chevilleD = { 51, 0, 0 } } },
		{ t = 0.72, f = "accelere", bas = -0.02, os = { bassin = { -26, 0, 0 }, colonne = { 4, 0, 0 }, buste = { 10, 0, 0 }, cou = { 18, 0, 0 }, epauleG = { 140, 0, -14 }, epauleD = { 140, 0, 14 }, coudeG = { 20, 0, 0 }, coudeD = { 20, 0, 0 }, hancheG = { -24, 0, 0 }, genouG = { -16, 0, 0 }, hancheD = { -10, 0, 0 }, genouD = { -36, 0, 0 } } },
		{ t = 1.2, f = "doux", bas = 0, os = { bassin = { -30, 0, 0 }, colonne = { -10, 0, 0 }, buste = { -8, 0, 0 }, cou = { 26, 0, 0 }, epauleG = { 96, 0, 4 }, epauleD = { 96, 0, -4 }, coudeG = { 14, 0, 0 }, coudeD = { 14, 0, 0 }, hancheG = { 46, 0, 0 }, genouG = { -60, 0, 0 }, hancheD = { 60, 0, 0 }, genouD = { -70, 0, 0 } } },
		{ t = 1.45, f = "accelere", bas = 0.18, os = { bassin = { -24, 0, 0 }, colonne = { -20, 0, 0 }, buste = { -16, 0, 0 }, cou = { 26, 0, 0 }, epauleG = { 50, 0, -20 }, epauleD = { 50, 0, 20 }, coudeG = { 20, 0, 0 }, coudeD = { 20, 0, 0 }, hancheG = { 76, 0, -4 }, hancheD = { 76, 0, 4 }, genouG = { -104, 0, 0 }, genouD = { -104, 0, 0 }, chevilleG = { 52, 0, 0 }, chevilleD = { 52, 0, 0 } } },
		{ t = 1.9, f = "doux", bas = 0, os = {} },
	},
}
L.repere = coup(
	{ colonne = { -6, 0, 0 }, buste = { -8, 0, 0 }, cou = { -8, 0, 0 }, epauleG = { 10, 0, -10 }, epauleD = { 10, 0, 10 }, coudeG = { 30, 0, 0 }, coudeD = { 30, 0, 0 } },
	{ bassin = { 2, 0, 0 }, colonne = { 6, 0, 0 }, buste = { 10, 0, 0 }, cou = { 6, 0, 0 }, tete = { 8, 0, 0 }, epauleG = { -16, 0, -28 }, epauleD = { -16, 0, 28 }, coudeG = { 46, 0, 0 }, coudeD = { 46, 0, 0 } },
	{ bassin = { 2, 0, 0 }, colonne = { 6, 0, 0 }, buste = { 12, 0, 0 }, cou = { 6, 0, 0 }, tete = { 10, 0, 0 }, epauleG = { -18, 0, -30 }, epauleD = { -18, 0, 30 }, coudeG = { 50, 0, 0 }, coudeD = { 50, 0, 0 } },
	{ elan = 0.3, frappe = 0.3, suite = 0.5, retour = 1 }
)
L.durcir = coup(
	poing(poing({ bassin = { -4, 0, 0 }, colonne = { -10, 0, 0 }, buste = { -12, 0, 0 }, cou = { -10, 0, 0 }, epauleG = { 70, 0, 34 }, epauleD = { 70, 0, -34 }, coudeG = { 104, 0, 0 }, coudeD = { 104, 0, 0 } }, "D"), "G"),
	poing(poing({ colonne = { -4, 0, 0 }, buste = { 2, 0, 0 }, epauleG = { 20, 0, -26 }, epauleD = { 20, 0, 26 }, coudeG = { 88, 0, 0 }, coudeD = { 88, 0, 0 } }, "D"), "G"), nil,
	{ elan = 0.5, frappe = 0.2, retour = 0.5, basElan = 0.04 }
)
-- Une main plaquée derrière la nuque (tenu tant que le geste dure).
L.garde_nuque = {
	duree = 1, tenu = true, impacts = {}, main = "poignetD",
	cles = { { t = 0.35, f = "doux", os = main({ cou = { -8, 0, 0 }, buste = { 2, -8, 0 }, epauleD = { 138, 45, -50 }, coudeD = { 137, 0, 0 }, epauleG = { 50, 0, -8 }, coudeG = { 86, 0, 0 } }, "D") } },
}
L.charge = {
	duree = 1, tenu = true, impacts = {}, main = "buste",
	cles = { { t = 0.35, f = "doux", bas = 0.04, os = poing(poing({ bassin = { -18, 0, 0 }, colonne = { -16, 0, 0 }, buste = { -18, -14, 0 }, cou = { 18, 6, 0 }, tete = { 14, 8, 0 }, epauleD = { 30, 0, 16 }, coudeD = { 100, 0, 0 }, epauleG = { 44, 0, 10 }, coudeG = { 100, 0, 0 } }, "D"), "G") } },
}
L.coude = coup(
	poing({ bassin = { 0, -18, 0 }, buste = { 2, -26, 0 }, colonne = { 0, -10, 0 }, epauleD = { 40, 0, 70 }, coudeD = { 128, 0, 0 }, epauleG = { 60, 0, 0 }, coudeG = { 90, 0, 0 } }, "D"),
	poing({ bassin = { -6, 30, 0 }, buste = { -10, 40, 0 }, colonne = { -6, 18, 0 }, tete = { 4, -30, 0 }, epauleD = { 92, 60, 40 }, coudeD = { 140, 0, 0 }, epauleG = { -20, 0, -20 }, coudeG = { 80, 0, 0 } }, "D"), nil,
	{ elan = 0.22, frappe = 0.13, retour = 0.4, main = "coudeD" }
)
L.genou = coup(
	{ bassin = { -4, -16, 0 }, buste = { 4, 6, 0 }, hancheD = { -24, 0, 4 }, genouD = { -60, 0, 0 }, epauleG = { 80, 0, 0 }, coudeG = { 60, 0, 0 }, epauleD = { 80, 0, 0 }, coudeD = { 60, 0, 0 } },
	{ bassin = { 14, 16, 0 }, colonne = { -8, 0, 0 }, buste = { -14, -8, 0 }, hancheD = { 104, 0, 0 }, genouD = { -118, 0, 0 }, epauleG = { 10, 0, -14 }, coudeG = { 70, 0, 0 }, epauleD = { 10, 0, 14 }, coudeD = { 70, 0, 0 } }, nil,
	{ elan = 0.24, frappe = 0.14, retour = 0.42, main = "genouD", jambe = "D" }
)
L.pied_retourne = coup(
	{ bassin = { 0, -46, 0 }, colonne = { 0, -14, 0 }, buste = { 0, -20, 0 }, tete = { 0, 40, 0 }, hancheD = { 20, 0, 40 }, genouD = { -96, 0, 0 }, epauleG = { 60, 0, -10 }, coudeG = { 70, 0, 0 }, epauleD = { 20, 0, 40 }, coudeD = { 60, 0, 0 } },
	{ bassin = { 0, 56, 26 }, colonne = { 0, 0, 14 }, buste = { 0, -10, 12 }, tete = { 0, -30, 0 }, hancheD = { 40, 0, 96 }, genouD = { -6, 0, 0 }, epauleG = { 20, 0, -60 }, coudeG = { 40, 0, 0 }, epauleD = { -30, 0, 40 }, coudeD = { 30, 0, 0 } },
	{ bassin = { 0, 84, 24 }, colonne = { 0, 0, 14 }, buste = { 0, -20, 12 }, tete = { 0, -50, 0 }, hancheD = { 50, 0, 90 }, genouD = { -14, 0, 0 }, epauleG = { 10, 0, -60 }, coudeG = { 40, 0, 0 }, epauleD = { -30, 0, 40 }, coudeD = { 30, 0, 0 } },
	{ elan = 0.3, frappe = 0.18, retour = 0.55, main = "chevilleD", jambe = "D", fenetre = 0.2 }
)
L.balayage_jambe = coup(
	{ bassin = { -10, -40, 0 }, colonne = { -14, 0, 0 }, buste = { -10, -10, 0 }, tete = { 16, 30, 0 }, hancheD = { 40, 0, 50 }, genouD = { -80, 0, 0 }, epauleG = { 40, 0, -50 }, coudeG = { 20, 0, 0 }, epauleD = { 50, 0, 20 }, coudeD = { 20, 0, 0 } },
	{ bassin = { -8, 60, 0 }, colonne = { -14, 10, 0 }, buste = { -10, 14, 0 }, tete = { 16, -40, 0 }, hancheD = { 52, 0, 62 }, genouD = { -6, 0, 0 }, epauleG = { -20, 0, -60 }, coudeG = { 20, 0, 0 }, epauleD = { 60, 0, 40 }, coudeD = { 20, 0, 0 } }, nil,
	{ elan = 0.32, frappe = 0.2, retour = 0.6, main = "chevilleD", jambe = "D", basElan = 0.2, basFrappe = 0.2, fenetre = 0.22 }
)
L.plongeon = {
	duree = 1, tenu = true, libre = true, impacts = {}, main = "chevilleD",
	cles = { { t = 0.22, f = "doux", os = { bassin = { 34, 0, 0 }, colonne = { -10, 0, 0 }, buste = { -10, 0, 0 }, cou = { -16, 0, 0 }, tete = { -14, 0, 0 }, hancheD = { 62, 0, 0 }, genouD = { -4, 0, 0 }, chevilleD = { -20, 0, 0 }, hancheG = { 52, 0, 0 }, genouG = { -106, 0, 0 }, epauleG = { -30, 0, -40 }, coudeG = { 40, 0, 0 }, epauleD = { 40, 0, 40 }, coudeD = { 60, 0, 0 } } } },
}
-- Grande explosion de vapeur : le corps se ramasse, puis s'ouvre.
L.explosion = {
	duree = 4, impacts = { 3 }, main = "buste",
	cles = {
		{ t = 1.1, f = "doux", bas = 0.05, os = poing(poing({ bassin = { -6, 0, 0 }, colonne = { -14, 0, 0 }, buste = { -18, 0, 0 }, cou = { -14, 0, 0 }, epauleG = { 56, 0, 26 }, epauleD = { 56, 0, -26 }, coudeG = { 100, 0, 0 }, coudeD = { 100, 0, 0 } }, "D"), "G") },
		{ t = 2.85, f = "doux", bas = 0.07, os = poing(poing({ bassin = { -8, 0, 0 }, colonne = { -18, 0, 0 }, buste = { -22, 0, 0 }, cou = { -18, 0, 0 }, epauleG = { 60, 0, 30 }, epauleD = { 60, 0, -30 }, coudeG = { 108, 0, 0 }, coudeD = { 108, 0, 0 } }, "D"), "G") },
		{ t = 3.05, f = "accelere", bas = -0.01, os = main(main({ bassin = { 6, 0, 0 }, colonne = { 12, 0, 0 }, buste = { 20, 0, 0 }, cou = { 14, 0, 0 }, tete = { 9, 0, 0 }, epauleG = { 0, 0, -92 }, epauleD = { 0, 0, 92 }, coudeG = { 14, 0, 0 }, coudeD = { 14, 0, 0 } }, "D"), "G") },
		{ t = 3.5, f = "freine", bas = -0.01, os = main(main({ bassin = { 6, 0, 0 }, colonne = { 12, 0, 0 }, buste = { 22, 0, 0 }, cou = { 14, 0, 0 }, tete = { 9, 0, 0 }, epauleG = { 0, 0, -98 }, epauleD = { 0, 0, 98 }, coudeG = { 10, 0, 0 }, coudeD = { 10, 0, 0 } }, "D"), "G") },
		{ t = 4, f = "doux", os = {}, bas = 0 },
	},
}
L.jet = {
	duree = 1, tenu = true, impacts = {}, main = "tete",
	cles = { { t = 0.4, f = "doux", bas = 0.03, os = main(main({ bassin = { -4, 0, 0 }, colonne = { -6, 0, 0 }, buste = { -6, 0, 0 }, cou = { 8, 0, 0 }, epauleG = { -24, 0, -44 }, epauleD = { -24, 0, 44 }, coudeG = { 40, 0, 0 }, coudeD = { 40, 0, 0 } }, "D"), "G") } },
}
L.arracher = {
	duree = 1.5, impacts = { 0.6 }, main = "poignetD",
	cles = {
		{ t = 0.45, f = "doux", bas = 0.2, os = main({ bassin = { -26, 0, 0 }, colonne = { -26, -10, 0 }, buste = { -24, -10, 0 }, cou = { 34, 0, 0 }, epauleD = { 62, 0, 4 }, coudeD = { 6, 0, 0 }, epauleG = { 40, 0, -20 }, coudeG = { 30, 0, 0 } }, "D") },
		{ t = 0.62, f = "accelere", bas = 0.22, os = poing({ bassin = { -28, 0, 0 }, colonne = { -28, -10, 0 }, buste = { -26, -12, 0 }, cou = { 34, 0, 0 }, epauleD = { 60, 0, 4 }, coudeD = { 4, 0, 0 }, epauleG = { 40, 0, -20 }, coudeG = { 30, 0, 0 } }, "D") },
		{ t = 1.1, f = "freine", bas = 0, os = poing({ bassin = { 2, -10, 0 }, colonne = { 6, -8, 0 }, buste = { 8, -14, 0 }, epauleD = { 124, 0, 24 }, coudeD = { 70, 0, 0 }, epauleG = { 50, 0, -10 }, coudeG = { 40, 0, 0 } }, "D") },
		{ t = 1.5, f = "doux", bas = 0, os = poing({ bassin = { 0, -8, 0 }, buste = { 4, -12, 0 }, epauleD = { 116, 0, 26 }, coudeD = { 80, 0, 0 } }, "D") },
	},
}
L.lancer = coup(
	poing({ bassin = { 6, -36, 0 }, colonne = { 10, -20, 0 }, buste = { 14, -30, 0 }, tete = { 0, 40, 0 }, epauleD = { 150, 0, 50 }, coudeD = { 84, 0, 0 }, epauleG = { 86, 0, -10 }, coudeG = { 14, 0, 0 } }, "D"),
	main({ bassin = { -10, 28, 0 }, colonne = { -16, 18, 0 }, buste = { -20, 28, 0 }, tete = { 10, -30, 0 }, epauleD = { 104, 0, 50 }, coudeD = { 8, 0, 0 }, epauleG = { -30, 0, -26 }, coudeG = { 40, 0, 0 } }, "D"),
	main({ bassin = { -14, 36, 0 }, colonne = { -20, 22, 0 }, buste = { -26, 34, 0 }, tete = { 14, -34, 0 }, epauleD = { 50, 0, 20 }, coudeD = { 20, 0, 0 }, epauleG = { -36, 0, -26 }, coudeG = { 40, 0, 0 } }, "D"),
	{ elan = 0.5, frappe = 0.16, retour = 0.6 }
)
L.saut_lourd = {
	duree = 1, tenu = true, libre = true, impacts = {}, main = "buste",
	cles = { { t = 0.3, f = "doux", os = { bassin = { -10, 0, 0 }, buste = { 4, 0, 0 }, epauleG = { 30, 0, -56 }, epauleD = { 30, 0, 56 }, coudeG = { 40, 0, 0 }, coudeD = { 40, 0, 0 }, hancheG = { 34, 0, 0 }, genouG = { -58, 0, 0 }, hancheD = { 8, 0, 0 }, genouD = { -34, 0, 0 } } } },
}
L.reception = coup(
	{ bassin = { -18, 0, 0 }, colonne = { -16, 0, 0 }, buste = { -12, 0, 0 }, cou = { 20, 0, 0 }, epauleG = { 24, 0, -40 }, epauleD = { 24, 0, 40 }, coudeG = { 30, 0, 0 }, coudeD = { 30, 0, 0 } },
	{ bassin = { -14, 0, 0 }, colonne = { -12, 0, 0 }, buste = { -10, 0, 0 }, cou = { 16, 0, 0 }, epauleG = { 20, 0, -30 }, epauleD = { 20, 0, 30 }, coudeG = { 34, 0, 0 }, coudeD = { 34, 0, 0 } }, nil,
	{ elan = 0.14, frappe = 0.12, retour = 0.45, basElan = 0.16, basFrappe = 0.14, main = "buste" }
)
-- États tenus
L.genoux = {
	duree = 1, tenu = true, libre = true, impacts = {}, main = "buste",
	cles = { { t = 0.32, f = "accelere", bas = -0.5, os = { bassin = { -4, 0, 0 }, colonne = { -10, 0, 0 }, buste = { -10, 0, 0 }, epauleG = { 30, 0, -14 }, epauleD = { 30, 0, 14 }, coudeG = { 20, 0, 0 }, coudeD = { 20, 0, 0 }, hancheG = { 50, 0, -4 }, hancheD = { 50, 0, 4 }, genouG = { -92, 0, 0 }, genouD = { -92, 0, 0 }, chevilleG = { 40, 0, 0 }, chevilleD = { 40, 0, 0 } } }, { t = 0.7, f = "freine", bas = -1, os = main({ bassin = { -8, 0, 0 }, colonne = { -20, 0, 0 }, buste = { -22, 0, 0 }, cou = { -10, 0, 0 }, tete = { -8, 0, 0 }, hancheG = { 16, 0, -4 }, hancheD = { 16, 0, 4 }, genouG = { -106, 0, 0 }, genouD = { -106, 0, 0 }, chevilleG = { -50, 0, 0 }, chevilleD = { -50, 0, 0 }, epauleG = { 54, 0, -14 }, coudeG = { 8, 0, 0 }, epauleD = { 48, 0, 14 }, coudeD = { 14, 0, 0 } }, "D") } },
}
L.aveugle = {
	duree = 1, tenu = true, impacts = {}, main = "buste",
	cles = { { t = 0.4, f = "doux", bas = 0.03, os = main(main({ colonne = { -10, 0, 0 }, buste = { -14, 0, 0 }, cou = { -16, 0, 0 }, tete = { -10, 0, 0 }, epauleG = { 41, -26, 50 }, coudeG = { 131, 0, 0 }, epauleD = { 41, 26, -50 }, coudeD = { 131, 0, 0 } }, "D"), "G") } },
}
L.mort = {
	duree = 2.2, libre = true, tenu = true, impacts = { 1.75 }, main = "buste",
	cles = {
		{ t = 0.35, f = "freine", bas = 0.02, os = { bassin = { 6, 0, 0 }, colonne = { 10, 0, 0 }, buste = { 14, 0, 0 }, cou = { 12, 0, 0 }, tete = { 8, 0, 0 }, epauleG = { -20, 0, -30 }, epauleD = { -20, 0, 30 }, coudeG = { 30, 0, 0 }, coudeD = { 30, 0, 0 } } },
		{ t = 0.72, f = "accelere", bas = -0.5, os = { bassin = { -4, 0, 0 }, colonne = { -2, 0, 0 }, epauleG = { -10, 0, -20 }, epauleD = { -10, 0, 20 }, coudeG = { 20, 0, 0 }, coudeD = { 20, 0, 0 }, hancheG = { 50, 0, -4 }, hancheD = { 50, 0, 4 }, genouG = { -92, 0, 0 }, genouD = { -92, 0, 0 }, chevilleG = { 40, 0, 0 }, chevilleD = { 40, 0, 0 } } },
		{ t = 1.05, f = "doux", bas = -1, os = { bassin = { -10, 0, 0 }, colonne = { -14, 0, 0 }, buste = { -10, 0, 0 }, cou = { -14, 0, 0 }, tete = { -14, 0, 0 }, epauleG = { 0, 0, -12 }, epauleD = { 0, 0, 12 }, coudeG = { 12, 0, 0 }, coudeD = { 12, 0, 0 }, hancheG = { 12, 0, 0 }, hancheD = { 12, 0, 0 }, genouG = { -102, 0, 0 }, genouD = { -102, 0, 0 }, chevilleG = { -50, 0, 0 }, chevilleD = { -50, 0, 0 } } },
		{ t = 1.8, f = "accelere", bas = -2, os = { bassin = { -84, 0, 0 }, colonne = { -4, 0, 0 }, buste = { 2, 0, 0 }, cou = { 4, 20, 0 }, tete = { 4, 30, 0 }, epauleG = { 128, 0, -36 }, epauleD = { 60, 0, 40 }, coudeG = { 40, 0, 0 }, coudeD = { 50, 0, 0 }, hancheG = { 4, 0, -4 }, hancheD = { 8, 0, 4 }, genouG = { -12, 0, 0 }, genouD = { -22, 0, 0 }, chevilleG = { -40, 0, 0 }, chevilleD = { -40, 0, 0 } } },
		-- Tout son poids : le corps rebondit à peine, puis s'étale.
		{ t = 1.94, f = "freine", bas = -1.95, os = { bassin = { -82, 0, 0 }, colonne = { 3, 0, 0 }, buste = { 9, 0, 0 }, cou = { 10, 20, 0 }, tete = { 6, 32, 0 }, epauleG = { 122, 0, -40 }, epauleD = { 54, 0, 44 }, coudeG = { 44, 0, 0 }, coudeD = { 54, 0, 0 }, hancheG = { 8, 0, -6 }, hancheD = { 12, 0, 6 }, genouG = { -22, 0, 0 }, genouD = { -32, 0, 0 }, chevilleG = { -40, 0, 0 }, chevilleD = { -40, 0, 0 } } },
		{ t = 2.16, f = "accelere", bas = -2, os = { bassin = { -84, 0, 0 }, colonne = { -4, 0, 0 }, buste = { 2, 0, 0 }, cou = { 4, 22, 0 }, tete = { 4, 34, 0 }, epauleG = { 126, 0, -42 }, epauleD = { 56, 0, 46 }, coudeG = { 40, 0, 0 }, coudeD = { 50, 0, 0 }, hancheG = { 4, 0, -5 }, hancheD = { 8, 0, 5 }, genouG = { -10, 0, 0 }, genouD = { -18, 0, 0 }, chevilleG = { -40, 0, 0 }, chevilleD = { -40, 0, 0 } } },
	},
}
-- Une maison devant lui : il s'affale dessus, le buste en travers du toit, les bras qui pendent.
L.mort_toit = {
	duree = 2.2, libre = true, tenu = true, impacts = { 1.2 }, main = "buste",
	cles = {
		{ t = 0.32, f = "freine", bas = 0.02, os = { bassin = { 6, 0, 0 }, colonne = { 10, 0, 0 }, buste = { 14, 0, 0 }, cou = { 12, 0, 0 }, tete = { 8, 0, 0 }, epauleG = { -20, 0, -30 }, epauleD = { -20, 0, 30 }, coudeG = { 30, 0, 0 }, coudeD = { 30, 0, 0 } } },
		{ t = 0.75, f = "doux", bas = -0.12, os = { bassin = { -16, 0, 0 }, colonne = { -10, 0, 0 }, buste = { -8, 0, 0 }, cou = { -14, 0, 0 }, tete = { -12, 0, 0 }, epauleG = { 40, 0, -24 }, epauleD = { 28, 0, 28 }, coudeG = { 26, 0, 0 }, coudeD = { 30, 0, 0 }, hancheG = { 32, 0, -4 }, hancheD = { 14, 0, 4 }, genouG = { -34, 0, 0 }, genouD = { -26, 0, 0 }, chevilleG = { 14, 0, 0 }, chevilleD = { 10, 0, 0 } } },
		{ t = 1.22, f = "accelere", bas = -0.34, os = { bassin = { -66, 0, 0 }, colonne = { -14, 0, 0 }, buste = { -8, 4, 0 }, cou = { 14, 10, 0 }, tete = { 10, 20, 0 }, epauleG = { 150, 0, -26 }, epauleD = { 128, 0, 34 }, coudeG = { 14, 0, 0 }, coudeD = { 30, 0, 0 }, hancheG = { 86, 0, -6 }, hancheD = { 72, 0, 6 }, genouG = { -58, 0, 0 }, genouD = { -48, 0, 0 }, chevilleG = { 24, 0, 0 }, chevilleD = { 18, 0, 0 } } },
		{ t = 1.4, f = "freine", bas = -0.31, os = { bassin = { -62, 0, 0 }, colonne = { -9, 0, 0 }, buste = { -2, 4, 0 }, cou = { 20, 12, 0 }, tete = { 12, 24, 0 }, epauleG = { 144, 0, -28 }, epauleD = { 122, 0, 36 }, coudeG = { 20, 0, 0 }, coudeD = { 36, 0, 0 }, hancheG = { 80, 0, -6 }, hancheD = { 68, 0, 6 }, genouG = { -56, 0, 0 }, genouD = { -46, 0, 0 }, chevilleG = { 24, 0, 0 }, chevilleD = { 18, 0, 0 } } },
		{ t = 2, f = "doux", bas = -0.42, os = { bassin = { -70, 0, 0 }, colonne = { -16, 0, 0 }, buste = { -12, 4, 0 }, cou = { -14, 14, 0 }, tete = { -12, 26, 0 }, epauleG = { 138, 0, -18 }, epauleD = { 118, 0, 24 }, coudeG = { 8, 0, 0 }, coudeD = { 18, 0, 0 }, hancheG = { 92, 0, -7 }, hancheD = { 78, 0, 7 }, genouG = { -70, 0, 0 }, genouD = { -58, 0, 0 }, chevilleG = { 26, 0, 0 }, chevilleD = { 20, 0, 0 } } },
	},
}
-- Le titan s'assemble pendant la transformation : une main au sol, puis il se redresse.
L.naitre = {
	duree = 2, impacts = { 1.4 }, main = "poignetD",
	cles = {
		{ t = 0.01, f = "doux", bas = 0.3, os = main(main({ bassin = { -34, 0, 0 }, colonne = { -28, 0, 0 }, buste = { -26, -10, 0 }, cou = { -20, 0, 0 }, tete = { -16, 0, 0 }, epauleD = { 78, 0, 10 }, coudeD = { 16, 0, 0 }, epauleG = { 30, 0, -30 }, coudeG = { 60, 0, 0 } }, "D"), "G") },
		{ t = 1.25, f = "doux", bas = 0.24, os = main(main({ bassin = { -30, 0, 0 }, colonne = { -24, 0, 0 }, buste = { -22, -8, 0 }, cou = { 6, 0, 0 }, tete = { 6, 0, 0 }, epauleD = { 72, 0, 10 }, coudeD = { 14, 0, 0 }, epauleG = { 24, 0, -34 }, coudeG = { 50, 0, 0 } }, "D"), "G") },
		{ t = 1.7, f = "freine", bas = -0.01, os = poing(poing({ bassin = { 2, 0, 0 }, colonne = { 6, 0, 0 }, buste = { 12, 0, 0 }, tete = { 8, 0, 0 }, epauleG = { -14, 0, -26 }, epauleD = { -14, 0, 26 }, coudeG = { 40, 0, 0 }, coudeD = { 40, 0, 0 } }, "D"), "G") },
		{ t = 2, f = "doux", os = {}, bas = 0 },
	},
}

-- Gestes des titans ennemis des missions ------------------------------------------------------------
-- Il a vu quelqu'un : tout le corps se fige, la tête se plante sur sa proie.
L.fixer = {
	duree = 0.8, impacts = {}, main = "tete",
	cles = {
		{ t = 0.14, f = "freine", os = main(main({ colonne = { 3, 0, 0 }, buste = { 5, 0, 0 }, cou = { 6, 0, 0 }, tete = { 5, 0, 0 }, epauleG = { -8, 0, -14 }, epauleD = { -8, 0, 14 }, coudeG = { 20, 0, 0 }, coudeD = { 20, 0, 0 } }, "D"), "G") },
		{ t = 0.56, f = "doux", os = main(main({ colonne = { -2, 0, 0 }, buste = { -3, 0, 0 }, cou = { -10, 0, 0 }, tete = { 8, 0, 0 }, epauleG = { -4, 0, -16 }, epauleD = { -4, 0, 16 }, coudeG = { 26, 0, 0 }, coudeD = { 26, 0, 0 } }, "D"), "G") },
		{ t = 0.8, f = "doux", os = {} },
	},
}
-- Au repos : il penche la tête, comme s'il écoutait.
L.pencher = {
	duree = 2.8, impacts = {}, main = "tete",
	cles = {
		{ t = 0.7, f = "doux", os = { bassin = { 0, 0, -2 }, colonne = { 0, 3, 3 }, buste = { -2, 5, 5 }, cou = { -4, 6, 16 }, tete = { 2, 8, 20 }, epauleG = { 0, 0, -4 } } },
		{ t = 2, f = "doux", os = { bassin = { 0, 0, -2 }, colonne = { 0, 4, 3 }, buste = { -3, 7, 5 }, cou = { -6, 8, 18 }, tete = { 0, 12, 22 }, epauleG = { 0, 0, -4 } } },
		{ t = 2.8, f = "doux", os = {} },
	},
}
-- Un coup qui ne le tue pas : un sursaut court, vite avalé.
L.touche = {
	duree = 0.6, impacts = {}, main = "buste",
	cles = {
		{ t = 0.09, f = "freine", os = { bassin = { -3, 6, 0 }, colonne = { -6, 6, 0 }, buste = { -8, 12, -6 }, cou = { 10, -10, 0 }, tete = { 6, -8, 8 }, epauleD = { 14, 0, 26 }, coudeD = { 44, 0, 0 }, epauleG = { -10, 0, -18 }, coudeG = { 30, 0, 0 } } },
		{ t = 0.6, f = "doux", os = {} },
	},
}
-- Attraper à deux mains : les bras s'ouvrent en grand, puis se referment.
L.attraper_deux = coup(
	main(main({ bassin = { 4, 0, 0 }, colonne = { 6, 0, 0 }, buste = { 10, 0, 0 }, cou = { -6, 0, 0 }, epauleD = { 40, 0, 82 }, coudeD = { 30, 0, 0 }, epauleG = { 40, 0, -82 }, coudeG = { 30, 0, 0 } }, "D"), "G"),
	main(main({ bassin = { -8, 0, 0 }, colonne = { -10, 0, 0 }, buste = { -14, 0, 0 }, cou = { 16, 0, 0 }, tete = { 8, 0, 0 }, epauleD = { 92, 26, 10 }, coudeD = { 12, 0, 0 }, epauleG = { 92, -26, -10 }, coudeG = { 12, 0, 0 } }, "D"), "G"),
	poing(poing({ bassin = { -8, 0, 0 }, colonne = { -10, 0, 0 }, buste = { -14, 0, 0 }, cou = { 16, 0, 0 }, tete = { 8, 0, 0 }, epauleD = { 86, 30, 4 }, coudeD = { 26, 0, 0 }, epauleG = { 86, -30, -4 }, coudeG = { 26, 0, 0 } }, "D"), "G"),
	{ elan = 0.75, frappe = 0.2, retour = 0.95, suite = 0.16, fenetre = 0.22 }
)
-- Plongeon du titan rapide : il se jette à plat ventre, bras tendus, puis met du temps à se relever.
local COUCHE = { bassin = { -84, 0, 0 }, colonne = { 2, 0, 0 }, buste = { 8, 0, 0 }, cou = { 22, 0, 0 }, tete = { 20, 0, 0 }, epauleG = { 166, 0, -10 }, epauleD = { 166, 0, 10 }, coudeG = { 8, 0, 0 }, coudeD = { 8, 0, 0 }, hancheG = { 0, 0, -5 }, hancheD = { 4, 0, 5 }, genouG = { -10, 0, 0 }, genouD = { -18, 0, 0 }, chevilleG = { -44, 0, 0 }, chevilleD = { -44, 0, 0 } }
L.plonger = {
	duree = 3.1, libre = true, impacts = { 0.95 }, main = "poignetD", fenetre = 0.34,
	cles = {
		{ t = 0.42, f = "doux", bas = 0.13, os = main(main({ bassin = { -18, 0, 0 }, colonne = { -14, 0, 0 }, buste = { -10, 0, 0 }, cou = { 24, 0, 0 }, epauleG = { -46, 0, -20 }, epauleD = { -46, 0, 20 }, coudeG = { 26, 0, 0 }, coudeD = { 26, 0, 0 }, hancheG = { 58, 0, -4 }, hancheD = { 72, 0, 4 }, genouG = { -92, 0, 0 }, genouD = { -84, 0, 0 }, chevilleG = { 40, 0, 0 }, chevilleD = { 30, 0, 0 } }, "D"), "G") },
		{ t = 0.62, f = "accelere", bas = 0, os = main(main({ bassin = { -46, 0, 0 }, colonne = { 2, 0, 0 }, buste = { 6, 0, 0 }, cou = { 24, 0, 0 }, tete = { 10, 0, 0 }, epauleG = { 130, 0, -14 }, epauleD = { 130, 0, 14 }, coudeG = { 14, 0, 0 }, coudeD = { 14, 0, 0 }, hancheG = { -20, 0, 0 }, hancheD = { 6, 0, 0 }, genouG = { -8, 0, 0 }, genouD = { -30, 0, 0 }, chevilleG = { -34, 0, 0 }, chevilleD = { -20, 0, 0 } }, "D"), "G") },
		{ t = 0.95, f = "doux", bas = -1.3, os = main(main(table.clone(COUCHE), "D"), "G") },
		{ t = 1.12, f = "accelere", bas = -2, os = poing(poing(table.clone(COUCHE), "D"), "G") },
		{ t = 1.95, f = "doux", bas = -2, os = main(main({ bassin = { -80, 0, 0 }, colonne = { 4, 0, 0 }, buste = { 14, 0, 0 }, cou = { 20, 10, 0 }, tete = { 18, 10, 0 }, epauleG = { 112, 0, -30 }, epauleD = { 112, 0, 30 }, coudeG = { 74, 0, 0 }, coudeD = { 74, 0, 0 }, hancheG = { -2, 0, -5 }, hancheD = { 2, 0, 12 }, genouG = { -10, 0, 0 }, genouD = { -30, 0, 0 }, chevilleG = { -40, 0, 0 }, chevilleD = { -30, 0, 0 } }, "D"), "G") },
		{ t = 2.55, f = "doux", bas = -0.9, os = main(main({ bassin = { -34, 0, 0 }, colonne = { -14, 0, 0 }, buste = { -10, 0, 0 }, cou = { 26, 0, 0 }, epauleG = { 60, 0, -14 }, epauleD = { 50, 0, 14 }, coudeG = { 14, 0, 0 }, coudeD = { 30, 0, 0 }, hancheG = { 24, 0, -4 }, hancheD = { 124, 0, 6 }, genouG = { -78, 0, 0 }, genouD = { -96, 0, 0 }, chevilleG = { -30, 0, 0 }, chevilleD = { 6, 0, 0 } }, "D"), "G") },
		{ t = 3.1, f = "doux", bas = 0, os = {} },
	},
}
-- Très grand saut (déviants, quatre pattes) : jambes repliées en l'air, bras en avant. Dure tant qu'il vole.
L.voler = {
	duree = 1, tenu = true, libre = true, impacts = {}, main = "buste",
	cles = { { t = 0.3, f = "freine", bas = 0, os = main(main({ bassin = { -24, 0, 0 }, colonne = { -8, 0, 0 }, buste = { -4, 0, 0 }, cou = { 22, 0, 0 }, tete = { 6, 0, 0 }, epauleG = { 104, 0, -26 }, epauleD = { 104, 0, 26 }, coudeG = { 30, 0, 0 }, coudeD = { 30, 0, 0 }, hancheG = { 62, 0, -6 }, genouG = { -86, 0, 0 }, hancheD = { 30, 0, 6 }, genouD = { -64, 0, 0 }, chevilleG = { -20, 0, 0 }, chevilleD = { -30, 0, 0 } }, "D"), "G") } },
}
-- Trois façons de tomber, selon le côté d'où vient le coup : « mort » en avant, et celles-ci en arrière et sur le flanc.
L.mort_arriere = {
	duree = 2.2, libre = true, tenu = true, impacts = { 1.5 }, main = "buste",
	cles = {
		{ t = 0.28, f = "freine", bas = 0.03, os = { bassin = { 8, 0, 0 }, colonne = { 6, 0, 0 }, buste = { 10, 6, 0 }, cou = { -12, 0, 0 }, tete = { -10, 0, 0 }, epauleG = { 62, 0, -30 }, epauleD = { 44, 0, 40 }, coudeG = { 24, 0, 0 }, coudeD = { 40, 0, 0 }, hancheG = { 26, 0, 0 }, genouG = { -34, 0, 0 }, hancheD = { -10, 0, 0 }, genouD = { -14, 0, 0 } } },
		{ t = 0.85, f = "doux", bas = -0.45, os = { bassin = { 26, 0, 0 }, colonne = { -6, 0, 0 }, buste = { -10, 0, 0 }, cou = { -16, 0, 0 }, tete = { -8, 0, 0 }, epauleG = { 84, 0, -34 }, epauleD = { 78, 0, 34 }, coudeG = { 20, 0, 0 }, coudeD = { 30, 0, 0 }, hancheG = { 54, 0, -4 }, hancheD = { 40, 0, 6 }, genouG = { -86, 0, 0 }, genouD = { -78, 0, 0 }, chevilleG = { 20, 0, 0 }, chevilleD = { 20, 0, 0 } } },
		{ t = 1.55, f = "accelere", bas = -2, os = { bassin = { 86, 0, 0 }, colonne = { 2, 0, 0 }, buste = { 2, 0, 0 }, cou = { -4, 14, 0 }, tete = { 4, 24, 0 }, epauleG = { 10, 0, -78 }, epauleD = { 24, 0, 62 }, coudeG = { 30, 0, 0 }, coudeD = { 46, 0, 0 }, hancheG = { 34, 0, -8 }, genouG = { -62, 0, 0 }, hancheD = { 4, 0, 10 }, genouD = { -10, 0, 0 }, chevilleG = { 24, 0, 0 }, chevilleD = { -24, 0, 0 } } },
		{ t = 1.75, f = "freine", bas = -1.96, os = { bassin = { 84, 0, 0 }, colonne = { -3, 0, 0 }, buste = { -4, 0, 0 }, cou = { 2, 20, 0 }, tete = { 6, 30, 0 }, epauleG = { 14, 0, -80 }, epauleD = { 28, 0, 64 }, coudeG = { 34, 0, 0 }, coudeD = { 50, 0, 0 }, hancheG = { 30, 0, -10 }, genouG = { -56, 0, 0 }, hancheD = { 6, 0, 12 }, genouD = { -12, 0, 0 }, chevilleG = { 24, 0, 0 }, chevilleD = { -24, 0, 0 } } },
	},
}
L.mort_cote = {
	duree = 2.2, libre = true, tenu = true, impacts = { 1.6 }, main = "buste",
	cles = {
		{ t = 0.3, f = "freine", bas = 0.02, os = { bassin = { 0, 0, 8 }, colonne = { 0, 0, 8 }, buste = { 0, 6, 12 }, cou = { 0, 0, -18 }, tete = { 0, 0, -14 }, epauleD = { 10, 0, 50 }, epauleG = { -10, 0, -20 }, coudeD = { 36, 0, 0 }, coudeG = { 30, 0, 0 }, hancheD = { 14, 0, 14 }, genouD = { -26, 0, 0 } } },
		{ t = 0.9, f = "doux", bas = -0.7, os = { bassin = { -8, 0, 22 }, colonne = { -6, 0, 6 }, buste = { -8, 0, 10 }, cou = { 0, 0, 14 }, tete = { -6, 0, 10 }, epauleG = { 20, 0, -46 }, coudeG = { 20, 0, 0 }, epauleD = { 24, 0, 40 }, coudeD = { 40, 0, 0 }, hancheG = { 30, 0, 0 }, genouG = { -92, 0, 0 }, hancheD = { 86, 0, 14 }, genouD = { -84, 0, 0 }, chevilleG = { -10, 0, 0 }, chevilleD = { 6, 0, 0 } } },
		{ t = 1.65, f = "accelere", bas = -1.62, os = { bassin = { -12, 0, 84 }, colonne = { -6, 0, 3 }, buste = { -8, 0, 4 }, cou = { 0, 0, 6 }, tete = { -8, 10, 6 }, epauleG = { 100, 0, -8 }, coudeG = { 20, 0, 0 }, epauleD = { 56, 0, 34 }, coudeD = { 30, 0, 0 }, hancheG = { 20, 0, 14 }, genouG = { -36, 0, 0 }, hancheD = { 44, 0, 20 }, genouD = { -58, 0, 0 }, chevilleG = { -24, 0, 0 }, chevilleD = { -20, 0, 0 } } },
	},
}

GestesCris.ajouter(L, { poing = poing, main = main })

-- Version gauche de chaque geste, en miroir : direct_g, crochet_g...
local function inverse(os: { [string]: { number } }): { [string]: { number } }
	local r = {}
	for nom, a in os do
		local fin = string.sub(nom, -1)
		local base = string.sub(nom, 1, -2)
		local n = if fin == "G" and RETARD[base] then base .. "D" elseif fin == "D" and RETARD[base] then base .. "G" else nom
		r[n] = { a[1], -a[2], -a[3] }
	end
	return r
end
local function autre(nom: string?): string?
	if not nom then
		return nil
	end
	local fin = string.sub(nom, -1)
	return if fin == "D" then string.sub(nom, 1, -2) .. "G" else nom
end
local GAUCHES = { "direct", "crochet", "uppercut", "balayage", "raser", "attraper", "coup_pied", "ecraser", "coude", "genou", "pied_retourne", "balayage_jambe", "tenir", "broyer", "garde_nuque", "pencher", "touche", "mort_cote" }
for _, nom in Formes(L, { coup = coup, poing = poing, main = main }) do
	table.insert(GAUCHES, nom)
end
for _, nom in GAUCHES do
	local g = L[nom]
	local cles = {}
	for i, c in g.cles do
		cles[i] = { t = c.t, f = c.f, os = inverse(c.os), bas = c.bas }
	end
	L[nom .. "_g"] = { duree = g.duree, cles = cles, impacts = g.impacts, main = autre(g.main), jambe = autre(g.jambe), libre = g.libre, tenu = g.tenu, fenetre = g.fenetre, boucle = g.boucle }
end

-- Prépare les rotations une fois pour toutes.
local PRET: { [string]: { { t: number, f: string, os: { [string]: CFrame }, bas: number } } } = {}
local ZERO = CFrame.new()
local function preparer(nom: string)
	local g = L[nom]
	local p = {}
	for i, c in g.cles do
		local os = {}
		for n, a in c.os do
			os[n] = CFrame.Angles(math.rad(a[1]), math.rad(a[2]), math.rad(a[3]))
		end
		p[i] = { t = c.t, f = c.f, os = os, bas = c.bas or 0 }
	end
	PRET[nom] = p
end
for nom in L do
	preparer(nom)
end
Gestes.Liste = L
-- Recale un geste de cri sur la durée exacte de son son, une fois le fichier chargé.
function Gestes.reglerCri(nom: string, duree: number)
	local neuf = GestesCris.fabriquer(nom, duree, { poing = poing, main = main })
	if math.abs(neuf.duree - L[nom].duree) > 0.01 then
		L[nom] = neuf
		preparer(nom)
	end
end

-- Un numéro par geste, pour l'envoyer sur le réseau en un seul octet.
local NOMS: { string } = {}
for nom in L do
	table.insert(NOMS, nom)
end
table.sort(NOMS)
local NUMEROS: { [string]: number } = {}
for i, nom in NOMS do
	NUMEROS[nom] = i
end
Gestes.Noms = NOMS
Gestes.Numeros = NUMEROS

local function courbe(f: string, u: number): number
	if u <= 0 then
		return 0
	elseif u >= 1 then
		return 1
	elseif f == "accelere" then
		return u * u * (2.2 - 1.2 * u)
	elseif f == "freine" then
		local v = 1 - u
		return 1 - v * v * v
	end
	return u * u * (3 - 2 * u)
end

local PREFIXE: { [string]: number } = {}
for base, r in RETARD :: { [string]: number } do
	PREFIXE[base] = r
	PREFIXE[base .. "G"] = r
	PREFIXE[base .. "D"] = r
end

-- Un geste qui boucle reprend son cycle au lieu de se figer.
local function tourner(nom: string, t: number): number
	local b = L[nom].boucle
	return if b and t > b[2] then b[1] + (t - b[1]) % (b[2] - b[1]) else t
end

-- Rotation d'un os à l'instant t du geste. `t` est en secondes au rythme 1.
function Gestes.rotation(nom: string, os: string, t: number): CFrame
	local p = PRET[nom]
	if not p then
		return ZERO
	end
	local u = tourner(nom, t - (PREFIXE[os] or 0))
	local avantT, avant = 0, ZERO
	for _, c in p do
		local r = c.os[os] or ZERO
		if u < c.t then
			return avant:Lerp(r, courbe(c.f, (u - avantT) / math.max(1e-3, c.t - avantT)))
		end
		avantT, avant = c.t, r
	end
	return avant
end

function Gestes.bas(nom: string, t: number): number
	local p = PRET[nom]
	if not p then
		return 0
	end
	t = tourner(nom, t)
	local avantT, avant = 0, 0
	for _, c in p do
		if t < c.t then
			return avant + (c.bas - avant) * courbe(c.f, (t - avantT) / math.max(1e-3, c.t - avantT))
		end
		avantT, avant = c.t, c.bas
	end
	return avant
end

-- Le visage pendant un geste : bouche ouverte, yeux fermés, sourcils froncés (0 à 1). Chaque ligne : temps, bouche, yeux, sourcils.
local VISAGES: { [string]: { { number } } } = {
	-- Bouche à zéro : pendant un cri, elle suit le son (Commun/Animateur).
	crier_ciel = { { 0, 0, 0, 0.4 }, { 0.35, 0, 0.6, 1 }, { 0.7, 0, 0.25, 1 }, { 60, 0, 0.25, 1 } },
	crier_devant = { { 0, 0, 0, 0.4 }, { 0.35, 0, 0.5, 1 }, { 0.7, 0, 0.1, 1 }, { 60, 0, 0.1, 1 } },
	dresser = { { 0, 0, 0, 0.4 }, { 1.2, 0, 0, 0.7 }, { 2.7, 0, 0, 0.4 } },
	defier = { { 0, 0, 0.4, 0.8 }, { 0.85, 0, 0, 1 }, { 2.2, 0, 0, 0.6 } },
	morsure = { { 0, 0, 0, 0 }, { 0.45, 1, 0, 1 }, { 0.72, 0.95, 0, 1 }, { 0.8, 0, 0.3, 1 }, { 1.3, 0.1, 0, 0.3 } },
	repere = { { 0, 0, 0, 0 }, { 0.3, 0.1, 0, 0 }, { 0.6, 0.45, 0, 0.4 }, { 1.5, 0.2, 0, 0.3 } },
	aveugle = { { 0, 0.3, 0.6, 1 }, { 0.25, 0.7, 1, 1 }, { 1.5, 0.4, 1, 1 } },
	genoux = { { 0, 0.5, 0.5, 1 }, { 0.5, 0.6, 0.5, 1 }, { 1.5, 0.25, 0, 1 } },
	mort = { { 0, 0.6, 0, 1 }, { 0.5, 0.8, 0.3, 0.6 }, { 1.4, 0.4, 0.8, 0 }, { 2, 0.25, 1, 0 } },
	explosion = { { 0, 0, 0, 0.5 }, { 2.6, 0, 0.8, 1 }, { 3.02, 1, 0.3, 1 }, { 3.6, 0.7, 0, 1 }, { 4, 0, 0, 0 } },
	jet = { { 0, 0, 0, 1 }, { 0.4, 1, 0.3, 1 } },
	tenir = { { 0, 0.1, 0, 0.3 }, { 0.8, 0.4, 0, 0 } },
	mort_arriere = { { 0, 0.6, 0, 1 }, { 0.5, 0.8, 0.3, 0.6 }, { 1.4, 0.4, 0.8, 0 }, { 2, 0.25, 1, 0 } },
	mort_toit = { { 0, 0.6, 0, 1 }, { 0.5, 0.8, 0.3, 0.6 }, { 1.4, 0.4, 0.8, 0 }, { 2, 0.25, 1, 0 } },
	mort_cote = { { 0, 0.6, 0, 1 }, { 0.5, 0.8, 0.3, 0.6 }, { 1.4, 0.4, 0.8, 0 }, { 2, 0.25, 1, 0 } },
	fixer = { { 0, 0, 0, 0 }, { 0.2, 0.3, 0, 0.3 }, { 0.8, 0.12, 0, 0.3 } },
	pencher = { { 0, 0.04, 0, 0 } },
	touche = { { 0, 0.2, 0.6, 1 }, { 0.3, 0.3, 0.2, 0.6 }, { 0.6, 0, 0, 0 } },
	voler = { { 0, 0.2, 0, 0.6 }, { 0.3, 0.8, 0, 1 } },
	plonger = { { 0, 0, 0, 0.4 }, { 0.6, 0.9, 0, 1 }, { 1.05, 0.9, 0.2, 1 }, { 1.3, 0.2, 0.7, 0.8 }, { 2.4, 0.1, 0, 0.3 } },
	eveil = { { 0, 0, 1, 0.2 }, { 2.6, 0, 1, 0.3 }, { 2.95, 0, 0, 0.7 }, { 4, 0, 0, 0.5 } },
	accroupi = { { 0, 0, 1, 0.2 } },
	enrage = { { 0, 0, 0, 1 }, { 0.55, 0, 0.6, 1 }, { 0.85, 0, 0.1, 1 }, { 1.9, 0, 0, 1 } },
	epuise = { { 0, 0.3, 0.4, 0.3 }, { 0.5, 0.55, 0.6, 0.4 } },
	saisi = { { 0, 0.4, 0.2, 1 }, { 0.3, 0.7, 0.5, 1 } },
	projete = { { 0, 0.6, 0.3, 1 } },
	garde = { { 0, 0, 0, 1 } },
	mains_durcies = { { 0, 0, 0, 0.3 }, { 0.5, 0, 0, 0.8 }, { 1.6, 0, 0.3, 1 }, { 2.2, 0, 0, 0.5 } }, -- bouche fermée du début à la fin
	forger = { { 0, 0, 0, 0.3 }, { 2.3, 0, 0, 0.7 }, { 4.1, 0, 0.2, 0.8 }, { 4.7, 0, 0, 0.3 } },
	durcir = { { 0, 0, 0.6, 1 }, { 0.6, 0, 0.2, 1 }, { 1.2, 0, 0, 0.4 } },
}
Gestes.Visages = VISAGES
function Gestes.visage(nom: string, t: number): (number, number, number)
	local v = VISAGES[nom] or VISAGES[string.sub(nom, 1, -3)]
	if v then
		local a = v[1]
		for _, b in v do
			if t < b[1] then
				local u = (t - a[1]) / math.max(1e-3, b[1] - a[1])
				return a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u, a[4] + (b[4] - a[4]) * u
			end
			a = b
		end
		return a[2], a[3], a[4]
	end
	-- Un coup ordinaire : dents serrées pendant l'élan, bouche ouverte à la frappe, puis le visage se calme.
	local i = L[nom] and L[nom].impacts[1]
	if not i then
		return 0, 0, 0
	end
	local e = math.max(0, 1 - math.abs(t - i - 0.05) / 0.28)
	return 0.55 * e, 0.3 * e, math.clamp(t / 0.2, 0, 1) * math.clamp((L[nom].duree - t) / 0.4, 0, 1)
end

-- Le geste est-il fini ? Les gestes « tenus » durent jusqu'à ce qu'on les remplace.
function Gestes.fini(nom: string, t: number): boolean
	local g = L[nom]
	return g == nil or (not g.tenu and t >= g.duree)
end

return Gestes
