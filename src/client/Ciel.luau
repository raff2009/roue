--!strict
-- LE CIEL : un seul module décide de la lumière, de la brume, des nuages et du soleil, sur toutes les maps (réglages : Config/MapConfig).
-- Trois états, qui passent en douceur de l'un à l'autre : « bleu » (normal), « sombre » (pendant une transformation), « rouge » (après l'explosion du Colossal).
-- Toujours la journée. Aucun vent : les nuages sont presque immobiles et les cendres tombent tout droit.
local Lighting = game:GetService("Lighting")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.MapConfig)
local Colossal = require(Vertige.Config.ColossalConfig)
local Maths = require(Vertige.Commun.Maths)
local Contexte = require(script.Parent.Contexte)
local Effets = require(script.Parent.Effets)
local Pieces = require(script.Parent.Pieces)
local Ciel = {}
local V = Vector3.new
local rgb = Color3.fromRGB
local BLANC = rgb(255, 255, 255)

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
local voute = objet("Sky", "Ciel", Lighting)
local halo = objet("BloomEffect", "Halo", Lighting)
local teinte = objet("ColorCorrectionEffect", "Teinte", Lighting)
local soleil = objet("SunRaysEffect", "Rayons", Lighting)
voute.CelestialBodiesShown = true
voute.SunAngularSize = 15
voute.StarCount = 0
halo.Intensity, halo.Size, halo.Threshold = 0.4, 24, 1.7
soleil.Spread = 0.6

-------------------------------------------------------------- L'état du ciel
type Etat = { [string]: any }
local function copie(a: Etat): Etat
	return table.clone(a)
end
local function melange(a: Etat, b: Etat, u: number): Etat
	local r: Etat = {}
	for k, x in a do
		local y = b[k]
		r[k] = if typeof(x) == "Color3" then (x :: Color3):Lerp(y, u) else x + (y - x) * u
	end
	return r
end
local depart, but = copie(C.Ciel.bleu), copie(C.Ciel.bleu)
local part, duree = 1, 1
Ciel.etat = "bleu" -- l'état demandé
Ciel.surLumieres = nil :: ((boolean) -> ())? -- prévenu quand les lampes doivent s'allumer

local function actuel(): Etat
	return if part >= 1 then but else melange(depart, but, Maths.doux(part))
end
-- Change l'état en douceur.
function Ciel.passer(nom: string, secondes: number)
	if nom == Ciel.etat then
		return
	end
	depart = copie(actuel())
	but = copie(C.Ciel[nom])
	part, duree = 0, math.max(0.01, secondes)
	Ciel.etat = nom
	if Ciel.surLumieres then
		Ciel.surLumieres(nom == "rouge")
	end
end
-- Change l'état tout de suite : début d'une mission, accueil.
function Ciel.poser(nom: string)
	but = copie(C.Ciel[nom])
	depart = but
	part = 1
	Ciel.etat = nom
	Lighting.ClockTime, Lighting.GeographicLatitude = C.Heure, C.Latitude
	Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = 1, 1
	if Ciel.surLumieres then
		Ciel.surLumieres(nom == "rouge")
	end
	Ciel.avancer(0)
end

-------------------------------------------------------------- Ce qui se pose par-dessus, un court instant
Ciel.force = 0 -- 1 = plein effet
type Demande = { centre: Vector3, couleur: Color3, force: number, sombre: number, fin: number }
local demandes: { [any]: Demande } = {}
-- Une transformation : le ciel passe vers l'état sombre et prend un peu la couleur de l'éclair. force et sombre : de 0 à 1.
function Ciel.demander(cle: any, centre: Vector3, couleur: Color3, force: number, sombre: number)
	demandes[cle] = { centre = centre, couleur = couleur, force = force, sombre = sombre, fin = os.clock() + 0.3 }
end
-- La lumière d'une explosion, qui éclaire toute la map (0 = rien).
local lueur, lueurCouleur, lueurFin = 0, BLANC, 0
function Ciel.eclairer(force: number, couleur: Color3)
	lueur, lueurCouleur, lueurFin = force, couleur, os.clock() + 0.3
end

-------------------------------------------------------------- Les nuages et la coupole rouge
local dossier: Folder? = nil
local nuages: { { x: any, p: Vector3, tour: number, k: Vector3 } } = {}
local coupole: { any } = {}
local PARTS, RAYON = 20, 4600 -- la coupole : 20 parts par bande (Roblox limite chaque pièce à 2048)
local couleurNuages: Color3? = nil
local opacite = -1
local function hasard(i: number, k: number): number
	local n = math.sin(i * 12.9898 + k * 78.233) * 43758.5453
	return n - math.floor(n)
