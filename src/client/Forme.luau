--!strict
-- Le joueur en titan : marche lourde, coups enchaînés, prise, pouvoirs, puis l'effondrement et l'éjection.
-- Affiche aussi les autres joueurs transformés.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.Formes)
local CT = require(Vertige.Config.Titans)
local T = require(Vertige.Config.Transformation)
local Gestes = require(Vertige.Commun.Gestes)
local Maths = require(Vertige.Commun.Maths)
local Reseau = require(Vertige.Commun.Reseau)
local Contexte = require(script.Parent.Contexte)
local Entrees = require(script.Parent.Entrees)
local Camera = require(script.Parent.Camera)
local Corps = require(script.Parent.Corps)
local Vol = require(script.Parent.Vol)
local Effets = require(script.Parent.Effets)
local Sons = require(script.Parent.Sons)
local RenduTitans = require(script.Parent.RenduTitans)
local Transformation = require(script.Parent.Transformation)
local Forme = {}
local V = Vector3.new
local HAUT = V(0, 1, 0)
local rgb = Color3.fromRGB
local P = C.Pouvoirs
local GRAVITE = 130

Forme.actives = {} :: { [number]: any }
Forme.serie = nil :: any -- l'enchaînement en rythme : { n, parfaits, prochain }
Forme.fronde = nil :: any -- visée de la fronde : { debut, force }

local memoire: { [string]: number } = {} -- touches appuyées à la fin de la scène
local function sol(p: Vector3): number
	return RenduTitans.sol(p)
end

-------------------------------------------------------------- Début et fin
local function debuter(userId: number, id: string, duree: number)
	local j = Players:GetPlayerByUserId(userId)
	local perso = j and j.Character
	local racine = perso and perso.PrimaryPart
	if not j or not perso or not racine then
		return
	end
	local forme = C.Formes[id]
	local s = Transformation.scenes[userId]
	local moi = j == Contexte.joueur
	local pos = racine.Position - HAUT * 3
	local corps: any
	local _, lacet = racine.CFrame:ToOrientation()
	if s and s.fait.eclair then
		corps, pos, lacet = s.corps, s.place, s.lacet
		s.donne = true
		Transformation.fermer(userId, true)
	else
		corps = Corps.nouveau(forme.modele, forme.taille, userId % 97, CFrame.new(pos))
		if s then
			Transformation.fermer(userId)
		end
	end
	corps:montrer(1)
	Transformation.cacher(perso, true)
	local f: any = {
		userId = userId, id = id, forme = forme, taille = forme.taille, corps = corps, perso = perso, racine = racine, moi = moi, pos = pos, lacet = lacet, vit = Vector3.zero,
		vy = 0, enAir = false, fin = os.clock() + duree, duree = duree, vie = 1, rythme = C.Rythme[id] or 1, visee = 0, coup = 0, geste = nil :: string?, tGeste = 0, attente1 = 0, attente2 = 0,
		demande = 0, charge = nil :: any, cristaux = nil :: any, tFin = 0, vapeur = 0,
	}
	corps.surPas = function(p: Vector3)
		local k = f.taille / 40
		Effets.souffle("poussiere", p, 4, math.clamp(k * 1.1, 0.6, 5))
		Sons.jouer("pas_titan", p, math.clamp(0.4 + k * 0.4, 0.3, 1), math.clamp(1.2 - k * 0.25, 0.5, 1.3))
		Contexte.dire("tremble", p, if moi then 0.22 + 0.12 * k else 0.14 + 0.24 * k, f.taille * 4 + 40)
	end
	Forme.actives[userId] = f
	if moi then
		Contexte.forme = f
		Contexte.enScene = false
		Camera.libre = nil
		Camera.fondre(0.3)
		Vol.arreter()
		Contexte.dire("forme", true)
		-- Les touches de la dernière demi-seconde comptent.
		for a, t in memoire do
			if os.clock() - t < T.Memoire + 0.2 and (a ~= "cableG" and a ~= "cableD") then
				Contexte.dire("appui", a)
			end
		end
		table.clear(memoire)
	end
end

