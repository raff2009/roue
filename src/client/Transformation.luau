--!strict
-- La scène de transformation, dans la partie et sans coupure. Tout est joué par le corps du joueur :
-- il s'ancre, sort la cartouche, la plante dans son gantelet, brise le sceau d'ambre, puis l'éclair.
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
local Modeles = require(script.Parent.Modeles)
local Effets = require(script.Parent.Effets)
local Sons = require(script.Parent.Sons)
local RenduTitans = require(script.Parent.RenduTitans)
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

-------------------------------------------------------------- Temps
-- La version courte rejoue les mêmes gestes, plus serrés : cartouche, éclair, colosse.
local COURT = { { 0, 0.62 }, { 0.52, 1.72 }, { 0.72, 2.75 }, { 0.8, 3.2 }, { 0.94, 3.6 }, { 1.6, 5 }, { 1.8, 5.5 } }
local function tempsScene(t: number, longue: boolean): number
	if longue then
		return t
	end
	for i = 1, #COURT - 1 do
		local a, b = COURT[i], COURT[i + 1]
		if t < b[1] then
			return a[2] + (b[2] - a[2]) * math.max(0, t - a[1]) / (b[1] - a[1])
		end
	end
	return 5.5 + (t - 1.8)
end

-------------------------------------------------------------- Poses
local P1 = Poses.pose({ racine = V(0, -0.35, 0), haut = V(-6, 0, 0), tete = V(-4, 0, 0), brasD = V(-14, 0, 26), avantD = V(24, 0, 0), mainD = V(-10, 0, 0), cuisseD = V(6, 0, 16), tibiaD = V(-20, 0, 0) })
local P2 = Poses.pose({ racine = V(0, -0.45, 0), haut = V(-12, 8, 0), tete = V(-16, 10, 0), brasD = V(20, 0, 20), avantD = V(60, 0, 0), mainD = V(0, 0, 0), cuisseD = V(8, 0, 16), tibiaD = V(-26, 0, 0) })
local P3 = Poses.pose({ racine = V(0, -0.5, 0), bas = V(6, 0, 0), haut = V(22, 0, 0), tete = V(26, 0, 0), brasD = V(-26, 0, 34), avantD = V(40, 0, 0), mainD = V(20, 0, 0), brasG = V(-8, 0, -48), avantG = V(26, 0, 0), mainG = V(-24, 0, 0), cuisseD = V(-4, 0, 16), tibiaD = V(-18, 0, 0) })
local P4 = Poses.pose({ racine = V(0, -0.3, 0), haut = V(10, -10, 0), tete = V(16, -12, 0), brasG = V(-20, 0, -40), avantG = V(40, 0, 0), brasD = V(150, 0, 20), avantD = V(30, 0, 0), mainD = V(0, 0, 0), cuisseD = V(2, 0, 16), tibiaD = V(-16, 0, 0) })

local CLES: { { any } } = {
	-- { temps, repère, position de la caméra, point regardé, champ }
	{ 0, "corps", V(4.4, -0.6, -8.6), V(0, 0.4, 0), 64 },
	{ 0.7, "corps", V(3.4, -1.9, -10.8), V(0, 1.1, 0), 66 },
	{ 1.35, "corps", V(-0.8, 1, -5.4), V(-0.3, 0.6, -0.8), 50 },
	{ 1.88, "corps", V(-2.4, 1.7, -4.1), V(-0.5, 0.75, -1.1), 40 },
	{ 2.3, "corps", V(-1.7, 2.1, -4.3), V(-0.2, 1.3, -0.3), 44 },
	{ 2.7, "corps", V(1, 2.3, -4.5), V(0.1, 1.8, 0), 42 },
	{ 2.94, "corps", V(2, 3.2, -4.1), V(0.9, 2.7, -0.9), 38 },
	{ 3.2, "corps", V(4, 0.6, -18), V(0, 1, 0), 66 },
	{ 3.6, "titan", V(0.36, 0.09, -1.3), V(0, 0.3, 0), 74 },
	{ 4.3, "titan", V(0.6, 0.15, -1.5), V(0, 0.42, 0), 76 },
	{ 5, "titan", V(0.85, 0.72, -1.3), V(0, 0.72, 0), 74 },
}

