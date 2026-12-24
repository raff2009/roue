--!strict
-- Ce que tous les titans ennemis partagent : errer, voir, entendre, poursuivre, attaquer, perdre sa cible, chercher.
-- Chaque type (Normal, Rapide, Quatre, Deviant) ajoute son caractère dans son propre fichier.
local Vertige = game:GetService("ReplicatedStorage").Vertige
local CT = require(Vertige.Config.Titans)
local CE = require(Vertige.Config.Ennemis)
local Maths = require(Vertige.Commun.Maths)
local Gestes = require(Vertige.Commun.Gestes)
local Serveur = script.Parent.Parent
local Titans = require(Serveur.Titans)
local Etat = require(Serveur.Etat)
local Navigation = require(Serveur.Navigation)
local Carte = require(Serveur.Carte)
local Commun = {}
local P = CE.Perception
local V = Vector3.new
local h = Maths.hasard(os.time() % 65537)
Commun.h = h
local COS_VUE = math.cos(math.rad(P.angle))
local REGLE = { vue = 1, reaction = 1, ensemble = 2, anticipe = 0.2 } -- sans rang : à l'entraînement

local function regle(t: any): any
	return t.regle or REGLE
end
local function plat(a: Vector3, b: Vector3): number
	local x, z = a.X - b.X, a.Z - b.Z
	return math.sqrt(x * x + z * z)
end

-- 1. VOIR ET ENTENDRE -------------------------------------------------------------------------------

-- Un mur, une maison ou une colline cache-t-il ce point ?
function Commun.voit(t: any, p: Vector3): boolean
	local yeux = t.pos + V(0, t.saut + t.taille * (if t.type == "quatre" then 0.45 else 0.88), 0)
	local x = Carte.rayon(yeux, p)
	return x == nil or (x.Position - p).Magnitude < 7
end

local function devant(t: any, p: Vector3): boolean
	local d = plat(t.pos, p)
	return d < 1 or ((p.X - t.pos.X) * -math.sin(t.lacet) + (p.Z - t.pos.Z) * -math.cos(t.lacet)) / d > COS_VUE
end

-- Il a trouvé quelqu'un : il se fige, le fixe, puis part en courant.
function Commun.reperer(t: any, e: any)
	local deja = t.cible ~= nil
	t.cible = e
	t.vuA, t.vuOu = os.clock(), (Etat.corps(e))
	t.cherche, t.repos = nil, nil
	if not deja and not t.perche and t.comportement ~= "ignore" then
		t.humeur = "chasse"
		Titans.montrer(t, "fixer", P.fixe * regle(t).reaction * 1.15, 1 / math.max(0.5, regle(t).reaction))
	end
end

function Commun.oublier(t: any, ou: Vector3?)
	t.cible = nil
	t.humeur = "erre"
	if ou then
		t.cherche = { p = Navigation.pointLibre(ou, t.couche), fin = os.clock() + P.cherche + plat(ou, t.pos) / math.max(8, t.course), vite = true }
	end
end

