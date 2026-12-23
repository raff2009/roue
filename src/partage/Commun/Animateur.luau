--!strict
-- Donne vie à un squelette de titan : respiration, marche avec les pieds plantés au sol,
-- gestes enchaînés sans saut de pose, tête qui suit une cible, petits ressorts.
-- Calcul pur : le même code tourne dans les tests et dans le jeu.
local Squelette = require(script.Parent.Squelette)
local Gestes = require(script.Parent.Gestes)
local Maths = require(script.Parent.Maths)
local Animateur = {}
Animateur.__index = Animateur

local ZERO = CFrame.new()
local COTES = { "G", "D" }
local HAUT = Vector3.new(0, 1, 0)

type Pied = { pos: Vector3, lacet: number, leve: boolean, t: number, duree: number, de: Vector3, vers: Vector3, deL: number, versL: number, poids: number }
export type Etat = {
	racine: CFrame, -- point au sol entre les pieds
	vitesse: Vector3, -- vitesse horizontale
	sol: ((Vector3) -> number)?, -- hauteur du sol sous un point
	cible: Vector3?, -- ce que la tête regarde
	rythme: number?, -- vitesse des gestes
	posture: { [string]: CFrame }?,
	visee: number?, -- angle qui lève ou baisse le bras qui frappe, pour viser la bonne hauteur
}

-- Os qui porte la visée d'un geste : l'épaule du bras qui frappe, ou le buste pour une morsure.
local function osVise(g: any): string?
	local m = g and g.main
	if not m then
		return nil
	elseif string.sub(m, 1, 7) == "poignet" or string.sub(m, 1, 5) == "coude" then
		return "epaule" .. string.sub(m, -1)
	elseif m == "tete" then
		return "buste"
	end
	return nil
end
local function poidsGeste(g: any, t: number): number
	local v = if g.tenu then math.min(1, t / 0.3) else math.min(1, t / 0.18, math.max(0, (g.duree - t) / 0.3))
	return Maths.doux(v)
end

function Animateur.nouveau(s: any, graine: number?): any
	local self = setmetatable({}, Animateur) :: any
	self.s = s
	self.pose = {} :: { [string]: CFrame }
	self.monde = {} :: { CFrame }
	self.pieds = nil
	self.dernier = "D"
	self.geste = nil :: string?
	self.t = 0
	self.poids = 0
	self.fondu = 1
	self.depart = {} :: { [string]: CFrame }
	self.departBas = 0
	self.bas = 0
	self.basActuel = 0
	self.souffle = (graine or 0) * 1.7
	self.phase = 0
	self.regardL, self.regardT = 0, 0
	self.balance = Maths.ressort(0, 1.6)
	self.roulis = Maths.ressort(0, 1.2)
	self.lacet = nil :: number?
	self.allure = nil :: number? -- vitesse lissée, pour les bras et le buste
	self.arret = 0
	self.pas = 0 -- compteur de pas : augmente quand un pied se pose
	self.dernierPied = Vector3.new(0, 0, 0)
	self.gesteBas = {} :: { [string]: number }
	return self
end

-- Lance un geste depuis la pose actuelle, sans repasser par le repos. `t` permet de rattraper le réseau.
function Animateur.jouer(self: any, nom: string?, t: number?)
	if nom == self.geste and nom and Gestes.Liste[nom].tenu then
		return
	end
	for n, r in self.pose do
		self.depart[n] = r
	end
	self.departBas = self.basActuel
	self.geste = nom
	self.t = t or 0
	self.fondu = 0
end

-- Arrêt visuel à l'impact : le corps se fige un court instant.
function Animateur.figer(self: any, duree: number)
	self.arret = math.max(self.arret, duree)
end

local function maison(s: any, racine: CFrame, cote: string): Vector3
	local signe = if cote == "D" then 1 else -1
	local o = s.os[s.index["hanche" .. cote]].decalage
	return racine * Vector3.new(o.X + signe * 0.022 * s.taille, 0, 0)
end

