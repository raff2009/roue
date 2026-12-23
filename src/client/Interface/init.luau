--!strict
-- L'interface du jeu : chaque écran a son fichier, celui-ci les met en route.
local Kit = require(script.Kit)
local Accueil = require(script.Accueil)
local Interface = {}

function Interface.demarrer()
	Kit.demarrer()
	Accueil.demarrer()
end

return Interface
