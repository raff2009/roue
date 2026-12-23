--!strict
-- Réglages de la caméra.
return {
	Distance = 15, -- recul derrière le joueur
	DistanceVitesse = 7, -- recul ajouté à pleine vitesse
	Hauteur = 2.6, -- hauteur au-dessus du centre du joueur
	Epaule = 2.4, -- décalage sur l'épaule
	Souplesse = 14, -- vitesse à laquelle la caméra rattrape le joueur
	Avance = 0.045, -- regard un peu en avant de la trajectoire
	ChampRepos = 70, -- champ de vision à l'arrêt
	ChampVitesse = 95, -- champ de vision à pleine vitesse
	InclinaisonMax = 6, -- inclinaison maximale dans les virages, en degrés
	Sensibilite = 0.0032, -- sensibilité de la souris
	SensibiliteManette = 2.6, -- sensibilité du stick
	SensibiliteTactile = 0.006, -- sensibilité du doigt
	AngleBas = -78, -- regard le plus bas, en degrés
	AngleHaut = 80, -- regard le plus haut, en degrés
	RayonMur = 0.8, -- marge pour ne jamais traverser un mur
	DistanceColosse = 90, -- recul en colosse
	ChampColosse = 80, -- champ de vision en colosse
	Secousse = 1, -- force des secousses (0 = aucune)
}
