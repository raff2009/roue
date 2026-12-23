--!strict
-- Les mouvements du corps des soldats : vol, accroche, poussée, glissade, roulade, coups de lame,
-- cape qui claque au vent, tête qui regarde le point visé. Au sol, ce sont les animations de Roblox.
-- Chaque articulation suit un ressort : le buste part d'abord, puis les bras, puis les mains.
local Players = game:GetService("Players")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Maths = require(Vertige.Commun.Maths)
local Squelette = require(Vertige.Commun.Squelette)
local CV = require(Vertige.Config.Vol)
local CF_ = require(Vertige.Config.Combat)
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
local HAUT_DU_CORPS: { [string]: boolean } = { haut = true, tete = true, brasG = true, avantG = true, mainG = true, brasD = true, avantD = true, mainD = true }

type Pose = { [string]: Vector3 }
-- Écrit une pose en degrés. Ce qui manque à gauche est copié de la droite, en miroir.
local function pose(p: Pose): Pose
	local r: Pose = {}
	for nom, a in p do
		if nom == "racine" then
			r.racine = a
			continue
		end
		r[nom] = a * (math.pi / 180)
		if string.sub(nom, -1) == "D" then
			local g = string.sub(nom, 1, -2) .. "G"
			if not p[g] then
				r[g] = V(a.X, -a.Y, -a.Z) * (math.pi / 180)
			end
		end
	end
	return r
end
Poses.pose = pose

local P: { [string]: Pose } = {
	-- X positif : un bras ou une cuisse va vers l'avant, le buste se cambre. Z : le bras s'écarte.
	chute = pose({ haut = V(10, 0, 0), tete = V(6, 0, 0), brasD = V(-30, 0, 40), avantD = V(30, 0, 0), mainD = V(-58, 0, 0), cuisseD = V(-12, 0, 6), tibiaD = V(-30, 0, 0), piedD = V(-28, 0, 0), cuisseG = V(20, 0, -5), tibiaG = V(-66, 0, 0) }),
	accroche = pose({ haut = V(4, 0, 0), tete = V(4, 0, 0), brasD = V(18, 0, 20), avantD = V(74, 0, 0), mainD = V(-24, 14, 0), cuisseD = V(14, 0, 5), tibiaD = V(-34, 0, 0), piedD = V(-26, 0, 0), cuisseG = V(40, 0, -5), tibiaG = V(-76, 0, 0) }),
	depart = pose({ haut = V(30, 0, 0), tete = V(-14, 0, 0), brasD = V(-62, 0, 34), avantD = V(18, 0, 0), mainD = V(-66, 0, 0), cuisseD = V(-26, 0, 6), tibiaD = V(-22, 0, 0), piedD = V(-40, 0, 0), cuisseG = V(-8, 0, -6), tibiaG = V(-46, 0, 0) }),
	poussee = pose({ haut = V(12, 0, 0), tete = V(24, 0, 0), brasD = V(-50, 0, 22), avantD = V(12, 0, 0), mainD = V(-74, 0, 0), cuisseD = V(-10, 0, 4), tibiaD = V(-14, 0, 0), piedD = V(-42, 0, 0), cuisseG = V(12, 0, -4), tibiaG = V(-50, 0, 0) }),
	bond = pose({ haut = V(-20, 0, 0), tete = V(12, 0, 0), brasD = V(58, 0, 26), avantD = V(34, 0, 0), mainD = V(-20, 0, 0), cuisseD = V(64, 0, 6), tibiaD = V(-86, 0, 0), piedD = V(-20, 0, 0), cuisseG = V(38, 0, -8), tibiaG = V(-58, 0, 0) }),
	saut = pose({ haut = V(-4, 0, 0), brasD = V(-24, 0, 34), avantD = V(52, 0, 0), mainD = V(-30, 0, 0), cuisseD = V(54, 0, 4), tibiaD = V(-78, 0, 0), piedD = V(-18, 0, 0), cuisseG = V(-10, 0, -4), tibiaG = V(-24, 0, 0) }),
	glisse = pose({ racine = V(0, -1.35, 0), haut = V(-16, -18, 0), tete = V(12, 14, 0), brasD = V(34, 0, 52), avantD = V(40, 0, 0), mainD = V(-40, 0, 0), brasG = V(-64, 0, -34), avantG = V(8, 0, 0), mainG = V(-60, 0, 0), cuisseD = V(74, 0, 10), tibiaD = V(-22, 0, 0), piedD = V(8, 0, 0), cuisseG = V(38, 0, -16), tibiaG = V(-112, 0, 0) }),
	roulade = pose({ racine = V(0, -1.1, 0), haut = V(-44, 0, 0), tete = V(-34, 0, 0), brasD = V(72, 0, 12), avantD = V(92, 0, 0), mainD = V(-30, 0, 0), cuisseD = V(106, 0, 4), tibiaD = V(-120, 0, 0) }),
	mur = pose({ haut = V(-6, 0, 0), tete = V(8, 0, 0), brasD = V(-30, 0, 34), avantD = V(60, 0, 0), mainD = V(-60, 0, 0) }),
	pris = pose({ haut = V(-6, 0, 0), tete = V(16, 0, 0), brasD = V(30, 0, 62), avantD = V(70, 0, 0), mainD = V(0, 0, 0), cuisseD = V(18, 0, 8), tibiaD = V(-46, 0, 0) }),
	mort = pose({ racine = V(0, -1.9, 0), bas = V(-78, 0, 0), haut = V(-10, 14, 0), tete = V(-14, 32, 0), brasD = V(38, 0, 46), avantD = V(24, 0, 0), brasG = V(-24, 0, -30), cuisseD = V(4, 0, 12), tibiaD = V(-10, 0, 0), cuisseG = V(26, 0, -14), tibiaG = V(-62, 0, 0) }),
	reception = pose({ racine = V(0, -0.75, 0), haut = V(-26, 0, 0), tete = V(18, 0, 0), brasD = V(-34, 0, 36), avantD = V(26, 0, 0), mainD = V(-50, 0, 0), cuisseD = V(66, 0, 8), tibiaD = V(-92, 0, 0), piedD = V(20, 0, 0), cuisseG = V(34, 0, -8), tibiaG = V(-74, 0, 0) }),
	-- Mains au sol : les lames pointent vers le bas et l'extérieur.
	sol = pose({ mainD = V(-22, -26, 0) }),
	range1 = pose({ haut = V(-10, 0, 0), brasD = V(-34, 0, 16), avantD = V(22, 0, 0), mainD = V(-10, 0, 0) }),
	range2 = pose({ haut = V(8, 0, 0), brasD = V(44, 0, 34), avantD = V(40, 0, 0), mainD = V(-34, 0, 0) }),
}
Poses.Poses = P

