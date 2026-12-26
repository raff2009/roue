--!strict
-- Le joueur en titan : ce qui est commun à tous. Marche, course, sauts, grimpe, garde, combos, énergie, capacités, coups reçus, sortie.
-- Ce que chaque titan a en propre est dans le dossier Formes, un fichier par titan. Affiche aussi les autres joueurs transformés.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.Formes)
local CT = require(Vertige.Config.Titans)
local T = require(Vertige.Config.TransformationConfig)
local Gestes = require(Vertige.Commun.Gestes)
local Animateur = require(Vertige.Commun.Animateur)
local Capacites = require(Vertige.Commun.Capacites)
local Cris = require(Vertige.Config.Cris)
local Maths = require(Vertige.Commun.Maths)
local Mur = require(Vertige.Commun.Mur)
local Reseau = require(Vertige.Commun.Reseau)
local Contexte = require(script.Parent.Contexte)
local Entrees = require(script.Parent.Entrees)
local Camera = require(script.Parent.Camera)
local Corps = require(script.Parent.Corps)
local Vol = require(script.Parent.Vol)
local Effets = require(script.Parent.Effets)
local Sons = require(script.Parent.Sons)
local Pas = require(script.Parent.Pas)
local Skins = require(script.Parent.Skins)
local RenduTitans = require(script.Parent.RenduTitans)
local Transformation = require(script.Parent.Transformation)
local Commun = require(script.Parent.Formes.Commun)
local Forme = {}
local V = Vector3.new
local HAUT = V(0, 1, 0)
local rgb = Color3.fromRGB

-- Un module par titan. Il peut avoir : pouvoirs, avancer, fin, appui, relache, combos, allure, rythme, etat, surCoup, surImpact.
local Modules: { [string]: any } = {
	assaillant = require(script.Parent.Formes.Assaillant),
	feminin = require(script.Parent.Formes.Feminin),
	cuirasse = require(script.Parent.Formes.Cuirasse),
	colossal = require(script.Parent.Formes.Colossal),
	bestial = require(script.Parent.Formes.Bestial),
	marteau = require(script.Parent.Formes.Marteau),
}

Forme.actives = {} :: { [number]: any }
Forme.serie = nil :: any -- l'enchaînement en rythme du Féminin : { n, parfaits, prochain }
Forme.Modules = Modules
Commun.F = Forme

local memoire: { [string]: number } = {} -- touches appuyées à la fin de la scène

local filtre = RaycastParams.new()
filtre.FilterType = Enum.RaycastFilterType.Include
filtre.IgnoreWater = true
filtre.RespectCanCollide = true
local function map(): Instance?
	local m = workspace:FindFirstChild("Map")
	if m then
		filtre.FilterDescendantsInstances = { m }
	end
	return m
end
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

-------------------------------------------------------------- Le sol
-- Un titan qui grimpe peut se tenir sur un toit ou en haut du mur : on cherche ce qu'il a vraiment sous les pieds.
local function solSous(f: any, p: Vector3): (number, Instance?)
	local y = RenduTitans.sol(p)
	if f.forme.grimpe and p.Y > y + 3 and map() then
		local haut = if f.forme.toits then f.taille * 0.24 else 7
		local x = workspace:Raycast(V(p.X, p.Y + haut, p.Z), V(0, -(haut + 400), 0), filtre)
		if x and x.Position.Y > y and x.Normal.Y > 0.35 then
			return x.Position.Y, x.Instance
		end
	end
	return y, nil
end
Forme.sol = solSous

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
		local modele, style = Skins.modele(j, id)
		corps = Corps.nouveau(modele, forme.taille, userId % 97, CFrame.new(pos), style)
		if s then
			Transformation.fermer(userId)
		end
	end
	corps:montrer(1)
	Transformation.cacher(perso, true)
	local choix = Contexte.profil and Contexte.profil.capacites
	local f: any = {
		cases = Capacites.ordre(id, choix and choix[id]), sort = false, -- ses trois capacités ; vrai pendant qu'il se détransforme
		userId = userId, id = id, forme = forme, taille = forme.taille, corps = corps, perso = perso, racine = racine, moi = moi, pos = pos, lacet = lacet, vit = Vector3.zero,
		vy = 0, enAir = false, fin = os.clock() + duree, duree = duree, vie = 1, visee = 0, coup = 0, geste = nil :: string?, tGeste = 0, rythmeGeste = forme.rythme, demande = 0, dernierCoup = 0,
		charge = nil :: any, vapeur = 0, effets = {},
		energie = C.Energie, attentes = { A = 0, E = 0, R = 0, T = 0 }, armure = if forme.armure then 1 else nil, stade = 2,
		garde = false, gardeServeur = false, gardeEnvoi = 0, gardeBloque = 0,
		arme = nil :: string?, rage = 0, fatigue = 0, durci = 0, hypnose = 0, porteFin = 0, projete = nil :: any, grimpe = nil :: any, attache = nil :: any,
	}
	f.sol = function(p: Vector3): number
		if forme.grimpe then
			local y = solSous(f, V(p.X, math.max(p.Y, f.pos.Y), p.Z))
			-- Au bord d'un toit, un pied ne descend pas jusqu'à la rue.
			return if f.pos.Y - y > f.taille * 0.16 then f.pos.Y - f.taille * 0.03 else y
		end
		return RenduTitans.sol(p)
	end
	corps.surPas = function(p: Vector3)
		local k = f.taille / 40
		local seuil = corps.anim.style.course
		Pas.poser(p, f.taille, f.vit, seuil, moi)
		if Sons.existe("pas_marche") then
			Sons.jouer(Pas.son(f.taille, f.vit.Magnitude, seuil), p, if moi then 0.8 else 1, 1, math.max(0.7, k * 0.8))
		else
			Sons.titan(id, "pas", p, if moi then 0.8 else 1, 1, math.max(0.7, k * 0.8))
		end
		if f.surToit then
			Effets.gravats(p, 2, 1.1, 14, rgb(150, 78, 58)) -- des tuiles se décrochent
		end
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
			if os.clock() - t < T.Memoire + 0.2 and (a ~= "cableG" and a ~= "cableD" and a ~= "recharger" and a ~= "finir") then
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
	Sons.jouer("cristal_fissure", corps:os("buste").Position, 1)
	Sons.jouer("evaporation", corps:os("buste").Position, 1)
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

