--!strict
-- LA TRANSFORMATION, dans la partie et sans coupure (réglages : Config/TransformationConfig).
-- La caméra recule, il mord sa main à la base du pouce, un silence, puis l'éclair le frappe 4 ou 5 secondes : une boule d'énergie
-- vivante grossit autour de lui, se contracte, explose. Dans la lumière, le titan est là, accroupi ; il se redresse et crie,
-- ou se redresse en silence si ce titan ne crie pas (Config/Cris). Aucun sang, aucune blessure.
-- Le Titan Colossal, une fois par mission : la boule se contracte, un silence, et une énorme explosion éclate devant lui (Config/ColossalConfig).
-- Seul celui qui se transforme voit sa caméra bouger. Le changement de personnage est toujours caché : par la boule, puis par le flash.
local Players = game:GetService("Players")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local T = require(Vertige.Config.TransformationConfig)
local Colossal = require(Vertige.Config.ColossalConfig)
local Cris = require(Vertige.Config.Cris)
local CF_ = require(Vertige.Config.Formes)
local CT = require(Vertige.Config.Titans)
local Gestes = require(Vertige.Commun.Gestes)
local Maths = require(Vertige.Commun.Maths)
local Reseau = require(Vertige.Commun.Reseau)
local Contexte = require(script.Parent.Contexte)
local Vol = require(script.Parent.Vol)
local Camera = require(script.Parent.Camera)
local Cables = require(script.Parent.Cables)
local Poses = require(script.Parent.Poses)
local Corps = require(script.Parent.Corps)
local Pieces = require(script.Parent.Pieces)
local Boule = require(script.Parent.Boule)
local Ciel = require(script.Parent.Ciel)
local Effets = require(script.Parent.Effets)
local Explosion = require(script.Parent.Explosion)
local Sons = require(script.Parent.Sons)
local Skins = require(script.Parent.Skins)
local Crier = require(script.Parent.Crier)
local Vie = require(script.Parent.Vie)
local Commun = require(script.Parent.Formes.Commun)
local Transformation = {}
local V = Vector3.new
local A = CFrame.Angles
local HAUT = V(0, 1, 0)
local rgb = Color3.fromRGB
local BLANC = rgb(255, 255, 255)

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
	for _, n in { "LameG", "LameD", "PoigneeD" } do -- la main droite est libre : il va la mordre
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
-- 1. Il se campe, regard dur, menton bas. 2. Le bras monte : l'épaule, puis le coude, puis la main. 3. Il mord, la tête avance.
-- 4. Dans l'éclair : le dos se cambre, les bras s'ouvrent.
local P1 = Poses.pose({ racine = V(0, -0.3, 0), haut = V(-5, 4, 0), tete = V(-9, -4, 0), brasD = V(-10, 0, 20), avantD = V(30, 0, 0), brasG = V(-8, 0, -18), avantG = V(30, 0, 0), cuisseD = V(4, 0, 12), tibiaD = V(-16, 0, 0), cuisseG = V(10, 0, -12), tibiaG = V(-18, 0, 0) })
local P2 = Poses.pose({ racine = V(0, -0.36, 0), haut = V(-2, 12, 0), tete = V(-3, -8, 0), brasD = V(74, 0, 30), avantD = V(96, 0, 0), brasG = V(-16, 0, -26), avantG = V(44, 0, 0), mainG = V(0, 0, 0), cuisseD = V(4, 0, 12), tibiaD = V(-16, 0, 0), cuisseG = V(10, 0, -12), tibiaG = V(-18, 0, 0) })
local P3 = Poses.pose({ racine = V(0, -0.46, 0), haut = V(-12, 12, 0), tete = V(-13, -6, 0), brasD = V(80, 0, 26), avantD = V(100, 0, 0), brasG = V(-26, 0, -34), avantG = V(62, 0, 0), mainG = V(0, 0, 0), cuisseD = V(6, 0, 14), tibiaD = V(-22, 0, 0), cuisseG = V(12, 0, -14), tibiaG = V(-24, 0, 0) })
local P4 = Poses.pose({ racine = V(0, 0.1, 0), haut = V(22, 0, 0), tete = V(30, 0, 0), brasD = V(-34, 0, 74), avantD = V(34, 0, 0), brasG = V(-34, 0, -74), avantG = V(34, 0, 0), cuisseD = V(-8, 0, 12), tibiaD = V(-34, 0, 0), cuisseG = V(8, 0, -12), tibiaG = V(-46, 0, 0) })
-- La main dans la bouche, dans le repère de la tête : paume vers le bas, le pouce contre les dents.
local MORD = CFrame.fromMatrix(Vector3.zero, V(0.43, 0.9, 0).Unit, V(0.9, -0.43, 0).Unit, V(0, 0, -1))
local BASE_POUCE = V(0.049, -0.26, -0.266) -- la base du pouce, sur la forme « main_mordue »
local BOUCHE = V(0.03, -0.24, -0.6) -- la bouche, dans le repère de la tête

-------------------------------------------------------------- Caméra
-- Chaque ligne : { temps, angle, distance (studs, part), hauteur (studs, part), hauteur regardée (studs, part), champ }
local function lire(CLES: { { number } }, t: number, i: number): number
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

