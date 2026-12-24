--!strict
-- Le déroulement d'une partie : Élimination, Défense, Raid ou Entraînement.
local RunService = game:GetService("RunService")
local Vertige = game:GetService("ReplicatedStorage").Vertige
local CM = require(Vertige.Config.Missions)
local CR = require(Vertige.Config.Raids)
local CT = require(Vertige.Config.Titans)
local CC = require(Vertige.Config.Combat)
local Maths = require(Vertige.Commun.Maths)
local Reseau = require(Vertige.Commun.Reseau)
local Etat = require(script.Parent.Etat)
local Carte = require(script.Parent.Carte)
local Titans = require(script.Parent.Titans)
local Combat = require(script.Parent.Combat)
local Joueurs = require(script.Parent.Joueurs)
local Serums = require(script.Parent.Serums)
local Recompenses = require(script.Parent.Recompenses)
local Lances = require(script.Parent.Lances)
local MoteurVol = require(Vertige.Commun.MoteurVol)
local CV = require(Vertige.Config.Vol)
local Partie = {}

Partie.active = nil :: any
local h = Maths.hasard(os.time() % 99991)
local boucle: RBXScriptConnection? = nil

local function tous(...: any)
	Etat.diffuser(Reseau.Partie, ...)
end

-- Tire un titan : famille, modèle et taille.
local function tirage(c: any): any
	local deviant = Maths.tirer(h) < (c.deviants or 0)
	local type_ = if deviant then "deviant" else "normal"
	local T = CT.Types[type_]
	local x = Maths.tirer(h)
	local taille: any = CT.Tailles.moyen
	for _, nom in { "petit", "moyen", "grand" } do
		x -= CT.Tailles[nom].poids
		if x <= 0 then
			taille = CT.Tailles[nom]
			break
		end
	end
	local grandeur = Maths.tirer(h, taille.min, taille.max)
	local echelle = math.sqrt(grandeur / 36) * taille.vitesse * (c.vitesse or 1)
	return {
		modele = Maths.choisir(h, T.modeles), type = type_, taille = grandeur, vie = taille.vie * c.vie, degats = c.degats,
		marche = T.vitesse * echelle, course = T.course * echelle, rotation = T.rotation * math.clamp((40 / grandeur) ^ 0.3, 0.8, 1.4),
		vue = T.vue, delai = T.delai, attaques = T.attaques,
	}
end

-- Point d'arrivée loin des joueurs, pour ne jamais voir un titan sortir de nulle part.
local function lieu(liste: { Vector3 }): Vector3
	local meilleur, mieux = liste[1], -math.huge
	for _ = 1, 5 do
		local p = Maths.choisir(h, liste)
		local pres = math.huge
		for _, e in Etat.joueurs do
			if e.vivant and e.racine then
				pres = math.min(pres, Maths.plat(e.racine.Position - p).Magnitude)
			end
		end
		for _, t in Titans.liste do
			if not t.mort then
				pres = math.min(pres, Maths.plat(t.pos - p).Magnitude * 1.5)
			end
		end
		local score = math.min(pres, 260) + Maths.tirer(h, 0, 60)
		if score > mieux then
			meilleur, mieux = p, score
		end
	end
	return meilleur + Vector3.new(Maths.tirer(h, -14, 14), 0, Maths.tirer(h, -14, 14))
end

local function naitre(liste: { Vector3 }, c: any)
	local o = tirage(c)
	o.position = lieu(liste)
	Titans.creer(o)
	Partie.active.sortis += 1
end

