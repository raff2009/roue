--!strict
-- Les titans vus du serveur : où ils sont, ce qu'ils font, qui ils touchent.
-- Le serveur ne crée aucun corps : chaque joueur affiche les titans à partir de ces informations.
local Vertige = game:GetService("ReplicatedStorage").Vertige
local Config = Vertige.Config
local Commun = Vertige.Commun
local C = require(Config.Titans)
local General = require(Config.General)
local Combat = require(Config.Combat)
local Rigs = require(Commun.Rigs) :: any
local Squelette = require(Commun.Squelette)
local Animateur = require(Commun.Animateur)
local Gestes = require(Commun.Gestes)
local Maths = require(Commun.Maths)
local Paquet = require(Commun.Paquet)
local Reseau = require(Commun.Reseau)
local Navigation = require(script.Parent.Navigation)
local Etat = require(script.Parent.Etat)

local Titans = {}
Titans.liste = {} :: { [number]: any }
Titans.porte = nil :: { position: Vector3, rayon: number, interet: number }? -- en mission Défense
-- Appels vers les autres fichiers, remplis par Partie.
Titans.surMort = function(_t: any, _j: Player?) end
Titans.surPorte = function(_t: any) end
Titans.surToucher = function(_e: any, _degats: number, _dir: Vector3, _t: any) end
Titans.surPrise = function(_e: any, _t: any) end
Titans.surRelache = function(_e: any, _t: any, _broye: boolean) end

local h = Maths.hasard(os.time() % 100000)
local prochain = 0
local ZERO = Vector3.zero
local HAUT = Vector3.new(0, 1, 0)

-- Squelettes gardés en mémoire par modèle et par taille.
local squelettes: { [string]: any } = {}
function Titans.squelette(modele: string, taille: number): any
	local cle = modele .. taille
	local s = squelettes[cle]
	if not s then
		s = Squelette.creer(taille, Rigs[modele])
		squelettes[cle] = s
	end
	return s
end

-- Geste sans dégâts, qui occupe le titan un moment (cri, posture).
function Titans.montrer(t: any, geste: string, duree: number, facteur: number?, apres: (() -> ())?)
	Titans.jouer(t, geste, 0, facteur)
	t.vitesse = 0
	t.attaque = { a = { rayon = 0, degats = 0 }, geste = geste, impact = 999, fenetre = 0, fin = duree * t.gesteRythme, touches = {}, repos = 0.3, apres = apres }
end

function Titans.creer(o: any): any
	repeat
		prochain = prochain % 250 + 1
	until not Titans.liste[prochain]
	local taille = math.round(o.taille * 10) / 10
	local couche = if taille < 24 then 1 else 2
	local pos = if o.fixe then o.position else Navigation.pointLibre(o.position, couche)
	local t = {
		id = prochain, modele = o.modele, type = o.type, taille = taille, couche = couche,
		s = Titans.squelette(o.modele, taille), style = o.style or o.modele,
		pos = pos, saut = 0, lacet = o.lacet or Maths.tirer(h, -math.pi, math.pi), vitesse = 0,
		vie = o.vie, vieMax = o.vie, degats = o.degats or 1,
		marche = o.marche, course = o.course, rotation = o.rotation, vue = o.vue or 300, delai = o.delai or 1.4,
		attaques = o.attaques or {}, rythmeBase = C.Modeles[o.modele].rythme * math.clamp((40 / taille) ^ 0.25, 0.62, 1.22) * (o.rythme or 1),
		etat = "naitre", finEtat = os.clock() + 1.6, geste = nil :: string?, gesteT0 = 0, gesteRythme = 1, visee = 0,
		attaque = nil :: any, prochaine = os.clock() + Maths.tirer(h, 1.5, 3), cible = nil :: any, revoir = 0, vuDepuis = 0,
		jambes = { G = 0, D = 0 }, bras = { G = 0, D = 0 }, brasCoupe = { G = 0, D = 0 }, pris = nil :: any, prisFin = 0,
		but = nil :: Vector3?, bloque = 0, detour = nil :: Vector3?, detourFin = 0, fixe = o.fixe or false,
		boss = o.boss, mort = false, os = nil :: { CFrame }?, aides = {} :: { [Player]: number }, pose = {} :: { [string]: CFrame },
	}
	Titans.liste[t.id] = t
	Etat.diffuser(Reseau.Titan, "naitre", Titans.fiche(t))
	Titans.jouer(t, "naitre", 0, 1.15)
	return t