-- Regarde autour de lui de temps en temps, chaque titan à son propre moment.
local function percevoir(t: any)
	local maintenant = os.clock()
	if maintenant < t.voir then
		return
	end
	local R = regle(t)
	t.voir = maintenant + (0.32 + Maths.tirer(h, 0, 0.2)) * R.reaction * (if t.distance and t.distance > 600 then 2 else 1)
	local vue = t.vue * R.vue
	local c = t.cible
	if c then
		if not Etat.actif(c) or (c.pris and c.pris ~= t) then
			Commun.oublier(t)
			c = nil
		else
			local p = (Etat.corps(c))
			if plat(p, t.pos) < vue * P.perte and Commun.voit(t, p) then
				t.vuA, t.vuOu = maintenant, p
			elseif maintenant - t.vuA > P.memoire then
				Commun.oublier(t, t.vuOu)
				c = nil
			end
		end
	end
	local meilleur: any, mieux = nil, if c then plat((Etat.corps(c)), t.pos) * 0.65 else math.huge
	for _, e in Etat.joueurs do
		if e ~= c and Etat.actif(e) and e.pris == nil then
			local p = (Etat.corps(e))
			local d = plat(p, t.pos) * (if e.forme then 0.6 else 1)
			if d < mieux and d < vue and (d < t.taille * P.proche or devant(t, p)) and Commun.voit(t, p) then
				meilleur, mieux = e, d
			end
		end
	end
	if meilleur then
		Commun.reperer(t, meilleur)
	elseif not c then
		-- L'ouïe : le gaz et les explosions l'attirent vers l'endroit d'où vient le bruit.
		for _, e in Etat.joueurs do
			local b = e.bruit
			if b and maintenant - b.t < 0.7 and plat(b.p, t.pos) < b.r * R.vue and (not t.cherche or t.cherche.bruit ~= b) then
				t.cherche = { p = Navigation.pointLibre(b.p + V(Maths.tirer(h, -12, 12), 0, Maths.tirer(h, -12, 12)), t.couche), fin = maintenant + P.cherche + plat(b.p, t.pos) / math.max(8, t.course), vite = true, bruit = b }
				t.repos = nil
				t.humeur = "cherche"
				if not t.attaque and not t.perche then
					Titans.montrer(t, "fixer", P.fixe * R.reaction, 1 / math.max(0.5, R.reaction))
				end
				break
			end
		end
	end
end

-- 2. SE PLACER AUTOUR DU JOUEUR ---------------------------------------------------------------------

-- Combien de titans attaquent déjà ce joueur ?
local function assaillants(t: any, e: any): number
	local n = 0
	for _, o in Titans.liste do
		if o ~= t and o.cible == e and o.look and ((o.attaque and o.attaque.a.degats > 0) or o.etat == "tenir") then
			n += 1
		end
	end
	return n
end

-- Les titans qui suivent le même joueur s'écartent les uns des autres : ils l'encerclent.
local function encercler(t: any, p: Vector3): Vector3
	local maintenant = os.clock()
	local dx, dz = t.pos.X - p.X, t.pos.Z - p.Z
	local d = math.sqrt(dx * dx + dz * dz)
	local a = math.atan2(dz, dx)
	if maintenant > (t.placeA or 0) then
		t.placeA = maintenant + 0.4 + Maths.tirer(h, 0, 0.2)
		local pousse = 0
		for _, o in Titans.liste do
			if o ~= t and o.cible == t.cible and not o.mort and plat(o.pos, p) < d * 1.4 + 20 then
				local ecart = Maths.ecartAngle(math.atan2(o.pos.Z - p.Z, o.pos.X - p.X), a)
				if math.abs(ecart) < 0.85 then
					pousse += (if ecart == 0 then (if t.id > o.id then 0.85 else -0.85) else math.sign(ecart) * (0.85 - math.abs(ecart)))
				end
			end
		end
		t.ecart = Maths.versNombre(t.ecart or 0, math.clamp(pousse, -1.1, 1.1), 2, 0.5)
	end
	if d < t.taille * 0.6 then
		return p
	end
	local r = math.min(d * 0.55, t.taille * 0.42)
	a += t.ecart or 0
	return V(p.X + math.cos(a) * r, p.Y, p.Z + math.sin(a) * r)
end

-- 3. AGIR -------------------------------------------------------------------------------------------

