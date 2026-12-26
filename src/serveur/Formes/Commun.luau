--!strict
-- Ce que tous les titans jouables partagent côté serveur : zones de touche, dégâts, garde, armure, énergie, saisie et projection.
-- Une « cible » est un titan du jeu (t) ou la forme d'un autre joueur (f, avec f.e). Rien de ce que dit le client n'est cru sur parole.
local Vertige = game:GetService("ReplicatedStorage").Vertige
local C = require(Vertige.Config.Formes)
local CT = require(Vertige.Config.Titans)
local Rigs = require(Vertige.Commun.Rigs) :: any
local Squelette = require(Vertige.Commun.Squelette)
local Animateur = require(Vertige.Commun.Animateur)
local Gestes = require(Vertige.Commun.Gestes)
local Maths = require(Vertige.Commun.Maths)
local Reseau = require(Vertige.Commun.Reseau)
local Serveur = script.Parent.Parent
local Gardien = require(Serveur.Gardien)
local Navigation = require(Serveur.Navigation)
local Etat = require(Serveur.Etat)
local Titans = require(Serveur.Titans)
local Combat = require(Serveur.Combat)
local Carte = require(Serveur.Carte)
local Commun = {}
local V = Vector3.new
local HAUT = V(0, 1, 0)
local plat = Maths.plat

Commun.finir = function(_e: any, _raison: string) end -- rempli par Serums

-------------------------------------------------------------- Messages
function Commun.annoncer(e: Etat.Joueur, nom: string, ...: any)
	Etat.diffuser(Reseau.Forme, "pouvoir", e.joueur.UserId, nom, workspace:GetServerTimeNow(), ...)
end
function Commun.geste(e: Etat.Joueur, nom: string, visee: number?, rythme: number?)
	local f = e.forme :: Etat.Forme
	Etat.diffuser(Reseau.Forme, "geste", e.joueur.UserId, nom, workspace:GetServerTimeNow(), rythme or f.rythme, visee or 0)
end
function Commun.etat(e: Etat.Joueur, cle: string, valeur: any)
	Etat.diffuser(Reseau.Forme, "etat", e.joueur.UserId, cle, valeur)
end
function Commun.impact(e: Etat.Joueur, point: Vector3, force: number?)
	Etat.diffuser(Reseau.Forme, "impact", e.joueur.UserId, point, force or 1)
end
-- Toujours le même titan, toujours là ?
function Commun.tient(e: Etat.Joueur, f: any): boolean
	return e.forme == f and Etat.actif(e) and e.racine ~= nil
end

-------------------------------------------------------------- Énergie
function Commun.payer(e: Etat.Joueur, cout: number): boolean
	local f = e.forme :: Etat.Forme
	if f.energie < cout then
		return false
	end
	f.energie -= cout
	Reseau.Forme:FireClient(e.joueur, "energie", f.energie)
	return true
end

-------------------------------------------------------------- Où est la main ? Où est la nuque ?
local squelettes: { [string]: any } = {}
local function squelette(f: any): any
	local modele = C.Formes[f.id].modele
	local cle = modele .. f.taille
	local s = squelettes[cle]
	if not s then
		s = Squelette.creer(f.taille, Rigs[modele])
		squelettes[cle] = s
	end
	return s
end
local pose: { [string]: CFrame } = {}
function Commun.os(e: Etat.Joueur, os_: string, geste: string?, tg: number?, hauteur: number?): CFrame
	local f = e.forme :: Etat.Forme
	local s = squelette(f)
	local bas = Animateur.poseServeur(s, C.Formes[f.id].modele, geste, tg or 0, pose, nil, hauteur)
	local r = e.racine :: BasePart
	local _, lacet = r.CFrame:ToOrientation()
	return Squelette.os(s, CFrame.new(r.Position - HAUT * (3 + bas)) * CFrame.Angles(0, lacet, 0), pose, os_)
end
-- Le poing, le pied ou la tête qui frappe, à un instant du geste. Avec une arme : le milieu de la lame ou la tête du marteau.
function Commun.main(e: Etat.Joueur, geste: string, tg: number, visee: number): Vector3
	local f = e.forme :: any
	local g = Gestes.Liste[geste]
	local s = squelette(f)
	local os_ = Commun.os(e, g.main or "poignetD", geste, tg, visee)
	local arme = f.arme and C.Formes[f.id].armes[f.arme]
	if arme and g.main == "poignetD" then
		local l = arme.longueur * f.taille * arme.frappe
		return os_ * V(0, -s.longueurs.main * 0.6, -l)
	end
	return os_ * V(0, -s.longueurs.main * 0.6 * (C.Formes[f.id].allonge or 1), 0)
