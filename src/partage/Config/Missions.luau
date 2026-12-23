--!strict
-- Missions, rangs et récompenses.
return {
	ActifsMax = 12, -- colosses actifs en même temps, au maximum
	TempsMax = 900, -- durée maximale d'une mission, en secondes
	DelaiArrivee = 1.4, -- secondes entre deux arrivées par la Brume
	Rangs = {
		C = {
			colosses = 10, -- nombre total de colosses
			actifs = 5, -- actifs en même temps
			speciaux = 0.10, -- part de Rôdeurs et de Veilleurs
			vie = 1, -- multiplicateur de vie
			degats = 0.75, -- multiplicateur de dégâts reçus
			vitesse = 0.9, -- multiplicateur de vitesse des colosses
			or_ = 100, -- or gagné
			xp = 50, -- XP gagnée
			cristaux = 0, -- cristaux gagnés
			chances = { commun = 80, rare = 18, epique = 2, legendaire = 0, mythique = 0 }, -- chances d'objet en %
		},
		B = {
			colosses = 18, -- nombre total de colosses
			actifs = 8, -- actifs en même temps
			speciaux = 0.35, -- part de Rôdeurs et de Veilleurs
			vie = 1.15, -- multiplicateur de vie
			degats = 1, -- multiplicateur de dégâts reçus
			vitesse = 1, -- multiplicateur de vitesse des colosses
			or_ = 350, -- or gagné
			xp = 175, -- XP gagnée
			cristaux = 5, -- cristaux gagnés
			chances = { commun = 50, rare = 35, epique = 13, legendaire = 2, mythique = 0 }, -- chances d'objet en %
		},
		A = {
			colosses = 28, -- nombre total de colosses
			actifs = 12, -- actifs en même temps
			speciaux = 0.60, -- part de Rôdeurs et de Veilleurs
			vie = 1.35, -- multiplicateur de vie
			degats = 1.3, -- multiplicateur de dégâts reçus
			vitesse = 1.12, -- multiplicateur de vitesse des colosses
			or_ = 1200, -- or gagné
			xp = 600, -- XP gagnée
			cristaux = 25, -- cristaux gagnés
			chances = { commun = 0, rare = 45, epique = 35, legendaire = 17, mythique = 3 }, -- chances d'objet en %
		},
	},
	Defense = {
		vagues = 3, -- nombre de vagues
		pause = 8, -- secondes entre deux vagues
		vieEcluse = 1000, -- solidité de la grande écluse
		degatsCoup = 45, -- dégâts d'un colosse sur l'écluse
		rayon = 46, -- distance à laquelle un colosse frappe l'écluse
	},
	Escorte = {
		vitesse = 7, -- vitesse de la nacelle
		vie = 900, -- solidité de la nacelle
		degatsCoup = 40, -- dégâts d'un colosse sur la nacelle
		rayonArret = 90, -- la nacelle attend si un colosse est plus près que ça
		altitude = 34, -- hauteur de la nacelle au-dessus du sol
	},
	Ordre = { "C", "B", "A" }, -- ordre d'affichage des rangs
}
