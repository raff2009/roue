--!strict
-- L'écran de fin : « Mission réussie », les étoiles, l'or et l'XP qui défilent, les cartes qui se retournent,
-- le sérum s'il y en a un, puis Rejouer, Mission suivante ou Retour au menu. Un clic accélère tout.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Noms = require(Vertige.Config.Noms)
local Butin = require(Vertige.Config.Boutique)
local Recompenses = require(Vertige.Config.Recompenses)
local Progression = require(Vertige.Commun.Progression)
local Reseau = require(Vertige.Commun.Reseau)
local Kit = require(script.Parent.Kit)
local Confirmer = require(script.Parent.Confirmer)
local Mythique = require(script.Parent.Mythique)
local Serum = require(script.Parent.Serum)
local Contexte = require(script.Parent.Parent.Contexte)
local Sons = require(script.Parent.Parent.Sons)
local Images = require(script.Parent.Parent.Images)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Resultats = {}

local page: ScreenGui
local vues: { [string]: any } = {}
local tour = 0 -- change quand on quitte l'écran : arrête la révélation en cours
local presser = false

local COLONNES: { { any } } = { { "nuques", "NUQUES" }, { "aides", "AIDES" }, { "degats", "DÉGÂTS" }, { "morts", "CHUTES" } }
local function tableau(d: any)
	Kit.vider(vues.tableau)
	for i, j in d.tableau do
		local moi = j.id == d.moi
		local l = Kit.fond(vues.tableau, nil, D(1, -8, 0, 34), if moi then C.RougeSombre else C.Noir, if moi then 0.2 else 0.5, { LayoutOrder = i })
		Kit.coins(l, 5)
		if moi then
			Kit.bord(l, C.Or, 1.2, 0.3)
		end
		Kit.texte(l, j.nom, 16, { titre = true, pos = D2(12, 0), dim = D(0.4, -14, 1, 0), coupe = true })
		for k, c in COLONNES do
			Kit.texte(l, Kit.nombre(j[c[1]]), 16, { titre = true, x = "c", couleur = if moi then C.Texte else C.TexteDoux, pos = UDim2.fromScale(0.4 + (k - 1) * 0.15, 0), dim = UDim2.fromScale(0.15, 1) })
		end
	end
end

