--!strict
-- Kit de pièces réutilisées pour construire les maps. Sert à la fabrication du fichier de jeu,
-- pas pendant la partie : les maps sont déjà rangées dans ServerStorage > Maps.
local Maths = require(script.Parent.Parent.Commun.Maths)

local Kit = {}
Kit.__index = Kit
local M = Enum.Material
local rgb = Color3.fromRGB
local rad = math.rad

export type Options = { coll: boolean?, req: boolean?, ombre: boolean?, a: number?, nom: string?, tag: string?, reflet: number? }

function Kit.nouveau(nom: string, graine: number)
	local modele = Instance.new("Model")
	modele.Name = nom
	return setmetatable({ racine = modele, h = Maths.hasard(graine), nombre = 0 }, Kit)
end

function Kit.dossier(k: any, nom: string, parent: Instance?, persistant: boolean?): Model
	local m = Instance.new("Model")
	m.Name = nom
	if persistant then
		m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	end
	m.Parent = parent or k.racine
	return m
end

local function finir(k: any, p: BasePart, parent: Instance?, m: Enum.Material, c: Color3, o: Options?)
	local q: Options = o or {}
	p.Anchored = true
	p.Material = m
	p.Color = c
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = q.coll ~= false
	p.CanQuery = if q.req ~= nil then q.req else q.coll ~= false
	p.CanTouch = false
	p.CastShadow = q.ombre ~= false
	if q.a then
		p.Transparency = q.a
	end
	if q.reflet then
		p.Reflectance = q.reflet
	end
	p.Name = q.nom or "Piece"
	if q.tag then
		p:AddTag(q.tag)
	end
	p.Parent = parent or k.racine
	k.nombre += 1
	return p
end

function Kit.bloc(k: any, parent: Instance?, cf: CFrame, t: Vector3, m: Enum.Material, c: Color3, o: Options?): Part
	local p = Instance.new("Part")
	p.Size = t
	p.CFrame = cf
	return finir(k, p, parent, m, c, o) :: Part
end

function Kit.coin(k: any, parent: Instance?, cf: CFrame, t: Vector3, m: Enum.Material, c: Color3, o: Options?): BasePart
	local p = Instance.new("WedgePart")
	p.Size = t
	p.CFrame = cf
	return finir(k, p, parent, m, c, o)
end

-- Cylindre debout : t.X = diamètre, t.Y = hauteur.
function Kit.cyl(k: any, parent: Instance?, cf: CFrame, diametre: number, hauteur: number, m: Enum.Material, c: Color3, o: Options?): BasePart
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(hauteur, diametre, diametre)
	p.CFrame = cf * CFrame.Angles(0, 0, rad(90))
	return finir(k, p, parent, m, c, o)
end

function Kit.boule(k: any, parent: Instance?, cf: CFrame, t: Vector3, m: Enum.Material, c: Color3, o: Options?): BasePart
	local p = Instance.new("Part")
	p.Size = t
	p.CFrame = cf
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return finir(k, p, parent, m, c, o)
end

-- Barre entre deux points.
function Kit.barre(k: any, parent: Instance?, a: Vector3, b: Vector3, ep: number, m: Enum.Material, c: Color3, o: Options?): BasePart
	return Kit.bloc(k, parent, CFrame.lookAt((a + b) / 2, b), Vector3.new(ep, ep, (b - a).Magnitude), m, c, o)
end

local NU: Options = { coll = false, ombre = false }
Kit.NU = NU

local PIERRES = { rgb(196, 184, 162), rgb(208, 196, 172), rgb(184, 172, 152) }
local TUILES = { rgb(176, 72, 48), rgb(186, 84, 54), rgb(162, 64, 46), rgb(196, 96, 62), rgb(170, 80, 58) }
local BOIS = rgb(92, 64, 44)
local VERRE = rgb(255, 214, 140)
Kit.PIERRES, Kit.BOIS, Kit.TUILES = PIERRES, BOIS, TUILES

