--!strict
-- Réglages du vol : câbles, gaz, sauts, sol. Tout se règle aussi en jouant, avec le panneau de Studio (touche P).
-- Trop lent ? monte Traction, VitesseTraction et Poussee. Trop rapide ? baisse les mêmes.
-- Trop flottant ? monte Gravite. Trop raide dans les virages ? monte ControleAir et Virage.
return {
	-- Câbles
	Portee = 380, -- longueur maximale d'un câble, en studs
	VitesseGrappin = 1300, -- vitesse du grappin (380 studs en 0,3 seconde), en studs par seconde
	DistanceMini = 16, -- plus près que ça, le câble ne s'accroche pas
	RayonAide = 9, -- largeur de l'aide à la visée, en studs
	Traction = 260, -- force avec laquelle un câble tire, dès qu'il est accroché
	Montee = 0.22, -- secondes pour que la traction arrive à pleine force
	VitesseTraction = 135, -- vitesse que donne un câble tout seul
	VitesseDouble = 172, -- vitesse que donnent deux câbles ensemble
	ForceDouble = 1.45, -- force en plus avec deux câbles
	Guidage = 1.6, -- vitesse à laquelle le câble tourne l'élan vers l'accroche (plus grand = plus direct)
	DecalageArc = 20, -- écart de côté : on passe à côté du point, en arc, au lieu de foncer dessus
	Allegement = 0.62, -- part de la gravité annulée quand un câble tire
	VitesseArc = 78, -- vitesse gardée au minimum en tournant autour d'un point
	DistanceArrivee = 15, -- plus près que ça d'un mur, le câble se décroche tout seul
	SansGaz = 0.5, -- force des câbles quand il n'y a plus de gaz
	Enrouleur = 220, -- vitesse à laquelle le tambour avale le mou du câble
	LongueurMin = 9, -- longueur minimale d'un câble

	-- Vitesses
	VitesseMax = 215, -- vitesse maximale normale
	VitesseMaxBonus = 260, -- vitesse maximale avec le gaz ou après un bon décrochage
	DureeBonus = 3, -- secondes pendant lesquelles le bonus de vitesse tient
	Gravite = 112, -- gravité en vol, en studs par seconde au carré
	ControleAir = 58, -- force de Z, Q, S, D en l'air
	Virage = 1.15, -- vitesse à laquelle Z, Q, S, D tournent l'élan, en radians par seconde
	Trainee = 0.03, -- frottement de l'air (0 = aucun)

	-- Gaz
	Poussee = 175, -- force du gaz maintenu
	CoupDeGaz = 46, -- vitesse ajoutée d'un coup au départ du boost
	PartVisee = 0.55, -- part du boost qui suit le regard plutôt que le câble
	Gaz = 100, -- réserve de gaz, en %
	GazCable = 0.05, -- gaz dépensé pour lancer un câble
	GazCoup = 0.25, -- gaz dépensé par un coup de boost
	GazPoussee = 0.5, -- gaz dépensé par seconde de boost maintenu
	GazDoubleSaut = 0.2, -- gaz dépensé par un double saut
	GazBond = 0.2, -- gaz dépensé par un saut arrière
	TitansReference = 20, -- au-delà de ce nombre de titans, chaque action coûte moins de gaz
	ValeurBoss = 5, -- un boss compte pour ce nombre de titans
	TitansInconnus = 20, -- nombre utilisé quand la mission n'a pas de total connu
	AlerteGaz = 25, -- % de gaz : la jauge devient orange
	UrgenceGaz = 10, -- % de gaz : la jauge devient rouge et clignote
	EcartGaz = 3, -- écart en % accepté entre le joueur et le serveur avant correction

	-- Sauts
	Saut = 62, -- vitesse vers le haut d'un saut
	DoubleSaut = 78, -- vitesse vers le haut d'un double saut
	DoubleSautAvant = 30, -- vitesse ajoutée dans la direction voulue
	BondArriere = 96, -- vitesse du saut arrière
	BondHaut = 50, -- vitesse vers le haut du saut arrière
	MaintienBoost = 0.16, -- secondes d'appui sur Espace, depuis le sol, avant que le boost parte

	BonusDecrochage = 0.10, -- part de vitesse gagnée en lâchant dans la montée
	MonteeMini = 18, -- vitesse de montée minimale pour toucher ce bonus

	MemoireTouche = 0.15, -- un appui trop tôt est gardé ce temps-là, en secondes
	Coyote = 0.12, -- temps pour sauter après avoir quitté un bord
	DoubleAppui = 0.27, -- temps maximal entre deux appuis sur S ou sur Espace

	-- Sol
	GardeReception = 0.85, -- part de vitesse gardée en glissade
	VitesseGlissade = 52, -- au-dessus de cette vitesse au sol, on glisse
	VitesseRoulade = 95, -- au-dessus de cette vitesse de chute, on roule
	VitesseHeros = 165, -- au-dessus de cette vitesse de chute, on se pose un genou et une lame au sol
	FreinGlissade = 1.7, -- vitesse à laquelle la glissade ralentit
	VitesseMarche = 27, -- vitesse à pied
	VitesseSprint = 40, -- vitesse en courant (Maj)

	-- Murs
	CourseMurDuree = 1.4, -- secondes de course sur un mur
	CourseMurAngle = 42, -- angle maximal d'arrivée pour courir sur un mur, en degrés
	CourseMurVitesse = 45, -- vitesse minimale pour courir sur un mur

	TauxCalcul = 240, -- pas de calcul par seconde, pour la même sensation à 30, 60 ou 144 images

	LimiteBord = 640, -- distance du centre où le vent commence à repousser (chaque map peut la changer)
	ForceBord = 1.6, -- force de ce retour en douceur
}
