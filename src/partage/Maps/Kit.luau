--!strict
-- Kit de pièces réutilisées pour construire les maps. Sert à la fabrication du fichier de jeu,
-- pas pendant la partie : les maps sont déjà rangées dans ServerStorage > Maps.
local Maths = require(script.Parent.Parent.Commun.Maths)
local Palettes = require(script.Parent.Parent.Commun.Palettes)
local PiecesDecor = require(script.Parent.Parent.Commun.PiecesDecor)
local Masses = require(script.Parent.Masses)

local Kit = {}
Kit.__index = Kit
local M = Enum.Material
local rgb = Color3.fromRGB
local rad = math.rad

export type Options = { coll: boolean?, req: boolean?, ombre: boolean?, a: number?, nom: string?, tag: string?, reflet: number? }

function Kit.nouveau(nom: string, graine: number)
	local modele = Instance.new("Model")
	modele.Name = nom
	return setmetatable({ racine = modele, h = Maths.hasard(graine), nombre = 0, vie = {} :: { [string]: { any } }, mur = nil }, Kit)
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

-- Coin de toit à quatre pans : le sommet est à droite devant.
function Kit.cornier(k: any, parent: Instance?, cf: CFrame, t: Vector3, m: Enum.Material, c: Color3, o: Options?): BasePart
	local p = Instance.new("CornerWedgePart")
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

-- MODÈLES DU DÉCOR ------------------------------------------------------------------------------------
-- Pose un modèle (maison, arbre, tonneau…) : ici les volumes simples, qui servent de murs, d'accroches et de vue de loin.
-- Les détails (tuiles, volets, poutres, feuilles) sont ajoutés chez chaque joueur par client/Details, seulement de près.
-- o : { t = palette, k = taille, persistant = vrai si le modèle doit rester visible de partout, plein = vrai si les petits objets arrêtent le joueur }
function Kit.modele(k: any, parent: Instance?, cf: CFrame, nom: string, o: any?): Model
	local q = o or {}
	local fiche = PiecesDecor[nom]
	if not fiche then
		error("modèle inconnu : " .. nom)
	end
	local t: number, e: number = q.t or 1, q.k or 1
	local famille = fiche.famille
	local m = Kit.dossier(k, q.nom or nom, parent, q.persistant)
	m:SetAttribute("D", nom)
	m:SetAttribute("C", cf)
	if t ~= 1 then
		m:SetAttribute("T", t)
	end
	if e ~= 1 then
		m:SetAttribute("E", e)
	end
	m:AddTag("Detail")
	local ouverte = false
	for _, x in (Masses[nom] or {}) :: { { any } } do
		local role = x[9]
		local leger = role == "Loin" or role == "Eau"
		local arret = x[10] == 1 or role == "Socle"
		local solide = if famille == "objet" then arret or q.plein == true else not leger
		local couleur, matiere = Palettes.ton(fiche, x[8], t, k.mur)
		local options: Options = {
			coll = solide, req = solide or (famille == "nature" and nom == "peuplier"), ombre = famille ~= "objet" or arret,
			nom = role, tag = if arret and solide then "Obstacle" else nil,
		}
		if role == "Invisible" then
			options.a, options.ombre = 1, false
		elseif role == "Eau" then
			options.a = 0.25
		end
		local ici = cf * CFrame.new(x[2] * e, x[3] * e, x[4] * e)
		if x[11] then
			ici *= CFrame.fromEulerAnglesYXZ(x[11], x[12], x[13])
		end
		local taille = Vector3.new(x[5], x[6], x[7]) * e
		if x[1] == "coin" then
			Kit.coin(k, m, ici, taille, matiere, couleur, options)
		elseif x[1] == "cornier" then
			Kit.cornier(k, m, ici, taille, matiere, couleur, options)
		elseif x[1] == "cyl" then
			Kit.cyl(k, m, ici, taille.X, taille.Y, matiere, couleur, options)
		elseif x[1] == "boule" then
			Kit.boule(k, m, ici, taille, matiere, couleur, options)
		else
			Kit.bloc(k, m, ici, taille, matiere, couleur, options)
		end
		ouverte = ouverte or role == "Mur"
	end
	-- Une maison ordinaire s'écroule quand un géant la touche ; les grands bâtiments ouverts restent debout.
	if famille == "maison" and not ouverte then
		m:AddTag("Maison")
	end
	return m
end
-- Un détail sans volume : panneau de mur, fissure, mousse, chaîne, torche. `s` : étirement ; `n` : nombre d'étages.
function Kit.detail(k: any, parent: Instance?, cf: CFrame, nom: string, t: number?, s: Vector3?, n: number?): Model
	local m = Kit.dossier(k, nom, parent)
	m:SetAttribute("D", nom)
	m:SetAttribute("C", cf)
	if t and t ~= 1 then
		m:SetAttribute("T", t)
	end
	if s then
		m:SetAttribute("S", s)
	end
	if n then
		m:SetAttribute("N", n)
	end
	m:AddTag("Detail")
	return m
