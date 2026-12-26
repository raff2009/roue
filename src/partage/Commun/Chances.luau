--!strict
-- LA SEULE LISTE DES CHANCES. Le serveur tire au sort dans ces lignes, et les menus affichent exactement les mêmes.
-- Les nombres viennent de Config/Recompenses (missions), Config/Raids (raids) et Config/Coffres (coffres). Rien n'est écrit à la main ailleurs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = script.Parent.Parent.Config
local Boutique = require(Config.Boutique)
local Coffres = require(Config.Coffres)
local Familles = require(Config.Familles)
local Formes = require(Config.Formes)
local Raids = require(Config.Raids)
local Recompenses = require(Config.Recompenses)
local Chances = {}

-- groupe : un seul lot par groupe à chaque tirage.  chance : de 0 à 1.  ids : un de ces objets, au hasard, tous avec la même chance.
export type Ligne = { groupe: string, genre: string, chance: number, rarete: string, nombre: number?, ids: { string }? }

-- Un sérum compte seulement si son modèle 3D est dans le jeu : une pièce nommée « serum_assaillant » dans
-- ReplicatedStorage > Modeles, ou le modèle déjà intégré. Dès que tu l'ajoutes, il entre dans le tirage.
function Chances.serums(): { string }
	local r = {}
	local modeles = ReplicatedStorage:FindFirstChild("Modeles")
	local integres = modeles and modeles:FindFirstChild("Integres")
	for _, id in Formes.Ordre do
		local nom = "serum_" .. id
		if Formes.Formes[id].modele and (modeles and modeles:FindFirstChild(nom) or integres and integres:FindFirstChild(nom .. "_forme")) then
			table.insert(r, id)
		end
	end
	return r
end

-- Les objets d'une rareté que l'on peut gagner. `genre` : "skin", ou "materiel" (lames, réservoirs, bobines). `categorie` : une seule sorte de skins.
local listes: { [string]: { string } } = {}
function Chances.objets(rarete: string, genre: string, categorie: string?): { string }
	local cle = `{rarete}_{genre}_{categorie or ""}`
	local deja = listes[cle]
	if deja then
		return deja
	end
	local r = {}
	for id, o in Boutique.Objets do
		if o.rarete == rarete and not o.exclusif and o.type ~= "potion" and (o.skin == true) == (genre == "skin") and (not categorie or o.categorie == categorie) then
			table.insert(r, id)
		end
	end
	table.sort(r)
	listes[cle] = r
	return r
end
function Chances.familles(rarete: string): { string }
	local r = {}
	for _, id in Familles.Ordre do
		if Familles.Liste[id].rarete == rarete then
			table.insert(r, id)
		end
	end
	return r
end

