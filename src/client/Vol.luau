--!strict
-- Le mouvement du soldat. Une seule machine à états décide de tout : Sol, Saut, Vol libre, Accroché,
-- Poussée, Bond arrière, Réception, puis Transformation, Colosse et Éjection (autres fichiers).
-- Le client contrôle son personnage : chaque touche agit dès l'image suivante.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.Vol)
local MoteurVol = require(Vertige.Commun.MoteurVol)
local Maths = require(Vertige.Commun.Maths)
local Reseau = require(Vertige.Commun.Reseau)
local Contexte = require(script.Parent.Contexte)
local Entrees = require(script.Parent.Entrees)
local Camera = require(script.Parent.Camera)
local Cables = require(script.Parent.Cables)
local RenduTitans = require(script.Parent.RenduTitans)
local Effets = require(script.Parent.Effets)
local Sons = require(script.Parent.Sons)
local Vol = {}
local V = Vector3.new
local HAUT = V(0, 1, 0)
local RAYON = 1.3 -- largeur du corps pour les murs

Vol.etat = "Sol" -- nom de l'état en cours
Vol.mode = "sol" -- "sol", "air", "glisse" ou "arret"
Vol.moteur = MoteurVol.nouvelEtat(Vector3.zero, C.Gaz)
Vol.pousse = false -- le gaz sort en ce moment
Vol.debutGaz = -9 -- heure du départ de la poussée
Vol.ralenti = 0 -- arrêt visuel après un coup, en secondes
Vol.pose = nil :: string? -- pose forcée un court instant : "roulade", "bond", "double"
Vol.finPose = 0
Vol.repere = { G = false, D = false } -- le câble peut-il s'accrocher ?
Vol.virage = 0
Vol.sol = true
type Prise = { point: Vector3, titan: any?, os: number?, ancre: Vector3?, distance: number }
type Cote = { etat: string, prise: Prise?, arrivee: number, avant: Vector3?, danger: number }
Vol.cables = { G = { etat = "range", prise = nil, arrivee = 0, avant = nil, danger = 0 }, D = { etat = "range", prise = nil, arrivee = 0, avant = nil, danger = 0 } } :: { [string]: Cote }

local anti: VectorForce, redresse: AlignOrientation
local double = true -- double saut disponible
local appuiEspace, quitteSol, finBond = -9, -9, 0
local attendue: Vector3? = nil -- vitesse demandée à l'image d'avant
local hauteur = 3
local corpsHaut, corpsAvant = HAUT, V(0, 0, -1)
local lacetAvant = 0
local boucleGaz: any, boucleVent: any = nil, nil

local filtre = RaycastParams.new()
filtre.FilterType = Enum.RaycastFilterType.Include
filtre.IgnoreWater = true
local solide = RaycastParams.new()
solide.FilterType = Enum.RaycastFilterType.Include
solide.IgnoreWater = true
solide.RespectCanCollide = true
local function decor()
	local map = workspace:FindFirstChild("Map")
	local l: { Instance } = if map then { map, workspace.Terrain } else { workspace.Terrain }
	filtre.FilterDescendantsInstances = l
	solide.FilterDescendantsInstances = l
end
Vol.solide = solide

local function moi(cote: string): string
	return Contexte.joueur.UserId .. cote
end
local function cableDe(cote: string): any
	return if cote == "G" then Vol.moteur.gauche else Vol.moteur.droite
end

