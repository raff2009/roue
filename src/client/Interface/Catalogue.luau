--!strict
-- Une grille d'objets avec filtres et recherche, et la fiche de l'objet choisi à droite, en 3D.
-- Sert à l'inventaire et à la boutique.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Butin = require(Vertige.Config.Boutique)
local Noms = require(Vertige.Config.Noms)
local Kit = require(script.Parent.Kit)
local Vignettes = require(script.Parent.Vignettes)
local Apercu = require(script.Parent.Apercu)
local Contexte = require(script.Parent.Parent.Contexte)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Catalogue = {}

export type Entree = { id: string, serum: boolean?, nom: string, rarete: string }
export type Action = { nom: string, texte: string, style: string?, icone: string?, couleurIcone: Color3?, actif: boolean, action: () -> () }
export type Detail = { texte: string, lignes: { { any } }, actions: { Action } }
export type Reglages = {
	entrees: (string) -> { Entree }, -- les objets d'une catégorie
	peindre: (Vignettes.Tuile, Entree, any) -> number, -- habille la case ; renvoie sa place : 0 devant, 1 derrière
	detail: (Entree, any) -> Detail,
	vide: string, -- phrase quand rien ne correspond
}
export type Vue = { montrer: (string) -> (), peindre: () -> (), choisir: (string) -> (), avancer: (number) -> (), premier: () -> GuiObject?, choix: () -> string? }

local RANG: { [string]: number } = {}
for i, r in Butin.Raretes do
	RANG[r] = i
end
local SANS_ACCENT: { [string]: string } = { ["é"] = "e", ["è"] = "e", ["ê"] = "e", ["É"] = "e", ["à"] = "a", ["â"] = "a", ["î"] = "i", ["ô"] = "o", ["û"] = "u", ["ç"] = "c" }
-- Enlève majuscules et accents, pour que la recherche trouve « epee » dans « Épée ».
local function simple(t: string): string
	local r = string.lower(t)
	for a, b in SANS_ACCENT do
		r = string.gsub(r, a, b)
	end
	return r
end

