--!strict
-- L'inventaire : les quatre catégories de skins (titans, lames, équipement, sacs à dos), puis le matériel, les potions et les sérums.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Noms = require(Vertige.Config.Noms)
local Butin = require(Vertige.Config.Boutique)
local Formes = require(Vertige.Config.Formes)
local Reseau = require(Vertige.Commun.Reseau)
local Kit = require(script.Parent.Kit)
local Catalogue = require(script.Parent.Catalogue)
local Contexte = require(script.Parent.Parent.Contexte)
local C = Kit.C
local D2, D = UDim2.fromOffset, UDim2.new
local Inventaire = {}

Inventaire.EFFETS = { lames = "de solidité", reservoir = "de gaz", bobine = "de portée des câbles" }
-- Les catégories et les types d'objets qu'elles rangent.
Inventaire.CATEGORIES = {
	{ "titans", "TITANS", "titan", { "skin_titan" } }, { "lames", "LAMES", "lames", { "skin_lames" } }, { "equipement", "ÉQUIPEMENT", "bobine", { "skin_equipement" } }, { "sacs", "SACS À DOS", "cape", { "skin_sac" } },
	{ "materiel", "MATÉRIEL", "bobine", { "lames", "reservoir", "bobine" } }, { "potions", "POTIONS", "potion", { "potion" } }, { "serums", "SÉRUMS", "serum", {} },
} :: { { any } }

-- Tous les objets d'une liste de types, toujours dans le même ordre.
local ranges: { [any]: { Catalogue.Entree } } = {}
function Inventaire.entrees(types: { string }): { Catalogue.Entree }
	local r = ranges[types]
	if not r then
		local l: { Catalogue.Entree } = {}
		for id, o in Butin.Objets do
			if table.find(types, o.type) then
				table.insert(l, { id = id, nom = o.nom, rarete = o.rarete })
			end
		end
		table.sort(l, function(a, b)
			local x, y = Butin.Objets[a.id], Butin.Objets[b.id]
			local i, j = table.find(types, x.type) :: number, table.find(types, y.type) :: number
			return if i ~= j then i < j else a.id < b.id
		end)
		ranges[types], r = l, l
	end
	return r
end
-- Ce qu'un objet fait, en quelques mots.
function Inventaire.effet(id: string): { any }
	local o = Butin.Objets[id]
	if o.effet then
		return { "valide", `+{math.floor(o.effet * 100 + 0.5)} % {Inventaire.EFFETS[o.type]}` }
	elseif o.type == "potion" then
		return { "temps", `{o.minutes} min de jeu, durées additionnées` }
	elseif o.type == "skin_titan" then
		return { "titan", if o.titan then "Pour le " .. Noms.Titans[o.titan].nom else "Pour tous tes titans" }
	end
	return { "diamant", "Apparence seulement, aucun bonus" }
end

local function serums(): { Catalogue.Entree }
	local l: { Catalogue.Entree } = {}
	for _, id in Formes.Ordre do
		table.insert(l, { id = id, serum = true, nom = Noms.Titans[id].nom, rarete = Formes.Formes[id].rarete })
	end
	return l
end
local LISTESERUMS = serums()

