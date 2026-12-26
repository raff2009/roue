--!strict
-- LES COFFRES DE LA BOUTIQUE. Ils s'achètent en cristaux. Le serveur tire au sort dans cette liste, et le joueur voit exactement la même.
-- Chaque coffre donne toujours un seul lot, et le total de ses chances fait 100 (vérifié au démarrage du jeu).
--
-- lots : { chance, pieces = nombre, rarete = couleur de la carte }   des pièces
--        { chance, skins = "epique" }                                un skin de cette rareté, au hasard parmi ceux de Config/Skins
-- Un skin ajouté dans Config/Skins entre tout seul dans les coffres. S'il n'y a aucun skin d'une rareté, sa chance va à la première ligne.
return {
	Ouverts = true, -- false : les coffres restent visibles, mais fermés, avec « Bientôt »
	Ordre = { "coffre1", "coffre2" }, -- ordre d'affichage

	Liste = {
		coffre1 = {
			nom = "Coffre du Soldat", prix = 1000, -- prix en cristaux
			couleur = Color3.fromHex("3E7BFF"), lueur = Color3.fromHex("6FE8FF"), -- couleur du bois et de la lumière qui sort des fentes
			lots = {
				{ 45, pieces = 1500, rarete = "commun" }, -- 45 % : 1 500 pièces
				{ 30, pieces = 3500, rarete = "rare" }, -- 30 % : 3 500 pièces
				{ 18, skins = "epique" }, -- 18 % : un skin épique
				{ 6, skins = "legendaire" }, -- 6 % : un skin légendaire
				{ 1, skins = "mythique" }, -- 1 % : un skin mythique
			} :: { any },
		},
		coffre2 = {
			nom = "Coffre du Titan", prix = 5000, -- prix en cristaux
			couleur = Color3.fromHex("B3203F"), lueur = Color3.fromHex("FFD24A"), -- couleur du bois et de la lumière qui sort des fentes
			lots = {
				{ 20, pieces = 20000, rarete = "rare" }, -- 20 % : 20 000 pièces
				{ 42, skins = "epique" }, -- 42 % : un skin épique
				{ 30, skins = "legendaire" }, -- 30 % : un skin légendaire
				{ 8, skins = "mythique" }, -- 8 % : un skin mythique
			} :: { any },
		},
	} :: { [string]: any },

	-- Si le skin tiré est déjà à toi, tu reçois ces pièces à la place (écrit à l'écran avant l'achat).
	Doublon = { commun = 500, rare = 1000, epique = 3000, legendaire = 8000, mythique = 20000 } :: { [string]: number },

	-- Dans certains pays, Roblox interdit les tirages au sort payés. Ces joueurs n'ouvrent pas de coffre : ils achètent le skin directement, à ce prix en cristaux.
	PrixDirect = { commun = 500, rare = 1000, epique = 2500, legendaire = 6000, mythique = 12000 } :: { [string]: number },
}
