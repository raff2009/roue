--!strict
-- La scène de transformation, dans la partie et sans coupure :
-- il lève la main et la mord, le ciel jaunit, l'éclair tombe ; dans la lumière se forment le squelette, les muscles,
-- puis la peau. Le titan est accroupi ; il se relève lentement, ouvre les yeux et crie.
-- Aucun sang, aucune blessure. Les autres joueurs la voient aussi, sans que leur caméra bouge.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local T = require(Vertige.Config.Transformation)
local CF_ = require(Vertige.Config.Formes)
local CT = require(Vertige.Config.Titans)
local Maths = require(Vertige.Commun.Maths)
local Reseau = require(Vertige.Commun.Reseau)
local Contexte = require(script.Parent.Contexte)
local Vol = require(script.Parent.Vol)
local Camera = require(script.Parent.Camera)
local Cables = require(script.Parent.Cables)
local Poses = require(script.Parent.Poses)
local Corps = require(script.Parent.Corps)
local Pieces = require(script.Parent.Pieces)
local Ciel = require(script.Parent.Ciel)
local Effets = require(script.Parent.Effets)
local Sons = require(script.Parent.Sons)
local Skins = require(script.Parent.Skins)
local Transformation = {}
local V = Vector3.new
local A = CFrame.Angles
local HAUT = V(0, 1, 0)
local rgb = Color3.fromRGB

Transformation.scenes = {} :: { [number]: any }

-------------------------------------------------------------- Cacher le personnage
local caches: { [Model]: boolean } = {}
local function appliquerCache(perso: Model, oui: boolean)
	for _, d in perso:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = if oui then 1 else 0
		elseif d:IsA("Decal") then
			d.LocalTransparencyModifier = if oui then 1 else 0
		elseif d:IsA("ParticleEmitter") and oui then
			d.Enabled = false
		end
	end
end
function Transformation.cacher(perso: Model?, oui: boolean)
	if not perso then
		return
	end
	caches[perso] = if oui then true else nil :: any
	appliquerCache(perso, oui)
	local p = Poses.de(perso)
	if p then
		p.cache = oui
	end
end
local reCache = 0
local function lames(perso: Model, visibles: boolean)
	local eq = perso:FindFirstChild("Equipement")
	for _, n in { "LameG", "LameD" } do
		local l = eq and eq:FindFirstChild(n)
		if l then
			for _, q in l:GetChildren() do
				if q:IsA("BasePart") then
					q.LocalTransparencyModifier = if visibles then 0 else 1
				end
			end
		end
	end
end

-------------------------------------------------------------- Poses du soldat
local P1 = Poses.pose({ racine = V(0, -0.35, 0), haut = V(-6, 0, 0), tete = V(-4, 0, 0), brasD = V(-14, 0, 26), avantD = V(24, 0, 0), mainD = V(-10, 0, 0), cuisseD = V(6, 0, 16), tibiaD = V(-20, 0, 0) })
-- La main droite monte devant la bouche, le menton descend vers elle, le bras gauche serre le poing.
local P2 = Poses.pose({ racine = V(0, -0.42, 0), haut = V(-4, 14, 0), tete = V(6, -6, 0), brasD = V(74, 0, 12), avantD = V(96, 0, 0), mainD = V(8, 0, 0), brasG = V(-16, 0, -26), avantG = V(38, 0, 0), mainG = V(0, 0, 0), cuisseD = V(6, 0, 16), tibiaD = V(-22, 0, 0) })
local P3 = Poses.pose({ racine = V(0, -0.5, 0), haut = V(-16, 10, 0), tete = V(-14, -4, 0), brasD = V(84, 0, 10), avantD = V(104, 0, 0), mainD = V(12, 0, 0), brasG = V(-30, 0, -40), avantG = V(56, 0, 0), mainG = V(0, 0, 0), cuisseD = V(8, 0, 17), tibiaD = V(-27, 0, 0) })

