--!nonstrict
-- Tous les mouvements du soldat : durées, poses, coups de lames, exécutions, figures et gestes.
-- Une animation importée peut remplacer un mouvement : colle son identifiant dans « Importees », à la ligne du même nom.
--
-- Les poses sont en degrés. X positif : un bras ou une cuisse va vers l'avant, le buste se cambre. Z : le bras s'écarte.
-- Dans un coup, un bras se lit V(inclinaison, direction, hauteur) : direction 0 = sur le côté, 90 = devant, négatif = derrière ;
-- hauteur 90 = à l'horizontale. Mains : -20 = lame en travers du bras, -80 = lame dans l'axe du bras.
-- Une partie qui finit par « D » est copiée en miroir à gauche quand la gauche n'est pas écrite.
local V = Vector3.new
type Pose = { [string]: Vector3 }
local M: any = {}

-- Secondes de chaque étape d'un coup de lames.
M.Durees = {
	rapide = { preparation = 0.1, frappe = 0.12, recuperation = 0.3 }, -- clic court
	charge = { preparation = 0.03, frappe = 0.15, recuperation = 0.4 }, -- clic maintenu : la préparation est déjà faite
}
-- Le corps se déroule des hanches vers la lame : avance (+) ou retard (-) de chaque partie, en secondes.
M.Avance = { bas = 0.034, haut = 0.024, tete = 0.012, cuisseD = 0.014, cuisseG = 0.014, tibiaD = 0.006, tibiaG = 0.006, brasD = 0, brasG = 0, avantD = -0.01, avantG = -0.01, mainD = -0.02, mainG = -0.02 }

-- Les grandes scènes, en secondes. Un clic les passe toujours.
M.Scenes = {
	arrivee = 6, -- entrée dans le jeu : les nuages, le mur, puis ton soldat
	lancement = 5, -- début de mission : salut, lames sorties, saut du haut du mur
	raid = 6.2, -- arrivée du titan de raid (plus longue s'il crie : le temps de son cri s'ajoute)
	raidDebout = 3.45, -- pendant cette scène, moment où il est debout : il crie, ou il fait son premier pas
	dernier = 2, -- le dernier titan tombe au ralenti
	victoire = 5, -- le toit au lever du jour
	defaite = 4, -- à genoux devant la lame cassée
}

-- Marche et course : secondes pour une foulée complète (deux pas), et position des pieds à l'arrêt.
M.Marche = { lent = 0.98, course = 0.54, sprint = 0.43, ecart = 0.05, garde = 0.17 }

-- Identifiants d'animations importées (vide = le mouvement d'origine).
M.Importees = {
	fauche = "", remontee = "", descente = "", croix = "", marteau = "", tourbillon = "", execution1 = "", execution2 = "", execution3 = "", execution4 = "", execution5 = "",
	recharge = "", ravitaillement = "", lanceD = "", lanceG = "", rechargeLances = "", armeLames = "", armeLances = "", salut = "", degaine = "", rengaine = "", libere = "", genoux = "", aTerre = "", aide = "", releve = "", regarde = "", verifie = "", ajuste = "",
} :: { [string]: string }

-- La même chose pour les 6 titans jouables et les titans de raid. Le geste garde sa durée et ses dégâts, seule l'image change.
-- « tous » sert à tous les titans ; sinon, écris dans la ligne du titan. Exemple : assaillant = { direct = "1234567890" },
-- Les noms des gestes sont dans le tableau des animations (LISEZ_ANIMATIONS, dans ServerStorage).
M.ImporteesTitans = {
	tous = {},
	assaillant = {},
	cuirasse = {},
	feminin = {},
	colossal = {},
	marteau = {},
	bestial = {},
} :: { [string]: { [string]: string } }

