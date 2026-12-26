--!strict
-- Allure des câbles.
return {
	Tours = 12, -- nombre de boucles rondes sur un long câble (moins sur un câble court)
	Rayon = 3.4, -- largeur des boucles au départ, en studs
	Avance = 1.6, -- les boucles se couchent d'avant en arrière : de côté aussi, on voit de vrais ronds (0 = de simples vagues)
	Serre = 1.5, -- les boucles sont serrées près du joueur et s'écartent au loin (1 = toutes pareilles)
	Resserre = 0.3, -- largeur qui reste à l'arrivée du grappin (0,3 = 30 %)
	VitesseSpirale = 26, -- vitesse à laquelle la spirale avance
	TempsTension = 0.15, -- secondes pour que le câble devienne droit
	Vibration = 0.5, -- force de la vibration à l'impact
	DureeVibration = 0.35, -- durée de la vibration
	TempsRetour = 0.32, -- secondes pour revenir sur le tambour
	SegmentsPres = 60, -- morceaux du câble près de la caméra
	Courbe = 5, -- traits qui arrondissent chaque morceau : plus il y en a, plus les ronds sont ronds
	SegmentsLoin = 10, -- morceaux au loin
	DistanceLoin = 260, -- distance à partir de laquelle on simplifie
	Epaisseur = 0.11, -- épaisseur du câble
	Couleur = Color3.fromRGB(150, 156, 166), -- couleur acier
	Reflet = Color3.fromRGB(226, 232, 240), -- reflet, un segment sur deux
}