-------------------------------------------------------------- Caméra
-- { temps, angle autour de lui (0 = dans son dos), distance, hauteur, hauteur regardée, champ }. Distances : studs, puis part de la taille du titan.
local CLES: { { number } } = {
	{ 0, 0.35, 11, 0, 2.6, 0, 1.6, 0, 70 },
	{ 0.7, 1.35, 8.5, 0, 1.4, 0, 1.4, 0, 60 },
	{ 1.3, 2.35, 6.6, 0, 1.5, 0, 2, 0, 50 },
	{ 2.1, 2.55, 0, 1.75, 0, 0.1, 0, 0.62, 82 },
	{ 2.9, 2.62, 0, 1.4, 0, 0.08, 0, 0.44, 76 },
	{ 4.3, 2.72, 0, 0.98, 0, 0.09, 0, 0.25, 66 },
	{ 5.3, 2.78, 0, 0.84, 0, 0.05, 0, 0.27, 64 },
	{ 6.1, 2.8, 0, 0.8, 0, 0.3, 0, 0.6, 68 },
	{ 6.55, 2.86, 0, 0.7, 0, 0.62, 0, 0.8, 62 },
	{ 7, 2.62, 0, 0.74, 0, 0.7, 0, 0.82, 64 },
	{ 7.7, 0.12, 0, 1.6, 0, 0.8, 0, 0.75, 80 },
}
local function lire(t: number, i: number): number
	-- Courbe lisse qui passe par chaque valeur, sans dépasser (tangentes de Fritsch-Carlson).
	local n = 1
	while n < #CLES - 1 and t >= CLES[n + 1][1] do
		n += 1
	end
	local a, b = CLES[n], CLES[n + 1]
	local h = b[1] - a[1]
	local function pente(k: number): number
		if k < 1 or k >= #CLES then
			return 0
		end
		return (CLES[k + 1][i] - CLES[k][i]) / (CLES[k + 1][1] - CLES[k][1])
	end
	local function tangente(k: number): number
		local p, q = pente(k - 1), pente(k)
		return if p * q <= 0 then 0 else 2 * p * q / (p + q)
	end
	local u = math.clamp((t - a[1]) / h, 0, 1)
	local u2, u3 = u * u, u * u * u
	return a[i] * (2 * u3 - 3 * u2 + 1) + tangente(n) * h * (u3 - 2 * u2 + u) + b[i] * (-2 * u3 + 3 * u2) + tangente(n + 1) * h * (u3 - u2)
end

-------------------------------------------------------------- Une scène
local filtre = RaycastParams.new()
filtre.FilterType = Enum.RaycastFilterType.Include

local function commencer(userId: number, idForme: string, place: Vector3, lacet: number, t0: number, longue: boolean)
	local j = Players:GetPlayerByUserId(userId)
	local perso = j and j.Character
	local racine = perso and perso.PrimaryPart
	if not perso or not racine then
		return
	end
	local poseur = Poses.de(perso) or Poses.nouveau(perso)
	local forme = CF_.Formes[idForme]
	local moi = j == Contexte.joueur
	local s: any = {
		userId = userId, perso = perso, racine = racine, poseur = poseur, moi = moi, id = idForme, forme = forme, taille = forme.taille, couleur = forme.couleur,
		longue = longue, debut = os.clock() - math.clamp(workspace:GetServerTimeNow() - t0, 0, 0.5), duree = if longue then T.Duree else T.DureeCourte,
		base = CFrame.new(racine.Position) * A(0, lacet, 0), pied = CFrame.new(place) * A(0, lacet, 0), place = place, lacet = lacet,
		fait = {} :: { [string]: boolean }, objets = {} :: { Instance }, perles = {} :: { BasePart }, fini = false, basTitan = 0,
	}
	local ancienne = Transformation.scenes[userId]
	if ancienne then
		Transformation.fermer(userId)
	end
	Transformation.scenes[userId] = s
	local map = workspace:FindFirstChild("Map")
	filtre.FilterDescendantsInstances = if map then { map, workspace.Terrain } else { workspace.Terrain }
	local sol = workspace:Raycast(racine.Position, HAUT * -5.5, filtre)
	s.auSol = sol ~= nil
	s.hautSol = if sol then sol.Position.Y else racine.Position.Y - 3
	-- Le titan est préparé tout de suite, caché, pour apparaître sans attente.
	s.corps = Corps.nouveau(forme.modele, forme.taille, userId % 97, s.pied)
	Skins.poser(s.corps, j, idForme)
	s.corps:montrer(0)
	s.corps.anim:jouer("accroupi")
	s.rouge = idForme == "colossal"
	s.lumiere = if s.rouge then T.CielRouge else T.CielJaune
	s.vite = if longue then 1 else T.Duree / T.DureeCourte
	task.spawn(Pieces.precharger)
	task.spawn(function()
		-- La peau de muscles et la vraie peau attendent leur tour.
		s.muscles = Pieces.peau(forme.modele .. "_muscle") or Pieces.peau((CT.Modeles[forme.modele].provisoire or "") .. "_muscle")
	end)
	lames(perso, false)
	poseur.scene = { pose = P1, ik = {} }
	if moi then
		Contexte.enScene = true
		Contexte.dire("scene", true)
		Vol.arreter()
		Camera.lacet, Camera.tangage = lacet, -0.1
		Camera.visee = true
		Camera.fondre(if longue then 0.6 else 0.3)
		Sons.etouffer(0.85, 0.7)
		Sons.jouer("serum_souffle", nil, 1)
	else
		Sons.jouer("serum_souffle", racine, 0.5)
	end
	-- En l'air : il se cale entre ses deux câbles.
	if not s.auSol then
		for _, cote in { "G", "D" } do
			local signe = if cote == "G" then -1 else 1
			local prise: Vector3? = nil
			for _, d in { V(signe, 0.35, -0.2), V(signe, 0.1, 0.3), V(signe * 0.6, 0.2, -1), V(signe * 0.4, 1, -0.3), V(signe, -0.3, 0) } do
				local x = workspace:Raycast(racine.Position, s.base:VectorToWorldSpace(d).Unit * 320, filtre)
				if x then
					prise = x.Position
					break
				end
			end
			if prise then
				local p = prise :: Vector3
				Cables.accrocher(userId .. cote, Cables.hanche(perso, cote), function()
					return p
				end)
			end
		end
	end
