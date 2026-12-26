--!strict
-- Ce que tous les titans jouables partagent à l'écran : gestes, chocs au sol, plaques qui poussent sur le corps, cibles.
-- Un titan (f) porte une liste d'effets (f.effets) : chacun avance à chaque image, puis se range tout seul.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.Formes)
local CT = require(Vertige.Config.Titans)
local T = require(Vertige.Config.TransformationConfig)
local Maths = require(Vertige.Commun.Maths)
local Gestes = require(Vertige.Commun.Gestes)
local Client = script.Parent.Parent
local Contexte = require(Client.Contexte)
local Effets = require(Client.Effets)
local Sons = require(Client.Sons)
local Camera = require(Client.Camera)
local RenduTitans = require(Client.RenduTitans)
local Commun = {}
local V = Vector3.new
local rgb = Color3.fromRGB
local TERRE = rgb(146, 134, 118)

Commun.F = nil :: any -- le système commun (Forme.luau), branché par lui-même

function Commun.actif(f: any): boolean
	return Commun.F.actives[f.userId] == f
end
-- Fait quelque chose plus tard, si le titan est toujours là.
function Commun.apres(f: any, delai: number, action: () -> ())
	task.delay(math.max(0, delai), function()
		if Commun.actif(f) then
			action()
		end
	end)
end
function Commun.jouer(f: any, geste: string?, rythme: number?, retard: number?, visee: number?)
	Commun.F.jouer(f, geste, rythme, visee, retard)
end
function Commun.sol(p: Vector3): Vector3
	return V(p.X, RenduTitans.sol(p), p.Z)
end
function Commun.avant(f: any): Vector3
	return CFrame.Angles(0, f.lacet, 0).LookVector
end

-- Les pieds, la taille et le corps d'une cible : un autre joueur titan (userId) ou un titan du jeu (titanId).
function Commun.cible(userId: number, titanId: number): any
	if userId ~= 0 then
		return Commun.F.actives[userId]
	end
	return RenduTitans.liste[titanId]
end

-------------------------------------------------------------- Effets attachés à un titan
-- `avancer(t, dt)` renvoie faux quand c'est fini ; `finir` range tout (toujours appelé, même si le titan disparaît).
function Commun.effet(f: any, cle: string?, avancer: (number, number) -> boolean, finir: (() -> ())?)
	if cle then
		Commun.retirer(f, cle)
	end
	table.insert(f.effets, { cle = cle, avancer = avancer, finir = finir })
end
function Commun.retirer(f: any, cle: string)
	for i = #f.effets, 1, -1 do
		local e = f.effets[i]
		if e.cle == cle then
			table.remove(f.effets, i)
			if e.finir then
				e.finir()
			end
		end
	end
end
function Commun.avancerEffets(f: any, t: number, dt: number)
	for i = #f.effets, 1, -1 do
		local e = f.effets[i]
		if e and not e.avancer(t, dt) then
			local k = table.find(f.effets, e)
			if k then
				table.remove(f.effets, k)
			end
			if e.finir then
				e.finir()
			end
		end
	end
end
function Commun.finirEffets(f: any)
	local liste = f.effets
	f.effets = {}
	for _, e in liste do
		if e.finir then
			e.finir()
		end
	end
end

-------------------------------------------------------------- Chocs
-- Un gros choc au sol : onde, poussière, dalles, son et tremblement. `force` : 1 = un pas lourd, 3 = dévastateur.
function Commun.fracas(p: Vector3, rayon: number, force: number, o: any)
	local q = o or {}
	local s = Commun.sol(p)
	local ici = if p.Y - s.Y < rayon * 0.6 + 6 then s else p
	Effets.onde(ici, rayon * 1.3, q.couleur, 0.35 + 0.15 * force)
	Effets.gravats(ici, math.round(6 + 7 * force), rayon * 0.055, 30 + 26 * force, q.debris or TERRE)
	for i = 1, math.round(3 + 2 * force) do
		local a = i / math.round(3 + 2 * force) * math.pi * 2
		local d = V(math.cos(a), 0.25, math.sin(a))
		Effets.souffle("poussiere", ici + V(d.X, 0, d.Z) * rayon * 0.35, 3, math.clamp(rayon / 14, 1, 5), d)
	end
	if force >= 1.4 then
		Effets.fissurer(ici, rayon * 0.8, { duree = 8 + 3 * force, cratere = q.cratere, braise = q.braise })
	end
	Sons.jouer("coup_titan", ici, math.clamp(0.6 + 0.2 * force, 0.5, 1), math.clamp(1 - 0.08 * force, 0.7, 1), math.clamp(0.8 + 0.3 * force, 1, 2.5))
	Contexte.dire("tremble", ici, 0.4 + 0.35 * force, 160 + 220 * force)