-------------------------------------------------------------- Poses tenues : vol, câbles, sol
local P: { [string]: Pose } = {
	-- Vol libre : une jambe repliée, l'autre qui traîne, bras ouverts.
	chute = { haut = V(10, 0, 0), brasD = V(-30, 0, 42), avantD = V(32, 0, 0), mainD = V(-58, 0, 0), cuisseD = V(-14, 0, 7), tibiaD = V(-32, 0, 0), piedD = V(-28, 0, 0), brasG = V(-22, 0, -48), avantG = V(38, 0, 0), cuisseG = V(24, 0, -6), tibiaG = V(-68, 0, 0) },
	-- Un câble à droite : l'épaule droite s'ouvre vers le point, les jambes partent du côté opposé.
	cable = { bas = V(0, 10, 0), haut = V(8, -24, -9), brasD = V(34, 0, 66), avantD = V(34, 0, 0), mainD = V(-34, 12, 0), brasG = V(-52, 0, -30), avantG = V(34, 0, 0), mainG = V(-66, 0, 0), cuisseD = V(-6, 0, -9), tibiaD = V(-40, 0, 0), piedD = V(-32, 0, 0), cuisseG = V(-22, 0, -20), tibiaG = V(-62, 0, 0), piedG = V(-34, 0, 0) },
	-- Deux câbles : presque à l'horizontale, bras en arrière, lames le long du corps.
	duo = { haut = V(14, 0, 0), brasD = V(-58, 0, 17), avantD = V(14, 0, 0), mainD = V(-84, 0, 0), cuisseD = V(-14, 0, 4), tibiaD = V(-14, 0, 0), piedD = V(-44, 0, 0), brasG = V(-52, 0, -20), avantG = V(20, 0, 0), cuisseG = V(4, 0, -5), tibiaG = V(-42, 0, 0) },
	-- On monte : buste redressé, un genou plié.
	montee = { haut = V(12, 6, 0), brasD = V(-34, 0, 26), avantD = V(24, 0, 0), mainD = V(-70, 0, 0), brasG = V(-20, 0, -34), avantG = V(40, 0, 0), cuisseD = V(62, 0, 5), tibiaD = V(-96, 0, 0), piedD = V(-20, 0, 0), cuisseG = V(-12, 0, -5), tibiaG = V(-22, 0, 0), piedG = V(-42, 0, 0) },
	-- On descend : penché en avant, bras écartés.
	descente = { haut = V(-12, 0, 0), brasD = V(-24, 0, 72), avantD = V(18, 0, 0), mainD = V(-66, 0, 0), cuisseD = V(-18, 0, 11), tibiaD = V(-36, 0, 0), piedD = V(-34, 0, 0), cuisseG = V(8, 0, -11), tibiaG = V(-66, 0, 0) },
	-- Virage serré : jambes regroupées.
	virage = { haut = V(-8, -14, 0), brasD = V(16, 0, 44), avantD = V(66, 0, 0), mainD = V(-40, 0, 0), brasG = V(-40, 0, -38), avantG = V(46, 0, 0), cuisseD = V(66, 0, 6), tibiaD = V(-104, 0, 0), piedD = V(-20, 0, 0), cuisseG = V(48, 0, -10), tibiaG = V(-88, 0, 0) },
	-- Départ du gaz : le bassin part, le buste et les bras restent en retard. Puis le corps se tend.
	gaz1 = { haut = V(36, 0, 0), brasD = V(28, 0, 52), avantD = V(30, 0, 0), mainD = V(-50, 0, 0), cuisseD = V(26, 0, 7), tibiaD = V(-58, 0, 0), piedD = V(-30, 0, 0), cuisseG = V(38, 0, -8), tibiaG = V(-76, 0, 0) },
	gaz2 = { haut = V(8, 0, 0), brasD = V(-54, 0, 24), avantD = V(14, 0, 0), mainD = V(-78, 0, 0), cuisseD = V(-16, 0, 4), tibiaD = V(-12, 0, 0), piedD = V(-44, 0, 0), brasG = V(-60, 0, -18), cuisseG = V(8, 0, -5), tibiaG = V(-54, 0, 0) },
	saut = { haut = V(-4, 0, 0), brasD = V(-24, 0, 34), avantD = V(52, 0, 0), mainD = V(-30, 0, 0), cuisseD = V(54, 0, 4), tibiaD = V(-78, 0, 0), piedD = V(-18, 0, 0), cuisseG = V(-10, 0, -4), tibiaG = V(-24, 0, 0) },
	glisse = { racine = V(0, -1.35, 0), haut = V(-16, -18, 0), brasD = V(34, 0, 52), avantD = V(40, 0, 0), mainD = V(-40, 0, 0), brasG = V(-64, 0, -34), avantG = V(8, 0, 0), mainG = V(-60, 0, 0), cuisseD = V(74, 0, 10), tibiaD = V(-22, 0, 0), piedD = V(8, 0, 0), cuisseG = V(38, 0, -16), tibiaG = V(-112, 0, 0) },
	groupe = { haut = V(-46, 0, 0), tete = V(-30, 0, 0), brasD = V(64, 0, 18), avantD = V(88, 0, 0), mainD = V(-34, 0, 0), cuisseD = V(108, 0, 5), tibiaD = V(-122, 0, 0) },
	ouvert = { haut = V(22, 0, 0), brasD = V(-26, 0, 78), avantD = V(16, 0, 0), mainD = V(-70, 0, 0), cuisseD = V(-22, 0, 14), tibiaD = V(-30, 0, 0), piedD = V(-40, 0, 0), cuisseG = V(12, 0, -12), tibiaG = V(-66, 0, 0) },
	serre = { haut = V(4, 0, 0), brasD = V(30, 0, 14), avantD = V(96, 0, 0), mainD = V(-40, 0, 0), cuisseD = V(6, 0, 1), tibiaD = V(-22, 0, 0), piedD = V(-40, 0, 0), cuisseG = V(16, 0, 1), tibiaG = V(-44, 0, 0) },
	-- Pieds contre un mur, prêt à repousser.
	appui = { racine = V(0, 0.1, 0), haut = V(-30, 0, 0), brasD = V(-30, 0, 46), avantD = V(24, 0, 0), mainD = V(-60, 0, 0), cuisseD = V(94, 0, 9), tibiaD = V(-104, 0, 0), piedD = V(16, 0, 0), cuisseG = V(76, 0, -12), tibiaG = V(-82, 0, 0) },
	mur = { haut = V(-6, 0, 0), brasD = V(-30, 0, 34), avantD = V(60, 0, 0), mainD = V(-60, 0, 0) },
	-- Atterrissages
	leger = { racine = V(0, -0.62, 0), haut = V(-20, 0, 0), brasD = V(-30, 0, 38), avantD = V(28, 0, 0), mainD = V(-52, 0, 0), cuisseD = V(58, 0, 8), tibiaD = V(-84, 0, 0), piedD = V(22, 0, 0), cuisseG = V(32, 0, -8), tibiaG = V(-70, 0, 0) },
	heros = { racine = V(0, -1.55, 0), haut = V(-34, 16, 0), tete = V(30, -10, 0), brasD = V(40, 0, 12), avantD = V(8, 0, 0), mainD = V(-84, 0, 0), brasG = V(-70, 0, -40), avantG = V(10, 0, 0), mainG = V(-76, 0, 0), cuisseG = V(92, 0, -10), tibiaG = V(-94, 0, 0), piedG = V(4, 0, 0), cuisseD = V(2, 0, 8), tibiaD = V(-96, 0, 0), piedD = V(-44, 0, 0) },
	projete = { haut = V(24, 18, 0), brasD = V(70, 0, 84), avantD = V(26, 0, 0), mainD = V(-40, 0, 0), brasG = V(-40, 0, -92), avantG = V(40, 0, 0), cuisseD = V(44, 0, 18), tibiaD = V(-60, 0, 0), cuisseG = V(-30, 0, -16), tibiaG = V(-46, 0, 0) },
	pris = { haut = V(-6, 0, 0), tete = V(16, 0, 0), brasD = V(30, 0, 62), avantD = V(70, 0, 0), mainD = V(0, 0, 0), cuisseD = V(18, 0, 8), tibiaD = V(-46, 0, 0) },
	mort = { racine = V(0, -1.9, 0), bas = V(-78, 0, 0), haut = V(-10, 14, 0), tete = V(-14, 32, 0), brasD = V(38, 0, 46), avantD = V(24, 0, 0), brasG = V(-24, 0, -30), cuisseD = V(4, 0, 12), tibiaD = V(-10, 0, 0), cuisseG = V(26, 0, -14), tibiaG = V(-62, 0, 0) },
	-- Au sol
	sol = { mainD = V(-22, -26, 0) }, -- les lames pointent vers le bas et l'extérieur
	sprint = { haut = V(-26, 0, 0), brasD = V(-56, 0, 18), avantD = V(16, 0, 0), mainD = V(-76, 0, 0) }, -- penché, lames en arrière
	repos = { bas = V(0, 6, 0), haut = V(-1, -14, 0), brasD = V(-4, 0, 13), avantD = V(20, 0, 0), mainD = V(-24, -16, 0), brasG = V(6, 0, -13), avantG = V(28, 0, 0), mainG = V(-24, 16, 0) }, -- debout, prêt : un pied devant, lames basses
	demitour = { racine = V(0, -0.85, 0), haut = V(-22, 24, -8), brasD = V(34, 0, 64), avantD = V(30, 0, 0), mainD = V(-50, 0, 0), brasG = V(-40, 0, -52), avantG = V(24, 0, 0), mainG = V(-50, 0, 0), cuisseD = V(70, 0, 16), tibiaD = V(-86, 0, 0), piedD = V(14, 0, 0), cuisseG = V(-8, 0, -34), tibiaG = V(-18, 0, 0), piedG = V(-6, 0, 0) }, -- volte-face, une jambe tendue qui freine
	aTerre = { racine = V(0, -1.7, 0), bas = V(12, 0, 0), haut = V(-22, 8, 0), tete = V(-14, 10, 0), brasD = V(-34, 0, 26), avantD = V(10, 0, 0), brasG = V(24, 0, -8), avantG = V(82, 0, 0), cuisseD = V(80, 0, 10), tibiaD = V(-34, 0, 0), piedD = V(4, 0, 0), cuisseG = V(96, 0, -12), tibiaG = V(-96, 0, 0), piedG = V(6, 0, 0) }, -- assis, une main au sol
	freine = { racine = V(0, -0.5, 0), haut = V(16, -12, 0), brasD = V(30, 0, 58), avantD = V(30, 0, 0), mainD = V(-50, 0, 0), cuisseD = V(48, 0, 10), tibiaD = V(-26, 0, 0), piedD = V(16, 0, 0), cuisseG = V(14, 0, -12), tibiaG = V(-74, 0, 0) },
	garde = { haut = V(-4, -10, 0), brasD = V(8, 0, 22), avantD = V(44, 0, 0), mainD = V(-40, 0, 0), brasG = V(18, 0, -18), avantG = V(58, 0, 0) },
}
M.Poses = P