end

-- Fait une chose une seule fois, à partir d'un temps donné.
local function des(s: any, st: number, t: number, nom: string, f: () -> ())
	if st >= t and not s.fait[nom] then
		s.fait[nom] = true
		f()
	end
end
local function lueur(s: any, taille: Vector3, c: Color3): Part
	local p = Effets.piece(taille, CFrame.new(0, -500, 0), c, Enum.Material.Neon)
	table.insert(s.objets, p)
	return p
end

local function fermerVisuels(s: any)
	for _, o in s.objets do
		o:Destroy()
	end
	table.clear(s.objets)
	if s.os then
		s.os.detruire()
		s.os = nil
	end
	if s.eclair then
		s.eclair.detruire()
		s.eclair = nil
	end
end

-- Lumière qui enveloppe le corps : elle cache le passage d'une couche à l'autre.
local function halo(s: any)
	local h = Instance.new("Highlight")
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.FillColor = s.couleur:Lerp(rgb(255, 244, 206), 0.45)
	h.OutlineColor = rgb(255, 248, 224)
	h.FillTransparency, h.OutlineTransparency = 1, 1
	s.halo = h
	task.spawn(function()
		local v = s.corps
		while not v.v and not v.detruit do
			task.wait()
		end
		if v.v and h.Parent == nil then
			h.Adornee = v.v.modele
			h.Parent = v.v.modele
		end
	end)
end

local function morsure(s: any)
	-- Net et rapide : une étincelle jaune, un claquement, l'air qui vibre. Rien d'autre.
	local main_ = s.poseur.monde.mainD
	local p: Vector3 = if main_ then main_.Position else s.base * V(0.3, 1.6, -0.8)
	s.mord = p
	Sons.jouer("morsure", if s.moi then nil else p, 1)
	Sons.jouer("serum_coeur", if s.moi then nil else p, 1)
	Effets.souffle("etincelle", p, 26, 0.7, nil, rgb(255, 226, 96))
	Effets.souffle("eclat", p, 14, 0.6, nil, rgb(255, 238, 150))
	for _ = 1, 5 do
		local d = Maths.unite(V(math.random() - 0.5, math.random() - 0.2, math.random() - 0.5)) * (2 + math.random() * 2.6)
		Effets.eclair(p, p + d, rgb(255, 222, 96), 0.07, 0.24)
	end
	local lampe = lueur(s, V(0.2, 0.2, 0.2), rgb(255, 232, 140))
	lampe.CFrame = CFrame.new(p)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = T.Couleur, 22, 2.4
	l.Parent = lampe
	s.lampe = l
	if s.moi then
		Camera.secouer(0.5)
		Camera.recul = -3
	end