end
-- Impact sur un corps : court, sec, orienté.
function Commun.impact(point: Vector3, force: number, couleur: Color3?)
	Effets.souffle("eclat", point, math.round(10 + 10 * force), 1.6 + force, nil, couleur)
	Effets.onde(point, 9 + 6 * force, couleur, 0.32)
	Effets.gravats(point, math.round(3 + 3 * force), 1.4, 40, rgb(170, 156, 140))
	Effets.souffle("poussiere", point, math.round(3 + 2 * force), 2)
	Sons.jouer("coup_titan", point, math.clamp(0.7 + 0.2 * force, 0.4, 1), 1.15 - 0.12 * force)
	Contexte.dire("tremble", point, 0.35 + 0.4 * force, 200 + 160 * force)
end
-- Ondes qui s'enchaînent, au sol ou dans l'air (cri, souffle).
function Commun.ondes(p: Vector3, rayon: number, nombre: number, ecart: number, couleur: Color3?, duree: number?)
	for i = 0, nombre - 1 do
		task.delay(i * ecart, function()
			Effets.onde(p, rayon, couleur, duree or 0.7)
		end)
	end
end
-- Lumière à l'écran, douce si l'option « Réduire les flashs » est active.
function Commun.flash(p: Vector3, portee: number, force: number, teinte: Color3, duree: number?)
	local reduit = Contexte.options.flashs == true
	local d = (p - Camera.dernier.Position).Magnitude
	local k = force * math.clamp(1.15 - d / portee, 0, 1)
	if k > 0.02 then
		Effets.flash(k * (if reduit then T.OpaciteReduite / T.Opacite else 1), if reduit then 0.6 else duree or 0.35, teinte)
	end
end
-- Boule de lumière qui grandit et s'éteint.
function Commun.boule(p: Vector3, rayon: number, duree: number, couleur: Color3, opacite: number?)
	local b = Effets.piece(V(2, 2, 2), CFrame.new(p), couleur, Enum.Material.Neon, 0.2)
	b.Shape = Enum.PartType.Ball
	task.spawn(function()
		local t0 = os.clock()
		local o = opacite or 0.8
		while os.clock() - t0 < duree do
			local u = (os.clock() - t0) / duree
			local d = math.min(2000, rayon * 2 * Maths.freine(u))
			b.Size = V(d, d, d)
			b.Transparency = 1 - o * (1 - u)
			task.wait()
		end
		b:Destroy()
	end)
end
function Commun.debris(f: any): Color3
	return CT.Modeles[f.forme.modele].matiere
end

