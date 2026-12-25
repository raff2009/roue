--!nocheck
-- vie:<temps avant la première image>:<vue>[|<vue>…][:<options>] — vue : ox,oy,oz>vx,vy,vz[>fov][@attente]
-- hauteurs au-dessus du sol si on met « ~ » devant. Options : titan (un grand titan approche), pas (il marche), vite (sans attendre).
return function(X)
	local Faux, CF, V3 = X.Faux, X.CF, X.V3
	local _, attente, vues, options = table.unpack(X.mots)
	options = options or ""
	local IDS = { Rempart = "rempart", Foret = "foret", Quartiers = "quartiers", VilleHaute = "villehaute", Chateau = "chateau" }
	local id = IDS[X.carte]
	if id then
		X.demande("creer", { mode = "mission", objectif = "elimination", id = id, rang = "C" }, true); Faux.avancer(0.3)
		X.demande("lancer"); Faux.avancer(6)
	else X.demande("essai"); Faux.avancer(6) end
	X.Titans.vider(); if X.Partie.active then X.Partie.active.prochain = 1e12; X.Partie.active.verif = 1e12 end
	local e = X.Etat.joueurs[X.a]; e.protege = 1e12
	X.grille, X.pasSol, X.solParImage = 150, 5, true
	local Cam = X.Camera
	local D, R = X.M("Details"), X.M("Reserve")
	local t0 = os.clock()
	if string.find(options, "places") then
		Faux.avancer(0.5)
		for quoi, l in X.M("Vie").places do local o = {}; for i, q in l do if i < 14 then table.insert(o, string.format("%d,%d,%d", q.p.X, q.p.Y, q.p.Z)) end end; print(quoi, #l, table.concat(o, " ")) end
		return
	end
	for i, v in string.split(vues, "|") do
		local w = string.split(v, "@")
		local parts = string.split(w[1], ">")
		local function pt(s)
			local rel = string.sub(s, 1, 1) == "~"; if rel then s = string.sub(s, 2) end
			local x, y, z = table.unpack(string.split(s, ",")); x, y, z = tonumber(x), tonumber(y), tonumber(z)
			return V3.new(x, y + (if rel then X.Rendu.sol(V3.new(x, 500, z)) else 0), z)
		end
		local oeil, vers
		local quoi, num, dist, haut, ang = string.match(parts[1], "^(%a+)#(%d+)/([%d%.]+)/([%-%d%.]+)/([%-%d%.]+)$")
		if quoi then
			-- Autour d'une place de la map : distance, hauteur, angle.
			local pl = X.M("Vie").places[quoi]; local q = pl[(tonumber(num) - 1) % #pl + 1]
			vers = q.p + V3.new(0, tonumber(parts[2] or "3"), 0)
			oeil = q.p + (CF.Angles(0, q.a + math.rad(tonumber(ang)), 0) * CF.new(0, tonumber(haut), -tonumber(dist))).Position
			-- Pas de mur entre la caméra et la place : on choisit l'angle le plus dégagé autour de celui demandé.
			local mieux = -1
			for i = 0, 11 do
				local o2 = q.p + (CF.Angles(0, q.a + math.rad(tonumber(ang) + i * 30 * (if i % 2 == 0 then 1 else -1)), 0) * CF.new(0, tonumber(haut), -tonumber(dist))).Position
				local r = Faux.rayon(vers, o2 - vers, nil)
				local d = if r then (r.Position - vers).Magnitude - 2 else (o2 - vers).Magnitude
				if d > mieux + 0.5 then mieux = d; oeil = vers + (o2 - vers).Unit * d end
			end
		else oeil, vers = pt(parts[1]), pt(parts[2]) end
		local cf = CF.lookAt(oeil, vers)
		X.Contexte.racine.CFrame = CF.new(oeil - cf.LookVector * 45)
		X.Contexte.racine.Anchored = true
		Cam.libre = function() return cf, tonumber(parts[3]) or 70 end
		if string.find(options, "titan") and i == 1 then
			-- Un titan de 60 studs, immobile, juste derrière la place, qui piétine.
			local CE = X.Monde.config("Ennemis")
			local q = vers + (vers - oeil) * V3.new(1, 0, 1) * 1.6
			X.titan = X.Monde.module("Placement").un("normal", CE.Rangs.C or CE.Essai, V3.new(q.X, X.Rendu.sol(q), q.Z), X.Partie.active.apparences, "grand")
		end
		local att = tonumber(w[2]) or tonumber(attente)
		for _ = 1, att * 30 do X.pas(1 / 30) end
		if string.find(options, "pas") then
			for k = 1, 3 do X.Contexte.dire("pas", vers + (vers - oeil) * V3.new(1, 0, 1) * 1.2 + V3.new(k * 6 - 12, 0, 0), 60); for _ = 1, 12 do X.pas(1 / 30) end end
		end
		print(i, "habitants", #X.M("Habitants").liste, "animaux", #X.M("Animaux").liste, "herbe", X.M("Vegetation").nombre(), "attente", D.occupe(), string.format("%.0f s", os.clock() - t0))
		if string.find(options, "debug") then
			local x
			D.autour(oeil, 60, function(y) if y.d == "hetre" then x = y end end)
			print(x and x.niveau, x and #x.pieces); local vus = {}; for _, d in Faux.workspace:GetDescendants() do if d:IsA('BasePart') and d.Name == 'Loin' and (d.Position - oeil).Magnitude < 60 then local q = d; local ch = ''; while q do ch = q.Name .. '/' .. ch; q = q.Parent end; ch = ch .. d.LocalTransparencyModifier; vus[ch] = (vus[ch] or 0) + 1 end end; for k, v in vus do print(k, v) end
			if x then for _, c in x.m:GetChildren() do print(" ", c.ClassName, c.Name, c.Transparency, c.LocalTransparencyModifier) end end
		end
		X.centre = oeil + cf.LookVector * 330 * V3.new(1, 0, 1)
		X.image("vue " .. i)
	end
end