-- Range tout ce que le titan avait en propre : armes, diamants, yeux rouges, visée…
local function ranger(f: any)
	local m = Modules[f.id]
	if m.fin then
		m.fin(f)
	end
	Commun.finirEffets(f)
end

local function finir(userId: number, raison: string)
	local f = Forme.actives[userId]
	Transformation.fermer(userId)
	if not f then
		return
	end
	ranger(f)
	Forme.actives[userId] = nil
	effondrer(f)
	local nuque = f.corps:point("nuque")
	if f.moi then
		Forme.serie = nil
		Contexte.forme = nil
		Contexte.dire("forme", false, raison)
		local r = f.racine :: BasePart
		if r.Parent and Contexte.vivant then
			-- Il sort par la nuque, éjecté vers le haut, avec l'élan : on repart en vol.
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

-------------------------------------------------------------- Gestes
function Forme.rythme(f: any): number
	local m = Modules[f.id]
	return f.forme.rythme * (if m.rythme then m.rythme(f, os.clock()) else 1)
end

local ECRASE = { ecraser = true, marteau = true, masse_haut = true } :: { [string]: boolean }
function Forme.jouer(f: any, nom: string?, rythme: number?, visee: number?, retard: number?)
	if not nom then
		f.geste = nil
		f.corps.anim:jouer(nil)
		return
	end
	local ici = os.clock() - (retard or 0)
	f.geste, f.tGeste = nom, ici
	f.rythmeGeste = rythme or Forme.rythme(f)
	f.visee = visee or 0
	f.corps.anim:jouer(nom, (retard or 0) * f.rythmeGeste)
	local g = Gestes.Liste[nom]
	local impact = g.impacts[1]
	if not impact or g.tenu or g.muet then
		return
	end
	local dans = impact / f.rythmeGeste - (retard or 0)
	task.delay(math.max(0, dans - 0.12), function()
		if f.geste == nom and f.tGeste == ici then
			Sons.titan(f.id, "vide", f.corps:os("buste").Position, 0.9)
			-- Un effort de la voix, pas à chaque coup.
			if os.clock() > (f.prochainEffort or 0) then
				f.prochainEffort = os.clock() + 0.9 + math.random()
				Sons.titan(f.id, "effort", f.corps:os("tete").Position, 0.85) -- muet si ce titan n'a pas de voix
			end
		end
	end)
	local base = string.gsub(nom, "_g$", "")
	-- Un coup donné au sol le fait trembler et le fissure.
	local auSol = f.visee < -0.55 and C.Force[base] ~= nil and not g.jambe
	if ECRASE[base] or auSol then
		task.delay(math.max(0, dans), function()
			if f.geste == nom and f.tGeste == ici and Commun.actif(f) then
				Commun.fracas(Forme.pointCoup(f, g.main or "poignetD"), f.taille * (if ECRASE[base] then 0.36 else 0.26), (if ECRASE[base] then 1.1 else 0.8) + f.taille / 70)
			end
		end)
	end
	local m = Modules[f.id]
	if m.surCoup and C.Force[base] then
		m.surCoup(f, nom, function(): Vector3
			return Forme.pointCoup(f, g.main or "poignetD")
		end, math.max(0, dans))
	end
end
-- Le bout du bras, du pied ou de l'arme qui frappe.
function Forme.pointCoup(f: any, os_: string): Vector3
	local l = f.corps.s.longueurs.main
	local o = f.corps:os(os_)
	local arme = f.arme and f.forme.armes[f.arme]
	if arme and os_ == "poignetD" then
		return o * V(0, -l * 0.6, -arme.longueur * f.taille * arme.frappe)
	end
	return o * V(0, -l * 0.6, 0)
end

-- Un geste en cours empêche le suivant jusqu'à juste après son impact.
local function occupe(f: any): boolean
	local g = f.geste and Gestes.Liste[f.geste]
	if not g or g.tenu then
		return false
	end
	local t = (os.clock() - f.tGeste) * f.rythmeGeste
	if g.cri then
		return t < 1.3 -- le début du cri le retient ; ensuite il peut repartir, la bouche encore ouverte
	end
	return t < (g.impacts[1] or g.duree) + 0.12 and t < g.duree
end
Forme.occupe = occupe

local function impuissant(f: any, t: number): boolean
	return f.sort or t < f.hypnose or t < f.porteFin or f.projete ~= nil
end
local function charger(f: any, nom: string, mode: string, duree: number, o: any?): any
	local t = os.clock()
	local c: any = { nom = nom, mode = mode, debut = t, fin = t + duree }
	for k, v in (o or {}) :: any do
		c[k] = v
	end
	f.charge = c
	return c
end
Forme.charger = charger

-------------------------------------------------------------- Frapper
-- Cible la plus proche devant soi, pour aider à viser : un titan, ou un autre joueur transformé quand les duels sont permis.
function Forme.cible(f: any, portee: number?): any
	local avant = Maths.unite(Maths.plat(Camera.regard()), V(0, 0, -1))
	local mieux, choix = -math.huge, nil
	local function voir(x: any)
		local v = Maths.plat(x.pos - f.pos)
		local d = v.Magnitude - x.taille * 0.14
		local face = Maths.unite(v, avant):Dot(avant)
		if d < (portee or f.taille * 1.15) and face > 0.35 then
			local note = face * 40 - d
			if note > mieux then
				mieux, choix = note, x
			end
		end
	end
	for _, t in RenduTitans.liste do
		if not t.mort then
			voir(t)
		end
	end
	local g = Contexte.reglages
	if C.Duel[g and g.mode or "mission"] then
		for _, x in Forme.actives do
			if x ~= f then
				voir(x)
			end
		end
	end
	return choix
end