-- Trois familles de maisons : à colombages, serrées et variées, ou riches en pierre claire.
export type Style = { enduits: { Color3 }, toits: { Color3 }, colombage: boolean, couverture: Enum.Material, bois: Color3, pente: { number }, fenetre: number, riche: boolean? }
local STYLES: { [string]: Style } = {
	colombage = { enduits = { rgb(236, 222, 196), rgb(228, 210, 180), rgb(242, 232, 212), rgb(220, 200, 172) }, toits = TUILES, colombage = true, couverture = M.ClayRoofTiles, bois = BOIS, pente = { 11, 16 }, fenetre = 0.72 },
	serre = { enduits = { rgb(214, 196, 166), rgb(196, 178, 152), rgb(226, 214, 190), rgb(188, 160, 132), rgb(204, 190, 172) }, toits = { rgb(150, 66, 48), rgb(104, 82, 66), rgb(84, 88, 96), rgb(172, 84, 56), rgb(126, 98, 70) }, colombage = true, couverture = M.RoofShingles, bois = rgb(74, 54, 42), pente = { 13, 22 }, fenetre = 0.66 },
	riche = { enduits = { rgb(232, 226, 212), rgb(224, 214, 196), rgb(238, 230, 220), rgb(214, 206, 194) }, toits = { rgb(74, 86, 104), rgb(84, 92, 108), rgb(66, 78, 94), rgb(150, 70, 52) }, colombage = false, couverture = M.Slate, bois = rgb(204, 194, 174), pente = { 12, 15 }, fenetre = 1, riche = true },
}
Kit.STYLES = STYLES

