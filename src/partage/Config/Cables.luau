--!strict
-- Allure des câbles.
return {
	Tours = 5, -- nombre de boucles de la spirale
	Rayon = 3.2, -- largeur des boucles au milieu, en studs
	VitesseSpirale = 26, -- vitesse à laquelle la spirale avance
	TempsTension = 0.15, -- secondes pour que le câble devienne droit
	Vibration = 0.5, -- force de la vibration à l'impact
	DureeVibration = 0.35, -- durée de la vibration
	TempsRetour = 0.32, -- secondes pour revenir sur le tambour
	SegmentsPres = 24, -- segments près de la caméra
	SegmentsLoin = 8, -- segments au loin
	DistanceLoin = 260, -- distance à partir de laquelle on simplifie
	Epaisseur = 0.14, -- épaisseur du câble
	Couleur = Color3.fromRGB(176, 182, 190), -- couleur acier
}
