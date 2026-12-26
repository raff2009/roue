--!nocheck
-- geste:<modèle>:<geste>:<temps,…>[:<lacet>/<tangage>/<distance>[/<hauteur>]][:<hauteurs visées, en tailles,…>] : un geste image par image, sur un sol nu.
-- Une ligne d'images par hauteur visée (vide = sans viser).
return function(X)
	local CF, V3, E = X.CF, X.V3, X.Faux.env
	local id, geste = X.mots[2], X.mots[3]
	local T = {}
	for _, t in string.split(X.mots[4], ",") do table.insert(T, tonumber(t)) end
	local vue = string.split(X.mots[5] or "60/-6/1.7/0.5", "/")
	local taille = 50
	local r = CF.new(0, 3000, 0)
	local sol = E.Instance.new("Part")
	sol.Size = V3.new(260, 2, 260); sol.CFrame = CF.new(0, 2999, 0); sol.Anchored = true
	sol.Color = E.Color3.fromRGB(150, 146, 130); sol.Material = E.Enum.Material.Slate; sol.Parent = X.W
	table.clear(X.Rendu.liste)
	X.grille, X.pasSol = 2, 1
	X.centre = V3.new(0, 9000, 0)
	local plat = function() return 3000 end
	local An = X.Faux.requerir(X.Monde.partage.Commun.Animateur, "joueur1")
	for _, h in string.split(X.mots[6] or "", ",") do
		local corps = X.M("Corps").nouveau(id, taille, 3, r, id)
		local function pas(dt, visee) corps:avancer(dt, r, V3.new(), { rythme = 1, sol = plat, detail = 0, hauteur = visee }); X.Faux.image(dt) end
		for i = 1, 900 do pas(1 / 60); if i > 70 and corps.v and not corps.v.morceaux then break end end
		if not corps.v or corps.v.morceaux then error("modèle non chargé : " .. id) end
		local visee = nil
		if tonumber(h) then visee = An.viser(corps.s, id, geste, tonumber(h) * taille) end
		corps.anim:jouer(geste)
		local t = 0
		for _, but in T do
			while t < but - 1e-6 do local d = math.min(1 / 60, but - t); pas(d, visee); t += d end
			local vise = V3.new(0, 3000 + taille * tonumber(vue[4] or "0.5"), 0)
			local o = (CF.new(vise) * CF.Angles(0, math.rad(tonumber(vue[1])), 0) * CF.Angles(math.rad(tonumber(vue[2])), 0, 0)).LookVector
			table.insert(X.Rendu.liste, { corps = corps })
			X.image(string.format("%s %.2f %s", geste, but, h), CF.lookAt(vise - o * taille * tonumber(vue[3]), vise))
			table.clear(X.Rendu.liste)
		end
		corps:detruire()
	end
end
