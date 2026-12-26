--!strict
-- Les sérums : la transformation, puis le titan du joueur : coups, garde, énergie, capacités.
-- Ce que chaque titan sait faire est dans le dossier Formes, un fichier par titan. Ici : ce qui est commun à tous.
-- Le client joue ses gestes tout de suite ; le serveur vérifie et compte les dégâts.
local Vertige = game:GetService("ReplicatedStorage").Vertige
local C = require(Vertige.Config.Formes)
local T = require(Vertige.Config.TransformationConfig)
local Colossal = require(Vertige.Config.ColossalConfig)
local Capacites = require(Vertige.Commun.Capacites)
local Gestes = require(Vertige.Commun.Gestes)
local Maths = require(Vertige.Commun.Maths)
local Reseau = require(Vertige.Commun.Reseau)
local Donnees = require(script.Parent.Donnees)
local Gardien = require(script.Parent.Gardien)
local Navigation = require(script.Parent.Navigation)
local Etat = require(script.Parent.Etat)
local Titans = require(script.Parent.Titans)
local Joueurs = require(script.Parent.Joueurs)
local Carte = require(script.Parent.Carte)
local Commun = require(script.Parent.Formes.Commun)
local Explosion = require(script.Parent.Explosion)
local Serums = {}
local HAUT = Vector3.new(0, 1, 0)

-- Un module par titan. Il peut avoir : A, E, R, T (les capacités), encore (2e appui), coups, coup, fin.
local Modules: { [string]: any } = {
	assaillant = require(script.Parent.Formes.Assaillant),
	feminin = require(script.Parent.Formes.Feminin),
	cuirasse = require(script.Parent.Formes.Cuirasse),
	colossal = require(script.Parent.Formes.Colossal),
	bestial = require(script.Parent.Formes.Bestial),
	marteau = require(script.Parent.Formes.Marteau),
}
Serums.Modules = Modules

local function avertir(e: Etat.Joueur, texte: string)
	Reseau.Combat:FireClient(e.joueur, "avis", texte)
end

local function placeLibre(p: Vector3): Vector3?
	local sol = Vector3.new(p.X, Navigation.sol(p.X, p.Z), p.Z)
	if Navigation.degage(sol, C.Espace) then
		return sol
	end
	for r = 15, T.Cherche, 15 do
		for k = 0, 11 do
			local a = k / 12 * math.pi * 2
			local q = Vector3.new(p.X + math.cos(a) * r, 0, p.Z + math.sin(a) * r)
			if Navigation.degage(q, C.Espace) then
				return Vector3.new(q.X, Navigation.sol(q.X, q.Z), q.Z)
			end
		end
	end
	return nil
end

function Serums.creer(e: Etat.Joueur, id: string): Etat.Forme
	local forme = C.Formes[id]
	local t = os.clock()
	local p = Donnees.de(e.joueur)
	return {
		cases = Capacites.ordre(id, p and p.capacites[id]), sort = false, veutSortir = false, -- ses trois capacités ; vrai pendant qu'il se détransforme
		id = id, e = e, taille = forme.taille, debut = t, fin = t + C.Duree, vie = forme.vie, energie = C.Energie, armure = if forme.armure then forme.armure.points else 0, rythme = forme.rythme,
		dernierCoup = 0, charge = 0, attentes = { A = 0, E = 0, R = 0, T = 0 },
		garde = false, gardeDebut = 0, gardeFin = 0, contre = 0,
		vite = 1, durci = 0, rage = 0, fatigue = 0, reductionFin = 0, vapeur = 0, hypnose = 0, porteFin = 0,
		serie = 0, serieId = nil, tient = nil, arme = nil, direction = nil, point = nil,
	}
end

