--!strict
-- Réglages généraux du jeu.
return {
	ServeursReserves = true, -- une partie = un serveur à part (jamais dans Studio)
	SerumsLibresDansStudio = true, -- dans Studio, tous les sérums sont débloqués pour tester
	JaugePleineDansStudio = true, -- dans Studio, la jauge de sérum est pleine au départ
	JoueursMission = 4, -- joueurs maximum en mission
	JoueursRaid = 8, -- joueurs maximum en raid
	CleSauvegarde = "Vertige_Joueurs_v1", -- nom du stockage des joueurs
	SauvegardeToutes = 90, -- secondes entre deux sauvegardes
	BailSession = 600, -- secondes avant qu'un autre serveur puisse reprendre une sauvegarde bloquée
	EcartMax = 25, -- écart en studs avant une correction de position
	VitesseServeurMax = 330, -- vitesse maximale crédible vue du serveur
	EnvoisColosses = 15, -- positions de colosses envoyées par seconde
	DistanceSimple = 420, -- distance à partir de laquelle un colosse est animé moins souvent
	XpBase = 120, -- XP pour passer du niveau 1 au niveau 2
	XpParNiveau = 45, -- XP demandé en plus à chaque niveau
}