-------------------------------------------------------------- De la vraie fumée
-- De gros nuages épais et blancs qui sortent du corps lui-même et le suivent. Chaque bouche : un os (ou un point du modèle), sa place
-- autour de cet os (en part de la taille du titan), et le sens du jet dans le repère du titan (z vers son dos).
export type Bouche = { os: string, place: Vector3?, vers: Vector3, debit: number?, taille: number? }
export type Fumee = { debit: number, vitesse: number?, vie: number?, couleur: Color3?, taille: number?, opacite: number?, monte: number?, large: number? }
-- corps : le corps du titan. Renvoie deux fonctions : `avancer(temps, lacet, force)` à chaque image, et `fermer()`.
function Commun.jets(corps: any, bouches: { Bouche }, o: Fumee): ((number, number, number) -> (), () -> ())
	local H = corps.taille :: number
	local vie, vitesse = o.vie or 2.2, H * (o.vitesse or 0.34)
	local clair = o.couleur or rgb(250, 249, 247)
	local gros, plein = o.taille or 1, o.opacite or 0.88
	local jets: { { p: Part, e: ParticleEmitter, b: Bouche, a: number } } = {}
	for i, b in bouches do
		-- large : la bouche s'étale sur la peau (en part de sa taille), les nuages se fondent alors en un seul écran.
		local L = math.max(1, H * (o.large or 0))
		local p = Effets.piece(V(L, 1, L), CFrame.new(0, -500, 0), clair, Enum.Material.SmoothPlastic, 1)
		local e = Effets.emetteur("vapeur", 1, p)
		local g = gros * (b.taille or 1)
		-- Un nuage naît petit et serré contre la peau, gonfle, puis se dissout.
		e.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, math.min(16, H * 0.04 * g)),
			NumberSequenceKeypoint.new(0.2, math.min(32, H * 0.15 * g), math.min(6, H * 0.03)),
			NumberSequenceKeypoint.new(1, math.min(48, H * 0.36 * g), math.min(8, H * 0.05)),
		})
		e.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.7),
			NumberSequenceKeypoint.new(0.07, 1 - plein),
			NumberSequenceKeypoint.new(0.5, 1 - plein * 0.73),
			NumberSequenceKeypoint.new(1, 1),
		})
		e.Color = ColorSequence.new(clair, clair:Lerp(rgb(186, 186, 190), 0.55))
		e.Lifetime, e.Speed = NumberRange.new(vie * 0.7, vie), NumberRange.new(vitesse * 0.6, vitesse * 1.15)
		e.SpreadAngle, e.Drag, e.Acceleration = Vector2.new(20, 20), 1.7, V(0, H * (o.monte or 0.16), 0)
		e.RotSpeed, e.LightEmission, e.LightInfluence = NumberRange.new(-26, 26), 0.05, 0.85
		e.Enabled = true
		jets[i] = { p = p, e = e, b = b, a = i * 2.4 }
	end
	return function(t: number, lacet: number, force: number)
		local k = math.clamp(force, 0, 1) * Effets.qualite()
		local repere = CFrame.Angles(0, lacet, 0)
		for _, j in jets do
			j.e.Rate = o.debit * (j.b.debit or 1) * k
			local base: Vector3 = if j.b.os == "nuque" then corps:point("nuque") else (corps:os(j.b.os) * CFrame.new((j.b.place or Vector3.zero) * H)).Position
			-- Le jet ondule un peu : il ne sort jamais deux fois pareil.
			local dir = repere:VectorToWorldSpace((j.b.vers + V(math.sin(t * 1.9 + j.a), math.sin(t * 1.3 + j.a * 2), math.cos(t * 1.6 + j.a)) * 0.22).Unit)
			local cote = dir:Cross(if math.abs(dir.Y) > 0.9 then V(1, 0, 0) else V(0, 1, 0)).Unit
			j.p.CFrame = CFrame.fromMatrix(base, cote, dir)
		end
	end, function()
		-- Les derniers nuages finissent de monter tout seuls.
		for _, j in jets do
			j.e.Enabled = false
			task.delay(vie + 0.2, function()
				j.p:Destroy()
			end)
		end
	end
end
-- La même chose, attachée à un titan jouable. force : de 0 à 1, selon l'âge de la fumée.
function Commun.fumer(f: any, cle: string, bouches: { Bouche }, duree: number, o: { debit: number, vitesse: number?, vie: number?, couleur: Color3?, taille: number?, opacite: number?, monte: number?, large: number?, force: (number) -> number })
	local avancer, fermer = Commun.jets(f.corps, bouches, o)
	local debut = os.clock()
	Commun.effet(f, cle, function(t: number): boolean
		local age = t - debut
		avancer(t, f.lacet, o.force(age))
		return age < duree
	end, fermer)
