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
-- Remplis par Combat : à quel point une nuque est proche (0 à 1), le coup suivant et son côté.
Poses.arme = 0
Poses.prochain = "fauche"
Poses.sens = 1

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

-- Lance un coup de lame. nom : un des coups de COUPS. sens = 1 : de droite à gauche, -1 : l'inverse.
function Poses.frapper(perso: Model?, nom: string, sens: number)
	local p = Poses.de(perso)
	if p then
		p.attaque = { t = 0, nom = nom, sens = sens, depart = nil }
	end
end
function Poses.recharger(perso: Model?)
	local p = Poses.de(perso)
	if p then
		p.recharge = CF_.TempsRechange
	end
end

local DEG = math.pi / 180
-- Les coups de lame. Chaque coup passe par quatre poses : l'élan, l'impact, la suite et la fin tenue.
-- Bras : V(inclinaison du geste, direction, hauteur). Direction : 0 = sur le côté, 90 = devant, 180 = côté opposé,
-- négatif = derrière. Hauteur : 90 = à l'horizontale, plus = levé, moins = baissé.
-- Mains : -20 = lame en travers du bras, -80 = lame dans l'axe du bras.
type Coup = { elan: Pose, impact: Pose, suite: Pose, vrille: Vector3?, miroir: boolean? }
local function coup(p: Pose): Pose
	local r: Pose = {}
	for nom, a in p do
		r[nom] = a * DEG
	end
	return r
