--!strict
-- Distribue les récompenses à la fin d'une partie. Les chances sont dans Config/Recompenses (missions) et Config/Raids (raids),
-- réunies par Commun/Chances (la même liste que dans les menus). Le hasard est dans Tirage. Tout se passe sur le serveur : l'écran du joueur ne fait qu'afficher le résultat.
local Vertige = game:GetService("ReplicatedStorage").Vertige
local Butin = require(Vertige.Config.Boutique)
local Raids = require(Vertige.Config.Raids)
local C = require(Vertige.Config.Recompenses)
local Chances = require(Vertige.Commun.Chances)
local Progression = require(Vertige.Commun.Progression)
local Donnees = require(script.Parent.Donnees)
local Etat = require(script.Parent.Etat)
local Tirage = require(script.Parent.Tirage)
local Gains = require(script.Parent.Gains)
local Quetes = require(script.Parent.Quetes)
local Journal = require(script.Parent.Journal)
local Recompenses = {}
local alea = Random.new()
local RANGS: { [string]: number } = { C = 1, B = 2, A = 3 }
local MEMOIRE = 40 -- missions déjà récompensées, retenues par joueur

-- Un sérum forcé par la commande de test, dans Studio seulement.
Recompenses.force = {} :: { [Player]: string }

-------------------------------------------------------------- Raids
local function serumRaid(p: Donnees.Profil, id: string, chance: number): any?
	p.pitie += 1
	if alea:NextNumber() * 100 >= chance and p.pitie < Raids.Garantie then
		return nil
	end
	p.pitie = 0
	local deja = (p.serums[id] or 0) > 0
	local lot = Gains.serum(p, id)
	if deja then
		p.cristaux += Raids.CristauxDoublon
		lot.cristaux = Raids.CristauxDoublon
	end
	return lot
end

-------------------------------------------------------------- Étoiles
-- partie : { temps, total (titans de la mission), joueurs }
function Recompenses.etoiles(rang: string, e: Etat.Joueur, partie: any): any
	local r = {
		temps = partie.temps <= (C.Etoiles.temps[rang] or 1e9),
		titans = e.stats.nuques >= math.floor(partie.total / math.max(1, partie.joueurs) * C.Etoiles.titans),
		chutes = e.stats.morts <= C.Etoiles.chutes,
	}
	local n = (if r.temps then 1 else 0) + (if r.titans then 1 else 0) + (if r.chutes then 1 else 0)
	return { nombre = math.max(1, n), temps = r.temps, titans = r.titans, chutes = r.chutes }
end