end
local function ranger(): Folder
	local d = dossier
	if not d or not d.Parent then
		local neuf = Instance.new("Folder")
		neuf.Name = "Ciel"
		neuf.Parent = workspace
		d, dossier = neuf, neuf
		nuages, coupole = {}, {}
		couleurNuages, opacite = nil, -1
	end
	return d :: Folder
end
local function installer(x: any, nom: string)
	local p: BasePart = x.p
	p.Name = nom
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Parent = ranger()
end
local function semer()
	ranger()
	local n = C.Nuages.nombre[Contexte.options.qualite] or C.Nuages.nombre.moyenne
	while #nuages > n do
		local x = table.remove(nuages) :: any
		x.x.p:Destroy()
	end
	while #nuages < n do
		local i = #nuages + 1
		local nom = "nuage_" .. (1 + i % 4)
		if not Pieces.pret(nom) then
			return
		end
		local x = Pieces.creer(nom, but.nuages, Enum.Material.SmoothPlastic)
		if not x then
			return
		end
		installer(x, "Nuage")
		-- Répartis tout autour, en spirale : des groupes et de grands trous de bleu, jamais alignés.
		local N = C.Nuages
		local u = (i - 0.5) / N.nombre.haute
		local a = i * 2.39996 + (hasard(i, 1) - 0.5) * 0.9
		local r = N.distance[1] + (N.distance[2] - N.distance[1]) * math.sqrt(u) * (0.85 + 0.3 * hasard(i, 2))
		local t = (N.taille[1] + (N.taille[2] - N.taille[1]) * hasard(i, 3)) * (0.7 + 0.5 * u)
		local y = N.hauteur[1] + (N.hauteur[2] - N.hauteur[1]) * hasard(i, 4)
		table.insert(nuages, { x = x, p = V(math.cos(a) * r, y, math.sin(a) * r), tour = hasard(i, 5) * 6.28, k = V(t, t * (0.75 + 0.3 * hasard(i, 6)), t * (0.8 + 0.4 * hasard(i, 7))) })
		couleurNuages = nil
	end
end
Ciel.centre = V(0, 0, 0) -- autour de quoi les nuages sont posés
local derive = 0
local function peindre(e: Etat, dt: number)
	semer()
	derive += dt * C.Nuages.derive
	for i, n in nuages do
		if n.x and (couleurNuages == nil or i % 8 == math.floor(derive * 20) % 8) then
			Pieces.poser(n.x, CFrame.new(Ciel.centre + n.p + V(derive, 0, derive * 0.3)) * CFrame.Angles(0, n.tour, 0), n.k)
		end
	end
	if couleurNuages ~= e.nuages then
		couleurNuages = e.nuages
		for _, n in nuages do
			n.x.p.Color = e.nuages
		end
	end
	-- La coupole rouge suit la caméra : on ne peut jamais en sortir.
	if e.coupole < 0.999 then
		if #coupole == 0 then
			for i = 1, #C.Coupole do
				local nom = "ciel_" .. i
				if not Pieces.pret(nom) then
					task.spawn(Pieces.preparer, nom)
					return
				end
			end
			for i = 1, #C.Coupole do
				for tranche = 0, PARTS - 1 do
					local x = Pieces.creer("ciel_" .. i, C.Coupole[i], Enum.Material.Neon)
					if x then
						installer(x, "Coupole")
						x.tour = CFrame.Angles(0, tranche / PARTS * math.pi * 2, 0)
						table.insert(coupole, x)
					end
				end
			end
			opacite = -1
		end
		local cam = workspace.CurrentCamera
		for _, x in coupole do
			Pieces.poser(x, CFrame.new(if cam then cam.CFrame.Position else Vector3.zero) * x.tour, V(1, 1, 1) * RAYON)
			if opacite ~= e.coupole then
				x.p.Transparency = e.coupole
			end
		end
		opacite = e.coupole
	elseif #coupole > 0 then
		for _, x in coupole do
			x.p:Destroy()
		end
		table.clear(coupole)
	end
end
-- Prépare les nuages et la coupole d'avance. Peut attendre.
function Ciel.preparer()
	for i = 1, 4 do
		Pieces.preparer("nuage_" .. i)
	end
	for i = 1, #C.Coupole do
		Pieces.preparer("ciel_" .. i)
	end
end

-------------------------------------------------------------- Les cendres
local cendres: ParticleEmitter? = nil
Ciel.cendresFin = 0
function Ciel.pluieDeCendres(secondes: number)
	Ciel.cendresFin = math.max(Ciel.cendresFin, os.clock() + secondes)