-------------------------------------------------------------- Les six coups de lames, plus le tourbillon
-- elan : lames en arrière (tenue pendant le clic). impact : la lame touche. suite : le geste continue et se tient.
M.Coups = {
	-- Horizontal : les deux lames traversent de l'épaule à la hanche opposée (dans les deux sens).
	fauche = {
		elan = { bas = V(0, -14, 0), haut = V(4, -58, 0), tete = V(0, 44, 0), brasD = V(-8, -74, 96), avantD = V(38, 0, 0), mainD = V(-26, 0, 0), brasG = V(10, -128, -96), avantG = V(62, 0, 0), mainG = V(-30, 0, 0), cuisseD = V(-22, 0, 8), tibiaD = V(-34, 0, 0), cuisseG = V(34, 0, -8), tibiaG = V(-70, 0, 0) },
		impact = { bas = V(0, 8, 0), haut = V(-10, 26, 0), tete = V(6, -14, 0), brasD = V(-4, 62, 90), avantD = V(4, 0, 0), mainD = V(-82, 0, 0), brasG = V(4, -8, -90), avantG = V(6, 0, 0), mainG = V(-82, 0, 0), cuisseD = V(16, 0, 10), tibiaD = V(-46, 0, 0), cuisseG = V(2, 0, -14), tibiaG = V(-40, 0, 0) },
		suite = { bas = V(0, 18, 0), haut = V(-14, 62, 0), tete = V(6, -44, 0), brasD = V(6, 134, 78), avantD = V(34, 0, 0), mainD = V(-64, 0, 0), brasG = V(-6, 62, -78), avantG = V(10, 0, 0), mainG = V(-70, 0, 0), cuisseD = V(38, 0, 8), tibiaD = V(-64, 0, 0), cuisseG = V(-20, 0, -12), tibiaG = V(-24, 0, 0) },
	},
	-- Diagonal montant : de la hanche opposée jusqu'au-dessus de l'épaule.
	remontee = {
		elan = { bas = V(0, 16, 0), haut = V(-26, 54, 0), tete = V(20, -38, 0), brasD = V(14, 138, 44), avantD = V(30, 0, 0), mainD = V(-34, 0, 0), brasG = V(-10, 66, -44), avantG = V(24, 0, 0), mainG = V(-34, 0, 0), cuisseD = V(48, 0, 6), tibiaD = V(-82, 0, 0), cuisseG = V(20, 0, -8), tibiaG = V(-60, 0, 0) },
		impact = { bas = V(0, -6, 0), haut = V(2, -14, 0), tete = V(4, 10, 0), brasD = V(6, 46, 96), avantD = V(4, 0, 0), mainD = V(-84, 0, 0), brasG = V(6, -70, -96), avantG = V(6, 0, 0), mainG = V(-84, 0, 0), cuisseD = V(4, 0, 10), tibiaD = V(-36, 0, 0), cuisseG = V(24, 0, -10), tibiaG = V(-54, 0, 0) },
		suite = { bas = V(0, -18, 0), haut = V(20, -52, 0), tete = V(-6, 40, 0), brasD = V(0, -34, 142), avantD = V(22, 0, 0), mainD = V(-66, 0, 0), brasG = V(0, -122, -146), avantG = V(40, 0, 0), mainG = V(-60, 0, 0), cuisseD = V(-26, 0, 10), tibiaD = V(-20, 0, 0), cuisseG = V(30, 0, -8), tibiaG = V(-62, 0, 0) },
	},
	-- Diagonal descendant : du dessus de l'épaule jusqu'à la hanche opposée.
	descente = {
		elan = { bas = V(0, -12, 0), haut = V(28, -46, 6), tete = V(-14, 36, 0), brasD = V(0, -46, 150), avantD = V(64, 0, 0), mainD = V(-16, 0, 0), brasG = V(0, -96, -150), avantG = V(70, 0, 0), mainG = V(-20, 0, 0), cuisseD = V(-30, 0, 8), tibiaD = V(-62, 0, 0), cuisseG = V(44, 0, -8), tibiaG = V(-86, 0, 0) },
		impact = { bas = V(0, 6, 0), haut = V(-16, 20, 0), tete = V(12, -10, 0), brasD = V(0, 72, 98), avantD = V(4, 0, 0), mainD = V(-82, 0, 0), brasG = V(0, -28, -100), avantG = V(6, 0, 0), mainG = V(-82, 0, 0), cuisseD = V(12, 0, 10), tibiaD = V(-40, 0, 0), cuisseG = V(14, 0, -12), tibiaG = V(-46, 0, 0) },
		suite = { bas = V(0, 16, 0), haut = V(-40, 54, 0), tete = V(28, -38, 0), brasD = V(8, 132, 42), avantD = V(20, 0, 0), mainD = V(-72, 0, 0), brasG = V(-6, 48, -40), avantG = V(10, 0, 0), mainG = V(-74, 0, 0), cuisseD = V(52, 0, 8), tibiaD = V(-72, 0, 0), cuisseG = V(-16, 0, -12), tibiaG = V(-30, 0, 0) },
	},
	-- Croisé : les lames s'ouvrent en haut, se croisent devant et finissent aux hanches.
	croix = {
		elan = { haut = V(26, 0, 0), tete = V(-10, 0, 0), brasD = V(0, -26, 152), avantD = V(58, 0, 0), mainD = V(-18, 0, 0), brasG = V(0, 26, -152), avantG = V(58, 0, 0), mainG = V(-18, 0, 0), cuisseD = V(62, 0, 14), tibiaD = V(-98, 0, 0), cuisseG = V(62, 0, -14), tibiaG = V(-98, 0, 0) },
		impact = { haut = V(-16, 0, 0), tete = V(12, 0, 0), brasD = V(0, 104, 84), avantD = V(8, 0, 0), mainD = V(-78, 0, 0), brasG = V(0, -104, -84), avantG = V(8, 0, 0), mainG = V(-78, 0, 0), cuisseD = V(10, 0, 10), tibiaD = V(-38, 0, 0), cuisseG = V(10, 0, -10), tibiaG = V(-38, 0, 0) },
		suite = { haut = V(-34, 0, 0), tete = V(26, 0, 0), brasD = V(0, 146, 40), avantD = V(20, 0, 0), mainD = V(-70, 0, 0), brasG = V(0, -146, -40), avantG = V(20, 0, 0), mainG = V(-70, 0, 0), cuisseD = V(-26, 0, 12), tibiaD = V(-30, 0, 0), cuisseG = V(-14, 0, -12), tibiaG = V(-44, 0, 0) },
		symetrique = true,
	},
	-- Vertical en piqué : tout le corps se cambre, puis les deux lames tombent ensemble.
	marteau = {
		elan = { haut = V(40, 0, 0), tete = V(-26, 0, 0), brasD = V(196, 0, 14), avantD = V(74, 0, 0), mainD = V(-8, 0, 0), brasG = V(196, 0, -14), avantG = V(74, 0, 0), mainG = V(-8, 0, 0), cuisseD = V(-40, 0, 6), tibiaD = V(-84, 0, 0), cuisseG = V(-22, 0, -6), tibiaG = V(-96, 0, 0) },
		impact = { haut = V(-22, 0, 0), tete = V(20, 0, 0), brasD = V(84, 0, -4), avantD = V(4, 0, 0), mainD = V(-74, 0, 0), brasG = V(84, 0, 4), avantG = V(4, 0, 0), mainG = V(-74, 0, 0), cuisseD = V(28, 0, 8), tibiaD = V(-40, 0, 0), cuisseG = V(40, 0, -8), tibiaG = V(-56, 0, 0) },
		suite = { haut = V(-52, 0, 0), tete = V(40, 0, 0), brasD = V(20, 0, 2), avantD = V(12, 0, 0), mainD = V(-84, 0, 0), brasG = V(20, 0, -2), avantG = V(12, 0, 0), mainG = V(-84, 0, 0), cuisseD = V(66, 0, 8), tibiaD = V(-78, 0, 0), cuisseG = V(78, 0, -8), tibiaG = V(-92, 0, 0) },
		symetrique = true,
	},
	-- Tourbillon : grande vitesse et coup chargé. Le corps se resserre, fait deux tours, les lames restent ouvertes.
	tourbillon = {
		elan = { haut = V(-14, -34, 0), tete = V(10, 26, 0), brasD = V(20, 108, 40), avantD = V(96, 0, 0), mainD = V(-40, 0, 0), brasG = V(20, -108, -40), avantG = V(96, 0, 0), mainG = V(-40, 0, 0), cuisseD = V(46, 0, 4), tibiaD = V(-96, 0, 0), cuisseG = V(58, 0, -4), tibiaG = V(-104, 0, 0) },
		impact = { haut = V(-4, 12, 0), tete = V(4, -6, 0), brasD = V(0, 24, 92), avantD = V(4, 0, 0), mainD = V(-84, 0, 0), brasG = V(0, 24, -92), avantG = V(4, 0, 0), mainG = V(-84, 0, 0), cuisseD = V(-8, 0, 12), tibiaD = V(-24, 0, 0), cuisseG = V(12, 0, -12), tibiaG = V(-40, 0, 0) },
		suite = { haut = V(-8, 40, 0), tete = V(6, -30, 0), brasD = V(0, 96, 88), avantD = V(20, 0, 0), mainD = V(-74, 0, 0), brasG = V(0, 66, -88), avantG = V(10, 0, 0), mainG = V(-78, 0, 0), cuisseD = V(28, 0, 14), tibiaD = V(-52, 0, 0), cuisseG = V(-22, 0, -14), tibiaG = V(-26, 0, 0) },
		tours = 2, allonge = 0.34, -- deux tours complets, 0,34 s de frappe en plus
	},
} :: { [string]: any }

