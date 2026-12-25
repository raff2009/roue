--!strict
-- Le déroulement d'une partie : Élimination, Défense, Raid ou Entraînement.
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local Vertige = game:GetService("ReplicatedStorage").Vertige
local CM = require(Vertige.Config.Missions)
local CR = require(Vertige.Config.Raids)
local CE = require(Vertige.Config.Ennemis)
local CC = require(Vertige.Config.Combat)
local Colossal = require(Vertige.Config.ColossalConfig)
local CG = require(Vertige.Config.Recompenses)
local Noms = require(Vertige.Config.Noms)
local Maths = require(Vertige.Commun.Maths)
local Reseau = require(Vertige.Commun.Reseau)
local Etat = require(script.Parent.Etat)
local Carte = require(script.Parent.Carte)
local Titans = require(script.Parent.Titans)
local Explosion = require(script.Parent.Explosion)
local Combat = require(script.Parent.Combat)
local Joueurs = require(script.Parent.Joueurs)
local Serums = require(script.Parent.Serums)
local Recompenses = require(script.Parent.Recompenses)
local Lances = require(script.Parent.Lances)
local Placement = require(script.Parent.Placement)
local Navigation = require(script.Parent.Navigation)
local Ennemis = require(script.Parent.Ennemis.Commun)
local MoteurVol = require(Vertige.Commun.MoteurVol)
local CV = require(Vertige.Config.Vol)
local Mv = require(Vertige.Config.Mouvements)
local GestesCris = require(Vertige.Commun.GestesCris)
local Partie = {}
local V = Vector3.new

Partie.active = nil :: any
local h = Maths.hasard(os.time() % 99991)
local boucle: RBXScriptConnection? = nil

local function tous(...: any)
	Etat.diffuser(Reseau.Partie, ...)
end

local function etat(p: any)
	tous("etat", {
		restants = math.max(0, p.total - p.tues), total = p.total, tues = p.tues, vague = p.vague, vagues = p.vagues,
		porte = if p.viePorte then math.max(0, p.viePorte / CM.Defense.viePorte) else nil,
	})
end

-- Fin de la partie : résultats et récompenses.
function Partie.terminer(victoire: boolean, raison: string)
	local p = Partie.active
	if not p or p.finie then
		return
	end
	p.finie = true
	p.fin = os.clock()
	local temps = p.fin - p.debut
	local avancee = if p.boss then 1 - p.boss.vie / p.boss.vieMax else Maths.borne01(p.tues / math.max(1, p.total))
	for _, e in Etat.joueurs do
		if e.forme then
			Serums.finir(e, "fin")
		end
		e.protege = os.clock() + 999
	end
	local tableau = {}
	for _, e in Etat.joueurs do
		table.insert(tableau, { nom = e.joueur.DisplayName, id = e.joueur.UserId, nuques = e.stats.nuques, aides = e.stats.aides, gros = math.round(e.stats.gros), degats = math.round(e.stats.degats), morts = e.stats.morts })
	end
	table.sort(tableau, function(a, b)
		return a.degats > b.degats
	end)
	tous("fin", victoire, raison)
	if p.reglages.mode == "essai" then
		return
	end
	-- Tout est donné maintenant, et montré un peu plus tard : partir pendant l'animation ne fait rien perdre.
	local nombre = #tableau
	for j, e in table.clone(Etat.joueurs) do
		-- Il doit avoir participé : assez de dégâts au boss, et ne pas être resté immobile toute la partie.
		local refus = if p.boss and e.stats.degats < p.boss.vieMax * CR.SeuilRecompense then "degats"
			elseif not p.boss and e.actif < (p.fin - math.max(p.debut, e.arrivee)) * CG.Activite then "inactif"
			else nil
		local gain = Recompenses.donner(e, p.reglages, victoire, avancee, refus, { id = p.id, temps = temps, total = p.total, joueurs = nombre })
		if not gain then
			continue
		end
		task.delay(2.6, function()
			Reseau.Partie:FireClient(j, "resultats", { victoire = victoire, raison = raison, temps = temps, tableau = tableau, moi = j.UserId, gain = gain, reglages = p.reglages })
		end)
		if gain.serum then
			-- L'annonce part quand la mallette s'est ouverte chez le gagnant.
			task.delay(14 + Mv.Scenes.victoire, function()
				Reseau.Partie:FireAllClients("annonce", j.DisplayName, gain.serum, j.UserId)
			end)
		end
	end
end

