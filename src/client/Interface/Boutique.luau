--!strict
-- La boutique : à la une, or et cristaux, tenues, skins et potions.
-- On ne vend que de l'apparence, des potions et de la monnaie. Jamais de sérum, ni de chance d'en avoir.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Butin = require(Vertige.Config.Boutique)
local Noms = require(Vertige.Config.Noms)
local Kit = require(script.Parent.Kit)
local Catalogue = require(script.Parent.Catalogue)
local Confirmer = require(script.Parent.Confirmer)
local Inventaire = require(script.Parent.Inventaire)
local Vignettes = require(script.Parent.Vignettes)
local Achats = require(script.Parent.Parent.Achats)
local Contexte = require(script.Parent.Parent.Contexte)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Boutique = {}

local ONGLETS: { { any } } = { { "une", "À LA UNE", "etoile" }, { "monnaie", "OR ET CRISTAUX", "or_" }, { "tenues", "TENUES", "tenue" }, { "skins", "SKINS", "lames" }, { "potions", "POTIONS", "potion" } }
local TYPES: { [string]: { string } } = { tenues = { "tenue", "cape" }, skins = { "skin_lames", "skin_equipement", "skin_titan" }, potions = { "potion" } }
local MONNAIES = Confirmer.MONNAIES

-- Seulement ce qui se vend vraiment.
local ventes: { [string]: { Catalogue.Entree } } = {}
local function enVente(nom: string): { Catalogue.Entree }
	if not ventes[nom] then
		ventes[nom] = {}
		for _, e in Inventaire.entrees(TYPES[nom]) do
			if Butin.prix(e.id) or Butin.Objets[e.id].produit then
				table.insert(ventes[nom], e)
			end
		end
	end
	return ventes[nom]
end
local function saison(): any
	return Butin.saison(os.time())
end

-- Une étiquette de prix : l'icône de la monnaie puis le montant.
local function etiquette(parent: Instance, icone: string, texte: string, couleur: Color3, pos: UDim2, ancre: Vector2): any
	local f = Kit.fond(parent, pos, D2(0, 30), C.Noir, 0.15, { AnchorPoint = ancre, AutomaticSize = Enum.AutomaticSize.X, Name = "Prix", ZIndex = 4 })
	Kit.coins(f, 6)
	Kit.bord(f, couleur, 1.2, 0.3)
	Kit.liste(f, "x", 6)
	Kit.marges(f, 9, 0)
	Kit.icone(f, icone, 18, couleur, 1.7)
	Kit.texte(f, texte, 17, { titre = true, auto = true, ordre = 2 })
	return f
end

