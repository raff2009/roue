--!strict
-- Titan Bestial, à l'écran : le rocher broyé puis lancé, le cri qui commande, le grand fauchage. La grimpe est dans Forme.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.Formes)
local Cris = require(Vertige.Config.Cris)
local Cailloux = require(Vertige.Commun.Cailloux)
local Gestes = require(Vertige.Commun.Gestes)
local Maths = require(Vertige.Commun.Maths)
local Client = script.Parent.Parent
local Contexte = require(Client.Contexte)
local Effets = require(Client.Effets)
local Sons = require(Client.Sons)
local Crier = require(Client.Crier)
local RenduTitans = require(Client.RenduTitans)
local Commun = require(script.Parent.Commun)
local K = C.Capacites.bestial
local V = Vector3.new
local HAUT = V(0, 1, 0)
local rgb = Color3.fromRGB
local M = { pouvoirs = {} } :: any
local ROCHE = rgb(148, 138, 126)
local OR = rgb(236, 196, 92)

-- Un rocher : des blocs de pierre enchevêtrés, un gros cœur et des éclats tout autour. `ouvre` (0 à 1) : il se fend, les blocs s'écartent.
local function rocher(taille: number): any
	local h = Random.new(math.random(1, 1e6))
	local liste: { { p: Part, cf: CFrame, sens: Vector3, t: Vector3 } } = {}
	for i = 1, 11 do
		local coeur = i <= 3
		-- Répartis sur une boule, pour ne laisser aucun trou.
		local y = 1 - 2 * (i - 3.5) / 8
		local a = i * 2.4
		local r = math.sqrt(math.max(0, 1 - y * y))
		local sens = if coeur then V(h:NextNumber(-0.3, 0.3), h:NextNumber(-0.3, 0.3), h:NextNumber(-0.3, 0.3)) else V(math.cos(a) * r, y, math.sin(a) * r)
		local t = V(h:NextNumber(0.5, 0.72), h:NextNumber(0.42, 0.62), h:NextNumber(0.5, 0.72)) * taille * (if coeur then 1.15 else 0.72)
		local cf = CFrame.new(sens * taille * (if coeur then 0.2 else 0.33)) * CFrame.Angles(h:NextNumber(0, 3), h:NextNumber(0, 3), h:NextNumber(0, 3))
		table.insert(liste, { p = Effets.piece(t, CFrame.new(), ROCHE:Lerp(rgb(96, 88, 80), h:NextNumber(0, 0.7)), Enum.Material.Slate), cf = cf, sens = sens, t = t })
	end
	local self = {}
	function self.poser(cf: CFrame, ouvre: number)
		for i, x in liste do
			x.p.Size = x.t * (1 - 0.35 * ouvre)
			x.p.CFrame = cf * CFrame.new(x.sens * taille * 0.16 * ouvre) * x.cf * CFrame.Angles(0.7 * ouvre * (i % 3 - 1), 0.5 * ouvre * (i % 2), 0)
		end
	end
	function self.detruire()
		for _, x in liste do
			x.p:Destroy()
		end
	end
	return self
end
-- Les pierres broyées, dans sa main jusqu'au lancer : un tas de cailloux qui tient entre ses doigts.
local function poignee(taille: number): any
	local liste: { { p: Part, place: Vector3 } } = {}
	for i = 1, 26 do
		local k = taille * (0.11 + 0.13 * math.random())
		local a, r = i * 2.4, math.sqrt(i / 26) * taille * 0.4
		local p = Effets.piece(V(k, k * 0.8, k * 0.9), CFrame.new(), ROCHE:Lerp(rgb(96, 88, 80), math.random() * 0.7), Enum.Material.Slate)
		table.insert(liste, { p = p, place = V(math.cos(a) * r, (math.random() - 0.5) * taille * 0.4, math.sin(a) * r) })
	end
	local self = {}
	function self.poser(cf: CFrame)
		for i, x in liste do
			x.p.CFrame = cf * CFrame.new(x.place) * CFrame.Angles(i, i * 2, 0)
		end
	end
	function self.detruire()
		for _, x in liste do
			x.p:Destroy()
		end
	end
	return self
end

local function paume(f: any, c: string): Vector3
	return f.corps:os("poignet" .. c) * V((if c == "D" then -1 else 1) * f.taille * 0.03, -f.corps.s.longueurs.main * 0.7, 0)
end

-------------------------------------------------------------- A : on garde la touche appuyée pour viser, on relâche pour lancer
local vise: any = nil
local function finVisee()
	if vise then
		for _, p in vise.points do
			p:Destroy()
		end
		vise = nil
	end