-- Le trajet de la caméra pour ce titan : les réglages, un temps d'arrêt devant lui, puis le retour derrière son épaule.
local function trajet(duree: number): { { number } }
	local l = table.clone(T.Camera)
	local dernier = table.clone(l[#l])
	dernier[1] = math.max(dernier[1] + 0.1, duree - T.Retour)
	dernier[2] -= 0.06
	table.insert(l, dernier)
	local fin = { duree }
	for _, x in T.CameraFin do
		table.insert(fin, x)
	end
	table.insert(l, fin)
	return l
end

-------------------------------------------------------------- Une scène
-- L'heure de la scène : elle avance moins vite pendant l'éclair, qui dure plus longtemps chez certains titans.
local function temps(s: any): number
	return T.horloge(s.id, (os.clock() - s.debut) * s.vite)
end
local filtre = RaycastParams.new()
filtre.FilterType = Enum.RaycastFilterType.Include

-- centre : celui de la grande explosion du Colossal, s'il y en a une. essai : pour la zone de test, la scène se joue au rythme voulu, sans le serveur.
local function commencer(userId: number, idForme: string, place: Vector3, lacet: number, t0: number, centre: Vector3?, essai: number?)
	local j = Players:GetPlayerByUserId(userId)
	local perso = j and j.Character
	local racine = perso and perso.PrimaryPart
	if not j or not perso or not racine then
		return
	end
	if Transformation.scenes[userId] then
		Transformation.fermer(userId)
	end
	local poseur = Poses.de(perso) or Poses.nouveau(perso)
	local forme = CF_.Formes[idForme]
	local moi = j == Contexte.joueur
	local r = T.Titans[idForme] or T.Titans.assaillant
	local duree = T.duree(idForme, centre ~= nil) - T.plus(idForme) -- à l'heure de la scène
	local s: any = {
		userId = userId, perso = perso, racine = racine, poseur = poseur, moi = moi, id = idForme, forme = forme, taille = forme.taille, reglage = r,
		debut = os.clock() - math.clamp(workspace:GetServerTimeNow() - t0, 0, 0.5), duree = duree, vite = essai or 1, essai = essai ~= nil,
		base = CFrame.new(racine.Position) * A(0, lacet, 0), pied = CFrame.new(place) * A(0, lacet, 0), place = place, lacet = lacet,
		explose = centre, detonation = T.Naissance + Colossal.Silence,
		fait = {} :: { [string]: boolean }, objets = {} :: { Instance }, cles = trajet(duree),
		rayon = T.Boule.arrivee * forme.taille * r.boule, tCache = T.Eclair + T.Boule.cache * (T.Contracte - T.Eclair), decharge = 0,
	}
	Transformation.scenes[userId] = s
	if centre then
		s.explosion = Explosion.lancer(centre, s.debut + (s.detonation + T.plus(idForme)) / s.vite, s.vite)
	end
	local map = workspace:FindFirstChild("Map")
	filtre.FilterDescendantsInstances = if map then { map, workspace.Terrain } else { workspace.Terrain }
	local sol = workspace:Raycast(racine.Position, HAUT * -5.5, filtre)
	s.auSol = sol ~= nil
	local dessous = sol or workspace:Raycast(racine.Position, HAUT * -600, filtre)
	s.hautSol = if dessous then dessous.Position.Y else place.Y
	-- Le titan est préparé tout de suite, caché, pour apparaître sans attente.
	local modele, style = Skins.modele(j, idForme)
	s.corps = Corps.nouveau(modele, forme.taille, userId % 97, s.pied, style)
	s.corps:montrer(0)
	s.corps.anim:jouer("accroupi")
	task.spawn(Transformation.preparer, centre ~= nil)
	lames(perso, false)
	Cables.lacher(userId .. "G")
	Cables.lacher(userId .. "D")
	poseur.scene = { pose = P1, ik = {} }
	if moi then
		Contexte.enScene = true
		Contexte.dire("scene", true)
		Vol.arreter()
		Camera.lacet, Camera.tangage = lacet, -0.1
		Camera.visee = true
		Camera.fondre(0.6)
		Sons.etouffer(0.6, 0.7)
		Sons.jouer("serum_souffle", nil, 1)
	else
		Sons.jouer("serum_souffle", racine, 0.5)
	end
end

-- Fait une chose une seule fois, à partir d'un temps donné.
local function des(s: any, st: number, t: number, nom: string, f: () -> ())
	if st >= t and not s.fait[nom] then
		s.fait[nom] = true
		f()
	end
end
local function garder(s: any, p: Instance): any
	table.insert(s.objets, p)
	return p
end
local function fermerVisuels(s: any)
	for _, o in s.objets do
		o:Destroy()
	end
	table.clear(s.objets)
	for _, n in { "boule", "eclair" } do
		if s[n] then
			s[n].detruire()
			s[n] = nil
		end
	end
	if s.son then
		s.son.fermer()
		s.son = nil
	end
	s.main = nil
end
local function flash(s: any, p: Vector3)
	-- Un seul flash par moment fort, jamais plus de 0,2 seconde.
	local d = (p - Camera.dernier.Position).Magnitude
	if s.moi or d < 500 then
		local force = if Contexte.options.flashs == true then T.OpaciteReduite else T.Opacite
		Effets.flash(force * (if s.moi then 1 else math.clamp(1 - d / 500, 0, 0.6)), T.Flash, s.reglage.eclair:Lerp(BLANC, 0.6))
	end
end

-- Où est la boule : autour de lui d'abord ; quand elle le cache, elle glisse vers l'endroit où le titan va se poser.
local function centreBoule(s: any, st: number): (Vector3, number)
	local u = Maths.doux(Maths.plage(st, s.tCache, T.Contracte))
	return s.base.Position:Lerp(s.place + V(0, s.rayon * 0.84, 0), u), u
end

-------------------------------------------------------------- Le soldat : il se campe, lève la main et la mord
-- Une vraie main avec un pouce, de la couleur de sa peau : les personnages Roblox n'ont pas de doigts.
local function mainDetaillee(s: any)
	local vraie = s.perso:FindFirstChild("RightHand")
	local j = s.poseur.joints.mainD
	if not s.main and vraie and j and Pieces.pret("main_mordue") then
		s.main = Pieces.creer("main_mordue", vraie.Color, Enum.Material.SmoothPlastic)
		garder(s, s.main.p)
	end
	local m = s.poseur.monde.mainD
	if s.main and vraie and m then
		vraie.LocalTransparencyModifier = 1
		Pieces.poser(s.main, m * CFrame.new(j.c1.Position), V(1, 1, 1))
	end
end
local function morsure(s: any)
	local m = s.poseur.monde.tete
	local p: Vector3 = if m then m * (BOUCHE + V(0, 0, -0.1)) else s.base * V(0.1, 1.6, -0.8)
	Sons.jouer("morsure", if s.moi then nil else p, 1)
	-- Juste une petite étincelle à l'endroit de la morsure.
	Effets.souffle("etincelle", p, 10, 0.3, nil, s.reglage.eclair)
	for _ = 1, 3 do
		local d = Maths.unite(V(math.random() - 0.5, math.random() - 0.3, math.random() - 0.5)) * (0.5 + math.random() * 0.7)
		Effets.eclair(p, p + d, s.reglage.eclair, 0.03, 0.18)
	end
	if s.moi then
		Camera.secouer(0.28)
	end
end
local function soldat(s: any, st: number)
	local poseur, B = s.poseur, s.base :: CFrame
	local sc = poseur.scene
	local ik: { [string]: any } = {}
	if s.auSol and st < T.Eclair + 0.5 then
		-- Pieds plantés, écartés, qui ne glissent pas.
		for _, c in { "G", "D" } do
			local signe = if c == "G" then -1 else 1
			local u = Maths.doux(Maths.plage(st, if c == "G" then 0.05 else 0.28, if c == "G" then 0.36 else 0.6))
			local x, z = 0.5 + 0.6 * u, if c == "G" then -0.5 * u else 0.55 * u
			local q = B * V(signe * x, 0, z)
			ik["pied" .. c] = CFrame.new(q.X, s.hautSol + 0.15 + math.sin(u * math.pi) * 0.35, q.Z) * B.Rotation * A(0, -signe * 0.35 * u, 0)
		end
		des(s, st, 0.5, "pied1", function()
			Effets.souffle("poussiere", V(B.X, s.hautSol, B.Z), 4, 0.6)
			Sons.jouer("reception", s.racine, 0.6)
		end)
	end
	sc.pose = if st < T.Leve then P1 elseif st < T.Dents - 0.1 then P2 elseif st < T.Eclair + 0.08 then P3 else P4
	local m = poseur.monde
	if st >= T.Leve - 0.1 and st < T.Eclair + 0.12 and m.tete then
		-- La main décrit un arc devant lui, s'arrête une fraction de seconde au bord des lèvres, puis les dents se ferment d'un coup.
		local but = m.tete.Rotation * MORD
		local bouche = m.tete * BOUCHE - but * BASE_POUCE
		local approche = Maths.doux(Maths.plage(st, T.Leve - 0.1, T.Dents - 0.1))
		local serre = Maths.accelere(Maths.plage(st, T.Dents - 0.1, T.Dents))
		local a, b = B * V(1.35, -0.5, -0.5), B * V(1.75, 0.95, -1.5)
		local c = bouche + m.tete.LookVector * 0.32 * (1 - serre)
		local p = a:Lerp(b, approche):Lerp(b:Lerp(c, approche), approche)
		local j = poseur.joints.mainD
		local depart = B.Rotation * A(math.rad(60), 0, 0)
		local rot = depart:Lerp(but, Maths.doux(Maths.plage(approche, 0.25, 1)))
		ik.mainD = CFrame.new(p - (if j then rot * j.c1.Position else Vector3.zero)) * rot
	end
	sc.ik = ik
	if st >= T.Leve - 0.1 then
		mainDetaillee(s)
	end
	des(s, st, T.Dents, "morsure", function()
		morsure(s)
	end)
	des(s, st, T.Silence, "silence", function()
		if s.moi then
			Sons.silence(true) -- plus un bruit, juste avant l'éclair
		end
	end)
end

-------------------------------------------------------------- L'éclair et la boule
local function frapper(s: any)
	local p: Vector3 = s.base.Position
	local r = s.reglage
	s.eclair = Effets.foudre(p, p + V(40, T.Hauteur, -60), { couleur = r.eclair, epaisseur = T.Epaisseur * math.sqrt(s.taille / 54), branches = T.Branches, arcs = T.Arcs, rafale = T.Rafale })
	s.boule = Boule.nouvelle(p, { eclair = r.eclair, coeur = r.coeur, rayon = s.rayon, simple = not s.moi and (p - Camera.dernier.Position).Magnitude > 260 })
	if s.moi then
		Sons.silence(false)
		Sons.etouffer(0, 0.1)
	end
	Sons.titan(s.id, "transfo", p, 1) -- à chaque titan son éclair
	Sons.jouer("scene_eclair", p, 1)
	Sons.jouer("serum_gronde", p, 0.8)
	s.son = Sons.boucle("scene_boule", p)
	flash(s, p)
	Vie.menaces[s] = { pos = s.place, taille = s.taille } -- les habitants et les animaux s'enfuient
	Contexte.dire("tremble", p, T.Tremble.eclair, 900)
	local sol = V(p.X, s.hautSol, p.Z)
	Effets.onde(sol, 24, r.eclair, 0.5)
	Effets.gravats(sol, 14, 1.2, 46, rgb(140, 128, 112))
end
local function bouleVivante(s: any, st: number, dt: number)
	local p, glisse = centreBoule(s, st)
	local u = Maths.plage(st, T.Eclair, T.Contracte)
	local serre = Maths.accelere(Maths.plage(st, T.Contracte, T.Naissance - 0.02))
	s.boule.avancer(dt, u, serre, p)
	local sol = V(p.X, s.hautSol + (s.place.Y - s.hautSol) * glisse, p.Z)
	-- L'éclair reste 3 secondes, change de forme sans arrêt, et frappe le dessus de la boule.
	local f = Maths.plage(st, T.Eclair, T.Eclair + 0.06) * (0.72 + 0.28 * math.clamp(s.coup or 1, 0, 1)) * (1 - 0.5 * serre)
	s.eclair.viser(p + V(0, s.boule.rayon * 0.7, 0), sol)
	s.eclair.avancer(dt * s.vite, f)
	s.coup = math.max(0, (s.coup or 1) - dt * s.vite * 2.6)
	s.decharge -= dt * s.vite
	if s.decharge <= 0 and serre <= 0 then
		-- Une grosse décharge : la boule encaisse, se contracte, puis repousse. De plus en plus rapprochées.
		s.decharge = (T.Decharge[1] + math.random() * (T.Decharge[2] - T.Decharge[1])) * (1.25 - 0.5 * u)
		if st > T.Eclair + 0.2 then
			s.coup = 1
			s.boule.decharge(0.8 + 0.4 * math.random())
			Sons.jouer("serum_eclair", p, 0.4 + 0.25 * u, 0.8 + math.random() * 0.25)
			Contexte.dire("tremble", p, 0.3 + 0.4 * u, 600)
		end
	end
	if s.son then
		s.son.placer(p)
		s.son.regler(0.4 + 0.6 * u, 0.7 + 0.9 * u) -- son bourdonnement monte dans les aigus
	end
	if s.moi then
		s.vibre = (s.vibre or 0) + dt
		if s.vibre > 0.08 then
			s.vibre = 0
			Camera.secouer(T.Tremble.boule[1] + (T.Tremble.boule[2] - T.Tremble.boule[1]) * u)
		end
	end
	-- La poussière et les cailloux du sol se soulèvent vers elle.
	s.jet = (s.jet or 0) + dt * s.vite
	if s.jet > 0.09 then
		s.jet = 0
		local a = math.random() * math.pi * 2
		local bord = sol + V(math.cos(a), 0, math.sin(a)) * (s.boule.rayon * 1.6 + 6 + math.random() * 10)
		Effets.gravats(bord + V(0, 0.6, 0), 2, 0.5 + s.boule.rayon * 0.05, 14, rgb(134, 124, 110), Enum.Material.Slate, p)
		Effets.souffle("poussiere", bord, 2, math.clamp(s.boule.rayon / 7, 0.7, 3), Maths.unite(p - bord) * 1.4)
	end
	-- On ne voit plus la silhouette : le vrai personnage disparaît là, sans que personne ne le remarque.
	des(s, st, s.tCache + 0.12, "cache", function()
		Transformation.cacher(s.perso, true)
		if s.main then
			s.main.p.Transparency = 1
		end
	end)
end

-------------------------------------------------------------- La naissance
-- Il n'est d'abord qu'une silhouette sombre dans la lumière.
local function silhouette(s: any)
	local h = Instance.new("Highlight")
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.FillColor, h.OutlineColor = rgb(22, 16, 14), s.reglage.eclair:Lerp(BLANC, 0.5)
	h.FillTransparency, h.OutlineTransparency = 0.04, 0.35
	s.halo = h
	task.spawn(function()
		local c = s.corps
		while not c.v and not c.detruit do
			task.wait()
		end
		if c.v and s.halo == h then
			h.Adornee = c.v.modele
			h.Parent = c.v.modele
		end
	end)
end
-- La boule éclate : une bulle de lumière cache l'instant où le titan apparaît, puis une nappe de poussière roule au ras du sol.
local function eclater(s: any)
	local r, taille = s.reglage, s.taille :: number
	local centre = s.place + V(0, taille * 0.3, 0)
	local bulles = {}
	for k, nom in { "boule_vive2", "boule_vive1" } do
		local c = if k == 1 then r.eclair else r.coeur
		local x = if Pieces.pret(nom) then Pieces.creer(nom, c, Enum.Material.Neon) else nil
		if x then
			table.insert(bulles, { x = x, k = k })
		end
	end
	local rayon = T.RayonSouffle * r.souffle * math.sqrt(taille / 54) * 1.25
	local nappe = Effets.nappe(14, { portee = rayon, taille = math.clamp(taille * 0.5, 14, 44), vie = 2.4, couleur = rgb(206, 194, 174), opacite = 0.7 })
	for i = 0, 3 do
		task.delay(i * 0.09 / s.vite, nappe.bouffee, s.place, taille * (0.12 + 0.05 * i), 4, Commun.sol)
	end
	task.delay(0.5 / s.vite, nappe.fermer)
	local tour = math.random() * 6
	task.spawn(function()
		local t0 = os.clock()
		while true do
			local t = (os.clock() - t0) * s.vite
			for _, b in bulles do
				local grand = taille * (if b.k == 1 then 0.62 else 0.5) * Maths.freine(math.min(1, t / 0.1)) * (1 + 0.35 * t)
				Pieces.poser(b.x, CFrame.new(centre) * A(tour + t, t * 2, 0), V(1, 0.9, 1) * math.max(1, grand))
				b.x.p.Transparency = Maths.plage(t, if b.k == 1 then 0.12 else 0.2, if b.k == 1 then 0.62 else 0.5)
			end
			if t > 0.7 then
				break
			end
			task.wait()
		end
		for _, b in bulles do
			b.x.p:Destroy()
		end
	end)
	for i = 1, 16 do
		local a = i / 16 * math.pi * 2
		local d = V(math.cos(a), 0.12, math.sin(a))
		Effets.souffle("poussiere", s.place + V(d.X, 0.05, d.Z) * taille * 0.3, 3, math.clamp(taille / 14, 1, 7), d * 2)
	end
end
-- Deux petites lumières dans ses yeux. f : de 0 (éteints) à 1.
local function allumerYeux(s: any)
	if (s.corps:yeux()) then
		s.yeux = {}
		for i = 1, 2 do
			local p = garder(s, Effets.piece(V(1, 1, 1) * s.taille * 0.012, CFrame.new(0, -500, 0), s.reglage.coeur, Enum.Material.Neon, 0))
			p.Shape = Enum.PartType.Ball
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Shadows = s.reglage.eclair, math.min(60, s.taille * 0.16), 0, false
			l.Parent = p
			s.yeux[i] = { p = p, l = l }
		end
	end
end
local function regarder(s: any, f: number)
	if s.yeux then
		local g, d = s.corps:yeux()
		for i, x in s.yeux do
			x.p.CFrame = CFrame.new(if i == 1 then g else d)
			x.p.Transparency = 1 - f
			x.l.Brightness = 3 * f
		end
	end
end
-- De la vraie fumée sort de tout son corps, et encore quelques secondes après la scène.
local function vapeur(s: any)
	local corps = s.corps
	local fin = s.duree + T.Vapeur
	local colosse = s.taille > 100
	local avancer, fermer = Commun.jets(corps, Commun.CORPS, { debit = if colosse then 11 else 9, vitesse = 0.3, vie = 2.6, taille = if colosse then 1.2 else 1.15, opacite = if colosse then 0.85 else 0.5, large = 0.1, couleur = rgb(246, 242, 238) })
	task.spawn(function()
		while not corps.detruit do
			local st = temps(s)
			if st > fin then
				break
			end
			local force = math.min(1, 0.7 * s.reglage.vapeur) * (1 - 0.85 * Maths.plage(st, (if s.explose then s.detonation + Colossal.Duree else T.Naissance) + 0.4, fin))
			avancer(os.clock(), s.lacet, force)
			task.wait()
		end
		fermer()
	end)
end
local function naitre(s: any)
	local r, taille, p = s.reglage, s.taille :: number, s.place :: Vector3
	for _, n in { "boule", "eclair" } do
		if s[n] then
			s[n].detruire()
			s[n] = nil
		end
	end
	if s.son then
		s.son.fermer()
		s.son = nil
	end
	flash(s, p)
	eclater(s)
	s.corps.anim:jouer(r.pose, T.Reprise)
	silhouette(s)
	vapeur(s)
	Sons.jouer("scene_explosion", p, 1)
	Sons.jouer("maison_brisee", p, 0.5)
	Contexte.dire("tremble", p, T.Tremble.naissance, 1000 * r.souffle)
	Effets.onde(p, T.RayonSouffle * r.souffle, r.eclair, 0.8)
	Effets.fissurer(p, taille * 0.6 * math.min(1.4, r.souffle), { braise = r.eclair, duree = 14 })
	Effets.gravats(p, 30, taille * 0.03, 80, CT.Modeles[s.forme.modele].matiere)
	if s.id == "colossal" then
		Ciel.pluieDeCendres(9)
	end
	-- Deux lampes douces, devant et sur le côté : son corps reste visible, même à l'ombre d'un mur.
	s.lampes = {}
	for i, c in { r.eclair:Lerp(BLANC, 0.4), rgb(255, 236, 210) } do
		local x = garder(s, Effets.piece(V(0.2, 0.2, 0.2), CFrame.new(s.pied * ((if i == 1 then V(-0.42, 0.5, -0.62) else V(0.5, 0.3, -0.5)) * math.min(taille, 62))), c, Enum.Material.Neon, 1))
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Shadows = c, 60, false
		l.Parent = x
		table.insert(s.lampes, l)
	end
end

-------------------------------------------------------------- La naissance du Colossal, dans sa grande explosion
-- De gros nuages de fumée le cachent, s'écartent peu à peu : ses yeux, sa silhouette, puis lui, debout dans la vapeur.
local SOMBRE, GRISE = rgb(150, 116, 98), rgb(196, 186, 180)
local function fumer(s: any)
	s.fumees = {}
	for i = 1, 15 do
		local nom = "nuage_" .. (1 + i % 4)
		if Pieces.pret(nom) then
			local x = Pieces.creer(nom, SOMBRE, Enum.Material.SmoothPlastic)
			if x then
				garder(s, x.p)
				x.p.Transparency = 1
				local a = i * 2.39996
				table.insert(s.fumees, { x = x, a = a, h = ((i - 1) % 5) / 4, r = 0.08 + 0.15 * ((i * 5 % 7) / 6), k = 0.34 + 0.12 * ((i * 3 % 5) / 4), penche = A(math.sin(i * 2.1) * 0.9, 0, math.cos(i * 3.3) * 0.9) })
			end
		end
	end
end
local function colosse(s: any, st: number, dt: number)
	local corps, taille = s.corps, s.taille :: number
	local t = st - s.detonation -- secondes depuis la détonation
	des(s, st, T.Naissance, "eclair", function()
		-- La boule s'est contractée d'un coup : plus de lumière, plus un bruit.
		fermerVisuels(s)
		s.lampes = {}
		if s.moi or (s.place - Camera.dernier.Position).Magnitude < Colossal.Rayon * 1.6 then
			s.muet = true
			Sons.silence(true)
		end
	end)
	des(s, st, s.detonation, "detone", function()
		if s.muet then
			s.muet = false
			Sons.silence(false)
		end
		fumer(s)
	end)
	des(s, st, s.detonation + 1.2, "leve", function()
		corps:montrer(1)
		silhouette(s)
	end)
	des(s, st, s.detonation + Colossal.Silhouette - 2.3, "eveil", function()
		corps.anim:jouer(s.reglage.pose, T.Reprise) -- il se redresse lentement, bouche fermée, sans un cri
	end)
	corps:avancer(dt, s.pied, Vector3.zero, { sol = nil, rythme = s.vite, cible = if t > Colossal.Silhouette then s.pied * V(0, taille * 0.72, -140) else nil })
	local ouvre = Maths.doux(Maths.plage(t, Colossal.Silhouette - 0.5, Colossal.Duree + 0.9))
	for _, f in s.fumees or {} do
		local vient = Maths.freine(Maths.plage(t, 0.2, 1.1))
		local k = taille * f.k * (0.4 + 0.6 * vient + 0.35 * ouvre)
		local r = taille * (f.r + 0.42 * ouvre)
		local p = s.place + V(math.cos(f.a + t * 0.12) * r, taille * (0.04 + 0.92 * f.h) + ouvre * taille * 0.1, math.sin(f.a + t * 0.12) * r)
		Pieces.poser(f.x, CFrame.new(p) * A(0, f.a + t * 0.2, 0) * f.penche, V(k, k * 1.3, k * 1.2))
		f.x.p.Color = SOMBRE:Lerp(GRISE, Maths.plage(t, 2.6, Colossal.Duree))
		f.x.p.Transparency = if vient <= 0 then 1 else math.max(1 - vient * 3, ouvre)
	end
	local h = s.halo :: Highlight?
	if h then
		local u = Maths.doux(Maths.plage(t, Colossal.Silhouette + 0.35, Colossal.Duree + 0.3))
		h.FillTransparency, h.OutlineTransparency = 0.04 + 0.96 * u, 0.35 + 0.65 * u
	end
	des(s, st, s.detonation + Colossal.Silhouette - 0.4, "yeux", function()
		allumerYeux(s)
		vapeur(s)
	end)
	regarder(s, Maths.plage(t, Colossal.Silhouette - 0.4, Colossal.Silhouette - 0.2) * (1 - Maths.plage(t, Colossal.Duree + 0.4, Colossal.Duree + 1.2)))
end

local function titan(s: any, st: number, dt: number)
	local corps, taille = s.corps, s.taille :: number
	des(s, st, T.Naissance, "eclair", function()
		naitre(s)
	end)
	local devant = if st > T.Naissance + T.Yeux then s.pied * V(0, taille * 0.7, -60) else nil -- accroupi, il lève déjà les yeux
	corps:avancer(dt, s.pied, Vector3.zero, { sol = nil, rythme = s.vite, cible = devant })
	-- Le titan n'apparaît que lorsque la bulle de lumière le recouvre entièrement.
	des(s, st, T.Naissance + 0.09, "visible", function()
		corps:montrer(1)
	end)
	local h = s.halo :: Highlight?
	if h then
		local u = Maths.doux(Maths.plage(st, T.Naissance + 0.5, T.Naissance + T.Ombre))
		h.FillTransparency, h.OutlineTransparency = 0.04 + 0.96 * u, 0.35 + 0.65 * u
	end
	-- Ses yeux s'allument avant qu'on voie son corps.
	des(s, st, T.Naissance + T.Yeux, "yeux", function()
		allumerYeux(s)
	end)
	regarder(s, Maths.plage(st, T.Naissance + T.Yeux, T.Naissance + T.Yeux + 0.12) * (1 - Maths.plage(st, T.Debout + 0.5, T.Debout + 1.3)))
	for i, l in s.lampes do
		l.Brightness = (if i == 1 then 2.6 else 1.5) * Maths.plage(st, T.Naissance + 0.2, T.Debout) * (1 - Maths.plage(st, s.duree - 0.6, s.duree))
	end
	-- Debout : il crie, ou il se redresse bouche fermée et fait un premier pas très lourd.
	des(s, st, T.Debout, "debout", function()
		if Cris.de(s.id).crie then
			Crier.lancer({ id = s.id, cle = s, corps = corps, actif = function(): boolean
				return not corps.detruit
			end })
		else
			corps.anim:jouer("dresser", T.RepriseMuet)
		end
	end)
	if not Cris.de(s.id).crie then
		des(s, st, T.Debout + Gestes.Liste.dresser.impacts[1] - T.RepriseMuet, "pas", function()
			local q = corps:os("chevilleD").Position
			Sons.titan(s.id, "pas", s.place, 1)
			Effets.souffle("poussiere", V(q.X, s.place.Y, q.Z), 12, math.clamp(taille / 20, 1, 6))
			Contexte.dire("tremble", s.place, 0.8, 420)
		end)
	end
end

local function avancerUne(s: any, dt: number)
	local st = temps(s)
	local r = s.racine :: BasePart
	if not s.perso.Parent or not r.Parent or st > s.duree + (if s.essai then 0 else 1.6) then
		Transformation.fermer(s.userId)
		return
	end
	if s.moi then
		-- Le corps reste où il est, puis rejoint les pieds du titan une fois caché.
		local cache = st > s.tCache + 0.3
		r.CFrame = if cache then s.pied * CFrame.new(0, 3, 0) else s.base
		r.AssemblyLinearVelocity, r.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	end
	-- Le ciel s'assombrit un peu, pour tous ceux qui sont assez près.
	local loin = (s.place - Camera.dernier.Position).Magnitude
	if loin < T.Portee and not (s.explose and st > s.detonation) then
		local f = Maths.doux(Maths.plage(st, T.Silence, T.Eclair + 0.5)) * (1 - Maths.doux(Maths.plage(st, T.Naissance, T.Debout + 0.6)))
		Ciel.demander(s.userId, s.place, s.reglage.eclair, f * (if s.moi then 1 else math.clamp(1.25 - loin / T.Portee, 0, 1)), T.CielSombre)
	end
	if st < T.Naissance then
		if not s.fait.cache then
			soldat(s, st)
		end
		des(s, st, T.Eclair, "frappe", function()
			frapper(s)
		end)
		if s.boule then
			bouleVivante(s, st, dt)
		end
		s.corps:avancer(dt, s.pied, Vector3.zero, { sol = nil })
	elseif not s.donne then
		if s.explose then
			colosse(s, st, dt)
		else
			titan(s, st, dt)
		end
	end
end

-------------------------------------------------------------- Caméra de la scène, pour celui qui se transforme
local function filmer(_dt: number, cf: CFrame, champ: number): (CFrame?, number?)
	local s = Transformation.scenes[Contexte.joueur.UserId]
	if not s then
		return cf, champ
	end
	local st = math.min(temps(s), s.duree)
	local H, K = s.taille, s.cles
	if s.explose and st >= s.detonation then
		-- L'explosion : la caméra saute loin et haut pendant le flash, du côté le plus dégagé.
		local E, t = Colossal.Camera, st - s.detonation
		local function vers(signe: number, ou: number): (Vector3, Vector3)
			local vise = s.place:Lerp(s.explose, lire(E, ou, 6)) + V(0, lire(E, ou, 5), 0)
			return vise + A(0, s.lacet + signe * lire(E, ou, 2), 0) * V(0, 0, lire(E, ou, 3)) + V(0, lire(E, ou, 4) - lire(E, ou, 5), 0), vise
		end
		if not s.cote then
			local note = { 0, 0 }
			for k = 1, 2 do
				for _, ou in { 0.6, 2.4, 5 } do
					local oeil, vise = vers(if k == 1 then 1 else -1, ou)
					note[k] += (Camera.degager(oeil, vise) - vise).Magnitude
				end
			end
			s.cote = if note[2] > note[1] * 1.08 then -1 else 1
		end
		local oeil, vise = vers(s.cote, math.min(t, E[#E][1]))
		oeil = Camera.degager(oeil, vise)
		local vue, f = CFrame.lookAt(oeil, vise), lire(E, math.min(t, E[#E][1]), 7)
		local fin = Maths.doux(Maths.plage(st, s.duree - Colossal.Fin, s.duree))
		if fin > 0 then
			-- Elle contourne le titan et vient se placer derrière son épaule.
			local but = Camera.vueTitan(s.place, H)
			local pivot = s.place + V(0, H * 0.6, 0)
			local v0, v1 = vue.Position - pivot, but.Position - pivot
			local a0, a1 = math.atan2(v0.X, v0.Z), math.atan2(v1.X, v1.Z)
			local ecart = (a1 - a0 + math.pi) % (2 * math.pi) - math.pi
			local ang, r = a0 + ecart * fin, Maths.plat(v0).Magnitude + (Maths.plat(v1).Magnitude - Maths.plat(v0).Magnitude) * fin
			local ici = pivot + V(math.sin(ang) * r, v0.Y + (v1.Y - v0.Y) * fin, math.cos(ang) * r)
			vue = CFrame.new(ici) * CFrame.lookAt(ici, pivot):Lerp(but, fin).Rotation
			f += (80 - f) * fin
		end
		return vue, f
	end
	local a = lire(K, st, 2)
	local d, h, y = lire(K, st, 3) + lire(K, st, 4) * H, lire(K, st, 5) + lire(K, st, 6) * H, lire(K, st, 7) + lire(K, st, 8) * H
	-- Du soldat vers le titan : le centre glisse avec la boule.
	local _, u = centreBoule(s, st)
	local centre = (s.base.Position - V(0, 3, 0)):Lerp(s.place, u)
	local dir = A(0, s.lacet + a, 0) * V(0, 0, 1)
	local regard = centre + V(0, y, 0)
	local oeil = Camera.degager(centre + dir * d + V(0, h, 0), regard)
	local vue = CFrame.lookAt(oeil, regard)
	local f = lire(K, st, 9)
	-- Les derniers instants rejoignent exactement la caméra du jeu.
	local fin = Maths.doux(Maths.plage(st, s.duree - 0.5, s.duree))
	if fin > 0 then
		vue = vue:Lerp(Camera.vueTitan(s.place, H), fin)
		f += (80 - f) * fin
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
	Vie.menaces[s] = nil
	if s.muet then
		s.muet = false
		Sons.silence(false)
	end
	if s.explosion and (s.essai or temps(s) < s.detonation) then
		Explosion.annuler(s.explosion) -- interrompue avant la détonation : elle n'a jamais lieu
	end
	s.poseur.scene = nil
	if garderCorps then
		s.corps:montrer(1)
	end
	if s.halo then
		s.halo:Destroy()
		s.halo = nil
	end
	local vraie = s.perso:FindFirstChild("RightHand")
	if vraie then
		vraie.LocalTransparencyModifier = 0
	end
	if s.perso.Parent then
		lames(s.perso, true)
	end
	if s.moi then
		Camera.libre = nil
		Contexte.enScene = false
		Contexte.dire("scene", false)
		Sons.silence(false)
		Sons.etouffer(0, 0.2)
	end
	if not garderCorps then
		Sons.taire(s)
		s.corps:detruire()
		Transformation.cacher(s.perso, false)
		if s.moi and Contexte.vivant then
			Vol.reprendre(Vector3.zero)
		end
	end
end

function Transformation.avancer(dt: number)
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
	return if s then s.duree - temps(s) else 0
end

-- Charge d'avance la main, la boule et l'anneau de poussière : aucun blocage pendant la scène. Peut attendre.
function Transformation.preparer(avecExplosion: boolean?)
	Pieces.preparer("main_mordue")
	Boule.preparer()
	Pieces.preparer("collerette")
	if avecExplosion then
		Explosion.preparer()
	end
end

-- Zone de test : rejoue la scène sur place, sans le serveur. vite : 1 = normal, 0,25 = au ralenti.
function Transformation.essayer(id: string, vite: number)
	local r = Contexte.racine
	if not r or Contexte.forme or (Contexte.enScene and not Transformation.scenes[Contexte.joueur.UserId]) then
		return
	end
	local ancienne = Transformation.scenes[Contexte.joueur.UserId]
	local p: Vector3, lacet = r.Position, Camera.lacet
	if ancienne then
		if not ancienne.essai then
			return
		end
		p, lacet = ancienne.base.Position, ancienne.lacet
		Transformation.fermer(Contexte.joueur.UserId)
		r.CFrame = CFrame.new(p)
	end
	local map = workspace:FindFirstChild("Map")
	filtre.FilterDescendantsInstances = if map then { map, workspace.Terrain } else { workspace.Terrain }
	local sol = workspace:Raycast(p, HAUT * -600, filtre)
	commencer(Contexte.joueur.UserId, id, if sol then sol.Position else p - HAUT * 3, lacet, workspace:GetServerTimeNow(), nil, vite)
	if Contexte.enScene then
		Camera.libre = filmer
	end
end

function Transformation.demarrer()
	Contexte.sur("appui", function(action: string)
		if action == "serum" and Contexte.enJeu() and not Contexte.bloque and not Contexte.forme and not Contexte.enScene and not Contexte.pris then
			if Contexte.armes.jauge < 0.999 then
				Contexte.dire("avis", "JAUGE DE SÉRUM INCOMPLÈTE : tranche des nuques")
				return
			end
			Reseau.Action:FireServer("serum", Camera.regard())
		end
	end)
	Reseau.Forme.OnClientEvent:Connect(function(nom: string, ...)
		if nom == "scene" then
			commencer(...)
			if Contexte.enScene then
				Camera.libre = filmer
			end
		elseif nom == "explosion" then
			-- Une explosion sans transformation : le boss Colossal en raid, ou la zone de test.
			local centre: Vector3, quand: number = ...
			Explosion.lancer(centre, os.clock() + quand - workspace:GetServerTimeNow())
		end
	end)
end

return Transformation
