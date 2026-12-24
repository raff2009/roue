--!strict
-- Le ciel des transformations : lumière jaune (rouge pour le Titan Colossal), nuages sombres qui tournent, vent, cendres.
-- Ne remplace pas l'ambiance de la map : il se pose par-dessus, puis disparaît sans laisser de trace.
local Lighting = game:GetService("Lighting")
local Contexte = require(script.Parent.Contexte)
local Effets = require(script.Parent.Effets)
local Ciel = {}
local V = Vector3.new
local rgb = Color3.fromRGB

local teinte = Instance.new("ColorCorrectionEffect")
teinte.Name = "CielTransformation"
teinte.Enabled = false
teinte.Parent = Lighting
Ciel.force = 0 -- lue par le vent : 1 = tempête
type Demande = { centre: Vector3, couleur: Color3, force: number, sombre: number, fin: number }
local demandes: { [any]: Demande } = {}
local avant: { [string]: any }? = nil -- la vraie lumière, à remettre
local anneaux: { { p: Part, vitesse: number, traits: { Beam } } }? = nil
local cendres: ParticleEmitter? = nil
Ciel.cendresFin = 0

-- Bandes de nuages en spirale, au-dessus de l'éclair.
local function tourbillon(): { { p: Part, vitesse: number, traits: { Beam } } }
	local liste = {}
	local bas = Contexte.options.qualite == "basse"
	for k = 1, if bas then 2 else 4 do
		local r = 70 + k * 95
		local p = Effets.piece(V(1, 1, 1), CFrame.new(), rgb(0, 0, 0), Enum.Material.SmoothPlastic, 1)
		local traits: { Beam } = {}
		local n = 3
		for i = 1, n do
			local a, b = i / n * math.pi * 2, (i + 0.82) / n * math.pi * 2
			local function bout(x: number, ecart: number): Attachment
				local t = Instance.new("Attachment")
				t.CFrame = CFrame.fromMatrix(V(math.cos(x) * (r + ecart), 0, math.sin(x) * (r + ecart)), V(-math.sin(x), 0, math.cos(x)), V(0, 1, 0))
				t.Parent = p
				return t
			end
			local c = Instance.new("Beam")
			c.Attachment0, c.Attachment1 = bout(a, 0), bout(b, 46)
			-- Courbe qui suit le cercle.
			local corde = 4 / 3 * math.tan((b - a) / 4) * r
			c.CurveSize0, c.CurveSize1 = corde, corde
			c.Width0, c.Width1 = 90 + k * 26, 30 + k * 14
			c.Texture = "rbxasset://textures/particles/smoke_main.dds"
			c.TextureMode = Enum.TextureMode.Stretch
			c.TextureLength, c.TextureSpeed = 0.35, 0.08
			c.Segments = 14
			c.FaceCamera = true
			c.LightInfluence, c.LightEmission = 0, 0
			c.Transparency = NumberSequence.new(1)
			c.Parent = p
			table.insert(traits, c)
		end
		table.insert(liste, { p = p, vitesse = 0.62 / k ^ 0.6, traits = traits })
	end
	return liste
end

local LUMIERE = { "Ambient", "OutdoorAmbient" }
-- force de 0 à 1. sombre : à quel point le jour baisse.
function Ciel.demander(cle: any, centre: Vector3, couleur: Color3, force: number, sombre: number)
	demandes[cle] = { centre = centre, couleur = couleur, force = force, sombre = sombre, fin = os.clock() + 0.3 }
end

function Ciel.pluieDeCendres(duree: number)
	Ciel.cendresFin = math.max(Ciel.cendresFin, os.clock() + duree)
end

local angle = 0
function Ciel.avancer(dt: number)
	local t = os.clock()
	local d: Demande? = nil
	for cle, x in demandes do
		if t > x.fin then
			demandes[cle] = nil
		elseif not d or x.force > d.force then
			d = x
		end
	end
	local f = if d then d.force else 0
	Ciel.force = f
	-- Cendres qui tombent autour de la caméra.
	if t < Ciel.cendresFin and not cendres then
		local p = Effets.piece(V(120, 1, 120), CFrame.new(), rgb(0, 0, 0), Enum.Material.SmoothPlastic, 1)
		local e = Effets.emetteur("braise", 1.4, p)
		e.EmissionDirection = Enum.NormalId.Bottom
		e.Color = ColorSequence.new(rgb(150, 142, 138), rgb(96, 90, 88))
		e.Lifetime, e.Speed = NumberRange.new(4, 6), NumberRange.new(9, 16)
		e.LightEmission, e.Brightness, e.LightInfluence = 0.1, 1, 0.6
		e.Rate, e.Enabled = if Contexte.options.qualite == "basse" then 40 else 110, true
		cendres = e
	end
	local e = cendres
	if e then
		local cam = workspace.CurrentCamera
		if cam then
			(e.Parent :: BasePart).CFrame = CFrame.new(cam.CFrame.Position + V(0, 46, 0))
		end
		if t > Ciel.cendresFin then
			e.Enabled = false
			if t > Ciel.cendresFin + 6 then
				(e.Parent :: Instance):Destroy()
				cendres = nil
			end
		end
	end
	if not d or f <= 0.002 then
		if avant then
			for _, n in LUMIERE do
				(Lighting :: any)[n] = avant[n]
			end
			Lighting.Brightness = avant.Brightness
			workspace.GlobalWind = avant.Vent
			avant = nil
			teinte.Enabled = false
		end
		if anneaux then
			for _, a in anneaux do
				a.p:Destroy()
			end
			anneaux = nil
		end
		return
	end
	local o = avant
	if not o then
		o = { Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient, Brightness = Lighting.Brightness, Vent = workspace.GlobalWind }
		avant = o
		teinte.Enabled = true
	end
	local vrai = o :: { [string]: any }
	local c = d.couleur
	teinte.TintColor = rgb(255, 255, 255):Lerp(c, 0.42 * f)
	teinte.Contrast, teinte.Saturation = 0.16 * f, 0.06 * f
	Lighting.Ambient = (vrai.Ambient :: Color3):Lerp(c, 0.22 * f)
	Lighting.OutdoorAmbient = (vrai.OutdoorAmbient :: Color3):Lerp(c, 0.3 * f)
	Lighting.Brightness = vrai.Brightness * (1 - d.sombre * 0.55 * f)
	workspace.GlobalWind = (vrai.Vent :: Vector3):Lerp(V(52, 6, 30), f)
	local liste = anneaux
	if not liste then
		liste = tourbillon()
		anneaux = liste
	end
	angle += dt * (0.4 + f)
	local noir = rgb(46, 40, 42):Lerp(c, 0.12)
	for k, a in liste :: any do
		a.p.CFrame = CFrame.new(d.centre + V(0, 430 + k * 26, 0)) * CFrame.Angles(0, angle * a.vitesse, 0)
		for _, b in a.traits do
			b.Color = ColorSequence.new(noir)
			b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.18, 1 - 0.85 * f), NumberSequenceKeypoint.new(0.8, 1 - 0.75 * f), NumberSequenceKeypoint.new(1, 1) })
		end
	end
end

return Ciel
