--!nocheck
-- course:<modèle>:<vitesse en tailles par seconde>[:<lacet>/<tangage>/<distance>[/<hauteur>]][:<images>][:<avec>] : un titan qui marche ou court, image par image sur un cycle.
-- <avec> : « virage » (il tourne), « descente » (sol en pente).
return function(X)
	local CF, V3 = X.CF, X.V3
	local id, vit = X.mots[2], tonumber(X.mots[3])
	local vue = string.split(X.mots[4] or "90/-4/1.35/0.42", "/")
	local n = tonumber(X.mots[5]) or 8
	local taille = 50
	local vt = 0
	local r = CF.new(0, 3000, 0)
	local ennemi = string.find(id, "ennemi")
	local corps = X.M("Corps").nouveau(id, taille, 3, r, X.mots[7] or id)
	table.clear(X.Rendu.liste)
	X.grille, X.pasSol = 2, 1
	local sol = function() return 3000 end
	local p = V3.new(0, 3000, 0)
	local function pas(dt)
		vt = math.min(vit, vt + dt * vit / 0.6)
		if X.mots[6] == "virage" then r *= CF.Angles(0, dt * 0.8, 0) end
		p += r.LookVector * vt * taille * dt
		r = r.Rotation + p
		corps:avancer(dt, r, r.LookVector * vt * taille, { rythme = 1, sol = sol, detail = 0 })
		X.Faux.image(dt)
	end
	for _ = 1, 170 do pas(1 / 60) end
	if not corps.v or corps.v.morceaux then error("modèle non chargé : " .. id) end
	-- Attend le début d'un cycle, puis prend n images réparties sur ce cycle.
	local avant = corps.anim.cycle
	for _ = 1, 400 do pas(1 / 120); if corps.anim.cycle < avant - 0.5 then break end; avant = corps.anim.cycle end
	for i = 0, n - 1 do
		local but = i / n
		for _ = 1, 400 do if corps.anim.cycle >= but then break end; pas(1 / 240) end
		local vise = p + V3.new(0, taille * tonumber(vue[4] or "0.42"), 0)
		local o = (CF.new(vise) * CF.Angles(0, math.rad(tonumber(vue[1])), 0) * CF.Angles(math.rad(tonumber(vue[2])), 0, 0)).LookVector
		X.centre = p
		table.insert(X.Rendu.liste, { corps = corps })
		X.image(string.format("cycle %.2f", corps.anim.cycle), CF.lookAt(vise - o * taille * tonumber(vue[3]), vise))
		table.clear(X.Rendu.liste)
	end
end