end
local COUPS: { [string]: Coup } = {
	-- 1. La fauche : les deux lames partent de derrière l'épaule et traversent à l'horizontale.
	fauche = {
		elan = coup({ bas = V(0, -14, 0), haut = V(4, -58, 0), tete = V(0, 44, 0), brasD = V(-8, -74, 96), avantD = V(38, 0, 0), mainD = V(-26, 0, 0), brasG = V(10, -128, -96), avantG = V(62, 0, 0), mainG = V(-30, 0, 0), cuisseD = V(-22, 0, 8), tibiaD = V(-34, 0, 0), cuisseG = V(34, 0, -8), tibiaG = V(-70, 0, 0) }),
		impact = coup({ bas = V(0, 8, 0), haut = V(-10, 26, 0), tete = V(6, -14, 0), brasD = V(-4, 62, 90), avantD = V(4, 0, 0), mainD = V(-82, 0, 0), brasG = V(4, -8, -90), avantG = V(6, 0, 0), mainG = V(-82, 0, 0), cuisseD = V(16, 0, 10), tibiaD = V(-46, 0, 0), cuisseG = V(2, 0, -14), tibiaG = V(-40, 0, 0) }),
		suite = coup({ bas = V(0, 18, 0), haut = V(-14, 62, 0), tete = V(6, -44, 0), brasD = V(6, 134, 78), avantD = V(34, 0, 0), mainD = V(-64, 0, 0), brasG = V(-6, 62, -78), avantG = V(10, 0, 0), mainG = V(-70, 0, 0), cuisseD = V(38, 0, 8), tibiaD = V(-64, 0, 0), cuisseG = V(-20, 0, -12), tibiaG = V(-24, 0, 0) }),
	},
	-- 2. La remontée : de la hanche opposée jusqu'au-dessus de l'épaule, en diagonale.
	remontee = {
		elan = coup({ bas = V(0, 16, 0), haut = V(-26, 54, 0), tete = V(20, -38, 0), brasD = V(14, 138, 44), avantD = V(30, 0, 0), mainD = V(-34, 0, 0), brasG = V(-10, 66, -44), avantG = V(24, 0, 0), mainG = V(-34, 0, 0), cuisseD = V(48, 0, 6), tibiaD = V(-82, 0, 0), cuisseG = V(20, 0, -8), tibiaG = V(-60, 0, 0) }),
		impact = coup({ bas = V(0, -6, 0), haut = V(2, -14, 0), tete = V(4, 10, 0), brasD = V(6, 46, 96), avantD = V(4, 0, 0), mainD = V(-84, 0, 0), brasG = V(6, -70, -96), avantG = V(6, 0, 0), mainG = V(-84, 0, 0), cuisseD = V(4, 0, 10), tibiaD = V(-36, 0, 0), cuisseG = V(24, 0, -10), tibiaG = V(-54, 0, 0) }),
		suite = coup({ bas = V(0, -18, 0), haut = V(20, -52, 0), tete = V(-6, 40, 0), brasD = V(0, -34, 142), avantD = V(22, 0, 0), mainD = V(-66, 0, 0), brasG = V(0, -122, -146), avantG = V(40, 0, 0), mainG = V(-60, 0, 0), cuisseD = V(-26, 0, 10), tibiaD = V(-20, 0, 0), cuisseG = V(30, 0, -8), tibiaG = V(-62, 0, 0) }),
	},
	-- 3. La croix : les lames s'ouvrent en haut, puis se croisent devant et finissent aux hanches.
	croix = {
		elan = coup({ haut = V(26, 0, 0), tete = V(-10, 0, 0), brasD = V(0, -26, 152), avantD = V(58, 0, 0), mainD = V(-18, 0, 0), brasG = V(0, 26, -152), avantG = V(58, 0, 0), mainG = V(-18, 0, 0), cuisseD = V(62, 0, 14), tibiaD = V(-98, 0, 0), cuisseG = V(62, 0, -14), tibiaG = V(-98, 0, 0) }),
		impact = coup({ haut = V(-16, 0, 0), tete = V(12, 0, 0), brasD = V(0, 104, 84), avantD = V(8, 0, 0), mainD = V(-78, 0, 0), brasG = V(0, -104, -84), avantG = V(8, 0, 0), mainG = V(-78, 0, 0), cuisseD = V(10, 0, 10), tibiaD = V(-38, 0, 0), cuisseG = V(10, 0, -10), tibiaG = V(-38, 0, 0) }),
		suite = coup({ haut = V(-34, 0, 0), tete = V(26, 0, 0), brasD = V(0, 146, 40), avantD = V(20, 0, 0), mainD = V(-70, 0, 0), brasG = V(0, -146, -40), avantG = V(20, 0, 0), mainG = V(-70, 0, 0), cuisseD = V(-26, 0, 12), tibiaD = V(-30, 0, 0), cuisseG = V(-14, 0, -12), tibiaG = V(-44, 0, 0) }),
		miroir = false,
	},
	-- 4. La vrille : le corps se resserre et tourne sur lui-même, les lames sortent à la fin du tour.
	vrille = {
		elan = coup({ haut = V(-14, -34, 0), tete = V(10, 26, 0), brasD = V(20, 108, 40), avantD = V(96, 0, 0), mainD = V(-40, 0, 0), brasG = V(20, -108, -40), avantG = V(96, 0, 0), mainG = V(-40, 0, 0), cuisseD = V(46, 0, 4), tibiaD = V(-96, 0, 0), cuisseG = V(58, 0, -4), tibiaG = V(-104, 0, 0) }),
		impact = coup({ haut = V(-4, 22, 0), tete = V(4, -12, 0), brasD = V(0, 34, 92), avantD = V(4, 0, 0), mainD = V(-84, 0, 0), brasG = V(0, 24, -92), avantG = V(4, 0, 0), mainG = V(-84, 0, 0), cuisseD = V(-8, 0, 16), tibiaD = V(-24, 0, 0), cuisseG = V(12, 0, -16), tibiaG = V(-40, 0, 0) }),
		suite = coup({ haut = V(-8, 56, 0), tete = V(6, -40, 0), brasD = V(0, 112, 84), avantD = V(24, 0, 0), mainD = V(-70, 0, 0), brasG = V(0, 74, -82), avantG = V(10, 0, 0), mainG = V(-74, 0, 0), cuisseD = V(28, 0, 14), tibiaD = V(-52, 0, 0), cuisseG = V(-22, 0, -14), tibiaG = V(-26, 0, 0) }),
		vrille = V(0, 2 * math.pi, 0),
	},
	-- 5. Le marteau : tout le corps se cambre, puis les deux lames tombent ensemble.
	marteau = {
		elan = coup({ haut = V(40, 0, 0), tete = V(-26, 0, 0), brasD = V(196, 0, 14), avantD = V(74, 0, 0), mainD = V(-8, 0, 0), brasG = V(196, 0, -14), avantG = V(74, 0, 0), mainG = V(-8, 0, 0), cuisseD = V(-40, 0, 6), tibiaD = V(-84, 0, 0), cuisseG = V(-22, 0, -6), tibiaG = V(-96, 0, 0) }),
		impact = coup({ haut = V(-22, 0, 0), tete = V(20, 0, 0), brasD = V(84, 0, -4), avantD = V(4, 0, 0), mainD = V(-74, 0, 0), brasG = V(84, 0, 4), avantG = V(4, 0, 0), mainG = V(-74, 0, 0), cuisseD = V(28, 0, 8), tibiaD = V(-40, 0, 0), cuisseG = V(40, 0, -8), tibiaG = V(-56, 0, 0) }),
		suite = coup({ haut = V(-52, 0, 0), tete = V(40, 0, 0), brasD = V(20, 0, 2), avantD = V(12, 0, 0), mainD = V(-84, 0, 0), brasG = V(20, 0, -2), avantG = V(12, 0, 0), mainG = V(-84, 0, 0), cuisseD = V(66, 0, 8), tibiaD = V(-78, 0, 0), cuisseG = V(78, 0, -8), tibiaG = V(-92, 0, 0) }),
		miroir = false,
	},
}
Poses.Coups = COUPS
local T_ELAN, T_IMPACT, T_SUITE, T_TENU, DUREE_COUP = 0.045, 0.115, 0.215, 0.33, 0.52
local MEMBRES_COUP = { "bas", "haut", "tete", "brasD", "avantD", "mainD", "brasG", "avantG", "mainG", "cuisseD", "tibiaD", "cuisseG", "tibiaG" }
-- Le buste part le premier, les bras suivent, les mains claquent en dernier.
local AVANCE: { [string]: number } = { bas = 0.028, haut = 0.022, tete = 0.01, cuisseD = 0.012, cuisseG = 0.012, avantD = -0.006, avantG = -0.006, mainD = -0.014, mainG = -0.014 }

