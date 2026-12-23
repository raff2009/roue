--!strict
-- Tous les noms affichés dans le jeu. Change un texte ici, il change partout.
return {
	Jeu = "VERTIGE", -- nom du jeu, affiché en logo
	SousTitre = "Chasseurs de Colosses", -- ligne sous le logo
	Joueurs = "Voltigeurs", -- nom des soldats
	Escouade = "Escouade", -- nom d'un groupe de joueurs
	Or = "Or", -- monnaie gagnée en jouant
	Cristaux = "Cristaux", -- monnaie rare
	Brume = "la Brume", -- d'où viennent les colosses

	Maps = {
		hautecorde = { nom = "Hautecorde", texte = "La cité en terrasses" }, -- map 1
		piliers = { nom = "Les Piliers", texte = "La forêt suspendue" }, -- map 2
		tourfendue = { nom = "La Tour Fendue", texte = "Les ruines dorées" }, -- map 3
		essai = { nom = "Le Perchoir", texte = "Terrain d'entraînement" }, -- zone d'essai
	},

	Objectifs = {
		elimination = { nom = "Élimination", texte = "Brisez tous les noyaux" }, -- tuer tout le monde
		defense = { nom = "Défense", texte = "Tenez la grande écluse" }, -- protéger un point
		escorte = { nom = "Escorte", texte = "Protégez la nacelle" }, -- accompagner la nacelle
		entrainement = { nom = "Entraînement", texte = "Volez librement" }, -- zone d'essai
		raid = { nom = "Raid", texte = "Abattez le boss" }, -- combat de boss
	},

	Colosses = {
		marcheur = "Marcheur d'argile", -- lent et lourd
		rodeur = "Rôdeur de racines", -- quatre pattes, rapide
		veilleur = "Veilleur de sel", -- bras croisés
		mannequin = "Mannequin", -- cible d'entraînement
	},

	Formes = {
		belier = { nom = "Le Bélier", matiere = "Granit", pouvoir1 = "Poing de quartz", pouvoir2 = "Charge" }, -- forme et boss
		tisseuse = { nom = "La Tisseuse", matiere = "Soie et racines", pouvoir1 = "Enchaînement", pouvoir2 = "Fil tendu" }, -- forme et boss
		fondeur = { nom = "Le Fondeur", matiere = "Fonte en fusion", pouvoir1 = "Blindage", pouvoir2 = "Souffle de forge" }, -- forme et boss
		phare = { nom = "Le Phare", matiere = "Sel et verre", pouvoir1 = "Grande Lueur", pouvoir2 = "Rayon" }, -- forme et boss
		carrier = { nom = "Le Carrier", matiere = "Blocs et chaînes", pouvoir1 = "Arrachage", pouvoir2 = "Fronde" }, -- forme et boss
	},

	Raids = {
		belier = "Attirez-le contre un mur : ses cornes se plantent et le noyau du dos s'ouvre.", -- conseil affiché
		fondeur = "Faites sauter les quatre rivets pour ouvrir la plaque du ventre. Un câble accroché 3 s fond.", -- conseil affiché
		tisseuse = "Elle attrape les câbles : décrochez vite. Son noyau change de place trois fois.", -- conseil affiché
		phare = "Restez à l'abri du rayon et brisez trois noyaux à trois hauteurs.", -- conseil affiché
		carrier = "Tranchez ses trois chaînes pendant qu'il lance ses blocs, puis visez le noyau.", -- conseil affiché
	},

	Raretes = {
		commun = "Commun", -- gris
		rare = "Rare", -- bleu
		epique = "Épique", -- violet
		legendaire = "Légendaire", -- or
		mythique = "Mythique", -- rouge
	},

	Rangs = { C = "Rang C", B = "Rang B", A = "Rang A" }, -- difficultés
}
