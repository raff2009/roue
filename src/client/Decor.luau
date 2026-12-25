--!strict
-- La scène 3D de l'accueil : un rempart sous l'orage, les titans derrière, des soldats en vol,
-- et le joueur debout au bord du mur. Construite chez le joueur, loin des maps.
local Players = game:GetService("Players")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local KitMap = require(Vertige.Maps.Kit) :: any
local Harnais = require(Vertige.Commun.Harnais)
local Maths = require(Vertige.Commun.Maths)
local Butin = require(Vertige.Config.Boutique)
local Contexte = require(script.Parent.Contexte)
local Ambiance = require(script.Parent.Ambiance)
local Corps = require(script.Parent.Corps) :: any
local Effets = require(script.Parent.Effets)
local Modeles = require(script.Parent.Modeles)
local Decor = {}
local V, CF, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local M = Enum.Material
local rad = math.rad
local ORIGINE = CF(9000, 260, 9000) -- loin de tout : aucune map ne s'y trouve
Decor.origine = ORIGINE

local AMBIANCE = {
	heure = 16.6, latitude = 20, brillance = 1.1, exposition = -0.15, densite = 0.5, decalage = 0.1, brume = rgb(96, 82, 82), ciel = rgb(44, 32, 34), voile = 2.4,
	teinte = rgb(255, 232, 226), contraste = 0.2, saturation = -0.16, rayons = 0, nuages = 0.94,
}
-- Les titans derrière le mur : modèle, taille, place des pieds, vers où ils regardent.
local TITANS: { { any } } = {
	{ "colossal", 620, V(66, -430, -530), -0.1 },
	{ "colossal", 560, V(205, -372, -430), 0.2 },
	{ "cuirasse", 330, V(-34, -222, -500), 0.02 },
	{ "assaillant", 330, V(-112, -214, -525), -0.16 },
	{ "feminin", 330, V(-212, -222, -500), -0.3 },
}
-- Soldats en vol : place, inclinaison, sens, ampleur du mouvement.
local VOLS: { { any } } = {
	{ V(-17, 11, -46), 0.35, 1, 5 },
	{ V(-6.5, 16, -64), 0.2, 1, 6 },
	{ V(7, 19, -88), 0.28, 1, 7 },
	{ V(-6, -11, -52), 0.3, 1, 4 },
	{ V(9.5, -12, -56), -0.3, -1, 5 },
	{ V(16.5, -8, -40), -0.35, -1, 4 },
}

local monde: Model? = nil
local corps: { any } = {}
local soldats: { any } = {}
local modele: Model? = nil -- l'avatar du joueur, avec son équipement
local enCours = false

local function tourner(perso: Model, angles: { [string]: { number } })
	for _, j in perso:GetDescendants() do
		if j:IsA("Motor6D") then
			local a = angles[j.Name]
			if a then
				j.C0 *= A(rad(a[1]), rad(a[2]), rad(a[3]))
			end
		end
	end
end
local VOL = {
	Root = { -52, 0, 0 }, Waist = { 8, 0, 0 }, Neck = { 38, 0, 0 },
	RightShoulder = { -28, 0, 34 }, LeftShoulder = { -36, 0, -30 }, RightElbow = { 26, 0, 0 }, LeftElbow = { 18, 0, 0 },
	RightHip = { 46, 0, 6 }, LeftHip = { 8, 0, -4 }, RightKnee = { -78, 0, 0 }, LeftKnee = { -42, 0, 0 }, RightAnkle = { -20, 0, 0 }, LeftAnkle = { -28, 0, 0 },
}
local DEBOUT = {
	Root = { -8, 0, 0 }, Waist = { -6, 14, 0 }, Neck = { 12, -14, 0 },
	RightShoulder = { -30, 0, 34 }, LeftShoulder = { 18, 0, -16 }, RightElbow = { 22, 0, 0 }, LeftElbow = { 30, 0, 0 },
	RightHip = { -10, 0, 8 }, LeftHip = { 34, 0, -8 }, RightKnee = { -8, 0, 0 }, LeftKnee = { -40, 0, 0 }, LeftAnkle = { 8, 0, 0 },
}

-- L'avatar du joueur équipé pour le vol. Prend un court instant la première fois.
function Decor.soldat(): Model?
	while enCours do
		task.wait()
	end
	if not modele then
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
			local cape = Contexte.profil and Contexte.profil.equipe.cape
			local objet = Butin.Objets[cape or "cape_suie"]
			Harnais.equiper(m, objet and objet.couleur or rgb(62, 62, 70))
			modele = m
		end
		enCours = false
	end
	local c = modele and modele:Clone()
	local r = c and c:FindFirstChild("HumanoidRootPart")
	if r and r:IsA("BasePart") then
		r.Anchored = true
	end
	return c
