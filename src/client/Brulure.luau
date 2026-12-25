--!strict
-- CE QUI RESTE BRÛLÉ après l'explosion du Colossal (réglages : Config/ColossalConfig).
-- La zone vient du serveur (attributs de workspace) : tous les joueurs la voient, même ceux qui arrivent plus tard.
-- Ce fichier pose aussi les petits feux et la fumée des arbres et des ruines, seulement autour de la caméra et en petit nombre.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.ColossalConfig)
local Maths = require(Vertige.Commun.Maths)
local Contexte = require(script.Parent.Contexte)
local Details = require(script.Parent.Details)
local Effets = require(script.Parent.Effets)
local Brulure = {}
local V = Vector3.new

local centre: Vector3? = nil
local debut = -math.huge -- heure de la détonation (os.clock)
Brulure.centre = nil :: Vector3?
Brulure.numero = 0 -- change quand la zone change

local function lire()
	local c = workspace:GetAttribute("BruleCentre")
	centre = if typeof(c) == "Vector3" then c else nil
	Brulure.centre = centre
	Brulure.numero += 1
end

-- Le rayon déjà brûlé, en ce moment.
function Brulure.rayon(): number
	return if centre then C.front(os.clock() - debut) else 0
end
-- Où en est la brûlure à cet endroit : nil si rien n'a brûlé, sinon 0 au centre et 1 au bord de la zone.
function Brulure.part(x: number, z: number): number?
	local c = centre
	if not c then
		return nil
	end
	local d = math.sqrt((x - c.X) ^ 2 + (z - c.Z) ^ 2)
	return if d < Brulure.rayon() * 0.97 then d / C.Rayon else nil
end
-- L'onde de choc avance-t-elle encore ?
function Brulure.avance(): boolean
	return centre ~= nil and os.clock() - debut < C.Onde.fin + 0.6
end

-------------------------------------------------------------- Les feux
type Feu = { p: Part, flamme: ParticleEmitter, fumee: ParticleEmitter, braises: ParticleEmitter, l: PointLight, x: any }
local feux: { Feu } = {}
local parFiche: { [any]: Feu } = {}
local attente = 0

local function hasard(x: any, k: number): number
	local n = math.sin(x.cf.X * 12.9898 + x.cf.Z * 78.233 + k * 37.719) * 43758.5453
	return n - math.floor(n)
end
-- Force du feu et de la fumée d'un arbre ou d'une ruine, d'après l'heure où il a pris feu.
local function etat(x: any): (number, number)
	local t = workspace:GetServerTimeNow() - (x.m:GetAttribute("BT") or 0)
	if x.sorte == "arbre" then
		if x.b ~= 1 or hasard(x, 1) > 0.62 then
			return 0, 0 -- tous les arbres ne brûlent pas
		end
		local duree = C.ArbreFeu[1] + (C.ArbreFeu[2] - C.ArbreFeu[1]) * hasard(x, 2)
		local f = 1 - Maths.plage(t, duree * 0.7, duree)
		return f, math.max(f, 1 - Maths.plage(t, duree + 20, duree + 45)) * 0.8
	elseif x.sorte == "maison" and x.b then
		local part = if x.b == 3 then 0.3 else 0.7
		if hasard(x, 1) > part then
			return 0, 0
		end
		local f = 1 - Maths.plage(t, C.RuineFeu * 0.7, C.RuineFeu)
		return f, math.max(f, 1 - Maths.plage(t, C.RuineFeu + 20, C.RuineFeu + 60) * 0.6)
	end
	return 0, 0
end
local function nouveau(): Feu
	local p = Effets.piece(V(2, 2, 2), CFrame.new(0, -500, 0), Color3.new(), Enum.Material.SmoothPlastic, 1)
	p.Name = "Feu"
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Shadows = C.Braise, 34, false
	l.Parent = p
	local fumee = Effets.emetteur("fumeeNoire", 1.3, p)
	fumee.Acceleration = V(0, 3, 0) -- elle monte tout droit : il n'y a pas de vent
	local braises = Effets.emetteur("braise", 1.6, p)
	braises.Acceleration = V(0, 5, 0)
	return { p = p, flamme = Effets.emetteur("flamme", 2.6, p), fumee = fumee, braises = braises, l = l, x = nil }
end
local function eteindre(f: Feu)
	if f.x then
		parFiche[f.x] = nil
	end
	f.x = nil
	f.flamme.Enabled, f.fumee.Enabled, f.braises.Enabled, f.l.Enabled = false, false, false, false
end
local function allumer(f: Feu, x: any)
	f.x = x
	parFiche[x] = f
	if x.sorte == "arbre" then
		-- Le feu court le long du tronc.
		f.p.Size = V(1.6 * x.k, math.min(40, x.haut * 0.5), 1.6 * x.k)
		f.p.CFrame = CFrame.new(x.cf.Position + V(0, math.min(30, x.haut * 0.36), 0))
	else
		local t = V((x.f.haut[1] - x.f.bas[1]) * x.e, 0, (x.f.haut[3] - x.f.bas[3]) * x.e)
		local q = x.cf * CFrame.new((hasard(x, 3) - 0.5) * t.X * 0.45, if x.b == 3 then x.haut * 0.62 else 2.5, (hasard(x, 4) - 0.5) * t.Z * 0.45)
		f.p.Size = V(math.min(8, t.X * 0.25), 1.5, math.min(8, t.Z * 0.25))
		f.p.CFrame = CFrame.new(q.Position)
	end
end
function Brulure.avancer(dt: number)
	attente -= dt
	if attente > 0 then
		return
	end
	attente = 0.4
	local cam = workspace.CurrentCamera
	local max = C.Feux[Contexte.options.qualite] or C.Feux.moyenne
	local voulus: { { x: any, d: number } } = {}
	if centre and cam then
		Details.autour(cam.CFrame.Position, 330, function(x: any, d: number)
			if x.b then
				local f, s = etat(x)
				if f > 0 or s > 0 then
					table.insert(voulus, { x = x, d = d - (if parFiche[x] then 30 else 0) })
				end
			end
		end)
		table.sort(voulus, function(a, b)
			return a.d < b.d
		end)
	end
	local garde: { [any]: boolean } = {}
	for i = 1, math.min(max, #voulus) do
		garde[voulus[i].x] = true
	end
	for _, f in feux do
		if f.x and not garde[f.x] then
			eteindre(f)
		end
	end
	for x in garde do
		local f: Feu? = parFiche[x]
		if not f then
			for _, q in feux do
				if not q.x then
					f = q
					break
				end
			end
			local g: Feu = f or nouveau()
			if not f then
				table.insert(feux, g)
			end
			allumer(g, x)
			f = g
		end
		local flamme, fumee = etat(x)
		local q = Contexte.qualite().particules
		if not f then
			continue
		end
		f.flamme.Enabled, f.braises.Enabled, f.l.Enabled = flamme > 0.02, flamme > 0.02, flamme > 0.02
		f.fumee.Enabled = fumee > 0.02
		f.flamme.Rate, f.braises.Rate, f.fumee.Rate = 26 * flamme * q, 5 * flamme * q, 3.2 * fumee * q
		f.l.Brightness = 2.2 * flamme
	end
end

function Brulure.demarrer()
	workspace:GetAttributeChangedSignal("BruleCentre"):Connect(function()
		debut = os.clock() - 0.1
		lire()
	end)
	lire() -- déjà brûlé avant notre arrivée : tout l'est d'un coup
end

return Brulure
