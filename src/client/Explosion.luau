--!strict
-- L'EXPLOSION DU TITAN COLOSSAL, telle qu'on la voit et l'entend (réglages : Config/ColossalConfig).
-- 0 s : un seul flash, blanc puis orange. 0 à 2 s : la boule de feu. 1 à 3,5 s : l'onde de choc rase la ville.
-- 2 à 5 s : le champignon monte, les débris retombent. Ensuite le ciel est rouge jusqu'à la fin de la mission.
-- Tout est calculé d'avance, sans la physique du moteur, et compte peu de morceaux : le jeu reste fluide.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.ColossalConfig)
local Maths = require(Vertige.Commun.Maths)
local Contexte = require(script.Parent.Contexte)
local Camera = require(script.Parent.Camera)
local Ciel = require(script.Parent.Ciel)
local Details = require(script.Parent.Details)
local Effets = require(script.Parent.Effets)
local Pieces = require(script.Parent.Pieces)
local Sons = require(script.Parent.Sons)
local Vie = require(script.Parent.Vie)
local Explosion = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local plage, doux, freine = Maths.plage, Maths.doux, Maths.freine
local LISSE, NEON = Enum.Material.SmoothPlastic, Enum.Material.Neon

local COEUR, JAUNE, ORANGE, ROUGE = rgb(255, 250, 226), rgb(255, 214, 112), rgb(255, 136, 44), rgb(214, 52, 24)
local SUIE, FUMEE = rgb(96, 74, 66), rgb(142, 124, 116)
local FORMES = { "boule_vive1", "boule_vive2", "collerette", "champignon_tete", "champignon_pied", "nuage_1", "nuage_2", "nuage_3", "nuage_4" }

local actives: { any } = {}
Explosion.actives = actives

-- Charge les formes d'avance. Peut attendre.
function Explosion.preparer()
	for _, nom in FORMES do
		Pieces.preparer(nom)
	end
	Ciel.preparer()
end

local function creer(e: any, nom: string, couleur: Color3, matiere: Enum.Material): any
	if not Pieces.pret(nom) then
		return nil
	end
	local x = Pieces.creer(nom, couleur, matiere)
	if x then
		x.p.Transparency = 1
		table.insert(e.pieces, x.p)
	end
	return x
end
-- Pose une forme et règle sa couleur. a : transparence.
local function poser(x: any, cf: CFrame, k: Vector3, couleur: Color3?, a: number)
	if not x then
		return
	end
	if a >= 0.995 then
		x.p.Transparency = 1
		return
	end
	Pieces.poser(x, cf, k)
	x.p.Transparency = math.max(0, a)
	if couleur then
		x.p.Color = couleur
	end
