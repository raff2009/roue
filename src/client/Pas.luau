--!strict
-- Un pas de titan : l'anneau de poussière sort sous le pied, à l'instant où il touche le sol, avec la couleur de ce sol.
-- Le sol ne se casse jamais. Les nuages sont gardés en mémoire et réutilisés. Réglages : Config/TitanAnimConfig.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Config = require(Vertige.Config.TitanAnimConfig)
local Contexte = require(script.Parent.Contexte)
local Effets = require(script.Parent.Effets)
local Sons = require(script.Parent.Sons)
local P = Config.Poussiere
local V = Vector3.new
local rgb = Color3.fromRGB
local CLAIR = rgb(206, 192, 168)
local Pas = {}

type Nuage = { bloc: Part, anneau: { ParticleEmitter }, trainee: ParticleEmitter, taille: number, couleur: Color3? }
local nuages: { Nuage } = {}
local suivant = 0

local function tailles(k: number): NumberSequence
	local function t(x: number): number
		return math.min(40, x * k)
	end
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, t(1.1)), NumberSequenceKeypoint.new(0.25, t(3.6)), NumberSequenceKeypoint.new(1, t(7)) })
end
local function nuage(): Nuage
	suivant = suivant % P.reserve + 1
	local ancien = nuages[suivant] :: Nuage?
	if ancien and ancien.bloc.Parent then
		return ancien
	end
	local bloc = Instance.new("Part")
	bloc.Name = "PoussierePas"
	bloc.Size = V(0.2, 0.2, 0.2)
	bloc.Transparency = 1
	bloc.Anchored = true
	bloc.CanCollide, bloc.CanQuery, bloc.CanTouch, bloc.CastShadow = false, false, false, false
	bloc.Parent = Effets.dossier
	local function sortie(angle: number, monte: number): ParticleEmitter
		local a = Instance.new("Attachment")
		-- L'axe qui souffle part vers l'extérieur, presque à plat.
		a.CFrame = CFrame.Angles(0, angle, 0) * CFrame.Angles(-math.pi / 2 + monte, 0, 0)
		a.Parent = bloc
		local e = Effets.emetteur("poussiere", 1, a)
		e.SpreadAngle = Vector2.new(16, 10)
		e.Drag = 2.6
		e.Lifetime = NumberRange.new(P.vie[1], P.vie[2])
		return e
	end
	local anneau = {}
	for i = 1, P.directions do
		anneau[i] = sortie(i / P.directions * math.pi * 2, 0.16)
	end
	local n: Nuage = { bloc = bloc, anneau = anneau, trainee = sortie(math.pi, 0.5), taille = 0, couleur = nil }
	nuages[suivant] = n
	return n
end

local rayon = RaycastParams.new()
rayon.FilterType = Enum.RaycastFilterType.Include
local filtreMap: Instance? = nil
-- La couleur de ce qu'il y a sous le pied : l'herbe, les pavés, la terre, les tuiles.
local function couleurSol(p: Vector3): (Color3, Enum.Material)
	local map = workspace:FindFirstChild("Map")
	if map ~= filtreMap or not filtreMap then
		filtreMap = map
		rayon.FilterDescendantsInstances = if map then { map, workspace.Terrain } else { workspace.Terrain }
	end
	local x = workspace:Raycast(p + V(0, 4, 0), V(0, -14, 0), rayon)
	if not x then
		return rgb(150, 138, 120), Enum.Material.Slate
	end
	if x.Instance:IsA("Terrain") then
		local ok, c = pcall(function()
			return workspace.Terrain:GetMaterialColor(x.Material)
		end)
		return if ok and c then c else rgb(150, 138, 120), Enum.Material.Slate
	end
	return (x.Instance :: BasePart).Color, Enum.Material.Slate
end

-- p : là où le pied se pose. vitesse : celle du titan, en studs par seconde. seuil : ses vitesses de marche et de course, en tailles par seconde.
function Pas.poser(p: Vector3, taille: number, vitesse: Vector3, seuil: { number }, moi: boolean)
	local cam = workspace.CurrentCamera
	local loin = if cam then (cam.CFrame.Position - p).Magnitude else 0
	local allure = vitesse.Magnitude / taille
	local course = math.clamp((allure - seuil[1]) / math.max(0.05, seuil[2] - seuil[1]), 0, 1)
	local T = Config.Tremblement
	local force = math.min(T.maximum, (T.base + T.taille * taille / 40) * (1 + (T.course - 1) * course)) * (if moi then 0.6 else 1)
	Contexte.dire("tremble", p, force, taille * T.portee + 40)
	Contexte.dire("pas", p, taille)
	if not P.active or loin > P.loin then
		return
	end
	local qualite = Contexte.options.qualite
	local simple = loin > P.simple or qualite == "basse"
	local k = taille / 40
	local grosseur = math.max(0.5, math.round(k * P.taille * (1 + (P.tailleCourse - 1) * course) * 4) / 4)
	local c, matiere = couleurSol(p)
	local teinte = c:Lerp(CLAIR, P.pale)
	local n = nuage()
	local plat = V(vitesse.X, 0, vitesse.Z)
	n.bloc.CFrame = if plat.Magnitude > 0.5 then CFrame.lookAlong(p + V(0, 0.3 * k + 0.2, 0), plat.Unit) else CFrame.new(p + V(0, 0.3 * k + 0.2, 0))
	if n.taille ~= grosseur then
		n.taille = grosseur
		local s = tailles(grosseur)
		local v = 7 * math.sqrt(grosseur) * P.vitesse
		for _, e in n.anneau do
			e.Size = s
			e.Speed = NumberRange.new(v * 0.7, v * 1.25)
		end
		n.trainee.Size = s
		n.trainee.Speed = NumberRange.new(v * 0.5, v)
	end
	if n.couleur ~= teinte then
		n.couleur = teinte
		local s = ColorSequence.new(teinte, teinte:Lerp(CLAIR, 0.35))
		for _, e in n.anneau do
			e.Color = s
		end
		n.trainee.Color = s
	end
	-- Une bouffée par direction : ensemble, elles dessinent l'anneau.
	local combien = P.marche + (P.course - P.marche) * course
	for i, e in n.anneau do
		if not simple or i % 2 == 0 then
			local q = if simple then 1 else math.floor(combien) + (if math.random() < combien % 1 then 1 else 0)
			if q > 0 then
				e:Emit(q)
			end
		end
	end
	if course > 0.4 and not simple then
		n.trainee:Emit(P.trainee)
		Effets.gravats(p + V(0, 0.3, 0), P.cailloux * course, math.clamp(0.35 * k, 0.25, 2.2), 9 + 9 * math.sqrt(k), c:Lerp(rgb(110, 104, 96), 0.4), matiere)
	end
end

-- Le nom du son d'un pas : celui que tu as fourni, sinon celui du jeu.
function Pas.son(taille: number, vitesse: number, seuil: { number }): string
	local course = vitesse / taille > (seuil[1] + seuil[2]) / 2
	local a_toi = if course then "pas_course" else "pas_marche"
	return if Sons.existe(a_toi) then a_toi elseif taille < 27 then "pas_leger" else "pas_titan"
end

return Pas
