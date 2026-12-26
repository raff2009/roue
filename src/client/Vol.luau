--!strict
-- Le mouvement du soldat. Une seule machine à états décide de tout : Sol, Saut, Vol libre, Accroché,
-- Poussée, Bond arrière, Réception, puis Transformation, Colosse et Éjection (autres fichiers).
-- Le client contrôle son personnage : chaque touche agit dès l'image suivante.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.Vol)
local Mv = require(Vertige.Config.Mouvements)
local MoteurVol = require(Vertige.Commun.MoteurVol)
local MapConfig = require(Vertige.Config.MapConfig)
local Mur = require(Vertige.Commun.Mur)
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
local tientS, bondS = 0, false -- depuis combien de temps S est tenu ; et s'il vient de servir au saut arrière
local finMessage = -math.huge -- jusqu'à quand le message du mur invisible se tait

Vol.etat = "Sol" -- nom de l'état en cours
Vol.mode = "sol" -- "sol", "air", "glisse" ou "arret"
Vol.moteur = MoteurVol.nouvelEtat(Vector3.zero, C.Gaz)
Vol.pousse = false -- le gaz sort en ce moment
Vol.debutGaz = -9 -- heure du départ de la poussée
Vol.figurer = nil :: any -- lance une figure (vrille, salto...)
Vol.occupe = false -- lames armées ou coup en cours : pas de figure
Vol.lent = 0 -- ralenti d'une exécution, en secondes
Vol.ralenti = 0 -- arrêt visuel après un coup, en secondes
Vol.pose = nil :: string? -- figure en cours : un des noms de Mouvements.Figures
Vol.finPose = 0
Vol.repere = false -- le point sous le viseur est-il accrochable ?
Vol.virage = 0
Vol.sol = true
Vol.depart = -9 -- heure du dernier câble lancé, pour la flexion du départ
Vol.boost = false -- Espace demande du gaz (câble ou pas)
Vol.finAppui = 0 -- jusqu'à quand le corps reste appuyé, pieds contre un mur
Vol.normaleAppui = nil :: Vector3?
type Prise = { point: Vector3, titan: any?, os: number?, ancre: Vector3?, distance: number, normale: Vector3?, matiere: Enum.Material? }
type Cote = { etat: string, prise: Prise?, arrivee: number, avant: Vector3?, danger: number }
Vol.cables = { G = { etat = "range", prise = nil, arrivee = 0, avant = nil, danger = 0 }, D = { etat = "range", prise = nil, arrivee = 0, avant = nil, danger = 0 } } :: { [string]: Cote }

local anti: VectorForce, redresse: AlignOrientation
local double = true -- double saut disponible
local grandSaut = true -- grand saut (deux fois S) disponible
local appuiEspace, quitteSol, finBond = -9, -9, 0
local debutEspace = -9 -- heure du dernier appui sur Espace
local espaceSol = false -- cet appui a commencé au sol : il faut le garder un instant avant le boost
local attendue: Vector3? = nil -- vitesse demandée à l'image d'avant
local hauteur = 3
local corpsHaut, corpsAvant = HAUT, V(0, 0, -1)
local lacetAvant = 0
local boucleGaz: any, boucleFaible: any, boucleMoteur: any = nil, nil, nil
local poussait = false -- le gaz soufflait à l'image d'avant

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
	Vol.boost, Vol.finAppui, Vol.normaleAppui = false, 0, nil
	humanoide.AutoRotate = true
	for _, e in { "Climbing", "Swimming", "FallingDown", "Ragdoll", "Seated", "Jumping", "PlatformStanding" } do
		humanoide:SetStateEnabled((Enum.HumanoidStateType :: any)[e], false)
	end
	Vol.moteur = MoteurVol.nouvelEtat(racine.Position, gazMax)
	Vol.moteur.economie = Contexte.economie
	Vol.mode, Vol.etat = "sol", "Sol"
	Vol.cables = { G = { etat = "range", prise = nil, arrivee = 0, avant = nil, danger = 0 }, D = { etat = "range", prise = nil, arrivee = 0, avant = nil, danger = 0 } }
	Vol.ralenti, Vol.pousse = 0, false
	double, attendue = true, nil
	corpsAvant = CFrame.Angles(0, lacet, 0).LookVector
	corpsHaut = HAUT
	if boucleGaz then
		for _, b in { boucleGaz, boucleFaible, boucleMoteur } do
			b.fermer()
		end
	end
	boucleGaz = Sons.boucle("gaz", racine)
	boucleFaible = Sons.boucle("gaz_faible", racine)
	boucleMoteur = Sons.boucle("cable_moteur", racine)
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