function Catalogue.creer(parent: Frame, o: Reglages): Vue
	local LF = 300 -- largeur de la fiche
	local gauche = Kit.cadre(parent, nil, D(1, -LF - 14, 1, 0), { Name = "Gauche" })
	-- Filtres
	local barre = Kit.cadre(gauche, nil, D(1, 0, 0, 34), { Name = "Filtres" })
	Kit.liste(barre, "x", 5)
	local rarete: string? = nil
	local texte, categorie = "", ""
	local filtres: { [string]: Kit.Bouton } = {}
	local peindre: () -> ()
	for i, r in { "tout", table.unpack(Butin.Raretes) } do
		local b = Kit.bouton(barre, { nom = "Filtre_" .. r, texte = if r == "tout" then "TOUT" else nil, style = "metal", taille = 14, marge = 4, ordre = i, dim = D2(if r == "tout" then 54 else 32, 32), action = function()
			rarete = if r == "tout" or rarete == r then nil else r
			peindre()
		end })
		if r ~= "tout" then
			local p = Kit.fond(b.o, UDim2.fromScale(0.5, 0.5), D2(16, 16), Butin.Couleurs[r], 0, { AnchorPoint = V2(0.5, 0.5), Rotation = 45, Name = "Pierre" })
			Kit.coins(p, 3)
			Kit.bord(p, Kit.NOIR, 1.4, 0.3)
			Kit.degrade(p, 0, ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0.55, 0.55, 0.55)))
		end
		filtres[r] = b
	end
	local boite = Kit.fond(barre, nil, D2(178, 32), C.Noir, 0.25, { LayoutOrder = 9, Name = "Recherche" })
	Kit.coins(boite, 6)
	local bord = Kit.bord(boite, C.Bord, 1.3, 0.2)
	Kit.icone(boite, "loupe", 17, C.TexteDoux, 1.8, D(0, 9, 0.5, 0), V2(0, 0.5))
	local saisie = Kit.neuf("TextBox", boite, {
		Position = D2(34, 0), Size = D(1, -40, 1, 0), BackgroundTransparency = 1, FontFace = Kit.CORPS, TextSize = 16, TextColor3 = C.Texte, PlaceholderText = "Chercher…", PlaceholderColor3 = C.TexteDoux, Text = "", ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, ClipsDescendants = true,
	})
	saisie.Focused:Connect(function()
		bord.Color = C.Or
	end)
	saisie.FocusLost:Connect(function()
		bord.Color = C.Bord
	end)

	local z = Kit.defile(gauche, D2(0, 42), D(1, 0, 1, -42))
	Kit.marges(z, 5, 7)
	local grille = Kit.neuf("UIGridLayout", z, { CellSize = D2(132, 152), CellPadding = D2(10, 10), SortOrder = Enum.SortOrder.LayoutOrder })
	local rien = Kit.texte(gauche, o.vide, 16, { x = "c", plis = true, couleur = C.TexteDoux, pos = D(0.5, 0, 0.5, 0), ancre = V2(0.5, 0.5), dim = D2(320, 60) })
	rien.Visible = false

	-- La fiche
	local fiche = Kit.cadre(parent, D(1, 0, 0, 0), D(0, LF, 1, 0), { AnchorPoint = V2(1, 0), Name = "Fiche" })
	local socle = Kit.fond(fiche, nil, D(1, 0, 1, -206), C.Noir, 0.35, { Name = "Socle", ClipsDescendants = true })
	Kit.coins(socle, 7)
	Kit.bord(socle, C.Bord, 1.4, 0.2)
	local lueur = Kit.fond(socle, D(0, 0, 0.2, 0), D(1, 0, 0.8, 0), C.Or, 0, { Name = "Lueur" })
	Kit.fondu(lueur, 90, 1, 0.55)
	local vue = Apercu.creer(socle, D2(0, 0), UDim2.fromScale(1, 1))
	vue.o.ZIndex = 2
	local titre = Kit.texte(fiche, "", 20, { titre = true, pos = D(0, 2, 1, -200), dim = D(1, -4, 0, 26), coupe = true })
	titre.Name = "Titre"
	local rare = Kit.texte(fiche, "", 15, { pos = D(0, 2, 1, -175), dim = D(1, -4, 0, 20) })
	local papier = Kit.parchemin(fiche, D(0, 0, 1, -150), D(1, 0, 0, 92), { Name = "Papier" })
	local note = Kit.texte(papier, "", 15, { plis = true, y = "h", couleur = C.Encre, pos = D2(10, 7), dim = D(1, -20, 0, 38) })
	local lignes = Kit.cadre(papier, D(0, 10, 1, -6), D(1, -20, 0, 42), { AnchorPoint = V2(0, 1), Name = "Lignes" })
	Kit.liste(lignes, "y", 1, { VerticalAlignment = Enum.VerticalAlignment.Bottom })
	local bas = Kit.cadre(fiche, D(0, 0, 1, 0), D(1, 0, 0, 48), { AnchorPoint = V2(0, 1), Name = "Actions" })
	Kit.liste(bas, "x", 8)
	-- Sur un téléphone, la fiche se serre un peu.
	Kit.selonEcran(function()
		LF = if Kit.compact then 268 else 300
		gauche.Size, fiche.Size = D(1, -LF - 14, 1, 0), D(0, LF, 1, 0)
		grille.CellSize = if Kit.compact then D2(116, 134) else D2(132, 152)
	end)

	local tuiles: { [string]: { t: Vignettes.Tuile, e: Entree } } = {}
	local choisi: { [string]: string } = {} -- l'objet choisi dans chaque catégorie
	local signature = ""
	local function montrerFiche(p: any)
		local x = tuiles[choisi[categorie] or ""]
		fiche.Visible = x ~= nil
		if not x then
			vue.montrer(nil)
			return
		end
		local e = x.e
		vue.montrer(e.id, e.serum)
		local couleur = Butin.Couleurs[e.rarete]
		titre.Text, rare.Text, rare.TextColor3, lueur.BackgroundColor3 = e.nom, Noms.Raretes[e.rarete], couleur, couleur
		local d = o.detail(e, p)
		note.Text = d.texte
		-- On ne refait les boutons que si quelque chose a changé : le bouton visé à la manette ne saute pas.
		local s = e.id
		for _, a in d.actions do
			s ..= "|" .. a.nom .. a.texte .. tostring(a.actif)
		end
		for _, l in d.lignes do
			s ..= "|" .. l[2]
		end
		if s == signature then
			return
		end
		signature = s
		Kit.vider(lignes)
		for i, l in d.lignes do
			local r = Kit.cadre(lignes, nil, D(1, 0, 0, 20), { LayoutOrder = i })
			Kit.icone(r, l[1], 16, C.RougeSombre, 1.6, D(0, 0, 0.5, 0), V2(0, 0.5))
			Kit.texte(r, l[2], 14, { titre = true, couleur = C.Encre, pos = D2(23, 0), dim = D(1, -23, 1, 0), coupe = true })
		end
		Kit.vider(bas)
		for i, a in d.actions do
			local n = #d.actions
			local b = Kit.bouton(bas, { nom = a.nom, texte = a.texte, icone = a.icone, couleurIcone = a.couleurIcone, tailleIcone = 22, style = a.style, taille = if n > 1 then 16 else 19, marge = 4, ordre = i, dim = D(1 / n, if n > 1 then -4 else 0, 1, 0), action = a.action })
			b.activer(a.actif)
		end
	end
	function peindre()
		local p = Contexte.profil
		if not p or categorie == "" then
			return
		end
		for r, b in filtres do
			b.choisir(if r == "tout" then rarete == nil else rarete == r)
		end
		local ici: { [string]: boolean } = {}
		local premier: string?, placePremier = nil, 1e9
		for i, e in o.entrees(categorie) do
			local cle = (if e.serum then "serum_" else "") .. e.id
			local x = tuiles[cle]
			if not x then
				x = {
					e = e,
					t = Vignettes.tuile(z, e.id, { serum = e.serum, nom = e.nom, rarete = e.rarete, action = function()
						choisi[categorie] = cle
						peindre()
					end }),
				}
				tuiles[cle] = x
			end
			local place = o.peindre(x.t, e, p) * 10000 + (6 - RANG[e.rarete]) * 1000 + i
			local va = (rarete == nil or rarete == e.rarete) and (texte == "" or string.find(simple(e.nom), texte, 1, true) ~= nil)
			x.t.o.LayoutOrder = place
			ici[cle] = va
			if va and place < placePremier then
				premier, placePremier = cle, place
			end
		end
		for cle, x in tuiles do
			x.t.o.Visible = ici[cle] == true
		end
		if not ici[choisi[categorie] or ""] then
			choisi[categorie] = premier :: string
		end
		for cle, x in tuiles do
			x.t.choisir(cle == choisi[categorie])
		end
		rien.Visible = premier == nil
		montrerFiche(p)
	end
	saisie:GetPropertyChangedSignal("Text"):Connect(function()
		texte = simple(saisie.Text)
		peindre()
	end)
	return {
		montrer = function(nom: string)
			if categorie ~= nom then
				categorie, rarete = nom, nil
				saisie.Text = ""
				z.CanvasPosition = V2()
			end
			peindre()
		end,
		peindre = peindre, avancer = vue.avancer,
		choisir = function(cle: string)
			choisi[categorie] = cle
			peindre()
		end,
		choix = function()
			return choisi[categorie]
		end,
		premier = function(): GuiObject?
			local x = tuiles[choisi[categorie] or ""]
			return if x then x.t.o else saisie
		end,
	}
end

return Catalogue
