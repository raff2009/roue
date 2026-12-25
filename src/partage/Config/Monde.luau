--!strict
-- LE MONDE : herbe, habitants, animaux et ambiance de chaque map. Change les nombres, rien d'autre à toucher.
local C = {}

-- CE QUI S'AFFICHE SELON LA QUALITÉ (menu Paramètres). Les distances sont en studs, autour de la caméra.
C.Qualites = {
	basse = {
		maison = 105, loin = 380, objet = 70, arbre = 85, mur = 170, -- détails des maisons, maisons simplifiées, petits objets, feuillages, murs
		herbe = 45, densite = 0.35, -- jusqu'où pousse l'herbe en relief, et en quelle quantité
		habitants = 10, animaux = 6, oiseaux = 6, -- nombre maximal autour de toi
		particules = 0.4, -- fumées
	},
	moyenne = {
		maison = 190, loin = 700, objet = 115, arbre = 180, mur = 320,
		herbe = 85, densite = 0.7,
		habitants = 20, animaux = 12, oiseaux = 14,
		particules = 0.7,
	},
	haute = {
		maison = 300, loin = 1100, objet = 165, arbre = 290, mur = 520,
		herbe = 125, densite = 1,
		habitants = 36, animaux = 20, oiseaux = 26,
		particules = 1,
	},
} :: { [string]: { [string]: number } }

-- LES HABITANTS ET LES ANIMAUX
C.Habitants = {
	taille = 5.4, -- en studs
	marche = 7, course = 21, -- vitesses en studs par seconde
	peur = 150, -- ils s'enfuient quand un titan est à moins de cette distance
	oubli = 9, -- secondes de calme avant de ressortir
}
C.Animaux = {
	envol = 34, -- les oiseaux s'envolent quand un joueur passe à cette distance, en studs
	envolTitan = 130, -- et quand un titan passe à celle-ci
}
-- QUAND UN TITAN MARCHE
C.Passage = {
	tuiles = 46, -- taille à partir de laquelle ses pas font tomber des tuiles, en studs
	casse = 10, -- taille à partir de laquelle il écrase les tonneaux, les étals et les clôtures
}

-- QUALITÉ AUTOMATIQUE : le jeu mesure sa fluidité et change de cran tout seul.
C.QualiteAuto = {
	ordinateur = 58, -- images par seconde visées sur ordinateur
	telephone = 34, -- images par seconde visées sur téléphone et tablette
	mesure = 2.5, -- durée d'une mesure, en secondes
	attente = 6, -- pause après un changement ou un chargement
	remonter = 12, -- mesures bien fluides à la suite avant d'essayer le cran du dessus
}

-- CHAQUE MAP. herbe, habitants, animaux : 1 = normal, 0 = aucun, 2 = le double.
-- sons : base = le fond sonore de la map ; bataille = la guerre au loin (0 à 1) ; lieux : là où le fond change (x, z, rayon).
-- Le ciel et la lumière, les mêmes partout, sont dans Config/MapConfig.
C.Maps = {
	rempart = { -- le Grand Rempart
		herbe = 1, habitants = 1, animaux = 1,
		sons = { base = "ville", bataille = 0.35, lieux = {} },
	},
	quartiers = { -- les Bas-Quartiers
		herbe = 1, habitants = 1, animaux = 0.8,
		sons = { base = "ville", bataille = 0.45, lieux = {} },
	},
	villehaute = { -- la Ville haute
		herbe = 1, habitants = 1.25, animaux = 0.8,
		sons = { base = "ville", bataille = 0.25, lieux = {} },
	},
	foret = { -- la Forêt géante
		herbe = 1.3, habitants = 0.35, animaux = 1,
		sons = { base = "foret", bataille = 0.15, lieux = { { x = 250, z = -830, r = 250, fond = "riviere" }, { x = -720, z = 430, r = 250, fond = "riviere" }, { x = 690, z = 170, r = 200, fond = "ville" } } },
	},
	chateau = { -- le Château
		herbe = 1.1, habitants = 0.6, animaux = 1,
		sons = { base = "champs", bataille = 0.4, lieux = { { x = 720, z = 210, r = 240, fond = "ville" }, { x = 90, z = 800, r = 190, fond = "ville" }, { x = -760, z = 60, r = 280, fond = "bataille" }, { x = -430, z = -760, r = 340, fond = "foret" }, { x = 0, z = 0, r = 190, fond = "ville" } } },
	},
	essai = { -- le terrain d'essai
		herbe = 1, habitants = 0.5, animaux = 0.8,
		sons = { base = "champs", bataille = 0, lieux = { { x = -700, z = -240, r = 340, fond = "foret" }, { x = 660, z = 220, r = 190, fond = "ville" } } },
	},
} :: { [string]: any }

return C