-------------------------------------------------------------- Les cinq exécutions, quand la nuque est tranchée
-- cles : { secondes, pose, allure }. tours : { axe, début, fin, nombre de tours }. coupes : moments où la lame trace.
local co = M.Coups
-- Trois fins de geste : on repart toujours dans une belle pose.
local FIN1: Pose = { haut = V(20, -20, 0), tete = V(0, 16, 0), brasD = V(0, -46, 62), avantD = V(10, 0, 0), mainD = V(-80, 0, 0), brasG = V(0, 40, -56), avantG = V(14, 0, 0), mainG = V(-80, 0, 0), cuisseD = V(-24, 0, 8), tibiaD = V(-16, 0, 0), cuisseG = V(58, 0, -6), tibiaG = V(-98, 0, 0) }
local FIN2: Pose = { haut = V(-18, 26, 0), tete = V(12, -20, 0), brasD = V(0, 116, 116), avantD = V(28, 0, 0), mainD = V(-70, 0, 0), brasG = V(0, 58, -64), avantG = V(10, 0, 0), mainG = V(-82, 0, 0), cuisseD = V(70, 0, 8), tibiaD = V(-104, 0, 0), cuisseG = V(-18, 0, -8), tibiaG = V(-22, 0, 0) }
local FIN3: Pose = { haut = V(26, 0, 0), tete = V(-6, 0, 0), brasD = V(0, -58, 104), avantD = V(12, 0, 0), mainD = V(-80, 0, 0), brasG = V(0, 58, -104), avantG = V(12, 0, 0), mainG = V(-80, 0, 0), cuisseD = V(-20, 0, 12), tibiaD = V(-38, 0, 0), cuisseG = V(14, 0, -10), tibiaG = V(-70, 0, 0) }
M.Executions = {
	-- 1. Coupe croisée : les lames se croisent dans la nuque puis s'ouvrent en grand.
	{ nom = "execution1", duree = 0.95, cles = { { 0.07, co.croix.impact, "vif" }, { 0.2, co.croix.suite, "frein" }, { 0.46, FIN3, "doux" }, { 0.78, FIN3 } }, coupes = { { 0, 0.22 } } },
	-- 2. Vrille : deux tours sur lui-même, lames tendues.
	{ nom = "execution2", duree = 1, cles = { { 0.08, co.tourbillon.impact, "vif" }, { 0.44, co.tourbillon.impact }, { 0.62, FIN1, "frein" }, { 0.84, FIN1 } }, tours = { { "Y", 0, 0.52, 2 } }, coupes = { { 0, 0.5 } } },
	-- 3. Passage sous le bras : il roule sur le côté, puis remonte en coupant.
	{ nom = "execution3", duree = 1.05, cles = { { 0.12, P.serre, "frein" }, { 0.32, co.remontee.elan, "doux" }, { 0.42, co.remontee.impact, "vif" }, { 0.55, co.remontee.suite, "frein" }, { 0.86, co.remontee.suite } }, tours = { { "Z", 0.02, 0.36, 1 } }, coupes = { { 0, 0.08 }, { 0.32, 0.56 } } },
	-- 4. Piqué depuis le ciel : salto avant, puis les deux lames tombent.
	{ nom = "execution4", duree = 1.05, cles = { { 0.14, P.groupe, "frein" }, { 0.34, co.marteau.elan, "doux" }, { 0.46, co.marteau.impact, "vif" }, { 0.58, co.marteau.suite, "frein" }, { 0.84, FIN2, "doux" } }, tours = { { "X", 0.02, 0.4, -1 } }, coupes = { { 0, 0.08 }, { 0.34, 0.58 } } },
	-- 5. Double coupe en rasant le dos : un aller, un retour.
	{ nom = "execution5", duree = 1, cles = { { 0.05, co.fauche.impact, "vif" }, { 0.16, co.fauche.suite, "frein" }, { 0.3, co.descente.impact, "vif", true }, { 0.44, co.descente.suite, "frein", true }, { 0.66, FIN2, "doux" }, { 0.84, FIN2 } }, tours = { { "Y", 0.12, 0.36, 1 } }, coupes = { { 0, 0.16 }, { 0.2, 0.42 } } },
} :: { any }