end

function Titans.fiche(t: any): any
	return {
		id = t.id, modele = t.modele, type = t.type, taille = t.taille, position = t.pos, lacet = t.lacet, vie = t.vie, vieMax = t.vieMax,
		geste = if t.geste then Gestes.Numeros[t.geste] else 0, t0 = t.gesteServeur, rythme = t.gesteRythme, visee = t.visee, mort = t.mort,
	}
end

-- Joue un geste, chez tous les joueurs en même temps.
function Titans.jouer(t: any, nom: string?, visee: number?, facteur: number?)
	t.geste = nom
	t.gesteT0 = os.clock()
	t.gesteServeur = workspace:GetServerTimeNow()
	t.gesteRythme = t.rythmeBase * (facteur or 1)
	t.visee = visee or 0
	Etat.diffuser(Reseau.Titan, "geste", t.id, if nom then Gestes.Numeros[nom] else 0, t.gesteServeur, t.gesteRythme, t.visee)
end

function Titans.temps(t: any): number
	return (os.clock() - t.gesteT0) * t.gesteRythme
end

function Titans.racine(t: any): CFrame
	return CFrame.new(t.pos + HAUT * t.saut) * CFrame.Angles(0, t.lacet, 0)
end

-- Position d'un os dans le monde, d'après le geste en cours.
function Titans.os(t: any, nom: string, tg: number?): CFrame
	local bas = Animateur.poseServeur(t.s, t.style, t.geste, tg or Titans.temps(t), t.pose, t.visee)
	return Squelette.os(t.s, Titans.racine(t) * CFrame.new(0, -bas, 0), t.pose, nom)
end

-- Tous les os dans le monde, pour les capsules (lances, morsures).
function Titans.monde(t: any): { CFrame }
	local bas = Animateur.poseServeur(t.s, t.style, t.geste, Titans.temps(t), t.pose, t.visee)
	t.os = Squelette.resoudre(t.s, Titans.racine(t) * CFrame.new(0, -bas, 0), t.pose, t.os or {})
	return t.os
end

local ZONES: { [string]: string } = { jambeG = "genouG", jambeD = "genouD", brasG = "coudeG", brasD = "coudeD", corps = "colonne" }
function Titans.point(t: any, zone: string): Vector3
	if zone == "nuque" then
		return Titans.os(t, "cou") * t.s.nuque
	elseif zone == "yeux" then
		return Titans.os(t, "tete") * t.s.oeil
	end
	return Titans.os(t, ZONES[zone] or "buste").Position
end

-- Hauteur et distance de la main au moment du coup, pour viser juste.
local reperes: { [string]: { y: number, d: number, ey: number } } = {}
local function repere(t: any, geste: string): any
	local cle = t.modele .. t.style .. geste
	local r = reperes[cle]
	if not r then
		local s = Titans.squelette(t.modele, 1)
		local g = Gestes.Liste[geste]
		local pose = {}
		local bas = Animateur.poseServeur(s, t.style, geste, g.impacts[1] or 0, pose)
		local base = CFrame.new(0, -bas, 0)
		local main = Squelette.os(s, base, pose, g.main or "poignetD").Position
		local cote = if g.main and string.sub(g.main, -1) == "G" then "G" else "D"
		local ep = Squelette.os(s, base, pose, if g.main == "tete" then "buste" else "epaule" .. cote).Position
		r = { y = main.Y - ep.Y, d = math.max(0.05, -(main.Z - ep.Z)), ey = ep.Y }
		reperes[cle] = r
	end
	return r
