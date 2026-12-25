--!strict
-- TOUT CE QUI SE GAGNE ET S'ACHÈTE est dans ce fichier : objets, prix, potions, packs en Robux, pass de combat, quêtes.
-- LES PRIX SONT PROVISOIRES : change les nombres comme tu veux.
-- LES NUMÉROS DE PRODUITS (« produit = 0 ») sont à remplir avec ceux que tu crées sur le site Roblox. 0 = pas encore créé.
local rgb = Color3.fromRGB
local M = Enum.Material
local C = {}

C.Raretes = { "commun", "rare", "epique", "legendaire", "mythique" } -- de la plus simple à la plus rare
C.Couleurs = {
	commun = rgb(168, 172, 180), -- gris acier
	rare = rgb(92, 154, 214), -- bleu
	epique = rgb(168, 112, 214), -- violet
	legendaire = rgb(232, 168, 72), -- or
	mythique = rgb(230, 88, 76), -- rouge braise
} :: { [string]: Color3 }

-- OBJETS. type : lames, reservoir, bobine (petit bonus, à gagner en jouant, jamais en vente),
-- cape, tenue, skin_lames, skin_equipement, skin_titan (apparence seulement) et potion.
-- or_ ou cristaux : prix. produit et robux : objet vendu seulement en Robux. exclusif : seulement dans le pass ou la boutique.
C.Objets = {
	-- Équipement qui donne un petit bonus
	lames_fer = { nom = "Lames de fer", type = "lames", rarete = "commun", effet = 0.05, texte = "Le modèle réglementaire. Simple et solide." }, -- +5 % de solidité
	reservoir_fonte = { nom = "Réservoir de fonte", type = "reservoir", rarete = "commun", effet = 0.04, texte = "Lourd, mais il ne fuit jamais." }, -- +4 % de gaz
	bobine_chanvre = { nom = "Bobine de chanvre", type = "bobine", rarete = "commun", effet = 0.02, texte = "Une corde de réserve, un peu plus longue." }, -- +2 % de portée
	lames_bleuies = { nom = "Lames bleuies", type = "lames", rarete = "rare", effet = 0.12, texte = "Un acier bleui au feu, qui s'use moins vite." }, -- +12 % de solidité
	reservoir_laiton = { nom = "Réservoir de laiton", type = "reservoir", rarete = "rare", effet = 0.08, texte = "Ses joints de cuivre gardent mieux la pression." }, -- +8 % de gaz
	bobine_acier = { nom = "Bobine d'acier", type = "bobine", rarete = "rare", effet = 0.04, texte = "Un câble tressé plus fin, donc plus long." }, -- +4 % de portée
	lames_trempees = { nom = "Lames trempées", type = "lames", rarete = "epique", effet = 0.20, texte = "Trempées trois fois. Elles chantent en coupant." }, -- +20 % de solidité
	reservoir_double = { nom = "Réservoir jumelé", type = "reservoir", rarete = "epique", effet = 0.13, texte = "Deux chambres au lieu d'une." }, -- +13 % de gaz
	lames_vigie = { nom = "Lames de la Vigie", type = "lames", rarete = "legendaire", effet = 0.32, texte = "Forgées pour ceux qui veillent en haut du mur." }, -- +32 % de solidité
	reservoir_souffle = { nom = "Réservoir Grand Souffle", type = "reservoir", rarete = "legendaire", effet = 0.20, texte = "Assez de gaz pour traverser la ville." }, -- +20 % de gaz
	bobine_fine = { nom = "Bobine de fil d'acier fin", type = "bobine", rarete = "legendaire", effet = 0.08, texte = "Le fil le plus long jamais tiré." }, -- +8 % de portée
	lames_vertige = { nom = "Lames du Vertige", type = "lames", rarete = "mythique", effet = 0.45, texte = "Personne ne sait qui les a forgées." }, -- +45 % de solidité

	-- Capes : seulement la couleur
	cape_suie = { nom = "Cape de suie", type = "cape", rarete = "commun", couleur = rgb(62, 62, 70), or_ = 300, texte = "La cape des nouvelles recrues." },
	cape_canal = { nom = "Cape du canal", type = "cape", rarete = "rare", couleur = rgb(44, 92, 120), or_ = 900, texte = "Teinte au bleu des lavandières." },
	cape_pourpre = { nom = "Cape pourpre", type = "cape", rarete = "epique", couleur = rgb(122, 56, 104), or_ = 2800, texte = "Offerte aux soldats décorés." },
	cape_doree = { nom = "Cape du couchant", type = "cape", rarete = "legendaire", couleur = rgb(196, 126, 48), cristaux = 220, texte = "Elle prend la lumière du soir." },
	cape_braise = { nom = "Cape de braise", type = "cape", rarete = "mythique", couleur = rgb(176, 44, 36), cristaux = 600, texte = "On la voit de l'autre bout de la ville." },

	-- Tenues. veste, pantalon, bottes, gants : couleurs. pieces : ce qui s'ajoute (col, epaulieres, manteau, plastron, brassard, capuche, echarpe).
	tenue_recrue = { nom = "Uniforme de recrue", type = "tenue", rarete = "commun", or_ = 500, texte = "Veste de cuir court et pantalon clair.",
		look = { veste = rgb(126, 88, 56), pantalon = rgb(214, 204, 182), bottes = rgb(70, 46, 34), gants = rgb(92, 62, 42), accent = rgb(196, 176, 138), pieces = { "col" } } },
	tenue_atelier = { nom = "Tablier de forge", type = "tenue", rarete = "commun", or_ = 600, texte = "Pour ceux qui réparent leur équipement eux-mêmes.",
		look = { veste = rgb(150, 138, 118), pantalon = rgb(74, 70, 72), bottes = rgb(48, 40, 38), gants = rgb(112, 74, 44), accent = rgb(96, 62, 40), pieces = { "plastron" } } },
	tenue_eclaireur = { nom = "Éclaireur des toits", type = "tenue", rarete = "rare", or_ = 1400, texte = "Vert armée, léger, fait pour courir sur les tuiles.",
		look = { veste = rgb(72, 88, 60), pantalon = rgb(196, 186, 160), bottes = rgb(58, 42, 34), gants = rgb(66, 52, 40), accent = rgb(168, 148, 98), pieces = { "col", "echarpe" } } },
	tenue_garde = { nom = "Garde du Rempart", type = "tenue", rarete = "rare", or_ = 1600, texte = "La tenue des soldats de la grande porte.",
		look = { veste = rgb(52, 62, 84), pantalon = rgb(88, 92, 104), bottes = rgb(34, 34, 40), gants = rgb(44, 46, 54), accent = rgb(186, 190, 198), pieces = { "col", "epaulieres" }, metal = true } },
	tenue_chirurgien = { nom = "Manteau du médecin", type = "tenue", rarete = "epique", or_ = 4200, texte = "Il a vu plus de batailles que n'importe qui.",
		look = { veste = rgb(222, 216, 204), pantalon = rgb(62, 58, 62), bottes = rgb(40, 34, 34), gants = rgb(120, 44, 40), accent = rgb(150, 48, 42), pieces = { "col", "manteau", "brassard" } } },
	tenue_nuit = { nom = "Rôdeur de nuit", type = "tenue", rarete = "epique", or_ = 4600, texte = "Tout en noir, la capuche rabattue.",
		look = { veste = rgb(34, 36, 44), pantalon = rgb(28, 30, 36), bottes = rgb(20, 20, 24), gants = rgb(24, 24, 30), accent = rgb(92, 104, 132), pieces = { "capuche", "echarpe" } } },
	tenue_officier = { nom = "Officier du Couchant", type = "tenue", rarete = "legendaire", cristaux = 320, texte = "Noir et or, avec le long manteau des officiers.",
		look = { veste = rgb(36, 32, 34), pantalon = rgb(208, 196, 170), bottes = rgb(26, 22, 24), gants = rgb(236, 230, 216), accent = rgb(214, 164, 76), pieces = { "col", "epaulieres", "manteau" }, metal = true } },
	tenue_acier = { nom = "Garde de fer", type = "tenue", rarete = "legendaire", cristaux = 360, texte = "Des plaques d'acier posées sur le cuir.",
		look = { veste = rgb(92, 96, 104), pantalon = rgb(58, 52, 50), bottes = rgb(74, 78, 86), gants = rgb(92, 96, 104), accent = rgb(198, 204, 214), pieces = { "plastron", "epaulieres", "col" }, metal = true } },
	tenue_spectre = { nom = "Spectre de brume", type = "tenue", rarete = "mythique", cristaux = 850, texte = "On dit que sa brume ne le quitte jamais.",
		look = { veste = rgb(196, 206, 214), pantalon = rgb(120, 130, 142), bottes = rgb(84, 92, 104), gants = rgb(214, 222, 230), accent = rgb(150, 214, 236), pieces = { "capuche", "manteau", "epaulieres" }, lueur = rgb(150, 220, 244) } },
	tenue_corbeau = { nom = "Corbeau de guerre", type = "tenue", rarete = "legendaire", exclusif = true, produit = 0, robux = 399, texte = "Exclusive à la boutique. Plumes noires sur les épaules.",
		look = { veste = rgb(26, 26, 32), pantalon = rgb(44, 40, 48), bottes = rgb(18, 18, 22), gants = rgb(30, 28, 34), accent = rgb(148, 34, 40), pieces = { "plumes", "manteau", "col" }, lueur = rgb(190, 40, 46) } },

	-- Skins de lames : lame, lame2 (segments), fil (tranchant), lueur (traînée)
	lame_bronze = { nom = "Lames de bronze", type = "skin_lames", rarete = "commun", or_ = 450, texte = "Un reflet chaud, comme un vieux canon.", look = { lame = rgb(176, 128, 78), lame2 = rgb(138, 96, 58), fil = rgb(236, 198, 140) } },
	lame_cobalt = { nom = "Lames cobalt", type = "skin_lames", rarete = "rare", or_ = 1300, texte = "Un acier bleu profond.", look = { lame = rgb(62, 98, 156), lame2 = rgb(42, 68, 116), fil = rgb(150, 200, 250), lueur = rgb(120, 180, 250) } },
	lame_mousse = { nom = "Lames de la forêt", type = "skin_lames", rarete = "rare", or_ = 1300, texte = "Patinées de vert par les années.", look = { lame = rgb(94, 128, 96), lame2 = rgb(66, 94, 70), fil = rgb(190, 226, 176), lueur = rgb(170, 226, 150) } },
	lame_obsidienne = { nom = "Lames d'obsidienne", type = "skin_lames", rarete = "epique", or_ = 4000, texte = "Du verre noir. Le tranchant luit en violet.", look = { lame = rgb(34, 30, 42), lame2 = rgb(22, 20, 30), fil = rgb(176, 120, 236), matiere = M.Glass, lueur = rgb(180, 120, 240) } },
	lame_soleil = { nom = "Lames du soleil", type = "skin_lames", rarete = "legendaire", cristaux = 280, texte = "Elles gardent la chaleur du midi.", look = { lame = rgb(232, 178, 82), lame2 = rgb(196, 136, 52), fil = rgb(255, 236, 170), lueur = rgb(255, 206, 110) } },
	lame_tempete = { nom = "Lames de tempête", type = "skin_lames", rarete = "mythique", cristaux = 750, texte = "Un éclair enfermé dans l'acier.", look = { lame = rgb(120, 190, 236), lame2 = rgb(74, 130, 190), fil = rgb(230, 250, 255), matiere = M.Neon, lueur = rgb(140, 220, 255) } },
	lame_rubis = { nom = "Lames rubis", type = "skin_lames", rarete = "legendaire", exclusif = true, produit = 0, robux = 249, texte = "Exclusives à la boutique. Taillées dans une pierre rouge.", look = { lame = rgb(176, 36, 48), lame2 = rgb(120, 22, 34), fil = rgb(255, 150, 150), matiere = M.Glass, lueur = rgb(255, 80, 90) } },

	-- Skins de l'équipement tridimensionnel
	equip_noir = { nom = "Cuir noir", type = "skin_equipement", rarete = "commun", or_ = 450, texte = "Discret, ciré de près.", look = { cuir = rgb(36, 32, 32), metal = rgb(96, 98, 104) } },
	equip_laiton = { nom = "Mécanisme de laiton", type = "skin_equipement", rarete = "rare", or_ = 1500, texte = "Poli par des années de service.", look = { metal = rgb(176, 136, 76), sombre = rgb(74, 54, 34), clair = rgb(226, 188, 118), laiton = rgb(232, 196, 120) } },
	equip_vert = { nom = "Mécanisme des éclaireurs", type = "skin_equipement", rarete = "rare", or_ = 1500, texte = "Peint aux couleurs de la forêt.", look = { metal = rgb(74, 92, 66), sombre = rgb(34, 42, 32), clair = rgb(150, 168, 128), cuir = rgb(70, 56, 38) } },
	equip_nuit = { nom = "Mécanisme de nuit", type = "skin_equipement", rarete = "epique", or_ = 4400, texte = "Acier bleu nuit et filets d'argent.", look = { metal = rgb(48, 54, 82), sombre = rgb(20, 22, 36), clair = rgb(176, 188, 220), cuir = rgb(34, 34, 48), laiton = rgb(150, 164, 206) } },
	equip_or = { nom = "Mécanisme royal", type = "skin_equipement", rarete = "legendaire", cristaux = 300, texte = "Or et ivoire. Réservé aux parades, en principe.", look = { metal = rgb(214, 172, 84), sombre = rgb(92, 64, 30), clair = rgb(248, 232, 190), cuir = rgb(236, 226, 204), laiton = rgb(255, 214, 120) } },
	equip_braise = { nom = "Mécanisme de braise", type = "skin_equipement", rarete = "mythique", cristaux = 800, texte = "Le métal rougeoie à chaque jet de gaz.", look = { metal = rgb(64, 40, 38), sombre = rgb(26, 18, 20), clair = rgb(255, 132, 70), cuir = rgb(40, 26, 26), laiton = rgb(255, 104, 48), lueur = rgb(255, 120, 60) } },
	equip_saison1 = { nom = "Mécanisme des Braises", type = "skin_equipement", rarete = "epique", exclusif = true, texte = "Pass de combat, saison 1.", look = { metal = rgb(86, 50, 42), sombre = rgb(34, 24, 24), clair = rgb(236, 150, 90), cuir = rgb(74, 34, 28), laiton = rgb(240, 160, 80) } },
	equip_cendre = { nom = "Mécanisme de cendre", type = "skin_equipement", rarete = "legendaire", exclusif = true, texte = "Pass de combat, saison 1.", look = { metal = rgb(150, 146, 144), sombre = rgb(58, 54, 54), clair = rgb(255, 190, 130), cuir = rgb(92, 84, 80), laiton = rgb(255, 150, 80), lueur = rgb(255, 170, 110) } },

	-- Skins de titan. titan : lequel. lueur : aura autour de lui. teinte : couleur ajoutée à ses muscles et à sa rage.
	-- peinture : ses nouvelles couleurs, de l'endroit le plus sombre de sa peau (0) au plus clair (1). braises : ce qui brille tout seul, du début au plein éclat.
	titan_assaillant_cendre = { nom = "Assaillant de cendre", type = "skin_titan", titan = "assaillant", rarete = "epique", or_ = 6000, texte = "La peau grise, des braises dans le souffle.", look = { teinte = rgb(150, 146, 150), lueur = rgb(255, 140, 70), peinture = { { t = 0, c = rgb(12, 11, 13) }, { t = 0.35, c = rgb(62, 58, 62) }, { t = 0.7, c = rgb(138, 132, 136) }, { t = 1, c = rgb(212, 206, 206) } } } },
	titan_feminin_ivoire = { nom = "Féminin d'ivoire", type = "skin_titan", titan = "feminin", rarete = "epique", or_ = 6000, texte = "Pâle comme une statue.", look = { teinte = rgb(255, 246, 224), lueur = rgb(255, 230, 170), peinture = { { t = 0, c = rgb(44, 36, 30) }, { t = 0.4, c = rgb(170, 150, 126) }, { t = 0.7, c = rgb(232, 218, 194) }, { t = 1, c = rgb(255, 252, 242) } } } },
	titan_cuirasse_or = { nom = "Cuirassé d'or", type = "skin_titan", titan = "cuirasse", rarete = "legendaire", cristaux = 450, texte = "Une armure de roi.", look = { teinte = rgb(255, 208, 110), lueur = rgb(255, 214, 120), peinture = { { t = 0, c = rgb(34, 18, 6) }, { t = 0.4, c = rgb(168, 112, 28) }, { t = 0.7, c = rgb(246, 200, 88) }, { t = 1, c = rgb(255, 240, 176) } } } },
	titan_bestial_neige = { nom = "Bestial des neiges", type = "skin_titan", titan = "bestial", rarete = "legendaire", cristaux = 450, texte = "Il vient de loin au nord.", look = { teinte = rgb(226, 236, 250), lueur = rgb(190, 226, 255), peinture = { { t = 0, c = rgb(52, 66, 92) }, { t = 0.1, c = rgb(168, 186, 212) }, { t = 0.3, c = rgb(224, 234, 247) }, { t = 1, c = rgb(255, 255, 255) } } } },
	titan_marteau_obsidienne = { nom = "Marteau d'obsidienne", type = "skin_titan", titan = "marteau", rarete = "legendaire", cristaux = 450, texte = "Ses armes ont la couleur de la nuit.", look = { teinte = rgb(108, 92, 142), lueur = rgb(170, 110, 240), peinture = { { t = 0, c = rgb(6, 4, 12) }, { t = 0.45, c = rgb(46, 34, 72) }, { t = 0.8, c = rgb(118, 92, 170) }, { t = 1, c = rgb(206, 178, 255) } } } },
	titan_machoire_jade = { nom = "Mâchoire de jade", type = "skin_titan", titan = "machoire", rarete = "epique", or_ = 6000, texte = "Des griffes vertes, un éclair dans la nuit.", look = { teinte = rgb(142, 206, 156), lueur = rgb(120, 236, 160), peinture = { { t = 0, c = rgb(6, 20, 14) }, { t = 0.45, c = rgb(38, 106, 72) }, { t = 0.8, c = rgb(118, 196, 142) }, { t = 1, c = rgb(222, 255, 226) } } } },
	titan_assaillant_braise = { nom = "Assaillant de braise", type = "skin_titan", titan = "assaillant", rarete = "legendaire", exclusif = true, texte = "Pass de combat, saison 1.", look = { teinte = rgb(232, 120, 92), lueur = rgb(255, 104, 48), peinture = { { t = 0, c = rgb(10, 5, 5) }, { t = 0.4, c = rgb(84, 22, 14) }, { t = 0.7, c = rgb(198, 66, 26) }, { t = 1, c = rgb(255, 196, 104) } } } },
	titan_colossal_volcan = { nom = "Colossal du volcan", type = "skin_titan", titan = "colossal", rarete = "mythique", exclusif = true, texte = "Pass de combat, dernier niveau de la saison 1.", look = { teinte = rgb(196, 74, 52), lueur = rgb(255, 96, 40), peinture = { { t = 0, c = rgb(6, 5, 6) }, { t = 0.42, c = rgb(48, 36, 36) }, { t = 0.6, c = rgb(150, 44, 16) }, { t = 0.8, c = rgb(255, 122, 32) }, { t = 1, c = rgb(255, 214, 110) } }, braises = { 0.62, 0.8 } } },
	titan_colossal_givre = { nom = "Colossal de givre", type = "skin_titan", titan = "colossal", rarete = "mythique", cristaux = 950, texte = "Sa vapeur gèle au lieu de brûler.", look = { teinte = rgb(168, 210, 240), lueur = rgb(150, 220, 255), peinture = { { t = 0, c = rgb(8, 22, 48) }, { t = 0.35, c = rgb(56, 120, 184) }, { t = 0.6, c = rgb(138, 200, 240) }, { t = 1, c = rgb(246, 253, 255) } } } },

	-- Potions. effet : "xp" ou "or_". minutes : durée. Deux potions pareilles additionnent leur durée.
	potion_xp_15 = { nom = "Potion d'expérience", type = "potion", rarete = "commun", gain = "xp", minutes = 15, or_ = 300, texte = "XP doublée pendant 15 minutes de jeu.", couleur = rgb(96, 190, 236) },
	potion_xp_30 = { nom = "Grande potion d'expérience", type = "potion", rarete = "rare", gain = "xp", minutes = 30, or_ = 550, texte = "XP doublée pendant 30 minutes de jeu.", couleur = rgb(96, 190, 236) },
	potion_xp_60 = { nom = "Flacon d'expérience", type = "potion", rarete = "epique", gain = "xp", minutes = 60, cristaux = 45, texte = "XP doublée pendant 1 heure de jeu.", couleur = rgb(96, 190, 236) },
	potion_or_15 = { nom = "Potion d'or", type = "potion", rarete = "commun", gain = "or_", minutes = 15, or_ = 300, texte = "Or doublé pendant 15 minutes de jeu.", couleur = rgb(240, 190, 84) },
	potion_or_30 = { nom = "Grande potion d'or", type = "potion", rarete = "rare", gain = "or_", minutes = 30, or_ = 550, texte = "Or doublé pendant 30 minutes de jeu.", couleur = rgb(240, 190, 84) },
	potion_or_60 = { nom = "Flacon d'or", type = "potion", rarete = "epique", gain = "or_", minutes = 60, cristaux = 45, texte = "Or doublé pendant 1 heure de jeu.", couleur = rgb(240, 190, 84) },
} :: { [string]: any }