-------------------------------------------------------------- Figures : corps entier, pendant le vol
M.Figures = {
	vrille = { duree = 0.55, cles = { { 0.14, P.serre, "doux" }, { 0.4, P.serre }, { 0.55, P.ouvert, "doux" } }, tours = { { "Y", 0, 0.52, 1 } } },
	salto = { duree = 0.6, cles = { { 0.16, P.groupe, "doux" }, { 0.42, P.groupe }, { 0.6, P.ouvert, "doux" } }, tours = { { "X", 0, 0.56, -1 } } },
	saltoArriere = { duree = 0.6, cles = { { 0.16, P.groupe, "doux" }, { 0.4, P.groupe }, { 0.6, P.ouvert, "doux" } }, tours = { { "X", 0, 0.56, 1 } } },
	tonneau = { duree = 0.62, cles = { { 0.18, P.serre, "doux" }, { 0.44, P.ouvert, "doux" }, { 0.62, P.duo, "doux" } }, tours = { { "Z", 0, 0.58, 1 } } },
	bond = { duree = 0.55, cles = { { 0.1, P.groupe, "frein" }, { 0.34, P.groupe }, { 0.55, P.ouvert, "doux" } }, tours = { { "X", 0, 0.5, 1 } } }, -- saut arrière, tour complet
	double = { duree = 0.45, cles = { { 0.12, P.saut, "frein" }, { 0.45, P.ouvert, "doux" } }, tours = { { "Y", 0, 0.42, 1 } } },
	depart = { duree = 0.28, cles = { { 0.06, P.leger, "vif" }, { 0.28, P.gaz1, "frein" } } }, -- fléchi, puis arraché du sol
	roulade = { duree = 0.55, cles = { { 0.08, P.groupe, "frein" }, { 0.4, P.groupe }, { 0.55, P.leger, "doux" } }, tours = { { "X", 0, 0.46, -1 } }, bas = -1.05 },
	heros = { duree = 0.8, cles = { { 0.07, P.heros, "vif" }, { 0.6, P.heros }, { 0.8, P.leger, "doux" } } },
	appui = { duree = 0.42, cles = { { 0.08, P.appui, "vif" }, { 0.42, P.appui } } },
	projete = { duree = 0.75, cles = { { 0.08, P.projete, "vif" }, { 0.5, P.projete }, { 0.75, P.ouvert, "doux" } }, tours = { { "X", 0, 0.7, 1 }, { "Z", 0.05, 0.6, 1 } } },
} :: { [string]: any }

