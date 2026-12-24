--!strict
-- Les titans dans lesquels un joueur peut se transformer : un par sérum.
-- « modele » est le nom du titan dans Config/Titans.
return {
	Ordre = { "assaillant", "feminin", "cuirasse", "colossal", "bestial", "marteau", "machoire" }, -- ordre d'affichage
	Duree = 45, -- secondes passées en titan
	JaugeNuques = 5, -- nuques tranchées pour remplir la jauge
	JaugeAide = 0.35, -- part gagnée quand un allié tranche une nuque que tu as aidé à ouvrir
	Espace = 30, -- rayon libre demandé autour de toi, en studs
	Vie = 600, -- vie du titan
	Pouvoir1 = 15, -- secondes d'attente du premier pouvoir
	Pouvoir2 = 10, -- secondes d'attente du deuxième pouvoir
	Distance = 90, -- recul de la caméra
	Champ = 80, -- champ de vision
	Ejection = 90, -- vitesse vers le haut quand on sort du titan
	Protection = 2, -- secondes sans dégâts après la sortie
	Coup = 160, -- dégâts d'un coup de base sur un titan
	CoupBoss = 0.2, -- part de ces dégâts sur un boss
	Degats = 1.1, -- multiplicateur des dégâts reçus en titan
	RayonCoup = 0.3, -- largeur d'un coup, en part de la taille
	PousseeCoup = 26, -- recul donné aux titans touchés
	SeuilMaisons = 40, -- vitesse à laquelle un titan de 15 m traverse les maisons (un plus grand y arrive en marchant)
	Rythme = { assaillant = 1.08, feminin = 1.3, cuirasse = 0.9, colossal = 0.6, bestial = 1, marteau = 1.1, machoire = 1.45 }, -- vitesse des gestes : le Féminin 30 % plus vite, le Colossal 40 % plus lent
	Serie = { "direct", "coude", "genou", "pied_retourne", "balayage_jambe" }, -- l'enchaînement du Titan Féminin
	Formes = {
		assaillant = { modele = "assaillant", taille = 54, vitesse = 34, course = 62, rarete = "epique", couleur = Color3.fromRGB(255, 190, 92), coups = { "direct", "direct_g", "crochet", "uppercut" } }, -- enchaîne les poings
		feminin = { modele = "feminin", taille = 50, vitesse = 44, course = 81, rarete = "epique", couleur = Color3.fromRGB(255, 214, 150), coups = { "coude", "genou", "crochet_g", "pied_retourne" } }, -- 30 % plus vite
		cuirasse = { modele = "cuirasse", taille = 54, vitesse = 30, course = 54, rarete = "legendaire", couleur = Color3.fromRGB(255, 168, 70), coups = { "direct", "crochet_g", "marteau" } }, -- encaisse
		colossal = { modele = "colossal", taille = 108, vitesse = 20, course = 37, rarete = "mythique", couleur = Color3.fromRGB(255, 120, 60), coups = { "balayage", "ecraser", "balayage_g" } }, -- 40 % plus lent, deux fois plus grand
		bestial = { modele = "bestial", taille = 54, vitesse = 30, course = 52, rarete = "legendaire", couleur = Color3.fromRGB(214, 176, 120), coups = { "direct", "crochet_g", "marteau" } }, -- longs bras
		marteau = { modele = "marteau", taille = 50, vitesse = 32, course = 58, rarete = "legendaire", couleur = Color3.fromRGB(150, 196, 255), coups = { "crochet", "crochet_g", "marteau" } }, -- fait apparaître ses armes
		machoire = { modele = "machoire", taille = 34, vitesse = 46, course = 96, rarete = "epique", couleur = Color3.fromRGB(255, 176, 74), coups = { "crochet", "crochet_g", "morsure" } }, -- petit et très rapide
	} :: { [string]: any },
	Pouvoirs = {
		PoingDurci = { duree = 8, montee = 0.5, degats = 420, contreBoss = 0.3 }, -- cristaux sur les poings
		Charge = { duree = 2.6, vitesse = 110, degats = 260 }, -- à travers les maisons
		Enchainement = { coups = 5, tolerance = 0.16, tempo = 0.46, degats = 130, final = 380 }, -- cinq coups en rythme
		Bond = { portee = 260, vitesse = 190, degats = 380, rayon = 26 }, -- bond vers la cible regardée
		Blindage = { duree = 6, reduction = 0.8 }, -- 80 % de dégâts en moins
		Rugissement = { rayon = 80, duree = 2 }, -- sonne les titans autour
		Explosion = { charge = 3, rayon = 250, degatsMin = 220, degatsMax = 1600 }, -- plus il reste de temps, plus c'est fort
		Jet = { duree = 4, portee = 210, angle = 16, degats = 170 }, -- dégâts par seconde dans le jet
		Arrachage = { rayon = 40 }, -- ramasse un morceau de maison ou de roche
		Fronde = { portee = 900, vitesse = 420, degats = 520, rayon = 30 }, -- lance le morceau
	},
}