end

local function exploser(s: any)
	-- Titan Colossal : une explosion immense, un cratère, un nuage géant et des cendres qui tombent.
	local p: Vector3 = s.place
	local g = T.Colossal
	Effets.fissurer(p, g.cratere, { braise = rgb(255, 104, 40), duree = 40, cratere = true })
	Effets.onde(p, g.rayon, rgb(255, 170, 110), 1.1)
	task.delay(0.12, function()
		Effets.onde(p, g.rayon * 1.6, rgb(255, 214, 180), 1.5)
	end)
	Effets.gravats(p, 60, 5, 150, rgb(120, 104, 92))
	Ciel.pluieDeCendres(g.cendres)
	Contexte.dire("tremble", p, 2, 2400)
	local boule = Effets.piece(V(4, 4, 4), CFrame.new(p + V(0, 20, 0)), rgb(255, 176, 96), Enum.Material.Neon, 0.15)
	boule.Shape = Enum.PartType.Ball
	TweenService:Create(boule, TweenInfo.new(0.9, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Size = V(1, 1, 1) * g.rayon * 1.7, Transparency = 1, Color = rgb(255, 84, 36) }):Play()
	task.spawn(function()
		-- Le nuage : une colonne qui monte, puis s'étale en couronne.
		for i = 1, 26 do
			local h = i * 13
			local a = math.random() * math.pi * 2
			Effets.souffle("fumeeNoire", p + V(math.cos(a) * 14, h, math.sin(a) * 14), 5, 3, HAUT)
			if i > 14 then
				for k = 1, 3 do
					local b = a + k / 3 * math.pi * 2
					local r = (i - 13) * 9
					Effets.souffle("fumeeNoire", p + V(math.cos(b) * r, 200 + (i - 14) * 6, math.sin(b) * r), 3, 3, V(math.cos(b), 0.3, math.sin(b)))
				end
			end
			Effets.souffle("braise", p + V(math.cos(a) * 20, h * 0.4, math.sin(a) * 20), 10, 3)
			task.wait(0.05)
		end
		boule:Destroy()
	end)
end

local function eclairer(s: any)
	-- L'énorme éclair : il dure, ses branches bougent, il laisse la lumière sur les maisons.
	local p: Vector3 = s.place
	s.eclair = Effets.foudre(p, p + V(40, 900, -60), { couleur = if s.rouge then rgb(255, 150, 70) else T.Couleur, epaisseur = T.Epaisseur * math.sqrt(s.taille / 54), branches = T.Branches, arcs = T.Arcs, rafale = T.Rafale })
	if s.moi then
		Sons.silence(false)
		Sons.etouffer(0, 0.12)
	end
	Sons.titan(s.id, "transfo", p, 1) -- à chaque titan son éclair
	local reduit = Contexte.options.flashs == true
	local d = (p - Camera.dernier.Position).Magnitude
	if s.moi or d < 500 then
		Effets.flash((if reduit then T.OpaciteReduite else T.Opacite) * (if s.moi then 1 else math.clamp(1 - d / 500, 0, 0.6)), if reduit then T.Flash * 3 else T.Flash * 2, s.couleur:Lerp(rgb(255, 255, 255), 0.6))
	end
	Contexte.dire("tremble", p, 1.3, 900)
	Transformation.cacher(s.perso, true)
	for _, o in s.objets do
		o:Destroy()
	end
	table.clear(s.objets)
	Cables.lacher(s.userId .. "G")
	Cables.lacher(s.userId .. "D")
	Effets.onde(p, T.RayonSouffle, s.couleur, 0.8)
	Effets.gravats(p, 26, s.taille * 0.035, 70, rgb(140, 128, 112))
	Effets.fissurer(p, s.taille * 0.62, { braise = s.couleur, duree = 14 })
	Sons.jouer("serum_gronde", p + V(0, 20, 0), 1)
	halo(s)
	if s.rouge then
		exploser(s)
	end
end

