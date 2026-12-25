--!strict
-- Titan Assaillant, à l'écran : poings de diamant, mode enragé, charge.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.Formes)
local Cris = require(Vertige.Config.Cris)
local Client = script.Parent.Parent
local Contexte = require(Client.Contexte)
local Effets = require(Client.Effets)
local Sons = require(Client.Sons)
local Crier = require(Client.Crier)
local Pieces = require(Client.Pieces)
local Commun = require(script.Parent.Commun)
local K = C.Capacites.assaillant
local V = Vector3.new
local rgb = Color3.fromRGB
local M = { pouvoirs = {} } :: any
local DIAMANT = rgb(186, 236, 255)
local ROUGE = rgb(255, 44, 28)

-- Où vont les blocs : le dos des quatre doigts (deux rangées), le dos de la main, puis tout l'avant-bras.
local function blocs(f: any): { Commun.Plaque }
	local s = f.corps.s
	local H, L = f.taille, s.longueurs
	local liste: { Commun.Plaque } = {}
	for _, c in { "D", "G" } do
		local signe = if c == "D" then 1 else -1
		local n = 0
		local r = s.rayons[s.index["doigts" .. c]]
		local function poser(os_: string, dehors: number, y: number, z: number, t: Vector3, tourne: number?)
			n += 1
			local cf = CFrame.Angles(0, tourne or 0, 0) * CFrame.new(signe * (dehors + t.X * 0.4), y, z)
			table.insert(liste, { os = os_ .. c, cf = cf * CFrame.Angles((math.random() - 0.5) * 0.12, 0, (math.random() - 0.5) * 0.1), taille = t, depart = n * 0.032 + (if c == "G" then 0.05 else 0) })
		end
		local large = H * 0.0135
		for k = 0, 3 do
			poser("doigts", r * 0.55, -L.main * 0.10, (k - 1.5) * large * 1.06, V(H * 0.015, L.main * 0.26, large))
		end
		for k = 0, 3 do
			poser("phalange", r * 0.5, -L.main * 0.08, (k - 1.5) * large * 1.06, V(H * 0.012, L.main * 0.2, large * 0.94))
		end
		for k = 0, 2 do
			poser("poignet", r * 0.6, -L.main * 0.3, (k - 1) * large * 1.4, V(H * 0.013, L.main * 0.36, large * 1.3))
		end
		-- L'avant-bras : des rangées de blocs, du poignet vers le coude.
		local avant = s.repos[s.index["coude" .. c]].Position.Y - s.repos[s.index["poignet" .. c]].Position.Y
		local ra = s.rayons[s.index["coude" .. c]]
		for rang = 0, 3 do
			for k = -2, 2 do
				local h = avant * (0.92 - rang * 0.19)
				poser("coude", ra * (0.72 + 0.1 * rang), -h, 0, V(H * (0.013 + 0.004 * (rang % 2)), avant * 0.185, ra * 0.62), signe * k * 0.62)
			end
		end
	end
	return liste
end

function M.pouvoirs.Diamant(f: any, retard: number, montee: number, duree: number)
	Commun.jouer(f, "durcir", 1.3, retard)
	f.durci = os.clock() + montee + duree
	Commun.plaques(f, "diamant", blocs(f), montee + duree, {
		couleur = DIAMANT, matiere = Enum.Material.Glass, transparence = 0.22, reflet = 0.35, eclats = "cristal", sons = 4,
		sens = function(q: any): number
			return if string.sub(q.os, -1) == "D" then 1 else -1
		end,
		pendant = function(t: number, pieces: { any })
			-- Un reflet court sur les blocs.
			local n = #pieces
			if n > 0 and math.random() < 0.18 then
				Effets.souffle("cristal", pieces[math.random(1, n)].p.CFrame.Position, 1, 0.9)
			end
			local _ = t
		end,
	})
	Sons.jouer("cristaux", f.corps:os("poignetD").Position, 1, 0.7)
	Commun.apres(f, montee * 0.9, function()
		for _, c in { "G", "D" } do
			local p = f.corps:os("poignet" .. c).Position
			Effets.souffle("cristal", p, 24, 2)
			Effets.onde(p, f.taille * 0.16, DIAMANT, 0.35)
		end
	end)
end

