--!strict
-- Particules, éclats, ondes de choc, éclairs, gravats. Tout est local et recyclé.
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Maths = require(Vertige.Commun.Maths)
local Contexte = require(script.Parent.Contexte)
local Effets = {}
local V = Vector3.new
local rgb = Color3.fromRGB
local FUMEE = "rbxasset://textures/particles/smoke_main.dds"
local ETINCELLE = "rbxasset://textures/particles/sparkles_main.dds"
local FEU = "rbxasset://textures/particles/fire_main.dds"

local dossier = Instance.new("Folder")
dossier.Name = "Effets"
dossier.Parent = workspace
Effets.dossier = dossier

local function suite(...: number): NumberSequence
	local p = { ... }
	local cles = {}
	for i = 1, #p, 2 do
		table.insert(cles, NumberSequenceKeypoint.new(p[i], p[i + 1]))
	end
	return NumberSequence.new(cles)
end
local function degrade(a: Color3, b: Color3): ColorSequence
	return ColorSequence.new(a, b)
end

-- Chaque sorte de particule, pour une échelle de 1.
type Sorte = { texture: string, taille: NumberSequence, transparence: NumberSequence, couleur: ColorSequence, vie: NumberRange, vitesse: NumberRange, angle: number, accel: Vector3?, frein: number?, lumiere: number?, eclat: number? }
local SORTES: { [string]: Sorte } = {
	poussiere = { texture = FUMEE, taille = suite(0, 2, 0.3, 6, 1, 11), transparence = suite(0, 0.75, 0.15, 0.55, 1, 1), couleur = degrade(rgb(178, 160, 134), rgb(150, 138, 122)), vie = NumberRange.new(1, 2.2), vitesse = NumberRange.new(8, 22), angle = 75, accel = V(0, 3, 0), frein = 2.4 },
	vapeur = { texture = FUMEE, taille = suite(0, 1.5, 0.4, 5, 1, 9), transparence = suite(0, 0.8, 0.2, 0.62, 1, 1), couleur = degrade(rgb(250, 246, 240), rgb(222, 220, 220)), vie = NumberRange.new(1.2, 2.6), vitesse = NumberRange.new(4, 14), angle = 40, accel = V(0, 12, 0), frein = 1.4, lumiere = 0.2 },
	gaz = { texture = FUMEE, taille = suite(0, 0.4, 0.3, 1.6, 1, 3.4), transparence = suite(0, 0.55, 0.3, 0.72, 1, 1), couleur = degrade(rgb(255, 255, 255), rgb(226, 232, 240)), vie = NumberRange.new(0.35, 0.7), vitesse = NumberRange.new(26, 44), angle = 9, frein = 3, lumiere = 0.5 },
	etincelle = { texture = ETINCELLE, taille = suite(0, 0.5, 1, 0), transparence = suite(0, 0, 0.7, 0.2, 1, 1), couleur = degrade(rgb(255, 236, 180), rgb(255, 150, 60)), vie = NumberRange.new(0.15, 0.45), vitesse = NumberRange.new(20, 60), angle = 60, accel = V(0, -90, 0), lumiere = 1, eclat = 4 },
	eclat = { texture = ETINCELLE, taille = suite(0, 1.4, 0.4, 0.8, 1, 0), transparence = suite(0, 0, 1, 1), couleur = degrade(rgb(255, 255, 255), rgb(255, 214, 160)), vie = NumberRange.new(0.12, 0.32), vitesse = NumberRange.new(30, 90), angle = 180, lumiere = 1, eclat = 5 },
	cristal = { texture = ETINCELLE, taille = suite(0, 0.9, 1, 0), transparence = suite(0, 0, 1, 1), couleur = degrade(rgb(210, 246, 255), rgb(110, 200, 240)), vie = NumberRange.new(0.3, 0.8), vitesse = NumberRange.new(14, 46), angle = 180, accel = V(0, -60, 0), lumiere = 0.9, eclat = 3 },
	braise = { texture = ETINCELLE, taille = suite(0, 0.35, 0.8, 0.25, 1, 0), transparence = suite(0, 0.1, 1, 1), couleur = degrade(rgb(255, 150, 70), rgb(220, 50, 30)), vie = NumberRange.new(1.6, 3.6), vitesse = NumberRange.new(3, 9), angle = 60, accel = V(2, 5, 0), lumiere = 1, eclat = 3 },
	flamme = { texture = FEU, taille = suite(0, 1.4, 0.5, 2.2, 1, 0.2), transparence = suite(0, 0.4, 0.3, 0.2, 1, 1), couleur = degrade(rgb(255, 206, 120), rgb(230, 90, 40)), vie = NumberRange.new(0.4, 0.8), vitesse = NumberRange.new(3, 7), angle = 14, accel = V(0, 7, 0), lumiere = 1, eclat = 3 },
	tir = { texture = FEU, taille = suite(0, 0.5, 0.35, 1.5, 1, 0.2), transparence = suite(0, 0.05, 0.6, 0.25, 1, 1), couleur = degrade(rgb(255, 244, 196), rgb(255, 128, 40)), vie = NumberRange.new(0.07, 0.16), vitesse = NumberRange.new(14, 30), angle = 9, lumiere = 1, eclat = 3 },
	fumeeNoire = { texture = FUMEE, taille = suite(0, 3, 1, 14), transparence = suite(0, 0.7, 0.3, 0.6, 1, 1), couleur = degrade(rgb(70, 66, 64), rgb(110, 106, 104)), vie = NumberRange.new(3, 6), vitesse = NumberRange.new(6, 11), angle = 10, accel = V(1, 3, 0.4), frein = 0.35 },
	goutte = { texture = ETINCELLE, taille = suite(0, 0.12, 0.4, 0.5, 1, 0.75), transparence = suite(0, 0.35, 1, 1), couleur = degrade(rgb(222, 232, 242), rgb(200, 214, 228)), vie = NumberRange.new(0.14, 0.24), vitesse = NumberRange.new(3, 7), angle = 35, accel = V(0, -40, 0) },
	eau = { texture = FUMEE, taille = suite(0, 1.4, 1, 4), transparence = suite(0, 0.5, 1, 1), couleur = degrade(rgb(236, 246, 250), rgb(210, 230, 238)), vie = NumberRange.new(0.6, 1.2), vitesse = NumberRange.new(4, 10), angle = 50, accel = V(0, -8, 0) },
}
Effets.Sortes = SORTES