-------------------------------------------------------------- Personnage
function Vol.preparer(perso: Model, racine: BasePart, humanoide: Humanoid, gazMax: number, lacet: number)
	decor()
	local att = Instance.new("Attachment")
	att.Name = "Vol"
	att.Parent = racine
	anti = Instance.new("VectorForce")
	anti.Name = "Apesanteur"
	anti.ApplyAtCenterOfMass = true
	anti.RelativeTo = Enum.ActuatorRelativeTo.World
	anti.Attachment0 = att
	anti.Enabled = false
	anti.Force = Vector3.zero
	anti.Parent = racine
	redresse = Instance.new("AlignOrientation")
	redresse.Name = "Orientation"
	redresse.Mode = Enum.OrientationAlignmentMode.OneAttachment
	redresse.Attachment0 = att
	redresse.Responsiveness = 42
	redresse.MaxTorque = math.huge
	redresse.MaxAngularVelocity = math.huge
	redresse.Enabled = false
	redresse.Parent = racine
	hauteur = humanoide.HipHeight + racine.Size.Y / 2
	humanoide.WalkSpeed = C.VitesseMarche
	humanoide.AutoRotate = true
	for _, e in { "Climbing", "Swimming", "FallingDown", "Ragdoll", "Seated", "Jumping", "PlatformStanding" } do
		humanoide:SetStateEnabled((Enum.HumanoidStateType :: any)[e], false)
	end
	Vol.moteur = MoteurVol.nouvelEtat(racine.Position, gazMax)
	Vol.mode, Vol.etat = "sol", "Sol"
	Vol.cables = { G = { etat = "range", prise = nil, arrivee = 0, avant = nil, danger = 0 }, D = { etat = "range", prise = nil, arrivee = 0, avant = nil, danger = 0 } }
	Vol.ralenti, Vol.pousse = 0, false
	double, attendue = true, nil
	corpsAvant = CFrame.Angles(0, lacet, 0).LookVector
	corpsHaut = HAUT
	if boucleGaz then
		boucleGaz.fermer()
		boucleVent.fermer()
	end
	boucleGaz = Sons.boucle("gaz", racine)
	boucleVent = Sons.boucle("vent", nil)
	local eq = perso:WaitForChild("Equipement", 5)
	for _, n in { "GazG", "GazD" } do
		local g = eq and eq:FindFirstChild(n)
		local a = g and g:FindFirstChild("Jet")
		if a then
			local e = Effets.emetteur("gaz", 1, a)
			e.EmissionDirection = Enum.NormalId.Front
			e.Rate = 70
		end
	end
end

local function jets(oui: boolean)
	local perso = Contexte.perso
	local eq = perso and perso:FindFirstChild("Equipement")
	for _, n in { "GazG", "GazD" } do
		local g = eq and eq:FindFirstChild(n)
		local a = g and g:FindFirstChild("Jet")
		local e = a and a:FindFirstChildOfClass("ParticleEmitter")
		if e then
			e.Enabled = oui
		end
	end
end

local function passer(mode: string)
	local h, r = Contexte.humanoide, Contexte.racine
	if not h or not r or Vol.mode == mode then
		return
	end
	local avant = Vol.mode
	Vol.mode = mode
	local volant = mode ~= "sol"
	anti.Enabled = volant
	redresse.Enabled = volant
	h.AutoRotate = not volant
	if volant then
		h:ChangeState(Enum.HumanoidStateType.Physics)
		if avant == "sol" then
			Vol.moteur.position = r.Position
			Vol.moteur.vitesse = r.AssemblyLinearVelocity
			corpsHaut, corpsAvant = r.CFrame.UpVector, r.CFrame.LookVector
			attendue = nil
		end
	else
		h:ChangeState(Enum.HumanoidStateType.Running)
		local plat = Maths.unite(Maths.plat(r.CFrame.LookVector))
		r.CFrame = CFrame.lookAt(r.Position, r.Position + plat)
		r.AssemblyAngularVelocity = Vector3.zero
		attendue = nil
	end
end
Vol.passer = passer

local function applique(r: BasePart, u: Vector3)
	anti.Force = HAUT * (r.AssemblyMass * workspace.Gravity)
	r:ApplyImpulse((u - r.AssemblyLinearVelocity) * r.AssemblyMass)
	attendue = u
end
Vol.applique = applique

-- Coupe ou rend la main (scène, titan, prise).
function Vol.arreter()
	Vol.lacherTout()
	passer("arret")
	Vol.pousse = false
	jets(false)
	if boucleGaz then
		boucleGaz.regler(0)
		boucleVent.regler(0)
	end