end

local function viser(t: any, geste: string, cible: Vector3): number
	local g = Gestes.Liste[geste]
	if not g.main or g.jambe then
		return 0
	end
	local r = repere(t, geste)
	local rel = (cible - t.pos) / t.taille
	local d = math.max(0.12, Maths.plat(rel).Magnitude)
	local voulu = math.atan2(rel.Y - r.ey, d)
	return math.clamp(voulu - math.atan2(r.y, r.d), -0.95, 0.85)
end

-- Lance une attaque. `a` est une ligne de Config/Titans > Attaques.
function Titans.attaquer(t: any, a: any, cible: Vector3?, facteur: number?): any
	local geste: string = a.geste
	if a.miroir and cible then
		local rel = Titans.racine(t):PointToObjectSpace(cible)
		local gauche = rel.X < 0
		local maintenant = os.clock()
		if t.brasCoupe[if gauche then "G" else "D"] > maintenant and not Gestes.Liste[geste].jambe then
			gauche = not gauche
		end
		if gauche then
			geste ..= "_g"
		end
	end
	Titans.jouer(t, geste, if cible then viser(t, geste, cible) else 0, facteur)
	local g = Gestes.Liste[geste]
	t.attaque = { a = a, geste = geste, impact = g.impacts[1] or 0.5, fenetre = g.fenetre or 0.15, fin = g.duree, touches = {}, avant = nil, sol = false, de = t.pos, vers = nil, porte = false }
	if a.avance and cible then
		local v = Maths.plat(cible - t.pos)
		local d = math.min(v.Magnitude, a.max * t.taille)
		local arrivee = t.pos + Maths.unite(v) * math.max(0, d - t.taille * 0.18)
		t.attaque.vers = Navigation.pointLibre(arrivee, t.couche)
	end
	t.vitesse = 0
	return t.attaque
end

-- Touche tous les joueurs dans une boule. Sert aux attaques de zone des boss.
function Titans.zone(t: any, centre: Vector3, rayon: number, degats: number, touches: { [any]: boolean }?): number
	local n = 0
	for _, e in Etat.joueurs do
		if Etat.actif(e) and not (touches and touches[e]) then
			local p, r = Etat.corps(e)
			if (p - centre).Magnitude < rayon + r then
				if touches then
					touches[e] = true
				end
				n += 1
				Titans.surToucher(e, degats * t.degats, Maths.unite(p - centre + HAUT * 4), t)
			end
		end
	end
	return n
end

