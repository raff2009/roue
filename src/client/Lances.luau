--!strict
-- Les lances vues par les joueurs : vol en vrille avec sa flamme, impact, puis l'explosion une seconde après.
-- Le serveur décide de tout ; ici on ne fait que montrer.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.Combat)
local Harnais = require(Vertige.Commun.Harnais)
local Contexte = require(script.Parent.Contexte)
local RenduTitans = require(script.Parent.RenduTitans)
local Effets = require(script.Parent.Effets)
local Sons = require(script.Parent.Sons)
local Lances = {}
local V = Vector3.new
local rgb = Color3.fromRGB

type Vue = { m: Model, base: Part, p: Vector3, v: Vector3, tour: number, plante: any?, bip: number, meche: boolean, feu: ParticleEmitter, fumee: ParticleEmitter, fin: number }
local vues: { [number]: Vue } = {}
local reserve: { any } = {}

local function modele(): any
	local r = table.remove(reserve)
	if r then
		r.m.Parent = Effets.dossier
		return r
	end
	local m = Instance.new("Model")
	m.Name = "Lance"
	local base = Instance.new("Part")
	base.Size, base.Transparency, base.Anchored = V(0.2, 0.2, 0.2), 1, true
	base.CanCollide, base.CanQuery, base.CanTouch = false, false, false
	base.Parent = m
	Harnais.lance(m, base, CFrame.identity, Harnais.Origine)
	local arriere = Instance.new("Attachment")
	arriere.CFrame = CFrame.new(0, 0, 2) * CFrame.Angles(math.pi / 2, 0, 0)
	arriere.Parent = base
	local feu, fumee = Effets.emetteur("flamme", 0.8, arriere), Effets.emetteur("gaz", 1.4, arriere)
	feu.Rate, fumee.Rate = 60, 46
	fumee.Color = ColorSequence.new(rgb(206, 200, 194), rgb(120, 116, 112))
	fumee.Lifetime = NumberRange.new(0.6, 1.1)
	local lum = Instance.new("PointLight")
	lum.Color, lum.Range, lum.Brightness, lum.Shadows = rgb(255, 170, 90), 16, 3, false
	lum.Parent = base
	m.Parent = Effets.dossier
	return { m = m, base = base, feu = feu, fumee = fumee }
end
local function ranger(id: number)
	local x = vues[id]
	if x then
		vues[id] = nil
		x.feu.Enabled, x.fumee.Enabled = false, false
		x.m.Parent = nil
		if #reserve < 8 then
			table.insert(reserve, x)
		else
			x.m:Destroy()
		end
	end
end

function Lances.voler(id: number, origine: Vector3, v: Vector3)
	ranger(id)
	local x: any = modele()
	x.p, x.v, x.tour, x.plante, x.bip, x.meche, x.fin = origine, v, 0, nil, 0, false, os.clock() + 6
	x.feu.Enabled, x.fumee.Enabled = true, true
	x.base.CFrame = CFrame.lookAt(origine, origine + v)
	vues[id] = x
	Effets.souffle("gaz", origine, 14, 1.5, -v)
	Effets.souffle("flamme", origine, 10, 1, -v)
	Effets.tir(origine, v.Unit, 2) -- une grande flamme sort du tube
	Sons.jouer("lance_part", origine, 1)
	Sons.jouer("lance_vol", x.base, 1)
end

function Lances.planter(id: number, point: Vector3, dir: Vector3, titan: number?, os_: number?, ancre: Vector3?)
	local x = vues[id]
	if not x then
		Lances.voler(id, point, dir * 10)
		x = vues[id]
	end
	x.plante = { point = point, dir = dir, titan = titan, os = os_, ancre = ancre, debut = os.clock(), rot = nil }
	x.feu.Enabled, x.fumee.Enabled = false, false
	x.fin = os.clock() + C.DelaiExplosion + 1.5
	Effets.souffle(if titan then "vapeur" else "etincelle", point, if titan then 5 else 16, 1, -dir)
	Effets.gravats(point, 3, 0.3, 20, rgb(150, 144, 136), Enum.Material.Slate)
	Sons.jouer("lance_plante", point, 1)
end

function Lances.exploser(id: number, point: Vector3)
	ranger(id)
	local flashs = Contexte.options.flashs == true
	-- 1. Contact : une boule orange qui gonfle d'un coup. 2. Onde et flammes. 3. Fumée qui reste.
	local b = Effets.piece(V(4, 4, 4), CFrame.new(point), rgb(255, 214, 140), Enum.Material.Neon, if flashs then 0.5 else 0.05)
	b.Shape = Enum.PartType.Ball
	TweenService:Create(b, TweenInfo.new(0.26, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = V(1, 1, 1) * C.RayonExplosion * 1.15, Color = rgb(255, 120, 40), Transparency = 1 }):Play()
	local lum = Instance.new("PointLight")
	lum.Color, lum.Range, lum.Brightness, lum.Shadows = rgb(255, 150, 70), 60, if flashs then 2 else 9, false
	lum.Parent = b
	TweenService:Create(lum, TweenInfo.new(0.4), { Brightness = 0 }):Play()
	task.delay(0.45, function()
		b:Destroy()
	end)
	Effets.souffle("eclat", point, 26, 2.5)
	Effets.souffle("flamme", point, 30, 5)
	Effets.souffle("etincelle", point, 34, 3)
	Effets.souffle("fumeeNoire", point, 12, 1.6)
	Effets.souffle("vapeur", point, 10, 3)
	Effets.onde(point, C.RayonExplosion, rgb(255, 190, 130), 0.4)
	Effets.gravats(point, 12, 0.9, 44, rgb(120, 112, 104))
	Contexte.dire("tremble", point, 1.1, 260)
	Sons.jouer("lance_explose", point, 1)
end

function Lances.demarrer()
	RunService.PreRender:Connect(function(dt: number)
		local t = os.clock()
		for id, x in vues do
			local q = x.plante
			if q then
				local p, dir = q.point, q.dir
				local ti = q.titan and RenduTitans.liste[q.titan]
				if ti and q.os and q.ancre then
					-- Elle reste plantée dans le titan et bouge avec lui.
					local os_ = ti.corps.monde[q.os]
					q.rot = q.rot or os_.Rotation:Inverse() * CFrame.lookAt(Vector3.zero, dir)
					p = os_ * q.ancre
					dir = (os_.Rotation * q.rot).LookVector
				end
				local u = (t - q.debut) / C.DelaiExplosion
				x.base.CFrame = CFrame.lookAt(p - dir * 2.2, p) * CFrame.new(math.sin(t * 90) * 0.05 * u, 0, 0)
				-- La mèche siffle, ses étincelles sont de plus en plus serrées.
				if t > x.bip then
					x.bip = t + math.max(0.06, 0.26 * (1 - u))
					Effets.souffle("etincelle", x.base.Position - dir * 1.6, 3, 0.5, -dir)
					if not x.meche then
						x.meche = true
						Sons.jouer("lance_meche", x.base, 1)
					end
				end
			else
				x.v -= V(0, C.ChuteLance * dt, 0)
				x.p += x.v * dt
				x.tour += dt * 16
				x.base.CFrame = CFrame.lookAt(x.p, x.p + x.v) * CFrame.Angles(0, 0, x.tour)
			end
			if t > x.fin then
				ranger(id)
			end
		end
	end)
	Contexte.sur("ecran", function(nom: string)
		if nom ~= "jeu" then
			for id in table.clone(vues) do
				ranger(id)
			end
		end
	end)
end

return Lances
