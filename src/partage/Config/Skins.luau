--!strict
-- LES SKINS. Une ligne par skin, et c'est tout : il apparaît tout seul dans l'inventaire, les coffres et les récompenses.
-- Un skin change seulement l'apparence, jamais la force.
--
--   id        : son nom de code, sans espace ni accent (ne le change plus une fois le jeu publié)
--   nom       : ce que le joueur lit
--   categorie : "titan", "lames", "equipement" (équipement tridimensionnel) ou "sac" (sac à dos)
--   rarete    : "commun", "rare", "epique", "legendaire" ou "mythique"
--   modele    : le nom du modèle 3D, rangé dans ReplicatedStorage > Modeles
--               titan : le modèle porte exactement ce nom, avec un squelette
--               lames : « lame_ » puis ce nom.  équipement : « equipement_ » puis ce nom.  sac : « sac_ » puis ce nom
--   texte     : une petite phrase
--   titan     : (facultatif) pour réserver le skin à un seul titan, par exemple titan = "colossal"
--
-- POUR AJOUTER UN SKIN : importe le modèle dans ReplicatedStorage > Modeles, copie une ligne, change-la. Fini.
return {
	-- TITANS : portables sur n'importe quel titan jouable
	{ id = "metal", nom = "Titan de métal", categorie = "titan", rarete = "epique", modele = "metal", texte = "Un corps d'acier gris, froid et sans un bruit." },
	{ id = "samourai", nom = "Samouraï", categorie = "titan", rarete = "legendaire", modele = "samourai", texte = "Armure noire et or, casque à cornes. Il salue avant de frapper." },
	{ id = "oni", nom = "Oni de la lune rouge", categorie = "titan", rarete = "legendaire", modele = "oni", texte = "Il ne sort que les nuits où la lune est rouge." },
	{ id = "seraphim", nom = "Séraphin de ruine", categorie = "titan", rarete = "mythique", modele = "seraphim", texte = "Ses ailes blanches sont la dernière chose qu'on voit." },
	{ id = "violet", nom = "Séraphin de l'abîme", categorie = "titan", rarete = "mythique", modele = "violet", texte = "Tombé du ciel, relevé par l'abîme." },

	-- LAMES
	{ id = "gunblade", nom = "Lames-pistolets", categorie = "lames", rarete = "epique", modele = "gunblade", texte = "Une crosse, une gâchette, et une très longue lame." },

	-- ÉQUIPEMENT TRIDIMENSIONNEL
	{ id = "odm", nom = "Équipement d'acier clair", categorie = "equipement", rarete = "epique", modele = "odm", texte = "Deux tambours, deux caissons, tout en acier poli." },

	-- SACS À DOS : aucun modèle fourni pour l'instant. Exemple de ligne à copier :
	-- { id = "voyageur", nom = "Sac du voyageur", categorie = "sac", rarete = "rare", modele = "voyageur", texte = "Il a fait tout le tour du mur." },
} :: { { [string]: any } }
