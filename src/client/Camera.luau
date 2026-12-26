--!strict
-- La caméra : troisième personne, souris bloquée, ressorts amortis, champ de vision qui suit la vitesse,
-- jamais à travers un mur. Les autres fichiers peuvent la prendre en main un moment (scène, menu).
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.Camera)
local Vol_ = require(Vertige.Config.Vol)
local Maths = require(Vertige.Commun.Maths)
local Contexte = require(script.Parent.Contexte)
local Camera = {}
local V = Vector3.new

Camera.lacet = 0 -- regard gauche-droite
Camera.tangage = -0.1 -- regard haut-bas
Camera.vitesse = Vector3.zero -- donnée par Vol
Camera.virage = 0 -- inclinaison voulue, de -1 à 1
Camera.recul = 0 -- coup de recul bref du champ de vision
Camera.ajout = 0 -- champ de vision ajouté (gaz)
Camera.libre = nil :: ((number, CFrame, number) -> (CFrame?, number?))? -- prise en main par une scène
Camera.visee = false -- en jeu : la souris a le droit de se bloquer au centre
Camera.verrou = false -- la souris est bloquée au centre. Touche Ctrl : bloquer ou libérer
local clicDroit = false -- souris libre : le clic droit maintenu tourne la caméra
Camera.charge = 0 -- position d'attaque : la caméra se rapproche (0 à 1)
Camera.approche = 0 -- en titan : 0,1 = un dixième plus près, pendant qu'une capacité se forme
Camera.tension = 0 -- câble qui tire : léger recul
Camera.suivi = nil :: BasePart? -- allié regardé quand on est hors de combat

local pivot: Vector3? = nil
local champ = C.ChampRepos
local roulis = 0
local distance = C.Distance
local secousse, phase = 0, 0
local zoom, bas, approche = 0, 0, 0
Camera.pres = 0 -- un titan tout près (0 à 1)
local fondu, de, deChamp = 1, CFrame.identity, 70
local dureeFondu = 0.4
Camera.dernier = CFrame.identity

local filtre = RaycastParams.new()
filtre.FilterType = Enum.RaycastFilterType.Include
filtre.IgnoreWater = true
filtre.RespectCanCollide = true

function Camera.regard(): Vector3
	return (CFrame.Angles(0, Camera.lacet, 0) * CFrame.Angles(Camera.tangage, 0, 0)).LookVector
end
-- Rayon du viseur : de la caméra vers l'avant.
function Camera.rayon(): (Vector3, Vector3)
	local cf = Camera.dernier
	return cf.Position, cf.LookVector
end

function Camera.secouer(force: number)
	secousse = math.min(1.6, math.max(secousse, force))
end
Contexte.sur("tremble", function(p: Vector3, force: number, portee: number)
	local d = (p - Camera.dernier.Position).Magnitude
	if d < portee then
		Camera.secouer(force * (1 - d / portee) ^ 1.5)
	end
end)

-- Choc dans le sens d'un coup : la caméra part de ce côté puis revient.
local choc, chocV = Vector3.zero, Vector3.zero
function Camera.choquer(dir: Vector3, force: number)
	if dir.Magnitude > 0.01 then
		chocV += dir.Unit * force * 26 * C.Secousse * Contexte.confort()
	end
	Camera.secouer(force * 0.45)
end

-- Passe en douceur de la vue actuelle à la suivante.
function Camera.fondre(duree: number)
	fondu, de, deChamp, dureeFondu = 0, Camera.dernier, champ, duree
end
function Camera.placer(lacet: number, tangage: number?)
	Camera.lacet = lacet
	Camera.tangage = tangage or -0.1
	pivot = nil
end

function Camera.tourner(d: Vector2, sensibilite: number)
	local k = sensibilite * (Contexte.options.sensibilite or 1) * (champ / 80)
	local sens = if Contexte.options.inverser then -1 else 1
	Camera.lacet = (Camera.lacet - d.X * k) % (math.pi * 2)
	Camera.tangage = math.clamp(Camera.tangage - d.Y * k * sens, math.rad(C.AngleBas), math.rad(C.AngleHaut))
end

