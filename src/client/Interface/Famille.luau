--!strict
-- L'onglet FAMILLE : ta famille en grand avec son blason et ses bonus, et toutes les autres avec leur rareté et la chance de les gagner.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Butin = require(Vertige.Config.Boutique)
local Familles = require(Vertige.Config.Familles)
local Missions = require(Vertige.Config.Missions)
local Noms = require(Vertige.Config.Noms)
local Chances = require(Vertige.Commun.Chances)
local Reseau = require(Vertige.Commun.Reseau)
local Kit = require(script.Parent.Kit)
local Lots = require(script.Parent.Lots)
local Contexte = require(script.Parent.Parent.Contexte)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Famille = {}

-- La chance de gagner cette famille dans une mission réussie de ce rang (la même liste que le serveur).
local function chance(id: string, rang: string): number
	for _, x in Chances.detail(Chances.mission(rang)) do
		if x.ligne.genre == "famille" and x.id == id then
			return x.chance
		end
	end
	return 0
end
-- Les bonus écrits, un par ligne : { icône, texte }.
local function bonus(id: string): { { string } }
	local r = {}
	for _, cle in Familles.OrdreBonus do
		local n = Familles.Liste[id].bonus[cle]
		if n then
			table.insert(r, { Familles.Bonus[cle].icone, (string.gsub(Familles.Bonus[cle].texte, "{n}", tostring(math.floor(n * 100 + 0.5)))) })
		end
	end
	return r
end
Famille.bonus = bonus