C.PrixDoublon = { commun = 20, rare = 60, epique = 180, legendaire = 500, mythique = 1500 } :: { [string]: number } -- or donné pour un objet déjà possédé
C.MultiplicateurPotion = 2 -- une potion active multiplie par 2
C.PotionMax = 24 -- heures de potion au plus en réserve active

-- PACKS EN ROBUX. or_ ou cristaux : ce que le joueur reçoit. robux : prix affiché tant que le produit n'est pas créé.
C.Packs = {
	{ id = "or_1", nom = "Bourse d'or", or_ = 500, robux = 49, produit = 0 },
	{ id = "or_2", nom = "Sacoche d'or", or_ = 1600, robux = 129, produit = 0 },
	{ id = "or_3", nom = "Coffret d'or", or_ = 4200, robux = 299, produit = 0 },
	{ id = "or_4", nom = "Coffre d'or", or_ = 10000, robux = 649, produit = 0 },
	{ id = "or_5", nom = "Trésor du mur", or_ = 30000, robux = 1599, produit = 0 },
	{ id = "cristaux_1", nom = "Éclats de cristal", cristaux = 40, robux = 49, produit = 0 },
	{ id = "cristaux_2", nom = "Poignée de cristaux", cristaux = 125, robux = 129, produit = 0 },
	{ id = "cristaux_3", nom = "Grappe de cristaux", cristaux = 330, robux = 299, produit = 0 },
	{ id = "cristaux_4", nom = "Géode", cristaux = 820, robux = 649, produit = 0 },
	{ id = "cristaux_5", nom = "Filon de cristal", cristaux = 2500, robux = 1599, produit = 0 },
} :: { any }
C.AchatsTestDansStudio = true -- dans Studio, un produit qui n'existe pas encore est offert, pour essayer

