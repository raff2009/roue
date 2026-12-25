--!nocheck
-- grandes:<lancement|raid|victoire|defaite>:<instants séparés par des virgules>[:<id du boss>] — une grande scène sur la vraie map.
return function(X)
	local _, quoi, quand, boss = table.unpack(X.mots)
	local V3, CFrame = X.V3, X.CF
	local Sc = X.M("Scenes")
	X.solParImage = false
	local r = if quoi == "raid" then { mode = "raid", id = boss, rang = "C" } else { mode = "mission", objectif = "elimination", id = X.idMap or string.lower(X.carte), rang = "C" }
	X.demande("creer", r, true); X.Faux.avancer(0.3); X.demande("lancer")
	for _ = 1, 400 do X.pas(1 / 20); if X.Contexte.ecran == "jeu" and Sc.nom then break end end
	print("scène", Sc.nom, X.Contexte.ecran, X.Contexte.racine and X.Contexte.racine.Position)
	if quoi == "victoire" or quoi == "defaite" then
		Sc.passer(); X.avancer(0.4); Sc.passer(); X.avancer(0.6)
		X.Partie.terminer(quoi == "victoire", "essai")
		for _ = 1, 40 do X.pas(1 / 60); if Sc.nom == quoi then break end end
		print("scène", Sc.nom)
	end
	if quoi == "dernier" then
		-- Le dernier titan : on le tue pour de vrai, le joueur juste à côté.
		Sc.passer(); X.avancer(0.4)
		local t; for _, x in X.Rendu.liste do if not t or x.taille > t.taille then t = x end end
		for _, x in X.Titans.liste do if x.id ~= t.id then X.Titans.tuer(x) end end
		X.avancer(5)
		local r1 = X.Contexte.racine
		local d = CFrame.Angles(0, t.lacet, 0).LookVector
		X.Monde.module("Gardien").libere(X.a, 4)
		r1.CFrame = X.CF.new(t.corps:point("nuque") - d * 22 + V3.new(0, 4, 0)); X.Vol.reprendre(V3.new(0, 12, 0))
		X.avancer(0.1)
		X.Titans.tuer(X.Titans.liste[t.id], X.a)
		for _ = 1, 60 do X.pas(1 / 60); if Sc.nom == quoi then break end end
		print("scène", Sc.nom, t.taille, t.pos, t.corps:point("nuque"), X.Contexte.racine.Position)
	end
	X.grille, X.pasSol = 120, 14
	local t0 = X.Faux.temps
	for _, q in string.split(quand, ",") do
		X.avancer(math.max(0, t0 + tonumber(q) - X.Faux.temps))
		if not X.centre then X.centre = X.Camera.dernier.Position end
		X.image(quoi .. " " .. q)
		if quoi == "dernier" then print(q, X.Camera.dernier.Position, X.Contexte.racine.Position) end
	end
	print("fin", Sc.nom, X.Contexte.ecran, X.Contexte.enScene, X.Vol.mode)
end
