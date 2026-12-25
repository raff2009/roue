--!strict
-- La lumière de chaque map et tout ce qui y vit : fumées, torches, moulins, linge, cascades, cloche,
-- traits de vitesse. Rien ici ne change le jeu : ce ne sont que des images et des sons.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Reseau = require(Vertige.Commun.Reseau)
local Maths = require(Vertige.Commun.Maths)
local Contexte = require(script.Parent.Contexte)
local Camera = require(script.Parent.Camera)
local Effets = require(script.Parent.Effets)
local Sons = require(script.Parent.Sons)
local Details = require(script.Parent.Details)
local Ambiance = {}
local V = Vector3.new
local rgb = Color3.fromRGB

local function objet(classe: string, nom: string, parent: Instance): any
	local deja = parent:FindFirstChild(nom)
	if deja then
		return deja
	end
	local o: any = Instance.new(classe :: any)
	o.Name = nom
	o.Parent = parent
	return o
end
local air = objet("Atmosphere", "Air", Lighting)
local ciel = objet("Sky", "Ciel", Lighting)
local halo = objet("BloomEffect", "Halo", Lighting)
local teinte = objet("ColorCorrectionEffect", "Teinte", Lighting)
local soleil = objet("SunRaysEffect", "Rayons", Lighting)
local flou = objet("DepthOfFieldEffect", "Flou", Lighting)
ciel.CelestialBodiesShown = true
ciel.StarCount = 4200
ciel.MoonAngularSize = 14
ciel.SunAngularSize = 13
flou.Enabled = false
Ambiance.flou = flou
Ambiance.nuit = false

function Ambiance.appliquer(a: any, nuit: boolean)
	Ambiance.actuelle = a
	Ambiance.nuit = nuit
	Lighting.ClockTime = a.heure
	Lighting.GeographicLatitude = a.latitude or 30
	Lighting.Brightness = a.brillance or 2.6
	Lighting.ExposureCompensation = a.exposition or 0
	Lighting.Ambient = if nuit then rgb(34, 38, 62) else rgb(70, 64, 80)
	Lighting.OutdoorAmbient = a.ambiant or if nuit then rgb(62, 70, 104) else rgb(116, 108, 116)
	Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = 1, 1
	air.Density, air.Offset = a.densite or 0.3, a.decalage or 0
	air.Color, air.Decay = a.brume or rgb(200, 196, 190), a.ciel or rgb(120, 116, 124)
	air.Glare, air.Haze = if nuit then 0.1 else 0.4, a.voile or 1
	teinte.TintColor = a.teinte or rgb(255, 255, 255)
	teinte.Contrast, teinte.Saturation = a.contraste or 0.05, a.saturation or 0
	halo.Intensity, halo.Size, halo.Threshold = if nuit then 0.9 else 0.45, 26, if nuit then 1.1 else 1.6
	soleil.Intensity, soleil.Spread = a.rayons or 0.05, 0.7
	local nuages = objet("Clouds", "Nuages", workspace.Terrain)
	nuages.Cover, nuages.Density = a.nuages or 0.62, 0.55
	nuages.Color = if nuit then rgb(80, 88, 116) else (a.brume or rgb(236, 230, 224))
	-- Fenêtres et lanternes s'allument le soir et la nuit.
	Ambiance.sombre = nuit or a.heure > 17 or a.heure < 6.5
	Details.eclairage(Ambiance.sombre)
	Ambiance.qualite()
	Ambiance.rallumer()
end
Ambiance.sombre = false

function Ambiance.qualite()
	local q = Contexte.options.qualite
	halo.Enabled = q ~= "basse"
	soleil.Enabled = q ~= "basse"
	Lighting.GlobalShadows = q ~= "basse"
end
Contexte.sur("options", Ambiance.qualite)

-------------------------------------------------------------- Objets vivants
local rotors: { [Instance]: { cf: CFrame, axe: CFrame, vitesse: number } } = {}
local barques: { [Instance]: CFrame } = {}
local lampes: { [BasePart]: { l: PointLight, e: ParticleEmitter?, phase: number } } = {}

