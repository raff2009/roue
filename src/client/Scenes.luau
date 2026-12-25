--!strict
-- Les grandes scènes d'une partie : le départ du haut du mur, l'arrivée du titan de raid, le dernier titan au ralenti,
-- la victoire au lever du jour et la défaite à genoux. Tout se passe seulement chez le joueur : passer une scène ne gêne personne.
-- Les durées se règlent dans Config/Mouvements (Scenes). L'arrivée dans le jeu est dans Decor (elle utilise la ville de l'accueil).
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Mv = require(Vertige.Config.Mouvements)
local Maths = require(Vertige.Commun.Maths)
local Gestes = require(Vertige.Commun.Gestes)
local GestesCris = require(Vertige.Commun.GestesCris)
local Contexte = require(script.Parent.Contexte)
local Ambiance = require(script.Parent.Ambiance)
local Camera = require(script.Parent.Camera)
local Effets = require(script.Parent.Effets)
local Equipement = require(script.Parent.Equipement)
local Poses = require(script.Parent.Poses)
local RenduTitans = require(script.Parent.RenduTitans)
local Soldat = require(script.Parent.Soldat)
local Sons = require(script.Parent.Sons)
local Crier = require(script.Parent.Crier)
local Vol = require(script.Parent.Vol)
local Scenes = {}
local V, CF, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local HAUT = V(0, 1, 0)
local T = Mv.Scenes

export type Scene = {
	nom: string, duree: number, passable: boolean,
	vue: (t: number, dt: number, cf: CFrame, champ: number) -> (CFrame, number), -- la caméra
	moments: { { any } }, -- { temps, action } : joués une fois, dans l'ordre
	fin: ((passee: boolean) -> ())?, -- quand elle se termine ou qu'on la passe
	reste: boolean?, -- la caméra garde sa place après la fin (derrière les résultats)
	rythme: number?,
}
local active: any = nil
Scenes.nom = nil :: string?
local attente: { () -> () } = {} -- ce qui doit se passer quand toutes les scènes sont finies
local file: { () -> Scene? } = {}
local plateau: Folder? = nil -- les personnages et objets de la scène de fin

local function finir(passee: boolean)
	local s = active
	if not s then
		return
	end
	active, Scenes.nom = nil, nil
	Contexte.dire("scene", nil)
	if not s.reste and Camera.libre == s.prise then
		Camera.libre = nil
	end
	if s.fin then
		s.fin(passee)
	end
	local suivante = table.remove(file, 1)
	if suivante then
		local x = suivante()
		if x then
			Scenes.jouer(x)
			return
		end
	end
	local l = attente
	attente = {}
	for _, f in l do
		task.spawn(f)
	end
end

function Scenes.jouer(s: Scene)
	if active then
		finir(true)
	end
	local moi: any = s
	moi.debut, moi.t, moi.i = os.clock(), 0, 1
	moi.prise = function(dt: number, cf: CFrame, champ: number): (CFrame?, number?)
		return s.vue(moi.t, dt, cf, champ)
	end
	active, Scenes.nom = moi, s.nom
	Camera.libre = moi.prise
	Contexte.dire("scene", s.nom, s.passable)
end
-- Lance `f` maintenant, ou dès que la scène en cours est finie.
function Scenes.apres(f: () -> ())
	if active or #file > 0 then
		table.insert(attente, f)
	else
		f()
	end
end
function Scenes.passer()
	if active and active.passable and active.t > 0.25 then
		active.passee = true
	end
