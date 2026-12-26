--!nocheck
-- camouflages[:<motif>] <json> <dossier> : peint les motifs des lames et écrit leurs images brutes (pour les regarder hors de Studio), avec le temps de préparation.
return function(X)
	local fs = require("@lune/fs")
	local C = X.M("Camouflages")
	local G = X.Faux.requerir(X.Faux.jeu:GetService("ReplicatedStorage").Vertige.Config.Camouflages, "joueur1")
	local dossier = X.carte
	if not fs.isDir(dossier) then fs.writeDir(dossier) end
	for id in G.Liste do
		local v = C.fiche(id)
		if not X.mots[2] or X.mots[2] == id then
			local t = os.clock()
			for i = 1, G.Images, 4 do fs.writeFile(`{dossier}/{id}_{i}.brut`, C.peindre(v, i)) end
			print(id, math.floor((os.clock() - t) / (G.Images / 4) * 1000 + 0.5) .. " ms par image")
		end
	end
end