end
function Vol.reprendre(vitesse: Vector3)
	local r = Contexte.racine
	if not r then
		return
	end
	Vol.mode = "arret"
	passer("air")
	Vol.moteur.position = r.Position
	Vol.moteur.vitesse = vitesse
	r.AssemblyLinearVelocity = vitesse
	double = true
	attendue = nil
end
function Vol.pousser(v: Vector3)
	if Vol.mode == "arret" then
		return
	end
	passer("air")
	Vol.moteur.vitesse += v
end

-------------------------------------------------------------- Câbles
-- Cherche une prise pour un côté : droit devant, puis de plus en plus large autour du viseur.
function Vol.viser(cote: string): Prise?
	local r = Contexte.racine
	if not r then
		return nil
	end
	local origine, dir = Camera.rayon()
	local a = math.rad(C.EcartVisee) * (if cote == "G" then 1 else -1)
	local cf = CFrame.lookAt(Vector3.zero, dir)
	dir = (cf * CFrame.Angles(0, a, 0)).LookVector
	local portee = C.Portee * Contexte.portee
	local ici = r.Position
	-- Le rayon part à hauteur du joueur, pas derrière lui.
	local debut = math.max(0, (ici - origine):Dot(dir))
	origine += dir * debut
	local function essayer(large: number): Prise?
		local x = if large == 0 then workspace:Raycast(origine, dir * portee, filtre) else workspace:Spherecast(origine, large, dir * portee, filtre)
		local t, dt, os_, ancre = RenduTitans.viser(origine, dir, portee, large)
		local sauf = Contexte.pris
		if t and dt and (not x or dt < x.Distance) and not (sauf and sauf.id == t.id) then
			local p = t.corps.monde[os_] * (ancre :: Vector3)
			return { point = p, titan = t, os = os_, ancre = ancre, distance = (p - ici).Magnitude }
		elseif x then
			return { point = x.Position, titan = nil, os = nil, ancre = nil, distance = (x.Position - ici).Magnitude }
		end
		return nil
	end
	for _, large in { 0, C.RayonAide * 0.25, C.RayonAide * 0.5, C.RayonAide } do
		local p = essayer(large)
		if p and p.distance <= portee and p.distance > 7 then
			-- Un mur entre le joueur et la prise ? Le grappin se plante dedans.
			local vers = p.point - ici
			local gene = workspace:Raycast(ici, vers * 0.97, filtre)
			if gene and gene.Distance < p.distance - 6 then
				if gene.Distance > 7 then
					return { point = gene.Position, titan = nil, os = nil, ancre = nil, distance = gene.Distance }
				end
				continue
			end
			return p
		end
	end
	return nil
end

function Vol.tirer(cote: string)
	local c = Vol.cables[cote]
	local perso = Contexte.perso
	if c.etat ~= "range" or not perso or Vol.mode == "arret" then
		return
	end
	local prise = Vol.viser(cote)
	local hanche = Cables.hanche(perso, cote)
	if not prise then
		local _, dir = Camera.rayon()
		local but = hanche() + dir * math.min(200, C.Portee * 0.6)
		c.etat = "rate"
		c.arrivee = os.clock() + 0.75
		Cables.lancer(moi(cote), hanche, function()
			return but
		end, true)
		return
	end
	c.etat = "vole"
	c.prise = prise
	c.avant = nil
	c.arrivee = os.clock() + math.max(0.02, prise.distance / C.VitesseGrappin)
	Cables.lancer(moi(cote), hanche, function()
		return Vol.pointPrise(c)
	end, false)
	Reseau.Cable:FireServer(cote, "lance", prise.point)
end

function Vol.pointPrise(c: Cote): Vector3
	local p = c.prise :: Prise
	if p.titan and not p.titan.mort then
		p.point = p.titan.corps.monde[p.os :: number] * (p.ancre :: Vector3)
	end
	return p.point
end

