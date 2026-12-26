--!strict
-- Les petites fenêtres au centre : confirmer un achat, proposer un pack, expliquer une récompense, montrer les chances d'un coffre, et « Tu as gagné ».
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Butin = require(Vertige.Config.Boutique)
local Coffres = require(Vertige.Config.Coffres)
local Noms = require(Vertige.Config.Noms)
local Chances = require(Vertige.Commun.Chances)
local Reseau = require(Vertige.Commun.Reseau)
local Coffre3D = require(script.Parent.Coffre3D)
local Kit = require(script.Parent.Kit)
local Lots = require(script.Parent.Lots)
local Vignettes = require(script.Parent.Vignettes)
local Achats = require(script.Parent.Parent.Achats)
local Contexte = require(script.Parent.Parent.Contexte)
local Sons = require(script.Parent.Parent.Sons)
local C, T = Kit.C, Kit.T
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Confirmer = {}

local page: ScreenGui
local racine: Frame
local voile: TextButton
local boite: Kit.Fenetre? = nil
local avant: GuiObject? = nil
Confirmer.ouvert = false

local function fermer()
	Confirmer.ouvert = false
	page.Enabled = false
	if boite then
		boite.o:Destroy()
		boite = nil
	end
	Kit.viser(avant)
end
Confirmer.fermer = fermer
-- Ouvre une petite fenêtre : largeur, hauteur, titre, icône, et la couleur d'un onglet (Config/ThemeMenu). Renvoie la zone à remplir.
local function ouvrir(l: number, h: number, titre: string, icone: string, onglet: string): Frame
	if boite then
		boite.o:Destroy()
	end
	if not Confirmer.ouvert then
		avant = game:GetService("GuiService").SelectedObject
	end
	Confirmer.ouvert = true
	page.Enabled = true
	voile.BackgroundTransparency = 1
	Kit.anime(voile, { BackgroundTransparency = 0.4 }, 0.2)
	Kit.teindre(onglet)
	local haut = math.min(h, Kit.haut - 70)
	local b = Kit.fenetre(racine, "Boite", D(0.5, 0, 0.5, 18), D2(math.min(l, Kit.large - 40), haut), fermer, V2(0.5, 0.5))
	b.habiller(onglet, titre, icone)
	b.ouvrir()
	boite = b
	Kit.viser(b.fermer.o)
	return b.zone
end
-- Pour chaque monnaie : son icône, sa couleur, et son nom dans une phrase.
local MONNAIES = { or_ = { "or_", C.Or, "pièces" }, cristaux = { "cristal", C.Cristal, "cristaux" } } :: { [string]: { any } }
Confirmer.MONNAIES = MONNAIES

-- Confirme l'achat d'un objet contre des pièces ou des cristaux.
function Confirmer.acheter(id: string)
	local o = Butin.Objets[id]
	local prix, monnaie = Butin.prix(id)
	local demande = "acheter"
	if o.skin then
		-- Une offre du jour, ou n'importe quel skin dans les pays sans coffre : achat direct, à prix fixe.
		local direct, _, offre = Chances.direct(id, os.time())
		if offre or Contexte.profil and Contexte.profil.sansCoffre then
			prix, monnaie, demande = direct, "cristaux", "direct"
		end
	end
	if not prix or not monnaie then
		return
	end
	local a = Contexte.profil and Contexte.profil[monnaie] or 0
	if a < prix then
		Confirmer.manque(monnaie, prix - a)
		return
	end
	local b = ouvrir(480, 430, "ACHETER ?", "boutique", "boutique")
	local lot = { genre = "objet", id = id, rarete = o.rarete }
	local c = Kit.carte(b, D(0.5, 0, 0, 6), D2(170, 150), Butin.Couleurs[o.rarete], { rayon = 18, motif = true, props = { AnchorPoint = V2(0.5, 0) } })
	local im = Lots.image(c, lot, UDim2.fromScale(0.5, 0.5), D2(130, 130))
	im.AnchorPoint = V2(0.5, 0.5)
	Kit.texte(b, o.nom, 27, { x = "c", pos = D2(0, 164), dim = D(1, 0, 0, 34), coupe = true })
	Kit.texte(b, o.texte, 18, { x = "c", plis = true, couleur = C.TexteDoux, pos = D2(10, 198), dim = D(1, -20, 0, 44) })
	local m = MONNAIES[monnaie]
	Kit.texte(b, `Il te restera {Kit.nombre(a - prix)} {m[3]}.`, 17, { x = "c", pos = D2(0, 244), dim = D(1, 0, 0, 24) })
	Kit.bouton(b, { nom = "Annuler", texte = "NON", style = "rouge", taille = 24, rayon = 18, pos = D(0, 4, 1, -4), ancre = V2(0, 1), dim = D(0.36, -8, 0, 64), action = fermer })
	local oui = Kit.bouton(b, { nom = "Confirmer", texte = Kit.nombre(prix), icone = m[1], tailleIcone = 46, taille = 30, style = "vert", rayon = 18, pos = D(1, -4, 1, -4), ancre = V2(1, 1), dim = D(0.64, -8, 0, 64), action = function()
		fermer()
		Reseau.Demande:FireServer(demande, id)
	end })
	Kit.viser(oui.o)