end
local function couleurs(u: number, l: { Color3 }): Color3
	local k = math.clamp(u, 0, 1) * (#l - 1)
	local i = math.min(#l - 1, math.floor(k) + 1)
	return l[i]:Lerp(l[i + 1], k - (i - 1))
end

-- centre : au sol. quand : heure de la détonation (os.clock). vite : 1 = normal (ralenti pour la zone de test).
function Explosion.lancer(centre: Vector3, quand: number, vite: number?): any
	local e: any = { centre = centre, quand = quand, vite = vite or 1, pieces = {}, fait = {}, feu = {}, debris = {}, fini = false, tremble = 0, poussieres = 0 }
	task.spawn(Explosion.preparer)
	-- Les maisons proches, triées : un nuage de poussière cache l'instant où chacune est remplacée par sa ruine.
	e.maisons = {}
	Details.autour(centre, C.Rayon, function(x: any, d: number)
		if x.sorte == "maison" and not x.b then
			table.insert(e.maisons, { p = x.cf.Position, d = d, h = x.haut })
		end
	end)
	table.sort(e.maisons, function(a, b)
		return a.d < b.d
	end)
	e.suivante = 1
	table.insert(actives, e)
	return e
end
-- Arrête tout : la scène a été interrompue avant la détonation, ou la partie se termine.
function Explosion.annuler(e: any)
	if e.fini then
		return
	end
	e.fini = true
	for _, p in e.pieces do
		p:Destroy()
	end
	for _, d in e.debris do
		d.p:Destroy()
	end
	Vie.menaces[e] = nil
	local i = table.find(actives, e)
	if i then
		table.remove(actives, i)
	end
end
function Explosion.vider()
	for _, e in table.clone(actives) do
		Explosion.annuler(e)
	end
end

local function des(e: any, t: number, quand: number, nom: string, f: () -> ())
	if t >= quand and not e.fait[nom] then
		e.fait[nom] = true
		f()
	end
end

-------------------------------------------------------------- Au départ
local function detoner(e: any)
	local c: Vector3 = e.centre
	local loin = (Camera.dernier.Position - c).Magnitude
	-- Un seul flash, plus faible si l'option « réduire les flashs » est cochée.
	if loin < 2600 then
		Effets.flash((if Contexte.options.flashs == true then 0.16 else 0.8) * math.clamp(1.3 - loin / 2600, 0.2, 1), C.Flash, rgb(255, 246, 232))
	end
	-- Le bruit arrive plus tard quand on est loin, et plus sourd.
	task.delay(loin / C.VitesseSon / e.vite, function()
		if not e.fini then
			Sons.jouer("bombe_atomique", c, C.VolumeMax)
		end
	end)
	Vie.menaces[e] = { pos = c, taille = 200 }
	-- La boule de feu : un cœur blanc, une enveloppe orange, et des bourrelets de feu qui bouillonnent tout autour.
	e.coeur = creer(e, "boule_vive1", COEUR, NEON)
	e.enveloppe = creer(e, "boule_vive2", ORANGE, NEON)
	for i = 1, 13 do
		local x = creer(e, "nuage_" .. (1 + i % 4), ORANGE, NEON)
		if x then
			local y = 1 - (i - 0.5) / 13 * 1.25 -- surtout vers le haut
			local r = math.sqrt(math.max(0, 1 - y * y))
			local a = i * 2.39996
			table.insert(e.feu, { x = x, dir = V(math.cos(a) * r, y, math.sin(a) * r), k = 0.34 + 0.2 * ((i * 7 % 5) / 5), tour = i * 1.7, ph = i * 0.9 })
		end
	end
	e.anneau = creer(e, "collerette", rgb(190, 166, 140), LISSE)
	e.anneauFeu = creer(e, "collerette", ORANGE, NEON)
	e.pied, e.piedFeu = creer(e, "champignon_pied", SUIE, LISSE), creer(e, "champignon_pied", ORANGE, NEON)
	e.tete, e.teteFeu = creer(e, "champignon_tete", SUIE, LISSE), creer(e, "champignon_tete", ORANGE, NEON)
	e.jupe = creer(e, "collerette", FUMEE, LISSE)
	e.volutes = {}
	for i = 1, 16 do
		local p = Effets.piece(V(40, 1, 40), CF(0, -500, 0), FUMEE, LISSE, 1)
		table.insert(e.pieces, p)
		local f = Effets.emetteur("vapeur", 1, p)
		f.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 22), NumberSequenceKeypoint.new(0.4, 40, 6), NumberSequenceKeypoint.new(1, 48, 4) })
		f.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.3), NumberSequenceKeypoint.new(0.6, 0.5), NumberSequenceKeypoint.new(1, 1) })
		f.Lifetime, f.Speed, f.SpreadAngle, f.Drag = NumberRange.new(3, 4.6), NumberRange.new(5, 14), Vector2.new(30, 30), 0.4
		f.Acceleration, f.RotSpeed, f.LightEmission = V(0, 4, 0), NumberRange.new(-12, 12), 0
		local haut = i > 8
		table.insert(e.volutes, { p = p, e = f, a = i * 2.39996, h = if haut then 0.7 + 0.22 * ((i - 9) / 7) else 0.08 + 0.5 * ((i - 1) / 7), debit = if haut then 8 else 5 })
	end
	-- Quelques gros morceaux projetés : leur trajet est connu d'avance.
	local n = C.Debris[Contexte.options.qualite] or C.Debris.moyenne
	for i = 1, n do
		local a = i * 2.39996 + math.random() * 0.4
		local t = 3 + math.random() * 7
		local sorte = i % 3
		local p = Effets.piece(V(t, t * (0.35 + math.random() * 0.5), t * (0.5 + math.random() * 0.6)), CF(0, -500, 0), if sorte == 0 then rgb(84, 62, 48) elseif sorte == 1 then rgb(108, 98, 90) else rgb(120, 66, 50), if sorte == 0 then Enum.Material.Wood else Enum.Material.Slate, 1)
		local v = 70 + math.random() * 120
		local d = { p = p, o = c + V(math.cos(a), 0, math.sin(a)) * (30 + math.random() * 50) + V(0, 8, 0), v = V(math.cos(a) * v, 130 + math.random() * 120, math.sin(a) * v), r = V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 7, depart = 0.15 + math.random() * 1.1, sol = nil :: number?, arret = nil :: number? }
		if i <= 6 then
			local f = Effets.emetteur("fumeeNoire", 0.8, p)
			f.Rate, f.Enabled = 12, false
			d.fumee = f
		end
		table.insert(e.debris, d)
	end