function Vol.lacher(cote: string)
	local c = Vol.cables[cote]
	if c.etat == "range" then
		return
	end
	local etait = c.etat
	c.etat = "range"
	c.prise = nil
	c.danger = 0
	Cables.lacher(moi(cote))
	if etait ~= "rate" then
		Reseau.Cable:FireServer(cote, "lache")
	end
	if etait == "accroche" then
		local bonus = MoteurVol.decrocher(Vol.moteur, cableDe(cote), C)
		if bonus and Vol.mode == "air" then
			Sons.jouer("decrochage_parfait", nil, 1)
			Camera.recul = 7
			Contexte.dire("bonus")
		end
	end
end
function Vol.lacherTout()
	Vol.lacher("G")
	Vol.lacher("D")
end
function Vol.accroche(): boolean
	return Vol.moteur.gauche.accroche or Vol.moteur.droite.accroche
end

local function suivreCables(dt: number)
	local perso = Contexte.perso :: Model
	for _, cote in { "G", "D" } do
		local c = Vol.cables[cote]
		local m = cableDe(cote)
		local prise = c.prise
		if c.etat == "rate" and os.clock() > c.arrivee then
			c.etat = "range"
		elseif prise and prise.titan and (prise.titan.mort or not RenduTitans.liste[prise.titan.id]) then
			Vol.lacher(cote) -- le titan s'évapore : plus rien à tenir
		elseif c.etat == "vole" and os.clock() >= c.arrivee and prise then
			c.etat = "accroche"
			local p = Vol.pointPrise(c)
			MoteurVol.accrocher(Vol.moteur, m, p, C)
			double = true
			Cables.accrocher(moi(cote), Cables.hanche(perso, cote), function()
				return if c.prise then Vol.pointPrise(c) else p
			end)
			if prise.titan then
				Reseau.Cable:FireServer(cote, "accroche", prise.ancre, prise.titan.id, prise.os)
			else
				Reseau.Cable:FireServer(cote, "accroche", p)
			end
		elseif c.etat == "accroche" and prise and prise.titan then
			-- Le point d'accroche bouge avec le titan.
			local p = Vol.pointPrise(c)
			local avant = c.avant or p
			local vp = (p - avant) / math.max(dt, 1e-3)
			m.point = p
			m.vitessePoint = if vp.Magnitude > 160 then vp.Unit * 160 else vp
			c.avant = p
		end
	end
end

-------------------------------------------------------------- Sol et murs
local function dessous(p: Vector3, marge: number): RaycastResult?
	return workspace:Spherecast(p + HAUT, 0.85, V(0, -(hauteur + 1 + marge - 0.85), 0), solide)
end

local function atterrir(r: BasePart, x: RaycastResult)
	local m = Vol.moteur
	local v = m.vitesse
	local chute = -v.Y
	local plat = Maths.plat(v)
	double = true
	Vol.finBond = 0
	m.mur, m.normaleMur = 0, nil
	Sons.jouer("reception", x.Position, math.clamp(chute / 90, 0.25, 1))
	if chute > 30 then
		Effets.souffle("poussiere", x.Position, if chute > 90 then 8 else 4, 0.6 + chute / 160)
	end
	if chute > C.VitesseRoulade then
		Camera.secouer(0.5)
	end
	if plat.Magnitude > C.VitesseGlissade or chute > C.VitesseRoulade then
		m.vitesse = plat * C.GardeReception
		if chute > C.VitesseRoulade then
			Vol.pose, Vol.finPose = "roulade", os.clock() + 0.55
			if plat.Magnitude < 30 then
				m.vitesse = Maths.unite(Maths.plat(Camera.regard())) * 34
			end
		end
		Sons.jouer("glissade", x.Position, 1)
		Vol.etat = "Réception"
		passer("glisse")
	else
		Vol.etat = "Sol"
		passer("sol")
		r.AssemblyLinearVelocity = plat
	end
end

local function sauter(r: BasePart)
	appuiEspace = -9
	local v = if Vol.mode == "sol" then r.AssemblyLinearVelocity else Vol.moteur.vitesse
	local dir = Entrees.direction()
	passer("air")
	Vol.moteur.position = r.Position
	Vol.moteur.vitesse = V(v.X, C.Saut, v.Z) + CFrame.Angles(0, Camera.lacet, 0) * dir * 6
	Vol.etat = "Saut"
	quitteSol = -9
	Sons.jouer("saut", r, 1)
