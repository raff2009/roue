--!nocheck
-- Essais de l'affichage en jeu, du menu pause, du chargement et des résultats, en cliquant sur les vrais boutons.
local fs, serde = require("@lune/fs"), require("@lune/serde")
return function(o)
	local Faux, M, ok, presser = o.Faux, o.M, o.ok, o.presser
	local Contexte, Vol = M("Contexte"), M("Vol")
	local Etat, Titans, Partie, Joueurs, Recompenses = o.Monde.module("Etat"), o.Monde.module("Titans"), o.Monde.module("Partie"), o.Monde.module("Joueurs"), o.Monde.module("Recompenses")
	local pg = o.joueur:FindFirstChild("PlayerGui")
	local L, H = 1280, 720
	local function taille(l, h, t) L, H = l, h; Faux.ecran("joueur1", l, h); Faux.avancer(t or 0.3) end
	local function dessiner(nom)
		if not o.dessins or o.dessins == "-" then return end
		local liste = {}
		for _, g in pg:GetChildren() do if g.Enabled then table.insert(liste, Faux.arbre(g)) end end
		table.sort(liste, function(a, b) return (a.p.DisplayOrder or 0) < (b.p.DisplayOrder or 0) end)
		fs.writeFile(`{o.dessins}/{nom}{if o.tactile then "t" else ""}_{L}.json`, serde.encode("json", liste))
	end
	local function trouver(nom, page) local r = (if page then pg[page] else pg):FindFirstChild(nom, true); if not r then error("introuvable : " .. nom) end return r end
	local function cliquer(nom, page) Faux.cliquer(trouver(nom, page), "joueur1"); Faux.avancer(0.4) end
	local function voit(nom, page) local x = trouver(nom, page); while x and x ~= pg do if x:IsA("ScreenGui") then if not x.Enabled then return false end elseif x:IsA("GuiObject") and not x.Visible then return false end x = x.Parent end return true end
	local function partout(nom, d) for _, t in { { 844, 390 }, { 1920, 1080 }, { 1280, 720 } } do taille(t[1], t[2], d); dessiner(nom) end end
	Faux.avancer(1)
	local e
	-- Deux moitiés, pour les lancer en même temps : « mission » puis « raid » (les deux si rien n'est dit).
	if o.moitie ~= "raid" then
	-- Lancer une mission en cliquant
	cliquer("jouer", "Accueil")
	ok("fenêtre Jouer ouverte", voit("Carte_missions", "Accueil"))
	o.cote(function() M("Interface/Jouer").onglet("raids") end); Faux.avancer(0.2)
	o.cote(function() M("Interface/Jouer").onglet("missions") end); Faux.avancer(0.2)
	o.demande("creer", { mode = "mission", objectif = "elimination", id = "quartiers", rang = "C" }, true); Faux.avancer(0.5)
	o.demande("lancer")
	for _ = 1, 100 do Faux.image(1 / 30) if Contexte.ecran == "chargement" then break end end
	Faux.avancer(0.05)
	ok("écran de chargement", pg.Chargement.Enabled)
	partout("chargement", 0.03)
	for _ = 1, 900 do Faux.image(1 / 30) if Contexte.ecran == "jeu" then break end end
	Faux.avancer(0.8); dessiner("depart"); M("Scenes").passer(); Faux.avancer(1.2)
	ok("affichage en jeu", pg.Hud.Enabled and not pg.Accueil.Enabled and not pg.Chargement.Enabled)
	e = Etat.joueurs[o.joueur]; e.protege = 1e12
	partout("hud")
	-- Le compteur claque et les messages d'enchaînement s'affichent.
	do
		local alertes = pg.Alertes
		local function crie(t) for _, x in alertes:GetDescendants() do if x:IsA("TextLabel") and x.Text == t and x.TextTransparency < 0.4 then return true end end return false end
		local vivant; for _, x in Titans.liste do vivant = x end
		Titans.tuer(vivant, o.joueur); Faux.avancer(0.05)
		local n; for _, x in pg.Hud:GetDescendants() do if x:IsA("TextLabel") and string.find(x.Text, "^1/") then n = x end end
		ok("le compteur claque", n ~= nil and n:FindFirstChildOfClass("UIScale").Scale > 1.05, n and n.Text)
		o.cote(function() Contexte.dire("nuque", 900, 1, "croix") end); Faux.avancer(0.1)
		ok("coup parfait", crie("COUP PARFAIT") and not crie("DOUBLE ÉLIMINATION"))
		Faux.avancer(0.5)
		o.cote(function() Contexte.dire("nuque", 900, 0.3, "fauche") end); Faux.avancer(0.3)
		ok("double élimination", crie("DOUBLE ÉLIMINATION")); dessiner("serie")
		Faux.avancer(9)
		o.cote(function() Contexte.dire("nuque", 900, 0.3, "fauche") end); Faux.avancer(0.2)
		ok("trop tard pour une série", not crie("DOUBLE ÉLIMINATION") and not crie("TRIPLE ÉLIMINATION"))
		Faux.avancer(2)
	end
	o.cote(function() Contexte.profil.actives = { or_ = 1500 }; Contexte.dire("profil") end); Faux.avancer(0.7)
	ok("potion active affichée en jeu", voit("Potions", "Hud") and voit("or_", "Hud")); dessiner("potion")
	-- Situation tendue : peu de gaz, lame usée, sérum prêt, touché, câble tendu.
	o.demande("serum", "assaillant"); Faux.avancer(0.3)
	e.jauge = 1; e.lame, e.paires = 18, 1; Joueurs.envoyerArmes(e)
	Vol.moteur.gaz = 14; Vol.cables.G.etat = "accroche"; e.humanoide.Health = 30
	o.cote(function() Contexte.dire("degats", 40, o.V3.new(1, 0, 0)); Contexte.dire("bonus"); Contexte.dire("avis", "GAZ FAIBLE : trouve une caisse") end)
	Faux.image(1 / 60); Vol.cables.G.etat = "accroche"; Faux.image(1 / 60); Vol.cables.G.etat = "accroche"; Faux.image(1 / 60)
	ok("sérum prêt affiché", voit("Atout_titan", "Hud") and trouver("Atout_titan", "Hud"):FindFirstChild("Eclair", true) ~= nil)
	Vol.cables.G.etat = "accroche"
	dessiner("tendu"); Vol.cables.G.etat = "range"
	Faux.avancer(1.5)
	-- Les barres : un carré casse, la lame casse, plus de gaz, puis tout se recharge.
	do
		local lames = trouver("Lames", "Hud")
		local function carres() local n = 0; for _, c in lames:GetDescendants() do if c.Name == "Plein" and c.Visible and c.Parent.Visible then n += 1 end end return n end
		local function morceaux() local n = 0; for _, c in lames:GetDescendants() do if c.Name == "Morceau" and c.Visible then n += 1 end end return n end
		local function test(quoi) o.cote(function() Faux.jeu:GetService("ReplicatedStorage").Messages.Reglage:FireServer("Test", quoi, 0) end) end
		ok("deux carrés pour 18 % de lame", carres() == 2, carres())
		e.humanoide.Health = 100
		test("plein"); Faux.avancer(1.6)
		ok("tout rechargé : 10 carrés, gaz plein", carres() == 10 and trouver("Gaz", "Hud"):FindFirstChild("Valeur", true).Text == "100 %", carres())
		partout("plein")
		test("carre"); for _ = 1, 40 do Faux.image(1 / 60) if carres() == 9 then break end end Faux.avancer(0.1); dessiner("carre")
		ok("un carré casse, en morceaux", carres() == 9 and morceaux() >= 3, carres() .. " / " .. morceaux())
		test("lame"); for _ = 1, 90 do Faux.image(1 / 60) if carres() == 0 then break end end Faux.avancer(0.08); dessiner("casse")
		ok("la lame casse : plus un seul carré, et le message", carres() == 0 and lames:FindFirstChild("Mot", true).Visible and morceaux() >= 8, carres() .. " / " .. morceaux())
		ok("la vraie lame est cassée aussi", o.joueur.Character:GetAttribute("Lame") == 3)
		for _ = 1, 3 do test("gaz"); Faux.avancer(0.4) end
		Faux.avancer(0.8); dessiner("faible")
		ok("gaz faible écrit en rouge", trouver("Gaz", "Hud"):FindFirstChild("Valeur", true).Text == "25 %")
		test("gaz"); Faux.avancer(1); dessiner("vide")
		ok("plus de gaz", trouver("Gaz", "Hud"):FindFirstChild("Mot", true).Visible)
		test("atout"); Faux.avancer(0.3); dessiner("recharge")
		ok("la transformation se recharge", trouver("Atout_titan", "Hud"):FindFirstChild("Voile", true).Visible)
		test("plein"); Faux.avancer(1.2)
	end
	-- Menu en jeu
	if o.tactile then cliquer("Menu", "Hud") else presser("Tab") end Faux.avancer(0.4)
	ok("menu en jeu ouvert", pg.MenuJeu.Enabled and Contexte.bloque)
	partout("pause")
	cliquer("Reglages", "MenuJeu"); partout("pausereglages")
	cliquer("Quitter", "MenuJeu"); dessiner("quitter")
	cliquer("Rester", "MenuJeu"); cliquer("Reprendre", "MenuJeu")
	ok("menu en jeu fermé", not pg.MenuJeu.Enabled and not Contexte.bloque)
	-- Prise
	Contexte.pris = { id = -1, cote = "D", clics = 14, reste = 6, fin = os.clock() + 1e9, temps = 1e9 }
	Contexte.pris.fin = Faux.temps + 3; Contexte.pris.temps = 5
	Faux.image(1 / 60); dessiner("pris"); Contexte.pris = nil; Vol.reprendre(o.V3.new(0, 0, 0))
	-- Mort
	e.protege = 0; Joueurs.mourir(e); Faux.avancer(1.4)
	ok("écran de chute", voit("Mort", "Tombe")); dessiner("mort")
	Faux.avancer(6); ok("écran de chute refermé", not voit("Mort", "Tombe") and Contexte.enJeu())
	-- Résultats, avec un butin choisi pour voir toutes les raretés
	local vrai = Recompenses.donner
	Recompenses.donner = function(...)
		local g = vrai(...)
		g.or_, g.xp, g.cristaux = 420, 260, 6
		g.avant, g.apres = { niveau = 1, xp = 40, demande = 120, pass = 0 }, { niveau = 2, xp = 95, demande = 150, pass = 200 }
		g.etoiles = { nombre = 2, temps = true, titans = true, chutes = false }
		g.bonus = { etoiles = 1.25, jour = 2 }
		g.lots = { { genre = "serum", id = "assaillant", rarete = "epique" }, { genre = "objet", id = o.objet("commun"), rarete = "commun" }, { genre = "objet", id = o.objet("rare"), rarete = "rare", doublon = 60 }, { genre = "objet", id = o.objet("mythique"), rarete = "mythique" } }
		return g
	end
	Partie.terminer(true, "Tous les titans sont abattus"); Faux.avancer(1)
	dessiner("victoire")
	Faux.avancer(6.5); ok("résultats affichés", pg.Resultats.Enabled)
	Faux.avancer(1.6); dessiner("resultats_debut")
	-- L'objet mythique a sa scène, avant le sérum.
	local My = M("Interface/Mythique")
	for _ = 1, 200 do Faux.image(1 / 30) if My.enCours then break end end
	ok("l'objet mythique a sa scène", My.enCours == true)
	Faux.avancer(1.28); dessiner("mythique_eclair"); Faux.avancer(2.6); dessiner("mythique")
	ok("l'objet est montré en 3D, avec son nom", pg:FindFirstChild("Mythique") ~= nil and pg.Mythique:FindFirstChild("Texte", true).Visible and #pg.Mythique:FindFirstChildWhichIsA("WorldModel", true):GetChildren() > 0)
	Faux.cliquer(pg.Mythique:FindFirstChild("Zone", true), "joueur1"); Faux.avancer(0.4)
	ok("un clic continue", not My.enCours and pg:FindFirstChild("Mythique") == nil)
	for _ = 1, 200 do Faux.image(1 / 30) if M("Interface/Serum").enCours then break end end
	ok("le sérum gagné a sa scène", M("Interface/Serum").enCours == true)
	Faux.avancer(6); dessiner("serum_scene")
	-- Un clic accélère, puis « Continuer » ramène aux cartes.
	for _ = 1, 12 do
		if not M("Interface/Serum").enCours then break end
		local g = pg:FindFirstChild("Serum")
		for _, d in g:GetDescendants() do if d:IsA("TextButton") then Faux.cliquer(d, "joueur1") end end
		Faux.avancer(1.2)
	end
	ok("la scène du sérum se termine", not M("Interface/Serum").enCours)
	Faux.avancer(6); partout("resultats")
	Recompenses.donner = vrai
	cliquer("Accueil", "Resultats"); Faux.avancer(1)
	ok("retour à l'accueil", pg.Accueil.Enabled and not pg.Resultats.Enabled and not pg.Hud.Enabled)
	end
	if o.moitie == "mission" then return end
	-- Raid puis transformation
	o.demande("creer", { mode = "raid", id = "assaillant", rang = "C" }, true); Faux.avancer(0.5)
	o.demande("lancer"); Faux.avancer(9)
	ok("raid affiché", Contexte.boss ~= nil and voit("Boss", "Hud"))
	e = Etat.joueurs[o.joueur]; e.protege = 1e12
	partout("raid")
	o.demande("serum", "feminin"); Faux.avancer(0.3); e.jauge = 1; Joueurs.envoyerArmes(e); Faux.avancer(0.3)
	presser("F", 0.1)
	for _ = 1, 400 do Faux.image(1 / 30) if Contexte.forme then break end end
	Faux.avancer(1.5)
	ok("affichage en titan", voit("Titan", "Hud") and not voit("Soldat", "Hud") and (o.tactile or (voit("Capacite2", "Hud") and voit("Capacite5", "Hud"))) and not trouver("Gaz", "Hud").Visible)
	presser("Q"); Faux.avancer(0.12)
	partout("titan")
	Faux.avancer(1)
	-- Panneau de réglage
	presser("P"); Faux.avancer(0.5)
	ok("panneau de réglage", pg.Reglages.Enabled); dessiner("reglages")
	local C = require("./monde").client
	for _, n in { "Cables", "Camera", "Combat", "TransformationConfig", "Formes", "Gestes" } do cliquer(n, "Reglages") end
	dessiner("gestes"); local _ = C
	o.cote(function() Faux.jeu:GetService("ReplicatedStorage").Messages.Reglage:FireServer("Formes", "GardeVitesse", 0.6) end); Faux.avancer(0.3)
	ok("réglage des titans reçu par le serveur", Faux.requerir(Faux.jeu:GetService("ReplicatedStorage").Vertige.Config.Formes, "serveur").GardeVitesse == 0.6)
end