-- Deux lampes douces, devant et sur le côté : le corps reste bien visible, même à l'ombre d'un mur.
local function projecteurs(s: any, force: number)
	if not s.lampes then
		s.lampes = {}
		for i, c in { s.lumiere:Lerp(rgb(255, 255, 255), 0.35), rgb(255, 236, 210) } do
			local p = lueur(s, V(0.2, 0.2, 0.2), c)
			p.Transparency = 1
			local cote = if i == 1 then V(-0.42, 0.5, -0.62) else V(0.5, 0.3, -0.5)
			p.CFrame = CFrame.new(s.pied * (cote * math.min(s.taille, 62)))
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Shadows = c, 60, false
			l.Parent = p
			table.insert(s.lampes, l)
		end
	end
	for i, l in s.lampes do
		l.Brightness = (if i == 1 then 2.6 else 1.5) * force
	end
end

-- Dans la lumière : les os, les muscles, la peau. Puis il se relève.
local function former(s: any, st: number, dt: number)
	local taille: number = s.taille
	local corps = s.corps
	projecteurs(s, Maths.plage(st, T.Squelette, T.Muscles) * (1 - Maths.plage(st, T.Duree - 0.6, T.Duree)))
	des(s, st, T.Corps, "eveil", function()
		corps.anim:jouer("eveil", 0)
	end)
	local yeux = if st > T.Corps + 3.2 then s.pied * V(0, taille * 0.86, -400) else nil
	corps:avancer(dt, s.pied, Vector3.zero, { sol = nil, rythme = s.vite, cible = yeux })
	-- 1. Le squelette
	if st >= T.Squelette and not s.os and not s.fait.muscles then
		s.os = Pieces.squelette(corps)
		Sons.jouer("machoire_broie", s.place, 0.5, 0.8) -- les os se mettent en place
	end
	if s.os then
		s.os.avancer(Maths.plage(st, T.Squelette, T.Muscles - 0.1), Maths.plage(st, T.Muscles - 0.35, T.Muscles + 0.1))
	end
	-- 2. Les muscles recouvrent les os
	des(s, st, T.Muscles, "muscles", function()
		if s.muscles then
			corps:habiller(s.muscles)
		end
		Sons.jouer("coup_titan", s.place, 0.6, 0.75)
		Effets.souffle("eclat", corps:os("buste").Position, 30, 4, nil, s.couleur)
	end)
	if st >= T.Muscles then
		corps:montrer(Maths.plage(st, T.Muscles, T.Muscles + 0.4))
	end
	if s.os and st > T.Muscles + 0.55 then
		s.os.detruire()
		s.os = nil
	end
	-- 3. La peau recouvre les muscles, la vapeur monte
	des(s, st, T.Peau + 0.12, "peau", function()
		corps:habiller(nil)
		Effets.souffle("eclat", corps:os("colonne").Position, 40, 5, nil, s.couleur)
		Sons.jouer("vapeur", corps:os("buste").Position, 1)
		Sons.pendant("vapeur_pression", corps:os("buste").Position, 2.2 / s.vite, 0.7)
	end)
	local h = s.halo :: Highlight?
	if h then
		local a = 1 - math.abs(Maths.plage(st, T.Muscles - 0.12, T.Muscles + 0.5) * 2 - 1)
		local b = if st < T.Peau + 0.12 then Maths.plage(st, T.Peau - 0.12, T.Peau + 0.1) else 1 - Maths.plage(st, T.Peau + 0.12, T.PeauFin)
		local k = math.max(a, b)
		h.FillTransparency = 1 - 0.96 * k
		h.OutlineTransparency = 1 - 0.8 * k
	end
	-- Vapeur, braises, débris aspirés
	s.jet = (s.jet or 0) + dt * s.vite
	if s.jet > 0.07 then
		s.jet = 0
		local a = math.random() * math.pi * 2
		local bord = s.place + V(math.cos(a), 0, math.sin(a)) * taille * 0.34
		if st < T.PeauFin then
			Effets.souffle("braise", s.place + V(0, taille * 0.2, 0), 4, 2)
			Effets.gravats(bord, 2, taille * 0.024, 26, CT.Modeles[s.forme.modele].matiere, Enum.Material.Slate, corps:os("buste").Position)
			Effets.souffle("poussiere", bord, 2, math.clamp(taille / 18, 1, 5), V(math.cos(a), 0.4, math.sin(a)))
		end
		if st > T.Peau then
			-- Elle sort du dos et des épaules, puis se dissipe.
			local os_ = ({ "buste", "epauleG", "epauleD", "cou", "colonne", "coudeD" })[math.random(1, 6)]
			local force = 1 - 0.92 * Maths.plage(st, T.PeauFin, 5.9) -- elle se dissipe quand il se relève
			if math.random() < force then
				Effets.souffle("vapeur", corps:os(os_).Position, 4, math.clamp(taille / 16, 1, 6), HAUT)
			end
		end
	end
	-- Le poing quitte le sol, il se redresse, il crie.
	des(s, st, T.Corps + 2.35, "leve", function()
		local p = corps:os("poignetD").Position
		Effets.souffle("poussiere", V(p.X, s.place.Y, p.Z), 8, taille / 26)
		Effets.gravats(V(p.X, s.place.Y + 1, p.Z), 8, taille * 0.02, 16, rgb(140, 128, 112))
		Sons.titan(s.id, "pas", s.place, 1, 0.9)
		Contexte.dire("tremble", s.place, 0.5, 300)
	end)
	des(s, st, T.Corps + 3.6, "cri", function()
		local tete = corps:os("tete").Position
		Sons.titan(s.id, "cri", tete, 1)
		Effets.onde(s.place, T.RayonSouffle * taille / 54, s.couleur, 0.7)
		Contexte.dire("tremble", s.place, 1.1, 520)
		Effets.cri(tete + s.pied.LookVector * taille * 0.05, s.pied.LookVector, taille, nil, 5)
		Effets.souffle("vapeur", tete + s.pied.LookVector * taille * 0.05, 5, math.clamp(taille / 40, 0.5, 3), s.pied.LookVector)
	end)