end
function Commun.tete(e: Etat.Joueur): Vector3
	return (e.racine :: BasePart).Position + HAUT * ((e.forme :: Etat.Forme).taille * 0.92)
end
function Commun.avant(e: Etat.Joueur): Vector3
	return Maths.unite(plat((e.racine :: BasePart).CFrame.LookVector), V(0, 0, -1))
end

-------------------------------------------------------------- Les cibles
function Commun.duel(): boolean
	return C.Duel[Etat.mode] == true
end
function Commun.pos(x: any): Vector3 -- les pieds
	return if x.e then (x.e.racine :: BasePart).Position - HAUT * 3 else x.pos + HAUT * x.saut
end
function Commun.vivante(x: any): boolean
	if x.e then
		return x.e.forme == x and Etat.actif(x.e)
	end
	return not x.mort
end
function Commun.cibles(e: Etat.Joueur): { any }
	local liste: { any } = {}
	for _, t in Titans.liste do
		if not t.mort then
			table.insert(liste, t)
		end
	end
	if Commun.duel() then
		for _, o in Etat.joueurs do
			if o ~= e and o.forme and Etat.actif(o) then
				table.insert(liste, o.forme)
			end
		end
	end
	return liste
end
-- La cible la plus proche devant soi.
function Commun.devant(e: Etat.Joueur, portee: number, large: number?): any
	local r = (e.racine :: BasePart).Position
	local av = Commun.avant(e)
	local mieux, choix = math.huge, nil
	for _, x in Commun.cibles(e) do
		local v = plat(Commun.pos(x) - r)
		local d = v.Magnitude - x.taille * 0.15
		if d < portee and d < mieux and Maths.unite(v, av):Dot(av) > (large or 0.4) then
			mieux, choix = d, x
		end
	end
	return choix
end
function Commun.nuque(x: any): Vector3
	if x.e then
		return Commun.os(x.e, "cou") * V(0, x.taille * 0.02, x.taille * 0.05)
	end
	return Titans.point(x, "nuque")
end

-------------------------------------------------------------- Dégâts
export type Coup = { boss: number?, sonne: number?, pousse: number?, casse: boolean?, nuque: boolean?, sansGarde: boolean? }

-- Un joueur titan reçoit un coup (d'un titan ou d'un autre joueur). `source` : celui qui frappe, pour le contre.
function Commun.encaisser(e: Etat.Joueur, degats: number, dir: Vector3, o: Coup, source: any)
	local f = e.forme :: any
	if not f or e.protege > os.clock() then
		return
	end
	local forme = C.Formes[f.id]
	local t = os.clock()
	local d = degats * C.Degats
	local genre = "coup"
	-- La garde n'arrête que ce qui vient de devant.
	local face = Commun.avant(e):Dot(Maths.unite(plat(dir), -Commun.avant(e))) < 0.35
	if f.garde and face and not o.sansGarde then
		if f.id == "feminin" and source and t - f.gardeDebut < C.Contre.fenetre and t > f.contre then
			f.contre = t + C.Contre.attente
			Commun.contrer(e, source)
			return
		end
		local cout = C.EnergieGarde * math.clamp(degats / 60, 0.4, 2.2)
		if f.energie >= cout then
			d *= 1 - C.Garde
			f.energie -= cout
			genre = "garde"
			Reseau.Forme:FireClient(e.joueur, "energie", f.energie)
		else
			-- Garde brisée : plus assez d'énergie.
			f.energie = 0
			f.garde = false
			genre = "brise"
			Commun.etat(e, "garde", false)
			Reseau.Forme:FireClient(e.joueur, "energie", 0)
		end
	end
	if f.reductionFin > t then
		d *= 1 - C.Capacites.cuirasse.R.reduction
	elseif forme.armure and f.armure > 0 then
		local avant = Commun.stade(f)
		f.armure = math.max(0, f.armure - d * (if o.casse then 3 else 1))
		d *= 1 - forme.armure.reduction
		if o.nuque then
			d *= 1.6 -- la nuque reste moins bien protégée que le reste
		end
		if Commun.stade(f) ~= avant then
			Commun.etat(e, "armure", Commun.stade(f))
		end
	end
	if o.nuque then
		genre = "nuque"
	end
	f.vie = math.max(0, f.vie - d)
	Reseau.Forme:FireClient(e.joueur, "vie", f.vie / forme.vie, forme.armure and f.armure / forme.armure.points)
	Etat.diffuser(Reseau.Forme, "encaisse", e.joueur.UserId, dir, genre, (if genre == "garde" then 0.4 else 1) * (o.pousse or C.PousseeCoup) * math.clamp(54 / f.taille, 0.4, 1.4))
	if f.vie <= 0 then
		Commun.finir(e, "vaincu")
	end