local function echelle(n: NumberSequence, k: number): NumberSequence
	local r = {}
	for _, c in n.Keypoints do
		table.insert(r, NumberSequenceKeypoint.new(c.Time, math.min(40, c.Value * k), c.Envelope * k))
	end
	return NumberSequence.new(r)
end

-- Fabrique un émetteur prêt à l'emploi, éteint.
function Effets.emetteur(sorte: string, k: number, parent: Instance): ParticleEmitter
	local s = SORTES[sorte]
	local e = Instance.new("ParticleEmitter")
	e.Name = sorte
	e.Texture = s.texture
	e.Size = if k == 1 then s.taille else echelle(s.taille, k)
	e.Transparency = s.transparence
	e.Color = s.couleur
	e.Lifetime = s.vie
	local kv = math.sqrt(k)
	e.Speed = NumberRange.new(s.vitesse.Min * kv, s.vitesse.Max * kv)
	e.SpreadAngle = Vector2.new(s.angle, s.angle)
	e.Acceleration = s.accel or Vector3.zero
	e.Drag = s.frein or 0
	e.LightEmission = s.lumiere or 0
	e.LightInfluence = if s.lumiere and s.lumiere > 0.6 then 0 else 1
	e.Brightness = s.eclat or 1
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-30, 30)
	e.EmissionDirection = Enum.NormalId.Top
	e.Enabled = false
	e.Rate = 0
	e.Parent = parent
	return e
end

-- Nuages d'un seul coup : on garde quelques points d'émission par sorte et par taille.
local reserves: { [string]: { n: number, liste: { { a: Attachment, e: ParticleEmitter } } } } = {}
local function qualite(): number
	local q = Contexte.options.qualite
	return if q == "basse" then 0.35 elseif q == "moyenne" then 0.65 else 1
end
Effets.qualite = qualite
function Effets.souffle(sorte: string, position: Vector3, nombre: number, k: number?, dir: Vector3?, couleur: Color3?)
	local cam = workspace.CurrentCamera
	if cam and (cam.CFrame.Position - position).Magnitude > 1100 then
		return
	end
	local kk = math.max(0.25, math.round((k or 1) * 2) / 2)
	local cle = sorte .. kk .. (if couleur then couleur:ToHex() else "")
	local r = reserves[cle]
	if not r then
		r = { n = 0, liste = {} }
		reserves[cle] = r
	end
	r.n = r.n % 6 + 1
	local x = r.liste[r.n]
	if not x then
		local a = Instance.new("Attachment")
		a.Name = "Souffle"
		a.Parent = workspace.Terrain
		local e = Effets.emetteur(sorte, kk, a)
		if couleur then
			e.Color = ColorSequence.new(couleur)
		end
		x = { a = a, e = e }
		r.liste[r.n] = x
	end
	local d = if dir and dir.Magnitude > 0.01 then dir.Unit else V(0, 1, 0)
	local cote = d:Cross(if math.abs(d.X) > 0.9 then V(0, 0, 1) else V(1, 0, 0)).Unit
	x.a.WorldCFrame = CFrame.fromMatrix(position, cote, d)
	x.e:Emit(math.max(1, math.round(nombre * qualite())))