local function suivre(tag: string, venu: (Instance) -> (), parti: ((Instance) -> ())?)
	CollectionService:GetInstanceAddedSignal(tag):Connect(venu)
	for _, i in CollectionService:GetTagged(tag) do
		task.spawn(venu, i)
	end
	if parti then
		CollectionService:GetInstanceRemovedSignal(tag):Connect(parti)
	end
end

local function allumer(x: any)
	local actif = Ambiance.sombre
	x.l.Enabled = actif
	if x.e then
		x.e.Enabled = actif
	end
end
function Ambiance.rallumer()
	for p, x in lampes do
		allumer(x)
		p.Transparency = if x.l.Enabled then 0 else 0.35
	end
end
local function lampe(i: Instance, flamme: boolean)
	if not i:IsA("BasePart") then
		return
	end
	local l = Instance.new("PointLight")
	l.Color = if flamme then rgb(255, 156, 74) else rgb(255, 208, 140)
	l.Range, l.Brightness, l.Shadows = if flamme then 44 else 34, if flamme then 2.4 else 1.4, false
	l.Parent = i
	local e: ParticleEmitter? = nil
	if flamme then
		local f = Effets.emetteur("flamme", 2, i)
		f.Rate = 16
		e = f
	end
	local x = { l = l, e = e, phase = math.random() * 9 }
	lampes[i] = x
	allumer(x)
end

function Ambiance.demarrer()
	suivre("Rotor", function(i)
		local axe = i:GetAttribute("Axe")
		if i:IsA("Model") and typeof(axe) == "CFrame" then
			rotors[i] = { cf = i:GetPivot(), axe = axe, vitesse = (i:GetAttribute("Vitesse") or 0.5) :: number }
		end
	end, function(i)
		rotors[i] = nil
	end)
	suivre("Torche", function(i)
		lampe(i, true)
	end, function(i)
		lampes[i :: BasePart] = nil
	end)
	suivre("Lampe", function(i)
		lampe(i, false)
	end, function(i)
		lampes[i :: BasePart] = nil
	end)
	suivre("Fumee", function(i)
		local e = Effets.emetteur("fumeeNoire", 0.8, i)
		e.Color = ColorSequence.new(rgb(196, 190, 186), rgb(226, 222, 218))
		e.Rate, e.Enabled = 2.2 * Contexte.qualite().particules, true
	end)
	-- Un feu de cheminée ou de forge
	suivre("Foyer", function(i)
		if i:IsA("BasePart") then
			local e = Effets.emetteur("flamme", 0.8, i)
			e.Rate, e.Enabled = 9, true
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Shadows = rgb(255, 150, 70), 22, 1.6, false
			l.Parent = i
		end
	end)
	-- Les barques se balancent sur l'eau.
	suivre("Barque", function(i)
		if i:IsA("Model") then
			barques[i] = i:GetPivot()
		end
	end, function(i)
		barques[i] = nil
	end)
	suivre("Cascade", function(i)
		if i:IsA("BasePart") then
			local e = Effets.emetteur("eau", 2.4, i)
			e.Rate, e.Enabled = 12, true
			e.EmissionDirection = Enum.NormalId.Bottom
		end
	end)
	local cloches: { BasePart } = {}
	suivre("Cloche", function(i)
		if i:IsA("BasePart") then
			table.insert(cloches, i)
		end
	end)
	-- La cloche sonne au début, puis de temps en temps.
	task.spawn(function()
		while true do
			task.wait(70)
			if Contexte.ecran == "jeu" then
				for _, c in cloches do
					if c.Parent then
						for k = 0, 2 do
							task.delay(k * 1.6, function()
								Sons.jouer("cloche", c.Position, 0.8)
							end)
						end
						break
					end
				end
			end
		end
	end)
	Reseau.Partie.OnClientEvent:Connect(function(nom: string, position: any, taille: any)
		if nom == "maison" then
			-- Une maison s'écroule : nuage, tuiles et poutres.
			local p: Vector3, t: Vector3 = position, taille
			Sons.jouer("maison_brisee", p, 1)
			Contexte.dire("tremble", p, 0.6, 360)
			for k = 1, 10 do
				local ici = p + V((math.random() - 0.5) * t.X, math.random() * t.Y, (math.random() - 0.5) * t.Z)
				Effets.souffle("poussiere", ici, 3, 3)
				Effets.gravats(ici, 2, 2.2, 36, if k % 3 == 0 then rgb(150, 74, 54) elseif k % 3 == 1 then rgb(206, 194, 172) else rgb(104, 74, 52), if k % 3 == 2 then Enum.Material.Wood else Enum.Material.Slate)
			end
		elseif nom == "porte" then
			local c = Contexte.carte
			if c and c.objectif then
				local q = V(c.objectif.X, c.hauteur(c.objectif.X, c.objectif.Z) + 12, c.objectif.Z)
				Effets.souffle("poussiere", q, 8, 3)
				Effets.gravats(q, 6, 1.6, 30, rgb(112, 82, 56), Enum.Material.Wood)
				Sons.jouer("coup_titan", q, 1, 0.7)
				Contexte.dire("tremble", q, 0.5, 400)
			end
		end
	end)