-- Maison. cf = centre au sol, façade vers -Z. Renvoie la hauteur du faîte.
function Kit.maison(k: any, parent: Instance?, cf: CFrame, l: number, p: number, etages: number, nom: string?, simple: boolean?): number
	local h = k.h
	local s = STYLES[nom or "colombage"]
	local m = Kit.dossier(k, "Maison", parent)
	m:AddTag("Maison")
	local rez, etage = 10, if s.riche then 11 else 9
	local corps = rez + etage * etages
	local enduit = Maths.choisir(h, s.enduits)
	local tuile = Maths.choisir(h, s.toits)
	local debord = if s.riche then 0 else 1.2
	Kit.bloc(k, m, cf * CFrame.new(0, rez / 2 - 2, 0), Vector3.new(l, rez + 4, p), M.Limestone, Maths.choisir(h, PIERRES), { nom = "Socle", tag = "Obstacle" })
	Kit.bloc(k, m, cf * CFrame.new(0, rez + etage * etages / 2, 0), Vector3.new(l + debord - 0.1, etage * etages, p + debord), if s.riche then M.Limestone else M.Plaster, enduit, { nom = "Murs" })
	-- Toit à deux pentes, faîtage et cheminée
	local pente = Maths.tirer(h, s.pente[1], s.pente[2])
	-- Un cheveu d'écart d'une maison à l'autre : deux toits voisins ne clignotent jamais.
	local cheveu = (math.abs(cf.X * 7.31 + cf.Z * 3.17) % 1) * 0.36
	local lt, pt = l + (if s.riche then 1.6 else 2.6), p + 5 + cheveu
	for _, q in { 0, 180 } do
		Kit.coin(k, m, cf * CFrame.Angles(0, rad(q), 0) * CFrame.new(0, corps + pente / 2 - cheveu, -pt / 4), Vector3.new(lt, pente, pt / 2), s.couverture, tuile, { nom = "Toit" })
	end
	Kit.bloc(k, m, cf * CFrame.new(0, corps + pente, 0), Vector3.new(lt + 0.4, 0.9, 1.3), s.couverture, tuile:Lerp(rgb(40, 24, 20), 0.25), NU)
	local cx = l * Maths.tirer(h, 0.22, 0.36) * (if Maths.tirer(h) < 0.5 then 1 else -1)
	Kit.bloc(k, m, cf * CFrame.new(cx, corps + pente * 0.8, p * 0.12), Vector3.new(3.2, pente * 0.9, 3.2), M.Brick, rgb(150, 92, 70), { nom = "Cheminee" })
	if Maths.tirer(h) < 0.12 then
		Kit.bloc(k, m, cf * CFrame.new(cx, corps + pente * 1.27, p * 0.12), Vector3.new(2, 0.6, 2), M.Slate, rgb(70, 62, 60), { coll = false, tag = "Fumee", nom = "Conduit" })
	end
	-- Façade
	local n = math.max(2, math.floor(l / (if s.riche then 9 else 10)))
	local z = -(p + debord) / 2
	Kit.bloc(k, m, cf * CFrame.new(0, rez + 0.3, z), Vector3.new(l + 1, 1.1, 0.8), if s.riche then M.Limestone else M.Wood, s.bois, NU)
	if s.colombage and not simple then
		Kit.bloc(k, m, cf * CFrame.new(0, corps - 0.6, z), Vector3.new(l + 0.8, 1, 0.6), M.Wood, s.bois, NU)
		if etages > 1 then
			Kit.bloc(k, m, cf * CFrame.new(0, rez + etage - 0.3, z), Vector3.new(l + 0.8, 0.8, 0.6), M.Wood, s.bois, NU)
		end
		for i = 0, n do
			Kit.bloc(k, m, cf * CFrame.new(-l / 2 + l * i / n, rez + etage * etages / 2, z), Vector3.new(0.9, etage * etages, 0.6), M.Wood, s.bois, NU)
		end
	elseif s.riche then
		Kit.bloc(k, m, cf * CFrame.new(0, corps - 0.4, z), Vector3.new(l + 2, 1.6, 2), M.Limestone, s.bois, NU)
		for _, c in { -1, 1 } do
			Kit.bloc(k, m, cf * CFrame.new(c * (l / 2 - 0.8), corps / 2, z), Vector3.new(1.8, corps, 1), M.Limestone, s.bois, NU)
		end
	end
	for e = 0, etages - 1 do
		if s.riche or simple then
			-- Une bande vitrée par étage, coupée par les montants : beaucoup de fenêtres, peu de pièces.
			Kit.bloc(k, m, cf * CFrame.new(0, rez + etage * e + 5.2, z - 0.05), Vector3.new(l * 0.86, if s.riche then 5.4 else 3.6, 0.3), if Maths.tirer(h) < 0.2 then M.Neon else M.Glass, if Maths.tirer(h) < 0.2 then VERRE else rgb(66, 80, 98), NU)
			for i = 1, n - 1 do
				Kit.bloc(k, m, cf * CFrame.new(-l / 2 + l * i / n, rez + etage * e + 5.2, z - 0.1), Vector3.new(l / n * 0.5, 6.4, 0.4), if s.riche then M.Limestone else M.Plaster, enduit, NU)
			end
		else
			for i = 1, n do
				if Maths.tirer(h) < s.fenetre then
					local allumee = Maths.tirer(h) < 0.22
					Kit.bloc(k, m, cf * CFrame.new(-l / 2 + l * (i - 0.5) / n, rez + etage * e + 4.6, z), Vector3.new(3.4, 4.2, 0.5), if allumee then M.Neon else M.Glass, if allumee then VERRE else rgb(74, 88, 104), NU)
				else
					Kit.bloc(k, m, cf * CFrame.new(-l / 2 + l * (i - 0.5) / n, rez + etage * e + 4.4, z) * CFrame.Angles(0, 0, rad(if (i + e) % 2 == 0 then 44 else -44)), Vector3.new(0.7, etage * 1.05, 0.55), M.Wood, s.bois, NU)
				end
			end
		end
	end
	Kit.bloc(k, m, cf * CFrame.new(l * Maths.tirer(h, -0.3, 0.3), 3.6, -(p / 2)), Vector3.new(4.2, 7.2, 0.7), M.WoodPlanks, Maths.choisir(h, { rgb(88, 58, 40), rgb(58, 72, 84), rgb(112, 62, 46) }), NU)
	return corps + pente