end

-------------------------------------------------------------- Chaque image
local G = V(0, -92, 0)
local function boule(e: any, t: number)
	local B = C.Boule
	local c: Vector3 = e.centre
	local gonfle = freine(plage(t, 0, B.fin * 0.7)) * (1 + 0.1 * plage(t, B.fin * 0.7, B.fin + 1))
	local r = B.rayon * math.max(0.02, gonfle)
	-- Elle monte, et le champignon sort d'elle.
	local monte = doux(plage(t, C.Champignon.debut - 0.3, C.Champignon.fin)) * (C.Champignon.hauteur * 0.62)
	local o = c + V(0, r * 0.42 + monte, 0)
	local ferme = plage(t, C.Champignon.debut + 0.2, 3.1)
	poser(e.coeur, CF(o) * A(t * 1.1, t * 0.8, 0), V(1, 1, 1) * r * (0.9 - 0.3 * plage(t, 0.4, 2)), couleurs(plage(t, 0.3, 2.4), { COEUR, JAUNE, ORANGE }), ferme)
	poser(e.enveloppe, CF(o) * A(0, -t * 0.7, t * 0.5), V(1, 0.94, 1) * r, couleurs(plage(t, 0.05, 2.3), { COEUR, JAUNE, ORANGE, ROUGE }), 0.18 + 0.82 * ferme)
	for _, f in e.feu do
		-- Chaque bourrelet sort, roule et rentre : la surface bouillonne.
		local vit = 0.5 + 0.5 * math.sin(t * 2.6 + f.ph)
		local k = r * f.k * (0.8 + 0.3 * vit)
		poser(f.x, CF(o + f.dir * r * (0.74 + 0.12 * vit)) * A(0, f.tour + t * 0.5, 0) * A(f.dir.X * 0.6, 0, t * 0.6 + f.ph), V(k, k * 1.2, k), couleurs(plage(t, 0.05 + 0.2 * vit, 2.7) + 0.2 * plage(t, 0.2, 0.6) * math.sin(f.ph * 3.7), { COEUR, JAUNE, ORANGE, ROUGE, SUIE }), plage(t, 2, 3.2))
	end
	-- Sa lumière éclaire toute la map, du blanc à l'orange.
	local lumiere = (if t < C.Orange then 1 - 0.35 * plage(t, 0, C.Orange) else 0.65) * (1 - doux(plage(t, 1.6, C.Duree)))
	if lumiere > 0 then
		Ciel.eclairer(lumiere * (if Contexte.options.flashs == true then 0.45 else 0.8), couleurs(plage(t, 0, C.Orange), { rgb(255, 240, 214), rgb(255, 150, 70) }))
	end
