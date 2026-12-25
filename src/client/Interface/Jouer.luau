--!strict
-- Le panneau « Jouer » : missions, raids, groupes ouverts, puis le salon du groupe.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Noms = require(Vertige.Config.Noms)
local Missions = require(Vertige.Config.Missions)
local Raids = require(Vertige.Config.Raids)
local Butin = require(Vertige.Config.Boutique)
local General = require(Vertige.Config.General)
local Reseau = require(Vertige.Commun.Reseau)
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local Images = require(script.Parent.Parent.Images)
local Salon = require(script.Parent.Salon)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Jouer = {}

local choix = { mode = "mission", mission = "rempart", raid = "assaillant", objectif = "elimination", rang = "C" }
local onglets: { [string]: Kit.Bouton } = {}
local actuel = "missions"
local pages: { [string]: any } = {}
local groupe: any = nil
local change = false -- le chef est en train de changer les réglages du groupe
local rafraichirs: { () -> () } = {}

-- Les réglages envoyés au serveur.
local function reglages(): any
	return if choix.mode == "raid" then { mode = "raid", id = choix.raid, rang = choix.rang } else { mode = "mission", objectif = choix.objectif, id = choix.mission, rang = choix.rang }
end
local function appliquer()
	for _, f in rafraichirs do
		f()
	end
end

-- Titre de section discret, en petites capitales.
local function section(parent: Instance, texte: string, y: number)
	Kit.texte(parent, texte, 13, { titre = true, couleur = C.TexteDoux, pos = D2(0, y), dim = D(1, 0, 0, 18) })
end

-- Une carte de la liste de gauche : petite image, nom, et un filet rouge si elle est choisie.
local function vignette(liste: Instance, ordre: number, image: string, nom: string, texte: string, haut: number, action: () -> ()): (boolean) -> ()
	local b = Kit.bouton(liste, { nom = image, ordre = ordre, dim = D(1, -8, 0, haut), action = action, rayon = 6 })
	local im = Kit.neuf("ImageLabel", b.o, { Position = D2(4, 4), Size = D2((haut - 8) * 1.45, haut - 8), BackgroundColor3 = C.Noir, ScaleType = Enum.ScaleType.Crop })
	Kit.coins(im, 4)
	Images.mettre(im, image)
	local x = (haut - 8) * 1.45 + 14
	Kit.texte(b.o, nom, 15, { titre = true, plis = true, y = "c", pos = D2(x, 0), dim = D(1, -x - 4, 1, if texte ~= "" then -16 else 0) }).Name = "Nom"
	if texte ~= "" then
		Kit.texte(b.o, texte, 12, { couleur = C.TexteDoux, pos = D(0, x, 1, -21), dim = D(1, -x - 4, 0, 16), coupe = true })
	end
	return b.choisir
end