end

local function glisseSur(delta: Vector3, r: BasePart, m: any): (Vector3, RaycastResult?)
	-- Balaye le corps le long du trajet, au plus trois fois, et suit les surfaces rencontrées.
	local p = r.Position
	local fait = Vector3.zero
	for _ = 1, 3 do
		local l = delta.Magnitude
		if l < 1e-4 then
			break
		end
		local x = workspace:Spherecast(p + fait, RAYON, delta * (1 + 0.6 / l), solide)
		if not x or x.Distance > l + 0.4 then
			return fait + delta, nil
		end
		local n = x.Normal
		if n.Y > 0.62 and m.vitesse.Y <= 2 then
			return fait + delta.Unit * math.max(0, x.Distance - 0.05), x
		end
		local avance = delta.Unit * math.max(0, x.Distance - 0.1)
		fait += avance
		if not MoteurVol.toucherMur(m, n, C) then
			local vn = m.vitesse:Dot(n)
			if vn < 0 then
				m.vitesse -= n * vn
			end
		end
		local reste = delta - avance
		delta = reste - n * math.min(0, reste:Dot(n))
	end
	return fait, nil
end

-------------------------------------------------------------- Une image de mouvement
local function orienter(dt: number, m: any)
	local v = m.vitesse
	local vite = v.Magnitude
	local plat = Maths.plat(v)
	local part = Maths.plage(vite, 20, 160)
	local av = if plat.Magnitude > 14 then plat.Unit else Maths.unite(Maths.plat(Camera.regard()))
	-- Virage : à quelle vitesse le cap change.
	local lacet = Maths.lacet(av)
	local taux = math.clamp(Maths.ecartAngle(lacetAvant, lacet) / math.max(dt, 1e-3), -3, 3)
	lacetAvant = lacet
	Vol.virage = Maths.versNombre(Vol.virage, taux * part, 6, dt)
	Camera.virage = Vol.virage * 0.55
	local cote = av:Cross(HAUT)
	local haut = HAUT
	local depuis = os.clock() - Vol.debutGaz
	if m.mur > 0 and m.normaleMur then
		haut = HAUT * 0.8 + m.normaleMur * 0.6
	elseif Vol.pousse then
		-- Départ : le corps part en arrière, puis se remet dans l'axe du vol en 0,3 seconde.
		local axe = Maths.unite(v, av)
		local u = Maths.doux(depuis / 0.3)
		haut = (HAUT - axe * 0.75):Lerp(HAUT * 0.42 + axe * (0.5 + 0.5 * part), u)
	elseif Vol.accroche() then
		local G, D = m.gauche, m.droite
		local pt = if G.accroche and D.accroche then (G.point + D.point) / 2 elseif G.accroche then G.point else D.point
		haut = HAUT * 0.5 + Maths.unite(pt - m.position) * 0.6 + av * 0.25 * part
	elseif Vol.mode == "glisse" then
		haut = HAUT - av * 0.34
	else
		haut = HAUT + av * 0.6 * part - HAUT * math.clamp(-v.Y / 260, 0, 0.35)
	end
	haut = Maths.unite(haut - cote * Vol.virage * 0.28, HAUT)
	local k = Maths.lissage(11, dt)
	corpsHaut = Maths.unite(corpsHaut:Lerp(haut, k), HAUT)
	corpsAvant = Maths.unite(corpsAvant:Lerp(av, k), av)
	local x = corpsAvant:Cross(corpsHaut)
	if x.Magnitude > 0.05 then
		x = x.Unit
		redresse.CFrame = CFrame.fromMatrix(Vector3.zero, x, corpsHaut, -(corpsHaut:Cross(x)))
	end
end