function Serums.demander(e: Etat.Joueur, regard: Vector3?)
	local r = e.racine
	if not r or not Etat.actif(e) or e.forme or e.pris then
		return
	end
	local p = Donnees.de(e.joueur)
	local id = p and p.serum
	if not p or not id or not (p.serums[id] or Donnees.serumsLibres()) then
		avertir(e, "Équipe d'abord un sérum dans l'inventaire.")
		return
	end
	local forme = C.Formes[id]
	if not forme or not forme.modele then
		avertir(e, "Ce sérum attend encore son modèle 3D.")
		return
	end
	if e.jauge < 0.999 then
		avertir(e, "La jauge de sérum n'est pas pleine.")
		return
	end
	local dir = Maths.unite(if regard and Maths.fini(regard) then Maths.plat(regard) else Maths.plat(r.CFrame.LookVector), Vector3.new(0, 0, -1))
	-- Le Colossal, une fois par mission : l'explosion rase tout, seuls le grand mur et les limites de la map peuvent l'en empêcher.
	local explose = id == "colossal" and Carte.explosions < Colossal.ParMission
	local place: Vector3?, centre: Vector3? = nil, nil
	if explose then
		place, centre = Explosion.place(r.Position, dir)
	else
		place = placeLibre(r.Position)
	end
	if not place then
		avertir(e, if explose then Colossal.Refus else T.Refus)
		return
	end
	if centre and Maths.plat(centre - place).Magnitude > 1 then
		dir = Maths.unite(Maths.plat(centre - place)) -- il regarde l'explosion
	end
	-- Réservé avant toute attente : impossible de lancer deux fois.
	e.enScene = true
	e.jauge = 0
	e.coupes += 1
	local duree = T.duree(id, explose)
	local lacet = Maths.lacet(dir)
	Gardien.libere(e.joueur, duree + 3)
	Joueurs.envoyerArmes(e)
	Etat.diffuser(Reseau.Forme, "scene", e.joueur.UserId, id, place, lacet, workspace:GetServerTimeNow(), centre)
	local perso = e.perso
	if explose then
		e.protege = os.clock() + duree + 1 -- rien ne l'atteint pendant la scène
		Explosion.lancer(centre :: Vector3, os.clock() + T.naissance(id) + Colossal.Silence, e, place, function(): boolean
			return e.perso == perso and e.vivant
		end)
	end
	task.delay(T.naissance(id), function()
		if e.perso ~= perso or not e.vivant or explose then
			return
		end
		-- L'onde de choc repousse les titans.
		local rayon = T.RayonSouffle * T.Titans[id].souffle
		if id == "colossal" then
			-- Tout ce qui l'entoure est cassé, du plus proche au plus loin.
			local modele = Carte.modele
			for i = 1, 6 do
				task.delay((i - 1) * 0.14, function()
					if Carte.modele == modele then
						Carte.ecrouler(place, Colossal.Ecroule * i / 6)
					end
				end)
			end
		end
		for _, t in table.clone(Titans.liste) do
			local v = Maths.plat(t.pos - place)
			if not t.mort and v.Magnitude < rayon + t.taille * 0.3 and not t.boss then
				Titans.etourdir(t, 1.8, Maths.unite(v) * 24)
			end
		end
	end)
	task.delay(duree, function()
		if e.perso ~= perso or not e.vivant then
			e.enScene = false
			return
		end
		e.enScene = false
		e.forme = Serums.creer(e, id)
		e.protege = os.clock() + 0.4
		Etat.diffuser(Reseau.Forme, "debut", e.joueur.UserId, id, C.Duree)
	end)
end

function Serums.finir(e: Etat.Joueur, raison: string)
	local f = e.forme
	if not f then
		return
	end
	e.forme = nil
	e.jauge = 0
	e.protege = os.clock() + C.Protection
	if Modules[f.id].fin then
		Modules[f.id].fin(e, f)
	end
	Gardien.libere(e.joueur, 2.5)
	Etat.diffuser(Reseau.Forme, "fin", e.joueur.UserId, raison)
	Joueurs.envoyerArmes(e)
end
Commun.finir = Serums.finir

-- Il se détransforme : il s'accroupit, la vapeur sort de sa nuque, puis le joueur sort. Rien ne l'atteint pendant ce temps.
function Serums.sortir(e: Etat.Joueur, raison: string)
	local f = e.forme
	if not f or f.sort or not Etat.actif(e) then
		return
	end
	local t = os.clock()
	if f.hypnose > t or f.porteFin > t or f.tient then
		return -- tenu, ou il tient quelqu'un : on attend
	end
	f.sort = true
	Serums.baisser(e, f)
	f.charge = t + T.Sortie.duree + 1
	e.protege = math.max(e.protege, t + T.Sortie.duree + 0.5)
	Etat.diffuser(Reseau.Forme, "sortie", e.joueur.UserId, workspace:GetServerTimeNow())
	task.delay(T.Sortie.duree, function()
		if e.forme == f then
			Serums.finir(e, raison)
		end
	end)