end
-- Tout le corps fume : le dos, le torse, les épaules, les bras, les hanches et les jambes, par devant comme par derrière.
Commun.CORPS = {
	{ os = "buste", place = V(0, 0.05, 0.05), vers = V(0, 0.5, 1), debit = 1.5, taille = 1.2 },
	{ os = "buste", place = V(0, 0.02, -0.05), vers = V(0, 0.35, -1), taille = 1.1 },
	{ os = "colonne", place = V(0, 0, 0.05), vers = V(0.2, 0.3, 1), taille = 1.1 },
	{ os = "colonne", place = V(0, 0, -0.04), vers = V(-0.2, 0.15, -1) },
	{ os = "cou", vers = V(0, 1, 0.35), debit = 1.2 },
	{ os = "epauleG", vers = V(-0.9, 0.8, 0.1), debit = 1.2 },
	{ os = "epauleD", vers = V(0.9, 0.8, 0.1), debit = 1.2 },
	{ os = "coudeG", vers = V(-1, 0.4, 0.1), debit = 0.8, taille = 0.8 },
	{ os = "coudeD", vers = V(1, 0.4, 0.1), debit = 0.8, taille = 0.8 },
	{ os = "hancheG", vers = V(-1, 0.2, 0.2) },
	{ os = "hancheD", vers = V(1, 0.2, 0.2) },
	{ os = "genouG", vers = V(-0.6, 0.1, -0.7), debit = 0.8 },
	{ os = "genouD", vers = V(0.6, 0.1, 0.7), debit = 0.8 },
} :: { Bouche }

-------------------------------------------------------------- Écraser le sol (capacité « Onde »)
Commun.pouvoirs = {} :: { [string]: (any, number, ...any) -> () }
function Commun.pouvoirs.Onde(f: any, retard: number, rythme: number)
	local k = C.Capacites[f.id].T
	local dans = Gestes.Liste[k.geste].impacts[1] / rythme - retard
	f.charge = { nom = "Onde", mode = "fixe", debut = os.clock(), fin = os.clock() + dans + 0.5 }
	Commun.jouer(f, k.geste, rythme, retard, if Gestes.Liste[k.geste].jambe then 0 else -1)
	Commun.apres(f, dans, function()
		local p = Commun.sol(f.pos + Commun.avant(f) * f.taille * 0.3)
		Commun.fracas(p, k.rayon * 0.62, 2.6, { cratere = true })
		-- Le sol se soulève en cercle, de plus en plus loin.
		for tour = 1, 3 do
			Commun.apres(f, tour * 0.075, function()
				local r = k.rayon * (0.3 + 0.24 * tour)
				local n = 5 + tour * 3
				for i = 1, n do
					local a = (i + math.random() * 0.6) / n * math.pi * 2
					local d = V(math.cos(a), 0, math.sin(a))
					local q = Commun.sol(p + d * r)
					Effets.gravats(q, 3, f.taille * (0.045 - 0.008 * tour), 70 - 12 * tour, TERRE)
					Effets.souffle("poussiere", q, 3, math.clamp(k.rayon / 16, 2, 6), d * 0.5 + V(0, 1, 0))
				end
			end)
		end
	end)
end