-- Où il va frapper : là où tu regardes. En bas il tape le sol, droit devant le corps de sa cible, en haut au-dessus de sa tête.
-- Renvoie la hauteur au-dessus de ses pieds, et la zone : « sol », « milieu » ou « haut ».
function Forme.hauteurVisee(f: any, x: any): (number, string)
	local K = C.Viser
	local g = math.deg(Camera.tangage)
	local milieu = f.taille * K.milieu
	if x then
		milieu = math.clamp(x.pos.Y - f.pos.Y + x.taille * (if x.taille > f.taille * 1.3 then 0.45 else 0.72), f.taille * 0.04, f.taille * 1.15)
	end
	local y = milieu
	if g < K.bas[1] then
		y += (f.taille * 0.03 - milieu) * Maths.doux(math.clamp((K.bas[1] - g) / (K.bas[1] - K.bas[2]), 0, 1))
	elseif g > K.haut[1] then
		y += (math.max(milieu, f.taille * K.dessus) - milieu) * Maths.doux(math.clamp((g - K.haut[1]) / (K.haut[2] - K.haut[1]), 0, 1))
	end
	return y, if y < f.taille * K.zoneSol then "sol" elseif y > f.taille * K.zoneHaut then "haut" else "milieu"
end

-- Le combo dépend de la hauteur visée, puis de la touche tenue : rien, avancer, côté ou reculer.
local function combo(f: any, zone: string): { string }
	local m = Modules[f.id]
	local q = (m.combos and m.combos(f, os.clock())) or (f.arme and f.forme.armes[f.arme]) or f.forme
	if q[zone] then
		return q[zone]
	end
	local d = Entrees.direction()
	local cle = "coups"
	if d.Magnitude > 0.2 then
		cle = if math.abs(d.X) > math.abs(d.Z) then "cote" elseif d.Z < 0 then "avant" else "arriere"
	end
	return q[cle] or q.coups
end