-- Page commune aux missions et aux raids.
local function selection(parent: Frame, raid: boolean): any
	local W3 = 296
	local liste = Kit.defile(parent, D2(0, 0), D(0, 214, 1, 0))
	Kit.liste(liste, "y", 6)
	Kit.marges(liste, 2, 2)
	local choisirs: { [string]: (boolean) -> () } = {}
	local ordre: { string } = if raid then Raids.Ordre else Noms.OrdreMaps
	for i, id in ordre do
		local nom = if raid then Noms.Titans[id].nom else Noms.Maps[id].nom
		choisirs[id] = vignette(liste, i, (if raid then "boss_" else "") .. id, nom, if raid then Noms.Maps[Raids.Boss[id].map].nom else "", if raid then 72 else 58, function()
			if raid then
				choix.raid = id
			else
				choix.mission = id
			end
			appliquer()
		end)
	end
	if not raid then
		vignette(liste, 9, "essai", Noms.Maps.essai.nom, "", 58, function()
			if Contexte.titansPrets() then
				Reseau.Demande:FireServer("essai")
			end
		end)
	end

	local centre = Kit.cadre(parent, D2(226, 0), D(1, -226 - W3 - 16, 1, 0), { Name = "Centre" })
	local im = Kit.neuf("ImageLabel", centre, { Size = D(1, 0, 1, -122), BackgroundColor3 = C.Noir, ScaleType = Enum.ScaleType.Crop, Name = "Grande" })
	Kit.coins(im, 8)
	Kit.bord(im, C.Bord, 1.2, 0.3)
	local ombre = Kit.fond(im, D(0, 0, 1, 0), D(1, 0, 0, 130), Kit.NOIR, 0, { AnchorPoint = V2(0, 1) })
	Kit.coins(ombre, 8)
	Kit.fondu(ombre, 90, 1, 0.12)
	local titre = Kit.texte(im, "", 34, { titre = true, pos = D(0, 18, 1, -66), dim = D(1, -36, 0, 42), contour = 0.6 })
	local sous = Kit.texte(im, "", 16, { pos = D(0, 18, 1, -28), dim = D(1, -36, 0, 20), couleur = Color3.fromRGB(206, 206, 210), contour = 0.6, coupe = true })
	local dessous = Kit.cadre(centre, D(0, 0, 1, -112), D(1, 0, 0, 112))
	local objectifs: { [string]: Kit.Bouton } = {}
	local conseil: any
	if raid then
		section(dessous, "CONSEIL DE TERRAIN", 0)
		local f = Kit.fond(dessous, D2(0, 22), D(1, 0, 0, 88), C.FondClair, 0.25)
		Kit.coins(f, 7)
		Kit.fond(f, D2(0, 10), D(0, 3, 1, -20), C.Rouge, 0)
		conseil = Kit.texte(f, "", 16, { plis = true, pos = D2(18, 6), dim = D(1, -34, 1, -12) })
	else
		section(dessous, "OBJECTIF", 0)
		for i, id in { "elimination", "defense" } do
			local o = Noms.Objectifs[id]
			local b = Kit.bouton(dessous, { nom = id, pos = D((i - 1) * 0.5, (i - 1) * 5, 0, 22), dim = D(0.5, -5, 0, 88), action = function()
				choix.objectif = id
				appliquer()
			end })
			Kit.icone(b.o, if id == "defense" then "porte" else "crane", 40, C.Texte, 2.2, D(0, 14, 0.5, 0), V2(0, 0.5))
			Kit.texte(b.o, o.nom, 20, { titre = true, pos = D2(66, 14), dim = D(1, -74, 0, 26) })
			Kit.texte(b.o, o.texte, 14, { plis = true, y = "h", couleur = C.TexteDoux, pos = D2(66, 40), dim = D(1, -74, 0, 38) })
			objectifs[id] = b
		end
	end

	local droite = Kit.cadre(parent, D(1, 0, 0, 0), D(0, W3, 1, 0), { AnchorPoint = V2(1, 0), Name = "Droite" })
	section(droite, "DIFFICULTÉ", 0)
	local rangs: { [string]: Kit.Bouton } = {}
	for i, r in Missions.Ordre do
		rangs[r] = Kit.bouton(droite, { nom = "Rang" .. r, texte = Noms.Rangs[r], taille = 18, marge = 4, pos = D((i - 1) / 3, 0, 0, 20), dim = D(1 / 3, if i < 3 then -6 else 0, 0, 38), action = function()
			choix.rang = r
			appliquer()
		end })
	end
	local detail = Kit.texte(droite, "", 14, { couleur = C.TexteDoux, pos = D2(0, 61), dim = D(1, 0, 0, 20), coupe = true })
	section(droite, "RÉCOMPENSES", 88)
	local gains = Kit.fond(droite, D2(0, 108), D(1, 0, 0, 38), C.FondClair, 0.25)
	Kit.coins(gains, 7)
	local textes: { [string]: any } = {}
	for i, g in { { "or_", C.Or }, { "xp", C.Texte }, { "cristaux", C.Cristal } } :: { { any } } do
		local cle: string = g[1]
		local f = Kit.cadre(gains, D((i - 1) / 3, 0, 0, 0), D(1 / 3, 0, 1, 0))
		Kit.icone(f, if cle == "cristaux" then "cristal" else cle, 22, g[2], 1.7, D(0, 12, 0.5, 0), V2(0, 0.5))
		textes[cle] = Kit.texte(f, "", 18, { titre = true, pos = D2(41, 0), dim = D(1, -41, 1, 0) })
	end
	section(droite, "CHANCES D'OBJET", 154)
	local chances: { [string]: any } = {}
	for i, r in Butin.Raretes do
		local y = 175 + (i - 1) * 19
		Kit.texte(droite, Noms.Raretes[r], 14, { couleur = Butin.Couleurs[r], pos = D2(0, y), dim = D2(92, 18) })
		local b = Kit.barre(droite, D2(94, y + 5), D(1, -94 - 54, 0, 9), Butin.Couleurs[r])
		chances[r] = { barre = b, texte = Kit.texte(droite, "", 14, { x = "d", titre = true, pos = D(1, 0, 0, y), ancre = V2(1, 0), dim = D2(48, 18) }) }
	end
	local serum: any, promesse: any
	if raid then
		local f = Kit.fond(droite, D2(0, 274), D(1, 0, 0, 42), C.RougeSombre, 0.45)
		Kit.coins(f, 7)
		Kit.bord(f, C.Rouge, 1, 0.5)
		Kit.icone(f, "serum", 28, C.RougeClair, 1.8, D(0, 9, 0.5, 0), V2(0, 0.5))
		serum = Kit.texte(f, "", 15, { titre = true, pos = D2(46, 3), dim = D(1, -52, 0, 20), coupe = true })
		promesse = Kit.texte(f, "", 13, { couleur = Color3.fromRGB(196, 176, 176), pos = D2(46, 21), dim = D(1, -52, 0, 17), coupe = true })
	end
	-- Boutons de départ, toujours en bas.
	local solo = Kit.bouton(droite, { nom = "Solo", texte = "JOUER SEUL", style = "rouge", taille = 18, marge = 4, pos = D(0, 0, 1, 0), ancre = V2(0, 1), dim = D(0.5, -5, 0, 48), action = function()
		if groupe and change then
			change = false
			Reseau.Demande:FireServer("regler", reglages())
			Jouer.rafraichir()
			return
		end
		if not Contexte.titansPrets() then
			return
		end
		Reseau.Demande:FireServer("creer", reglages(), false)
		Reseau.Demande:FireServer("lancer")
	end })
	local creer = Kit.bouton(droite, { nom = "Creer", texte = "CRÉER UN GROUPE", taille = 16, marge = 4, pos = D(1, 0, 1, 0), ancre = V2(1, 1), dim = D(0.5, -5, 0, 48), action = function()
		if groupe and change then
			change = false
			Jouer.rafraichir()
			return
		end
		Reseau.Demande:FireServer("creer", reglages(), true)
	end })

	table.insert(rafraichirs, function()
		if (choix.mode == "raid") ~= raid then
			return
		end
		local id = if raid then choix.raid else choix.mission
		for n, f in choisirs do
			f(n == id)
		end
		for n, b in objectifs do
			b.choisir(n == choix.objectif)
		end
		for n, b in rangs do
			b.choisir(n == choix.rang)
		end
		Images.mettre(im, (if raid then "boss_" else "") .. id)
		local regle = if raid then Raids.Rangs[choix.rang] else Missions.Rangs[choix.rang]
		if raid then
			local b = Raids.Boss[id]
			titre.Text = Noms.Titans[id].nom
			sous.Text = `{Noms.Maps[b.map].nom} • {math.floor(b.taille / 3.6 + 0.5)} m de haut • 3 phases`
			conseil.Text = Noms.Raids[id]
			detail.Text = `Jusqu'à {General.JoueursRaid} joueurs • {if choix.rang == "C" then "boss affaibli" elseif choix.rang == "B" then "boss en pleine force" else "boss enragé"}`
			serum.Text = `Sérum du {Noms.Titans[id].nom} : {Kit.pourcent(b.serum[choix.rang])}`
			local p = Contexte.profil and Contexte.profil.pitie or 0
			promesse.Text = `Offert au bout de {Raids.Garantie} victoires sans sérum ({p}/{Raids.Garantie})`
		else
			titre.Text = Noms.Maps[id].nom
			sous.Text = Noms.Maps[id].texte
			detail.Text = if choix.objectif == "defense" then `{regle.titans} titans en {#Missions.Defense.assauts} assauts • jusqu'à {General.JoueursMission} joueurs` else `{regle.titans} titans, tous là dès le début • jusqu'à {General.JoueursMission} joueurs`
		end
		for cle, t in textes do
			t.Text = Kit.nombre(regle[cle])
		end
		for r, x in chances do
			x.barre.mettre(regle.chances[r] / 100)
			x.texte.Text = Kit.pourcent(regle.chances[r])
			x.texte.TextColor3 = if regle.chances[r] > 0 then C.Texte else C.TexteDoux
		end
		solo.nommer(if groupe and change then "VALIDER" else "JOUER SEUL")
		creer.nommer(if groupe and change then "ANNULER" else "CRÉER UN GROUPE")
	end)
	return { premier = solo.o }