function Commun.attaquer(t: any, p: Vector3): boolean
	local maintenant = os.clock()
	if maintenant < t.prochaine or assaillants(t, t.cible) >= regle(t).ensemble then
		return false
	end
	local noms = Titans.attaquesPossibles(t, p, t.attaques)
	if t.brasCoupe.G > maintenant or t.brasCoupe.D > maintenant then
		-- Un bras blessé : il ne peut plus attraper de ce côté, ni à deux mains.
		for i = #noms, 1, -1 do
			local n = noms[i]
			if n == "attraper_deux" or n == "plonger" or (CT.Attaques[n].prise and t.brasCoupe.G > maintenant and t.brasCoupe.D > maintenant) then
				table.remove(noms, i)
			end
		end
	end
	if #noms == 0 then
		return false
	end
	local a = CT.Attaques[Titans.tirerAttaque(noms)]
	-- Il vise là où le joueur sera, plus ou moins bien selon le rang.
	local r = t.cible.racine
	if r then
		local v = r.AssemblyLinearVelocity * (Gestes.Liste[a.geste].impacts[1] or 0.5) / t.rythmeBase * regle(t).anticipe
		p += Maths.unite(v) * math.min(v.Magnitude, t.taille * 0.45)
	end
	Titans.attaquer(t, a, p)
	return true
end

-- Court vers sa cible et l'attaque. `allure` : vitesse en studs par seconde.
function Commun.chasser(t: any, dt: number, allure: number?)
	local maintenant = os.clock()
	local e = t.cible
	local vrai = (Etat.corps(e))
	-- Il ne le voit plus : il court vers le dernier endroit où il l'a vu.
	local p = if maintenant - t.vuA < 1.2 or not t.vuOu then vrai else t.vuOu
	if maintenant - t.vuA < 0.9 and Commun.attaquer(t, vrai) then
		return
	end
	local v = Maths.plat(p - t.pos)
	if v.Magnitude < t.taille * 0.34 then
		t.vitesse = Maths.versNombre(t.vitesse, 0, 5, dt)
		t.elan = t.elan * math.exp(-4 * dt)
		if v.Magnitude > 3 then
			Titans.tourner(t, v, dt)
		end
		if p ~= vrai then
			Commun.oublier(t, vrai) -- arrivé, personne : il cherche autour
		end
		return
	end
	local but = encercler(t, p)
	Titans.marcher(t, if Navigation.bouchee(but.X, but.Z, t.couche) then p else but, allure or t.course, dt, "j" .. e.numero)
end

-- Marche jusqu'à un point. Renvoie vrai une fois arrivé, ou si le chemin n'existe pas.
function Commun.aller(t: any, but: Vector3, allure: number, dt: number): boolean
	if plat(but, t.pos) < math.max(9, t.taille * 0.4) then
		return true
	end
	local avant = t.bloque
	Titans.marcher(t, but, allure, dt)
	t.immobile = if t.vitesse < 0.25 and not t.detour then (t.immobile or 0) + dt else 0
	return t.immobile > 1 or (t.bloque > 1.2 and avant <= 1.2)
end

-- Il se pose un instant : il respire, regarde autour de lui, penche la tête.
function Commun.souffler(t: any, dt: number): boolean
	local r = t.repos
	if not r then
		return false
	end
	t.vitesse = Maths.versNombre(t.vitesse, 0, 4, dt)
	t.elan = t.elan * math.exp(-4 * dt)
	if os.clock() > r.fin then
		t.repos = nil
	elseif r.penche and os.clock() > r.penche then
		r.penche = nil
		Titans.montrer(t, if Maths.tirer(h) < 0.5 then "pencher" else "pencher_g", 2.8)
	end
	return t.repos ~= nil
end
function Commun.poser(t: any, min: number, max: number)
	local maintenant = os.clock()
	local duree = Maths.tirer(h, min, max)
	t.repos = { fin = maintenant + duree, penche = if Maths.tirer(h) < 0.6 then maintenant + duree * 0.3 else nil }
end

