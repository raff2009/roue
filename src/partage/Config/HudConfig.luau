--!strict
-- L'affichage pendant une mission : barre de gaz, barre des lames et atouts spéciaux, au milieu en bas de l'écran.
-- Les tailles sont mesurées sur un écran de 1280 x 720 ; tout s'agrandit ou se réduit avec l'écran.
return {
	-------------------------------------------------------------- Place et tailles
	MargeBas = 16, -- vide sous la ligne, en bas de l'écran
	LargeurBarre = 200, -- longueur des deux barres (gaz et lames, toujours pareilles)
	HauteurBarre = 26, -- hauteur des deux barres
	Case = 62, -- côté d'une case d'atout
	CaseTitan = 84, -- côté de la case « se transformer en titan » du soldat
	Ecart = 14, -- vide entre les cases, et entre les cases et les barres
	EchelleTactile = 0.94, -- taille de la ligne sur téléphone et tablette, pour laisser la place aux pouces
	Contour = 4, -- épaisseur du contour noir

	-------------------------------------------------------------- Couleurs
	Fond = Color3.fromHex("171028"), -- fond sombre des barres et des cases
	FondTransparence = 0.22, -- 0 = plein, 1 = invisible
	Noir = Color3.fromHex("0D0818"), -- contour noir
	Gaz = Color3.fromHex("9A2BFF"), -- gaz : violet vif
	GazClair = Color3.fromHex("C77DFF"), -- haut du dégradé du gaz
	Trace = Color3.fromHex("E3C4FF"), -- gaz qu'on vient de dépenser : violet clair
	Lame = Color3.fromHex("FF2338"), -- carrés des lames : rouge
	LameClair = Color3.fromHex("FF7180"), -- haut du dégradé des carrés
	Lance = Color3.fromHex("FF8A1E"), -- carrés quand les lances sont en main : orange
	LanceClair = Color3.fromHex("FFC06E"), -- haut du dégradé de ces carrés
	Vide = Color3.fromHex("08050F"), -- case vide, à la place d'un carré cassé
	Pret = Color3.fromHex("FFE24A"), -- contour d'un atout prêt
	PretFond = Color3.fromHex("FF9A1E"), -- fond d'un atout prêt
	Actif = Color3.fromHex("8CF6FF"), -- contour de l'atout en cours d'utilisation
	ActifFond = Color3.fromHex("1E8BFF"), -- fond de l'atout en cours d'utilisation
	EteintFond = Color3.fromHex("3A3358"), -- fond d'un atout en recharge ou pas disponible
	Eteint = Color3.fromHex("5A5475"), -- contour d'un atout en recharge ou pas disponible
	Eclair = Color3.fromHex("FFD83A"), -- petits éclairs jaune doré autour de la transformation prête
	Danger = Color3.fromHex("FF3B4E"), -- messages « PLUS DE GAZ » et « LAMES CASSÉES »

	-------------------------------------------------------------- Gaz
	SeuilGaz = 25, -- à ce pourcentage et moins, la barre pulse et l'icône tremble
	VitesseBarre = 12, -- la barre suit la vraie valeur en douceur (plus haut = plus vite)
	VitesseRecharge = 7, -- la barre qui remonte pendant un ravitaillement
	AttenteTrace = 0.28, -- la trace violet clair attend ce temps, en secondes, puis rattrape la barre
	VitesseTrace = 0.7, -- vitesse de la trace : part de la barre par seconde
	RefletGaz = 2.4, -- secondes pour qu'un reflet traverse la barre
	Bouffees = 6, -- nombre de petites bouffées au bout de la barre

	-------------------------------------------------------------- Lames
	Carres = 10, -- nombre de carrés de la barre des lames
	Fissure = 0.09, -- secondes pendant lesquelles un carré fissuré reste blanc avant d'éclater
	Morceaux = 4, -- morceaux qui tombent quand un carré casse
	MorceauxCasse = 12, -- morceaux quand la lame casse pour de bon
	Chute = 900, -- vitesse à laquelle les morceaux tombent
	Retour = 0.03, -- écart entre deux carrés qui reviennent, en secondes
	Secousse = 9, -- force de la secousse quand la lame casse, en points

	-------------------------------------------------------------- Atouts spéciaux, de gauche à droite
	-- Dans l'ordre des touches 1, 2, 3. id : ce que montre la case ; action : la touche du jeu ; icone : voir Config/ThemeMenu ; grande : la plus grosse case.
	Atouts = {
		{ id = "titan", action = "serum", icone = "titan", nom = "TITAN", grande = true }, -- touche 1 : se transformer en titan
		{ id = "lames", action = "lames", icone = "lames", nom = "LAMES" }, -- touche 2 : prendre les lames
		{ id = "lances", action = "lances", icone = "lance", nom = "LANCES" }, -- touche 3 : prendre les lances
	} :: { { [string]: any } },
	-- En titan, cinq cases : 1 = titan (le temps qui reste), 2 à 4 = ses capacités, 5 = se détransformer.
	CaseCapacite = 74, -- côté de ces cinq cases
	EcartCapacite = 46, -- vide entre elles, pour écrire leur nom en entier
	Rythme = 0.09, -- les petits éclairs changent de forme toutes les tant de secondes

	-------------------------------------------------------------- Arrivée et disparition
	Arrivee = 0.45, -- secondes pour monter depuis le bas de l'écran, au début de la mission
	Fondu = 0.3, -- secondes pour disparaître pendant la scène de transformation

	-------------------------------------------------------------- Touches de la zone de test (dans Studio seulement)
	ToucheGaz = "Zero", -- touche 0 (la 5 sert à se détransformer) : vide un quart du gaz
	ToucheCarre = "Six", -- touche 6 : casse un carré
	ToucheLame = "Seven", -- touche 7 : casse la lame
	TouchePlein = "Eight", -- touche 8 : recharge tout
	ToucheAtout = "Nine", -- touche 9 : la transformation passe en recharge, puis redevient prête
}
