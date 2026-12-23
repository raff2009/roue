--!strict
-- Réglages du combat à taille humaine.
return {
	DegatsBase = 100, -- dégâts à la vitesse de référence
	VitesseReference = 120, -- vitesse qui donne les dégâts de base
	Exposant = 1.3, -- plus il est grand, plus la vitesse compte
	DegatsMin = 30, -- dégâts minimum d'un coup
	DegatsMax = 250, -- dégâts maximum d'un coup

	Portee = 13, -- distance à laquelle les lames touchent
	Delai = 0.25, -- temps minimal entre deux coups
	FenetreCoup = 0.2, -- durée pendant laquelle un coup peut toucher
	ToleranceReseau = 0.28, -- secondes de retard acceptées par le serveur
	MargeServeur = 7, -- studs de marge pour la vérification du serveur

	VieJoueur = 100, -- vie d'un soldat
	Vies = 4, -- nombre de vies par mission
	TempsRetour = 4, -- secondes avant de réapparaître
	Regeneration = 3, -- vie rendue par seconde hors combat
	DelaiRegeneration = 6, -- secondes sans dégâts avant de se soigner

	UsureCoup = 7, -- usure d'une lame par coup réussi
	UsureDur = 16, -- usure sur une matière dure
	SoliditeLame = 100, -- état d'une paire neuve
	Paires = 4, -- paires de réserve
	TempsRechange = 0.7, -- secondes pour changer de lames

	ResistanceJambe = 90, -- dégâts pour trancher une jambe
	ResistanceBras = 80, -- dégâts pour trancher un bras
	ResistanceArticulation = 160, -- dégâts pour casser une articulation du cuirassé
	MultiJambe = 1, -- multiplicateur sur les jambes
	MultiCorps = 0.25, -- multiplicateur sur le reste du corps des boss

	ClicsLiberation = 9, -- clics pour se libérer d'une main
	TempsPrise = 4.5, -- secondes avant d'être broyé
	DegatsPrise = 55, -- dégâts si on ne se libère pas

	ArretCoup = 0.06, -- arrêt visuel sur un coup
	ArretNuque = 0.12, -- arrêt visuel sur une nuque tranchée
	RayonCaisse = 14, -- distance pour se ravitailler à une caisse
	DelaiCaisse = 6, -- secondes entre deux ravitaillements
}