end

-- UNE NAPPE DE FUMÉE qui roule au sol, en cercle, du centre vers l'extérieur. n : nombre de jets ; o : ses réglages.
-- Renvoie `avancer(centre, départ, force, sol)` (force de 0 à 1), `bouffee(centre, départ, nombre, sol)` (d'un seul coup) et `fermer()`.
export type Nappe = { portee: number, taille: number, vie: number, couleur: Color3, debit: number?, opacite: number? }
function Effets.nappe(n: number, o: Nappe): any
	local jets: { { p: Part, e: ParticleEmitter, a: number } } = {}
	local plein = o.opacite or 0.8
	for i = 1, n do
		local p = Effets.piece(V(o.taille * 0.3, 1, o.taille * 0.3), CFrame.new(0, -500, 0), o.couleur, Enum.Material.SmoothPlastic, 1)
		local e = Effets.emetteur("vapeur", 1, p)
		local g = o.taille
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, math.min(20, g * 0.3)), NumberSequenceKeypoint.new(0.35, math.min(38, g * 0.75), math.min(8, g * 0.15)), NumberSequenceKeypoint.new(1, math.min(48, g * 1.1), math.min(8, g * 0.15)) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(0.1, 1 - plein), NumberSequenceKeypoint.new(0.55, 1 - plein * 0.65), NumberSequenceKeypoint.new(1, 1) })
		e.Color = ColorSequence.new(o.couleur, o.couleur:Lerp(rgb(150, 144, 140), 0.4))
		-- Freinée par l'air, elle parcourt environ « portee » studs pendant sa vie.
		local frein = 1.1
		local v = o.portee * frein / (1 - math.exp(-frein * o.vie * 0.85))
		e.Lifetime, e.Speed, e.Drag = NumberRange.new(o.vie * 0.7, o.vie), NumberRange.new(v * 0.65, v * 1.05), frein
		e.SpreadAngle, e.Acceleration = Vector2.new(180 / n + 4, 5), V(0, g * 0.12, 0)
		e.RotSpeed, e.LightEmission, e.LightInfluence = NumberRange.new(-22, 22), 0.05, 0.85
		jets[i] = { p = p, e = e, a = i / n * math.pi * 2 }
	end
	local function poser(centre: Vector3, depart: number, sol: (Vector3) -> Vector3)
		local t = os.clock()
		for _, j in jets do
			local a = j.a + 0.12 * math.sin(t * 1.3 + j.a * 3)
			local dir = V(math.cos(a), 0.05, math.sin(a)).Unit
			local cote = dir:Cross(V(0, 1, 0)).Unit
			j.p.CFrame = CFrame.fromMatrix(sol(centre + dir * depart) + V(0, o.taille * 0.22, 0), cote, dir)
		end
	end
	return {
		avancer = function(centre: Vector3, depart: number, force: number, sol: (Vector3) -> Vector3)
			poser(centre, depart, sol)
			for _, j in jets do
				j.e.Enabled = force > 0.01
				j.e.Rate = (o.debit or 8) * math.clamp(force, 0, 1) * qualite()
			end
		end,
		bouffee = function(centre: Vector3, depart: number, nombre: number, sol: (Vector3) -> Vector3)
			poser(centre, depart, sol)
			for _, j in jets do
				j.e:Emit(math.max(1, math.round(nombre * qualite())))
			end
		end,
		fermer = function()
			for _, j in jets do
				j.e.Enabled = false
				task.delay(o.vie + 0.3, function()
					j.p:Destroy()
				end)
			end
		end,
	}
end

-- Un tir : la flamme sort du canon, avec sa lumière, ses étincelles et un peu de fumée.
local lueurs: { PointLight } = {}
local iLueur = 0
function Effets.tir(canon: Vector3, dir: Vector3, k: number)
	Effets.souffle("tir", canon, 7, k, dir)
	Effets.souffle("etincelle", canon, 5, k, dir)
	Effets.souffle("gaz", canon, 3, 0.5 * k, dir)
	iLueur = iLueur % 6 + 1
	if not lueurs[iLueur] then
		local a = Instance.new("Attachment")
		a.Name = "Tir"
		a.Parent = workspace.Terrain
		local n = Instance.new("PointLight")
		n.Color, n.Shadows = rgb(255, 176, 92), false
		n.Parent = a
		lueurs[iLueur] = n
	end
	local l = lueurs[iLueur]
	local point = l.Parent :: Attachment
	point.WorldPosition = canon + dir * 0.5
	l.Range = 9 * k
	l.Brightness = if Contexte.options.flashs == true then 1 else 4 -- « réduire les flashs » : plus doux
	TweenService:Create(l, TweenInfo.new(0.16), { Brightness = 0 }):Play()
