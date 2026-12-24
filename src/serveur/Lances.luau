--!strict
-- Les lances : le serveur compte, fait voler, plante et fait exploser. Le client ne fait que montrer.
local Vertige = game:GetService("ReplicatedStorage").Vertige
local C = require(Vertige.Config.Combat)
local Maths = require(Vertige.Commun.Maths)
local Squelette = require(Vertige.Commun.Squelette)
local Reseau = require(Vertige.Commun.Reseau)
local CE = require(Vertige.Config.Ennemis)
local Gardien = require(script.Parent.Gardien)
local Etat = require(script.Parent.Etat)
local Titans = require(script.Parent.Titans)
local Combat = require(script.Parent.Combat)
local Joueurs = require(script.Parent.Joueurs)
local Carte = require(script.Parent.Carte)
local Lances = {}
local V = Vector3.new

type Lance = { id: number, e: Etat.Joueur, p: Vector3, v: Vector3, fait: number, plante: any?, fin: number }
local vols: { Lance } = {}
local prochain = 0

function Lances.tirer(e: Etat.Joueur, origine: any, direction: any)
	local t = os.clock()
	local r = e.racine
	local o, d = Gardien.vecteur(origine), Gardien.vecteur(direction)
	if not r or not o or not d or d.Magnitude < 0.5 or not Etat.actif(e) or e.pris or e.forme or e.arme ~= "lances" then
		return
	end
	if t - e.dernierTir < C.DelaiLance * 0.8 or e.recharge > t then
		return
	end
	if (o - r.Position).Magnitude > 16 + math.max(60, Gardien.vitesse(e.joueur)) * C.ToleranceReseau * 1.4 then
		return
	end
	-- La droite d'abord, puis la gauche.
	local cote = if e.bras.D then "D" elseif e.bras.G then "G" else nil
	if not cote then
		Joueurs.rechargerLances(e)
		return
	end
	(e.bras :: any)[cote] = false
	e.dernierTir = t
	prochain = prochain % 60000 + 1
	local v = d.Unit * C.VitesseLance + r.AssemblyLinearVelocity * 0.4
	table.insert(vols, { id = prochain, e = e, p = o, v = v, fait = 0, plante = nil, fin = 0 })
	Etat.diffuser(Reseau.Combat, "lance", prochain, e.joueur.UserId, cote, o, v)
	Joueurs.envoyerArmes(e)
	if not e.bras.G and not e.bras.D and e.lances > 0 then
		task.delay(C.DelaiLance, function()
			if e.arme == "lances" then
				Joueurs.rechargerLances(e)
			end
		end)
	end
end

-- Titan touché sur ce bout de trajet : l'os et le point, dans le repère de l'os.
local function titanSur(a: Vector3, b: Vector3): (any, number?, Vector3?, Vector3?)
	local qui, mieux, mos, mp, mm = nil, math.huge, nil, nil, nil
	for _, t in Titans.liste do
		if not t.mort and Maths.distanceSegment(t.pos + V(0, t.taille * 0.5, 0), a, b) < t.taille * 0.75 + 4 then
			local monde = Titans.monde(t)
			for i in t.s.os do
				local p, q, rayon = Squelette.capsule(t.s, monde, i)
				local d = Maths.distanceSegments(a, b, p, q)
				if d < rayon + 0.8 then
					local _, sur = Maths.distanceSegment((p + q) / 2, a, b)
					local loin = (sur - a).Magnitude
					if loin < mieux then
						-- Le point se plante à la surface, du côté d'où vient la lance.
						local _, axe = Maths.distanceSegment(sur, p, q)
						local bord = axe + Maths.unite(sur - axe, -(b - a)) * rayon * 0.9
						qui, mieux, mos, mp, mm = t, loin, i, monde[i]:PointToObjectSpace(bord), bord
					end
				end
			end
		end
	end
	return qui, mos, mp, mm
end

local ZONES = { "nuque", "yeux", "jambeG", "jambeD", "brasG", "brasD" }
local function exploser(l: Lance, point: Vector3)
	Etat.diffuser(Reseau.Combat, "lanceExplose", l.id, point)
	local e = l.e
	Etat.faireBruit(e, point, CE.Perception.lance, false)
	for _, t in table.clone(Titans.liste) do
		if not t.mort and (t.pos - point).Magnitude < t.taille * 1.3 + C.RayonExplosion then
			local zone, d = "corps", math.huge
			for _, z in ZONES do
				local x = (Titans.point(t, z) - point).Magnitude - (if z == "nuque" then C.RayonExplosion * 0.35 else 0)
				if x < d and x < C.RayonExplosion then
					zone, d = z, x
				end
			end
			local proche = if zone == "corps" then (if l.plante and l.plante.t == t then 4 else math.huge) else math.max(0, d)
			if proche < C.RayonExplosion and Etat.joueurs[e.joueur] == e then
				local degats = C.DegatsLance * (1 - 0.6 * proche / C.RayonExplosion)
				Combat.toucher(e, t, zone, degats, if zone == "corps" then point else Titans.point(t, zone), true)
			end
		end
	end
	-- Trop près : on est repoussé, sans être blessé.
	for _, autre in Etat.joueurs do
		local r = autre.racine
		if r and Etat.actif(autre) and not autre.forme and not autre.pris then
			local v = r.Position - point
			if v.Magnitude < C.RayonSouffle then
				Gardien.libere(autre.joueur, 1)
				Reseau.Combat:FireClient(autre.joueur, "souffle", point, C.SouffleLance * (1 - 0.6 * v.Magnitude / C.RayonSouffle))
			end
		end
	end
end

function Lances.avancer(dt: number)
	local t = os.clock()
	for i = #vols, 1, -1 do
		local l = vols[i]
		local q = l.plante
		if q then
			if t >= l.fin then
				local p = q.point
				if q.t and Titans.liste[q.t.id] == q.t then
					p = Titans.monde(q.t)[q.os] * q.ancre
				end
				table.remove(vols, i)
				exploser(l, p)
			end
			continue
		end
		local a = l.p
		l.v -= V(0, C.ChuteLance * dt, 0)
		local b = a + l.v * dt
		l.p = b
		l.fait += (b - a).Magnitude
		local x = Carte.rayon(a, b)
		local qui, os_, ancre, bord = titanSur(a, if x then x.Position else b)
		if qui then
			l.plante = { t = qui, os = os_, ancre = ancre, point = bord }
			l.fin = t + C.DelaiExplosion
			Etat.diffuser(Reseau.Combat, "lancePlante", l.id, bord, l.v.Unit, qui.id, os_, ancre)
		elseif x then
			l.plante = { point = x.Position }
			l.fin = t + C.DelaiExplosion
			Etat.diffuser(Reseau.Combat, "lancePlante", l.id, x.Position, l.v.Unit)
		elseif l.fait > C.PorteeLance then
			table.remove(vols, i)
			exploser(l, b)
		end
	end
end

function Lances.vider()
	table.clear(vols)
end

return Lances
