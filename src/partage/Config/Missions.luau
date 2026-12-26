--!strict
-- Missions et rangs. Les récompenses sont dans Config/Recompenses.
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
		},
		B = {
			titans = total("B"), -- rang moyen
		},
		A = {
			titans = total("A"), -- rang difficile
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
	-- Niveau de joueur demandé pour jouer sur une map. Une map absente d'ici est ouverte à tous.
	Deblocage = {
		villehaute = 3, -- Ville-Haute : à partir du niveau 3
		chateau = 5, -- Château en Ruine : à partir du niveau 5
	} :: { [string]: number },
	MapsLibresDansStudio = true, -- dans Studio, toutes les maps sont ouvertes pour tester
}