-- Place la caméra sans qu'un mur ne cache `regard`.
function Camera.degager(oeil: Vector3, regard: Vector3): Vector3
	local d = oeil - regard
	if d.Magnitude < 0.05 then
		return oeil
	end
	local r = workspace:Spherecast(regard, C.RayonMur, d, filtre)
	if r and r.Normal.Y > 0.7 then
		-- C'est le sol, pas un mur : la caméra passe un peu plus haut au lieu de se coller à ce qu'elle regarde.
		oeil = V(oeil.X, math.max(oeil.Y, r.Position.Y + C.RayonMur + 0.6), oeil.Z)
		regard = V(regard.X, math.max(regard.Y, r.Position.Y + C.RayonMur + 0.6), regard.Z)
		d = oeil - regard
		r = workspace:Spherecast(regard, C.RayonMur, d, filtre)
	end
	return if r then regard + d * math.max(0.12, (r.Distance - 0.5) / d.Magnitude) else oeil
end

local function jeu(dt: number): (CFrame, number)
	local racine = if Camera.suivi and Camera.suivi.Parent then Camera.suivi else Contexte.racine
	local forme = Contexte.forme
	local v = Camera.vitesse
	local cible = if racine then racine.Position else (pivot or Vector3.zero)
	local part = Maths.plage(v.Magnitude, 30, Vol_.VitesseMax)
	local hauteur, epaule, recul, champVoulu = C.Hauteur, C.Epaule, C.Distance + C.DistanceVitesse * part, C.ChampRepos + (C.ChampVitesse - C.ChampRepos) * part
	if forme then
		local k = forme.taille / 54
		hauteur, epaule = forme.taille * 0.78, 12 * k
		approche = Maths.versNombre(approche, Camera.approche, 3, dt)
		recul, champVoulu = C.DistanceTitan * k * (1 - approche), C.ChampTitan + 8 * part
	end
	if not forme then
		-- Clic maintenu : on se rapproche et le champ se resserre. À la frappe, tout s'ouvre d'un coup.
		zoom = Maths.versNombre(zoom, Camera.charge, if Camera.charge > zoom then 6 else 16, dt)
		recul *= 1 - C.RapprocheCharge * zoom
		champVoulu -= C.ChampCharge * zoom
		recul += C.ReculCable * Camera.tension
		-- Près d'un titan, la caméra descend un peu : on le voit immense.
		bas = Maths.versNombre(bas, Camera.pres, 2.5, dt)
		hauteur -= C.DescenteTitan * bas
		epaule *= 1 - 0.3 * bas
	end
	-- Le pivot rattrape le joueur : plus il va vite, plus il colle, pour ne jamais le perdre.
	local but = cible + v * C.Avance * (if forme then 0 else 1)
	local p = pivot or but
	if (p - but).Magnitude > 160 then
		p = but
	end
	p = p:Lerp(but, Maths.lissage(C.Souplesse + v.Magnitude * 0.08, dt))
	pivot = p
	distance = Maths.versNombre(distance, recul, 5, dt)
	champ = Maths.versNombre(champ, champVoulu + Camera.ajout + Camera.recul, 6, dt)
	Camera.recul = Maths.versNombre(Camera.recul, 0, 9, dt)
	local penche = if Contexte.options.inclinaison == false then 0 else 1
	roulis = Maths.versNombre(roulis, math.rad(C.InclinaisonMax) * math.clamp(Camera.virage, -1, 1) * penche, 5, dt)
	local rot = CFrame.Angles(0, Camera.lacet, 0) * CFrame.Angles(Camera.tangage, 0, 0)
	-- Jamais à travers un mur : l'épaule se rapproche, puis la caméra avance si quelque chose gêne.
	local carte = workspace:FindFirstChild("Map")
	filtre.FilterDescendantsInstances = { carte or workspace.Terrain, workspace.Terrain }
	local tete = Camera.degager(p + V(0, hauteur, 0) + rot.RightVector * epaule, p + V(0, hauteur, 0))
	local vers = -rot.LookVector * distance
	local r = workspace:Spherecast(tete, C.RayonMur, vers, filtre)
	local d = if r then math.max(1.5, r.Distance) else distance
	if d < distance then
		distance = d
	end
	return CFrame.new(tete + -rot.LookVector * d) * rot * CFrame.Angles(0, 0, roulis), champ
