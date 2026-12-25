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
		densite = 0.24, -- épaisseur de la brume (0 à 1)
		decalage = 0.12, -- la silhouette du décor lointain se détache sur le ciel (0 à 1)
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
		lumiere = 1.9, exposition = 0.03, ombres = rgb(172, 92, 78), interieur = rgb(104, 62, 56), brume = rgb(206, 84, 58), fond = rgb(118, 26, 20),
		densite = 0.31, decalage = 0.14, voile = 2, eclat = 0.2, rayons = 0.02, teinte = rgb(255, 226, 214), contraste = 0.1, saturation = 0.1,
		nuages = rgb(74, 34, 34), coupole = 0,
	},
} :: { [string]: { [string]: any } }
C.Coupole = { rgb(226, 92, 48), rgb(188, 50, 34), rgb(136, 26, 26), rgb(84, 14, 20) } -- le ciel rouge, de l'horizon au sommet

-- 2. LES NUAGES : de gros nuages dessinés, presque immobiles.
C.Nuages = {
	nombre = { basse = 14, moyenne = 22, haute = 30 } :: { [string]: number }, -- selon la qualité
	taille = { 340, 760 }, -- demi-largeur, de la plus petite à la plus grande
	hauteur = { 720, 1350 }, -- altitude
	distance = { 900, 4200 }, -- distance au centre de la map
	derive = 1.2, -- studs par seconde : on ne le remarque presque pas
}
return C
