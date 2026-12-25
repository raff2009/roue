--!strict
-- LE TIRAGE. Décide au hasard ce qu'une mission réussie donne. Rien d'autre : il ne touche pas aux joueurs.
-- Chaque ligne a son propre tirage. Le sérum se tire en deux temps : « un sérum ou non ? », puis « lequel ? ».
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Vertige = ReplicatedStorage.Vertige
local Boutique = require(Vertige.Config.Boutique)
local C = require(Vertige.Config.Recompenses)
local Formes = require(Vertige.Config.Formes)
local Tirage = {}

export type Resultat = { cristaux: number, potion: string?, materiel: string?, skin: string?, serum: string? }

-- Un sérum est tiré seulement si son modèle 3D est dans le jeu : une pièce nommée « serum_assaillant » dans
-- ReplicatedStorage > Modeles, ou le modèle déjà intégré. Dès que tu l'ajoutes, il entre dans le tirage.
function Tirage.serums(): { string }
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

-- Les objets d'une rareté que l'on peut gagner. `genre` : "skin", ou "materiel" (lames, réservoirs, bobines).
local listes: { [string]: { string } } = {}
function Tirage.objets(rarete: string, genre: string): { string }
	local cle = rarete .. "_" .. genre
	local deja = listes[cle]
	if deja then
		return deja
	end
	local r = {}
	for id, o in Boutique.Objets do
		if o.rarete == rarete and not o.exclusif and o.type ~= "potion" and (o.skin == true) == (genre == "skin") then
			table.insert(r, id)
		end
	end
	table.sort(r)
	listes[cle] = r
	return r
end

local function un(liste: { string }, alea: Random): string?
	return if #liste > 0 then liste[alea:NextInteger(1, #liste)] else nil
end

-- Le tirage d'une mission réussie. `sans` : missions B ou A déjà réussies sans gagner de sérum (pour la garantie).
function Tirage.mission(rang: string, alea: Random, serums: { string }, sans: number?): Resultat
	local r = C.Rangs[rang]
	local q: Resultat = { cristaux = 0, potion = nil, materiel = nil, skin = nil, serum = nil }
	if alea:NextNumber() < r.cristaux.chance then
		q.cristaux = r.cristaux.nombre
	end
	if alea:NextNumber() < r.potion then
		q.potion = un(C.Potions, alea)
	end
	if alea:NextNumber() < r.materiel.chance then
		q.materiel = un(Tirage.objets(r.materiel.rarete, "materiel"), alea)
	end
	-- Un seul skin par mission : un seul tirage, comparé aux chances mises bout à bout.
	local x = alea:NextNumber()
	for _, rarete in Boutique.Raretes do
		local chance = r.skins[rarete] or 0
		if x < chance then
			q.skin = un(Tirage.objets(rarete, "skin"), alea)
			break
		end
		x -= chance
	end
	-- Le sérum. Une chance de 0 ne peut jamais passer, même avec la garantie.
	if r.serum > 0 and (alea:NextNumber() < r.serum or C.Garantie.active and (sans or 0) + 1 >= C.Garantie.missions) then
		q.serum = un(serums, alea)
	end
	return q
end

-- Simulation : tire `n` missions et compte les sérums. Sert à vérifier les chances, avec la commande /simuler.
function Tirage.simuler(rang: string, n: number, alea: Random, serums: { string }): (number, { [string]: number })
	local total, par = 0, {} :: { [string]: number }
	for _, id in serums do
		par[id] = 0
	end
	for i = 1, n do
		local s = Tirage.mission(rang, alea, serums, 0).serum
		if s then
			total += 1
			par[s] += 1
		end
		if i % 40000 == 0 then
			task.wait()
		end
	end
	return total, par
end

return Tirage
