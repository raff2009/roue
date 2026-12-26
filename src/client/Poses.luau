--!strict
-- Les mouvements du corps des soldats : vol, accroche, poussée, glissade, roulade, coups de lame,
-- poignets souples qui laissent les lames traîner puis revenir, tête qui regarde le point visé, marche et course dont les pieds ne glissent jamais.
-- Chaque articulation suit un ressort : le buste part d'abord, puis les bras, puis les mains.
local Players = game:GetService("Players")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Maths = require(Vertige.Commun.Maths)
local Squelette = require(Vertige.Commun.Squelette)
local CV = require(Vertige.Config.Vol)
local Mv = require(Vertige.Config.Mouvements)
local Contexte = require(script.Parent.Contexte)
local Vol = require(script.Parent.Vol)
local Camera = require(script.Parent.Camera)
local Cables = require(script.Parent.Cables)
local Poses = {}
local V = Vector3.new
local BAS = V(0, -1, 0)

-- Pièce du personnage -> { nom court, pièce parente, souplesse du ressort }
local PIECES: { { any } } = {
	{ "LowerTorso", "bas", "HumanoidRootPart", 5.5 }, { "UpperTorso", "haut", "LowerTorso", 4.6 }, { "Head", "tete", "UpperTorso", 5 },
	{ "LeftUpperArm", "brasG", "UpperTorso", 3.8 }, { "LeftLowerArm", "avantG", "LeftUpperArm", 3.2 }, { "LeftHand", "mainG", "LeftLowerArm", 3.6 },
	{ "RightUpperArm", "brasD", "UpperTorso", 3.8 }, { "RightLowerArm", "avantD", "RightUpperArm", 3.2 }, { "RightHand", "mainD", "RightLowerArm", 3.6 },
	{ "LeftUpperLeg", "cuisseG", "LowerTorso", 3.4 }, { "LeftLowerLeg", "tibiaG", "LeftUpperLeg", 2.8 }, { "LeftFoot", "piedG", "LeftLowerLeg", 3 },
	{ "RightUpperLeg", "cuisseD", "LowerTorso", 3.6 }, { "RightLowerLeg", "tibiaD", "RightUpperLeg", 3 }, { "RightFoot", "piedD", "RightLowerLeg", 3 },
}
local COURT: { [string]: string } = { HumanoidRootPart = "racine" }
for _, l in PIECES do
	COURT[l[1]] = l[2]
end
local HAUT_DU_CORPS: { [string]: boolean } = { haut = true, tete = true, brasG = true, avantG = true, mainG = true, brasD = true, avantD = true, mainD = true }

type Pose = { [string]: Vector3 }
local DEG = math.pi / 180
local function radians(p: Pose): Pose
	local r: Pose = {}
	for nom, a in p do
		r[nom] = if nom == "racine" then a else a * DEG
	end
	return r
end
-- Une pose écrite en degrés. Ce qui manque à gauche est copié de la droite, en miroir.
local function pose(p: Pose): Pose
	local r = radians(p)
	for nom, a in p do
		if string.sub(nom, -1) == "D" then
			local g = string.sub(nom, 1, -2) .. "G"
			if not p[g] then
				r[g] = V(a.X, -a.Y, -a.Z) * DEG
			end
		end
	end
	return r
end
Poses.pose = pose

local P: { [string]: Pose } = {}
for nom, p in Mv.Poses do
	P[nom] = pose(p)
end
Poses.Poses = P

type Joint = { j: any, c0: CFrame, c1: CFrame, moteur: boolean }
export type Poseur = any
Poses.tous = {} :: { [Model]: Poseur }
-- Remplis par Combat : à quel point les lames sont armées (0 à 1), le coup suivant, son côté, et le point fixé.
Poses.arme = 0
Poses.prochain = "fauche"
Poses.sens = 1
Poses.cible = nil :: Vector3?
Poses.plancher = nil :: Instance? -- le sol de la salle de test

function Poses.nouveau(perso: Model): Poseur
	local self: any = {
		perso = perso, racine = perso:FindFirstChild("HumanoidRootPart"), joints = {} :: { [string]: Joint }, ressorts = {} :: { [string]: any },
		poids = 0, poidsHaut = 0, lisse = Vector3.zero, decalage = Maths.ressort(Vector3.zero, 4), regard = Vector2.new(), geste = nil :: any, demande = nil :: any, importee = nil :: any, repos = os.clock() + 6 + math.random() * 5, dernierRepos = 0,
		poignets = {} :: { [string]: any }, phase = math.random() * 9, etat = "", depuis = 0, scene = nil :: any, poidsScene = 0, monde = {} :: { [string]: CFrame }, traine = {} :: { Trail }, rapide = 0,
	}
	for _, l in PIECES do
		local q = perso:FindFirstChild(l[1])
		if q then
			for _, d in q:GetChildren() do
				if d:IsA("Motor6D") and d.Part1 == q then
					self.joints[l[2]] = { j = d, c0 = d.C0, c1 = d.C1, moteur = true }
				end
			end
		end
		self.ressorts[l[2]] = Maths.ressort(Vector3.zero, l[4])
	end
	-- Personnages récents : les articulations sont des contraintes d'animation.
	for _, d in perso:GetDescendants() do
		if d:IsA("AnimationConstraint") then
			local a0, a1 = d.Attachment0, d.Attachment1
			local q = a1 and a1.Parent
			if a0 and a1 and q then
				for _, l in PIECES do
					if l[1] == q.Name and not self.joints[l[2]] then
						self.joints[l[2]] = { j = d, c0 = a0.CFrame, c1 = a1.CFrame, moteur = false }
					end
				end
			end
		end
	end
	-- Où sont les chevilles et les pieds quand le corps est droit : la marche part de là.
	local h = perso:FindFirstChildOfClass("Humanoid")
	self.auSol = (if h then h.HipHeight else 2) + (self.racine :: BasePart).Size.Y / 2
	self.pied, self.dy = {}, { G = 0, D = 0 }
	for _, c in { "G", "D" } do
		local cf = CFrame.identity
		local bon = true
		for _, n in { "bas", "cuisse" .. c, "tibia" .. c, "pied" .. c } do
			local jt = self.joints[n]
			if jt then
				cf = cf * jt.c0 * jt.c1:Inverse()
			else
				bon = false
			end
		end
		if bon then
			local cheville = (cf * CFrame.new(self.joints["pied" .. c].c1.Position)).Position
			self.pied[c] = { cheville = cheville, reste = CFrame.new(cheville):Inverse() * cf }
			self.jambe = (self.joints["tibia" .. c].c0.Position - self.joints["cuisse" .. c].c1.Position).Magnitude + (self.joints["pied" .. c].c0.Position - self.joints["tibia" .. c].c1.Position).Magnitude
		end
	end
	local eq = perso:FindFirstChild("Equipement")
	if eq then
		for _, c in { "G", "D" } do
			local avant = perso:FindFirstChild(if c == "G" then "LeftLowerArm" else "RightLowerArm")
			if avant then
				self.poignets[c] = { avant = avant, r = Maths.ressort(Vector3.zero, 4.2), rot = nil }
			end
		end
		for _, n in { "LameG", "LameD" } do
			local l = eq:FindFirstChild(n)
			local a0 = l and l:FindFirstChild("Base", true) :: Attachment?
			local a1 = l and l:FindFirstChild("Pointe", true) :: Attachment?
			if a0 and a1 then
				local t = Instance.new("Trail")
				t.Attachment0, t.Attachment1 = a0, a1
				t.Lifetime = 0.24
				t.MinLength = 0.02
				t.LightEmission = 0.8
				t.LightInfluence = 0
				t.FaceCamera = false
				local function teindre() -- la couleur du camouflage : blanche au fil de la lame, puis de plus en plus colorée
					local l = eq:GetAttribute("Lueur") :: Color3? or Color3.fromRGB(240, 246, 255)
					t.Color = ColorSequence.new(l:Lerp(Color3.new(1, 1, 1), 0.55), l)
				end
				teindre()
				eq:GetAttributeChangedSignal("Lueur"):Connect(teindre)
				t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.35, 0.55), NumberSequenceKeypoint.new(1, 1) })
				t.Enabled = false
				t.Parent = a0.Parent
				table.insert(self.traine, t)
			end
		end
	end
	Poses.tous[perso] = self
	return self
