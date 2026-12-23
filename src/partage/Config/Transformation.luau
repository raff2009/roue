--!strict
-- La scène de transformation, temps par temps (en secondes).
-- Aucun sang ni blessure : le sérum passe par la valve du gantelet de l'équipement.
return {
	Duree = 5.5, -- scène complète, la première fois
	DureeCourte = 1.8, -- version courte ensuite
	AppuiLong = 0.45, -- garder F appuyé ce temps-là relance la scène longue
	Appel = 0.6, -- le temps ralentit, le son s'étouffe
	Serum = 1.5, -- il sort la seringue de sa ceinture
	Decision = 2.2, -- la seringue se place dans la valve du gantelet
	Silence = 2.6, -- le sceau se brise, tout se tait
	Eclair = 3.4, -- l'éclair tombe : un seul flash
	Corps = 4.8, -- le titan s'assemble dans la vapeur
	Rugissement = 5.5, -- il se redresse et rugit
	Flash = 0.12, -- durée du flash, en secondes
	Opacite = 0.55, -- force du flash (0.2 si l'option « réduire les flashs » est active)
	OpaciteReduite = 0.2, -- force du flash réduit
	RayonSouffle = 60, -- taille de l'onde de choc visible
}
