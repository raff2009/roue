--!strict
-- Titan Assaillant, à l'écran : mains qui durcissent (plaques sur les doigts), mode enragé, charge.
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
local CC = require(Vertige.Config.CapacitesConfig)
local T = require(Vertige.Config.TransformationConfig)
local Doigts = require(Vertige.Commun.Doigts)
local Maths = require(Vertige.Commun.Maths)
local Camera = require(Client.Camera)
local D = CC.Durcir
local BLANC, GRIS = rgb(255, 255, 255), rgb(120, 122, 126)
local DIAMANT = D.Vive -- la trace d'un poing durci dans l'air
local ROUGE = rgb(255, 44, 28)

-------------------------------------------------------------- A : les mains durcissent, un doigt après l'autre
local DOIGTS = { "index", "majeur", "annulaire", "auriculaire", "pouce" }

function M.pouvoirs.Diamant(f: any, retard: number, _montee: number, duree: number, vite: number?)
	local v = vite or 1
	local t0 = os.clock() - retard
	local corps = f.corps
	local H = f.taille
	local places = Doigts[corps.modele]
	Commun.retirer(f, "diamant")
	Commun.jouer(f, "mains_durcies", v, retard)
	f.durci = t0 + D.Fin / v + duree
	f.charge = { nom = "Durcir", mode = "libre", part = D.Marche, debut = t0, fin = t0 + D.Fin / v }
	-- Le temps de la capacité : la formation (au ralenti pendant un essai), les 20 secondes, puis l'effritement.
	local function ageA(t: number): number
		local a = (t - t0) * v
		if a <= D.Fin then
			return a
		end
		local b = t - t0 - D.Fin / v
		return if b < duree then D.Fin + b else D.Fin + duree + (b - duree) * v
	end
	local fini = false
	local plaques: { any } = {}
	task.spawn(function()
		if not places then
			return
		end
		for c, cote in { "D", "G" } do
			for i, d in DOIGTS do
				local q = places[d .. cote]
				-- Cinq formes ; à droite et à gauche elles sont retournées : jamais deux pareilles.
				local x = q and Pieces.creer("plaque_" .. ((i + (c - 1) * 2 - 1) % 5 + 1), D.Vive, Enum.Material.SmoothPlastic)
				if fini then
					if x then
						x.p:Destroy()
					end
					return
				elseif x then
					x.p.Transparency = 1
					local depart = D.Pousse[1] + (D.Pousse[2] - D.Pousse[1] - D.ParDoigt - 0.06) * (i - 1) / 4 + (c - 1) * 0.06
					local cf = CFrame.fromMatrix(q[1] * H, q[2]:Cross(q[3]), q[2], q[3])
					table.insert(plaques, { x = x, p = x.p, d = d, c = cote, cf = if c == 2 then cf * CFrame.Angles(0, 0, math.pi) else cf, l = q[4] * H, L = q[5] * H, depart = depart, casse = 0.18 + 0.7 * math.random() })
				end
			end
		end
	end)
	local couleur = T.Titans[f.id].eclair
	local arcs = Effets.arcs(D.Arcs * 2, 4, couleur:Lerp(BLANC, 0.75), couleur)
	local mains: any = { D = { ecart = 1 }, G = { ecart = 1 } }
	corps.anim.commande = mains
	local faits: { [string]: boolean } = {}
	local function des(cle: string, vrai: boolean, action: () -> ())
		if vrai and not faits[cle] then
			faits[cle] = true
			action()
		end
	end
	local rafale, miettes = 0, 0
	Commun.effet(f, "diamant", function(t: number, dt: number): boolean
		local a = ageA(t)
		local actif = a - D.Fin
		-- Les doigts : tendus et écartés, puis ils se crispent, puis le poing se ferme d'un coup.
		if a < D.Fin + 0.12 then
			for c, m in mains do
				local ferme = math.clamp((a - D.Poings + 0.05) / 0.07, 0, 1)
				local crispe = Maths.plage(a, D.Leve, D.Leve + 0.25)
				for i, d in DOIGTS do
					local n = math.sin(a * 17 + i * 2.1 + (if c == "D" then 0 else 1.3)) * 0.5 + math.sin(a * 29 + i * 3.7) * 0.5
					local ouvert = -0.06 + crispe * (0.16 + 0.13 * n)
					m[d] = ouvert + (1 - ouvert) * ferme
				end
				m.ecart = (1 - ferme) * (1 - 0.35 * crispe)
			end
		elseif corps.anim.commande == mains then
			corps.anim.commande = nil -- ses mains suivent de nouveau ses gestes
		end
		-- Un petit éclair court le long des doigts : il change de forme, il ne clignote pas.
		local force = Maths.plage(a, D.Leve, D.Leve + 0.14) * (1 - Maths.plage(a, D.Poings, D.Poings + 0.16))
		if force > 0 then
			rafale -= dt * v
			if rafale <= 0 then
				rafale = 0.055
				local u = math.clamp((a - D.Pousse[1]) / (D.Pousse[2] - D.Pousse[1]), 0, 1)
				for c, cote in { "D", "G" } do
					for k = 1, D.Arcs do
						local i = math.clamp(math.floor(u * 5) + 1 + (if k == 1 then 0 else math.random(-1, 1)), 1, 5)
						local os_ = corps:phalanges(DOIGTS[i], cote)
						local q = places and places[DOIGTS[i] .. cote]
						local dehors = if q then os_[1]:VectorToWorldSpace(q[3]) * q[4] * H * 0.7 else V()
						local base = if q then os_[1] * (q[1] * H) + dehors * 0.4 else os_[1].Position
						local bout = os_[3].Position + (os_[3].Position - os_[2].Position) * 0.8 + dehors
						if k == 2 then
							-- Celui-là saute d'un doigt à l'autre, sur le dos de la main.
							local j = if i < 4 then i + 1 else i - 1
							local r = places and places[DOIGTS[j] .. cote]
							local autre = corps:phalanges(DOIGTS[j], cote)[1]
							bout = if r then autre * ((r[1] + r[3] * r[4] * 0.8) * H) else autre.Position
						end
						arcs.tracer((c - 1) * D.Arcs + k, base, bout, 0.2, D.EpaisseurArc * H * (0.7 + 0.5 * math.random()), 1 - 0.95 * force)
						if math.random() < 0.12 then
							Effets.souffle("etincelle", bout, 1, 1, nil, couleur)
						end
					end
				end
				arcs.poser()
			end
			des("son", true, function()
				Sons.pendant(CC.Sons.eclair, function(): Vector3
					return corps:os("poignetD").Position
				end, (D.Poings - D.Leve) / v, 1)
			end)
		elseif a > D.Poings and not faits.eteint then
			faits.eteint = true
			arcs.eteindre()
		end
		if f.moi then
			Camera.approche = if a < D.Fin then CC.Camera else 0
		end
		-- Les poings se ferment : les dernières plaques se verrouillent.
		des("ferme", a >= D.Poings + 0.02, function()
			for _, c in { "G", "D" } do
				local p = corps:main(c)
				Effets.souffle("etincelle", p, D.Etincelles, 2, nil)
				Effets.gravats(p, D.Eclats, H * 0.007, 12, D.Couleur, Enum.Material.Slate)
			end
			Sons.jouer(CC.Sons.durci, corps:os("buste").Position, 1)
			Contexte.dire("tremble", corps:os("buste").Position, 0.35, 200)
		end)
		-- Les plaques.
		local fin = a - (D.Fin + duree)
		miettes -= dt
		local tombe = miettes <= 0 and fin > 0
		if tombe then
			miettes = 0.07 / v
		end
		local caches: { [string]: { CFrame } } = {}
		for i = #plaques, 1, -1 do
			local q = plaques[i]
			local u = math.clamp((a - q.depart) / D.ParDoigt, 0, 1)
			local cle = q.d .. q.c
			local os_ = caches[cle] or corps:phalanges(q.d, q.c)
			caches[cle] = os_
			local cf = os_[if q.d == "pouce" then 2 else 1] * q.cf
			if fin > q.casse * D.Effrite then
				Effets.gravats(cf.Position, 4, q.l * 0.42, 5, D.Couleur, Enum.Material.Slate)
				Effets.souffle("poussiere", cf.Position, 2, 1)
				q.p:Destroy()
				table.remove(plaques, i)
				continue
			end
			-- D'abord un film très fin sous la peau, puis elle prend sa largeur, puis son épaisseur.
			local large = 0.4 + 0.6 * Maths.freine(math.clamp(u * 1.5, 0, 1))
			local epais = 0.07 + 0.93 * Maths.doux(math.clamp(u * 1.35 - 0.35, 0, 1))
			local serre = if a > D.Poings and a < D.Poings + 0.25 then 1 + 0.22 * math.sin((a - D.Poings) / 0.25 * math.pi) else 1
			if fin > 0 then
				-- Elle se fissure : elle tremble, s'amincit et perd des miettes avant de tomber.
				local w = fin / (q.casse * D.Effrite)
				epais *= 1 - 0.55 * w
				large *= 1 - 0.12 * w
				cf *= CFrame.Angles(0.05 * w * math.sin(a * 60 + i), 0, 0.05 * w * math.sin(a * 47 + i * 2))
				if tombe and math.random() < 0.5 then
					Effets.gravats(cf.Position, 1, q.l * 0.2, 3, D.Couleur, Enum.Material.Slate)
				end
			end
			Pieces.poser(q.x, cf * CFrame.new(0, 0, -q.l * D.Epaisseur * 0.42), V(q.l * D.Largeur * large, q.L * D.Longueur * large, q.l * D.Epaisseur * epais * serre))
			q.p.Transparency = if u <= 0 then 1 else 0
			local chaud = 1 - Maths.plage(a, q.depart + D.ParDoigt * 0.7, q.depart + D.ParDoigt + 0.35)
			q.p.Material = if chaud > 0.55 then Enum.Material.Neon else Enum.Material.Slate
			q.p.Reflectance = D.Reflet * (1 - chaud)
			q.p.Color = D.Couleur:Lerp(D.Vive, chaud):Lerp(GRIS, math.clamp(fin / D.Effrite, 0, 1) * 0.5)
		end
		return actif < duree + D.Effrite / v
	end, function()
		fini = true
		arcs.detruire()
		if corps.anim.commande == mains then
			corps.anim.commande = nil
		end
		if f.moi then
			Camera.approche = 0
		end
		for _, q in plaques do
			q.p:Destroy()
		end
		table.clear(plaques)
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
-- Le poing durci laisse une trace claire.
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
		Effets.souffle("etincelle", point, D.EtincellesCoup, 3)
		Effets.gravats(point, 4, f.taille * 0.012, 34, D.Couleur, Enum.Material.Slate)
		Effets.onde(point, 26, DIAMANT, 0.35)
		Contexte.dire("tremble", point, 0.7, 260)
		Sons.jouer("cristaux", point, 0.9, 0.6)
	end
end

return M