end

-- La touche 5. Au milieu d'un coup ou d'une capacité, on retient la demande : il sort dès que le geste est fini.
function Serums.vouloirSortir(e: Etat.Joueur)
	local f = e.forme
	if not f or f.sort or f.veutSortir or os.clock() - f.debut <= 1 then
		return
	end
	f.veutSortir = true
	task.spawn(function()
		local limite = os.clock() + 4
		while e.forme == f and not f.sort and os.clock() < limite do
			local t = os.clock()
			-- Épuisé après sa rage, ou une arme qui se forme : rien ne l'empêche de sortir.
			if t > f.charge or f.formation == f.charge or (t > f.rage and f.charge <= f.fatigue) then
				Serums.sortir(e, "voulu")
			end
			task.wait(0.05)
		end
		f.veutSortir = false
	end)
end

Joueurs.surForme = function(e: any, degats: number, dir: Vector3, par: any)
	Commun.encaisser(e, degats, dir, {}, par)
end

-- Tenu, jeté ou hypnotisé : il ne peut plus rien faire.
local function impuissant(f: Etat.Forme, t: number): boolean
	return f.sort or f.hypnose > t or f.porteFin > t
end

-------------------------------------------------------------- Coups
local COMBOS = { "coups", "avant", "cote", "arriere", "sol", "haut" }
local function permis(f: Etat.Forme, geste: string): boolean
	local m = Modules[f.id]
	local listes = if m.coups then m.coups(f) else C.Formes[f.id]
	for _, nom in COMBOS do
		if listes[nom] and table.find(listes[nom], geste) then
			return true
		end
	end
	return false
end
local SOL = { ecraser = true, raser = true, marteau = true, masse_haut = true, coup_pied_lourd = true } :: { [string]: boolean }

-- Le client donne le geste et la hauteur visée.
function Serums.coup(e: Etat.Joueur, demande: any, visee: any, final: any)
	local f = e.forme
	if not f or not Etat.actif(e) or type(demande) ~= "string" then
		return
	end
	local geste: string = demande
	local g = Gestes.Liste[geste]
	local v = Gardien.nombre(visee, -1, 1)
	if not g or not v or not permis(f, geste) then
		return
	end
	local t = os.clock()
	local attente = (g.impacts[1] + 0.1) / f.rythme
	if t - f.dernierCoup < attente * 0.8 or t < f.charge or impuissant(f, t) or f.tient then
		return
	end
	f.dernierCoup = t
	Serums.baisser(e, f)
	for j in Etat.joueurs do
		if j ~= e.joueur then
			Reseau.Forme:FireClient(j, "geste", e.joueur.UserId, geste, workspace:GetServerTimeNow(), f.rythme, v)
		end
	end
	local forme = C.Formes[f.id]
	local base = string.gsub(geste, "_g$", "")
	local q: any = {}
	local m = Modules[f.id]
	local degats = C.Coup * (C.Force[base] or 1) * (forme.forceCoup or 1) * (if m.coup then m.coup(e, f, geste, q, final == true) else 1)
	task.delay(g.impacts[1] / f.rythme, function()
		if not Commun.tient(e, f) or impuissant(f, os.clock()) then
			return
		end
		local touches = {}
		local rayon = C.RayonCoup * f.taille * 0.62 * (if f.arme and g.main == "poignetD" then 1.25 else 1)
		local a = Commun.main(e, geste, g.impacts[1] - 0.03, v)
		local b = Commun.main(e, geste, g.impacts[1] + (g.fenetre or 0.14) * 0.7, v)
		local n = Commun.zone(e, a, rayon, degats, q, touches) + Commun.zone(e, (a + b) / 2, rayon, degats, q, touches) + Commun.zone(e, b, rayon, degats, q, touches)
		if SOL[base] or b.Y - (e.racine :: BasePart).Position.Y + 3 < f.taille * 0.14 then
			Commun.zone(e, Vector3.new(b.X, (e.racine :: BasePart).Position.Y, b.Z), rayon * 1.5, degats * 0.7, q, touches)
		end
		Carte.ecrouler(b, f.taille * (if q.casse then 0.22 else 0.1))
		if n > 0 then
			Commun.impact(e, b, math.clamp(degats / C.Coup, 0.6, 2.4))
		end
	end)
