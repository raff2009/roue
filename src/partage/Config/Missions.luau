--!strict
-- Missions, rangs et récompenses.
local Ennemis = require(script.Parent.Ennemis)
-- Le nombre de titans d'un rang se règle dans Config/Ennemis.
local function total(rang: string): number
	local n = 0
	for _, k in Ennemis.Rangs[rang].types do
		n += k
	end
	return n
end
return {
	TempsMax = 1500, -- durée maximale d'une mission, en secondes
	AttenteChargement = 25, -- secondes au plus à attendre les joueurs lents avant de commencer
	Rangs = {
		C = {
			titans = total("C"), -- nombre total de titans
			or_ = 100, -- or gagné
			xp = 50, -- XP gagnée
			cristaux = 0, -- cristaux gagnés
			chances = { commun = 80, rare = 18, epique = 2, legendaire = 0, mythique = 0 }, -- chances d'objet en %
		},
		B = {
			titans = total("B"), -- rang moyen
			or_ = 350, xp = 175, cristaux = 5, -- récompenses
			chances = { commun = 50, rare = 35, epique = 13, legendaire = 2, mythique = 0 }, -- chances d'objet en %
		},
		A = {
			titans = total("A"), -- rang difficile
			or_ = 1200, xp = 600, cristaux = 25, -- récompenses
			chances = { commun = 0, rare = 45, epique = 35, legendaire = 17, mythique = 3 }, -- chances d'objet en %
		},
	} :: { [string]: any },
	Defense = {
		-- Tous les titans sont là dès le début. Ils marchent sur la porte en plusieurs assauts, lancés à ces moments (en secondes),
		-- ou plus tôt si l'assaut d'avant est éliminé.
		assauts = { 0, 75, 165 },
		pause = 8, -- secondes de calme avant le premier assaut
		viePorte = 7000, -- solidité de la porte
		degatsCoup = 16, -- dégâts d'un titan sur la porte
		rayon = 50, -- distance à laquelle un titan frappe la porte
		interet = 95, -- un titan quitte la porte des yeux si un joueur est plus près que ça
	},
	Ordre = { "C", "B", "A" }, -- ordre d'affichage des rangs
}