function Inventaire.construire(parent: Frame): any
	local actuel = "titans"
	local types: { [string]: { string } } = {}
	local liste: { { any } } = {}
	for _, x in Inventaire.CATEGORIES do
		types[x[1]] = x[4]
		table.insert(liste, { x[1], x[2], x[3] })
	end
	local vue: Catalogue.Vue
	local onglets: Kit.Onglets
	local pastilles: { [string]: Kit.Pastille } = {}
	local function montrer(nom: string)
		actuel = nom
		onglets.choisir(nom)
		vue.montrer(nom)
	end
	onglets = Kit.onglets(parent, D2(0, 0), D(1, 0, 0, 42), liste, montrer, 15)
	for n, b in onglets.boutons do
		pastilles[n] = Kit.pastille(b.o)
	end
	local zone = Kit.cadre(parent, D2(0, 52), D(1, 0, 1, -52), { Name = "Zone" })
	vue = Catalogue.creer(zone, {
		vide = "Rien ici pour l'instant.",
		entrees = function(nom: string)
			return if nom == "serums" then LISTESERUMS else Inventaire.entrees(types[nom])
		end,
		peindre = function(t, e, p): number
			if e.serum then
				local n = p.serums[e.id]
				local a = n ~= nil and Formes.Formes[e.id].modele ~= nil
				t.voiler(not a)
				t.nombre(if n and n > 0 then n else nil)
				if a and p.serum == e.id then
					t.etat("ÉQUIPÉ", "valide", C.VertClair)
				else
					t.etat()
				end
				return if a then 0 else 1
			end
			local o = Butin.Objets[e.id]
			t.nouveau(p.nouveaux[e.id] == true)
			if o.type == "potion" then
				local n = p.potions[e.id] or 0
				t.voiler(n == 0)
				t.nombre(if n > 0 then n else nil)
				return if n > 0 then 0 else 1
			end
			local a = p.objets[e.id] == true
			t.voiler(not a)
			if a and p.equipe[Butin.place(e.id)] == e.id then
				t.etat("ÉQUIPÉ", "valide", C.VertClair)
			else
				t.etat()
			end
			return if a then 0 else 1
		end,
		detail = function(e, p): Catalogue.Detail
			if e.serum then
				local n = p.serums[e.id]
				local a, porte = n ~= nil, p.serum == e.id
				local T = Noms.Titans[e.id]
				return {
					texte = `{T.fort}. {T.faible}.`,
					lignes = { { "poings", `{T.A}, {T.E}` }, { "rage", T.R } },
					actions = { { nom = "Equiper", texte = if porte then "ÉQUIPÉ" elseif a then "ÉQUIPER" else "À GAGNER EN MISSION OU EN RAID", style = if a and not porte then "vert" else "sombre", actif = a and not porte, action = function()
						Reseau.Demande:FireServer("serum", e.id)
					end } },
				}
			end
			local o = Butin.Objets[e.id]
			local place = Butin.place(e.id)
			local a, porte = p.objets[e.id] == true, p.equipe[place] == e.id
			local actions: { Catalogue.Action }
			if o.type == "potion" then
				local n = p.potions[e.id] or 0
				actions = { { nom = "Utiliser", texte = if n > 0 then "BOIRE" else "AUCUNE POTION", icone = if n > 0 then "potion" else nil, style = if n > 0 then "vert" else "sombre", actif = n > 0, action = function()
					Reseau.Demande:FireServer("utiliser", e.id)
				end } }
			elseif not a then
				local enVente = Butin.prix(e.id) ~= nil or o.produit ~= nil
				actions = { if enVente
					then { nom = "Voir", texte = "VOIR EN BOUTIQUE", icone = "boutique", style = "sombre", actif = true, action = function()
						Contexte.dire("boutique", e.id)
					end }
					else { nom = "Voir", texte = if o.exclusif then "DANS LE PASS DE COMBAT" else "À GAGNER EN MISSION", style = "sombre", actif = false, action = function() end } }
			else
				local fixe = place == "lames" -- on en porte toujours une
				actions = { { nom = "Equiper", texte = if not porte then "ÉQUIPER" elseif fixe then "ÉQUIPÉ" else "RETIRER", style = if porte then "sombre" else "vert", actif = not (porte and fixe), action = function()
					Reseau.Demande:FireServer("equiper", e.id)
				end } }
			end
			return { texte = o.texte, lignes = { Inventaire.effet(e.id) }, actions = actions }
		end,
	})
	local function peindre()
		local p = Contexte.profil
		if not p then
			return
		end
		for n, x in pastilles do
			local k = 0
			for id in p.nouveaux do
				local o = Butin.Objets[id]
				if o and table.find(types[n], o.type) then
					k += 1
				end
			end
			x.mettre(k)
		end
		if parent.Visible then
			vue.peindre()
		end
	end
	Contexte.sur("profil", peindre)
	Contexte.sur("image", function(dt: number)
		if Contexte.ecran == "menu" and parent.Visible and Contexte.pageOuverte == "inventaire" then
			vue.avancer(dt)
		end
	end)
	montrer("titans")
	return {
		ouvrir = function()
			montrer(actuel)
		end,
		fermer = function() -- il a tout vu : plus de pastille
			if Contexte.profil and next(Contexte.profil.nouveaux) then
				Reseau.Demande:FireServer("vu")
			end
		end,
		premier = vue.premier, montrer = montrer, vue = vue,
	}
end

return Inventaire
