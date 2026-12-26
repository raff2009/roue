--!strict
-- Une grille de cartes à gauche, et à droite l'objet choisi en grand, en 3D, avec son gros bouton. Sert à l'inventaire.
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
export type Action = { nom: string, texte: string, style: string?, icone: string?, actif: boolean, action: () -> () }
export type Detail = { texte: string, lignes: { { any } }, action: Action }
export type Reglages = {
	entrees: (string) -> { Entree }, -- les objets d'une catégorie
	peindre: (Vignettes.Tuile, Entree, any) -> number, -- habille la carte ; renvoie sa place : 0 devant, 1 derrière
	detail: (Entree, any) -> Detail,
	vide: { [string]: { string } }, -- par catégorie : icône, titre et phrase quand il n'y a rien
}
export type Vue = { montrer: (string) -> (), peindre: () -> (), choisir: (string) -> (), avancer: (number) -> (), premier: () -> GuiObject?, choix: () -> string? }

local RANG: { [string]: number } = {}
for i, r in Butin.Raretes do
	RANG[r] = i
end

function Catalogue.creer(parent: Frame, o: Reglages): Vue
	local categorie = ""
	local z = Kit.defile(parent, D2(0, 0), D(1, -430, 1, 0))
	z.Name = "Cartes"
	Kit.marges(z, 6, 8)
	local grille = Kit.neuf("UIGridLayout", z, { CellSize = D2(150, 176), CellPadding = D2(12, 14), SortOrder = Enum.SortOrder.LayoutOrder })

	-- L'objet choisi, en très grand, sur une carte de sa couleur.
	local fiche = Kit.carte(parent, D(1, -4, 0, 4), D(0, 410, 1, -8), C.Fond, { rayon = 24, contour = 5, props = { AnchorPoint = V2(1, 0), Name = "Fiche", ClipsDescendants = true } })
	local rayons = Kit.rayons(fiche, 620, Kit.BLANC, 0.72, UDim2.fromScale(0.5, 0.3))
	Kit.motif(fiche, 0.92, nil, 24)
	local vue = Apercu.creer(fiche, D2(4, 4), D(1, -8, 1, -210))
	vue.o.ZIndex = 2
	local bas = Kit.fond(fiche, D(0, 0, 1, 0), D(1, 0, 0, 206), C.Contour, 0.35, { AnchorPoint = V2(0, 1), Name = "Bas", ZIndex = 3 })
	Kit.coins(bas, 24)
	local titre = Kit.texte(bas, "", 29, { x = "c", pos = D2(10, 8), dim = D(1, -20, 0, 36), coupe = true })
	titre.Name = "Titre"
	local rare = Kit.texte(bas, "", 19, { x = "c", pos = D2(10, 42), dim = D(1, -20, 0, 24) })
	local note = Kit.texte(bas, "", 17, { x = "c", plis = true, pos = D2(14, 66), dim = D(1, -28, 0, 42) })
	local effet = Kit.texte(bas, "", 17, { x = "c", couleur = C.OrClair, pos = D2(10, 106), dim = D(1, -20, 0, 24), coupe = true })
	local zoneBouton = Kit.cadre(bas, D(0, 12, 1, -12), D(1, -24, 0, 62), { AnchorPoint = V2(0, 1), Name = "Action" })
	local rien: any = nil
	Kit.selonEcran(function()
		local compact = Kit.compact
		local l, h = if compact then 330 else 410, if compact then 150 else 206
		z.Size, fiche.Size = D(1, -l - 20, 1, 0), D(0, l, 1, -8)
		vue.o.Size = D(1, -8, 1, -h - 4)
		bas.Size = D(1, 0, 0, h)
		titre.TextSize, rare.TextSize = if compact then 21 else 29, if compact then 15 else 19
		titre.Position, titre.Size = D2(10, if compact then 3 else 8), D(1, -20, 0, if compact then 28 else 36)
		rare.Position = D2(10, if compact then 27 else 42)
		note.Position, note.Size, note.TextSize = D2(12, if compact then 48 else 66), D(1, -24, 0, if compact then 34 else 42), if compact then 14 else 17
		effet.Visible = not compact
		zoneBouton.Size, zoneBouton.Position = D(1, -24, 0, if compact then 54 else 62), D(0, 12, 1, if compact then -8 else -12)
		local n = if compact then 5 else 4 -- cartes par ligne
		grille.CellSize = D(1 / n, -12, 0, if compact then 146 else 180)
	end)

	local tuiles: { [string]: { t: Vignettes.Tuile, e: Entree } } = {}
	local choisi: { [string]: string } = {} -- l'objet choisi dans chaque catégorie
	local signature = ""
	local peindre: () -> ()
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
		fiche.BackgroundColor3 = couleur:Lerp(C.Contour, 0.12)
		rayons.ImageColor3 = couleur:Lerp(Kit.BLANC, 0.55)
		titre.Text, rare.Text, rare.TextColor3 = e.nom, Noms.Raretes[e.rarete], couleur:Lerp(Kit.BLANC, 0.45)
		local d = o.detail(e, p)
		note.Text = d.texte
		local l = {}
		for _, k in d.lignes do
			table.insert(l, k[2])
		end
		effet.Text = table.concat(l, ". ")
		-- On ne refait le bouton que si quelque chose a changé : le bouton visé à la manette ne saute pas.
		local a = d.action
		local s = `{e.id}|{a.nom}|{a.texte}|{a.actif}`
		if s == signature then
			return
		end
		signature = s
		Kit.vider(zoneBouton)
		local b = Kit.bouton(zoneBouton, { nom = a.nom, texte = a.texte, icone = a.icone, tailleIcone = 40, style = a.style or "vert", taille = if #a.texte > 14 then (if Kit.compact then 17 else 21) else (if Kit.compact then 26 else 31), marge = 6, rayon = 18, relief = 8, contour = 4.6, dim = UDim2.fromScale(1, 1), action = a.action })
		b.activer(a.actif)
	end
	function peindre()
		local p = Contexte.profil
		if not p or categorie == "" then
			return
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
			x.t.o.LayoutOrder = place
			ici[cle] = true
			if place < placePremier then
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
		if rien then
			rien:Destroy()
			rien = nil
		end
		if not premier then
			local v = o.vide[categorie] or { "vide", "RIEN POUR L'INSTANT", "" }
			rien = Kit.rien(parent, v[1], v[2], v[3])
		end
		montrerFiche(p)
	end
	return {
		montrer = function(nom: string)
			local change = categorie ~= nom
			if change then
				categorie = nom
				z.CanvasPosition = V2()
			end
			peindre()
			if change then
				Kit.cascade(z)
			end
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
			return if x then x.t.o else nil
		end,
	}
end

return Catalogue