end

-- Groupes ouverts et code d'invitation.
local function rejoindre(parent: Frame): any
	local g = Kit.cadre(parent, nil, D(0, 300, 1, 0))
	section(g, "CODE D'INVITATION", 0)
	local boite = Kit.fond(g, D2(0, 22), D(1, 0, 0, 58), C.Noir, 0.1)
	Kit.coins(boite, 7)
	local bord = Kit.bord(boite, C.Bord, 1.4, 0.2)
	local saisie = Kit.neuf("TextBox", boite, {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, FontFace = Kit.TITRE, TextSize = 30, TextColor3 = C.Texte, PlaceholderText = "CODE", PlaceholderColor3 = Color3.fromRGB(92, 95, 102), Text = "", ClearTextOnFocus = false,
	})
	saisie.Focused:Connect(function()
		bord.Color = C.Rouge
	end)
	saisie:GetPropertyChangedSignal("Text"):Connect(function()
		local t = string.sub(string.gsub(string.upper(saisie.Text), "[^%w]", "") :: any, 1, 5)
		if saisie.Text ~= t then
			saisie.Text = t
		end
	end)
	local function envoyer()
		if #saisie.Text >= 4 then
			Reseau.Demande:FireServer("rejoindre", saisie.Text)
		else
			Contexte.dire("avis", "Un code fait 5 caractères.")
		end
	end
	saisie.FocusLost:Connect(function(entree: boolean)
		bord.Color = C.Bord
		if entree then
			envoyer()
		end
	end)
	local b = Kit.bouton(g, { nom = "Rejoindre", texte = "REJOINDRE", style = "rouge", taille = 20, pos = D2(0, 92), dim = D(1, 0, 0, 50), action = envoyer })
	Kit.texte(g, "Demande son code au chef du groupe : il est affiché en grand dans son salon. Un ami sur un autre serveur ? Le code marche aussi.", 15, { plis = true, y = "h", couleur = C.TexteDoux, pos = D2(0, 156), dim = D(1, 0, 0, 84) })

	local d = Kit.cadre(parent, D2(322, 0), D(1, -322, 1, 0))
	section(d, "GROUPES OUVERTS", 4)
	local z = Kit.defile(d, D2(0, 36), D(1, 0, 1, -36))
	Kit.liste(z, "y", 6)
	Kit.marges(z, 2, 2)
	local vide = Kit.cadre(d, D(0.5, 0, 0.5, 0), D2(360, 90), { AnchorPoint = V2(0.5, 0.5) })
	Kit.icone(vide, "amis", 48, C.Bord, 2.4, D(0.5, 0, 0, 0), V2(0.5, 0))
	Kit.texte(vide, "Aucun groupe ouvert pour l'instant. Crée le tien depuis Missions ou Raids.", 16, { x = "c", plis = true, couleur = C.TexteDoux, pos = D2(0, 52), dim = D(1, 0, 0, 40) })
	local function demander()
		Reseau.Demande:FireServer("liste")
	end
	Kit.bouton(d, { nom = "Actualiser", texte = "ACTUALISER", icone = "actualiser", taille = 14, tailleIcone = 17, marge = 8, pos = D(1, 0, 0, 0), ancre = V2(1, 0), dim = D2(130, 30), action = demander })
	Contexte.sur("groupe_liste", function(l: { any })
		Kit.vider(z)
		vide.Visible = #l == 0
		for i, x in l do
			local r = x.reglages
			local raid = r.mode == "raid"
			local c = Kit.bouton(z, { nom = "Groupe", ordre = i, dim = D(1, -8, 0, 62), action = function()
				Reseau.Demande:FireServer("rejoindre", x.code)
			end })
			local im = Kit.neuf("ImageLabel", c.o, { Position = D2(5, 5), Size = D2(92, 52), BackgroundColor3 = C.Noir, ScaleType = Enum.ScaleType.Crop })
			Kit.coins(im, 4)
			Images.mettre(im, (if raid then "boss_" else "") .. r.id)
			Kit.texte(c.o, if raid then Noms.Titans[r.id].nom else Noms.Maps[r.id].nom, 18, { titre = true, pos = D2(110, 8), dim = D(1, -230, 0, 24), coupe = true })
			Kit.texte(c.o, `{if raid then "Raid" else Noms.Objectifs[r.objectif].nom} • {Noms.Rangs[r.rang]} • groupe de {x.nom}`, 14, { couleur = C.TexteDoux, pos = D2(110, 33), dim = D(1, -230, 0, 20), coupe = true })
			Kit.icone(c.o, "amis", 26, C.TexteDoux, nil, D(1, -92, 0.5, 0), V2(0, 0.5))
			Kit.texte(c.o, `{x.n}/{x.max}`, 20, { titre = true, pos = D(1, -58, 0, 0), dim = D(0, 50, 1, 0) })
		end
	end)
	return { premier = b.o, ouvrir = demander }
