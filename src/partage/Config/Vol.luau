--!strict
-- Réglages du vol. Tout se règle aussi en jouant, avec le panneau de Studio (touche P).
return {
	Portee = 350, -- longueur maximale d'un câble, en studs
	VitesseGrappin = 600, -- vitesse du grappin, en studs par seconde
	EcartVisee = 5, -- degrés à gauche ou à droite du viseur pour chaque câble
	RayonAide = 12, -- largeur maximale de l'aide à la visée, en studs

	VitesseMax = 200, -- vitesse maximale normale
	VitesseMaxBonus = 240, -- vitesse maximale après un bon décrochage
	DureeBonus = 3, -- secondes pendant lesquelles le bonus de vitesse tient
	Gravite = 110, -- gravité en vol, en studs par seconde au carré
	Poussee = 220, -- force du gaz
	PartVisee = 0.22, -- part de la poussée qui suit le regard plutôt que l'accroche
	Treuil = 95, -- vitesse à laquelle le gaz raccourcit le câble
	Enrouleur = 140, -- vitesse à laquelle le tambour avale le mou du câble
	LongueurMin = 9, -- longueur minimale d'un câble
	ControleAir = 45, -- force de Z, Q, S, D en l'air
	Trainee = 0.02, -- frottement de l'air (0 = aucun)

	Gaz = 100, -- réserve de gaz
	GazPoussee = 12, -- gaz dépensé par seconde de poussée
	GazDoubleSaut = 8, -- gaz dépensé par un double saut
	GazBond = 8, -- gaz dépensé par un bond en arrière
	GazNuque = 15, -- gaz rendu quand on tranche une nuque
	GazSol = 6, -- gaz rendu par seconde au sol, pour ne jamais rester bloqué

	Saut = 62, -- vitesse vers le haut d'un saut
	DoubleSaut = 74, -- vitesse vers le haut d'un double saut
	DoubleSautAvant = 26, -- vitesse ajoutée dans la direction voulue
	BondArriere = 92, -- vitesse du bond en arrière
	BondHaut = 46, -- vitesse vers le haut du bond en arrière

	BonusDecrochage = 0.10, -- part de vitesse gagnée en lâchant dans la montée
	MonteeMini = 18, -- vitesse de montée minimale pour toucher ce bonus

	MemoireTouche = 0.15, -- un appui trop tôt est gardé ce temps-là, en secondes
	Coyote = 0.12, -- temps pour sauter après avoir quitté un bord
	DoubleAppui = 0.25, -- temps maximal entre deux appuis sur S

	GardeReception = 0.85, -- part de vitesse gardée en glissade
	VitesseGlissade = 48, -- au-dessus de cette vitesse au sol, on glisse
	VitesseRoulade = 95, -- au-dessus de cette vitesse de chute, on roule
	FreinGlissade = 1.7, -- vitesse à laquelle la glissade ralentit
	VitesseMarche = 26, -- vitesse à pied

	CourseMurDuree = 1, -- secondes de course sur un mur
	CourseMurAngle = 38, -- angle maximal d'arrivée pour courir sur un mur, en degrés
	CourseMurVitesse = 45, -- vitesse minimale pour courir sur un mur

	TauxCalcul = 240, -- pas de calcul par seconde, pour la même sensation à 30 ou 144 images

	LimiteBord = 640, -- distance du centre où le vent commence à repousser
	ForceBord = 1.6, -- force de ce retour en douceur
}
