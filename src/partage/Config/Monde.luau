--!strict
-- LE MONDE : vent, herbe, habitants, animaux et ambiance de chaque map. Change les nombres, rien d'autre à toucher.
local rgb = Color3.fromRGB
local C = {}

-- LE VENT. Il n'y en a qu'un : il pousse les arbres, l'herbe, les drapeaux, le linge, la fumée, la poussière et les nuages.
C.Vent = {
	direction = Vector3.new(0.92, 0, 0.39), -- vers où il souffle (X et Z)
	force = 1, -- 0 = plus de vent, 1 = normal, 2 = tempête
	rafales = 1, -- force des coups de vent, 0 = vent régulier
	espacement = 340, -- distance entre deux rafales, en studs : plus petit = elles se suivent de plus près
	vitesse = 46, -- vitesse à laquelle une rafale traverse la map, en studs par seconde
	hauteur = 260, -- le vent double tous les tant de studs de hauteur
	tronc = 0.45, -- de combien penchent les troncs, en degrés
	branches = 0.7, -- de combien bougent les branches, en studs
	feuilles = 5, -- de combien tournent les feuillages, en degrés
	herbe = 15, -- de combien se couche l'herbe, en degrés
}

-- CE QUI S'AFFICHE SELON LA QUALITÉ (menu Paramètres). Les distances sont en studs, autour de la caméra.
C.Qualites = {
	basse = {
		maison = 105, loin = 380, objet = 70, arbre = 85, mur = 170, -- détails des maisons, maisons simplifiées, petits objets, feuillages, murs
		vent = 45, -- jusqu'où les arbres et l'herbe bougent
		herbe = 45, densite = 0.35, -- jusqu'où pousse l'herbe en relief, et en quelle quantité
		habitants = 10, animaux = 6, oiseaux = 6, -- nombre maximal autour de toi
		feuilles = 5, pluie = 0.35, particules = 0.4, -- feuilles volantes, gouttes et fumées
	},
	moyenne = {
		maison = 190, loin = 700, objet = 115, arbre = 180, mur = 320,
		vent = 90,
		herbe = 85, densite = 0.7,
		habitants = 20, animaux = 12, oiseaux = 14,
		feuilles = 12, pluie = 0.7, particules = 0.7,
	},
	haute = {
		maison = 300, loin = 1100, objet = 165, arbre = 290, mur = 520,
		vent = 140,
		herbe = 125, densite = 1,
		habitants = 36, animaux = 20, oiseaux = 26,
		feuilles = 22, pluie = 1, particules = 1,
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

-- CHAQUE MAP. vent, herbe, habitants, animaux : 1 = normal, 0 = aucun, 2 = le double. pluie : 0 ou 1.
-- sons : base = le fond sonore de la map ; bataille = la guerre au loin (0 à 1) ; lieux : là où le fond change (x, z, rayon).
-- ambiance : heure du jour, densité et couleur de la brume, couleur du ciel, force du soleil, teinte de l'image, nuages (0 à 1).
C.Maps = {
	rempart = { -- le Grand Rempart, au coucher du soleil
		vent = 1, herbe = 1, habitants = 1, animaux = 1, pluie = 0, feuilles = "vertes",
		sons = { base = "ville", bataille = 0.35, lieux = {} },
		ambiance = { heure = 17.35, latitude = 34, densite = 0.27, decalage = 0.2, brume = rgb(236, 204, 168), ciel = rgb(168, 140, 130), brillance = 3, teinte = rgb(255, 243, 226), contraste = 0.09, saturation = 0.13, voile = 1.5, exposition = 0.06, rayons = 0.14, nuages = 0.58 },
	},
	quartiers = { -- les Bas-Quartiers, sous la pluie
		vent = 1.35, herbe = 1, habitants = 1, animaux = 0.8, pluie = 1, feuilles = "mortes",
		sons = { base = "ville", bataille = 0.45, lieux = {} },
		ambiance = { heure = 10.2, latitude = 40, densite = 0.37, decalage = 0.1, brume = rgb(166, 176, 188), ciel = rgb(112, 120, 134), brillance = 2, teinte = rgb(232, 240, 255), contraste = 0.09, saturation = -0.03, voile = 1.4, exposition = 0.14, rayons = 0.02, nuages = 0.92 },
	},
	villehaute = { -- la Ville haute, en plein jour
		vent = 0.8, herbe = 1, habitants = 1.25, animaux = 0.8, pluie = 0, feuilles = "vertes",
		sons = { base = "ville", bataille = 0.25, lieux = {} },
		ambiance = { heure = 12.6, latitude = 30, densite = 0.23, decalage = 0.2, brume = rgb(202, 216, 232), ciel = rgb(146, 162, 182), brillance = 3.2, teinte = rgb(255, 253, 247), contraste = 0.08, saturation = 0.13, voile = 1, exposition = 0.02, rayons = 0.06, nuages = 0.5 },
	},
	foret = { -- la Forêt géante, par un matin brumeux
		vent = 0.7, herbe = 1.3, habitants = 0.35, animaux = 1, pluie = 0, feuilles = "vertes",
		sons = { base = "foret", bataille = 0.15, lieux = { { x = 250, z = -830, r = 250, fond = "riviere" }, { x = -720, z = 430, r = 250, fond = "riviere" }, { x = 690, z = 170, r = 200, fond = "ville" } } },
		ambiance = { heure = 8.1, latitude = 36, densite = 0.4, decalage = 0.08, brume = rgb(188, 212, 200), ciel = rgb(130, 154, 134), brillance = 3, teinte = rgb(248, 255, 240), contraste = 0.09, saturation = 0.16, voile = 2.1, exposition = 0.12, rayons = 0.26, nuages = 0.5 },
	},
	chateau = { -- le Château, au couchant, et de nuit aux torches en rang B et A
		vent = 1.2, herbe = 1.1, habitants = 0.6, animaux = 1, pluie = 0, feuilles = "mortes",
		sons = { base = "champs", bataille = 0.4, lieux = { { x = 720, z = 210, r = 240, fond = "ville" }, { x = 90, z = 800, r = 190, fond = "ville" }, { x = -760, z = 60, r = 280, fond = "bataille" }, { x = -430, z = -760, r = 340, fond = "foret" }, { x = 0, z = 0, r = 190, fond = "ville" } } },
		ambiance = { heure = 17.7, latitude = 24, densite = 0.3, decalage = 0.25, brume = rgb(240, 200, 158), ciel = rgb(150, 116, 118), brillance = 2.8, teinte = rgb(255, 240, 216), contraste = 0.1, saturation = 0.16, voile = 1.8, exposition = 0.05 },
		nuit = { heure = 0.4, latitude = 24, densite = 0.36, decalage = 0.1, brume = rgb(96, 112, 156), ciel = rgb(52, 58, 88), brillance = 2, teinte = rgb(214, 226, 255), contraste = 0.14, saturation = -0.04, voile = 0.8, exposition = 0.35 },
	},
	essai = { -- le terrain d'essai, l'après-midi
		vent = 0.8, herbe = 1, habitants = 0.5, animaux = 0.8, pluie = 0, feuilles = "vertes",
		sons = { base = "champs", bataille = 0, lieux = { { x = -700, z = -240, r = 340, fond = "foret" }, { x = 660, z = 220, r = 190, fond = "ville" } } },
		ambiance = { heure = 16.4, latitude = 30, densite = 0.28, decalage = 0.15, brume = rgb(214, 206, 190), ciel = rgb(150, 144, 140), brillance = 2.8, teinte = rgb(255, 248, 236), contraste = 0.06, saturation = 0.1, voile = 1.2, exposition = 0 },
	},
} :: { [string]: any }

return C