local function avancerAttaque(t: any)
	local q = t.attaque
	local a = q.a
	local tg = Titans.temps(t)
	-- Bond : le titan se déplace pendant le saut.
	if q.vers then
		local u = Maths.plage(tg, 0.6, 1.36)
		t.pos = q.de:Lerp(q.vers, u)
		t.pos = Vector3.new(t.pos.X, Navigation.sol(t.pos.X, t.pos.Z), t.pos.Z)
		t.saut = math.sin(math.pi * u) * math.min(t.taille * 0.7, (q.vers - q.de).Magnitude * 0.32)
	end
	if tg >= q.impact - 0.07 and tg <= q.impact + q.fenetre + 0.04 then
		local g = Gestes.Liste[q.geste]
		local main = Titans.os(t, g.main or "poignetD", tg)
		local bout = main * Vector3.new(0, -t.s.longueurs.main * 0.6, 0)
		if g.main == "tete" or g.main == "buste" then
			bout = main * Vector3.new(0, t.taille * 0.02, -t.taille * 0.05)
		end
		local avant = q.avant or bout
		q.avant = bout
		local rayon = a.rayon * t.taille
		for _, e in Etat.joueurs do
			if not q.touches[e] and Etat.actif(e) and e.pris == nil then
				local p, r = Etat.corps(e)
				local d = Maths.distanceSegment(p, avant, bout)
				-- Le bras compte aussi, avec une marge plus fine.
				if d > rayon + r then
					d = Maths.distanceSegment(p, bout, main.Position) + rayon * 0.35
				end
				if d < rayon + r then
					q.touches[e] = true
					if a.prise and not e.forme and not t.pris and e.protege < os.clock() then
						t.pris = e
						t.prisFin = os.clock() + Combat.TempsPrise
						t.prisCote = if g.main and string.sub(g.main, -1) == "G" then "G" else "D"
						e.pris = t
						e.clics = 0
						Titans.surPrise(e, t)
					else
						Titans.surToucher(e, a.degats * t.degats, Maths.unite(bout - avant + HAUT * t.taille * 0.05, (p - t.pos).Unit), t)
					end
				end
			end
		end
	end
	if a.sol and not q.sol and tg >= q.impact then
		q.sol = true
		local pied = Titans.os(t, Gestes.Liste[q.geste].main or "chevilleD", tg).Position
		Titans.zone(t, Vector3.new(pied.X, t.pos.Y, pied.Z), a.sol * t.taille, a.degats * 0.6 * t.degats, q.touches)
		Etat.diffuser(Reseau.Titan, "choc", t.id, Vector3.new(pied.X, t.pos.Y, pied.Z), a.sol * t.taille)
	end
	if q.porte and not q.sol and tg >= q.impact then
		q.sol = true
		Titans.surPorte(t)
	end
	if q.quand and not q.fait and tg >= q.impact then
		q.fait = true
		q.quand()
	end
	-- Prise réussie : on passe à la main fermée devant le visage.
	if t.pris and tg >= q.impact + q.fenetre then
		t.attaque = nil
		t.etat = "tenir"
		Titans.jouer(t, if t.prisCote == "G" then "tenir_g" else "tenir")
		return
	end
	if tg >= q.fin then
		t.attaque = nil
		t.saut = 0
		t.geste = nil
		t.prochaine = os.clock() + t.delai * Maths.tirer(h, 0.7, 1.3) * (q.repos or 1)
		if q.apres then
			q.apres()
		end
	end
end

-- Libère le joueur tenu. `broye` : il n'a pas réussi à se libérer.
function Titans.relacher(t: any, broye: boolean)
	local e = t.pris
	if not e then
		return
	end
	t.pris = nil
	e.pris = nil
	Titans.surRelache(e, t, broye)
	if not t.mort and t.etat == "tenir" then
		t.etat = "libre"
		Titans.montrer(t, if broye then (if t.prisCote == "G" then "broyer_g" else "broyer") else "repere", 1.1)
	end
end

-- Position de la main qui tient un joueur.
function Titans.main(t: any): Vector3
	return Titans.os(t, "poignet" .. (t.prisCote or "D")) * Vector3.new(0, -t.s.longueurs.main * 0.75, -t.taille * 0.02)
end

function Titans.interrompre(t: any)
	if t.pris then
		Titans.relacher(t, false)
	end
	if t.boss then
		t.boss.annuler()
	end
	t.attaque = nil
	t.saut = 0
	t.pos = Vector3.new(t.pos.X, Navigation.sol(t.pos.X, t.pos.Z), t.pos.Z)
end

function Titans.agenouiller(t: any, duree: number)
	Titans.interrompre(t)
	t.etat = "genoux"
	t.finEtat = os.clock() + duree
	t.vitesse = 0
	Titans.jouer(t, "genoux")
end

function Titans.aveugler(t: any, duree: number)
	Titans.interrompre(t)
	t.etat = "aveugle"
	t.finEtat = os.clock() + duree
	t.cible = nil
	Titans.jouer(t, "aveugle")
end

function Titans.etourdir(t: any, duree: number, pousse: Vector3?)
	Titans.interrompre(t)
	if pousse and not t.fixe then
		local p = t.pos + pousse
		if not Navigation.bouchee(p.X, p.Z, t.couche) then
			t.pos = Vector3.new(p.X, Navigation.sol(p.X, p.Z), p.Z)
		end
	end
	if t.etat ~= "genoux" then
		t.etat = "etourdi"
		t.finEtat = math.max(os.clock() + duree, if t.etat == "etourdi" then t.finEtat else 0)
		Titans.jouer(t, "reception")
	end