-------------------------------------------------------------- Gestes. haut : seulement le haut du corps, les jambes continuent
M.Gestes = {
	-- Changer de lames en quatre temps : jeter, engager les poignées, sortir les neuves, reprendre la pose.
	recharge = { duree = 1.2, haut = true, cles = {
		{ 0.13, { haut = V(-6, 0, 0), brasD = V(20, 0, 26), avantD = V(52, 0, 0), mainD = V(-20, 0, 0) }, "doux" },
		{ 0.24, { haut = V(10, 0, 0), brasD = V(-6, 0, 74), avantD = V(10, 0, 0), mainD = V(-70, 0, 0) }, "vif" },
		{ 0.5, { haut = V(-14, 0, 0), brasD = V(-46, 0, 12), avantD = V(34, 0, 0), mainD = V(-6, 0, 0) }, "doux" },
		{ 0.66, { haut = V(-20, 0, 0), brasD = V(-54, 0, 9), avantD = V(26, 0, 0), mainD = V(0, 0, 0) }, "vif" },
		{ 0.84, { haut = V(12, 0, 0), brasD = V(26, 0, 48), avantD = V(24, 0, 0), mainD = V(-60, 0, 0) }, "vif" },
		{ 1, { haut = V(4, 0, 0), brasD = V(4, 0, 54), avantD = V(20, 0, 0), mainD = V(-66, 0, 0) }, "frein" },
		{ 1.2, P.garde, "doux" } } },
	-- Tirer une lance avec le bras droit (le gauche est le miroir).
	lance = { duree = 0.55, haut = true, cles = {
		{ 0.07, { haut = V(0, 30, 0), tete = V(0, -20, 0), brasD = V(86, 0, 4), avantD = V(6, 0, 0), mainD = V(-10, 0, 0), brasG = V(-30, 0, -74), avantG = V(24, 0, 0) }, "vif" },
		{ 0.13, { haut = V(20, 14, 0), tete = V(-8, -10, 0), brasD = V(112, 0, 12), avantD = V(38, 0, 0), mainD = V(-10, 0, 0), brasG = V(-48, 0, -82), avantG = V(20, 0, 0) }, "vif" },
		{ 0.32, { haut = V(6, 24, 0), tete = V(0, -18, 0), brasD = V(80, 0, 10), avantD = V(18, 0, 0), brasG = V(-34, 0, -66), avantG = V(26, 0, 0) }, "frein" },
		{ 0.55, P.garde, "doux" } } },
	rechargeLances = { duree = 1.5, haut = true, cles = {
		{ 0.25, { haut = V(-12, -22, 0), brasD = V(-50, 0, 16), avantD = V(40, 0, 0), brasG = V(46, 0, -8), avantG = V(70, 0, 0) }, "doux" },
		{ 0.55, { haut = V(-4, -10, 0), brasD = V(46, 0, 10), avantD = V(84, 0, 0), brasG = V(58, 0, 14), avantG = V(78, 0, 0) }, "doux" },
		{ 0.72, { haut = V(-10, 22, 0), brasG = V(-50, 0, -16), avantG = V(40, 0, 0), brasD = V(46, 0, 8), avantD = V(70, 0, 0) }, "doux" },
		{ 1.02, { haut = V(-4, 10, 0), brasG = V(46, 0, -10), avantG = V(84, 0, 0), brasD = V(58, 0, -14), avantD = V(78, 0, 0) }, "doux" },
		{ 1.22, { haut = V(12, 0, 0), brasD = V(28, 0, 42), avantD = V(64, 0, 0) }, "vif" }, { 1.5, P.garde, "doux" } } },
	-- Passer des lames aux lances, et l'inverse.
	armeLances = { duree = 0.55, haut = true, cles = {
		{ 0.2, { haut = V(-12, 0, 0), brasD = V(-50, 0, 14), avantD = V(30, 0, 0), mainD = V(-6, 0, 0) }, "doux" },
		{ 0.38, { haut = V(8, 0, 0), brasD = V(66, 0, 22), avantD = V(56, 0, 0), mainD = V(-10, 0, 0) }, "vif" }, { 0.55, P.garde, "doux" } } },
	armeLames = { duree = 0.55, haut = true, cles = {
		{ 0.2, { haut = V(-14, 0, 0), brasD = V(-52, 0, 10), avantD = V(26, 0, 0), mainD = V(0, 0, 0) }, "doux" },
		{ 0.36, { haut = V(14, 0, 0), brasD = V(16, 0, 66), avantD = V(14, 0, 0), mainD = V(-72, 0, 0) }, "vif" }, { 0.55, P.garde, "doux" } } },
	-- Ravitaillement : il s'accroupit, dévisse et jette les bonbonnes, emboîte les pleines, tourne la valve, puis charge les lames une par une.
	ravitaillement = { duree = 3, cles = {
		{ 0.26, { racine = V(0, -0.95, 0), haut = V(-26, 0, 0), tete = V(-10, 0, 0), brasD = V(-34, 0, 12), avantD = V(38, 0, 0), mainD = V(-10, 0, 0), cuisseD = V(84, 0, 10), tibiaD = V(-98, 0, 0), piedD = V(14, 0, 0), cuisseG = V(24, 0, -10), tibiaG = V(-96, 0, 0), piedG = V(-30, 0, 0) }, "doux" },
		{ 0.4, { haut = V(-28, 14, 0), brasD = V(-30, 0, 16), avantD = V(44, 0, 0), brasG = V(-38, 0, -8), avantG = V(34, 0, 0) }, "doux" },
		{ 0.54, { haut = V(-28, -14, 0), brasD = V(-38, 0, 8), avantD = V(34, 0, 0), brasG = V(-30, 0, -16), avantG = V(44, 0, 0) }, "doux" },
		{ 0.7, { haut = V(-8, 0, 0), brasD = V(-10, 0, 80), avantD = V(12, 0, 0), brasG = V(-10, 0, -80), avantG = V(12, 0, 0) }, "vif" },
		{ 0.98, { haut = V(-40, 0, 0), brasD = V(62, 0, 14), avantD = V(24, 0, 0), brasG = V(62, 0, -14), avantG = V(24, 0, 0) }, "doux" },
		{ 1.2, { haut = V(-24, 0, 0), brasD = V(-36, 0, 14), avantD = V(38, 0, 0), brasG = V(-36, 0, -14), avantG = V(38, 0, 0) }, "vif" },
		{ 1.35, { haut = V(-26, 10, 0), brasD = V(-32, 0, 18), avantD = V(46, 0, 0), brasG = V(-40, 0, -10), avantG = V(32, 0, 0) }, "doux" },
		{ 1.6, { haut = V(-20, -16, 0), brasD = V(52, 0, 6), avantD = V(56, 0, 0), brasG = V(-34, 0, -12), avantG = V(36, 0, 0) }, "doux" },
		{ 1.75, { haut = V(-26, 6, 0), brasD = V(-46, 0, 10), avantD = V(30, 0, 0), brasG = V(-20, 0, -14), avantG = V(40, 0, 0) }, "vif" },
		{ 1.95, { haut = V(-20, 16, 0), brasG = V(52, 0, -6), avantG = V(56, 0, 0), brasD = V(-34, 0, 12), avantD = V(36, 0, 0) }, "doux" },
		{ 2.08, { haut = V(-26, -6, 0), brasG = V(-46, 0, -10), avantG = V(30, 0, 0), brasD = V(-20, 0, 14), avantD = V(40, 0, 0) }, "vif" },
		{ 2.28, { haut = V(-20, -16, 0), brasD = V(52, 0, 6), avantD = V(56, 0, 0), brasG = V(-34, 0, -12), avantG = V(36, 0, 0) }, "doux" },
		{ 2.4, { haut = V(-26, 6, 0), brasD = V(-46, 0, 10), avantD = V(30, 0, 0) }, "vif" },
		{ 2.62, { racine = V(0, -0.95, 0), haut = V(-14, 0, 0), brasD = V(52, 0, 4), avantD = V(76, 0, 0), brasG = V(56, 0, 6), avantG = V(80, 0, 0), cuisseD = V(84, 0, 10), tibiaD = V(-98, 0, 0), piedD = V(14, 0, 0), cuisseG = V(24, 0, -10), tibiaG = V(-96, 0, 0), piedG = V(-30, 0, 0) }, "doux" },
		{ 3, { racine = V(0, 0, 0), haut = V(4, 0, 0), brasD = V(10, 0, 22), avantD = V(40, 0, 0), mainD = V(-44, 0, 0), cuisseD = V(6, 0, 4), tibiaD = V(-10, 0, 0), piedD = V(0, 0, 0), cuisseG = V(0, 0, -5), tibiaG = V(-6, 0, 0), piedG = V(0, 0, 0) }, "doux" } } },
	-- Attrapé : il frappe la main qui le tient.
	frappeMain = { duree = 0.34, haut = true, cles = {
		{ 0.1, { haut = V(16, 10, 0), brasD = V(138, 0, 12), avantD = V(60, 0, 0), mainD = V(-20, 0, 0) }, "frein" },
		{ 0.19, { haut = V(-20, -10, 0), brasD = V(48, 0, -10), avantD = V(20, 0, 0), mainD = V(-60, 0, 0) }, "vif" }, { 0.34, P.pris, "doux" } } },
	salut = { duree = 2.1, haut = true, cles = {
		-- Le poing droit part sur le côté, puis claque sur le cœur. Le bras gauche reste droit, menton levé.
		{ 0.16, { haut = V(-3, -10, 0), tete = V(-3, 6, 0), brasD = V(18, 10, 46), avantD = V(62, 0, 0), mainD = V(0, 0, 0), brasG = V(-6, 0, -9), avantG = V(4, 0, 0), mainG = V(0, 0, 0) }, "doux" },
		{ 0.3, { haut = V(9, 5, 0), tete = V(5, -4, 0), brasD = V(35, 73, 13), avantD = V(103, 0, 0), mainD = V(0, 0, 0), brasG = V(-8, 0, -6), avantG = V(0, 0, 0), mainG = V(0, 0, 0) }, "vif" },
		{ 0.42, { haut = V(6, 4, 0), tete = V(4, -3, 0), brasD = V(32, 69, 12), avantD = V(96, 0, 0), mainD = V(0, 0, 0), brasG = V(-8, 0, -6), avantG = V(0, 0, 0), mainG = V(0, 0, 0) }, "frein" },
		{ 1.55, { haut = V(7, 4, 0), tete = V(6, -3, 0), brasD = V(33, 70, 12), avantD = V(98, 0, 0), mainD = V(0, 0, 0), brasG = V(-8, 0, -6), avantG = V(0, 0, 0), mainG = V(0, 0, 0) } },
		{ 1.78, { haut = V(-3, 0, 0), tete = V(-4, 0, 0), brasD = V(8, 10, 20), avantD = V(40, 0, 0), mainD = V(-10, 0, 0), brasG = V(-4, 0, -9), avantG = V(10, 0, 0) }, "vif" }, { 2.1, P.repos, "doux" } } },
	-- L'ancien salut : la lame dressée devant le visage.
	salutLame = { duree = 2, haut = true, cles = {
		-- La lame droite dressée devant le visage, puis abaissée d'un coup sec.
		{ 0.24, { haut = V(4, 0, 0), brasD = V(44, 0, -12), avantD = V(116, 0, 0), mainD = V(-78, 0, 0), brasG = V(-8, 0, -14), avantG = V(6, 0, 0), mainG = V(-60, 0, 0) }, "vif" },
		{ 1.25, { haut = V(6, 0, 0), brasD = V(44, 0, -12), avantD = V(118, 0, 0), mainD = V(-80, 0, 0), brasG = V(-8, 0, -14), avantG = V(6, 0, 0), mainG = V(-60, 0, 0) } },
		{ 1.44, { haut = V(-2, -12, 0), brasD = V(6, 0, 62), avantD = V(6, 0, 0), mainD = V(-80, 0, 0), brasG = V(-8, 0, -14), avantG = V(6, 0, 0) }, "vif" }, { 1.7, { haut = V(-2, -12, 0), brasD = V(4, 0, 58), avantD = V(8, 0, 0), mainD = V(-80, 0, 0) } }, { 2, P.garde, "doux" } } },
	-- Sortir les lames : les poignées s'emboîtent sur les fourreaux, puis tout s'ouvre d'un coup.
	degaine = { duree = 1.05, haut = true, cles = {
		{ 0.2, { haut = V(-14, 0, 0), tete = V(-6, 0, 0), brasD = V(-46, 0, 12), avantD = V(34, 0, 0), mainD = V(-6, 0, 0) }, "doux" },
		{ 0.34, { haut = V(-20, 0, 0), tete = V(4, 0, 0), brasD = V(-56, 0, 9), avantD = V(26, 0, 0), mainD = V(0, 0, 0) }, "frein" },
		{ 0.47, { haut = V(14, 0, 0), tete = V(2, 0, 0), brasD = V(30, 0, 58), avantD = V(20, 0, 0), mainD = V(-62, 0, 0) }, "vif" },
		{ 0.62, { haut = V(8, 0, 0), brasD = V(12, 0, 72), avantD = V(12, 0, 0), mainD = V(-72, 0, 0) }, "frein" },
		{ 0.78, { haut = V(6, 0, 0), brasD = V(10, 0, 66), avantD = V(14, 0, 0), mainD = V(-70, 0, 0) } }, { 1.05, P.garde, "doux" } } },
	-- Les ranger : un tour de poignet, les lames retrouvent leur fourreau, un petit déclic.
	rengaine = { duree = 1.25, haut = true, cles = {
		{ 0.22, { haut = V(4, 0, 0), brasD = V(20, 0, 44), avantD = V(52, 0, 0), mainD = V(30, 0, 0) }, "doux" },
		{ 0.5, { haut = V(-10, 0, 0), tete = V(-12, 0, 0), brasD = V(-18, 0, 22), avantD = V(60, 0, 0), mainD = V(-4, 0, 0) }, "doux" },
		{ 0.68, { haut = V(-16, 0, 0), tete = V(-10, 0, 0), brasD = V(-54, 0, 10), avantD = V(28, 0, 0), mainD = V(0, 0, 0) }, "vif" },
		{ 0.86, { haut = V(-14, 0, 0), tete = V(-6, 0, 0), brasD = V(-52, 0, 10), avantD = V(28, 0, 0), mainD = V(0, 0, 0) } }, { 1.25, P.repos, "doux" } } },
	-- Libéré : il tranche les doigts qui le tenaient, un aller et un retour, et s'arrache.
	libere = { duree = 0.8, cles = { { 0.1, co.croix.elan, "frein" }, { 0.2, co.croix.impact, "vif" }, { 0.36, co.croix.suite, "frein" }, { 0.62, FIN3, "doux" }, { 0.8, FIN3 } }, coupes = { { 0.1, 0.38 } } },
	-- Tomber à genoux, la tête basse (défaite).
	genoux = { duree = 60, cles = {
		{ 0.32, { racine = V(0, -0.5, 0), haut = V(-14, 8, 4), tete = V(-10, 0, 0), brasD = V(20, 0, 26), avantD = V(30, 0, 0), mainD = V(-10, 0, 0), brasG = V(8, 0, -22), avantG = V(26, 0, 0), cuisseD = V(40, 0, 6), tibiaD = V(-64, 0, 0), piedD = V(18, 0, 0), cuisseG = V(26, 0, -6), tibiaG = V(-58, 0, 0) }, "doux" },
		{ 0.62, { racine = V(0, -1.62, 0), haut = V(-26, 4, 0), tete = V(-24, 0, 0), brasD = V(22, 0, 14), avantD = V(20, 0, 0), mainD = V(0, 0, 0), brasG = V(16, 0, -14), avantG = V(22, 0, 0), cuisseD = V(8, 0, 9), tibiaD = V(-98, 0, 0), piedD = V(-52, 0, 0), cuisseG = V(8, 0, -9), tibiaG = V(-98, 0, 0), piedG = V(-52, 0, 0) }, "vif" },
		{ 0.95, { racine = V(0, -1.52, 0), haut = V(-14, 2, 0), tete = V(-12, 0, 0), brasD = V(8, 0, 12), avantD = V(16, 0, 0), brasG = V(4, 0, -12), avantG = V(18, 0, 0), cuisseD = V(4, 0, 9), tibiaD = V(-96, 0, 0), piedD = V(-50, 0, 0), cuisseG = V(4, 0, -9), tibiaG = V(-96, 0, 0), piedG = V(-50, 0, 0) }, "frein" },
		{ 1.9, { racine = V(0, -1.64, 0), haut = V(-32, 0, 0), tete = V(-34, 6, 0), brasD = V(26, 0, 9), avantD = V(24, 0, 0), brasG = V(24, 0, -9), avantG = V(26, 0, 0), cuisseD = V(10, 0, 9), tibiaD = V(-100, 0, 0), piedD = V(-52, 0, 0), cuisseG = V(10, 0, -9), tibiaG = V(-100, 0, 0), piedG = V(-52, 0, 0) }, "doux" } } },
	-- Prêts pour plus tard (coéquipier à terre) : celui qui est tombé, celui qui aide, et le moment où il se relève.
	aTerre = { duree = 60, cles = { { 0.5, P.aTerre, "doux" }, { 1.6, { haut = V(-6, 10, 0), tete = V(-20, 14, 0), racine = P.aTerre.racine }, "doux" } } },
	aide = { duree = 2.4, cles = {
		{ 0.35, { racine = V(0, -1.35, 0), haut = V(-28, 0, 0), tete = V(-8, 0, 0), brasD = V(58, 0, 4), avantD = V(28, 0, 0), brasG = V(52, 0, -6), avantG = V(34, 0, 0), cuisseD = V(4, 0, 8), tibiaD = V(-94, 0, 0), piedD = V(-44, 0, 0), cuisseG = V(88, 0, -8), tibiaG = V(-90, 0, 0), piedG = V(4, 0, 0) }, "doux" },
		{ 1.5, { racine = V(0, -1.3, 0), haut = V(-22, 8, 0), brasD = V(64, 0, 0), avantD = V(20, 0, 0), brasG = V(46, 0, -4), avantG = V(44, 0, 0), cuisseD = V(4, 0, 8), tibiaD = V(-94, 0, 0), piedD = V(-44, 0, 0), cuisseG = V(88, 0, -8), tibiaG = V(-90, 0, 0), piedG = V(4, 0, 0) }, "doux" },
		{ 2.05, { racine = V(0, -0.2, 0), haut = V(10, -6, 0), brasD = V(40, 0, 10), avantD = V(60, 0, 0), brasG = V(10, 0, -14), avantG = V(20, 0, 0), cuisseD = V(12, 0, 5), tibiaD = V(-20, 0, 0), piedD = V(8, 0, 0), cuisseG = V(20, 0, -5), tibiaG = V(-24, 0, 0), piedG = V(4, 0, 0) }, "vif" }, { 2.4, { racine = V(0, 0, 0), haut = V(0, 0, 0), brasD = V(6, 0, 12), avantD = V(20, 0, 0), cuisseD = V(0, 0, 3), tibiaD = V(-4, 0, 0), piedD = V(0, 0, 0) }, "doux" } } },
	releve = { duree = 1.5, cles = {
		{ 0.4, { racine = V(0, -1.35, 0), bas = V(0, 0, 0), haut = V(-26, 0, 0), tete = V(4, 0, 0), brasD = V(74, 0, 6), avantD = V(20, 0, 0), brasG = V(20, 0, -20), avantG = V(30, 0, 0), cuisseD = V(84, 0, 6), tibiaD = V(-96, 0, 0), piedD = V(10, 0, 0), cuisseG = V(6, 0, -8), tibiaG = V(-94, 0, 0), piedG = V(-44, 0, 0) }, "frein" },
		{ 0.95, { racine = V(0, -0.35, 0), haut = V(-16, 0, 0), brasD = V(40, 0, 12), avantD = V(44, 0, 0), brasG = V(10, 0, -16), avantG = V(26, 0, 0), cuisseD = V(34, 0, 5), tibiaD = V(-46, 0, 0), piedD = V(12, 0, 0), cuisseG = V(4, 0, -6), tibiaG = V(-34, 0, 0), piedG = V(4, 0, 0) }, "vif" },
		{ 1.5, { racine = V(0, 0, 0), haut = V(4, 0, 0), brasD = V(6, 0, 14), avantD = V(24, 0, 0), brasG = V(6, 0, -14), avantG = V(24, 0, 0), cuisseD = V(0, 0, 4), tibiaD = V(-4, 0, 0), piedD = V(0, 0, 0), cuisseG = V(0, 0, -4), tibiaG = V(-4, 0, 0), piedG = V(0, 0, 0) }, "doux" } } },
	-- Trois attentes, quand on ne bouge plus.
	regarde = { duree = 3, haut = true, cles = {
		{ 0.6, { haut = V(2, 22, 0), tete = V(6, 44, 0), brasD = V(-6, 0, 12), avantD = V(20, 0, 0) }, "doux" }, { 1.2, { haut = V(2, 24, 0), tete = V(10, 48, 0), brasD = V(-6, 0, 12), avantD = V(20, 0, 0) } },
		{ 1.9, { haut = V(2, -22, 0), tete = V(6, -46, 0), brasD = V(-2, 0, 14), avantD = V(24, 0, 0) }, "doux" }, { 2.5, { haut = V(2, -24, 0), tete = V(12, -50, 0), brasD = V(-2, 0, 14), avantD = V(24, 0, 0) } }, { 3, { tete = V(0, 0, 0) }, "doux" } } },
	verifie = { duree = 2.6, haut = true, cles = {
		{ 0.5, { haut = V(-4, 16, 0), tete = V(-10, -12, 0), brasD = V(58, 0, -4), avantD = V(62, 0, 0), mainD = V(-6, 26, 0) }, "doux" }, { 1.1, { haut = V(-4, 16, 0), tete = V(-8, -16, 0), brasD = V(60, 0, -4), avantD = V(60, 0, 0), mainD = V(-20, 60, 0) }, "doux" },
		{ 1.7, { haut = V(-4, 14, 0), tete = V(-10, -10, 0), brasD = V(58, 0, -4), avantD = V(64, 0, 0), mainD = V(-6, -10, 0) }, "doux" }, { 2.6, { tete = V(0, 0, 0) }, "doux" } } },
	ajuste = { duree = 2.4, haut = true, cles = {
		{ 0.45, { haut = V(-6, 0, 0), tete = V(-22, 0, 0), brasD = V(26, 0, -14), avantD = V(104, 0, 0), brasG = V(26, 0, 14), avantG = V(104, 0, 0) }, "doux" }, { 0.8, { haut = V(6, 0, 0), tete = V(-18, 0, 0), brasD = V(14, 0, -10), avantD = V(110, 0, 0), brasG = V(14, 0, 10), avantG = V(110, 0, 0) }, "vif" },
		{ 1.2, { haut = V(-4, 6, 0), tete = V(-22, 8, 0), brasD = V(26, 0, -14), avantD = V(100, 0, 0), brasG = V(24, 0, 12), avantG = V(104, 0, 0) }, "doux" }, { 1.6, { haut = V(4, 0, 0), tete = V(-8, 0, 0), brasD = V(-14, 0, 24), avantD = V(24, 0, 0) }, "doux" }, { 2.4, { tete = V(0, 0, 0) }, "doux" } } },
} :: { [string]: any }

return M