end

function Poses.de(perso: Model?): Poseur?
	return if perso then Poses.tous[perso] else nil
end

-------------------------------------------------------------- Gestes : des poses clés et leurs instants
local PARTIES = { "bas", "haut", "tete", "brasD", "avantD", "mainD", "brasG", "avantG", "mainG", "cuisseD", "tibiaD", "piedD", "cuisseG", "tibiaG", "piedG" }
type Cle = { t: number, p: Pose, allure: string? }
type Geste = { nom: string, cles: { Cle }, duree: number, tours: { any }, coupes: { any }, haut: boolean, impact: number, fondu: number, fige: number?, bas: number? }

-- L'autre côté du corps.
local function retourner(p: Pose): Pose
	local r: Pose = {}
	for nom, a in p do
		local fin = string.sub(nom, -1)
		local n = if fin == "D" then string.sub(nom, 1, -2) .. "G" elseif fin == "G" then string.sub(nom, 1, -2) .. "D" else nom
		r[n] = V(a.X, -a.Y, -a.Z)
	end
	if p.racine then
		r.racine = p.racine
	end
	return r
end
Poses.retourner = retourner

-- Prépare un geste écrit dans Config/Mouvements (en degrés), dans un sens ou dans l'autre.
local prets: { [string]: Geste } = {}
local function preparer(cle: string, d: any, miroir: boolean, entiere: boolean): Geste
	local k = cle .. (if miroir then "-" else "+")
	local g = prets[k]
	if g then
		return g
	end
	local cles: { Cle } = {}
	for _, c in d.cles do
		local p = if entiere then pose(c[2]) else radians(c[2])
		if not entiere and c[2].brasD and not c[2].brasG then
			p = pose(c[2])
		end
		-- Quatrième valeur : cette pose est jouée de l'autre côté.
		if (c[4] == true) ~= miroir then
			p = retourner(p)
		end
		table.insert(cles, { t = c[1], p = p, allure = c[3] })
	end
	local tours = {}
	for _, x in d.tours or {} do
		table.insert(tours, { axe = x[1], a = x[2], b = x[3], n = x[4] * (if miroir and x[1] ~= "X" then -1 else 1) * math.pi * 2 })
	end
	local pret: Geste = { nom = d.nom or cle, cles = cles, duree = d.duree, tours = tours, coupes = d.coupes or {}, haut = d.haut == true, impact = 0, fondu = math.min(0.22, d.duree * 0.3), bas = d.bas }
	prets[k] = pret
	return pret
end

-- Un coup de lames, du plus rapide (charge = 0) au plus chargé (charge = 1).
local function preparerCoup(nom: string, sens: number, charge: number): Geste
	local c = Mv.Coups[nom] or Mv.Coups.fauche
	local plein = charge > 0.35
	local k = `{nom}{if plein then "!" else ""}{if sens < 0 and not c.symetrique then "-" else "+"}`
	local g = prets[k]
	if g then
		return g
	end
	local d = if plein then Mv.Durees.charge else Mv.Durees.rapide
	local miroir = sens < 0 and not c.symetrique
	local function lire(p: Pose): Pose
		local r = radians(p)
		return if miroir then retourner(r) else r
	end
	local plus = c.allonge or 0
	local te, ti = d.preparation, d.preparation + d.frappe * 0.62
	local ts = d.preparation + d.frappe + 0.05 + plus
	local fin = ts + d.recuperation
	local suite = lire(c.suite)
	local tenue: Pose = {}
	for n, a in suite do
		tenue[n] = a * 0.94
	end
	local cles: { Cle } = { { t = te, p = lire(c.elan), allure = "frein" }, { t = ti, p = lire(c.impact), allure = "vif" } }
	if plus > 0 then
		table.insert(cles, { t = ti + plus, p = lire(c.impact) })
	end
	table.insert(cles, { t = ts, p = suite, allure = "frein" })
	table.insert(cles, { t = fin, p = tenue })
	local tours = {}
	if c.tours then
		table.insert(tours, { axe = "Y", a = te * 0.5, b = ts, n = c.tours * math.pi * 2 * (if miroir then -1 else 1) })
	end
	local pret: Geste = { nom = nom, cles = cles, duree = fin, tours = tours, coupes = { { te, ts + 0.03 } }, haut = false, impact = ti, fondu = d.recuperation * 0.62, fige = ti - 0.03 }
	prets[k] = pret
	return pret
end

