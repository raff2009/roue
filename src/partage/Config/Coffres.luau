--!strict
-- LES COFFRES DE LA BOUTIQUE. Le serveur tire au sort dans cette liste, et le joueur voit exactement la même.
-- Chaque coffre donne toujours un seul lot, et le total de ses chances fait 100 (vérifié au démarrage du jeu).
--
-- lots : { chance, pieces = nombre, rarete = couleur de la carte }     des pièces
--        { chance, cristaux = nombre, rarete = couleur de la carte }   des cristaux
--        { chance, potion = "potion_xp_15" }                           une potion de Config/Boutique
--        { chance, skins = "epique" }                                  un skin de cette rareté, au hasard parmi ceux de Config/Skins
--        { chance, skins = "epique", categorie = "lames" }             pareil, mais seulement des lames ("titan", "lames", "equipement" ou "sac")
-- Un skin ajouté dans Config/Skins entre tout seul dans les coffres. S'il n'y a aucun skin d'une rareté, sa chance va à la première ligne.
local hex = Color3.fromHex
return {
	Ouverts = true, -- false : les coffres restent visibles, mais fermés, avec « Bientôt »
	Ordre = { "coffre3", "coffre1", "coffre4", "coffre5", "coffre2", "coffre6" }, -- ordre d'affichage, du moins cher au plus cher

	-- monnaie : "or_" (pièces) ou "cristaux".  prix : dans cette monnaie.  icone : la petite image des boutons.
	-- couleur et lueur : les pierres du coffre, et la lumière qui sort des fentes.  cadre et creux : le clair et le sombre de sa carte.
	Liste = {
		coffre3 = {
			nom = "Coffre de la Recrue", prix = 1500, monnaie = "or_", icone = "coffre1", -- le seul qui s'ouvre avec des pièces
			couleur = hex("4BD66A"), lueur = hex("C8FF8A"), cadre = hex("28B463"), creux = hex("0E5A3A"), -- vert
			lots = {
				{ 32, potion = "potion_xp_15" }, -- 32 % : une potion d'expérience
				{ 26, potion = "potion_or_15" }, -- 26 % : une potion de pièces
				{ 20, skins = "commun" }, -- 20 % : un skin commun
				{ 14, skins = "rare" }, -- 14 % : un skin rare
				{ 6, cristaux = 100, rarete = "rare" }, -- 6 % : 100 cristaux
				{ 2, skins = "epique" }, -- 2 % : un skin épique
			} :: { any },
		},
		coffre1 = {
			nom = "Coffre du Soldat", prix = 1000, monnaie = "cristaux", icone = "coffre1",
			couleur = hex("3E7BFF"), lueur = hex("6FE8FF"), cadre = hex("2E9BFF"), creux = hex("123F9A"), -- bleu
			lots = {
				{ 45, pieces = 1500, rarete = "commun" }, -- 45 % : 1 500 pièces
				{ 30, pieces = 3500, rarete = "rare" }, -- 30 % : 3 500 pièces
				{ 18, skins = "epique" }, -- 18 % : un skin épique
				{ 6, skins = "legendaire" }, -- 6 % : un skin légendaire
				{ 1, skins = "mythique" }, -- 1 % : un skin mythique
			} :: { any },
		},
		coffre4 = {
			nom = "Coffre des Lames", prix = 1500, monnaie = "cristaux", icone = "coffre1", -- seulement des camouflages de lames
			couleur = hex("FF7A1A"), lueur = hex("FFB35C"), cadre = hex("FF7A1A"), creux = hex("7A2A0C"), -- orange
			lots = {
				{ 46, skins = "rare", categorie = "lames" }, -- 46 % : un camouflage rare
				{ 36, skins = "epique", categorie = "lames" }, -- 36 % : un camouflage épique
				{ 15, skins = "legendaire", categorie = "lames" }, -- 15 % : un camouflage légendaire
				{ 3, skins = "mythique", categorie = "lames" }, -- 3 % : un camouflage mythique
			} :: { any },
		},
		coffre5 = {
			nom = "Coffre de l'Éclaireur", prix = 1500, monnaie = "cristaux", icone = "coffre1", -- seulement des couleurs d'équipement tridimensionnel
			couleur = hex("1FC7B0"), lueur = hex("9DFBEA"), cadre = hex("16A79A"), creux = hex("0A4A52"), -- turquoise
			lots = {
				{ 46, skins = "rare", categorie = "equipement" }, -- 46 % : un équipement rare
				{ 36, skins = "epique", categorie = "equipement" }, -- 36 % : un équipement épique
				{ 15, skins = "legendaire", categorie = "equipement" }, -- 15 % : un équipement légendaire
				{ 3, skins = "mythique", categorie = "equipement" }, -- 3 % : un équipement mythique
			} :: { any },
		},
		coffre2 = {
			nom = "Coffre du Titan", prix = 5000, monnaie = "cristaux", icone = "coffre2",
			couleur = hex("B3203F"), lueur = hex("FFD24A"), cadre = hex("8A3BFF"), creux = hex("3C1478"), -- violet, pierres rouges
			lots = {
				{ 20, pieces = 20000, rarete = "rare" }, -- 20 % : 20 000 pièces
				{ 42, skins = "epique" }, -- 42 % : un skin épique
				{ 30, skins = "legendaire" }, -- 30 % : un skin légendaire
				{ 8, skins = "mythique" }, -- 8 % : un skin mythique
			} :: { any },
		},
		coffre6 = {
			nom = "Coffre de la Légende", prix = 9000, monnaie = "cristaux", icone = "coffre2", -- toujours au moins un skin légendaire
			couleur = hex("FF3355"), lueur = hex("FFF2B0"), cadre = hex("E8283C"), creux = hex("6E1030"), -- rouge, bois blanc et or
			lots = {
				{ 78, skins = "legendaire" }, -- 78 % : un skin légendaire
				{ 22, skins = "mythique" }, -- 22 % : un skin mythique
			} :: { any },
		},
	} :: { [string]: any },

	-- Si le skin tiré est déjà à toi, tu reçois ces pièces à la place (écrit à l'écran avant l'achat).
	Doublon = { commun = 500, rare = 1000, epique = 3000, legendaire = 8000, mythique = 20000 } :: { [string]: number },

	-- Le prix en cristaux d'un skin acheté directement, sans tirage : les offres du jour.
	-- Dans certains pays, Roblox interdit les tirages au sort payés : ces joueurs n'ouvrent pas de coffre, et achètent tous les skins à ce prix.
	PrixDirect = { commun = 500, rare = 1000, epique = 2500, legendaire = 6000, mythique = 12000 } :: { [string]: number },
}