-------------------------------------------------------------- Plaques qui poussent sur le corps (diamant, armure)
-- Chaque plaque : os, place dans l'os, taille, départ. Elles sortent une par une, puis se fissurent et tombent en éclats.
export type Plaque = { os: string, cf: CFrame, taille: Vector3, depart: number }
function Commun.plaques(f: any, cle: string, liste: { Plaque }, duree: number, o: any)
	local pieces: { { p: Part, q: Plaque, brise: number, son: boolean } } = {}
	local debut = os.clock()
	local dernier = 0
	for _, q in liste do
		local p = Effets.piece(V(0.05, 0.05, 0.05), CFrame.new(f.pos), o.couleur, o.matiere, o.transparence or 0)
		p.Reflectance = o.reflet or 0
		table.insert(pieces, { p = p, q = q, brise = duree - 0.15 - math.random() * 0.35, son = false })
		dernier = math.max(dernier, q.depart)
	end
	local function eclater(x: any, force: number)
		local c = x.p.CFrame.Position
		Effets.gravats(c, 3, math.max(0.5, x.q.taille.Magnitude * 0.3), 12 * force, o.couleur, o.matiere)
		if o.eclats then
			Effets.souffle(o.eclats, c, 5, 1.6)
		end
		x.p:Destroy()
	end
	Commun.effet(f, cle, function(t: number): boolean
		local age = t - debut
		for i = #pieces, 1, -1 do
			local x = pieces[i]
			if age > x.brise then
				eclater(x, 1)
				table.remove(pieces, i)
				continue
			end
			local u = math.clamp((age - x.q.depart) / 0.16, 0, 1)
			local k = if u <= 0 then 0.02 else Maths.elastique(u)
			if u > 0 and not x.son then
				x.son = true
				if i % (o.sons or 3) == 0 then
					Sons.jouer("cristaux", x.p.CFrame.Position, 0.55, 0.8 + 0.5 * x.q.depart / math.max(0.1, dernier))
				end
				if o.eclats then
					Effets.souffle(o.eclats, x.p.CFrame.Position, 3, 1)
				end
			end
			-- La plaque sort du corps : elle pousse vers l'extérieur.
			x.p.Size = V(math.max(0.05, x.q.taille.X * k), x.q.taille.Y * math.min(1, 0.6 + 0.4 * k), x.q.taille.Z * math.min(1, 0.6 + 0.4 * k))
			x.p.CFrame = f.corps:os(x.q.os) * x.q.cf * CFrame.new(x.q.taille.X * 0.5 * (k - 1) * (o.sens and o.sens(x.q) or 1), 0, 0)
			-- Juste avant de céder, elle se fendille et tremble.
			if age > duree - 1.1 then
				x.p.Transparency = math.min(0.85, (o.transparence or 0) + 0.25 * (0.5 + 0.5 * math.sin(age * 40 + i)))
			end
		end
		if o.pendant then
			o.pendant(t, pieces)
		end
		return #pieces > 0
	end, function()
		for _, x in pieces do
			eclater(x, 1.4)
		end
		table.clear(pieces)
	end)
end

-- Halo de couleur autour du corps (rage, blindage, charge d'énergie). `force(t)` : de 0 à 1.
function Commun.halo(f: any, cle: string, couleur: Color3, fin: number, force: (number) -> number)
	local h = Instance.new("Highlight")
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.FillColor, h.OutlineColor = couleur, couleur:Lerp(rgb(255, 255, 255), 0.35)
	h.FillTransparency, h.OutlineTransparency = 1, 1
	Commun.effet(f, cle, function(t: number): boolean
		local v = f.corps.v
		if v and h.Adornee ~= v.modele then
			h.Adornee = v.modele
			h.Parent = v.modele
		end
		local k = math.clamp(force(t), 0, 1)
		h.FillTransparency, h.OutlineTransparency = 1 - 0.2 * k, 1 - 0.7 * k
		return t < fin
	end, function()
		h:Destroy()
	end)
end

-- Traînée dans l'air derrière une main, un pied ou une lame pendant la frappe.
function Commun.trainee(f: any, point: () -> (Vector3, Vector3), duree: number, couleur: Color3, opacite: number?)
	local p = Effets.piece(V(0.1, 0.1, 0.1), CFrame.new(), couleur, Enum.Material.SmoothPlastic, 1)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Parent, b.Parent = p, p
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a, b
	tr.Lifetime, tr.MinLength = 0.22, 0.3
	tr.LightEmission, tr.LightInfluence = 0.6, 0.2
	tr.FaceCamera = false
	tr.Color = ColorSequence.new(couleur)
	tr.Transparency = NumberSequence.new(1 - (opacite or 0.4), 1)
	tr.Parent = p
	local debut = os.clock()
	Commun.effet(f, nil, function(t: number): boolean
		local x, y = point()
		p.CFrame = CFrame.new(x)
		b.Position = y - x
		tr.Enabled = t - debut < duree
		return t - debut < duree + 0.3
	end, function()
		p:Destroy()
	end)
end
local _ = C

return Commun