end

local function piece(t: Vector3, cf: CFrame, c: Color3, m: Enum.Material, a: number?): Part
	local p = Instance.new("Part")
	p.Size = t
	p.CFrame = cf
	p.Color = c
	p.Material = m
	p.Transparency = a or 0
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Parent = dossier
	return p
end
Effets.piece = piece

-- Anneau de poussière et cercle qui s'étend au sol.
function Effets.onde(centre: Vector3, rayon: number, couleur: Color3?, duree: number?)
	local d = duree or 0.55
	-- Un trait fin court au sol, sans disque de lumière : l'air, puis la poussière qu'il soulève.
	Effets.anneau(CFrame.new(centre + V(0, 0.8, 0)) * CFrame.Angles(math.pi / 2, 0, 0), rayon * 0.12, rayon, d, (couleur or rgb(236, 228, 214)):Lerp(rgb(255, 252, 244), 0.35), math.clamp(rayon * 0.035, 0.3, 3.2))
	local n = math.clamp(math.floor(rayon / 5), 6, 18)
	for i = 1, n do
		local a = i / n * math.pi * 2
		local dir = V(math.cos(a), 0.25, math.sin(a))
		Effets.souffle("poussiere", centre + V(dir.X, 0, dir.Z) * rayon * 0.35, 2, math.clamp(rayon / 26, 1, 4), dir)
	end
end

-- Anneau creux, dessiné au trait, qui grandit et avance : l'air qui se déforme devant un cri ou un coup.
-- `cf` regarde dans le sens où il part ; r0, r1 : rayons de départ et d'arrivée ; avance : distance parcourue.
local K4 = 0.5523 -- courbe d'un quart de cercle
function Effets.anneau(cf: CFrame, r0: number, r1: number, duree: number, couleur: Color3?, epais: number?, avance: number?)
	local p = piece(V(0.2, 0.2, 0.2), cf, rgb(255, 255, 255), Enum.Material.SmoothPlastic, 1)
	local bouts: { Attachment } = {}
	for i = 1, 4 do
		local a = Instance.new("Attachment")
		a.Parent = p
		bouts[i] = a
	end
	local traits: { Beam } = {}
	for i = 1, 4 do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = bouts[i], bouts[i % 4 + 1]
		b.FaceCamera, b.Segments = true, 8
		b.LightEmission, b.LightInfluence = 0.8, 0
		b.Color = ColorSequence.new(couleur or rgb(255, 250, 238))
		b.Parent = p
		traits[i] = b
	end
	local t0 = os.clock()
	local c: RBXScriptConnection
	c = RunService.PreRender:Connect(function()
		local u = (os.clock() - t0) / duree
		if u >= 1 then
			c:Disconnect()
			p:Destroy()
			return
		end
		local e = 1 - (1 - u) ^ 2
		local r = r0 + (r1 - r0) * e
		p.CFrame = cf * CFrame.new(0, 0, -(avance or 0) * e)
		for i, a in bouts do
			local g = i / 4 * math.pi * 2
			-- L'axe X de chaque point suit le cercle : le trait est bien rond.
			a.CFrame = CFrame.fromMatrix(V(math.cos(g) * r, math.sin(g) * r, 0), V(-math.sin(g), math.cos(g), 0), V(0, 0, 1))
		end
		local w = (epais or r1 * 0.12) * (1 - 0.7 * u)
		for _, b in traits do
			b.CurveSize0, b.CurveSize1 = r * K4, r * K4
			b.Width0, b.Width1 = w, w
			b.Transparency = NumberSequence.new(0.35 + 0.65 * u)
		end
	end)
end
-- Un cri : des anneaux partent de la gueule, droit devant, de plus en plus larges.
function Effets.cri(gueule: Vector3, dir: Vector3, taille: number, couleur: Color3?, nombre: number?)
	local cf = CFrame.lookAt(gueule, gueule + dir)
	for i = 0, (nombre or 4) - 1 do
		task.delay(i * 0.1, function()
			Effets.anneau(cf, taille * 0.05, taille * 0.6, 0.5, couleur, taille * 0.018, taille * 1.2)
		end)
	end
end

