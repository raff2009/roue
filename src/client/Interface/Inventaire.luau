--!strict
-- L'inventaire : les titans et leurs capacités (Pouvoirs), les quatre catégories de skins (titans, lames, équipement, sacs à dos), puis le matériel, les potions et les sérums.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Noms = require(Vertige.Config.Noms)
local Butin = require(Vertige.Config.Boutique)
local Formes = require(Vertige.Config.Formes)
local Reseau = require(Vertige.Commun.Reseau)
local Kit = require(script.Parent.Kit)
local Catalogue = require(script.Parent.Catalogue)
local Pouvoirs = require(script.Parent.Pouvoirs)
local Contexte = require(script.Parent.Parent.Contexte)
local C = Kit.C
local D2, D = UDim2.fromOffset, UDim2.new
local Inventaire = {}

Inventaire.EFFETS = { lames = "de solidité", reservoir = "de gaz", bobine = "de portée des câbles" }
-- Ce qu'on lit quand une catégorie est vide : icône, titre, phrase.
local VIDES: { [string]: { string } } = {
	titans = { "titan", "BIENTÔT", "Les skins de titans arrivent." }, lames = { "lames", "BIENTÔT", "Les skins de lames arrivent." },
	equipement = { "equipement", "BIENTÔT", "Les skins d'équipement arrivent." }, sacs = { "sac", "BIENTÔT", "Les sacs à dos arrivent. Ils se porteront par-dessus ton équipement." },
}
-- Les catégories et les types d'objets qu'elles rangent.
Inventaire.CATEGORIES = {
	{ "capacites", "TITANS", "poings", {} }, { "titans", "SKINS", "titan", { "skin_titan" } }, { "lames", "LAMES", "lames", { "skin_lames" } }, { "equipement", "ÉQUIPEMENT", "equipement", { "skin_equipement" } }, { "sacs", "SACS", "sac", { "skin_sac" } },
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
	return { "etoile", "Apparence seulement, aucun bonus" }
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
	local actuel = "capacites"
	local types: { [string]: { string } } = {}
	local liste: { { any } } = {}
	for _, x in Inventaire.CATEGORIES do
		types[x[1]] = x[4]
		table.insert(liste, { x[1], x[2], x[3] })
	end
	local vue: Catalogue.Vue
	local pouvoirs: any
	local onglets: Kit.Onglets
	local pastilles: { [string]: Kit.Pastille } = {}
	local function montrer(nom: string)
		actuel = nom
		onglets.choisir(nom)
		local cap = nom == "capacites"
		pouvoirs.zone.Visible, pouvoirs.liste.Visible = cap, not cap
		if cap then
			pouvoirs.vue.ouvrir()
		else
			pouvoirs.vue.fermer()
			vue.montrer(nom)
		end
	end
	onglets = Kit.onglets(parent, D2(4, 0), D(1, -8, 0, 46), liste, montrer, 17)
	for n, b in onglets.boutons do
		pastilles[n] = Kit.pastille(b.corps)
	end
	local zone = Kit.cadre(parent, D2(0, 56), D(1, 0, 1, -56), { Name = "Zone" })
	local zoneCap = Kit.cadre(parent, D2(0, 56), D(1, 0, 1, -56), { Name = "Pouvoirs" })
	pouvoirs = { zone = zoneCap, liste = zone, vue = Pouvoirs.construire(zoneCap) }
	vue = Catalogue.creer(zone, {
		vide = VIDES,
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
					lignes = { { "eclair", `{T.A}, {T.E}, {T.R}` } },
					action = { nom = "Equiper", texte = if porte then "ÉQUIPÉ" elseif a then "ÉQUIPER" else "À GAGNER EN MISSION OU EN RAID", icone = if porte then "valide" else nil, style = "vert", actif = a and not porte, action = function()
						Reseau.Demande:FireServer("serum", e.id)
					end },
				}
			end
			local o = Butin.Objets[e.id]
			local place = Butin.place(e.id)
			local a, porte = p.objets[e.id] == true, p.equipe[place] == e.id
			local action: Catalogue.Action
			if o.type == "potion" then
				local n = p.potions[e.id] or 0
				if n > 0 then
					action = { nom = "Utiliser", texte = "BOIRE", icone = "potion", style = "vert", actif = true, action = function()
						Reseau.Demande:FireServer("utiliser", e.id)
					end }
				else
					action = { nom = "Voir", texte = "EN ACHETER", icone = "boutique", style = "or_", actif = true, action = function()
						Contexte.dire("boutique", e.id)
					end }
				end
			elseif a then
				local fixe = place == "lames" -- on en porte toujours une
				action = { nom = "Equiper", texte = if not porte then "ÉQUIPER" elseif fixe then "ÉQUIPÉ" else "RETIRER", icone = if porte then "valide" else nil, style = if porte then "bleu" else "vert", actif = not (porte and fixe), action = function()
					Reseau.Demande:FireServer("equiper", e.id)
				end }
			elseif o.skin and not o.exclusif then
				action = { nom = "Voir", texte = "DANS LES COFFRES", icone = "coffre2", style = "or_", actif = true, action = function()
					Contexte.dire("boutique", "coffres")
				end }
			else
				action = { nom = "Voir", texte = if o.exclusif then "DANS LE PASS DE COMBAT" else "À GAGNER EN MISSION", style = "metal", actif = false, action = function() end }
			end
			return { texte = o.texte, lignes = { Inventaire.effet(e.id) }, action = action }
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
		if parent.Visible and actuel ~= "capacites" then
			vue.peindre()
		end
	end
	Contexte.sur("profil", peindre)
	Contexte.sur("image", function(dt: number)
		if Contexte.ecran == "menu" and parent.Visible and Contexte.pageOuverte == "inventaire" and actuel ~= "capacites" then
			vue.avancer(dt)
		end
	end)
	montrer("capacites")
	return {
		ouvrir = function()
			montrer(actuel)
		end,
		fermer = function() -- il a tout vu : plus de pastille
			pouvoirs.vue.fermer()
			if Contexte.profil and next(Contexte.profil.nouveaux) then
				Reseau.Demande:FireServer("vu")
			end
		end,
		premier = function(): GuiObject?
			return if actuel == "capacites" then pouvoirs.vue.premier() else vue.premier()
		end,
		montrer = montrer, vue = vue, pouvoirs = pouvoirs.vue,
	}
end

return Inventaire