function Animateur.avancer(self: any, dt: number, e: Etat): { CFrame }
	local s = self.s
	local H = s.taille
	local rythme = e.rythme or 1
	local racine = e.racine
	local posture: { [string]: CFrame } = e.posture or {}
	if self.arret > 0 then
		self.arret -= dt
		dt = dt * 0.04
	end
	self.souffle += dt * 1.5
	self.t += dt * rythme
	local geste = self.geste
	if geste and Gestes.fini(geste, self.t) then
		self:jouer(nil)
		geste = nil
	end
	-- Fondu entre l'ancienne pose et la nouvelle : 0,25 s au rythme 1.
	self.fondu = math.min(1, self.fondu + dt * rythme / 0.27)
	local alpha = Maths.doux(self.fondu)

	local _, lacet = racine:ToOrientation()
	local virage = if self.lacet then Maths.ecartAngle(self.lacet, lacet) / math.max(dt, 1e-4) else 0
	self.lacet = lacet
	local vit = Maths.plat(e.vitesse)
	local v = vit.Magnitude
	-- Le corps change d'allure en douceur : sinon les bras sautent quand il démarre, court ou s'arrête.
	self.allure = Maths.versNombre(self.allure or v, v, 5, dt)
	local ampleur = Maths.borne01(self.allure / (H * 0.55))
	local course = Maths.doux(Maths.plage(self.allure, H * 0.5, H * 1.1))

	local g = geste and Gestes.Liste[geste]
	local libre = g and g.libre or false
	local jambe = g and g.jambe or nil

	-- 1. Pieds plantés : un pied au sol ne bouge plus, l'autre va vers sa prochaine place.
	local solDe: (Vector3) -> number = e.sol or function(_: Vector3): number
		return racine.Position.Y
	end
	local pieds = self.pieds
	if not pieds then
		pieds = {}
		for _, c in COTES do
			local p = maison(s, racine, c)
			p = Vector3.new(p.X, solDe(p), p.Z)
			pieds[c] = { pos = p, lacet = lacet, leve = false, t = 0, duree = 1, de = p, vers = p, deL = lacet, versL = lacet, poids = 1 }
		end
		self.pieds = pieds
	end
	local dureePas = math.clamp(0.62 - 0.3 * Maths.borne01(v / (H * 0.9)), 0.26, 0.7) * math.clamp(math.sqrt(H / 54), 0.7, 1.7)
	local leves = 0
	for _, c in COTES do
		if pieds[c].leve then
			leves += 1
		end
	end
	for _, c in COTES do
		local p = pieds[c]
		local but = maison(s, racine, c)
		if libre then
			p.leve = false
			local q = Vector3.new(but.X, solDe(but), but.Z)
			p.pos, p.lacet = q, lacet
		elseif p.leve then
			p.t = math.min(1, p.t + dt / p.duree)
			-- La destination suit le corps tant que le pied est en l'air.
			local reste = p.duree * (1 - p.t)
			local vers = but + vit * (reste + dureePas * 0.5)
			vers = Vector3.new(vers.X, solDe(vers), vers.Z)
			local k = Maths.lissage(14, dt)
			p.vers = p.vers:Lerp(vers, if p.t < 0.8 then k else 0)
			p.versL = p.versL + Maths.ecartAngle(p.versL, lacet) * k
			local u = Maths.doux(p.t)
			local plat = p.de:Lerp(p.vers, u)
			p.pos = plat + HAUT * (math.sin(math.pi * p.t) * H * (0.035 + 0.06 * ampleur + 0.05 * course))
			p.lacet = p.deL + Maths.ecartAngle(p.deL, p.versL) * u
			if p.t >= 1 then
				p.leve = false
				p.pos = p.vers
				self.pas += 1
				self.dernierPied = p.pos
			end
		elseif jambe ~= c then
			local plat = Maths.plat(but - p.pos)
			-- Un seul pied se lève à la fois (deux en course).
			local ecart = plat.Magnitude
			local tourne = math.abs(Maths.ecartAngle(p.lacet, lacet))
			local seuil = H * (0.03 + 0.045 * ampleur)
			local autre = pieds[if c == "D" then "G" else "D"]
			local peut = leves == 0 or (course > 0.5 and autre.leve and autre.t > 0.62)
			if peut and (v > 1 or ecart > seuil or tourne > 0.45) and (ecart > seuil or tourne > 0.45) and (self.dernier ~= c or v < 1 or ecart > seuil * 2.6) then
				p.leve, p.t, p.duree = true, 0, dureePas
				p.de, p.deL, p.versL = p.pos, p.lacet, lacet
				local vers = but + vit * (dureePas * 1.5)
				p.vers = Vector3.new(vers.X, solDe(vers), vers.Z)
				self.dernier = c
				leves += 1
			end
		end
	end
	-- Phase de marche lue sur les pieds : -1 = pied gauche devant, +1 = pied droit devant.
	local avant = racine.LookVector
	local ouverture = (pieds.D.pos - pieds.G.pos):Dot(avant) / (H * 0.3)
	self.phase = Maths.versNombre(self.phase, math.clamp(ouverture, -1.3, 1.3) * ampleur, 12, dt)
	local appui = (if pieds.D.leve then -1 else 0) + (if pieds.G.leve then 1 else 0)
	local balance = Maths.avancerRessort(self.balance, appui * ampleur, dt)
	local roulis = Maths.avancerRessort(self.roulis, math.clamp(virage * v / (H * 6), -0.25, 0.25), dt)

	-- 2. Pose de base : posture, respiration, balancement de marche.
	local r = math.sin(self.souffle)
	local ph = self.phase
	local tangage = -0.1 * ampleur - 0.14 * course
	local base: { [string]: CFrame } = {
		bassin = CFrame.Angles(tangage * 0.4, ph * 0.16, balance * 0.035 + roulis),
		colonne = CFrame.Angles(tangage * 0.4 + r * 0.008, -ph * 0.12, -balance * 0.03),
		buste = CFrame.Angles(tangage * 0.5 + r * 0.016, -ph * 0.2, -balance * 0.02),
		cou = CFrame.Angles(-tangage * 0.6 - r * 0.01, ph * 0.08, 0),
		tete = CFrame.Angles(-tangage * 0.5, ph * 0.08, 0),
		epauleG = CFrame.Angles(ph * 0.5 + r * 0.01, 0, -0.1 - 0.05 * course - r * 0.012),
		epauleD = CFrame.Angles(-ph * 0.5 + r * 0.01, 0, 0.1 + 0.05 * course + r * 0.012),
		coudeG = CFrame.Angles(0.24 + 0.2 * math.max(0, ph) + 0.95 * course, 0, 0),
		coudeD = CFrame.Angles(0.24 + 0.2 * math.max(0, -ph) + 0.95 * course, 0, 0),
		doigtsG = CFrame.Angles(0, 0, 0.32 + r * 0.03), doigtsD = CFrame.Angles(0, 0, -0.32 - r * 0.03),
		phalangeG = CFrame.Angles(0, 0, 0.36), phalangeD = CFrame.Angles(0, 0, -0.36),
	}
	-- 3. Le geste s'ajoute par-dessus la posture, puis on fond depuis la pose de départ.
	local pose = self.pose
	local garde = if geste then poidsGeste(g, self.t) else 0
	local vise = if geste and e.visee then osVise(g) else nil
	for i, o in s.os do
		local nom = o.nom
		local b = base[nom] or ZERO
		local p = posture[nom]
		if p then
			b = p * b
		end
		if geste then
			local rot = Gestes.rotation(geste, nom, self.t)
			local pris = (g :: any).cles[1].os[nom] ~= nil or (g :: any).cles[math.max(1, #(g :: any).cles - 1)].os[nom] ~= nil
			if pris then
				b = b:Lerp(p or ZERO, garde * 0.75) * rot
			end
			if nom == vise then
				b = CFrame.Angles((e.visee :: number) * garde, 0, 0) * b
			end
		end
		if alpha < 1 then
			b = (self.depart[nom] or b):Lerp(b, alpha)
		end
		pose[nom] = b
	end
	local bas = if geste then Gestes.bas(geste, self.t) else 0
	-- bas = -1 : à genoux ; bas = -2 : allongé.
	local L = s.longueurs
	local hauteurs = { [-1] = L.bassin - (L.cuisse * 0.95 + s.rayons[s.index.genouD]), [-2] = L.bassin - H * 0.085 }
	local enfonce
	if bas < -1 then
		local a, b2 = hauteurs[-1], hauteurs[-2]
		enfonce = a + (b2 - a) * (-1 - bas)
	elseif bas < -0.05 then
		enfonce = hauteurs[-1] * -bas
	else
		enfonce = bas * H
	end
	-- Le bassin descend un peu quand les pieds s'écartent, et rebondit à chaque pas.
	local ecartPieds = Maths.plat(pieds.D.pos - pieds.G.pos).Magnitude
	enfonce += if libre then 0 else math.min(H * 0.07, ecartPieds * ecartPieds / (H * 3.4)) + H * 0.006 + course * H * 0.02
	if alpha < 1 then
		enfonce = self.departBas + (enfonce - self.departBas) * alpha
	end
	self.basActuel = enfonce

	-- 4. Regard : la tête et le buste suivent la cible.
	local rl, rt = 0, 0
	if e.cible and geste ~= "mort" and geste ~= "aveugle" then
		local rel = racine:PointToObjectSpace(e.cible)
		local h = rel - Vector3.new(0, H * 0.9, 0)
		local d = math.sqrt(h.X * h.X + h.Z * h.Z)
		if h.Z < H * 0.1 or d > H * 0.2 then
			rl = math.clamp(math.atan2(-h.X, -h.Z), -1.25, 1.25)
			rt = math.clamp(math.atan2(h.Y, math.max(d, H * 0.15)), -0.75, 0.6)
			if math.abs(math.atan2(-h.X, -h.Z)) > 2.2 then
				rl, rt = 0, 0
			end
		end
	end
	local kr = Maths.lissage(4.5, dt)
	self.regardL += (rl - self.regardL) * kr
	self.regardT += (rt - self.regardT) * kr
	local part = if geste then 1 - garde * 0.75 else 1
	pose.buste = pose.buste * CFrame.Angles(self.regardT * 0.12 * part, self.regardL * 0.2 * part, 0)
	pose.cou = pose.cou * CFrame.Angles(self.regardT * 0.4 * part, self.regardL * 0.4 * part, 0)
	pose.tete = pose.tete * CFrame.Angles(self.regardT * 0.4 * part, self.regardL * 0.35 * part, 0)

	-- 5. Le corps, puis les jambes par le calcul exact de la hanche au pied.
	local monde = self.monde
	local decale = racine.RightVector * (balance * H * 0.018)
	local base0 = CFrame.new(decale - HAUT * enfonce) * racine
	Squelette.resoudre(s, base0, pose, monde)
	if not libre then
		local bassin = monde[s.index.bassin]
		for _, c in COTES do
			local ih, ig, ic, io = s.index["hanche" .. c], s.index["genou" .. c], s.index["cheville" .. c], s.index["orteil" .. c]
			local hanche = bassin * s.os[ih].decalage
			local p = pieds[c]
			local souleve = if p.leve then math.sin(math.pi * p.t) else 0
			local pente = if p.leve then math.sin(math.pi * 2 * math.min(1, p.t)) * -0.35 * ampleur else 0
			local cheville = p.pos + HAUT * (L.pied + souleve * H * 0.004)
			local oriente = CFrame.Angles(0, p.lacet, 0) * CFrame.Angles(pente, 0, 0)
			local signe = if c == "D" then 1 else -1
			local pole = CFrame.Angles(0, p.lacet - signe * 0.12, 0).LookVector
			local mh, mg = Squelette.plier(hanche, cheville, L.cuisse, L.tibia, pole, true, 0.03)
			-- Jambe prise par un geste : on passe de la marche au geste en douceur.
			local cible = if jambe == c and geste then 0 else 1
			p.poids = Maths.versNombre(p.poids, cible, 16 * rythme, dt)
			local fk = 1 - p.poids
			if fk > 0.002 then
				local lh = bassin * pose["hanche" .. c]
				local wh = mh:Lerp(lh.Rotation, fk)
				local wg = mg:Lerp((lh * pose["genou" .. c]).Rotation, fk)
				mh, mg = wh, wg
				oriente = oriente:Lerp((mg * pose["cheville" .. c]).Rotation, fk)
				if jambe == c then
					local q = maison(s, racine, c)
					p.pos, p.lacet, p.leve = Vector3.new(q.X, solDe(q), q.Z), lacet, false
				end
			end
			monde[ih] = CFrame.new(hanche) * mh
			local genou = hanche + mh * s.os[ig].decalage
			monde[ig] = CFrame.new(genou) * mg
			monde[ic] = CFrame.new(genou + mg * s.os[ic].decalage) * oriente
			monde[io] = monde[ic] * CFrame.new(s.os[io].decalage) * CFrame.Angles(if p.leve then 0.25 * souleve * ampleur else 0, 0, 0)
		end
	else
		for _, c in COTES do
			pieds[c].poids = 0.4
		end
	end
	return monde
end

-- Pose simplifiée pour le serveur : posture + geste, sans la marche. Sert à vérifier les coups.
function Animateur.poseServeur(s: any, posture: { [string]: CFrame }?, geste: string?, t: number, sortie: { [string]: CFrame }, visee: number?): number
	local vise = if geste and visee then osVise(Gestes.Liste[geste]) else nil
	for _, o in s.os do
		local nom = o.nom
		local b = (posture and posture[nom]) or ZERO
		if geste then
			b = b * Gestes.rotation(geste, nom, t)
			if nom == vise then
				b = CFrame.Angles((visee :: number) * poidsGeste(Gestes.Liste[geste], t), 0, 0) * b
			end
		end
		sortie[nom] = b
	end
	local bas = if geste then Gestes.bas(geste, t) else 0
	local L = s.longueurs
	if bas < -0.05 then
		local a = L.bassin - (L.cuisse * 0.95 + s.rayons[s.index.genouD])
		return if bas < -1 then a + (L.bassin - s.taille * 0.085 - a) * (-1 - bas) else a * -bas
	end
	return bas * s.taille
end

-- Transform à donner à chaque os du modèle 3D, à partir du corps calculé.
-- `reposOs` : rotation de l'os au repos dans le modèle. Le modèle garde ainsi sa propre pose d'origine.
function Animateur.transformer(s: any, racineModele: CFrame, monde: { CFrame }, reposOs: { CFrame }, sortie: { CFrame }): { CFrame }
	local inv = racineModele.Rotation:Inverse()
	local delta = table.create(#s.os) :: { CFrame }
	for i, o in s.os do
		local d = inv * monde[i].Rotation * s.aligne[i]
		delta[i] = d
		local rel = if o.parent == 0 then d else delta[o.parent]:Inverse() * d
		local q = reposOs[i]
		sortie[i] = q:Inverse() * rel * q
	end
	return sortie
end

return Animateur
