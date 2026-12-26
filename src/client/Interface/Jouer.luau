--!strict
-- Le bouton JOUER : trois grandes cartes (Missions, Raids, Rejoindre), puis la page choisie, et le salon de l'escouade.
-- Missions et raids montrent TOUTES les récompenses avec leur chance : elles viennent de Commun/Chances, la liste utilisée par le serveur.
local RunService = game:GetService("RunService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Ennemis = require(Vertige.Config.Ennemis) :: any
local Missions = require(Vertige.Config.Missions)
local Noms = require(Vertige.Config.Noms)
local Raids = require(Vertige.Config.Raids)
local Recompenses = require(Vertige.Config.Recompenses)
local Chances = require(Vertige.Commun.Chances)
local Reseau = require(Vertige.Commun.Reseau)
local Kit = require(script.Parent.Kit)
local Confirmer = require(script.Parent.Confirmer)
local Lots = require(script.Parent.Lots)
local Rejoindre = require(script.Parent.Rejoindre)
local Salon = require(script.Parent.Salon)
local Titan = require(script.Parent.Titan)
local Contexte = require(script.Parent.Parent.Contexte)
local Images = require(script.Parent.Parent.Images)
local C, T = Kit.C, Kit.T
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Jouer = {}

local choix = { mode = "mission", mission = "rempart", raid = "assaillant", objectif = "elimination", rang = "C" }
local actuel = "choix" -- "choix", "missions", "raids" ou "rejoindre"
local pages: { [string]: any } = {}
local groupe: any = nil
local change = false -- le chef est en train de changer les réglages de l'escouade
local titan3d: any = nil

local DIFFICULTES = { C = "FACILE", B = "MOYEN", A = "DIFFICILE" } :: { [string]: string }
-- Les types de titans d'une mission : un seul, plusieurs.
local TYPES = { normal = { "normal", "normaux" }, rapide = { "rapide", "rapides" }, quatre = { "à 4 pattes", "à 4 pattes" }, deviant = { "déviant", "déviants" } } :: { [string]: { string } }

-- Les réglages envoyés au serveur : seulement ce qu'on veut jouer. Il vérifie tout.
local function reglages(): any
	return if choix.mode == "raid" then { mode = "raid", id = choix.raid, rang = choix.rang } else { mode = "mission", objectif = choix.objectif, id = choix.mission, rang = choix.rang }
end
local function rangOuvert(rang: string, raid: boolean): boolean
	return raid or rang ~= "A" or (Contexte.profil ~= nil and Contexte.profil.rangA == true)
end
-- Le niveau qui manque pour jouer sur cette map, ou nil si elle est ouverte.
local function niveauDemande(id: string): number?
	local n = Missions.Deblocage[id]
	local p = Contexte.profil
	return if n and p and not p.mapsLibres and p.niveau < n then n else nil
end

-------------------------------------------------------------- Les trois grandes cartes
local function cartes(parent: Frame): any
	local premiere: any
	for i, x in {
		{ "missions", "MISSIONS", "missions", "quartiers", "Chasse les titans et gagne des récompenses" },
		{ "raids", "RAIDS", "raids", "boss_colossal", "Affronte un titan géant pour son sérum" },
		{ "rejoindre", "REJOINDRE", "rejoindre", "foret", "Joue avec tes amis" },
	} do
		local t = T.Onglets[x[1]]
		local b = Kit.bouton(parent, { nom = "Carte_" .. x[1], couleurs = { t.cadre, t.cadre:Lerp(Kit.BLANC, 0.2), t.creux }, rayon = 24, contour = 5, relief = 12, grossir = 1.03, pos = D((i - 1) / 3, if i > 1 then 8 else 4, 0, 14), dim = D(1 / 3, -12, 1, -22), action = function()
			Jouer.onglet(x[1])
		end })
		local p = b.plaque
		local im = Kit.image(p, x[4], D2(10, 10), D(1, -20, 1, -112), { Name = "Image" })
		Kit.coins(im, 16)
		Kit.bord(im, C.Contour, 4, 0)
		Kit.motif(p, 0.86, nil, 24)
		local ic = Kit.icone(b.corps, x[3], 120, nil, nil, D(0.5, 0, 0, -22), V2(0.5, 0))
		ic.ZIndex = 5
		Kit.flotter(ic, 6, i * 0.2)
		Kit.texte(p, x[2], 42, { x = "c", pos = D(0, 6, 1, -98), dim = D(1, -12, 0, 50), z = 3 }).Name = "Titre"
		Kit.texte(p, x[5], 18, { x = "c", plis = true, pos = D(0, 14, 1, -52), dim = D(1, -28, 0, 44), z = 3 }).Name = "Texte"
		premiere = premiere or b.o
	end
	return {
		premier = premiere,
		ouvrir = function()
			Kit.cascade(parent)
		end,
	}
end

-------------------------------------------------------------- Page commune aux missions et aux raids
local function selection(parent: Frame, raid: boolean): any
	local vues: { [string]: any } = {}
	local peindre: () -> ()

	-- 1. Les cartes des maps (ou des titans), à gauche. Sur un téléphone : en haut.
	local liste = Kit.defile(parent, D2(0, 0), D(0, 236, 1, 0))
	liste.Name = "Liste"
	local ligne = Kit.liste(liste, "y", 12)
	Kit.marges(liste, 6, 6)
	local maps: { [string]: any } = {}
	local ordre: { string } = if raid then Raids.Ordre else Noms.OrdreMaps
	local function vignette(id: string, i: number, action: () -> ())
		local b = Kit.bouton(liste, { nom = "Map_" .. id, style = "sombre", rayon = 16, contour = 4, relief = 5, grossir = 1.03, ordre = i, dim = D2(212, 100), action = action })
		local p = b.plaque
		local im = Kit.image(p, (if raid then "boss_" else "") .. id, nil, nil, { Name = "Image" })
		Kit.coins(im, 16)
		local ombre = Kit.fond(p, UDim2.fromScale(0, 0.4), UDim2.fromScale(1, 0.6), C.Contour, 0, { Name = "Ombre" })
		Kit.coins(ombre, 16)
		Kit.fondu(ombre, 90, 1, 0.1)
		local nom = Kit.texte(p, if raid then Noms.Titans[id].nom else Noms.Maps[id].nom, 19, { pos = D(0, 10, 1, -28), dim = D(1, -16, 0, 24), coupe = true, z = 3 })
		-- Le meilleur rang déjà réussi, dans un médaillon.
		local rang = Kit.fond(b.corps, D(1, 6, 0, -5), D2(38, 38), C.Vert, 0, { Name = "Meilleur", AnchorPoint = V2(1, 0), ZIndex = 5, Visible = false })
		Kit.coins(rang, 19)
		Kit.bord(rang, C.Contour, 3, 0)
		local lettre = Kit.texte(rang, "", 23, { x = "c", dim = UDim2.fromScale(1, 1) })
		-- Bloquée : sombre, un cadenas et la condition.
		local voile = Kit.fond(p, nil, UDim2.fromScale(1, 1), C.Contour, 0.3, { Name = "Bloque", Visible = false, ZIndex = 4 })
		Kit.coins(voile, 16)
		Kit.icone(voile, "cadenas", 46, nil, nil, D(0.5, 0, 0, 4), V2(0.5, 0))
		local condition = Kit.texte(voile, "", 18, { x = "c", couleur = C.OrClair, pos = D(0, 0, 1, -30), dim = D(1, 0, 0, 24) })
		maps[id] = { b = b, nom = nom, rang = rang, lettre = lettre, voile = voile, condition = condition }
	end
	for i, id in ordre do
		vignette(id, i, function()
			if raid then
				choix.raid = id
			else
				choix.mission = id
			end
			peindre()
		end)
	end
	if not raid then
		vignette("essai", 9, function()
			if Contexte.titansPrets() then
				Reseau.Demande:FireServer("essai")
			end
		end)
		maps.essai.nom.Text = "S'ENTRAÎNER"
		Kit.etiquette(maps.essai.b.corps, "SANS DANGER", C.Vert, D(0.5, 0, 0, 2), nil, 14, -2)
	end

	-- 2. Le bandeau : grande image, nom, titans, et les trois difficultés.
	local bande = Kit.carte(parent, nil, nil, C.Creux, { rayon = 20, contour = 4, plat = true, props = { Name = "Bande" } })
	local im = Kit.image(bande, "rempart", nil, nil, { Name = "Grande" })
	Kit.coins(im, 20)
	local ombre = Kit.fond(bande, nil, UDim2.fromScale(1, 1), C.Contour, 0, { Name = "Ombre", ZIndex = 2 })
	Kit.coins(ombre, 20)
	local pente = Kit.fondu(ombre, 0, 0.15, 0.95)
	local titre = Kit.texte(bande, "", 42, { pos = D2(20, 8), dim = D(1, -40, 0, 50), z = 3 })
	titre.Name = "Titre"
	local sous = Kit.texte(bande, "", 18, { couleur = C.OrClair, plis = true, y = "h", pos = D2(22, 58), dim = D(1, -40, 0, 24), z = 3 })
	local compte = Kit.cadre(bande, D(0, 16, 1, -12), D2(430, 58), { Name = "Titans", AnchorPoint = V2(0, 1), ZIndex = 3 })
	Kit.icone(compte, if raid then "coeur" else "crane", 58)
	local nombre = Kit.texte(compte, "", 27, { pos = D2(66, 0), dim = D(1, -66, 0, 32) })
	local types = Kit.texte(compte, "", 16, { couleur = C.TexteDoux, plis = true, y = "h", pos = D2(66, 32), dim = D(1, -66, 0, 26) })
	local zoneRangs = Kit.cadre(parent, nil, nil, { Name = "Difficultes", ZIndex = 3 })
	Kit.liste(zoneRangs, "x", 12, { HorizontalAlignment = Enum.HorizontalAlignment.Right })
	local rangs: { [string]: any } = {}
	for i, r in Missions.Ordre do
		local b = Kit.bouton(zoneRangs, { nom = "Rang" .. r, style = "rang" .. r, rayon = 20, contour = 4, relief = 9, grossir = 1.06, ordre = i, dim = D2(112, 122), action = function()
			choix.rang = r
			peindre()
		end })
		Kit.motif(b.plaque, 0.86, nil, 20)
		local l = Kit.texte(b.plaque, r, 74, { x = "c", pos = D2(0, -2), dim = D(1, 0, 1, -24), couleur = if r == "A" then C.OrClair else nil, z = 3 })
		local mot = Kit.texte(b.plaque, DIFFICULTES[r], 18, { x = "c", pos = D(0, 0, 1, -32), dim = D(1, 0, 0, 24), z = 3 })
		local cadenas = Kit.icone(b.corps, "cadenas", 44, nil, nil, D(1, 10, 0, -10), V2(1, 0))
		cadenas.ZIndex = 5
		rangs[r] = { b = b, lettre = l, mot = mot, cadenas = cadenas }
	end

	-- 3. Les récompenses, en grand.
	local entete = Kit.cadre(parent, nil, nil, { Name = "Entete" })
	Kit.icone(entete, "cadeau", 44, nil, nil, D(0, 0, 0.5, 0), V2(0, 0.5))
	Kit.texte(entete, "RÉCOMPENSES", 32, { pos = D2(52, 0), dim = D(0, 260, 1, 0) })
	local aide = Kit.texte(entete, "Touche une carte pour savoir à quoi elle sert.", 16, { x = "d", couleur = C.TexteDoux, pos = D(1, -10, 0, 0), ancre = V2(1, 0), dim = D(1, -330, 1, 0), coupe = true })
	local zone = Kit.defile(parent, D2(0, 0), D2(0, 0))
	zone.Name = "Recompenses"
	local grille = Kit.neuf("UIGridLayout", zone, { CellSize = D2(156, 160), CellPadding = D2(12, 12), SortOrder = Enum.SortOrder.LayoutOrder })
	Kit.marges(zone, 6, 6)

	-- 4. À droite : l'objectif (ou le titan en 3D), puis les boutons de départ.
	local droite = Kit.cadre(parent, nil, nil, { Name = "Droite" })
	local objectifs: { [string]: any } = {}
	if raid then
		local cadre = Kit.carte(droite, nil, nil, C.Creux, { rayon = 20, contour = 4, plat = true, props = { Name = "Cadre", ClipsDescendants = true } })
		local fond = Kit.image(cadre, "boss_assaillant", nil, nil, { ImageColor3 = Color3.fromRGB(150, 150, 190) })
		Kit.coins(fond, 20)
		Kit.rayons(cadre, 420, C.RougeClair, 0.6, UDim2.fromScale(0.5, 0.45)).ZIndex = 2
		titan3d = Titan.creer(cadre, D2(0, 0), UDim2.fromScale(1, 1))
		titan3d.o.ZIndex = 3
		vues.cadre, vues.fond = cadre, fond
	else
		for i, id in { "elimination", "defense" } do
			local o = Noms.Objectifs[id]
			local b = Kit.bouton(droite, { nom = id, style = "sombre", rayon = 16, relief = 5, grossir = 1.03, action = function()
				choix.objectif = id
				peindre()
			end })
			local ic = Kit.icone(b.plaque, if id == "defense" then "porte" else "crane", 48, nil, nil, D(0, 6, 0.5, 0), V2(0, 0.5))
			ic.ZIndex = 3
			local nom = Kit.texte(b.plaque, o.nom, 21, { pos = D2(60, 4), dim = D(1, -66, 0, 28), z = 3 })
			local texte = Kit.texte(b.plaque, o.texte, 14, { plis = true, y = "h", couleur = C.TexteDoux, pos = D2(60, 30), dim = D(1, -66, 0, 34), z = 3 })
			objectifs[id] = { b = b, i = i, icone = ic, nom = nom, texte = texte }
		end
	end
	local amis = Kit.bouton(droite, { nom = "Creer", texte = "AVEC MES AMIS", icone = "amis", style = "orange", taille = 19, tailleIcone = 36, marge = 6, rayon = 16, action = function()
		if groupe and change then
			change = false
			Jouer.rafraichir()
			return
		end
		Reseau.Demande:FireServer("creer", reglages(), true)
	end })
	local lancer = Kit.bouton(droite, { nom = "Solo", texte = "LANCER", icone = "jouer", style = "vert", taille = 40, tailleIcone = 48, marge = 4, ecart = 4, rayon = 24, contour = 5, relief = 11, action = function()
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
	Kit.reflet(lancer.plaque, 3, 24)

	-- 5. Bloqué : on dit comment ouvrir.
	local ferme = Kit.carte(parent, nil, nil, T.Boutons.sombre[3], { rayon = 20, contour = 5, motif = true, props = { Name = "Ferme", Visible = false, ZIndex = 6 } })
	Kit.icone(ferme, "cadenas", 92, nil, nil, D(0.5, 0, 0, 12), V2(0.5, 0))
	local pourquoi = Kit.texte(ferme, "", 28, { x = "c", couleur = C.OrClair, pos = D2(10, 106), dim = D(1, -20, 0, 36) })
	local comment = Kit.texte(ferme, "", 20, { x = "c", plis = true, pos = D2(20, 142), dim = D(1, -40, 0, 30) })
	local avance = Kit.barre(ferme, D(0.5, 0, 0, 180), D2(300, 30), C.Or, { rayon = 14, contour = 3.4, ancre = V2(0.5, 0) })
	local fait = Kit.texte(avance.o, "", 19, { x = "c", dim = UDim2.fromScale(1, 1), z = 3 })

	-- La place de chaque morceau, selon l'écran.
	local function disposer()
		local compact = Kit.compact
		ligne.FillDirection = if compact then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
		liste.ScrollingDirection = if compact then Enum.ScrollingDirection.X else Enum.ScrollingDirection.Y
		liste.AutomaticCanvasSize = if compact then Enum.AutomaticSize.X else Enum.AutomaticSize.Y
		liste.Size = if compact then D(1, 0, 0, 86) else D(0, 236, 1, 0)
		liste.ScrollBarThickness = if compact then 4 else 8
		for _, x in maps do
			x.b.o.Size = if compact then D2(if raid then 238 else 156, 68) else D(1, -12, 0, if raid then 112 else 94)
			x.nom.TextSize = if compact then 15 else 19
		end
		local haut = if compact then 92 else 0
		local cote = if raid then (if compact then 210 else 300) else (if compact then 200 else 242)
		local gauche = if compact then 0 else 250
		if compact then
			-- Trois colonnes : la map et la difficulté, les récompenses, puis LANCER.
			bande.Position, bande.Size = D2(4, haut), D(0, 230, 1, -haut - 92)
			zoneRangs.Position, zoneRangs.Size = D(0, 4, 1, -84), D2(230, 80)
			gauche = 246
			entete.Position, entete.Size = D2(gauche, haut - 4), D(1, -gauche - cote - 12, 0, 30)
			zone.Position, zone.Size = D2(gauche - 4, haut + 26), D(1, -gauche - cote - 4, 1, -haut - 26)
			droite.Position, droite.Size = D(1, -cote, 0, haut), D(0, cote - 4, 1, -haut - 4)
		else
			local h = 150
			bande.Position, bande.Size = D2(gauche, 4), D(1, -gauche - 4 - (if raid then cote + 12 else 0), 0, h)
			zoneRangs.Position, zoneRangs.Size = D(1, -gauche - 372 - 16 - (if raid then cote + 12 else 0) + gauche, 0, 16), D2(372, 122)
			entete.Position, entete.Size = D2(gauche, h + 14), D(1, -gauche - cote - 16, 0, 40)
			zone.Position, zone.Size = D2(gauche - 6, h + 56), D(1, -gauche - cote - 8, 1, -h - 56)
			droite.Position, droite.Size = if raid then D(1, -cote, 0, 4) else D(1, -cote, 0, h + 16), D(0, cote - 4, 1, if raid then -8 else -h - 20)
		end
		for r, x in rangs do
			x.b.o.Size = if compact then D2(68, 80) else D2(if raid then 98 else 112, 122)
			x.lettre.TextSize = if compact then 42 else 74
			x.mot.TextSize = (if compact then 14 elseif raid then 17 else 20) - (if r == "A" then 2 else 0)
			x.mot.Position = D(0, 0, 1, if compact then -26 else -32)
			x.cadenas.Size = if compact then D2(30, 30) else D2(44, 44)
		end
		titre.TextSize = if compact then 23 else (if raid then 27 else 42)
		titre.Position, titre.Size = if compact then D2(12, 4) else D2(20, 8), D(1, -24, 0, if compact then 30 else 50)
		sous.TextSize = if compact then 14 else 18
		sous.Position, sous.Size = if compact then D2(12, 34) else D2(22, 56), if compact then D(1, -20, 0, 34) else D(1, -412, 0, if raid then 84 else 26)
		compte.Position, compte.Size = if compact then D(0, 8, 1, -6) else D(0, 16, 1, -10), if compact then D(1, -12, 0, 50) else D2(480, 58)
		compte.Visible = not raid or not compact
		if raid and not compact then
			compte.Visible = false
		end
		nombre.TextSize, types.TextSize = if compact then 18 else 27, if compact then 13 else 17
		nombre.Position, types.Position = if compact then D2(62, -2) else D2(66, 0), if compact then D2(62, 18) else D2(66, 32)
		pente.Rotation = if compact then 90 else 0
		pente.Transparency = NumberSequence.new(if compact then 0.45 else 0.12, if compact then 0.2 else 0.9)
		aide.Visible = not compact or not raid
		aide.TextSize = if compact then 13 else 16
		grille.CellSize = if compact then D2(126, 138) else (if raid then D2(138, 146) else D2(121, 146)) -- on aperçoit le haut de la troisième rangée : on comprend que ça défile
		grille.CellPadding = if compact then D2(10, 10) else D2(11, 11)
		-- La colonne de droite.
		local hl = if compact then 92 else 112
		lancer.o.Position, lancer.o.Size, lancer.o.AnchorPoint = D(0, 0, 1, 0), D(1, 0, 0, hl), V2(0, 1);
		(lancer.label :: TextLabel).TextSize = if compact then 34 else 42
		amis.o.Position, amis.o.Size, amis.o.AnchorPoint = D(0, 0, 1, -hl - 10), D(1, 0, 0, if compact then 48 else 58), V2(0, 1);
		(amis.label :: TextLabel).TextSize = if compact then 16 else 19
		for _, x in objectifs do
			x.b.o.Position = if compact then D2(0, (x.i - 1) * 54) else D2(0, (x.i - 1) * 80)
			x.b.o.Size = D(1, 0, 0, if compact then 48 else 72)
			x.texte.Visible = not compact
			x.nom.Position, x.nom.Size, x.nom.TextSize = if compact then D2(52, 0) else D2(60, 4), if compact then D(1, -56, 1, 0) else D(1, -66, 0, 28), if compact then 18 else 21
			x.icone.Size = if compact then D2(38, 38) else D2(50, 50)
		end
		if vues.cadre then
			vues.cadre.Position, vues.cadre.Size = D2(4, 0), D(1, -8, 1, -hl - (if compact then 48 else 58) - 24)
		end
		ferme.Position, ferme.Size = zone.Position + D2(6, 6), zone.Size - D2(12, 12)
	end

	-- Les cartes de récompenses. Elles changent avec la map, la difficulté et l'écran.
	local signature = ""
	local function remplir(id: string)
		local serums = Chances.serums()
		local s = `{id}/{choix.rang}/{#serums}/{Kit.compact}`
		if s == signature then
			return
		end
		signature = s
		Kit.vider(zone)
		local lignes: { Chances.Ligne } = table.clone(if raid then Chances.raid(id, choix.rang) else Chances.mission(choix.rang))
		local serum = if raid then nil else Chances.serumMission(choix.rang)
		if serum then
			table.insert(lignes, serum)
		end
		-- Du plus sûr au plus rare.
		local place: { [Chances.Ligne]: number } = {}
		for i, l in lignes do
			place[l] = i
		end
		table.sort(lignes, function(a, b)
			return if a.chance ~= b.chance then a.chance > b.chance else place[a] < place[b]
		end)
		for i, l in lignes do
			Lots.carte(zone, l :: any, { ordre = i, chance = l.chance, petit = Kit.compact, action = function()
				Confirmer.expliquer(l)
			end })
		end
		if not raid then
			for i, b in Recompenses.Bientot do
				if b.rangs[choix.rang] then
					local c = Kit.carte(zone, nil, nil, T.Boutons.metal[3], { rayon = 16, motif = true, props = { Name = "Bientot", LayoutOrder = 100 + i } })
					local ic = Kit.icone(c, b.icone, if Kit.compact then 62 else 84, nil, nil, D(0.5, 0, 0, if Kit.compact then 12 else 14), V2(0.5, 0))
					Kit.eteindre(ic, true)
					Kit.texte(c, b.nom, if Kit.compact then 15 else 18, { x = "c", couleur = C.TexteDoux, pos = D(0, 4, 1, if Kit.compact then -56 else -68), dim = D(1, -8, 0, 24) })
					Kit.texte(c, "BIENTÔT", if Kit.compact then 18 else 22, { x = "c", couleur = C.OrClair, pos = D(0, 4, 1, if Kit.compact then -32 else -40), dim = D(1, -8, 0, 28) })
				end
			end
		end
		zone.CanvasPosition = Vector2.zero
		Kit.cascade(zone)
	end

	peindre = function()
		if (choix.mode == "raid") ~= raid then
			return
		end
		local p = Contexte.profil
		local id = if raid then choix.raid else choix.mission
		for n, x in maps do
			x.b.choisir(n == id)
			local meilleur = p and p.rangs and p.rangs[n]
			x.rang.Visible = meilleur ~= nil
			if meilleur then
				x.lettre.Text = meilleur
				x.rang.BackgroundColor3 = T.Boutons["rang" .. meilleur][1]
			end
			local bloque = if raid then nil else niveauDemande(n)
			x.voile.Visible = bloque ~= nil
			x.condition.Text = if bloque then `Niveau {bloque}` else ""
		end
		for n, x in objectifs do
			x.b.choisir(n == choix.objectif)
			x.b.teindre(if n == choix.objectif then "bleu" else "metal")
		end
		for n, x in rangs do
			local oui = n == choix.rang
			x.b.choisir(oui)
			x.cadenas.Visible = not rangOuvert(n, raid)
		end
		Images.mettre(im, if raid then Raids.Boss[id].map else id)
		if raid then
			local b = Raids.Boss[id]
			titre.Text = Noms.Titans[id].nom
			sous.Text = `{math.floor(b.taille / 3.6 + 0.5)} m de haut. {Noms.Raids[id]}`
			Images.mettre(vues.fond, "boss_" .. id)
			titan3d.montrer(if actuel == "raids" then id else nil)
			aide.Text = `Sérum garanti dans {math.max(1, Raids.Garantie - (p and p.pitie or 0))} victoires`
		else
			titre.Text = Noms.Maps[id].nom
			sous.Text = Noms.Maps[id].texte
			nombre.Text = `{Missions.Rangs[choix.rang].titans} TITANS`
			local l = {}
			for _, x in Ennemis.OrdreTypes do
				local k = Ennemis.Rangs[choix.rang].types[x] or 0
				if k > 0 then
					table.insert(l, `{k} {TYPES[x][if k > 1 then 2 else 1]}`)
				end
			end
			types.Text = table.concat(l, ", ")
		end
		remplir(id)
		-- Map ou rang bloqué : une explication à la place des récompenses.
		local niveau = if raid then nil else niveauDemande(id)
		local ouvert = niveau == nil and rangOuvert(choix.rang, raid)
		ferme.Visible, zone.Visible = not ouvert, ouvert
		if niveau then
			pourquoi.Text, comment.Text = "MAP BLOQUÉE", `Atteins le niveau {niveau} pour l'ouvrir.`
			local n = p and p.niveau or 1
			avance.mettre(n / niveau)
			fait.Text = `Niveau {n} / {niveau}`
		elseif not ouvert then
			local n = p and p.stats.missionsB or 0
			pourquoi.Text, comment.Text = "RANG A BLOQUÉ", `Réussis {Recompenses.RangA} missions de rang B pour l'ouvrir.`
			avance.mettre(n / Recompenses.RangA)
			fait.Text = `{n} / {Recompenses.RangA}`
		end
		local reglage = groupe ~= nil and change
		lancer.activer(ouvert)
		amis.activer(ouvert or reglage)
		lancer.nommer(if reglage then "VALIDER" else "LANCER")
		amis.nommer(if reglage then "ANNULER" else "AVEC MES AMIS")
	end
	Kit.selonEcran(function()
		disposer()
		if parent.Visible then
			peindre()
		end
	end)
	return {
		premier = lancer.o, peindre = function()
			peindre()
		end,
		ouvrir = function()
			signature = "" -- les cartes refont leur entrée
			peindre()
		end,
	}
end

Jouer.inviter = Rejoindre.inviter

-------------------------------------------------------------- Navigation
-- La page affichée en ce moment.
local function voulue(): string
	return if groupe ~= nil and not change then "salon" else actuel
end
local function montrer()
	local nom = voulue()
	choix.mode = if actuel == "raids" then "raid" else "mission"
	-- La fenêtre change de titre et de couleur avec la page (voir Accueil).
	Kit.teindre(if nom == "choix" then "jouer" elseif nom == "salon" then "rejoindre" else nom)
	Contexte.dire("fenetre", if nom == "choix" then "jouer" else nom, nom ~= "choix" and nom ~= "salon")
	for n, p in pages do
		local oui = n == nom
		local avant = p.zone.Visible
		p.zone.Visible = oui
		if oui then
			if not avant and p.vue.ouvrir then
				p.vue.ouvrir()
			elseif p.vue.peindre then
				p.vue.peindre()
			end
		end
	end
	if titan3d and nom ~= "raids" then
		titan3d.montrer(nil)
	end
end
local function viser()
	Kit.viser(pages[voulue()].vue.premier)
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
	for _, x in {
		{ "choix", "jouer", cartes },
		{ "missions", "missions", function(z: Frame)
			return selection(z, false)
		end },
		{ "raids", "raids", function(z: Frame)
			return selection(z, true)
		end },
		{ "rejoindre", "rejoindre", Rejoindre.construire },
		{ "salon", "rejoindre", function(z: Frame)
			return Salon.construire(z, function()
				-- Le chef veut changer de map ou de rang.
				change = true
				local r = groupe.reglages
				choix.rang = r.rang
				if r.mode == "raid" then
					choix.raid = r.id
				else
					choix.mission, choix.objectif = r.id, r.objectif
				end
				Jouer.onglet(if r.mode == "raid" then "raids" else "missions")
			end)
		end },
	} :: { { any } } do
		Kit.teindre(x[2])
		local zone = Kit.cadre(parent, nil, nil, { Name = x[1], Visible = false })
		pages[x[1]] = { zone = zone, vue = x[3](zone) }
	end
	Contexte.sur("groupe_groupe", function(g: any)
		groupe = g
		pages.salon.vue.montrer(g)
		if g.chef ~= Contexte.joueur.UserId then
			change = false
		end
		if Contexte.pageOuverte == "jouer" then
			montrer()
		end
	end)
	Contexte.sur("groupe_aucun", function()
		groupe, change = nil, false
		if Contexte.pageOuverte == "jouer" then
			montrer()
		end
	end)
	Contexte.sur("profil", function()
		local p = pages[voulue()].vue
		if Contexte.pageOuverte == "jouer" and p.peindre then
			p.peindre()
		end
	end)
	local fil: RBXScriptConnection? = nil
	return {
		ouvrir = function()
			for _, p in pages do
				p.zone.Visible = false
			end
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
			return pages[voulue()].vue.premier
		end,
	}
end

return Jouer
