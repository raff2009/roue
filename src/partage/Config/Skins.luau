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
--   camo      : (lames) un camouflage de Config/Camouflages, à la place d'un modèle : la lame garde sa forme et prend un motif vivant
--   teintes   : (équipement) les couleurs de l'équipement de base, à la place d'un modèle : { metal = , clair = bonbonnes, cuir = sangles }
--   texte     : une petite phrase
--   titan     : (facultatif) pour réserver le skin à un seul titan, par exemple titan = "colossal"
--
-- POUR AJOUTER UN SKIN : importe le modèle dans ReplicatedStorage > Modeles, copie une ligne, change-la. Fini.
local rgb = Color3.fromRGB
return {
	-- TITANS : réservés au Titan Assaillant. Les autres titans gardent toujours leur vrai corps.
	{ id = "metal", nom = "Titan de métal", categorie = "titan", titan = "assaillant", rarete = "epique", modele = "metal", texte = "Un corps d'acier gris, froid et sans un bruit." },
	{ id = "samourai", nom = "Samouraï", categorie = "titan", titan = "assaillant", rarete = "legendaire", modele = "samourai", texte = "Armure noire et or, casque à cornes. Il salue avant de frapper." },
	{ id = "oni", nom = "Oni de la lune rouge", categorie = "titan", titan = "assaillant", rarete = "legendaire", modele = "oni", texte = "Il ne sort que les nuits où la lune est rouge." },
	{ id = "seraphim", nom = "Séraphin de ruine", categorie = "titan", titan = "assaillant", rarete = "mythique", modele = "seraphim", texte = "Ses ailes blanches sont la dernière chose qu'on voit." },
	{ id = "violet", nom = "Séraphin de l'abîme", categorie = "titan", titan = "assaillant", rarete = "mythique", modele = "violet", texte = "Tombé du ciel, relevé par l'abîme." },

	-- LAMES : des camouflages vivants, dans l'ordre du plus simple au plus rare. La longue lame d'acier et l'équipement complet, eux, sont donnés à tout le monde.
	{ id = "camo_rouge", nom = "Rouge vif", categorie = "lames", rarete = "commun", camo = "rouge", texte = "Un acier trempé dans le rouge." },
	{ id = "camo_bleu", nom = "Bleu nuit", categorie = "lames", rarete = "commun", camo = "bleu", texte = "Bleu comme le ciel juste avant l'aube." },
	{ id = "camo_noir", nom = "Noir mat", categorie = "lames", rarete = "commun", camo = "noir", texte = "Elle ne renvoie presque aucune lumière." },
	{ id = "camo_bronze", nom = "Bronze", categorie = "lames", rarete = "commun", camo = "bronze", texte = "La couleur des vieilles statues du mur." },
	{ id = "camo_militaire", nom = "Camouflage militaire", categorie = "lames", rarete = "rare", camo = "militaire", texte = "Des taches vertes et brunes qui glissent toutes seules." },
	{ id = "camo_verdure", nom = "Verdure", categorie = "lames", rarete = "rare", camo = "verdure", texte = "Des feuilles vivantes et une sève qui remonte la lame." },
	{ id = "camo_damas", nom = "Acier plié", categorie = "lames", rarete = "rare", camo = "damas", texte = "Mille plis de métal qui ondulent." },
	{ id = "camo_eau", nom = "Eau vive", categorie = "lames", rarete = "rare", camo = "eau", texte = "Des reflets de rivière qui dansent." },
	{ id = "camo_givre", nom = "Givre", categorie = "lames", rarete = "epique", camo = "givre", texte = "De la glace taillée, qui s'allume par éclats." },
	{ id = "camo_poison", nom = "Poison", categorie = "lames", rarete = "epique", camo = "poison", texte = "Un liquide vert où montent des bulles." },
	{ id = "camo_cerisier", nom = "Cerisier", categorie = "lames", rarete = "epique", camo = "cerisier", texte = "Des pétales roses qui tombent sans fin." },
	{ id = "camo_eclair", nom = "Électrique", categorie = "lames", rarete = "epique", camo = "eclair", texte = "De vrais arcs électriques, jamais deux fois les mêmes." },
	{ id = "camo_feu", nom = "Feu", categorie = "lames", rarete = "legendaire", camo = "feu", texte = "Des flammes qui montent de la garde à la pointe." },
	{ id = "camo_lave", nom = "Lave", categorie = "lames", rarete = "legendaire", camo = "lave", texte = "Une roche noire, et la lave qui coule dans ses fissures." },
	{ id = "camo_or_vivant", nom = "Or liquide", categorie = "lames", rarete = "legendaire", camo = "or_vivant", texte = "De l'or fondu qui ne refroidit jamais." },
	{ id = "camo_feu_bleu", nom = "Feu bleu", categorie = "lames", rarete = "legendaire", camo = "feu_bleu", texte = "La flamme la plus chaude est bleue." },
	{ id = "camo_galaxie", nom = "Galaxie", categorie = "lames", rarete = "mythique", camo = "galaxie", texte = "Une nébuleuse entière, avec ses étoiles qui scintillent." },
	{ id = "camo_aurore", nom = "Aurore", categorie = "lames", rarete = "mythique", camo = "aurore", texte = "Toutes les couleurs du ciel, en vagues." },
	{ id = "camo_ombre", nom = "Ombre", categorie = "lames", rarete = "mythique", camo = "ombre", texte = "Une fumée noire bordée de violet, qui s'échappe de la lame." },

	-- ÉQUIPEMENT TRIDIMENSIONNEL : l'équipement de tout le monde, dans d'autres couleurs
	{ id = "odm_vert", nom = "Équipement de l'éclaireur", categorie = "equipement", rarete = "commun", teintes = { metal = rgb(92, 106, 84), clair = rgb(150, 156, 140), cuir = rgb(74, 58, 36) }, texte = "Un vert discret, pour les sorties hors du mur." },
	{ id = "odm_noir", nom = "Équipement de nuit", categorie = "equipement", rarete = "rare", teintes = { metal = rgb(40, 42, 48), clair = rgb(86, 90, 100), cuir = rgb(26, 24, 26) }, texte = "Noir de la première à la dernière vis." },
	{ id = "odm_rouge", nom = "Équipement de braise", categorie = "equipement", rarete = "epique", teintes = { metal = rgb(134, 32, 34), clair = rgb(214, 160, 90), cuir = rgb(46, 26, 22) }, texte = "Rouge sombre et cuivre, comme une forge." },
	{ id = "odm_or", nom = "Équipement royal", categorie = "equipement", rarete = "legendaire", teintes = { metal = rgb(214, 164, 62), clair = rgb(246, 236, 210), cuir = rgb(84, 40, 32) }, reflet = 0.18, texte = "Doré à l'or fin, pour les défilés et les victoires." },
	{ id = "odm_cuivre", nom = "Équipement du forgeron", categorie = "equipement", rarete = "commun", teintes = { metal = rgb(150, 92, 54), clair = rgb(206, 150, 104), cuir = rgb(58, 40, 28) }, texte = "Du cuivre battu à la main, chaud comme une forge." },
	{ id = "odm_bleu", nom = "Équipement de la garde", categorie = "equipement", rarete = "rare", teintes = { metal = rgb(38, 72, 140), clair = rgb(196, 206, 224), cuir = rgb(40, 36, 52) }, texte = "Le bleu de ceux qui gardent les portes." },
	{ id = "odm_neige", nom = "Équipement des neiges", categorie = "equipement", rarete = "rare", teintes = { metal = rgb(206, 216, 228), clair = rgb(246, 250, 255), cuir = rgb(118, 124, 138) }, texte = "Blanc comme l'hiver derrière le mur." },
	{ id = "odm_violet", nom = "Équipement du crépuscule", categorie = "equipement", rarete = "epique", teintes = { metal = rgb(92, 48, 150), clair = rgb(206, 176, 240), cuir = rgb(38, 26, 58) }, reflet = 0.08, texte = "La couleur du ciel quand le soleil s'en va." },
	{ id = "odm_emeraude", nom = "Équipement d'émeraude", categorie = "equipement", rarete = "legendaire", teintes = { metal = rgb(18, 132, 92), clair = rgb(236, 206, 122), cuir = rgb(26, 46, 40) }, reflet = 0.16, texte = "Vert profond et or, taillé comme une pierre." },
	{ id = "odm_abime", nom = "Équipement de l'abîme", categorie = "equipement", rarete = "mythique", teintes = { metal = rgb(18, 16, 26), clair = rgb(190, 40, 78), cuir = rgb(70, 14, 34) }, reflet = 0.24, texte = "Noir et rouge. Personne n'a vu qui le portait avant." },

	-- SACS À DOS : aucun modèle fourni pour l'instant. Exemple de ligne à copier :
	-- { id = "voyageur", nom = "Sac du voyageur", categorie = "sac", rarete = "rare", modele = "voyageur", texte = "Il a fait tout le tour du mur." },
} :: { { [string]: any } }