-- À LA UNE : les offres mises en avant. remise : 0.2 = 20 % moins cher (seulement ici, et seulement pour l'or et les cristaux).
C.ALaUne = {
	{ objet = "tenue_officier", remise = 0.2 },
	{ objet = "titan_colossal_givre", remise = 0.1 },
	{ pass = true },
	{ objet = "tenue_corbeau" },
	{ objet = "lame_tempete", remise = 0.15 },
	{ pack = "cristaux_3" },
} :: { any }

-- PASS DE COMBAT. Une saison = une ligne. Le Premium s'achète pour UNE saison : crée un nouveau produit à chaque saison.
-- Dates : année, mois, jour (heure de Londres).
C.Saisons = {
	{ numero = 1, nom = "Saison des Braises", debut = { 2026, 12, 1 }, fin = { 2027, 4, 1 }, robux = 449, produit = 0, recompenses = "braises" },
	{ numero = 2, nom = "Saison des Vents", debut = { 2027, 4, 1 }, fin = { 2027, 8, 1 }, robux = 449, produit = 0, recompenses = "braises" },
	{ numero = 3, nom = "Saison des Pluies", debut = { 2027, 8, 1 }, fin = { 2027, 12, 1 }, robux = 449, produit = 0, recompenses = "braises" },
} :: { any }
-- Une ligne par niveau : { gratuit, premium }. o = or, c = cristaux, objet = un objet du catalogue.
type Lot = { o: number?, c: number?, objet: string? }
local BRAISES: { { Lot } } = {
	{ { o = 100 }, { o = 200 } }, { { o = 100 }, { c = 10 } }, { { c = 5 }, { o = 250 } }, { { o = 120 }, { objet = "potion_xp_15" } }, { { c = 10 }, { objet = "equip_saison1" } },
	{ { o = 120 }, { o = 300 } }, { { o = 120 }, { c = 15 } }, { { c = 5 }, { o = 300 } }, { { o = 150 }, { objet = "potion_or_15" } }, { { c = 15 }, { c = 40 } },
	{ { o = 150 }, { o = 350 } }, { { o = 150 }, { c = 15 } }, { { c = 5 }, { o = 350 } }, { { o = 150 }, { objet = "potion_xp_30" } }, { { c = 15 }, { objet = "titan_assaillant_cendre" } },
	{ { o = 180 }, { o = 400 } }, { { o = 180 }, { c = 20 } }, { { c = 10 }, { o = 400 } }, { { o = 180 }, { objet = "potion_or_30" } }, { { c = 20 }, { c = 60 } },
	{ { o = 200 }, { o = 450 } }, { { o = 200 }, { c = 20 } }, { { c = 10 }, { o = 450 } }, { { o = 200 }, { objet = "potion_xp_30" } }, { { c = 25 }, { objet = "equip_cendre" } },
	{ { o = 220 }, { o = 500 } }, { { o = 220 }, { c = 25 } }, { { c = 10 }, { o = 500 } }, { { o = 220 }, { objet = "potion_or_30" } }, { { c = 25 }, { c = 70 } },
	{ { o = 250 }, { o = 550 } }, { { o = 250 }, { c = 25 } }, { { c = 10 }, { o = 550 } }, { { o = 250 }, { objet = "potion_xp_60" } }, { { c = 30 }, { objet = "titan_assaillant_braise" } },
	{ { o = 280 }, { o = 600 } }, { { o = 280 }, { c = 30 } }, { { c = 15 }, { o = 600 } }, { { o = 280 }, { objet = "potion_or_60" } }, { { c = 30 }, { c = 80 } },
	{ { o = 300 }, { o = 700 } }, { { o = 300 }, { c = 30 } }, { { c = 15 }, { o = 700 } }, { { o = 300 }, { objet = "potion_xp_60" } }, { { c = 40 }, { c = 100 } },
	{ { o = 350 }, { o = 800 } }, { { o = 350 }, { c = 40 } }, { { c = 20 }, { o = 1000 } }, { { o = 400 }, { objet = "potion_or_60" } }, { { c = 80 }, { objet = "titan_colossal_volcan" } },
}
C.Pass = {
	niveaux = 50, -- niveaux par saison
	xp = 320, -- XP pour passer un niveau du pass
	-- Les listes de récompenses. Pour une nouvelle saison, copie BRAISES sous un autre nom et ajoute-la ici.
	recompenses = {
		braises = BRAISES,
	} :: { [string]: any },
}

-- QUÊTES. compte : titans, aides, missions, raids, missionsB, missionsA, sansChute, transformations, etoiles, degats.
C.Quetes = {
	ParJour = 3, -- quêtes du jour
	ParSemaine = 3, -- quêtes de la semaine
	Jour = {
		{ id = "j_titans", texte = "Abats {n} titans", compte = "titans", but = 12, or_ = 120, xp = 80 },
		{ id = "j_missions", texte = "Réussis {n} missions", compte = "missions", but = 2, or_ = 150, xp = 100 },
		{ id = "j_aides", texte = "Aide {n} fois à abattre un titan", compte = "aides", but = 5, or_ = 100, xp = 70 },
		{ id = "j_chute", texte = "Réussis {n} mission sans tomber", compte = "sansChute", but = 1, or_ = 150, xp = 100 },
		{ id = "j_etoiles", texte = "Gagne {n} étoiles", compte = "etoiles", but = 5, or_ = 140, xp = 90 },
		{ id = "j_forme", texte = "Transforme-toi {n} fois en titan", compte = "transformations", but = 2, or_ = 120, xp = 80 },
		{ id = "j_rangB", texte = "Réussis {n} mission de rang B ou plus", compte = "missionsB", but = 1, or_ = 180, xp = 120 },
		{ id = "j_raid", texte = "Gagne {n} raid", compte = "raids", but = 1, or_ = 200, xp = 130 },
	} :: { any },
	Semaine = {
		{ id = "s_titans", texte = "Abats {n} titans", compte = "titans", but = 90, or_ = 500, xp = 350, cristaux = 20 },
		{ id = "s_missions", texte = "Réussis {n} missions", compte = "missions", but = 12, or_ = 600, xp = 400, cristaux = 25 },
		{ id = "s_raids", texte = "Gagne {n} raids", compte = "raids", but = 4, or_ = 700, xp = 400, cristaux = 30 },
		{ id = "s_etoiles", texte = "Gagne {n} étoiles", compte = "etoiles", but = 24, or_ = 600, xp = 400, cristaux = 25 },
		{ id = "s_chute", texte = "Réussis {n} missions sans tomber", compte = "sansChute", but = 5, or_ = 600, xp = 400, cristaux = 25 },
	} :: { any },
}

-------------------------------------------------------------- Petites aides (ne rien changer en dessous)
-- La place où un objet s'équipe : une seule cape, une seule tenue, un skin par titan…
function C.place(id: string): string
	local o = C.Objets[id]
	return if o.type == "skin_titan" then "skin_" .. o.titan else o.type
end
-- Prix d'un objet, remise de la une comprise : montant et monnaie ("or_" ou "cristaux"), ou nil s'il n'est pas en vente contre de la monnaie.
function C.prix(id: string): (number?, string?, number)
	local o = C.Objets[id]
	if not o or o.exclusif then
		return nil, nil, 0
	end
	local remise = 0
	for _, x in C.ALaUne do
		if x.objet == id and x.remise then
			remise = x.remise
		end
	end
	local monnaie = if o.or_ then "or_" elseif o.cristaux then "cristaux" else nil
	return if monnaie then math.max(1, math.floor(o[monnaie] * (1 - remise) + 0.5)) else nil, monnaie, remise
end
function C.temps(d: { number }): number
	return DateTime.fromUniversalTime(d[1], d[2], d[3]).UnixTimestamp
end
-- La saison en cours, ou nil entre deux saisons.
function C.saison(maintenant: number): any?
	for _, s in C.Saisons do
		if maintenant >= C.temps(s.debut) and maintenant < C.temps(s.fin) then
			return s
		end
	end
	return nil
end
-- Les quêtes du moment : les mêmes pour tout le monde, elles changent chaque jour et chaque semaine à minuit (heure de Londres).
function C.quetes(maintenant: number): ({ any }, number, number)
	local jour = math.floor(maintenant / 86400)
	local semaine = math.floor((jour + 3) / 7) -- la semaine commence le lundi
	local r = {}
	local function choisir(liste: { any }, n: number, graine: number, genre: string)
		local reste: { any } = table.clone(liste)
		local x = graine * 7919 % 104729
		for _ = 1, math.min(n, #reste) do
			x = (x * 1103 + 12345) % 104729
			local q: any = table.clone(table.remove(reste, x % #reste + 1) :: any)
			q.genre = genre
			table.insert(r, q)
		end
	end
	choisir(C.Quetes.Jour, C.Quetes.ParJour, jour, "jour")
	choisir(C.Quetes.Semaine, C.Quetes.ParSemaine, semaine, "semaine")
	return r, jour, semaine
end

return C