-- Se promène dans sa zone. Les titans d'un même groupe suivent le même but, chacun à sa place.
function Commun.errer(t: any, dt: number)
	if Commun.souffler(t, dt) then
		return
	end
	local maintenant = os.clock()
	local g = t.groupe
	if not t.but then
		local centre: Vector3
		if g and g.but and maintenant < g.fin then
			centre = g.but + V(Maths.tirer(h, -g.rayon, g.rayon), 0, Maths.tirer(h, -g.rayon, g.rayon)) * 0.8
		else
			local a, d = Maths.tirer(h, 0, math.pi * 2), Maths.tirer(h, 40, P.zone)
			centre = t.origine + V(math.cos(a) * d, 0, math.sin(a) * d)
			if g then
				g.but, g.fin = centre, maintenant + 14
			end
		end
		-- Arrondi : plusieurs titans partagent alors le même calcul de chemin.
		t.but = Navigation.pointLibre(V(math.round(centre.X / 30) * 30, 0, math.round(centre.Z / 30) * 30), t.couche)
		t.butFin = maintenant + 40
	end
	if Commun.aller(t, t.but, t.marche, dt) or maintenant > t.butFin then
		t.but, t.immobile = nil, 0
		Commun.poser(t, 1.5, 6)
	end
end

-- Va voir là où il a vu ou entendu quelqu'un, puis regarde tout autour.
function Commun.chercher(t: any, dt: number)
	local c = t.cherche
	if os.clock() > c.fin then
		t.cherche, t.but = nil, nil
		t.humeur = "erre"
		return
	end
	if Commun.souffler(t, dt) then
		return
	end
	if Commun.aller(t, c.p, if c.vite then t.course else t.marche * 1.3, dt) then
		c.vite, t.immobile = false, 0
		local a = Maths.tirer(h, 0, math.pi * 2)
		c.p = Navigation.pointLibre(c.p + V(math.cos(a) * 45, 0, math.sin(a) * 45), t.couche)
		Commun.poser(t, 0.8, 1.8)
	end
end

-- Mission Défense : il marche sur la porte et la frappe.
local function attaquerPorte(t: any, dt: number)
	local porte = Titans.porte :: any
	local v = Maths.plat(porte.position - t.pos)
	if v.Magnitude < porte.rayon + t.taille * 0.3 then
		t.vitesse = Maths.versNombre(t.vitesse, 0, 5, dt)
		t.elan = t.elan * math.exp(-4 * dt)
		if Titans.tourner(t, v, dt) < 0.4 and os.clock() >= t.prochaine then
			Titans.attaquer(t, Titans.COUP_PORTE, nil).porte = true
		end
	else
		Titans.marcher(t, porte.position, math.max(t.marche * 1.4, t.course * 0.7), dt, "porte")
	end
end

-- 4. NE JAMAIS RESTER COINCÉ ------------------------------------------------------------------------

-- Hors de vue de tous les joueurs ?
function Commun.cache(p: Vector3, taille: number): boolean
	for _, e in Etat.joueurs do
		local r = e.racine
		if r then
			local d = plat(r.Position, p)
			if d < 160 or (d < 700 and Carte.rayon(r.Position + V(0, 3, 0), p + V(0, taille * 0.8, 0)) == nil) then
				return false
			end
		end
	end
	return true
end

local function debloquer(t: any)
	local maintenant = os.clock()
	if maintenant < (t.controle or 0) then
		return
	end
	t.controle = maintenant + 4
	local avant = t.controleP
	t.controleP = t.pos
	local veut = t.cible ~= nil or t.cherche ~= nil or (t.but ~= nil and not t.repos) or t.versPorte
	if not avant or not veut or t.perche or t.attaque or plat(avant, t.pos) > math.max(4, t.taille * 0.15) or (t.cible and plat((Etat.corps(t.cible)), t.pos) < t.taille) then
		t.coince = 0
		return
	end
	t.coince = (t.coince or 0) + 1
	t.but = nil
	if t.coince == 2 then
		-- Un autre chemin : il part de côté.
		t.detour = CFrame.Angles(0, Maths.tirer(h, -math.pi, math.pi), 0) * V(0, 0, -1)
		t.detourFin = maintenant + 1.6
	elseif t.coince >= 4 and Commun.cache(t.pos, t.taille) then
		-- En dernier recours, il est replacé ailleurs, là où personne ne regarde.
		for _ = 1, 12 do
			local a, d = Maths.tirer(h, 0, math.pi * 2), Maths.tirer(h, 40, 220)
			local p = Navigation.pointLibre(t.origine + V(math.cos(a) * d, 0, math.sin(a) * d), t.couche)
			if not Navigation.bouchee(p.X, p.Z, t.couche) and Commun.cache(p, t.taille) then
				t.pos, t.coince, t.controleP, t.elan = p, 0, nil, Vector3.zero
				t.cible, t.cherche = nil, nil
				return
			end
		end
	end