type Joint = { j: any, c0: CFrame, c1: CFrame, moteur: boolean }
export type Poseur = any
Poses.tous = {} :: { [Model]: Poseur }

function Poses.nouveau(perso: Model): Poseur
	local self: any = {
		perso = perso, racine = perso:FindFirstChild("HumanoidRootPart"), joints = {} :: { [string]: Joint }, ressorts = {} :: { [string]: any },
		poids = 0, poidsHaut = 0, lisse = Vector3.zero, decalage = Maths.ressort(Vector3.zero, 4), regard = Vector2.new(), attaque = nil :: any, recharge = 0,
		cape = {} :: { any }, phase = math.random() * 9, etat = "", depuis = 0, scene = nil :: any, poidsScene = 0, monde = {} :: { [string]: CFrame }, traine = {} :: { Trail }, rapide = 0,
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
	local eq = perso:FindFirstChild("Equipement")
	if eq then
		for i = 1, 4 do
			local q = eq:FindFirstChild("Cape" .. i)
			local m = q and q:FindFirstChild("Pan")
			if m then
				table.insert(self.cape, { m = m, r = Maths.ressort(0, 2.6 - i * 0.25) })
			end
		end
		for _, n in { "LameG", "LameD" } do
			local l = eq:FindFirstChild(n)
			local a0 = l and l:FindFirstChild("Base", true) :: Attachment?
			local a1 = l and l:FindFirstChild("Pointe", true) :: Attachment?
			if a0 and a1 then
				local t = Instance.new("Trail")
				t.Attachment0, t.Attachment1 = a0, a1
				t.Lifetime = 0.16
				t.MinLength = 0.05
				t.LightEmission = 0.8
				t.LightInfluence = 0
				t.FaceCamera = false
				t.Color = ColorSequence.new(Color3.fromRGB(240, 246, 255))
				t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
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

-- Lance un coup de lame. sens = 1 : de droite à gauche. tourne : vrille complète quand on va vite.
function Poses.frapper(perso: Model?, sens: number, tourne: boolean)
	local p = Poses.de(perso)
	if p then
		p.attaque = { t = 0, sens = sens, tourne = tourne }
	end
end
function Poses.recharger(perso: Model?)
	local p = Poses.de(perso)
	if p then
		p.recharge = CF_.TempsRechange
	end
end

local DEG = math.pi / 180
local DUREE_COUP = 0.42
-- Coup de lame : les deux bras balayent dans le même sens, le buste ouvre le mouvement.
local function poserCoup(a: any, sortie: Pose): number
	local u = Maths.freine(Maths.plage(a.t, 0.03, 0.2))
	local s = a.sens
	local d0, d1 = V(-6, -48, 92), V(14, 128, 78) -- bras qui mène, du dehors vers le dedans
	local g0, g1 = V(14, 128, 78), V(-6, -48, 92) -- l'autre bras, du dedans vers le dehors
	local mene, suit = d0:Lerp(d1, u) * DEG, g0:Lerp(g1, math.max(0, u - 0.12)) * DEG
	local coude = V(30 - 24 * math.sin(u * math.pi), 0, 0) * DEG
	local main = V(-64, 0, 0) * DEG
	local function miroir(v: Vector3): Vector3
		return V(v.X, -v.Y, -v.Z)
	end
	sortie.brasD = if s > 0 then mene else suit
	sortie.brasG = miroir(if s > 0 then suit else mene)
	sortie.avantD, sortie.avantG = coude, coude
	sortie.mainD, sortie.mainG = main, main
	sortie.haut = V(-6, (-42 + 88 * u) * s, 0) * DEG
	sortie.tete = V(4, (26 - 50 * u) * s, 0) * DEG
	if a.tourne then
		sortie.bas = V(0, s * math.pi * 2 * Maths.doux(Maths.plage(a.t, 0, 0.36)), 0)
	end
	return Maths.doux(math.min(1, a.t / 0.05, (DUREE_COUP - a.t) / 0.16))
end

-- Pliage d'un bras ou d'une jambe vers un point du monde.
local MEMBRES: { [string]: { string } } = {
	mainG = { "haut", "brasG", "avantG", "mainG" }, mainD = { "haut", "brasD", "avantD", "mainD" },
	piedG = { "bas", "cuisseG", "tibiaG", "piedG" }, piedD = { "bas", "cuisseD", "tibiaD", "piedD" },
}

local function appliquer(self: any, pose_: Pose, dt: number, poids: number, poidsHaut: number, ik: any?, poidsIk: number)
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
			t = CFrame.new(Maths.avancerRessort(self.decalage, pose_.racine or Vector3.zero, dt)) * t
		end
		local w = if HAUT_DU_CORPS[nom] then poidsHaut else poids
		if nom == "mainG" or nom == "mainD" then
			w = 1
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
				local parent = "racine"
				for _, m in PIECES do
					if m[1] == l[3] then
						parent = m[2]
						break
					end
				end
				monde[l[2]] = monde[parent] * jt.c0 * T[l[2]] * jt.c1:Inverse()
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

-- Vent dans la cape : elle suit l'air, pan par pan, avec un claquement qui grandit avec la vitesse.
local function cape(self: any, dt: number, v: Vector3)
	local haut = self.monde.haut or (self.perso:FindFirstChild("UpperTorso") :: BasePart).CFrame
	local vite = v.Magnitude
	local d = haut:VectorToObjectSpace(BAS * 34 - v)
	local angle = math.clamp(math.atan2(d.Z, -d.Y), 0.06, 2.5)
	self.phase += dt * (3 + vite * 0.09)
	local agite = 0.05 + 0.2 * Maths.plage(vite, 10, 150)
	for i, c in self.cape do
		local part = if i == 1 then 0.62 else 0.16
		local a = Maths.avancerSouple(c.r, angle * part, dt, 0.4) + math.sin(self.phase - i * 1.05) * agite * (0.35 + i * 0.22)
		c.m.Transform = CFrame.Angles(-math.max(a, if i == 1 then 0.04 else -0.6), 0, math.sin(self.phase * 0.6 - i) * agite * 0.35)
	end
end

type Entree = { mode: string, vitesse: Vector3, etat: string, pousse: boolean, debutGaz: number, forcee: string?, finForcee: number, regard: Vector3?, accroche: boolean, mur: boolean }

local function choisir(self: any, e: Entree, t: number): (Pose, number)
	if e.forcee == "roulade" then
		local u = 1 - math.clamp((e.finForcee - t) / 0.55, 0, 1)
		self.direct = { bas = V(-2 * math.pi * Maths.doux(u), 0, 0) }
		return P.roulade, 1
	elseif e.forcee == "double" then
		local u = 1 - math.clamp((e.finForcee - t) / 0.45, 0, 1)
		self.direct = { bas = V(0, 2 * math.pi * Maths.freine(u), 0) }
		return P.saut, 1
	elseif e.forcee == "bond" then
		return P.bond, 1
	elseif e.mode == "mort" then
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
		local u = math.clamp((self.rapide - t) / 0.3, 0, 1)
		return P.reception, Maths.doux(u)
	elseif e.mur then
		self.phaseMur = (self.phaseMur or 0) + 0.32
		local s = self.phaseMur
		local p = table.clone(P.mur)
		p.cuisseD = V(0.5 + math.sin(s) * 0.8, 0, 0)
		p.cuisseG = V(0.5 - math.sin(s) * 0.8, 0, 0)
		p.tibiaD = V(-0.9 + math.cos(s) * 0.6, 0, 0)
		p.tibiaG = V(-0.9 - math.cos(s) * 0.6, 0, 0)
		return p, 1
	elseif e.pousse then
		-- Le corps part en arrière, buste cambré, puis se remet dans l'axe.
		return melanger(P.depart, P.poussee, Maths.doux((t - e.debutGaz) / 0.34)), 1
	elseif e.accroche then
		return melanger(P.accroche, P.poussee, Maths.plage(e.vitesse.Magnitude, 90, 210) * 0.6), 1
	elseif e.etat == "Saut" and e.vitesse.Y > 8 then
		return P.saut, 1
	end
	return P.chute, 1
end

local function avancerUn(self: any, dt: number, e: Entree)
	local t = os.clock()
	local racine = self.racine :: BasePart
	self.direct = nil
	if e.mode == "sol" and self.avantMode and self.avantMode ~= "sol" and (self.chute or 0) < -24 then
		self.rapide = t + math.clamp(-self.chute / 130, 0.2, 0.5)
	end
	self.avantMode = e.mode
	self.chute = e.vitesse.Y
	local p, w = choisir(self, e, t)
	p = table.clone(p)
	-- Les jambes et les bras traînent derrière les changements de vitesse.
	self.lisse = self.lisse:Lerp(e.vitesse, Maths.lissage(5, dt))
	local retard = racine.CFrame:VectorToObjectSpace(e.vitesse - self.lisse)
	if e.mode == "air" and not e.forcee then
		local x, z = math.clamp(retard.Z * 0.011, -0.6, 0.6), math.clamp(-retard.X * 0.009, -0.45, 0.45)
		local souffle = math.sin(t * 2.1 + self.phase) * 0.05
		for _, c in { "G", "D" } do
			p["cuisse" .. c] = (p["cuisse" .. c] or Vector3.zero) + V(x + souffle, 0, z)
			p["tibia" .. c] = (p["tibia" .. c] or Vector3.zero) - V(math.abs(x) * 0.5, 0, 0)
			p["bras" .. c] = (p["bras" .. c] or Vector3.zero) + V(x * 0.55 - souffle, 0, z * 0.6)
		end
		p.haut = (p.haut or Vector3.zero) + V(0, 0, -z * 0.35)
	end
	-- La tête regarde le point visé, dans la limite du cou.
	if e.regard and e.mode ~= "mort" then
		local base = self.monde.haut or racine.CFrame
		local l = base:VectorToObjectSpace(e.regard)
		local lacet = math.clamp(math.atan2(-l.X, -l.Z), -1.15, 1.15)
		local tangage = math.clamp(math.asin(math.clamp(l.Y, -1, 1)), -0.7, 0.9)
		self.regard = self.regard:Lerp(Vector2.new(lacet, tangage), Maths.lissage(10, dt))
		p.tete = V(self.regard.Y, self.regard.X, 0)
	end
	for _, c in { "G", "D" } do
		if e.mode == "sol" and w < 0.5 then
			p["main" .. c] = P.sol["main" .. c]
		end
	end
	self.poids = Maths.versNombre(self.poids, w, if w > self.poids then 14 else 9, dt)
	local poidsHaut = self.poids
	-- Changement de lames : les mains descendent aux fourreaux puis remontent.
	if self.recharge > 0 then
		self.recharge -= dt
		local u = 1 - self.recharge / CF_.TempsRechange
		local r = if u < 0.5 then P.range1 else P.range2
		for _, n in { "haut", "brasG", "brasD", "avantG", "avantD", "mainG", "mainD" } do
			p[n] = r[n] or p[n]
		end
		poidsHaut = math.max(poidsHaut, math.min(1, u * 8, (1 - u) * 6))
	end
	local a = self.attaque
	if a then
		a.t += dt
		if a.t >= DUREE_COUP then
			self.attaque = nil
		else
			local c: Pose = {}
			local k = poserCoup(a, c)
			self.direct = self.direct or {}
			for n, x in c do
				local avant = self.ressorts[n].valeur
				self.direct[n] = if n == "bas" then x else (if a.t < 0.05 then avant:Lerp(x, k) else (p[n] or Vector3.zero):Lerp(x, k))
			end
			poidsHaut = math.max(poidsHaut, k)
		end
	end
	local coupe = a ~= nil and a.t > 0.02 and a.t < 0.24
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
		poidsHaut = math.max(poidsHaut, self.poidsScene)
	end
	appliquer(self, p, dt, self.poids, poidsHaut, if s then s.ik else nil, self.poidsScene)
	cape(self, dt, e.vitesse)
end

-- Joueurs tenus par un titan, d'après les messages du serveur.
local pris: { [number]: number } = {}
Contexte.sur("prise", function(id: number, userId: number)
	for u, t in pris do
		if t == id then
			pris[u] = nil
		end
	end
	if userId ~= 0 then
		pris[userId] = id
	end
end)

local sol = RaycastParams.new()
sol.FilterType = Enum.RaycastFilterType.Include
sol.RespectCanCollide = true
function Poses.avancer(dt: number)
	local map = workspace:FindFirstChild("Map")
	sol.FilterDescendantsInstances = if map then { map, workspace.Terrain } else { workspace.Terrain }
	for perso, self in Poses.tous do
		local r = self.racine :: BasePart?
		if not perso.Parent or not r or not r.Parent then
			Poses.tous[perso] = nil
			continue
		end
		if self.cache then
			continue -- caché : le joueur est en titan
		end
		local h = perso:FindFirstChildOfClass("Humanoid")
		local mort = h ~= nil and h.Health <= 0
		if perso == Contexte.perso then
			local m = Vol.moteur
			avancerUn(self, dt, {
				mode = if mort then "mort" elseif Contexte.pris then "pris" elseif Vol.mode == "arret" then "air" else Vol.mode,
				vitesse = if Vol.mode == "sol" or Vol.mode == "arret" then r.AssemblyLinearVelocity else m.vitesse,
				etat = Vol.etat, pousse = Vol.pousse, debutGaz = Vol.debutGaz, forcee = Vol.pose, finForcee = Vol.finPose,
				regard = if Contexte.enScene then nil else Camera.regard(), accroche = Vol.accroche(), mur = Vol.mode == "air" and m.mur > 0,
			})
		else
			-- Les autres joueurs : on déduit la pose de leur mouvement et de leurs câbles.
			local j = Players:GetPlayerFromCharacter(perso)
			local v = r.AssemblyLinearVelocity
			local id = if j then tostring(j.UserId) else ""
			local g, d = Cables.liste[id .. "G"], Cables.liste[id .. "D"]
			local accroche = (g ~= nil and g.etat == "tendu") or (d ~= nil and d.etat == "tendu")
			local bas = workspace:Raycast(r.Position, V(0, -4.2, 0), sol)
			local vite = Maths.plat(v).Magnitude
			local mode = if mort then "mort" elseif j and pris[j.UserId] then "pris" elseif bas and v.Y < 14 then (if vite > CV.VitesseMarche * 1.35 then "glisse" else "sol") else "air"
			local pousse = accroche and (v - self.lisse).Magnitude > 12 and v.Magnitude > 70
			if pousse and not self.poussait then
				self.debutGaz = os.clock()
			end
			self.poussait = pousse
			avancerUn(self, dt, { mode = mode, vitesse = v, etat = "", pousse = pousse, debutGaz = self.debutGaz or 0, forcee = nil, finForcee = 0, regard = nil, accroche = accroche, mur = false })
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