local gardees: { [string]: { Ligne } } = {}
local function ajouter(l: { Ligne }, groupe: string, genre: string, chance: number, rarete: string, nombre: number?, ids: { string }?)
	if chance > 0 and (not ids or #ids > 0) then
		table.insert(l, { groupe = groupe, genre = genre, chance = chance, rarete = rarete, nombre = nombre, ids = ids })
	end
end

-------------------------------------------------------------- Missions
-- Tout ce qu'une mission réussie de ce rang peut donner. Les pièces et l'XP sont sûrs (chance = 1).
function Chances.mission(rang: string): { Ligne }
	local deja = gardees["mission_" .. rang]
	if deja then
		return deja
	end
	local c = Recompenses.Rangs[rang]
	local l: { Ligne } = {}
	ajouter(l, "or_", "or_", 1, "commun", c.or_)
	ajouter(l, "xp", "xp", 1, "commun", c.xp)
	ajouter(l, "cristaux", "cristaux", c.cristaux.chance, "rare", c.cristaux.nombre)
	ajouter(l, "potion", "potion", c.potion, "commun", 1, Recompenses.Potions)
	ajouter(l, "materiel", "materiel", c.materiel.chance, c.materiel.rarete, 1, Chances.objets(c.materiel.rarete, "materiel"))
	for _, r in Boutique.Raretes do
		ajouter(l, "skin", "skin", c.skins[r] or 0, r, 1, Chances.objets(r, "skin"))
	end
	for _, r in Boutique.Raretes do
		ajouter(l, "famille", "famille", c.familles[r] or 0, r, 1, Chances.familles(r))
	end
	gardees["mission_" .. rang] = l
	return l
end
-- Le sérum d'une mission : à part, parce que la liste des sérums dépend des modèles présents.
function Chances.serumMission(rang: string): Ligne?
	local n, ids = Recompenses.Rangs[rang].serum, Chances.serums()
	return if n > 0 and #ids > 0 then { groupe = "serum", genre = "serum", chance = n, rarete = "legendaire", nombre = 1, ids = ids } else nil
end

-------------------------------------------------------------- Raids
function Chances.raid(id: string, rang: string): { Ligne }
	local cle = `raid_{id}_{rang}`
	local deja = gardees[cle]
	if deja then
		return deja
	end
	local c = Raids.Rangs[rang]
	local l: { Ligne } = {}
	ajouter(l, "or_", "or_", 1, "commun", c.or_)
	ajouter(l, "xp", "xp", 1, "commun", c.xp)
	ajouter(l, "cristaux", "cristaux", 1, "rare", c.cristaux)
	for _, r in Boutique.Raretes do
		ajouter(l, "materiel", "materiel", (c.chances[r] or 0) / 100, r, 1, Chances.objets(r, "materiel"))
	end
	ajouter(l, "serum", "serum", Raids.Boss[id].serum[rang] / 100, Raids.Boss[id].rarete, 1, { id })
	gardees[cle] = l
	return l
end

-------------------------------------------------------------- Coffres : un seul groupe, dont le total fait 1
function Chances.coffre(id: string): { Ligne }
	local deja = gardees[id]
	if deja then
		return deja
	end
	local l: { Ligne } = {}
	local perdu = 0
	for _, x in Coffres.Liste[id].lots do
		local chance = x[1] / 100
		if x.pieces then
			ajouter(l, "coffre", "or_", chance, x.rarete, x.pieces)
		elseif x.cristaux then
			ajouter(l, "coffre", "cristaux", chance, x.rarete, x.cristaux)
		elseif x.potion then
			ajouter(l, "coffre", "potion", chance, Boutique.Objets[x.potion].rarete, 1, { x.potion })
		else
			local ids = Chances.objets(x.skins, "skin", x.categorie)
			if #ids == 0 then
				perdu += chance
			end
			ajouter(l, "coffre", "skin", chance, x.skins, 1, ids)
		end
	end
	l[1].chance += perdu
	gardees[id] = l
	return l
end

-- Le prix en cristaux d'un skin sans tirage, sa remise, et vrai si c'est une offre du jour. Le serveur et les menus lisent le même.
function Chances.direct(id: string, maintenant: number): (number, number, boolean)
	local prix: number = Coffres.PrixDirect[Boutique.Objets[id].rarete]
	for _, x in Boutique.offres(maintenant) do
		if x.id == id then
			return math.floor(prix * (1 - x.remise) + 0.5), x.remise, true
		end
	end
	return prix, 0, false
end

-- La même liste, un objet par ligne, du plus fréquent au plus rare : ce que montre « Voir les chances ».
function Chances.detail(lignes: { Ligne }): { { ligne: Ligne, id: string?, chance: number } }
	local r = {}
	for _, x in lignes do
		if x.ids then
			for _, id in x.ids do
				table.insert(r, { ligne = x, id = id :: string?, chance = x.chance / #x.ids })
			end
		else
			table.insert(r, { ligne = x, id = nil :: string?, chance = x.chance })
		end
	end
	table.sort(r, function(a, b)
		return if a.chance ~= b.chance then a.chance > b.chance else tostring(a.id) < tostring(b.id)
	end)
	return r
end

-------------------------------------------------------------- Le tirage : un nombre au hasard par groupe, comparé aux chances mises bout à bout
function Chances.tirer(lignes: { Ligne }, alea: Random): { { ligne: Ligne, id: string? } }
	local r = {}
	local groupe, x, fini = "", 0, true
	for _, l in lignes do
		if l.groupe ~= groupe then
			groupe, x, fini = l.groupe, alea:NextNumber(), false
		end
		if not fini then
			if x < l.chance then
				fini = true
				table.insert(r, { ligne = l, id = if l.ids then l.ids[alea:NextInteger(1, #l.ids)] else nil })
			end
			x -= l.chance
		end
	end
	return r
end

-- Un pourcentage lisible : 0.12 → « 12 % », 0.001 → « 0,1 % ».
function Chances.ecrire(chance: number): string
	local n = chance * 100
	local s = string.format(if n >= 10 or math.abs(n - math.floor(n + 0.5)) < 1e-6 then "%.0f" elseif n >= 1 then "%.1f" else "%.2f", n)
	if string.find(s, ".", 1, true) then
		s = string.gsub(string.gsub(s, "0+$", ""), "%.$", "")
	end
	return (string.gsub(s, "%.", ",")) .. " %"
end

return Chances