local ALLURES: { [string]: (number) -> number } = {
	vif = function(u)
		return u * u
	end,
	frein = Maths.freine, doux = Maths.doux,
}
-- La pose d'un geste à l'instant t : chaque partie a son avance ou son retard, des hanches vers la lame.
local function evaluer(g: any, sortie: Pose)
	local def: Geste = g.def
	for _, n in PARTIES do
		local t = g.t + (Mv.Avance[n] or 0)
		local avant: Vector3 = g.depart[n]
		local t0 = 0
		local dedans = false
		for _, c in def.cles do
			local p = c.p[n]
			if p then
				dedans = true
				if t < c.t then
					local u = math.clamp((t - t0) / math.max(0.001, c.t - t0), 0, 1)
					local f = c.allure and ALLURES[c.allure]
					sortie[n] = avant:Lerp(p, if f then f(u) else u)
					break
				end
				sortie[n] = p
				avant, t0 = p, c.t
			end
		end
		if not dedans then
			sortie[n] = nil :: any
		end
	end
	-- Hauteur du bassin (accroupi, roulade)
	local y: Vector3? = nil
	local ya, yt = Vector3.zero, 0
	for _, c in def.cles do
		local p = c.p.racine
		if p then
			if g.t < c.t then
				y = ya:Lerp(p, Maths.doux(math.clamp((g.t - yt) / math.max(0.001, c.t - yt), 0, 1)))
				break
			end
			y, ya, yt = p, p, c.t
		end
	end
	sortie.racine = y or (if def.bas then V(0, def.bas, 0) else nil :: any)
end

local function lancer(perso: Model?, def: Geste, id: string?)
	local p = Poses.de(perso)
	if not p then
		return
	end
	local depart: Pose = {}
	for _, n in PARTIES do
		depart[n] = p.ressorts[n].valeur
	end
	p.geste = { t = 0, def = def, depart = depart }
	Poses.importer(p, id or def.nom, def.duree)
end

-- Une animation importée (Config/Mouvements) prend la place du mouvement d'origine.
function Poses.importer(p: Poseur, nom: string, duree: number)
	if p.importee then
		p.importee:Stop(0.12)
		p.importee = nil
	end
	local id = Mv.Importees[nom]
	if not id or id == "" then
		return
	end
	local h = p.perso:FindFirstChildOfClass("Humanoid")
	local animateur = h and h:FindFirstChildOfClass("Animator")
	if not animateur then
		return
	end
	p.pistes = p.pistes or {}
	local piste = p.pistes[id]
	if not piste then
		local a = Instance.new("Animation")
		a.AnimationId = if string.find(id, "^%d+$") then "rbxassetid://" .. id else id
		local bon, r = pcall(animateur.LoadAnimation, animateur, a)
		if not bon then
			return
		end
		piste = r
		piste.Priority = Enum.AnimationPriority.Action4
		p.pistes[id] = piste
	end
	if piste.Length > 0 then
		piste:Play(0.05, 1, piste.Length / duree)
		p.importee = piste
	end
end

-- Lance un coup de lames. sens = 1 : de droite à gauche, -1 : l'inverse. Renvoie les secondes avant l'impact.
function Poses.frapper(perso: Model?, nom: string, sens: number, charge: number?): number
	local def = preparerCoup(nom, sens, charge or 0)
	lancer(perso, def, nom)
	return def.impact
