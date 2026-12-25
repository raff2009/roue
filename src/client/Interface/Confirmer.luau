--!strict
-- Les petites fenêtres au centre : confirmer un achat, proposer un pack, et « Tu as gagné ».
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Butin = require(Vertige.Config.Boutique)
local Noms = require(Vertige.Config.Noms)
local Reseau = require(Vertige.Commun.Reseau)
local Kit = require(script.Parent.Kit)
local Vignettes = require(script.Parent.Vignettes)
local Achats = require(script.Parent.Parent.Achats)
local Contexte = require(script.Parent.Parent.Contexte)
local Sons = require(script.Parent.Parent.Sons)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Confirmer = {}

local page: ScreenGui
local racine: Frame
local voile: TextButton
local boite: any
local avant: GuiObject? = nil
Confirmer.ouvert = false

local function fermer()
	Confirmer.ouvert = false
	page.Enabled = false
	if boite then
		boite:Destroy()
		boite = nil
	end
	Kit.viser(avant)
end
Confirmer.fermer = fermer
local function ouvrir(l: number, h: number, titre: string): any
	if boite then
		boite:Destroy()
	end
	if not Confirmer.ouvert then
		avant = game:GetService("GuiService").SelectedObject
	end
	Confirmer.ouvert = true
	page.Enabled = true
	voile.BackgroundTransparency = 1
	Kit.anime(voile, { BackgroundTransparency = 0.4 }, 0.2)
	boite = Kit.panneau(racine, UDim2.fromScale(0.5, 0.5), D2(l, math.min(h, Kit.haut - 24)), { Name = "Boite", AnchorPoint = V2(0.5, 0.5), Active = true })
	local zoom = Kit.neuf("UIScale", boite, { Scale = 0.86 })
	Kit.anime(zoom, { Scale = 1 }, 0.28, Enum.EasingStyle.Back)
	Kit.texte(boite, titre, 24, { titre = true, x = "c", pos = D2(20, 16), dim = D(1, -40, 0, 34), couleur = C.OrClair })
	Kit.separation(boite, 56, { BackgroundColor3 = C.Or })
	return boite
end
local MONNAIES = { or_ = { "or_", C.Or, "or" }, cristaux = { "cristal", C.Cristal, "cristaux" } } :: { [string]: { any } }
Confirmer.MONNAIES = MONNAIES

-- Confirme l'achat d'un objet contre de l'or ou des cristaux.
function Confirmer.acheter(id: string)
	local o = Butin.Objets[id]
	local prix, monnaie = Butin.prix(id)
	if not prix or not monnaie then
		return
	end
	local a = Contexte.profil and Contexte.profil[monnaie] or 0
	if a < prix then
		Confirmer.manque(monnaie, prix - a)
		return
	end
	local b = ouvrir(430, 384, "CONFIRMER L'ACHAT")
	local couleur = Butin.Couleurs[o.rarete]
	local cadre = Kit.fond(b, D(0.5, 0, 0, 70), D2(150, 150), couleur, 0.72, { AnchorPoint = V2(0.5, 0) })
	Kit.coins(cadre, 8)
	Kit.bord(cadre, couleur, 1.6, 0.1)
	Vignettes.objet(cadre, id, D2(4, 4), D(1, -8, 1, -8))
	Kit.texte(b, o.nom, 22, { titre = true, x = "c", pos = D2(20, 226), dim = D(1, -40, 0, 28), coupe = true })
	Kit.texte(b, Noms.Raretes[o.rarete], 15, { x = "c", couleur = couleur, pos = D2(20, 253), dim = D(1, -40, 0, 20) })
	local m = MONNAIES[monnaie]
	Kit.texte(b, `Il te restera {Kit.nombre(a - prix)} {m[3]}.`, 15, { x = "c", couleur = C.TexteDoux, pos = D2(20, 276), dim = D(1, -40, 0, 20) })
	Kit.bouton(b, { nom = "Annuler", texte = "ANNULER", pos = D(0, 20, 1, -20), ancre = V2(0, 1), dim = D(0.5, -26, 0, 48), action = fermer })
	local oui = Kit.bouton(b, { nom = "Confirmer", texte = Kit.nombre(prix), icone = m[1], couleurIcone = m[2], taille = 21, style = "or_", pos = D(1, -20, 1, -20), ancre = V2(1, 1), dim = D(0.5, -26, 0, 48), action = function()
		fermer()
		Reseau.Demande:FireServer("acheter", id)
	end })
	Kit.viser(oui.o)