end

-------------------------------------------------------------- Garde
function Serums.baisser(e: Etat.Joueur, f: Etat.Forme)
	if f.garde then
		f.garde = false
		f.gardeFin = os.clock()
		Commun.etat(e, "garde", false)
	end
end
function Serums.garde(e: Etat.Joueur, actif: any)
	local f = e.forme
	if not f or f.sort or not Etat.actif(e) or type(actif) ~= "boolean" or actif == f.garde then
		return
	end
	local t = os.clock()
	if not actif then
		Serums.baisser(e, f)
	elseif t > f.charge and not impuissant(f, t) and not f.tient and f.energie > 4 then
		f.garde = true
		-- Tapoter la garde sans arrêt n'ouvre pas la fenêtre du contre.
		f.gardeDebut = if t - f.gardeFin > 0.4 then t else 0
		Commun.etat(e, "garde", true)
	end
end

-------------------------------------------------------------- Capacités : celles des cases 2, 3 et 4
function Serums.pouvoir(e: Etat.Joueur, touche: any, cible: any, force: any)
	local f = e.forme
	if not f or not e.racine or not Etat.actif(e) or type(touche) ~= "string" or not table.find(f.cases, touche) then
		return
	end
	local t = os.clock()
	if impuissant(f, t) then
		return
	end
	local m = Modules[f.id]
	local point = Gardien.vecteur(cible)
	if m.encore and m.encore(e, f, touche, point) then
		return
	end
	local k = C.Capacites[f.id][touche]
	if f.tient or t < f.charge or t < f.attentes[touche] or f.energie < k.cout then
		return
	end
	-- L'attente commence tout de suite : deux demandes ne passent jamais ensemble.
	f.attentes[touche] = t + k.attente
	Serums.baisser(e, f)
	local action = m[touche] or Commun.ondeAuSol
	if action(e, f, point, Gardien.nombre(force, 0, 1)) == false then
		f.attentes[touche] = 0
		return
	end
	Commun.payer(e, k.cout)
	Reseau.Forme:FireClient(e.joueur, "attentes", touche, k.attente)
end

-- Zone de test (Studio) : rejoue la capacité tout de suite, à vitesse normale ou au ralenti. Marteau d'armes : épée et marteau à tour de rôle.
function Serums.essayer(e: Etat.Joueur, vite: number)
	local f = e.forme :: any
	if not f or not Etat.actif(e) or os.clock() < f.charge then
		return
	end
	local touche = if f.id == "marteau" and f.arme == "epee" then "E" else "A"
	f.vite = math.clamp(vite, 0.1, 1)
	f.energie = C.Energie
	f.attentes[touche] = 0
	Modules[f.id][touche](e, f, (e.racine :: BasePart).Position + (e.racine :: BasePart).CFrame.LookVector * 300, 1)
	f.vite = 1
end

-- Où il regarde, pendant qu'il vise ou qu'il porte quelqu'un.
function Serums.direction(e: Etat.Joueur, dir: any, point: any)
	local f = e.forme
	local v = Gardien.vecteur(dir)
	if f and v and v.Magnitude > 0.1 then
		f.direction = v.Unit
		f.point = Gardien.vecteur(point)
	end
end

local reste = 0
function Serums.avancer(dt: number)
	reste += dt
	if reste < 0.1 then
		return
	end
	local pas = reste
	reste = 0
	local t = os.clock()
	for _, e in Etat.joueurs do
		local f = e.forme
		local r = e.racine
		if f and r then
			f.energie = math.min(C.Energie, f.energie + (if f.garde then 0 else C.EnergieRegain) * pas)
			if t > f.fin then
				Serums.sortir(e, "temps")
			elseif not C.Formes[f.id].toits and Maths.plat(r.AssemblyLinearVelocity).Magnitude > C.SeuilMaisons * math.min(1, 48 / f.taille) and r.Position.Y - 3 - Navigation.sol(r.Position.X, r.Position.Z) < 14 then
				Carte.ecrouler(r.Position, f.taille * 0.13)
			end
		end
	end
end
local _ = HAUT

return Serums