end

-- Tour ronde crénelée.
function Kit.tour(k: any, parent: Instance?, cf: CFrame, d: number, haut: number, c: Color3, toit: Color3?, persistant: boolean?): Model
	local m = Kit.dossier(k, "Tour", parent, persistant)
	Kit.cyl(k, m, cf * CFrame.new(0, haut / 2 - 6, 0), d, haut + 12, M.Limestone, c, { tag = "Obstacle", nom = "Fut" })
	Kit.cyl(k, m, cf * CFrame.new(0, haut + 1, 0), d + 5, 4, M.Limestone, PIERRES[3])
	Kit.cyl(k, m, cf * CFrame.new(0, haut * 0.6, 0), d + 1.6, 2, M.Limestone, PIERRES[3], NU)
	for i = 0, 9 do
		Kit.bloc(k, m, cf * CFrame.new(0, haut + 5, 0) * CFrame.Angles(0, i / 10 * math.pi * 2, 0) * CFrame.new(0, 0, d / 2 + 1.2), Vector3.new(d * 0.2, 5, 2.4), M.Limestone, c)
	end
	for i = 1, 4 do
		Kit.bloc(k, m, cf * CFrame.new(0, haut * (0.14 + i * 0.18), 0) * CFrame.Angles(0, i * 2.3, 0) * CFrame.new(0, 0, d / 2), Vector3.new(1.6, 5, 0.8), M.SmoothPlastic, rgb(40, 34, 32), NU)
	end
	if toit then
		local e = d + 6
		for i = 0, 5 do
			Kit.cyl(k, m, cf * CFrame.new(0, haut + 6 + i * 4.2, 0), e * (1 - i / 6.3), 4.4, M.ClayRoofTiles, toit)
		end
	end
	return m
end

-- Pont en arches entre deux points, large de `large`.
function Kit.pont(k: any, parent: Instance?, a: Vector3, b: Vector3, large: number, epais: number, c: Color3)
	local m = Kit.dossier(k, "Pont", parent)
	local l = (b - a).Magnitude
	local base = CFrame.lookAt((a + b) / 2, b)
	local n = 7
	for i = 1, n do
		local t = (i - 0.5) / n
		local bombe = math.sin(t * math.pi) * l * 0.06
		local pente = math.cos(t * math.pi) * 0.19
		Kit.bloc(k, m, base * CFrame.new(0, bombe - epais / 2, l / 2 - t * l) * CFrame.Angles(pente, 0, 0), Vector3.new(large, epais, l / n + 1.2), M.Cobblestone, c)
		for _, s in { -1, 1 } do
			Kit.bloc(k, m, base * CFrame.new(s * (large / 2 - 0.8), bombe + 1.8, l / 2 - t * l) * CFrame.Angles(pente, 0, 0), Vector3.new(1.6, 3.6, l / n + 1), M.Limestone, PIERRES[2])
		end
	end
	for _, t in { 0.33, 0.67 } do
		Kit.bloc(k, m, base * CFrame.new(0, -epais - 7, l / 2 - t * l), Vector3.new(large - 2, 18, 5), M.Limestone, PIERRES[3])
	end
end