local function cam(s: any, t: number): (Vector3, Vector3, number)
	local function monde(k: any, i: number): Vector3
		if k[2] == "corps" then
			return s.base * k[i]
		end
		return s.pied * (k[i] * s.taille)
	end
	local i = 1
	while i < #CLES - 1 and t >= CLES[i + 1][1] do
		i += 1
	end
	local a, b = CLES[i], CLES[i + 1]
	local z, c = CLES[math.max(1, i - 1)], CLES[math.min(#CLES, i + 2)]
	local u = math.clamp((t - a[1]) / (b[1] - a[1]), 0, 1)
	if a[2] ~= b[2] then
		u = Maths.freine(u)
		return monde(a, 3):Lerp(monde(b, 3), u), monde(a, 4):Lerp(monde(b, 4), u), a[5] + (b[5] - a[5]) * u
	end
	-- Courbe lisse qui passe par chaque position, sans à-coup.
	local function courbe(k: number): Vector3
		local p0 = if z[2] == a[2] then monde(z, k) else monde(a, k)
		local p1, p2 = monde(a, k), monde(b, k)
		local p3 = if c[2] == b[2] then monde(c, k) else p2
		local u2, u3 = u * u, u * u * u
		return (p1 * 2 + (p2 - p0) * u + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * u2 + (p1 * 3 - p0 - p2 * 3 + p3) * u3) * 0.5
	end
	return courbe(3), courbe(4), a[5] + (b[5] - a[5]) * Maths.doux(u)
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
	s.corps:montrer(0)
	lames(perso, false)
	poseur.scene = { pose = P1, ik = {} }
	if moi then
		Contexte.enScene = true
		Contexte.dire("scene", true)
		Vol.arreter()
		Camera.lacet, Camera.tangage = lacet, -0.1
		Camera.visee = true
		s.camDepart, s.champDepart = Camera.dernier, 80
		Camera.fondre(if longue then 0.55 else 0.35)
		Sons.etouffer(0.85, 0.5)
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

local function battre(s: any, force: number)
	Sons.jouer("serum_coeur", if s.moi then nil else s.racine, force)
	if s.moi then
		Camera.recul = -2.5 * force
	end
end

local function fermerVisuels(s: any)
	for _, o in s.objets do
		o:Destroy()
	end
	table.clear(s.objets)
end

local function eclairer(s: any)
	-- L'éclair, l'unique flash et la colonne de brume.
	local p: Vector3 = s.place
	Effets.eclair(p, p + V(0, 900, 0), s.couleur, 7, 0.45)
	Sons.jouer("serum_eclair", p, 1)
	if s.moi then
		Sons.silence(false)
		Sons.etouffer(0, 0.12)
	end
	local reduit = Contexte.options.flashs == true
	local d = (p - Camera.dernier.Position).Magnitude
	if s.moi or d < 500 then
		Effets.flash((if reduit then T.OpaciteReduite else T.Opacite) * (if s.moi then 1 else math.clamp(1 - d / 500, 0, 0.6)), if reduit then T.Flash * 3 else T.Flash * 2, s.couleur:Lerp(rgb(255, 255, 255), 0.6))
	end
	Contexte.dire("tremble", p, 1.3, 700)
	Transformation.cacher(s.perso, true)
	fermerVisuels(s)
	Cables.lacher(s.userId .. "G")
	Cables.lacher(s.userId .. "D")
	-- Lumière qui prend la forme du titan.
	local v = s.corps
	local h = Instance.new("Highlight")
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.FillColor = s.couleur
	h.OutlineColor = s.couleur:Lerp(rgb(255, 255, 255), 0.5)
	h.FillTransparency = 0
	h.OutlineTransparency = 0.2
	s.halo = h
	task.spawn(function()
		while not v.v and not v.detruit do
			task.wait()
		end
		if v.v and h.Parent == nil then
			h.Adornee = v.v.modele
			h.Parent = v.v.modele
		end
	end)
	v.anim:jouer("naitre", 0)
end

local function assembler(s: any, st: number, dt: number)
	local u = Maths.plage(st, T.Eclair, T.Corps)
	local taille: number = s.taille
	-- La main sort d'abord, puis l'épaule, le buste et la tête : le corps monte hors de la brume.
	local monte = Maths.doux(Maths.plage(u, 0.12, 0.72))
	s.basTitan = -taille * 0.46 * (1 - monte)
	-- Le geste « naitre » dure 2 secondes : on le cale sur la scène.
	local corps = s.corps
	local rythme = 2 / (T.Duree - T.Eclair) * (if s.longue then 1 else 2)
	corps:avancer(dt, s.pied * CFrame.new(0, s.basTitan, 0), Vector3.zero, { sol = nil, rythme = rythme })
	corps:montrer(Maths.plage(u, 0, 0.12))
	local h = s.halo :: Highlight?
	if h then
		h.FillTransparency = Maths.plage(u, 0.25, 0.95)
		h.OutlineTransparency = 0.2 + 0.8 * Maths.plage(u, 0.3, 1)
	end
	s.jet = (s.jet or 0) + dt
	if s.jet > 0.07 and u < 1 then
		s.jet = 0
		local a = math.random() * math.pi * 2
		local bord = s.place + V(math.cos(a), 0, math.sin(a)) * taille * 0.3
		Effets.souffle("vapeur", bord, 3, math.clamp(taille / 22, 1, 5), HAUT)
		Effets.souffle("braise", s.place + V(0, taille * 0.3 * u, 0), 4, 2)
		local cible = corps:os(if u < 0.4 then "poignetD" elseif u < 0.7 then "epauleD" else "buste").Position
		Effets.gravats(bord, 2, taille * 0.03, 22, CT.Modeles[s.forme.modele].matiere, Enum.Material.Slate, cible)
	end
	if s.moi then
		Camera.secouer(0.35 * (1 - u) + 0.12)
	end
	des(s, st, T.Eclair + 0.05, "gronde", function()
		Sons.jouer("serum_gronde", s.place + V(0, 20, 0), 1)
		Effets.onde(s.place, taille * 0.7, s.couleur, 0.8)
		Effets.gravats(s.place, 16, taille * 0.035, 60, rgb(140, 128, 112))
	end)
	des(s, st, T.Eclair + 0.42, "main", function()
		-- La main géante se pose au sol.
		local p = corps:os("poignetD").Position
		p = V(p.X, RenduTitans.sol(p), p.Z)
		Effets.onde(p, taille * 0.4)
		Effets.gravats(p, 10, taille * 0.03, 34, rgb(140, 128, 112))
		Sons.jouer("coup_titan", p, 1, 0.8)
		Contexte.dire("tremble", p, 0.7, 300)
	end)
end

local function avancerUne(s: any, dt: number)
	local reel = os.clock() - s.debut
	local st = tempsScene(reel, s.longue)
	local r = s.racine :: BasePart
	if not s.perso.Parent or not r.Parent or reel > s.duree + 1.6 then
		Transformation.fermer(s.userId)
		return
	end
	local poseur = s.poseur
	if s.moi then
		-- Le corps reste où il est, puis rejoint les pieds du titan une fois caché.
		local but = if st < T.Sceau + 0.1 then s.base else s.pied * CFrame.new(0, 3, 0)
		if (r.Position - but.Position).Magnitude > 40 then
			r.CFrame = but
		end
		r.CFrame = r.CFrame:Lerp(but, Maths.lissage(12, dt))
		r.AssemblyLinearVelocity, r.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	end
	if st < T.Sceau then
		local B: CFrame = s.base
		local m = poseur.monde
		local sc = poseur.scene
		local ik: { [string]: any } = {}
		local souffle = math.sin(reel * 5) * 0.03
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
		-- Bras gauche levé devant la poitrine, valve vers le haut.
		if st > 0.9 and st < T.Serum + 0.12 then
			ik.mainG = B * V(-0.35, 0.35 + souffle, -1.45)
		end
		local cart = s.cartouche :: BasePart?
		if st < T.Appel then
			sc.pose = P1
		elseif st < T.Serum then
			sc.pose = P2
			local ceinture = B * V(1.15, -1.0, 0.55)
			local devant = B * V(0.75, 0.75, -1.7)
			local valve = m.avantG and m.avantG * CFrame.new(0, 0.06, -1.55)
			local u1, u2, u3 = Maths.doux(Maths.plage(st, 0.7, 0.92)), Maths.doux(Maths.plage(st, 0.95, 1.2)), Maths.doux(Maths.plage(st, 1.42, 1.62))
			local ici = (B * V(1.3, -0.9, -0.1)):Lerp(ceinture, u1):Lerp(devant, u2)
			if valve then
				local pousse = Maths.plage(st, 1.64, 1.84) * 0.35
				ici = ici:Lerp((valve * CFrame.new(0, 0, -0.5 + pousse)).Position, u3)
			end
			ik.mainD = ici
			des(s, st, 0.92, "cartouche", function()
				local c = Modeles.serum(s.id, 1.7)
				c.Parent = Effets.dossier
				table.insert(s.objets, c)
				local l = Instance.new("PointLight")
				l.Color, l.Range, l.Brightness = s.couleur, 9, 1.5
				l.Parent = c
				s.cartouche, s.lampe = c, l
				Sons.jouer("lame_change", r, 0.5, 1.4)
			end)
			cart = s.cartouche
		elseif st < T.Lumiere then
			sc.pose = P3
		else
			sc.pose = P4
			local u = Maths.doux(Maths.plage(st, T.Lumiere, T.Lumiere + 0.16))
			local cassure = Maths.plage(st, 2.9, 2.96)
			ik.mainD = (B * V(1.1, 0.2, -0.9)):Lerp(B * V(0.95, 2.5 - cassure * 0.12, -0.95), u)
		end
		-- La cartouche suit la paume, tourne entre les doigts, puis reste plantée dans la valve.
		if cart and m.mainD and m.avantG then
			local longueur = cart.Size.Y
			local plantee = m.avantG * CFrame.new(0, 0.06, -0.72 - longueur * 0.42) * A(-math.pi / 2, 0, 0)
			local tour = Maths.doux(Maths.plage(st, 1.15, 1.42)) * math.pi * 4
			local tenue = CFrame.new((m.mainD * CFrame.new(0, -0.2, -0.25)).Position) * B.Rotation * A(0, 0, math.pi / 2) * A(tour, 0, 0)
			local u = Maths.doux(Maths.plage(st, 1.42, 1.62))
			local enfonce = Maths.plage(st, 1.64, 1.84) * 0.28
			cart.CFrame = tenue:Lerp(plantee * CFrame.new(0, -enfonce, 0), u)
			s.lampe.Brightness = 1.5 + 5 * Maths.plage(st, 1.62, 2.7)
			s.lampe.Range = 9 + 9 * Maths.plage(st, 1.62, 2.7)
		end
		sc.ik = ik
		des(s, st, 1.62, "declic", function()
			Sons.jouer("serum_declic", if s.moi then nil else r, 1)
			local v = m.avantG
			if v then
				Effets.souffle("etincelle", (v * CFrame.new(0, 0, -0.8)).Position, 10, 0.5)
			end
			if s.moi then
				Camera.secouer(0.25)
			end
		end)
		des(s, st, 1.82, "piston", function()
			Sons.jouer("serum_declic", if s.moi then nil else r, 0.8, 0.6)
		end)
		-- La lumière monte dans les tuyaux, du gantelet à l'épaule.
		des(s, st, T.Serum, "perles", function()
			for _ = 1, 9 do
				table.insert(s.perles, lueur(s, V(0.16, 0.16, 0.16), s.couleur))
			end
			battre(s, 0.7)
		end)
		if #s.perles > 0 and m.avantG and m.brasG and m.haut then
			local av = Maths.plage(st, T.Serum, T.Lumiere - 0.15)
			local chemin = {
				(m.avantG * CFrame.new(0, 0.06, -0.6)).Position, (m.avantG * CFrame.new(-0.2, 0.45, -0.5)).Position, (m.brasG * CFrame.new(-0.2, -0.4, -0.45)).Position,
				(m.brasG * CFrame.new(-0.25, 0.4, -0.35)).Position, (m.haut * CFrame.new(-0.6, 0.55, -0.6)).Position, (m.haut * CFrame.new(-0.1, 0.35, -0.66)).Position,
			}
			for i, p in s.perles do
				local x = math.clamp(av * 1.25 - (i - 1) * 0.055, 0, 1) * (#chemin - 1)
				local k = math.min(#chemin - 1, math.floor(x) + 1)
				local taille = 0.13 + 0.07 * math.sin(reel * 22 + i)
				p.Size = V(taille, taille, taille)
				p.CFrame = CFrame.new(chemin[k]:Lerp(chemin[k + 1], x - (k - 1)))
			end
		end
		des(s, st, 2.2, "coeur2", function()
			battre(s, 0.8)
		end)
		des(s, st, 2.42, "coeur3", function()
			battre(s, 0.9)
		end)
		des(s, st, 2.58, "coeur4", function()
			battre(s, 1)
		end)
		-- Le sceau d'ambre, brisé dans le poing.
		des(s, st, T.Lumiere, "sceau", function()
			local p = Effets.piece(V(0.12, 0.62, 0.62), CFrame.new(), rgb(255, 176, 64), Enum.Material.Glass, 0.15)
			p.Shape = Enum.PartType.Cylinder
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness = rgb(255, 180, 80), 8, 3
			l.Parent = p
			table.insert(s.objets, p)
			s.sceau = p
			-- Fissures de lumière sur l'équipement.
			s.fissures = {}
			for i = 1, 10 do
				local f = lueur(s, V(0.05, 0.05, 0.3 + math.random() * 0.4), s.couleur)
				f.Transparency = 1
				table.insert(s.fissures, { p = f, os = ({ "haut", "haut", "brasG", "avantG", "bas", "brasD" })[i % 6 + 1], cf = CFrame.new((math.random() - 0.5) * 1.1, (math.random() - 0.5) * 1.1, -0.56) * A(math.random() * 3, math.pi / 2, math.random() * 3) })
			end
		end)
		if s.sceau and m.mainD then
			s.sceau.CFrame = m.mainD * CFrame.new(0, -0.28, 0) * A(0, reel * 2, 0)
		end
		if s.fissures then
			for _, f in s.fissures do
				local os_ = m[f.os]
				if os_ then
					f.p.CFrame = os_ * f.cf
					f.p.Transparency = 1 - Maths.plage(st, 2.88, 3.05)
				end
			end
		end
		des(s, st, 2.9, "brise", function()
			local p = s.sceau.Position
			s.sceau:Destroy()
			s.sceau = nil
			Sons.jouer("serum_sceau", if s.moi then nil else p, 1)
			Effets.gravats(p, 12, 0.16, 9, rgb(255, 176, 64), Enum.Material.Glass)
			Effets.souffle("eclat", p, 10, 0.5, nil, rgb(255, 196, 110))
			if s.moi then
				task.delay(0.09, function()
					if Transformation.scenes[s.userId] == s and not s.fait.eclair and s.longue then
						Sons.silence(true) -- silence total avant l'éclair
					end
				end)
			end
		end)
	else
		des(s, st, T.Sceau, "eclair", function()
			eclairer(s)
		end)
		if not s.donne then
			assembler(s, math.min(st, T.Duree), dt)
		end
		des(s, st, T.Corps, "pas", function()
			-- Premier pas : onde de choc et poussière.
			Effets.onde(s.place, T.RayonSouffle, s.couleur, 0.7)
			Effets.gravats(s.place, 14, s.taille * 0.03, 50, rgb(140, 128, 112))
			Sons.jouer("pas_titan", s.place, 1, 0.7)
			Contexte.dire("tremble", s.place, 1, 420)
			local tete = s.corps:os("tete").Position
			Sons.jouer("cri_titan", tete, 1, math.clamp(54 / s.taille, 0.5, 1.2))
		end)
	end
end

-------------------------------------------------------------- Caméra de la scène, pour celui qui se transforme
local function filmer(_dt: number, cf: CFrame, champ: number): (CFrame?, number?)
	local s = Transformation.scenes[Contexte.joueur.UserId]
	if not s then
		return cf, champ
	end
	local reel = os.clock() - s.debut
	local st = tempsScene(reel, s.longue)
	local fin = Camera.vueTitan(s.place, s.taille)
	if not s.longue then
		local u = Maths.doux(Maths.plage(reel, 0.5, 1.75))
		local depart = CFrame.lookAt(s.base * V(3.4, 1.2, -8), s.base * V(-0.2, 0.7, 0))
		local a = depart:Lerp(fin, u)
		local p = Camera.degager(a.Position, s.pied * V(0, s.taille * 0.5 * u + 3, 0))
		return CFrame.new(p) * a.Rotation, 62 + 18 * u
	end
	local oeil, regard, f = cam(s, math.min(st, T.Corps))
	oeil = Camera.degager(oeil, regard)
	local a = CFrame.lookAt(oeil, regard)
	local u = Maths.doux(Maths.plage(st, T.Corps - 0.05, T.Duree))
	if u > 0 then
		a = a:Lerp(fin, u)
		f += (80 - f) * u
	end
	return a, f
end

function Transformation.fermer(userId: number, garderCorps: boolean?)
	local s = Transformation.scenes[userId]
	if not s then
		return
	end
	Transformation.scenes[userId] = nil
	fermerVisuels(s)
	s.poseur.scene = nil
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
