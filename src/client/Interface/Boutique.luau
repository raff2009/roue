--!strict
-- La boutique : les deux coffres en grand, puis les cristaux et les pièces du plus petit au plus gros pack, puis les potions.
-- On ne vend que de l'apparence, des potions et de la monnaie. Jamais de sérum, ni de chance d'en avoir.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Butin = require(Vertige.Config.Boutique)
local Coffres = require(Vertige.Config.Coffres)
local Noms = require(Vertige.Config.Noms)
local Chances = require(Vertige.Commun.Chances)
local Kit = require(script.Parent.Kit)
local Coffre3D = require(script.Parent.Coffre3D)
local Confirmer = require(script.Parent.Confirmer)
local Lots = require(script.Parent.Lots)
local Vignettes = require(script.Parent.Vignettes)
local Achats = require(script.Parent.Parent.Achats)
local Contexte = require(script.Parent.Parent.Contexte)
local C, T = Kit.C, Kit.T
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Boutique = {}

local SECTIONS = { "coffres", "cristaux", "or_", "potions" }
local MONNAIES = Confirmer.MONNAIES
-- L'étiquette rouge d'un pack ou d'une potion mis à la une (Config/Boutique, ALaUne).
local function aLaUne(cle: string, id: string): string?
	for _, x in Butin.ALaUne do
		if x[cle] == id then
			return if x.remise then `-{math.floor(x.remise * 100 + 0.5)} %` else "POPULAIRE"
		end
	end
	return nil
