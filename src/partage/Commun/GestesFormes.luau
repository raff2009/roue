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

return function(L: { [string]: any }, o: Outils): { string }
	local coup, poing, main = o.coup, o.poing, o.main
	local function poings(x: Os): Os
		return poing(poing(x, "D"), "G")
	end
	local function mains(x: Os): Os
		return main(main(x, "D"), "G")
	end

	-------------------------------------------------------------- Transformation
	-- Un genou et un poing au sol, tête baissée ; puis il se relève lentement, ouvre les yeux et crie.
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
	L.eveil = {
		debout = true, duree = 4.9, libre = true, impacts = { 3.62 }, main = "tete",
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
			{ t = 3.45, f = "doux", bas = 0.05, os = poings({
				bassin = { -10, 0, 0 }, colonne = { -14, 0, 0 }, buste = { -20, 0, 0 }, cou = { -8, 0, 0 }, tete = { 0, 0, 0 }, epauleD = { 52, 0, -6 }, coudeD = { 92, 0, 0 }, epauleG = { 52, 0, 6 }, coudeG = { 92, 0, 0 },
				hancheG = { 36, 0, -9 }, genouG = { -42, 0, 0 }, chevilleG = { 16, 0, 0 }, hancheD = { 14, 0, 9 }, genouD = { -36, 0, 0 }, chevilleD = { 24, 0, 0 },
			}) },
			{ t = 3.64, f = "accelere", bas = 0.01, os = mains({
				bassin = { 4, 0, 0 }, colonne = { 10, 0, 0 }, buste = { 16, 0, 0 }, cou = { -14, 0, 0 }, tete = { -10, 0, 0 }, epauleD = { -20, 0, 58 }, coudeD = { 52, 0, 0 }, epauleG = { -20, 0, -58 }, coudeG = { 52, 0, 0 },
				hancheG = { 12, 0, -11 }, genouG = { -20, 0, 0 }, chevilleG = { 6, 0, 0 }, hancheD = { -8, 0, 11 }, genouD = { -18, 0, 0 }, chevilleD = { 18, 0, 0 },
			}) },
			{ t = 4.3, f = "freine", bas = 0.01, os = mains({
				bassin = { 4, 0, 0 }, colonne = { 11, 0, 0 }, buste = { 18, 0, 0 }, cou = { -13, 0, 0 }, tete = { -8, 0, 0 }, epauleD = { -24, 0, 62 }, coudeD = { 56, 0, 0 }, epauleG = { -24, 0, -62 }, coudeG = { 56, 0, 0 },
				hancheG = { 12, 0, -11 }, genouG = { -20, 0, 0 }, chevilleG = { 6, 0, 0 }, hancheD = { -8, 0, 11 }, genouD = { -18, 0, 0 }, chevilleD = { 18, 0, 0 },
			}) },
			{ t = 4.9, f = "doux", bas = 0, os = {} },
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

	-------------------------------------------------------------- Marteau d'armes
	-- L'arme naît dans sa main droite, bras levé, puis il la fait siffler vers le sol.
	L.forger = {
		duree = 1.15, impacts = { 0.7 }, main = "poignetD",
		cles = {
			{ t = 0.28, f = "freine", bas = 0.02, os = main({ bassin = { 2, -14, 0 }, colonne = { 4, -6, 0 }, buste = { 6, -12, 0 }, cou = { 8, -6, 0 }, tete = { 8, -10, 0 }, epauleD = { 124, 0, 40 }, coudeD = { 46, 0, 0 }, epauleG = { 30, 0, -24 }, coudeG = { 50, 0, 0 } }, "D") },
			{ t = 0.68, f = "doux", bas = 0.02, os = poing({ bassin = { 2, -16, 0 }, colonne = { 6, -8, 0 }, buste = { 8, -14, 0 }, cou = { 10, -6, 0 }, tete = { 8, -10, 0 }, epauleD = { 132, 0, 38 }, coudeD = { 38, 0, 0 }, epauleG = { 34, 0, -26 }, coudeG = { 54, 0, 0 } }, "D") },
			{ t = 0.86, f = "accelere", bas = 0.05, os = poing({ bassin = { -8, 12, 0 }, colonne = { -8, 6, 0 }, buste = { -10, 12, 0 }, cou = { 8, -8, 0 }, epauleD = { 20, 0, 40 }, coudeD = { 14, 0, 0 }, epauleG = { 20, 0, -30 }, coudeG = { 40, 0, 0 } }, "D") },
			{ t = 1.15, f = "doux", bas = 0, os = poing({}, "D") },
		},
	}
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
	-- Un seul mouvement : il arrache le rocher, le broie, s'enroule comme un lanceur, et tout part de la hanche.
	L.rocher = {
		duree = 3, impacts = { 2.08 }, main = "poignetD", jambe = "G", fenetre = 0.1,
		cles = {
			{ t = 0.45, f = "doux", bas = 0.17, os = main({ bassin = { -26, -6, 0 }, colonne = { -24, -8, 0 }, buste = { -20, -12, 0 }, cou = { 34, 0, 0 }, epauleD = { 66, 0, 6 }, coudeD = { 6, 0, 0 }, epauleG = { 40, 0, -20 }, coudeG = { 30, 0, 0 }, hancheG = { 62, 0, -6 }, genouG = { -76, 0, 0 }, chevilleG = { 40, 0, 0 } }, "D") },
			{ t = 0.6, f = "accelere", bas = 0.18, os = poing({ bassin = { -28, -6, 0 }, colonne = { -26, -8, 0 }, buste = { -22, -14, 0 }, cou = { 34, 0, 0 }, epauleD = { 64, 0, 6 }, coudeD = { 4, 0, 0 }, epauleG = { 40, 0, -20 }, coudeG = { 30, 0, 0 }, hancheG = { 64, 0, -6 }, genouG = { -78, 0, 0 }, chevilleG = { 40, 0, 0 } }, "D") },
			{ t = 1.0, f = "doux", bas = 0.02, os = poing({ bassin = { 0, -4, 0 }, colonne = { 2, 0, 0 }, buste = { 4, -4, 0 }, cou = { -10, 0, 0 }, tete = { -8, 0, 0 }, epauleD = { 78, 26, -8 }, coudeD = { 96, 0, 0 }, epauleG = { 70, -20, 6 }, coudeG = { 96, 0, 0 }, hancheG = { 16, 0, -4 }, genouG = { -20, 0, 0 }, chevilleG = { 8, 0, 0 } }, "D") },
			-- Les deux mains écrasent la roche.
			{ t = 1.2, f = "accelere", bas = 0.05, os = poings({ bassin = { -4, 0, 0 }, colonne = { -6, 0, 0 }, buste = { -10, 0, 0 }, cou = { -10, 0, 0 }, tete = { -8, 0, 0 }, epauleD = { 74, 34, -14 }, coudeD = { 104, 0, 0 }, epauleG = { 74, -34, 14 }, coudeG = { 104, 0, 0 }, hancheG = { 22, 0, -4 }, genouG = { -30, 0, 0 }, chevilleG = { 10, 0, 0 } }) },
			-- L'élan : la jambe gauche monte, le dos s'enroule, le bras recule.
			{ t = 1.75, f = "doux", bas = 0.02, os = poing({ bassin = { 8, -72, 0 }, colonne = { 6, -16, 0 }, buste = { 10, -20, 0 }, cou = { 0, 46, 0 }, tete = { 0, 40, 0 }, epauleD = { 40, 0, 96 }, coudeD = { 70, 0, 0 }, epauleG = { 90, 0, -30 }, coudeG = { 24, 0, 0 }, hancheG = { 96, 0, -4 }, genouG = { -104, 0, 0 }, chevilleG = { -20, 0, 0 } }, "D") },
			-- Le pied se pose loin devant, la hanche tourne, le bras traîne derrière.
			{ t = 1.95, f = "doux", bas = 0.1, os = poing({ bassin = { 6, -20, 0 }, colonne = { 10, -20, 0 }, buste = { 18, -34, 0 }, cou = { 0, 30, 0 }, tete = { 0, 24, 0 }, epauleD = { 80, 0, 108 }, coudeD = { 96, 0, 0 }, epauleG = { 60, 0, -40 }, coudeG = { 40, 0, 0 }, hancheG = { 62, 0, -6 }, genouG = { -40, 0, 0 }, chevilleG = { -4, 0, 0 } }, "D") },
			{ t = 2.1, f = "accelere", bas = 0.12, os = main({ bassin = { -14, 30, 0 }, colonne = { -16, 18, 0 }, buste = { -18, 26, 0 }, cou = { 12, -26, 0 }, tete = { 6, -24, 0 }, epauleD = { 112, 0, 50 }, coudeD = { 8, 0, 0 }, epauleG = { -24, 0, -30 }, coudeG = { 60, 0, 0 }, hancheG = { 70, 0, -6 }, genouG = { -50, 0, 0 }, chevilleG = { 0, 0, 0 } }, "D") },
			{ t = 2.3, f = "freine", bas = 0.13, os = main({ bassin = { -30, 44, 0 }, colonne = { -26, 24, 0 }, buste = { -30, 38, 0 }, cou = { 22, -34, 0 }, tete = { 10, -30, 0 }, epauleD = { 50, 34, 0 }, coudeD = { 20, 0, 0 }, epauleG = { -40, 0, -30 }, coudeG = { 60, 0, 0 }, hancheG = { 80, 0, -6 }, genouG = { -56, 0, 0 }, chevilleG = { 4, 0, 0 } }, "D") },
			{ t = 3, f = "doux", bas = 0, os = {} },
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

	-------------------------------------------------------------- Mâchoire
	L.griffe = coup(
		main({ bassin = { 0, -26, 0 }, colonne = { 4, -14, 0 }, buste = { 6, -26, 0 }, cou = { 6, 20, 0 }, tete = { 4, 18, 0 }, epauleD = { 130, 0, 60 }, coudeD = { 74, 0, 0 }, epauleG = { 40, 0, -20 }, coudeG = { 60, 0, 0 } }, "D"),
		main({ bassin = { -12, 24, 0 }, colonne = { -14, 14, 0 }, buste = { -16, 28, 0 }, cou = { 14, -18, 0 }, tete = { 8, -16, 0 }, epauleD = { 82, 44, 14 }, coudeD = { 20, 0, 0 }, epauleG = { -20, 0, -30 }, coudeG = { 50, 0, 0 } }, "D"),
		main({ bassin = { -14, 36, 0 }, colonne = { -18, 20, 0 }, buste = { -20, 38, 0 }, cou = { 16, -26, 0 }, tete = { 8, -22, 0 }, epauleD = { 44, 50, -22 }, coudeD = { 30, 0, 0 }, epauleG = { -28, 0, -34 }, coudeG = { 50, 0, 0 } }, "D"),
		{ elan = 0.17, frappe = 0.1, suite = 0.08, retour = 0.28, basElan = 0.05, basFrappe = 0.1, fenetre = 0.14 }
	)
	-- Accroché au dos : les bras serrent, les jambes agrippent, la mâchoire s'ouvre et brise.
	local DOS_PRIS: Os = poings({ bassin = { -10, 0, 0 }, colonne = { -10, 0, 0 }, buste = { -8, 0, 0 }, cou = { 16, 0, 0 }, tete = { 10, 0, 0 }, epauleD = { 104, 40, 12 }, coudeD = { 60, 0, 0 }, epauleG = { 104, -40, -12 }, coudeG = { 60, 0, 0 }, hancheD = { 84, 0, 30 }, genouD = { -96, 0, 0 }, hancheG = { 84, 0, -30 }, genouG = { -96, 0, 0 } })
	L.mordre_nuque = {
		debout = true, duree = 1.35, libre = true, impacts = { 0.62 }, main = "tete", fenetre = 0.2,
		cles = {
			{ t = 0.12, f = "freine", os = DOS_PRIS },
			{ t = 0.45, f = "doux", os = fusion(DOS_PRIS, { colonne = { 6, 0, 0 }, buste = { 16, 0, 0 }, cou = { 26, 0, 0 }, tete = { 22, 0, 0 } }) },
			{ t = 0.62, f = "accelere", os = fusion(DOS_PRIS, { bassin = { -16, 0, 0 }, colonne = { -22, 0, 0 }, buste = { -24, 0, 0 }, cou = { 4, 0, 0 }, tete = { -6, 0, 0 } }) },
			{ t = 0.74, f = "doux", os = fusion(DOS_PRIS, { colonne = { -16, 12, 0 }, buste = { -16, 16, 0 }, cou = { 8, 14, 10 }, tete = { 0, 12, 12 } }) },
			{ t = 0.86, f = "doux", os = fusion(DOS_PRIS, { colonne = { -14, -14, 0 }, buste = { -14, -18, 0 }, cou = { 8, -14, -10 }, tete = { 0, -12, -12 } }) },
			{ t = 1.05, f = "accelere", os = fusion(DOS_PRIS, { colonne = { 10, 0, 0 }, buste = { 22, 0, 0 }, cou = { 20, 0, 0 }, tete = { 14, 0, 0 } }) },
			{ t = 1.35, f = "doux", os = DOS_PRIS },
		},
	}

	-- Ceux qui ont aussi une version gauche.
	return { "sauvage", "low_kick", "circulaire", "griffe", "grand_bras" }
end