end

-- Traits de vitesse : fines lignes claires qui filent vers la caméra, seulement quand on va vite.
local porte = Instance.new("Part")
porte.Name = "Vitesse"
porte.Size = V(46, 30, 0.2)
porte.Transparency = 1
porte.Anchored = true
porte.CanCollide, porte.CanQuery, porte.CanTouch = false, false, false
porte.Parent = Effets.dossier
local traits = Instance.new("ParticleEmitter")
traits.Name = "Traits"
traits.Texture = "rbxasset://textures/particles/sparkles_main.dds"
traits.Orientation = Enum.ParticleOrientation.VelocityParallel
traits.Size = NumberSequence.new(1.1)
traits.Squash = NumberSequence.new(2.6)
traits.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.72), NumberSequenceKeypoint.new(1, 1) })
traits.Color = ColorSequence.new(rgb(240, 244, 250))
traits.LightEmission = 0.4
traits.LightInfluence = 0.5
traits.Lifetime = NumberRange.new(0.18, 0.3)
traits.Speed = NumberRange.new(190, 260)
traits.EmissionDirection = Enum.NormalId.Back
traits.SpreadAngle = Vector2.new(0, 0)
traits.LockedToPart = true
traits.Rate = 0
traits.Parent = porte

local cumul = 0
function Ambiance.avancer(dt: number)
	local t = os.clock()
	local cam = workspace.CurrentCamera
	local oeil = if cam then cam.CFrame.Position else Vector3.zero
	for i, r in rotors do
		if (r.axe.Position - oeil).Magnitude < 1400 then
			local tour = r.axe * CFrame.Angles(0, 0, t * r.vitesse) * r.axe:Inverse();
			(i :: Model):PivotTo(tour * r.cf)
		end
	end
	cumul += dt
	if cumul > 1 / 30 then
		cumul = 0
		for i, cf in barques do
			if (cf.Position - oeil).Magnitude < 420 then
				local ph = cf.X * 0.7
				(i :: Model):PivotTo(cf * CFrame.new(0, math.sin(t * 1.1 + ph) * 0.2, 0) * CFrame.Angles(math.sin(t * 0.9 + ph) * 0.028, 0, math.sin(t * 1.3 + ph) * 0.042))
			end
		end
		for p, x in lampes do
			if x.e and x.l.Enabled and (p.Position - oeil).Magnitude < 420 then
				x.l.Brightness = 2.2 + math.sin(t * 9 + x.phase) * 0.3 + math.sin(t * 17 + x.phase) * 0.2
			end
		end
	end
	if cam then
		local v = if Contexte.enJeu() and not Contexte.forme and not Contexte.enScene then Camera.vitesse.Magnitude else 0
		porte.CFrame = cam.CFrame * CFrame.new(0, 0, -44)
		traits.Rate = 90 * Maths.plage(v, 95, 210)
	end
end

-- Assombrit l'image un court instant, pour passer d'un écran à l'autre.
function Ambiance.voiler(duree: number)
	teinte.Brightness = -1
	TweenService:Create(teinte, TweenInfo.new(duree, Enum.EasingStyle.Sine), { Brightness = 0 }):Play()
end

return Ambiance