-- Morceaux qui volent puis retombent. Calculés à la main, sans la physique du moteur.
type Gravat = { p: Part, v: Vector3, r: Vector3, fin: number, sol: number, aspire: Vector3? }
local gravats: { Gravat } = {}
function Effets.gravats(centre: Vector3, nombre: number, taille: number, force: number, couleur: Color3, matiere: Enum.Material?, aspire: Vector3?)
	for _ = 1, math.round(nombre * qualite()) do
		if #gravats > 110 then
			return
		end
		local t = taille * (0.4 + math.random() * 0.9)
		local a = math.random() * math.pi * 2
		local p = piece(V(t, t * (0.5 + math.random() * 0.6), t * (0.6 + math.random() * 0.5)), CFrame.new(centre + V(math.cos(a), math.random(), math.sin(a)) * taille * 1.4) * CFrame.Angles(a, a * 2, 0), couleur:Lerp(rgb(0, 0, 0), math.random() * 0.25), matiere or Enum.Material.Slate)
		table.insert(gravats, {
			p = p, v = V(math.cos(a) * force * (0.3 + math.random()), force * (0.6 + math.random() * 0.9), math.sin(a) * force * (0.3 + math.random())),
			r = V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 9, fin = os.clock() + 1.6 + math.random() * 1.4, sol = centre.Y - taille, aspire = aspire,
		})
	end
end

