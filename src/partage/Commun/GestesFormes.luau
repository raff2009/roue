--!strict
-- Gestes propres aux titans jouables (et à la transformation), ajoutés à la bibliothèque de Commun/Gestes.
-- Mêmes règles : angles en degrés {x, y, z} ; x + : le membre va vers l'avant (dos : se cambre) ; y + : tourne à gauche ; z : écarte.
-- `boucle = { a, b }` : une fois arrivé à b, le geste reprend à a (à garder identiques) tant qu'il est tenu.
type Os = { [string]: { number } }
type Outils = { coup: any, poing: (any, string) -> any, main: (any, string) -> any }

local function fusion(a: Os, b: Os): Os
	local r = table.clone(a)
	for n, v in b do
		r[n] = v
	end
	return r
end

local Capacites = require(script.Parent.Parent.Config.CapacitesConfig)

return function(L: { [string]: any }, o: Outils): { string }
	local coup, poing, main = o.coup, o.poing, o.main
	local function poings(x: Os): Os
		return poing(poing(x, "D"), "G")
	end
	local function mains(x: Os): Os
		return main(main(x, "D"), "G")
	end

	-------------------------------------------------------------- Transformation
	-- Un genou et un poing au sol, tête baissée ; puis il se relève lentement et ouvre les yeux. Le cri (ou le premier pas) vient après : Commun/GestesCris.
	local ACCROUPI: Os = main(poing({
		bassin = { -34, 0, 0 }, colonne = { -16, 4, 0 }, buste = { -16, 8, 0 }, cou = { -16, 0, 0 }, tete = { -20, 0, 0 },
		epauleD = { 74, 0, 8 }, coudeD = { 4, 0, 0 }, epauleG = { 52, 0, -10 }, coudeG = { 62, 0, 0 },
		hancheG = { 124, 0, -8 }, genouG = { -88, 0, 0 }, chevilleG = { -2, 0, 0 }, hancheD = { 34, 0, 6 }, genouD = { -100, 0, 0 }, chevilleD = { -28, 0, 0 }, orteilD = { 44, 0, 0 },
	}, "D"), "G")
	L.accroupi = {
		duree = 1, tenu = true, libre = true, impacts = {}, main = "poignetD", boucle = { 0.4, 3 },
		cles = {
			{ t = 0.01, f = "doux", bas = -0.93, os = ACCROUPI },
			{ t = 0.4, f = "doux", bas = -0.93, os = ACCROUPI },
			{ t = 1.7, f = "doux", bas = -0.92, os = fusion(ACCROUPI, { colonne = { -14, 4, 0 }, buste = { -12, 8, 0 }, tete = { -22, 0, 0 } }) },
			{ t = 3, f = "doux", bas = -0.93, os = ACCROUPI },
		},
	}
	-- Se détransformer : ses jambes cèdent, il pose un genou et un poing au sol, baisse la tête et offre sa nuque ; il reste ainsi jusqu'à la sortie.
	L.sortir = {
		duree = 1, tenu = true, libre = true, impacts = {}, main = "poignetD", boucle = { 0.85, 3.2 },
		cles = {
			{ t = 0.3, f = "doux", bas = 0.1, os = mains({
				bassin = { -10, 0, 0 }, colonne = { -10, 2, 0 }, buste = { -10, 4, 0 }, cou = { -14, 0, 0 }, tete = { -14, 0, 0 }, epauleD = { 34, 0, 14 }, coudeD = { 26, 0, 0 }, epauleG = { 24, 0, -16 }, coudeG = { 34, 0, 0 },
				hancheG = { 46, 0, -7 }, genouG = { -60, 0, 0 }, chevilleG = { 16, 0, 0 }, hancheD = { 26, 0, 7 }, genouD = { -52, 0, 0 }, chevilleD = { 20, 0, 0 },
			}) },
			{ t = 0.62, f = "accelere", bas = -0.93, os = ACCROUPI },
			{ t = 0.85, f = "freine", bas = -0.95, os = fusion(ACCROUPI, { colonne = { -20, 4, 0 }, buste = { -20, 8, 0 }, tete = { -26, 0, 0 } }) },
			{ t = 2, f = "doux", bas = -0.93, os = fusion(ACCROUPI, { colonne = { -17, 4, 0 }, buste = { -16, 8, 0 }, tete = { -30, 0, 0 } }) },
			{ t = 3.2, f = "doux", bas = -0.95, os = fusion(ACCROUPI, { colonne = { -20, 4, 0 }, buste = { -20, 8, 0 }, tete = { -26, 0, 0 } }) },
		},
	}
	L.eveil = {
		debout = true, duree = 4, libre = true, impacts = {}, main = "tete",
		cles = {
			{ t = 0.01, f = "doux", bas = -0.93, os = ACCROUPI },
			{ t = 1.2, f = "doux", bas = -0.92, os = fusion(ACCROUPI, { colonne = { -13, 4, 0 }, buste = { -11, 8, 0 } }) },
			{ t = 2.15, f = "doux", bas = -0.93, os = ACCROUPI },
			-- Le poing quitte le sol, la jambe avant pousse, le dos se déroule vertèbre après vertèbre, la tête vient en dernier.
			{ t = 2.65, f = "doux", bas = -0.6, os = poings({
				bassin = { -30, 0, 0 }, colonne = { -20, 2, 0 }, buste = { -20, 6, 0 }, cou = { -10, 0, 0 }, tete = { -18, 0, 0 }, epauleD = { 48, 0, 12 }, coudeD = { 18, 0, 0 }, epauleG = { 40, 0, -14 }, coudeG = { 40, 0, 0 },
				hancheG = { 104, 0, -6 }, genouG = { -88, 0, 0 }, chevilleG = { 14, 0, 0 }, hancheD = { 38, 0, 8 }, genouD = { -78, 0, 0 }, chevilleD = { 8, 0, 0 }, orteilD = { 30, 0, 0 },
			}) },
			{ t = 3.2, f = "doux", bas = 0.02, os = poings({
				bassin = { -8, 0, 0 }, colonne = { -10, 0, 0 }, buste = { -14, 0, 0 }, cou = { -10, 0, 0 }, tete = { -6, 0, 0 }, epauleD = { 26, 0, 16 }, coudeD = { 40, 0, 0 }, epauleG = { 26, 0, -16 }, coudeG = { 40, 0, 0 },
				hancheG = { 26, 0, -7 }, genouG = { -30, 0, 0 }, chevilleG = { 12, 0, 0 }, hancheD = { -2, 0, 7 }, genouD = { -24, 0, 0 }, chevilleD = { 18, 0, 0 },
			}) },
			{ t = 4, f = "doux", bas = 0, os = {} },
		},
	}

	-------------------------------------------------------------- Gardes
	L.garde = {
		duree = 1, tenu = true, impacts = {}, main = "poignetG", boucle = { 0.2, 1.8 },
		cles = {
			{ t = 0.2, f = "freine", bas = 0.045, os = poings({ bassin = { -6, -10, 0 }, colonne = { -8, -4, 0 }, buste = { -12, -8, 0 }, cou = { -4, 10, 0 }, tete = { -6, 8, 0 }, epauleD = { 82, 0, -12 }, coudeD = { 124, 0, 0 }, epauleG = { 88, 0, 14 }, coudeG = { 118, 0, 0 } }) },
			{ t = 1, f = "doux", bas = 0.052, os = poings({ bassin = { -6, -10, 0 }, colonne = { -9, -4, 0 }, buste = { -13, -8, 0 }, cou = { -4, 10, 0 }, tete = { -6, 8, 0 }, epauleD = { 80, 0, -11 }, coudeD = { 124, 0, 0 }, epauleG = { 86, 0, 13 }, coudeG = { 118, 0, 0 } }) },
			{ t = 1.8, f = "doux", bas = 0.045, os = poings({ bassin = { -6, -10, 0 }, colonne = { -8, -4, 0 }, buste = { -12, -8, 0 }, cou = { -4, 10, 0 }, tete = { -6, 8, 0 }, epauleD = { 82, 0, -12 }, coudeD = { 124, 0, 0 }, epauleG = { 88, 0, 14 }, coudeG = { 118, 0, 0 } }) },
		},
	}
	-- Avant-bras croisés, plaques en avant.
	L.garde_armure = {
		duree = 1, tenu = true, impacts = {}, main = "poignetD",
		cles = { { t = 0.26, f = "freine", bas = 0.06, os = poings({ bassin = { -8, 0, 0 }, colonne = { -10, 0, 0 }, buste = { -14, 0, 0 }, cou = { -8, 0, 0 }, tete = { -8, 0, 0 }, epauleD = { 84, 18, -30 }, coudeD = { 104, 0, 0 }, epauleG = { 80, -18, 32 }, coudeG = { 108, 0, 0 } }) } },
	}
	-- Une vraie posture de combat : de profil, poings hauts, un jeu de jambes léger.
	local LEGERE: Os = poings({ bassin = { -2, -34, 0 }, colonne = { -4, 6, 0 }, buste = { -8, 8, 0 }, cou = { 0, 12, 0 }, tete = { 0, 12, 0 }, epauleD = { 40, 0, 2 }, coudeD = { 128, 0, 0 }, epauleG = { 70, 0, 2 }, coudeG = { 84, 0, 0 } })
	L.garde_legere = {
		duree = 1, tenu = true, impacts = {}, main = "poignetG", boucle = { 0.2, 1.1 },
		cles = {
			{ t = 0.2, f = "freine", bas = 0.05, os = LEGERE },
			{ t = 0.42, f = "doux", bas = 0.022, os = fusion(LEGERE, { bassin = { -2, -31, 2 }, epauleG = { 74, 0, 2 }, coudeG = { 78, 0, 0 } }) },
			{ t = 0.65, f = "doux", bas = 0.052, os = fusion(LEGERE, { bassin = { -3, -35, 0 }, epauleD = { 44, 0, 2 } }) },
			{ t = 0.87, f = "doux", bas = 0.022, os = fusion(LEGERE, { bassin = { -2, -37, -2 }, epauleG = { 66, 0, 2 }, coudeG = { 90, 0, 0 } }) },
			{ t = 1.1, f = "doux", bas = 0.05, os = LEGERE },
		},
	}
	-- Elle s'efface d'un pas de côté, le buste passe sous le coup.
	L.esquive = {
		duree = 0.5, impacts = {}, main = "buste",
		cles = {
			{ t = 0.14, f = "freine", bas = 0.13, os = poings({ bassin = { -14, -34, -10 }, colonne = { -14, -8, -12 }, buste = { -14, -10, -16 }, cou = { 14, 20, 10 }, tete = { 10, 20, 8 }, epauleD = { 46, 0, 4 }, coudeD = { 126, 0, 0 }, epauleG = { 70, 0, 6 }, coudeG = { 104, 0, 0 } }) },
			{ t = 0.5, f = "doux", bas = 0, os = {} },
		},
	}

	-------------------------------------------------------------- Encaisser : projeté, à terre, debout
	L.projete = {
		duree = 1, tenu = true, libre = true, impacts = {}, main = "buste", boucle = { 0.2, 0.9 },
		cles = {
			{ t = 0.2, f = "freine", bas = -0.3, os = mains({ bassin = { 42, 0, 6 }, colonne = { -10, 0, 0 }, buste = { -14, 8, 0 }, cou = { -20, 0, 0 }, tete = { -12, 0, 0 }, epauleD = { 80, 0, 50 }, coudeD = { 30, 0, 0 }, epauleG = { 100, 0, -34 }, coudeG = { 44, 0, 0 }, hancheD = { 74, 0, 10 }, genouD = { -48, 0, 0 }, hancheG = { 48, 0, -12 }, genouG = { -70, 0, 0 } }) },
			{ t = 0.55, f = "doux", bas = -0.3, os = mains({ bassin = { 52, 0, -6 }, colonne = { -12, 0, 0 }, buste = { -10, -8, 0 }, cou = { -20, 0, 0 }, tete = { -12, 0, 0 }, epauleD = { 104, 0, 34 }, coudeD = { 46, 0, 0 }, epauleG = { 78, 0, -52 }, coudeG = { 28, 0, 0 }, hancheD = { 46, 0, 14 }, genouD = { -74, 0, 0 }, hancheG = { 76, 0, -8 }, genouG = { -44, 0, 0 } }) },
			{ t = 0.9, f = "doux", bas = -0.3, os = mains({ bassin = { 42, 0, 6 }, colonne = { -10, 0, 0 }, buste = { -14, 8, 0 }, cou = { -20, 0, 0 }, tete = { -12, 0, 0 }, epauleD = { 80, 0, 50 }, coudeD = { 30, 0, 0 }, epauleG = { 100, 0, -34 }, coudeG = { 44, 0, 0 }, hancheD = { 74, 0, 10 }, genouD = { -48, 0, 0 }, hancheG = { 48, 0, -12 }, genouG = { -70, 0, 0 } }) },
		},
	}
	local DOS: Os = mains({ bassin = { 86, 0, 0 }, colonne = { -4, 0, 0 }, buste = { -4, 0, 0 }, cou = { -10, 12, 0 }, tete = { -4, 16, 0 }, epauleD = { 24, 0, 62 }, coudeD = { 46, 0, 0 }, epauleG = { 10, 0, -70 }, coudeG = { 34, 0, 0 }, hancheD = { 44, 0, 12 }, genouD = { -72, 0, 0 }, hancheG = { 10, 0, -10 }, genouG = { -22, 0, 0 } })
	L.au_sol = { duree = 1, tenu = true, libre = true, impacts = {}, main = "buste", cles = { { t = 0.18, f = "accelere", bas = -2, os = DOS }, { t = 0.5, f = "freine", bas = -1.97, os = fusion(DOS, { hancheD = { 38, 0, 12 }, genouD = { -64, 0, 0 }, tete = { 4, 20, 0 } }) } } }
	L.releve = {
		duree = 1.5, libre = true, impacts = {}, main = "buste",
		cles = {
			{ t = 0.01, f = "doux", bas = -2, os = DOS },
			{ t = 0.45, f = "doux", bas = -1.5, os = mains({ bassin = { 40, 0, 10 }, colonne = { -26, 0, 0 }, buste = { -26, 0, 0 }, cou = { -12, 0, 0 }, epauleD = { -44, 0, 30 }, coudeD = { 14, 0, 0 }, epauleG = { 60, 0, -14 }, coudeG = { 30, 0, 0 }, hancheD = { 96, 0, 8 }, genouD = { -110, 0, 0 }, hancheG = { 76, 0, -10 }, genouG = { -70, 0, 0 } }) },
			{ t = 0.95, f = "doux", bas = -0.7, os = poings({ bassin = { -36, 0, 0 }, colonne = { -16, 0, 0 }, buste = { -14, 0, 0 }, cou = { 14, 0, 0 }, tete = { 8, 0, 0 }, epauleD = { 58, 0, 8 }, coudeD = { 20, 0, 0 }, epauleG = { 64, 0, -8 }, coudeG = { 50, 0, 0 }, hancheG = { 116, 0, -8 }, genouG = { -92, 0, 0 }, chevilleG = { 12, 0, 0 }, hancheD = { 36, 0, 6 }, genouD = { -88, 0, 0 }, chevilleD = { 8, 0, 0 } }) },
			{ t = 1.5, f = "doux", bas = 0, os = {} },
		},
	}
	-- Pris à la gorge : il tire sur les mains qui le tiennent et bat des jambes.
	local GORGE: Os = poings({ bassin = { 6, 0, 0 }, colonne = { 6, 0, 0 }, buste = { 8, 0, 0 }, cou = { 14, 0, 0 }, tete = { 12, 0, 0 }, epauleD = { 74, 26, -20 }, coudeD = { 122, 0, 0 }, epauleG = { 74, -26, 20 }, coudeG = { 122, 0, 0 }, hancheD = { 40, 0, 8 }, genouD = { -60, 0, 0 }, hancheG = { -6, 0, -8 }, genouG = { -30, 0, 0 } })
	L.saisi = {
		duree = 1, tenu = true, libre = true, impacts = {}, main = "buste", boucle = { 0.2, 0.9 },
		cles = {
			{ t = 0.2, f = "freine", os = GORGE },
			{ t = 0.38, f = "doux", os = fusion(GORGE, { bassin = { 4, 10, 6 }, buste = { 6, -10, 0 }, hancheD = { 4, 0, 8 }, genouD = { -50, 0, 0 }, hancheG = { 52, 0, -10 }, genouG = { -76, 0, 0 } }) },
			{ t = 0.55, f = "doux", os = fusion(GORGE, { bassin = { 10, 0, -4 }, tete = { 4, 10, 0 }, hancheD = { 58, 0, 12 }, genouD = { -84, 0, 0 }, hancheG = { 0, 0, -8 }, genouG = { -24, 0, 0 } }) },
			{ t = 0.72, f = "doux", os = fusion(GORGE, { bassin = { 4, -10, 4 }, buste = { 8, 10, 0 }, hancheD = { 10, 0, 8 }, genouD = { -34, 0, 0 }, hancheG = { 44, 0, -14 }, genouG = { -62, 0, 0 } }) },
			{ t = 0.9, f = "doux", os = GORGE },
		},
	}

	-------------------------------------------------------------- Assaillant
	L.enrage = {
		duree = 1.9, impacts = { 0.85 }, main = "tete",
		cles = {
			{ t = 0.6, f = "doux", bas = 0.13, os = poings({ bassin = { -16, 0, 0 }, colonne = { -20, 0, 0 }, buste = { -24, 0, 0 }, cou = { -12, 0, 0 }, tete = { -12, 0, 0 }, epauleD = { 44, 0, 20 }, coudeD = { 116, 0, 0 }, epauleG = { 44, 0, -20 }, coudeG = { 116, 0, 0 } }) },
			{ t = 0.85, f = "accelere", bas = 0.06, os = mains({ bassin = { -4, 0, 0 }, colonne = { 12, 0, 0 }, buste = { 20, 0, 0 }, cou = { -12, 0, 0 }, tete = { -10, 0, 0 }, epauleD = { -34, 0, 50 }, coudeD = { 70, 0, 0 }, epauleG = { -34, 0, -50 }, coudeG = { 70, 0, 0 } }) },
			{ t = 1.45, f = "freine", bas = 0.07, os = mains({ bassin = { -6, 0, 0 }, colonne = { 12, 0, 0 }, buste = { 22, 0, 0 }, cou = { -11, 0, 0 }, tete = { -8, 0, 0 }, epauleD = { -38, 0, 54 }, coudeD = { 76, 0, 0 }, epauleG = { -38, 0, -54 }, coudeG = { 76, 0, 0 } }) },
			{ t = 1.9, f = "doux", bas = 0, os = {} },
		},
	}
	-- Griffe sauvage : le bras part de derrière l'épaule et déchire vers le bas, tout le corps avec.
	L.sauvage = coup(
		main({ bassin = { 4, -34, 0 }, colonne = { 8, -20, 0 }, buste = { 10, -34, -8 }, cou = { 0, 24, 0 }, tete = { 0, 24, 0 }, epauleD = { 150, 0, 50 }, coudeD = { 70, 0, 0 }, epauleG = { 50, 0, -20 }, coudeG = { 60, 0, 0 } }, "D"),
		main({ bassin = { -16, 26, 0 }, colonne = { -20, 16, 0 }, buste = { -24, 30, 6 }, cou = { 14, -20, 0 }, tete = { 10, -18, 0 }, epauleD = { 78, 46, 8 }, coudeD = { 20, 0, 0 }, epauleG = { -36, 0, -36 }, coudeG = { 40, 0, 0 } }, "D"),
		main({ bassin = { -20, 40, 0 }, colonne = { -24, 24, 0 }, buste = { -28, 42, 8 }, cou = { 18, -30, 0 }, tete = { 12, -26, 0 }, epauleD = { 34, 50, -30 }, coudeD = { 30, 0, 0 }, epauleG = { -46, 0, -40 }, coudeG = { 40, 0, 0 } }, "D"),
		{ elan = 0.26, frappe = 0.13, suite = 0.1, retour = 0.42, basFrappe = 0.08, fenetre = 0.16 }
	)
	-- À bout de souffle : mains sur les genoux, le dos se soulève.
	local SOUFFLE: Os = mains({ bassin = { -34, 0, 0 }, colonne = { -22, 0, 0 }, buste = { -16, 0, 0 }, cou = { 4, 0, 0 }, tete = { -4, 0, 0 }, epauleD = { 76, 0, 6 }, coudeD = { 22, 0, 0 }, epauleG = { 76, 0, -6 }, coudeG = { 22, 0, 0 } })
	L.epuise = {
		duree = 1, tenu = true, impacts = {}, main = "buste", boucle = { 0.5, 1.9 },
		cles = {
			{ t = 0.5, f = "doux", bas = 0.09, os = SOUFFLE },
			{ t = 1.1, f = "doux", bas = 0.075, os = fusion(SOUFFLE, { colonne = { -14, 0, 0 }, buste = { -6, 0, 0 }, cou = { 12, 0, 0 }, epauleD = { 70, 0, 8 }, epauleG = { 70, 0, -8 } }) },
			{ t = 1.9, f = "doux", bas = 0.09, os = SOUFFLE },
		},
	}

	-------------------------------------------------------------- Cuirassé
	L.saisir_titan = coup(
		mains({ bassin = { 2, -8, 0 }, colonne = { 4, 0, 0 }, buste = { 8, 0, 0 }, cou = { -6, 0, 0 }, epauleD = { 36, 0, 66 }, coudeD = { 60, 0, 0 }, epauleG = { 36, 0, -66 }, coudeG = { 60, 0, 0 } }),
		mains({ bassin = { -14, 0, 0 }, colonne = { -10, 0, 0 }, buste = { -12, 0, 0 }, cou = { 14, 0, 0 }, tete = { 6, 0, 0 }, epauleD = { 104, 22, 4 }, coudeD = { 10, 0, 0 }, epauleG = { 104, -22, -4 }, coudeG = { 10, 0, 0 } }),
		poings({ bassin = { -12, 0, 0 }, colonne = { -8, 0, 0 }, buste = { -10, 0, 0 }, cou = { 14, 0, 0 }, tete = { 6, 0, 0 }, epauleD = { 100, 26, 2 }, coudeD = { 22, 0, 0 }, epauleG = { 100, -26, -2 }, coudeG = { 22, 0, 0 } }),
		{ elan = 0.42, frappe = 0.18, retour = 0.6, suite = 0.14, basElan = 0.05, basFrappe = 0.05, fenetre = 0.2 }
	)
	local PORTE: Os = poings({ bassin = { 4, 0, 0 }, colonne = { 6, 0, 0 }, buste = { 8, 0, 0 }, cou = { 6, 0, 0 }, tete = { 4, 0, 0 }, epauleD = { 118, 22, 2 }, coudeD = { 16, 0, 0 }, epauleG = { 118, -22, -2 }, coudeG = { 16, 0, 0 } })
	L.tenir_titan = {
		duree = 1, tenu = true, impacts = {}, main = "poignetD", boucle = { 0.4, 1.4 },
		cles = {
			{ t = 0.4, f = "doux", bas = 0.04, os = PORTE },
			{ t = 0.9, f = "doux", bas = 0.05, os = fusion(PORTE, { bassin = { 4, 5, 0 }, epauleD = { 114, 22, 2 }, epauleG = { 122, -22, -2 } }) },
			{ t = 1.4, f = "doux", bas = 0.04, os = PORTE },
		},
	}
	-- Il pivote, charge le corps sur l'épaule et le lance de tout son poids.
	L.jeter_titan = coup(
		poings({ bassin = { 6, -50, 0 }, colonne = { 10, -20, 0 }, buste = { 14, -26, 0 }, cou = { 0, 36, 0 }, tete = { 0, 34, 0 }, epauleD = { 124, 0, 30 }, coudeD = { 70, 0, 0 }, epauleG = { 128, -44, 10 }, coudeG = { 66, 0, 0 } }),
		mains({ bassin = { -14, 38, 0 }, colonne = { -16, 18, 0 }, buste = { -18, 24, 0 }, cou = { 12, -26, 0 }, tete = { 8, -26, 0 }, epauleD = { 116, 26, 20 }, coudeD = { 6, 0, 0 }, epauleG = { 100, -10, -20 }, coudeG = { 8, 0, 0 } }),
		mains({ bassin = { -20, 52, 0 }, colonne = { -20, 24, 0 }, buste = { -22, 32, 0 }, cou = { 16, -34, 0 }, tete = { 10, -32, 0 }, epauleD = { 70, 30, 14 }, coudeD = { 14, 0, 0 }, epauleG = { 50, -10, -30 }, coudeG = { 20, 0, 0 } }),
		{ elan = 0.55, frappe = 0.2, suite = 0.14, retour = 0.7, basElan = 0.07, basFrappe = 0.05 }
	)
	-- Charge : l'épaule droite ouvre la route, l'avant-bras plaqué contre le torse.
	L.epaule = {
		duree = 1, tenu = true, impacts = {}, main = "epauleD",
		cles = { { t = 0.3, f = "freine", bas = 0.06, os = poings({ bassin = { -20, 22, 0 }, colonne = { -14, 14, 0 }, buste = { -16, 26, 10 }, cou = { 14, -26, -8 }, tete = { 6, -26, -6 }, epauleD = { 54, 44, -8 }, coudeD = { 122, 0, 0 }, epauleG = { -20, 0, -24 }, coudeG = { 86, 0, 0 } }) } },
	}

	-------------------------------------------------------------- Féminin
	L.low_kick = coup(
		poings({ bassin = { 2, -38, 0 }, colonne = { -4, 6, 0 }, buste = { -6, 10, 0 }, cou = { 0, 14, 0 }, tete = { 0, 12, 0 }, hancheD = { -18, 0, 22 }, genouD = { -60, 0, 0 }, epauleD = { 46, 0, 4 }, coudeD = { 120, 0, 0 }, epauleG = { 72, 0, 4 }, coudeG = { 96, 0, 0 } }),
		poings({ bassin = { 6, 40, 8 }, colonne = { 2, -8, -4 }, buste = { 2, -16, -6 }, cou = { 0, -14, 0 }, tete = { 0, -12, 0 }, hancheD = { 40, 30, 34 }, genouD = { -14, 0, 0 }, chevilleD = { -24, 0, 0 }, epauleD = { -18, 0, 34 }, coudeD = { 60, 0, 0 }, epauleG = { 78, 0, 4 }, coudeG = { 106, 0, 0 } }),
		poings({ bassin = { 6, 62, 8 }, colonne = { 2, -12, -4 }, buste = { 2, -22, -6 }, cou = { 0, -22, 0 }, tete = { 0, -20, 0 }, hancheD = { 44, 34, 24 }, genouD = { -26, 0, 0 }, chevilleD = { -24, 0, 0 }, epauleD = { -26, 0, 36 }, coudeD = { 54, 0, 0 }, epauleG = { 76, 0, 4 }, coudeG = { 106, 0, 0 } }),
		{ elan = 0.2, frappe = 0.13, suite = 0.08, retour = 0.32, main = "chevilleD", jambe = "D", basElan = 0.04, basFrappe = 0.03, fenetre = 0.16 }
	)
	-- Circulaire haut : le genou monte d'abord, la hanche s'ouvre, le tibia fouette.
	L.circulaire = {
		duree = 0.98, impacts = { 0.44 }, main = "chevilleD", jambe = "D", fenetre = 0.18,
		cles = {
			{ t = 0.16, f = "doux", bas = 0.03, os = poings({ bassin = { 2, -30, 0 }, buste = { -6, 6, 0 }, cou = { 0, 16, 0 }, tete = { 0, 12, 0 }, hancheD = { -10, 0, 18 }, genouD = { -70, 0, 0 }, epauleD = { 46, 0, 4 }, coudeD = { 120, 0, 0 }, epauleG = { 72, 0, 4 }, coudeG = { 96, 0, 0 } }) },
			{ t = 0.32, f = "doux", bas = 0.01, os = poings({ bassin = { 8, 10, 24 }, colonne = { 0, 0, 10 }, buste = { 0, -6, 10 }, cou = { 0, -6, -12 }, tete = { 0, -4, -10 }, hancheD = { 86, 10, 52 }, genouD = { -112, 0, 0 }, chevilleD = { -26, 0, 0 }, epauleD = { 10, 0, 40 }, coudeD = { 70, 0, 0 }, epauleG = { 70, 0, -10 }, coudeG = { 100, 0, 0 } }) },
			{ t = 0.44, f = "accelere", bas = -0.01, os = poings({ bassin = { 10, 48, 34 }, colonne = { 0, 4, 16 }, buste = { 0, -8, 14 }, cou = { 0, -24, -18 }, tete = { 0, -20, -14 }, hancheD = { 84, 30, 74 }, genouD = { -8, 0, 0 }, chevilleD = { -28, 0, 0 }, epauleD = { -34, 0, 44 }, coudeD = { 40, 0, 0 }, epauleG = { 66, 0, -14 }, coudeG = { 104, 0, 0 } }) },
			{ t = 0.54, f = "freine", bas = 0, os = poings({ bassin = { 8, 72, 28 }, colonne = { 0, 6, 12 }, buste = { 0, -10, 10 }, cou = { 0, -34, -14 }, tete = { 0, -28, -10 }, hancheD = { 78, 34, 56 }, genouD = { -30, 0, 0 }, chevilleD = { -26, 0, 0 }, epauleD = { -40, 0, 42 }, coudeD = { 36, 0, 0 }, epauleG = { 62, 0, -10 }, coudeG = { 100, 0, 0 } }) },
			{ t = 0.98, f = "doux", bas = 0, os = {} },
		},
	}
	-- Le même coup sur un tour complet : le genou monte, puis la jambe reste tendue pendant que tout le corps tourne sur la pointe du pied gauche.
	local function jambe(lacet: number, plus: Os?): Os
		return poings(fusion({
			bassin = { 0, lacet, 20 }, colonne = { 0, 4, 8 }, buste = { 0, -8, 8 }, cou = { 0, -10, -10 }, tete = { 0, -10, -8 }, hancheD = { 78, 20, 44 }, genouD = { -6, 0, 0 }, chevilleD = { -28, 0, 0 },
			epauleD = { -20, 0, 50 }, coudeD = { 50, 0, 0 }, epauleG = { 60, 0, -34 }, coudeG = { 90, 0, 0 }, chevilleG = { -16, 0, 0 },
		}, plus or {}))
	end
	L.circulaire_tour = {
		duree = 1.42, impacts = { 0.62 }, main = "chevilleD", jambe = "D", fenetre = 0.4,
		cles = {
			{ t = 0.24, f = "doux", bas = 0.05, os = poings({ bassin = { 0, -52, 0 }, colonne = { -4, -16, 0 }, buste = { -8, -14, 0 }, cou = { 0, 34, 0 }, tete = { 0, 30, 0 }, hancheD = { -8, 0, 16 }, genouD = { -58, 0, 0 }, epauleD = { 40, 0, 10 }, coudeD = { 100, 0, 0 }, epauleG = { 72, 20, 4 }, coudeG = { 80, 0, 0 } }) },
			{ t = 0.4, f = "doux", bas = 0.01, os = jambe(6, { hancheD = { 88, 10, 50 }, genouD = { -104, 0, 0 } }) },
			{ t = 0.54, f = "accelere", bas = -0.01, os = jambe(80) },
			{ t = 0.66, f = "doux", bas = -0.01, os = jambe(190) },
			{ t = 0.78, f = "doux", bas = 0, os = jambe(300) },
			{ t = 0.94, f = "freine", bas = 0.02, os = jambe(388, { hancheD = { 70, 20, 40 }, genouD = { -70, 0, 0 } }) },
			{ t = 1.42, f = "doux", bas = 0, os = poings({ bassin = { 0, 360, 0 } }) },
		},
	}
	-- Projection par-dessus l'épaule : elle saisit, se retourne sous l'adversaire, puis l'enroule vers le sol.
	L.projection = {
		duree = 1.55, impacts = { 0.92 }, main = "poignetD", fenetre = 0.2,
		cles = {
			{ t = 0.22, f = "freine", bas = 0.02, os = mains({ bassin = { -8, 0, 0 }, buste = { -10, 0, 0 }, cou = { 10, 0, 0 }, epauleD = { 96, 20, 6 }, coudeD = { 14, 0, 0 }, epauleG = { 96, -20, -6 }, coudeG = { 14, 0, 0 } }) },
			{ t = 0.52, f = "doux", bas = 0.14, os = poings({ bassin = { -14, 86, 0 }, colonne = { -14, 20, 0 }, buste = { -14, 24, 0 }, cou = { 4, 10, 0 }, tete = { 0, 10, 0 }, epauleD = { 140, 10, 16 }, coudeD = { 76, 0, 0 }, epauleG = { 120, -30, 10 }, coudeG = { 70, 0, 0 } }) },
			{ t = 0.72, f = "doux", bas = 0.12, os = poings({ bassin = { -22, 150, 0 }, colonne = { -24, 10, 0 }, buste = { -24, 10, 0 }, cou = { 4, 0, 0 }, epauleD = { 164, 0, 12 }, coudeD = { 50, 0, 0 }, epauleG = { 160, 0, -8 }, coudeG = { 50, 0, 0 } }) },
			{ t = 0.94, f = "accelere", bas = 0.13, os = poings({ bassin = { -46, 172, 0 }, colonne = { -34, 0, 0 }, buste = { -34, 0, 0 }, cou = { 22, 0, 0 }, epauleD = { 84, 0, 6 }, coudeD = { 10, 0, 0 }, epauleG = { 84, 0, -6 }, coudeG = { 10, 0, 0 } }) },
			{ t = 1.12, f = "freine", bas = 0.13, os = mains({ bassin = { -48, 176, 0 }, colonne = { -34, 0, 0 }, buste = { -34, 0, 0 }, cou = { 24, 0, 0 }, epauleD = { 74, 0, 10 }, coudeD = { 14, 0, 0 }, epauleG = { 74, 0, -10 }, coudeG = { 14, 0, 0 } }) },
			{ t = 1.36, f = "doux", bas = 0.05, os = mains({ bassin = { -14, 90, 0 }, colonne = { -14, 0, 0 }, buste = { -12, 0, 0 }, cou = { 8, 0, 0 }, epauleD = { 40, 0, 20 }, coudeD = { 40, 0, 0 }, epauleG = { 40, 0, -20 }, coudeG = { 40, 0, 0 } }) },
			{ t = 1.55, f = "doux", bas = 0, os = {} },
		},
	}

	-------------------------------------------------------------- Colossal
	-- Il lève lentement la jambe, tout le poids sur l'autre, puis fauche. Le retour est long.
	L.coup_pied_lourd = {
		duree = 2.6, impacts = { 1.26 }, main = "chevilleD", jambe = "D", fenetre = 0.2,
		cles = {
			{ t = 0.55, f = "doux", bas = 0.03, os = poings({ bassin = { -6, -20, 4 }, colonne = { -6, 6, 0 }, buste = { -8, 8, 0 }, cou = { 8, 8, 0 }, hancheD = { -34, 0, 10 }, genouD = { -58, 0, 0 }, epauleD = { 30, 0, 34 }, coudeD = { 40, 0, 0 }, epauleG = { 56, 0, -30 }, coudeG = { 40, 0, 0 } }) },
			{ t = 0.92, f = "doux", bas = 0.02, os = poings({ bassin = { -2, -24, 6 }, colonne = { 0, 8, 2 }, buste = { -2, 10, 2 }, cou = { 4, 10, 0 }, hancheD = { -44, 0, 12 }, genouD = { -84, 0, 0 }, chevilleD = { -20, 0, 0 }, epauleD = { 46, 0, 40 }, coudeD = { 30, 0, 0 }, epauleG = { 70, 0, -40 }, coudeG = { 30, 0, 0 } }) },
			{ t = 1.28, f = "accelere", bas = 0.01, os = mains({ bassin = { 16, 22, 0 }, colonne = { -8, -4, 0 }, buste = { -10, -10, 0 }, cou = { 6, -8, 0 }, hancheD = { 80, 0, 6 }, genouD = { -10, 0, 0 }, chevilleD = { -10, 0, 0 }, epauleD = { -44, 0, 42 }, coudeD = { 24, 0, 0 }, epauleG = { 84, 0, -26 }, coudeG = { 30, 0, 0 } }) },
			{ t = 1.42, f = "freine", bas = 0, os = mains({ bassin = { 20, 28, 0 }, colonne = { -6, -6, 0 }, buste = { -8, -12, 0 }, cou = { 2, -10, 0 }, hancheD = { 96, 0, 8 }, genouD = { -18, 0, 0 }, chevilleD = { -6, 0, 0 }, epauleD = { -52, 0, 46 }, coudeD = { 24, 0, 0 }, epauleG = { 90, 0, -30 }, coudeG = { 30, 0, 0 } }) },
			{ t = 1.95, f = "doux", bas = 0.03, os = mains({ bassin = { -4, 10, 0 }, colonne = { -8, 0, 0 }, buste = { -10, 0, 0 }, cou = { 8, 0, 0 }, hancheD = { 46, 0, 6 }, genouD = { -44, 0, 0 }, epauleD = { 0, 0, 34 }, coudeD = { 30, 0, 0 }, epauleG = { 40, 0, -34 }, coudeG = { 34, 0, 0 } }) },
			{ t = 2.6, f = "doux", bas = 0, os = {} },
		},
	}
	-- La chaleur monte : bras écartés, le corps gonfle et se vide au rythme de la vapeur.
	local CHALEUR: Os = mains({ bassin = { -2, 0, 0 }, colonne = { -4, 0, 0 }, buste = { -6, 0, 0 }, cou = { 2, 0, 0 }, epauleD = { -10, 0, 40 }, coudeD = { 34, 0, 0 }, epauleG = { -10, 0, -40 }, coudeG = { 34, 0, 0 } })
	L.vapeur = {
		duree = 1, tenu = true, impacts = {}, main = "buste", boucle = { 0.6, 2.6 },
		cles = {
			{ t = 0.6, f = "doux", bas = 0.03, os = CHALEUR },
			{ t = 1.5, f = "doux", bas = 0.015, os = fusion(CHALEUR, { colonne = { 4, 0, 0 }, buste = { 8, 0, 0 }, cou = { 6, 0, 0 }, epauleD = { -18, 0, 52 }, epauleG = { -18, 0, -52 } }) },
			{ t = 2.6, f = "doux", bas = 0.03, os = CHALEUR },
		},
	}

	-------------------------------------------------------------- Assaillant
	-- Il lève les mains et les regarde ; elles tremblent pendant que la peau durcit ; puis les poings se ferment d'un coup (temps : Config/CapacitesConfig).
	do
		local D = Capacites.Durcir
		local LEVE: Os = mains({ bassin = { -2, 0, 0 }, colonne = { -3, 0, 0 }, buste = { -4, 0, 0 }, cou = { -12, 0, 0 }, tete = { -14, 0, 0 }, epauleD = { 46, -6, 14 }, coudeD = { 92, 0, 0 }, epauleG = { 46, -8, -8 }, coudeG = { 92, 0, 0 } })
		local cles: { any } = { { t = D.Leve, f = "freine", bas = 0.01, os = LEVE } }
		local t, n = D.Leve, 0
		while t < D.Poings - 0.16 do
			t += 0.085
			n += 1
			table.insert(cles, { t = t, f = "doux", bas = 0.01 + 0.01 * n / 15, os = fusion(LEVE, {
				coudeD = { 92 + 2.2 * math.sin(n * 2.4), 0, 0 }, coudeG = { 92 + 2.2 * math.sin(n * 2.7 + 1), 0, 0 },
				poignetD = { 4 * math.sin(n * 2.2), 12 * math.sin(n * 0.9), 3 * math.sin(n * 2.9) }, poignetG = { 4 * math.sin(n * 2.5 + 2), -12 * math.sin(n * 0.8 + 0.6), 3 * math.sin(n * 3.1) },
			}) })
		end
		table.insert(cles, { t = D.Poings, f = "accelere", bas = 0.04, os = poings({ bassin = { -4, 0, 0 }, colonne = { -7, 0, 0 }, buste = { -10, 0, 0 }, cou = { -4, 0, 0 }, tete = { -6, 0, 0 }, epauleD = { 30, 8, 20 }, coudeD = { 98, 0, 0 }, epauleG = { 30, -8, -20 }, coudeG = { 98, 0, 0 } }) })
		table.insert(cles, { t = D.Poings + 0.2, f = "freine", bas = 0.02, os = poings({ colonne = { 0, 0, 0 }, buste = { 2, 0, 0 }, cou = { 0, 0, 0 }, epauleD = { 24, 6, 26 }, coudeD = { 92, 0, 0 }, epauleG = { 24, -6, -26 }, coudeG = { 92, 0, 0 } }) })
		table.insert(cles, { t = D.Fin + 0.35, f = "doux", bas = 0, os = poings({}) })
		L.mains_durcies = { duree = D.Fin + 0.35, impacts = { D.Poings }, main = "poignetD", muet = true, cles = cles }
	end

	-------------------------------------------------------------- Marteau d'armes
	-- Il tend le bras sur le côté, la main ouverte ; l'éclair danse dans sa paume, puis l'arme s'y forme (temps : Config/CapacitesConfig).
	do
		local A = Capacites.Arme
		local BRAS: Os = main({ bassin = { 0, -6, 0 }, colonne = { 1, -4, 0 }, buste = { 2, -8, 0 }, cou = { -2, -16, 0 }, tete = { -4, -22, 0 }, epauleD = { 74, 0, 74 }, coudeD = { 16, 0, 0 }, epauleG = { -6, 0, -14 }, coudeG = { 26, 0, 0 } }, "D")
		local cles: { any } = { { t = A.Ouvre, f = "freine", bas = 0.012, os = BRAS } }
		-- Le bras tremble un peu, jamais deux fois pareil ; puis il remonte sous l'arme qui prend du poids.
		local n = 0
		local t = A.Ouvre
		while t < A.Fin - 0.2 do
			t += 0.11
			n += 1
			local u = math.clamp((t - A.Eclair) / (A.Fin - A.Eclair), 0, 1)
			local k = 1 - u * 0.5
			table.insert(cles, { t = t, f = "doux", bas = 0.012 + 0.014 * u, os = fusion(BRAS, {
				epauleD = { 74 + 4 * u + 1.1 * k * math.sin(n * 2.1), 0, 74 - 8 * u + 1.3 * k * math.sin(n * 2.9 + 1) },
				coudeD = { 16 + 10 * u + 2.2 * k * math.sin(n * 2.6), 0, 0 },
				poignetD = { 3 * k * math.sin(n * 2.3 + 2), 5 * k * math.sin(n * 1.7), 0 },
			}) })
		end
		-- L'arme est finie : son poids tire le bras vers le bas, il la relève.
		table.insert(cles, { t = A.Fin + 0.28, f = "accelere", bas = 0.045, os = poing({ bassin = { -6, -10, 0 }, colonne = { -6, -6, -2 }, buste = { -8, -12, -4 }, cou = { 2, -8, 0 }, tete = { 0, -12, 0 }, epauleD = { 34, 0, 46 }, coudeD = { 8, 0, 0 }, epauleG = { 24, 0, -34 }, coudeG = { 40, 0, 0 } }, "D") })
		table.insert(cles, { t = A.Fin + 0.55, f = "freine", bas = 0.02, os = poing({ bassin = { 0, -4, 0 }, colonne = { 0, -2, 0 }, buste = { 2, -4, 0 }, epauleD = { 48, 0, 34 }, coudeD = { 46, 0, 0 }, epauleG = { 6, 0, -20 }, coudeG = { 32, 0, 0 } }, "D") })
		table.insert(cles, { t = A.Fin + A.Poids, f = "doux", bas = 0, os = poing({}, "D") })
		L.forger = { duree = A.Fin + A.Poids, impacts = { A.Fin }, main = "poignetD", muet = true, cles = cles }
	end
	L.epee_droite = coup(
		poing({ bassin = { 0, -34, 0 }, colonne = { 2, -20, 0 }, buste = { 4, -34, 0 }, cou = { 0, 30, 0 }, tete = { 0, 28, 0 }, epauleD = { 54, 0, 96 }, coudeD = { 58, 0, 0 }, epauleG = { 60, 0, -14 }, coudeG = { 60, 0, 0 } }, "D"),
		poing({ bassin = { -6, 26, 0 }, colonne = { -6, 16, 0 }, buste = { -8, 30, 0 }, cou = { 4, -24, 0 }, tete = { 4, -22, 0 }, epauleD = { 86, 54, 32 }, coudeD = { 8, 0, 0 }, epauleG = { -26, 0, -40 }, coudeG = { 40, 0, 0 } }, "D"),
		poing({ bassin = { -6, 40, 0 }, colonne = { -8, 22, 0 }, buste = { -10, 42, 0 }, cou = { 4, -36, 0 }, tete = { 4, -32, 0 }, epauleD = { 76, 64, -16 }, coudeD = { 24, 0, 0 }, epauleG = { -34, 0, -44 }, coudeG = { 36, 0, 0 } }, "D"),
		{ elan = 0.24, frappe = 0.14, suite = 0.12, retour = 0.4, fenetre = 0.2 }
	)
	L.epee_revers = coup(
		poing({ bassin = { -4, 34, 0 }, colonne = { -4, 20, 0 }, buste = { -6, 36, 0 }, cou = { 2, -30, 0 }, tete = { 2, -28, 0 }, epauleD = { 72, 64, -24 }, coudeD = { 84, 0, 0 }, epauleG = { -10, 0, -34 }, coudeG = { 50, 0, 0 } }, "D"),
		poing({ bassin = { -4, -24, 0 }, colonne = { -4, -14, 0 }, buste = { -6, -26, 0 }, cou = { 2, 22, 0 }, tete = { 2, 20, 0 }, epauleD = { 84, 0, 74 }, coudeD = { 8, 0, 0 }, epauleG = { 40, 0, -44 }, coudeG = { 50, 0, 0 } }, "D"),
		poing({ bassin = { -2, -36, 0 }, colonne = { 0, -20, 0 }, buste = { 0, -36, 0 }, cou = { 0, 32, 0 }, tete = { 0, 28, 0 }, epauleD = { 60, 0, 104 }, coudeD = { 20, 0, 0 }, epauleG = { 54, 0, -40 }, coudeG = { 56, 0, 0 } }, "D"),
		{ elan = 0.22, frappe = 0.14, suite = 0.12, retour = 0.4, fenetre = 0.2 }
	)
	L.epee_haut = coup(
		poing({ bassin = { 6, -20, 0 }, colonne = { 10, -10, 0 }, buste = { 16, -20, 0 }, cou = { -4, 14, 0 }, tete = { 0, 12, 0 }, epauleD = { 172, 0, 18 }, coudeD = { 70, 0, 0 }, epauleG = { 100, 0, -20 }, coudeG = { 40, 0, 0 } }, "D"),
		poing({ bassin = { -14, 18, 0 }, colonne = { -20, 10, 0 }, buste = { -24, 20, 0 }, cou = { 18, -12, 0 }, tete = { 8, -12, 0 }, epauleD = { 76, 14, 8 }, coudeD = { 6, 0, 0 }, epauleG = { -30, 0, -30 }, coudeG = { 50, 0, 0 } }, "D"),
		poing({ bassin = { -20, 26, 0 }, colonne = { -26, 12, 0 }, buste = { -30, 26, 0 }, cou = { 22, -16, 0 }, tete = { 10, -14, 0 }, epauleD = { 46, 20, -6 }, coudeD = { 14, 0, 0 }, epauleG = { -40, 0, -30 }, coudeG = { 50, 0, 0 } }, "D"),
		{ elan = 0.32, frappe = 0.14, suite = 0.12, retour = 0.46, basFrappe = 0.08, fenetre = 0.18 }
	)
	-- Attaque spéciale de l'épée : il tourne sur lui-même, la lame tendue, puis finit en revers.
	local TOUR: Os = poing({ colonne = { -4, 10, 0 }, buste = { -6, 20, 0 }, cou = { 2, 10, 0 }, tete = { 0, 10, 0 }, epauleD = { 84, 0, 78 }, coudeD = { 4, 0, 0 }, epauleG = { 40, 0, -80 }, coudeG = { 10, 0, 0 } }, "D")
	L.epee_tour = {
		duree = 1.5, impacts = { 0.62 }, main = "poignetD", fenetre = 0.45,
		cles = {
			{ t = 0.36, f = "doux", bas = 0.1, os = poing({ bassin = { -8, -50, 0 }, colonne = { -8, -24, 0 }, buste = { -10, -36, 0 }, cou = { 6, 40, 0 }, tete = { 4, 34, 0 }, epauleD = { 40, 0, 100 }, coudeD = { 40, 0, 0 }, epauleG = { 70, 0, 6 }, coudeG = { 70, 0, 0 } }, "D") },
			{ t = 0.52, f = "accelere", bas = 0.06, os = fusion(TOUR, { bassin = { -6, 50, 0 } }) },
			{ t = 0.64, f = "doux", bas = 0.06, os = fusion(TOUR, { bassin = { -6, 160, 0 } }) },
			{ t = 0.76, f = "doux", bas = 0.06, os = fusion(TOUR, { bassin = { -6, 270, 0 } }) },
			{ t = 0.9, f = "freine", bas = 0.08, os = fusion(TOUR, { bassin = { -8, 380, 0 }, buste = { -10, 34, 0 } }) },
			{ t = 1.1, f = "freine", bas = 0.08, os = fusion(TOUR, { bassin = { -10, 392, 0 }, buste = { -12, 40, 0 }, epauleD = { 66, 50, 0 } }) },
			{ t = 1.5, f = "doux", bas = 0, os = poing({}, "D") },
		},
	}
	-- Le grand marteau se tient à deux mains : la gauche rejoint le manche (Animateur), tout le corps frappe.
	L.masse_large = coup(
		poings({ bassin = { 2, -50, 0 }, colonne = { 2, -26, 0 }, buste = { 4, -36, 0 }, cou = { 0, 40, 0 }, tete = { 0, 36, 0 }, epauleD = { 40, 0, 76 }, coudeD = { 50, 0, 0 }, epauleG = { 70, -60, 10 }, coudeG = { 30, 0, 0 } }),
		poings({ bassin = { -10, 34, 0 }, colonne = { -10, 18, 0 }, buste = { -12, 28, 0 }, cou = { 6, -30, 0 }, tete = { 4, -28, 0 }, epauleD = { 78, 40, 26 }, coudeD = { 10, 0, 0 }, epauleG = { 70, 10, -10 }, coudeG = { 40, 0, 0 } }),
		poings({ bassin = { -10, 58, 0 }, colonne = { -12, 28, 0 }, buste = { -14, 44, 0 }, cou = { 6, -46, 0 }, tete = { 4, -40, 0 }, epauleD = { 78, 60, -10 }, coudeD = { 26, 0, 0 }, epauleG = { 50, 20, -30 }, coudeG = { 60, 0, 0 } }),
		{ elan = 0.62, frappe = 0.24, suite = 0.2, retour = 0.75, basElan = 0.07, basFrappe = 0.06, fenetre = 0.24 }
	)
	L.masse_haut = coup(
		poings({ bassin = { 8, -10, 0 }, colonne = { 14, 0, 0 }, buste = { 20, 0, 0 }, cou = { -6, 0, 0 }, tete = { 2, 0, 0 }, epauleD = { 176, 0, 6 }, coudeD = { 62, 0, 0 }, epauleG = { 170, 0, -8 }, coudeG = { 74, 0, 0 } }),
		poings({ bassin = { -24, 4, 0 }, colonne = { -30, 0, 0 }, buste = { -30, 0, 0 }, cou = { 24, 0, 0 }, tete = { 10, 0, 0 }, epauleD = { 74, 0, -6 }, coudeD = { 6, 0, 0 }, epauleG = { 70, 0, 8 }, coudeG = { 24, 0, 0 } }),
		poings({ bassin = { -28, 4, 0 }, colonne = { -34, 0, 0 }, buste = { -34, 0, 0 }, cou = { 28, 0, 0 }, tete = { 12, 0, 0 }, epauleD = { 62, 0, -6 }, coudeD = { 10, 0, 0 }, epauleG = { 58, 0, 8 }, coudeG = { 28, 0, 0 } }),
		{ elan = 0.7, frappe = 0.2, suite = 0.2, retour = 0.85, basElan = -0.005, basFrappe = 0.13, fenetre = 0.2 }
	)
	-- Attaque spéciale du marteau : il bondit, la masse au-dessus de la tête, et s'abat.
	L.masse_saut = {
		duree = 2.3, libre = true, impacts = { 1.25 }, main = "poignetD", fenetre = 0.2,
		cles = {
			{ t = 0.4, f = "doux", bas = 0.17, os = poings({ bassin = { -20, 0, 0 }, colonne = { -14, 0, 0 }, buste = { -10, 0, 0 }, cou = { 24, 0, 0 }, epauleD = { -20, 0, 30 }, coudeD = { 50, 0, 0 }, epauleG = { 20, 0, 20 }, coudeG = { 40, 0, 0 }, hancheG = { 71, 0, -6 }, hancheD = { 71, 0, 6 }, genouG = { -102, 0, 0 }, genouD = { -102, 0, 0 }, chevilleG = { 51, 0, 0 }, chevilleD = { 51, 0, 0 } }) },
			{ t = 0.62, f = "accelere", bas = -0.02, os = poings({ bassin = { 2, 0, 0 }, colonne = { 12, 0, 0 }, buste = { 20, 0, 0 }, cou = { 0, 0, 0 }, epauleD = { 172, 0, 8 }, coudeD = { 40, 0, 0 }, epauleG = { 168, 0, -8 }, coudeG = { 50, 0, 0 }, hancheG = { -14, 0, -4 }, genouG = { -20, 0, 0 }, hancheD = { 10, 0, 4 }, genouD = { -50, 0, 0 }, chevilleG = { -26, 0, 0 }, chevilleD = { -26, 0, 0 } }) },
			{ t = 1.02, f = "doux", bas = 0, os = poings({ bassin = { 6, 0, 0 }, colonne = { 16, 0, 0 }, buste = { 24, 0, 0 }, cou = { -6, 0, 0 }, epauleD = { 180, 0, 8 }, coudeD = { 70, 0, 0 }, epauleG = { 176, 0, -8 }, coudeG = { 78, 0, 0 }, hancheG = { 40, 0, -8 }, genouG = { -90, 0, 0 }, hancheD = { 40, 0, 8 }, genouD = { -100, 0, 0 }, chevilleG = { -20, 0, 0 }, chevilleD = { -20, 0, 0 } }) },
			{ t = 1.25, f = "accelere", bas = 0.2, os = poings({ bassin = { -30, 0, 0 }, colonne = { -30, 0, 0 }, buste = { -30, 0, 0 }, cou = { 30, 0, 0 }, epauleD = { 74, 0, -4 }, coudeD = { 6, 0, 0 }, epauleG = { 70, 0, 6 }, coudeG = { 24, 0, 0 }, hancheG = { 84, 0, -8 }, hancheD = { 84, 0, 8 }, genouG = { -108, 0, 0 }, genouD = { -108, 0, 0 }, chevilleG = { 54, 0, 0 }, chevilleD = { 54, 0, 0 } }) },
			{ t = 1.65, f = "freine", bas = 0.2, os = poings({ bassin = { -32, 0, 0 }, colonne = { -32, 0, 0 }, buste = { -30, 0, 0 }, cou = { 32, 0, 0 }, epauleD = { 68, 0, -4 }, coudeD = { 8, 0, 0 }, epauleG = { 64, 0, 6 }, coudeG = { 26, 0, 0 }, hancheG = { 86, 0, -8 }, hancheD = { 86, 0, 8 }, genouG = { -108, 0, 0 }, genouD = { -108, 0, 0 }, chevilleG = { 54, 0, 0 }, chevilleD = { 54, 0, 0 } }) },
			{ t = 2.3, f = "doux", bas = 0, os = poing({}, "D") },
		},
	}
	-- L'arme en travers, les deux mains fermes.
	L.parade = {
		duree = 1, tenu = true, impacts = {}, main = "poignetD",
		cles = { { t = 0.2, f = "freine", bas = 0.06, os = poings({ bassin = { -4, -18, 0 }, colonne = { -6, -4, 0 }, buste = { -8, -6, 0 }, cou = { 0, 14, 0 }, tete = { -4, 10, 0 }, epauleD = { 92, 10, 26 }, coudeD = { 72, 0, 0 }, epauleG = { 96, -10, -8 }, coudeG = { 62, 0, 0 } }) } },
	}

	-------------------------------------------------------------- Bestial
	-- Comme un lanceur de baseball : il arrache le rocher, le broie, s'enroule, puis tout part de la hanche et passe par-dessus l'épaule.
	-- La version « rocher_g » fait la même chose du bras gauche : il alterne.
	-- La main droite tient la roche, paume vers le ciel, doigts à demi fermés ; la gauche est ouverte.
	local function tient(x: Os): Os
		x.doigtsD, x.phalangeD = { 0, 0, -26 }, { 0, 0, -36 }
		return main(x, "G")
	end
	L.rocher = {
		duree = 4, impacts = { 3.05 }, main = "poignetD", libre = true, fenetre = 0.1,
		cles = {
			-- Il se penche, la main droite ouverte cherche le sol.
			{ t = 0.46, f = "doux", bas = 0.17, os = main({ bassin = { -26, -6, 0 }, colonne = { -24, -8, 0 }, buste = { -20, -12, 0 }, cou = { 34, 0, 0 }, epauleD = { 66, 0, 6 }, coudeD = { 6, 0, 0 }, epauleG = { 40, 0, -20 }, coudeG = { 30, 0, 0 }, hancheG = { 62, 0, -6 }, genouG = { -76, 0, 0 }, chevilleG = { 40, 0, 0 } }, "D") },
			-- Les doigts entrent dans la terre et se referment.
			{ t = 0.66, f = "accelere", bas = 0.2, os = poing({ bassin = { -30, -8, 0 }, colonne = { -28, -10, 0 }, buste = { -24, -16, 0 }, cou = { 36, 0, 0 }, epauleD = { 62, 0, 6 }, coudeD = { 2, 0, 0 }, epauleG = { 34, 0, -26 }, coudeG = { 40, 0, 0 }, hancheG = { 66, 0, -6 }, genouG = { -82, 0, 0 }, chevilleG = { 42, 0, 0 } }, "D") },
			-- Il tire : le dos force, le bras reste tendu, rien ne vient encore.
			{ t = 0.98, f = "doux", bas = 0.17, os = poing({ bassin = { -24, 2, 0 }, colonne = { -20, 6, 0 }, buste = { -12, 10, -4 }, cou = { 22, -6, 0 }, tete = { 10, 0, 0 }, epauleD = { 56, 0, 10 }, coudeD = { 8, 0, 0 }, epauleG = { 30, 0, -40 }, coudeG = { 60, 0, 0 }, hancheG = { 60, 0, -8 }, genouG = { -70, 0, 0 }, chevilleG = { 34, 0, 0 } }, "D") },
			-- Le rocher sort d'un coup et monte devant lui, posé dans sa main.
			{ t = 1.3, f = "accelere", bas = 0.03, os = tient({ bassin = { 2, 6, 0 }, colonne = { 4, 4, 0 }, buste = { 6, 6, 0 }, cou = { -8, -4, 0 }, tete = { -8, 0, 0 }, epauleD = { 15, -3, -8 }, coudeD = { 82, -80, 0 }, epauleG = { 40, 0, -34 }, coudeG = { 50, 0, 0 }, hancheG = { 18, 0, -5 }, genouG = { -24, 0, 0 }, chevilleG = { 10, 0, 0 } }) },
			-- L'autre main arrive par-dessus, grande ouverte.
			{ t = 1.6, f = "doux", bas = 0.02, os = tient({ bassin = { 0, 0, 0 }, colonne = { 0, 0, 0 }, buste = { 2, 0, 0 }, cou = { -12, 0, 0 }, tete = { -10, 0, 0 }, epauleD = { 30, 18, -17 }, coudeD = { 68, -80, 0 }, poignetD = { 23, 0, 0 }, epauleG = { 51, -60, -42 }, coudeG = { 104, 6, 0 }, poignetG = { -5, 0, 0 }, hancheG = { 16, 0, -4 }, genouG = { -22, 0, 0 }, chevilleG = { 8, 0, 0 } }) },
			-- Il serre : les épaules montent, les coudes s'écartent, tout le dos pousse.
			{ t = 1.92, f = "doux", bas = 0.05, os = tient({ bassin = { -4, 0, 0 }, colonne = { -8, 0, 0 }, buste = { -12, 0, 0 }, cou = { -8, 0, 0 }, tete = { -8, 0, 0 }, epauleD = { 42, 24, -14 }, coudeD = { 79, -80, 0 }, poignetD = { 37, 0, 0 }, epauleG = { 64, -59, -35 }, coudeG = { 124, -5, 0 }, poignetG = { 7, 0, 0 }, hancheG = { 22, 0, -4 }, genouG = { -32, 0, 0 }, chevilleG = { 14, 0, 0 } }) },
			-- La roche cède : les deux mains se rejoignent d'un coup.
			{ t = 2.04, f = "accelere", bas = 0.07, os = tient({ bassin = { -8, 0, 0 }, colonne = { -12, 0, 0 }, buste = { -16, 0, 0 }, cou = { -4, 0, 0 }, tete = { -6, 0, 0 }, epauleD = { 48, 29, -12 }, coudeD = { 83, -80, 0 }, poignetD = { 40, 0, 0 }, epauleG = { 63, -60, -25 }, coudeG = { 128, -30, 0 }, poignetG = { 40, 0, 0 }, hancheG = { 26, 0, -4 }, genouG = { -38, 0, 0 }, chevilleG = { 16, 0, 0 } }) },
			{ t = 2.2, f = "freine", bas = 0.04, os = tient({ bassin = { -4, 0, 0 }, colonne = { -8, 0, 0 }, buste = { -10, 0, 0 }, cou = { -6, 0, 0 }, tete = { -6, 0, 0 }, epauleD = { 48, 29, -12 }, coudeD = { 83, -80, 0 }, poignetD = { 40, 0, 0 }, epauleG = { 63, -60, -25 }, coudeG = { 128, -30, 0 }, poignetG = { 40, 0, 0 }, hancheG = { 20, 0, -4 }, genouG = { -28, 0, 0 }, chevilleG = { 12, 0, 0 } }) },
			-- La position du lanceur : de profil, le genou avant monte contre la poitrine, les mains ensemble.
			{ t = 2.52, f = "doux", bas = 0, os = poing({ bassin = { 8, -78, 0 }, colonne = { 2, -8, 0 }, buste = { 4, -12, 0 }, cou = { 0, 42, 0 }, tete = { 0, 40, 0 }, epauleD = { 58, 30, 0 }, coudeD = { 104, 0, 0 }, epauleG = { 66, -16, 4 }, coudeG = { 96, 0, 0 }, hancheG = { 108, 0, -4 }, genouG = { -112, 0, 0 }, chevilleG = { -18, 0, 0 } }, "D") },
			-- Il s'ouvre : le bras part loin en arrière, l'autre pointe la cible, la jambe avant s'en va devant.
			{ t = 2.78, f = "doux", bas = 0.07, os = poing({ bassin = { 10, -64, 4 }, colonne = { 6, -14, 4 }, buste = { 8, -20, 6 }, cou = { 0, 46, 0 }, tete = { 0, 42, 0 }, epauleD = { -14, 0, 86 }, coudeD = { 18, 0, 0 }, epauleG = { 26, 0, -88 }, coudeG = { 10, 0, 0 }, hancheG = { 66, 0, -26 }, genouG = { -34, 0, 0 }, chevilleG = { 0, 0, 0 }, hancheD = { -10, 0, 10 }, genouD = { -34, 0, 0 }, chevilleD = { 18, 0, 0 } }, "D") },
			-- Le pied se pose, la hanche tourne ; l'épaule suit et la main reste loin derrière la tête.
			{ t = 2.9, f = "doux", bas = 0.11, os = poing({ bassin = { 8, -16, 0 }, colonne = { 12, -20, 0 }, buste = { 20, -30, 0 }, cou = { -2, 30, 0 }, tete = { 0, 26, 0 }, epauleD = { 96, 0, 100 }, coudeD = { 98, 0, 0 }, epauleG = { 20, 0, -46 }, coudeG = { 70, 0, 0 }, hancheG = { 66, 0, -8 }, genouG = { -52, 0, 0 }, chevilleG = { -6, 0, 0 }, hancheD = { -34, 0, 8 }, genouD = { -26, 0, 0 }, chevilleD = { 30, 0, 0 } }, "D") },
			-- Par-dessus l'épaule : le bras se déplie d'un coup, la main lâche les pierres tout devant.
			{ t = 3, f = "accelere", bas = 0.13, os = main({ bassin = { -16, 30, 0 }, colonne = { -16, 16, 0 }, buste = { -18, 24, 0 }, cou = { 14, -24, 0 }, tete = { 8, -22, 0 }, epauleD = { 134, 0, 32 }, coudeD = { 8, 0, 0 }, epauleG = { 24, 0, -40 }, coudeG = { 112, 0, 0 }, hancheG = { 74, 0, -8 }, genouG = { -58, 0, 0 }, chevilleG = { 0, 0, 0 }, hancheD = { -46, 0, 6 }, genouD = { -20, 0, 0 }, chevilleD = { 34, 0, 0 } }, "D") },
			-- La main finit sa course en bas, de l'autre côté du corps ; la jambe arrière se soulève.
			{ t = 3.24, f = "freine", bas = 0.16, os = main({ bassin = { -26, 46, 0 }, colonne = { -22, 24, 0 }, buste = { -26, 40, 0 }, cou = { 26, -34, 0 }, tete = { 14, -30, 0 }, epauleD = { 44, 46, -26 }, coudeD = { 16, 0, 0 }, epauleG = { 34, 0, -34 }, coudeG = { 118, 0, 0 }, hancheG = { 88, 0, -8 }, genouG = { -64, 0, 0 }, chevilleG = { 8, 0, 0 }, hancheD = { -52, 0, 8 }, genouD = { -56, 0, 0 }, chevilleD = { 20, 0, 0 } }, "D") },
			{ t = 3.5, f = "doux", bas = 0.13, os = main({ bassin = { -22, 40, 0 }, colonne = { -18, 20, 0 }, buste = { -22, 34, 0 }, cou = { 26, -32, 0 }, tete = { 16, -28, 0 }, epauleD = { 34, 44, -22 }, coudeD = { 26, 0, 0 }, epauleG = { 30, 0, -34 }, coudeG = { 110, 0, 0 }, hancheG = { 72, 0, -8 }, genouG = { -54, 0, 0 }, chevilleG = { 6, 0, 0 }, hancheD = { -34, 0, 8 }, genouD = { -44, 0, 0 }, chevilleD = { 16, 0, 0 } }, "D") },
			{ t = 4, f = "doux", bas = 0, os = {} },
		},
	}
	-- Ses longs bras fauchent un demi-tour complet autour de lui.
	L.grand_bras = coup(
		main({ bassin = { -6, -56, 0 }, colonne = { -6, -26, 0 }, buste = { -6, -40, 0 }, cou = { 6, 44, 0 }, tete = { 4, 40, 0 }, epauleD = { 40, 0, 104 }, coudeD = { 14, 0, 0 }, epauleG = { 50, 0, -20 }, coudeG = { 40, 0, 0 } }, "D"),
		main({ bassin = { -10, 30, 0 }, colonne = { -10, 16, 0 }, buste = { -12, 30, 0 }, cou = { 8, -26, 0 }, tete = { 4, -24, 0 }, epauleD = { 82, 30, 50 }, coudeD = { 4, 0, 0 }, epauleG = { -30, 0, -50 }, coudeG = { 30, 0, 0 } }, "D"),
		main({ bassin = { -10, 64, 0 }, colonne = { -12, 28, 0 }, buste = { -14, 46, 0 }, cou = { 8, -46, 0 }, tete = { 4, -42, 0 }, epauleD = { 74, 64, -20 }, coudeD = { 14, 0, 0 }, epauleG = { -44, 0, -56 }, coudeG = { 24, 0, 0 } }, "D"),
		{ elan = 0.5, frappe = 0.26, suite = 0.18, retour = 0.7, basElan = 0.08, basFrappe = 0.08, fenetre = 0.34 }
	)
	-- Grimper : une main et le pied opposé, puis l'autre côté.
	local function prise(d: number): Os
		local h, b = 1 + d, 1 - d -- d = 1 : main droite en haut ; -1 : main gauche en haut
		return poings({
			bassin = { -4, 6 * d, 5 * d }, colonne = { 4, 4 * d, 0 }, buste = { 6, 6 * d, 4 * d }, cou = { 14, 0, 0 }, tete = { 12, 0, 0 },
			epauleD = { 118 + 24 * h, 0, 26 }, coudeD = { 88 - 32 * h, 0, 0 }, epauleG = { 118 + 24 * b, 0, -26 }, coudeG = { 88 - 32 * b, 0, 0 },
			hancheD = { 44 + 26 * b, 0, 26 }, genouD = { -64 - 22 * b, 0, 0 }, hancheG = { 44 + 26 * h, 0, -26 }, genouG = { -64 - 22 * h, 0, 0 }, chevilleD = { -20, 0, 0 }, chevilleG = { -20, 0, 0 },
		})
	end
	L.grimper = {
		debout = true, duree = 1, tenu = true, libre = true, impacts = {}, main = "poignetD", boucle = { 0.2, 1 },
		cles = { { t = 0.2, f = "doux", os = prise(1) }, { t = 0.6, f = "doux", os = prise(-1) }, { t = 1, f = "doux", os = prise(1) } },
	}


	-- Ceux qui ont aussi une version gauche.
	return { "sauvage", "low_kick", "circulaire", "grand_bras", "rocher" }
end