end
-- L'armure du Cuirassé : 2 = entière, 1 = fissurée, 0 = cassée.
function Commun.stade(f: any): number
	local a = C.Formes[f.id].armure
	return if not a or f.armure <= 0 then 0 elseif f.armure < a.points * a.fissure then 1 else 2
end
-- Féminin : elle s'efface, puis riposte.
function Commun.contrer(e: Etat.Joueur, source: any)
	local f = e.forme :: any
	Commun.annoncer(e, "Contre")
	e.protege = os.clock() + 0.45
	f.dernierCoup = os.clock()
	task.delay(0.34, function()
		if Commun.tient(e, f) and Commun.vivante(source) then
			Commun.toucher(e, source, C.Contre.degats, Commun.pos(source) + HAUT * source.taille * 0.75, { sonne = 1.8, pousse = 40 })
		end
	end)
end

function Commun.toucher(e: Etat.Joueur, x: any, degats: number, point: Vector3, o: Coup?)
	local f = e.forme :: any
	local q: Coup = o or {}
	if not Commun.vivante(x) then
		return
	end
	local ici = (e.racine :: BasePart).Position
	local dir = Maths.unite(plat(Commun.pos(x) - ici), Commun.avant(e))
	local nuque = q.nuque or (point - Commun.nuque(x)).Magnitude < x.taille * 0.11
	local d = degats * (if nuque then C.Nuque else 1)
	if x.e then
		local d2 = d * C.CoupJoueur
		Reseau.Combat:FireClient(e.joueur, "coup", 0, if nuque then "nuque" else "corps", "titan", math.round(d2), point)
		Commun.encaisser(x.e, d2, dir, { pousse = q.pousse, casse = q.casse, nuque = nuque, sansGarde = q.sansGarde }, f)
		return
	end
	if x.boss then
		d *= q.boss or C.CoupBoss
		if x.boss.briser then
			if q.casse then
				x.boss.briser(x) -- les poings de diamant cassent l'armure
			else
				d *= 0.35
			end
		end
	end
	Reseau.Combat:FireClient(e.joueur, "coup", x.id, if nuque then "nuque" else "corps", "titan", math.round(d), point)
	e.stats.gros = math.max(e.stats.gros, d)
	if not Combat.blesser(x, d, e, true, dir) and not x.boss then
		Titans.etourdir(x, q.sonne or CT.EtourdiFrappe, dir * (q.pousse or C.PousseeCoup))
	end
end

-- Une boule de dégâts : le corps de chaque cible est une colonne, du sol à la tête.
function Commun.zone(e: Etat.Joueur, centre: Vector3, rayon: number, degats: number, o: Coup?, touches: { [any]: boolean }?): number
	local n = 0
	for _, x in Commun.cibles(e) do
		if not (touches and touches[x]) then
			local p = Commun.pos(x)
			local d = Maths.distanceSegment(centre, p + HAUT * x.taille * 0.08, p + HAUT * x.taille * (if x.etat == "genoux" then 0.7 else 0.95))
			if d < rayon + x.taille * 0.16 then
				if touches then
					touches[x] = true
				end
				n += 1
				Commun.toucher(e, x, degats, centre, o)
			end
		end
	end
	return n
end

-------------------------------------------------------------- Écraser le sol (capacité « Onde » : Assaillant, Cuirassé, Colossal, Bestial)
function Commun.ondeAuSol(e: Etat.Joueur, f: any): boolean
	local k = C.Capacites[f.id].T
	local dans = Gestes.Liste[k.geste].impacts[1] / (f.rythme * k.rythme)
	Commun.annoncer(e, "Onde", f.rythme * k.rythme)
	f.charge = os.clock() + dans + 0.45
	f.dernierCoup = os.clock()
	task.delay(dans, function()
		if not Commun.tient(e, f) then
			return
		end
		local p = (e.racine :: BasePart).Position - HAUT * 3 + Commun.avant(e) * f.taille * 0.3
		Carte.ecrouler(p, k.rayon * 0.75)
		for _, x in Commun.cibles(e) do
			local v = plat(Commun.pos(x) - p)
			if v.Magnitude < k.rayon + x.taille * 0.12 then
				-- Plus c'est loin, moins ça fait mal ; les gros sont seulement sonnés.
				local d = k.degats * (1 - 0.45 * math.clamp(v.Magnitude / k.rayon, 0, 1))
				if x.boss or x.taille > f.taille * 1.2 then
					Commun.toucher(e, x, d, Commun.pos(x) + HAUT * x.taille * 0.3, { sonne = 1.8 })
				else
					Commun.projeter(e, x, Maths.unite(v, Commun.avant(e)) * k.vitesse + HAUT * k.montee, d)
				end
			end
		end
	end)
	return true