-- Récompense un joueur, une seule fois par partie.
-- `avancee` : part de la partie accomplie (1 = victoire). `refus` : nil, ou pourquoi il ne gagne rien ("degats", "inactif").
function Recompenses.donner(e: Etat.Joueur, reglages: any, victoire: boolean, avancee: number, refus: string?, partie: any): any
	local j = e.joueur
	local p = Donnees.de(j)
	if not p or table.find(p.recues, partie.id) then
		return nil
	end
	table.insert(p.recues, partie.id)
	while #p.recues > MEMOIRE do
		table.remove(p.recues, 1)
	end
	local raid = reglages.mode == "raid"
	local c = if raid then Raids.Rangs[reglages.rang] else C.Rangs[reglages.rang]
	local part = if refus then 0 elseif victoire then 1 else C.Defaite * avancee
	local gagne = victoire and not refus
	local avant = { niveau = p.niveau, xp = p.xp, demande = Progression.demande(p.niveau), pass = p.pass.xp }

	-- Bonus : étoiles et première victoire du jour (missions), puis potions et famille (partout). Seulement sur les pièces et l'XP.
	local bonus: { [string]: number } = {}
	local kOr, kXp = 1, 1
	local etoiles = if raid or not victoire then nil else Recompenses.etoiles(reglages.rang, e, partie)
	if etoiles and gagne then
		local k = C.Etoiles.bonus[etoiles.nombre]
		if k > 1 then
			bonus.etoiles = k
		end
		kOr, kXp = kOr * k, kXp * k
		local jour = math.floor(os.time() / 86400)
		if p.jour < jour then
			p.jour = jour
			bonus.jour = C.PremiereVictoire
			kOr, kXp = kOr * C.PremiereVictoire, kXp * C.PremiereVictoire
		end
	end
	if part > 0 and p.actives.or_ > 0 then
		bonus.potionOr = Butin.MultiplicateurPotion
		kOr *= Butin.MultiplicateurPotion
	end
	if part > 0 and p.actives.xp > 0 then
		bonus.potionXp = Butin.MultiplicateurPotion
		kXp *= Butin.MultiplicateurPotion
	end
	local fOr, fXp = Progression.famille(p, "pieces"), Progression.famille(p, "xp")
	if part > 0 and fOr + fXp > 0 then
		bonus.famille = 1 + math.max(fOr, fXp)
		kOr *= 1 + fOr
		kXp *= 1 + fXp
	end
	local or_, xp = math.floor(c.or_ * part * kOr + 0.5), math.floor(c.xp * part * kXp + 0.5)
	p.or_ += or_
	Gains.xp(p, xp)

	-- Le reste dépend de la chance.
	local cristaux, lots = 0, {}
	local serum: string? = nil
	if gagne and raid then
		cristaux = c.cristaux
		for _, lot in Chances.tirer(Chances.raid(reglages.id, reglages.rang), alea) do
			if lot.ligne.genre == "materiel" and lot.id then
				table.insert(lots, Gains.objet(p, lot.id))
			end
		end
		local s = serumRaid(p, reglages.id, Raids.Boss[reglages.id].serum[reglages.rang])
		if s then
			table.insert(lots, s)
			serum = reglages.id
		end
	elseif gagne then
		local q = Tirage.mission(reglages.rang, alea, Tirage.serums(), p.sansSerum)
		local forcee = Recompenses.force[j]
		if forcee then
			q.serum = forcee
			Recompenses.force[j] = nil
		end
		cristaux = q.cristaux
		for _, id in { q.potion or false, q.materiel or false, q.skin or false } :: { any } do
			if id then
				table.insert(lots, Gains.objet(p, id))
			end
		end
		if q.famille then
			table.insert(lots, Gains.famille(p, q.famille))
		end
		if q.serum then
			serum = q.serum
			p.sansSerum = 0
			table.insert(lots, Gains.serum(p, q.serum))
		elseif c.serum > 0 then
			p.sansSerum += 1
		end
	end
	p.cristaux += cristaux
	if gagne and RANGS[reglages.rang] > (RANGS[p.rangs[reglages.id]] or 0) then
		p.rangs[reglages.id] = reglages.rang
	end

	-- Statistiques et quêtes
	local st = p.stats
	if victoire then
		st[if raid then "raids" else "missions"] += 1
		if not raid and gagne then
			st.missionsB += if reglages.rang == "B" then 1 else 0
			st.missionsA += if reglages.rang == "A" then 1 else 0
		end
	end
	st.titans += e.stats.nuques
	st.plusGrosCoup = math.max(st.plusGrosCoup, math.floor(e.stats.gros))
	Quetes.compter(p, {
		titans = e.stats.nuques, aides = e.stats.aides, degats = math.floor(e.stats.degats), transformations = e.coupes,
		missions = if gagne and not raid then 1 else 0, raids = if gagne and raid then 1 else 0,
		missionsB = if gagne and not raid and reglages.rang ~= "C" then 1 else 0, missionsA = if gagne and not raid and reglages.rang == "A" then 1 else 0,
		sansChute = if gagne and not raid and e.stats.morts == 0 then 1 else 0, etoiles = if gagne and etoiles then etoiles.nombre else 0,
	})
	-- Un sérum est sauvegardé tout de suite, avec plusieurs essais : quitter pendant l'animation ne le fait pas perdre.
	if serum then
		Journal.noter(j, serum, partie.id, reglages, if raid then "raid" else "mission")
	end
	task.spawn(function()
		if not Donnees.sauver(j, false, if serum then 6 else nil) and serum then
			warn(`VERTIGE : le sérum {serum} de {j.UserId} n'a pas pu être sauvegardé tout de suite. Nouvel essai à la prochaine sauvegarde.`)
		end
	end)
	Donnees.envoyer(j)
	return {
		or_ = or_, xp = xp, cristaux = cristaux, lots = lots, merite = refus == nil, refus = refus, avant = avant, etoiles = etoiles, bonus = bonus, serum = serum,
		apres = { niveau = p.niveau, xp = p.xp, demande = Progression.demande(p.niveau), pass = p.pass.xp },
	}
end

return Recompenses