function Famille.construire(parent: Frame): any
	local choix: string? = nil
	-- À gauche : la famille choisie, en grand.
	local grand = Kit.carte(parent, nil, D(0, 380, 1, 0), C.Fond, { rayon = 20, motif = true, props = { Name = "Choisie" } })
	local contenu = Kit.cadre(grand, nil, nil, { Name = "Contenu", ZIndex = 2 })
	local bouton = Kit.bouton(grand, { nom = "Choisir", texte = "CHOISIR", style = "vert", taille = 26, rayon = 18, relief = 8, pos = D(0.5, 0, 1, -16), ancre = V2(0.5, 1), dim = D(1, -32, 0, 60), action = function()
		if choix then
			Reseau.Demande:FireServer("famille", choix)
		end
	end })
	bouton.o.ZIndex = 3
	-- À droite : toutes les familles.
	local liste = Kit.defile(parent, D2(394, 0), D(1, -394, 1, 0))
	liste.Name = "Liste"
	local grille = Kit.neuf("UIGridLayout", liste, { CellSize = D2(138, 190), CellPadding = D2(12, 12), SortOrder = Enum.SortOrder.LayoutOrder })
	Kit.marges(liste, 6, 6)
	local cartes: { [string]: any } = {}

	local function montrer()
		local p = Contexte.profil
		if not p then
			return
		end
		Kit.vider(contenu)
		local id = choix or p.famille
		local compact = Kit.compact
		if not id then
			-- Pas encore de famille : on dit comment en gagner une.
			Lots.blason(contenu, "brandt", D(0.5, 0, 0, 24), D2(140, 162), true).AnchorPoint = V2(0.5, 0)
			Kit.texte(contenu, "PAS ENCORE DE FAMILLE", 25, { x = "c", pos = D2(12, if compact then 190 else 206), dim = D(1, -24, 0, 34) })
			Kit.texte(contenu, "Réussis des missions : chaque victoire peut t'en donner une. Plus la mission est dure, plus la famille est rare.", 18, { x = "c", y = "h", plis = true, couleur = C.TexteDoux, pos = D2(22, if compact then 226 else 246), dim = D(1, -44, 0, 100) })
			bouton.o.Visible = false
			return
		end
		local f = Familles.Liste[id]
		local a = p.familles[id] == true
		local couleur = Butin.Couleurs[f.rarete]
		local h = if compact then 118 else 172
		if a and (f.rarete == "mythique" or f.rarete == "legendaire") then
			Kit.rayons(contenu, if compact then 240 else 330, C.OrClair, 0.5, D(0.5, 0, 0, 14 + h / 2))
		end
		local b = Lots.blason(contenu, id, D(0.5, 0, 0, 18), D2(h * 0.865, h), not a)
		b.AnchorPoint = V2(0.5, 0)
		if a then
			Kit.flotter(b, 4)
		end
		Kit.texte(contenu, Kit.maj(f.nom), if compact then 32 else 40, { x = "c", pos = D2(8, h + 20), dim = D(1, -16, 0, 46) })
		Kit.etiquette(contenu, Noms.Raretes[f.rarete], couleur, D(0.5, 0, 0, h + 78), nil, 18)
		if not compact then
			Kit.texte(contenu, f.texte, 16, { x = "c", plis = true, couleur = C.TexteDoux, pos = D2(20, h + 94), dim = D(1, -40, 0, 40) })
		end
		local y = h + (if compact then 98 else 140)
		for _, x in bonus(id) do
			local c = Kit.creux(contenu, D2(16, y), D(1, -32, 0, 36))
			Kit.icone(c, x[1], 34, nil, nil, D(0, 6, 0.5, 0), V2(0, 0.5))
			Kit.texte(c, x[2], 18, { pos = D2(48, 0), dim = D(1, -54, 1, 0), plis = true, couleur = if a then C.OrClair else C.TexteDoux })
			y += 42
		end
		bouton.o.Visible = true
		bouton.activer(a and p.famille ~= id)
		bouton.nommer(if p.famille == id then "TA FAMILLE" elseif a then "CHOISIR" else "À GAGNER EN MISSION")
	end

	local function peindre()
		local p = Contexte.profil
		if not p then
			return
		end
		for id, x in cartes do
			local a = p.familles[id] == true
			if x.a ~= a then
				x.a = a
				if x.blason then
					x.blason:Destroy()
				end
				x.blason = Lots.blason(x.b.plaque, id, D(0.5, 0, 0, 30), D2(78, 90), not a)
				x.blason.AnchorPoint = V2(0.5, 0)
				x.blason.ZIndex = 3
			end
			x.active.Visible = p.famille == id
			x.nouveau.mettre(p.nouveaux["famille_" .. id] == true)
			x.b.choisir((choix or p.famille) == id)
		end
		montrer()
	end
	-- Une carte par famille : blason, nom, rareté, et la chance dans la mission où elle tombe le plus.
	for i, id in Familles.Ordre do
		local f = Familles.Liste[id]
		local c = Butin.Couleurs[f.rarete]
		local b = Kit.bouton(liste, { nom = "Famille_" .. id, couleurs = { c, c:Lerp(Kit.BLANC, 0.2), c:Lerp(C.Contour, 0.45) }, rayon = 16, relief = 5, ordre = i, dim = UDim2.fromScale(1, 1), action = function()
			choix = id
			peindre()
		end })
		Kit.motif(b.plaque, 0.88, nil, 16)
		if f.rarete == "mythique" then
			Kit.rayons(b.plaque, 220, C.OrClair, 0.4, D(0.5, 0, 0, 74))
			b.plaque.ClipsDescendants = true
		end
		Kit.texte(b.plaque, Noms.Raretes[f.rarete], 16, { x = "c", pos = D2(2, 4), dim = D(1, -4, 0, 22), couleur = c:Lerp(Kit.BLANC, 0.6), z = 3 })
		Kit.texte(b.plaque, f.nom, 21, { x = "c", coupe = true, pos = D2(4, 121), dim = D(1, -8, 0, 26), z = 3 })
		local mieux, rang = 0, "A"
		for _, r in Missions.Ordre do
			local n = chance(id, r)
			if n > mieux then
				mieux, rang = n, r
			end
		end
		local pied = Kit.fond(b.plaque, D(0, 5, 1, -5), D(1, -10, 0, 30), C.Contour, 0.25, { AnchorPoint = V2(0, 1), ZIndex = 3 })
		Kit.coins(pied, 10)
		Kit.texte(pied, `{Chances.ecrire(mieux)} rang {rang}`, 17, { x = "c", dim = UDim2.fromScale(1, 1), couleur = C.OrClair })
		local active = Kit.etiquette(b.corps, "ACTIVE", C.Vert, D(0.5, 0, 0, 0), nil, 15, -3)
		active.Visible = false
		cartes[id] = { b = b, active = active, nouveau = Kit.pastille(b.corps, D(0, 10, 0, 6)) }
	end
	Kit.selonEcran(function()
		local g = if Kit.compact then 330 else 380
		grand.Size = D(0, g, 1, 0)
		liste.Position, liste.Size = D2(g + 14, 0), D(1, -g - 14, 1, 0)
		grille.CellSize = if Kit.compact then D2(128, 184) else D2(138, 190)
		montrer()
	end)
	Contexte.sur("profil", peindre)
	peindre()
	return {
		ouvrir = function()
			choix = nil
			peindre()
			Kit.cascade(liste)
		end,
		fermer = function()
			Reseau.Demande:FireServer("vu", "famille")
		end,
		premier = function(): GuiObject
			return cartes[Familles.Ordre[1]].b.o
		end,
	}
end

return Famille