-- Éclair fait de segments lumineux qui zigzaguent du sol vers le ciel.
function Effets.eclair(bas: Vector3, haut: Vector3, couleur: Color3, epaisseur: number, duree: number)
	local n = 14
	local avant = bas
	local pieces = {}
	local axe = (haut - bas)
	for i = 1, n do
		local q = bas + axe * (i / n)
		if i < n then
			local e = axe.Magnitude * 0.035
			q += V((math.random() - 0.5) * 2 * e, 0, (math.random() - 0.5) * 2 * e)
		end
		local d = (q - avant).Magnitude
		local cf = CFrame.lookAt(avant:Lerp(q, 0.5), q)
		local k = 1 - i / n * 0.55
		table.insert(pieces, piece(V(epaisseur * k, epaisseur * k, d + epaisseur * 0.4), cf, rgb(255, 252, 244), Enum.Material.Neon, 0))
		table.insert(pieces, piece(V(epaisseur * 2.6 * k, epaisseur * 2.6 * k, d + epaisseur), cf, couleur, Enum.Material.Neon, 0.72))
		if i % 3 == 0 and i < n - 1 then -- branche
			local b = q + V((math.random() - 0.5), 0.35, (math.random() - 0.5)) * axe.Magnitude * 0.16
			table.insert(pieces, piece(V(epaisseur * 0.4, epaisseur * 0.4, (b - q).Magnitude), CFrame.lookAt(q:Lerp(b, 0.5), b), couleur, Enum.Material.Neon, 0.2))
		end
		avant = q
	end
	local lumiere = Instance.new("PointLight")
	lumiere.Color, lumiere.Brightness, lumiere.Range, lumiere.Shadows = couleur, 12, 60, false
	lumiere.Parent = pieces[1]
	for _, p in pieces do
		TweenService:Create(p, TweenInfo.new(duree, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	end
	TweenService:Create(lumiere, TweenInfo.new(duree), { Brightness = 0 }):Play()
	task.delay(duree + 0.05, function()
		for _, p in pieces do
			p:Destroy()
		end
	end)
end

-- Un éclair qui dure : tronc, branches et arcs au sol changent de forme sans cesse. À avancer à chaque image.
-- `o` : epaisseur, branches, arcs, rafale (secondes entre deux formes), couleur.
function Effets.foudre(bas: Vector3, haut: Vector3, o: any): any
	local reduit = Contexte.options.flashs == true
	local q = qualite()
	local nT, nB, nA = 15, math.round(o.branches * (0.5 + 0.5 * q)), math.round(o.arcs * (0.5 + 0.5 * q))
	local axe = haut - bas
	local l = axe.Magnitude
	local traits: { { p: Part, k: number, sorte: number } } = {}
	local function trait(k: number, sorte: number)
		local coeur = sorte == 1
		table.insert(traits, { p = piece(V(1, 1, 1), CFrame.new(bas), if coeur then rgb(255, 253, 240) else o.couleur, Enum.Material.Neon, 1), k = k, sorte = sorte })
	end
	for _ = 1, nT do
		trait(0.8, 1)
		trait(2.3, 2)
	end
	for _ = 1, nT do
		trait(0.26, 1) -- un second trait plus fin s'enroule autour du premier
	end
	for _ = 1, nB * 4 do
		trait(0.2, 3)
	end
	for _ = 1, nA * 5 do
		trait(0.11, 3)
	end
	local lampes: { PointLight } = {}
	for i = 1, 3 do
		local x = Instance.new("PointLight")
		x.Color, x.Range, x.Shadows, x.Brightness = o.couleur, 60, false, 0
		x.Parent = traits[1 + (i - 1) * 2].p
		table.insert(lampes, x)
	end
	local cfs: { CFrame }, pieces: { BasePart } = {}, {}
	for i, t in traits do
		pieces[i], cfs[i] = t.p, CFrame.new(bas)
	end
	local function hasard(e: number): Vector3
		return V((math.random() - 0.5) * 2 * e, (math.random() - 0.5) * 2 * e, (math.random() - 0.5) * 2 * e)
	end
	local auSol = bas -- là où courent les arcs, si l'éclair frappe en l'air
	local n = 0
	local function segment(a: Vector3, b: Vector3, part: number)
		n += 1
		local t = traits[n]
		local e = o.epaisseur * t.k * part
		local d = (b - a).Magnitude
		if d < 0.05 then
			b = a + V(0, 0.05, 0)
		end
		t.p.Size = V(e, e, math.max(0.1, d + e * 0.35))
		cfs[n] = CFrame.lookAt((a + b) / 2, b)
	end
	local function reformer(force: number)
		n = 0
		-- Les cassures sont serrées près du sol, là où on regarde, et plus espacées vers le ciel.
		local function tronc(ecart: number): { Vector3 }
			local points = { bas }
			for i = 1, nT do
				local u = (i / nT) ^ 2
				local pas = l * (u - ((i - 1) / nT) ^ 2)
				table.insert(points, bas + axe * u + (if i < nT then hasard(pas * ecart) else Vector3.zero))
			end
			return points
		end
		local points, second = tronc(0.34), tronc(0.62)
		for i = 1, nT do
			local k = force * (1.1 - 0.3 * i / nT)
			segment(points[i], points[i + 1], k)
			segment(points[i], points[i + 1], k)
		end
		for i = 1, nT do
			segment(second[i], second[i + 1], force)
		end
		for _ = 1, nB do
			local p = points[math.random(3, 9)]
			local d = Maths.unite(V(math.random() - 0.5, (math.random() - 0.6) * 0.8, math.random() - 0.5)) * l * (0.018 + math.random() * 0.026)
			for k = 1, 4 do
				local suivant = p + d + hasard(d.Magnitude * 0.55)
				segment(p, suivant, force * (1.3 - k * 0.27))
				p = suivant
				d *= 0.8
			end
		end
		for _ = 1, nA do
			-- Arc qui part du pied de l'éclair, saute, et retombe au sol un peu plus loin.
			local a = math.random() * math.pi * 2
			local r = o.epaisseur * (3 + math.random() * 7)
			local p = auSol
			for k = 1, 5 do
				local u = k / 5
				local suivant = auSol + V(math.cos(a) * r * u, math.sin(u * math.pi) * r * 0.32, math.sin(a) * r * u) + (if k < 5 then hasard(r * 0.09) else Vector3.zero)
				segment(p, suivant, force)
				p = suivant
			end
		end
		workspace:BulkMoveTo(pieces, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	local attente, vu = 0, 0
	local self = {}
	-- Le pied de l'éclair suit ce qu'il frappe. sol : le point du sol juste en dessous.
	function self.viser(p: Vector3, sol: Vector3?)
		bas, auSol = p, sol or p
		axe = haut - bas
		l = axe.Magnitude
	end
	-- force de 0 à 1 : largeur et éclat.
	function self.avancer(dt: number, force: number)
		attente -= dt
		if attente <= 0 then
			attente = (if reduit then 0.28 else o.rafale) * (0.7 + math.random() * 0.6)
			reformer(math.max(0.05, force) * (if reduit then 0.9 else 0.75 + math.random() * 0.45))
			vu = if reduit then 0.8 else 0.65 + math.random() * 0.35
		end
		vu = math.max(0.55, vu - dt * 2.2)
		for _, t in traits do
			t.p.Transparency = if force <= 0.01 then 1 elseif t.sorte == 1 then 1 - (0.55 + 0.45 * vu) * force elseif t.sorte == 2 then 1 - 0.36 * vu * force else 1 - 0.95 * vu * force
		end
		for _, x in lampes do
			x.Brightness = (if reduit then 5 else 14) * force * vu
		end
	end
	function self.detruire()
		for _, t in traits do
			t.p:Destroy()
		end
	end
	return self
end

-- Petits arcs électriques réutilisables : chacun va d'un point à un autre. À retracer souvent, puis « poser ».
function Effets.arcs(nombre: number, segments: number, coeur: Color3, halo: Color3): any
	local self: any = { nombre = nombre }
	local pieces: { BasePart }, cfs: { CFrame } = {}, {}
	for i = 1, nombre * segments * 2 do
		local dedans = i <= nombre * segments
		pieces[i] = piece(V(0.1, 0.1, 0.1), CFrame.new(0, -500, 0), if dedans then coeur else halo, Enum.Material.Neon, 1)
		cfs[i] = CFrame.new(0, -500, 0)
	end
	-- ecart : cassures, en part de la longueur. voile : transparence du trait (1 = éteint).
	function self.tracer(i: number, a: Vector3, b: Vector3, ecart: number, epaisseur: number, voile: number)
		local p = a
		local l = (b - a).Magnitude
		for k = 1, segments do
			local n = (i - 1) * segments + k
			local m = n + nombre * segments
			if voile >= 1 then
				pieces[n].Transparency, pieces[m].Transparency = 1, 1
				continue
			end
			local q = a:Lerp(b, k / segments)
			if k < segments then
				q += V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2 * ecart * l
			end
			local d = (q - p).Magnitude
			if d > 0.01 then
				local e = epaisseur * (1.15 - 0.6 * k / segments)
				pieces[n].Size, pieces[m].Size = V(e, e, d + e * 0.5), V(e * 3, e * 3, d + e)
				local cf = CFrame.lookAt((p + q) / 2, q)
				cfs[n], cfs[m] = cf, cf
			end
			pieces[n].Transparency, pieces[m].Transparency = voile, 0.62 + 0.38 * voile
			p = q
		end
	end
	function self.poser()
		workspace:BulkMoveTo(pieces, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	function self.eteindre()
		for _, p in pieces do
			p.Transparency = 1
		end
	end
	function self.detruire()
		for _, p in pieces do
			p:Destroy()
		end
	end
	return self
end

-- Sol fissuré : fentes sombres qui partent du centre et dalles soulevées. Nettoyé tout seul.
local dalles: { { p: { Part }, fin: number } } = {}
function Effets.fissurer(centre: Vector3, rayon: number, o: any)
	local q: any = o or {}
	local duree = q.duree or 9
	local liste: { Part } = {}
	local nb = math.round((5 + rayon / 9) * (0.5 + 0.5 * qualite()))
	for i = 1, nb do
		local a = (i + math.random() * 0.7) / nb * math.pi * 2
		local p = centre + V(math.cos(a), 0, math.sin(a)) * rayon * 0.12
		for k = 1, 3 do
			local l = rayon * (0.36 - 0.06 * k) * (0.7 + math.random() * 0.5)
			a += (math.random() - 0.5) * 0.8
			local b = p + V(math.cos(a), 0, math.sin(a)) * l
			local cf = CFrame.lookAt((p + b) / 2 + V(0, 0.08, 0), b + V(0, 0.08, 0))
			table.insert(liste, piece(V(rayon * 0.035 * (1.25 - 0.28 * k), 0.3, l * 1.06), cf, rgb(26, 23, 22), Enum.Material.Slate))
			if q.braise and k < 3 then
				table.insert(liste, piece(V(rayon * 0.012, 0.36, l * 0.9), cf, q.braise, Enum.Material.Neon, 0.1))
			end
			p = b
		end
	end
	-- Dalles : le sol se soulève en couronne, plus haut autour d'un cratère.
	local nd = math.round((if q.cratere then 26 else 9 + rayon / 6) * (0.5 + 0.5 * qualite()))
	for i = 1, nd do
		local a = (i + math.random() * 0.5) / nd * math.pi * 2
		local r = rayon * (if q.cratere then 0.78 + math.random() * 0.24 else 0.28 + math.random() * 0.5)
		local t = rayon * (if q.cratere then 0.17 else 0.12) * (0.7 + math.random() * 0.7)
		local cf = CFrame.new(centre + V(math.cos(a) * r, -t * 0.12, math.sin(a) * r)) * CFrame.Angles(0, math.pi / 2 - a, 0) * CFrame.Angles((if q.cratere then 0.75 else 0.42) + math.random() * 0.35, (math.random() - 0.5) * 0.7, (math.random() - 0.5) * 0.4)
		table.insert(liste, piece(V(t * (0.9 + math.random() * 0.5), t * 0.42, t * (0.8 + math.random() * 0.4)), cf, rgb(112, 102, 92):Lerp(rgb(70, 64, 60), math.random()), Enum.Material.Slate))
	end
	if q.cratere then
		local fond = piece(V(0.5, rayon * 1.5, rayon * 1.5), CFrame.new(centre + V(0, 0.12, 0)) * CFrame.Angles(0, 0, math.pi / 2), rgb(38, 33, 31), Enum.Material.Slate)
		fond.Shape = Enum.PartType.Cylinder
		table.insert(liste, fond)
	end
	table.insert(dalles, { p = liste, fin = os.clock() + duree })
	if #dalles > 10 then
		dalles[1].fin = 0
	end
end

-- Trait de coupe : contact (point blanc), pic (lame de lumière qui file), fondu. fort : pour une nuque.
function Effets.coupe(position: Vector3, dir: Vector3, longueur: number, couleur: Color3?, fort: boolean?)
	local d = if dir.Magnitude > 0.01 then dir.Unit else V(1, 0, 0)
	local c = couleur or rgb(255, 255, 255)
	local function trait(cf: CFrame, l: number, epais: number, duree: number)
		-- Très court au départ, il s'étire en gardant une pointe de chaque côté.
		local p = piece(V(epais, epais, l * 0.18), cf, c, Enum.Material.Neon, 0)
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
		TweenService:Create(p, TweenInfo.new(duree * 0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = V(epais * 0.7, epais * 0.7, l) }):Play()
		TweenService:Create(p, TweenInfo.new(duree, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
		task.delay(duree + 0.03, function()
			p:Destroy()
		end)
	end
	local cf = CFrame.lookAt(position, position + d)
	trait(cf, longueur, longueur * 0.045, if fort then 0.24 else 0.15)
	if fort then
		-- Un second trait, plus fin, juste derrière : la deuxième lame.
		trait(cf * CFrame.new(0, longueur * 0.07, 0) * CFrame.Angles(0.09, 0.05, 0), longueur * 0.8, longueur * 0.022, 0.3)
		if Contexte.options.flashs ~= true then
			local l = Instance.new("PointLight")
			local p = piece(V(0.2, 0.2, 0.2), cf, c, Enum.Material.SmoothPlastic, 1)
			l.Range, l.Brightness, l.Color = 34, 2.4, rgb(255, 232, 200)
			l.Parent = p
			TweenService:Create(l, TweenInfo.new(0.22), { Brightness = 0 }):Play()
			task.delay(0.25, function()
				p:Destroy()
			end)
		end
	end
end

-- Nombre de dégâts qui monte et disparaît.
function Effets.nombre(position: Vector3, texte: string, couleur: Color3, taille: number)
	local a = Instance.new("Attachment")
	a.Position = position
	a.Parent = workspace.Terrain
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromOffset(220, 70)
	g.AlwaysOnTop = true
	g.LightInfluence = 0
	g.MaxDistance = 900
	g.StudsOffsetWorldSpace = V(0, 0, 0)
	g.Adornee = a
	g.Parent = a
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.FontFace = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
	t.Text = texte
	t.TextSize = taille
	t.TextColor3 = couleur
	t.Parent = g
	local trait = Instance.new("UIStroke")
	trait.Thickness = 2.5
	trait.Color = rgb(12, 10, 10)
	trait.Parent = t
	local e = Instance.new("UIScale")
	e.Scale = 1.7
	e.Parent = t
	TweenService:Create(e, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(g, TweenInfo.new(0.95, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffsetWorldSpace = V(0, 7, 0) }):Play()
	TweenService:Create(t, TweenInfo.new(0.4, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0.55), { TextTransparency = 1 }):Play()
	TweenService:Create(trait, TweenInfo.new(0.4, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0.55), { Transparency = 1 }):Play()
	task.delay(1, function()
		a:Destroy()
	end)
end

-- Un seul flash, très court, réglable dans les options.
local flash = Instance.new("ColorCorrectionEffect")
flash.Name = "Flash"
flash.Brightness = 0
flash.Parent = Lighting
function Effets.flash(force: number, duree: number, teinte: Color3?)
	flash.TintColor = teinte or rgb(255, 255, 255)
	flash.Brightness = force
	TweenService:Create(flash, TweenInfo.new(duree, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0, TintColor = rgb(255, 255, 255) }):Play()
end

RunService.PreRender:Connect(function(dt: number)
	local t = os.clock()
	for i = #dalles, 1, -1 do
		local d = dalles[i]
		if t > d.fin then
			-- Les dalles se renfoncent et s'effacent.
			local u = (t - d.fin) / 1.2
			for _, p in d.p do
				p.Transparency = math.max(p.Transparency, math.min(1, u))
			end
			if u >= 1 or d.fin == 0 then
				for _, p in d.p do
					p:Destroy()
				end
				table.remove(dalles, i)
			end
		end
	end
	for i = #gravats, 1, -1 do
		local g = gravats[i]
		if g.aspire then
			-- Matière aspirée vers le corps qui s'assemble.
			local vers = g.aspire - g.p.Position
			g.v = g.v:Lerp(Maths.unite(vers) * 70, Maths.lissage(3.4, dt))
			if vers.Magnitude < 9 then
				g.fin = 0
			end
		else
			g.v -= V(0, 120 * dt, 0)
		end
		local pos = g.p.Position + g.v * dt
		if not g.aspire and pos.Y < g.sol + g.p.Size.Y * 0.5 then
			pos = V(pos.X, g.sol + g.p.Size.Y * 0.5, pos.Z)
			g.v = V(g.v.X * 0.5, math.abs(g.v.Y) * 0.25, g.v.Z * 0.5)
			g.r *= 0.5
		end
		g.p.CFrame = CFrame.new(pos) * CFrame.Angles(g.r.X * dt, g.r.Y * dt, g.r.Z * dt) * g.p.CFrame.Rotation
		if t > g.fin then
			g.p:Destroy()
			table.remove(gravats, i)
		end
	end
end)

return Effets