end
-- Le prix au bas d'une carte : une plaque verte, l'icône de la monnaie et le nombre.
local function plaquePrix(p: Instance, icone: string, h: number): TextLabel
	local f = Kit.fond(p, D(0, 7, 1, -7), D(1, -14, 0, h), T.Boutons.vert[1], 0, { Name = "Prix", AnchorPoint = V2(0, 1), ZIndex = 4 })
	Kit.coins(f, 11)
	Kit.bord(f, C.Contour, 2.6, 0)
	Kit.degrade(f, 90, ColorSequence.new(Kit.BLANC, Color3.new(0.8, 0.86, 0.8)))
	Kit.liste(f, "x", 6, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
	Kit.icone(f, icone, h - 8, nil, 2.4)
	local t = Kit.texte(f, "", 22, { auto = true, ordre = 2 })
	t.Name = "Montant"
	return t
end

-------------------------------------------------------------- Un coffre : le modèle 3D sur son socle, ses chances, le bouton pour l'ouvrir
local function carteCoffre(parent: Frame, id: string, i: number): any
	local fiche = Coffres.Liste[id]
	local style = if id == "coffre2" then { cadre = Color3.fromHex("8A3BFF"), creux = Color3.fromHex("3C1478") } else { cadre = Color3.fromHex("2E9BFF"), creux = Color3.fromHex("123F9A") }
	local c = Kit.carte(parent, D((i - 1) / 2, if i == 1 then 6 else 8, 0, 6), D(0.5, -14, 1, -12), style.cadre, { rayon = 24, contour = 5, props = { Name = id, ClipsDescendants = true } })
	local fond = Kit.fond(c, D2(9, 9), D(0.5, -9, 1, -18), style.creux, 0, { Name = "Scene", ClipsDescendants = true })
	Kit.coins(fond, 18)
	Kit.rayons(fond, 460, fiche.lueur, 0.55, UDim2.fromScale(0.5, 0.52))
	-- Le socle : trois marches rondes sous le coffre.
	for k, x in { { 0.94, 0.86, style.cadre:Lerp(C.Contour, 0.45) }, { 0.94, 0.835, style.cadre:Lerp(C.Contour, 0.1) }, { 0.78, 0.8, fiche.lueur:Lerp(style.cadre, 0.35) } } :: { { any } } do
		local m = Kit.fond(fond, UDim2.fromScale(0.5, x[2]), D(x[1], 0, 0.17, 0), x[3], 0, { Name = "Socle" .. k, AnchorPoint = V2(0.5, 0.5) })
		Kit.coins(m, 200)
		Kit.bord(m, C.Contour, 3, 0)
	end
	local coffre = Coffre3D.creer(fond, id, UDim2.fromScale(0.5, 0.45), UDim2.fromScale(1.04, 0.96))
	coffre.o.AnchorPoint, coffre.o.ZIndex = V2(0.5, 0.5), 3
	local d = Kit.cadre(c, D(0.5, 12, 0, 0), D(0.5, -24, 1, 0), { Name = "Detail" })
	local nom = Kit.texte(d, Kit.maj(fiche.nom), 28, { pos = D2(0, 12), dim = D(1, 0, 0, 36), coupe = true })
	-- Les chances de chaque sorte de lot, dans sa couleur. Tout le détail est derrière « Voir les chances ».
	local liste = Kit.cadre(d, D2(0, 52), D(1, 0, 1, -52 - 142), { Name = "Resume" })
	local grille = Kit.neuf("UIGridLayout", liste, { CellSize = D(0.5, -5, 0, 36), CellPadding = D2(10, 8), SortOrder = Enum.SortOrder.LayoutOrder })
	local puces: { TextLabel } = {}
	for k, l in Chances.coffre(id) do
		local couleur = Lots.couleur(l :: any)
		local p = Kit.fond(liste, nil, nil, couleur, 0, { Name = "Puce", LayoutOrder = 100 - k })
		Kit.coins(p, 11)
		Kit.bord(p, C.Contour, 2.6, 0)
		local mot = if l.genre == "or_" then Kit.nombre(l.nombre or 0) else Noms.Raretes[l.rarete]
		if l.genre == "or_" then
			Kit.icone(p, "or_", 26, nil, nil, D(0, 5, 0.5, 0), V2(0, 0.5))
		end
		table.insert(puces, Kit.texte(p, mot, 16, { pos = D2(if l.genre == "or_" then 34 else 10, 0), dim = D(1, if l.genre == "or_" then -40 else -12, 1, 0) }))
		table.insert(puces, Kit.texte(p, Chances.ecrire(l.chance), 19, { x = "d", couleur = C.OrClair, pos = D(1, -9, 0, 0), ancre = V2(1, 0), dim = D(0, 74, 1, 0) }))
	end
	local voir = Kit.bouton(d, { nom = "Chances", texte = "VOIR LES CHANCES", icone = "info", style = "bleu", taille = 19, tailleIcone = 34, marge = 4, rayon = 16, pos = D(0, 0, 1, -88), ancre = V2(0, 1), dim = D(1, -4, 0, 48), action = function()
		Confirmer.chances(id)
	end })
	local ouvre = Kit.bouton(d, { nom = "Ouvrir", texte = Kit.nombre(fiche.prix), icone = "cristal", style = "vert", taille = 34, tailleIcone = 50, marge = 4, rayon = 20, relief = 9, contour = 5, pos = D(0, 0, 1, -12), ancre = V2(0, 1), dim = D(1, -4, 0, 70), action = function()
		Confirmer.coffre(id)
	end })
	Kit.reflet(ouvre.plaque, 3.2, 20)
	-- Fermé pour l'instant (Config/Coffres, Ouverts = false) : on le voit, avec « BIENTÔT ».
	if not Coffres.Ouverts then
		ouvre.nommer("BIENTÔT")
		ouvre.activer(false)
		local cadenas = Kit.icone(fond, "cadenas", 96, nil, nil, UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
		cadenas.ZIndex = 5
	end
	return {
		avancer = coffre.avancer, premier = ouvre.o,
		serrer = function(compact: boolean)
			nom.TextSize = if compact then 21 else 28
			nom.Position = D2(0, if compact then 6 else 12)
			liste.Position = D2(0, if compact then 40 else 54)
			grille.CellSize, grille.CellPadding = D(0.5, -5, 0, if compact then 25 else 30), D2(8, if compact then 5 else 7)
			for k, p in puces do
				p.TextSize = (if compact then 13 else 15) + (if k % 2 == 0 then 3 else 0)
			end
			voir.o.Size, voir.o.Position = D(1, -4, 0, if compact then 44 else 48), D(0, 0, 1, if compact then -74 else -90)
			ouvre.o.Size = D(1, -4, 0, if compact then 60 else 70)
		end,
	}
end

function Boutique.construire(parent: Frame): any
	local onglets: Kit.Onglets
	local z = Kit.defile(parent, D2(0, 54), D(1, 0, 1, -54))
	z.Name = "Page"
	local places: { [string]: number } = {} -- où commence chaque partie, de haut en bas
	local parties: { [string]: Frame } = {}
	for _, n in SECTIONS do
		parties[n] = Kit.cadre(z, nil, nil, { Name = n })
	end
	local coffres: { any } = {}
	for i, id in Coffres.Ordre do
		table.insert(coffres, carteCoffre(parties.coffres, id, i))
	end
	-- Dans les pays où les tirages au sort payés sont interdits : les skins, un par un, à prix fixe.
	local direct = Kit.cadre(parties.coffres, nil, nil, { Name = "Direct", Visible = false })
	local tuiles: { [string]: Vignettes.Tuile } = {}
	local function vendreDirect(p: any)
		if not tuiles.pret then
			tuiles.pret = true :: any
			Kit.texte(direct, "SKINS EN VENTE DIRECTE", 26, { pos = D2(8, 0), dim = D(1, -16, 0, 36) })
			local g = Kit.defile(direct, D2(0, 40), D(1, 0, 1, -40))
			Kit.marges(g, 6, 6)
			Kit.neuf("UIGridLayout", g, { CellSize = D2(150, 180), CellPadding = D2(12, 12), SortOrder = Enum.SortOrder.LayoutOrder })
			for i, r in Butin.Raretes do
				for _, id in Chances.objets(r, "skin") do
					tuiles[id] = Vignettes.tuile(g, id, { ordre = i, action = function()
						if not Contexte.profil.objets[id] then
							Confirmer.acheter(id)
						end
					end })
				end
			end
		end
		for id, t in tuiles do
			if id ~= "pret" then
				if p.objets[id] then
					t.etat("À TOI", "valide", C.VertClair)
				else
					t.etat(Kit.nombre(Coffres.PrixDirect[Butin.Objets[id].rarete]), "cristal", Kit.BLANC)
				end
			end
		end
	end

	-- Les packs.
	local titres: { [string]: TextLabel } = {}
	local grilles: { [string]: any } = {}
	local function partie(n: string, titre: string, icone: string): Frame
		local f = parties[n]
		Kit.icone(f, icone, 46, nil, nil, D2(6, 0))
		titres[n] = Kit.texte(f, titre, 32, { pos = D2(60, 2), dim = D(1, -70, 0, 42) })
		local g = Kit.cadre(f, D2(6, 52), D(1, -14, 1, -52), { Name = "Cartes" })
		grilles[n] = Kit.neuf("UIGridLayout", g, { SortOrder = Enum.SortOrder.LayoutOrder })
		return g
	end
	local zones = { cristaux = partie("cristaux", "CRISTAUX", "cristal"), or_ = partie("or_", "PIÈCES", "or_") } :: { [string]: Frame }
	local prix: { any } = {}
	for i, p in Butin.Packs do
		local quoi = if p.or_ then "or_" else "cristaux"
		local couleur = if p.or_ then T.Boutons.or_[1] else C.Bleu:Lerp(C.Cristal, 0.3)
		local gros = (p.or_ or p.cristaux) >= 5000
		local b = Kit.bouton(zones[quoi], { nom = p.id, couleurs = { couleur, couleur:Lerp(Kit.BLANC, 0.2), couleur:Lerp(C.Contour, 0.45) }, rayon = 18, relief = 6, grossir = 1.04, ordre = i, dim = UDim2.fromScale(1, 1), action = function()
			Achats.robux(p.id, p.produit)
		end })
		b.plaque.ClipsDescendants = true
		Kit.motif(b.plaque, 0.88, nil, 18)
		if gros then
			Kit.rayons(b.plaque, 280, Kit.BLANC, 0.55, UDim2.fromScale(0.5, 0.36))
		end
		local im = Vignettes.pack(b.plaque, p, D2(4, 2), D(1, -8, 1, -84))
		im.ZIndex = 2
		if gros then
			Kit.flotter(im, 4, i * 0.13)
		end
		Kit.texte(b.plaque, Kit.nombre(p.or_ or p.cristaux), 30, { x = "c", pos = D(0, 2, 1, -46), ancre = V2(0, 1), dim = D(1, -4, 0, 36), z = 4 }).Name = "Nombre"
		local t = plaquePrix(b.plaque, "robux", 36)
		table.insert(prix, { p = p, t = t })
		local mot = aLaUne("pack", p.id)
		if mot then
			Kit.etiquette(b.corps, mot, C.Rouge, D(0.5, 0, 0, 0), nil, 15, -3)
		end
	end

	-- Les potions.
	local zp = partie("potions", "POTIONS", "potion_xp")
	local potions: { [string]: any } = {}
	local ids = {}
	for id, o in Butin.Objets do
		if o.type == "potion" and Butin.prix(id) then
			table.insert(ids, id)
		end
	end
	table.sort(ids, function(a, b)
		local x, y = Butin.Objets[a], Butin.Objets[b]
		return if x.gain ~= y.gain then x.gain == "xp" else x.minutes < y.minutes
	end)
	for i, id in ids do
		local o = Butin.Objets[id]
		local couleur = Butin.Couleurs[o.rarete]
		local b = Kit.bouton(zp, { nom = id, couleurs = { couleur, couleur:Lerp(Kit.BLANC, 0.2), couleur:Lerp(C.Contour, 0.45) }, rayon = 18, relief = 6, grossir = 1.04, ordre = i, dim = UDim2.fromScale(1, 1), action = function()
			Confirmer.acheter(id)
		end })
		Kit.motif(b.plaque, 0.88, nil, 18)
		local im = Lots.image(b.plaque, { genre = "objet", id = id, rarete = o.rarete }, D(0.5, 0, 0, 2), D(1, -8, 1, -106))
		im.AnchorPoint, im.ZIndex = V2(0.5, 0), 2
		Kit.neuf("UIAspectRatioConstraint", im, { AspectRatio = 1 })
		Kit.texte(b.plaque, `{if o.gain == "xp" then "XP" else "Pièces"} x{Butin.MultiplicateurPotion}`, 21, { x = "c", pos = D(0, 2, 1, -68), ancre = V2(0, 1), dim = D(1, -4, 0, 26), z = 4 })
		Kit.texte(b.plaque, if o.minutes >= 60 then `{o.minutes // 60} h de jeu` else `{o.minutes} min de jeu`, 16, { x = "c", pos = D(0, 2, 1, -47), ancre = V2(0, 1), dim = D(1, -4, 0, 22), z = 4 })
		local n, m = Butin.prix(id)
		plaquePrix(b.plaque, MONNAIES[m :: string][1], 36).Text = Kit.nombre(n :: number)
		local compte = Kit.etiquette(b.corps, "x0", C.Contour, D(1, -4, 0, 4), V2(1, 0), 16)
		potions[id] = { compte = compte, texte = compte:FindFirstChildOfClass("TextLabel") }
		local mot = aLaUne("objet", id)
		if mot then
			Kit.etiquette(b.corps, mot, C.Rouge, D(0.5, 0, 0, 0), nil, 15, -3)
		end
	end

	-- La place de chaque partie, selon l'écran.
	Kit.selonEcran(function()
		local compact = Kit.compact
		local h = {
			coffres = if compact then 268 else 330,
			cristaux = 52 + (if compact then 172 else 196), or_ = 52 + (if compact then 172 else 196), potions = 52 + (if compact then 176 else 202),
		} :: { [string]: number }
		local y = 0
		for _, n in SECTIONS do
			places[n] = y
			parties[n].Position, parties[n].Size = D2(0, y), D(1, -6, 0, h[n])
			y += h[n] + 14
		end
		for n, g in grilles do
			local k = if n == "potions" then #ids else #Butin.Packs / 2
			g.CellPadding = D2(12, 12)
			g.CellSize = D(1 / k, -12, 1, -4)
		end
		for _, c in coffres do
			c.serrer(compact)
		end
	end)
	local actuel = "coffres"
	local function montrer(quoi: string)
		-- Un objet précis : on va à sa partie.
		if Butin.Objets[quoi] then
			quoi = if Butin.Objets[quoi].type == "potion" then "potions" else "coffres"
		end
		if not places[quoi] then
			return
		end
		actuel = quoi
		onglets.choisir(quoi)
		Kit.anime(z, { CanvasPosition = V2(0, places[quoi] * Kit.e) }, 0.25)
	end
	onglets = Kit.onglets(parent, D2(4, 0), D(1, -8, 0, 46), { { "coffres", "COFFRES", "coffre1", "sombre" }, { "cristaux", "CRISTAUX", "cristal", "sombre" }, { "or_", "PIÈCES", "or_", "sombre" }, { "potions", "POTIONS", "potion_xp", "sombre" } }, montrer, 18)
	local function peindre()
		local p = Contexte.profil
		if not p then
			return
		end
		for id, x in potions do
			local n = p.potions[id] or 0
			x.compte.Visible = n > 0
			x.texte.Text = "x" .. n
		end
		local sans = p.sansCoffre == true
		direct.Visible = sans
		for _, id in Coffres.Ordre do
			(parties.coffres :: any)[id].Visible = not sans
		end
		if sans then
			vendreDirect(p)
		end
	end
	Contexte.sur("profil", peindre)
	Contexte.sur("image", function(dt: number)
		if Contexte.ecran == "menu" and Contexte.pageOuverte == "boutique" and not Kit.calme() then
			for _, c in coffres do
				c.avancer(dt)
			end
		end
	end)
	peindre()
	onglets.choisir(actuel)
	return {
		ouvrir = function()
			for _, x in prix do -- le vrai prix, demandé à Roblox
				Achats.prix(x.p.produit, x.p.robux, function(n: number)
					x.t.Text = Kit.nombre(n)
				end)
			end
			for n, f in zones do
				if n == "cristaux" then
					Kit.cascade(f)
				end
			end
		end,
		premier = function(): GuiObject?
			return coffres[1].premier
		end,
		montrer = montrer,
	}
end

return Boutique
