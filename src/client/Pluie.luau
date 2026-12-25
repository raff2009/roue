--!strict
-- La pluie : gouttes poussées par le vent autour de la caméra, éclaboussures au sol, et presque rien quand on est à l'abri.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Maths = require(Vertige.Commun.Maths)
local Contexte = require(script.Parent.Contexte)
local Effets = require(script.Parent.Effets)
local Sons = require(script.Parent.Sons)
local Vent = require(script.Parent.Vent)
local Vie = require(script.Parent.Vie)
local Pluie = {}
local V = Vector3.new

local nappe: BasePart? = nil
local gouttes: ParticleEmitter? = nil
local bruit: any = nil
local abri = 0 -- 0 dehors, 1 à l'abri
local force = 0
local reste, avantAbri = 0, 0

local function creer(): ParticleEmitter
	local p = Instance.new("Part")
	p.Name = "Pluie"
	p.Size = V(84, 1, 84)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Parent = Effets.dossier
	local e = Instance.new("ParticleEmitter")
	e.Name = "Gouttes"
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Orientation = Enum.ParticleOrientation.VelocityParallel
	e.Size = NumberSequence.new(1.5)
	e.Squash = NumberSequence.new(2.9)
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.85), NumberSequenceKeypoint.new(0.2, 0.55), NumberSequenceKeypoint.new(1, 0.7) })
	e.Color = ColorSequence.new(Color3.fromRGB(206, 218, 232))
	e.LightEmission, e.LightInfluence = 0.1, 1
	e.Lifetime = NumberRange.new(0.55, 0.7)
	e.Speed = NumberRange.new(92, 118)
	e.EmissionDirection = Enum.NormalId.Bottom
	e.SpreadAngle = Vector2.new(1.5, 1.5)
	e.Rate = 0
	e.Parent = p
	nappe, gouttes = p, e
	return e
end

function Pluie.avancer(dt: number)
	local cam = workspace.CurrentCamera
	local actif = Vent.pluie and Contexte.carte ~= nil and (Contexte.ecran == "jeu" or Contexte.ecran == "chargement" or Contexte.ecran == "resultats")
	force = Maths.versNombre(force, if actif then 1 else 0, 1.5, dt)
	if force < 0.01 or not cam then
		if gouttes then
			(gouttes :: ParticleEmitter).Rate = 0
		end
		if bruit then
			bruit.fermer()
			bruit = nil
		end
		return
	end
	local e = gouttes or creer()
	local p = nappe :: BasePart
	local oeil = cam.CFrame.Position
	avantAbri -= dt
	if avantAbri < 0 and Vie.map then
		avantAbri = 0.2
		local f = RaycastParams.new()
		f.FilterType = Enum.RaycastFilterType.Include
		f.FilterDescendantsInstances = { Vie.map }
		Pluie.dessous = workspace:Raycast(oeil, V(0, 70, 0), f) ~= nil
	end
	abri = Maths.versNombre(abri, if Pluie.dessous then 1 else 0, 5, dt)
	local q = Vent.qualite().pluie
	-- Le vent couche la pluie : la nappe est décalée pour que les gouttes arrivent autour du joueur.
	local biais = Vent.dir * (0.16 + 0.2 * Vent.force)
	local haut = V(0, 1, 0) - biais
	local avance = cam.CFrame.LookVector * V(1, 0, 1) * 16
	local centre = oeil + avance + haut * 34
	p.CFrame = CFrame.fromMatrix(centre, haut:Cross(V(0, 0, 1)).Unit, haut.Unit)
	e.Rate = 620 * q * force * (1 - abri * 0.92)
	if not bruit then
		bruit = Sons.boucle("pluie")
	end
	bruit.regler(force * (1 - abri * 0.55), 1 - abri * 0.12)
	-- Éclaboussures sur le sol et les toits
	reste += dt * 34 * q * force * (1 - abri)
	while reste > 1 do
		reste -= 1
		local a, d = math.random() * 6.28, 3 + math.random() * 34
		local ici = oeil + avance * 0.8 + V(math.cos(a) * d, 0, math.sin(a) * d)
		local y = Vie.sol(ici.X, oeil.Y, ici.Z)
		if math.abs(y - oeil.Y) < 14 then
			Effets.souffle("goutte", V(ici.X, y + 0.1, ici.Z), 1, 1)
		end
	end
end
Pluie.dessous = false
return Pluie