end

local function avancerUne(s: any, dt: number)
	local reel = os.clock() - s.debut
	local st = reel * s.vite
	local r = s.racine :: BasePart
	if not s.perso.Parent or not r.Parent or reel > s.duree + 1.6 then
		Transformation.fermer(s.userId)
		return
	end
	local poseur = s.poseur
	if s.moi then
		-- Le corps reste où il est, puis rejoint les pieds du titan une fois caché.
		local but = if st < T.Eclair + 0.1 then s.base else s.pied * CFrame.new(0, 3, 0)
		if (r.Position - but.Position).Magnitude > 40 then
			r.CFrame = but
		end
		r.CFrame = r.CFrame:Lerp(but, Maths.lissage(12, dt))
		r.AssemblyLinearVelocity, r.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	end
	-- Le ciel, pour tous ceux qui sont assez près.
	local loin = (s.place - Camera.dernier.Position).Magnitude
	if loin < T.Portee then
		local f = Maths.doux(Maths.plage(st, T.Ciel, T.Eclair)) * (1 - Maths.doux(Maths.plage(st, T.EclairFin, T.CielFin)))
		Ciel.demander(s.userId, s.place, s.lumiere, f * (if s.moi then 1 else math.clamp(1.25 - loin / T.Portee, 0, 1)), if s.rouge then 1 else 0.7)
		s.vent = (s.vent or 0) + dt * f
		if s.vent > 0.05 then
			-- Le vent tourne autour de lui et soulève la poussière.
			s.vent = 0
			local a = math.random() * math.pi * 2
			local d = s.taille * (0.4 + math.random() * 0.8)
			Effets.souffle("poussiere", s.place + V(math.cos(a) * d, 1 + math.random() * 5, math.sin(a) * d), 1, 2.5, V(-math.sin(a), 0.2, math.cos(a)))
		end
	end
	if st < T.Eclair then
		local B: CFrame = s.base
		local sc = poseur.scene
		local ik: { [string]: any } = {}
		-- Pieds plantés, écartés, qui ne glissent pas.
		if s.auSol then
			for _, c in { "G", "D" } do
				local signe = if c == "G" then -1 else 1
				local u = Maths.doux(Maths.plage(st, if c == "G" then 0.05 else 0.25, if c == "G" then 0.35 else 0.55))
				local x, z = 0.5 + 0.75 * u, if c == "G" then -0.55 * u else 0.6 * u
				local leve = math.sin(u * math.pi) * 0.35
				ik["pied" .. c] = CFrame.new((B * V(signe * x, 0, z)).X, s.hautSol + 0.15 + leve, (B * V(signe * x, 0, z)).Z) * B.Rotation * A(0, -signe * 0.35 * u, 0)
			end
			des(s, st, 0.35, "pied1", function()
				Effets.souffle("poussiere", V(r.Position.X, s.hautSol, r.Position.Z), 4, 0.6)
				Sons.jouer("reception", r, 0.7)
			end)
		end
		sc.pose = if st < T.Leve - 0.12 then P1 elseif st < T.Morsure then P2 else P3
		local m = poseur.monde
		if st > T.Leve - 0.1 and m.tete then
			-- La main arrive à la bouche d'un coup, puis reste serrée entre les dents.
			local bouche = m.tete * V(0.06, -0.28, -0.72)
			local u = Maths.accelere(Maths.plage(st, T.Leve, T.Morsure))
			ik.mainD = (B * V(1.15, 0.9 + 0.5 * u, -1.25)):Lerp(bouche, u)
		end
		sc.ik = ik
		des(s, st, T.Leve - 0.1, "leveMain", function()
			Sons.jouer("serum_coeur", if s.moi then nil else r, 0.7)
		end)
		des(s, st, T.Morsure, "morsure", function()
			morsure(s)
		end)
		des(s, st, T.Eclair - T.Silence, "silence", function()
			if s.moi then
				Sons.silence(true) -- plus un bruit, juste avant l'éclair
			end
		end)
		if s.fait.morsure then
			-- Des étincelles courent sur lui jusqu'à l'éclair, de plus en plus vite.
			local u = Maths.plage(st, T.Morsure, T.Eclair)
			s.lampe.Brightness = 1.4 + 3.6 * u
			s.arc = (s.arc or 0) + dt * s.vite * (1 + 3 * u)
			if s.arc > 0.13 then
				s.arc = 0
				local nom = ({ "haut", "brasG", "brasD", "bas", "cuisseG", "cuisseD", "tete" })[math.random(1, 7)]
				local o = m[nom]
				if o then
					local d = Maths.unite(V(math.random() - 0.5, math.random() - 0.3, math.random() - 0.5))
					Effets.eclair(o.Position + d * 0.6, o.Position + d * (1.6 + 2.4 * u), rgb(255, 220, 100), 0.05 + 0.05 * u, 0.14)
				end
				if s.moi then
					Camera.secouer(0.12 + 0.3 * u)
				end
			end
		end
		s.corps:avancer(dt, s.pied, Vector3.zero, { sol = nil })
	else
		des(s, st, T.Eclair, "eclair", function()
			eclairer(s)
		end)
		local e = s.eclair
		if e then
			local f = Maths.plage(st, T.Eclair, T.Eclair + 0.06) * (1 - 0.35 * Maths.plage(st, T.Eclair + 0.4, T.EclairFin - 0.6)) * (1 - Maths.accelere(Maths.plage(st, T.EclairFin - 0.5, T.EclairFin)))
			if st >= T.EclairFin then
				e.detruire()
				s.eclair = nil
			else
				e.avancer(dt * s.vite, f)
				s.tonnerre = (s.tonnerre or 0.7) - dt * s.vite
				if s.tonnerre <= 0 then
					s.tonnerre = 0.6 + math.random() * 0.4
					Sons.jouer("serum_eclair", s.place, 0.45 * f, 0.8 + math.random() * 0.25)
				end
				Contexte.dire("tremble", s.place, 0.2 + 0.28 * f, 700)
			end
		end
		if not s.donne then
			former(s, math.min(st, T.Duree + 0.2), dt)
		end
	end