end

-- Pas assez de monnaie : on propose le pack qui suffit.
function Confirmer.manque(monnaie: string, manque: number)
	local m = MONNAIES[monnaie]
	local pack = Achats.pack(monnaie, manque)
	local b = ouvrir(520, 420, if monnaie == "or_" then "PAS ASSEZ DE PIÈCES" else "PAS ASSEZ DE CRISTAUX", m[1], "boutique")
	Kit.texte(b, `Il te manque {Kit.nombre(manque)} {m[3]}. Tu en gagnes en mission, dans les quêtes et dans le pass. Ou prends ce pack :`, 19, { x = "c", plis = true, couleur = C.TexteDoux, pos = D2(10, 4), dim = D(1, -20, 0, 76) })
	local c = Kit.carte(b, D2(6, 88), D(1, -12, 0, 150), if monnaie == "or_" then T.Boutons.or_[1] else C.Bleu, { rayon = 20, motif = true, props = { ClipsDescendants = true } })
	Kit.rayons(c, 300, Kit.BLANC, 0.65, D(0, 82, 0.5, 0))
	Vignettes.pack(c, pack, D2(6, -4), D2(156, 156))
	Kit.texte(c, `+{Kit.nombre(pack[monnaie])}`, 50, { pos = D2(174, 28), dim = D(1, -180, 0, 60) })
	Kit.texte(c, m[3], 24, { pos = D2(176, 84), dim = D(1, -180, 0, 32) })
	Kit.bouton(b, { nom = "Annuler", texte = "PLUS TARD", style = "metal", taille = 21, rayon = 18, pos = D(0, 4, 1, -4), ancre = V2(0, 1), dim = D(0.42, -8, 0, 62), action = fermer })
	local oui = Kit.bouton(b, { nom = "Pack", texte = "", icone = "robux", taille = 28, style = "vert", rayon = 18, pos = D(1, -4, 1, -4), ancre = V2(1, 1), dim = D(0.58, -8, 0, 62), action = function()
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
	Lots.image(parent, lot, pos, dim).ZIndex = 2
	local g = lot.genre
	local couleur = Lots.couleur(lot)
	if g == "or_" then
		return `{Kit.nombre(lot.nombre)} pièces`, couleur
	elseif g == "cristaux" then
		return `{Kit.nombre(lot.nombre)} cristaux`, couleur
	elseif g == "xp" then
		return `{Kit.nombre(lot.nombre)} XP`, couleur
	end
	return Lots.nom(lot), couleur
end

-- Une ligne d'un objet possible : image, nom, rareté et chance.
local function ligne(z: Instance, i: number, lot: Lots.Lot, chance: number, deja: boolean)
	local couleur = Lots.couleur(lot)
	local c = Kit.carte(z, nil, D(1, -14, 0, 62), couleur, { rayon = 14, props = { LayoutOrder = i, Name = "Ligne" } })
	local im = Lots.image(c, lot, D2(34, 28), D2(52, 52))
	im.AnchorPoint = V2(0.5, 0.5)
	local nom = if lot.genre == "or_" then `{Kit.nombre(lot.nombre or 0)} pièces` elseif lot.genre == "cristaux" then `{Kit.nombre(lot.nombre or 0)} cristaux` else Lots.nom(lot)
	Kit.texte(c, nom, 20, { pos = D2(72, 5), dim = D(1, -196, 0, 28), coupe = true })
	Kit.texte(c, Noms.Raretes[lot.rarete or "commun"] .. (if deja then ", déjà à toi" else ""), 16, { couleur = couleur:Lerp(Kit.BLANC, 0.65), pos = D2(72, 32), dim = D(1, -196, 0, 22) })
	Kit.texte(c, Chances.ecrire(chance), 29, { x = "d", couleur = C.OrClair, pos = D(1, -14, 0, 0), ancre = V2(1, 0), dim = D(0, 130, 1, 0) }).Name = "Chance"
end
local function aDeja(lot: any): boolean
	local p = Contexte.profil
	local id = lot.id
	return p ~= nil and id ~= nil and (if lot.genre == "famille" then p.familles[id] == true elseif lot.genre == "serum" then (p.serums[id] or 0) > 0 elseif lot.genre == "potion" then false else p.objets[id] ~= nil)
end

-- Explique une récompense : à quoi elle sert, et tout ce qu'elle peut contenir avec la chance de chaque objet.
function Confirmer.expliquer(l: Chances.Ligne)
	local possibles = Chances.detail({ l })
	local plusieurs = l.ids ~= nil and #possibles > 0
	local b = ouvrir(600, if plusieurs then 330 + math.min(#possibles, 3) * 72 else 310, Kit.maj(if l.genre == "or_" or l.genre == "xp" or l.genre == "cristaux" then Lots.nom(l :: any) else `{Lots.nom(l :: any)} {Noms.Raretes[l.rarete]}`), "cadeau", "missions")
	local couleur = Lots.couleur(l :: any)
	local c = Kit.carte(b, D2(4, 4), D2(134, 134), couleur, { rayon = 18, motif = true })
	local im = Lots.image(c, l :: any, UDim2.fromScale(0.5, 0.5), D2(108, 108))
	im.AnchorPoint = V2(0.5, 0.5)
	Kit.texte(b, if l.chance >= 1 then "GARANTI À CHAQUE VICTOIRE" else `{Chances.ecrire(l.chance)} DE CHANCE À CHAQUE VICTOIRE`, 22, { couleur = if l.chance >= 1 then C.VertClair else C.OrClair, pos = D2(154, 2), dim = D(1, -160, 0, 32) })
	Kit.texte(b, Lots.AIDES[l.genre] or "", 18, { plis = true, y = "h", couleur = C.TexteDoux, pos = D2(154, 38), dim = D(1, -160, 0, 100) })
	if plusieurs then
		Kit.texte(b, if #possibles > 1 then "UN DE CEUX-LÀ, AU HASARD" else "CE QUE TU GAGNES", 18, { pos = D2(8, 148), dim = D(1, -16, 0, 26) })
		local z = Kit.defile(b, D2(0, 176), D(1, 0, 1, -176))
		Kit.liste(z, "y", 10)
		Kit.marges(z, 6, 4)
		for i, x in possibles do
			local lot = { genre = l.genre, rarete = l.rarete, id = x.id, nombre = l.nombre }
			ligne(z, i, lot, x.chance, aDeja(lot))
		end
	end
end

-- Ce que rapporte un skin de ce coffre s'il est déjà possédé, écrit avant l'achat.
local function doublons(id: string): string
	local l = {}
	local la: { [string]: boolean } = {}
	for _, x in Chances.coffre(id) do
		la[x.rarete] = la[x.rarete] or x.genre == "skin"
	end
	for _, r in Butin.Raretes do
		if Coffres.Doublon[r] and la[r] then
			table.insert(l, `{Noms.Raretes[r]} {Kit.nombre(Coffres.Doublon[r])}`)
		end
	end
	return table.concat(l, ", ")
end
-- Avant d'ouvrir un coffre : le prix, et ce qui se passe si le skin est déjà à toi.
function Confirmer.coffre(id: string)
	local coffre = Coffres.Liste[id]
	local m = MONNAIES[coffre.monnaie]
	local a = Contexte.profil and Contexte.profil[coffre.monnaie] or 0
	if a < coffre.prix then
		Confirmer.manque(coffre.monnaie, coffre.prix - a)
		return
	end
	local b = ouvrir(540, 420, "OUVRIR LE COFFRE ?", coffre.icone, "boutique")
	Kit.rayons(b, 260, C.OrClair, 0.55, D(0.5, 0, 0, 76))
	local vue = Coffre3D.creer(b, id, D(0.5, 0, 0, -16), D2(230, 176)) -- le vrai coffre, pas une image
	vue.o.AnchorPoint = V2(0.5, 0)
	Kit.texte(b, coffre.nom, 27, { x = "c", pos = D2(0, 150), dim = D(1, 0, 0, 34) })
	Kit.texte(b, `Skin déjà à toi ? Tu reçois des pièces à la place : {doublons(id)}.`, 17, { x = "c", plis = true, couleur = C.TexteDoux, pos = D2(10, 186), dim = D(1, -20, 0, 46) })
	Kit.bouton(b, { nom = "Annuler", texte = "NON", style = "rouge", taille = 24, rayon = 18, pos = D(0, 4, 1, -4), ancre = V2(0, 1), dim = D(0.36, -8, 0, 66), action = fermer })
	local oui = Kit.bouton(b, { nom = "Confirmer", texte = Kit.nombre(coffre.prix), icone = m[1], tailleIcone = 46, taille = 32, style = "vert", rayon = 18, pos = D(1, -4, 1, -4), ancre = V2(1, 1), dim = D(0.64, -8, 0, 66), action = function()
		fermer()
		Reseau.Demande:FireServer("coffre", id)
	end })
	Kit.viser(oui.o)
end

-- « Voir les chances » : tout ce qu'un coffre peut donner, avec la chance de chaque objet. Le total fait 100 %.
function Confirmer.chances(id: string)
	local coffre = Coffres.Liste[id]
	local b = ouvrir(660, 620, Kit.maj(coffre.nom), coffre.icone, "boutique")
	Kit.texte(b, "Un seul lot par coffre, tiré au sort par le serveur. Si tu as déjà le skin, tu reçois des pièces à la place.", 17, { x = "c", plis = true, couleur = C.TexteDoux, pos = D2(8, 0), dim = D(1, -16, 0, 44) })
	local z = Kit.defile(b, D2(0, 50), D(1, 0, 1, -92))
	Kit.liste(z, "y", 10)
	Kit.marges(z, 6, 4)
	local total = 0
	for i, x in Chances.detail(Chances.coffre(id)) do
		total += x.chance
		local lot = { genre = x.ligne.genre, rarete = x.ligne.rarete, id = x.id, nombre = x.ligne.nombre }
		ligne(z, i, lot, x.chance, aDeja(lot))
	end
	Kit.texte(b, `Total : {Chances.ecrire(total)}. Pièces pour un skin déjà à toi : {doublons(id)}.`, 15, { x = "c", plis = true, couleur = C.OrClair, pos = D(0, 4, 1, 0), ancre = V2(0, 1), dim = D(1, -8, 0, 40) })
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
	local b = ouvrir(math.max(460, 84 + colonnes * 174), 176 + rangs * 204, "TU AS GAGNÉ !", "cadeau", "resultats")
	Kit.rayons(b, 620, C.OrClair, 0.6, UDim2.fromScale(0.5, 0.4))
	local z = Kit.defile(b, D2(0, 0), D(1, 0, 1, -76))
	Kit.neuf("UIGridLayout", z, { CellSize = D2(160, 190), CellPadding = D2(12, 12), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center })
	Kit.marges(z, 6, 6)
	for i, l in liste do
		local c = Kit.cadre(z, nil, nil, { LayoutOrder = i, Name = "Lot" })
		local couleur = Lots.couleur(l)
		local f = Kit.carte(c, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), couleur, { rayon = 18, motif = true, props = { AnchorPoint = V2(0.5, 0.5), ClipsDescendants = true } })
		local nom = Confirmer.lot(f, l, D2(25, 10), D2(110, 110))
		Kit.texte(f, nom, 19, { x = "c", plis = true, pos = D(0, 6, 1, -64), dim = D(1, -12, 0, 58), z = 3 })
		if l.doublon then
			Kit.etiquette(f, `DÉJÀ À TOI : +{l.doublon}`, C.Contour, D(0.5, 0, 0, 16), nil, 14)
		elseif l.genre ~= "or_" and l.genre ~= "cristaux" and l.genre ~= "xp" then
			Kit.etiquette(f, "NOUVEAU", C.Rouge, D(0, 46, 0, 18), nil, 15, -8)
		end
		local zoom = Kit.neuf("UIScale", f, { Scale = 0.01 })
		task.delay(0.15 + i * 0.09, function()
			if f.Parent then
				Sons.jouer("ui_recompense", nil, 0.5, 0.9 + i * 0.05)
				Kit.anime(zoom, { Scale = 1 }, 0.32, Enum.EasingStyle.Back)
			end
		end)
	end
	Kit.confettis(b, 36)
	local ok = Kit.bouton(b, { nom = "Super", texte = "SUPER !", style = "vert", taille = 28, rayon = 20, relief = 8, pos = D(0.5, 0, 1, -2), ancre = V2(0.5, 1), dim = D2(260, 64), action = fermer })
	Kit.viser(ok.o)
end

function Confirmer.demarrer()
	page, racine = Kit.page("Confirmer", 60, false)
	voile = Kit.neuf("TextButton", racine, { Name = "Voile", Text = "", AutoButtonColor = false, Position = D(-0.5, 0, -0.5, 0), Size = UDim2.fromScale(2, 2), BackgroundColor3 = C.Contour, BackgroundTransparency = 0.4, Selectable = false })
	Contexte.sur("magasin_gain", function(lots: { any })
		if Contexte.ecran == "menu" then
			Confirmer.gains(lots)
		end
	end)
	Contexte.sur("magasin_code", function(reponse: string, lots: any)
		if reponse == "bon" and type(lots) == "table" then
			task.wait(0.7) -- le temps de voir les confettis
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
		Sons.jouer("ui_equiper")
		Contexte.dire("avis", `{Butin.Objets[id].nom} : c'est parti !`)
	end)
	Contexte.sur("magasin_potionFinie", function(quoi: string)
		Contexte.dire("avis", if quoi == "xp" then "Ta potion d'expérience est finie." else "Ta potion de pièces est finie.")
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