end

-- 5. LES TOITS (quatre pattes et déviants) ----------------------------------------------------------

-- Saute sur un toit près de sa cible. Renvoie vrai s'il part.
function Commun.monter(t: any, vers: Vector3, max: number): boolean
	local toit = Carte.toit(vers, 90, max)
	if not toit then
		return false
	end
	local d = plat(toit.point, t.pos)
	if d < t.taille * 0.6 or d > 60 + t.taille * 4 then
		return false
	end
	Titans.bondir(t, toit.point, toit.maison)
	return true
end
function Commun.descendre(t: any, vers: Vector3)
	local v = Maths.plat(vers - t.pos)
	local p = t.pos + Maths.unite(v, V(0, 0, 1)) * math.clamp(v.Magnitude * 0.8, 25, 70 + t.taille)
	Titans.bondir(t, Navigation.pointLibre(p, t.couche), nil)
end

-- Sur un toit, il ne marche pas : il guette, bondit sur sa proie ou redescend. Renvoie vrai s'il est perché.
function Commun.percher(t: any, dt: number): boolean
	if not t.perche then
		return false
	end
	t.vitesse = 0
	if Carte.maisons[t.perche] == nil then
		Commun.descendre(t, t.pos) -- la maison vient de s'écrouler sous lui
		return true
	end
	local maintenant = os.clock()
	local e = t.cible
	if e then
		local p = (Etat.corps(e))
		Titans.tourner(t, Maths.plat(p - t.pos), dt)
		if Commun.attaquer(t, p) then
			return true
		end
		if maintenant - (t.perche0 or 0) > 1.8 then
			Commun.descendre(t, p)
		end
	elseif maintenant - (t.perche0 or 0) > 5 then
		Commun.descendre(t, t.origine)
	end
	return true
end

-- 6. UN PAS DE RÉFLEXION ----------------------------------------------------------------------------
-- `chasse` : la façon de poursuivre propre au type. nil : tout droit sur sa cible.
function Commun.penser(t: any, dt: number, chasse: ((t: any, dt: number) -> ())?)
	percevoir(t)
	if t.attaque or t.etat ~= "libre" then
		return
	end
	debloquer(t)
	if Commun.percher(t, dt) then
		return
	end
	local e = t.cible
	if e and t.versPorte and Titans.porte and ((Etat.corps(e)) - (t.pos + V(0, t.taille * 0.8, 0))).Magnitude > Titans.porte.interet then
		e = nil -- en défense, seul un joueur vraiment à sa portée le détourne de la porte
	end
	if e then
		if chasse then
			chasse(t, dt)
		else
			Commun.chasser(t, dt)
		end
	elseif t.versPorte and Titans.porte then
		attaquerPorte(t, dt)
	elseif t.cherche then
		Commun.chercher(t, dt)
	else
		Commun.errer(t, dt)
	end
end

-- Range les quatre caractères : un type = un fichier de ce dossier.
function Commun.brancher()
	for nom, T in CE.Types do
		local m = script.Parent:FindFirstChild(T.module)
		if m then
			Titans.cerveaux[nom] = (require :: any)(m)
		else
			warn(`VERTIGE : le comportement « {T.module} » du titan « {nom} » manque dans ServerScriptService > Vertige > Ennemis.`)
		end
	end
end

return Commun