end
-- La cape ou l'avatar ont changé : on le refera au prochain accueil.
function Decor.oublier()
	if modele then
		modele:Destroy()
		modele = nil
	end
end
function Decor.debout(perso: Model)
	tourner(perso, DEBOUT)
end

-------------------------------------------------------------- Le rempart et les ruines
local ARC = { V(-420, 0, -430), V(-300, 0, -448), V(-170, 0, -440), V(-50, 0, -405), V(56, 0, -340), V(136, 0, -250), V(186, 0, -140), V(204, 0, -30), V(206, 0, 60) }
local PIERRE, PIERRE2, OMBRE = rgb(88, 84, 84), rgb(72, 68, 70), rgb(50, 47, 50)
-- Fausse perspective : le fond est construit plus petit et plus près. L'image est la même,
-- mais il y a moins d'ombres à calculer et les lumières des incendies l'éclairent vraiment.
local E = 0.34
local function loin(k: any, g: Instance, cf: CFrame, t: Vector3, m: Enum.Material, c: Color3, o: any?, coin: boolean?): BasePart
	local ou = ORIGINE * CF(cf.Position * E) * cf.Rotation
	return if coin then k:coin(g, ou, t * E, m, c, o) else k:bloc(g, ou, t * E, m, c, o)
end
local function mur(k: any)
	local g = k:dossier("Mur")
	for i = 1, #ARC - 1 do
		local a, b = ARC[i], ARC[i + 1]
		local d = b - a
		local L = d.Magnitude
		local base = CF((a + b) / 2, b) * A(0, math.pi / 2, 0) -- X : le long du mur, Z : épaisseur
		local o = base
		loin(k, g, o * CF(0, -78, 0), V(L + 6, 200, 30), M.Slate, PIERRE)
		loin(k, g, o * CF(0, 18, 0), V(L + 8, 5, 36), M.Slate, PIERRE2)
		loin(k, g, o * CF(0, -58, 0), V(L + 7, 4, 33), M.Slate, OMBRE)
		loin(k, g, o * CF(0, -112, 0), V(L + 7, 6, 36), M.Slate, OMBRE)
		local n = math.floor(L / 13)
		for j = 0, n - 1 do -- créneaux
			for _, z in { -15, 15 } do
				loin(k, g, o * CF(-L / 2 + (j + 0.5) * L / n, 25, z), V(7.4, 10 - (j * 7 % 3), 4.5), M.Slate, if j % 3 == 0 then PIERRE2 else PIERRE)
			end
		end
		for j = 0, math.floor(L / 34) do -- contreforts
			for _, z in { -17, 17 } do
				loin(k, g, o * CF(-L / 2 + j * 34 + 6, -70, z), V(6, 176, 7), M.Slate, PIERRE2)
			end
		end
		-- Une tour à chaque angle
		local t = CF(a) * A(0, math.atan2(-d.Z, d.X), 0)
		loin(k, g, t * CF(0, -58, 0), V(38, 200, 44), M.Slate, PIERRE2)
		loin(k, g, t * CF(0, 44, 0), V(42, 5, 48), M.Slate, OMBRE)
		for x = -2, 2 do
			for _, z in { -21, 21 } do
				loin(k, g, t * CF(x * 9, 50, z), V(5, 8, 4), M.Slate, PIERRE)
			end
		end
		for x = -1, 1, 2 do
			loin(k, g, t * CF(x * 9, 22, 22.4), V(3, 11, 1), M.Slate, rgb(20, 18, 20))
			loin(k, g, t * CF(x * 9, 22, -22.4), V(3, 11, 1), M.Slate, rgb(20, 18, 20))
		end
	end