end
-- Largeur et profondeur d'une maison au sol.
function Kit.emprise(nom: string): (number, number)
	for _, x in Masses[nom] do
		if x[9] == "Socle" then
			return x[5], x[7]
		end
	end
	local f = PiecesDecor[nom]
	return f.haut[1] - f.bas[1], f.haut[3] - f.bas[3]
end

-- LA VIE ------------------------------------------------------------------------------------------------
-- Où marchent les habitants, où se tiennent les marchands, les gardes et les animaux. Lu par client/Habitants.
function Kit.noter(k: any, quoi: string, ...: number)
	local l = k.vie[quoi] or {}
	k.vie[quoi] = l
	for _, x in { ... } do
		table.insert(l, math.floor(x * 10 + 0.5) / 10)
	end
end
-- À appeler à la fin d'une map : range toutes ces places dans un texte.
function Kit.ranger(k: any): Model
	local lignes = {}
	for quoi, l in k.vie do
		table.insert(lignes, quoi .. ":" .. table.concat(l, ","))
	end
	table.sort(lignes)
	local v = Instance.new("StringValue")
	v.Name = "Vie"
	v.Value = table.concat(lignes, ";")
	v.Parent = k.racine
	return k.racine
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
Kit.PIERRES, Kit.BOIS, Kit.TUILES = PIERRES, BOIS, TUILES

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

-- Point de ravitaillement : râtelier de bonbonnes et de lames, lanterne et drapeau rouge qui se voit de loin.
function Kit.caisse(k: any, parent: Instance?, pos: Vector3, angle: number?)
	local m = Kit.dossier(k, "Caisse", parent)
	local cf = CFrame.new(pos) * CFrame.Angles(0, angle or 0, 0)
	Kit.modele(k, m, cf, "ravitaillement")
	Kit.bloc(k, m, cf * CFrame.new(0, 1.8, 0), Vector3.new(9, 3.6, 4), M.WoodPlanks, rgb(140, 98, 60), { tag = "Ravitaillement", nom = "Caisse", a = 1, ombre = false })
	Kit.drapeau(k, m, (cf * CFrame.new(4.9, 0, 2.6)).Position, 17, 6, 4, rgb(186, 32, 34), true)
	Kit.bloc(k, m, cf * CFrame.new(0, 20, 0), Vector3.new(0.5, 26, 0.5), M.Neon, rgb(196, 22, 28), { coll = false, ombre = false, a = 0.6, nom = "Balise" })
end

-- Bannière pendue à un mât par une traverse : elle tombe tout droit, il n'y a pas de vent dans le jeu.
function Kit.drapeau(k: any, parent: Instance?, pied: Vector3, haut: number, l: number, l2: number, c: Color3, sansMat: boolean?)
	if not sansMat then
		Kit.cyl(k, parent, CFrame.new(pied + Vector3.new(0, haut / 2, 0)), 0.7, haut, M.Wood, rgb(92, 70, 52), { nom = "MatDrapeau" })
	end
	local large, long = l * 0.62, l2 * 1.5
	Kit.bloc(k, parent, CFrame.new(pied + Vector3.new(large / 2 + 0.2, haut - 0.4, 0)), Vector3.new(large + 1, 0.3, 0.3), M.Wood, rgb(92, 70, 52), NU)
	Kit.bloc(k, parent, CFrame.new(pied + Vector3.new(large / 2 + 0.5, haut - long / 2 - 0.5, 0)), Vector3.new(large, long, 0.2), M.Fabric, c, { coll = false, ombre = false, nom = "Drapeau" })
end

-- Torche : la flamme est à la place exacte du bol. Le mur est derrière, vers +Z.
function Kit.torche(k: any, parent: Instance?, cf: CFrame)
	Kit.detail(k, parent, cf, "torche")
	Kit.bloc(k, parent, cf * CFrame.new(0, 4, -1.4), Vector3.new(0.9, 0.9, 0.9), M.Neon, rgb(255, 160, 72), { coll = false, ombre = false, tag = "Torche", nom = "Flamme" })
end

-- Barque amarrée : elle se balance doucement sur l'eau.
function Kit.barque(k: any, cf: CFrame)
	Kit.modele(k, nil, cf, "barque"):AddTag("Barque")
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

-- Linge tendu entre deux points. Il ne bouge pas.
function Kit.linge(k: any, parent: Instance?, a: Vector3, b: Vector3)
	local h = k.h
	local m = Kit.dossier(k, "Linge", parent)
	Kit.barre(k, m, a, b, 0.2, M.Fabric, rgb(200, 188, 160), NU)
	local n = math.max(3, math.floor((b - a).Magnitude / 6))
	local tons = { rgb(236, 230, 214), rgb(176, 92, 72), rgb(92, 122, 140), rgb(214, 182, 112), rgb(222, 214, 200) }
	for i = 1, n - 1 do
		local p = a:Lerp(b, i / n)
		local base = CFrame.lookAt(p, b) * CFrame.Angles(0, rad(90), 0)
		Kit.bloc(k, m, base * CFrame.new(0, -2.1, 0), Vector3.new(3.4, 4, 0.15), M.Fabric, Maths.choisir(h, tons), { coll = false, ombre = false })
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