end

-------------------------------------------------------------- Caméra de la scène, pour celui qui se transforme
local function filmer(_dt: number, cf: CFrame, champ: number): (CFrame?, number?)
	local s = Transformation.scenes[Contexte.joueur.UserId]
	if not s then
		return cf, champ
	end
	local st = math.min((os.clock() - s.debut) * s.vite, T.Duree)
	local H = s.taille
	local a = lire(st, 2)
	local d, h, y = lire(st, 3) + lire(st, 4) * H, lire(st, 5) + lire(st, 6) * H, lire(st, 7) + lire(st, 8) * H
	-- Du soldat vers le titan : le centre glisse en même temps que la caméra recule.
	local centre = (s.base.Position - V(0, 3, 0)):Lerp(s.place, Maths.doux(Maths.plage(st, T.Morsure, T.Eclair)))
	local dir = A(0, s.lacet + a, 0) * V(0, 0, 1)
	local regard = centre + V(0, y, 0)
	local oeil = Camera.degager(centre + dir * d + V(0, h, 0), regard)
	local vue = CFrame.lookAt(oeil, regard)
	local f = lire(st, 9)
	-- Les derniers instants rejoignent exactement la caméra du jeu.
	local u = Maths.doux(Maths.plage(st, T.Duree - 0.5, T.Duree))
	if u > 0 then
		vue = vue:Lerp(Camera.vueTitan(s.place, H), u)
		f += (80 - f) * u
	end
	return vue, f