end
local function ruines(k: any): { BasePart }
	local g = k:dossier("Ruines")
	loin(k, g, CF(0, -104, -200), V(1400, 8, 900), M.Ground, rgb(46, 38, 36))
	local foyers = {}
	local function h(): number
		return Maths.tirer(k.h)
	end
	for i = 1, 46 do
		local x = -330 + (i * 97) % 520 + h() * 20
		local z = -330 + (i * 61) % 250 + h() * 16
		local cf = CF(x, -100, z) * A(0, h() * 6, 0)
		local l, p, haut = 26 + h() * 16, 22 + h() * 10, 22 + h() * 26
		loin(k, g, cf * CF(0, haut / 2, 0), V(l, haut, p), M.Slate, rgb(58, 52, 52):Lerp(rgb(80, 66, 60), h()))
		if h() > 0.35 then
			for _, s in { -1, 1 } do
				loin(k, g, cf * CF(0, haut + 6, s * p / 4) * A(0, if s == 1 then 0 else math.pi, 0), V(l + 3, 12, p / 2 + 1), M.Slate, rgb(62, 34, 32), nil, true)
			end
		else -- toit effondré
			for j = 1, 3 do
				loin(k, g, cf * CF(-l / 3 + j * l / 5, haut + 2, 0) * A(h() * 0.7 - 0.3, 0, h() * 0.8 - 0.4), V(1.6, 1.6, p * 1.1), M.Wood, rgb(34, 26, 24))
			end
		end
		if i % 4 == 0 then
			table.insert(foyers, loin(k, g, cf * CF(0, haut * 0.7, 0), V(l * 0.7, 2, p * 0.7), M.Neon, rgb(255, 96, 34), { a = 0.35, coll = false, ombre = false }))
		end
	end
	-- Grand éboulis en feu à droite, au premier plan
	for i = 1, 26 do
		local t = 6 + h() * 14
		loin(k, g, CF(66 + h() * 70, -46 + h() * 16 - i * 0.5, -70 - h() * 90) * A(h() * 3, h() * 3, h() * 3), V(t, t * 0.7, t * 0.8), M.Slate, rgb(46, 42, 44))
	end
	for i = 0, 3 do
		table.insert(foyers, loin(k, g, CF(76 + i * 17, -34 + i * 3, -96 - i * 14), V(12, 3, 12), M.Neon, rgb(255, 104, 38), { a = 0.3, coll = false, ombre = false }))
	end
	-- Le bord où se tient le joueur
	k:bloc(g, ORIGINE * CF(-7.2, -11.6, -17), V(13, 8, 9), M.Slate, rgb(70, 66, 68))
	k:bloc(g, ORIGINE * CF(-7.2, -7.5, -17), V(14, 0.8, 10), M.Slate, rgb(86, 82, 84))
	k:bloc(g, ORIGINE * CF(-14.4, -6.4, -20.4), V(3, 3.4, 3), M.Slate, rgb(78, 74, 76))
	return foyers
end

local function cable(k: any, depart: Attachment, vers: Vector3)
	local p = k:bloc(nil, ORIGINE * CF(vers), V(0.4, 0.4, 0.4), M.Metal, OMBRE, { coll = false, a = 1 })
	local fin = Instance.new("Attachment")
	fin.Parent = p
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1 = depart, fin
	b.Width0, b.Width1 = 0.16, 0.16
	b.FaceCamera = true
	b.Color = ColorSequence.new(rgb(24, 24, 28))
	b.LightInfluence = 1
	b.Segments = 1
	b.Parent = p
end

