--!strict
-- Donne vie à un squelette de titan : marche talon puis pointe, vraie course, galop, pieds plantés au sol,
-- gestes enchaînés sans saut de pose, regard, visage, doigts, cheveux.
-- Calcul pur : le même code tourne dans les tests et dans le jeu.
local Squelette = require(script.Parent.Squelette)
local Gestes = require(script.Parent.Gestes)
local Maths = require(script.Parent.Maths)
local Allures = require(script.Parent.Allures)
local Cris = require(script.Parent.Parent.Config.Cris)
local R = require(script.Parent.Parent.Config.TitanAnimConfig)
local Animateur = {}
Animateur.__index = Animateur

local ZERO = CFrame.new()
local COTES = { "G", "D" }
local BRAS = { "epaule", "coude", "poignet", "doigts", "phalange", "pouce" }
local V = Vector3.new
local RAD = math.pi / 180

-- Un pied (ou une main, à quatre pattes). `pos` et `rot` : l'empreinte au sol ; `cheville` : l'articulation.
type Appui = {
	pos: Vector3, rot: CFrame, cheville: Vector3, pente: number, leve: boolean, t: number, duree: number,
	tourne: CFrame?, deRel: Vector3, deRot: CFrame, dePente: number, poids: number, pas: boolean, cycle: boolean?, debut: number?, pend: number?, orteil: number?, but: Vector3?, fente: Vector3?,
}
export type Etat = {
	racine: CFrame, -- point au sol entre les pieds
	vitesse: Vector3, -- vitesse horizontale
	sol: ((Vector3) -> number)?, -- hauteur du sol sous un point (absent : le sol est le plan de la racine)
	cible: Vector3?, -- ce que la tête regarde
	rythme: number?, -- vitesse des gestes
	visee: number?, -- angle qui lève ou baisse le bras qui frappe, pour viser la bonne hauteur
	hauteur: number?, -- titan jouable : où il frappe, de -1 (le sol) à 1 (au-dessus de sa tête), 0 = droit devant. Donné par Animateur.viser
	detail: number?, -- 0 = tout, 1 = sans visage ni doigts, 2 = très loin
	colere: number?, -- 0 = calme, 1 = furieux (sourcils, mâchoire serrée)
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

-- Frapper le sol, devant soi ou en l'air : tout le corps y va. Vers le bas, il plie les genoux et se penche ;
-- vers le haut, il se grandit et se cambre. Angles en degrés, pour une visée tout en bas (-1) ou tout en haut (1).
local VISE_BAS = { bassin = -28, colonne = -22, buste = -16, cou = 34, tete = 18 } :: { [string]: number }
local VISE_HAUT = { bassin = 3, colonne = 7, buste = 9, cou = 4, tete = 8 } :: { [string]: number }
local BRAS_SOL, BRAS_HAUT, JAMBE_BAS, JAMBE_HAUT = -62, 62, -34, 30
-- L'os qui porte le coup, et l'axe autour duquel il monte ou descend (lu dans la pose du geste à l'impact).
type AxeVise = { os: string?, axe: Vector3, jambe: boolean, os2: string?, axe2: Vector3, coude: string?, coude2: string?, plie: number, bras: number }
local axes: { [string]: AxeVise } = {}
local function axeVise(geste: string): AxeVise
	local x = axes[geste]
	if not x then
		local g = Gestes.Liste[geste]
		local m, c = g.main or "poignetD", string.sub(g.main or "D", -1)
		local jambe = g.jambe ~= nil
		local os = if jambe then "hanche" .. c elseif m == "tete" or m == "buste" then nil else "epaule" .. c
		local quand = (g.impacts[1] or g.duree) + 0.05
		local function axeDe(nom: string): (Vector3, Vector3)
			local d = Gestes.rotation(geste, nom, quand) * V(0, -1, 0)
			local plat = V(-d.Z, 0, d.X)
			return if plat.Magnitude > 0.25 then plat.Unit else V(1, 0, 0), d
		end
		local axe, axe2, os2 = V(1, 0, 0), V(1, 0, 0), nil :: string?
		if os then
			local d: Vector3
			axe, d = axeDe(os)
			-- Un coup à deux mains : les deux bras visent ensemble.
			if not jambe then
				local autre = "epaule" .. (if c == "D" then "G" else "D")
				local a2, d2 = axeDe(autre)
				if (V(-d.X, d.Y, d.Z) - d2).Magnitude < 0.25 then
					os2, axe2 = autre, a2
				end
			end
		end
		-- Un geste qui se penche déjà tout seul se plie moins ; le bras finit toujours vers l'avant et vers le bas.
		local r = Gestes.rotation(geste, "bassin", quand) * Gestes.rotation(geste, "colonne", quand) * Gestes.rotation(geste, "buste", quand)
		local plie = math.clamp(1 - math.max(0, -math.deg(math.asin(math.clamp(r.LookVector.Y, -1, 1)))) / 70, 0.25, 1)
		local bras = 0
		if os and not jambe then
			local d = r * Gestes.rotation(geste, os, quand) * V(0, -1, 0)
			bras = math.clamp(BRAS_SOL - math.deg(math.asin(math.clamp(d.Y, -1, 1))) - plie * (VISE_BAS.bassin + VISE_BAS.colonne + VISE_BAS.buste), -14, 60)
		end
		x = { os = os, axe = axe, jambe = jambe, os2 = os2, axe2 = axe2, plie = plie, bras = bras, coude = if os and not jambe then "coude" .. c else nil, coude2 = if os2 then "coude" .. string.sub(os2, -1) else nil }
		axes[geste] = x
	end
	return x
end
-- L'armé reste assez haut, puis tout le corps descend ou monte avec le coup.
local function forceVise(g: any, t: number): number
	local i = g.impacts[1] or g.duree
	return poidsGeste(g, t) * (0.35 + 0.65 * Maths.doux(math.clamp((t - i + 0.24) / 0.2, 0, 1)))
end
local function viserOs(geste: string, nom: string, h: number, b: CFrame): CFrame
	local x = axeVise(geste)
	if nom == x.os or nom == x.os2 then
		local a = if x.jambe then (if h < 0 then -JAMBE_BAS else JAMBE_HAUT) else (if h < 0 then -x.bras else BRAS_HAUT)
		return CFrame.fromAxisAngle(if nom == x.os then x.axe else x.axe2, a * h * RAD) * b
	elseif h < 0 and (nom == x.coude or nom == x.coude2) then
		return b:Lerp(CFrame.Angles(12 * RAD, 0, 0), -h * 0.85) -- le bras se tend pour atteindre le sol
	elseif not x.jambe then
		local a = if h < 0 then VISE_BAS[nom] and VISE_BAS[nom] * x.plie else VISE_HAUT[nom]
		return if a then CFrame.Angles(a * math.abs(h) * RAD, 0, 0) * b else b
	end
	return b
end
-- Descente du bassin qui va avec, en part de la taille.
local function viserBas(geste: string, h: number): number
	return if axeVise(geste).jambe then 0 elseif h < 0 then -h * 0.2 else -h * 0.008
end

-- Posture d'un style : rotations fixes et bassin abaissé. À quatre pattes, le buste se couche et les bras touchent le sol.
function Animateur.posture(s: any, nom: string): { os: { [string]: CFrame }, bas: number }
	local deja = s.postures and s.postures[nom]
	if deja then
		return deja
	end
	local st = Allures.Styles[nom] or Allures.Styles.normal
	local os: { [string]: CFrame } = {}
	for n, a in (st.posture or {}) :: { [string]: Vector3 } do
		os[n] = CFrame.Angles(a.X * RAD, a.Y * RAD, a.Z * RAD)
	end
	local H, bas = s.taille, st.bas * s.taille
	if st.quatre then
		local L = s.longueurs
		local bras = L.brasD + L.avantD
		local dos = (s.repos[s.index.epauleD].Position - s.repos[1].Position).Y
		local hanche = math.min(L.bassin * 0.68, (L.cuisse + L.tibia) * 0.72 + L.pied)
		local angle = math.acos(math.clamp((bras * 0.9 + H * 0.012 - hanche) / dos, -0.2, 0.75))
		bas = L.bassin - hanche
		os.bassin = CFrame.Angles(-angle * 0.86, 0, 0)
		os.colonne = CFrame.Angles(-angle * 0.05, 0, 0)
		os.buste = CFrame.Angles(-angle * 0.09, 0, 0)
		os.cou = CFrame.Angles(angle * 0.4, 0, 0)
		os.tete = CFrame.Angles(angle * 0.42, 0, 0)
	end
	-- Dos voûté : la colonne se courbe, le cou remonte la tête pour regarder devant lui.
	if s.dos > 0 and not st.quatre then
		local d = s.dos * RAD
		for n, k in { bassin = -0.12, colonne = -0.38, buste = -0.62, cou = 0.52, tete = 0.42, epauleG = 0.5, epauleD = 0.5 } :: { [string]: number } do
			os[n] = CFrame.Angles(d * k, 0, 0) * (os[n] or ZERO)
		end
	end
	local p = { os = os, bas = bas }
	s.postures = s.postures or {}
	s.postures[nom] = p
	return p
end

-- Un dos voûté se déplie quand le corps s'allonge (bas de -1 à -2) : sinon la tête passerait sous le sol.
local function deplie(s: any, bas: number): number
	return if s.dos > 0 then math.clamp(-1 - bas, 0, 1) else 0
end

function Animateur.nouveau(s: any, graine: number?, nomStyle: string?): any
	local self = setmetatable({}, Animateur) :: any
	self.s = s
	self.graine = graine or 0
	self.pose = {} :: { [string]: CFrame }
	self.monde = {} :: { CFrame }
	self.pieds = nil
	self.mains = nil
	self.dernier = "D"
	self.geste = nil :: string?
	self.t = 0
	self.fondu = 1
	self.depart = {} :: { [string]: CFrame }
	self.sansRegard = {} :: { [string]: CFrame } -- buste, cou et tête avant d'y ajouter le regard
	self.departBas = 0
	self.basActuel = 0
	self.souffle = (graine or 0) * 1.7
	self.cycle = ((graine or 0) * 0.37) % 1 -- où il en est dans son pas (0 = talon droit au sol)
	self.regardL, self.regardT, self.regardZ, self.flaneZ = 0, 0, 0, 0
	self.ventre, self.bassinY = Maths.ressort(0, 2.6), nil :: number?
	self.roulis = Maths.ressort(0, 1.2)
	self.elan = Maths.ressort(0, 1.1)
	self.descente = Maths.ressort(0, 3.8)
	self.lacet = nil :: number?
	self.allure = nil :: number? -- vitesse lissée
	self.marche = false
	self.arret = 0
	self.pas = 0 -- compteur de pas : augmente quand un pied se pose
	self.dernierPied = V()
	-- Visage et petits détails
	self.bouche, self.ferme, self.sourcils = 0, 0, 0
	self.voix = nil :: { t: number, duree: number }? -- cri en cours : la bouche suit le son
	self.cri = 0 -- force du cri à cet instant (0 à 1)
	self.clin, self.prochainClin = 0, 1 + ((graine or 0) * 1.13) % 5
	self.vu = 0 -- depuis combien de temps il a vu quelqu'un : les yeux partent, la tête suit
	self.surprise = 0 -- yeux grands ouverts
	-- Le poids du corps : au repos il passe d'une jambe à l'autre ; à chaque pas il s'écrase un peu.
	self.jambePorte, self.changeJambe = if (graine or 0) % 2 < 1 then 1 else -1, 1 + ((graine or 0) * 0.77) % 3
	self.appuiRepos = Maths.ressort(0, 0.34)
	self.choc, self.chocTete = Maths.ressort(0, 2.1), Maths.ressort(0, 2.6)
	self.effort = 0 -- essoufflement (0 à 1)
	-- De petites différences, propres à ce titan.
	local function ecart(k: number): number
		return math.sin((graine or 0) * k + k * 3.1)
	end
	local W = R.Variation
	self.varie = { bras = 1 + W.bras * ecart(1.7), foulee = 1 + W.foulee * ecart(2.3), roulis = 1 + W.roulis * ecart(3.1), penche = W.penche * ecart(4.3) * RAD, souffle = 1 + W.souffle * ecart(5.9) }
	self.oeilL, self.oeilT, self.flaneL, self.flaneT, self.prochainRegard = 0, 0, 0, 0, 0
	self.meche, self.mecheZ = Maths.ressort(0, 1.7), Maths.ressort(0, 1.5)
	self.plis = {} :: { number }
	self.teteAvant = nil :: Vector3?
	self:styler(nomStyle or "normal")
	return self
end

-- `doux` : passe d'une allure à l'autre en fondu.
function Animateur.styler(self: any, nom: string, doux: boolean?)
	if doux then
		for n, r in self.pose do
			self.depart[n] = self.sansRegard[n] or r
		end
		self.departBas = self.basActuel
		self.fondu = 0
	end
	self.nomStyle = nom
	self.style = Allures.Styles[nom] or Allures.Styles.normal
	self.posture = Animateur.posture(self.s, nom)
	self.muet = not Cris.Ennemis[nom] and not Cris.de(nom).crie -- ce titan n'ouvre jamais la bouche en grand
end

-- Le son du cri vient de partir : la bouche s'ouvre maintenant et se referme quand il finit. `t` : temps déjà passé.
function Animateur.crier(self: any, duree: number, t: number?)
	self.voix = { t = t or 0, duree = duree }
end
function Animateur.taire(self: any)
	self.voix = nil
end

-- Lance un geste depuis la pose actuelle, sans repasser par le repos. `t` permet de rattraper le réseau.
function Animateur.jouer(self: any, nom: string?, t: number?)
	if nom == self.geste and nom and Gestes.Liste[nom].tenu then
		return
	end
	for n, r in self.pose do
		self.depart[n] = self.sansRegard[n] or r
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

-- Place naturelle d'un pied ou d'une main au sol, vue depuis la racine.
local function maisonPied(s: any, cote: string, large: number, quatre: boolean?): Vector3
	local signe = if cote == "D" then 1 else -1
	local o = s.os[s.index["hanche" .. cote]].decalage
	return V(o.X + signe * (0.02 + large) * s.taille, 0, if quatre then -0.03 * s.taille else 0)
end

-- Place de la cheville quand le pied est posé avec une certaine pente : il roule sur le talon, puis sur la pointe.
local function rouler(s: any, pos: Vector3, rot: CFrame, pente: number): Vector3
	local L = s.longueurs
	local orteil = s.os[s.index.orteilD].decalage
	local avant, talon, bas = math.max(-orteil.Z, L.pied * 0.4), L.pied * 0.55, math.max(0, L.pied + orteil.Y)
	if pente < 0 then
		return pos + rot * V(0, bas, -avant) + rot * CFrame.Angles(pente, 0, 0) * V(0, L.pied - bas, avant)
	elseif pente > 0 then
		return pos + rot * V(0, 0, talon) + rot * CFrame.Angles(pente, 0, 0) * V(0, L.pied, -talon)
	end
	return pos + rot * V(0, L.pied, 0)
end

-- Pente du pied posé : talon d'abord, à plat, puis il déroule jusqu'aux orteils.
local function penteAppui(q: number, courir: number, force: number): number
	local marche = if q < 0.14 then 17 * (1 - q / 0.14) elseif q > 0.52 then -50 * Maths.doux((q - 0.52) / 0.48) else 0
	local course = if q < 0.1 then 5 * (1 - q / 0.1) elseif q > 0.35 then -56 * Maths.doux((q - 0.35) / 0.65) else 0
	return (marche + (course - marche) * courir) * RAD * force
end

-- La cheville et les orteils pendant que le pied est en l'air, comme chez un humain (radians ; 0 = pied à angle droit avec le tibia).
-- Au départ la pointe reste tendue vers l'arrière, elle remonte au passage du genou, puis se relève pour poser le talon.
local CHEVILLE = {
	marche = { -0.42, -0.5, -0.34, -0.12, 0.04, 0.13, 0.2, 0.22 },
	course = { -0.66, -0.84, -0.86, -0.72, -0.44, -0.14, 0.12, 0.16 },
}
local ORTEILS = {
	marche = { 0.5, 0.12, -0.12, -0.16, -0.06, 0.1, 0.24, 0.3 },
	course = { 0.6, 0.05, -0.32, -0.4, -0.28, -0.04, 0.2, 0.26 },
}
local function courbe(l: { [string]: { number } }, u: number, courir: number): number
	local function lire(t: { number }): number
		local x = math.clamp(u, 0, 1) * (#t - 1)
		local i = math.min(math.floor(x), #t - 2)
		return t[i + 1] + (t[i + 2] - t[i + 1]) * Maths.doux(x - i)
	end
	local a = lire(l.marche)
	return a + (lire(l.course) - a) * courir
end

function Animateur.avancer(self: any, dt: number, e: Etat): { CFrame }
	local s, st = self.s, self.style
	local H, L = s.taille, s.longueurs
	local rythme = e.rythme or 1
	local detail = e.detail or 0
	local racine = e.racine
	local U = if e.sol then V(0, 1, 0) else racine.UpVector
	self.cri = 0
	local voix = self.voix
	if voix then
		voix.t += dt
		if voix.t >= voix.duree then
			self.voix = nil
		else
			self.cri = Maths.doux(Maths.plage(voix.t, 0, Cris.Ouvre)) * (1 - Maths.doux(Maths.plage(voix.t, voix.duree - Cris.Ferme, voix.duree)))
		end
	end
	if self.arret > 0 then
		self.arret -= dt
		dt = dt * 0.04
	end
	-- Il s'essouffle en courant, puis met du temps à récupérer.
	local vif = Maths.borne01((self.allure or 0) / H)
	self.effort = if vif > self.effort then Maths.versNombre(self.effort, vif, 0.8, dt) else math.max(vif, self.effort - dt / R.Souffle.recupere)
	self.souffle += dt * (R.Souffle.vitesse + R.Souffle.effort * self.effort) * self.varie.souffle
	self.t += dt * rythme
	local geste = self.geste
	if geste and Gestes.fini(geste, self.t) then
		self:jouer(nil)
		geste = nil
	end
	-- Fondu entre l'ancienne pose et la nouvelle.
	self.fondu = math.min(1, self.fondu + dt * rythme / 0.27)
	local alpha = Maths.doux(self.fondu)

	local _, lacet = racine:ToOrientation()
	local virage = if self.lacet then Maths.ecartAngle(self.lacet, lacet) / math.max(dt, 1e-4) else 0
	self.lacet = lacet
	local vit = e.vitesse - U * e.vitesse:Dot(U)
	local v = vit.Magnitude
	-- Le corps change d'allure en douceur : sinon les bras sautent quand il démarre, court ou s'arrête.
	local avantAllure = self.allure or v
	self.allure = Maths.versNombre(avantAllure, v, 5 / st.lourd, dt)
	local relatif = self.allure / H
	local ampleur = Maths.borne01(relatif / 0.5)
	local courir = Maths.doux(Maths.plage(relatif, st.course[1], st.course[2]))
	local acc = Maths.avancerRessort(self.elan, math.clamp((self.allure - avantAllure) / math.max(dt, 1e-4) / (H * 1.2), -1, 1), dt)

	local g = geste and Gestes.Liste[geste]
	local libre = g and g.libre or false
	local jambe = g and g.jambe or nil
	local quatre = st.quatre == true
	-- Dans un coup de bras, le corps pèse d'abord sur la jambe arrière, puis passe au-dessus de la jambe avant.
	local garde = if geste then poidsGeste(g, self.t) else 0
	local force = if geste and e.hauteur and not quatre then (e.hauteur :: number) * forceVise(g, self.t) else 0
	local pivote, transfert = 0, 0
	local fente, devant = 0, "G" -- un pas en avant avec le coup : le pied opposé au bras qui frappe passe devant
	if g and g.impacts[1] and not g.tenu and not libre and not jambe and not quatre and axeVise(geste :: string).os then
		local u = Maths.doux(math.clamp((self.t - g.impacts[1] + 0.2) / 0.24, 0, 1))
		local r = Gestes.rotation(geste :: string, "bassin", self.t).LookVector
		pivote = math.atan2(-r.X, -r.Z) * garde * (0.4 + 0.6 * u)
		transfert = garde * (-0.4 + 1.4 * u) + math.min(0, force) * 0.7
		fente = garde * (1 - ampleur) * (1 + math.max(0, -force) * 1.5)
		devant = if string.sub(axeVise(geste :: string).os :: string, -1) == "D" then "G" else "D"
	end

	-- 1. Les appuis. En marche, chaque pied suit le cycle : posé il ne bouge plus d'un pouce, levé il va vers sa prochaine place.
	local solDe: (Vector3) -> Vector3
	if e.sol then
		local f = e.sol
		solDe = function(p: Vector3): Vector3
			return V(p.X, f(p), p.Z)
		end
	else
		solDe = function(p: Vector3): Vector3
			return p - U * (p - racine.Position):Dot(U)
		end
	end
	local rotSol = racine.Rotation
	-- Les pointes des pieds s'ouvrent un peu vers l'extérieur : deux pieds bien parallèles font un robot.
	local ouvert = if quatre then 0 else st.ouvert * RAD
	local rotPied = { G = rotSol * CFrame.Angles(0, ouvert, 0), D = rotSol * CFrame.Angles(0, -ouvert, 0) }
	local pieds: { [string]: Appui } = self.pieds or {}
	if not self.pieds then
		for _, c in COTES do
			local p = solDe(racine * maisonPied(s, c, st.large, quatre))
			pieds[c] = { pos = p, rot = rotPied[c], cheville = p + U * L.pied, pente = 0, leve = false, t = 0, duree = 1, deRel = V(), deRot = rotSol, dePente = 0, poids = 1, pas = false }
		end
		self.pieds = pieds
	end
	local appuiPart = 0.62 + ((if quatre then 0.34 else 0.28) - 0.62) * courir -- part du cycle passée au sol
	local jambeLongue = L.cuisse + L.tibia
	local foulee = jambeLongue * st.foulee * self.varie.foulee * (1.15 + 0.75 * Maths.borne01(relatif / 0.9) + (if quatre then 1.4 else 1.7) * courir * Maths.borne01(relatif / 2.2))
	local enMarche = v > H * 0.05 and not libre and not jambe
	if enMarche and not self.marche then
		-- Départ : le pied le plus en arrière se lève d'abord.
		local dir = vit.Unit
		local derriere = if (pieds.D.pos - pieds.G.pos):Dot(dir) < 0 then "D" else "G"
		if math.abs((pieds.D.pos - pieds.G.pos):Dot(dir)) < H * 0.02 then
			derriere = if self.dernier == "D" then "G" else "D"
		end
		if not (pieds.D.leve or pieds.G.leve) then
			self.cycle = (if derriere == "D" then appuiPart else appuiPart + 0.5) % 1
		end
		for _, c in COTES do
			pieds[c].pas = false
		end
	end
	self.marche = enMarche
	if enMarche then
		self.cycle = (self.cycle + (v + math.abs(virage) * H * 0.1) * dt / foulee) % 1
	end
	local dir = if v > 1e-3 then vit / v else racine.LookVector
	local contact = foulee * appuiPart -- distance parcourue par le corps pendant qu'un pied est posé
	local inverse = racine:Inverse()

	-- Fait vivre un appui dans le cycle de marche. `phase` : 0 = il touche le sol.
	local function cycler(p: Appui, phase: number, maison: Vector3, c: string, main: boolean)
		-- Une fois levé, le pied finit son pas, même si le titan ralentit entre-temps.
		if if p.leve and p.cycle then phase < (p.debut or 0) else phase < appuiPart then
			if p.leve or not p.pas then
				-- Il se pose : l'empreinte est fixée jusqu'au prochain pas.
				if p.leve then
					p.pos = solDe(p.but or racine * maison)
					p.rot = if main then rotSol else rotPied[c]
					self.pas += 1
					self.dernierPied = p.pos
					self.dernier = c
				end
				p.leve, p.pas = false, true
			end
			p.pente = if main then 0 else penteAppui(phase / appuiPart, courir, ampleur)
			-- Trop loin du corps (il a tourné ou reculé d'un coup) : le pied glisse vers sa place plutôt que de s'étirer.
			local ecart = (racine * maison) - p.pos
			ecart -= U * ecart:Dot(U)
			if ecart.Magnitude > contact * 0.75 + H * 0.14 then
				p.pos = solDe(p.pos:Lerp(racine * maison, Maths.lissage(5, dt)))
				p.rot = p.rot:Lerp(if main then rotSol else rotPied[c], Maths.lissage(5, dt))
			end
			p.cheville = if main then p.pos else rouler(s, p.pos, p.rot, p.pente)
		else
			if not (p.leve and p.cycle) then
				p.debut = phase
				p.leve, p.pas, p.cycle = true, true, true
				p.deRel, p.deRot, p.dePente = inverse * p.cheville, racine.Rotation:Inverse() * p.rot, p.pente
			end
			local u = (phase - (p.debut :: number)) / math.max(0.05, 1 - (p.debut :: number))
			p.t = u
			local but = racine * maison + dir * (contact * 0.52)
			p.but = but
			local arrive = if main then 0 else penteAppui(0, courir, ampleur)
			local pose = solDe(but)
			local vers = inverse * (if main then pose else rouler(s, pose, rotPied[c], arrive))
			local a, h = Allures.pied(u, if quatre then courir * 0.6 else courir)
			local rel = p.deRel:Lerp(vers, a)
			local sousSol = Maths.doux(u)
			local haut = p.deRel.Y + (vers.Y - p.deRel.Y) * sousSol + h * jambeLongue * st.leve * (0.35 + 0.65 * ampleur)
			p.cheville = racine * V(rel.X, haut, rel.Z)
			p.rot = rotSol * p.deRot:Lerp(if main then ZERO else rotSol:Inverse() * rotPied[c], sousSol)
			p.pente = if u < 0.5 then p.dePente * (1 - Maths.doux(u / 0.5)) else arrive * Maths.doux((u - 0.5) / 0.5)
			p.pos = p.cheville - U * L.pied
		end
	end
	-- À l'arrêt : un pied ne bouge que s'il est mal placé (demi-tour, fin de course), un seul à la fois.
	local function ajuster(p: Appui, autre: Appui, maison: Vector3, c: string, main: boolean)
		local but = racine * maison
		p.pas = false
		if p.leve then
			if p.cycle then
				-- Arrêt en plein pas : le pied en l'air part d'où il est et se pose sous le corps.
				p.cycle, p.t = false, 0
				p.duree = 0.42 * math.clamp(math.sqrt(H / 40), 0.6, 1.5)
				p.deRel, p.deRot, p.dePente = inverse * p.cheville, racine.Rotation:Inverse() * p.rot, p.pente
			end
			p.t = math.min(1, p.t + dt / p.duree)
			local u = Maths.doux(p.t)
			local vers = inverse * (solDe(but) + (if main then V() else U * L.pied))
			local rel = p.deRel:Lerp(vers, u)
			p.cheville = racine * (rel + V(0, math.sin(math.pi * p.t) * H * 0.04 * st.leve * math.clamp(1 - (p.deRel.Y - L.pied) / (H * 0.1), 0, 1), 0))
			p.rot = rotSol * p.deRot:Lerp(if main then ZERO else rotSol:Inverse() * rotPied[c], u)
			p.pente = p.dePente * (1 - u)
			p.pos = p.cheville - U * L.pied
			p.but = but
			if p.t >= 1 then
				p.leve, p.but, p.pente = false, nil, 0
				p.pos = solDe(but)
				p.rot = if main then rotSol else rotPied[c]
				self.pas += 1
				self.dernierPied = p.pos
				self.dernier = c
			end
		else
			local plat = but - p.pos
			plat -= U * plat:Dot(U)
			local tourne = math.acos(math.clamp(p.rot.LookVector:Dot(racine.LookVector), -1, 1))
			if not autre.leve and (plat.Magnitude > H * 0.03 or tourne > 0.42) then
				p.leve, p.t, p.but, p.cycle = true, 0, but, false
				p.duree = math.clamp(0.5 * math.sqrt(H / 40), 0.28, 0.95) * math.clamp(1 - math.abs(virage) * 0.12, 0.55, 1)
				p.deRel, p.deRot, p.dePente = inverse * p.cheville, racine.Rotation:Inverse() * p.rot, p.pente
			else
				-- Le bassin tourne pour frapper : le talon arrière se lève et pousse, le pied pivote sur sa pointe.
				local leveTalon = if main or not geste or force < -0.4 then 0 else -math.clamp((if c == "D" then pivote else -pivote) / (26 * RAD), 0, 1) * R.Epaules.talon * RAD
				p.pente = Maths.versNombre(p.pente, leveTalon, if leveTalon ~= 0 then 14 else 8, dt)
				p.cheville = if main then p.pos else rouler(s, p.pos, p.rot, p.pente)
			end
		end
	end
	for _, c in COTES do
		local p = pieds[c]
		local maison = maisonPied(s, c, st.large, quatre)
		if libre or jambe == c then
			local q = solDe(racine * maison)
			p.leve, p.pas, p.but, p.pos, p.rot, p.pente, p.cheville = false, false, nil, q, rotPied[c], 0, q + U * L.pied
		elseif enMarche then
			cycler(p, (self.cycle + (if c == "D" then 0 else if quatre then 0.5 - 0.36 * courir else 0.5)) % 1, maison, c, false)
		else
			ajuster(p, pieds[if c == "D" then "G" else "D"], maison, c, false)
		end
		p.fente = nil
		if fente > 0.004 and not p.leve and jambe ~= c then
			local k = garde * (1 - garde) * 4 -- le pied se soulève pendant qu'il avance ou revient
			p.fente = racine.LookVector * (fente * H * (if devant == c then R.Epaules.fente else -R.Epaules.fente * 0.75)) + U * (H * 0.022 * k)
			p.cheville += p.fente :: Vector3
		end
	end

	-- 2. Pose de base : posture, respiration, cycle de marche ou de course.
	-- Un pied vient de se poser : le corps s'écrase, la secousse remonte dans le torse puis dans la tête.
	if self.pas ~= self.pasVu then
		if self.pasVu and (enMarche or self.allure > H * 0.12) then
			local coup = (0.55 + 0.45 * ampleur) * (1 + 0.5 * courir)
			self.choc.vitesse += coup * self.choc.frequence * 2 * math.pi
			self.chocTete.vitesse += coup * self.chocTete.frequence * 2 * math.pi * 0.8
		end
		self.pasVu = self.pas
	end
	local choc = math.clamp(Maths.avancerSouple(self.choc, 0, dt, 0.5), -1.2, 1.2)
	local chocTete = math.clamp(Maths.avancerSouple(self.chocTete, 0, dt, 0.42), -1.2, 1.2)
	-- Au repos, il change de jambe d'appui de temps en temps.
	self.changeJambe -= dt
	if self.changeJambe <= 0 then
		local g2 = R.Poids.garde
		self.changeJambe = g2[1] + math.random() * (g2[2] - g2[1])
		self.jambePorte = -self.jambePorte
	end
	local porte = Maths.avancerRessort(self.appuiRepos, if quatre or enMarche or geste then 0 else self.jambePorte * (0.7 + 0.3 * math.sin(self.graine)), dt)
	local souffleFort = 1 + R.Souffle.essouffle * self.effort
	local r = math.sin(self.souffle) * souffleFort
	local bascule = porte * R.Poids.bascule * RAD
	local secoue = choc * R.Poids.secousseTorse * RAD
	local roulis = Maths.avancerRessort(self.roulis, math.clamp(virage * v / (H * 6), -0.3, 0.3), dt)
	local phase = self.cycle
	local styleBras = st.bras * self.varie.bras * (if st.bizarre then 1 + R.Variation.rythmeDeviant * st.bizarre * math.sin(self.souffle * 0.61 + self.graine) else 1)
	local dandine = (st.dandine or 0) * ampleur * math.sin(2 * math.pi * phase + 0.9)
	local lent, vite = if quatre then Allures.Trot else Allures.Marche, if quatre then Allures.Galop else Allures.Course
	local fou = st.bizarre or 0
	local penche = -(st.penche * ampleur + st.pencheCourse * courir) * RAD - acc * 0.22 + (if quatre then 0 else self.varie.penche)
	local tangue = if st.tangue then math.sin(self.souffle * 0.7) * st.tangue * 0.09 else 0
	-- Mouvement du cycle pour un os, réglé par le style.
	local function cycleDe(nom: string, retard: number, fx: number, fy: number, fz: number): CFrame
		if ampleur < 0.01 then
			return ZERO
		end
		local a = Allures.angles(lent, nom, phase - retard, 1)
		if courir > 0.01 then
			a = a:Lerp(Allures.angles(vite, nom, phase - retard, 1), courir)
		end
		return CFrame.Angles(a.X * fx * ampleur, a.Y * fy * ampleur, a.Z * fz * ampleur)
	end
	local bizarre = if fou > 0 then math.sin(self.souffle * 2.3 + self.graine) * fou else 0
	local base: { [string]: CFrame } = {
		bassin = CFrame.Angles(penche * 0.35, -bascule * 0.6, roulis + tangue - bascule) * cycleDe("bassin", 0, 1, st.hanches * R.Hanches, st.hanches * R.Hanches),
		colonne = CFrame.Angles(penche * 0.35 + r * R.Souffle.torse * 0.35 * RAD - secoue * 0.5, bascule * 0.3, -tangue * 0.6 + bascule * 0.9) * cycleDe("colonne", 0, 1, st.buste, st.hanches),
		buste = CFrame.Angles(penche * 0.3 + r * R.Souffle.torse * 0.65 * RAD - secoue * 0.5, bizarre * 0.12 * ampleur + bascule * 0.3, -tangue * 0.5 + bascule * 0.6) * cycleDe("buste", 0, 1, st.buste, st.roulis),
		cou = CFrame.Angles(-penche * 0.55 - r * R.Souffle.torse * 0.5 * RAD - chocTete * R.Poids.secousseTete * 0.4 * RAD, 0, -bascule * 0.5 + bizarre * 0.16 + dandine * 0.6) * cycleDe("cou", 0, 1, st.buste, 1),
		tete = CFrame.Angles(-penche * 0.4 - chocTete * R.Poids.secousseTete * 0.6 * RAD, 0, bizarre * 0.24 + dandine) * cycleDe("tete", 0.02, 1, st.buste, 1),
	}
	for _, c in COTES do
		local signe = if c == "D" then 1 else -1
		if quatre then
			base["epaule" .. c] = CFrame.Angles(1.35, 0, signe * 0.1)
			base["coude" .. c] = CFrame.Angles(0.2, 0, 0)
		else
			base["epaule" .. c] = CFrame.Angles(r * 0.012 + bizarre * 0.25 * ampleur * signe - secoue * 0.5, 0, signe * (0.085 + 0.04 * courir + r * 0.012 + math.abs(roulis) * 0.6 + fou * 0.5 * courir)) * cycleDe("epaule" .. c, 0, styleBras, 1, 1)
			base["coude" .. c] = CFrame.Angles(st.coude * RAD * (1 - 0.6 * courir) + r * 0.01, 0, 0) * cycleDe("coude" .. c, 0, st.bras + (0.6 - 0.6 * st.bras) * courir, 1, 1)
			base["poignet" .. c] = CFrame.Angles(0.06, 0, 0) * cycleDe("poignet" .. c, 0.03, st.bras, 0.5, 0.5)
		end
		local pli = st.doigts * RAD * (1 + 0.5 * courir) + r * 0.02
		base["doigts" .. c] = CFrame.Angles(0, 0, -signe * pli)
		base["phalange" .. c] = CFrame.Angles(0, 0, -signe * pli * 1.15)
	end
	-- 3. Le geste s'ajoute par-dessus la posture, puis on fond depuis la pose de départ.
	local pose = self.pose
	local posture = self.posture.os
	local vise = if geste and e.visee then osVise(g) else nil
	local premier, dernier = nil :: any, nil :: any
	local coudeMin = R.Bras.coudeMin * RAD
	local leve = 0
	if g then
		-- Certains gestes redressent celui qui marche à quatre pattes (mordre la nuque, grimper, se réveiller).
		if quatre and (g :: any).debout then
			leve = garde
		elseif not quatre then
			leve = deplie(s, Gestes.bas(geste :: string, self.t))
		end
		premier, dernier = (g :: any).cles[1].os, (g :: any).cles[math.max(1, #(g :: any).cles - 1)].os
	end
	for _, o in s.os do
		local nom = o.nom
		local b = base[nom] or ZERO
		local p = posture[nom]
		if p then
			if leve > 0 then
				p = p:Lerp(ZERO, leve)
			end
			b = p * b
		end
		if geste then
			local rot = Gestes.rotation(geste, nom, self.t)
			if premier[nom] ~= nil or dernier[nom] ~= nil then
				b = b:Lerp(p or ZERO, garde * 0.8) * rot
			end
			if force ~= 0 then
				b = viserOs(geste, nom, force, b)
			elseif nom == vise then
				b = CFrame.Angles((e.visee :: number) * garde, 0, 0) * b
			end
		end
		if alpha < 1 then
			b = (self.depart[nom] or b):Lerp(b, alpha)
		end
		if nom == "coudeG" or nom == "coudeD" then
			-- Un coude n'est jamais tendu à fond.
			local pli = math.asin(math.clamp(b.LookVector.Y, -1, 1))
			if pli < coudeMin and b.LookVector.Z < 0 then
				b = b * CFrame.Angles(coudeMin - pli, 0, 0)
			end
		end
		pose[nom] = b
	end
	local bas = if geste then Gestes.bas(geste, self.t) else 0
	if force ~= 0 and bas > -0.05 then
		bas = math.max(0, bas + viserBas(geste :: string, force))
	end
	-- bas = -1 : à genoux ; bas = -2 : allongé.
	local hauteurs = { [-1] = L.bassin - (L.cuisse * 0.95 + s.rayons[s.index.genouD]), [-2] = L.bassin - H * 0.085 }
	local enfonce
	if bas < -1 then
		local a, b2 = hauteurs[-1], hauteurs[-2]
		enfonce = a + (b2 - a) * (-1 - bas)
	elseif bas < -0.05 then
		enfonce = hauteurs[-1] * -bas
	else
		enfonce = bas * H + self.posture.bas * (1 - leve)
	end
	-- En course, le corps rebondit : bas quand le pied porte, haut entre deux foulées.
	enfonce += math.max(-0.35, choc) * H * (R.Poids.ecrase * ampleur + R.Poids.ecraseCourse * courir) * (if quatre then 0.5 else 1)
	enfonce += courir * ampleur * H * (0.012 + 0.016 * math.cos(4 * math.pi * (phase - appuiPart * 0.5))) * (if quatre then 1.6 else 1)
	if alpha < 1 then
		enfonce = self.departBas + (enfonce - self.departBas) * alpha
	end
	self.basActuel = enfonce

	-- 4. Regard : les yeux partent d'abord, puis la tête, puis le buste.
	local rl, rt = 0, 0
	local voit = e.cible ~= nil and geste ~= "mort" and geste ~= "aveugle"
	if voit then
		local h = racine:PointToObjectSpace(e.cible :: Vector3) - V(0, H * (if quatre then 0.45 else 0.9), if quatre then -H * 0.4 else 0)
		local d = math.sqrt(h.X * h.X + h.Z * h.Z)
		if h.Z < H * 0.1 or d > H * 0.2 then
			local cote = math.atan2(-h.X, -h.Z)
			if math.abs(cote) <= 2.2 then
				-- Le buste, le cou et la tête prennent 95 % de cet angle : la limite tient pour la tête elle-même.
				rl = math.clamp(cote, -R.Tete.cote * RAD / 0.95, R.Tete.cote * RAD / 0.95)
				rt = math.clamp(math.atan2(h.Y, math.max(d, H * 0.15)), -R.Tete.bas * RAD, R.Tete.haut * RAD)
			end
		end
	elseif geste == nil then
		-- Sans cible, il regarde au hasard autour de lui.
		self.prochainRegard -= dt
		if self.prochainRegard <= 0 then
			self.prochainRegard = R.Tete.regardMin + math.random() * (R.Tete.regardMax - R.Tete.regardMin)
			self.flaneL, self.flaneT = (math.random() - 0.5) * 1.1, (math.random() - 0.5) * 0.3
			self.flaneZ = if st.dandine and math.random() < R.Tete.penche then (math.random() - 0.5) * 2 * R.Tete.pencheMax * RAD else 0
		end
		rl, rt = self.flaneL * (1 - 0.7 * courir), self.flaneT
	end
	-- Il vient de voir quelqu'un : les yeux y vont tout de suite et s'écarquillent, la tête ne suit qu'après.
	if voit then
		if self.vu <= 0 then
			self.surprise = 1
		end
		self.vu += dt
		if self.vu < R.Tete.retard then
			rl, rt = self.regardL, self.regardT
		end
	else
		self.vu = 0
	end
	self.surprise = math.max(0, self.surprise - dt / R.Yeux.ecarquille)
	local kr = Maths.lissage((if voit then R.Tete.vitesse else R.Tete.flane) / math.sqrt(st.lourd), dt)
	self.regardL += (rl - self.regardL) * kr
	self.regardT += (rt - self.regardT) * kr
	self.regardZ += ((if voit or geste then 0 else self.flaneZ) - self.regardZ) * kr
	local part = if geste then 1 - garde * 0.75 else 1
	self.sansRegard.buste, self.sansRegard.cou, self.sansRegard.tete = pose.buste, pose.cou, pose.tete
	pose.buste = pose.buste * CFrame.Angles(self.regardT * 0.12 * part, self.regardL * 0.2 * part, 0)
	pose.cou = pose.cou * CFrame.Angles(self.regardT * 0.4 * part, self.regardL * 0.4 * part, 0)
	pose.tete = pose.tete * CFrame.Angles(self.regardT * 0.4 * part, self.regardL * 0.35 * part, self.regardZ)
	if self.cri > 0.01 then
		-- La tête tremble pendant le cri.
		local w, k = (voix :: any).t * 2 * math.pi, self.cri * Cris.TrembleTete * RAD
		pose.tete = pose.tete * CFrame.Angles(math.sin(w * 11) * k, math.sin(w * 7.3 + 1) * k * 0.6, math.sin(w * 9.1 + 2) * k * 0.5)
	end

	-- 5. Le bassin : il se penche vers le pied qui porte et descend juste ce qu'il faut pour que les jambes touchent le sol.
	local monde = self.monde
	local balance = math.sin(2 * math.pi * phase + 0.35) * ampleur * (1 - 0.7 * courir) * st.roulis
	local lateral = racine.RightVector * (balance * H * 0.012 + porte * R.Poids.balance * H) + racine.LookVector * (transfert * R.Epaules.poids * H)
	local manque = 0
	if not libre and not quatre then
		for _, c in COTES do
			local p = pieds[c]
			-- Le pied en l'air compte aussi juste avant de se poser : le bassin descend à temps.
			local compte = if not p.leve then 1 elseif p.cycle then Maths.doux((p.t - 0.55) / 0.45) else 0
			if compte > 0 and p.poids > 0.5 then
				local o = pose.bassin * s.os[s.index["hanche" .. c]].decalage
				local ecart = racine * V(o.X, 0, o.Z) + lateral - p.cheville
				ecart -= U * ecart:Dot(U)
				local d = math.min(ecart.Magnitude, jambeLongue * 0.9)
				local haut = math.sqrt((jambeLongue * 0.992) ^ 2 - d * d) + (p.cheville - racine.Position):Dot(U)
				manque = math.max(manque, (L.bassin + o.Y - haut) * compte)
			end
		end
	end
	local descend = Maths.avancerRessort(self.descente, math.clamp(manque - enfonce, 0, H * 0.14), dt)
	local base0 = CFrame.new(lateral - U * (enfonce + math.max(0, descend))) * racine
	Squelette.resoudre(s, base0, pose, monde)
	-- L'épaule elle-même se déplace : tout le bras part avec elle.
	if s.claviculeG and not quatre then
		local ib = s.index.buste
		for _, c in COTES do
			local l: Vector3 = s["clavicule" .. c]
			local d = monde[ib].Rotation * (Animateur.clavicule(self, c) * l - l)
			for _, n in BRAS do
				monde[s.index[n .. c]] += d
			end
		end
	end

	-- 6. Les jambes, par le calcul exact de la hanche au pied.
	if not libre then
		local bassin = monde[1]
		for _, c in COTES do
			local ih, ig, ic, io = s.index["hanche" .. c], s.index["genou" .. c], s.index["cheville" .. c], s.index["orteil" .. c]
			local hanche = bassin * s.os[ih].decalage
			local p = pieds[c]
			local signe = if c == "D" then 1 else -1
			-- Jambe trop courte pour rester à plat : le talon se lève davantage, le pied ne décolle pas.
			local portee = jambeLongue * 0.972
			local pos = p.pos + (p.fente or V())
			local derriere = (hanche - pos):Dot(dir)
			if not p.leve and p.poids > 0.5 and p.pente <= 0 and derriere > 0 and (hanche - p.cheville).Magnitude > portee then
				local a, b = p.pente, math.min(p.pente, -1.1 * math.min(1, derriere / (H * 0.15)))
				for _ = 1, 6 do
					local m = (a + b) / 2
					if (hanche - rouler(s, pos, p.rot, m)).Magnitude > portee then
						a = m
					else
						b = m
					end
				end
				p.pente = b
				p.cheville = rouler(s, pos, p.rot, b)
			end
			local oriente = p.rot * CFrame.Angles(p.pente, 0, 0)
			-- Le genou plie toujours vers l'avant de la jambe, même quand le talon remonte derrière.
			local pole = (p.rot * CFrame.Angles(0, -signe * (0.14 + st.large * 4), 0)).RightVector:Cross(p.cheville - hanche)
			local mh, mg = Squelette.plier(hanche, p.cheville, L.cuisse, L.tibia, pole, true, 0.03)
			-- En l'air, c'est la cheville qui mène le pied : pointe tendue derrière, puis relevée devant. Il roule aussi un peu vers l'intérieur.
			local vole = if p.leve and p.cycle and not quatre then Maths.doux(math.min(1, p.t / 0.16)) * Maths.doux(math.min(1, (1 - p.t) / 0.16)) * ampleur else 0
			p.pend = Maths.versNombre(p.pend or 0, vole, if p.leve and not p.cycle then 10 else 40, dt)
			if (p.pend :: number) > 0.01 then
				local creux = math.sin(math.pi * math.min(1, p.t))
				local pied = CFrame.Angles(courbe(CHEVILLE, p.t, courir), -signe * (ouvert * 0.5 - 0.1 * courir * creux), signe * (0.07 + 0.12 * courir) * creux)
				oriente = oriente:Lerp(mg * pied, p.pend :: number)
			end
			-- La cheville ne saute jamais : elle tourne au plus à une certaine vitesse, même quand il s'arrête net.
			if p.tourne and not quatre then
				local avant = rotSol * (p.tourne :: CFrame)
				local d = Maths.angle(avant, oriente)
				local pas = 10 * dt * math.max(1, rythme)
				if d > pas then
					oriente = avant:Lerp(oriente, pas / d)
				end
			end
			p.tourne = rotSol:Inverse() * oriente
			-- Jambe prise par un geste : on passe de la marche au geste en douceur.
			p.poids = Maths.versNombre(p.poids, if jambe == c and geste then 0 else 1, 16 * rythme, dt)
			local fk = 1 - p.poids
			if fk > 0.002 then
				local lh = bassin * pose["hanche" .. c]
				mh = mh:Lerp(lh.Rotation, fk)
				local wg = (lh * pose["genou" .. c]).Rotation
				mg = mg:Lerp(wg, fk)
				oriente = oriente:Lerp((mg * pose["cheville" .. c]).Rotation, fk)
			end
			monde[ih] = CFrame.new(hanche) * mh
			local genou = hanche + mh * s.os[ig].decalage
			monde[ig] = CFrame.new(genou) * mg
			monde[ic] = CFrame.new(genou + mg * s.os[ic].decalage) * oriente
			-- Les orteils restent à plat quand le talon se lève, puis se replient en l'air.
			local avant = p.orteil or 0
			local but = if p.leve and p.cycle and not quatre
				then courbe(ORTEILS, p.t, courir) * ampleur
				elseif p.leve then 0
				elseif p.pente > 0 then p.pente * 0.9 -- le talon touche : les orteils sont encore relevés
				else -p.pente
			local voulu = Maths.versNombre(avant, but, if p.leve then (if p.cycle then 30 else 9) else 60, dt)
			p.orteil = avant + math.clamp(voulu - avant, -9 * dt, 9 * dt) -- jamais d'à-coup, même à l'arrêt brusque
			local deplie = p.orteil :: number
			monde[io] = monde[ic] * CFrame.new(s.os[io].decalage) * CFrame.Angles(deplie * p.poids, 0, 0)
		end
	else
		for _, c in COTES do
			pieds[c].poids = 0.4
		end
	end
	-- 7. À quatre pattes, les mains marchent aussi.
	if quatre then
		self:brasAuSol(dt, e, enMarche, cycler, ajuster, solDe, libre, garde)
	end
	if geste then
		self:horsDuSol(racine)
	end
	if detail < 1 then
		self:vivre(dt, e, geste, voit)
	end
	return monde
end

-- Pendant un geste, une main ou un pied qui passerait sous le sol se pose dessus : le bras ou la jambe se replie.
local CHAINES = {
	{ haut = "epaule", milieu = "coude", bout = "poignet", suite = { "doigts", "phalange", "pouce" }, garde = 0.012 },
	{ haut = "hanche", milieu = "genou", bout = "cheville", suite = { "orteil" }, garde = 0.02 },
}
function Animateur.horsDuSol(self: any, racine: CFrame)
	local s, monde = self.s, self.monde
	local U, H, L = racine.UpVector, s.taille, s.longueurs
	local o = racine.Position:Dot(U)
	for _, ch in CHAINES do
		for _, c in COTES do
			local ih, im, ib = s.index[ch.haut .. c], s.index[ch.milieu .. c], s.index[ch.bout .. c]
			local bout = monde[ib].Position
			local bas = bout:Dot(U) - o - H * ch.garde
			for _, n in ch.suite do
				local cf = monde[s.index[n .. c]]
				bas = math.min(bas, cf.Position:Dot(U) - o - H * 0.008)
			end
			local sous = monde[im].Position:Dot(U) - o - H * 0.012 -- le coude ou le genou aussi
			if bas >= 0 and sous >= 0 then
				continue
			end
			local haut = monde[ih].Position
			local vise = bout - U * math.min(bas, sous * 0.5, 0)
			local bras = ch.haut == "epaule"
			local l1 = if bras then (if c == "D" then L.brasD else L.brasG) else L.cuisse
			local l2 = if bras then (if c == "D" then L.avantD else L.avantG) else L.tibia
			-- Le coude ou le genou garde son côté, un peu relevé.
			local axe = vise - haut
			local m = monde[im].Position - haut
			local pole = m - axe * (m:Dot(axe) / math.max(axe:Dot(axe), 1e-6))
			pole = (if pole.Magnitude > H * 0.004 then pole.Unit else racine.LookVector) + U * (0.35 + math.clamp(-sous / H * 40, 0, 2.5))
			local r1, r2 = Squelette.plier(haut, vise, l1, l2, pole, not bras, 0.03)
			monde[ih] = CFrame.new(haut) * r1.Rotation
			local milieu = monde[ih] * s.os[im].decalage
			monde[im] = CFrame.new(milieu) * r2.Rotation
			local pose = monde[im] * s.os[ib].decalage
			local d = pose - bout
			monde[ib] = CFrame.new(pose) * monde[ib].Rotation
			for _, n in ch.suite do
				local i = s.index[n .. c]
				monde[i] += d
			end
		end
	end
end

-- Les bras servent de pattes avant, sauf pendant un geste qui les utilise.
function Animateur.brasAuSol(self: any, dt: number, e: Etat, enMarche: boolean, cycler: any, ajuster: any, solDe: any, libre: boolean, garde: number)
	local s, monde = self.s, self.monde
	local H, L = s.taille, s.longueurs
	local racine = e.racine
	local mains = self.mains
	local repos: { [string]: Vector3 } = self.maisonMains or {}
	if not self.maisonMains then
		for _, c in COTES do
			local signe = if c == "D" then 1 else -1
			-- Sous l'épaule, dans la posture à quatre pattes sans mouvement.
			local cf = Squelette.os(s, CFrame.new(0, -self.posture.bas, 0), self.posture.os, "epaule" .. c).Position
			repos[c] = V(cf.X + signe * H * 0.012, 0, cf.Z - H * 0.02)
		end
		self.maisonMains = repos
	end
	if not mains then
		mains = {}
		for _, c in COTES do
			local p = solDe(racine * repos[c])
			mains[c] = { pos = p, rot = racine.Rotation, cheville = p, pente = 0, leve = false, t = 0, duree = 1, deRel = V(), deRot = ZERO, dePente = 0, poids = 1, pas = false }
		end
		self.mains = mains
	end
	local courir = Maths.doux(Maths.plage((self.allure or 0) / H, self.style.course[1], self.style.course[2]))
	local g = self.geste and Gestes.Liste[self.geste]
	for _, c in COTES do
		local p = mains[c]
		local signe = if c == "D" then 1 else -1
		-- Pas croisé en marchant (avant droit avec arrière gauche), les deux mains presque ensemble au galop.
		local decale = if c == "D" then 0.25 + 0.27 * courir else 0.75 - 0.11 * courir
		if libre then
			p.leve, p.pas, p.but = false, false, nil
			p.pos = solDe(racine * repos[c])
			p.cheville = p.pos
		elseif enMarche then
			cycler(p, (self.cycle + decale) % 1, repos[c], c, true)
		else
			ajuster(p, mains[if c == "D" then "G" else "D"], repos[c], c, true)
		end
		local prise = libre or (g and g.cles[1].os["epaule" .. c] ~= nil)
		p.poids = Maths.versNombre(p.poids, if prise then 0 else 1, 12, dt)
		if p.poids > 0.01 then
			local ie, ico, ip, id, iph, ipo = s.index["epaule" .. c], s.index["coude" .. c], s.index["poignet" .. c], s.index["doigts" .. c], s.index["phalange" .. c], s.index["pouce" .. c]
			local epaule = monde[ie].Position
			local U = racine.UpVector
			local poignet = p.cheville + U * H * 0.022
			local pole = racine * V(signe * 0.5, 0.1, 1) - racine.Position -- coudes vers l'arrière
			local l1, l2 = if c == "D" then L.brasD else L.brasG, if c == "D" then L.avantD else L.avantG
			local mh, mb = Squelette.plier(epaule, poignet, l1, l2, pole, false, 0.03)
			-- Paume contre le sol, doigts vers l'avant.
			local a = racine.Rotation
			local mainPlate = CFrame.fromMatrix(V(), a.UpVector * signe, a.LookVector * -1, a.RightVector * signe)
			if p.leve then
				mainPlate = mainPlate:Lerp(mb.Rotation, 0.6 * math.sin(math.pi * p.t))
			end
			local w = p.poids
			monde[ie] = CFrame.new(epaule) * monde[ie].Rotation:Lerp(mh, w)
			local coude = monde[ie] * s.os[ico].decalage
			monde[ico] = CFrame.new(coude) * monde[ico].Rotation:Lerp(mb, w)
			monde[ip] = CFrame.new(monde[ico] * s.os[ip].decalage) * monde[ip].Rotation:Lerp(mainPlate, w)
			monde[id] = monde[ip] * CFrame.new(s.os[id].decalage) * self.pose["doigts" .. c]
			monde[iph] = monde[id] * CFrame.new(s.os[iph].decalage) * self.pose["phalange" .. c]
			monde[ipo] = monde[ip] * CFrame.new(s.os[ipo].decalage)
		end
	end
end

-- Visage, cheveux et doigts : de petits mouvements qui ne s'arrêtent jamais.
function Animateur.vivre(self: any, dt: number, e: Etat, geste: string?, voit: boolean)
	local s, monde = self.s, self.monde
	local H = s.taille
	local colere = e.colere or 0
	-- Bouche, sourcils et yeux : lus dans le geste, ou au repos selon l'humeur.
	local bouche = R.Bouche.repos + R.Bouche.souffle * math.sin(self.souffle) * (1 + self.effort) + R.Bouche.course * Maths.borne01((self.allure or 0) / H - 0.55)
	local ferme, sourcils = 0, colere * 0.7 - 0.5 * self.surprise
	if geste then
		local b, f, q = Gestes.visage(geste, self.t)
		bouche, ferme, sourcils = math.max(bouche * 0.5, b), f, math.max(sourcils, q)
	end
	if self.muet then
		bouche = math.min(bouche, R.Bouche.muette)
	end
	local k = Maths.lissage(14, dt)
	if self.cri > 0 or self.voix then
		self.bouche = math.max(0.02, self.cri) -- pile sur le son, sans retard
	else
		self.bouche += (bouche - self.bouche) * k
	end
	self.sourcils += (sourcils - self.sourcils) * k
	self.prochainClin -= dt
	if self.prochainClin <= 0 then
		self.prochainClin = R.Yeux.clinMin + math.random() * (R.Yeux.clinMax - R.Yeux.clinMin)
		self.clin = R.Yeux.clinDuree
	end
	self.clin = math.max(0, self.clin - dt)
	local clin = if self.clin > 0 then math.sin(math.pi * math.min(1, self.clin / R.Yeux.clinDuree)) else 0
	self.ferme += (ferme - self.ferme) * k
	self.paupiere = math.max(clin, self.ferme, colere * 0.18)
	if self.paupiere < 0.05 then
		self.paupiere -= R.Yeux.ouvre * Maths.doux(self.surprise) -- grands ouverts
	end
	-- Yeux : ils visent exactement la cible, dans la limite de leur orbite.
	local tete = monde[s.index.tete]
	local ol, ot = self.flaneL * 0.5, self.flaneT * 0.6
	if voit then
		local h = tete:PointToObjectSpace(e.cible :: Vector3) - s.oeil
		ol, ot = math.atan2(-h.X, math.max(-h.Z, H * 0.05)), math.atan2(h.Y, math.max(-h.Z, H * 0.05))
	end
	local ko = Maths.lissage(R.Yeux.vitesse, dt)
	self.oeilL += (math.clamp(ol, -R.Yeux.cote * RAD, R.Yeux.cote * RAD) - self.oeilL) * ko
	self.oeilT += (math.clamp(ot, -R.Yeux.haut * RAD, R.Yeux.haut * RAD) - self.oeilT) * ko
	self.dtFins = dt
	-- Ventre : il continue de descendre quand le bassin remonte.
	local by = monde[1].Position.Y
	local vb = if self.bassinY and dt > 1e-4 then (by - self.bassinY) / dt else 0
	self.bassinY = by
	Maths.avancerSouple(self.ventre, math.clamp(-vb / H * 0.05, -0.02, 0.02), dt, 0.28)
	-- Cheveux : ils traînent derrière la tête.
	local p = tete.Position
	local vt = if self.teteAvant and dt > 1e-4 then (p - self.teteAvant) / dt else V()
	self.teteAvant = p
	local loc = tete:VectorToObjectSpace(vt) / H
	local bas = tete:VectorToObjectSpace(V(0, -1, 0))
	Maths.avancerSouple(self.meche, math.clamp(loc.Z * 0.3 + math.atan2(-bas.Z, math.max(-bas.Y, 0.2)) * 0.55, -0.8, 0.8), dt, 0.35)
	Maths.avancerSouple(self.mecheZ, math.clamp(-loc.X * 0.3 + math.atan2(bas.X, math.max(-bas.Y, 0.2)) * 0.55, -0.6, 0.6), dt, 0.35)
end

-- Rotation de chaque os fin (doigts, mâchoire, yeux, paupières, sourcils, cheveux, clavicules), à appliquer dans le modèle.
-- `rig` : mesures du modèle. Renvoie une liste dans l'ordre de Squelette.Fins.
local PLI1, PLI2 = math.rad(62), math.rad(78) -- pli d'un doigt fermé : à la base, puis aux deux autres articulations (comme les poings des gestes)
local DOIGTS = { index = { 0.92, 0 }, majeur = { 1, 0.04 }, annulaire = { 1.07, 0.09 }, auriculaire = { 1.14, 0.14 } }
-- L'axe qui sort du dos d'un doigt : il sert à écarter les doigts.
local dosDoigts: { [any]: { [string]: Vector3 } } = {}
local function dosDoigt(rig: any, doigt: string, c: string): Vector3
	local l = dosDoigts[rig]
	if not l then
		l = {}
		dosDoigts[rig] = l
	end
	local d = l[doigt .. c]
	if not d then
		local long = rig.fins[doigt .. "2" .. c] - rig.fins[doigt .. "1" .. c]
		d = Maths.unite(long:Cross(rig.axes[doigt .. "1" .. c]), V(0, 1, 0))
		l[doigt .. c] = d
	end
	return d
end
-- Le vrai poing : les doigts serrés au fond de la paume, le pouce couché en travers (Commun/Poings, calculé sur chaque titan).
local SERRE = { math.rad(84), math.rad(100), math.rad(70) } -- les mêmes angles que dans outils/squelette/poings.py
local SERRES = { index = { 0.96, 0 }, majeur = { 1, 0.02 }, annulaire = { 1.03, 0.04 }, auriculaire = { 1.06, 0.07 } }
local ECART = { index = 1, majeur = 0.32, annulaire = -0.38, auriculaire = -1.1 }
-- Pli d'un doigt fermé (v = 1), articulation par articulation. Sert à savoir où la main tient une arme.
function Animateur.pliFerme(rig: any, doigt: string, part: number, c: string, v: number): CFrame
	local nom = doigt .. part .. c
	local d = DOIGTS[doigt]
	return CFrame.fromAxisAngle(rig.axes[nom], v * (if part == 1 then PLI1 else PLI2) * d[1] * (if part == 3 then 0.75 else 1) + d[2] - (rig.plie[nom] or 0))
end
function Animateur.fins(self: any, rig: any, sortie: { CFrame }): { CFrame }
	local pose, taille = self.pose, self.s.taille
	for i, f in Squelette.Fins do
		local nom, c, part = f.nom, f.cote, f.part
		local cf = ZERO
		if f.doigt then
			local axe = rig.axes and rig.axes[nom]
			if axe then
				local signe = if c == "D" then -1 else 1
				local x = (if part == 1 or f.doigt == "pouce" then pose["doigts" .. c] else pose["phalange" .. c]).RightVector
				local pli = signe * math.atan2(x.Y, x.X)
				-- Une main peut commander ses doigts un par un : 0 = tendu, 1 = fermé.
				local main = self.commande and self.commande[c]
				local seul = main and main[f.doigt]
				if seul then
					pli = seul * (if part == 1 then PLI1 else PLI2)
				end
				-- 0 = main ouverte ou qui tient quelque chose, 1 = poing serré.
				local serre = if seul then (if f.doigt == "pouce" then seul * 0.7 else 0) else Maths.doux(math.clamp((pli / (if part == 1 or f.doigt == "pouce" then PLI1 else PLI2) - 0.52) / 0.3, 0, 1))
				local a
				if f.doigt == "pouce" then
					local d = pose["doigts" .. c].RightVector
					a = math.clamp(if seul then seul * PLI1 else signe * math.atan2(d.Y, d.X), -0.2, 1.1) * (if part == 1 then 0.25 else 0.5)
				else
					local d = DOIGTS[f.doigt]
					-- Les doigts ne se plient pas tous en même temps.
					a = pli * d[1] * (if part == 3 then 0.75 else 1) + d[2] + math.sin(self.souffle * 0.8 + i) * 0.02
					a += (SERRE[part] * SERRES[f.doigt][1] + SERRES[f.doigt][2] - a) * serre
				end
				-- Chaque doigt rejoint sa pose avec un léger retard.
				local avant = self.plis[i] or a
				a = avant + (a - avant) * Maths.lissage(R.Bras.doigts[f.doigt], self.dtFins or 0.016)
				self.plis[i] = a
				cf = CFrame.fromAxisAngle(axe, a - (if f.doigt == "pouce" then 0 else (rig.plie[nom] or 0)))
				local couche = if f.doigt == "pouce" and rig.poing then rig.poing[nom] else nil
				if couche then
					local s = (self.plis[-i] or serre) :: number
					s += (serre - s) * Maths.lissage(R.Bras.doigts.pouce, self.dtFins or 0.016)
					self.plis[-i] = s
					if s > 0.001 then cf = cf:Lerp(CFrame.fromAxisAngle(couche.Unit, couche.Magnitude), s) end
				end
				if main and main.ecart and part == 1 and f.doigt ~= "pouce" then
					cf = CFrame.fromAxisAngle(dosDoigt(rig, f.doigt, c), signe * main.ecart * ECART[f.doigt] * 0.24) * cf
				end
			end
		elseif f.role == "clavicule" then
			cf = Animateur.clavicule(self, c)
		elseif f.role == "machoire" then
			local vibre = if self.voix then math.sin(self.voix.t * 2 * math.pi * 13) * self.cri * Cris.TrembleMachoire * RAD * 0.5 else 0
			cf = CFrame.Angles(-self.bouche * (rig.gueule or 0.46) + vibre, 0, 0)
		elseif f.role == "oeil" then
			cf = CFrame.Angles(self.oeilT, self.oeilL, 0)
		elseif f.role == "paupieres" then
			cf = CFrame.Angles(-(self.paupiere or 0) * 1.05 + self.oeilT * 0.5, 0, 0)
		elseif f.role == "sourcils" then
			cf = CFrame.new(0, -self.sourcils * 0.0042 * taille, 0)
		elseif f.role == "cheveux" then
			cf = CFrame.Angles(self.meche.valeur, 0, self.mecheZ.valeur)
		end
		sortie[i] = cf
	end
	return sortie
end

-- Pose simplifiée pour le serveur : posture + geste, sans la marche. Sert à vérifier les coups.
function Animateur.poseServeur(s: any, nomStyle: string?, geste: string?, t: number, sortie: { [string]: CFrame }, visee: number?, hauteur: number?): number
	local vise = if geste and visee then osVise(Gestes.Liste[geste]) else nil
	local posture = if nomStyle then Animateur.posture(s, nomStyle) else nil
	local bas = if geste then Gestes.bas(geste, t) else 0
	local force = if geste and hauteur then hauteur * forceVise(Gestes.Liste[geste], t) else 0
	if force ~= 0 and bas > -0.05 then
		bas = math.max(0, bas + viserBas(geste :: string, force))
	end
	local plat = deplie(s, bas)
	for _, o in s.os do
		local nom = o.nom
		local b = (posture and posture.os[nom]) or ZERO
		if plat > 0 then
			b = b:Lerp(ZERO, plat)
		end
		if geste then
			b = b * Gestes.rotation(geste, nom, t)
			if force ~= 0 then
				b = viserOs(geste, nom, force, b)
			elseif nom == vise then
				b = CFrame.Angles((visee :: number) * poidsGeste(Gestes.Liste[geste], t), 0, 0) * b
			end
		end
		sortie[nom] = b
	end
	local L = s.longueurs
	if bas < -0.05 then
		local a = L.bassin - (L.cuisse * 0.95 + s.rayons[s.index.genouD])
		return if bas < -1 then a + (L.bassin - s.taille * 0.085 - a) * (-1 - bas) else a * -bas
	end
	return bas * s.taille + (if posture then posture.bas else 0)
end

-- Cherche la visée (de -1 à 1) qui amène le poing, le pied ou l'arme à la hauteur `y` au-dessus du sol, au moment de l'impact.
-- `bout` : ce qui frappe, vu depuis l'os qui frappe (par défaut le milieu du poing).
local poseVise: { [string]: CFrame } = {}
function Animateur.viser(s: any, nomStyle: string?, geste: string, y: number, bout: Vector3?): number
	local g = Gestes.Liste[geste]
	local os = g.main or "poignetD"
	local p = bout or V(0, -s.longueurs.main * 0.6, 0)
	local function hauteur(h: number): number
		local bas = Animateur.poseServeur(s, nomStyle, geste, (g.impacts[1] or g.duree) + 0.04, poseVise, nil, h)
		return (Squelette.os(s, CFrame.new(0, -bas, 0), poseVise, os) * p).Y
	end
	-- On part du coup droit et on se penche (ou se redresse) juste ce qu'il faut.
	local avant = hauteur(0)
	local sens = if y < avant then -1 else 1
	local mieux, ecart = 0, math.abs(avant - y)
	-- Un coup à deux mains part déjà de très haut : il ne monte presque pas plus.
	for k = 1, if sens > 0 and axeVise(geste).os2 then 2 else 10 do
		local h = sens * k / 10
		local ici = hauteur(h)
		if (ici - y) * sens >= 0 then
			local u = if math.abs(ici - avant) > 1e-4 then (y - avant) / (ici - avant) else 1
			return math.round((h - sens * 0.1 * (1 - u)) * 100) / 100
		end
		if math.abs(ici - y) < ecart then
			mieux, ecart = h, math.abs(ici - y)
		end
		avant = ici
	end
	return mieux
end

-- L'épaule suit le bras : elle avance avec le poing, recule quand le bras part en arrière, monte quand il se lève.
function Animateur.clavicule(self: any, c: string): CFrame
	local signe = if c == "D" then 1 else -1
	local d = self.pose["epaule" .. c] * V(0, -1, 0)
	local avant = -d.Z
	local E = R.Epaules
	local tourne = if avant > 0 then avant * (E.avance * (0.45 + 0.55 * avant)) + math.max(0, -signe * d.X) * E.croise else avant * E.recule
	-- Elle monte aussi avec la respiration et à chaque pas.
	local monte = (0.5 + 0.5 * math.sin(self.souffle)) * R.Souffle.epaules * (1 + R.Souffle.essouffle * self.effort) - self.choc.valeur * R.Poids.epaules
	return CFrame.Angles(0, signe * tourne * RAD, signe * (math.max(0, (d.Y + 0.6) / 1.6) * E.leve + monte) * RAD)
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
	-- L'articulation de l'épaule a bougé avec la clavicule.
	if s.claviculeG then
		local ib = s.index.buste
		for _, c in COTES do
			local i = s.index["epaule" .. c]
			local d = inv * (monde[i].Position - monde[ib] * s.os[i].decalage)
			sortie[i] = CFrame.new((delta[ib] * reposOs[i]):Inverse() * d) * sortie[i]
		end
	end
	return sortie
end

return Animateur
