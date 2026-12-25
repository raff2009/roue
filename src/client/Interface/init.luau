--!strict
-- L'interface du jeu : chaque écran a son fichier, celui-ci les met en route.
local Kit = require(script.Kit)
local Interface = {}

function Interface.demarrer()
	Kit.demarrer()
	-- Un écran qui échoue ne doit pas empêcher les autres de s'ouvrir.
	for _, m in { script.Accueil, script.Hud, script.Alertes, script.MenuJeu, script.Chargement, script.Serum, script.Resultats, script.Annonce, script.SousTitres, script.Cinema, script.Tactile, script.Reglages, script.Essais, script.Avis } do
		local ok, erreur = pcall(function()
			(require(m) :: any).demarrer()
		end)
		if not ok then
			warn(`VERTIGE : l'écran « {m.Name} » n'a pas démarré : {erreur}`)
		end
	end
end

return Interface
