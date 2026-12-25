--!nocheck
-- vignettes : toutes les petites vues 3D des menus (objets, sérums, packs, aperçus, titans de raid), une image chacune.
return function(X)
	local Faux, W = X.Faux, X.W
	local pg = X.a:FindFirstChild("PlayerGui")
	local Corps = X.M("Corps")
	local crees, vrai = {}, Corps.nouveau
	Corps.nouveau = function(...) local c = vrai(...); table.insert(crees, c); return c end
	local vide = Faux.env.Instance.new("Model"); vide.Name = "Map"; vide.Parent = W
	Faux.avancer(6)
	local function cote(f) local c = Faux.cote; Faux.cote = "joueur1"; f(); Faux.cote = c end
	local faites = {}
	local tailles = {}
	local relever_
	local function relever() Faux.avancer(2.5); cote(relever_) end
	function relever_()
		for _, d in pg:GetDescendants() do
			if d.ClassName ~= "ViewportFrame" then continue end
			local nom = d:GetAttribute("Vue")
			local m = d:FindFirstChildWhichIsA("WorldModel")
			local cam = d.CurrentCamera
			if not nom or faites[nom] or not m or not cam or #m:GetChildren() == 0 then continue end
			local t = d.AbsoluteSize
			if t.X < 4 then continue end
			faites[nom] = true
			local vraie = W.CurrentCamera
			local caches = {}
			for _, e in W:GetChildren() do if e ~= vraie and e.Name ~= "Map" and e.ClassName ~= "Terrain" and e.ClassName ~= "Camera" then table.insert(caches, e) end end
			for _, e in caches do e.Parent = nil end
			local p = m.Parent
			table.clear(X.Rendu.liste)
			for _, c in crees do if c.v and c.v.modele:IsDescendantOf(m) then table.insert(X.Rendu.liste, { corps = c }) end end
			m.Parent = W
			local avant = X.Camera.dernier
			X.Camera.dernier = cam.CFrame
			W.CurrentCamera = vraie
			local f = vraie.FieldOfView
			vraie.FieldOfView = cam.FieldOfView
			X.sol = X.sol or { n = 2, pas = 1, h = { -9e3, -9e3, -9e3, -9e3 }, k = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }, x = 0, z = 0 }
			X.image(nom .. "|" .. math.floor(t.X) .. "x" .. math.floor(t.Y))
			X.Camera.dernier, vraie.FieldOfView = avant, f
			m.Parent = p
			for _, e in caches do e.Parent = W end
			table.clear(X.Rendu.liste)
		end
	end
	Faux.ecran("joueur1", 1280, 720)
	local Ac = X.M("Interface/Accueil")
	for _, nom in { "inventaire", "boutique", "passe", "quetes", "jouer" } do
		cote(function() Ac.ouvrir(nom) end)
		relever()
		local cadre = pg:FindFirstChild("Fenetre", true)
		local onglets = {}
		for _, b in cadre:FindFirstChild(nom):GetDescendants() do if string.find(b.Name, "^Onglet_") then table.insert(onglets, b) end end
		if nom == "jouer" then
			Faux.cliquer(pg:FindFirstChild("Carte_raids", true), "joueur1"); relever()
			for _, id in { "boss_cuirasse", "boss_feminin", "boss_colossal" } do Faux.cliquer(pg:FindFirstChild(id, true), "joueur1"); relever() end
		else
			for _, b in onglets do Faux.cliquer(b, "joueur1"); relever() end
		end
	end
	local n = 0
	for _ in faites do n += 1 end
	print(n .. " vues")
end
