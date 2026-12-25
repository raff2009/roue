--!strict
-- Ajoute quelque chose à la sauvegarde d'un joueur : XP, objet, potion ou sérum. Un seul endroit pour tout le jeu.
local Vertige = game:GetService("ReplicatedStorage").Vertige
local Boutique = require(Vertige.Config.Boutique)
local Formes = require(Vertige.Config.Formes)
local Progression = require(Vertige.Commun.Progression)
local Gains = {}

-- L'XP fait monter le niveau du joueur et le pass de combat.
function Gains.xp(p: any, n: number)
	if n > 0 then
		p.niveau, p.xp = Progression.gagner(p.niveau, p.xp, n)
		p.pass.xp += n
	end
end

-- Un objet, une potion ou une pièce d'équipement. Déjà possédé : de l'or à la place.
function Gains.objet(p: any, id: string): any
	local o = Boutique.Objets[id]
	if o.type == "potion" then
		p.potions[id] = (p.potions[id] or 0) + 1
		p.nouveaux[id] = true
		return { genre = "potion", id = id, rarete = o.rarete }
	elseif p.objets[id] then
		local or_ = Boutique.PrixDoublon[o.rarete]
		p.or_ += or_
		return { genre = "objet", id = id, rarete = o.rarete, doublon = or_ }
	end
	p.objets[id] = true
	p.nouveaux[id] = true
	return { genre = "objet", id = id, rarete = o.rarete }
end

-- Un sérum. S'il l'a déjà, la quantité augmente : il n'est jamais perdu.
function Gains.serum(p: any, id: string): any
	local n = (p.serums[id] or 0) + 1
	p.serums[id] = n
	p.nouveaux["serum_" .. id] = true
	if not p.serum then
		p.serum = id
	end
	return { genre = "serum", id = id, rarete = Formes.Formes[id].rarete, nombre = n }
end

return Gains