end

-- Vue derrière l'épaule d'un titan, pour finir la scène exactement où le jeu reprend.
function Camera.vueTitan(pied: Vector3, taille: number): CFrame
	local k = taille / 54
	local rot = CFrame.Angles(0, Camera.lacet, 0) * CFrame.Angles(Camera.tangage, 0, 0)
	local cou = pied + V(0, 3 + taille * 0.78, 0)
	local tete = Camera.degager(cou + rot.RightVector * 12 * k, cou)
	return CFrame.new(Camera.degager(tete - rot.LookVector * C.DistanceTitan * k, tete)) * rot
end
local function avancer(dt: number)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	cam.CameraType = Enum.CameraType.Scriptable
	if Camera.visee and Camera.verrou and not Contexte.bloque then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		UserInputService.MouseIconEnabled = false
		Camera.tourner(UserInputService:GetMouseDelta(), C.Sensibilite)
	elseif Camera.visee and clicDroit and not Contexte.bloque then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
		UserInputService.MouseIconEnabled = true
		Camera.tourner(UserInputService:GetMouseDelta(), C.Sensibilite)
	else
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	end
	local cf, f = jeu(dt)
	local prise = Camera.libre
	if prise then
		local a, b = prise(dt, cf, f)
		cf, f = a or cf, b or f
	end
	if fondu < 1 then
		fondu = math.min(1, fondu + dt / dureeFondu)
		local u = Maths.doux(fondu)
		cf = de:Lerp(cf, u)
		f = deChamp + (f - deChamp) * u
	end
	Camera.dernier = cf
	-- Secousse : bruit doux, jamais un tremblement sec.
	secousse = Maths.versNombre(secousse, 0, 4.5, dt)
	phase += dt
	local s = secousse * secousse * C.Secousse * Contexte.confort()
	if s > 0.0005 then
		local t = phase * 26
		local function bruit(k: number): number
			return math.sin(t * k) * 0.6 + math.sin(t * k * 1.93 + 1.7) * 0.4
		end
		cf = cf * CFrame.new(bruit(0.9) * s * 0.7, bruit(1.1) * s * 0.7, 0) * CFrame.Angles(bruit(1.3) * s * 0.022, bruit(1) * s * 0.022, bruit(0.8) * s * 0.03)
	end
	-- Choc orienté : un ressort sec, amorti en moins d'un quart de seconde.
	chocV += (-choc * 420 - chocV * 30) * math.min(dt, 1 / 30)
	choc += chocV * math.min(dt, 1 / 30)
	if choc.Magnitude > 0.003 then
		cf += choc
	end
	cam.CFrame = cf
	cam.Focus = cf * CFrame.new(0, 0, -20)
	cam.FieldOfView = math.clamp(f, 20, 118)
	Contexte.dire("image", dt)
end

-- La souris se bloque au centre ou se libère (touche Ctrl).
function Camera.verrouiller(oui: boolean)
	if Camera.verrou ~= oui then
		Camera.verrou = oui
		Contexte.dire("souris", oui)
	end
end
-- En arrivant sur la map, la souris est libre. Sans clavier (téléphone, manette), il n'y a rien à bloquer : la visée est prête tout de suite.
function Camera.arriver()
	Camera.visee = true
	Camera.verrou = not UserInputService.KeyboardEnabled
	Contexte.dire("souris", Camera.verrou)
end

function Camera.demarrer()
	Contexte.sur("appui", function(action: string)
		if action == "souris" and Camera.visee and not Contexte.bloque and not Contexte.enScene then
			Camera.verrouiller(not Camera.verrou)
		end
	end)
	UserInputService.InputBegan:Connect(function(i: InputObject, pris: boolean)
		if i.UserInputType == Enum.UserInputType.MouseButton2 and not pris then
			clicDroit = true
		end
	end)
	UserInputService.InputEnded:Connect(function(i: InputObject)
		if i.UserInputType == Enum.UserInputType.MouseButton2 then
			clicDroit = false
		end
	end)
	RunService:BindToRenderStep("VertigeCamera", Enum.RenderPriority.Camera.Value + 1, avancer)
end

return Camera
