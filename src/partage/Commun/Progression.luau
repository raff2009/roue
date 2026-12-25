--!strict
-- Niveaux et effets des objets équipés.
local Config = script.Parent.Parent.Config
local General = require(Config.General)
local Butin = require(Config.Boutique)
local Progression = {}

-- XP demandé pour passer du niveau n au suivant.
function Progression.demande(niveau: number): number
	return General.XpBase + (niveau - 1) * General.XpParNiveau
end

-- Ajoute de l'XP. Renvoie le nouveau niveau et l'XP restant dans ce niveau.
function Progression.gagner(niveau: number, xp: number, gain: number): (number, number)
	xp += gain
	while xp >= Progression.demande(niveau) do
		xp -= Progression.demande(niveau)
		niveau += 1
	end
	return niveau, xp
end

-- Effet total d'un type d'objet équipé : "lames", "reservoir" ou "bobine".
function Progression.effet(equipe: { [string]: string }?, type: string): number
	local id = equipe and equipe[type]
	local o = id and Butin.Objets[id]
	return if o and o.effet then o.effet else 0
end

return Progression