-- L'articulation d'un coup, retournée quand il part de l'autre côté.
local function lire(p: Pose, nom: string, miroir: boolean): Vector3
	if not miroir then
		return p[nom] or Vector3.zero
	end
	local fin = string.sub(nom, -1)
	local n = if fin == "D" then string.sub(nom, 1, -2) .. "G" elseif fin == "G" then string.sub(nom, 1, -2) .. "D" else nom
	local a = p[n] or Vector3.zero
	return V(a.X, -a.Y, -a.Z)
end

local function poserCoup(a: any, avant: (string) -> Vector3, sortie: Pose): number
	local c = COUPS[a.nom] or COUPS.fauche
	local miroir = a.sens < 0 and c.miroir ~= false
	if not a.depart then
		a.depart = {}
		for _, n in MEMBRES_COUP do
			a.depart[n] = avant(n)
		end
	end
	for _, n in MEMBRES_COUP do
		local t = a.t + (AVANCE[n] or 0)
		local elan, impact, suite = lire(c.elan, n, miroir), lire(c.impact, n, miroir), lire(c.suite, n, miroir)
		if t < T_ELAN then
			sortie[n] = (a.depart[n] :: Vector3):Lerp(elan, Maths.freine(math.clamp(t / T_ELAN, 0, 1)))
		elseif t < T_IMPACT then
			local u = (t - T_ELAN) / (T_IMPACT - T_ELAN)
			sortie[n] = elan:Lerp(impact, u * u) -- la vitesse monte jusqu'à l'impact
		elseif t < T_SUITE then
			sortie[n] = impact:Lerp(suite, Maths.freine((t - T_IMPACT) / (T_SUITE - T_IMPACT)))
		else
			-- Fin tenue : à peine un relâchement, pour que l'image se lise.
			sortie[n] = suite * (1 - 0.06 * Maths.plage(t, T_SUITE, DUREE_COUP))
		end
	end
	if c.vrille then
		-- Le tour se termine à l'impact : on coupe au bout de la rotation, pas pendant.
		local u = Maths.doux(math.clamp(a.t / (T_IMPACT + 0.02), 0, 1))
		sortie.bas = (sortie.bas or Vector3.zero) + (c.vrille :: Vector3) * (u - 1) * (if miroir then -1 else 1)
	end
	return 1 - Maths.doux(Maths.plage(a.t, T_TENU, DUREE_COUP))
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

type Entree = { mode: string, vitesse: Vector3, etat: string, pousse: boolean, debutGaz: number, forcee: string?, finForcee: number, regard: Vector3?, accroche: boolean, mur: boolean, arme: number?, coup: string?, sens: number?, fige: boolean? }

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
	-- Une nuque approche : les lames s'arment toutes seules, le coup part sans attendre.
	local arme = if self.recharge > 0 or e.mode ~= "air" or e.forcee then 0 else e.arme or 0
	self.arme = Maths.versNombre(self.arme or 0, arme, if arme > 0 then 9 else 6, dt)
	if self.arme > 0.01 and e.coup then
		local c = COUPS[e.coup]
		local miroir = (e.sens or 1) < 0 and c.miroir ~= false
		for _, n in MEMBRES_COUP do
			local jambe = string.sub(n, 1, 6) == "cuisse" or string.sub(n, 1, 5) == "tibia"
			if n ~= "tete" and n ~= "bas" then
				p[n] = (p[n] or Vector3.zero):Lerp(lire(c.elan, n, miroir), self.arme * (if jambe then 0.35 else 0.78))
			end
		end
	end
	local a = self.attaque
	if a then
		-- Sur un impact, le geste se fige avec l'image : le poids du coup se lit là.
		a.t += if e.fige and a.t > T_IMPACT - 0.03 then dt * 0.12 else dt
		if a.t >= DUREE_COUP then
			self.attaque = nil
		else
			local c: Pose = {}
			local k = poserCoup(a, function(n: string): Vector3
				return self.ressorts[n].valeur
			end, c)
			local direct: Pose = {}
			for n, x in c do
				direct[n] = if n == "bas" and COUPS[a.nom].vrille then x else (p[n] or Vector3.zero):Lerp(x, k)
			end
			self.direct = direct
			poidsHaut = math.max(poidsHaut, k)
		end
	end
	local coupe = a ~= nil and a.t > T_ELAN and a.t < T_SUITE + 0.02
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
				arme = Poses.arme, coup = Poses.prochain, sens = Poses.sens, fige = Vol.ralenti > 0,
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