end

function Titans.tuer(t: any, j: Player?)
	if t.mort then
		return
	end
	Titans.interrompre(t)
	t.mort = true
	t.etat = "mort"
	t.vie = 0
	t.finEtat = os.clock() + C.Evaporation
	Titans.jouer(t, "mort", 0, 1)
	Etat.diffuser(Reseau.Titan, "mort", t.id, j and j.UserId or 0)
	Titans.surMort(t, j)
end

function Titans.retirer(t: any)
	Titans.liste[t.id] = nil
	Etat.diffuser(Reseau.Titan, "retire", t.id)
end

function Titans.vider()
	for _, t in table.clone(Titans.liste) do
		if t.pris then
			t.pris.pris = nil
		end
		Titans.retirer(t)
	end
	Titans.porte = nil
end

function Titans.vivants(): number
	local n = 0
	for _, t in Titans.liste do
		if not t.mort then
			n += 1
		end
	end
	return n
end

-- Envoie au nouveau venu tous les titans déjà présents.
function Titans.presenter(j: Player)
	for _, t in Titans.liste do
		Reseau.Titan:FireClient(j, "naitre", Titans.fiche(t))
	end
end

-- 1. Choisir une cible
local function choisir(t: any)
	local maintenant = os.clock()
	if maintenant < t.revoir then
		return
	end
	t.revoir = maintenant + 0.35 + Maths.tirer(h, 0, 0.15)
	local meilleur: any, mieux = nil, math.huge
	for _, e in Etat.joueurs do
		if Etat.actif(e) and e.pris == nil then
			local p = (Etat.corps(e))
			local d = Maths.plat(p - t.pos).Magnitude
			local score = d * (if e.forme then 0.6 else 1) * (if t.cible == e then 0.7 else 1)
			if d < t.vue and score < mieux then
				-- Il ne voit pas à travers les maisons, sauf s'il suit déjà ce joueur.
				if t.cible == e or t.boss or d < t.taille * 1.5 or p.Y > t.pos.Y + t.taille * 0.7 + 12 or Navigation.libre(t.pos, p, 1) then
					meilleur, mieux = e, score
				end
			end
		end
	end
	if Titans.porte and meilleur then
		-- En défense, seul un joueur vraiment à sa portée le détourne de la porte (la hauteur compte).
		local yeux = t.pos + Vector3.new(0, t.taille * 0.8, 0)
		if (Etat.corps(meilleur) - yeux).Magnitude > Titans.porte.interet then
			meilleur = nil
		end
	end
	if meilleur and t.cible ~= meilleur and not t.cible and not t.boss and Maths.tirer(h) < 0.35 and not t.attaque then
		t.cible = meilleur
		Titans.montrer(t, "repere", 1.1, 1.2)
	end
	t.cible = meilleur
end

-- 2. Se tourner et marcher
function Titans.tourner(t: any, dir: Vector3, dt: number, part: number?): number
	local voulu = Maths.lacet(dir)
	t.lacet = Maths.versAngle(t.lacet, voulu, t.rotation * (part or 1), dt)
	return math.abs(Maths.ecartAngle(t.lacet, voulu))
end