end
local function onde(e: any, t: number, dt: number)
	local c: Vector3 = e.centre
	local front = C.front(t)
	local u = plage(t, C.Onde.debut, C.Onde.fin)
	if t < C.Onde.debut then
		return
	end
	local g = math.max(4, front)
	local hauteur = C.Onde.hauteur * (0.5 + 0.7 * math.sqrt(u))
	poser(e.anneau, CF(c) * A(0, 0.3, 0), V(g, hauteur * 5.2, g), couleurs(u, { rgb(216, 176, 132), rgb(168, 148, 130) }), 0.08 + 0.92 * plage(t, C.Onde.fin - 0.5, C.Onde.fin + 0.9))
	poser(e.anneauFeu, CF(c) * A(0, 0.9, 0), V(g * 0.95, hauteur * 4.4, g * 0.95), couleurs(u, { JAUNE, ORANGE, ROUGE }), 0.25 + 0.75 * plage(u, 0.1, 0.45))
	-- La poussière de chaque maison, à l'instant où l'onde la touche.
	local fait = 0
	local l = e.maisons
	local peu = Contexte.options.qualite == "basse"
	while e.suivante <= #l and l[e.suivante].d < front + 8 and fait < 6 do
		local m = l[e.suivante]
		e.suivante += 1
		fait += 1
		if not peu or e.suivante % 2 == 0 then
			local dir = Maths.unite(Maths.plat(m.p - c), V(1, 0, 0))
			Effets.souffle("poussiere", m.p + V(0, m.h * 0.3, 0), 7, math.clamp(m.h / 7, 3, 7), dir + V(0, 0.5, 0))
			if e.suivante % 3 == 0 then
				Effets.gravats(m.p + V(0, m.h * 0.5, 0), 3, 2.6, 50, if e.suivante % 2 == 0 then rgb(120, 62, 46) else rgb(170, 160, 146), Enum.Material.Slate)
				Sons.jouer("maison_brisee", m.p, 0.8)
			end
		end
	end
	-- Le sol tremble fort quand l'onde passe sur le joueur, puis de moins en moins.
	local loin = Maths.plat(Camera.dernier.Position - c).Magnitude
	if front > loin or u >= 1 then
		des(e, t, 0, "choc", function()
			Camera.secouer(1.3 * math.clamp(1.4 - loin / 1400, 0.15, 1) * Contexte.confort())
			e.chocA = t
		end)
	end
	e.tremble -= dt
	if e.chocA and e.tremble <= 0 and t < e.chocA + 4 then
		e.tremble = 0.09
		Camera.secouer(0.34 * (1 - (t - e.chocA) / 4) * math.clamp(1.4 - loin / 1400, 0.1, 1) * Contexte.confort())
	end