local function frapper(f: any)
	local t = os.clock()
	if f.charge or f.enAir or f.grimpe or impuissant(f, t) or occupe(f) then
		return
	end
	f.demande = 0
	local nom: string
	local s = Forme.serie
	local final = false
	local rythme = Forme.rythme(f)
	local x = Forme.cible(f)
	local y, zone = Forme.hauteurVisee(f, x)
	if s then
		local K = C.Capacites.feminin.E
		s.n += 1
		nom = s.gestes[s.n]
		local bon = s.n == 1 or math.abs(t - s.prochain) < K.tolerance
		if bon then
			s.parfaits += 1
		end
		s.prochain = t + math.max(K.tempo, (Gestes.Liste[nom].impacts[1] + 0.14) / rythme)
		final = s.n >= K.coups and s.parfaits >= K.coups
		Contexte.dire("rythme", bon, s.n, final)
		if s.n >= K.coups then
			Forme.serie = nil
		end
	else
		local coups = combo(f, zone)
		if t - f.dernierCoup > 1.6 / math.max(0.6, rythme) then
			f.coup = 0
		end
		f.coup += 1
		nom = coups[(f.coup - 1) % #coups + 1]
	end
	f.dernierCoup = t
	f.garde = false
	-- Le poing, le pied ou l'arme arrive exactement à cette hauteur (voir Animateur.viser).
	local arme = f.arme and f.forme.armes[f.arme]
	local bout = if arme and Gestes.Liste[nom].main == "poignetD" then V(0, -f.corps.s.longueurs.main * 0.6, -arme.longueur * f.taille * arme.frappe) else nil
	local visee = Animateur.viser(f.corps.s, f.forme.modele, nom, y, bout)
	f.vise = if x then Maths.lacet(Maths.unite(Maths.plat(x.pos - f.pos))) else Camera.lacet
	Forme.jouer(f, nom, rythme, visee)
	Reseau.Action:FireServer("coupForme", nom, visee, final)
	-- Le poids du corps part avec le coup, sans dépasser la cible.
	local pousse = f.taille * 0.42 * rythme
	if x then
		pousse = math.min(pousse, math.max(0, (Maths.plat(x.pos - f.pos).Magnitude - (x.taille * 0.14 + f.taille * 0.3)) * 3.4))
	end
	f.elan = CFrame.Angles(0, f.vise, 0).LookVector * pousse
end

-------------------------------------------------------------- Capacités
-- Les touches 2, 3 et 4 (ou A, E et R, ou la manette) lancent la capacité rangée dans cette case.
local CASES = { cableG = 1, cableD = 2, recharger = 3 } :: { [string]: number }
local PORTEE = 900 -- distance de visée, en studs ; le lancer du Bestial va plus loin
-- Ce que vise le centre de l'écran.
function Forme.point(f: any): Vector3
	local portee = if f.id == "bestial" then C.Capacites.bestial.A.portee else PORTEE
	local o, dir = Camera.rayon()
	local mieux = 260
	local m = map()
	if m then
		filtre.FilterDescendantsInstances = { m, workspace.Terrain }
		local x = workspace:Raycast(o, dir * portee, filtre)
		mieux = if x then x.Distance else portee
	end
	local tt, d = RenduTitans.viser(o, dir, mieux, 6)
	if tt and d then
		mieux = d
	end
	for _, a in Forme.actives do
		if a ~= f then
			local e = a.corps:viser(o, dir, mieux, 4)
			if e then
				mieux = e
			end
		end
	end
	return o + dir * mieux
end
function Forme.envoyer(f: any, touche: string, point: Vector3?)
	f.attentes[touche] = math.max(f.attentes[touche], os.clock() + 0.45) -- en attendant la réponse du serveur
	Reseau.Action:FireServer("pouvoir", touche, point or Forme.point(f))
end
local function lancer(f: any, touche: string)
	local t = os.clock()
	local k = C.Capacites[f.id][touche]
	local m = Modules[f.id]
	if impuissant(f, t) then
		return
	end
	-- Deuxième appui sur la même touche (jeter celui qu'on tient, par exemple).
	if m.encore and m.encore(f, touche) then
		return
	end
	if f.charge then
		return
	elseif t < f.attentes[touche] then
		Contexte.dire("refus", touche, "attente")
		return
	elseif f.energie < k.cout then
		Contexte.dire("refus", touche, "energie")
		return
	end
	if m.appui and m.appui(f, touche) then
		return
	end
	Forme.envoyer(f, touche)
end

-------------------------------------------------------------- Déplacement
-- Avance le long des murs. Assez vite, il passe à travers les maisons (le serveur les fait tomber).
local function avancerSol(f: any, delta: Vector3, vite: number): Vector3
	if not map() then
		return delta
	end
	local rayon = f.taille * 0.07
	local p = f.pos + HAUT * (f.taille * (if f.forme.toits then 0.36 else 0.2))
	for _ = 1, 3 do
		local l = delta.Magnitude
		if l < 1e-3 then
			break
		end
		local x = workspace:Spherecast(p, rayon, delta * (1 + 1 / l), filtre)
		if not x or x.Distance > l + 0.8 then
			break
		end
		if not f.forme.toits and maison(x.Instance) and vite > C.SeuilMaisons * math.min(1, 48 / f.taille) then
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
	local function ecarter(x: any)
		local e = Maths.plat(f.pos + delta - x.pos)
		local mini = (f.taille + x.taille) * 0.13
		if e.Magnitude < mini and math.abs(f.pos.Y - x.pos.Y) < x.taille * 0.8 then
			delta += Maths.unite(e, V(1, 0, 0)) * math.min(mini - e.Magnitude, 1.5)
		end
	end
	for _, t in RenduTitans.liste do
		if not t.mort and not t.attache then
			ecarter(t)
		end
	end
	for _, x in Forme.actives do
		if x ~= f and not x.attache then
			ecarter(x)
		end
	end
	return delta
end
local function border(p: Vector3): Vector3
	local carte = Contexte.carte
	if not carte or not carte.limite then
		return p
	end
	-- Le mur invisible arrête aussi les titans : ils glissent le long.
	local q, touche = Mur.point(carte.limite - 12, p)
	if touche then
		Vol.auMur()
	end
	return q
end

-- Un mur presque droit devant lui, assez haut pour s'y accrocher.
local function murDevant(f: any, dir: Vector3, portee: number, haut: number): RaycastResult?
	if not map() then
		return nil
	end
	local x = workspace:Raycast(f.pos + HAUT * f.taille * haut, dir * portee, filtre)
	return if x and math.abs(x.Normal.Y) < 0.45 then x else nil
end
local function accrocher(f: any, x: RaycastResult)
	f.grimpe = { n = Maths.unite(Maths.plat(x.Normal), -Commun.avant(f)), point = x.Position, debut = os.clock() }
	f.enAir, f.vy, f.vit, f.elan = false, 0, Vector3.zero, nil
	f.garde = false
	Forme.jouer(f, "grimper", 1)
	for _, c in { "G", "D" } do
		Effets.gravats(f.corps:main(c), 3, f.taille * 0.02, 14, rgb(150, 142, 132))
	end
	Sons.jouer("coup_sec", x.Position, 0.6)
end
local function decrocher(f: any, vit: Vector3, vy: number)
	f.grimpe = nil
	f.enAir, f.vit, f.vy, f.sauteMur = true, vit, vy, os.clock()
	Forme.jouer(f, "saut_lourd", 1.4)
end
local function grimper(f: any, dt: number, dir: Vector3)
	local g = f.grimpe
	local vite = f.forme.grimpe * (if Entrees.tenues.course then 1.35 else 1)
	-- Haut et bas avec avancer et reculer, les côtés avec gauche et droite.
	local cote = HAUT:Cross(g.n)
	local d = Entrees.direction()
	local monte = V(cote.X, 0, cote.Z) * -d.X * vite * 0.7 + HAUT * -d.Z * vite
	g.vit = (g.vit or Vector3.zero):Lerp(monte, Maths.lissage(9, dt))
	local p = f.pos + g.vit * dt
	local x = workspace:Raycast(p + HAUT * f.taille * 0.42 + g.n * 3, -g.n * f.taille * 0.5, filtre)
	if x and math.abs(x.Normal.Y) < 0.45 then
		g.n = Maths.unite(g.n:Lerp(Maths.unite(Maths.plat(x.Normal), g.n), Maths.lissage(8, dt)), g.n)
		local colle = V(x.Position.X, p.Y, x.Position.Z) + g.n * f.taille * 0.12
		p = V(p.X + (colle.X - p.X) * Maths.lissage(14, dt), p.Y, p.Z + (colle.Z - p.Z) * Maths.lissage(14, dt))
	elseif d.Z < 0.1 and g.vit.Y > -1 then
		-- Plus de mur devant la poitrine : il est en haut, il se hisse et passe par-dessus.
		decrocher(f, -g.n * f.taille * 0.62, math.sqrt(2 * C.Gravite * f.taille * 0.34))
		return
	else
		decrocher(f, Vector3.zero, 0)
		return
	end
	local y = RenduTitans.sol(p)
	if p.Y <= y then
		p = V(p.X, y, p.Z)
		if g.vit.Y < -1 then
			f.grimpe = nil
			Forme.jouer(f, nil)
		end
	end
	f.pos = border(p)
	f.vit = Vector3.zero
	f.rythmeGeste = math.clamp(g.vit.Magnitude / (f.taille * 0.42), 0, 3)
	f.lacet += math.clamp(Maths.ecartAngle(f.lacet, Maths.lacet(-g.n)), -9 * dt, 9 * dt)
	g.pas = (g.pas or 0) + g.vit.Magnitude * dt
	if g.pas > f.taille * 0.2 then
		g.pas = 0
		g.main = if g.main == "D" then "G" else "D"
		local m = f.corps:main(g.main)
		Effets.gravats(m, 2, f.taille * 0.016, 10, rgb(150, 142, 132))
		Effets.souffle("poussiere", m, 2, 1)
		Sons.jouer("pas_leger", m, 0.8)
	end
	local _ = dir
end

local function sauter(f: any)
	local t = os.clock()
	if f.charge or impuissant(f, t) or occupe(f) or t < f.fatigue and t > f.rage then
		return
	end
	if f.grimpe then
		-- Depuis un mur : il bondit loin de lui, ou plus haut s'il avance.
		local d = Entrees.direction()
		local n = f.grimpe.n
		decrocher(f, if d.Z < -0.2 then n * 12 else n * f.taille * 1.1 + Maths.plat(Camera.regard()) * f.taille * 0.6, math.sqrt(2 * C.Gravite * f.taille * 0.5))
		f.sauteMur = t
		return
	elseif f.enAir then
		return
	end
	f.enAir = true
	f.garde = false
	f.vy = math.sqrt(2 * C.Gravite * f.taille * (f.forme.saut or C.Saut))
	Forme.jouer(f, "saut_lourd", if f.forme.toits then 1.6 else 1)
	Effets.onde(f.pos, f.taille * 0.35)
	Effets.souffle("poussiere", f.pos, 6, 3)
	Sons.jouer("coup_titan", f.pos, 0.6, 0.85)
	Sons.titan(f.id, "pas", f.pos, 1, 0.9)
end

local function atterrir(f: any, y: number, objet: Instance?)
	local chute = -f.vy
	f.enAir, f.vy = false, 0
	f.pos = V(f.pos.X, y, f.pos.Z)
	local leger = f.forme.toits and chute < 190
	if leger then
		-- Il retombe en souplesse et garde toute sa vitesse.
		Forme.jouer(f, nil)
		Effets.souffle("poussiere", f.pos, 5, 2.4)
		if objet and maison(objet) then
			Effets.gravats(f.pos, 7, 1.4, 26, rgb(150, 78, 58))
			Sons.jouer("tuile", f.pos, 1, 0.8, 3)
			Sons.jouer("bois_brise", f.pos, 0.8, 0.8)
		end
		Contexte.dire("tremble", f.pos, 0.35, 160)
	else
		Forme.jouer(f, nil)
		f.corps.anim:jouer("reception")
		f.rythmeGeste = 1
		f.vit *= 0.35
		Commun.fracas(f.pos, f.taille * 0.45, 1 + math.clamp(chute / 160, 0, 1.4))
	end
end

-- Tenu par un autre titan : on suit ses mains.
function Forme.suivreMains(f: any)
	local cf: CFrame = f.attache()
	local _, l = cf:ToOrientation()
	f.tenu, f.pos, f.lacet, f.vit = cf, cf.Position, l, Vector3.zero
end

local errance = { cap = 0, prochain = 0 }
local envoiDirection = 0
local function controler(f: any, dt: number)
	local forme = f.forme
	local r = f.racine :: BasePart
	local t = os.clock()
	local m = Modules[f.id]
	local dir = CFrame.Angles(0, Camera.lacet, 0) * Entrees.direction()
	local charge = f.charge
	if charge and t > charge.fin then
		f.charge, charge = nil, nil
		Forme.jouer(f, nil)
	end
	f.energie = math.min(C.Energie, f.energie + (if f.garde then 0 else C.EnergieRegain) * dt)
	local tenu = t < f.porteFin
	if tenu then
		dir = Vector3.zero
	elseif t < f.hypnose then
		-- Il n'écoute plus : ses jambes vont où elles veulent.
		if t > errance.prochain then
			errance.prochain = t + 0.5 + math.random()
			errance.cap = math.random() * math.pi * 2
		end
		dir = CFrame.Angles(0, errance.cap, 0).LookVector * 0.7
	end

	-- La garde : tant que le bouton est tenu, dès que c'est possible.
	local veut = Entrees.tenues.saisir == true and not Contexte.bloque and not charge and not f.enAir and not f.grimpe and not impuissant(f, t) and not occupe(f) and t > f.gardeBloque and f.energie > 4 and Forme.serie == nil
	if veut ~= f.garde or (veut and not f.gardeServeur and t - f.gardeEnvoi > 0.6) then
		if f.garde ~= veut then
			Forme.jouer(f, if veut then (if f.arme then forme.gardeArme else forme.garde) else nil, 1.3)
		end
		f.garde = veut
		f.gardeEnvoi = t
		Reseau.Action:FireServer("garde", veut)
	end

	local vmax = (if Entrees.tenues.course or Entrees.sprint then forme.course else forme.vitesse) * (if m.allure then m.allure(f, t) else 1)
	local lourd = 54 / f.taille
	local attaque = occupe(f)
	if attaque then
		vmax *= 0.3
	elseif f.garde then
		vmax = forme.vitesse * C.GardeVitesse * (if f.id == "feminin" then 1.5 else 1) -- elle tourne autour, sur la pointe des pieds
	end
	local voulue = dir * vmax
	local prise = 3.6 * math.sqrt(lourd)
	local mode = charge and charge.mode
	if mode == "foncer" then
		-- Buste baissé, à travers les maisons.
		f.lacet += math.clamp(Maths.ecartAngle(f.lacet, Camera.lacet), -1.3 * dt, 1.3 * dt)
		voulue = Commun.avant(f) * charge.vitesse
		prise = 7
	elseif mode == "libre" then
		voulue = dir * forme.vitesse * (charge.part or 0.5)
	elseif mode == "elan" then
		voulue = charge.vitesse
		prise = 30
	elseif charge then
		voulue = Vector3.zero
	end
	f.vit = f.vit:Lerp(Maths.plat(voulue), Maths.lissage(if f.enAir and mode ~= "elan" then 1.2 else prise, dt))
	-- Orientation : vers la marche, vers la cible quand il frappe, vers la caméra quand il se protège ou qu'il vise.
	local cap: number? = nil
	if attaque and f.vise then
		cap = f.vise
	elseif f.garde or (charge and charge.cap) then
		cap = Camera.lacet
	elseif dir.Magnitude > 0.1 and (not charge or mode == "libre") then
		cap = Maths.lacet(dir)
	end
	if cap then
		local vitesse = (if attaque then 6 elseif charge and charge.cap then 3.4 else 2.7) * math.sqrt(lourd) * (if forme.toits then 1.7 else 1)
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
	local vyEnvoi = 0
	if f.projete then
		-- Jeté : il vole, puis reste un moment au sol avant de se relever.
		local x = f.projete
		x.v -= HAUT * C.Gravite * dt
		local p = border(f.pos + x.v * dt)
		local y = RenduTitans.sol(p)
		f.lacet += math.clamp(Maths.ecartAngle(f.lacet, Maths.lacet(Maths.unite(-Maths.plat(x.v), V(0, 0, 1)))), -8 * dt, 8 * dt)
		f.vit = Vector3.zero
		if p.Y <= y and x.v.Y < 0 then
			f.pos = V(p.X, y, p.Z)
			Forme.auSol(f)
		else
			f.pos = p
			vyEnvoi = x.v.Y
		end
	elseif f.attache then
		Forme.suivreMains(f)
	elseif mode == "bond" then
		local u = math.clamp((t - charge.debut) / (charge.fin - charge.debut), 0, 1)
		f.pos = charge.de:Lerp(charge.vers, u) + HAUT * math.sin(u * math.pi) * charge.haut
		f.lacet += math.clamp(Maths.ecartAngle(f.lacet, Maths.lacet(Maths.unite(Maths.plat(charge.vers - charge.de), V(0, 0, -1)))), -8 * dt, 8 * dt)
		f.enAir = u < 1
		f.vit = Maths.plat(charge.vers - charge.de) * 0.3 / math.max(0.3, charge.fin - charge.debut)
		vyEnvoi = 1
	elseif mode == "suivre" then
		local cf = charge.suivre(t, dt)
		if cf then
			f.pos = cf.Position
			local _, l = cf:ToOrientation()
			f.lacet += Maths.ecartAngle(f.lacet, l) * Maths.lissage(16, dt)
		end
		f.enAir, f.vy, f.vit = true, 0, Vector3.zero
	elseif f.grimpe then
		if map() then
			grimper(f, dt, dir)
		end
	else
		if mode == "elan" then
			f.vy = charge.vitesse.Y
			f.enAir = f.enAir or f.vy > 1
		end
		-- Un mur devant lui : il s'y accroche.
		if forme.grimpe and not charge and dir.Magnitude > 0.3 and not attaque and t - (f.sauteMur or 0) > 0.35 then
			local dans = Maths.unite(dir)
			local x = murDevant(f, dans, f.taille * 0.24 + f.vit.Magnitude * 0.04, 0.5)
			local seul = x and (forme.toits or not maison(x.Instance))
			if x and seul and Maths.unite(Maths.plat(x.Normal)):Dot(-dans) > 0.55 and (forme.toits or f.enAir or Entrees.tenues.espace) then
				accrocher(f, x)
			end
		end
		if not f.grimpe then
			delta = avancerSol(f, delta, f.vit.Magnitude)
			local p = border(f.pos + Maths.plat(delta))
			local y, objet = solSous(f, p)
			f.surToit = objet ~= nil and maison(objet :: Instance) ~= nil
			if not f.enAir and f.pos.Y - y > math.max(6, f.taille * 0.15) then
				f.enAir, f.vy = true, 0 -- plus rien sous les pieds : il tombe en gardant sa vitesse
			end
			if f.enAir then
				f.vy -= (if mode == "elan" then 0 else C.Gravite) * dt
				local h = p.Y + f.vy * dt
				f.pos = V(p.X, math.max(h, y), p.Z)
				if h <= y and f.vy <= 0 then
					atterrir(f, y, objet)
				end
				vyEnvoi = f.vy
			else
				f.pos = V(p.X, f.pos.Y + (y - f.pos.Y) * Maths.lissage(14, dt), p.Z)
			end
		end
	end
	-- Le corps humain, caché, suit les pieds du titan : c'est lui que voit le serveur.
	r.CFrame = CFrame.new(f.pos + HAUT * 3) * CFrame.Angles(0, f.lacet, 0)
	Vol.applique(r, if mode == "bond" then f.vit * 3 else V(f.vit.X, vyEnvoi, f.vit.Z))
	r.AssemblyAngularVelocity = Vector3.zero
	Camera.vitesse = f.vit
	Camera.virage = 0
	if f.demande > 0 and t - f.demande < 0.35 then
		frapper(f)
	end
	-- Pendant qu'il vise ou qu'il porte quelqu'un, le serveur sait où il regarde.
	if charge and charge.cap then
		envoiDirection += dt
		if envoiDirection > 0.12 then
			envoiDirection = 0
			Reseau.Action:FireServer("direction", Camera.regard(), Forme.point(f))
		end
	end
	-- L'enchaînement s'arrête si on attend trop.
	local s = Forme.serie
	if s and t > s.prochain + 0.8 then
		Forme.serie = nil
	end
end

-- Fin d'une projection : couché, puis il se relève.
function Forme.auSol(f: any)
	local P = C.Projection
	f.projete = nil
	f.enAir, f.vy = false, 0
	f.porteFin = os.clock() + P.ausol + P.releve
	Forme.jouer(f, "au_sol", 1)
	Commun.fracas(f.pos, f.taille * 0.5, 2)
	Commun.apres(f, P.ausol, function()
		Forme.jouer(f, "releve", 1.5 / P.releve)
	end)
	Commun.apres(f, P.ausol + P.releve, function()
		Forme.jouer(f, nil)
	end)
end

-------------------------------------------------------------- Messages du serveur
local function retardDe(t0: number): number
	return math.clamp(workspace:GetServerTimeNow() - t0, 0, 0.5)
end
-- D'où sort la vapeur quand il se détransforme : surtout de la nuque, puis des épaules et du dos, jusqu'à cacher tout le haut du corps.
local SORTIE: { Commun.Bouche } = {
	{ os = "nuque", vers = V(0, 1, 0.5), debit = 1.5 }, { os = "nuque", vers = V(0.7, 0.6, 0.35) }, { os = "nuque", vers = V(-0.7, 0.6, 0.35) },
	{ os = "epauleG", vers = V(-0.6, 0.8, 0.2), debit = 0.6 }, { os = "epauleD", vers = V(0.6, 0.8, 0.2), debit = 0.6 },
	{ os = "buste", place = V(0, 0.02, 0.07), vers = V(0, 0.5, 1), debit = 0.8 }, { os = "colonne", place = V(0, 0, 0.07), vers = V(0, 0.4, 1) }, { os = "bassin", place = V(0, 0.03, 0.07), vers = V(0, 0.6, 0.8) },
	{ os = "tete", vers = V(0, 0.9, -0.3), debit = 0.6 }, { os = "hancheG", vers = V(-0.8, 0.5, 0.2), debit = 0.7 }, { os = "hancheD", vers = V(0.8, 0.5, 0.2), debit = 0.7 },
}
local MESSAGES: { [string]: (...any) -> () } = {
	debut = debuter,
	fin = finir,
	geste = function(userId: number, geste: string, t0: number, rythme: number, visee: number)
		local f = Forme.actives[userId]
		if f then
			Forme.jouer(f, geste, rythme, visee, retardDe(t0))
			f.garde = false
		end
	end,
	impact = function(userId: number, point: Vector3, force: number?)
		local f = Forme.actives[userId]
		local k = force or 1
		Commun.impact(point, k)
		if f then
			local m = Modules[f.id]
			if m.surImpact then
				m.surImpact(f, point, k)
			end
			-- Petit arrêt : le coup s'écrase, puis repart.
			f.corps.anim:figer(math.clamp(0.05 + 0.04 * k, 0.05, 0.16) * (if f.taille > 80 then 1.4 else 1))
			if f.moi then
				Camera.recul = -4 - 2 * math.min(k, 3)
				Camera.choquer(Commun.avant(f), 0.25 * math.min(k, 3))
			end
		end
	end,
	pouvoir = function(userId: number, nom: string, t0: number, ...)
		local f = Forme.actives[userId]
		if not f then
			return
		end
		local action = Modules[f.id].pouvoirs[nom] or Commun.pouvoirs[nom]
		if action then
			f.garde = false
			action(f, retardDe(t0), ...)
			if f.moi then
				Contexte.dire("pouvoirLance", nom)
			end
		end
	end,
	etat = function(userId: number, cle: string, valeur: any)
		local f = Forme.actives[userId]
		if not f then
			return
		end
		if cle == "garde" then
			f.gardeServeur = valeur
			if not f.moi then
				f.garde = valeur
				if valeur then
					Forme.jouer(f, if f.arme then f.forme.gardeArme else f.forme.garde, 1.3)
				elseif f.geste == f.forme.garde or f.geste == f.forme.gardeArme then
					Forme.jouer(f, nil)
				end
			end
		end
		local m = Modules[f.id]
		if m.etat then
			m.etat(f, cle, valeur)
		end
	end,
	energie = function(valeur: number)
		local f = Contexte.forme
		if f then
			f.energie = valeur
		end
	end,
	vie = function(part: number, armure: number?)
		local f = Contexte.forme
		if f then
			f.vie = part
			f.armure = armure or f.armure
		end
	end,
	attentes = function(touche: string, secondes: number)
		local f = Contexte.forme
		if f then
			f.attentes[touche] = os.clock() + secondes
		end
	end,
	encaisse = function(userId: number, dir: Vector3, genre: string, force: number)
		local f = Forme.actives[userId]
		if not f then
			return
		end
		local p = f.corps:os("buste").Position - Maths.unite(dir, V(0, 0, 1)) * f.taille * 0.08
		if genre == "garde" then
			f.corps.anim:figer(0.05)
			Effets.souffle("etincelle", p, 14, 2.4, -dir)
			Effets.onde(p, f.taille * 0.18, nil, 0.25)
			Sons.jouer(if f.id == "cuirasse" then "plaque" else "coup_sec", p, 0.7)
		else
			f.corps.anim:figer(if genre == "nuque" then 0.14 else 0.07)
			Effets.souffle("eclat", p, if genre == "coup" then 12 else 24, 3)
			Effets.souffle("poussiere", p, 4, 2.4, dir)
			Sons.titan(f.id, "coup", p, 0.9)
			if Cris.de(f.id).crie and math.random() < 0.5 then
				Sons.jouer("grognement", f.corps:os("tete").Position, 0.8, math.clamp(math.sqrt(50 / f.taille), 0.6, 1.2))
			end
			-- Il plie sous le coup, sauf s'il est déjà lancé dans un geste.
			if not f.charge and not occupe(f) and not f.grimpe and not f.enAir and not f.attache and not f.projete and genre ~= "garde" then
				Forme.jouer(f, "touche", if genre == "coup" then 1.4 else 0.9)
			end
		end
		if f.moi then
			Camera.secouer(if genre == "garde" then 0.4 else 0.9)
			Camera.choquer(dir, if genre == "garde" then 0.3 else 0.8)
			if not f.projete and not f.attache and not f.grimpe then
				f.elan = (f.elan or Vector3.zero) + Maths.plat(dir) * force
			end
			if genre == "brise" then
				f.gardeBloque = os.clock() + 1.2
				Contexte.dire("avis", "GARDE BRISÉE")
			elseif genre == "nuque" then
				Contexte.dire("avis", "TOUCHÉ À LA NUQUE")
			end
		end
	end,
	-- Il se détransforme : il s'accroupit, tête baissée, un écran de vapeur sort de sa nuque, puis « fin » arrive et on sort à travers.
	sortie = function(userId: number, t0: number)
		local f = Forme.actives[userId]
		if not f then
			return
		end
		local S = T.Sortie
		local retard = retardDe(t0)
		f.sort = true
		f.garde, f.grimpe, f.elan = false, nil, nil
		if f.moi then
			Forme.serie = nil
		end
		f.charge = { nom = "Sortie", mode = "fixe", debut = os.clock(), fin = os.clock() + S.duree + 1.5 }
		Forme.jouer(f, "sortir", 1, nil, retard)
		Commun.apres(f, 0.62 - retard, function()
			-- Le genou et le poing touchent le sol.
			local p = f.pos + Commun.avant(f) * f.taille * 0.12
			Commun.fracas(p, f.taille * 0.16, 0.5 + f.taille / 180)
		end)
		Commun.fumer(f, "sortie", SORTIE, S.duree + 0.4, { debit = 34, vitesse = 0.3, vie = S.apres, force = function(age: number): number
			return Maths.plage(age + retard, S.vapeur, S.plein) ^ 1.4
		end })
		Commun.apres(f, S.vapeur - retard, function()
			Sons.jouer("vapeur", f.corps:point("nuque"), 1, 0.85)
			Sons.pendant("vapeur_pression", function(): Vector3
				return f.corps:point("nuque")
			end, S.duree - S.vapeur, 0.9)
		end)
	end,
	-- Un autre le tient : il ne peut plus que se débattre.
	porte = function(userId: number, porteur: number, geste: string, duree: number)
		local f = Forme.actives[userId]
		if not f then
			return
		end
		f.porteFin = os.clock() + duree
		f.charge, f.grimpe, f.garde, f.projete = nil, nil, false, nil
		f.attache = nil
		local p = porteur ~= 0 and Forme.actives[porteur] or nil
		if p and Modules[p.id].porter then
			Modules[p.id].porter(p, f)
		end
		Forme.jouer(f, if Gestes.Liste[geste] then geste else "saisi", 1)
		if f.moi and porteur ~= 0 then
			Contexte.dire("avis", "TU ES SAISI")
		end
	end,
	projete = function(userId: number, p: Vector3, v: Vector3, vol: number)
		local f = Forme.actives[userId]
		if not f then
			return
		end
		f.attache = nil
		f.porteFin = os.clock() + vol + C.Projection.ausol + C.Projection.releve
		Forme.jouer(f, "projete", 1)
		if f.moi then
			f.pos, f.enAir = p, true
			f.projete = { v = v }
		else
			Commun.apres(f, vol, function()
				Forme.auSol(f)
			end)
		end
	end,
	hypnose = function(userId: number, duree: number)
		local f = Forme.actives[userId]
		if f then
			f.hypnose = os.clock() + duree
			f.garde, f.charge = false, nil
			Forme.jouer(f, "fixer", 1)
			Commun.halo(f, "hypnose", rgb(236, 206, 96), f.hypnose, function(t: number): number
				return 0.5 + 0.4 * math.sin(t * 6)
			end)
			if f.moi then
				Contexte.dire("avis", "TU NE CONTRÔLES PLUS TON TITAN")
			end
		end
	end,
	-- Un titan du jeu qui obéit au cri du Bestial.
	obeit = function(titanId: number, duree: number)
		Modules.bestial.obeir(titanId, duree)
	end,
	-- Le souffle repousse un soldat et arrache ses câbles.
	souffle = function(p: Vector3, force: number)
		local r = Contexte.racine
		if r and not Contexte.forme and Contexte.enJeu() then
			Vol.lacherTout()
			Vol.pousser(Maths.unite(Maths.plat(r.Position - p), V(0, 0, 1)) * force + HAUT * force * 0.45)
			Contexte.dire("tremble", r.Position, 1, 100)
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
			ranger(f)
			f.corps:detruire()
			Forme.actives[userId] = nil
			if f.moi then
				Contexte.forme = nil
			end
			continue
		end
		if not f.moi then
			local but = r.Position - HAUT * 3
			if f.attache then
				Forme.suivreMains(f)
			else
				f.pos = if (but - f.pos).Magnitude > 120 then but else f.pos:Lerp(but, Maths.lissage(16, dt))
				local _, lacet = r.CFrame:ToOrientation()
				f.lacet += Maths.ecartAngle(f.lacet, lacet) * Maths.lissage(12, dt)
				f.vit = Maths.plat(r.AssemblyLinearVelocity)
				f.enAir = f.pos.Y - solSous(f, f.pos) > math.max(5, f.taille * 0.12)
			end
			if f.charge and t > f.charge.fin then
				f.charge = nil
				Forme.jouer(f, nil)
			end
		end
		if f.attache and t > f.porteFin then
			f.attache = nil
		end
		if not f.attache then
			f.tenu = nil
		end
		local impuissante = t < f.hypnose or f.attache ~= nil or f.projete ~= nil
		local regard = if f.moi and not impuissante then f.corps:os("tete").Position + Camera.regard() * 300 else nil
		local colle = f.enAir or f.grimpe or f.attache or f.projete
		f.corps:avancer(dt, (if f.attache and f.tenu then f.tenu else CFrame.new(f.pos) * CFrame.Angles(0, f.lacet, 0)), if f.grimpe then Vector3.zero else f.vit, { sol = if colle then nil else f.sol, cible = regard, rythme = f.rythmeGeste * (if t < (f.lent or 0) then 0.3 else 1), hauteur = f.visee, colere = if t < f.rage then 1 else nil })
		local m = Modules[f.id]
		if m.avancer then
			m.avancer(f, dt, t)
		end
		Commun.avancerEffets(f, t, dt)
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
		elseif CASES[action] then
			lancer(f, f.cases[CASES[action]])
		elseif action == "finir" then
			Reseau.Action:FireServer("finirForme") -- touche 5 : il s'accroupit et on sort
		elseif action == "espace" then
			sauter(f)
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
		if not f then
			return
		end
		if action == "serum" then
			f.quitter = nil
		elseif CASES[action] and Modules[f.id].relache then
			Modules[f.id].relache(f, f.cases[CASES[action]])
		end
	end)
end

function Forme.vider()
	for userId, f in Forme.actives do
		ranger(f)
		f.corps:detruire()
		Transformation.cacher(f.perso, false)
		Forme.actives[userId] = nil
	end
	for userId in table.clone(Transformation.scenes) do
		Transformation.fermer(userId)
	end
	Contexte.forme = nil
	Forme.serie = nil
end

return Forme