end

function Transformation.fermer(userId: number, garderCorps: boolean?)
	local s = Transformation.scenes[userId]
	if not s then
		return
	end
	Transformation.scenes[userId] = nil
	fermerVisuels(s)
	s.poseur.scene = nil
	if garderCorps then
		s.corps:habiller(nil)
		s.corps:montrer(1)
	end
	if s.halo then
		TweenService:Create(s.halo, TweenInfo.new(0.4), { FillTransparency = 1, OutlineTransparency = 1 }):Play()
		local h = s.halo
		task.delay(0.5, function()
			h:Destroy()
		end)
	end
	if s.perso.Parent then
		lames(s.perso, true)
	end
	Cables.lacher(userId .. "G")
	Cables.lacher(userId .. "D")
	if s.moi then
		Camera.libre = nil
		Contexte.enScene = false
		Contexte.dire("scene", false)
		Sons.silence(false)
		Sons.etouffer(0, 0.2)
	end
	if not garderCorps then
		s.corps:detruire()
		Transformation.cacher(s.perso, false)
		if s.moi and Contexte.vivant then
			Vol.reprendre(Vector3.zero)
		end
	end
end

function Transformation.avancer(dt: number)
	Ciel.avancer(dt)
	for _, s in table.clone(Transformation.scenes) do
		avancerUne(s, dt)
	end
	reCache += dt
	if reCache > 0.3 then
		reCache = 0
		for perso in caches do
			if perso.Parent then
				appliquerCache(perso, true)
			else
				caches[perso] = nil
			end
		end
	end
end

-- Temps restant avant la fin de la scène, pour garder les touches appuyées un peu trop tôt.
function Transformation.reste(): number
	local s = Transformation.scenes[Contexte.joueur.UserId]
	return if s then s.duree - (os.clock() - s.debut) else 0
end

function Transformation.demarrer()
	-- F : un appui bref joue la version courte, un appui maintenu la scène complète.
	local appui = 0
	local function lancer(longue: boolean)
		appui = 0
		if Contexte.enJeu() and not Contexte.forme and not Contexte.enScene and not Contexte.pris then
			Reseau.Action:FireServer("serum", longue, Camera.regard())
		end
	end
	Contexte.sur("appui", function(action: string)
		if action == "serum" and Contexte.enJeu() and not Contexte.bloque and not Contexte.forme and not Contexte.enScene and not Contexte.pris then
			if Contexte.ravitaillable then
				return -- près d'une caisse, F sert à se ravitailler
			end
			if Contexte.armes.jauge < 0.999 then
				Contexte.dire("avis", "JAUGE DE SÉRUM INCOMPLÈTE : tranche des nuques")
				return
			end
			appui = os.clock()
			local ici = appui
			task.delay(T.AppuiLong, function()
				if appui == ici then
					lancer(true)
				end
			end)
		end
	end)
	Contexte.sur("relache", function(action: string)
		if action == "serum" and appui > 0 then
			lancer(false)
		end
	end)
	Reseau.Forme.OnClientEvent:Connect(function(nom: string, ...)
		if nom == "scene" then
			commencer(...)
			if Contexte.enScene then
				Camera.libre = filmer
			end
		end
	end)
end

return Transformation
