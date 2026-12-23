--!strict
-- Le corps de chaque colosse : ennemis, boss et formes du joueur.
-- Pour mettre un de tes modèles : range-le dans ReplicatedStorage > Modeles, puis écris son nom
-- dans « modele ». Il doit avoir un squelette. « pose » dit comment il a été créé : "T", "A" ou "I".
-- Les positions sont en part de la taille du colosse (0.1 = un dixième de sa hauteur).
local V = Vector3.new
export type Noyau = { os: string, position: Vector3, rayon: number }
export type Forme = {
	modele: string?, pose: string, taille: number, proportions: any, posture: { [string]: Vector3 },
	noyaux: { Noyau }, couleur: Color3, matiere: Color3, rythme: number, quadrupede: boolean?, foulee: number,
}
return {
	marcheur = {
		modele = nil, -- nom de ton modèle, ou nil pour le corps fourni
		pose = "A", -- pose de ton modèle
		taille = 36, -- hauteur en studs (varie de 29 à 43 en mission)
		proportions = { bras = 1.12, epaules = 1.25, hanches = 1.15, jambes = 0.92, buste = 1.05, mains = 1.5 }, -- silhouette
		posture = { colonne = V(-6, 0, 0), buste = V(-8, 0, 0), cou = V(8, 0, 0) }, -- posture au repos, en degrés
		noyaux = { { os = "buste", position = V(0, 0.07, 0.125), rayon = 0.055 } }, -- entre les omoplates
		couleur = Color3.fromRGB(255, 176, 74), -- lueur du noyau
		matiere = Color3.fromRGB(150, 103, 68), -- couleur des débris
		rythme = 1, -- vitesse des gestes
		foulee = 0.42, -- longueur d'un pas
	},
	rodeur = {
		modele = nil, pose = "I", taille = 21, -- debout sur ses pattes, il mesure environ 21 studs
		proportions = { bras = 1.5, epaules = 1.15, hanches = 1.25, jambes = 1.0, buste = 1.25, mains = 1.4, cou = 1.6 }, -- longs bras
		posture = { bassin = V(-74, 0, 0), colonne = V(-4, 0, 0), buste = V(-6, 0, 0), cou = V(42, 0, 0), tete = V(28, 0, 0) }, -- à quatre pattes
		noyaux = { { os = "cou", position = V(0, 0.0, -0.075), rayon = 0.06 } }, -- sous la gorge
		couleur = Color3.fromRGB(255, 176, 74), matiere = Color3.fromRGB(64, 50, 38), rythme = 1.5, foulee = 0.6, quadrupede = true, -- vif
	},
	veilleur = {
		modele = nil, pose = "A", taille = 54, -- 15 m
		proportions = { bras = 1.05, epaules = 1.1, hanches = 0.9, jambes = 1.06, buste = 1, mains = 1.1 }, -- mince et haut
		posture = { colonne = V(-2, 0, 0), cou = V(-6, 0, 0) }, -- droit
		noyaux = { { os = "buste", position = V(0, 0.05, -0.085), rayon = 0.05 } }, -- dans la poitrine
		couleur = Color3.fromRGB(255, 176, 74), matiere = Color3.fromRGB(232, 206, 206), rythme = 0.9, foulee = 0.4, -- calme
	},
	mannequin = {
		modele = nil, pose = "A", taille = 43, -- 12 m, cible d'entraînement
		proportions = { bras = 1, epaules = 1.1 }, posture = {}, -- neutre
		noyaux = { { os = "buste", position = V(0, 0.06, 0.09), rayon = 0.06 } }, -- dans le dos
		couleur = Color3.fromRGB(255, 176, 74), matiere = Color3.fromRGB(168, 128, 84), rythme = 0.8, foulee = 0.4, -- lent
	},
	belier = {
		modele = nil, pose = "A", taille = 54, -- 54 studs pour le joueur, plus grand en raid
		proportions = { bras = 1.18, epaules = 1.55, hanches = 1.35, jambes = 0.78, buste = 1.12, mains = 1.9, cou = 0.7 }, -- trapu
		posture = { bassin = V(-6, 0, 0), colonne = V(-12, 0, 0), buste = V(-14, 0, 0), cou = V(14, 0, 0), tete = V(12, 0, 0), epauleG = V(8, 0, -10), epauleD = V(8, 0, 10), coudeG = V(22, 0, 0), coudeD = V(22, 0, 0) }, -- penché, lourd
		noyaux = { { os = "buste", position = V(0, 0.09, 0.17), rayon = 0.055 } }, -- dans le dos
		couleur = Color3.fromRGB(255, 150, 62), matiere = Color3.fromRGB(124, 124, 130), rythme = 1, foulee = 0.36, -- frappe du corps entier
	},
	tisseuse = {
		modele = nil, pose = "A", taille = 54, -- longue et souple
		proportions = { bras = 1.28, epaules = 0.86, hanches = 0.82, jambes = 1.1, buste = 0.95, mains = 1.25, cou = 1.5 }, -- longue silhouette
		posture = { epauleG = V(0, 0, -8), epauleD = V(0, 0, 8), coudeG = V(16, 0, 0), coudeD = V(16, 0, 0), cou = V(-4, 0, 0) }, -- port de danseuse
		noyaux = { { os = "buste", position = V(0, 0.03, -0.055), rayon = 0.045 }, { os = "bassin", position = V(0, 0.0, 0.075), rayon = 0.045 }, { os = "cou", position = V(0, 0.01, 0.05), rayon = 0.045 } }, -- trois places
		couleur = Color3.fromRGB(120, 226, 190), matiere = Color3.fromRGB(226, 216, 196), rythme = 1.3, foulee = 0.52, -- 30 % plus vite
	},
	fondeur = {
		modele = nil, pose = "A", taille = 54, -- lent, impossible à arrêter
		proportions = { bras = 1.02, epaules = 1.5, hanches = 1.3, jambes = 0.8, buste = 1.18, mains = 1.6, cou = 0.6 }, -- ventre de four
		posture = { colonne = V(4, 0, 0), buste = V(-4, 0, 0), epauleG = V(0, 0, -14), epauleD = V(0, 0, 14), coudeG = V(26, 0, 0), coudeD = V(26, 0, 0) }, -- bras écartés
		noyaux = { { os = "colonne", position = V(0, 0.03, -0.165), rayon = 0.055 } }, -- derrière la plaque du ventre
		couleur = Color3.fromRGB(255, 104, 34), matiere = Color3.fromRGB(58, 54, 54), rythme = 0.85, foulee = 0.34, -- pesant
	},
	phare = {
		modele = nil, pose = "A", taille = 108, -- deux fois plus grand que les autres
		proportions = { bras = 1.05, epaules = 1.3, hanches = 1.1, jambes = 0.86, buste = 1.2, mains = 1.2, cou = 1.1 }, -- tour vivante
		posture = { epauleG = V(0, 0, -6), epauleD = V(0, 0, 6), coudeG = V(12, 0, 0), coudeD = V(12, 0, 0) }, -- droit
		noyaux = { { os = "genouD", position = V(0, 0.01, 0.06), rayon = 0.035 }, { os = "bassin", position = V(0, 0.02, 0.12), rayon = 0.038 }, { os = "buste", position = V(0, 0.1, 0.125), rayon = 0.04 } }, -- trois hauteurs
		couleur = Color3.fromRGB(255, 226, 150), matiere = Color3.fromRGB(224, 224, 226), rythme = 0.6, foulee = 0.36, -- 40 % plus lent
	},
	carrier = {
		modele = nil, pose = "A", taille = 54, -- voûté
		proportions = { brasG = 1.35, brasD = 1.12, epaules = 1.4, hanches = 1.15, jambes = 0.84, buste = 1.08, mains = 1.8, cou = 0.8 }, -- bras inégaux
		posture = { bassin = V(-8, 0, 0), colonne = V(-16, 0, 0), buste = V(-18, 0, 0), cou = V(24, 0, 0), tete = V(12, 0, 0), epauleG = V(28, 0, -6), epauleD = V(30, 0, 8), coudeG = V(8, 0, 0), coudeD = V(20, 0, 0) }, -- dos rond
		noyaux = { { os = "buste", position = V(0, 0.0, -0.12), rayon = 0.055 } }, -- dans la poitrine, sous les chaînes
		couleur = Color3.fromRGB(112, 190, 255), matiere = Color3.fromRGB(178, 160, 130), rythme = 0.9, foulee = 0.36, -- lanceur
	},
} :: { [string]: Forme }