end
function M.appui(f: any, touche: string): boolean
	if touche ~= "A" then
		return false
	end
	finVisee()
	vise = { points = {}, f = f }
	for i = 1, 22 do
		local p = Effets.piece(V(1, 1, 1), CFrame.new(f.pos), OR, Enum.Material.Neon, 0.35 + i * 0.022)
		p.Shape = Enum.PartType.Ball
		vise.points[i] = p
	end
	f.charge = { nom = "Viser", mode = "libre", part = 0.45, cap = true, debut = os.clock(), fin = math.huge }
	return true
end
function M.relache(f: any, touche: string)
	if touche == "A" and vise and vise.f == f then
		finVisee()
		f.charge = nil
		Commun.F.envoyer(f, "A")
	end
end
-- Pointillés de lumière le long de la trajectoire, jusqu'au point d'impact.
function M.avancer(f: any, _dt: number, t: number)
	if not vise or vise.f ~= f then
		return
	end
	if not f.charge or f.charge.nom ~= "Viser" then
		finVisee()
		return
	end
	local depart = f.corps:os("tete").Position + Commun.avant(f) * f.taille * 0.2
	local vers = Commun.F.point(f)
	local duree = math.max(0.3, (vers - depart).Magnitude / K.A.vitesse)
	for i, p in vise.points do
		local u = ((i - (t * 2.2) % 1) / #vise.points)
		local q = Cailloux.place(depart, vers, duree * u)
		p.CFrame = CFrame.new(q)
		local k = 1.1 + (q - depart).Magnitude * 0.006
		p.Size = V(k, k, k)
	end
end

-- Les moments du lancer, en secondes du geste « rocher » : les doigts entrent dans le sol, le rocher sort, l'autre main se pose dessus, il est broyé.
local PRISE, SORTI, SERRE, BROYE = 0.62, 1.05, 1.62, 2.02
function M.pouvoirs.Rocher(f: any, retard: number, _cible: Vector3, geste: string, rythme: number)
	local t0 = os.clock() - retard
	local g = Gestes.Liste[geste]
	local lache = g.impacts[1] -- les pierres partent à cet instant du geste
	local c = if string.sub(geste, -2) == "_g" then "G" else "D"
	f.charge = { nom = "Rocher", mode = "fixe", cap = true, debut = t0, fin = t0 + (lache + 0.45) / rythme }
	Commun.jouer(f, geste, rythme, retard)
	local autre = if c == "D" then "G" else "D"
	local cote = if c == "D" then -1 else 1
	local taille = f.taille * 0.2
	local gros: any = nil
	local tas: any = nil
	local etape = 0
	local sol = f.pos
	-- Le creux de la main : le rocher est posé dessus, contre les doigts.
	local function creux(): CFrame
		return f.corps:os("poignet" .. c) * CFrame.new(cote * f.taille * 0.075, -f.corps.s.longueurs.main * 0.72, 0)
	end
	Commun.effet(f, "rocher", function(t: number): boolean
		local age = (t - t0) * rythme
		if etape == 0 and age > PRISE then
			-- Ses doigts entrent dans le sol : la terre se fend autour.
			etape = 1
			sol = Commun.sol(paume(f, c))
			Effets.fissurer(sol, f.taille * 0.26, { duree = 10, cratere = true })
			Effets.gravats(sol, 10, f.taille * 0.02, 30, ROCHE, Enum.Material.Slate)
			Effets.souffle("poussiere", sol, 10, 3)
			Sons.jouer("coup_titan", sol, 0.8, 0.85)
			Contexte.dire("tremble", sol, 0.6, 260)
			gros = rocher(taille)
		elseif etape == 1 and age > SORTI then
			-- Le rocher sort d'un coup, la terre tombe.
			etape = 2
			Effets.gravats(sol, 18, f.taille * 0.026, 46, rgb(112, 92, 72), Enum.Material.Slate)
			Effets.souffle("poussiere", sol, 18, 4, HAUT)
			Sons.jouer("roche_broyee", sol, 0.8, 0.8)
			Contexte.dire("tremble", sol, 0.9, 320)
		elseif etape == 2 and age > SERRE then
			-- L'autre main se pose dessus : le premier craquement.
			etape = 3
			Effets.gravats(creux().Position, 8, f.taille * 0.014, 14, ROCHE, Enum.Material.Slate)
			Sons.jouer("roche_broyee", creux().Position, 0.6, 1.2)
			Contexte.dire("tremble", creux().Position, 0.4, 220)
		elseif etape == 3 and age > BROYE then
			-- Les deux mains le broient.
			etape = 4
			local p = creux().Position
			if gros then
				gros.detruire()
				gros = nil
			end
			tas = poignee(taille)
			Effets.gravats(p, 26, f.taille * 0.024, 30, ROCHE, Enum.Material.Slate)
			Effets.souffle("poussiere", p, 24, 3.4)
			Effets.onde(p, f.taille * 0.24, nil, 0.25)
			Sons.jouer("roche_broyee", p, 1)
			Contexte.dire("tremble", p, 0.9, 320)
		end
		if gros then
			local main = creux()
			if etape == 1 then
				-- Encore pris dans le sol : il monte avec la main.
				main = CFrame.new(V(main.Position.X, math.min(main.Position.Y, sol.Y + taille * 0.2), main.Position.Z)) * main.Rotation
				if math.random() < 0.5 then
					Effets.gravats(sol, 1, f.taille * 0.014, 16, rgb(112, 92, 72), Enum.Material.Slate)
				end
			end
			local ouvre = Maths.plage(age, SERRE, BROYE)
			local tremble = ouvre * f.taille * 0.004
			gros.poser(main * CFrame.new(math.random() * tremble, math.random() * tremble, math.random() * tremble), ouvre)
			if ouvre > 0 and math.random() < 0.6 then
				local p = f.corps:os("poignet" .. autre).Position:Lerp(main.Position, 0.6)
				Effets.gravats(p, 1, f.taille * 0.012, 8, ROCHE, Enum.Material.Slate)
				Effets.souffle("poussiere", p, 1, 1.8)
			end
		end
		if tas then
			tas.poser(creux())
			if math.random() < 0.5 then
				Effets.gravats(creux().Position, 1, f.taille * 0.01, 6, ROCHE, Enum.Material.Slate)
			end
		end
		return age < lache
	end, function()
		for _, x in { gros, tas } do
			if x then
				x.detruire()
			end
		end
	end)
	Commun.apres(f, (lache - 0.16) / rythme - retard, function()
		Commun.trainee(f, function()
			local p = paume(f, c)
			return p + HAUT * f.taille * 0.05, p - HAUT * f.taille * 0.05
		end, 0.35, rgb(236, 226, 206), 0.5)
	end)
end
-- La pluie : mêmes cailloux que ceux que compte le serveur.
function M.pouvoirs.Pluie(f: any, retard: number, depart: Vector3, vers: Vector3, graine: number)
	Sons.jouer("lancer_bras", depart, 1)
	Sons.titan("bestial", "effort", f.corps:os("tete").Position, 1)
	Sons.jouer("pierre_siffle", depart, 1)
	Effets.onde(depart, f.taille * 0.5, nil, 0.3)
	Effets.souffle("poussiere", depart, 14, 3, vers - depart)
	Contexte.dire("tremble", depart, 0.9, 420)
	local mapFiltre = RaycastParams.new()
	mapFiltre.FilterType = Enum.RaycastFilterType.Include
	mapFiltre.FilterDescendantsInstances = { workspace:FindFirstChild("Map") or workspace.Terrain }
	local liste = {}
	for i, v in Cailloux.eventail(depart, vers, graine) do
		local k = f.taille * (0.022 + 0.034 * ((i * 7) % 11) / 11) -- des grosses et des petites
		local p = Effets.piece(V(k, k * 0.8, k * 0.9), CFrame.new(depart), ROCHE, Enum.Material.Slate)
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, b.Position = V(0, k * 0.35, 0), V(0, -k * 0.35, 0)
		a.Parent, b.Parent = p, p
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1, tr.FaceCamera = a, b, true
		tr.Lifetime, tr.LightEmission = 0.4, 0.2
		tr.Color, tr.Transparency = ColorSequence.new(rgb(226, 214, 196)), NumberSequence.new(0.45, 1)
		tr.WidthScale = NumberSequence.new(1, 0.2)
		tr.Parent = p
		table.insert(liste, { p = p, x = depart + v * retard, v = v - HAUT * Cailloux.Chute * retard, r = V(math.random(), math.random(), math.random()) * 9 })
	end
	task.spawn(function()
		local debut = os.clock()
		while #liste > 0 do
			local dt = task.wait()
			for i = #liste, 1, -1 do
				local c = liste[i]
				local q = c.x + c.v * dt
				c.v -= HAUT * Cailloux.Chute * dt
				local mur = workspace:Raycast(c.x, q - c.x, mapFiltre)
				local fin: Vector3? = if mur then mur.Position elseif q.Y < RenduTitans.sol(q) then V(q.X, RenduTitans.sol(q), q.Z) else nil
				if not fin then
					local dir = q - c.x
					local x = RenduTitans.viser(c.x, Maths.unite(dir, HAUT), dir.Magnitude + 2, 3)
					fin = if x then q else nil
				end
				if fin or os.clock() - debut > Cailloux.Duree then
					if fin then
						Effets.gravats(fin, 4, 1.6, 46, ROCHE, Enum.Material.Slate)
						Effets.souffle("poussiere", fin, 6, 2.6)
						if i % 4 == 0 then
							Effets.onde(fin, 15, nil, 0.3)
							Sons.jouer(if i % 12 == 0 then "pluie_pierres" else "coup_sec", fin, 0.7)
							Contexte.dire("tremble", fin, 0.5, 220)
						end
					end
					c.p:Destroy()
					table.remove(liste, i)
				else
					c.x = q
					c.p.CFrame = CFrame.new(q) * c.p.CFrame.Rotation * CFrame.Angles(c.r.X * dt, c.r.Y * dt, c.r.Z * dt)
				end
			end
		end
	end)
end

function M.pouvoirs.Cri(f: any, retard: number, rayon: number)
	f.charge = { nom = "Cri", mode = "fixe", debut = os.clock(), fin = os.clock() + 1.3 - retard }
	Commun.jouer(f, Cris.de("bestial").geste, 1, retard)
	Crier.lancer({ id = "bestial", cle = f, corps = f.corps, geste = false, retard = retard, actif = function(): boolean
		return Commun.actif(f)
	end })
	Commun.apres(f, Cris.Inspire - retard, function()
		local p = f.corps:os("tete").Position
		Sons.jouer("onde_sonore", p, 1)
		Contexte.dire("tremble", p, 1.3, rayon * 2.4)
		Effets.cri(p, Commun.avant(f), f.taille * 1.4, OR, 6)
		Commun.ondes(f.pos, rayon, 4, 0.13, OR, 0.8)
		Effets.souffle("poussiere", f.pos, 20, 4)
	end)
end
-- Un titan qui obéit : il a l'œil doré et un cercle au sol.
function M.obeir(titanId: number, duree: number)
	local t = RenduTitans.liste[titanId]
	if not t or t.obeit then
		return
	end
	t.obeit = true
	local h = Instance.new("Highlight")
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.FillColor, h.OutlineColor, h.FillTransparency, h.OutlineTransparency = OR, OR, 0.86, 0.3
	local cercle = Effets.piece(V(0.5, 1, 1), CFrame.new(t.pos), OR, Enum.Material.Neon, 0.75)
	cercle.Shape = Enum.PartType.Cylinder
	Effets.onde(t.pos, t.taille * 0.6, OR, 0.5)
	task.spawn(function()
		local fin = os.clock() + duree
		while os.clock() < fin and not t.mort and RenduTitans.liste[titanId] == t do
			local v = t.corps.v
			if v and h.Adornee ~= v.modele then
				h.Adornee, h.Parent = v.modele, v.modele
			end
			local d = t.taille * (0.5 + 0.03 * math.sin(os.clock() * 5))
			cercle.Size = V(0.5, d, d)
			cercle.CFrame = CFrame.new(t.pos.X, RenduTitans.sol(t.pos) + 0.5, t.pos.Z) * CFrame.Angles(0, 0, math.pi / 2)
			task.wait()
		end
		t.obeit = nil
		h:Destroy()
		cercle:Destroy()
	end)
end

function M.pouvoirs.Fauchage(f: any, retard: number)
	local rythme = C.Formes.bestial.rythme / 0.9
	Commun.jouer(f, "grand_bras", rythme, retard)
	local dans = 0.76 / rythme - retard
	f.charge = { nom = "Fauchage", mode = "fixe", debut = os.clock(), fin = os.clock() + dans + 0.4 }
	Commun.apres(f, dans - 0.24, function()
		Commun.trainee(f, function()
			local p = paume(f, "D")
			return p + HAUT * f.taille * 0.06, p - HAUT * f.taille * 0.04
		end, 0.55, rgb(236, 226, 206), 0.6)
		Sons.jouer("lancer_bras", f.corps:os("buste").Position, 1, 1.1)
	end)
	Commun.apres(f, dans, function()
		Commun.fracas(f.pos, K.R.rayon, 1.6)
		for i = 1, 12 do
			local a = i / 12 * math.pi * 2
			local d = V(math.cos(a), 0, math.sin(a))
			Effets.souffle("poussiere", f.pos + d * f.taille * 0.5, 4, 4, d + HAUT * 0.3)
		end
	end)
end
function M.fin(f: any)
	if vise and vise.f == f then
		finVisee()
	end
end

return M