function Decor.montrer()
	if monde then
		return
	end
	local k = KitMap.nouveau("Accueil", 11)
	monde = k.racine
	mur(k)
	local foyers = ruines(k)
	k.racine.Parent = workspace
	Ambiance.appliquer(AMBIANCE, false)
	for i, f in foyers do
		local e = Effets.emetteur("flamme", 2, f)
		e.Rate, e.Enabled = 9, true
		if i % 2 == 0 then
			local s = Effets.emetteur("fumeeNoire", 1.5, f)
			s.Color = ColorSequence.new(rgb(38, 32, 32), rgb(74, 66, 66))
			s.Rate, s.Enabled = 2.4, true
			s.Lifetime = NumberRange.new(6, 10)
			s:Emit(6)
		end
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = rgb(255, 110, 44), 36, 2.4, false
		l.Parent = f
	end
	-- Braises poussées par le vent devant la caméra
	local vent = k:bloc(nil, ORIGINE * CF(14, -14, -30), V(60, 2, 24), M.SmoothPlastic, OMBRE, { a = 1, coll = false, ombre = false })
	local b = Effets.emetteur("braise", 1, vent)
	b.Rate, b.Enabled = 26, true
	b.Lifetime = NumberRange.new(4, 7)
	b.Acceleration = V(-2.4, 2.6, 0)
	b.LightInfluence = 0
	local derriere = k:bloc(nil, ORIGINE * CF(14, -26, -80), V(110, 2, 40), M.SmoothPlastic, OMBRE, { a = 1, coll = false, ombre = false })
	local c = Effets.emetteur("braise", 2, derriere)
	c.Rate, c.Enabled = 14, true
	c.Lifetime = NumberRange.new(6, 10)
	-- Lumière rouge des incendies sur les titans
	for _, p in { V(20, 40, -440), V(120, 60, -390), V(200, 50, -300), V(-60, 30, -450), V(-160, 30, -450) } do
		local s = k:bloc(nil, ORIGINE * CF(p * E), V(1, 1, 1), M.SmoothPlastic, OMBRE, { a = 1, coll = false, ombre = false })
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = rgb(255, 74, 40), 60, 1.8, false
		l.Parent = s
	end
	local moi = monde
	task.spawn(function()
		for _, t in TITANS do
			Modeles.preparer(t[1])
			if monde ~= moi then
				return
			end
			local racine = ORIGINE * CF(t[3] * E) * A(0, math.pi + t[4], 0)
			local x = Corps.nouveau(t[1], t[2] * E, #corps + 3, racine)
			x:teinter(rgb(214, 190, 186))
			table.insert(corps, { c = x, racine = racine })
		end
	end)
	task.spawn(function()
		local debout = Decor.soldat()
		if monde ~= moi or not debout then
			return
		end
		tourner(debout, DEBOUT)
		debout:PivotTo(ORIGINE * CF(-6.9, -4.05, -17) * A(0, rad(-14), 0))
		debout.Parent = k.racine
		table.insert(soldats, { m = debout, pans = Decor.pans(debout), fixe = true })
		for i, x in VOLS do
			if Contexte.options.qualite == "basse" and i > 3 then
				break
			end
			local s = Decor.soldat()
			if not s or monde ~= moi then
				return
			end
			tourner(s, VOL)
			s.Parent = k.racine
			local place, sens = x[1], x[3]
			table.insert(soldats, { m = s, pans = Decor.pans(s), place = place, roulis = x[2], sens = sens, ampleur = x[4], phase = i * 1.7 })
			local eq = s:FindFirstChild("Equipement")
			for _, bec in { "BecG", "BecD" } do
				local p = eq and eq:FindFirstChild(bec, true)
				local a = p and p:FindFirstChild("Cable")
				if a and a:IsA("Attachment") then
					cable(k, a, place + V(sens * 26 + (if bec == "BecG" then -5 else 5), 13 + i, -22))
				end
			end
			local jet = eq and eq:FindFirstChild("GazD", true)
			if jet then
				local g = Effets.emetteur("gaz", 1, jet)
				g.Rate, g.Enabled = 22, true
				g.EmissionDirection = Enum.NormalId.Back
			end
			task.wait()
		end
	end)
end

function Decor.pans(perso: Model): { Motor6D }
	local r = {}
	for _, j in perso:GetDescendants() do
		if j:IsA("Motor6D") and j.Name == "Pan" then
			table.insert(r, j)
		end
	end
	return r
end

function Decor.corps(): { any }
	return corps
end

function Decor.cacher()
	if not monde then
		return
	end
	for _, x in corps do
		x.c:detruire()
	end
	corps, soldats = {}, {}
	monde:Destroy()
	monde = nil
end

-- Caméra lente de l'accueil : elle respire et suit un peu la souris.
local decalage = Vector2.new()
function Decor.camera(dt: number, _cf: CFrame, _f: number): (CFrame, number)
	local t = os.clock()
	local but = Vector2.new()
	local cam = workspace.CurrentCamera
	if cam and Contexte.ecran == "menu" then
		local s = game:GetService("UserInputService"):GetMouseLocation()
		but = Vector2.new(s.X / math.max(1, cam.ViewportSize.X) - 0.5, s.Y / math.max(1, cam.ViewportSize.Y) - 0.5)
	end
	decalage = decalage:Lerp(but, 1 - math.exp(-2.5 * dt))
	local p = V(math.sin(t * 0.11) * 1.5 + decalage.X * 0.9, math.sin(t * 0.17) * 0.5 - decalage.Y * 0.5, math.sin(t * 0.07) * 1.2)
	return ORIGINE * CF(p) * A(rad(7.5) + math.sin(t * 0.13) * 0.006 - decalage.Y * 0.02, -p.X * 0.007 - decalage.X * 0.03, 0), 50
end

function Decor.avancer(dt: number)
	if not monde then
		return
	end
	local t = os.clock()
	for i, x in corps do
		-- Les titans respirent et suivent lentement un soldat du regard.
		local cible = ORIGINE * V(math.sin(t * 0.16 + i * 2) * 40, 8, -50)
		x.c:avancer(dt, x.racine, Vector3.zero, { cible = cible, rythme = 0.35 })
	end
	for _, s in soldats do
		if not s.fixe then
			local u = t * 0.5 + s.phase
			local d = V(math.sin(u) * s.ampleur * s.sens, math.sin(u * 1.7) * s.ampleur * 0.35, math.cos(u * 0.8) * s.ampleur * 0.5)
			s.m:PivotTo(ORIGINE * CF(s.place + d) * A(0, -s.sens * rad(62) + math.cos(u) * 0.12, 0) * A(math.cos(u * 1.7) * 0.12, 0, s.roulis * 0.6 + math.cos(u) * 0.14))
		end
		local force = if s.fixe then 0.34 else 0.62
		for i, j in s.pans do
			j.Transform = A(force * (0.5 + 0.28 * math.sin(t * 3.4 - i * 0.8 + (s.phase or 0))) * (if i == 1 then 1 else 0.6), math.sin(t * 2.3 - i * 0.7) * 0.07, 0)
		end
	end
end

return Decor