end
-- Arrête tout, sans jouer la suite (changement d'écran).
function Scenes.vider()
	table.clear(file)
	table.clear(attente)
	if active then
		local s = active
		active, Scenes.nom = nil, nil
		Contexte.dire("scene", nil)
		if Camera.libre == s.prise then
			Camera.libre = nil
		end
		if s.fin then
			s.fin(true)
		end
	end
	Contexte.cinema = false
	if plateau then
		plateau:Destroy()
		plateau = nil
	end
end

function Scenes.avancer(dt: number)
	local s = active
	if not s then
		return
	end
	s.t += dt
	if Camera.libre ~= s.prise then
		Camera.libre = s.prise -- une transformation qui se termine rend la caméra : la scène la garde
	end
	while active == s and s.moments[s.i] and s.moments[s.i][1] <= s.t do
		local f = s.moments[s.i][2]
		s.i += 1
		task.spawn(f)
	end
	if active == s and (s.passee or s.t >= s.duree) then
		finir(s.passee == true)
	end
end

-------------------------------------------------------------- Outils
local function melange(a: number, b: number, k: number): number
	return a + (b - a) * k
end
-- Une valeur entre deux moments, en douceur.
local function doux(t: number, a: number, b: number): number
	return Maths.doux(Maths.plage(t, a, b))
end
-- La caméra suit des clés { temps, œil, regard, champ } sans à-coup.
local function chemin(cles: { { any } }, t: number): (Vector3, Vector3, number)
	local n = #cles
	if t <= cles[1][1] then
		return cles[1][2], cles[1][3], cles[1][4]
	end
	for i = 1, n - 1 do
		local a, b = cles[i], cles[i + 1]
		if t <= b[1] then
			local z, y = cles[math.max(1, i - 1)], cles[math.min(n, i + 2)]
			local h = b[1] - a[1]
			local u = (t - a[1]) / h
			local u2, u3 = u * u, u * u * u
			local function hermite(k: number): any
				local va = (b[k] - z[k]) / math.max(1e-3, b[1] - z[1]) * h
				local vb = (y[k] - a[k]) / math.max(1e-3, y[1] - a[1]) * h
				-- Aux deux bouts, la caméra part et arrive arrêtée.
				if i == 1 then
					va = va * 0
				end
				if i == n - 1 then
					vb = vb * 0
				end
				return a[k] * (2 * u3 - 3 * u2 + 1) + va * (u3 - 2 * u2 + u) + b[k] * (3 * u2 - 2 * u3) + vb * (u3 - u2)
			end
			return hermite(2), hermite(3), hermite(4)
		end
	end
	return cles[n][2], cles[n][3], cles[n][4]
end
local decor = RaycastParams.new()
decor.FilterType = Enum.RaycastFilterType.Include
decor.IgnoreWater = true
local function preparerRayons()
	local map = workspace:FindFirstChild("Map")
	decor.FilterDescendantsInstances = if map then { map, workspace.Terrain } else { workspace.Terrain }
end
local function sousPoint(p: Vector3, haut: number, bas: number): RaycastResult?
	return workspace:Raycast(p + V(0, haut, 0), V(0, -haut - bas, 0), decor)
end
local function confort(): boolean
	return Contexte.options.flashs == true
end

-- Copie d'un joueur, avec sa vraie tenue et ses vraies lames, pour jouer une scène de fin.
local function doubler(perso: Model?): Model?
	local m: Model? = nil
	if perso and perso:FindFirstChild("HumanoidRootPart") then
		local avant = perso.Archivable
		perso.Archivable = true
		m = perso:Clone()
		perso.Archivable = avant
	end
	if not m then
		return nil
	end
	for _, d in m:GetDescendants() do
		if d:IsA("BaseScript") or d:IsA("Sound") or d:IsA("AlignOrientation") or d:IsA("VectorForce") or d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("BillboardGui") or d:IsA("Highlight") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
			d.LocalTransparencyModifier = 0
		elseif d:IsA("Motor6D") then
			d.Transform = CFrame.identity
		end
	end
	local h = m:FindFirstChildOfClass("Humanoid")
	if h then
		h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		h.EvaluateStateMachine = false
	end
	local r = m:FindFirstChild("HumanoidRootPart") :: BasePart?
	if r then
		r.Anchored = true
	end
	return m
end
-- Tous les soldats debout, le joueur en premier. S'il est tombé, on reprend son avatar de l'accueil.
local function troupe(maximum: number): { Model }
	local l: { Model } = {}
	local moi = doubler(if Contexte.vivant then Contexte.perso else nil) or Soldat.equipe()
	if moi then
		table.insert(l, moi)
	end
	for _, j in Players:GetPlayers() do
		local h = j.Character and j.Character:FindFirstChildOfClass("Humanoid")
		if j ~= Contexte.joueur and h and h.Health > 0 and #l < maximum then
			local d = doubler(j.Character)
			if d then
				table.insert(l, d)
			end
		end
	end
	return l
end
local function acteur(m: Model, ou: CFrame, dossier: Instance): any
	m.Name = "Acteur"
	m:PivotTo(ou)
	m.Parent = dossier
	local a = Poses.jouerActeur(m, "sol")
	a.acteur.relief = true
	a.acteur.vent = 0.5
	return a
end
-- Hauteur du bassin au-dessus des pieds, avant que le personnage soit posé.
local function assise(m: Model): number
	local h, r = m:FindFirstChildOfClass("Humanoid"), m:FindFirstChild("HumanoidRootPart") :: BasePart?
	return (if h then h.HipHeight else 2) + (if r then r.Size.Y / 2 else 1)
end
local function scenario(): Folder
	if plateau then
		plateau:Destroy()
	end
	local f = Instance.new("Folder")
	f.Name = "Scene"
	f.Parent = workspace
	plateau = f
	return f
end
local function ancre(dossier: Instance, p: Vector3): Part
	local q = Instance.new("Part")
	q.Name = "Ancre"
	q.Size, q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch, q.CastShadow, q.Transparency = V(1, 1, 1), true, false, false, false, false, 1
	q.Position = p
	q.Parent = dossier
	return q
end
local function rendreCamera(duree: number)
	Camera.fondre(duree)
end
local function lamesDe(perso: Model?, rangees: boolean, son: boolean?)
	Equipement.rengainer(perso, rangees, son)
end

-------------------------------------------------------------- 1. Le départ : les soldats alignés en haut du mur saluent, sortent leurs lames et sautent
function Scenes.lancement(finie: (() -> ())?): Scene?
	local perso, racine = Contexte.perso, Contexte.racine
	if not perso or not racine or not Contexte.vivant then
		return nil
	end
	local base = CFrame.lookAt(racine.Position, racine.Position + Maths.plat(racine.CFrame.LookVector))
	Contexte.enScene = true
	local h = Contexte.humanoide
	if h then
		h:Move(Vector3.zero, false)
	end
	-- Tous les soldats présents font les mêmes gestes, un peu décalés : chacun les voit depuis son écran.
	local persos: { Model } = {}
	for _, j in Players:GetPlayers() do
		local c = j.Character
		if c and c:FindFirstChild("Equipement") then
			table.insert(persos, c)
			lamesDe(c, true, false)
		end
	end
	local function chacun(f: (Model) -> ())
		for i, c in persos do
			task.delay((i - 1) * 0.07, f, c)
		end
	end
	local cles: { { any } } = {
		{ 0, base * V(-7.5, 0.6, -9), base * V(-0.6, 0.4, 0), 44 },
		{ 1.5, base * V(-3.6, 0.2, -8.6), base * V(0, 0.8, 0), 40 },
		{ 2.5, base * V(4.6, 0.5, -7.4), base * V(0, 0.7, 0), 42 },
		{ 3.5, base * V(8, 3.2, 1.5), base * V(0, 1.4, -5), 58 },
		{ 4.1, base * V(3.4, 4, 11), base * V(0, 1, -12), 68 },
		{ 5, base * V(2, 5, 13), base * V(0, -4, -30), 74 },
	}
	local rendu = false
	local function rendre(saute: boolean)
		if rendu then
			return
		end
		rendu = true
		Contexte.enScene = false
		for _, c in persos do
			lamesDe(c, false, false)
		end
		if Contexte.vivant and Contexte.racine == racine then
			Camera.placer(select(2, base:ToOrientation()), -0.16)
			if saute then
				Vol.reprendre(base.LookVector * 52 + V(0, 46, 0))
				Vol.figurer("depart", true)
				Effets.souffle("poussiere", racine.Position - V(0, 2.6, 0), 8, 1)
				Sons.jouer("cape", racine, 0.8)
			end
		end
	end
	return {
		nom = "lancement", duree = T.lancement, passable = true,
		vue = function(t: number, _dt: number, cf: CFrame, champ: number): (CFrame, number)
			local oeil, regard, f = chemin(cles, t)
			local vue = CFrame.lookAt(oeil, regard)
			-- La fin rejoint exactement la caméra du jeu, pendant le saut.
			local k = doux(t, T.lancement - 0.95, T.lancement)
			return vue:Lerp(cf, k), melange(f, champ, k)
		end,
		moments = {
			{ 0.35, function()
				chacun(Poses.saluer)
			end },
			{ 0.62, function()
				Sons.jouer("pas_pierre", racine, 0.7, 0.8)
			end },
			{ 2.25, function()
				chacun(Poses.degainer)
			end },
			{ 2.55, function()
				chacun(function(c: Model)
					lamesDe(c, false, true)
					Equipement.reflet(c)
				end)
			end },
			{ T.lancement - 1.05, function()
				rendre(true)
			end },
		},
		fin = function(passee: boolean)
			rendre(false)
			if passee then
				rendreCamera(0.45)
			end
			if finie then
				finie()
			end
		end,
	}
end

-------------------------------------------------------------- 2. Le titan de raid : le silence, le sol qui tremble, l'éclair, puis lui, vu d'en bas
local COULEURS: { [string]: Color3 } = { assaillant = rgb(255, 214, 120), feminin = rgb(255, 226, 170), cuirasse = rgb(255, 176, 96), colossal = rgb(255, 120, 70) }
function Scenes.raid(finie: (() -> ())?): Scene?
	local b = Contexte.boss
	local t: any = nil
	for _, x in RenduTitans.liste do
		if x.boss and not x.mort then
			t = x
		end
	end
	local racine = Contexte.racine
	if not b or not t or not racine then
		return nil
	end
	preparerRayons()
	local H: number = t.taille
	local pied = V(t.pos.X, RenduTitans.sol(t.pos), t.pos.Z)
	local depart = racine.Position
	local avant = CFrame.Angles(0, t.lacet, 0).LookVector
	local couleur = COULEURS[b.id] or rgb(255, 214, 120)
	Contexte.enScene = true
	local h = Contexte.humanoide
	if h then
		h:Move(Vector3.zero, false)
	end
	t.corps:montrer(0)
	t.corps.anim:jouer("accroupi", 0)
	-- D'en bas : la place la plus dégagée devant lui. Dans une rue pour un titan de taille moyenne, sur un toit pour le Colossal.
	local tete0 = pied + V(0, H * 0.9, 0)
	local plancher = pied.Y + math.max(4, H * 0.14 - 4)
	local bas, monte, meilleur = pied + avant * H * 0.8 + V(0, H * 0.2, 0), Vector3.zero, -1e9
	for i = 0, 15 do
		local a = (i // 2 * 11 + 14) * (if i % 2 == 0 then 1 else -1)
		local dir = A(0, math.rad(a), 0) * avant
		for _, d in { 0.62, 0.78, 0.95, 1.15 } do
			local q = pied + dir * H * d
			local x = sousPoint(V(q.X, pied.Y, q.Z), H * 0.7, 60)
			local o = V(q.X, math.max(if x then x.Position.Y + 4.5 else 0, RenduTitans.sol(q) + 4, plancher), q.Z)
			local fin = o + dir * H * 0.07 + V(0, H * 0.05, 0)
			local note = 0
			-- On doit voir sa tête, sa poitrine et ses hanches, du début à la fin du mouvement.
			for _, de in { o, fin } do
				for _, cible in { tete0, pied + V(0, H * 0.62, 0), pied + V(0, H * 0.42, 0) } do
					local rayon = cible - de
					local touche = workspace:Spherecast(de, 1.2, rayon, decor)
					note += if touche then touche.Distance / rayon.Magnitude - 0.6 else 1
				end
			end
			note = note * 2 - (o.Y - pied.Y) / H * 4 - math.abs(a) / 120 - math.abs(d - 0.8)
			if note > meilleur then
				meilleur, bas, monte = note, o, fin
			end
		end
	end
	-- D'abord, la ville depuis le mur : on ne voit encore rien.
	local vers = Maths.unite(Maths.plat(pied - depart), V(0, 0, -1))
	local cote = vers:Cross(HAUT)
	local loin = depart + V(0, 3.2, 0) - vers * 11 + cote * 4.5
	local vise = pied + V(0, math.min(H * 0.45, depart.Y - pied.Y), 0)
	local rendu, debout = false, false
	local duree = GestesCris.arrivee(t.modele)
	local assombri = Instance.new("ColorCorrectionEffect")
	assombri.Name = "Ombre"
	assombri.Parent = Lighting
	local function ombre(force: number, duree: number)
		TweenService:Create(assombri, TweenInfo.new(duree, Enum.EasingStyle.Sine), { Brightness = -0.16 * force, Saturation = -0.3 * force, Contrast = 0.12 * force }):Play()
	end
	local function secousse(force: number)
		return function()
			Camera.secouer(force)
			Sons.jouer("pas_titan", depart + vers * 60, 0.7 + force * 0.3, 0.7, 4)
			Effets.souffle("poussiere", depart + vers * 5 + cote * (math.random() * 16 - 8) - V(0, 2.5, 0), 4, 1)
		end
	end
	return {
		nom = "raid", duree = duree, passable = true,
		vue = function(q: number, _dt: number, cf: CFrame, champ: number): (CFrame, number)
			if q < 2.15 then
				local u = q / 2.15
				local o = loin + vers * u * 1.6
				return CFrame.lookAt(o, vise:Lerp(vise + V(0, H * 0.1, 0), u)), 62 - 6 * Maths.doux(u)
			end
			local u = Maths.plage(q, 2.15, duree - 0.6)
			local o = bas:Lerp(monte, Maths.doux(u))
			local tete = t.corps:os("tete").Position
			local vue = CFrame.lookAt(o, tete:Lerp(pied + V(0, H * 0.7, 0), 0.5)) * A(0, 0, math.rad(4 - 5 * u))
			local k = doux(q, duree - 0.6, duree)
			return vue:Lerp(cf, k), melange(66 + 5 * u, champ, k)
		end,
		moments = {
			{ 0.3, secousse(0.35) }, { 0.75, secousse(0.55) }, { 1.12, secousse(0.8) },
			{ 1.0, function()
				ombre(1, 0.5)
			end },
			{ 1.45, function()
				-- L'éclair tombe : il est là.
				Effets.foudre(pied, pied + V(H * 0.3, 620, H * 0.2), { couleur = couleur, epaisseur = math.clamp(H / 14, 3, 9), branches = 6, arcs = 5, duree = 0.7 })
				if not confort() then
					Effets.flash(0.32, 0.45, couleur)
				end
				Sons.jouer("serum_eclair", pied, 1)
				Sons.titan(t.modele, "transfo", pied, 1)
				Camera.secouer(1.3)
				t.corps:montrer(1)
				t.corps.anim:jouer("eveil", 0.8)
				t.rythme = 1.2
				for i = 1, 6 do
					local a = i / 6 * math.pi * 2
					Effets.souffle("vapeur", pied + V(math.cos(a) * H * 0.2, H * 0.12, math.sin(a) * H * 0.2), 5, math.clamp(H / 9, 4, 14))
				end
				Effets.onde(pied, H * 1.6, couleur)
				Effets.souffle("poussiere", pied, 14, math.clamp(H / 12, 3, 10))
			end },
			{ 2.3, function()
				ombre(0.1, 0.9)
				Effets.gravats(bas + avant * -H * 0.2 + V(0, 12, 0), 9, 0.9, 16, rgb(128, 118, 106))
			end },
			{ T.raidDebout, function()
				-- Debout. L'Assaillant et le Bestial hurlent ; les autres restent bouche fermée et font un premier pas très lourd.
				debout = true
				t.rythme = 1
				local crie = Crier.lancer({ id = t.modele, cle = t, corps = t.corps, actif = function(): boolean
					return not t.mort and RenduTitans.liste[t.id] == t
				end })
				if not crie then
					t.corps.anim:jouer("dresser")
					task.delay(Gestes.Liste.dresser.impacts[1], function()
						if t.corps.anim.geste == "dresser" then
							local p = t.corps:os("orteilD").Position
							p = V(p.X, pied.Y, p.Z)
							Sons.titan(t.modele, "pas", p, 1, 0.8, 4)
							Sons.jouer("vapeur", t.corps:os("buste").Position, 1)
							Effets.onde(p, H * 0.8)
							Camera.secouer(1)
						end
					end)
				end
				if finie then
					finie() -- sa musique démarre quand il est debout
					finie = nil
				end
			end },
		},
		fin = function(passee: boolean)
			if rendu then
				return
			end
			rendu = true
			Contexte.enScene = false
			t.corps:montrer(1)
			t.rythme = 1
			ombre(0, 0.5)
			task.delay(0.6, function()
				assombri:Destroy()
			end)
			if passee then
				if not debout then
					t.corps.anim:jouer(nil)
				end
				rendreCamera(0.45)
			end
			if finie then
				finie()
			end
		end,
	}
end

-------------------------------------------------------------- 3. Le dernier titan : le temps ralentit, la caméra tourne autour de lui
function Scenes.dernier(): Scene?
	local t: any = nil
	for _, x in RenduTitans.liste do
		if x.mort and os.clock() - x.tMort < 1.2 and (not t or x.tMort > t.tMort) then
			t = x
		end
	end
	if not t then
		return nil
	end
	preparerRayons()
	local H: number = t.taille
	local lent = Contexte.options.ralentis ~= false
	local pied = V(t.pos.X, RenduTitans.sol(t.pos), t.pos.Z)
	local coeur = pied + V(0, H * 0.5, 0)
	local d = Maths.plat(Camera.dernier.Position - coeur)
	local a0 = math.atan2(d.X, d.Z)
	-- Le meilleur tour : 24 places autour de lui, on garde l'arc le plus dégagé, près de là où on regardait.
	local TOUR, ARC = 24, 6
	local function place(a: number, u: number): Vector3
		return coeur + V(math.sin(a) * H * 1.2, melange(-H * 0.12, H * 0.2, u), math.cos(a) * H * 1.2)
	end
	local moi = Contexte.racine and Contexte.racine.Position or coeur
	local vues: { number } = {}
	for i = 0, TOUR - 1 do
		local a = a0 + i / TOUR * math.pi * 2
		local de = place(a, 0.5)
		local x = workspace:Spherecast(coeur, 2, de - coeur, decor)
		-- Le joueur ne doit pas boucher la vue.
		local gene = Maths.plage((moi - de).Magnitude, 16, 6)
		vues[i + 1] = (if x then x.Distance / (de - coeur).Magnitude else 1) - gene
	end
	local meilleur, note, sens = 0, -1e9, 1
	for i = 0, TOUR - 1 do
		for _, dir in { 1, -1 } do
			local n = -math.abs((i + TOUR / 2) % TOUR - TOUR / 2) / TOUR * 0.8
			local pire = 1
			for k = 0, ARC do
				local v = vues[(i + k * dir) % TOUR + 1]
				n += v / (ARC + 1)
				pire = math.min(pire, v)
			end
			n += pire * 1.5
			if n > note then
				meilleur, note, sens = i, n, dir
			end
		end
	end
	local depart = a0 + meilleur / TOUR * math.pi * 2
	-- Si c'est nous qui l'avons tranché, la caméra tourne autour du soldat, le titan qui s'écroule derrière lui.
	local racine = Contexte.racine
	local heros = racine ~= nil and Contexte.vivant and not Contexte.forme and t.tueur == Contexte.joueur.UserId and (moi - t.corps:point("nuque")).Magnitude < H * 1.1 + 20
	local axe = Maths.unite(Maths.plat(moi - coeur), V(0, 0, 1))
	local tourne = 1
	if heros then
		local mieux = -1e9
		for _, dir in { 1, -1 } do
			local n = 0
			for i = 0, 4 do
				local x = workspace:Spherecast(moi, 1.5, (A(0, math.rad(-20 + 20 * i) * dir, 0) * axe) * 15 + V(0, 2, 0), decor)
				n += if x then x.Distance / 15 else 1
			end
			if n > mieux then
				mieux, tourne = n, dir
			end
		end
	end
	local suivi = moi
	local avant = Vol.lent
	Vol.lent = if lent then T.dernier else avant
	Contexte.cinema = true
	Camera.fondre(0.25)
	if lent then
		Sons.etouffer(0.55, 0.2)
	end
	return {
		nom = "dernier", duree = T.dernier, passable = true,
		vue = function(q: number, dt: number): (CFrame, number)
			local u = q / T.dernier
			-- Presque arrêté au début, puis le temps reprend : il s'écrase à la fin de la scène.
			t.rythme = if lent then melange(0.34, 1.05, Maths.doux(Maths.plage(u, 0.45, 0.8))) else 1
			if heros and racine and racine.Parent and (racine.Position - suivi).Magnitude < 40 then
				suivi = suivi:Lerp(racine.Position, Maths.lissage(40, dt))
				local tour = A(0, math.rad(-20 + 80 * (0.4 * u + 0.6 * Maths.doux(u))) * tourne, 0) * axe
				local vers = suivi + V(0, 0.8, 0)
				local ici = Camera.degager(suivi + tour * melange(11, 16, u) + V(0, melange(-1.5, 3, u), 0), vers)
				return CFrame.lookAt(ici, vers:Lerp(t.corps:os("buste").Position, 0.12)), melange(66, 58, u)
			end
			local a = depart + sens * (ARC / TOUR * math.pi * 2) * (0.35 * u + 0.65 * Maths.doux(u))
			local centre = t.corps:os("buste").Position:Lerp(pied + V(0, H * 0.3, 0), 0.45)
			local o = Camera.degager(place(a, u), centre)
			return CFrame.lookAt(o, centre), melange(60, 52, u)
		end,
		moments = {},
		fin = function()
			t.rythme = 1
			Vol.lent = 0
			Contexte.cinema = false
			Sons.etouffer(0, 0.5)
		end,
	}
end

-------------------------------------------------------------- 4. La victoire : un toit, la vapeur des titans, et le jour qui se lève
local AUBE = {
	heure = 6.6, latitude = 6, brillance = 2.5, exposition = 0.12, densite = 0.32, decalage = 0.25, brume = rgb(250, 206, 160), ciel = rgb(150, 120, 130), voile = 1.8,
	teinte = rgb(255, 240, 222), contraste = 0.1, saturation = 0.1, rayons = 0.22, nuages = 0.5, ambiant = rgb(172, 156, 156),
}
-- Les places de la caméra autour du toit.
local function tourToit(base: CFrame): { { any } }
	return {
		{ 0, base * V(3.6, 2.2, -7.4), base * V(-0.6, 4.6, 0), 46 },
		{ 1.5, base * V(6.6, 3.2, -5.6), base * V(-0.4, 4.7, 0), 44 },
		{ 2.8, base * V(8.6, 5, 2.6), base * V(-0.6, 4.6, -3), 50 },
		{ 4, base * V(5.4, 6.4, 9.4), base * V(-0.8, 5, -12), 56 },
		{ T.victoire, base * V(3.4, 6.8, 11.4), base * V(-0.8, 6.4, -20), 58 },
	}
end
-- Le meilleur toit : assez haut, assez large pour la troupe, rien devant la caméra, la ville et le soleil en face.
-- Renvoie aussi l'angle au-dessus duquel le soleil n'est plus caché par le grand mur.
function Scenes.toit(soleil: Vector3): (CFrame, number)
	preparerRayons()
	local carte = Contexte.carte
	local cote = soleil:Cross(HAUT)
	local mieux, note = nil :: Vector3?, -1e9
	local h = Maths.hasard(41)
	local R = math.min(560, (carte.rayonJeu or 600) * 0.6)
	local function libre(a: Vector3, b: Vector3): boolean
		return workspace:Raycast(a, b - a, decor) == nil
	end
	for _ = 1, 320 do
		local a, r = Maths.tirer(h) * math.pi * 2, math.sqrt(Maths.tirer(h)) * R
		local p = V(math.cos(a) * r, 0, math.sin(a) * r) - soleil * R * 0.55
		local sol = carte.hauteur(p.X, p.Z)
		local x = workspace:Raycast(V(p.X, sol + 130, p.Z), V(0, -126, 0), decor)
		if x and x.Normal.Y > 0.55 and x.Position.Y - sol > 16 then
			-- Les places de chaque côté sont à peu près à la même hauteur.
			local plat = 0
			for _, d in { -4.4, 4.4, -8.8, 8.8 } do
				local y = sousPoint(x.Position + cote * d, 6, 8)
				plat += if y and math.abs(y.Position.Y - x.Position.Y) < 2.4 and y.Normal.Y > 0.5 then 1 else 0
			end
			if plat < 2 then
				continue
			end
			local base = CFrame.lookAt(x.Position, x.Position + soleil)
			local tete = x.Position + V(0, 4.5, 0)
			local bon = true
			for _, c in tourToit(base) do
				bon = bon and libre(tete, c[2])
			end
			if bon then
				-- Une vue dégagée : plusieurs regards vers l'horizon, un peu en éventail.
				local vue = 0
				for _, e in { -0.5, -0.25, 0, 0.25, 0.5 } do
					local t = workspace:Raycast(base * V(3.4, 6.8, 6), (soleil + cote * e).Unit * 300 + V(0, 6, 0), decor)
					vue += if t then t.Distance / 300 else 1
				end
				local q = plat * 5 + math.min(60, x.Position.Y - sol) * 0.4 + vue * 9 + x.Normal.Y * 6
				if q > note then
					mieux, note = x.Position, q
				end
			end
		end
	end
	local p = mieux or carte.depart.Position - V(0, 3, 0)
	local angle = 2
	while angle < 26 and workspace:Raycast(p + V(0, 6, 0), (soleil + V(0, math.tan(math.rad(angle)), 0)).Unit * 2200, decor) do
		angle += 1
	end
	return CFrame.lookAt(p, p + soleil), angle
end
function Scenes.victoire(): Scene?
	local carte = Contexte.carte
	if not carte then
		return nil
	end
	local d = scenario()
	Ambiance.appliquer(AUBE, false)
	local s = Lighting:GetSunDirection()
	local soleil = Maths.unite(Maths.plat(s), V(1, 0, 0))
	local base, angle = Scenes.toit(soleil)
	Ambiance.voiler(0.5)
	Contexte.enScene = true
	Vol.arreter()
	local gens: { any } = {}
	for i, m in troupe(6) do
		local place = if i == 1 then 0 else (if i % 2 == 0 then 1 else -1) * (i // 2) * 4.4
		local ou = base * CF(place, 0, if i == 1 then 0 else 1.2 + (i % 3) * 0.7)
		local x = sousPoint(ou.Position, 5, 7)
		local y = if x then x.Position.Y else base.Position.Y
		local a = acteur(m, CF(ou.X, y + assise(m), ou.Z) * base.Rotation * A(0, math.rad(if i == 1 then -8 else math.sign(place) * 9), 0), d)
		a.horloge += i * 0.37
		lamesDe(m, false, false)
		m:SetAttribute("Lame", 0)
		table.insert(gens, a)
	end
	-- La vapeur des titans abattus monte au-dessus de la ville, et tout près.
	local q = if Contexte.options.qualite == "basse" then 0.4 else 1
	for i, x in { { -70, 150, 13 }, { 52, 210, 15 }, { 128, 170, 12 }, { -150, 260, 16 }, { 14, 330, 16 }, { -30, 24, 4 }, { 26, 18, 3 } } do
		local p = base * V(x[1], 0, -x[2])
		local y = math.max(carte.hauteur(p.X, p.Z), base.Position.Y - 60)
		-- Une colonne déjà haute quand la scène commence.
		local haut = x[3] * 4
		local a = ancre(d, V(p.X, (if x[3] < 6 then base.Position.Y - 9 else y) + haut / 2, p.Z))
		a.Size = V(x[3] * 0.5, haut, x[3] * 0.5)
		local e = Effets.emetteur("vapeur", x[3] * 0.7, a)
		e.Lifetime, e.Rate, e.Enabled = NumberRange.new(4, 7), (if x[3] < 6 then 3 else 5) * q, true
		e.Speed, e.Acceleration = NumberRange.new(x[3] * 0.7, x[3] * 1.1), V(1.4, 1.5, 0.6)
		e.Color = ColorSequence.new(rgb(250, 240, 226), rgb(236, 222, 208))
		e.LightEmission = 0
		e:Emit(if i > 5 then 3 else 9)
	end
	-- Le soleil passe au-dessus du mur au milieu de la scène.
	local leve = 6 + (angle + 1) / 14.6
	local cles = tourToit(base)
	return {
		nom = "victoire", duree = T.victoire, passable = true, reste = true,
		vue = function(t: number): (CFrame, number)
			local n = os.clock()
			Lighting.ClockTime = leve + 0.05 * (t - 3)
			local oeil, regard, f = chemin(cles, t)
			return CFrame.lookAt(Camera.degager(oeil, regard), regard) * CF(math.sin(n * 0.4) * 0.12, math.sin(n * 0.31) * 0.09, 0), f
		end,
		moments = {
			{ 0.7, function()
				for i, a in gens do
					task.delay(i * 0.12, Poses.saluer, a.perso)
				end
			end },
			{ 3.05, function()
				-- Le combat est fini : les lames rentrent dans leurs fourreaux.
				for i, a in gens do
					task.delay(i * 0.1, function()
						Poses.rengainer(a.perso)
						task.wait(0.66)
						lamesDe(a.perso, true, i <= 2)
					end)
				end
			end },
		},
	}
end

-------------------------------------------------------------- 5. La défaite : à genoux, une lame cassée plantée devant
local CENDRE = {
	heure = 17.9, latitude = 6, brillance = 1.5, exposition = -0.1, densite = 0.42, decalage = 0.1, brume = rgb(150, 112, 96), ciel = rgb(84, 62, 66), voile = 2.6,
	teinte = rgb(236, 220, 214), contraste = 0.12, saturation = -0.34, rayons = 0.08, nuages = 0.86, ambiant = rgb(118, 106, 112),
}
-- La lame cassée : la vraie, aux couleurs de celle du joueur.
local function planter(d: Instance, ou: CFrame, couleur: Color3, manche: Color3)
	local function piece(taille: Vector3, cf: CFrame, c: Color3, matiere: Enum.Material)
		local p = Instance.new("Part")
		p.Size, p.CFrame, p.Color, p.Material = taille, ou * cf, c, matiere
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Reflectance = if matiere == Enum.Material.Metal then 0.15 else 0
		p.Parent = d
	end
	-- Plantée par la pointe, la garde en l'air ; les crans se voient sur le fil.
	for i = 0, 5 do
		local l = 0.36
		piece(V(0.34, l - 0.02, 0.05), CF(0, 0.1 + i * l, 0), couleur, Enum.Material.Metal)
		if i % 3 ~= 1 then
			piece(V(0.07, l - 0.02, 0.035), CF(-0.2, 0.1 + i * l, 0), couleur:Lerp(Color3.new(1, 1, 1), 0.45), Enum.Material.Metal)
		end
	end
	piece(V(0.5, 0.16, 0.2), CF(0, 2.26, 0), rgb(70, 70, 76), Enum.Material.Metal)
	piece(V(0.24, 0.95, 0.24), CF(0.02, 2.78, 0) * A(0, 0, math.rad(-6)), manche, Enum.Material.Metal)
	-- Le bout cassé est resté à côté, par terre.
	local sol = CF(1.5, 0.05, -0.7) * A(0, math.rad(38), 0) * A(math.rad(90), 0, 0)
	piece(V(0.34, 1.05, 0.05), sol, couleur, Enum.Material.Metal)
	local pointe = Instance.new("WedgePart")
	pointe.Size, pointe.CFrame, pointe.Color, pointe.Material = V(0.05, 0.42, 0.34), ou * sol * CF(0, 0.73, 0) * A(0, math.rad(90), 0), couleur, Enum.Material.Metal
	pointe.Anchored, pointe.CanCollide, pointe.CanQuery, pointe.CanTouch = true, false, false, false
	pointe.Parent = d
end
function Scenes.defaite(): Scene?
	local carte = Contexte.carte
	if not carte then
		return nil
	end
	preparerRayons()
	local d = scenario()
	Ambiance.appliquer(CENDRE, false)
	Ambiance.voiler(0.5)
	Contexte.enScene = true
	Vol.arreter()
	-- Là où on est parti, en haut, face à ce qu'on a perdu.
	local dep: CFrame = if Contexte.reglages and Contexte.reglages.mode == "raid" and carte.departRaid then carte.departRaid else carte.depart
	local x = sousPoint(dep.Position, 6, 14)
	local p = if x then x.Position else dep.Position - V(0, 3, 0)
	local base = CFrame.lookAt(p, p + Maths.plat(dep.LookVector)) * A(0, math.rad(180), 0) -- la caméra regarde la ville derrière lui
	local m = troupe(1)[1]
	local a: any = nil
	if m then
		a = acteur(m, base * CF(0, assise(m), 0) * A(0, math.rad(10), 0), d)
		lamesDe(m, true, false)
		m:SetAttribute("Lame", 3)
	end
	local lame = m and m:FindFirstChild("Segment1", true) :: BasePart?
	local poignee = m and m:FindFirstChild("PoigneeD", true)
	local manche = poignee and poignee:FindFirstChildWhichIsA("BasePart")
	planter(d, base * CF(-2.7, -0.35, -3.2) * A(math.rad(-9), math.rad(24), math.rad(11)), if lame then lame.Color else rgb(196, 204, 214), if manche then manche.Color else rgb(60, 58, 60))
	-- Des braises et de la fumée montent de la ville.
	local vent = ancre(d, base * V(0, 1, 6))
	vent.Size = V(34, 6, 24)
	local braises = Effets.emetteur("braise", 0.8, vent)
	braises.Rate, braises.Enabled = if Contexte.options.qualite == "basse" then 6 else 20, true
	braises:Emit(24)
	for _, q in { { -46, 90, 11 }, { 58, 130, 13 }, { 8, 200, 15 } } do
		local o = base * V(q[1], 0, q[2])
		local f = Effets.emetteur("fumeeNoire", q[3] / 4, ancre(d, V(o.X, carte.hauteur(o.X, o.Z) + 8, o.Z)))
		f.Lifetime, f.Rate, f.Enabled, f.Speed = NumberRange.new(6, 10), 4, true, NumberRange.new(14, 22)
		f:Emit(12)
	end
	local cles: { { any } } = {
		{ 0, base * V(-1.7, 1.5, -8.4), base * V(-0.9, 2.9, 0), 42 },
		{ 1.2, base * V(-1.6, 1.3, -8.7), base * V(-0.9, 2.2, 0), 42 },
		{ T.defaite, base * V(-0.9, 2.4, -11.8), base * V(-0.8, 2.6, 0), 46 },
	}
	return {
		nom = "defaite", duree = T.defaite, passable = true, reste = true,
		vue = function(t: number): (CFrame, number)
			local oeil, regard, f = chemin(cles, t)
			return CFrame.lookAt(oeil, regard), f
		end,
		moments = {
			{ 0.15, function()
				if a then
					Poses.geste(a.perso, "genoux")
				end
			end },
			{ 0.72, function()
				Camera.secouer(0.35)
				Sons.jouer("pas_pierre", p, 0.9, 0.6)
				Effets.souffle("poussiere", p, 4, 0.6)
			end },
		},
	}
end

-------------------------------------------------------------- Quand les jouer
-- Début de partie. `finie` : à lancer quand la scène est terminée (la musique du titan de raid).
function Scenes.debut(reglages: any, tard: boolean?, finie: (() -> ())?): boolean
	local s: Scene? = nil
	if not tard then
		if reglages.mode == "mission" then
			s = Scenes.lancement(finie)
		elseif reglages.mode == "raid" then
			s = Scenes.raid(finie)
		end
	end
	if s then
		Scenes.jouer(s)
	elseif finie then
		finie()
	end
	return s ~= nil
end
function Scenes.fin(victoire: boolean)
	local suite: () -> Scene? = if victoire then Scenes.victoire else Scenes.defaite
	local premiere = if victoire then Scenes.dernier() else nil
	if premiere then
		table.insert(file, suite)
		Scenes.jouer(premiere)
	else
		local s = suite()
		if s then
			Scenes.jouer(s)
		end
	end
end

function Scenes.demarrer()
	UserInputService.InputBegan:Connect(function(i: InputObject)
		local n = i.UserInputType
		if active and (n == Enum.UserInputType.MouseButton1 or n == Enum.UserInputType.Touch or i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.Return or i.KeyCode == Enum.KeyCode.ButtonA) then
			Scenes.passer()
		end
	end)
	Contexte.sur("ecran", function(nom: string)
		if nom == "menu" or nom == "chargement" then
			Scenes.vider()
		end
	end)
	-- Tombé ou réapparu pendant une scène : elle s'arrête, le jeu reprend.
	Contexte.sur("vivant", function()
		if active and (active.nom == "lancement" or active.nom == "raid") then
			active.passee = true
		end
	end)
end

return Scenes