local function etat(p: any)
	tous("etat", {
		restants = math.max(0, p.total - p.tues), total = p.total, vague = p.vague, vagues = p.vagues,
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
	task.delay(2.6, function()
		for j, e in Etat.joueurs do
			local merite = true
			if p.boss then
				merite = e.stats.degats >= p.boss.vieMax * CR.SeuilRecompense
			end
			local gain = Recompenses.donner(e, p.reglages, victoire, avancee, merite)
			Reseau.Partie:FireClient(j, "resultats", { victoire = victoire, raison = raison, temps = temps, tableau = tableau, moi = j.UserId, gain = gain, reglages = p.reglages })
		end
	end)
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

-- Une seconde de partie
local function tic(p: any)
	local t = os.clock()
	if p.finie then
		return
	end
	local mode = p.reglages.mode
	if mode == "essai" then
		if Titans.vivants() < 3 and t > p.prochain then
			p.prochain = t + 4
			naitre(p.map.apparitions, { deviants = 0.25, vie = 0.8, degats = 0.4, vitesse = 0.8 })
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
	local c = p.c
	local vivants = Titans.vivants()
	if p.reglages.objectif == "defense" then
		if p.pauseFin then
			if t > p.pauseFin then
				p.pauseFin = nil
				p.vague += 1
				p.resteVague = p.parVague[p.vague]
				tous("vague", p.vague, p.vagues)
				etat(p)
			end
			return
		end
		if p.resteVague > 0 and vivants < c.actifs and t > p.prochain then
			p.prochain = t + CM.DelaiArrivee
			p.resteVague -= 1
			naitre(p.map.arrivees, c)
		elseif p.resteVague <= 0 and vivants == 0 then
			if p.vague >= p.vagues then
				Partie.terminer(true, "La porte a tenu")
			else
				p.pauseFin = t + CM.Defense.pause
				tous("pause", CM.Defense.pause)
			end
		end
		return
	end
	-- Élimination
	if p.sortis < p.total and vivants < c.actifs and t > p.prochain then
		p.prochain = t + (if p.sortis < c.actifs then 0.2 else CM.DelaiArrivee) -- les premiers sont déjà là quand on saute
		naitre(if p.sortis < c.actifs then p.map.apparitions else p.map.arrivees, c)
	elseif p.tues >= p.total then
		Partie.terminer(true, "Tous les titans sont abattus")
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
	local Noms = require(Vertige.Config.Noms)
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
	local p: any = { reglages = r, finie = false, tues = 0, sortis = 0, total = 0, prochain = 0, debut = os.clock(), vague = 0, vagues = 0, tempsMax = CM.TempsMax, prochainEnvoi = 0 }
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
	while pretes < nombre and os.clock() - attente < 14 do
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
		p.boss = Titans.creer({
			modele = r.id, type = "boss", taille = b.taille, vie = vie, degats = rang.degats, marche = b.vitesse, course = b.course, rotation = b.rotation,
			vue = 2000, delai = b.delai, attaques = {}, position = map.boss, lacet = 0, boss = comportement, fixe = false,
		})
		comportement.t = p.boss
	elseif r.mode == "mission" then
		local c = CM.Rangs[r.rang]
		p.c = c
		p.total = c.titans
		if r.objectif == "defense" then
			p.vagues = CM.Defense.vagues
			p.parVague = {}
			local reste = c.titans
			for i = 1, p.vagues do
				local n = if i == p.vagues then reste else math.round(c.titans * (0.22 + 0.11 * i))
				n = math.min(n, reste)
				p.parVague[i] = n
				reste -= n
			end
			p.viePorte = CM.Defense.viePorte
			p.pauseFin = p.debut + 5
			p.resteVague = 0
			Titans.porte = { position = Vector3.new(map.objectif.X, map.hauteur(map.objectif.X, map.objectif.Z), map.objectif.Z), rayon = CM.Defense.rayon, interet = CM.Defense.interet }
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
	Reseau.Partie:FireClient(j, "debut", p.reglages, idMap, workspace:GetServerTimeNow(), if p.boss then { id = p.boss.id, taille = p.boss.taille } else nil)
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

-- Rejouer la même partie avec les joueurs encore là.
function Partie.rejouer()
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
	Partie.lancer(p.reglages, joueurs)
end

Combat.brancher()
return Partie