end

-------------------------------------------------------------- Porter, jeter
-- Immobilise une cible. Un titan du jeu arrête de penser ; un joueur ne contrôle plus son titan.
function Commun.tenir(x: any, duree: number, geste: string, porteur: Etat.Joueur?)
	if x.e then
		x.porteFin = os.clock() + duree
		x.garde = false
		Gardien.libere(x.e.joueur, duree + 1)
		Etat.diffuser(Reseau.Forme, "porte", x.e.joueur.UserId, if porteur then porteur.joueur.UserId else 0, geste, duree)
	else
		Titans.interrompre(x)
		x.etat, x.finEtat, x.vitesse = "etourdi", os.clock() + duree, 0
		Titans.jouer(x, geste, 0, 1 / x.rythmeBase)
	end
end
function Commun.placer(x: any, p: Vector3, lacet: number?)
	if not x.e then
		local s = Navigation.sol(p.X, p.Z)
		x.pos, x.saut = V(p.X, s, p.Z), math.max(0, p.Y - s)
		x.lacet = lacet or x.lacet
	end
end
-- Jette une cible : elle vole, traverse les maisons, renverse les autres titans, puis roule au sol.
function Commun.projeter(e: Etat.Joueur, x: any, vitesse: Vector3, degats: number, depuis: Vector3?)
	local P = C.Projection
	local boss = x.boss ~= nil
	local v = if boss then vitesse * P.resistance else vitesse * math.clamp(54 / x.taille, 0.45, 1.3)
	local p = depuis or Commun.pos(x)
	local vol = 0.3
	do -- durée du vol, connue d'avance : tout le monde voit la même chose
		local q, w = p, v
		while vol < 4 do
			q += w * 0.05
			w -= HAUT * C.Gravite * 0.05
			vol += 0.05
			if q.Y <= Navigation.sol(q.X, q.Z) and w.Y < 0 then
				break
			end
		end
	end
	Commun.tenir(x, vol + P.ausol + P.releve, "projete", nil)
	local fin = if x.e then x.porteFin else x.finEtat
	if x.e then
		Etat.diffuser(Reseau.Forme, "projete", x.e.joueur.UserId, p, v, vol)
	end
	task.spawn(function()
		local touches = { [x] = true }
		local lacet = Maths.lacet(Maths.unite(-plat(v), V(0, 0, 1)))
		local t0, avant = os.clock(), os.clock()
		while os.clock() - t0 < vol do
			task.wait(0.05)
			if not Commun.vivante(x) then
				return
			end
			local dt = os.clock() - avant
			avant = os.clock()
			p += v * dt
			v -= HAUT * C.Gravite * dt
			p = V(p.X, math.max(p.Y, Navigation.sol(p.X, p.Z)), p.Z)
			Commun.placer(x, p, lacet)
			local centre = p + HAUT * x.taille * 0.4
			Carte.ecrouler(centre, x.taille * 0.2)
			if e.forme then
				Commun.zone(e, centre, P.rayonChoc, P.degatsAutres, { sonne = 1.6 }, touches)
			end
		end
		p = V(p.X, Navigation.sol(p.X, p.Z), p.Z)
		Commun.placer(x, p, lacet)
		Etat.diffuser(Reseau.Forme, "impact", e.joueur.UserId, p, 2)
		if not Commun.vivante(x) then
			return
		end
		if e.forme then
			Commun.toucher(e, x, degats, p + HAUT * x.taille * 0.3, { sansGarde = true, sonne = 0.1, pousse = 0 })
		end
		if x.e or not Commun.vivante(x) then
			return
		end
		x.etat, x.finEtat = "etourdi", math.max(os.clock() + 0.2, fin)
		Titans.jouer(x, "au_sol", 0, 1 / x.rythmeBase)
		task.wait(P.ausol)
		if Commun.vivante(x) and x.etat == "etourdi" then
			x.finEtat = os.clock() + P.releve
			Titans.jouer(x, "releve", 0, 1.5 / P.releve / x.rythmeBase)
		end
	end)
end

return Commun
