--!strict
-- Les quêtes du jour et de la semaine : le serveur compte, le joueur vient chercher sa récompense.
local Vertige = game:GetService("ReplicatedStorage").Vertige
local Boutique = require(Vertige.Config.Boutique)
local Gains = require(script.Parent.Gains)
local Quetes = {}

-- Les quêtes du moment. Un nouveau jour ou une nouvelle semaine remet leurs compteurs à zéro.
function Quetes.actuelles(p: any): { any }
	local liste, jour, semaine = Boutique.quetes(os.time())
	local q = p.quetes
	local function effacer(genre: string)
		for _, t in { q.progres, q.prises } do
			for id in t do
				if string.sub(id, 1, 2) == genre then
					t[id] = nil
				end
			end
		end
	end
	if q.jour ~= jour then
		q.jour = jour
		effacer("j_")
	end
	if q.semaine ~= semaine then
		q.semaine = semaine
		effacer("s_")
	end
	return liste
end

-- Fait avancer les quêtes. `faits` : { titans = 5, missions = 1, ... }
function Quetes.compter(p: any, faits: { [string]: number })
	for _, q in Quetes.actuelles(p) do
		local n = faits[q.compte]
		if n and n > 0 then
			p.quetes.progres[q.id] = math.min(q.but, (p.quetes.progres[q.id] or 0) + n)
		end
	end
end

function Quetes.prendre(p: any, id: any): { any }?
	for _, q in Quetes.actuelles(p) do
		if q.id == id and not p.quetes.prises[q.id] and (p.quetes.progres[q.id] or 0) >= q.but then
			p.quetes.prises[q.id] = true
			p.or_ += q.or_ or 0
			p.cristaux += q.cristaux or 0
			Gains.xp(p, q.xp or 0)
			local lots = { { genre = "or_", nombre = q.or_, rarete = "commun" }, { genre = "xp", nombre = q.xp, rarete = "commun" } }
			if q.cristaux then
				table.insert(lots, { genre = "cristaux", nombre = q.cristaux, rarete = "rare" })
			end
			return lots
		end
	end
	return nil
end

return Quetes
