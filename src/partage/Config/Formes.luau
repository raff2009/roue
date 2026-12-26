--!strict
-- Tous les réglages des titans jouables : un par sérum. C'est le seul endroit à toucher pour les équilibrer.
-- « modele » est le nom du titan dans Config/Titans. Les noms affichés sont dans Config/Noms.
local Colossal = require(script.Parent.ColossalConfig)
local Cap = require(script.Parent.CapacitesConfig)
return {
	Ordre = { "assaillant", "feminin", "cuirasse", "colossal", "bestial", "marteau" }, -- ordre d'affichage
	Duree = 60, -- secondes passées en titan
	JaugeNuques = 5, -- nuques tranchées pour remplir la jauge
	JaugeAide = 0.35, -- part gagnée quand un allié tranche une nuque que tu as aidé à ouvrir
	Espace = 30, -- rayon libre demandé autour de toi, en studs
	Distance = 90, -- recul de la caméra
	Champ = 80, -- champ de vision
	Ejection = 90, -- vitesse vers le haut quand on sort du titan
	Protection = 2, -- secondes sans dégâts après la sortie
	Saut = 0.42, -- hauteur d'un saut, en part de la taille (un titan peut avoir la sienne : « saut »)
	Gravite = 130, -- chute des titans, en studs par seconde au carré

	-- Coups
	Coup = 160, -- dégâts d'un coup de base sur un titan
	CoupBoss = 0.2, -- part de ces dégâts sur un boss
	CoupJoueur = 0.4, -- part de ces dégâts sur un autre joueur transformé
	Nuque = 2.2, -- un coup sur la nuque fait plus mal : c'est le point faible de tous
	Degats = 1.1, -- multiplicateur des dégâts reçus en titan
	RayonCoup = 0.3, -- largeur d'un coup, en part de la taille
	PousseeCoup = 26, -- recul donné aux titans touchés
	SeuilMaisons = 40, -- vitesse à laquelle un titan de 17 m traverse les maisons (un plus grand y arrive en marchant)
	-- Où les joueurs transformés peuvent se frapper entre eux.
	Duel = { essai = true, mission = false, raid = false } :: { [string]: boolean },

	-- Énergie : chaque capacité en coûte, elle revient toute seule.
	Energie = 100, -- réserve
	EnergieRegain = 8, -- retrouvée par seconde
	EnergieGarde = 16, -- perdue quand la garde encaisse un coup de base

	-- Là où tu regardes, c'est là qu'il frappe. Angles de la caméra en degrés (0 = droit devant, négatif = vers le bas).
	Viser = {
		bas = { -14, -34 }, -- à partir du premier angle il baisse son coup, au deuxième il frappe le sol
		haut = { 8, 26 }, -- à partir du premier angle il lève son coup, au deuxième il frappe au-dessus de sa tête
		milieu = 0.7, -- hauteur d'un coup droit devant, en part de sa taille (s'il a une cible : le haut de son corps)
		dessus = 1.14, -- hauteur d'un coup vers le haut, en part de sa taille
		zoneSol = 0.3, -- plus bas que ça : il choisit ses coups « sol »
		zoneHaut = 0.95, -- plus haut que ça : il choisit ses coups « haut »
	},

	-- Garde (clic droit) : part des dégâts arrêtée.
	Garde = 0.7,
	GardeVitesse = 0.45, -- part de la vitesse gardée derrière sa garde
	Contre = { fenetre = 0.3, degats = 340, attente = 1.2 }, -- Féminin : garder juste avant le coup l'esquive et riposte

	-- Force de chaque coup, 1 = un coup de base.
	Force = {
		direct = 1, crochet = 1.1, uppercut = 1.35, marteau = 1.45, coude = 0.95, genou = 1.1, pied_retourne = 1.35, balayage = 1.2, raser = 1.4, ecraser = 1.6, balayage_jambe = 1, morsure = 1.5,
		low_kick = 0.95, circulaire = 1.4, sauvage = 1.25, grand_bras = 1.3, epee_droite = 1.15, epee_revers = 1.15, epee_haut = 1.45, masse_large = 1.9, masse_haut = 2.6, coup_pied = 1.4,
	} :: { [string]: number },

	-- coups : clic seul. avant, cote, arriere : clic en avançant, de côté ou en reculant. sol, haut : quand tu regardes le sol ou le ciel.
	-- Chaque liste est un combo qui s'enchaîne.
	Formes = {
		-- Équilibré, le meilleur au poing. Faible : après la rage, il ne peut plus rien faire quelques secondes.
		assaillant = {
			modele = "assaillant", taille = 51, vie = 700, vitesse = 34, course = 62, rythme = 1.08, rarete = "epique", couleur = Color3.fromRGB(255, 190, 92), garde = "garde",
			coups = { "direct", "direct_g", "crochet", "uppercut" }, avant = { "direct_g", "direct", "uppercut_g", "marteau" }, cote = { "crochet", "crochet_g", "uppercut" }, arriere = { "crochet_g", "coude", "uppercut" },
			sol = { "direct", "direct_g", "marteau" }, haut = { "uppercut", "direct_g", "uppercut_g" },
			rage = { "sauvage", "sauvage_g", "crochet", "sauvage_g", "marteau" },
		},
		-- Souple, 30 % plus vite, contre-attaque. Faible : encaisse mal les gros coups.
		feminin = {
			modele = "feminin", taille = 51, vie = 560, vitesse = 44, course = 81, rythme = 1.3, rarete = "epique", couleur = Color3.fromRGB(255, 214, 150), garde = "garde_legere", saut = 0.6,
			coups = { "direct", "direct_g", "circulaire" }, avant = { "genou", "crochet_g", "pied_retourne" }, cote = { "circulaire_g", "crochet", "circulaire" }, arriere = { "coude", "low_kick", "pied_retourne" },
			sol = { "low_kick", "direct", "balayage_jambe" }, haut = { "circulaire", "uppercut", "circulaire_g" },
		},
		-- Armure et force : il saisit et jette. Faible : lent, et vulnérable une fois l'armure cassée.
		cuirasse = {
			modele = "cuirasse", taille = 51, vie = 760, vitesse = 30, course = 54, rythme = 0.9, rarete = "legendaire", couleur = Color3.fromRGB(255, 168, 70), garde = "garde_armure",
			coups = { "direct", "crochet_g", "marteau" }, avant = { "direct", "direct_g", "uppercut" }, cote = { "crochet", "crochet_g", "coude" }, arriere = { "balayage", "marteau" },
			sol = { "marteau", "direct_g", "ecraser" }, haut = { "uppercut", "uppercut_g", "direct" },
			armure = { points = 520, reduction = 0.75, fissure = 0.55 }, -- points d'armure, part arrêtée tant qu'elle tient, part où les plaques se fissurent
		},
		-- 60 mètres (Config/ColossalConfig), énormément de vie, coups dévastateurs. Faible : très lent.
		colossal = {
			modele = "colossal", taille = Colossal.Taille, vie = 1900, vitesse = 22, course = 38, rythme = 0.58, rarete = "mythique", couleur = Color3.fromRGB(255, 120, 60), garde = "garde", forceCoup = 1.6,
			coups = { "balayage", "direct_g", "balayage_g" }, avant = { "direct", "direct_g" }, cote = { "balayage", "balayage_g" }, arriere = { "balayage", "direct" },
			sol = { "raser", "ecraser", "raser_g" }, haut = { "direct", "direct_g" },
		},
		-- grimpe : vitesse sur les murs. Frappe de loin et commande les titans. Faible : lent à courir, gêné au corps à corps.
		bestial = {
			modele = "bestial", taille = 60, vie = 680, vitesse = 30, course = 48, rythme = 1, rarete = "legendaire", couleur = Color3.fromRGB(214, 176, 120), garde = "garde", grimpe = 34, allonge = 1.35,
			coups = { "grand_bras", "grand_bras_g", "marteau" }, avant = { "direct", "direct_g", "marteau" }, cote = { "grand_bras", "grand_bras_g" }, arriere = { "crochet", "grand_bras_g" },
			sol = { "grand_bras", "grand_bras_g", "marteau" }, haut = { "direct", "uppercut_g", "direct_g" },
		},
		-- Crée ses armes : longue portée, gros dégâts. Faible : sans arme il frappe peu fort, et le marteau est lent.
		marteau = {
			modele = "marteau", taille = 51, vie = 620, vitesse = 32, course = 58, rythme = 1.1, rarete = "legendaire", couleur = Color3.fromRGB(150, 196, 255), garde = "garde", gardeArme = "parade", forceCoup = 0.85,
			coups = { "crochet", "crochet_g", "coup_pied" }, avant = { "direct", "direct_g", "coup_pied" }, cote = { "crochet", "crochet_g" }, arriere = { "coude", "crochet_g" },
			sol = { "marteau", "direct_g", "crochet" }, haut = { "uppercut", "uppercut_g" },
			armes = {
				epee = { longueur = Cap.Arme.Epee.longueur, frappe = 0.68, coups = { "epee_droite", "epee_revers", "epee_haut" }, avant = { "epee_haut", "epee_revers", "epee_droite" }, cote = { "epee_revers", "epee_droite" }, arriere = { "epee_revers", "epee_haut" }, sol = { "epee_haut", "epee_droite", "epee_revers" }, haut = { "epee_droite", "epee_revers" } },
				masse = { longueur = Cap.Arme.Masse.longueur, frappe = 1, coups = { "masse_large", "masse_haut" }, avant = { "masse_haut" }, cote = { "masse_large" }, arriere = { "masse_large", "masse_haut" }, sol = { "masse_haut" }, haut = { "masse_large" } },
			},
		},
	} :: { [string]: any },

	-- Quatre capacités par titan : A, E, R et T. Le joueur en range trois dans les cases 2, 3 et 4 (inventaire, onglet TITANS).
	-- cout : énergie. attente : secondes avant de pouvoir recommencer.
	-- « Onde » : il écrase le sol, tout ce qui est dans le rayon est jeté en arrière (geste : comment il frappe, rythme : vitesse du geste).
	Capacites = {
		assaillant = {
			A = { nom = "Diamant", icone = "diamant", cout = Cap.Durcir.Cout, attente = Cap.Durcir.Attente, duree = Cap.Durcir.Actif, montee = Cap.Durcir.Fin, force = Cap.Durcir.Force, contreBoss = Cap.Durcir.ContreBoss }, -- mains durcies : cassent armures et murs (réglages dans Config/CapacitesConfig)
			E = { nom = "Rage", icone = "rage", cout = 45, attente = 34, duree = 11, vitesse = 1.35, rythme = 1.4, force = 1.45, fatigue = 3.2 }, -- marques rouges, puis fatigue
			R = { nom = "Charge", icone = "charge", cout = 25, attente = 11, duree = 1.6, vitesse = 118, degats = 260 }, -- à travers les maisons
			T = { nom = "Onde", icone = "onde", cout = 30, attente = 12, geste = "marteau", rythme = 1, rayon = 62, degats = 360, vitesse = 80, montee = 42 }, -- ses deux poings écrasent le sol
		},
		cuirasse = {
			A = { nom = "Saisie", icone = "saisie", cout = 20, attente = 8, tenir = 3.2, vitesse = 175, montee = 66, degats = 420, porteur = 0.5 }, -- attrape, puis A encore pour jeter
			E = { nom = "Charge", icone = "charge", cout = 30, attente = 10, duree = 2.1, vitesse = 112, degats = 300 }, -- épaule en avant
			R = { nom = "Blindage", icone = "bouclier", cout = 35, attente = 24, duree = 6, reduction = 0.85, repare = 0.5 }, -- durcit et répare l'armure
			T = { nom = "Onde", icone = "onde", cout = 30, attente = 12, geste = "ecraser", rythme = 1, rayon = 70, degats = 380, vitesse = 70, montee = 48 }, -- son pied fait sauter le sol
		},
		feminin = {
			A = { nom = "Circulaire", icone = "tour", cout = 22, attente = 7, degats = 420, rayon = 46, vitesse = 90, montee = 40 }, -- un tour complet, le talon balaie tout autour
			E = { nom = "Enchainement", icone = "poings", cout = 25, attente = 12, coups = 5, tolerance = 0.16, tempo = 0.46, degats = 130, final = 380, gestes = { "direct", "direct_g", "crochet", "genou", "pied_retourne" } }, -- cinq coups de poing et de pied en rythme
			R = { nom = "Bond", icone = "bond", cout = 20, attente = 8, portee = 260, vitesse = 190, degats = 380, rayon = 26 }, -- bond, coup de pied
			T = { nom = "Projection", icone = "saisie", cout = 25, attente = 9, degats = 460, sonne = 2.4 }, -- par-dessus l'épaule
		},
		colossal = {
			A = { nom = "Vapeur", icone = "vapeur", cout = 35, attente = 16, duree = 5, rayon = 210, degats = 95, pousse = 70 }, -- brûle et repousse tout autour
			E = { nom = "CoupDePied", icone = "pied", cout = 30, attente = 12, degats = 900, rayon = 95, vitesse = 190, montee = 90 }, -- lent, puis dévastateur
			R = { nom = "Explosion", icone = "explosion", cout = 60, attente = 40, charge = 3, rayon = 330, degatsMin = 220, degatsMax = 1600 }, -- libère toute sa chaleur et met fin à la forme
			T = { nom = "Onde", icone = "onde", cout = 25, attente = 9, geste = "ecraser", rythme = 1, rayon = 130, degats = 700, vitesse = 120, montee = 70 }, -- son pied écrase tout un quartier
		},
		marteau = {
			A = { nom = "Epee", icone = "epee", cout = Cap.Arme.Cout, attente = Cap.Arme.Attente }, -- rapide, coups larges (encore la touche : il la range)
			E = { nom = "Masse", icone = "marteau", cout = Cap.Arme.Cout, attente = Cap.Arme.Attente }, -- lent, très gros dégâts (encore la touche : il le range)
			R = { nom = "Special", icone = "eclair", cout = 40, attente = 13, tour = 420, saut = 820, rayon = 44, portee = 90 }, -- tour complet à l'épée, saut écrasant au marteau
			T = { nom = "Pics", icone = "pics", cout = 30, attente = 11, nombre = 9, pas = 0.3, delai = 0.07, rayon = 15, degats = 340, hauteur = 0.5, reste = 2.6 }, -- une ligne de pics blancs sort du sol (pas et hauteur : en part de sa taille)
		},
		bestial = {
			A = { nom = "Rocher", icone = "rocher", cout = Cap.Lancer.Cout, attente = Cap.Lancer.Attente, cailloux = Cap.Lancer.Pierres, vitesse = Cap.Lancer.Vitesse, ecart = Cap.Lancer.Ecart, degats = Cap.Lancer.Degats, rayon = 13, portee = Cap.Lancer.Portee }, -- garde A appuyé pour viser
			E = { nom = "Cri", icone = "cri", cout = 40, attente = 28, rayon = 260, pose = 2.6, obeissance = 14, hypnose = 5 }, -- les titans obéissent, un joueur transformé perd le contrôle ; pose : secondes où il reste planté (le cri, lui, continue)
			R = { nom = "Fauchage", icone = "tour", cout = 25, attente = 9, degats = 300, rayon = 60, vitesse = 95, montee = 46 }, -- ses longs bras dégagent tout autour
			T = { nom = "Onde", icone = "onde", cout = 30, attente = 12, geste = "marteau", rythme = 0.95, rayon = 74, degats = 380, vitesse = 80, montee = 46 }, -- ses deux longs bras écrasent le sol
		},
	} :: { [string]: { [string]: any } },

	Projection = { rayonChoc = 24, degatsAutres = 220, ausol = 0.9, releve = 1.4, resistance = 0.35 }, -- quand un titan est jeté
}
