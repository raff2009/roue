--!nocheck
-- titan:<modèle>:<touches>:<temps,temps…>:<vue> — vue « jeu », ou lacet/tangage/distance[/hauteur]
-- touches : eveil (la transformation), clic, garde, A, E, R, T, sortir (touche 5), ou une suite « A+0.9+E » (touche, attente, touche…)
return function(X)
	local Faux, CF, V3 = X.Faux, X.CF, X.V3
	local _, id, touches, temps, vue = table.unpack(X.mots)
	X.sansDecor = X.mots[9] == "vide" -- 9e mot : « vide » cache les maisons et les arbres, pour bien voir le geste
	X.demande("essai"); Faux.avancer(6)
	X.Partie.active.prochain = 1e12; X.Titans.vider()
	local e = X.Etat.joueurs[X.a]; e.protege = 1e12
	X.demande("serum", id); Faux.avancer(0.3)
	if string.find(touches, "T") then X.demande("capacites", id, "TER"); Faux.avancer(0.3) end -- la quatrième capacité, à la place de la première
	e.jauge = 1; X.Monde.module("Joueurs").envoyerArmes(e); Faux.avancer(0.3)
	local function camera(f)
		if vue == "jeu" or not vue then return nil end
		local v = string.split(vue, "/")
		if v[1] == "main" then
			-- « main/D/lacet/tangage/distance[/hauteur] » : de près sur une main (D, G, ou 2 pour les deux).
			local a, b = f.corps:main("D"), f.corps:main("G")
			local c = (if v[2] == "D" then a elseif v[2] == "G" then b else (a + b) / 2) + V3.new(0, f.taille * tonumber(v[6] or "0"), 0)
			local dir = CF.Angles(0, f.lacet + math.rad(tonumber(v[3])), 0) * CF.Angles(math.rad(tonumber(v[4])), 0, 0)
			return CF.lookAt(c + dir * V3.new(0, 0, -f.taille * tonumber(v[5])), c)
		end
		return X.vue(f, tonumber(v[1]), tonumber(v[2]), tonumber(v[3]), tonumber(v[4] or "0.5"))
	end
	local T = {}
	for _, t in string.split(temps, ",") do table.insert(T, tonumber(t)) end
	-- 8e mot : « mur » pour partir du départ normal ; sinon il est posé sur un terrain dégagé.
	if X.mots[8] ~= "mur" then
		local Nav = X.Monde.module("Navigation")
		local mieux, place = 1e9, nil
		for x = -300, 300, 30 do for z = -300, 300, 30 do
			local q = V3.new(x, Nav.sol(x, z), z)
			if q.Magnitude < mieux and Nav.degage(q, 34) then mieux, place = q.Magnitude, q end
		end end
		X.Contexte.racine.CFrame = CF.new(place + V3.new(0, 3, 0)); Faux.avancer(0.5)
	end
	for _, n in { "Head", "RightHand", "LeftHand" } do X.Contexte.perso[n].Color = X.Faux.env.Color3.fromRGB(228, 178, 140) end
	X.presser("F", 0.05)
	local C, F = X.Contexte, X.M("Forme")
	if touches == "eveil" then
		local t0 = Faux.temps
		local Tr = X.M("Transformation")
		for _, t in T do
			X.avancer(t0 + t - Faux.temps)
			local f = C.forme
			for _, s in Tr.scenes or {} do f = f or { taille = s.corps and s.corps.taille or 54, pos = s.place, lacet = s.lacet } end
			X.image(string.format("%.2f", t), f and camera(f))
		end
		return
	end
	while not C.forme do Faux.image(1 / 60) end
	Faux.avancer(2)
	local f = C.forme
	X.centre = f.pos
	X.Camera.placer(f.lacet, -0.05); Faux.avancer(0.3)
	local dist = tonumber(X.mots[6] or "0.62")
	if dist > 0 then
		local cible = X.Titans.creer({ modele = if id == "cuirasse" then "assaillant" else "cuirasse", type = "normal", taille = tonumber(X.mots[7] or "50"), vie = 9e5, marche = 1, course = 1, rotation = 1, position = f.pos + CF.Angles(0, f.lacet, 0).LookVector * f.taille * dist, attaques = {}, fixe = true })
		cible.lacet = f.lacet + math.pi
	end
	Faux.avancer(0.8)
	local NOMS = { T = "Q", sortir = "Five", clic = "MouseButton1", garde = "MouseButton2", A = "Q", E = "E", R = "R", saut = "Space", avant = "W", maj = "LeftShift" }
	local suite, k, prochain = string.split(touches, "+"), 1, 0
	local t0 = Faux.temps
	local n = 1
	while n <= #T do
		local t = Faux.temps - t0
		while k <= #suite and t >= prochain - 1e-6 do
			local m = suite[k]
			local attente = tonumber(m)
			if attente then prochain = t + attente else
				local tenir = string.sub(m, 1, 1) == "_" -- « _garde » : la touche reste enfoncée ; « -garde » la relâche
				local lacher = string.sub(m, 1, 1) == "-"
				local nom = NOMS[string.gsub(m, "[_-]", "")]
				e.forme.energie = 100
				if not lacher then Faux.touche(nom, true) end
				if not tenir then X.pas(1 / 60); Faux.touche(nom, false) end
			end
			k += 1
		end
		if t >= T[n] - 1e-6 then X.image(string.format("%.2f", T[n]), C.forme and camera(C.forme)); n += 1 else X.pas(1 / 60) end
	end
end