function Titans.marcher(t: any, vers: Vector3, allure: number, dt: number)
	local maintenant = os.clock()
	local dir: Vector3?
	if t.detour and maintenant < t.detourFin then
		dir = t.detour
	else
		t.detour = nil
		dir = Navigation.direction(t.pos, vers, t.couche)
	end
	if not dir then
		t.vitesse = Maths.versNombre(t.vitesse, 0, 6, dt)
		return
	end
	-- Les titans ne se marchent pas dessus.
	local pousse = ZERO
	for _, o in Titans.liste do
		if o ~= t and not o.mort then
			local v = Maths.plat(t.pos - o.pos)
			local mini = (t.taille + o.taille) / 2 * C.EspaceEntre
			local d = v.Magnitude
			if d < mini and d > 0.1 then
				pousse += v / d * (1 - d / mini)
			end
		end
	end
	local final = Maths.unite(dir + pousse * 1.3, dir)
	local ecart = Titans.tourner(t, final, dt)
	-- Plus il est mal tourné, plus il avance lentement : il faut du temps pour faire demi-tour.
	local voulue = allure * math.max(0, math.cos(math.min(ecart, 1.5)))
	t.vitesse = Maths.versNombre(t.vitesse, voulue, 3.4, dt)
	local devant = Vector3.new(-math.sin(t.lacet), 0, -math.cos(t.lacet))
	local p = t.pos + devant * t.vitesse * dt + pousse * 9 * dt
	if Navigation.bouchee(p.X, p.Z, t.couche) and not Navigation.bouchee(t.pos.X, t.pos.Z, t.couche) then
		-- On glisse le long de l'obstacle.
		local px, pz = Vector3.new(p.X, 0, t.pos.Z), Vector3.new(t.pos.X, 0, p.Z)
		if not Navigation.bouchee(px.X, px.Z, t.couche) then
			p = px
		elseif not Navigation.bouchee(pz.X, pz.Z, t.couche) then
			p = pz
		else
			p = t.pos
		end
	end
	local fait = Maths.plat(p - t.pos).Magnitude
	if fait < t.vitesse * dt * 0.25 and voulue > 2 then
		t.bloque += dt
		if t.bloque > 1.4 then
			t.bloque = 0
			local a = Maths.tirer(h, -2.2, 2.2)
			t.detour = CFrame.Angles(0, a, 0) * final
			t.detourFin = maintenant + 0.9
		end
	else
		t.bloque = math.max(0, t.bloque - dt)
	end
	t.pos = Vector3.new(p.X, Maths.versNombre(t.pos.Y, Navigation.sol(p.X, p.Z), 8, dt), p.Z)
end

-- 3. Attaques possibles contre un point, d'après la distance, la hauteur et l'angle.
function Titans.attaquesPossibles(t: any, cible: Vector3, noms: { string }): { string }
	local rel = Titans.racine(t):PointToObjectSpace(cible) / t.taille
	local d = math.sqrt(rel.X * rel.X + rel.Z * rel.Z)
	local angle = math.deg(math.abs(math.atan2(rel.X, -rel.Z)))
	local r = {}
	for _, nom in noms do
		local a = C.Attaques[nom]
		if d >= a.min and d <= a.max and rel.Y >= a.bas and rel.Y <= a.haut and (angle <= a.face or d < 0.1) then
			table.insert(r, nom)
		end
	end
	return r
end

