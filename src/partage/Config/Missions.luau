--!strict
-- Missions, rangs et récompenses.
return {
	ActifsMax = 12, -- titans actifs en même temps, au maximum
	TempsMax = 900, -- durée maximale d'une mission, en secondes
	DelaiArrivee = 2.2, -- secondes entre deux arrivées
	Rangs = {
		C = {
			titans = 10, -- nombre total de titans
			actifs = 5, -- actifs en même temps
			deviants = 0, -- part de déviants
			vie = 1, -- multiplicateur de vie
			degats = 0.75, -- multiplicateur de dégâts reçus
			vitesse = 0.9, -- multiplicateur de vitesse des titans
			or_ = 100, -- or gagné
			xp = 50, -- XP gagnée
			cristaux = 0, -- cristaux gagnés
			chances = { commun = 80, rare = 18, epique = 2, legendaire = 0, mythique = 0 }, -- chances d'objet en %
		},
		B = {
			titans = 18, actifs = 8, deviants = 0.20, vie = 1.15, degats = 1, vitesse = 1, -- rang moyen
			or_ = 350, xp = 175, cristaux = 5, -- récompenses
			chances = { commun = 50, rare = 35, epique = 13, legendaire = 2, mythique = 0 }, -- chances d'objet en %
		},
		A = {
			titans = 28, actifs = 12, deviants = 0.40, vie = 1.35, degats = 1.3, vitesse = 1.12, -- rang difficile
			or_ = 1200, xp = 600, cristaux = 25, -- récompenses
			chances = { commun = 0, rare = 45, epique = 35, legendaire = 17, mythique = 3 }, -- chances d'objet en %
		},
	} :: { [string]: any },
	Defense = {
		vagues = 3, -- nombre de vagues
		pause = 8, -- secondes entre deux vagues
		viePorte = 1000, -- solidité de la porte
		degatsCoup = 45, -- dégâts d'un titan sur la porte
		rayon = 50, -- distance à laquelle un titan frappe la porte
		interet = 95, -- un titan quitte la porte des yeux si un joueur est plus près que ça
	},
	Ordre = { "C", "B", "A" }, -- ordre d'affichage des rangs
}
