--!strict
-- Le ciel des transformations : il s'assombrit et prend la couleur de l'éclair ; cendres du Titan Colossal. Aucun vent.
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
Ciel.force = 0 -- 1 = plein effet
type Demande = { centre: Vector3, couleur: Color3, force: number, sombre: number, fin: number }
local demandes: { [any]: Demande } = {}
local avant: { [string]: any }? = nil -- la vraie lumière, à remettre
local cendres: ParticleEmitter? = nil
Ciel.cendresFin = 0

local LUMIERE = { "Ambient", "OutdoorAmbient" }
-- force de 0 à 1. sombre : à quel point le jour baisse.
function Ciel.demander(cle: any, centre: Vector3, couleur: Color3, force: number, sombre: number)
	demandes[cle] = { centre = centre, couleur = couleur, force = force, sombre = sombre, fin = os.clock() + 0.3 }
end

function Ciel.pluieDeCendres(duree: number)
	Ciel.cendresFin = math.max(Ciel.cendresFin, os.clock() + duree)
end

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
			avant = nil
			teinte.Enabled = false
		end
		return
	end
	local o = avant
	if not o then
		o = { Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient, Brightness = Lighting.Brightness }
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
end

return Ciel
