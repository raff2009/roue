--!strict
-- Réglages du vol : câbles, gaz, sauts, sol. Tout se règle aussi en jouant, avec le panneau de Studio (touche P).
-- Trop lent ? monte Traction, VitesseTraction et Poussee. Trop rapide ? baisse les mêmes.
-- Trop flottant ? monte Gravite. Trop raide dans les virages ? monte ControleAir et Virage.
return {
	-- Câbles
	Portee = 640, -- longueur maximale d'un câble, en studs (un peu plus de 200 mètres)
	VitesseGrappin = 1900, -- vitesse du grappin (640 studs en un tiers de seconde), en studs par seconde
	DistanceMini = 16, -- plus près que ça, le câble ne s'accroche pas
	RayonAide = 9, -- largeur de l'aide à la visée sur les titans, en studs
	Aide = { 2.5, 6 }, -- le viseur pile dans le vide ? Le grappin cherche tout autour, à ces écarts en degrés
	Traction = 215, -- force avec laquelle un câble tire, dès qu'il est accroché
	Montee = 0.3, -- secondes pour que la traction arrive à pleine force
	VitesseTraction = 120, -- vitesse que donne un câble tout seul
	VitesseDouble = 152, -- vitesse que donnent deux câbles ensemble
	ForceDouble = 1.45, -- force en plus avec deux câbles
	Guidage = 1.6, -- vitesse à laquelle le câble tourne l'élan vers un titan (plus grand = plus direct)
	GuidageDirect = 3.4, -- pareil vers un mur, un arbre ou un toit : on file droit sur le point visé
	DecalageArc = 20, -- écart de côté autour d'un titan : on passe à côté de lui, en arc, au lieu de foncer dessus
	DecalageDirect = 3, -- écart de côté autour d'un point du décor : presque rien, on va droit dessus
	FreinMur = 5, -- en arrivant sur un mur visé, l'élan tourne le long du mur au lieu de s'y écraser (plus petit = plus tôt)
	Allegement = 0.62, -- part de la gravité annulée quand un câble tire
	VitesseArc = 78, -- vitesse gardée au minimum en tournant autour d'un point
	DistanceArrivee = 15, -- plus près que ça d'un mur, le câble se décroche tout seul
	SansGaz = 0.5, -- force des câbles quand il n'y a plus de gaz
	Enrouleur = 220, -- vitesse à laquelle le tambour avale le mou du câble
	LongueurMin = 9, -- longueur minimale d'un câble

	-- Vitesses
	VitesseMax = 190, -- vitesse maximale normale
	VitesseMaxBonus = 230, -- vitesse maximale avec le gaz ou après un bon décrochage
	ElanSol = 24, -- petit élan vers le haut quand un câble s'accroche alors qu'on a les pieds au sol
	DureeBonus = 3, -- secondes pendant lesquelles le bonus de vitesse tient
	Gravite = 112, -- gravité en vol, en studs par seconde au carré
	ControleAir = 82, -- en l'air : force de Q (gauche) et D (droite)
	MonteeAir = 178, -- en l'air : force de Z (monter). La gravité vaut 112
	VitesseMonteeAir = 70, -- vitesse de montée maximale donnée par Z tout seul
	MonteeLibre = 1.5, -- secondes pendant lesquelles Z fait encore monter sans câble ni gaz. Ensuite il freine seulement la chute
	Planer = 0.38, -- part de la force de Z qui reste après ce temps
	DescenteAir = 170, -- en l'air : force de S maintenu (descendre)
	VitesseDescenteAir = 150, -- vitesse de descente maximale donnée par S tout seul
	DelaiDescente = 0.15, -- S fait descendre après ce temps d'appui : le double S du saut arrière n'est jamais gêné
	Virage = 1.15, -- vitesse à laquelle les touches tournent l'élan, en radians par seconde (Q et D en l'air)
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
	Saut = 41, -- vitesse vers le haut d'un saut normal : 7 studs de haut, un peu plus que sa propre taille
	DoubleSaut = 122, -- vitesse vers le haut du double saut (deux fois Espace) : environ 65 studs, un immeuble
	DoubleSautAvant = 30, -- vitesse ajoutée dans la direction voulue
	BondHaut = 142, -- vitesse vers le haut du grand saut (deux fois S), le plus haut de tous : environ 110 studs
	BondArriere = 48, -- vitesse vers l'arrière de ce grand saut
	PlaneDuree = 2.8, -- secondes pendant lesquelles le grand saut fait flotter, une fois en haut
	PlaneVitesse = 42, -- on commence à flotter quand la montée tombe sous cette vitesse
	PlaneGravite = 0.3, -- part de la gravité qui reste pendant qu'on flotte (0 = immobile en l'air)
	MaintienBoost = 0.16, -- secondes d'appui sur Espace, depuis le sol, avant que le boost parte

	BonusDecrochage = 0.10, -- part de vitesse gagnée en lâchant dans la montée
	MonteeMini = 18, -- vitesse de montée minimale pour toucher ce bonus

	MemoireTouche = 0.15, -- un appui trop tôt est gardé ce temps-là, en secondes
	Coyote = 0.12, -- temps pour sauter après avoir quitté un bord
	DoubleAppui = 0.34, -- temps maximal entre deux appuis sur S ou sur Espace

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

}