-- Une récompense, dos caché : la carte se retourne et montre la couleur de sa rareté.
local function carte(ordre: number, lot: any): () -> ()
	local place = Kit.cadre(vues.lots, nil, D2(138, 176), { LayoutOrder = ordre, Name = "Carte" })
	local c = Kit.cadre(place, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), { AnchorPoint = V2(0.5, 0.5), ClipsDescendants = true })
	local dos = Kit.fond(c, D2(2, 2), D(1, -4, 1, -4), C.Cuir, 0, { Name = "Dos" })
	Kit.coins(dos, 8)
	Kit.matiere(dos, "cuir", 0.3, nil, 8, 128)
	Kit.bord(dos, C.OrSombre, 2, 0)
	local losange = Kit.cadre(dos, UDim2.fromScale(0.5, 0.5), D2(48, 48), { AnchorPoint = V2(0.5, 0.5), Rotation = 45 })
	Kit.bord(losange, C.Or, 2.4, 0.1)
	Kit.icone(dos, "lames", 40, C.Or, 2.4, UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
	local face = Kit.fond(c, D2(2, 2), D(1, -4, 1, -4), Color3.new(1, 1, 1), 0, { Name = "Face", Visible = false })
	Kit.coins(face, 8)
	local nom, couleur = Confirmer.lot(face, lot, D2(11, 8), D2(112, 100))
	face.BackgroundColor3 = couleur
	Kit.degrade(face, 90, ColorSequence.new(Color3.new(0.16, 0.16, 0.17), Color3.new(0.56, 0.56, 0.57)))
	Kit.bord(face, couleur, 2.4, 0)
	Kit.texte(face, nom, 15, { titre = true, x = "c", plis = true, pos = D(0, 6, 1, -66), dim = D(1, -12, 0, 38), contour = 0.5 })
	local sous = if lot.doublon then `Déjà à toi : +{lot.doublon} or` elseif lot.cristaux then `Déjà à toi : +{lot.cristaux} cristaux` elseif lot.rarete and lot.genre ~= "cristaux" then Noms.Raretes[lot.rarete] else "Bonus de mission"
	Kit.texte(face, sous, 13, { x = "c", couleur = couleur:Lerp(Color3.new(1, 1, 1), 0.35), pos = D(0, 4, 1, -27), dim = D(1, -8, 0, 20), coupe = true })
	-- Elle arrive en glissant.
	c.Position = UDim2.fromScale(0.5, 0.9)
	Kit.anime(c, { Position = UDim2.fromScale(0.5, 0.5) }, 0.26, Enum.EasingStyle.Quint)
	Sons.jouer("ui_carte")
	return function()
		local force = table.find(Butin.Raretes, lot.rarete) or 1
		Kit.anime(c, { Size = UDim2.fromScale(0.02, 1) }, 0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.13, function()
			if not c.Parent then
				return
			end
			dos.Visible, face.Visible = false, true
			Kit.anime(c, { Size = UDim2.fromScale(1, 1) }, 0.2, Enum.EasingStyle.Back)
			Sons.jouer("ui_retourne")
			Sons.jouer("ui_recompense", nil, 0.4 + 0.14 * force, 0.85 + 0.08 * force)
			-- Une onde de la couleur de la rareté, deux pour les plus belles.
			for i = 1, if force >= 4 then 2 elseif force >= 2 then 1 else 0 do
				local o = Kit.cadre(place, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), { AnchorPoint = V2(0.5, 0.5), ZIndex = 0 })
				Kit.coins(o, 10)
				local b = Kit.bord(o, couleur, 4, 1)
				task.delay((i - 1) * 0.16, function()
					b.Transparency = if Contexte.options.flashs then 0.6 else 0.15
					Kit.anime(o, { Size = UDim2.fromScale(1.3 + 0.08 * force, 1.3 + 0.08 * force) }, 0.55)
					Kit.anime(b, { Transparency = 1 }, 0.55)
				end)
			end
			if force >= 4 then
				Sons.jouer("ui_annonce")
			end
		end)
	end
end

-- Une étoile s'allume : elle tombe de grand à petit, avec un éclat.
local function etoile(i: number, gagnee: boolean)
	local v = vues.etoiles[i]
	if not gagnee then
		return
	end
	v.pleine.Visible = true
	v.zoom.Scale = 2.4
	Kit.anime(v.zoom, { Scale = 1 }, 0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.22, function()
		Sons.jouer("ui_etoile", nil, 0.8, 0.85 + i * 0.15)
		v.onde.Size = UDim2.fromScale(0.6, 0.6)
		v.bordOnde.Transparency = if Contexte.options.flashs then 0.6 else 0.1
		Kit.anime(v.onde, { Size = UDim2.fromScale(1.7, 1.7) }, 0.45)
		Kit.anime(v.bordOnde, { Transparency = 1 }, 0.45)
	end)
end

