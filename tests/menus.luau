--!nocheck
-- Essais des menus : chaque écran s'ouvre, chaque bouton fait ce qu'il dit. Écrit aussi les écrans en JSON pour les dessiner.
local fs, serde = require("@lune/fs"), require("@lune/serde")
return function(o)
	local Faux, M, ok = o.Faux, o.M, o.ok
	local Contexte = M("Contexte")
	local pg = o.joueur:FindFirstChild("PlayerGui")
	local function dessiner(nom, pages)
		if not o.dessins then return end
		local liste = {}
		for _, g in pg:GetChildren() do if g.Enabled and (not pages or table.find(pages, g.Name)) then table.insert(liste, Faux.arbre(g)) end end
		table.sort(liste, function(a, b) return (a.p.DisplayOrder or 0) < (b.p.DisplayOrder or 0) end)
		fs.writeFile(o.dessins .. "/" .. nom .. ".json", serde.encode("json", liste))
	end
	local function trouver(nom, dans) local r = (dans or pg):FindFirstChild(nom, true); if not r then error("introuvable : " .. nom) end return r end
	local function cliquer(nom, dans) Faux.cliquer(trouver(nom, dans), "joueur1"); Faux.avancer(0.7) end
	local function taille(l, h) Faux.ecran("joueur1", l, h); Faux.avancer(0.5) end
	Faux.avancer(2)
	if o.dessins then
		-- La silhouette du profil, pour la dessiner en 3D.
		local v = trouver("Silhouette")
		local l = {}
		for _, d in v:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 0.97 then
				local cf, t = d.CFrame, d.Size
				local roblox = require("@lune/roblox")
				local forme = if d.ClassName == "WedgePart" then "coin" else "bloc"
				if d.ClassName == "Part" and d.Shape == roblox.Enum.PartType.Cylinder then forme = "cyl"; cf = cf * roblox.CFrame.Angles(0, 0, math.rad(-90)); t = roblox.Vector3.new(t.Y, t.X, t.Z) elseif d.ClassName == "Part" and d.Shape == roblox.Enum.PartType.Ball then forme = "boule" end
				table.insert(l, { f = forme, t = { t.X, t.Y, t.Z }, c = { cf:GetComponents() }, k = { d.Color.R, d.Color.G, d.Color.B }, m = d.Material.Name, a = d.Transparency })
			end
		end
		ok("silhouette du profil", #l > 40, #l)
		fs.writeFile(o.dessins .. "/profil.json", serde.encode("json", { pieces = l, camera = { v.CurrentCamera.CFrame:GetComponents() } }))
	end
	for _, t in { { 1280, 720 }, { 844, 390 }, { 1920, 1080 } } do
		taille(t[1], t[2])
		local s = "_" .. t[1]
		dessiner("accueil" .. s)
		for _, n in { "jouer", "inventaire", "parametres", "messages", "boutique" } do
			o.cote(function() M("Interface/Accueil").ouvrir(n) end); Faux.avancer(0.7)
			dessiner(n .. s)
			if n == "jouer" then
				cliquer("Onglet_raids"); dessiner("raids" .. s)
				cliquer("Onglet_rejoindre"); dessiner("rejoindre" .. s)
				cliquer("Onglet_missions")
			elseif n == "inventaire" then
				cliquer("Onglet_equipement"); dessiner("equipement" .. s)
				cliquer("Onglet_serums")
			end
		end
		o.cote(function() M("Interface/Accueil").ouvrir(nil) end); Faux.avancer(0.5)
	end
	taille(1280, 720)
end