-- Grande arche : deux piles et un cintre de blocs.
function Kit.arche(k: any, parent: Instance?, a: Vector3, b: Vector3, sol: number, prof: number, c: Color3, fin: boolean?)
	local dir = (b - a)
	local l = dir.Magnitude
	local base = CFrame.lookAt(a, b)
	local pile = 13
	local haut = a.Y
	Kit.bloc(k, parent, CFrame.new(a.X, (haut + sol) / 2 - 4, a.Z) * (base - base.Position), Vector3.new(prof, haut - sol + 8, pile), M.Limestone, c, { nom = "Pile", tag = "Obstacle" })
	Kit.bloc(k, parent, CFrame.new(a.X, haut - 30, a.Z) * (base - base.Position), Vector3.new(prof + 3, 3, pile + 3), M.Limestone, PIERRES[3])
	if fin then
		Kit.bloc(k, parent, CFrame.new(b.X, (haut + sol) / 2 - 4, b.Z) * (base - base.Position), Vector3.new(prof, haut - sol + 8, pile), M.Limestone, c, { nom = "Pile", tag = "Obstacle" })
	end
	local r = (l - pile) / 2
	local montee = math.min(r, 30)
	for i = 0, 6 do
		local an = math.pi * (i + 0.5) / 7
		local z, y = -l / 2 + math.cos(an) * (r + 1.5), haut - 30 + math.sin(an) * montee
		Kit.bloc(k, parent, base * CFrame.new(0, y - haut, z) * CFrame.Angles(math.atan2(math.cos(an) * montee, -math.sin(an) * r) + math.pi, 0, 0), Vector3.new(prof - 1, 5, math.pi * (r + montee) / 14 + 2), M.Limestone, PIERRES[2 + i % 2])
	end
end

-- Arbre de ville ou de colline.
function Kit.arbre(k: any, parent: Instance?, pos: Vector3, haut: number, ton: Color3?)
	local h = k.h
	local m = Kit.dossier(k, "Arbre", parent)
	local vert = ton or Maths.choisir(h, { rgb(92, 122, 52), rgb(78, 108, 50), rgb(112, 134, 58) })
	Kit.cyl(k, m, CFrame.new(pos + Vector3.new(0, haut * 0.25, 0)) * CFrame.Angles(rad(Maths.tirer(h, -4, 4)), 0, rad(Maths.tirer(h, -4, 4))), haut * 0.09, haut * 0.6, M.Wood, rgb(98, 72, 50))
	local r = haut * 0.55
	for i = 1, 3 do
		local an = i * 2.1 + Maths.tirer(h, 0, 1)
		Kit.boule(k, m, CFrame.new(pos + Vector3.new(math.cos(an) * r * 0.32, haut * (0.55 + i * 0.1), math.sin(an) * r * 0.32)) * CFrame.Angles(0, an, 0.2), Vector3.new(r, r * 0.75, r * 0.9), M.LeafyGrass, vert:Lerp(rgb(150, 160, 70), Maths.tirer(h, 0, 0.25)), { coll = false, req = true })
	end
end

-- Caisse de ravitaillement : rend gaz et lames.
function Kit.caisse(k: any, parent: Instance?, pos: Vector3, angle: number?)
	local m = Kit.dossier(k, "Caisse", parent)
	local cf = CFrame.new(pos) * CFrame.Angles(0, angle or 0, 0)
	Kit.bloc(k, m, cf * CFrame.new(0, 1.8, 0), Vector3.new(6, 3.6, 4), M.WoodPlanks, rgb(140, 98, 60), { tag = "Ravitaillement", nom = "Caisse" })
	Kit.bloc(k, m, cf * CFrame.new(0, 3.4, 0), Vector3.new(6.4, 0.5, 4.4), M.CorrodedMetal, rgb(150, 96, 62))
	Kit.cyl(k, m, cf * CFrame.new(-1.7, 5, 0), 1.6, 3, M.Metal, rgb(182, 118, 72))
	Kit.cyl(k, m, cf * CFrame.new(0.2, 5, 0.3), 1.6, 3, M.Metal, rgb(182, 118, 72))
	Kit.bloc(k, m, cf * CFrame.new(2, 4.6, 0) * CFrame.Angles(0, 0, rad(12)), Vector3.new(0.3, 4.4, 0.9), M.Metal, rgb(200, 204, 210))
	Kit.bloc(k, m, cf * CFrame.new(0, 14, 0), Vector3.new(0.5, 16, 0.5), M.Neon, rgb(196, 22, 28), { coll = false, ombre = false, a = 0.45, nom = "Balise" })
end