end

local function montrer()
	local salon = groupe ~= nil and not change
	for n, p in pages do
		p.zone.Visible = if salon then n == "salon" else n == actuel
	end
	for n, b in onglets do
		b.o.Visible = not salon and not (change and n == "rejoindre")
		b.choisir(n == actuel)
	end
	if not salon and actuel ~= "rejoindre" then
		choix.mode = if actuel == "raids" then "raid" else "mission"
		appliquer()
	end
	if not salon and actuel == "rejoindre" then
		pages.rejoindre.vue.ouvrir()
	end
end
function Jouer.onglet(nom: string)
	actuel = nom
	montrer()
end
function Jouer.rafraichir()
	if pages.salon then
		montrer()
	end
end

function Jouer.construire(parent: Frame): any
	-- Les onglets prennent la place du titre de la fenêtre.
	local t = Kit.cadre(parent, D2(0, -46), D(1, -60, 0, 40), { Name = "Onglets" })
	Kit.liste(t, "x", 8)
	for i, o in { { "missions", "MISSIONS", "porte" }, { "raids", "RAIDS", "crane" }, { "rejoindre", "REJOINDRE", "amis" } } do
		onglets[o[1]] = Kit.bouton(t, { nom = "Onglet_" .. o[1], texte = o[2], icone = o[3], taille = 18, tailleIcone = 22, marge = 14, ordre = i, dim = D2(if i == 3 then 150 else 138, 38), action = function()
			Jouer.onglet(o[1])
		end })
	end
	for n, f in { missions = function(z: Frame)
		return selection(z, false)
	end, raids = function(z: Frame)
		return selection(z, true)
	end, rejoindre = rejoindre, salon = function(z: Frame)
		return Salon.construire(z, function()
			-- Le chef veut changer de map ou de rang.
			change = true
			local r = groupe.reglages
			choix.mode, choix.rang = r.mode, r.rang
			if r.mode == "raid" then
				choix.raid = r.id
			else
				choix.mission, choix.objectif = r.id, r.objectif
			end
			actuel = if r.mode == "raid" then "raids" else "missions"
			montrer()
		end)
	end } :: { [string]: (Frame) -> any } do
		local zone = Kit.cadre(parent, D2(0, 6), D(1, 0, 1, -6), { Name = n, Visible = false })
		pages[n] = { zone = zone, vue = f(zone) }
	end
	Contexte.sur("groupe_groupe", function(g: any)
		groupe = g
		pages.salon.vue.montrer(g)
		if g.chef ~= Contexte.joueur.UserId then
			change = false
		end
		montrer()
	end)
	Contexte.sur("groupe_aucun", function()
		groupe, change = nil, false
		montrer()
	end)
	Contexte.sur("profil", appliquer)
	montrer()
	return {
		ouvrir = montrer,
		premier = function(): GuiObject?
			local salon = groupe ~= nil and not change
			return if salon then pages.salon.vue.premier else pages[actuel].vue.premier
		end,
	}
end

return Jouer