-------------------------------------------------------------- À la une
local function une(parent: Frame, aller: (string) -> (), pass: () -> ()): any
	local z = Kit.defile(parent, D2(0, 0), UDim2.fromScale(1, 1))
	Kit.marges(z, 6, 6)
	Kit.neuf("UIGridLayout", z, { CellSize = D(1 / 3, -10, 0, 236), CellPadding = D2(14, 14), SortOrder = Enum.SortOrder.LayoutOrder })
	local peintres: { (any) -> () } = {}
	for i, x in Butin.ALaUne do
		local s = saison()
		if x.pass and not s then
			continue
		end
		local o = x.objet and Butin.Objets[x.objet]
		local couleur: Color3 = if o then Butin.Couleurs[o.rarete] elseif x.pass then C.Or else C.Cristal
		local titre, sous, pack = "", "", nil
		local action: () -> ()
		if o then
			titre, sous = o.nom, Noms.Raretes[o.rarete]
			action = function()
				aller(x.objet)
			end
		elseif x.pass then
			titre, sous = "Pass de combat", s.nom
			action = pass
		else
			for _, q in Butin.Packs do
				if q.id == x.pack then
					pack = q
				end
			end
			titre, sous = pack.nom, `{Kit.nombre(pack.or_ or pack.cristaux)} {if pack.or_ then "or" else "cristaux"}`
			action = function()
				Achats.robux(pack.id, pack.produit)
			end
		end
		local b = Kit.bouton(z, { nom = "Une_" .. i, style = "metal", rayon = 9, ordre = i, dim = UDim2.fromScale(1, 1), grossir = 1.02, action = action })
		local f = Kit.fond(b.o, D2(5, 5), D(1, -10, 1, -10), couleur, 0, { Name = "Fond", ClipsDescendants = true })
		Kit.coins(f, 6)
		Kit.bord(f, couleur, 1.6, 0.1)
		Kit.degrade(f, 55, ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.new(0.16, 0.16, 0.17)), ColorSequenceKeypoint.new(0.6, Color3.new(0.34, 0.34, 0.36)), ColorSequenceKeypoint.new(1, Color3.new(0.8, 0.8, 0.8)) }))
		if o then
			Vignettes.objet(b.o, x.objet, D(1, -8, 0, 8), D2(196, 196)).AnchorPoint = V2(1, 0)
		elseif pack then
			Vignettes.pack(b.o, pack, D(1, -8, 0, 8), D2(196, 180)).AnchorPoint = V2(1, 0)
		else
			local l = Butin.Pass.recompenses[s.recompenses]
			Vignettes.objet(b.o, l[#l][2].objet, D(1, -8, 0, 8), D2(196, 196)).AnchorPoint = V2(1, 0)
		end
		local bas = Kit.fond(b.o, D(0, 5, 1, -5), D(1, -10, 0, 66), C.Noir, 0.25, { AnchorPoint = V2(0, 1), ZIndex = 3 })
		Kit.coins(bas, 6)
		Kit.texte(bas, titre, 20, { titre = true, pos = D2(14, 9), dim = D(1, -28, 0, 26), coupe = true })
		Kit.texte(bas, sous, 15, { couleur = couleur, pos = D2(14, 36), dim = D(1, -28, 0, 20), coupe = true })
		if x.remise then
			local r = Kit.fond(b.o, D2(12, 12), D2(74, 30), C.Rouge, 0, { ZIndex = 4, Name = "Remise" })
			Kit.coins(r, 5)
			Kit.bord(r, C.OrClair, 1.4, 0)
			Kit.texte(r, `-{math.floor(x.remise * 100 + 0.5)} %`, 19, { titre = true, x = "c", dim = UDim2.fromScale(1, 1) })
		end
		local place = D(1, -14, 1, -20)
		local prix: any = nil
		local function poser(icone: string, texte: string, c: Color3)
			if prix then
				prix:Destroy()
			end
			prix = etiquette(b.o, icone, texte, c, place, V2(1, 1))
		end
		table.insert(peintres, function(p: any)
			if o and p.objets[x.objet] then
				poser("valide", "POSSÉDÉ", C.VertClair)
			elseif x.pass and p.premiums[tostring(s.numero)] then
				poser("valide", "PREMIUM", C.VertClair)
			elseif o and Butin.prix(x.objet) then
				local n, m = Butin.prix(x.objet)
				local k = MONNAIES[m :: string]
				poser(k[1], Kit.nombre(n :: number), k[2])
			else
				local q = if x.pass then s elseif pack then pack else o
				Achats.prix(q.produit, q.robux, function(n: number)
					poser("robux", Kit.nombre(n), C.Texte)
				end)
			end
		end)
	end
	return function(p: any)
		for _, f in peintres do
			f(p)
		end
	end
end

-------------------------------------------------------------- Or et cristaux
local function monnaie(parent: Frame)
	local z = Kit.defile(parent, D2(0, 0), UDim2.fromScale(1, 1))
	Kit.marges(z, 6, 6)
	Kit.neuf("UIGridLayout", z, { CellSize = D(0.2, -10, 0, 226), CellPadding = D2(12, 14), SortOrder = Enum.SortOrder.LayoutOrder })
	for i, p in Butin.Packs do
		local c = if p.or_ then C.Or else C.Cristal
		local b = Kit.bouton(z, { nom = p.id, style = "metal", rayon = 9, ordre = i, dim = UDim2.fromScale(1, 1), grossir = 1.03, action = function()
			Achats.robux(p.id, p.produit)
		end })
		local f = Kit.fond(b.o, D2(5, 5), D(1, -10, 1, -10), c, 0, { Name = "Fond" })
		Kit.coins(f, 6)
		Kit.bord(f, c, 1.4, 0.2)
		Kit.degrade(f, 90, ColorSequence.new(Color3.new(0.17, 0.17, 0.18), Color3.new(0.52, 0.52, 0.52)))
		Vignettes.pack(b.o, p, D2(8, 6), D(1, -16, 1, -112))
		Kit.texte(b.o, `+{Kit.nombre(p.or_ or p.cristaux)}`, 24, { titre = true, x = "c", couleur = c, pos = D(0, 8, 1, -108), dim = D(1, -16, 0, 30), contour = 0.6 })
		Kit.texte(b.o, p.nom, 14, { x = "c", pos = D(0, 8, 1, -78), dim = D(1, -16, 0, 20), coupe = true })
		local bas = Kit.fond(b.o, D(0, 12, 1, -12), D(1, -24, 0, 38), C.RougeSombre, 0, { AnchorPoint = V2(0, 1), Name = "Prix" })
		Kit.coins(bas, 6)
		Kit.bord(bas, C.Or, 1.4, 0.1)
		Kit.liste(bas, "x", 7, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
		Kit.icone(bas, "robux", 20, C.Texte, 1.8)
		local t = Kit.texte(bas, "", 19, { titre = true, auto = true, ordre = 2 })
		Achats.prix(p.produit, p.robux, function(n: number)
			t.Text = Kit.nombre(n)
		end)
	end
end

function Boutique.construire(parent: Frame): any
	local actuel = "une"
	local zones: { [string]: Frame } = {}
	local onglets: Kit.Onglets
	local vue: Catalogue.Vue
	local function montrer(nom: string)
		actuel = nom
		onglets.choisir(nom)
		for n, z in zones do
			z.Visible = n == (if TYPES[nom] then "catalogue" else nom)
		end
		if TYPES[nom] then
			vue.montrer(nom)
		end
	end
	onglets = Kit.onglets(parent, D2(0, 0), D(1, -230, 0, 42), ONGLETS, montrer, 15)
	-- La bourse du joueur, toujours visible en haut à droite.
	local bourse = Kit.cadre(parent, D(1, 0, 0, 2), D2(220, 36), { AnchorPoint = V2(1, 0), Name = "Bourse" })
	Kit.liste(bourse, "x", 14, { HorizontalAlignment = Enum.HorizontalAlignment.Right })
	local sommes: { [string]: any } = {}
	for i, m in { "or_", "cristaux" } do
		local f = Kit.cadre(bourse, nil, D2(0, 30), { AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = i })
		Kit.liste(f, "x", 6)
		Kit.icone(f, MONNAIES[m][1], 22, MONNAIES[m][2], 1.8)
		sommes[m] = Kit.texte(f, "0", 19, { titre = true, auto = true, ordre = 2 })
	end
	for _, n in { "une", "monnaie", "catalogue" } do
		zones[n] = Kit.cadre(parent, D2(0, 52), D(1, 0, 1, -52), { Name = n })
	end
	-- Ouvre la boutique sur un objet précis.
	local function aller(id: string)
		for n, types in TYPES do
			if table.find(types, Butin.Objets[id].type) then
				montrer(n)
				vue.choisir(id)
				return
			end
		end
	end
	local peindreUne = une(zones.une, aller, function()
		Contexte.dire("page", "passe")
	end)
	monnaie(zones.monnaie)
	vue = Catalogue.creer(zones.catalogue, {
		vide = "Rien à vendre avec ces filtres.",
		entrees = enVente,
		peindre = function(t, e, p): number
			local o = Butin.Objets[e.id]
			if o.type == "potion" then
				local n = p.potions[e.id] or 0
				t.nombre(if n > 0 then n else nil)
			elseif p.objets[e.id] then
				t.etat("POSSÉDÉ", "valide", C.VertClair)
				return 1
			end
			local n, m = Butin.prix(e.id)
			if n and m then
				t.etat(Kit.nombre(n), MONNAIES[m][1], MONNAIES[m][2])
			else
				Achats.prix(o.produit, o.robux, function(r: number)
					t.etat(Kit.nombre(r), "robux", C.Texte)
				end)
			end
			return 0
		end,
		detail = function(e, p): Catalogue.Detail
			local o = Butin.Objets[e.id]
			local a = o.type ~= "potion" and p.objets[e.id] == true
			local n, m, remise = Butin.prix(e.id)
			local action: Catalogue.Action
			if a then
				action = { nom = "Acheter", texte = "POSSÉDÉ", icone = "valide", style = "sombre", actif = false, action = function() end }
			elseif n and m then
				action = { nom = "Acheter", texte = Kit.nombre(n), icone = MONNAIES[m][1], couleurIcone = MONNAIES[m][2], style = "or_", actif = true, action = function()
					Confirmer.acheter(e.id)
				end }
			else
				action = { nom = "Acheter", texte = Kit.nombre(o.robux), icone = "robux", style = "rouge", actif = true, action = function()
					Achats.robux(e.id, o.produit)
				end }
			end
			local lignes = { Inventaire.effet(e.id) }
			if remise > 0 and not a then
				table.insert(lignes, 1, { "etoile", `À la une : -{math.floor(remise * 100 + 0.5)} %` })
			end
			return { texte = o.texte, lignes = lignes, actions = { action } }
		end,
	})
	local function peindre()
		local p = Contexte.profil
		if p then
			sommes.or_.Text, sommes.cristaux.Text = Kit.nombre(p.or_), Kit.nombre(p.cristaux)
			peindreUne(p)
			if parent.Visible and TYPES[actuel] then
				vue.peindre()
			end
		end
	end
	Contexte.sur("profil", peindre)
	Contexte.sur("image", function(dt: number)
		if Contexte.ecran == "menu" and Contexte.pageOuverte == "boutique" and TYPES[actuel] then
			vue.avancer(dt)
		end
	end)
	peindre()
	montrer("une")
	return {
		ouvrir = function()
			montrer(actuel)
		end,
		premier = function()
			return onglets.boutons[actuel].o
		end,
		montrer = montrer, aller = aller,
	}
end

return Boutique
