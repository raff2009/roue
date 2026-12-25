--!strict
-- L'avatar du joueur, habillé et équipé, pour l'accueil et les aperçus. Il n'est chargé qu'une fois.
local Players = game:GetService("Players")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Tenues = require(Vertige.Commun.Tenues)
local Contexte = require(script.Parent.Contexte)
local Parures = require(script.Parent.Parures)
local Soldat = {}
local A, rad = CFrame.Angles, math.rad

export type Pose = { [string]: { number } }
Soldat.VOL = {
	Root = { -52, 0, 0 }, Waist = { 8, 0, 0 }, Neck = { 38, 0, 0 },
	RightShoulder = { -28, 0, 34 }, LeftShoulder = { -36, 0, -30 }, RightElbow = { 26, 0, 0 }, LeftElbow = { 18, 0, 0 },
	RightHip = { 46, 0, 6 }, LeftHip = { 8, 0, -4 }, RightKnee = { -78, 0, 0 }, LeftKnee = { -42, 0, 0 }, RightAnkle = { -20, 0, 0 }, LeftAnkle = { -28, 0, 0 },
} :: Pose
Soldat.DEBOUT = { -- un pied sur le muret, prêt à sauter
	Root = { -8, 0, 0 }, Waist = { -6, 14, 0 }, Neck = { 12, -14, 0 },
	RightShoulder = { -30, 0, 34 }, LeftShoulder = { 18, 0, -16 }, RightElbow = { 22, 0, 0 }, LeftElbow = { 30, 0, 0 },
	RightHip = { -10, 0, 8 }, LeftHip = { 34, 0, -8 }, RightKnee = { -8, 0, 0 }, LeftKnee = { -40, 0, 0 }, LeftAnkle = { 8, 0, 0 },
} :: Pose
Soldat.POSE = { -- pour les aperçus : droit, une lame basse, l'autre en avant
	Waist = { 0, -8, 0 }, Neck = { 0, 8, 0 },
	RightShoulder = { -14, 0, 20 }, LeftShoulder = { 30, 0, -14 }, RightElbow = { 12, 0, 0 }, LeftElbow = { 46, 0, 0 },
	RightHip = { 0, 0, 7 }, LeftHip = { 10, 0, -7 }, RightKnee = { -4, 0, 0 }, LeftKnee = { -14, 0, 0 },
} :: Pose
Soldat.HEROS = { -- solide, les lames basses de chaque côté, le regard au loin
	Waist = { 2, -9, 0 }, Neck = { -2, 12, 0 },
	RightShoulder = { -10, 0, 17 }, LeftShoulder = { 2, 0, -19 }, RightElbow = { 16, 0, 0 }, LeftElbow = { 26, 0, 0 }, RightWrist = { -62, 0, -8 }, LeftWrist = { -70, 0, 10 },
	RightHip = { -5, 0, 9 }, LeftHip = { 10, 0, -9 }, RightKnee = { -3, 0, 0 }, LeftKnee = { -13, 0, 0 },
} :: Pose
Soldat.REPOS = { -- bras le long du corps, sans lames
	RightShoulder = { 4, 0, 9 }, LeftShoulder = { 4, 0, -9 }, RightElbow = { 10, 0, 0 }, LeftElbow = { 10, 0, 0 }, RightHip = { 0, 0, 3 }, LeftHip = { 0, 0, -3 },
} :: Pose

function Soldat.poser(perso: Model, pose: Pose)
	for _, j in perso:GetDescendants() do
		if j:IsA("Motor6D") then
			local a = pose[j.Name]
			if a then
				j.C0 *= A(rad(a[1]), rad(a[2]), rad(a[3]))
			end
		end
	end
end

local brut: Model? = nil
local enCours = false
-- L'avatar nu de tout équipement. Attend un instant la première fois.
function Soldat.brut(): Model?
	while enCours do
		task.wait()
	end
	if not brut then
		enCours = true
		local ok, m = pcall(function(): Model
			return Players:CreateHumanoidModelFromUserIdAsync(math.max(1, Contexte.joueur.UserId))
		end)
		if not ok then
			ok, m = pcall(function(): Model
				return Players:CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
			end)
		end
		if ok and m then
			for _, d in m:GetDescendants() do
				if d:IsA("BaseScript") then
					d:Destroy()
				elseif d:IsA("BasePart") then
					d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
				end
			end
			local h = m:FindFirstChildOfClass("Humanoid")
			if h then
				h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
				h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
				h.EvaluateStateMachine = false
			end
			brut = m
		end
		enCours = false
	end
	local c = brut and brut:Clone()
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if r and r:IsA("BasePart") then
		r.Anchored = true
	end
	return c
end

-- L'avatar équipé. Sans « equipe », on prend ce que porte le joueur.
function Soldat.equipe(equipe: { [string]: string }?): Model?
	local m = Soldat.brut()
	if m then
		local e: any = equipe or (Contexte.profil and Contexte.profil.equipe) or {}
		Tenues.equiper(m, e.skin_sac ~= nil)
		Parures.poser(m, e)
	end
	return m
end

-- Les pans de la cape.
function Soldat.pans(perso: Model): { Motor6D }
	local r = {}
	for _, j in perso:GetDescendants() do
		if j:IsA("Motor6D") and j.Name == "Pan" then
			table.insert(r, j)
		end
	end
	return r
end
-- Elle pend, et bouge à peine quand il respire.
function Soldat.cape(pans: { Motor6D }, t: number, force: number, phase: number?)
	for i, j in pans do
		j.Transform = A(force * (0.3 + 0.05 * math.sin(t * 1.6 - i * 0.5 + (phase or 0))) * (if i == 1 then 1 else 0.3), 0, 0)
	end
end

return Soldat
