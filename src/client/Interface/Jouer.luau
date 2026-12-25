--!strict
-- Le panneau « Jouer » : trois grandes cartes (Missions, Raids, Rejoindre), puis la page choisie et le salon du groupe.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SocialService = game:GetService("SocialService")
local TeleportService = game:GetService("TeleportService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Noms = require(Vertige.Config.Noms)
local Missions = require(Vertige.Config.Missions)
local Raids = require(Vertige.Config.Raids)
local Butin = require(Vertige.Config.Boutique)
local Recompenses = require(Vertige.Config.Recompenses)
local General = require(Vertige.Config.General)
local Reseau = require(Vertige.Commun.Reseau)
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local Images = require(script.Parent.Parent.Images)
local Salon = require(script.Parent.Salon)
local Titan = require(script.Parent.Titan)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Jouer = {}
local BLEU, SERUM = Color3.fromRGB(120, 196, 236), Color3.fromHex("E2574C")

local choix = { mode = "mission", mission = "rempart", raid = "assaillant", objectif = "elimination", rang = "C" }
local onglets: any = nil
local actuel = "choix" -- "choix", "missions", "raids" ou "rejoindre"
local pages: { [string]: any } = {}
local entete: any, retour: any = nil, nil
local groupe: any = nil
local change = false -- le chef est en train de changer les réglages du groupe
local rafraichirs: { () -> () } = {}
local titan3d: any = nil

-- Les réglages envoyés au serveur.
local function reglages(): any
	return if choix.mode == "raid" then { mode = "raid", id = choix.raid, rang = choix.rang } else { mode = "mission", objectif = choix.objectif, id = choix.mission, rang = choix.rang }
end
-- « Épique » devient « épique ».
local function petit(t: string): string
	return (string.gsub(string.lower(t), "É", "é"))
end
local function appliquer()
	for _, f in rafraichirs do
		f()
	end
end
local function rangOuvert(rang: string): boolean
	return choix.mode == "raid" or rang ~= "A" or (Contexte.profil ~= nil and Contexte.profil.rangA == true)
end

-- Titre de section discret, en petites capitales.
local function section(parent: Instance, texte: string, y: number): any
	return Kit.texte(parent, texte, 13, { titre = true, couleur = C.TexteDoux, pos = D2(0, y), dim = D(1, 0, 0, 18) })
end

-- Une carte de la liste de gauche : petite image, nom, et un filet d'or si elle est choisie.
local function vignette(liste: Instance, ordre: number, image: string, nom: string, texte: string, haut: number, action: () -> ()): (boolean) -> ()
	local b = Kit.bouton(liste, { nom = image, ordre = ordre, dim = D(1, -8, 0, haut), action = action, rayon = 6, grossir = 1.02 })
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

-------------------------------------------------------------- Les trois grandes cartes
local function cartes(parent: Frame): any
	local premiere: any
	for i, x in {
		{ "missions", "MISSIONS", "porte", "rempart", "Choisis une map et un rang, de C à A.", "Or, XP, cartes… et 0,1 à 0,3 % de sérum aux rangs B et A" },
		{ "raids", "RAIDS", "crane", "boss_colossal", "Un titan géant, trois phases, une seule nuque.", `Le sérum du boss, offert au bout de {Raids.Garantie} victoires sans l'avoir` },
		{ "rejoindre", "REJOINDRE", "amis", "essai", "Un ami, un code, ou un groupe ouvert.", "Jusqu'à 8 soldats dans la même escouade" },
	} :: { { any } } do
		local b = Kit.bouton(parent, { nom = "Carte_" .. x[1], style = "metal", rayon = 10, grossir = 1.025, pos = D((i - 1) / 3, 8, 0, 6), dim = D(1 / 3, -16, 1, -12), action = function()
			Jouer.onglet(x[1])
		end })
		local p = b.o:FindFirstChild("Plaque") :: Frame
		local cadre = Kit.cadre(p, D2(9, 9), D(1, -18, 1, -148), { ClipsDescendants = true })
		local im = Kit.neuf("ImageLabel", cadre, { Size = UDim2.fromScale(1, 1), AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = C.Noir, ScaleType = Enum.ScaleType.Crop })
		Kit.coins(im, 7)
		Images.mettre(im, x[4])
		b.o.MouseEnter:Connect(function()
			Kit.anime(im, { Size = UDim2.fromScale(1.08, 1.08) }, 0.4)
		end)
		b.o.MouseLeave:Connect(function()
			Kit.anime(im, { Size = UDim2.fromScale(1, 1) }, 0.4)
		end)
		local ombre = Kit.fond(p, D(0, 9, 1, -139), D(1, -18, 0, 120), Kit.NOIR, 0, { AnchorPoint = V2(0, 1) })
		Kit.fondu(ombre, 90, 1, 0.05)
		local rond = Kit.fond(p, D(0.5, 0, 1, -142), D2(64, 64), C.RougeSombre, 0, { AnchorPoint = V2(0.5, 0.5) })
		Kit.coins(rond, 32)
		Kit.bord(rond, C.Or, 2.4, 0)
		Kit.icone(rond, x[3], 38, C.OrClair, 2.4, UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
		Kit.texte(p, x[2], 32, { titre = true, x = "c", couleur = C.OrClair, pos = D(0, 8, 1, -108), dim = D(1, -16, 0, 38), contour = 0.6 })
		Kit.texte(p, x[5], 15, { x = "c", pos = D(0, 10, 1, -70), dim = D(1, -20, 0, 20), coupe = true })
		Kit.texte(p, x[6], 13, { x = "c", plis = true, y = "h", couleur = C.TexteDoux, pos = D(0, 14, 1, -48), dim = D(1, -28, 0, 36) })
		premiere = premiere or b.o
	end
	return { premier = premiere }
end

-------------------------------------------------------------- Page commune aux missions et aux raids
local function selection(parent: Frame, raid: boolean): any
	local W3 = 322
	local liste = Kit.defile(parent, D2(0, 0), D(0, 218, 1, 0))
	Kit.liste(liste, "y", 6)
	Kit.marges(liste, 3, 3)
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

	local centre = Kit.cadre(parent, D2(230, 0), D(1, -230 - W3 - 16, 1, 0), { Name = "Centre" })
	local im = Kit.neuf("ImageLabel", centre, { Size = D(1, 0, 1, -122), BackgroundColor3 = C.Noir, ScaleType = Enum.ScaleType.Crop, Name = "Grande", ClipsDescendants = true })
	Kit.coins(im, 8)
	Kit.bord(im, C.Bord, 1.4, 0.1)
	if raid then
		-- Le vrai titan en 3D, devant sa ville assombrie.
		im.ImageColor3 = Color3.fromRGB(112, 104, 104)
		titan3d = Titan.creer(im, D2(0, 0), UDim2.fromScale(1, 1))
	end
	local ombre = Kit.fond(im, D(0, 0, 1, 0), D(1, 0, 0, 130), Kit.NOIR, 0, { AnchorPoint = V2(0, 1) })
	Kit.coins(ombre, 8)
	Kit.fondu(ombre, 90, 1, 0.08)
	local titre = Kit.texte(im, "", 34, { titre = true, couleur = C.OrClair, pos = D(0, 18, 1, -66), dim = D(1, -36, 0, 42), contour = 0.6 })
	local sous = Kit.texte(im, "", 16, { pos = D(0, 18, 1, -28), dim = D(1, -36, 0, 20), contour = 0.6, coupe = true })
	local dessous = Kit.cadre(centre, D(0, 0, 1, -112), D(1, 0, 0, 112))
	local objectifs: { [string]: Kit.Bouton } = {}
	local conseil: any
	if raid then
		section(dessous, "CONSEIL DE TERRAIN", 0)
		local f = Kit.parchemin(dessous, D2(0, 22), D(1, 0, 0, 88))
		conseil = Kit.texte(f, "", 17, { plis = true, couleur = C.Encre, pos = D2(18, 6), dim = D(1, -36, 1, -12) })
	else
		section(dessous, "OBJECTIF", 0)
		for i, id in { "elimination", "defense" } do
			local o = Noms.Objectifs[id]
			local b = Kit.bouton(dessous, { nom = id, grossir = 1.02, pos = D((i - 1) * 0.5, (i - 1) * 5, 0, 22), dim = D(0.5, -5, 0, 88), action = function()
				choix.objectif = id
				appliquer()
			end })
			Kit.icone(b.o, if id == "defense" then "porte" else "crane", 40, C.Or, 2.2, D(0, 14, 0.5, 0), V2(0, 0.5))
			Kit.texte(b.o, o.nom, 20, { titre = true, pos = D2(66, 14), dim = D(1, -74, 0, 26) })
			Kit.texte(b.o, o.texte, 14, { plis = true, y = "h", couleur = C.TexteDoux, pos = D2(66, 40), dim = D(1, -74, 0, 38) })
			objectifs[id] = b
		end
	end

	local droite = Kit.cadre(parent, D(1, 0, 0, 0), D(0, W3, 1, 0), { AnchorPoint = V2(1, 0), Name = "Droite" })
	section(droite, "DIFFICULTÉ", 0)
	-- Chaque rang montre tout de suite s'il peut donner un sérum.
	local rangs: { [string]: any } = {}
	for i, r in Missions.Ordre do
		local b = Kit.bouton(droite, { nom = "Rang" .. r, style = "metal", pos = D((i - 1) / 3, 0, 0, 20), dim = D(1 / 3, if i < 3 then -6 else 0, 0, 62), action = function()
			choix.rang = r
			appliquer()
		end })
		Kit.texte(b.o, Kit.maj(Noms.Rangs[r]), 19, { titre = true, x = "c", pos = D2(0, 7), dim = D(1, 0, 0, 24) })
		local bas = Kit.cadre(b.o, D2(0, 33), D(1, 0, 0, 22))
		Kit.liste(bas, "x", 4, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
		rangs[r] = { b = b, cadenas = Kit.icone(bas, "cadenas", 17, C.TexteDoux, 1.8), fiole = Kit.icone(bas, "serum", 18, SERUM, 1.8), texte = Kit.texte(bas, "", 14, { titre = true, auto = true, ordre = 2 }) }
	end
	local z = Kit.defile(droite, D2(0, 90), D(1, 0, 1, -90 - 58))
	local detail = Kit.texte(z, "", 14, { couleur = C.TexteDoux, dim = D(1, -8, 0, 20), coupe = true })
	local titreGains = section(z, "À CHAQUE VICTOIRE", 26)
	local gains = Kit.fond(z, D2(0, 46), D(1, -8, 0, 40), C.Noir, 0.45)
	Kit.coins(gains, 7)
	Kit.bord(gains, C.Bord, 1, 0.4)
	local textes: { [string]: any } = {}
	local colonnes: { { any } } = if raid then { { "or_", "or_", C.Or }, { "xp", "xp", C.Texte }, { "cristaux", "cristal", C.Cristal } } else { { "or_", "or_", C.Or }, { "xp", "xp", C.Texte } }
	for i, g in colonnes do
		local f = Kit.cadre(gains, D((i - 1) / #colonnes, 0, 0, 0), D(1 / #colonnes, 0, 1, 0))
		Kit.icone(f, g[2], 23, g[3], 1.8, D(0, 12, 0.5, 0), V2(0, 0.5))
		textes[g[1]] = Kit.texte(f, "", 19, { titre = true, pos = D2(43, 0), dim = D(1, -43, 1, 0) })
	end
	section(z, "CHANCES DE CARTES", 98)
	-- Une ligne par récompense possible : icône, nom, chance.
	local lignes: { any } = {}
	for i = 1, 8 do
		local f = Kit.fond(z, D2(0, 118 + (i - 1) * 29), D(1, -8, 0, 26), C.Noir, 0.6, { Visible = false, Name = "Chance" .. i })
		Kit.coins(f, 5)
		lignes[i] = { f = f, bord = Kit.bord(f, SERUM, 1.4, 1), nom = Kit.texte(f, "", 15, { pos = D2(36, 0), dim = D(1, -100, 1, 0), coupe = true }), chance = Kit.texte(f, "", 16, { titre = true, x = "d", pos = D(1, -9, 0, 0), ancre = V2(1, 0), dim = D(0, 64, 1, 0) }) }
	end
	local function ligne(i: number, icone: string, nom: string, couleur: Color3, chance: number, brille: boolean?)
		local l = lignes[i]
		l.f.Visible = true
		if l.quoi ~= icone .. tostring(couleur) then
			l.quoi = icone .. tostring(couleur)
			if l.icone then
				l.icone:Destroy()
			end
			l.icone = Kit.icone(l.f, icone, 19, couleur, 1.8, D(0, 9, 0.5, 0), V2(0, 0.5))
		end
		l.nom.Text, l.nom.TextColor3 = nom, couleur:Lerp(Color3.new(1, 1, 1), 0.3)
		l.chance.Text = if chance > 0 then Kit.pourcent(chance) else "–"
		l.chance.TextColor3 = if chance > 0 then C.Texte else C.TexteDoux
		l.f.BackgroundColor3, l.bord.Transparency = if brille then C.RougeSombre else C.Noir, if brille then 0.25 else 1
	end
	local note = Kit.texte(z, "", 13, { plis = true, y = "h", couleur = C.TexteDoux, pos = D2(0, 296), dim = D(1, -8, 0, 36) })
	-- Rang A fermé : on explique comment l'ouvrir.
	local ferme = Kit.fond(z, D2(0, 0), D(1, -8, 0, 84), C.RougeSombre, 0.2, { Visible = false, Name = "Ferme", ZIndex = 3 })
	Kit.coins(ferme, 7)
	Kit.bord(ferme, C.Or, 1.4, 0.2)
	Kit.icone(ferme, "cadenas", 30, C.OrClair, 2.2, D2(12, 12))
	Kit.texte(ferme, "RANG A VERROUILLÉ", 17, { titre = true, couleur = C.OrClair, pos = D2(52, 7), dim = D(1, -60, 0, 22) })
	Kit.texte(ferme, `Réussis {Recompenses.RangA} missions de rang B.`, 14, { pos = D2(52, 29), dim = D(1, -60, 0, 18) })
	local avance = Kit.barre(ferme, D2(12, 58), D(1, -76, 0, 12), C.Or, { rayon = 4 })
	local compte = Kit.texte(ferme, "", 15, { titre = true, x = "d", pos = D(1, -10, 0, 53), ancre = V2(1, 0), dim = D2(50, 22) })
	-- Boutons de départ, toujours en bas.
	local solo = Kit.bouton(droite, { nom = "Solo", texte = "JOUER SEUL", style = "rouge", taille = 18, marge = 4, pos = D(0, 0, 1, 0), ancre = V2(0, 1), dim = D(0.5, -5, 0, 50), action = function()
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
	local creer = Kit.bouton(droite, { nom = "Creer", texte = "CRÉER UN GROUPE", taille = 15, marge = 4, pos = D(1, 0, 1, 0), ancre = V2(1, 1), dim = D(0.5, -5, 0, 50), action = function()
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
		local ouvert = rangOuvert(choix.rang)
		for n, x in rangs do
			local chance = if raid then Raids.Boss[id].serum[n] else Recompenses.Rangs[n].serum * 100
			x.b.choisir(n == choix.rang)
			x.cadenas.Visible = not rangOuvert(n)
			x.fiole.Visible = chance > 0
			x.texte.Text = if chance > 0 then Kit.pourcent(chance) else "Sans sérum"
			x.texte.TextColor3 = if chance > 0 then C.Texte else C.TexteDoux
		end
		Images.mettre(im, if raid then Raids.Boss[id].map else id)
		for _, l in lignes do
			l.f.Visible = false
		end
		if raid then
			local b, regle = Raids.Boss[id], Raids.Rangs[choix.rang]
			titan3d.montrer(if actuel == "raids" then id else nil)
			titre.Text = Noms.Titans[id].nom
			sous.Text = `{Noms.Maps[b.map].nom} • {math.floor(b.taille / 3.6 + 0.5)} m de haut • 3 phases`
			conseil.Text = Noms.Raids[id]
			detail.Text = `Jusqu'à {General.JoueursRaid} joueurs • {if choix.rang == "C" then "boss affaibli" elseif choix.rang == "B" then "boss en pleine force" else "boss enragé"}`
			for cle, t in textes do
				t.Text = Kit.nombre(regle[cle])
			end
			ligne(1, "serum", `Sérum : {Noms.Titans[id].nom}`, SERUM, b.serum[choix.rang], true)
			for i, r in Butin.Raretes do
				ligne(i + 1, "titan", `Skin {petit(Noms.Raretes[r])}`, Butin.Couleurs[r], regle.chances[r])
			end
			local p = Contexte.profil and Contexte.profil.pitie or 0
			note.Text = `Sérum offert au bout de {Raids.Garantie} victoires sans l'avoir ({p}/{Raids.Garantie}).`
		else
			local regle, g = Missions.Rangs[choix.rang], Recompenses.Rangs[choix.rang]
			titre.Text = Noms.Maps[id].nom
			sous.Text = Noms.Maps[id].texte
			detail.Text = if choix.objectif == "defense" then `{regle.titans} titans en {#Missions.Defense.assauts} assauts • jusqu'à {General.JoueursMission} joueurs` else `{regle.titans} titans, tous là dès le début • jusqu'à {General.JoueursMission} joueurs`
			for cle, t in textes do
				t.Text = Kit.nombre(g[cle])
			end
			ligne(1, "cristal", `{g.cristaux.nombre} cristaux`, C.Cristal, g.cristaux.chance * 100)
			ligne(2, "potion", "Potion de 15 minutes", BLEU, g.potion * 100)
			ligne(3, "bobine", `Matériel {petit(Noms.Raretes[g.materiel.rarete])}`, Butin.Couleurs[g.materiel.rarete], g.materiel.chance * 100)
			local n = 3
			for _, r in Butin.Raretes do
				local chance = g.skins[r] or 0
				if chance > 0 then
					n += 1
					ligne(n, "titan", `Skin {petit(Noms.Raretes[r])}`, Butin.Couleurs[r], chance * 100)
				end
			end
			if g.serum > 0 then
				n += 1
				ligne(n, "serum", "SÉRUM DE TITAN", SERUM, g.serum * 100, true)
			end
			note.Text = "2 étoiles : +25 %. 3 étoiles : +50 % d'or et d'XP. La première victoire du jour compte double."
			note.Position = D2(0, 120 + n * 29)
		end
		-- Rang A : verrouillé tant que les missions B ne sont pas faites.
		ferme.Visible = not ouvert
		if not ouvert then
			local fait = Contexte.profil and Contexte.profil.stats.missionsB or 0
			avance.mettre(fait / Recompenses.RangA)
			compte.Text = `{fait}/{Recompenses.RangA}`
		end
		for _, x in { detail, titreGains, gains } do
			x.Visible = ouvert
		end
		solo.activer(ouvert)
		creer.activer(ouvert or (groupe ~= nil and change))
		solo.nommer(if groupe and change then "VALIDER" else "JOUER SEUL")
		creer.nommer(if groupe and change then "ANNULER" else "CRÉER UN GROUPE")
	end)
	return { premier = solo.o }
end

-------------------------------------------------------------- Rejoindre : un code, un ami, un groupe ouvert
local function rejoindre(parent: Frame): any
	local g = Kit.cadre(parent, nil, D(0, 330, 1, 0))
	section(g, "CODE D'INVITATION", 0)
	local boite = Kit.fond(g, D2(0, 22), D(0, 196, 0, 54), C.Noir, 0.1)
	Kit.coins(boite, 7)
	local bord = Kit.bord(boite, C.Bord, 1.6, 0)
	local saisie = Kit.neuf("TextBox", boite, {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, FontFace = Kit.TITRE, TextSize = 30, TextColor3 = C.OrClair, PlaceholderText = "CODE", PlaceholderColor3 = Color3.fromRGB(108, 100, 92), Text = "", ClearTextOnFocus = false,
	})
	saisie.Focused:Connect(function()
		bord.Color = C.Or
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
	local b = Kit.bouton(g, { nom = "Rejoindre", texte = "REJOINDRE", style = "rouge", taille = 18, marge = 4, pos = D2(206, 22), dim = D(1, -206, 0, 54), action = envoyer })
	Kit.texte(g, "Le code est affiché en grand dans le salon du chef.", 14, { couleur = C.TexteDoux, pos = D2(0, 80), dim = D(1, 0, 0, 20), coupe = true })
	-- Les amis qui jouent en ce moment.
	section(g, "TES AMIS EN JEU", 112)
	local za = Kit.defile(g, D2(0, 134), D(1, 0, 1, -134 - 60))
	Kit.liste(za, "y", 6)
	Kit.marges(za, 2, 2)
	local personne = Kit.texte(g, "Aucun ami dans le jeu pour l'instant.", 15, { x = "c", plis = true, couleur = C.TexteDoux, pos = D2(0, 150), dim = D(1, 0, 0, 40) })
	Kit.bouton(g, { nom = "Inviter", texte = "INVITER UN AMI", icone = "amis", taille = 17, tailleIcone = 24, pos = D(0, 0, 1, 0), ancre = V2(0, 1), dim = D(1, 0, 0, 50), action = function()
		Jouer.inviter()
	end })
	local function amis()
		task.spawn(function()
			local moi = Players.LocalPlayer :: Player
			local ok, l = pcall(function(): { any }
				return (moi :: any):GetFriendsOnlineAsync(50)
			end)
			Kit.vider(za)
			local n = 0
			for _, a in (if ok and type(l) == "table" then l else {}) :: { any } do
				if a.PlaceId == game.PlaceId and a.GameId and a.GameId ~= game.JobId and game.PlaceId ~= 0 then
					n += 1
					local c = Kit.bouton(za, { nom = "Ami", ordre = n, grossir = 1.02, dim = D(1, -8, 0, 46), action = function()
						Contexte.dire("avis", `Tu rejoins {a.DisplayName or a.UserName}…`)
						local parti = pcall(function()
							TeleportService:TeleportToPlaceInstance(game.PlaceId, a.GameId, moi)
						end)
						if not parti then
							Contexte.dire("avis", "Impossible de le rejoindre : demande-lui son code.")
						end
					end })
					local point = Kit.fond(c.o, D(0, 14, 0.5, 0), D2(10, 10), C.Bon, 0, { AnchorPoint = V2(0, 0.5) })
					Kit.coins(point, 5)
					Kit.texte(c.o, a.DisplayName or a.UserName, 17, { titre = true, pos = D2(34, 0), dim = D(1, -140, 1, 0), coupe = true })
					Kit.texte(c.o, "REJOINDRE", 14, { titre = true, x = "d", couleur = C.Or, pos = D(1, -12, 0, 0), ancre = V2(1, 0), dim = D(0, 100, 1, 0) })
				end
			end
			personne.Visible = n == 0
		end)
	end

	local d = Kit.cadre(parent, D2(352, 0), D(1, -352, 1, 0))
	section(d, "GROUPES OUVERTS", 4)
	local z = Kit.defile(d, D2(0, 36), D(1, 0, 1, -36))
	Kit.liste(z, "y", 6)
	Kit.marges(z, 2, 2)
	local vide = Kit.cadre(d, D(0.5, 0, 0.5, 0), D2(360, 90), { AnchorPoint = V2(0.5, 0.5) })
	Kit.icone(vide, "amis", 48, C.Bord, 2.4, D(0.5, 0, 0, 0), V2(0.5, 0))
	Kit.texte(vide, "Aucun groupe ouvert pour l'instant. Crée le tien depuis Missions ou Raids.", 16, { x = "c", plis = true, couleur = C.TexteDoux, pos = D2(0, 52), dim = D(1, 0, 0, 40) })
	local function demander()
		Reseau.Demande:FireServer("liste")
		amis()
	end
	Kit.bouton(d, { nom = "Actualiser", texte = "ACTUALISER", icone = "actualiser", taille = 14, tailleIcone = 17, marge = 8, pos = D(1, -6, 0, 0), ancre = V2(1, 0), dim = D2(134, 30), action = demander })
	Contexte.sur("groupe_liste", function(l: { any })
		Kit.vider(z)
		vide.Visible = #l == 0
		for i, x in l do
			local r = x.reglages
			local raid = r.mode == "raid"
			local c = Kit.bouton(z, { nom = "Groupe", ordre = i, grossir = 1.015, dim = D(1, -8, 0, 64), action = function()
				Reseau.Demande:FireServer("rejoindre", x.code)
			end })
			local im = Kit.neuf("ImageLabel", c.o, { Position = D2(6, 6), Size = D2(92, 52), BackgroundColor3 = C.Noir, ScaleType = Enum.ScaleType.Crop })
			Kit.coins(im, 4)
			Images.mettre(im, (if raid then "boss_" else "") .. r.id)
			Kit.texte(c.o, if raid then Noms.Titans[r.id].nom else Noms.Maps[r.id].nom, 18, { titre = true, pos = D2(112, 9), dim = D(1, -232, 0, 24), coupe = true })
			Kit.texte(c.o, `{if raid then "Raid" else Noms.Objectifs[r.objectif].nom} • {Noms.Rangs[r.rang]} • groupe de {x.nom}`, 14, { couleur = C.TexteDoux, pos = D2(112, 34), dim = D(1, -232, 0, 20), coupe = true })
			Kit.icone(c.o, "amis", 26, C.TexteDoux, nil, D(1, -92, 0.5, 0), V2(0, 0.5))
			Kit.texte(c.o, `{x.n}/{x.max}`, 20, { titre = true, pos = D(1, -58, 0, 0), dim = D(0, 50, 1, 0) })
		end
	end)
	return { premier = b.o, ouvrir = demander }
end
-- La fenêtre d'invitation de Roblox.
function Jouer.inviter()
	local ok = pcall(function()
		SocialService:PromptGameInvite(Players.LocalPlayer :: Player)
	end)
	if not ok then
		Contexte.dire("avis", "Les invitations marchent une fois le jeu publié.")
	end
end

-------------------------------------------------------------- Navigation
local function montrer()
	local salon = groupe ~= nil and not change
	local voulue = if salon then "salon" else actuel
	for n, p in pages do
		local oui = n == voulue
		if oui and not p.zone.Visible then
			Kit.entrer(p.zone, 0, 14)
		end
		p.zone.Visible = oui
	end
	entete.Visible = voulue ~= "choix"
	retour.o.Visible = not salon and not change
	onglets.o.Visible = not salon
	onglets.boutons.rejoindre.o.Visible = not change
	if voulue ~= "choix" and not salon then
		onglets.choisir(actuel)
	end
	if not salon and (actuel == "missions" or actuel == "raids") then
		choix.mode = if actuel == "raids" then "raid" else "mission"
		appliquer()
	end
	if titan3d and (salon or actuel ~= "raids") then
		titan3d.montrer(nil)
	end
	if not salon and actuel == "rejoindre" then
		pages.rejoindre.vue.ouvrir()
	end
	Contexte.dire("jouer_titre", if salon then "TON ESCOUADE" elseif actuel == "choix" then "JOUER" else "")
end
local function viser()
	local p = pages[if groupe ~= nil and not change then "salon" else actuel]
	Kit.viser(p and p.vue.premier)
end
function Jouer.onglet(nom: string)
	actuel = nom
	montrer()
	viser()
end
function Jouer.rafraichir()
	if pages.salon then
		montrer()
	end
end
-- Retour en arrière : de la page vers les trois cartes. Faux s'il n'y a rien à remonter.
function Jouer.reculer(): boolean
	if groupe and change then
		change = false
		montrer()
		return true
	elseif groupe or actuel == "choix" then
		return false
	end
	Jouer.onglet("choix")
	return true
end

function Jouer.construire(parent: Frame): any
	-- La barre du haut prend la place du titre de la fenêtre.
	entete = Kit.cadre(parent, D2(0, -46), D(1, -56, 0, 42), { Name = "Entete" })
	retour = Kit.bouton(entete, { nom = "Retour", icone = "retour", tailleIcone = 20, marge = 2, dim = D2(42, 38), action = function()
		Jouer.onglet("choix")
	end })
	onglets = Kit.onglets(entete, D2(52, 0), D(1, -52, 0, 42), { { "missions", "MISSIONS", "porte" }, { "raids", "RAIDS", "crane" }, { "rejoindre", "REJOINDRE", "amis" } }, Jouer.onglet)
	for n, f in { choix = cartes, missions = function(z: Frame)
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
			viser()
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
	Contexte.sur("profil", function()
		if actuel ~= "choix" then
			appliquer()
		end
	end)
	local fil: RBXScriptConnection? = nil
	montrer()
	return {
		ouvrir = function()
			montrer()
			if not fil then
				fil = RunService.RenderStepped:Connect(function(dt: number)
					if titan3d and actuel == "raids" then
						titan3d.avancer(math.min(dt, 0.1))
					end
				end)
			end
		end,
		fermer = function()
			if fil then
				fil:Disconnect()
				fil = nil
			end
			titan3d.montrer(nil)
			if not groupe then
				actuel = "choix" -- la prochaine fois, on repart des trois cartes
			end
		end,
		premier = function(): GuiObject?
			return pages[if groupe ~= nil and not change then "salon" else actuel].vue.premier
		end,
	}
end

return Jouer