local function reveler(d: any)
	tour += 1
	local moi = tour
	presser = false
	local g = d.gain
	local raid = d.reglages.mode == "raid"
	local function pause(s: number): boolean
		local fin = os.clock() + s
		while os.clock() < fin and moi == tour do
			if presser then
				task.wait(0.05)
				break
			end
			task.wait()
		end
		return moi == tour
	end
	local function vitesse(s: number): number
		return if presser then 0.12 else s
	end
	Kit.vider(vues.lots)
	Kit.vider(vues.bonus)
	vues.vide.Visible = false
	for _, b in { vues.rejouer, vues.suivante } do
		b.activer(false)
	end
	vues.passer.Visible = true
	local avant, apres = g.avant, g.apres
	local niveau, xp = avant.niveau, avant.xp
	vues.niveau.Text = tostring(niveau)
	vues.xp.mettre(xp / Progression.demande(niveau), true)
	vues.xpTexte.Text = `{Kit.nombre(xp)} / {Kit.nombre(Progression.demande(niveau))}`
	vues.or_.Text, vues.gagneXp.Text = "+0", "+0"

	-- 1. Le titre frappe, puis les étoiles s'allument une par une.
	vues.zoomTitre.Scale = 1.7
	vues.titre.TextTransparency = 1
	Kit.anime(vues.zoomTitre, { Scale = 1 }, 0.3, Enum.EasingStyle.Quint)
	Kit.anime(vues.titre, { TextTransparency = 0 }, 0.18)
	for i, v in vues.etoiles do
		v.pleine.Visible = false
		v.o.Visible = g.etoiles ~= nil
		if g.etoiles then
			local x = ({ { g.etoiles.temps, `En moins de {Kit.duree(Recompenses.Etoiles.temps[d.reglages.rang])}` }, { g.etoiles.titans, "Ta part de titans" }, { g.etoiles.chutes, "Sans tomber" } } :: { { any } })[i]
			v.texte.Text = x[2]
			v.texte.TextColor3 = if x[1] then C.OrClair else C.TexteDoux
			v.coche.Visible = x[1]
			v.croix.Visible = not x[1]
		end
	end
	if not pause(0.7) then
		return
	end
	if g.etoiles then
		for i = 1, 3 do
			etoile(i, i <= g.etoiles.nombre)
			if i <= g.etoiles.nombre and not pause(0.42) then
				return
			end
		end
	end
	-- 2. L'or et l'XP défilent, la barre de niveau se remplit.
	local n = 0
	for _, b in { { "etoiles", "Étoiles" }, { "jour", "1re victoire du jour" }, { "potionOr", "Potion d'or" }, { "potionXp", "Potion d'XP" } } do
		local k = g.bonus and g.bonus[b[1]]
		if k then
			n += 1
			local f = Kit.fond(vues.bonus, nil, D2(0, 24), C.OrSombre, 0.35, { AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = n })
			Kit.coins(f, 5)
			Kit.bord(f, C.Or, 1, 0.4)
			Kit.marges(f, 8, 0)
			local t = Kit.texte(f, `{b[2]} x{string.gsub(tostring(k), "%.", ",") :: any}`, 13, { titre = true, auto = true })
			t.Size = D2(0, 24)
		end
	end
	local plus = function(x: number): string
		return "+" .. Kit.nombre(x)
	end
	Kit.compter(vues.or_, 0, g.or_, vitesse(0.9), plus, "ui_compte")
	Kit.compter(vues.gagneXp, 0, g.xp, vitesse(0.9), plus)
	while niveau < apres.niveau do
		vues.xp.mettre(1)
		if not pause(0.32) then
			return
		end
		niveau += 1
		vues.niveau.Text = tostring(niveau)
		vues.zoomNiveau.Scale = 1.5
		Kit.anime(vues.zoomNiveau, { Scale = 1 }, 0.3, Enum.EasingStyle.Back)
		vues.xp.mettre(0, true)
		Sons.jouer("ui_niveau")
	end
	vues.xp.mettre(apres.xp / Progression.demande(niveau))
	vues.xpTexte.Text = `{Kit.nombre(apres.xp)} / {Kit.nombre(Progression.demande(niveau))}`
	if not pause(0.8) then
		return
	end
	-- 3. Les autres récompenses, de la plus simple à la plus rare. Le sérum a sa propre scène, tout à la fin.
	local lots: { any } = {}
	if g.cristaux > 0 then
		table.insert(lots, { genre = "cristaux", nombre = g.cristaux, rarete = "commun" })
	end
	local serum: any = nil
	for _, l in g.lots do
		if l.genre == "serum" then
			serum = l
		else
			table.insert(lots, l)
		end
	end
	local function force(l: any): number
		return table.find(Butin.Raretes, l.rarete) or 1
	end
	table.sort(lots, function(a: any, b: any)
		return force(a) < force(b)
	end)
	local tourner: { () -> () } = {}
	for i, l in lots do
		table.insert(tourner, carte(i, l))
		if not pause(0.12) then
			return
		end
	end
	for i, f in tourner do
		if not pause(if force(lots[i]) >= 4 then 0.8 else 0.32) then -- un silence avant une très belle pièce
			return
		end
		if lots[i].rarete == "mythique" and lots[i].genre == "objet" then
			Mythique.jouer(lots[i].id)
			if moi ~= tour then
				return
			end
		end
		f()
	end
	if serum then
		if not pause(0.7) then
			return
		end
		vues.panneau.Visible = false
		vues.fond.Visible, vues.ombre.Visible = false, false
		Serum.jouer(serum.id, Contexte.profil and Contexte.profil.serums[serum.id] or serum.nombre or 1)
		if moi ~= tour then
			return
		end
		vues.panneau.Visible = true
		vues.fond.Visible, vues.ombre.Visible = true, true
		carte(#lots + 1, serum)()
	end
	if #lots == 0 and not serum then
		vues.vide.Visible = true
		vues.vide.Text = if g.refus == "degats" then "Fais au moins 5 % des dégâts au boss pour être récompensé."
			elseif g.refus == "inactif" then "Tu n'as presque pas bougé : pas de récompense cette fois."
			elseif d.victoire then "Pas de carte cette fois. La chance reviendra !"
			else `Tu gardes une part de l'or et de l'XP. {if raid then "Le boss t'attend." else "Retente ta chance !"}`
	end
	vues.rejouer.activer(true)
	vues.suivante.activer(true)
	vues.passer.Visible = false
	Kit.viser(vues.suivante.o)
end

function Resultats.demarrer()
	local racine: Frame
	page, racine = Kit.page("Resultats", 25, false)
	local im = Kit.neuf("ImageLabel", racine, { Position = D(-0.1, 0, -0.1, 0), Size = UDim2.fromScale(1.2, 1.2), BackgroundColor3 = C.Noir, ScaleType = Enum.ScaleType.Crop, ImageColor3 = Color3.fromRGB(120, 114, 110) })
	vues.fond = im
	vues.ombre = Kit.fond(racine, D(-0.5, 0, -0.5, 0), UDim2.fromScale(2, 2), Kit.NOIR, 0.35)
	-- Tout l'écran accélère l'animation : clic, doigt.
	local zone = Kit.neuf("TextButton", racine, { Name = "Zone", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = D(-0.5, 0, -0.5, 0), Size = UDim2.fromScale(2, 2), Selectable = false })
	zone.Activated:Connect(function()
		presser = true
	end)
	local p = Kit.panneau(racine, UDim2.fromScale(0.5, 0.5), D2(1000, 650), { AnchorPoint = V2(0.5, 0.5), Name = "Panneau" })
	vues.panneau = p
	-- Le titre et les étoiles
	local haut = Kit.cadre(p, D(0.5, 0, 0, 10), D2(700, 66), { AnchorPoint = V2(0.5, 0) })
	vues.zoomTitre = Kit.neuf("UIScale", haut, {})
	vues.titre = Kit.texte(haut, "", 54, { titre = true, x = "c", dim = UDim2.fromScale(1, 1), contour = 0.5 })
	vues.raison = Kit.texte(p, "", 17, { x = "c", couleur = C.TexteDoux, pos = D(0.5, 0, 0, 74), ancre = V2(0.5, 0), dim = D2(700, 22), coupe = true })
	local ze = Kit.cadre(p, D(0.5, 0, 0, 100), D2(660, 104), { AnchorPoint = V2(0.5, 0), Name = "Etoiles" })
	vues.etoiles = {}
	for i = 1, 3 do
		local o = Kit.cadre(ze, D((i - 1) / 3, 0, 0, 0), UDim2.fromScale(1 / 3, 1))
		Kit.icone(o, "etoile", 68, Color3.fromRGB(70, 66, 64), 3, D(0.5, 0, 0, 36), V2(0.5, 0.5))
		local place = Kit.cadre(o, D(0.5, 0, 0, 36), D2(72, 72), { AnchorPoint = V2(0.5, 0.5) })
		local onde = Kit.cadre(place, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.6, 0.6), { AnchorPoint = V2(0.5, 0.5) })
		Kit.coins(onde, 100)
		local bordOnde = Kit.bord(onde, C.OrClair, 4, 1)
		local pleine = Kit.cadre(place, nil, UDim2.fromScale(1, 1), { Visible = false, Name = "Pleine" })
		local zoom = Kit.neuf("UIScale", pleine, {})
		for _, e in { { 68, C.OrSombre, 11 }, { 56, C.Or, 11 }, { 34, C.OrClair, 12 }, { 14, C.OrClair, 9 } } :: { { any } } do -- l'étoile pleine, du bord vers le cœur
			Kit.icone(pleine, "etoile", e[1], e[2], e[3], UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
		end
		local bas = Kit.cadre(o, D(0, 0, 0, 78), D(1, 0, 0, 24))
		Kit.liste(bas, "x", 6, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
		vues.etoiles[i] = {
			o = o, pleine = pleine, zoom = zoom, onde = onde, bordOnde = bordOnde,
			coche = Kit.icone(bas, "valide", 17, C.VertClair, 2), croix = Kit.icone(bas, "croix", 14, C.TexteDoux, 2),
			texte = Kit.texte(bas, "", 15, { auto = true, ordre = 2 }),
		}
	end
	Kit.separation(p, 212)
	-- À gauche : l'escouade.
	local tete = Kit.cadre(p, D2(28, 222), D(0.5, -46, 0, 20))
	Kit.texte(tete, "SOLDAT", 13, { titre = true, couleur = C.TexteDoux, pos = D2(12, 0), dim = D(0.4, 0, 1, 0) })
	for k, c in COLONNES do
		Kit.texte(tete, c[2], 13, { titre = true, x = "c", couleur = C.TexteDoux, pos = D(0.4 + (k - 1) * 0.15, -4, 0, 0), dim = UDim2.fromScale(0.15, 1) })
	end
	vues.tableau = Kit.defile(p, D2(28, 246), D(0.5, -46, 0, 116))
	Kit.liste(vues.tableau, "y", 5)
	Kit.marges(vues.tableau, 2, 2)
	-- À droite : l'or, l'XP et le niveau.
	local g = Kit.cadre(p, D(0.5, 14, 0, 222), D(0.5, -42, 0, 140), { Name = "Gains" })
	for i, x in { { "or_", "or_", C.Or, Kit.maj(Noms.Or) }, { "gagneXp", "xp", C.OrClair, "EXPÉRIENCE" } } :: { { any } } do
		local f = Kit.fond(g, D((i - 1) * 0.5, (i - 1) * 5, 0, 0), D(0.5, -5, 0, 58), C.Noir, 0.45)
		Kit.coins(f, 7)
		Kit.bord(f, x[3], 1.2, 0.45)
		Kit.icone(f, x[2], 34, x[3], 2.3, D(0, 12, 0.5, 0), V2(0, 0.5))
		vues[x[1]] = Kit.texte(f, "+0", 30, { titre = true, pos = D2(58, 2), dim = D(1, -62, 0, 36) })
		Kit.texte(f, x[4], 12, { titre = true, couleur = C.TexteDoux, pos = D2(59, 35), dim = D(1, -62, 0, 18) })
	end
	local rond = Kit.fond(g, D2(0, 68), D2(44, 44), C.OrSombre, 0, { Name = "Niveau" })
	Kit.coins(rond, 22)
	Kit.bord(rond, C.Or, 2, 0)
	vues.zoomNiveau = Kit.neuf("UIScale", rond, {})
	vues.niveau = Kit.texte(rond, "1", 21, { titre = true, x = "c", dim = UDim2.fromScale(1, 1) })
	vues.xp = Kit.barre(g, D2(56, 90), D(1, -56, 0, 16), C.Or, { rayon = 5 })
	Kit.texte(g, "NIVEAU", 13, { titre = true, couleur = C.TexteDoux, pos = D2(57, 68), dim = D2(100, 20) })
	vues.xpTexte = Kit.texte(g, "", 14, { titre = true, x = "d", pos = D(1, 0, 0, 68), ancre = V2(1, 0), dim = D2(200, 20) })
	vues.bonus = Kit.cadre(g, D2(0, 116), D(1, 0, 0, 24), { Name = "Bonus" })
	Kit.liste(vues.bonus, "x", 6)
	Kit.separation(p, 372)
	-- Les cartes
	vues.lots = Kit.defile(p, D2(24, 380), D(1, -48, 0, 194), "x")
	vues.lots.ClipsDescendants = false
	Kit.liste(vues.lots, "x", 14, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
	Kit.marges(vues.lots, 10, 8)
	vues.vide = Kit.texte(p, "", 18, { x = "c", couleur = C.TexteDoux, pos = D2(34, 460), dim = D(1, -68, 0, 30) })
	vues.vide.Visible = false
	-- Les boutons
	vues.accueil = Kit.bouton(p, { nom = "Accueil", texte = "RETOUR AU MENU", icone = "porte", taille = 18, tailleIcone = 22, pos = D(0, 28, 1, -18), ancre = V2(0, 1), dim = D2(236, 50), action = function()
		Reseau.Demande:FireServer("retour")
	end })
	vues.passer = Kit.texte(p, "Clique pour aller plus vite", 15, { x = "c", couleur = C.TexteDoux, pos = D(0.5, 0, 1, -46), ancre = V2(0.5, 1), dim = D2(300, 22) })
	vues.rejouer = Kit.bouton(p, { nom = "Rejouer", texte = "REJOUER", icone = "actualiser", taille = 19, tailleIcone = 22, pos = D(0.5, 0, 1, -18), ancre = V2(0.5, 1), dim = D2(220, 50), action = function()
		Reseau.Demande:FireServer("rejouer")
	end })
	vues.suivante = Kit.bouton(p, { nom = "Suivante", texte = "MISSION SUIVANTE", icone = "jouer", style = "rouge", taille = 20, tailleIcone = 22, pos = D(1, -28, 1, -18), ancre = V2(1, 1), dim = D2(260, 50), action = function()
		Reseau.Demande:FireServer("suivante")
	end })
	local taille = Kit.neuf("UIScale", p, {})
	Kit.selonEcran(function()
		taille.Scale = math.min(1, (Kit.haut - 16) / 650, (Kit.large - 16) / 1000)
	end)
	Contexte.sur("ecran", function(nom: string)
		page.Enabled = nom == "resultats"
		tour += 1
		if nom ~= "resultats" then
			return
		end
		local d = Contexte.resultats
		local raid = d.reglages.mode == "raid"
		vues.panneau.Visible, vues.fond.Visible, vues.ombre.Visible = true, true, true
		Images.mettre(im, Contexte.idMap)
		vues.titre.Text = if raid then (if d.victoire then "RAID RÉUSSI" else "RAID PERDU") else (if d.victoire then "MISSION RÉUSSIE" else "MISSION PERDUE")
		vues.titre.TextColor3 = if d.victoire then C.OrClair else C.RougeClair
		local lieu = if raid then Noms.Titans[d.reglages.id].nom else Noms.Maps[d.reglages.id].nom
		vues.raison.Text = `{d.raison} • {lieu} • {Noms.Rangs[d.reglages.rang]} • {Kit.duree(d.temps)}`
		vues.suivante.nommer(if raid then "RAID SUIVANT" else "MISSION SUIVANTE")
		-- Sans étoiles (raid ou défaite), on montre les chiffres du joueur à la place.
		vues.chiffres.Visible = d.gain.etoiles == nil
		for _, j in d.tableau do
			if j.id == d.moi then
				for cle, t in vues.nombres do
					t.Text = Kit.nombre(j[cle])
				end
			end
		end
		tableau(d)
		Kit.entrer(p, 0, 30)
		reveler(d)
	end)
	vues.chiffres = Kit.cadre(p, D(0.5, 0, 0, 112), D2(660, 84), { AnchorPoint = V2(0.5, 0), Name = "Chiffres" })
	vues.nombres = {}
	for i, x in { { "degats", "TES DÉGÂTS" }, { "gros", "TON PLUS GROS COUP" }, { "nuques", "TITANS ABATTUS" } } do
		local f = Kit.cadre(vues.chiffres, D((i - 1) / 3, 0, 0, 0), UDim2.fromScale(1 / 3, 1))
		vues.nombres[x[1]] = Kit.texte(f, "0", 40, { titre = true, x = "c", dim = D(1, 0, 0, 48) })
		Kit.texte(f, x[2], 13, { titre = true, x = "c", couleur = C.TexteDoux, pos = D2(0, 50), dim = D(1, 0, 0, 20) })
	end
end

return Resultats
