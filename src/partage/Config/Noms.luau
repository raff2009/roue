--!strict
-- Tous les noms affichés dans le jeu. Change un texte ici, il change partout.
return {
	Jeu = "VERTIGE", -- nom du jeu, affiché en logo
	SousTitre = "CHASSEURS DE TITANS", -- ligne sous le logo
	Joueurs = "Soldats", -- nom des joueurs
	Escouade = "Escouade", -- nom d'un groupe de joueurs
	Or = "Or", -- monnaie gagnée en jouant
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

	-- Un titan par modèle 3D fourni. pouvoir1 et pouvoir2 : quand un joueur se transforme.
	Titans = {
		assaillant = { nom = "Titan Assaillant", pouvoir1 = "Poing durci", pouvoir2 = "Charge" }, -- rapide au corps à corps
		feminin = { nom = "Titan Féminin", pouvoir1 = "Enchaînement", pouvoir2 = "Bond-coup de pied" }, -- souple
		cuirasse = { nom = "Titan Cuirassé", pouvoir1 = "Blindage", pouvoir2 = "Rugissement" }, -- protégé
		colossal = { nom = "Titan Colossal", pouvoir1 = "Grande explosion", pouvoir2 = "Jet de vapeur" }, -- immense
		bestial = { nom = "Titan Bestial", pouvoir1 = "Rocher", pouvoir2 = "Cri" }, -- longs bras
		marteau = { nom = "Titan Marteau d'armes", pouvoir1 = "Changer d'arme", pouvoir2 = "Attaque spéciale" }, -- armes blanches
		machoire = { nom = "Titan Mâchoire", pouvoir1 = "Bond", pouvoir2 = "Morsure" }, -- petit et rapide
	} :: { [string]: { nom: string, pouvoir1: string, pouvoir2: string } },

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