function M.pouvoirs.Rage(f: any, retard: number, duree: number, fatigue: number)
	local t0 = os.clock() - retard
	f.rage, f.fatigue = t0 + duree, t0 + duree + fatigue
	f.charge = { nom = "Rage", mode = "fixe", debut = t0, fin = t0 + 0.9 }
	Commun.jouer(f, "enrage", 1.35, retard)
	local corps = f.corps
	task.spawn(function()
		local peau = Pieces.peau("assaillant_rage")
		if peau and Commun.actif(f) and os.clock() < f.rage then
			corps:habiller(peau)
			f.peauRage = true
		end
	end)
	-- Le cri commence pendant le geste ; la bouche reste ouverte jusqu'à la fin du son, même s'il repart au combat.
	Commun.apres(f, 0.62 - Cris.Inspire - retard, function()
		Crier.lancer({ id = "assaillant", cle = f, corps = corps, geste = false, actif = function(): boolean
			return Commun.actif(f)
		end })
	end)
	Commun.apres(f, 0.62 - retard, function()
		local p = corps:os("tete").Position
		Sons.pendant("coeur_rage", function(): Vector3
			return f.corps:os("buste").Position
		end, 12, 1)
		Commun.ondes(f.pos, f.taille * 1.1, 3, 0.1, ROUGE, 0.6)
		Contexte.dire("tremble", p, 1.1, 420)
	end)
	Commun.halo(f, "rageHalo", ROUGE, f.rage, function(t: number): number
		return math.max(0, 1 - (t - t0) / 1.2) * 0.9 + 0.1 + 0.08 * math.sin(t * 9)
	end)
	-- Yeux rouges, et de la fumée rouge qui reste en traînée quand il bouge.
	local yeux: { any } = {}
	for i = 1, 2 do
		local p = Effets.piece(V(1, 1, 1) * f.taille * 0.0095, CFrame.new(f.pos), rgb(255, 60, 40), Enum.Material.Neon, 0)
		p.Shape = Enum.PartType.Ball
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = ROUGE, f.taille * 0.24, 3, false
		l.Parent = p
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, b.Position = V(0, f.taille * 0.0055, 0), V(0, -f.taille * 0.0055, 0)
		a.Parent, b.Parent = p, p
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a, b
		tr.Lifetime, tr.LightEmission, tr.LightInfluence, tr.FaceCamera = 0.45, 1, 0, true
		tr.Color, tr.Transparency = ColorSequence.new(rgb(255, 70, 40), rgb(150, 6, 10)), NumberSequence.new(0.1, 1)
		tr.WidthScale = NumberSequence.new(1, 0.1)
		tr.Parent = p
		local e = Effets.emetteur("fumeeNoire", 0.32, p)
		e.Color = ColorSequence.new(rgb(236, 40, 26), rgb(96, 8, 10))
		e.Lifetime, e.LightEmission, e.Rate, e.Speed = NumberRange.new(0.5, 1), 0.7, 16, NumberRange.new(2, 5)
		e.Enabled = true
		yeux[i] = p
	end
	local s = corps.s
	-- La place exacte de ses yeux, lue sur son modèle.
	local rig = if corps.v then corps.v.rig else nil
	local place: Vector3 = if rig and rig.repos.oeilD and rig.repos.tete then (rig.repos.oeilD - rig.repos.tete) * f.taille else V(f.taille * 0.0165, s.oeil.Y, s.oeil.Z)
	local autre: Vector3 = if rig and rig.repos.oeilG and rig.repos.tete then (rig.repos.oeilG - rig.repos.tete) * f.taille else V(-place.X, place.Y, place.Z)
	local oeil, milieu = math.abs(place.X - autre.X) / 2, (place.X + autre.X) / 2
	-- Des crocs : quatre pointes d'ivoire sortent de la mâchoire du haut, deux de celle du bas.
	local crocs: { any } = {}
	task.spawn(function()
		for _, q in { { -0.5, 1 }, { 0.5, 1 }, { -0.2, 0.62 }, { 0.2, 0.62 }, { -0.35, -0.7 }, { 0.35, -0.7 } } do
			local x = Pieces.creer("croc", rgb(246, 238, 214))
			if not x then
				return
			elseif not Commun.actif(f) or os.clock() > f.rage then
				x.p:Destroy()
				return
			end
			table.insert(crocs, { x = x, p = x.p, cx = q[1] * oeil, bas = q[2] > 0, h = oeil * 0.46 * math.abs(q[2]) })
		end
	end)
	Commun.effet(f, "rageYeux", function(t: number): boolean
		local tete = corps:os("tete") * s.aligne[s.index.tete]
		for i, p in yeux do
			local signe = if i == 1 then -1 else 1
			p.CFrame = tete * CFrame.new(if signe < 0 then autre else place)
		end
		local sortie = math.clamp((t - t0 - 0.35) / 0.3, 0, 1)
		for _, q in crocs do
			local cf = tete * CFrame.new(milieu + q.cx, place.Y - oeil * (if q.bas then 1.42 else 1.92), place.Z - oeil * 0.5 + math.abs(q.cx) * 0.4)
			Pieces.poser(q.x, if q.bas then cf else cf * CFrame.Angles(0, 0, math.pi), V(1, sortie, 1) * q.h)
			q.p.Transparency = 1 - sortie
		end
		-- Les marques vivent : leur lumière monte et descend, comme une respiration trop rapide.
		if f.peauRage and corps.v then
			for _, a in corps.v.apparences do
				a.EmissiveStrength = 1.7 + 0.9 * math.sin(t * 7.3) + 0.5 * math.sin(t * 17.1)
				a.EmissiveTint = rgb(255, 72 + math.floor(26 * math.sin(t * 5)), 40)
			end
		end
		if math.random() < 0.35 then
			local m = corps.monde[math.random(2, #corps.monde)].Position
			Effets.souffle("vapeur", m, 1, 1.6, nil, rgb(210, 44, 34))
		end
		return t < f.rage
	end, function()
		for _, p in yeux do
			p:Destroy()
		end
		for _, q in crocs do
			q.p:Destroy()
		end
		f.peauRage = false
		corps:habiller(nil)
	end)
	-- Puis la fatigue : à bout de souffle, mains sur les genoux.
	Commun.apres(f, duree - retard, function()
		f.charge = { nom = "Fatigue", mode = "fixe", debut = os.clock(), fin = os.clock() + fatigue }
		Commun.jouer(f, "epuise", 1)
		Sons.titan("assaillant", "effort", corps:os("tete").Position, 0.9, 0.75)
		Sons.pendant("respiration_titan", function(): Vector3
			return corps:os("tete").Position
		end, fatigue, 1, 1.2)
		if f.moi then
			Contexte.dire("avis", "À BOUT DE SOUFFLE")
		end
		for i = 0, 7 do
			Commun.apres(f, i * fatigue / 8, function()
				Effets.souffle("vapeur", corps:os("buste").Position, 5, 3, V(0, 1, 0))
			end)
		end
	end)
end

function M.pouvoirs.Charge(f: any, retard: number, duree: number)
	M.foncer(f, retard, duree, "charge", K.R.vitesse)
end
-- Aussi utilisé par le Cuirassé : il fonce à travers les maisons.
function M.foncer(f: any, retard: number, duree: number, geste: string, vitesse: number)
	local t0 = os.clock() - retard
	f.charge = { nom = "Charge", mode = "foncer", debut = t0, fin = t0 + duree, vitesse = vitesse }
	Commun.jouer(f, geste, 1, retard)
	Sons.titan(f.id, "effort", f.corps:os("tete").Position, 1)
	if f.id == "cuirasse" then
		Sons.pendant("charge_train", function(): Vector3
			return f.pos
		end, duree, 1)
	end
	Commun.fracas(f.pos, f.taille * 0.3, 1)
	local r = 0
	Commun.effet(f, "charge", function(t: number, dt: number): boolean
		r += dt
		if r > 0.05 then
			r = 0
			local av = Commun.avant(f)
			local cote = av:Cross(V(0, 1, 0))
			for _, k in { -1, 1 } do
				Effets.souffle("poussiere", f.pos + cote * k * f.taille * 0.16, 2, 3.5, -av + cote * k * 0.6 + V(0, 0.3, 0))
			end
			if math.random() < 0.5 then
				Effets.gravats(f.pos + av * f.taille * 0.1, 2, f.taille * 0.022, 40, rgb(140, 128, 114))
			end
		end
		return t < t0 + duree
	end, nil)
end

-- Plus vite quand il enrage, presque arrêté quand il est épuisé.
function M.allure(f: any, t: number): number
	return if t < (f.rage or 0) then K.E.vitesse else 1
end
function M.rythme(f: any, t: number): number
	return if t < (f.rage or 0) then K.E.rythme else 1
end
function M.combos(f: any, t: number): any
	return if t < (f.rage or 0) then { coups = C.Formes.assaillant.rage } else nil
end
-- Le poing de diamant brise aussi le sol et l'air.
function M.surCoup(f: any, geste: string, main: () -> Vector3, dans: number)
	local t = os.clock()
	if t < (f.durci or 0) then
		Commun.trainee(f, function()
			local p = main()
			return p + V(0, f.taille * 0.03, 0), p - V(0, f.taille * 0.03, 0)
		end, dans + 0.2, DIAMANT, 0.7)
	elseif t < (f.rage or 0) then
		Commun.trainee(f, function()
			local p = main()
			return p + V(0, f.taille * 0.035, 0), p - V(0, f.taille * 0.035, 0)
		end, dans + 0.2, ROUGE, 0.6)
	end
	local _ = geste
end
function M.surImpact(f: any, point: Vector3)
	if os.clock() < (f.durci or 0) then
		Effets.souffle("cristal", point, 26, 3)
		Effets.onde(point, 22, DIAMANT, 0.35)
		Sons.jouer("cristaux", point, 0.9, 0.6)
	end
end

return M