function Vol.avancer(dt: number)
	local r, h = Contexte.racine, Contexte.humanoide
	if not Contexte.enJeu() or not r or not h then
		return
	end
	if Contexte.enScene or Contexte.forme or Contexte.pris then
		return
	end
	if Vol.mode == "arret" then
		Vol.reprendre(r.AssemblyLinearVelocity)
	end
	local m = Vol.moteur
	local t = os.clock()
	local dir = CFrame.Angles(0, Camera.lacet, 0) * Entrees.direction()
	-- Arrêt visuel d'un coup : le temps du joueur ralentit un instant, sans rien perdre de l'élan.
	local pas = dt
	if Vol.ralenti > 0 then
		Vol.ralenti -= dt
		pas = dt * 0.18
	end
	suivreCables(dt)
	local tient = Entrees.tenues.espace == true and not Contexte.bloque
	local gazVeut = tient and Vol.accroche() and m.gaz > 0

	if Vol.mode == "sol" then
		m.position = r.Position
		m.gaz = math.min(Contexte.gazMax, m.gaz + C.GazSol * dt)
		h:Move(dir, false)
		local x = dessous(r.Position, 0.9)
		Vol.sol = x ~= nil
		if x then
			quitteSol = t
			double = true
		end
		Vol.etat = "Sol"
		if gazVeut then
			passer("air")
			m.vitesse += HAUT * 16
		elseif t - appuiEspace < C.MemoireTouche and t - quitteSol < C.Coyote then
			sauter(r)
		elseif t - quitteSol > C.Coyote then
			passer("air")
			Vol.etat = "Vol libre"
		end
		-- Câble accroché au sol : il se déroule tout seul quand on marche.
		for _, c in { m.gauche, m.droite } do
			if c.accroche then
				c.longueur = math.max(c.longueur, (r.Position - c.point).Magnitude)
			end
		end
	elseif Vol.mode == "glisse" then
		m.position = r.Position
		local v = m.vitesse * math.exp(-C.FreinGlissade * pas)
		v += dir * C.ControleAir * 0.8 * pas
		m.vitesse = Maths.plat(v)
		local x = dessous(r.Position, 2.4)
		Vol.sol = x ~= nil
		if x then
			quitteSol = t
		end
		if t - appuiEspace < C.MemoireTouche and x then
			sauter(r)
		elseif gazVeut then
			passer("air")
			m.vitesse += HAUT * 16
		elseif not x and t - quitteSol > C.Coyote then
			passer("air")
		elseif m.vitesse.Magnitude < C.VitesseMarche * 1.12 then
			passer("sol")
			r.AssemblyLinearVelocity = m.vitesse
		elseif x then
			local delta = glisseSur(m.vitesse * pas, r, m)
			local monte = math.clamp((x.Position.Y + hauteur - r.Position.Y) / math.max(dt, 1e-3), -60, 60)
			applique(r, Maths.plat(delta) / dt + HAUT * monte)
			if math.random() < 0.4 then
				Effets.souffle("poussiere", x.Position, 1, 0.5)
			end
		end
	end

	if Vol.mode == "air" then
		-- Le moteur a-t-il heurté quelque chose que notre balayage n'a pas vu ?
		local reel = r.AssemblyLinearVelocity
		if attendue then
			local choc = reel - attendue
			if choc.Magnitude > 9 then
				local n = choc.Unit
				local vn = m.vitesse:Dot(n)
				if vn < 0 then
					m.vitesse -= n * vn
				end
			end
		end
		m.position = r.Position
		local etaitPousse = Vol.pousse
		MoteurVol.avancer(m, { direction = dir, regard = Camera.regard(), gaz = gazVeut }, pas, C)
		Vol.pousse = gazVeut and m.gaz > 0
		if Vol.pousse and not etaitPousse then
			Vol.debutGaz = t
		end
		-- On glisse le long du corps des titans.
		local n, prof = RenduTitans.repousser(r.Position, 1.4)
		if n then
			local vn = m.vitesse:Dot(n)
			if vn < 0 then
				m.vitesse -= n * vn
			end
			m.position += n * math.min(prof, 2)
		end
		local delta, touche = glisseSur(m.position - r.Position, r, m)
		applique(r, delta / dt)
		Vol.sol = false
		local x = touche
		if not x and m.vitesse.Y <= 0 and not Vol.pousse then
			x = dessous(r.Position + delta, 0.15)
		end
		if x and x.Normal.Y > 0.55 and m.vitesse.Y <= 2 then
			atterrir(r, x)
		else
			Vol.etat = if t < finBond then "Bond arrière" elseif Vol.pousse then "Poussée" elseif Vol.accroche() then "Accroché" elseif Vol.etat == "Saut" and m.vitesse.Y > 0 then "Saut" else "Vol libre"
		end
	end
	if Vol.mode == "air" or Vol.mode == "glisse" then
		orienter(dt, m)
	else
		Vol.pousse = false
		Vol.virage = Maths.versNombre(Vol.virage, 0, 6, dt)
		Camera.virage = 0
	end
	if Vol.finPose < t then
		Vol.pose = nil
	end

	local vite = if Vol.mode == "sol" then r.AssemblyLinearVelocity else m.vitesse
	Camera.vitesse = vite
	Camera.ajout = Maths.versNombre(Camera.ajout, if Vol.pousse then 5 else 0, 8, dt)
	jets(Vol.pousse)
	boucleGaz.regler(if Vol.pousse then 1 else 0, 1 + math.min(0.3, vite.Magnitude / 700))
	boucleVent.regler(Maths.plage(vite.Magnitude, 40, 210), 0.8 + vite.Magnitude / 500)
	-- Reculs : chaque image d'une approche d'un titan au bout du câble compte, donc rien d'autre ici.