-- Le jet de gaz : franc d'habitude, petit et irrégulier quand la réserve est presque vide.
local function jets(oui: boolean)
	local perso = Contexte.perso
	local eq = perso and perso:FindFirstChild("Equipement")
	local part = Vol.moteur.gaz / math.max(1, Contexte.gazMax) * 100
	local crachote = part < C.UrgenceGaz
	for _, n in { "GazG", "GazD" } do
		local g = eq and eq:FindFirstChild(n)
		local a = g and g:FindFirstChild("Jet")
		local e = a and a:FindFirstChildOfClass("ParticleEmitter")
		if e then
			e.Enabled = oui and (not crachote or math.noise(os.clock() * 9, if n == "GazG" then 3 else 8) > -0.08)
			e.Rate = if crachote then 26 else 70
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
			Vol.moteur.libre = 0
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
	Vol.finirBoost()
	passer("arret")
	Vol.pousse = false
	jets(false)
	if boucleGaz then
		for _, b in { boucleGaz, boucleFaible, boucleMoteur } do
			b.regler(0)
		end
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
	double, grandSaut = true, true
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
-- Un seul viseur pour les deux câbles : ils partent vers le même point, pile au centre de l'écran.
function Vol.viser(): Prise?
	local r = Contexte.racine
	if not r then
		return nil
	end
	local origine, dir = Camera.rayon()
	local portee = C.Portee * Contexte.portee
	local ici = r.Position
	local carte = Contexte.carte
	-- Le rayon part à hauteur du joueur, pas derrière lui.
	origine += dir * math.max(0, (ici - origine):Dot(dir))
	local function depuis(p: Prise): Prise?
		if p.distance > portee or p.distance < C.DistanceMini then
			return nil
		end
		if carte and carte.limite and Mur.dehors(carte.limite, p.point) > 0 then
			return nil -- derrière le mur invisible : rien ne s'accroche, et le viseur le montre
		end
		-- Un mur entre le joueur et la prise ? Le grappin se plante dedans.
		local vers = p.point - ici
		local gene = workspace:Raycast(ici, vers * 0.97, filtre)
		if gene and gene.Distance < p.distance - 6 then
			if gene.Distance > C.DistanceMini then
				return { point = gene.Position, titan = nil, os = nil, ancre = nil, distance = gene.Distance, normale = gene.Normal, matiere = gene.Material }
			end
			return nil
		end
		return p
	end
	-- 1. Un titan sous le viseur : on l'accroche, c'est lui qu'on veut.
	local sauf = Contexte.pris
	for _, large in { 0, C.RayonAide * 0.5 } do
		local t, dt, os_, ancre = RenduTitans.viser(origine, dir, portee, large)
		if t and dt and not (sauf and sauf.id == t.id) then
			local p = t.corps.monde[os_] * (ancre :: Vector3)
			local mur = workspace:Raycast(origine, dir * dt, filtre)
			if not mur then
				local prise = depuis({ point = p, titan = t, os = os_, ancre = ancre, distance = (p - ici).Magnitude })
				if prise then
					return prise
				end
			end
		end
	end
	-- 2. Le décor, exactement sous le viseur.
	local function essayer(d: Vector3): Prise?
		local x = workspace:Raycast(origine, d * portee, filtre)
		return if x then depuis({ point = x.Position, titan = nil, os = nil, ancre = nil, distance = (x.Position - ici).Magnitude, normale = x.Normal, matiere = x.Material }) else nil
	end
	local pile = essayer(dir)
	if pile then
		return pile
	end
	-- 3. Le viseur est dans le vide, juste à côté de quelque chose : une petite aide, du plus près au plus loin, d'abord vers le haut.
	local cf = CFrame.lookAt(Vector3.zero, dir)
	for _, ecart in C.Aide do
		for k = 0, 7 do
			local a = math.pi / 2 + (if k % 2 == 0 then 1 else -1) * ((k + 1) // 2) * math.pi / 4
			local d = (cf * CFrame.Angles(0, -math.rad(ecart) * math.cos(a), 0) * CFrame.Angles(math.rad(ecart) * math.sin(a), 0, 0)).LookVector
			local prise = essayer(d)
			if prise and not (prise.normale and prise.normale.Y > 0.8 and prise.point.Y < ici.Y + 4) then
				return prise
			end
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
	local prise = Vol.viser()
	local hanche = Cables.hanche(perso, cote)
	MoteurVol.depenser(Vol.moteur, C.GazCable)
	Vol.depart = os.clock()
	if not prise then
		local origine, dir = Camera.rayon()
		local but = origine + dir * math.min(200, C.Portee * 0.6)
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
			MoteurVol.accrocher(Vol.moteur, m, p, C, if prise.titan then nil else prise.normale or HAUT)
			double, grandSaut = true, true
			-- Au sol, les câbles arrachent le corps tout de suite.
			if Vol.mode == "sol" or Vol.mode == "glisse" then
				passer("air")
				Vol.moteur.vitesse += HAUT * C.ElanSol
				Vol.pose, Vol.finPose = "depart", os.clock() + 0.28
				Effets.souffle("poussiere", (Contexte.racine :: BasePart).Position - HAUT * hauteur, 5, 0.7)
			end
			Cables.accrocher(moi(cote), Cables.hanche(perso, cote), function()
				return if c.prise then Vol.pointPrise(c) else p
			end, if prise.titan then "titan" else Cables.matiere(prise.matiere))
			if prise.titan then
				Reseau.Cable:FireServer(cote, "accroche", prise.ancre, prise.titan.id, prise.os)
			else
				Reseau.Cable:FireServer(cote, "accroche", p)
			end
		elseif c.etat == "accroche" and m.fini then
			Vol.lacher(cote) -- point dépassé ou atteint : le grappin se décroche, l'élan reste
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
	m.plane = 0
	local v = m.vitesse
	local chute = -v.Y
	local plat = Maths.plat(v)
	double, grandSaut = true, true
	Vol.finBond = 0
	m.mur, m.normaleMur = 0, nil
	Sons.jouer("reception", x.Position, math.clamp(chute / 90, 0.25, 1))
	if chute > 30 then
		Effets.souffle("poussiere", x.Position, if chute > 90 then 8 else 4, 0.6 + chute / 160)
	end
	if chute > C.VitesseRoulade then
		Camera.secouer(if chute > C.VitesseHeros then 0.9 else 0.5)
	end
	Vol.finirBoost()
	if plat.Magnitude > C.VitesseGlissade or chute > C.VitesseRoulade then
		m.vitesse = plat * C.GardeReception
		if chute > C.VitesseHeros and plat.Magnitude < 70 then
			-- Très grande chute : un genou et une lame au sol.
			Vol.pose, Vol.finPose = "heros", os.clock() + Mv.Figures.heros.duree
			m.vitesse = plat * 0.3
			Effets.onde(x.Position, 11, nil, 0.4)
			Effets.gravats(x.Position, 7, 0.9, 26, Color3.fromRGB(150, 140, 126))
		elseif chute > C.VitesseRoulade then
			Vol.pose, Vol.finPose = "roulade", os.clock() + Mv.Figures.roulade.duree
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
				if vn < -34 and math.abs(n.Y) < 0.5 and os.clock() > Vol.finAppui + 0.3 then
					-- De face : il se reçoit les pieds contre le mur, prêt à repartir.
					Vol.finAppui, Vol.normaleAppui = os.clock() + 0.42, n
					Vol.pose, Vol.finPose = "appui", Vol.finAppui
					m.vitesse = V(m.vitesse.X, math.max(m.vitesse.Y, 0) * 0.5, m.vitesse.Z)
					vn = m.vitesse:Dot(n)
					Sons.jouer("reception", x.Position, 0.7)
					Effets.souffle("poussiere", x.Position, 5, 0.6, n)
				end
				m.vitesse -= n * vn
			end
		end
		local reste = delta - avance
		delta = reste - n * math.min(0, reste:Dot(n))
	end
	return fait, nil
end

-------------------------------------------------------------- Une image de mouvement
-- Le mur invisible au bout de la map. Un petit message quand on le touche, pas plus souvent que toutes les quelques secondes.
function Vol.auMur()
	local t = os.clock()
	if t > finMessage then
		finMessage = t + MapConfig.Mur.Attente
		Contexte.dire("avis", MapConfig.Mur.Message)
	end
end
local function limite(): number
	local carte = Contexte.carte
	return if carte and carte.limite then carte.limite else math.huge
end
local function retenir(p: Vector3, delta: Vector3, m: any): Vector3
	local L = limite()
	local q, touche = Mur.point(L, p + delta)
	if Mur.dehors(L, q) > -1.5 and Maths.plat(m.vitesse):Dot(Maths.plat(q)) > -1 then
		Vol.auMur()
	end
	if touche then
		m.vitesse = Mur.vitesse(L, q, m.vitesse)
	end
	return q - p
end

-- Les touches en l'air : Q et D de côté, Z vers le haut, S vers le bas. `part` : force de la descente (0 à 1).
local function enLair(touches: Vector3, part: number): Vector3
	return CFrame.Angles(0, Camera.lacet, 0) * V(touches.X, 0, 0) - HAUT * (if touches.Z > 0 then touches.Z * part else touches.Z)
end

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
	-- Figures automatiques : dans un virage serré, le corps roule sur lui-même. La vitesse ne change pas.
	if math.abs(Vol.virage) > 0.82 and v.Magnitude > 95 and Vol.mode == "air" then
		Vol.figurer("tonneau")
	end
	Camera.virage = Vol.virage * 0.55
	local cote = av:Cross(HAUT)
	local haut = HAUT
	local souple = 11
	local depuis = os.clock() - Vol.debutGaz
	local axe = Maths.unite(v, av)
	if os.clock() < Vol.finAppui and Vol.normaleAppui then
		-- Pieds contre le mur, regard vers la rue.
		haut = HAUT * 0.75 + Vol.normaleAppui * 0.65
		av = Maths.unite(-Maths.plat(Vol.normaleAppui), av)
		souple = 16
	elseif m.mur > 0 and m.normaleMur then
		haut = HAUT * 0.8 + m.normaleMur * 0.6
	elseif Vol.accroche() then
		local G, D = m.gauche, m.droite
		local k = m.tension
		if G.accroche and D.accroche then
			-- Deux câbles : presque à l'horizontale, comme une flèche.
			haut = HAUT * (1 - 0.72 * part * k) + axe * (0.35 + 0.75 * part) * k
		else
			-- Un câble : l'épaule de ce côté s'ouvre vers le point, le corps se couche dans l'arc.
			local pt = if G.accroche then G.point else D.point
			local vers = Maths.unite(pt - m.position)
			local s = if G.accroche then -1 else 1
			haut = HAUT * (1 - 0.3 * k) + vers * 0.55 * k + axe * 0.5 * part + cote * s * 0.34 * k
		end
		-- En montant le buste se redresse, en descendant il plonge.
		haut += HAUT * math.clamp(v.Y / 150, -0.25, 0.45)
	else
		haut = HAUT + axe * 0.62 * part - HAUT * math.clamp(-v.Y / 240, 0, 0.45)
	end
	if Vol.mode == "glisse" then
		haut = HAUT - av * 0.34
	elseif Vol.pousse and os.clock() >= Vol.finAppui then
		-- Départ du gaz : le bassin part d'abord, le buste reste en retard, puis tout se remet dans l'axe.
		local u = Maths.doux(depuis / 0.34)
		haut = (haut - axe * 0.95):Lerp(haut * 0.7 + axe * (0.35 + 0.35 * part), u)
	end
	haut = Maths.unite(haut - cote * Vol.virage * 0.34, HAUT)
	local k = Maths.lissage(souple, dt)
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
	local touches = Entrees.direction()
	local dir = CFrame.Angles(0, Camera.lacet, 0) * touches
	-- En l'air : Z monte, S descend, Q et D vont de côté. S n'agit qu'après un court instant, pour laisser le double S au saut arrière.
	local part = 1
	if touches.Z > 0.05 then
		tientS += dt
		part = if bondS then 0 else math.clamp((tientS - C.DelaiDescente) / 0.12, 0, 1)
	else
		tientS, bondS = 0, false
	end
	local dirVol = enLair(touches, part)
	-- Arrêt visuel d'un coup : le temps du joueur ralentit un instant, sans rien perdre de l'élan.
	local pas = dt
	if Vol.ralenti > 0 then
		Vol.ralenti -= dt
		pas = dt * 0.18
	elseif Vol.lent > 0 then
		Vol.lent -= dt
		pas = dt * 0.42
	end
	suivreCables(dt)
	local tient = Entrees.tenues.espace == true and not Contexte.bloque
	-- Un appui commencé au sol fait d'abord sauter ; gardé un instant, il devient un boost.
	if tient and espaceSol and t - debutEspace > C.MaintienBoost and Vol.mode == "air" then
		espaceSol = false
		Vol.lancerBoost(dir)
	end
	if Vol.boost and (not tient or m.gaz <= 0) then
		if m.gaz <= 0 then
			Contexte.dire("gazVide")
		end
		Vol.finirBoost()
	end
	local gazVeut = Vol.boost and m.gaz > 0

	if Vol.mode == "sol" then
		m.position = r.Position
		local sprint = Entrees.tenues.course == true or Entrees.sprint
		h.WalkSpeed = Maths.versNombre(h.WalkSpeed, if Contexte.immobile then 0 elseif sprint then C.VitesseSprint else C.VitesseMarche, 7, dt)
		-- Au mur invisible, on marche le long au lieu de pousser dedans.
		local L = limite()
		local va = Mur.vitesse(L, r.Position, dir)
		if va ~= dir and Mur.dehors(L, r.Position) > -2 then
			Vol.auMur()
		end
		h:Move(if Contexte.immobile then Vector3.zero else va, false)
		local dedans, touche = Mur.point(L, r.Position)
		if touche then
			r.CFrame = r.CFrame.Rotation + dedans
			r.AssemblyLinearVelocity = Mur.vitesse(L, dedans, r.AssemblyLinearVelocity)
		end
		local x = dessous(r.Position, 0.9)
		Vol.sol = x ~= nil
		if x then
			quitteSol = t
			double, grandSaut = true, true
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
			local delta = retenir(r.Position, glisseSur(m.vitesse * pas, r, m), m)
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
		m.limite = limite()
		MoteurVol.avancer(m, { direction = dirVol, regard = Camera.regard(), gaz = gazVeut }, pas, C)
		Vol.pousse = gazVeut and m.gaz > 0
		local _ = etaitPousse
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
		delta = retenir(r.Position, delta, m)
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
	Camera.ajout = Maths.versNombre(Camera.ajout, if Vol.pousse then 9 else 0, 8, dt)
	Camera.tension = m.tension
	jets(Vol.pousse)
	local reste = m.gaz / math.max(1, Contexte.gazMax) * 100
	-- Plus on va vite, plus le gaz siffle haut. Réserve presque vide : il crachote.
	local allure = vite.Magnitude
	local faible = reste < C.UrgenceGaz
	boucleGaz.regler(if Vol.pousse and not faible then 1 else 0, 0.94 + math.min(0.36, allure / 600))
	boucleFaible.regler(if Vol.pousse and faible then 1 else 0, 0.95 + math.min(0.2, allure / 900))
	if poussait and not Vol.pousse then
		Sons.jouer("gaz_arret", r, 1)
	end
	poussait = Vol.pousse
	-- Le moteur du câble force d'autant plus qu'il nous tire vite.
	boucleMoteur.regler(if Vol.mode ~= "sol" and Vol.accroche() then 0.35 + 0.65 * Maths.plage(allure, 20, 160) else 0, 0.85 + math.min(0.6, allure / 300))
end

-- Lance une figure si aucune n'est en cours. Elles restent rares : jamais deux en moins de quelques secondes.
local prochaineFigure = 0
Vol.figurer = function(nom: string, toujours: boolean?)
	local t = os.clock()
	if not toujours and (t < prochaineFigure or Vol.pose ~= nil or Vol.occupe) then
		return
	end
	prochaineFigure = t + 4 + math.random() * 3
	Vol.pose, Vol.finPose = nom, t + Mv.Figures[nom].duree
end
-------------------------------------------------------------- Gaz
function Vol.lancerBoost(dir: Vector3)
	local m, r = Vol.moteur, Contexte.racine
	if Vol.boost or not r then
		return
	end
	if m.gaz <= 0 then
		Contexte.dire("gazVide")
		return
	end
	if os.clock() < Vol.finAppui and Vol.normaleAppui then
		-- Appuyé contre un mur : il se propulse avec les jambes.
		m.vitesse += Vol.normaleAppui * 62 + HAUT * 44
		Vol.finAppui = 0
		Vol.pose = nil
	end
	Vol.boost = true
	Vol.debutGaz = os.clock()
	MoteurVol.coupDeGaz(m, dir, Camera.regard(), C)
	Reseau.Action:FireServer("gaz", "coup")
	local axe = Maths.unite(m.vitesse, HAUT)
	Effets.souffle("gaz", r.Position - HAUT * 1.2 - axe * 1.5, 16, 1.5, -axe)
	Sons.jouer("gaz_depart", r, 1)
	Camera.recul = 6
	if m.vitesse.Magnitude > 105 then
		Vol.figurer(if m.vitesse.Y > 40 then "saltoArriere" elseif math.random() < 0.5 then "vrille" else "salto")
	end
	Contexte.dire("boost")
end
function Vol.finirBoost()
	if Vol.boost then
		Vol.boost = false
		Reseau.Action:FireServer("gaz", "fin")
	end
end

-------------------------------------------------------------- Touches
function Vol.demarrer()
	Contexte.sur("gazVide", function()
		Sons.jouer("gaz_vide", nil, 1)
	end)
	Contexte.sur("appui", function(action: string)
		if not Contexte.enJeu() or Contexte.enScene or Contexte.forme or Contexte.pris or Contexte.bloque or Contexte.immobile then
			return
		end
		local r = Contexte.racine :: BasePart
		local m = Vol.moteur
		local dir = CFrame.Angles(0, Camera.lacet, 0) * Entrees.direction()
		if action == "cableG" then
			Vol.tirer("G")
		elseif action == "cableD" then
			Vol.tirer("D")
		elseif action == "espace" then
			local t = os.clock()
			local deuxFois = t - debutEspace < C.DoubleAppui
			debutEspace = t
			local auSol = Vol.mode ~= "air" or t - quitteSol < C.Coyote
			if auSol then
				appuiEspace = t
				espaceSol = true
			elseif deuxFois and double and m.gaz > 0 then
				double = false
				MoteurVol.depenser(m, C.GazDoubleSaut)
				Reseau.Action:FireServer("gaz", "saut")
				MoteurVol.doubleSaut(m, dir, C)
				Vol.figurer(if dir.Magnitude > 0.1 then "salto" else "double", true)
				Vol.etat = "Saut"
				Effets.souffle("gaz", r.Position - HAUT * 2, 14, 1.5, -HAUT)
				Sons.jouer("double_saut", r, 1)
				espaceSol = false
			else
				espaceSol = false
				appuiEspace = t -- gardé : s'il touche le sol tout de suite, il saute
				Vol.lancerBoost(enLair(Entrees.direction(), 1))
			end
		elseif action == "bond" then
			if m.gaz > 0 and not grandSaut then
				return -- un seul grand saut par envol : il revient en touchant le sol ou en accrochant un câble
			elseif m.gaz > 0 then
				grandSaut = false
				MoteurVol.depenser(m, C.GazBond)
				Reseau.Action:FireServer("gaz", "bond")
				passer("air")
				bondS = true -- tant que S reste appuyé après le saut arrière, on ne descend pas
				MoteurVol.bond(m, Camera.regard(), C)
				finBond = os.clock() + 0.4
				Vol.figurer("bond", true)
				Vol.etat = "Bond arrière"
				Effets.souffle("gaz", r.Position - HAUT * 2, 22, 1.8, -HAUT)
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
		elseif action == "espace" then
			espaceSol = false
		end
	end)
	-- La vraie réserve vient du serveur : on ne corrige que si l'écart se voit.
	Contexte.sur("combat_gaz", function(vrai: number)
		local m = Vol.moteur
		if math.abs(m.gaz - vrai) > C.EcartGaz or vrai <= 0 or vrai >= Contexte.gazMax then
			m.gaz = vrai
		end
	end)
	-- Le viseur : le point visé est-il accrochable ? Une image sur deux, pour rester léger.
	local tour = false
	Contexte.sur("image", function()
		if Contexte.enJeu() and not Contexte.forme and not Contexte.enScene then
			tour = not tour
			if tour then
				Vol.repere = Vol.viser() ~= nil
			end
		end
	end)
end

return Vol
