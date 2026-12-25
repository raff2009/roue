--!nocheck
-- Essais des menus : chaque écran s'ouvre, chaque bouton fait ce qu'il dit. Écrit aussi les écrans en JSON pour les dessiner.
local fs, serde = require("@lune/fs"), require("@lune/serde")
return function(o)
	local Faux, M, ok = o.Faux, o.M, o.ok
	local Contexte, Accueil = M("Contexte"), M("Interface/Accueil")
	local pg = o.joueur:FindFirstChild("PlayerGui")
	local function dessiner(nom, pages)
		if not o.dessins then return end
		local liste = {}
		for _, g in pg:GetChildren() do if g.Enabled and (not pages or table.find(pages, g.Name)) then table.insert(liste, Faux.arbre(g)) end end
		table.sort(liste, function(a, b) return (a.p.DisplayOrder or 0) < (b.p.DisplayOrder or 0) end)
		fs.writeFile(o.dessins .. "/" .. nom .. ".json", serde.encode("json", liste))
	end
	local function chercher(nom, dans) return (dans or pg):FindFirstChild(nom, true) end
	local function trouver(nom, dans) local r = chercher(nom, dans); if not r then error("introuvable : " .. nom) end return r end
	local function cliquer(nom, dans) Faux.cliquer(trouver(nom, dans), "joueur1"); Faux.avancer(0.7) end
	local function visible(g) while g and g ~= pg do if (g:IsA("GuiObject") and not g.Visible) or (g:IsA("ScreenGui") and not g.Enabled) then return false end g = g.Parent end return true end
	local function texte(t, dans) for _, d in (dans or pg):GetDescendants() do if d:IsA("TextLabel") and string.find(d.Text, t, 1, true) and visible(d) then return d end end return nil end
	local function taille(l, h) Faux.ecran("joueur1", l, h); Faux.avancer(0.5) end
	local function ouvrir(nom) o.cote(function() Accueil.ouvrir(nom) end); Faux.avancer(0.7) end

	-- L'arrivée : le logo, puis les boutons. Un clic la passe.
	ok("intro au premier lancement", Accueil.intro and visible(trouver("Intro")) and not visible(trouver("jouer")))
	Faux.avancer(0.8)
	dessiner("intro_1280")
	Faux.cliquer(trouver("Passer"), "joueur1"); Faux.avancer(1.2)
	ok("un clic passe l'intro", not Accueil.intro and chercher("Intro") == nil and visible(trouver("jouer")))

	local grand = o.dessins and { { 1280, 720 }, { 844, 390 }, { 1920, 1080 }, { 1208, 804 } } or { { 1280, 720 }, { 844, 390 } }
	if o.ecran then for i = #grand, 1, -1 do if grand[i][1] ~= o.ecran then table.remove(grand, i) end end end
	for k, t in grand do
		taille(t[1], t[2])
		local s = "_" .. t[1]
		dessiner("accueil" .. s)
		cliquer("jouer")
		dessiner("choix" .. s)
		ok("JOUER montre trois grandes cartes " .. t[1], visible(trouver("Carte_missions")) and visible(trouver("Carte_raids")) and visible(trouver("Carte_rejoindre")))
		cliquer("Carte_missions"); dessiner("missions" .. s)
		local zm, zr = trouver("missions", trouver("Fenetre")), trouver("raids", trouver("Fenetre"))
		cliquer("RangB", zm); dessiner("missionsB" .. s)
		ok("le sérum du rang B est annoncé " .. t[1], texte("0,1 %") ~= nil and texte("SÉRUM DE TITAN") ~= nil)
		cliquer("RangA", zm); dessiner("missionsA" .. s)
		if t[1] == 1280 then
			ok("rang A : 0,3 % de sérum", texte("0,3 %") ~= nil)
			o.cote(function() Contexte.profil.rangA = false; Contexte.profil.stats.missionsB = 4; Contexte.dire("profil") end); Faux.avancer(0.3)
			ok("rang A verrouillé et expliqué", visible(trouver("Ferme", zm)) and texte("Réussis 10 missions de rang B") ~= nil and texte("4/10") ~= nil)
			dessiner("ferme" .. s)
			o.cote(function() Contexte.profil.rangA = true; Contexte.dire("profil") end); Faux.avancer(0.3)
		end
		cliquer("RangC", zm)
		ok("rang C sans sérum " .. t[1], texte("SÉRUM DE TITAN") == nil)
		cliquer("Onglet_raids"); cliquer("RangB", zr); Faux.avancer(2); dessiner("raids" .. s)
		ok("titan de raid en 3D " .. t[1], #trouver("Titan"):FindFirstChildWhichIsA("WorldModel"):GetChildren() > 0)
		cliquer("Onglet_rejoindre"); Faux.avancer(0.5); dessiner("rejoindre" .. s)
		cliquer("Retour")
		ok("retour aux trois cartes " .. t[1], visible(trouver("Carte_raids")))
		for _, n in { "inventaire", "boutique", "passe", "quetes", "parametres", "messages" } do
			if n == "parametres" or n == "messages" then ouvrir(n) else cliquer(n, trouver("Colonne")) end
			Faux.avancer(1)
			local zone = trouver(n, trouver("Fenetre"))
			ok("page " .. n .. " " .. t[1], visible(zone) and #zone:GetDescendants() > 10)
			dessiner(n .. s)
			for _, b in zone:GetDescendants() do
				if string.find(b.Name, "^Onglet_") then Faux.cliquer(b, "joueur1"); Faux.avancer(1.2); dessiner(n .. "_" .. string.sub(b.Name, 8) .. s) end
			end
		end
		cliquer("Fermer", trouver("Fenetre"))
		ok("la croix ferme la page " .. t[1], not visible(trouver("Fenetre")) and visible(trouver("jouer")))
	end
	taille(1280, 720)

	-- Le « + » des cristaux ouvre la boutique au bon endroit.
	cliquer("PlusCristaux"); Faux.avancer(0.6)
	ok("+ ouvre les packs de monnaie", visible(trouver("boutique", trouver("Fenetre"))) and texte("Petit sac d'or") ~= nil or texte("or", trouver("boutique", trouver("Fenetre"))) ~= nil)
	ouvrir(nil)

	-- Pastilles rouges.
	local function pastille(n) return visible(trouver("Pastille", trouver(n, trouver("Colonne")))) end
	o.cote(function() Contexte.profil.nouveaux = { lame_cendre = true }; Contexte.dire("profil") end); Faux.avancer(0.2)
	ok("pastille quand un objet est nouveau", pastille("inventaire"))
	o.cote(function() Contexte.profil.nouveaux = {}; Contexte.dire("profil") end); Faux.avancer(0.2)
	ok("pastille retirée", not pastille("inventaire"))

	-- Un groupe : le salon s'ouvre, le chef change la map, puis on quitte.
	cliquer("jouer"); cliquer("Carte_missions"); cliquer("Creer", trouver("missions", trouver("Fenetre"))); Faux.avancer(1)
	ok("créer un groupe ouvre le salon", visible(trouver("salon", trouver("Fenetre"))))
	dessiner("salon_1280")
	ouvrir(nil)
	ok("rappel de l'escouade à l'accueil", visible(trouver("Escouade")))
	dessiner("accueil_escouade_1280")
	o.demande("quitterGroupe"); Faux.avancer(1)
	ok("plus de rappel après le départ", not visible(trouver("Escouade")))
end