end

-------------------------------------------------------------- Touches
function Vol.demarrer()
	Contexte.sur("appui", function(action: string)
		if not Contexte.enJeu() or Contexte.enScene or Contexte.forme or Contexte.pris or Contexte.bloque then
			return
		end
		local r = Contexte.racine :: BasePart
		local m = Vol.moteur
		if action == "cableG" then
			Vol.tirer("G")
		elseif action == "cableD" then
			Vol.tirer("D")
		elseif action == "espace" then
			if Vol.accroche() then
				if Vol.mode ~= "air" then
					passer("air")
					m.vitesse += HAUT * 16
				end
				if m.gaz <= 0 then
					Contexte.dire("gazVide")
				end
				return
			end
			local auSol = Vol.mode ~= "air" or os.clock() - quitteSol < C.Coyote
			if auSol then
				appuiEspace = os.clock()
			elseif double and m.gaz >= C.GazDoubleSaut then
				double = false
				m.gaz -= C.GazDoubleSaut
				MoteurVol.doubleSaut(m, CFrame.Angles(0, Camera.lacet, 0) * Entrees.direction(), C)
				Vol.pose, Vol.finPose = "double", os.clock() + 0.45
				Vol.etat = "Saut"
				Effets.souffle("gaz", r.Position - HAUT * 2, 14, 1.5, -HAUT)
				Sons.jouer("double_saut", r, 1)
			else
				appuiEspace = os.clock() -- gardé : il partira en touchant le sol
			end
		elseif action == "bond" then
			if m.gaz >= C.GazBond then
				m.gaz -= C.GazBond
				passer("air")
				MoteurVol.bond(m, Camera.regard(), C)
				finBond = os.clock() + 0.4
				Vol.pose, Vol.finPose = "bond", os.clock() + 0.5
				Vol.etat = "Bond arrière"
				Effets.souffle("gaz", r.Position, 16, 1.5, Camera.regard())
				Sons.jouer("double_saut", r, 1, 0.85)
			else
				Contexte.dire("gazVide")
			end
		end
	end)
	Contexte.sur("relache", function(action: string)
		if action == "cableG" then
			Vol.lacher("G")
		elseif action == "cableD" then
			Vol.lacher("D")
		end
	end)
	-- Repères du viseur : un côté par image, pour rester léger.
	local tour = false
	Contexte.sur("image", function()
		if Contexte.enJeu() and not Contexte.forme and not Contexte.enScene then
			tour = not tour
			local cote = if tour then "G" else "D"
			Vol.repere[cote] = Vol.viser(cote) ~= nil
		end
	end)
end

return Vol
