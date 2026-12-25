--!nocheck
-- Essai de la salle de test (Studio) : on l'ouvre, on joue TOUTES les animations de tous les personnages, on écoute tous les sons, on la ferme.
local fs, serde = require("@lune/fs"), require("@lune/serde")
return function(o)
	local Faux, M, ok = o.Faux, o.M, o.ok
	local Contexte, Camera, Poses = M("Contexte"), M("Camera"), M("Poses")
	local E = M("Interface/Essais")
	local pg = o.joueur:FindFirstChild("PlayerGui")
	local page = pg:FindFirstChild("Essais")
	local W = Faux.jeu:GetService("Workspace")
	local function dessiner(nom)
		if o.dessins then fs.writeFile(o.dessins .. "/" .. nom .. ".json", serde.encode("json", { Faux.arbre(page) })) end
	end
	local function cliquer(nom, dans) Faux.cliquer((dans or page):FindFirstChild(nom, true), "joueur1"); Faux.image(1 / 60) end
	Faux.ecran("joueur1", 1280, 720); Faux.avancer(0.3)
	local avant = Camera.libre
	local allumes = {}
	for _, g in pg:GetChildren() do if g.Enabled then table.insert(allumes, g) end end
	ok("fermée au départ", page ~= nil and not page.Enabled)
	o.presser("O"); Faux.avancer(0.3)
	ok("la touche O ouvre la salle", page.Enabled and W:FindFirstChild("SalleDeTest") ~= nil)
	local seuls = true
	for _, g in allumes do if g.Enabled then seuls = false end end
	ok("le reste de l'affichage est caché", seuls)
	cliquer("Anim_fauche"); Faux.avancer(0.1); dessiner("essais_1280")
	-- Les vitesses
	local p = nil
	for _, x in Poses.tous do if x.acteur then p = x end end
	ok("un soldat est là", p ~= nil and p.geste ~= nil)
	local function lire(f) local a = p.horloge; f(); return p.horloge - a end
	cliquer("Boucle")
	local n = lire(function() Faux.avancer(0.5) end)
	cliquer("Ralenti"); local r = lire(function() Faux.avancer(0.5) end)
	cliquer("Image"); local z = lire(function() Faux.avancer(0.5) end)
	local i = lire(function() cliquer("Image"); Faux.avancer(0.2) end)
	ok("vitesse normale, ralenti, arrêt, une image", math.abs(n - 0.5) < 0.05 and math.abs(r - 0.125) < 0.03 and z < 0.001 and math.abs(i - 1 / 30) < 0.002, string.format("%.2f %.2f %.3f %.3f", n, r, z, i))
	cliquer("Boucle"); cliquer("Normal")
	-- Tout le monde, toutes les animations
	local total = 0
	for _, id in { "soldat", "assaillant", "feminin", "cuirasse", "colossal", "bestial", "marteau", "machoire", "normal", "rapide", "quatre", "deviant" } do
		cliquer("Perso_" .. id); Faux.avancer(0.4)
		local l, k = page:FindFirstChild("Animations", true):FindFirstChild("Liste"), 0
		for _, b in l:GetChildren() do
			if string.sub(b.Name, 1, 5) == "Anim_" then
				Faux.cliquer(b, "joueur1"); Faux.avancer(if id == "soldat" or id == "assaillant" then 0.12 else 0.05); k += 1
			end
		end
		if id == "assaillant" then cliquer("Anim_direct"); cliquer("Gauche"); Faux.avancer(0.1); dessiner("essais_titan_1280"); cliquer("Gauche") end
		total += k
		ok("animations de " .. id, k > 40, k)
	end
	-- Un identifiant collé dans la config : l'animation importée remplace le geste, calée sur sa durée, puis on revient au mouvement d'origine.
	do
		local Mv = Faux.requerir(Faux.jeu:GetService("ReplicatedStorage").Vertige.Config.Mouvements, "joueur1")
		cliquer("Perso_assaillant"); Faux.avancer(1)
		Mv.ImporteesTitans.assaillant.direct = "123"
		cliquer("Anim_direct"); Faux.avancer(0.2)
		local c = E.montre()
		local p = c.pisteActive
		ok("animation importée jouée", p ~= nil and c.partImport == 1, c.partImport)
		ok("calée sur la durée du geste", p and math.abs(p.TimePosition - c.anim.t / 1 * 1.5) < 0.02, p and p.TimePosition)
		cliquer("Boucle"); Faux.avancer(1.6); cliquer("Boucle")
		ok("puis le mouvement d'origine revient", c.pisteActive == nil and c.partImport == 0, c.partImport)
		Mv.ImporteesTitans.assaillant.direct = nil
	end
	cliquer("Onglet_sons"); Faux.avancer(0.2); dessiner("essais_sons_1280")
	local sons = 0
	for _, b in page:FindFirstChild("Sons", true):FindFirstChild("Liste"):GetChildren() do
		if string.sub(b.Name, 1, 4) == "Son_" then Faux.cliquer(b, "joueur1"); Faux.image(1 / 60); sons += 1 end
	end
	ok("tous les sons s'écoutent", sons > 60, sons)
	cliquer("Fermer"); Faux.avancer(0.2)
	local revenus = true
	for _, g in allumes do if not g.Enabled then revenus = false end end
	ok("fermée : tout revient", not page.Enabled and revenus and W:FindFirstChild("SalleDeTest") == nil and Camera.libre == avant and not Contexte.bloque)
	-- Elle se ferme toute seule quand l'écran change.
	o.presser("O"); Faux.avancer(0.2)
	o.demande("essai"); Faux.avancer(6)
	ok("la partie qui commence la ferme", not page.Enabled and Contexte.ecran ~= "menu", Contexte.ecran)
	print("  " .. total .. " animations jouées")
end