end

-- Pas assez de monnaie : on propose le pack qui suffit.
function Confirmer.manque(monnaie: string, manque: number)
	local m = MONNAIES[monnaie]
	local pack = Achats.pack(monnaie, manque)
	local b = ouvrir(430, 352, if monnaie == "or_" then "IL TE MANQUE DE L'OR" else "IL TE MANQUE DES CRISTAUX")
	Kit.texte(b, `Encore {Kit.nombre(manque)} {m[3]}. Tu en gagnes en mission, dans les quêtes et dans le pass. Ou prends ce pack :`, 16, { x = "c", y = "h", plis = true, couleur = C.TexteDoux, pos = D2(26, 68), dim = D(1, -52, 0, 62) })
	local c = Kit.fond(b, D2(26, 138), D(1, -52, 0, 124), m[2], 0.82)
	Kit.coins(c, 8)
	Kit.bord(c, m[2], 1.4, 0.25)
	Vignettes.pack(c, pack, D2(8, 6), D2(130, 112))
	Kit.texte(c, pack.nom, 20, { titre = true, pos = D2(150, 26), dim = D(1, -160, 0, 28) })
	Kit.texte(c, `+{Kit.nombre(pack[monnaie])}`, 26, { titre = true, couleur = m[2], pos = D2(150, 56), dim = D(1, -160, 0, 34) })
	Kit.bouton(b, { nom = "Annuler", texte = "PLUS TARD", pos = D(0, 20, 1, -20), ancre = V2(0, 1), dim = D(0.5, -26, 0, 48), action = fermer })
	local oui = Kit.bouton(b, { nom = "Pack", texte = "", icone = "robux", taille = 21, style = "rouge", pos = D(1, -20, 1, -20), ancre = V2(1, 1), dim = D(0.5, -26, 0, 48), action = function()
		fermer()
		Achats.robux(pack.id, pack.produit)
	end })
	Achats.prix(pack.produit, pack.robux, function(n: number)
		oui.nommer(Kit.nombre(n))
	end)
	Kit.viser(oui.o)
end

-- L'image, le nom et la couleur d'un lot gagné. Sert aussi aux cartes de fin de mission et au pass.
function Confirmer.lot(parent: Instance, lot: any, pos: UDim2, dim: UDim2): (string, Color3)
	local couleur = Butin.Couleurs[lot.rarete or "commun"]
	local function icone(nom: string, c: Color3)
		local t = math.min(dim.X.Offset, dim.Y.Offset)
		t = if t > 0 then t * 0.62 else 60
		Kit.icone(parent, nom, t, c, nil, pos + D(dim.X.Scale / 2, dim.X.Offset / 2, dim.Y.Scale / 2, dim.Y.Offset / 2), V2(0.5, 0.5))
	end
	if lot.genre == "objet" then
		Vignettes.objet(parent, lot.id, pos, dim)
		return Butin.Objets[lot.id].nom, couleur
	elseif lot.genre == "serum" then
		Vignettes.serum(parent, lot.id, pos, dim)
		return "Sérum : " .. Noms.Titans[lot.id].nom, couleur
	elseif lot.genre == "or_" then
		icone("or_", C.Or)
		return `{Kit.nombre(lot.nombre)} or`, C.Or
	elseif lot.genre == "cristaux" then
		icone("cristal", C.Cristal)
		return `{Kit.nombre(lot.nombre)} cristaux`, C.Cristal
	elseif lot.genre == "xp" then
		icone("xp", C.OrClair)
		return `{Kit.nombre(lot.nombre)} XP`, C.OrClair
	end
	icone("passe", C.Or)
	return "Pass Premium débloqué", C.Or
end