end
local function cendrer(t: number)
	if Ciel.etat == "rouge" then
		Ciel.cendresFin = t + 1
	end
	if t < Ciel.cendresFin and not cendres then
		local p = Effets.piece(V(150, 1, 150), CFrame.new(), rgb(0, 0, 0), Enum.Material.SmoothPlastic, 1)
		local e = Effets.emetteur("braise", 1.2, p)
		e.EmissionDirection = Enum.NormalId.Bottom
		e.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 150, 80)), ColorSequenceKeypoint.new(0.35, rgb(168, 140, 130)), ColorSequenceKeypoint.new(1, rgb(96, 88, 86)) })
		e.Lifetime, e.Speed = NumberRange.new(6, 9), NumberRange.new(7, 11)
		e.SpreadAngle, e.Acceleration, e.Drag = Vector2.new(0, 0), Vector3.zero, 0 -- tout droit : il n'y a pas de vent
		e.LightEmission, e.Brightness, e.LightInfluence = 0.2, 1, 0.6
		e.Rate, e.Enabled = Colossal.Cendres[Contexte.options.qualite] or 50, true
		cendres = e
	end
	local e = cendres
	if e then
		local cam = workspace.CurrentCamera
		if cam then
			(e.Parent :: BasePart).CFrame = CFrame.new(cam.CFrame.Position + V(0, 42, 0))
		end
		if t > Ciel.cendresFin then
			e.Enabled = false
			if t > Ciel.cendresFin + 9 then
				(e.Parent :: Instance):Destroy()
				cendres = nil
			end
		end
	end
end

-------------------------------------------------------------- Chaque image
local dernier: Etat? = nil
function Ciel.avancer(dt: number)
	local t = os.clock()
	if part < 1 then
		part = math.min(1, part + dt / duree)
	end
	cendrer(t)
	local d: Demande? = nil
	for cle, x in demandes do
		if t > x.fin then
			demandes[cle] = nil
		elseif not d or x.force > d.force then
			d = x
		end
	end
	if t > lueurFin then
		lueur = 0
	end
	local f = if d then d.force else 0
	Ciel.force = f
	local e = actuel()
	if d and f > 0.002 then
		e = melange(e, C.Ciel.sombre, math.clamp(d.sombre * f, 0, 1) * (if Ciel.etat == "rouge" then 0.4 else 1))
		e.coupole = actuel().coupole
		e.teinte = (e.teinte :: Color3):Lerp(d.couleur, 0.3 * f)
		e.ombres = (e.ombres :: Color3):Lerp(d.couleur, 0.22 * f)
		e.interieur = (e.interieur :: Color3):Lerp(d.couleur, 0.16 * f)
	end
	if lueur > 0.002 then
		e = copie(e)
		local k = math.min(1, lueur)
		e.exposition += 1.1 * lueur * Contexte.confort()
		e.teinte = (e.teinte :: Color3):Lerp(lueurCouleur, 0.55 * k)
		e.ombres = (e.ombres :: Color3):Lerp(lueurCouleur, 0.75 * k)
		e.brume = (e.brume :: Color3):Lerp(lueurCouleur, 0.6 * k)
		e.nuages = (e.nuages :: Color3):Lerp(lueurCouleur, 0.7 * k)
	end
	peindre(e, dt)
	if dernier == e then
		return -- rien n'a changé : on ne touche à rien
	end
	dernier = if e == but then e else nil
	Lighting.Brightness, Lighting.ExposureCompensation = e.lumiere, e.exposition
	Lighting.Ambient, Lighting.OutdoorAmbient = e.interieur, e.ombres
	air.Color, air.Decay = e.brume, e.fond
	air.Density, air.Offset, air.Haze, air.Glare = e.densite, e.decalage, e.voile, e.eclat
	teinte.TintColor, teinte.Contrast, teinte.Saturation = e.teinte, e.contraste, e.saturation
	soleil.Intensity = e.rayons
end

function Ciel.qualite()
	local q = Contexte.options.qualite
	halo.Enabled = q ~= "basse"
	soleil.Enabled = q ~= "basse"
	Lighting.GlobalShadows = q ~= "basse"
end
Contexte.sur("options", Ciel.qualite)

function Ciel.demarrer()
	-- Le ciel rouge est décidé par le serveur : tous les joueurs de la partie le voient, même ceux qui arrivent après.
	local function lire()
		local nom = workspace:GetAttribute("Ciel")
		if nom == "rouge" then
			Ciel.passer("rouge", Colossal.CielEn)
		elseif Ciel.etat == "rouge" then
			Ciel.passer("bleu", 1)
		end
	end
	workspace:GetAttributeChangedSignal("Ciel"):Connect(lire)
	Ciel.poser("bleu")
	Ciel.qualite()
	lire()
	task.spawn(Ciel.preparer)
end

return Ciel