-- Grue du port : son bras sert de pivot.
function Kit.grue(k: any, parent: Instance?, cf: CFrame, haut: number, bras: number)
	local m = Kit.dossier(k, "Grue", parent, true)
	local b = rgb(120, 84, 56)
	Kit.bloc(k, m, cf * CFrame.new(0, 5, 0), Vector3.new(18, 10, 18), M.Limestone, PIERRES[1], { tag = "Obstacle" })
	for _, s in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		Kit.barre(k, m, (cf * CFrame.new(s[1] * 7, 10, s[2] * 7)).Position, (cf * CFrame.new(s[1] * 2.4, haut, s[2] * 2.4)).Position, 2, M.Wood, b)
	end
	for i = 1, 3 do
		local y = 10 + (haut - 10) * i / 4
		Kit.bloc(k, m, cf * CFrame.new(0, y, 0), Vector3.new(15 - i * 2.6, 1.4, 15 - i * 2.6), M.WoodPlanks, b)
	end
	Kit.bloc(k, m, cf * CFrame.new(0, haut + 2, 0), Vector3.new(9, 6, 9), M.WoodPlanks, rgb(150, 104, 66))
	Kit.barre(k, m, (cf * CFrame.new(0, haut + 4, 14)).Position, (cf * CFrame.new(0, haut + 20, -bras)).Position, 3.4, M.Wood, b)
	Kit.barre(k, m, (cf * CFrame.new(0, haut + 24, 2)).Position, (cf * CFrame.new(0, haut + 20, -bras)).Position, 0.6, M.Metal, rgb(120, 116, 112))
	Kit.barre(k, m, (cf * CFrame.new(0, haut + 4, 0)).Position, (cf * CFrame.new(0, haut + 24, 2)).Position, 2, M.Wood, b)
	Kit.bloc(k, m, cf * CFrame.new(0, haut - 2, 14), Vector3.new(7, 8, 6), M.CorrodedMetal, rgb(116, 82, 62))
	Kit.barre(k, m, (cf * CFrame.new(0, haut + 19, -bras + 1)).Position, (cf * CFrame.new(0, haut - 18, -bras + 1)).Position, 0.5, M.Fabric, rgb(170, 146, 108), NU)
	Kit.bloc(k, m, cf * CFrame.new(0, haut - 22, -bras + 1) * CFrame.Angles(0, 0.4, 0), Vector3.new(8, 8, 8), M.WoodPlanks, rgb(160, 116, 74))
end

-- Moulin. Ses ailes tournent doucement.
function Kit.moulin(k: any, parent: Instance?, cf: CFrame, haut: number, aile: number)
	local m = Kit.dossier(k, "Moulin", parent, true)
	m:AddTag("Moulin")
	local d = haut * 0.4
	for i = 0, 3 do
		Kit.cyl(k, m, cf * CFrame.new(0, haut * (i + 0.5) / 4 - (if i == 0 then 5 else 0), 0), d * (1 - i * 0.11), haut / 4 + (if i == 0 then 10 else 0.4), M.Limestone, PIERRES[1 + i % 2], if i == 0 then { tag = "Obstacle" } else nil)
	end
	for i = 0, 3 do
		Kit.cyl(k, m, cf * CFrame.new(0, haut + 1.6 + i * 3.4, 0), d * 0.8 * (1 - i * 0.24), 3.6, M.ClayRoofTiles, TUILES[1])
	end
	Kit.cyl(k, m, cf * CFrame.new(0, haut * 0.5, 0), d * 1.2, 1.4, M.WoodPlanks, BOIS)
	local axe = cf * CFrame.new(0, haut - 3, -d * 0.36 - 5)
	Kit.cyl(k, m, axe * CFrame.new(0, 0, 3) * CFrame.Angles(rad(90), 0, 0), 4, 14, M.Wood, BOIS)
	local rotor = Kit.dossier(k, "Rotor", m, true)
	rotor:AddTag("Rotor")
	rotor:SetAttribute("Axe", axe)
	rotor:SetAttribute("Vitesse", 0.55)
	for i = 0, 3 do
		local r = axe * CFrame.Angles(0, 0, i * math.pi / 2 + 0.4)
		Kit.bloc(k, rotor, r * CFrame.new(0, aile / 2, 0), Vector3.new(1.6, aile, 1.6), M.Wood, BOIS)
		Kit.bloc(k, rotor, r * CFrame.new(3.6, aile * 0.58, 0.2), Vector3.new(6, aile * 0.78, 0.5), M.Fabric, rgb(232, 218, 188))
		for j = 1, 4 do
			Kit.bloc(k, rotor, r * CFrame.new(3.4, aile * (0.18 + j * 0.19), -0.3), Vector3.new(7, 0.6, 0.6), M.Wood, BOIS, NU)
		end
	end
