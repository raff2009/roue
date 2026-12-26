--!strict
-- Tous les noms affichés dans le jeu. Change un texte ici, il change partout.
return {
	Jeu = "VERTIGE", -- nom du jeu, affiché en logo
	SousTitre = "CHASSEURS DE TITANS", -- ligne sous le logo
	Joueurs = "Soldats", -- nom des joueurs
	Escouade = "Escouade", -- nom d'un groupe de joueurs
	Or = "Pièces", -- monnaie gagnée en jouant
	Cristaux = "Cristaux", -- monnaie rare
	Region = "EUROPE", -- texte affiché en bas de l'accueil

	Maps = {
		rempart = { nom = "Cité du Rempart", texte = "Canal, église et caserne derrière le mur" }, -- map 1
		foret = { nom = "Forêt Géante", texte = "Des troncs immenses au-dessus du torrent" }, -- map 2
		quartiers = { nom = "Bas-Quartiers", texte = "Rues serrées et toits de toutes les tailles" }, -- map 3
		villehaute = { nom = "Ville-Haute", texte = "Larges avenues et grand palais" }, -- map 4
		chateau = { nom = "Château en Ruine", texte = "Une tour brisée, la lune et des torches" }, -- map 5
		essai = { nom = "Terrain d'entraînement", texte = "Pour apprendre à voler" }, -- zone d'essai
	},
	OrdreMaps = { "rempart", "foret", "quartiers", "villehaute", "chateau" }, -- ordre d'affichage

	Objectifs = {
		elimination = { nom = "Élimination", texte = "Abats tous les titans" }, -- tuer tout le monde
		defense = { nom = "Défense", texte = "Empêche les titans d'atteindre la porte" }, -- protéger la porte
		entrainement = { nom = "Entraînement", texte = "Vole librement" }, -- zone d'essai
		raid = { nom = "Raid", texte = "Abats le boss" }, -- combat de boss
	},

	Types = { normal = "Titan", deviant = "Déviant", boss = "Boss" }, -- familles de titans

	-- Les titans jouables : leur nom, leur point fort, leur point faible, et le nom de leurs capacités (touches A, E et R).
	Titans = {
		assaillant = { nom = "Titan Assaillant", fort = "Le plus complet au poing", faible = "Épuisé après sa rage", A = "Mains durcies", E = "Mode enragé", R = "Charge", T = "Poings au sol" },
		feminin = { nom = "Titan Féminin", fort = "Souple, contre les coups", faible = "Encaisse mal", A = "Pied circulaire", E = "Enchaînement", R = "Bond coup de pied", T = "Projection" },
		cuirasse = { nom = "Titan Cuirassé", fort = "Armure, saisit et jette", faible = "Lent, fragile sans armure", A = "Saisir et jeter", E = "Charge d'épaule", R = "Blindage", T = "Pied au sol" },
		colossal = { nom = "Titan Colossal", fort = "Immense, dévaste tout", faible = "Très lent", A = "Vapeur brûlante", E = "Coup de pied", R = "Grande explosion", T = "Pied au sol" },
		bestial = { nom = "Titan Bestial", fort = "Frappe de loin, commande", faible = "Lent à la course", A = "Pluie de rochers", E = "Cri", R = "Grand fauchage", T = "Poings au sol" },
		marteau = { nom = "Titan Marteau d'armes", fort = "Crée ses armes", faible = "Faible les mains vides", A = "Épée", E = "Grand marteau", R = "Attaque spéciale", T = "Pics du sol" },
	} :: { [string]: any },

	-- Ce que fait chaque capacité, en une phrase (inventaire, onglet TITANS).
	Capacites = {
		assaillant = { A = "Ses mains deviennent dures comme du diamant : ses poings cassent les armures.", E = "Il frappe plus vite et plus fort, puis il se fatigue.", R = "Il fonce tête baissée, à travers les maisons.", T = "Ses deux poings écrasent le sol : tout vole autour de lui." },
		feminin = { A = "Un tour complet : son pied balaie tout ce qui l'entoure.", E = "Cinq coups de poing et de pied. Clique en rythme pour le dernier.", R = "Elle bondit là où tu vises, le pied en avant.", T = "Elle attrape un titan et le jette par-dessus son épaule." },
		cuirasse = { A = "Il attrape un titan. Appuie encore pour le lancer.", E = "L'épaule en avant, il renverse tout sur son passage.", R = "Son armure durcit et se répare.", T = "Son pied fait sauter le sol : tout vole autour de lui." },
		colossal = { A = "Une fumée brûlante sort de son corps et repousse tout.", E = "Un coup de pied énorme, qui ouvre le sol devant lui.", R = "Il libère toute sa chaleur d'un coup. Il redevient humain après.", T = "Son pied écrase tout un quartier." },
		bestial = { A = "Il arrache un rocher, le broie, et le lance en pluie de pierres. Très loin.", E = "Son cri commande les titans et trouble la vue des autres.", R = "Ses longs bras dégagent tout autour de lui.", T = "Ses deux longs bras écrasent le sol." },
		marteau = { A = "Une épée blanche se forme dans sa main. Encore la touche : il la range.", E = "Un grand marteau se forme dans sa main. Encore la touche : il le range.", R = "Avec l'épée : un tour complet. Avec le marteau : un saut écrasant.", T = "Une ligne de pics blancs sort du sol devant lui." },
	} :: { [string]: { [string]: string } },

	Raids = {
		assaillant = "Il enchaîne les coups de poing. Sous 30 % de vie, il enrage : tourne autour de lui.", -- conseil affiché
		cuirasse = "Tes lames rebondissent. Casse les articulations pour ouvrir sa nuque.", -- conseil affiché
		feminin = "Elle protège sa nuque et attrape les câbles : décroche à temps.", -- conseil affiché
		colossal = "Il dépasse le mur. Sa vapeur te repousse : frappe entre deux jets.", -- conseil affiché
	} :: { [string]: string },

	Raretes = {
		commun = "Commun", -- gris
		rare = "Rare", -- bleu
		epique = "Épique", -- violet
		legendaire = "Légendaire", -- or
		mythique = "Mythique", -- rouge
	} :: { [string]: string },

	Rangs = { C = "Rang C", B = "Rang B", A = "Rang A" } :: { [string]: string }, -- difficultés
}
