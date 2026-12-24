--!strict
-- Les titans du jeu. Chaque titan est un des modèles 3D rangés dans assets/titans.
-- Pour ajouter un titan : prépare son modèle avec outils/squelette, ajoute ses mesures dans
-- Commun/Rigs, puis une ligne dans « Modeles ». Il peut ensuite servir partout.
export type Modele = { rythme: number, matiere: Color3, nuque: number, yeux: number, provisoire: string?, teinte: Color3? }
export type Attaque = {
	geste: string, miroir: boolean?, min: number, max: number, bas: number, haut: number, face: number,
	rayon: number, degats: number, poids: number, prise: boolean?, avance: number?, sol: number?,
}
return {
	-- Les titans dans lesquels on se transforme : ce sont tes modèles 3D. Un nom de fichier « titan_ » suivi de ce nom.
	Fournis = { "assaillant", "feminin", "cuirasse", "colossal", "bestial", "marteau" },
	Modeles = {
		-- rythme : vitesse des gestes (la façon de marcher est dans Commun/Allures). nuque et yeux : taille des zones à toucher.
		assaillant = { rythme = 1.12, matiere = Color3.fromRGB(196, 142, 104), nuque = 0.062, yeux = 0.05 }, -- penché, prêt à courir
		feminin = { rythme = 1.2, matiere = Color3.fromRGB(206, 160, 144), nuque = 0.055, yeux = 0.045 }, -- droit et vif
		cuirasse = { rythme = 0.92, matiere = Color3.fromRGB(176, 146, 104), nuque = 0.06, yeux = 0.048 }, -- bras écartés
		colossal = { rythme = 0.8, matiere = Color3.fromRGB(150, 60, 52), nuque = 0.062, yeux = 0.045 }, -- lourd
		bestial = { rythme = 0.95, matiere = Color3.fromRGB(120, 84, 58), nuque = 0.06, yeux = 0.045 }, -- longs bras
		marteau = { rythme = 1.05, matiere = Color3.fromRGB(214, 212, 210), nuque = 0.056, yeux = 0.045 }, -- élancé
		machoire = { rythme = 1.35, matiere = Color3.fromRGB(222, 196, 158), nuque = 0.06, yeux = 0.05, provisoire = "marteau", teinte = Color3.fromRGB(238, 208, 164) }, -- PROVISOIRE : il manque son modèle 3D, il emprunte celui du Marteau d'armes
	} :: { [string]: Modele },

	Tailles = {
		petit = { min = 14, max = 14, vie = 60, vitesse = 1.15, poids = 0.2 }, -- 4 m
		moyen = { min = 25, max = 36, vie = 100, vitesse = 1, poids = 0.5 }, -- 7 à 10 m
		grand = { min = 54, max = 54, vie = 150, vitesse = 0.95, poids = 0.3 }, -- 15 m
	} :: { [string]: { min: number, max: number, vie: number, vitesse: number, poids: number } },

	Types = {
		normal = {
			modeles = { "colossal", "cuirasse" }, -- modèles utilisés pour les titans lents
			vitesse = 13, -- marche, en studs par seconde (pour un titan de 36 studs)
			course = 17, -- poursuite
			rotation = 1.05, -- vitesse pour se retourner, en radians par seconde
			vue = 260, -- distance à laquelle il repère un joueur
			delai = 1.6, -- secondes entre deux attaques
			attaques = { "balayage", "attraper", "coup_pied", "ecraser", "morsure" }, -- attaques possibles
		},
		deviant = {
			modeles = { "assaillant", "feminin" }, -- modèles utilisés pour les déviants
			vitesse = 20, course = 44, rotation = 2.6, vue = 380, delai = 0.9, -- ils courent et changent de direction
			attaques = { "saut", "balayage", "attraper", "crochet", "coup_pied", "morsure" }, -- ils sautent
		},
	} :: { [string]: any },

	-- min, max : distance de la cible, en part de la taille du titan. bas, haut : hauteur de la cible.
	-- face : angle maximal devant lui, en degrés. rayon : largeur du coup. poids : fréquence.
	Attaques = {
		balayage = { geste = "balayage", miroir = true, min = 0.1, max = 0.85, bas = 0.3, haut = 1.1, face = 75, rayon = 0.15, degats = 34, poids = 3 }, -- la main balaie l'air
		attraper = { geste = "attraper", miroir = true, min = 0.1, max = 0.8, bas = 0.35, haut = 1.1, face = 45, rayon = 0.13, degats = 8, poids = 2.4, prise = true }, -- la main attrape
		coup_pied = { geste = "coup_pied", miroir = true, min = 0.1, max = 0.65, bas = -0.2, haut = 0.4, face = 45, rayon = 0.17, degats = 40, poids = 3 }, -- coup de pied au sol
		ecraser = { geste = "ecraser", miroir = true, min = 0, max = 0.4, bas = -0.2, haut = 0.25, face = 90, rayon = 0.2, degats = 46, poids = 2, sol = 0.45 }, -- il écrase
		morsure = { geste = "morsure", min = 0.05, max = 0.45, bas = 0.6, haut = 1.2, face = 50, rayon = 0.16, degats = 48, poids = 1.6 }, -- il mord
		crochet = { geste = "crochet", miroir = true, min = 0.1, max = 0.6, bas = 0.4, haut = 1.05, face = 55, rayon = 0.13, degats = 36, poids = 2 }, -- crochet rapide
		saut = { geste = "saut", min = 0.9, max = 3.2, bas = -0.2, haut = 1.3, face = 35, rayon = 0.32, degats = 38, poids = 3.5, avance = 1 }, -- il bondit
		-- Coups réservés aux boss
		direct = { geste = "direct", miroir = true, min = 0.1, max = 0.7, bas = 0.3, haut = 1.1, face = 45, rayon = 0.12, degats = 30, poids = 3 }, -- coup de poing
		uppercut = { geste = "uppercut", miroir = true, min = 0.05, max = 0.5, bas = 0.4, haut = 1.4, face = 50, rayon = 0.14, degats = 38, poids = 2 }, -- de bas en haut
		marteau = { geste = "marteau", min = 0.1, max = 0.62, bas = -0.2, haut = 0.9, face = 40, rayon = 0.17, degats = 46, poids = 2, sol = 0.5 }, -- deux poings vers le sol
		coude = { geste = "coude", miroir = true, min = 0, max = 0.42, bas = 0.4, haut = 1.05, face = 70, rayon = 0.14, degats = 30, poids = 2 }, -- coude rapide
		genou = { geste = "genou", miroir = true, min = 0, max = 0.42, bas = 0.1, haut = 0.75, face = 50, rayon = 0.16, degats = 34, poids = 2 }, -- genou
		pied_retourne = { geste = "pied_retourne", miroir = true, min = 0.15, max = 0.75, bas = 0.2, haut = 0.95, face = 80, rayon = 0.16, degats = 42, poids = 2.4 }, -- pied haut
		balayage_jambe = { geste = "balayage_jambe", miroir = true, min = 0.1, max = 0.7, bas = -0.2, haut = 0.3, face = 90, rayon = 0.16, degats = 34, poids = 2 }, -- pied au ras du sol
	} :: { [string]: Attaque },

	TempsGenoux = 8, -- secondes à genoux quand une jambe est tranchée
	TempsAveugle = 5, -- secondes sans voir quand les yeux sont touchés
	TempsBras = 15, -- secondes sans pouvoir attraper quand un bras est tranché
	Evaporation = 6, -- secondes avant qu'un titan mort ait disparu en fumée
	EspaceEntre = 0.55, -- distance minimale entre deux titans, en part de leur taille
	EtourdiFrappe = 1.2, -- secondes sonné après un gros coup de titan joueur
}