end
local function champignon(e: any, t: number, dt: number)
	local K = C.Champignon
	if t < K.debut then
		return
	end
	local c: Vector3 = e.centre
	local u = freine(plage(t, K.debut, K.fin)) ^ 1.1
	local lent = plage(t, K.fin, C.Fumee) -- ensuite il continue de monter, tout doucement, et s'efface
	local h = K.hauteur * (0.3 + 0.7 * u) * (1 + 0.1 * lent)
	local large = K.largeur * (0.42 + 0.58 * u) * (1 + 0.22 * lent)
	local efface = doux(plage(t, C.Fumee * 0.56, C.Fumee * 0.8))
	local vient = plage(t, K.debut, K.debut + 0.7)
	local a = math.max(1 - vient, efface)
	-- Le feu qu'on voit entre les bourrelets s'éteint peu à peu.
	local feu = couleurs(plage(t, K.debut, C.Fumee * 0.62), { JAUNE, ORANGE, ROUGE, rgb(96, 24, 18) })
	local fumee = couleurs(plage(t, K.debut, C.Fumee * 0.7), { rgb(236, 150, 88), rgb(168, 108, 82), rgb(136, 108, 98), FUMEE })
	local tete = CF(c + V(0, h * 0.8, 0))
	local aFeu = math.max(1 - vient, plage(t, C.Fumee * 0.35, C.Fumee * 0.6))
	poser(e.tete, tete * A(0, t * 0.12, 0), V(large, large * 0.86, large), fumee, a)
	poser(e.teteFeu, tete * CF(0, -large * 0.05, 0) * A(0, 0.5 + t * 0.2, 0), V(large, large * 0.84, large) * 0.94, feu, aFeu)
	local tige = V(large * 0.92, h * 0.78, large * 0.92)
	poser(e.pied, CF(c) * A(0, -t * 0.1, 0), tige, fumee, a)
	poser(e.piedFeu, CF(c) * A(0, 0.7 - t * 0.16, 0), V(tige.X * 0.93, tige.Y, tige.Z * 0.93), feu, aFeu)
	poser(e.jupe, CF(c) * A(0, t * 0.05, 0), V(large * 0.8, large * 0.7, large * 0.8) * (0.75 + 0.4 * u + 0.2 * lent), fumee, math.max(a, 0.12 + 0.88 * plage(t, 3.4, 5.4)))
	-- De la vraie fumée l'enveloppe peu à peu : quand sa forme disparaît, il ne reste qu'elle, et elle s'en va doucement.
	if e.volutes then
		local force = plage(t, K.debut + 1.2, K.fin) * (1 - plage(t, C.Fumee * 0.72, C.Fumee * 0.86))
		for _, v in e.volutes do
			v.e.Rate = v.debit * force * Effets.qualite()
			v.e.Enabled = force > 0.01
			v.e.Color = ColorSequence.new(fumee:Lerp(FUMEE, 0.35), FUMEE)
			local w = v.a + t * 0.12
			local r = large * (if v.h > 0.6 then 0.62 else 0.34)
			v.p.CFrame = CFrame.lookAt(c + V(math.cos(w) * r, h * v.h, math.sin(w) * r), c + V(math.cos(w) * r * 2, h * v.h, math.sin(w) * r * 2)) * A(-math.pi / 2, 0, 0)
		end
	end
	-- Des volutes qui roulent autour du pied.
	e.poussieres -= dt
	if e.poussieres <= 0 and t < C.Fumee * 0.5 then
		e.poussieres = 0.1
		local w = math.random() * 6.28
		Effets.souffle("fumeeNoire", c + V(math.cos(w), 0.1, math.sin(w)) * large * 0.5, 2, 3, V(math.cos(w) * 0.4, 1, math.sin(w) * 0.4))
	end
end
local function debris(e: any, t: number)
	for i = #e.debris, 1, -1 do
		local d = e.debris[i]
		local s = t - d.depart
		if s > 0 and not d.arret then
			local p = d.o + d.v * s + G * (s * s / 2)
			if not d.sol then
				d.p.Transparency = 0
				d.sol = if Contexte.carte then Contexte.carte.hauteur(d.o.X, d.o.Z) else e.centre.Y
				if d.fumee then
					d.fumee.Enabled = true
				end
			end
			d.sol = if Contexte.carte then Contexte.carte.hauteur(p.X, p.Z) else d.sol
			if s > 1 and p.Y < (d.sol :: number) + d.p.Size.Y * 0.3 then
				d.arret = t
				p = V(p.X, (d.sol :: number) + d.p.Size.Y * 0.25, p.Z)
				Effets.souffle("poussiere", p, 5, 2.5)
				Contexte.dire("tremble", p, 0.5, 200)
				if d.fumee then
					d.fumee.Enabled = false
				end
			end
			d.p.CFrame = CF(p) * A(d.r.X * s, d.r.Y * s, d.r.Z * s)
		elseif d.arret and t > d.arret + 7 then
			d.p:Destroy()
			table.remove(e.debris, i)
		end
	end
end

function Explosion.avancer(dt: number)
	for _, e in table.clone(actives) do
		local t = (os.clock() - e.quand) * e.vite
		if t >= 0 then
			des(e, t, 0, "detone", function()
				detoner(e)
			end)
			boule(e, t)
			onde(e, t, dt)
			champignon(e, t, dt)
			debris(e, t)
			des(e, t, C.Duree, "cendres", function()
				Ciel.pluieDeCendres(8)
				Vie.menaces[e] = nil
			end)
			if t > C.Fumee and #e.debris == 0 then
				Explosion.annuler(e)
			end
		end
	end
end

return Explosion
