--!strict
-- Les sérums : la transformation, les coups et les pouvoirs des joueurs devenus titans.
-- Le client joue ses gestes tout de suite ; le serveur vérifie et compte les dégâts.
local Vertige = game:GetService("ReplicatedStorage").Vertige
local C = require(Vertige.Config.Formes)
local CT = require(Vertige.Config.Titans)
local T = require(Vertige.Config.Transformation)
local Rigs = require(Vertige.Commun.Rigs) :: any
local Squelette = require(Vertige.Commun.Squelette)
local Animateur = require(Vertige.Commun.Animateur)
local Gestes = require(Vertige.Commun.Gestes)
local Maths = require(Vertige.Commun.Maths)
local Reseau = require(Vertige.Commun.Reseau)
local Donnees = require(script.Parent.Donnees)
local Gardien = require(script.Parent.Gardien)
local Navigation = require(script.Parent.Navigation)
local Etat = require(script.Parent.Etat)
local Titans = require(script.Parent.Titans)
local Joueurs = require(script.Parent.Joueurs)
local Combat = require(script.Parent.Combat)
local Carte = require(script.Parent.Carte)
local Serums = {}
local P = C.Pouvoirs
local SERIE = { "direct", "coude", "genou", "pied_retourne", "balayage_jambe" } -- l'enchaînement du Titan Féminin
local HAUT = Vector3.new(0, 1, 0)

-- Rythme des gestes d'une forme : le Féminin 30 % plus vite, le Colossal 40 % plus lent.
local RYTHME: { [string]: number } = { assaillant = 1.08, feminin = 1.3, cuirasse = 0.9, colossal = 0.6, bestial = 1 }
Serums.Rythme = RYTHME

local function avertir(e: Etat.Joueur, texte: string)
	Reseau.Combat:FireClient(e.joueur, "avis", texte)
end

local function placeLibre(p: Vector3): Vector3?
	local sol = Vector3.new(p.X, Navigation.sol(p.X, p.Z), p.Z)
	if Navigation.degage(sol, C.Espace) then
		return sol
	end
	for r = 15, 180, 15 do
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

