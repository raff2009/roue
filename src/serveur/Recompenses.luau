--!strict
-- Or, XP, cristaux, objets et sérums gagnés à la fin d'une partie. Tout est tiré par le serveur.
local Vertige = game:GetService("ReplicatedStorage").Vertige
local Butin = require(Vertige.Config.Butin)
local Raids = require(Vertige.Config.Raids)
local Missions = require(Vertige.Config.Missions)
local Formes = require(Vertige.Config.Formes)
local Progression = require(Vertige.Commun.Progression)
local Donnees = require(script.Parent.Donnees)
local Etat = require(script.Parent.Etat)
local Recompenses = {}
local alea = Random.new()

function Recompenses.rarete(chances: { [string]: number }): string
	local x = alea:NextNumber() * 100
	for _, r in Butin.Raretes do
		x -= chances[r] or 0
		if x < 0 then
			return r
		end
	end
	return "commun"
end

local function objet(p: Donnees.Profil, chances: { [string]: number }): any
	local rarete = Recompenses.rarete(chances)
	local liste = {}
	for id, o in Butin.Objets do
		if o.rarete == rarete then
			table.insert(liste, id)
		end
	end
	table.sort(liste)
	local id = liste[alea:NextInteger(1, #liste)]
	if p.objets[id] then
		local or_ = Butin.PrixDoublon[rarete]
		p.or_ += or_
		return { genre = "objet", id = id, rarete = rarete, doublon = or_ }
	end
	p.objets[id] = true
	return { genre = "objet", id = id, rarete = rarete }
end

local function serum(p: Donnees.Profil, id: string, chance: number): any?
	p.pitie += 1
	if alea:NextNumber() * 100 >= chance and p.pitie < Raids.Garantie then
		return nil
	end
	p.pitie = 0
	if p.serums[id] then
		p.cristaux += Raids.CristauxDoublon
		return { genre = "serum", id = id, rarete = Formes.Formes[id].rarete, cristaux = Raids.CristauxDoublon }
	end
	p.serums[id] = true
	if not p.serum then
		p.serum = id
	end
	return { genre = "serum", id = id, rarete = Formes.Formes[id].rarete }
end

-- Récompense un joueur. `avancee` : part de la partie accomplie (1 = victoire).
function Recompenses.donner(e: Etat.Joueur, reglages: any, victoire: boolean, avancee: number, merite: boolean): any
	local p = Donnees.de(e.joueur)
	if not p then
		return nil
	end
	local raid = reglages.mode == "raid"
	local c = if raid then Raids.Rangs[reglages.rang] else Missions.Rangs[reglages.rang]
	local part = if victoire then 1 else 0.35 * avancee
	if not merite then
		part = 0
	end
	local avant = { niveau = p.niveau, xp = p.xp, demande = Progression.demande(p.niveau) }
	local or_, xp = math.floor(c.or_ * part), math.floor(c.xp * part)
	local cristaux = if victoire and merite then c.cristaux else 0
	p.or_ += or_
	p.cristaux += cristaux
	p.niveau, p.xp = Progression.gagner(p.niveau, p.xp, xp)
	local lots = {}
	if victoire and merite then
		table.insert(lots, objet(p, c.chances))
		if raid then
			local s = serum(p, reglages.id, Raids.Boss[reglages.id].serum[reglages.rang])
			if s then
				table.insert(lots, s)
			end
		end
	end
	p.stats[if raid then "raids" else "missions"] += if victoire then 1 else 0
	p.stats.plusGrosCoup = math.max(p.stats.plusGrosCoup, math.floor(e.stats.gros))
	task.spawn(function()
		Donnees.sauver(e.joueur)
	end)
	Donnees.envoyer(e.joueur)
	return {
		or_ = or_, xp = xp, cristaux = cristaux, lots = lots, merite = merite, avant = avant,
		apres = { niveau = p.niveau, xp = p.xp, demande = Progression.demande(p.niveau) },
	}
end

return Recompenses
