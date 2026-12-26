--!strict
-- LE TIRAGE. Décide au hasard ce qu'une mission réussie donne. Rien d'autre : il ne touche pas aux joueurs.
-- Chaque ligne a son propre tirage. Le sérum se tire en deux temps : « un sérum ou non ? », puis « lequel ? ».
-- Les chances viennent de Commun/Chances : la même liste que celle affichée dans les menus.
local Vertige = game:GetService("ReplicatedStorage").Vertige
local C = require(Vertige.Config.Recompenses)
local Chances = require(Vertige.Commun.Chances)
local Tirage = {}

export type Resultat = { cristaux: number, potion: string?, materiel: string?, skin: string?, famille: string?, serum: string? }

Tirage.serums, Tirage.objets = Chances.serums, Chances.objets

-- Le tirage d'une mission réussie. `sans` : missions B ou A déjà réussies sans gagner de sérum (pour la garantie).
function Tirage.mission(rang: string, alea: Random, serums: { string }, sans: number?): Resultat
	local q: Resultat = { cristaux = 0, potion = nil, materiel = nil, skin = nil, famille = nil, serum = nil }
	for _, lot in Chances.tirer(Chances.mission(rang), alea) do
		local l = lot.ligne
		if l.genre == "cristaux" then
			q.cristaux = l.nombre or 0
		elseif lot.id then
			(q :: any)[l.genre] = lot.id
		end
	end
	-- Le sérum. Une chance de 0 ne peut jamais passer, même avec la garantie.
	local chance = C.Rangs[rang].serum
	if chance > 0 and #serums > 0 and (alea:NextNumber() < chance or C.Garantie.active and (sans or 0) + 1 >= C.Garantie.missions) then
		q.serum = serums[alea:NextInteger(1, #serums)]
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
