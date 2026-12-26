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
local Lots = require(script.Parent.Lots)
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
		local l = Kit.fond(vues.tableau, nil, D(1, -10, 0, 38), if moi then C.OrSombre else C.Fond, 0, { LayoutOrder = i })
		Kit.coins(l, 12)
		Kit.bord(l, C.Contour, 3, 0)
		Kit.texte(l, j.nom, 19, { pos = D2(12, 0), dim = D(0.4, -14, 1, 0), coupe = true })
		for k, c in COLONNES do
			Kit.texte(l, Kit.nombre(j[c[1]]), 19, { x = "c", pos = UDim2.fromScale(0.4 + (k - 1) * 0.15, 0), dim = UDim2.fromScale(0.15, 1) })
		end
	end
end

-- Une récompense, dos caché : la carte se retourne et montre la couleur de sa rareté.
local function carte(ordre: number, lot: any): () -> ()
	local place = Kit.cadre(vues.lots, nil, D2(142, 178), { LayoutOrder = ordre, Name = "Carte" })
	local c = Kit.cadre(place, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), { AnchorPoint = V2(0.5, 0.5) })
	local dos = Kit.carte(c, nil, UDim2.fromScale(1, 1), C.Violet, { rayon = 18, contour = 4, motif = true, props = { Name = "Dos" } })
	Kit.icone(dos, "embleme", 84, nil, nil, UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
	local couleur = Lots.couleur(lot)
	local face = Kit.carte(c, nil, UDim2.fromScale(1, 1), couleur, { rayon = 18, contour = 4, motif = true, props = { Name = "Face", Visible = false, ClipsDescendants = true } })
	local rang = table.find(Butin.Raretes, lot.rarete) or 1
	if rang >= 4 then
		Kit.rayons(face, 260, C.OrClair, 0.35, UDim2.fromScale(0.5, 0.38))
	end
	local nom = Confirmer.lot(face, lot, D(0.5, -50, 0, 6), D2(100, 100))
	Kit.texte(face, nom, 17, { x = "c", plis = true, pos = D(0, 5, 1, -72), dim = D(1, -10, 0, 40), z = 3 })
	local sous = if lot.doublon then `Déjà à toi : +{Kit.nombre(lot.doublon)}` elseif lot.rarete and lot.genre ~= "cristaux" then Noms.Raretes[lot.rarete] else ""
	if sous ~= "" then
		local bande = Kit.fond(face, D(0, 6, 1, -6), D(1, -12, 0, 25), C.Contour, 0.35, { AnchorPoint = V2(0, 1), ZIndex = 3 })
		Kit.coins(bande, 9)
		Kit.texte(bande, sous, 15, { x = "c", couleur = if lot.doublon then C.OrClair else couleur:Lerp(Kit.BLANC, 0.6), dim = UDim2.fromScale(1, 1), coupe = true })
	end
	-- Elle arrive en glissant.
	c.Position = UDim2.fromScale(0.5, 0.9)
	Kit.anime(c, { Position = UDim2.fromScale(0.5, 0.5) }, 0.26, Enum.EasingStyle.Quint)
	Sons.jouer("ui_carte")
	return function()
		Kit.anime(c, { Size = UDim2.fromScale(0.02, 1) }, 0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.13, function()
			if not c.Parent then
				return
			end
			dos.Visible, face.Visible = false, true
			Kit.anime(c, { Size = UDim2.fromScale(1, 1) }, 0.2, Enum.EasingStyle.Back)
			Sons.jouer("ui_retourne")
			Sons.jouer("ui_recompense", nil, 0.4 + 0.14 * rang, 0.85 + 0.08 * rang)
			-- Une onde de la couleur de la rareté, deux pour les plus belles.
			for i = 1, if rang >= 4 then 2 elseif rang >= 2 then 1 else 0 do
				local o = Kit.cadre(place, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), { AnchorPoint = V2(0.5, 0.5), ZIndex = 0 })
				Kit.coins(o, 18)
				local b = Kit.bord(o, couleur, 6, 1)
				task.delay((i - 1) * 0.16, function()
					b.Transparency = if Contexte.options.flashs then 0.6 else 0.15
					Kit.anime(o, { Size = UDim2.fromScale(1.3 + 0.08 * rang, 1.3 + 0.08 * rang) }, 0.55)
					Kit.anime(b, { Transparency = 1 }, 0.55)
				end)
			end
			if rang >= 3 then
				Kit.confettis(vues.panneau, 14 + 10 * rang)
			end
			if rang >= 4 then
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
	Kit.effacer(vues.titre, 1)
	Kit.anime(vues.zoomTitre, { Scale = 1 }, 0.3, Enum.EasingStyle.Quint)
	Kit.effacer(vues.titre, 0, 0.18)
	for i, v in vues.etoiles do
		v.pleine.Visible = false
		v.o.Visible = g.etoiles ~= nil
		if g.etoiles then
			local x = ({ { g.etoiles.temps, `En moins de {Kit.duree(Recompenses.Etoiles.temps[d.reglages.rang])}` }, { g.etoiles.titans, "Ta part de titans" }, { g.etoiles.chutes, "Sans tomber" } } :: { { any } })[i]
			v.texte.Text = x[2]
			v.texte.TextColor3 = if x[1] then C.OrClair else C.TexteDoux
			v.coche.Visible, v.croix.Visible = x[1], not x[1]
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
	for _, b in { { "etoiles", "Étoiles" }, { "jour", "1re victoire du jour" }, { "potionOr", "Potion de pièces" }, { "potionXp", "Potion d'XP" } } do
		local k = g.bonus and g.bonus[b[1]]
		if k then
			n += 1
			local f = Kit.fond(vues.bonus, nil, D2(0, 27), C.Vert, 0, { AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = n })
			Kit.coins(f, 9)
			Kit.bord(f, C.Contour, 2.6, 0)
			Kit.marges(f, 9, 0)
			local t = Kit.texte(f, `{b[2]} x{string.gsub(tostring(k), "%.", ",") :: any}`, 15, { auto = true })
			t.Size = D2(0, 27)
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
		vues.fond.Visible, vues.ombre.Visible, vues.rayons.Visible = false, false, false
		Serum.jouer(serum.id, Contexte.profil and Contexte.profil.serums[serum.id] or serum.nombre or 1)
		if moi ~= tour then
			return
		end
		vues.panneau.Visible = true
		vues.fond.Visible, vues.ombre.Visible, vues.rayons.Visible = true, true, d.victoire
		carte(#lots + 1, serum)()
	end
	if #lots == 0 and not serum then
		vues.vide.Visible = true
		vues.vide.Text = if g.refus == "degats" then "Fais au moins 5 % des dégâts au boss pour être récompensé."
			elseif g.refus == "inactif" then "Tu n'as presque pas bougé : pas de récompense cette fois."
			elseif d.victoire then "Pas de carte cette fois. La chance reviendra !"
			else `Tu gardes une part des pièces et de l'XP. {if raid then "Le boss t'attend." else "Retente ta chance !"}`
	end
	vues.rejouer.activer(true)
	vues.suivante.activer(true)
	vues.passer.Visible = false
	Kit.viser(vues.suivante.o)
end

function Resultats.demarrer()
	local racine: Frame
	page, racine = Kit.page("Resultats", 25, false)
	local im = Kit.neuf("ImageLabel", racine, { Position = D(-0.1, 0, -0.1, 0), Size = UDim2.fromScale(1.2, 1.2), BackgroundColor3 = C.Noir, ScaleType = Enum.ScaleType.Crop, ImageColor3 = Color3.fromRGB(190, 180, 215) })
	vues.fond = im
	vues.ombre = Kit.fond(racine, D(-0.5, 0, -0.5, 0), UDim2.fromScale(2, 2), Color3.fromHex("1B1440"), 0.45)
	-- Tout l'écran accélère l'animation : clic, doigt.
	local zone = Kit.neuf("TextButton", racine, { Name = "Zone", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = D(-0.5, 0, -0.5, 0), Size = UDim2.fromScale(2, 2), Selectable = false })
	zone.Activated:Connect(function()
		presser = true
	end)
	-- Le grand cadre, et des rayons de lumière derrière.
	Kit.teindre("resultats")
	vues.rayons = Kit.rayons(racine, 1500, C.OrClair, 0.72, UDim2.fromScale(0.5, 0.42))
	vues.rayons.ZIndex = 1
	local p = Kit.fond(racine, D(0.5, 0, 0.5, 14), D2(1000, 640), Kit.teinte.cadre, 0, { AnchorPoint = V2(0.5, 0.5), Name = "Panneau", Active = false })
	vues.panneau = p
	Kit.coins(p, 28)
	Kit.bord(p, C.Contour, 5, 0)
	Kit.degrade(p, 90, ColorSequence.new(Kit.BLANC, Color3.new(0.78, 0.78, 0.84)))
	local creux = Kit.fond(p, D2(12, 12), D(1, -24, 1, -24), C.Creux, 0, { Name = "Creux", ZIndex = 0 })
	Kit.coins(creux, 20)
	Kit.bord(creux, C.Contour, 3, 0)
	Kit.motif(creux, nil, nil, 20)
	-- Le titre, sur un grand ruban qui dépasse en haut.
	local haut = Kit.fond(p, D(0.5, 0, 0, 6), D2(640, 84), Kit.teinte.cadre, 0, { AnchorPoint = V2(0.5, 0.5), Name = "Ruban", ZIndex = 5 })
	Kit.coins(haut, 24)
	Kit.bord(haut, C.Contour, 5, 0)
	Kit.degrade(haut, 90, ColorSequence.new(Kit.BLANC, Color3.new(0.82, 0.82, 0.88)))
	vues.ruban = haut
	vues.zoomTitre = Kit.neuf("UIScale", haut, {})
	vues.titre = Kit.texte(haut, "", 52, { x = "c", dim = UDim2.fromScale(1, 1) })
	vues.raison = Kit.texte(p, "", 18, { x = "c", couleur = C.TexteDoux, pos = D(0.5, 0, 0, 54), ancre = V2(0.5, 0), dim = D2(900, 24), coupe = true })
	local ze = Kit.cadre(p, D(0.5, 0, 0, 80), D2(720, 124), { AnchorPoint = V2(0.5, 0), Name = "Etoiles" })
	vues.etoiles = {}
	for i = 1, 3 do
		local o = Kit.cadre(ze, D((i - 1) / 3, 0, 0, 0), UDim2.fromScale(1 / 3, 1))
		local place = Kit.cadre(o, D(0.5, 0, 0, 46), D2(100, 100), { AnchorPoint = V2(0.5, 0.5) })
		Kit.eteindre(Kit.icone(place, "etoile", 90, nil, nil, UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5)), true)
		local onde = Kit.cadre(place, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.6, 0.6), { AnchorPoint = V2(0.5, 0.5) })
		Kit.coins(onde, 100)
		local bordOnde = Kit.bord(onde, C.OrClair, 5, 1)
		local pleine = Kit.cadre(place, nil, UDim2.fromScale(1, 1), { Visible = false, Name = "Pleine" })
		local zoom = Kit.neuf("UIScale", pleine, {})
		Kit.icone(pleine, "etoile", 100, nil, nil, UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
		local bas = Kit.cadre(o, D(0, 0, 0, 96), D(1, 0, 0, 26))
		Kit.liste(bas, "x", 6, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
		vues.etoiles[i] = {
			o = o, pleine = pleine, zoom = zoom, onde = onde, bordOnde = bordOnde,
			coche = Kit.icone(bas, "valide", 26), croix = Kit.icone(bas, "croix", 22),
			texte = Kit.texte(bas, "", 18, { auto = true, ordre = 2 }),
		}
	end
	-- À gauche : l'escouade.
	local tete = Kit.cadre(p, D2(30, 210), D(0.5, -48, 0, 22))
	Kit.texte(tete, "SOLDAT", 15, { couleur = C.TexteDoux, pos = D2(12, 0), dim = D(0.4, 0, 1, 0) })
	for k, c in COLONNES do
		Kit.texte(tete, c[2], 15, { x = "c", couleur = C.TexteDoux, pos = D(0.4 + (k - 1) * 0.15, -4, 0, 0), dim = UDim2.fromScale(0.15, 1) })
	end
	vues.tableau = Kit.defile(p, D2(30, 234), D(0.5, -48, 0, 126))
	Kit.liste(vues.tableau, "y", 7)
	Kit.marges(vues.tableau, 3, 3)
	-- À droite : les pièces, l'XP et le niveau.
	local g = Kit.cadre(p, D(0.5, 14, 0, 210), D(0.5, -44, 0, 150), { Name = "Gains" })
	for i, x in { { "or_", "or_", C.OrSombre }, { "gagneXp", "xp", C.Vert:Lerp(C.Contour, 0.2) } } :: { { any } } do
		local f = Kit.carte(g, D((i - 1) * 0.5, (i - 1) * 6, 0, 0), D(0.5, -6, 0, 62), x[3], { rayon = 18, contour = 4, motif = true })
		Kit.icone(f, x[2], 68, nil, nil, D(0, 4, 0.5, 0), V2(0, 0.5)).ZIndex = 2
		vues[x[1]] = Kit.texte(f, "+0", 34, { pos = D2(76, 0), dim = D(1, -80, 1, 0), z = 2 })
	end
	vues.xp = Kit.barre(g, D2(34, 82), D(1, -34, 0, 30), C.Or, { rayon = 12, contour = 3.4 })
	vues.xpTexte = Kit.texte(vues.xp.o, "", 18, { x = "c", dim = UDim2.fromScale(1, 1), z = 4 })
	local rond = Kit.cadre(g, D2(-6, 66), D2(62, 62), { Name = "Niveau", ZIndex = 4 })
	Kit.icone(rond, "etoile", 68, nil, nil, UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
	vues.zoomNiveau = Kit.neuf("UIScale", rond, {})
	vues.niveau = Kit.texte(rond, "1", 23, { x = "c", pos = D2(0, 3), dim = UDim2.fromScale(1, 1), z = 4 })
	vues.bonus = Kit.cadre(g, D2(60, 121), D(1, -60, 0, 28), { Name = "Bonus" })
	Kit.liste(vues.bonus, "x", 7)
	-- Les cartes
	vues.lots = Kit.defile(p, D2(26, 364), D(1, -52, 0, 192), "x")
	vues.lots.ClipsDescendants = false
	Kit.liste(vues.lots, "x", 14, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
	Kit.marges(vues.lots, 10, 6)
	vues.vide = Kit.texte(p, "", 22, { x = "c", plis = true, couleur = C.TexteDoux, pos = D2(60, 420), dim = D(1, -120, 0, 70) })
	vues.vide.Visible = false
	-- Les boutons
	vues.accueil = Kit.bouton(p, { nom = "Accueil", texte = "MENU", icone = "porte", style = "sombre", taille = 24, tailleIcone = 46, rayon = 20, relief = 8, contour = 4.4, pos = D(0, 30, 1, 14), ancre = V2(0, 1), dim = D2(230, 74), action = function()
		Reseau.Demande:FireServer("retour")
	end })
	vues.passer = Kit.texte(p, "Clique pour aller plus vite", 17, { x = "c", couleur = C.TexteDoux, pos = D(0.5, 0, 1, -66), ancre = V2(0.5, 1), dim = D2(300, 22), z = 6 })
	vues.rejouer = Kit.bouton(p, { nom = "Rejouer", texte = "REJOUER", icone = "actualiser", style = "bleu", taille = 24, tailleIcone = 40, rayon = 20, relief = 8, contour = 4.4, pos = D(0.5, -24, 1, 14), ancre = V2(0.5, 1), dim = D2(250, 74), action = function()
		Reseau.Demande:FireServer("rejouer")
	end })
	vues.suivante = Kit.bouton(p, { nom = "Suivante", texte = "MISSION SUIVANTE", icone = "jouer", style = "vert", taille = 25, tailleIcone = 50, rayon = 20, relief = 8, contour = 4.4, pos = D(1, -30, 1, 14), ancre = V2(1, 1), dim = D2(360, 74), action = function()
		Reseau.Demande:FireServer("suivante")
	end })
	Kit.reflet(vues.suivante.plaque, 3, 20)
	local taille = Kit.neuf("UIScale", p, {})
	Kit.selonEcran(function()
		taille.Scale = math.min(1, (Kit.haut - 16) / 726, (Kit.large - 16) / 1010) -- le ruban et les boutons dépassent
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
		-- Or pour une victoire, rouge pour une défaite.
		local teinte = if d.victoire then Kit.teinte.cadre else C.Rouge
		p.BackgroundColor3, haut.BackgroundColor3 = teinte, if d.victoire then C.OrSombre:Lerp(C.Or, 0.45) else C.Rouge
		vues.rayons.Visible = d.victoire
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
		Kit.teindre("resultats")
		tableau(d)
		Kit.entrer(p, 0, 30)
		if d.victoire then
			task.delay(0.5, Kit.confettis, p, 60)
		end
		reveler(d)
	end)
	vues.chiffres = Kit.cadre(p, D(0.5, 0, 0, 86), D2(780, 112), { AnchorPoint = V2(0.5, 0), Name = "Chiffres" })
	vues.nombres = {}
	for i, x in { { "degats", "TES DÉGÂTS" }, { "gros", "TON PLUS GROS COUP" }, { "nuques", "TITANS ABATTUS" } } do
		local f = Kit.carte(vues.chiffres, D((i - 1) / 3, 6, 0, 0), D(1 / 3, -12, 1, 0), C.Fond, { rayon = 18, contour = 4, motif = true })
		vues.nombres[x[1]] = Kit.texte(f, "0", 48, { x = "c", pos = D2(0, 10), dim = D(1, 0, 0, 56) })
		Kit.texte(f, x[2], 18, { x = "c", couleur = C.TexteDoux, pos = D2(4, 70), dim = D(1, -8, 0, 28), coupe = true })
	end
	Kit.teindre("missions")
end

return Resultats
