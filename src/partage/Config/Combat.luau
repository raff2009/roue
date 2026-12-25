--!strict
-- Réglages du combat à taille humaine : lames, lances, vie, ravitaillement.
-- Les lames cassent trop souvent ? baisse les quatre Usure. Trop peu ? monte-les.
return {
	-- Dégâts des lames
	DegatsBase = 100, -- dégâts à la vitesse de référence
	VitesseReference = 120, -- vitesse qui donne les dégâts de base
	Exposant = 1.3, -- plus il est grand, plus la vitesse compte
	DegatsMin = 30, -- dégâts minimum d'un coup
	DegatsMax = 250, -- dégâts maximum d'un coup
	BonusCharge = 0.4, -- dégâts en plus d'un coup chargé à fond (0,4 = 40 %)
	TempsCharge = 0.7, -- secondes de clic maintenu pour un coup chargé à fond
	VitesseTourbillon = 120, -- vitesse à partir de laquelle un coup chargé devient un tourbillon

	Portee = 13, -- distance à laquelle les lames touchent
	Delai = 0.42, -- temps minimal entre deux coups
	FenetreCoup = 0.24, -- durée pendant laquelle un coup peut toucher
	ToleranceReseau = 0.28, -- secondes de retard acceptées par le serveur
	MargeServeur = 7, -- studs de marge pour la vérification du serveur
	PorteeFixe = 150, -- distance à laquelle le soldat fixe un titan, clic maintenu

	-- Lames
	SoliditeLame = 100, -- état d'une paire neuve, en %
	UsureNuque = 4, -- usure d'un coup dans la nuque, en %
	UsureCorps = 6, -- usure d'un coup dans le corps, en %
	UsureDur = 15, -- usure sur une armure ou une zone durcie, en %
	UsureMur = 3, -- usure contre un mur, en %
	Rayee = 60, -- sous ce %, les lames sont rayées
	Ebrechee = 30, -- sous ce %, les lames sont ébréchées
	Paires = 3, -- paires de rechange dans les fourreaux
	TempsRechange = 1.2, -- secondes pour changer de lames
	TempsArme = 0.55, -- secondes pour passer des lames aux lances

	-- Lances
	Lances = 6, -- lances au départ : deux sur les bras, le reste en réserve
	DelaiLance = 0.38, -- temps minimal entre deux tirs
	RechargeLances = 1.5, -- secondes pour remettre une lance sur chaque bras
	VitesseLance = 300, -- vitesse d'une lance, en studs par seconde
	ChuteLance = 26, -- gravité sur une lance
	PorteeLance = 460, -- distance maximale d'une lance
	DelaiExplosion = 1, -- secondes entre le moment où elle se plante et l'explosion
	RayonExplosion = 24, -- rayon de l'explosion, en studs
	DegatsLance = 260, -- dégâts au centre de l'explosion
	LanceCorps = 0.5, -- part de ces dégâts quand la lance explose loin de la nuque
	SouffleLance = 95, -- force qui repousse un joueur trop près
	RayonSouffle = 34, -- distance à laquelle on est repoussé
	Recul = 26, -- recul du tireur, en studs par seconde

	-- Soldat
	VieJoueur = 100, -- vie d'un soldat
	Vies = 4, -- nombre de vies par mission
	TempsRetour = 4, -- secondes avant de réapparaître
	Regeneration = 3, -- vie rendue par seconde hors combat
	DelaiRegeneration = 6, -- secondes sans dégâts avant de se soigner

	ResistanceJambe = 90, -- dégâts pour trancher une jambe
	ResistanceBras = 80, -- dégâts pour trancher un bras
	ResistanceArticulation = 160, -- dégâts pour casser une articulation du cuirassé
	MultiJambe = 1, -- multiplicateur sur les jambes
	MultiCorps = 0.25, -- multiplicateur sur le reste du corps des boss

	ClicsLiberation = 9, -- clics pour se libérer d'une main
	TempsPrise = 4.5, -- secondes avant d'être broyé
	PriseElimine = true, -- pas libéré à temps : l'écran devient noir et le joueur est éliminé (false = il perd seulement DegatsPrise)
	DegatsPrise = 55, -- dégâts si on ne se libère pas, quand PriseElimine = false

	-- Sensations
	ArretCoup = 0.05, -- arrêt sur image d'un coup rapide
	ArretCharge = 0.08, -- arrêt sur image d'un coup chargé
	ArretNuque = 0.12, -- arrêt sur image sur une nuque tranchée
	RalentiExecution = 0.3, -- ralenti d'une exécution, en secondes (une fois sur trois au plus)

	-- Messages pendant les enchaînements
	DelaiSerie = 7, -- secondes entre deux nuques pour une « Double élimination »
	CoupParfait = 0.92, -- charge du coup (de 0 à 1) à partir de laquelle une nuque tranchée est un « Coup parfait »
	DelaiVitesse = 15, -- secondes au moins entre deux « Vitesse maximale »

	-- Ravitaillement
	RayonCaisse = 14, -- distance pour se ravitailler
	TempsRavitaillement = 3, -- secondes à maintenir F
	BougeRavitaillement = 9, -- vitesse à partir de laquelle le ravitaillement s'arrête
}
