--!strict
-- LE CIEL ET L'ÉTENDUE DES MAPS. Distances en studs, temps en secondes. Change les nombres, rien d'autre à toucher.
-- C'est toujours la journée : l'heure ne change jamais, il n'y a ni vent, ni pluie, ni orage.
local rgb = Color3.fromRGB
local C = {}

-- 1. LE CIEL. Chaque mission commence en bleu. « sombre » : pendant l'éclair d'une transformation. « rouge » : après l'explosion du Colossal.
C.Heure = 14.2 -- heure du jour, la même partout (le soleil est haut, un peu de côté)
C.Latitude = 32 -- inclinaison du soleil : plus grand = ombres plus longues
C.Ciel = {
	bleu = {
		lumiere = 3, -- force du soleil
		exposition = 0.02, -- clarté générale de l'image
		ombres = rgb(132, 148, 176), -- couleur des ombres dehors, un peu bleutées
		interieur = rgb(84, 86, 98), -- couleur de l'ombre à l'intérieur des maisons
		brume = rgb(196, 222, 248), -- couleur de la brume au loin : bleu clair
		fond = rgb(104, 152, 214), -- couleur du ciel derrière la brume
		densite = 0.2, -- épaisseur de la brume (0 à 1)
		decalage = 0.18, -- la silhouette du décor lointain se détache sur le ciel (0 à 1)
		voile = 0.9, -- largeur de la bande claire à l'horizon
		eclat = 0.12, -- éblouissement autour du soleil : petit, pour ne pas gêner la visée
		rayons = 0.045, -- rayons du soleil dans l'image
		teinte = rgb(255, 252, 244), -- teinte de l'image : une lumière un peu chaude
		contraste = 0.07, saturation = 0.16, -- couleurs vives, style anime
		nuages = rgb(255, 255, 255), -- couleur des nuages
		coupole = 1, -- transparence de la coupole rouge (1 = invisible)
	},
	sombre = {
		lumiere = 1.35, exposition = -0.08, ombres = rgb(92, 94, 116), interieur = rgb(58, 56, 68), brume = rgb(150, 150, 164), fond = rgb(72, 78, 98),
		densite = 0.32, decalage = 0.1, voile = 1.6, eclat = 0.05, rayons = 0.01, teinte = rgb(236, 234, 244), contraste = 0.12, saturation = 0.04,
		nuages = rgb(132, 132, 148), coupole = 1,
	},
	rouge = {
		lumiere = 1.8, exposition = 0, ombres = rgb(178, 74, 66), interieur = rgb(108, 50, 46), brume = rgb(196, 26, 20), fond = rgb(150, 10, 10),
		densite = 0.34, decalage = 0.1, voile = 1.2, eclat = 0.1, rayons = 0.01, teinte = rgb(255, 204, 194), contraste = 0.12, saturation = 0.12,
		nuages = rgb(92, 12, 14), coupole = 0,
	},
} :: { [string]: { [string]: any } }
C.Coupole = { rgb(214, 30, 20), rgb(204, 22, 16), rgb(190, 16, 14), rgb(172, 12, 14), rgb(156, 10, 14) } -- le ciel entièrement rouge, de l'horizon au sommet

-- 2. LES NUAGES : de gros nuages dessinés, presque immobiles.
C.Nuages = {
	nombre = { basse = 14, moyenne = 22, haute = 30 } :: { [string]: number }, -- selon la qualité
	taille = { 340, 760 }, -- demi-largeur, de la plus petite à la plus grande
	hauteur = { 720, 1350 }, -- altitude
	distance = { 900, 4200 }, -- distance au centre de la map
	derive = 1.2, -- studs par seconde : on ne le remarque presque pas
}