-- « Tu as gagné » : les lots arrivent un par un.
function Confirmer.gains(lots: { any })
	if #lots == 0 then
		return
	end
	-- Beaucoup de petites sommes d'un coup (pass, « Tout récupérer ») : on les additionne.
	local somme: { [string]: any } = {}
	local liste = {}
	for _, l in lots do
		if l.genre == "or_" or l.genre == "cristaux" or l.genre == "xp" then
			local s = somme[l.genre]
			if s then
				s.nombre += l.nombre
			else
				s = table.clone(l)
				somme[l.genre] = s
				table.insert(liste, s)
			end
		else
			table.insert(liste, l)
		end
	end
	local colonnes = math.min(#liste, 5)
	local rangs = math.min(2, math.ceil(#liste / 5))
	local b = ouvrir(math.max(360, 60 + colonnes * 146), 150 + rangs * 176, "TU AS GAGNÉ")
	local z = Kit.defile(b, D2(20, 70), D(1, -40, 1, -146))
	Kit.neuf("UIGridLayout", z, { CellSize = D2(136, 166), CellPadding = D2(10, 10), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center })
	for i, l in liste do
		local c = Kit.cadre(z, nil, nil, { LayoutOrder = i, Name = "Lot" })
		local f = Kit.fond(c, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), C.FondClair, 0, { AnchorPoint = V2(0.5, 0.5) })
		Kit.coins(f, 7)
		local nom, couleur = Confirmer.lot(f, l, D2(10, 8), D2(116, 104))
		Kit.bord(f, couleur, 2, 0.1)
		Kit.degrade(f, 90, ColorSequence.new(Color3.new(0.7, 0.7, 0.7), couleur:Lerp(Color3.new(1, 1, 1), 0.2)))
		Kit.texte(f, nom, 15, { titre = true, x = "c", plis = true, pos = D(0, 6, 1, -50), dim = D(1, -12, 0, 42) })
		if l.doublon then
			local d = Kit.fond(f, D2(6, 6), D2(0, 20), C.Noir, 0.2, { AutomaticSize = Enum.AutomaticSize.X, ZIndex = 3 })
			Kit.coins(d, 4)
			Kit.marges(d, 6, 0)
			Kit.texte(d, `Déjà à toi : +{l.doublon} or`, 12, { auto = true, couleur = C.Or }).Size = D2(0, 20)
		end
		local zoom = Kit.neuf("UIScale", f, { Scale = 0.01 })
		task.delay(0.15 + i * 0.09, function()
			if f.Parent then
				Sons.jouer("ui_recompense", nil, 0.5, 0.9 + i * 0.05)
				Kit.anime(zoom, { Scale = 1 }, 0.32, Enum.EasingStyle.Back)
			end
		end)
	end
	local ok = Kit.bouton(b, { nom = "Super", texte = "SUPER !", style = "or_", taille = 20, pos = D(0.5, 0, 1, -18), ancre = V2(0.5, 1), dim = D2(200, 48), action = fermer })
	Kit.viser(ok.o)
end

function Confirmer.demarrer()
	page, racine = Kit.page("Confirmer", 60, false)
	voile = Kit.neuf("TextButton", racine, { Name = "Voile", Text = "", AutoButtonColor = false, Position = D(-0.5, 0, -0.5, 0), Size = UDim2.fromScale(2, 2), BackgroundColor3 = Kit.NOIR, BackgroundTransparency = 0.4, Selectable = false })
	Contexte.sur("magasin_gain", function(lots: { any })
		if Contexte.ecran == "menu" then
			Confirmer.gains(lots)
		end
	end)
	Contexte.sur("magasin_manque", function(monnaie: string, n: number)
		Confirmer.manque(monnaie, n)
	end)
	Contexte.sur("magasin_refus", function(texte: string)
		Contexte.dire("avis", texte)
	end)
	Contexte.sur("magasin_potion", function(id: string)
		Sons.jouer("ui_recompense")
		Contexte.dire("avis", `{Butin.Objets[id].nom} : c'est parti !`)
	end)
	Contexte.sur("magasin_potionFinie", function(quoi: string)
		Contexte.dire("avis", if quoi == "xp" then "Ta potion d'expérience est finie." else "Ta potion d'or est finie.")
	end)
	Contexte.sur("ecran", function(nom: string)
		if nom ~= "menu" and Confirmer.ouvert then
			fermer()
		end
	end)
	Contexte.sur("appui", function(action: string)
		if action == "retour" and Confirmer.ouvert then
			fermer()
		end
	end)
end

return Confirmer
