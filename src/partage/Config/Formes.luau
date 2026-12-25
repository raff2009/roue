--!strict
-- Tous les réglages des titans jouables : un par sérum. C'est le seul endroit à toucher pour les équilibrer.
-- « modele » est le nom du titan dans Config/Titans. Les noms affichés sont dans Config/Noms.
return {
	Ordre = { "assaillant", "feminin", "cuirasse", "colossal", "bestial", "marteau", "machoire" }, -- ordre d'affichage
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
	SeuilMaisons = 40, -- vitesse à laquelle un titan de 15 m traverse les maisons (un plus grand y arrive en marchant)
	-- Où les joueurs transformés peuvent se frapper entre eux.
	Duel = { essai = true, mission = false, raid = false } :: { [string]: boolean },

	-- Énergie : chaque capacité en coûte, elle revient toute seule.
	Energie = 100, -- réserve
	EnergieRegain = 8, -- retrouvée par seconde
	EnergieGarde = 16, -- perdue quand la garde encaisse un coup de base

	-- Garde (clic droit) : part des dégâts arrêtée.
	Garde = 0.7,
	GardeVitesse = 0.45, -- part de la vitesse gardée derrière sa garde
	Contre = { fenetre = 0.3, degats = 340, attente = 1.2 }, -- Féminin : garder juste avant le coup l'esquive et riposte

	-- Force de chaque coup, 1 = un coup de base.
	Force = {
		direct = 1, crochet = 1.1, uppercut = 1.35, marteau = 1.45, coude = 0.95, genou = 1.1, pied_retourne = 1.35, balayage = 1.2, ecraser = 1.6, balayage_jambe = 1, morsure = 1.5,
		low_kick = 0.95, circulaire = 1.4, sauvage = 1.25, griffe = 0.7, grand_bras = 1.3, epee_droite = 1.15, epee_revers = 1.15, epee_haut = 1.45, masse_large = 1.9, masse_haut = 2.6, coup_pied = 1.4,
	} :: { [string]: number },

	-- coups : clic seul. avant, cote, arriere : clic en avançant, de côté ou en reculant. Chaque liste est un combo qui s'enchaîne.
	Formes = {
		-- Équilibré, le meilleur au poing. Faible : après la rage, il ne peut plus rien faire quelques secondes.
		assaillant = {
			modele = "assaillant", taille = 54, vie = 700, vitesse = 34, course = 62, rythme = 1.08, rarete = "epique", couleur = Color3.fromRGB(255, 190, 92), garde = "garde",
			coups = { "direct", "direct_g", "crochet", "uppercut" }, avant = { "direct_g", "direct", "uppercut_g", "marteau" }, cote = { "crochet", "crochet_g", "uppercut" }, arriere = { "crochet_g", "coude", "uppercut" },
			rage = { "sauvage", "sauvage_g", "crochet", "sauvage_g", "marteau" },
		},
		-- Souple, 30 % plus vite, contre-attaque. Faible : encaisse mal les gros coups.
		feminin = {
			modele = "feminin", taille = 50, vie = 560, vitesse = 44, course = 81, rythme = 1.3, rarete = "epique", couleur = Color3.fromRGB(255, 214, 150), garde = "garde_legere", saut = 0.6,
			coups = { "low_kick", "coude", "circulaire" }, avant = { "genou", "coude_g", "pied_retourne" }, cote = { "low_kick_g", "low_kick", "circulaire_g" }, arriere = { "coude", "balayage_jambe", "pied_retourne" },
		},
		-- Armure et force : il saisit et jette. Faible : lent, et vulnérable une fois l'armure cassée.
		cuirasse = {
			modele = "cuirasse", taille = 54, vie = 760, vitesse = 30, course = 54, rythme = 0.9, rarete = "legendaire", couleur = Color3.fromRGB(255, 168, 70), garde = "garde_armure",
			coups = { "direct", "crochet_g", "marteau" }, avant = { "direct", "direct_g", "uppercut" }, cote = { "crochet", "crochet_g", "coude" }, arriere = { "balayage", "marteau" },
			armure = { points = 520, reduction = 0.75, fissure = 0.55 }, -- points d'armure, part arrêtée tant qu'elle tient, part où les plaques se fissurent
		},
		-- Deux fois plus grand, énormément de vie, coups dévastateurs. Faible : très lent.
		colossal = {
			modele = "colossal", taille = 108, vie = 1900, vitesse = 20, course = 34, rythme = 0.6, rarete = "mythique", couleur = Color3.fromRGB(255, 120, 60), garde = "garde", forceCoup = 1.6,
			coups = { "balayage", "ecraser", "balayage_g" }, avant = { "ecraser", "ecraser_g" }, cote = { "balayage", "balayage_g" }, arriere = { "balayage", "ecraser" },
		},
		-- grimpe : vitesse sur les murs. Frappe de loin et commande les titans. Faible : lent à courir, gêné au corps à corps.
		bestial = {
			modele = "bestial", taille = 54, vie = 680, vitesse = 30, course = 48, rythme = 1, rarete = "legendaire", couleur = Color3.fromRGB(214, 176, 120), garde = "garde", grimpe = 34, allonge = 1.35,
			coups = { "grand_bras", "grand_bras_g", "marteau" }, avant = { "direct", "direct_g", "marteau" }, cote = { "grand_bras", "grand_bras_g" }, arriere = { "crochet", "grand_bras_g" },
		},
		-- Crée ses armes : longue portée, gros dégâts. Faible : sans arme il frappe peu fort, et le marteau est lent.
		marteau = {
			modele = "marteau", taille = 50, vie = 620, vitesse = 32, course = 58, rythme = 1.1, rarete = "legendaire", couleur = Color3.fromRGB(150, 196, 255), garde = "garde", gardeArme = "parade", forceCoup = 0.85,
			coups = { "crochet", "crochet_g", "coup_pied" }, avant = { "direct", "direct_g", "coup_pied" }, cote = { "crochet", "crochet_g" }, arriere = { "coude", "crochet_g" },
			armes = {
				epee = { objet = "arme_epee", longueur = 0.82, coups = { "epee_droite", "epee_revers", "epee_haut" }, avant = { "epee_haut", "epee_revers", "epee_droite" }, cote = { "epee_revers", "epee_droite" }, arriere = { "epee_revers", "epee_haut" } },
				masse = { objet = "arme_marteau", longueur = 0.95, coups = { "masse_large", "masse_haut" }, avant = { "masse_haut" }, cote = { "masse_large" }, arriere = { "masse_large", "masse_haut" } },
			},
		},
		-- Le plus rapide : toits, murs, nuques. Faible : petit, peu de vie.
		machoire = {
			modele = "machoire", taille = 34, vie = 420, vitesse = 50, course = 104, rythme = 1.45, rarete = "epique", couleur = Color3.fromRGB(255, 176, 74), garde = "garde", grimpe = 58, toits = true, quadrupede = true, saut = 1.15,
			coups = { "griffe", "griffe_g", "morsure" }, avant = { "griffe", "griffe_g", "griffe", "morsure" }, cote = { "griffe", "griffe_g" }, arriere = { "griffe_g", "balayage" },
		},
	} :: { [string]: any },

	-- Trois capacités par titan, sur A, E et R. cout : énergie. attente : secondes avant de pouvoir recommencer.
	Capacites = {
		assaillant = {
			A = { nom = "Diamant", icone = "diamant", cout = 30, attente = 16, duree = 9, montee = 0.7, force = 2.4, contreBoss = 0.3 }, -- poings de cristal : cassent armures et murs
			E = { nom = "Rage", icone = "rage", cout = 45, attente = 34, duree = 11, vitesse = 1.35, rythme = 1.4, force = 1.45, fatigue = 3.2 }, -- marques rouges, puis fatigue
			R = { nom = "Charge", icone = "charge", cout = 25, attente = 11, duree = 1.6, vitesse = 118, degats = 260 }, -- à travers les maisons
		},
		cuirasse = {
			A = { nom = "Saisie", icone = "saisie", cout = 20, attente = 8, tenir = 3.2, vitesse = 175, montee = 66, degats = 420, porteur = 0.5 }, -- attrape, puis A encore pour jeter
			E = { nom = "Charge", icone = "charge", cout = 30, attente = 10, duree = 2.1, vitesse = 112, degats = 300 }, -- épaule en avant
			R = { nom = "Blindage", icone = "bouclier", cout = 35, attente = 24, duree = 6, reduction = 0.85, repare = 0.5 }, -- durcit et répare l'armure
		},
		feminin = {
			A = { nom = "Enchainement", icone = "poings", cout = 25, attente = 12, coups = 5, tolerance = 0.16, tempo = 0.46, degats = 130, final = 380, gestes = { "low_kick", "coude", "genou", "balayage_jambe", "pied_retourne" } }, -- cinq coups en rythme
			E = { nom = "Projection", icone = "saisie", cout = 25, attente = 9, degats = 460, sonne = 2.4 }, -- par-dessus l'épaule
			R = { nom = "Bond", icone = "bond", cout = 20, attente = 8, portee = 260, vitesse = 190, degats = 380, rayon = 26 }, -- bond, coup de pied
		},
		colossal = {
			A = { nom = "Vapeur", icone = "vapeur", cout = 35, attente = 16, duree = 5, rayon = 150, degats = 95, pousse = 70 }, -- brûle et repousse tout autour
			E = { nom = "CoupDePied", icone = "pied", cout = 30, attente = 12, degats = 900, rayon = 62, vitesse = 170, montee = 80 }, -- lent, puis dévastateur
			R = { nom = "Explosion", icone = "explosion", cout = 60, attente = 40, charge = 3, rayon = 250, degatsMin = 220, degatsMax = 1600 }, -- libère toute sa chaleur et met fin à la forme
		},
		marteau = {
			A = { nom = "Epee", icone = "epee", cout = 15, attente = 2.5 }, -- rapide, coups larges
			E = { nom = "Masse", icone = "marteau", cout = 15, attente = 2.5 }, -- lent, très gros dégâts
			R = { nom = "Special", icone = "eclair", cout = 40, attente = 13, tour = 420, saut = 820, rayon = 44, portee = 90 }, -- tour complet à l'épée, saut écrasant au marteau
		},
		bestial = {
			A = { nom = "Rocher", icone = "rocher", cout = 30, attente = 9, cailloux = 14, vitesse = 430, ecart = 7, degats = 210, rayon = 13, portee = 900 }, -- garde A appuyé pour viser
			E = { nom = "Cri", icone = "cri", cout = 40, attente = 28, rayon = 260, obeissance = 9, hypnose = 5 }, -- les titans obéissent, un joueur transformé perd le contrôle
			R = { nom = "Fauchage", icone = "tour", cout = 25, attente = 9, degats = 300, rayon = 60, vitesse = 95, montee = 46 }, -- ses longs bras dégagent tout autour
		},
		machoire = {
			A = { nom = "Nuque", icone = "crocs", cout = 30, attente = 9, portee = 170, vitesse = 210, joueur = 0.42, boss = 520 }, -- bondit sur le dos et brise la nuque
			E = { nom = "Detente", icone = "bond", cout = 15, attente = 4, vitesse = 210, duree = 0.42 }, -- élan dans la direction regardée, même en l'air
			R = { nom = "Rafale", icone = "griffes", cout = 25, attente = 9, coups = 6, tempo = 0.13, degats = 85 }, -- six griffes à la suite
		},
	} :: { [string]: { [string]: any } },

	Projection = { rayonChoc = 24, degatsAutres = 220, ausol = 0.9, releve = 1.4, resistance = 0.35 }, -- quand un titan est jeté
}