Joueurs.surPerdu = function()
	local p = Partie.active
	if not p or p.finie then
		return
	end
	for _, e in Etat.joueurs do
		if e.vies > 0 then
			return
		end
	end
	Partie.terminer(false, "Plus aucun soldat debout")
end

Titans.surMort = function(t: any, _j: Player?)
	local p = Partie.active
	if not p then
		return
	end
	p.tues += 1
	if t.boss then
		p.tues = p.total
		Partie.terminer(true, "Boss abattu")
	else
		etat(p)
	end
end

Titans.surPorte = function(_t: any)
	local p = Partie.active
	if p and p.viePorte and not p.finie then
		p.viePorte -= CM.Defense.degatsCoup
		tous("porte", math.max(0, p.viePorte / CM.Defense.viePorte))
		if p.viePorte <= 0 then
			Partie.terminer(false, "La porte est tombée")
		end
	end
end

local function restants(liste: { any }): number
	local n = 0
	for _, t in liste do
		if not t.mort and Titans.liste[t.id] == t then
			n += 1
		end
	end
	return n
end

-- Des titans ajoutés à la main par une commande de test (Studio).
function Partie.compter(n: number)
	local p = Partie.active
	if p then
		p.total += n
		p.sortis += n
		etat(p)
	end
end

-- Une seconde de partie
local function tic(p: any)
	local t = os.clock()
	if p.finie then
		return
	end
	local mode = p.reglages.mode
	if mode == "essai" then
		if Titans.vivants() < CE.Essai.nombre and t > p.prochain then
			p.prochain = t + CE.Essai.delai
			-- Un type à la fois, pour s'entraîner contre chacun.
			p.sortis += 1
			Placement.un(CE.OrdreTypes[(p.sortis - 1) % #CE.OrdreTypes + 1], CE.Essai, Maths.choisir(h, p.map.apparitions), p.apparences)
			p.total = p.sortis
			etat(p)
		end
		return
	end
	if t - p.debut > p.tempsMax then
		Partie.terminer(false, "Temps écoulé")
		return
	end
	if mode == "raid" then
		local b = p.boss
		if b and t > p.prochainEnvoi then
			p.prochainEnvoi = t + 0.2
			if b.vie ~= p.vieEnvoyee then
				p.vieEnvoyee = b.vie
				tous("boss", b.vie / b.vieMax, b.boss.phase)
			end
		end
		return
	end
	if p.reglages.objectif == "defense" then
		-- Tous les titans sont là depuis le début ; ils marchent sur la porte par assauts.
		local assaut = p.assauts[p.vague + 1]
		if assaut and (t > p.debut + CM.Defense.pause + assaut.quand or (p.vague > 0 and restants(p.assauts[p.vague].titans) == 0 and t > p.calme)) then
			if p.vague > 0 and t < p.debut + CM.Defense.pause + assaut.quand and not p.pause then
				-- L'assaut d'avant est tombé en avance : un court répit, puis le suivant part.
				p.pause = true
				p.calme = t + CM.Defense.pause
				tous("pause", CM.Defense.pause)
				return
			end
			p.pause = false
			p.vague += 1
			for _, x in assaut.titans do
				x.versPorte = true
				x.but, x.cherche, x.repos = nil, nil, nil
			end
			tous("vague", p.vague, p.vagues)
			etat(p)
		end
	end
	if p.tues >= p.total then
		Partie.terminer(true, if p.viePorte then "La porte a tenu" else "Tous les titans sont abattus")
	end
end

-- Vérifie les réglages demandés. Renvoie une copie propre, ou nil.
function Partie.verifier(r: any): any?
	if type(r) ~= "table" then
		return nil
	end
	if r.mode == "essai" then
		return { mode = "essai", objectif = "entrainement", id = "essai", rang = "C" }
	end
	if r.mode == "raid" then
		if type(r.id) ~= "string" or not CR.Boss[r.id] or type(r.rang) ~= "string" or not CR.Rangs[r.rang] then
			return nil
		end
		return { mode = "raid", objectif = "raid", id = r.id, rang = r.rang }
	elseif r.mode == "mission" then
		if type(r.id) ~= "string" or not table.find(Noms.OrdreMaps, r.id) or type(r.rang) ~= "string" or not CM.Rangs[r.rang] then
			return nil
		end
		if r.objectif ~= "elimination" and r.objectif ~= "defense" then
			return nil
		end
		return { mode = "mission", objectif = r.objectif, id = r.id, rang = r.rang }
	end
	return nil
end

function Partie.mapDe(r: any): string
	return if r.mode == "raid" then CR.Boss[r.id].map else r.id
end

function Partie.lancer(r: any, joueurs: { Player })
	if Partie.active then
		return false
	end
	local p: any = { id = HttpService:GenerateGUID(false), reglages = r, finie = false, tues = 0, sortis = 0, total = 0, prochain = 0, debut = os.clock(), vague = 0, vagues = 0, calme = 0, assauts = {}, apparences = Placement.apparences(), tempsMax = CM.TempsMax, prochainEnvoi = 0 }
	Partie.active = p
	for _, j in joueurs do
		if j.Parent then
			Etat.ajouter(j)
		end
	end
	local idMap = Partie.mapDe(r)
	tous("chargement", r, idMap)
	local ok, map = pcall(Carte.poser, idMap)
	if not ok then
		warn("VERTIGE : la map n'a pas pu être posée. " .. tostring(map))
		Partie.nettoyer()
		tous("menu")
		return false
	end
	p.map = map
	Joueurs.infini = r.mode == "essai"
	Etat.mode = r.mode
	-- Le prix du gaz est fixé une seule fois, d'après le nombre de titans de la mission.
	local prevus = if r.mode == "raid" then CV.ValeurBoss elseif r.mode == "mission" then CM.Rangs[r.rang].titans else nil
	Etat.economie = MoteurVol.economie(prevus, CV)
	local pretes = 0
	local nombre = 0
	for _, e in Etat.joueurs do
		nombre += 1
		e.vies = CC.Vies
		task.spawn(function()
			Joueurs.apparaitre(e)
			pretes += 1
		end)
	end
	local attente = os.clock()
	-- Pendant l'écran de chargement : tous les titans de la mission sont créés, petit à petit.
	local crees: { any } = {}
	if r.mode == "mission" then
		crees = Placement.placer(CE.Rangs[r.rang], map.depart.Position, function(fait: number, total: number)
			tous("prepare", fait, total)
		end, function()
			return Partie.active == p
		end)
		p.sortis, p.total = #crees, #crees
	end
	-- La mission commence quand tous les soldats sont là et que chacun a fini de préparer les titans sur son écran.
	local function monde(): boolean
		for _, e in Etat.joueurs do
			if not e.monde and e.joueur.Parent then
				return false
			end
		end
		return true
	end
	while Partie.active == p and (pretes < nombre or (r.mode == "mission" and not monde())) and os.clock() - attente < CM.AttenteChargement do
		task.wait(0.1)
	end
	if Partie.active ~= p then
		return false
	end
	p.debut = os.clock()
	p.prochain = p.debut + 1.5
	if r.mode == "raid" then
		local b, rang = CR.Boss[r.id], CR.Rangs[r.rang]
		p.tempsMax = CR.TempsMax
		p.total = 1
		-- Le module du boss porte son nom : assaillant -> Boss/Assaillant.
		local module: any = script.Parent.Boss:FindFirstChild(string.upper(string.sub(r.id, 1, 1)) .. string.sub(r.id, 2))
		local comportement = (require :: any)(module)()
		local vie = b.vie * rang.vie * (1 + CR.VieParJoueur * (nombre - 1))
		-- Il arrive face aux soldats, et ne bouge pas tant que sa grande scène se joue.
		local vers = (map.departRaid or map.depart).Position - map.boss
		local lacet = math.atan2(-vers.X, -vers.Z)
		p.boss = Titans.creer({
			modele = r.id, type = "boss", taille = b.taille, vie = vie, degats = rang.degats, marche = b.vitesse, course = b.course, rotation = b.rotation,
			vue = 2000, delai = b.delai, attaques = {}, position = map.boss, lacet = lacet, boss = comportement, fixe = false,
		})
		comportement.t = p.boss
		p.boss.finEtat = p.debut + GestesCris.arrivee(r.id) + 0.3
		if r.id == "colossal" and Colossal.EnRaid then
			local devant = map.boss + Maths.unite(Maths.plat(vers)) * Colossal.Devant
			Explosion.seule(V(devant.X, map.hauteur(devant.X, devant.Z), devant.Z))
		end
	elseif r.mode == "mission" then
		if r.objectif == "defense" then
			-- Les plus proches de la porte partent en premier.
			local porte = V(map.objectif.X, map.hauteur(map.objectif.X, map.objectif.Z), map.objectif.Z)
			local chemin: { [any]: number } = {}
			for _, t in crees do
				chemin[t] = Navigation.longueur(t.pos, porte, t.couche) or Maths.plat(t.pos - porte).Magnitude * 1.5
			end
			table.sort(crees, function(a, b)
				return chemin[a] < chemin[b]
			end)
			local n = #CM.Defense.assauts
			p.vagues = n
			for i, quand in CM.Defense.assauts do
				p.assauts[i] = { quand = quand, titans = table.move(crees, math.floor((i - 1) * #crees / n) + 1, math.floor(i * #crees / n), 1, {}) }
			end
			p.viePorte = CM.Defense.viePorte
			Titans.porte = { position = porte, rayon = CM.Defense.rayon, interet = CM.Defense.interet }
		end
	end
	-- Personne ne prend de coup pendant la scène de départ.
	if r.mode ~= "essai" then
		for _, e in Etat.joueurs do
			e.protege = math.max(e.protege, p.debut + (if r.mode == "raid" then GestesCris.arrivee(r.id) else Mv.Scenes.lancement) + 2)
		end
	end
	tous("debut", r, idMap, workspace:GetServerTimeNow(), if p.boss then { id = p.boss.id, taille = p.boss.taille } else nil)
	etat(p)
	if boucle then
		boucle:Disconnect()
	end
	local cumul = 0
	boucle = RunService.Heartbeat:Connect(function(dt)
		if Partie.active ~= p then
			return
		end
		Titans.avancer(dt)
		Lances.avancer(dt)
		Joueurs.avancer(dt)
		Serums.avancer(dt)
		cumul += dt
		if cumul > 0.2 then
			cumul = 0
			tic(p)
		end
	end)
	return true
end

-- Un joueur arrive en retard sur le serveur de la partie.
function Partie.arriver(j: Player)
	local p = Partie.active
	if not p or p.finie or not p.map or Etat.joueurs[j] then
		return
	end
	local e = Etat.ajouter(j)
	e.vies = CC.Vies
	local idMap = Partie.mapDe(p.reglages)
	Reseau.Partie:FireClient(j, "chargement", p.reglages, idMap)
	Joueurs.apparaitre(e)
	if Partie.active ~= p then
		return
	end
	Reseau.Partie:FireClient(j, "debut", p.reglages, idMap, workspace:GetServerTimeNow(), if p.boss then { id = p.boss.id, taille = p.boss.taille } else nil, true)
	Titans.presenter(j)
	etat(p)
end

-- Un joueur quitte la partie.
function Partie.partir(j: Player)
	local e = Etat.joueurs[j]
	if not e then
		return
	end
	Joueurs.retirer(e)
	Etat.joueurs[j] = nil
	if next(Etat.joueurs) == nil then
		Partie.nettoyer()
	else
		Joueurs.surPerdu(e)
	end
end

function Partie.nettoyer()
	if boucle then
		boucle:Disconnect()
		boucle = nil
	end
	Partie.active = nil
	Titans.vider()
	Lances.vider()
	for j, e in table.clone(Etat.joueurs) do
		Joueurs.retirer(e)
		Etat.joueurs[j] = nil
	end
	Carte.retirer()
end

-- Zone de test (Studio seulement) : la map redevient comme neuve et les soldats repartent du début.
local refaite = false
function Partie.neuve()
	local p = Partie.active
	if not p or not p.map or p.finie or refaite then
		return
	end
	refaite = true
	local ok, map = pcall(Carte.poser, Partie.mapDe(p.reglages))
	refaite = false
	if ok and Partie.active == p then
		p.map = map
		for _, e in Etat.joueurs do
			task.spawn(Joueurs.apparaitre, e)
		end
	end
end

-- La map (ou le boss) qui vient après, au même rang.
function Partie.suivante(r: any): any
	local s = table.clone(r)
	local ordre: { string } = if r.mode == "raid" then CR.Ordre else Noms.OrdreMaps
	local i = table.find(ordre, r.id) or 0
	s.id = ordre[i % #ordre + 1]
	return s
end
-- Rejouer la même partie, ou la suivante, avec les joueurs encore là.
function Partie.rejouer(suivante: boolean?)
	local p = Partie.active
	if not p or not p.finie then
		return
	end
	local joueurs = {}
	for j in Etat.joueurs do
		table.insert(joueurs, j)
	end
	Partie.nettoyer()
	task.wait(0.2)
	Partie.lancer(if suivante then Partie.suivante(p.reglages) else p.reglages, joueurs)
end

Combat.brancher()
Ennemis.brancher()
return Partie