end

-- Linge tendu entre deux points. Le vent l'agite côté client.
function Kit.linge(k: any, parent: Instance?, a: Vector3, b: Vector3)
	local h = k.h
	local m = Kit.dossier(k, "Linge", parent)
	Kit.barre(k, m, a, b, 0.2, M.Fabric, rgb(200, 188, 160), NU)
	local n = math.max(3, math.floor((b - a).Magnitude / 6))
	local tons = { rgb(236, 230, 214), rgb(176, 92, 72), rgb(92, 122, 140), rgb(214, 182, 112), rgb(222, 214, 200) }
	for i = 1, n - 1 do
		local p = a:Lerp(b, i / n)
		local base = CFrame.lookAt(p, b) * CFrame.Angles(0, rad(90), 0)
		Kit.bloc(k, m, base * CFrame.new(0, -2.1, 0), Vector3.new(3.4, 4, 0.15), M.Fabric, Maths.choisir(h, tons), { coll = false, ombre = false, tag = "Drap" })
	end
end

-- Emblème du jeu : un oiseau en plein vol dont la queue finit en grappin.
function Kit.embleme(k: any, parent: Instance?, cf: CFrame, t: number, c: Color3, m: Enum.Material?)
	local mat = m or M.Metal
	local function trait(x1: number, y1: number, x2: number, y2: number, ep: number)
		local a, b = Vector3.new(x1, y1, 0) * t, Vector3.new(x2, y2, 0) * t
		local d = b - a
		Kit.bloc(k, parent, cf * CFrame.new((a + b) / 2) * CFrame.Angles(0, 0, math.atan2(d.Y, d.X)), Vector3.new(d.Magnitude + ep * t * 0.6, ep * t, 0.05 * t), mat, c, NU)
	end
	for _, s in { -1, 1 } do -- ailes en faucille
		trait(0, 0.1, 0.22 * s, 0.2, 0.12)
		trait(0.22 * s, 0.2, 0.42 * s, 0.13, 0.085)
		trait(0.42 * s, 0.13, 0.56 * s, -0.06, 0.05)
		trait(0, -0.36, 0.1 * s, -0.44, 0.045) -- crochets du grappin
		trait(0.1 * s, -0.44, 0.13 * s, -0.35, 0.04)
	end
	trait(0, 0.28, 0, -0.08, 0.13)
	trait(0, 0.34, 0, 0.26, 0.07)
	trait(0, -0.08, 0, -0.42, 0.045)
end

function Kit.banniere(k: any, parent: Instance?, cf: CFrame, l: number, haut: number)
	local m = Kit.dossier(k, "Banniere", parent)
	Kit.bloc(k, m, cf * CFrame.new(0, -haut / 2, 0), Vector3.new(l, haut, 0.4), M.Fabric, rgb(26, 24, 26), { coll = false })
	Kit.bloc(k, m, cf * CFrame.new(0, -haut * 0.02, 0), Vector3.new(l + 2, 0.9, 0.9), M.Metal, rgb(120, 116, 112), NU)
	Kit.bloc(k, m, cf * CFrame.new(0, -haut * 0.93, -0.25), Vector3.new(l, haut * 0.03, 0.1), M.Fabric, rgb(176, 26, 32), NU)
	Kit.embleme(k, m, cf * CFrame.new(0, -haut * 0.45, -0.3), l * 0.72, rgb(222, 218, 210), M.Fabric)
end

return Kit
