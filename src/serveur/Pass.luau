--!strict
-- Le pass de combat : la saison en cours, les niveaux, et les récompenses à récupérer.
local Vertige = game:GetService("ReplicatedStorage").Vertige
local Boutique = require(Vertige.Config.Boutique)
local Gains = require(script.Parent.Gains)
local Pass = {}
local C = Boutique.Pass

function Pass.niveau(p: any): number
	return math.min(C.niveaux, 1 + math.floor(p.pass.xp / C.xp))
end

-- Une case vide ne donne rien (et ne casse rien).
local function donner(p: any, q: any): any?
	if q.o then
		p.or_ += q.o
		return { genre = "or_", nombre = q.o, rarete = "commun" }
	elseif q.c then
		p.cristaux += q.c
		return { genre = "cristaux", nombre = q.c, rarete = "rare" }
	end
	return if q.objet and Boutique.Objets[q.objet] then Gains.objet(p, q.objet) else nil
end

-- Tout ce qui est atteint et pas encore pris.
local function toutPrendre(p: any, saison: any): { any }
	local lots = {}
	local liste = C.recompenses[saison.recompenses]
	for n = 1, Pass.niveau(p) do
		local cle = tostring(n)
		if not p.pass.gratuits[cle] and next(liste[n][1]) then
			p.pass.gratuits[cle] = true
			table.insert(lots, donner(p, liste[n][1]) :: any)
		end
		if p.premiums[tostring(saison.numero)] and not p.pass.premiums[cle] and next(liste[n][2]) then
			p.pass.premiums[cle] = true
			table.insert(lots, donner(p, liste[n][2]))
		end
	end
	return lots
end

-- Met le pass du joueur sur la bonne saison. Ce qui restait à prendre dans l'ancienne lui est donné : rien n'est perdu.
function Pass.actuel(p: any): any?
	local s = Boutique.saison(os.time())
	if s and p.pass.saison ~= s.numero then
		for _, ancienne in Boutique.Saisons do
			if ancienne.numero == p.pass.saison then
				toutPrendre(p, ancienne)
			end
		end
		p.pass = { saison = s.numero, xp = 0, gratuits = {}, premiums = {} }
	end
	return s
end

-- Prend une récompense, ou tout ce qui est prêt si `n` vaut nil. Renvoie ce qui a été gagné.
function Pass.prendre(p: any, n: any, premium: any): { any }?
	local s = Pass.actuel(p)
	if not s then
		return nil
	end
	if n == nil then
		return toutPrendre(p, s)
	end
	if type(n) ~= "number" or n % 1 ~= 0 or n < 1 or n > Pass.niveau(p) or premium == true and not p.premiums[tostring(s.numero)] then
		return nil
	end
	local pris = if premium == true then p.pass.premiums else p.pass.gratuits
	local cle = tostring(n)
	if pris[cle] then
		return nil
	end
	local q = C.recompenses[s.recompenses][n][if premium == true then 2 else 1]
	if not next(q) then
		return nil -- case vide : elle reste à prendre, pour le jour où un skin y sera rangé
	end
	pris[cle] = true
	return { donner(p, q) :: any }
end

return Pass