function Serums.demander(e: Etat.Joueur, longue: boolean, regard: Vector3?)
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
	local place = placeLibre(r.Position)
	if not place then
		avertir(e, "Pas assez de place ici.")
		return
	end
	-- Réservé avant toute attente : impossible de lancer deux fois.
	e.enScene = true
	e.jauge = 0
	e.coupes += 1
	local premiere = e.coupes == 1 or longue
	local duree = if premiere then T.Duree else T.DureeCourte
	local dir = if regard and Maths.fini(regard) then Maths.plat(regard) else r.CFrame.LookVector
	local lacet = Maths.lacet(Maths.unite(dir))
	Gardien.libere(e.joueur, duree + 3)
	Joueurs.envoyerArmes(e)
	Etat.diffuser(Reseau.Forme, "scene", e.joueur.UserId, id, place, lacet, workspace:GetServerTimeNow(), premiere)
	local perso = e.perso
	task.delay(duree * 0.62, function()
		-- L'onde de choc repousse les titans sans les tuer.
		for _, t in Titans.liste do
			local v = Maths.plat(t.pos - place)
			if not t.mort and v.Magnitude < T.RayonSouffle + t.taille * 0.3 and not t.boss then
				Titans.etourdir(t, 1.8, Maths.unite(v) * 24)
			end
		end
	end)
	task.delay(duree, function()
		if e.perso ~= perso or not e.vivant then
			e.enScene = false
			return
		end
		local t = os.clock()
		e.enScene = false
		e.forme = {
			id = id, fin = t + C.Duree, vie = C.Vie, taille = forme.taille, dernierCoup = 0, p1 = 0, p2 = 0,
			reduction = nil, reductionFin = 0, durci = 0, debut = t, charge = 0, rythme = RYTHME[id] or 1, serie = 0, bloc = false,
		}
		e.protege = t + 0.4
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
	Gardien.libere(e.joueur, 2.5)
	Etat.diffuser(Reseau.Forme, "fin", e.joueur.UserId, raison)
	Joueurs.envoyerArmes(e)
end

Joueurs.surForme = function(e: any, degats: number)
	local f = e.forme
	if not f then
		return
	end
	local d = degats * C.Degats
	if f.reductionFin > os.clock() then
		d *= 1 - P.Blindage.reduction
	end
	f.vie = math.max(0, f.vie - d)
	Reseau.Forme:FireClient(e.joueur, "vie", f.vie / C.Vie)
	if f.vie <= 0 then
		Serums.finir(e, "vaincu")
	end
end

-- Dégâts d'un joueur titan sur un titan.
local function toucher(e: Etat.Joueur, t: any, degats: number, partBoss: number, point: Vector3, sonne: number?)
	local f = e.forme
	if t.mort then
		return
	end
	local d = degats
	if t.boss then
		d *= partBoss
		if t.boss.briser then
			if f and f.durci > os.clock() then
				t.boss.briser(t) -- le poing durci casse l'armure
			else
				d *= 0.35
			end
		end
	end
	Reseau.Combat:FireClient(e.joueur, "coup", t.id, "corps", "titan", math.round(d), point)
	e.stats.gros = math.max(e.stats.gros, d)
	if not Combat.blesser(t, d, e, true) and not t.boss then
		Titans.etourdir(t, sonne or CT.EtourdiFrappe, Maths.unite(Maths.plat(t.pos - (e.racine :: BasePart).Position)) * C.PousseeCoup)
	end
end

local function zone(e: Etat.Joueur, centre: Vector3, rayon: number, degats: number, partBoss: number, touches: { [any]: boolean }?, sonne: number?): number
	local n = 0
	for _, t in table.clone(Titans.liste) do
		if not t.mort and not (touches and touches[t]) then
			-- Le corps d'un titan est une colonne, du sol à la tête.
			local bas, haut = t.pos + HAUT * t.taille * 0.08, t.pos + HAUT * t.taille * (if t.etat == "genoux" then 0.7 else 0.95)
			local d = Maths.distanceSegment(centre, bas, haut)
			if d < rayon + t.taille * 0.16 then
				if touches then
					touches[t] = true
				end
				n += 1
				toucher(e, t, degats, partBoss, centre, sonne)
			end
		end
	end
	return n
end

local squelettes: { [string]: any } = {}
local function main(e: Etat.Joueur, geste: string, tg: number, visee: number): Vector3
	local f = e.forme :: Etat.Forme
	local forme = C.Formes[f.id]
	local cle = forme.modele .. f.taille
	local s = squelettes[cle]
	if not s then
		s = Squelette.creer(f.taille, Rigs[forme.modele])
		squelettes[cle] = s
	end
	local pose = {}
	local bas = Animateur.poseServeur(s, Titans.posture(forme.modele), geste, tg, pose, visee)
	local r = e.racine :: BasePart
	local _, lacet = r.CFrame:ToOrientation()
	local racine = CFrame.new(r.Position - HAUT * (3 + bas)) * CFrame.Angles(0, lacet, 0)
	local g = Gestes.Liste[geste]
	return Squelette.os(s, racine, pose, g.main or "poignetD") * Vector3.new(0, -s.longueurs.main * 0.6, 0)
end

-- Coup de poing ou de pied. Le client donne le geste et la hauteur visée.
function Serums.coup(e: Etat.Joueur, demande: any, visee: any, final: any)
	local f = e.forme
	if not f or not Etat.actif(e) or type(demande) ~= "string" then
		return
	end
	local geste: string = demande
	local forme = C.Formes[f.id]
	local g = Gestes.Liste[geste]
	local v = Gardien.nombre(visee, -0.95, 0.95)
	if not g or not v or not (table.find(forme.coups, geste) or (f.serie > 0 and table.find(SERIE, geste))) then
		return
	end
	local t = os.clock()
	local attente = (g.impacts[1] + 0.1) / f.rythme
	if t - f.dernierCoup < attente * 0.8 or t < f.charge then
		return
	end
	f.dernierCoup = t
	for j in Etat.joueurs do
		if j ~= e.joueur then
			Reseau.Forme:FireClient(j, "geste", e.joueur.UserId, geste, workspace:GetServerTimeNow(), f.rythme, v)
		end
	end
	local degats, part = C.Coup, C.CoupBoss
	if f.serie > 0 then
		f.serie -= 1
		degats = if f.serie == 0 and final == true then P.Enchainement.final else P.Enchainement.degats
	elseif f.durci > t then
		degats, part = P.PoingDurci.degats, P.PoingDurci.contreBoss
	end
	if f.id == "colossal" then
		degats *= 1.6
	end
	task.delay(g.impacts[1] / f.rythme, function()
		if e.forme ~= f or not Etat.actif(e) then
			return
		end
		local touches = {}
		local rayon = C.RayonCoup * f.taille * 0.62
		local a = main(e, geste, g.impacts[1] - 0.03, v)
		local b = main(e, geste, g.impacts[1] + (g.fenetre or 0.14) * 0.7, v)
		local n = zone(e, a, rayon, degats, part, touches) + zone(e, (a + b) / 2, rayon, degats, part, touches) + zone(e, b, rayon, degats, part, touches)
		if geste == "ecraser" or geste == "marteau" then
			zone(e, Vector3.new(b.X, (e.racine :: BasePart).Position.Y, b.Z), rayon * 1.5, degats * 0.7, part, touches)
		end
		Carte.ecrouler(b, f.taille * 0.1)
		if n > 0 then
			Etat.diffuser(Reseau.Forme, "impact", e.joueur.UserId, b)
		end
	end)
end

-- Clic droit : attraper le titan le plus proche et l'écraser.
function Serums.saisir(e: Etat.Joueur)
	local f = e.forme
	local r = e.racine
	local t = os.clock()
	if not f or not r or not Etat.actif(e) or t - f.dernierCoup < 1.4 / f.rythme then
		return
	end
	f.dernierCoup = t
	Etat.diffuser(Reseau.Forme, "geste", e.joueur.UserId, "attraper", workspace:GetServerTimeNow(), f.rythme, 0)
	task.delay(Gestes.Liste.attraper.impacts[1] / f.rythme, function()
		if e.forme ~= f or not Etat.actif(e) then
			return
		end
		local devant = Maths.plat(r.CFrame.LookVector)
		local meilleur, mieux = nil, f.taille * 0.95
		for _, o in Titans.liste do
			local v = Maths.plat(o.pos - r.Position)
			local d = v.Magnitude - o.taille * 0.15
			if not o.mort and d < mieux and Maths.unite(v):Dot(Maths.unite(devant)) > 0.4 then
				meilleur, mieux = o, d
			end
		end
		if meilleur then
			local point = meilleur.pos + HAUT * meilleur.taille * 0.8
			toucher(e, meilleur, if meilleur.taille < f.taille * 0.8 then 9999 else C.Coup * 1.6, C.CoupBoss, point, 2)
			Etat.diffuser(Reseau.Forme, "impact", e.joueur.UserId, point)
		end
	end)
end

-- Position de la tête d'un joueur titan.
local function tete(e: Etat.Joueur): Vector3
	return (e.racine :: BasePart).Position + HAUT * ((e.forme :: Etat.Forme).taille * 0.92)
end

function Serums.pouvoir(e: Etat.Joueur, numero: any, cible: any, force: any)
	local f = e.forme
	local r = e.racine
	if not f or not r or not Etat.actif(e) or (numero ~= 1 and numero ~= 2) then
		return
	end
	local t = os.clock()
	local attente = if numero == 1 then f.p1 else f.p2
	if t < attente or t < f.charge then
		return
	end
	local uid = e.joueur.UserId
	local point = Gardien.vecteur(cible)
	local id = f.id
	-- L'attente du pouvoir commence tout de suite : deux demandes ne passent jamais ensemble.
	if numero == 1 then
		f.p1 = t + C.Pouvoir1
	else
		f.p2 = t + C.Pouvoir2
	end
	local function annoncer(nom: string, ...: any)
		Etat.diffuser(Reseau.Forme, "pouvoir", uid, nom, workspace:GetServerTimeNow(), ...)
	end
	if id == "assaillant" and numero == 1 then
		f.durci = t + P.PoingDurci.montee + P.PoingDurci.duree
		annoncer("PoingDurci", P.PoingDurci.duree)
	elseif id == "assaillant" then
		annoncer("Charge", P.Charge.duree)
		f.charge = t + P.Charge.duree
		local touches = {}
		task.spawn(function()
			while e.forme == f and os.clock() < f.charge and Etat.actif(e) do
				local p = r.Position
				Carte.ecrouler(p, f.taille * 0.24)
				zone(e, p + HAUT * f.taille * 0.5 + Maths.unite(Maths.plat(r.CFrame.LookVector)) * f.taille * 0.15, f.taille * 0.24, P.Charge.degats, C.CoupBoss, touches)
				task.wait(0.08)
			end
		end)
	elseif id == "feminin" and numero == 1 then
		f.serie = P.Enchainement.coups
		annoncer("Enchainement", P.Enchainement.coups)
		task.delay(P.Enchainement.coups * 1.2, function()
			f.serie = 0
		end)
	elseif id == "feminin" then
		if not point then
			f.p2 = t
			return
		end
		local v = point - r.Position
		local d = v.Magnitude
		if d > P.Bond.portee + 40 then
			point = r.Position + v / d * P.Bond.portee
			d = P.Bond.portee
		end
		local arrivee = Vector3.new(point.X, Navigation.sol(point.X, point.Z), point.Z)
		local duree = math.max(0.35, d / P.Bond.vitesse)
		f.charge = t + duree
		annoncer("Bond", arrivee, duree)
		task.delay(duree, function()
			if e.forme == f and Etat.actif(e) then
				zone(e, arrivee + HAUT * f.taille * 0.4, P.Bond.rayon, P.Bond.degats, C.CoupBoss, {})
				zone(e, arrivee, P.Bond.rayon * 1.2, P.Bond.degats * 0.6, C.CoupBoss, {})
			end
		end)
	elseif id == "cuirasse" and numero == 1 then
		f.reductionFin = t + P.Blindage.duree
		annoncer("Blindage", P.Blindage.duree)
	elseif id == "cuirasse" then
		annoncer("Rugissement", P.Rugissement.rayon)
		f.charge = t + 0.9
		task.delay(0.45, function()
			if e.forme ~= f then
				return
			end
			for _, o in Titans.liste do
				local v = Maths.plat(o.pos - r.Position)
				if not o.mort and v.Magnitude < P.Rugissement.rayon + o.taille * 0.2 then
					Titans.etourdir(o, if o.boss then 1 else P.Rugissement.duree, if o.boss then nil else Maths.unite(v) * 30)
				end
			end
		end)
	elseif id == "colossal" and numero == 1 then
		local reste = Maths.borne01((f.fin - t) / C.Duree)
		annoncer("Explosion", P.Explosion.charge, P.Explosion.rayon)
		f.charge = t + P.Explosion.charge
		f.fin = math.max(f.fin, t + P.Explosion.charge + 0.5)
		task.delay(P.Explosion.charge, function()
			if e.forme ~= f or not Etat.actif(e) then
				return
			end
			local degats = P.Explosion.degatsMin + (P.Explosion.degatsMax - P.Explosion.degatsMin) * reste
			local p = r.Position
			for _, o in table.clone(Titans.liste) do
				local d = Maths.plat(o.pos - p).Magnitude - o.taille * 0.15
				if not o.mort and d < P.Explosion.rayon then
					toucher(e, o, degats * (1 - 0.4 * d / P.Explosion.rayon), 0.45, o.pos + HAUT * o.taille * 0.6, 2.5)
				end
			end
			Carte.ecrouler(p, P.Explosion.rayon * 0.45)
			Serums.finir(e, "explosion")
		end)
	elseif id == "colossal" then
		annoncer("Jet", P.Jet.duree)
		f.charge = t + P.Jet.duree;
		(f :: any).direction = if point then Maths.unite(point - tete(e)) else r.CFrame.LookVector
		task.spawn(function()
			local cosinus = math.cos(math.rad(P.Jet.angle))
			while e.forme == f and os.clock() < f.charge and Etat.actif(e) do
				local o, dir = tete(e), (f :: any).direction :: Vector3
				for _, x in table.clone(Titans.liste) do
					if not x.mort then
						for _, k in { 0.25, 0.55, 0.85 } do
							local v = x.pos + HAUT * x.taille * k - o
							if v.Magnitude < P.Jet.portee + x.taille * 0.2 and Maths.unite(v):Dot(dir) > cosinus - x.taille * 0.12 / math.max(20, v.Magnitude) then
								toucher(e, x, P.Jet.degats * 0.25, C.CoupBoss * 1.5, x.pos + HAUT * x.taille * k, 0.5)
								break
							end
						end
					end
				end
				task.wait(0.25)
			end
		end)
	elseif id == "bestial" and numero == 1 then
		f.bloc = true
		annoncer("Arrachage", P.Arrachage.rayon)
		f.charge = t + 1
		Carte.ecrouler(r.Position, P.Arrachage.rayon * 0.6)
	elseif id == "bestial" then
		if not f.bloc or not point then
			f.p2 = t
			return
		end
		f.bloc = false
		local part = Gardien.nombre(force, 0.2, 1) or 1
		local depart = tete(e)
		local dir = Maths.unite(point - depart)
		local vitesse = dir * P.Fronde.vitesse * part + HAUT * 40
		annoncer("Fronde", depart, vitesse)
		task.spawn(function()
			local p, w = depart, vitesse
			for _ = 1, 200 do
				local q = p + w * 0.05
				w -= HAUT * 110 * 0.05
				local mur = Carte.rayon(p, q)
				local fin = if mur then mur.Position else nil
				if not fin then
					for _, x in Titans.liste do
						if not x.mort and Maths.distanceSegments(p, q, x.pos, x.pos + HAUT * x.taille * 0.95) < x.taille * 0.18 + 6 then
							fin = q
							break
						end
					end
				end
				if fin or q.Y < Navigation.sol(q.X, q.Z) or (q - depart).Magnitude > P.Fronde.portee then
					local ici = fin or q
					Etat.diffuser(Reseau.Forme, "impact", uid, ici)
					zone(e, ici, P.Fronde.rayon, P.Fronde.degats, 0.3, {})
					Carte.ecrouler(ici, P.Fronde.rayon * 0.6)
					return
				end
				p = q
				task.wait(0.05)
			end
		end)
	else
		return
	end
	Reseau.Forme:FireClient(e.joueur, "attentes", math.max(0, f.p1 - t), math.max(0, f.p2 - t))
end

function Serums.direction(e: Etat.Joueur, dir: any)
	local f = e.forme
	local v = Gardien.vecteur(dir)
	if f and v and v.Magnitude > 0.1 then
		(f :: any).direction = v.Unit
	end
end

local reste = 0
function Serums.avancer(dt: number)
	reste += dt
	if reste < 0.1 then
		return
	end
	reste = 0
	local t = os.clock()
	for _, e in Etat.joueurs do
		local f = e.forme
		local r = e.racine
		if f and r then
			if t > f.fin then
				Serums.finir(e, "temps")
			elseif Maths.plat(r.AssemblyLinearVelocity).Magnitude > C.SeuilMaisons then
				Carte.ecrouler(r.Position, f.taille * 0.13)
			end
		end
	end
end

return Serums
