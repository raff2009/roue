--!nocheck
-- explosion:<temps,temps…>:<vue> — temps comptés depuis la détonation ; vue « jeu » (la caméra de la scène),
-- « rue/<distance> » (un soldat au sol, à cette distance) ou « haut/<distance>/<hauteur> »
return function(X)
	local Faux, CF, V3 = X.Faux, X.CF, X.V3
	local _, temps, vue = table.unpack(X.mots)
	X.solParImage = true; X.grille, X.pasSol = 110, 12
	if X.carte == "Essai" then X.demande("essai"); Faux.avancer(6) else
		X.demande("creer", { mode = "mission", objectif = "elimination", id = string.lower(X.carte), rang = "C" }, true); Faux.avancer(0.4); X.demande("lancer")
		while X.Contexte.ecran ~= "jeu" do Faux.avancer(0.5) end
		Faux.avancer(6)
	end
	X.Partie.active.prochain = 1e12
	local e = X.Etat.joueurs[X.a]; e.protege = 1e12
	local Carte = X.Monde.module("Carte")
	local mieux, n0 = nil, -1
	for m in Carte.maisons do
		local p, n = m:GetAttribute("C").Position, 0
		for q in Carte.maisons do if (q:GetAttribute("C").Position - p).Magnitude < 260 then n += 1 end end
		if n > n0 and Carte.grandMur(p) > 330 then mieux, n0 = p, n end
	end
	local C = X.Monde.config("ColossalConfig")
	X.demande("serum", "colossal"); Faux.avancer(0.3)
	e.jauge = 1; X.Monde.module("Joueurs").envoyerArmes(e); Faux.avancer(0.3)
	-- Il se place pour que le quartier soit devant lui.
	local nav = X.Monde.module("Navigation")
	local place = mieux + V3.new(0, 0, C.Devant)
	X.Contexte.racine.CFrame = CF.new(place.X, nav.sol(place.X, place.Z) + 60, place.Z); X.Camera.lacet = 0; Faux.avancer(0.1)
	X.Camera.lacet = 0; X.presser("F", 0.05); Faux.avancer(0.1)
	local s = X.M("Transformation").scenes[X.a.UserId]
	print("explose", s and s.explose, "place", s and s.place, "cote", s and s.cote)
	X.centre = s.explose
	local v = string.split(vue or "jeu", "/")
	for _, t in string.split(temps, ",") do
		X.avancer(s.debut + s.detonation + X.Monde.config("TransformationConfig").plus("colossal") + tonumber(t) - Faux.temps)
		local cam = nil
		if v[1] ~= "jeu" then
			local d, h = tonumber(v[2]), tonumber(v[3] or "0")
			local a = math.rad(tonumber(v[4] or "115"))
			local q = s.explose + V3.new(math.sin(a) * d, 0, math.cos(a) * d)
			local sol = nav.sol(q.X, q.Z)
			cam = CF.lookAt(V3.new(q.X, sol + 6 + h, q.Z), s.explose + V3.new(0, if h > 0 then 60 else 90, 0))
		end
		X.image(t, cam)
	end
	print("cote", s.cote)
end