-- Le titan se fige, des fissures de lumière courent sur lui, il s'effondre en fragments et en vapeur.
local function effondrer(f: any)
	local corps = f.corps
	local couleur = f.forme.couleur
	corps.anim:figer(T.Fissures + 0.4)
	local traits = {}
	for i = 1, 26 do
		local k = (i * 7) % #corps.monde + 1
		local a, b, r = corps:capsule(k)
		local axe = Maths.unite(b - a, HAUT)
		local cote = Maths.unite(axe:Cross(V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)), V(1, 0, 0))
		local p = a:Lerp(b, math.random()) + cote * r * 0.96
		local l = f.taille * (0.03 + math.random() * 0.05)
		table.insert(traits, Effets.piece(V(f.taille * 0.004, f.taille * 0.004, l), CFrame.lookAt(p, p + axe + cote:Cross(axe) * (math.random() - 0.5) * 2), couleur, Enum.Material.Neon, 0))
	end
	Sons.jouer("serum_sceau", corps:os("buste").Position, 1, 0.5)
	task.spawn(function()
		local t0 = os.clock()
		local rendu = 0
		while os.clock() - t0 < T.Fissures do
			local dt = task.wait()
			local u = (os.clock() - t0) / T.Fissures
			corps:avancer(dt, corps.racine, Vector3.zero, {})
			corps:montrer(1 - Maths.doux(Maths.plage(u, 0.35, 1)))
			rendu += dt
			if rendu > 0.06 and u > 0.25 then
				rendu = 0
				local m = corps.monde[math.random(1, #corps.monde)].Position
				Effets.gravats(m, 3, f.taille * 0.035, 14, CT.Modeles[f.forme.modele].matiere)
				Effets.souffle("vapeur", m, 3, math.clamp(f.taille / 26, 1, 4))
			end
			for _, p in traits do
				p.Transparency = Maths.plage(u, 0.5, 1)
			end
		end
		for _, p in traits do
			p:Destroy()
		end
		Effets.onde(f.pos, f.taille * 0.6)
		Sons.jouer("effondrement", f.pos, 0.8)
		corps:detruire()
	end)
end

local function finir(userId: number, raison: string)
	local f = Forme.actives[userId]
	Transformation.fermer(userId)
	if not f then
		return
	end
	Forme.actives[userId] = nil
	if f.cristaux then
		for _, c in f.cristaux do
			c.p:Destroy()
		end
	end
	if f.anneau then
		f.anneau:Destroy()
	end
	if f.jetVisuel then
		f.jetVisuel:Destroy()
	end
	effondrer(f)
	local nuque = f.corps:point("nuque")
	if f.moi then
		Forme.serie, Forme.fronde = nil, nil
		Contexte.forme = nil
		Contexte.dire("forme", false, raison)
		local r = f.racine :: BasePart
		if r.Parent and Contexte.vivant then
			-- Éjecté vers le haut, avec l'élan : on repart en vol.
			local haut = nuque + HAUT * 4
			r.CFrame = CFrame.lookAt(haut, haut + Maths.unite(Maths.plat(Camera.regard()), V(0, 0, -1)))
			Camera.fondre(0.6)
			Vol.reprendre(Maths.plat(Camera.regard()) * 34 + HAUT * C.Ejection + Maths.plat(f.vit) * 0.5)
			Vol.moteur.gaz = Contexte.gazMax
			Vol.pose, Vol.finPose = "double", os.clock() + 0.45
		end
	end
	if f.perso.Parent then
		Transformation.cacher(f.perso, false)
	end
	Effets.souffle("vapeur", nuque, 24, 3, HAUT)
end

-------------------------------------------------------------- Déplacement du joueur titan
local filtre = RaycastParams.new()
filtre.FilterType = Enum.RaycastFilterType.Include
filtre.IgnoreWater = true
filtre.RespectCanCollide = true

local function maison(i: Instance): Instance?
	local x: Instance? = i
	while x and x ~= workspace do
		if CollectionService:HasTag(x, "Maison") then
			return x
		end
		x = x.Parent
	end
	return nil
end

-- Avance le long des murs. Assez vite, il passe à travers les maisons (le serveur les fait tomber).
local function avancerSol(f: any, delta: Vector3, vite: number): Vector3
	local map = workspace:FindFirstChild("Map")
	if not map then
		return delta
	end
	filtre.FilterDescendantsInstances = { map }
	local rayon = f.taille * 0.07
	local p = f.pos + HAUT * (f.taille * 0.2)
	for _ = 1, 3 do
		local l = delta.Magnitude
		if l < 1e-3 then
			break
		end
		local x = workspace:Spherecast(p, rayon, delta * (1 + 1 / l), filtre)
		if not x or x.Distance > l + 0.8 then
			break
		end
		if maison(x.Instance) and vite > C.SeuilMaisons * math.min(1, 48 / f.taille) then
			break
		end
		local n = Maths.plat(x.Normal)
		if n.Magnitude < 0.3 then
			break
		end
		n = n.Unit
		delta -= n * math.min(0, delta:Dot(n))
	end
	-- Les autres titans ne se traversent pas.
	for _, t in RenduTitans.liste do
		if not t.mort then
			local e = Maths.plat(f.pos + delta - t.pos)
			local mini = (f.taille + t.taille) * 0.13
			if e.Magnitude < mini then
				delta += Maths.unite(e, V(1, 0, 0)) * math.min(mini - e.Magnitude, 1.5)
			end
		end
	end
	return delta
end

-- Titan le plus proche devant soi, pour aider à viser.
local function cible(f: any): any
	local avant = Maths.unite(Maths.plat(Camera.regard()), V(0, 0, -1))
	local mieux, mt = -math.huge, nil
	for _, t in RenduTitans.liste do
		if not t.mort then
			local v = Maths.plat(t.pos - f.pos)
			local d = v.Magnitude - t.taille * 0.14
			local face = Maths.unite(v, avant):Dot(avant)
			if d < f.taille * 1.15 and face > 0.35 then
				local note = face * 40 - d
				if note > mieux then
					mieux, mt = note, t
				end
			end
		end
	end
	return mt
end

function Forme.jouer(f: any, nom: string, rythme: number?, visee: number?, retard: number?)
	f.geste, f.tGeste = nom, os.clock() - (retard or 0)
	f.rythmeGeste = rythme or f.rythme
	f.visee = visee or 0
	f.corps.anim:jouer(nom, (retard or 0) * f.rythmeGeste)
	local g = Gestes.Liste[nom]
	if g.impacts[1] and not g.tenu then
		local dans = g.impacts[1] / f.rythmeGeste - (retard or 0)
		task.delay(math.max(0, dans - 0.12), function()
			if f.geste == nom then
				Sons.jouer("coup_titan", f.corps:os("buste").Position, 0.4, 0.8)
			end
		end)
		if nom == "ecraser" or nom == "marteau" or nom == "reception" then
			task.delay(math.max(0, dans), function()
				if f.geste == nom and Forme.actives[f.userId] == f then
					local m = f.corps:os(g.main or "poignetD").Position
					local p = V(m.X, sol(m), m.Z)
					Effets.onde(p, f.taille * 0.4)
					Effets.gravats(p, 9, f.taille * 0.03, 40, rgb(146, 134, 118))
					Sons.jouer("coup_titan", p, 1, 0.6)
					Contexte.dire("tremble", p, 0.8, 300)
				end
			end)
		end
	end
end

local function occupe(f: any): boolean
	-- Un geste en cours empêche le suivant jusqu'à juste après son impact.
	local g = f.geste and Gestes.Liste[f.geste]
	if not g then
		return false
	end
	local t = (os.clock() - f.tGeste) * f.rythmeGeste
	if g.tenu then
		return false
	end
	return t < (g.impacts[1] or g.duree) + 0.12 and t < g.duree
end

local function frapper(f: any)
	if f.charge or occupe(f) then
		return
	end
	f.demande = 0
	local nom: string
	local s = Forme.serie
	local final = false
	if s then
		s.n += 1
		nom = C.Serie[s.n] or "direct"
		local ecart = math.abs(os.clock() - s.prochain)
		local bon = s.n == 1 or ecart < P.Enchainement.tolerance
		if bon then
			s.parfaits += 1
		end
		s.prochain = os.clock() + math.max(P.Enchainement.tempo, (Gestes.Liste[nom].impacts[1] + 0.14) / f.rythme)
		final = s.n >= P.Enchainement.coups and s.parfaits >= P.Enchainement.coups
		Contexte.dire("rythme", bon, s.n, final)
		if s.n >= P.Enchainement.coups then
			Forme.serie = nil
		end
	else
		local coups = f.forme.coups
		if os.clock() - (f.dernierCoup or 0) > 1.6 then
			f.coup = 0
		end
		f.coup = f.coup % #coups + 1
		nom = coups[f.coup]
	end
	f.dernierCoup = os.clock()
	local t = cible(f)
	local visee = math.clamp(Camera.tangage * 0.9, -0.95, 0.95)
	if t then
		local v = Maths.plat(t.pos - f.pos)
		f.vise = Maths.lacet(Maths.unite(v))
		local haut = t.pos.Y + t.taille * (if t.taille > f.taille * 1.3 then 0.45 else 0.72) - (f.pos.Y + f.taille * 0.8)
		visee = math.clamp(math.atan2(haut, math.max(6, v.Magnitude)), -0.95, 0.95)
	else
		f.vise = Camera.lacet
	end
	Forme.jouer(f, nom, f.rythme, visee)
	Reseau.Action:FireServer("coupForme", nom, visee, final)
	-- Le poids du corps part avec le coup.
	f.elan = CFrame.Angles(0, f.vise, 0).LookVector * f.taille * 0.42 * f.rythme
end

local function lancerPouvoir(f: any, n: number)
	local t = os.clock()
	if f.charge or t < (if n == 1 then f.attente1 else f.attente2) then
		Contexte.dire("avis", "POUVOIR EN RECHARGE")
		return
	end
	local o, dir = Camera.rayon()
	local point = o + dir * 260
	local map = workspace:FindFirstChild("Map")
	if map then
		filtre.FilterDescendantsInstances = { map, workspace.Terrain }
		local x = workspace:Raycast(o, dir * 700, filtre)
		if x then
			point = x.Position
		end
	end
	local tt, d = RenduTitans.viser(o, dir, 700, 6)
	if tt and d then
		point = o + dir * d
	end
	if f.id == "bestial" and n == 2 then
		Forme.fronde = { debut = t, point = point }
		return
	end
	Reseau.Action:FireServer("pouvoir", n, point)
end

local envoiDirection = 0
local function controler(f: any, dt: number)
	local forme = f.forme
	local r = f.racine :: BasePart
	local t = os.clock()
	local dir = CFrame.Angles(0, Camera.lacet, 0) * Entrees.direction()
	local charge = f.charge
	if charge and t > charge.fin then
		f.charge, charge = nil, nil
		f.corps.anim:jouer(nil)
		f.geste = nil
	end
	local vmax = if Entrees.tenues.course then forme.course else forme.vitesse
	local lourd = 54 / f.taille
	local attaque = occupe(f)
	if attaque then
		vmax *= 0.3
	end
	local voulue = dir * vmax
	local prise = 3.6 * math.sqrt(lourd)
	if charge and charge.nom == "Charge" then
		-- Buste baissé, à travers les maisons.
		f.lacet += math.clamp(Maths.ecartAngle(f.lacet, Camera.lacet), -1.3 * dt, 1.3 * dt)
		voulue = CFrame.Angles(0, f.lacet, 0).LookVector * P.Charge.vitesse
		prise = 7
	elseif charge and charge.nom ~= "Bond" then
		voulue = Vector3.zero
	end
	f.vit = f.vit:Lerp(voulue, Maths.lissage(if f.enAir then 1.2 else prise, dt))
	-- Orientation : vers la marche, ou vers la cible quand il frappe.
	local cap: number? = nil
	if attaque and f.vise then
		cap = f.vise
	elseif charge and charge.nom == "Jet" then
		cap = Camera.lacet
	elseif dir.Magnitude > 0.1 and not charge then
		cap = Maths.lacet(dir)
	end
	if cap then
		local vitesse = (if attaque then 6 else 2.7) * math.sqrt(lourd)
		f.lacet += math.clamp(Maths.ecartAngle(f.lacet, cap), -vitesse * dt, vitesse * dt)
	end
	local delta = f.vit * dt
	if f.elan then
		delta += f.elan * dt
		f.elan *= math.exp(-3.4 * dt)
		if f.elan.Magnitude < 1 then
			f.elan = nil
		end
	end
	if charge and charge.nom == "Bond" then
		local u = math.clamp((t - charge.debut) / (charge.fin - charge.debut), 0, 1)
		local p = charge.de:Lerp(charge.vers, u) + HAUT * math.sin(u * math.pi) * f.taille * 0.55
		f.pos = p
		f.lacet += math.clamp(Maths.ecartAngle(f.lacet, Maths.lacet(Maths.unite(Maths.plat(charge.vers - charge.de), V(0, 0, -1)))), -8 * dt, 8 * dt)
		f.enAir = u < 1
		f.vit = Maths.plat(charge.vers - charge.de) * 0.3 / math.max(0.3, charge.fin - charge.debut)
	else
		delta = avancerSol(f, delta, f.vit.Magnitude)
		local p = f.pos + Maths.plat(delta)
		local carte = Contexte.carte
		if carte then
			local bord = Maths.plat(p)
			if bord.Magnitude > carte.rayonJeu then
				bord = bord.Unit * carte.rayonJeu
				p = V(bord.X, p.Y, bord.Z)
			end
		end
		local y = sol(p)
		if f.enAir then
			f.vy -= GRAVITE * dt
			local h = p.Y + f.vy * dt
			if h <= y then
				h = y
				f.enAir = false
				f.corps.anim:jouer("reception")
				f.geste = nil
				Effets.onde(V(p.X, y, p.Z), f.taille * 0.7)
				Effets.gravats(V(p.X, y, p.Z), 12, f.taille * 0.03, 44, rgb(146, 134, 118))
				Sons.jouer("coup_titan", p, 1, 0.55)
				Contexte.dire("tremble", p, 1.1, 420)
			end
			p = V(p.X, h, p.Z)
		else
			p = V(p.X, f.pos.Y + (y - f.pos.Y) * Maths.lissage(14, dt), p.Z)
		end
		f.pos = p
	end
	-- Le corps humain, caché, suit les pieds du titan : c'est lui que voit le serveur.
	local but = CFrame.new(f.pos + HAUT * 3) * CFrame.Angles(0, f.lacet, 0)
	r.CFrame = but
	Vol.applique(r, if charge and charge.nom == "Bond" then f.vit * 3 else V(f.vit.X, if f.enAir then f.vy else 0, f.vit.Z))
	r.AssemblyAngularVelocity = Vector3.zero
	Camera.vitesse = f.vit
	Camera.virage = 0
	if f.demande > 0 and t - f.demande < 0.35 then
		frapper(f)
	end
	if charge and charge.nom == "Jet" then
		envoiDirection += dt
		if envoiDirection > 0.12 then
			envoiDirection = 0
			Reseau.Action:FireServer("direction", Camera.regard())
		end
	end
	-- L'enchaînement s'arrête si on attend trop.
	local s = Forme.serie
	if s and t > s.prochain + 0.8 then
		Forme.serie = nil
	end
	local arc = Forme.fronde
	if arc then
		arc.force = math.clamp(0.25 + (t - arc.debut) / 1.4, 0.25, 1)
	end
end

-------------------------------------------------------------- Pouvoirs, vus par tous
local function placerCristaux(f: any)
	local liste = f.cristaux
	if not liste then
		return
	end
	local t = os.clock()
	for _, c in liste do
		local u = Maths.elastique(math.clamp((t - c.debut) / 0.45, 0, 1)) * (1 - Maths.plage(t, c.fin - 0.3, c.fin))
		c.p.CFrame = f.corps:os(c.os) * c.cf
		c.p.Size = c.taille * math.max(0.02, u)
	end
	if t > liste[1].fin then
		for _, c in liste do
			c.p:Destroy()
		end
		f.cristaux = nil
	end
end
local function faireCristaux(f: any, oss: { string }, nombre: number, duree: number, taille: number)
	if f.cristaux then
		for _, c in f.cristaux do
			c.p:Destroy()
		end
	end
	f.cristaux = {}
	for _, nom in oss do
		local r = f.corps.s.rayons[f.corps.s.index[nom]]
		for i = 1, nombre do
			local a = i / nombre * math.pi * 2 + math.random()
			local k = taille * (0.6 + math.random() * 0.8)
			local p = Effets.piece(V(k * 0.3, k, k * 0.3), CFrame.new(), rgb(176, 226, 250), Enum.Material.Glass, 0.12)
			local d = V(math.cos(a), (math.random() - 0.6) * 1.2, math.sin(a)).Unit
			table.insert(f.cristaux, { p = p, os = nom, cf = CFrame.new(d * r * 0.8 - HAUT * r * 0.6) * CFrame.lookAt(Vector3.zero, d) * CFrame.Angles(math.pi / 2, 0, 0), taille = V(k * 0.3, k, k * 0.3), debut = os.clock() + math.random() * 0.15, fin = os.clock() + duree })
		end
	end
end

local POUVOIRS: { [string]: (any, number, ...any) -> () } = {
	PoingDurci = function(f, _retard, duree: number)
		Forme.jouer(f, "durcir", 1.2)
		faireCristaux(f, { "poignetG", "poignetD", "doigtsG", "doigtsD" }, 6, duree + P.PoingDurci.montee, f.taille * 0.075)
		Sons.jouer("cristaux", f.corps:os("buste").Position, 1)
		Effets.souffle("cristal", f.corps:os("poignetD").Position, 24, 2)
		Effets.souffle("cristal", f.corps:os("poignetG").Position, 24, 2)
	end,
	Charge = function(f, retard, duree: number)
		f.charge = { nom = "Charge", debut = os.clock(), fin = os.clock() + duree - retard }
		Forme.jouer(f, "charge", 1)
		Sons.jouer("cri_titan", f.corps:os("tete").Position, 0.9, 1.2)
	end,
	Enchainement = function(f, _retard, _coups)
		if f.moi then
			Forme.serie = { n = 0, parfaits = 0, prochain = os.clock() + 0.3 }
			Contexte.dire("rythme", true, 0, false)
		end
		Effets.souffle("eclat", f.corps:os("poignetD").Position, 14, 2)
	end,
	Bond = function(f, retard, vers: Vector3, duree: number)
		f.charge = { nom = "Bond", debut = os.clock() - retard, fin = os.clock() + duree - retard, de = f.pos, vers = vers }
		Forme.jouer(f, "plongeon", 1)
		Effets.onde(f.pos, f.taille * 0.4)
		Sons.jouer("double_saut", f.pos, 1, 0.5)
		task.delay(duree - retard, function()
			if Forme.actives[f.userId] == f then
				f.corps.anim:jouer("reception")
				Effets.onde(vers, P.Bond.rayon * 1.3)
				Effets.gravats(vers, 14, f.taille * 0.035, 50, rgb(146, 134, 118))
				Sons.jouer("coup_titan", vers, 1, 0.55)
				Contexte.dire("tremble", vers, 1.1, 420)
			end
		end)
	end,
	Blindage = function(f, _retard, duree: number)
		Forme.jouer(f, "durcir", 1)
		faireCristaux(f, { "buste", "epauleG", "epauleD", "coudeG", "coudeD", "genouG", "genouD" }, 4, duree, f.taille * 0.07)
		f.corps:teinter(rgb(190, 220, 240))
		Sons.jouer("cristaux", f.corps:os("buste").Position, 1, 0.7)
		task.delay(duree, function()
			if not f.corps.detruit then
				f.corps:teinter(rgb(255, 255, 255))
			end
		end)
	end,
	Rugissement = function(f, _retard, rayon: number)
		f.charge = { nom = "Rugissement", debut = os.clock(), fin = os.clock() + 1.1 }
		Forme.jouer(f, "rugir", 1.4)
		task.delay(0.4, function()
			if Forme.actives[f.userId] ~= f then
				return
			end
			local p = f.corps:os("tete").Position
			Sons.jouer("cri_titan", p, 1, 0.9)
			Contexte.dire("tremble", p, 1.2, 500)
			for i = 0, 2 do
				task.delay(i * 0.14, function()
					Effets.onde(f.pos, rayon, f.forme.couleur, 0.7)
				end)
			end
		end)
	end,
	Explosion = function(f, retard, charge: number, rayon: number)
		f.charge = { nom = "Explosion", debut = os.clock(), fin = os.clock() + charge - retard + 0.4 }
		Forme.jouer(f, "explosion", 3 / charge)
		-- Cercle qui prévient les alliés.
		local a = Effets.piece(V(1, rayon * 2, rayon * 2), CFrame.new(f.pos + HAUT * 1.2) * CFrame.Angles(0, 0, math.pi / 2), rgb(255, 110, 50), Enum.Material.Neon, 0.86)
		a.Shape = Enum.PartType.Cylinder
		f.anneau = a
		Contexte.dire("annonce", if f.moi then "EXPLOSION..." else "GRANDE EXPLOSION : ÉLOIGNE-TOI")
		Sons.jouer("serum_gronde", f.corps:os("buste").Position, 1)
		task.spawn(function()
			local t0 = os.clock()
			while os.clock() - t0 < charge - retard and Forme.actives[f.userId] == f do
				local u = (os.clock() - t0) / charge
				a.Transparency = 0.88 - 0.3 * u * (0.5 + 0.5 * math.sin(u * u * 60))
				Effets.souffle("braise", f.corps:os("buste").Position, 6, 3)
				Effets.souffle("vapeur", f.pos, 3, 4, V(math.random() - 0.5, 0.5, math.random() - 0.5))
				task.wait(0.08)
			end
			a:Destroy()
			f.anneau = nil
			if Forme.actives[f.userId] ~= f then
				return
			end
			local c = f.corps:os("buste").Position
			local boule = Effets.piece(V(4, 4, 4), CFrame.new(c), rgb(255, 214, 150), Enum.Material.Neon, 0.1)
			boule.Shape = Enum.PartType.Ball
			local reduit = Contexte.options.flashs == true
			Effets.flash((if reduit then T.OpaciteReduite else T.Opacite) * math.clamp(1.2 - (c - Camera.dernier.Position).Magnitude / 900, 0, 1), 0.4, rgb(255, 226, 190))
			Sons.jouer("explosion", c, 1)
			Contexte.dire("tremble", c, 1.6, 1600)
			Effets.onde(f.pos, rayon, rgb(255, 190, 120), 0.9)
			Effets.gravats(f.pos, 40, 4, 120, rgb(120, 104, 92))
			for i = 1, 16 do
				local k = i / 16 * math.pi * 2
				Effets.souffle("fumeeNoire", f.pos + V(math.cos(k), 0, math.sin(k)) * rayon * 0.3, 4, 3, V(math.cos(k), 0.7, math.sin(k)))
			end
			local b0 = os.clock()
			while os.clock() - b0 < 0.7 do
				local u = (os.clock() - b0) / 0.7
				local d = math.min(rayon * 1.5, 2000) * Maths.freine(u)
				boule.Size = V(d, d, d)
				boule.Transparency = 0.15 + 0.85 * u
				task.wait()
			end
			boule:Destroy()
		end)
	end,
	Jet = function(f, retard, duree: number)
		f.charge = { nom = "Jet", debut = os.clock(), fin = os.clock() + duree - retard }
		Forme.jouer(f, "jet", 1)
		Sons.jouer("vapeur", f.corps:os("tete").Position, 1)
		local cone = Effets.piece(V(1, 1, 1), CFrame.new(), rgb(255, 240, 224), Enum.Material.Neon, 0.72)
		cone.Shape = Enum.PartType.Cylinder
		f.jetVisuel = cone
		f.jetFin = os.clock() + duree - retard
	end,
	Arrachage = function(f, _retard, _rayon)
		f.charge = { nom = "Arrachage", debut = os.clock(), fin = os.clock() + 1 }
		Forme.jouer(f, "arracher", 1.5)
		Effets.onde(f.pos, f.taille * 0.5)
		Effets.gravats(f.pos, 12, f.taille * 0.04, 40, rgb(140, 128, 114))
	end,
	Fronde = function(f, retard, depart: Vector3, vitesse: Vector3)
		Forme.jouer(f, "lancer", 1.6)
		local k = f.taille * 0.12
		local p = Effets.piece(V(k, k * 0.8, k), CFrame.new(depart), rgb(132, 122, 110), Enum.Material.Slate)
		task.spawn(function()
			local x, v = depart + vitesse * retard, vitesse
			f.pierre = p
			while p.Parent and x.Y > sol(x) - 4 and (x - depart).Magnitude < P.Fronde.portee do
				local dt = task.wait()
				x += v * dt
				v -= HAUT * 110 * dt
				p.CFrame = CFrame.new(x) * p.CFrame.Rotation * CFrame.Angles(dt * 5, dt * 3, 0)
				Effets.souffle("poussiere", x, 1, 2)
			end
			p:Destroy()
		end)
	end,
}

local MESSAGES: { [string]: (...any) -> () } = {
	debut = debuter,
	fin = finir,
	geste = function(userId: number, geste: string, t0: number, rythme: number, visee: number)
		local f = Forme.actives[userId]
		if f then
			Forme.jouer(f, geste, rythme, visee, math.clamp(workspace:GetServerTimeNow() - t0, 0, 0.5))
		end
	end,
	impact = function(userId: number, point: Vector3)
		local f = Forme.actives[userId]
		Effets.souffle("eclat", point, 26, 3)
		Effets.onde(point, 14, nil, 0.35)
		Effets.gravats(point, 6, 1.6, 40, rgb(170, 156, 140))
		Sons.jouer("coup_titan", point, 1)
		Contexte.dire("tremble", point, 0.8, 360)
		if f then
			-- Arrêt visuel : le coup s'écrase, puis repart.
			f.corps.anim:figer(if f.taille > 80 then 0.15 else 0.1)
			if f.moi then
				Camera.recul = -6
			end
		end
	end,
	pouvoir = function(userId: number, nom: string, t0: number, ...)
		local f = Forme.actives[userId]
		local action = POUVOIRS[nom]
		if f and action then
			action(f, math.clamp(workspace:GetServerTimeNow() - t0, 0, 0.5), ...)
			if f.moi then
				Contexte.dire("pouvoirLance", nom)
			end
		end
	end,
	vie = function(part: number)
		local f = Contexte.forme
		if f then
			f.vie = part
		end
	end,
	attentes = function(p1: number, p2: number)
		local f = Contexte.forme
		if f then
			f.attente1, f.attente2 = os.clock() + p1, os.clock() + p2
		end
	end,
	encaisse = function(userId: number, _dir: Vector3)
		local f = Forme.actives[userId]
		if f then
			f.corps.anim:figer(0.07)
			Effets.souffle("eclat", f.corps:os("buste").Position, 12, 3)
			Sons.jouer("coup_titan", f.corps:os("buste").Position, 0.8, 1.1)
			if f.moi then
				Camera.secouer(0.8)
			end
		end
	end,
}

-------------------------------------------------------------- Chaque image
function Forme.simuler(dt: number)
	local f = Contexte.forme
	if f and Contexte.enJeu() and (f.racine :: BasePart).Parent then
		controler(f, dt)
	end
end

function Forme.avancer(dt: number)
	local t = os.clock()
	for userId, f in Forme.actives do
		local r = f.racine :: BasePart
		if not r.Parent then
			f.corps:detruire()
			Forme.actives[userId] = nil
			if f.moi then
				Contexte.forme = nil
			end
			continue
		end
		if not f.moi then
			local but = r.Position - HAUT * 3
			f.pos = if (but - f.pos).Magnitude > 120 then but else f.pos:Lerp(but, Maths.lissage(16, dt))
			local _, lacet = r.CFrame:ToOrientation()
			f.lacet += Maths.ecartAngle(f.lacet, lacet) * Maths.lissage(12, dt)
			f.vit = Maths.plat(r.AssemblyLinearVelocity)
			if f.charge and t > f.charge.fin then
				f.charge = nil
				f.corps.anim:jouer(nil)
			end
		end
		local regard = if f.moi then f.corps:os("tete").Position + Camera.regard() * 300 else nil
		f.corps:avancer(dt, CFrame.new(f.pos) * CFrame.Angles(0, f.lacet, 0), f.vit, { sol = if f.enAir then nil else sol, cible = regard, rythme = f.rythmeGeste or f.rythme, visee = f.visee })
		placerCristaux(f)
		local jet = f.jetVisuel
		if jet then
			if t > f.jetFin then
				jet:Destroy()
				f.jetVisuel = nil
			else
				local o = f.corps:os("tete").Position
				local d = if f.moi then Camera.regard() else CFrame.Angles(0, f.lacet, 0).LookVector
				local l = P.Jet.portee * math.min(1, (P.Jet.duree - (f.jetFin - t)) / 0.4)
				jet.Size = V(l, 16 + math.sin(t * 40) * 2, 16 + math.sin(t * 40) * 2)
				jet.CFrame = CFrame.lookAt(o + d * (l / 2 + 8), o + d * (l + 9)) * CFrame.Angles(0, math.pi / 2, 0)
				Effets.souffle("vapeur", o + d * (10 + math.random() * l), 3, 4, d)
			end
		end
		f.vapeur += dt
		if f.vapeur > 0.18 then
			f.vapeur = 0
			-- La vapeur augmente quand le temps manque.
			if f.fin - t < 8 or math.random() < 0.25 then
				Effets.souffle("vapeur", f.corps.monde[math.random(1, #f.corps.monde)].Position, 1, math.clamp(f.taille / 34, 1, 3))
			end
		end
	end
end

function Forme.demarrer()
	Reseau.Forme.OnClientEvent:Connect(function(nom: string, ...)
		local g = MESSAGES[nom]
		if g then
			g(...)
		end
	end)
	Contexte.sur("appui", function(action: string)
		local f = Contexte.forme
		if not f then
			if Contexte.enScene and Transformation.reste() < T.Memoire then
				memoire[action] = os.clock()
			end
			return
		end
		if Contexte.bloque then
			return
		end
		if action == "frapper" then
			f.demande = os.clock()
			frapper(f)
		elseif action == "saisir" then
			if not f.charge and not occupe(f) then
				local t = cible(f)
				if t then
					f.vise = Maths.lacet(Maths.unite(Maths.plat(t.pos - f.pos)))
				end
				Reseau.Action:FireServer("saisir")
			end
		elseif action == "cableG" then
			lancerPouvoir(f, 1)
		elseif action == "cableD" then
			lancerPouvoir(f, 2)
		elseif action == "espace" then
			if not f.enAir and not f.charge then
				f.enAir = true
				f.vy = math.sqrt(2 * GRAVITE * f.taille * 0.42)
				Forme.jouer(f, "saut_lourd", 1)
				Effets.onde(f.pos, f.taille * 0.35)
				Sons.jouer("coup_titan", f.pos, 0.6, 0.8)
			end
		elseif action == "serum" then
			-- F maintenu une demi-seconde : on quitte le titan avant la fin.
			local ici = os.clock()
			f.quitter = ici
			task.delay(0.5, function()
				if f.quitter == ici and Contexte.forme == f then
					Reseau.Action:FireServer("finirForme")
				end
			end)
		end
	end)
	Contexte.sur("relache", function(action: string)
		local f = Contexte.forme
		if f and action == "serum" then
			f.quitter = nil
		elseif f and action == "cableD" and Forme.fronde then
			Reseau.Action:FireServer("pouvoir", 2, Forme.fronde.point, Forme.fronde.force)
			Forme.fronde = nil
		end
	end)
end

function Forme.vider()
	for userId, f in Forme.actives do
		f.corps:detruire()
		Transformation.cacher(f.perso, false)
		Forme.actives[userId] = nil
	end
	for userId in table.clone(Transformation.scenes) do
		Transformation.fermer(userId)
	end
	Contexte.forme = nil
	Forme.serie, Forme.fronde = nil, nil
end

return Forme
