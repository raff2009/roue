--!strict
-- La scène de transformation, temps par temps (en secondes).
-- Aucun sang ni blessure : le sérum passe par la valve du gantelet de l'équipement.
return {
	Duree = 5.5, -- scène complète, la première fois d'une partie
	DureeCourte = 1.8, -- version courte ensuite
	AppuiLong = 0.4, -- garder F appuyé ce temps-là joue la scène longue
	Appel = 0.7, -- il plante ses pieds, le monde s'étouffe
	Serum = 1.9, -- la cartouche sort de la ceinture et se plante dans la valve
	Lumiere = 2.7, -- la lumière monte dans les tuyaux jusqu'à l'épaule
	Sceau = 3.2, -- il brise le sceau d'ambre, puis le silence
	Silence = 0.3, -- durée du silence total avant l'éclair
	Eclair = 3.6, -- l'éclair part du sol et monte vers le ciel
	Corps = 5.0, -- le titan s'assemble : la main, l'épaule, le buste, la tête
	Flash = 0.12, -- durée de l'unique flash
	Opacite = 0.75, -- force du flash
	OpaciteReduite = 0.2, -- force du flash avec l'option « réduire les flashs »
	RayonSouffle = 60, -- taille de l'onde de choc
	Memoire = 0.5, -- les touches appuyées dans cette dernière partie sont gardées
	Fissures = 0.9, -- durée de l'effondrement à la fin, en secondes
}