function Titans.tirerAttaque(noms: { string }): string
	local total = 0
	for _, n in noms do
		total += C.Attaques[n].poids
	end
	local x = Maths.tirer(h) * total
	for _, n in noms do
		x -= C.Attaques[n].poids
		if x <= 0 then
			return n
		end
	end
	return noms[#noms]
end

local COUP_PORTE = { geste = "marteau", rayon = 0.1, degats = 20 }

local function penser(t: any, dt: number)
	local maintenant = os.clock()
	if t.etat == "mort" then
		if maintenant > t.finEtat then
			Titans.retirer(t)
		end
		return
	elseif t.etat == "naitre" or t.etat == "genoux" or t.etat == "aveugle" or t.etat == "etourdi" then
		t.vitesse = 0
		if t.etat == "aveugle" and not t.attaque and Maths.tirer(h) < dt * 0.7 then
			-- Aveugle, il frappe au hasard devant lui.
			t.lacet += Maths.tirer(h, -0.8, 0.8)
		end
		if maintenant > t.finEtat then
			local avant = t.etat
			t.etat = "libre"
			t.jambes.G, t.jambes.D = 0, 0
			Titans.jouer(t, nil)
			t.prochaine = maintenant + (if avant == "genoux" then 0.8 else 0.4)
		end
		return
	elseif t.etat == "tenir" then
		if maintenant > t.prisFin then
			Titans.relacher(t, true)
		end
		return
	end
	if t.attaque then
		avancerAttaque(t)
		if t.attaque and t.cible and not t.attaque.vers and Titans.temps(t) < t.attaque.impact * 0.6 then
			Titans.tourner(t, Maths.plat((Etat.corps(t.cible)) - t.pos), dt, 0.45)
		end
		return
	end
	choisir(t)
	if t.boss then
		t.boss.penser(t, dt)
		return
	end
	local cible = t.cible
	if cible then
		local p = (Etat.corps(cible))
		local plat = Maths.plat(p - t.pos)
		if maintenant >= t.prochaine then
			local noms = Titans.attaquesPossibles(t, p, t.attaques)
			if #noms > 0 then
				local nom = Titans.tirerAttaque(noms)
				Titans.attaquer(t, C.Attaques[nom], p)
				return
			end
		end
		if plat.Magnitude < t.taille * 0.3 then
			t.vitesse = Maths.versNombre(t.vitesse, 0, 5, dt)
			if plat.Magnitude > 3 then
				Titans.tourner(t, plat, dt)
			end
		else
			Titans.marcher(t, p, t.course, dt)
		end
	elseif Titans.porte then
		local porte = Titans.porte
		local d = Maths.plat(porte.position - t.pos).Magnitude
		if d < porte.rayon + t.taille * 0.3 then
			t.vitesse = Maths.versNombre(t.vitesse, 0, 5, dt)
			if Titans.tourner(t, Maths.plat(porte.position - t.pos), dt) < 0.4 and maintenant >= t.prochaine then
				Titans.attaquer(t, COUP_PORTE, nil).porte = true
			end
		else
			Titans.marcher(t, porte.position, t.course * 0.8, dt)
		end
	else
		if not t.but or Maths.plat(t.but - t.pos).Magnitude < t.taille * 0.6 or t.bloque > 1.2 then
			local a, d = Maths.tirer(h, 0, math.pi * 2), Maths.tirer(h, 80, 200)
			local centre = t.pos
			-- Une fois sur deux, il traîne du côté d'un joueur : il a senti quelque chose.
			if Maths.tirer(h) < 0.55 then
				for _, e in Etat.joueurs do
					if Etat.actif(e) then
						centre = (Etat.corps(e))
						d *= 0.6
						if Maths.tirer(h) < 0.5 then
							break
						end
					end
				end
			end
			t.but = Navigation.pointLibre(Vector3.new(math.clamp(centre.X + math.cos(a) * d, -480, 480), 0, math.clamp(centre.Z + math.sin(a) * d, -480, 480)), t.couche)
		end
		Titans.marcher(t, t.but, t.marche, dt)
		if t.vitesse < 0.2 and not t.detour then
			t.but = nil -- chemin impossible : il change d'idée
		end
	end
end

local reste, envoi = 0, 0
local PAS = 1 / 20
function Titans.avancer(dt: number)
	reste = math.min(reste + dt, 0.25)
	while reste >= PAS do
		reste -= PAS
		for _, t in table.clone(Titans.liste) do
			penser(t, PAS)
		end
	end
	envoi += dt
	if envoi >= 1 / General.EnvoisTitans then
		envoi = 0
		local lignes: { Paquet.Ligne } = {}
		for _, t in Titans.liste do
			if not t.mort then
				table.insert(lignes, { id = t.id, x = t.pos.X, y = t.pos.Y + t.saut, z = t.pos.Z, lacet = t.lacet, vitesse = t.vitesse, regard = if t.cible then t.cible.numero else 0 })
			end
		end
		if #lignes > 0 then
			Etat.diffuser(Reseau.Etat, Paquet.ecrire(workspace:GetServerTimeNow(), lignes))
		end
	end
end

return Titans