end
-- La nuque est tranchée : une des cinq exécutions, jamais deux fois la même d'affilée.
local derniere = 0
function Poses.executer(perso: Model?, sens: number?): number
	local n = math.random(1, #Mv.Executions - 1)
	if n >= derniere and derniere > 0 then
		n += 1
	end
	derniere = n
	Poses.executerNumero(perso, n, sens)
	return n
end
function Poses.executerNumero(perso: Model?, n: number, sens: number?)
	local d = Mv.Executions[n]
	lancer(perso, preparer(d.nom, d, (sens or 1) < 0, false))
end
local function geste(perso: Model?, nom: string, miroir: boolean?, id: string?)
	lancer(perso, preparer(nom, Mv.Gestes[nom], miroir == true, false), id or nom)
end
Poses.geste = geste
function Poses.recharger(perso: Model?)
	geste(perso, "recharge")
end
function Poses.lancer(perso: Model?, cote: string)
	geste(perso, "lance", cote == "G", "lance" .. cote)
end
function Poses.rechargerLances(perso: Model?, _duree: number)
	geste(perso, "rechargeLances")
end
function Poses.changerArme(perso: Model?, arme: string)
	geste(perso, if arme == "lances" then "armeLances" else "armeLames")
end
function Poses.frapperMain(perso: Model?)
	geste(perso, "frappeMain", math.random() < 0.5)
end
-- Un personnage de scène : il suit « entree » (mode, vitesse, câbles…), à son propre rythme.
function Poses.jouerActeur(perso: Model, mode: string): any
	local p = Poses.tous[perso] or Poses.nouveau(perso)
	p.horloge = p.horloge or 100
	p.repos = math.huge
	p.poids = 1
	p.tient = if mode == "sol" then 1 else 0
	p.acteur = { rythme = 1, entree = { mode = mode, vitesse = Vector3.zero, etat = "", pousse = false, debutGaz = 0, forcee = nil, finForcee = 0, regard = nil, gauche = false, droite = false, mur = false } }
	return p
end
-- Lance une figure sur un acteur.
function Poses.figureActeur(p: any, nom: string)
	p.acteur.entree.forcee, p.acteur.entree.finForcee = nom, p.horloge + Mv.Figures[nom].duree
	task.delay(Mv.Figures[nom].duree / math.max(0.05, p.acteur.rythme), function()
		if p.acteur and p.horloge >= p.acteur.entree.finForcee - 0.02 then
			p.acteur.entree.forcee = nil
		end
	end)
end
function Poses.degainer(perso: Model?)
	geste(perso, "degaine")
end
function Poses.rengainer(perso: Model?)
	geste(perso, "rengaine")
end
function Poses.saluer(perso: Model?)
	geste(perso, "salut")
end
-- duree = 0 : le ravitaillement s'arrête.
function Poses.ravitailler(perso: Model?, duree: number)
	local p = Poses.de(perso)
	if duree > 0 then
		geste(perso, "ravitaillement")
	elseif p and p.geste and p.geste.def.nom == "ravitaillement" then
		p.geste.t = math.max(p.geste.t, p.geste.def.duree - 0.3)
	end
end

-- Pliage d'un bras ou d'une jambe vers un point du monde.
local MEMBRES: { [string]: { string } } = {
	mainG = { "haut", "brasG", "avantG", "mainG" }, mainD = { "haut", "brasD", "avantD", "mainD" },
	piedG = { "bas", "cuisseG", "tibiaG", "piedG" }, piedD = { "bas", "cuisseD", "tibiaD", "piedD" },
}

-- Les poignets : la lame a du poids. Elle traîne derrière la main, puis la dépasse un peu avant de se poser.
local TRAINE, PLUS = 0.034, 0.55 -- retard par radian par seconde, et retard le plus grand (en radians)
local function poignets(self: any, dt: number)
	local racine = self.racine :: BasePart
	local pas = math.clamp(dt, 1 / 240, 1 / 20)
	for _, x in self.poignets do
		local rot = (racine.CFrame:Inverse() * (x.avant :: BasePart).CFrame).Rotation
		local cible = Vector3.zero
		if x.rot then
			local axe, angle = (x.rot:Inverse() * rot):ToAxisAngle()
			local w = axe * (angle / pas)
			cible = -w * TRAINE
			if cible.Magnitude > PLUS then
				cible = cible.Unit * PLUS
			end
		end
		x.rot = rot
		Maths.avancerSouple(x.r, cible, pas, 0.42)
	end
end
-- Le recul d'un tir : le poignet saute, puis revient.
function Poses.recul(perso: Model?, cote: string)
	local p = Poses.de(perso)
	local x = p and p.poignets[cote]
	if x then
		x.r.vitesse += V(9, 0, 0)
	end
end

local function appliquer(self: any, pose_: Pose, dt: number, poids: number, poidsHaut: number, ik: any?, poidsIk: number)
	poignets(self, dt)
	local monde = self.monde
	local racine = self.racine :: BasePart
	monde.racine = racine.CFrame
	local T: { [string]: CFrame } = {}
	for _, l in PIECES do
		local nom = l[2]
		local jt = self.joints[nom]
		if not jt then
			continue
		end
		local r = self.ressorts[nom]
		local cible = pose_[nom] or Vector3.zero
		local a = if self.direct and self.direct[nom] then self.direct[nom] else Maths.avancerRessort(r, cible, dt)
		if self.direct and self.direct[nom] then
			r.valeur = a
			r.vitesse = Vector3.zero
		end
		local t = CFrame.Angles(a.X, a.Y, a.Z)
		if nom == "bas" then
			-- Les tours complets s'ajoutent après le ressort : sinon il se déroulerait à l'envers à la fin.
			local tour = self.tour
			if tour then
				t = CFrame.Angles(tour.X, tour.Y, tour.Z) * t
			end
			t = CFrame.new(Maths.avancerRessort(self.decalage, pose_.racine or Vector3.zero, dt)) * t
		end
		local w = if HAUT_DU_CORPS[nom] then poidsHaut else poids
		if nom == "mainG" or nom == "mainD" then
			w = 1
			local x = self.poignets[string.sub(nom, 5)]
			if x then
				local q: Vector3 = x.r.valeur
				t = t * CFrame.Angles(q.X, q.Y * 0.5, q.Z)
			end
		end
		if w < 0.999 then
			t = (jt.j.Transform :: CFrame):Lerp(t, w)
		end
		T[nom] = t
	end
	-- Position de chaque pièce, pour placer les mains et les pieds.
	local function propager()
		for _, l in PIECES do
			local jt = self.joints[l[2]]
			if jt then
				monde[l[2]] = monde[COURT[l[3]]] * jt.c0 * T[l[2]] * jt.c1:Inverse()
			end
		end
	end
	if ik and poidsIk > 0.001 then
		propager()
		for nom, cible in ik do
			local m = MEMBRES[nom]
			local j1, j2, j3 = self.joints[m[2]], self.joints[m[3]], self.joints[m[4]]
			if not j1 or not j2 or not j3 then
				continue
			end
			local base = monde[m[1]] * j1.c0
			local d1, d2 = j2.c0.Position - j1.c1.Position, j3.c0.Position - j2.c1.Position
			local jambe = string.sub(nom, 1, 4) == "pied"
			local cf: CFrame = if typeof(cible) == "CFrame" then cible else CFrame.new(cible)
			-- Le bout du membre vise le poignet ou la cheville.
			local but = (cf * CFrame.new(j3.c1.Position)).Position
			local corps = racine.CFrame
			local pole = if jambe then corps.LookVector + corps.RightVector * (if nom == "piedD" then 0.25 else -0.25) else -corps.LookVector * 0.6 - corps.UpVector * 0.8 + corps.RightVector * (if nom == "mainD" then 0.7 else -0.7)
			local r1, r2 = Squelette.plier(base.Position, but, d1.Magnitude, d2.Magnitude, pole, jambe)
			r1 = r1 * Squelette.tourner(d1, BAS)
			r2 = r2 * Squelette.tourner(d2, BAS)
			local t1 = base.Rotation:Inverse() * r1 * j1.c1.Rotation
			local t2 = j2.c0.Rotation:Inverse() * r1:Inverse() * r2 * j2.c1.Rotation
			T[m[2]] = T[m[2]]:Lerp(t1, poidsIk)
			T[m[3]] = T[m[3]]:Lerp(t2, poidsIk)
			if typeof(cible) == "CFrame" then
				T[m[4]] = T[m[4]]:Lerp(j3.c0.Rotation:Inverse() * r2:Inverse() * cible.Rotation * j3.c1.Rotation, poidsIk)
			end
		end
		propager()
	end
	for nom, t in T do
		local w = if HAUT_DU_CORPS[nom] then poidsHaut else poids
		if w > 0.001 or nom == "mainG" or nom == "mainD" then
			self.joints[nom].j.Transform = t
		end
	end
end

local function melanger(a: Pose, b: Pose, u: number): Pose
	local r: Pose = {}
	for nom, x in a do
		r[nom] = x:Lerp(b[nom] or Vector3.zero, u)
	end
	for nom, x in b do
		if not a[nom] then
			r[nom] = x * u
		end
	end
	return r
end

type Entree = { mode: string, vitesse: Vector3, etat: string, pousse: boolean, debutGaz: number, forcee: string?, finForcee: number, regard: Vector3?, gauche: boolean, droite: boolean, mur: boolean, arme: number?, coup: string?, sens: number?, fige: boolean?, virage: number? }

local cableG = retourner(P.cable)
local virageG = retourner(P.virage)
-- La pose tenue selon la situation, et son poids (0 : ce sont les animations de Roblox).
local function choisir(self: any, e: Entree, t: number): (Pose, number)
	local vite = e.vitesse.Magnitude
	if e.mode == "mort" then
		return P.mort, 1
	elseif e.mode == "pris" then
		local s = t * 11
		local p = table.clone(P.pris)
		p.cuisseD += V(math.sin(s) * 0.5, 0, 0)
		p.cuisseG += V(math.sin(s + 2) * 0.5, 0, 0)
		p.brasD += V(math.sin(s * 0.8) * 0.3, 0, 0)
		p.brasG += V(math.sin(s * 0.8 + 1.4) * 0.3, 0, 0)
		p.haut += V(0, math.sin(s * 0.5) * 0.2, 0)
		return p, 1
	elseif e.mode == "glisse" then
		return P.glisse, 1
	elseif e.mode == "sol" then
		-- Réception souple, puis Roblox marche ; en sprint le buste plonge et les lames filent derrière.
		if self.rapide > t then
			return P.leger, Maths.doux(math.clamp((self.rapide - t) / 0.3, 0, 1))
		elseif (self.freine or 0) > t then
			return P.freine, Maths.doux(math.clamp((self.freine - t) / 0.2, 0, 1)) * 0.9
		end
		if (self.demi or 0) > t then
			return P.demitour, Maths.doux(math.clamp((self.demi - t) / 0.2, 0, 1)) * 0.85
		end
		return P.repos, 0
	elseif e.mur then
		self.phaseMur = (self.phaseMur or 0) + 0.32
		local s = self.phaseMur
		local p = table.clone(P.mur)
		p.cuisseD = V(0.5 + math.sin(s) * 0.8, 0, 0)
		p.cuisseG = V(0.5 - math.sin(s) * 0.8, 0, 0)
		p.tibiaD = V(-0.9 + math.cos(s) * 0.6, 0, 0)
		p.tibiaG = V(-0.9 - math.cos(s) * 0.6, 0, 0)
		return p, 1
	end
	-- En l'air : on mélange les poses selon la vitesse, la pente et les câbles.
	local pente = e.vitesse.Y / math.max(40, vite)
	local base: Pose
	if e.gauche and e.droite then
		base = melanger(P.chute, P.duo, Maths.plage(vite, 20, 110))
	elseif e.gauche or e.droite then
		base = melanger(P.chute, if e.droite then P.cable else cableG, Maths.plage(vite, 15, 80))
		base = melanger(base, P.duo, Maths.plage(vite, 150, 230) * 0.45)
	elseif e.etat == "Saut" and e.vitesse.Y > 8 then
		base = P.saut
	else
		base = P.chute
	end
	base = melanger(base, P.montee, Maths.plage(pente, 0.32, 0.85) * 0.75)
	base = melanger(base, P.descente, Maths.plage(-pente, 0.3, 0.85) * 0.85)
	local tour = e.virage or 0
	base = melanger(base, if tour > 0 then P.virage else virageG, Maths.plage(math.abs(tour), 0.45, 1) * 0.7)
	if e.pousse then
		-- Le gaz pousse le bassin d'abord ; le buste et les bras suivent en retard, puis tout se tend.
		local depuis = t - e.debutGaz
		local g = melanger(P.gaz1, P.gaz2, Maths.doux(depuis / 0.36))
		base = melanger(base, g, if depuis < 0.36 then 0.9 else 0.62)
	end
	return base, 1
end

-- Rotations complètes d'un geste (vrilles, saltos), ajoutées au bassin.
local function tourner(tours: { any }, t: number): Vector3
	local r = Vector3.zero
	for _, x in tours do
		local u = Maths.doux(math.clamp((t - x.a) / (x.b - x.a), 0, 1))
		-- Un tour fini vaut zéro : aucun saut quand le geste s'arrête.
		local angle = if u >= 1 then 0 else x.n * u
		r += V(if x.axe == "X" then angle else 0, if x.axe == "Y" then angle else 0, if x.axe == "Z" then angle else 0)
	end
	return r
end

-------------------------------------------------------------- Marche, course et sprint
-- Un pied posé recule exactement à la vitesse du corps : il ne glisse jamais. L'autre se replie, passe devant, et cherche le sol.
local LIBRES = { "haut", "brasD", "avantD", "mainD", "brasG", "avantG", "mainG", "bas" }
local solPieds = RaycastParams.new()
solPieds.FilterType = Enum.RaycastFilterType.Include
solPieds.IgnoreWater = true
solPieds.RespectCanCollide = true
local function demarche(self: any, e: Entree, dt: number, t: number): (Pose, { [string]: CFrame })
	local racine = self.racine :: BasePart
	local plat = Maths.plat(e.vitesse)
	local vite = plat.Magnitude
	local Md = Mv.Marche
	local J = self.jambe or 2
	-- Demi-tour : on courait dans l'autre sens il y a un instant.
	if vite > 12 and self.lisse.Magnitude > 12 and plat:Dot(Maths.plat(self.lisse)) < -0.25 * vite * self.lisse.Magnitude and (self.demi or 0) < t - 0.4 then
		self.demi = t + 0.34
	end
	local dir = racine.CFrame:VectorToObjectSpace(Maths.unite(plat, racine.CFrame.LookVector))
	self.dirPas = Maths.unite((self.dirPas or dir):Lerp(dir, Maths.lissage(12, dt)), dir)
	self.bouge = Maths.versNombre(self.bouge or 0, Maths.plage(vite, 1.2, 6), 11, dt)
	local bouge = self.bouge
	local course = Maths.plage(vite, 9, 22)
	self.sprint = Maths.versNombre(self.sprint or 0, Maths.plage(vite, CV.VitesseMarche * 1.12, CV.VitesseSprint * 0.94), 7, dt)
	local sprint = self.sprint
	-- Durée d'une foulée (deux pas), longueur posée au sol, part du temps où un pied touche.
	local T = Md.lent + (Md.course - Md.lent) * Maths.plage(vite, 4, 22) + (Md.sprint - Md.course) * sprint
	local S = J * (0.95 + 0.3 * course)
	local touche = S / math.max(0.1, vite * T)
	if touche > 0.62 then
		touche, S = 0.62, vite * T * 0.62
	end
	touche = math.max(touche, 0.14)
	self.foulee = ((self.foulee or 0) + dt / T) % 1
	local f = self.foulee
	local cos, sin = math.cos(f * math.pi * 2), math.sin(f * math.pi * 2)
	local souffle = math.sin(t * 1.7 + self.phase)

	-- Le corps
	local p: Pose = {}
	local repos = P.repos
	local bras, coude = (16 + 26 * course) * DEG, (24 + 56 * course) * DEG
	local penche = -(3 + 9 * course) * DEG
	local marche: Pose = {
		haut = V(penche, 15 * DEG * cos * (0.5 + 0.5 * course), 2 * DEG * sin),
		brasD = V(bras * cos - 0.12 * course, 0, 10 * DEG), brasG = V(-bras * cos - 0.12 * course, 0, -10 * DEG),
		avantD = V(coude + 0.3 * cos * course, 0, 0), avantG = V(coude - 0.3 * cos * course, 0, 0),
		mainD = V((-22 - 44 * course) * DEG, -12 * DEG, 0), mainG = V((-22 - 44 * course) * DEG, 12 * DEG, 0),
	}
	if sprint > 0.01 then
		-- Penché en avant, les lames filent derrière.
		local s, b = P.sprint, 0.14 * cos
		marche.haut = marche.haut:Lerp(s.haut + V(0, b * 0.8, 0), sprint * 0.85)
		marche.brasD, marche.brasG = marche.brasD:Lerp(s.brasD + V(b, 0, 0), sprint), marche.brasG:Lerp(s.brasG - V(b, 0, 0), sprint)
		marche.avantD, marche.avantG = marche.avantD:Lerp(s.avantD, sprint), marche.avantG:Lerp(s.avantG, sprint)
		marche.mainD, marche.mainG = marche.mainD:Lerp(s.mainD, sprint), marche.mainG:Lerp(s.mainG, sprint)
	end
	marche.bas = V(penche * 0.35, -9 * DEG * cos, 3 * DEG * sin)
	for _, n in LIBRES do
		local r = repos[n] or Vector3.zero
		if n == "haut" then
			r += V(souffle * 1.4 * DEG, 0, 0)
		elseif n == "brasD" or n == "brasG" then
			r += V(souffle * 1.6 * DEG, 0, souffle * (if n == "brasD" then 0.8 else -0.8) * DEG)
		end
		p[n] = r:Lerp(marche[n], bouge)
	end
	-- Le bassin est au plus bas quand le pied porte tout le poids.
	local rebond = -math.cos((f - touche / 2) * math.pi * 4) * J * (0.025 + 0.055 * course)
	local bas = -J * (0.035 + (0.05 + 0.075 * course + 0.04 * sprint) * bouge) + rebond * bouge + souffle * 0.012 * (1 - bouge)

	-- Les pieds
	local cibles: { [string]: CFrame } = {}
	local cam = workspace.CurrentCamera
	local relief = (not self.acteur or self.acteur.relief) and cam ~= nil and (cam.CFrame.Position - racine.Position).Magnitude < 90
	local descend = 0
	for i, c in { "G", "D" } do
		local q = self.pied[c]
		if not q then
			continue
		end
		local s = if c == "G" then -1 else 1
		local ph = (f + (i - 1) * 0.5) % 1
		local long, leve, pointe
		if ph < touche then
			local u = ph / touche
			long, leve = S * (0.5 - u), 0
			-- Le talon se décolle avant la fin.
			local k = Maths.plage(u, 0.55, 1)
			pointe = -(18 + 16 * course) * DEG * k + 8 * DEG * (1 - Maths.plage(u, 0, 0.25)) * (1 - course)
			leve = J * 0.07 * k
		else
			local u = (ph - touche) / (1 - touche)
			local m = -math.min(vite * T * (1 - touche) * 0.42, J * 2.1)
			local u2, u3 = u * u, u * u * u
			long = (2 * u3 - 3 * u2 + 1) * (-S / 2) + (u3 - 2 * u2 + u) * m + (3 * u2 - 2 * u3) * (S / 2) + (u3 - u2) * m
			leve = J * 0.07 * (1 - u) + J * (0.13 + 0.42 * course + 0.08 * sprint) * math.sin(math.pi * u ^ 0.82) ^ 1.15
			pointe = if u < 0.55 then -(34 + 40 * course) * DEG * math.sin(math.pi * (0.32 + u * 1.236)) else 14 * DEG * Maths.doux((u - 0.55) / 0.3) * (1 - Maths.plage(u, 0.86, 1) * course)
		end
		local pas = self.dirPas * long * bouge + V(-s * 0.05 * J * course, leve, 0) * bouge
		pas += V(s * Md.ecart * J, 0, (if c == "G" then -Md.garde else Md.garde * 0.9) * J) * (1 - bouge)
		local tourne = -s * (10 * (1 - bouge)) * DEG
		local monde = racine.CFrame * CFrame.new(q.cheville + pas)
		if relief then
			-- Chaque pied trouve la hauteur du sol sous lui : marches, tuiles, pentes.
			local r = workspace:Raycast(monde.Position + V(0, 2.4, 0), V(0, -6, 0), solPieds)
			local dy = if r then math.clamp(r.Position.Y - (racine.Position.Y - self.auSol), -1.1, 1.3) else 0
			self.dy[c] = Maths.versNombre(self.dy[c], dy, 20, dt)
		else
			self.dy[c] = Maths.versNombre(self.dy[c], 0, 12, dt)
		end
		descend = math.min(descend, self.dy[c])
		cibles["pied" .. c] = monde * CFrame.new(0, self.dy[c], 0) * CFrame.Angles(0, tourne, 0) * CFrame.Angles(pointe * bouge, 0, 0) * q.reste
	end
	p.racine = V(0, bas + descend * 0.8, 0)
	return p, cibles
end

local ATTENTES = { "regarde", "verifie", "ajuste" }
local function avancerUn(self: any, dt: number, e: Entree)
	local t = self.horloge or os.clock()
	local racine = self.racine :: BasePart
	self.direct, self.tour = nil, nil
	local vite = e.vitesse.Magnitude
	if e.mode == "sol" and self.avantMode and self.avantMode ~= "sol" and (self.chute or 0) < -24 then
		self.rapide = t + math.clamp(-self.chute / 130, 0.2, 0.5)
	end
	-- Arrêt en glissade après une course
	if e.mode == "sol" and (self.avantVite or 0) > CV.VitesseSprint * 0.85 and vite < (self.avantVite or 0) * 0.55 then
		self.freine = t + 0.34
	end
	self.avantVite = if vite > (self.avantVite or 0) then vite else Maths.versNombre(self.avantVite or 0, vite, 6, dt)
	self.avantMode = e.mode
	self.chute = e.vitesse.Y
	local p, w = choisir(self, e, t)
	local pieds: { [string]: CFrame }? = nil
	local tient = 0 -- 1 : les pieds suivent la marche ; 0 : la pose décide des jambes
	if e.mode == "sol" and self.pied.G then
		local q, cibles = demarche(self, e, dt, t)
		pieds, tient = cibles, 1 - w
		p, w = if w > 0 then melanger(q, p, w) else q, 1
	else
		p = table.clone(p)
		self.bouge = 0
	end
	-- En courant, les articulations suivent de plus près : le geste garde toute son ampleur.
	local vif = if e.mode == "sol" then 1 + 2.4 * (self.bouge or 0) else 1
	if vif ~= self.vif then
		self.vif = vif
		for _, l in PIECES do
			self.ressorts[l[2]].frequence = l[4] * vif
		end
		self.decalage.frequence = 4 * vif
	end
	-- Les jambes et les bras traînent derrière les changements de vitesse : rien n'est jamais raide.
	self.lisse = self.lisse:Lerp(e.vitesse, Maths.lissage(5, dt))
	local retard = racine.CFrame:VectorToObjectSpace(e.vitesse - self.lisse)
	if e.mode == "air" then
		local x, z = math.clamp(retard.Z * 0.011, -0.6, 0.6), math.clamp(-retard.X * 0.009, -0.45, 0.45)
		local souffle = math.sin(t * 2.1 + self.phase) * 0.05
		local vent = Maths.plage(vite, 60, 200) * 0.035
		for i, c in { "G", "D" } do
			local fremit = math.sin(t * 23 + i * 2) * vent
			p["cuisse" .. c] = (p["cuisse" .. c] or Vector3.zero) + V(x + souffle, 0, z)
			p["tibia" .. c] = (p["tibia" .. c] or Vector3.zero) - V(math.abs(x) * 0.5 + fremit, 0, 0)
			p["bras" .. c] = (p["bras" .. c] or Vector3.zero) + V(x * 0.55 - souffle + fremit, 0, z * 0.6)
		end
		p.haut = (p.haut or Vector3.zero) + V(x * 0.25, 0, -z * 0.35)
	end
	-- La tête regarde le point visé (ou le titan fixé), dans la limite du cou.
	if e.regard and e.mode ~= "mort" then
		local base = self.monde.haut or racine.CFrame
		local l = base:VectorToObjectSpace(e.regard)
		local lacet = math.clamp(math.atan2(-l.X, -l.Z), -1.15, 1.15)
		local tangage = math.clamp(math.asin(math.clamp(l.Y, -1, 1)), -0.7, 0.9)
		self.regard = self.regard:Lerp(Vector2.new(lacet, tangage), Maths.lissage(10, dt))
		p.tete = V(self.regard.Y, self.regard.X, 0)
	end
	self.poids = Maths.versNombre(self.poids, w, if w > self.poids then 14 else 9, dt)
	local pH = self.poids

	-- Position d'attaque, clic maintenu : lames en arrière, épaules tournées, on attend le bon moment.
	self.arme = Maths.versNombre(self.arme or 0, if e.forcee then 0 else e.arme or 0, if (e.arme or 0) > 0 then 16 else 9, dt)
	if self.arme > 0.01 and e.coup then
		local c = Mv.Coups[e.coup]
		local cle = `elan{e.coup}{if (e.sens or 1) < 0 and not c.symetrique then "-" else "+"}`
		local elan = self.elans and self.elans[cle]
		if not elan then
			self.elans = self.elans or {}
			elan = radians(c.elan)
			if (e.sens or 1) < 0 and not c.symetrique then
				elan = retourner(elan)
			end
			self.elans[cle] = elan
		end
		local tremble = math.sin(t * 34) * 0.012 * self.arme
		for _, n in PARTIES do
			local x = elan[n]
			if x and n ~= "tete" and not (n == "bas" and e.mode == "sol") then
				local jambe = string.sub(n, 1, 6) == "cuisse" or string.sub(n, 1, 5) == "tibia"
				if not jambe or e.mode == "air" then
					p[n] = (p[n] or Vector3.zero):Lerp(x + V(tremble, 0, 0), self.arme * (if jambe then 0.45 else 0.94))
				end
			end
		end
		pH = math.max(pH, self.arme)
	end

	-- Attente : après quelques secondes sans bouger, un petit geste.
	if e.mode == "sol" and vite < 1.5 and not self.geste and self.arme < 0.05 and not self.scene then
		if t > self.repos then
			self.repos = t + 8 + math.random() * 7
			self.dernierRepos = self.dernierRepos % #ATTENTES + 1
			lancer(self.perso, preparer(ATTENTES[self.dernierRepos], Mv.Gestes[ATTENTES[self.dernierRepos]], false, false))
		end
	elseif vite > 3 or e.mode ~= "sol" then
		self.repos = math.max(self.repos, t + 5)
		if self.geste and table.find(ATTENTES, self.geste.def.nom) then
			self.geste.t = math.max(self.geste.t, self.geste.def.duree - 0.18)
		end
	end

	-- Figure ou réception : tout le corps.
	local f = if e.forcee then Mv.Figures[e.forcee] else nil
	if f then
		if self.figure == nil or self.figure.nom ~= e.forcee or self.figure.fin ~= e.finForcee then
			local depart: Pose = {}
			for _, n in PARTIES do
				depart[n] = self.ressorts[n].valeur
			end
			self.figure = { nom = e.forcee, fin = e.finForcee, t = 0, depart = depart, def = preparer("figure" .. e.forcee :: string, f, math.random() < 0.5, true) }
		end
		local g = self.figure
		g.t = math.max(0, f.duree - (e.finForcee - t))
		local c: Pose = {}
		evaluer(g, c)
		for n, x in c do
			if n ~= "tete" or not e.regard then
				p[n] = x
			end
		end
		self.poids = math.max(self.poids, Maths.plage(g.t, 0, 0.08))
		tient = math.min(tient, 1 - Maths.plage(g.t, 0, 0.08) * (1 - Maths.plage(g.t, f.duree - 0.15, f.duree)))
		pH = math.max(pH, self.poids)
		if #g.def.tours > 0 then
			self.tour = tourner(g.def.tours, g.t)
		end
	else
		self.figure = nil
	end

	-- Geste en cours : coup, exécution, recharge, lance, ravitaillement...
	local g = self.geste
	local coupe = false
	if g then
		local def: Geste = g.def
		-- Sur un impact, le geste se fige avec l'image : le poids du coup se lit là.
		g.t += if e.fige and def.fige and g.t > def.fige then dt * 0.1 else dt
		if g.t >= def.duree or (e.mode == "mort") then
			self.geste = nil
		else
			local c: Pose = {}
			evaluer(g, c)
			local k = 1 - Maths.doux(math.clamp((g.t - (def.duree - def.fondu)) / def.fondu, 0, 1))
			local vaut = if self.importee and self.importee.IsPlaying then 0 else k
			local direct: Pose = self.direct or {}
			for n, x in c do
				local jambe = not HAUT_DU_CORPS[n]
				if n == "racine" then
					p.racine = (p.racine or Vector3.zero):Lerp(x, vaut)
				elseif not (def.haut and jambe) then
					if e.mode == "sol" and jambe and def.fige then
						continue -- au sol, les jambes continuent de courir pendant un coup
					end
					direct[n] = (p[n] or Vector3.zero):Lerp(x, vaut)
				end
			end
			if #def.tours > 0 and e.mode ~= "sol" then
				self.tour = tourner(def.tours, g.t)
			end
			self.direct = direct
			pH = math.max(pH, vaut)
			if not def.haut and not def.fige then
				self.poids = math.max(self.poids, vaut)
				tient = math.min(tient, 1 - vaut * Maths.plage(g.t, 0, 0.12))
			end
			for _, x in def.coupes do
				coupe = coupe or (g.t > x[1] and g.t < x[2])
			end
		end
	end
	for _, tr in self.traine do
		tr.Enabled = coupe
	end
	-- Scène de transformation : elle prend la main sur tout le corps.
	local s = self.scene
	self.poidsScene = Maths.versNombre(self.poidsScene, if s then 1 else 0, if s then 12 else 9, dt)
	if s then
		p = s.pose
		self.direct = nil
		self.poids = math.max(self.poids, self.poidsScene)
		pH = math.max(pH, self.poidsScene)
	end
	self.tient = Maths.versNombre(self.tient or 0, tient, if tient > (self.tient or 0) then 12 else 26, dt)
	if s then
		appliquer(self, p, dt, self.poids, pH, s.ik, self.poidsScene)
	else
		appliquer(self, p, dt, self.poids, pH, pieds, if pieds then self.tient else 0)
	end
end

Contexte.sur("tir", Poses.recul)

-- Joueurs tenus par un titan, d'après les messages du serveur.
local pris: { [number]: number } = {}
Contexte.sur("prise", function(id: number, userId: number, _cote: string, broye: boolean?)
	for u, t in pris do
		if t == id then
			pris[u] = nil
			-- Un coéquipier se libère : on voit son coup de lame.
			local j = if userId == 0 and u ~= Contexte.joueur.UserId then Players:GetPlayerByUserId(u) else nil
			local c = j and j.Character
			local h = c and c:FindFirstChildOfClass("Humanoid")
			if c and h and h.Health > 0 and not broye then
				Poses.geste(c, "libere")
			end
		end
	end
	if userId ~= 0 then
		pris[userId] = id
	end
end)

local sol = RaycastParams.new()
sol.FilterType = Enum.RaycastFilterType.Include
sol.RespectCanCollide = true
function Poses.avancer(brut: number)
	local dt = brut
	local map = workspace:FindFirstChild("Map")
	local l: { Instance } = if map then { map, workspace.Terrain } else { workspace.Terrain }
	if Poses.plancher then
		table.insert(l, Poses.plancher)
	end
	sol.FilterDescendantsInstances = l
	solPieds.FilterDescendantsInstances = l
	for perso, self in Poses.tous do
		local r = self.racine :: BasePart?
		if not perso.Parent or not r or not r.Parent then
			Poses.tous[perso] = nil
			continue
		end
		if self.cache then
			continue -- caché : le joueur est en titan
		end
		local acteur = self.acteur
		if acteur then
			-- Un acteur (grande scène, salle de test) : on lui dit quoi faire, à la vitesse qu'on veut.
			local pas = acteur.pas or brut * (acteur.rythme or 1) -- « pas » : la salle de test avance elle-même le temps
			if acteur.pas then
				acteur.pas = 0
			end
			self.horloge += pas
			avancerUn(self, pas, acteur.entree)
			continue
		end
		local h = perso:FindFirstChildOfClass("Humanoid")
		local mort = h ~= nil and h.Health <= 0
		if perso == Contexte.perso then
			dt = if Vol.lent > 0 then brut * 0.42 else brut -- ralenti d'exécution : seulement chez celui qui la fait
			local m = Vol.moteur
			avancerUn(self, dt, {
				mode = if mort then "mort" elseif Contexte.pris then "pris" elseif Vol.mode == "arret" then "air" else Vol.mode,
				vitesse = if Vol.mode == "sol" or Vol.mode == "arret" then r.AssemblyLinearVelocity else m.vitesse,
				etat = Vol.etat, pousse = Vol.pousse, debutGaz = Vol.debutGaz, forcee = Vol.pose, finForcee = Vol.finPose,
				regard = if Contexte.enScene then nil elseif Poses.cible then Maths.unite(Poses.cible - r.Position, Camera.regard()) else Camera.regard(),
				gauche = Vol.cables.G.etat == "accroche", droite = Vol.cables.D.etat == "accroche", mur = Vol.mode == "air" and m.mur > 0,
				arme = Poses.arme, coup = Poses.prochain, sens = Poses.sens, fige = Vol.ralenti > 0, virage = Vol.virage,
			})
		else
			dt = brut
			-- Les autres joueurs : on déduit la pose de leur mouvement et de leurs câbles.
			local j = Players:GetPlayerFromCharacter(perso)
			local v = r.AssemblyLinearVelocity
			local id = if j then tostring(j.UserId) else ""
			local g, d = Cables.liste[id .. "G"], Cables.liste[id .. "D"]
			local gauche, droite = g ~= nil and g.etat == "tendu", d ~= nil and d.etat == "tendu"
			local accroche = gauche or droite
			local bas = workspace:Raycast(r.Position, V(0, -4.2, 0), sol)
			local vite = Maths.plat(v).Magnitude
			local mode = if mort then "mort" elseif j and pris[j.UserId] then "pris" elseif bas and v.Y < 14 then (if vite > CV.VitesseSprint * 1.25 then "glisse" else "sol") else "air"
			local pousse = accroche and (v - self.lisse).Magnitude > 12 and v.Magnitude > 70
			if pousse and not self.poussait then
				self.debutGaz = os.clock()
			end
			self.poussait = pousse
			avancerUn(self, dt, { mode = mode, vitesse = v, etat = "", pousse = pousse, debutGaz = self.debutGaz or 0, forcee = nil, finForcee = 0, regard = nil, gauche = gauche, droite = droite, mur = false })
		end
	end
end

-- Suit tous les personnages qui portent l'équipement.
function Poses.demarrer()
	local function suivre(j: Player)
		local function venu(perso: Model)
			task.spawn(function()
				if perso:WaitForChild("HumanoidRootPart", 15) and perso:WaitForChild("Equipement", 15) and perso.Parent then
					task.wait()
					if not Poses.tous[perso] then
						Poses.nouveau(perso)
					end
				end
			end)
		end
		j.CharacterAdded:Connect(venu)
		if j.Character then
			venu(j.Character)
		end
	end
	Players.PlayerAdded:Connect(suivre)
	for _, j in Players:GetPlayers() do
		suivre(j)
	end
end

return Poses
