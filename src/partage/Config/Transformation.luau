--!strict
-- La scène de transformation, temps par temps (en secondes depuis le début).
-- Aucun sang ni blessure : il se mord la main d'un geste net, une étincelle jaune en sort.
return {
	Duree = 7.7, -- scène complète
	DureeCourte = 3, -- version courte : la même scène, en accéléré
	ToujoursLongue = true, -- vrai : la scène complète à chaque fois ; faux : complète la première fois, courte ensuite (F appuyé longtemps = complète)
	AppuiLong = 0.4, -- garder F appuyé ce temps-là joue la scène longue

	Leve = 0.75, -- il a levé la main : la caméra a reculé, les bruits s'éteignent
	Morsure = 1.25, -- il se mord la main : étincelle jaune
	Ciel = 1.3, -- le ciel jaunit, les nuages sombres se mettent à tourner, le vent se lève
	Eclair = 2.15, -- l'énorme éclair tombe
	Silence = 0.28, -- tout se tait ce court instant avant l'éclair
	EclairFin = 5.1, -- il s'éteint
	Squelette = 2.85, -- le squelette se forme, du sol vers la tête
	Muscles = 3.55, -- les muscles recouvrent les os
	Peau = 4.25, -- la peau recouvre les muscles, la vapeur monte
	PeauFin = 4.95, -- le corps est fini
	Corps = 2.9, -- à cet instant le geste « eveil » démarre : accroupi, il se relève lentement, puis crie
	CielFin = 6.5, -- le ciel redevient normal

	Recul = 1.9, -- recul de la caméra, en tailles de titan
	Hauteur = 0.34, -- hauteur de la caméra, en tailles de titan
	Tour = 1.25, -- angle parcouru autour de lui, en radians

	Couleur = Color3.fromRGB(255, 214, 92), -- jaune de l'éclair
	CielJaune = Color3.fromRGB(255, 206, 96), -- lumière du ciel
	CielRouge = Color3.fromRGB(255, 96, 52), -- lumière du ciel pour le Titan Colossal
	Epaisseur = 7, -- largeur du tronc de l'éclair, en studs
	Branches = 9, -- branches qui partent du tronc
	Arcs = 5, -- éclairs secondaires au sol autour de lui
	Rafale = 0.07, -- l'éclair change de forme à ce rythme
	Flash = 0.12, -- durée de l'unique flash
	Opacite = 0.75, -- force du flash
	OpaciteReduite = 0.2, -- force du flash avec l'option « réduire les flashs »
	RayonSouffle = 60, -- taille de l'onde de choc
	Colossal = { rayon = 190, ruines = 95, cratere = 60, cendres = 9 }, -- son explosion : souffle, maisons rasées, cratère (studs) et secondes de cendres
	Portee = 900, -- distance à laquelle les autres joueurs voient le ciel changer
	Memoire = 0.5, -- les touches appuyées dans cette dernière partie sont gardées
	Fissures = 1.4, -- durée de l'effondrement à la fin, en secondes
}