-- 3. L'ÉTENDUE : le centre (la map où on se bat), puis les alentours où on peut voler, puis le mur invisible, puis le décor lointain.
C.Etendue = {
	Alentours = 2800, -- distance entre le bord du centre et le mur invisible : environ 30 secondes de vol de câble en câble
	Derriere = 220, -- vrai sol gardé derrière le mur invisible, pour qu'on ne voie jamais de bord
	Horizon = 10240, -- jusqu'où va le décor lointain, au-delà des montagnes (par pas de 2048)
	Collines = 34, -- hauteur des collines des alentours
	Montagnes = 1500, -- hauteur des montagnes du fond
	Riviere = 2500, -- à cette distance du centre, les rivières finissent dans un lac
}
C.Mur = {
	Freinage = 26, -- on ralentit doucement sur cette distance avant le mur invisible, puis on glisse le long
	Message = "Tu ne peux pas aller plus loin", -- le petit message
	Attente = 5, -- secondes avant de pouvoir réafficher le message
	Secours = 60, -- dehors de plus que ça, ou sous la map : ramené au point sûr le plus proche
}

-- 4. LES ARBRES des alentours : cinq modèles, tailles, rotations et couleurs changées pour ne jamais voir la répétition.
C.Arbres = {
	densite = 1, -- quantité d'arbres dans les forêts (1 = normal, 0,5 = deux fois moins)
	seuls = 0.07, -- part des arbres isolés dans les champs et les prairies
	geants = 0.12, -- part de grands arbres dans les forêts : les meilleurs pour accrocher ses câbles
	taille = { 0.8, 1.3 }, -- du plus petit au plus grand (1 = environ 60 studs de haut)
	serre = 0.68, -- dans une map très boisée, les arbres détaillés s'arrêtent plus tôt (part de la distance ci-dessous)
	portee = { basse = 420, moyenne = 680, haute = 950 } :: { [string]: number }, -- jusqu'où on voit chaque arbre, selon la qualité
	massifs = { basse = 3200, moyenne = 5000, haute = 7000 } :: { [string]: number }, -- plus loin, la forêt devient des massifs tout simples
	collision = 560, -- autour du joueur, les troncs arrêtent et retiennent les câbles jusqu'à cette distance
	couleurs = { rgb(86, 148, 62), rgb(104, 164, 66), rgb(72, 132, 62), rgb(126, 172, 72), rgb(94, 152, 84) }, -- les verts, vifs, style anime
	sapins = { rgb(48, 108, 74), rgb(58, 120, 76), rgb(42, 98, 72) }, -- les verts des sapins
	tronc = rgb(112, 80, 58), -- couleur de l'écorce
}

-- 5. LE PAYSAGE DE CHAQUE MAP. foret, champs : part du paysage (0 à 1). sapins : part de sapins (0 à 1).
-- collines, montagnes : 1 = normal. fermes, rochers : combien.
C.Paysages = {
	rempart = { foret = 0.36, champs = 0.5, sapins = 0.15, collines = 0.9, montagnes = 1, fermes = 7, rochers = 26 }, -- grandes plaines cultivées
	quartiers = { foret = 0.42, champs = 0.4, sapins = 0.25, collines = 1, montagnes = 0.9, fermes = 6, rochers = 26 }, -- campagne et petits bois
	villehaute = { foret = 0.34, champs = 0.46, sapins = 0.1, collines = 1.2, montagnes = 1.25, fermes = 7, rochers = 22 }, -- collines douces et hautes montagnes
	foret = { foret = 0.72, champs = 0.08, sapins = 0.45, collines = 1.5, montagnes = 1.2, fermes = 2, rochers = 46 }, -- une forêt presque sans fin
	chateau = { foret = 0.4, champs = 0.38, sapins = 0.4, collines = 1.4, montagnes = 1.35, fermes = 5, rochers = 40 }, -- collines et landes rocheuses
	essai = { foret = 0.4, champs = 0.35, sapins = 0.25, collines = 1, montagnes = 1, fermes = 5, rochers = 30 }, -- le terrain d'essai : un peu de tout
} :: { [string]: { [string]: number } }
return C
