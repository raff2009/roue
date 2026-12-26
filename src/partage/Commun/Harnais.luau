--!strict
-- L'équipement tridimensionnel, discret : de fines sangles de cuir plaquées sur le corps, un petit mécanisme au bas du dos
-- (hélice, deux bobines, deux lanceurs de câble), deux petits boîtiers de métal sur les cuisses avec leur bonbonne,
-- de longues lames de métal à pointe, des poignées à gâchette, et des lances sur les avant-bras quand on les choisit.
-- Ce fichier pose les pièces ; client/Parures les remplace par les modèles fournis, client/Equipement les fait vivre.
local Harnais = {}
local M = Enum.Material
local rgb = Color3.fromRGB
local V = Vector3.new
local A = CFrame.Angles
local PI = math.pi

export type Apparence = { lame: Color3, lame2: Color3, fil: Color3, metal: Color3, sombre: Color3, clair: Color3, cuir: Color3, laiton: Color3, matiere: Enum.Material?, lueur: Color3? }
-- L'apparence d'origine. Une apparence de la boutique remplace seulement les couleurs qu'elle donne.
Harnais.Origine = {
	lame = rgb(202, 208, 216), lame2 = rgb(160, 168, 178), fil = rgb(238, 243, 250), metal = rgb(112, 116, 122), sombre = rgb(38, 39, 43), clair = rgb(188, 192, 198),
	cuir = rgb(98, 61, 37), laiton = rgb(168, 126, 66), matiere = nil, lueur = nil,
} :: Apparence
function Harnais.apparence(skin: { [string]: any }?): Apparence
	local a = table.clone(Harnais.Origine)
	for cle, v in (skin or {}) :: { [string]: any } do
		(a :: any)[cle] = v
	end
	return a
end
Harnais.Segments = 7 -- segments d'une lame
Harnais.Prise = CFrame.new(0, -0.12, -0.1) * A(math.rad(-90), 0, 0) -- la poignée dans la main, lame vers +Y
Harnais.Casse = 3 -- segments qui restent sur une lame cassée
Harnais.Lame = { depart = 0.74, segment = 0.55, large = 0.24, pointe = 0.55 } -- où commence la lame, longueur d'un segment, largeur, longueur de la pointe (studs)

local function poser(p: BasePart, m: Instance, sur: BasePart, cf: CFrame, t: Vector3, mat: Enum.Material, c: Color3): BasePart
	p.Size = t
	p.Material = mat
	p.Color = c
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	p.CastShadow = t.Magnitude > 1.3
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CFrame = sur.CFrame * cf
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0 = sur, p, cf
	w.Parent = p
	p.Parent = m
	return p
end
-- Bloc, cylindre (axe X), boule ou coin.
local function piece(m: Instance, sur: BasePart, cf: CFrame, t: Vector3, mat: Enum.Material, c: Color3, forme: string?): BasePart
	if forme == "coin" then
		return poser(Instance.new("WedgePart"), m, sur, cf, t, mat, c)
	end
	local q = Instance.new("Part")
	if forme == "cyl" then
		q.Shape = Enum.PartType.Cylinder
	elseif forme == "boule" then
		q.Shape = Enum.PartType.Ball
	end
	return poser(q, m, sur, cf, t, mat, c)
end
local function attache(p: BasePart, nom: string, cf: CFrame?): Attachment
	local a = Instance.new("Attachment")
	a.Name = nom
	a.CFrame = cf or CFrame.identity
	a.Parent = p
	return a
end
local COUCHE = A(0, PI / 2, 0) -- couche un cylindre le long de Z

-- Une lance : pointe, corps, propulseur, ailettes. Le long de -Z. Sert aussi à la lance en vol.
function Harnais.lance(m: Instance, sur: BasePart, cf: CFrame, a: Apparence): BasePart
	local corps = piece(m, sur, cf * COUCHE, V(2.5, 0.34, 0.34), M.Metal, a.metal, "cyl")
	corps.Name = "Corps"
	for i = -1, 1 do
		piece(m, sur, cf * CFrame.new(0, 0, i * 0.8) * COUCHE, V(0.12, 0.42, 0.42), M.Metal, if i == 0 then a.laiton else a.sombre, "cyl")
	end
	piece(m, sur, cf * CFrame.new(0, 0, -1.55) * COUCHE, V(0.7, 0.46, 0.46), M.Metal, a.sombre, "cyl") -- charge
	piece(m, sur, cf * CFrame.new(0, 0, -2.02) * COUCHE, V(0.3, 0.32, 0.32), M.Metal, a.laiton, "cyl")
	piece(m, sur, cf * CFrame.new(0, 0, -2.75) * COUCHE, V(1.2, 0.16, 0.16), M.Metal, a.clair, "cyl")
	for i = 0, 1 do
		piece(m, sur, cf * CFrame.new(0, 0, -3.5) * A(0, 0, i * PI / 2) * A(-PI / 2, 0, 0) * CFrame.new(0, 0, 0), V(0.05, 0.6, 0.24), M.Metal, a.fil, "coin")
	end
	local tuyere = piece(m, sur, cf * CFrame.new(0, 0, 1.42) * COUCHE, V(0.44, 0.44, 0.44), M.Metal, a.sombre, "cyl")
	tuyere.Name = "Tuyere"
	attache(tuyere, "Feu", A(0, 0, -PI / 2))
	for i = 0, 3 do
		piece(m, sur, cf * A(0, 0, i * PI / 2 + PI / 4) * CFrame.new(0, 0.32, 1.2), V(0.05, 0.4, 0.5), M.Metal, a.metal)
	end
	return corps
end

-- Une longue lame à segments, le long de Y, avec sa pointe.
function Harnais.lame(lame: Instance, main: BasePart, g: CFrame, a: Apparence)
	local MLAME = a.matiere or M.Metal
	local d = Harnais.Lame
	for i = 1, Harnais.Segments do
		local y = d.depart + (i - 0.5) * d.segment
		local seg = piece(lame, main, g * CFrame.new(0, y, 0.02), V(0.05, d.segment - 0.015, d.large * 0.72), MLAME, if i % 2 == 1 then a.lame else a.lame2)
		seg.Name = "Segment" .. i
		seg.Reflectance = 0.12
		local fil = piece(lame, main, g * CFrame.new(0, y, -d.large * 0.4), V(0.02, d.segment - 0.015, d.large * 0.3), MLAME, a.fil)
		fil.Name = "Fil" .. i
		fil.Reflectance = 0.2
		-- Traces d'usure, cachées au départ
		local ray = piece(lame, main, g * CFrame.new(0, y + 0.04, 0.02) * A(0.9 + i * 0.7, 0, 0), V(0.056, 0.2, 0.025), M.Metal, a.sombre)
		ray.Name = "Rayure" .. i
		ray.Transparency = 1
	end
	local haut = d.depart + Harnais.Segments * d.segment
	local pointe = piece(lame, main, g * CFrame.new(0, haut + d.pointe / 2, -d.large * 0.08), V(0.045, d.pointe, d.large), MLAME, a.fil, "coin")
	pointe.Name = "Bout"
	attache(pointe, "Base", CFrame.new(0, -d.pointe / 2 - Harnais.Segments * d.segment, 0))
	attache(pointe, "Pointe", CFrame.new(0, d.pointe / 2, 0))
	if a.lueur then
		local lum = Instance.new("PointLight")
		lum.Color, lum.Range, lum.Brightness, lum.Shadows = a.lueur, 7, 0.8, false
		lum.Parent = pointe
	end
end

-- Le petit mécanisme au bas du dos : hélice, bobines et lanceurs.
function Harnais.mecanisme(m: Instance, bas: BasePart, a: Apparence)
	local l, p = bas.Size.X, bas.Size.Z
	local dos = CFrame.new(0, 0.16, p / 2 + 0.2)
	piece(m, bas, dos, V(0.52, 0.42, 0.26), M.Metal, a.sombre)
	piece(m, bas, dos * CFrame.new(0, 0, 0.15) * COUCHE, V(0.12, 0.38, 0.38), M.Metal, a.metal, "cyl")
	local turbine = piece(m, bas, dos * CFrame.new(0, 0, 0.24) * COUCHE, V(0.08, 0.12, 0.12), M.Metal, a.clair, "cyl")
	turbine.Name = "Turbine"
	for i = 0, 3 do
		piece(m, turbine, A(i * PI / 2, 0, 0) * CFrame.new(0, 0.1, 0) * A(0, 0.6, 0), V(0.03, 0.14, 0.07), M.Metal, a.clair)
	end
	for _, s in { -1, 1 } do
		local cote = if s == 1 then "D" else "G"
		local t = dos * CFrame.new(s * 0.46, 0, 0.02) * A(0, s * 0.35, 0)
		piece(m, bas, t * COUCHE, V(0.2, 0.5, 0.5), M.Metal, a.sombre, "cyl")
		-- La bobine tourne quand le câble file ou s'enroule.
		local bobine = piece(m, bas, t * CFrame.new(0, 0, 0.13) * COUCHE, V(0.06, 0.4, 0.4), M.Metal, a.metal, "cyl")
		bobine.Name = "Bobine" .. cote
		piece(m, bobine, CFrame.new(-0.03, 0, 0), V(0.06, 0.13, 0.13), M.Metal, a.laiton, "cyl")
		for i = 0, 3 do
			piece(m, bobine, A(i * PI / 2, 0, 0) * CFrame.new(-0.03, 0.13, 0), V(0.03, 0.12, 0.04), M.Metal, a.clair)
		end
		-- Lanceur de câble, sur la hanche
		local x = s * (l / 2 + 0.07)
		piece(m, bas, CFrame.new(x, 0.1, -0.02), V(0.13, 0.18, 0.34), M.Metal, a.sombre)
		local bec = piece(m, bas, CFrame.new(x, 0.11, -0.26) * COUCHE, V(0.2, 0.13, 0.13), M.Metal, a.laiton, "cyl")
		bec.Name = "Bec" .. cote
		attache(bec, "Cable", CFrame.new(-0.12, 0, 0))
		local crochet = piece(m, bas, CFrame.new(x, 0.11, -0.4) * A(-PI / 2, 0, 0), V(0.05, 0.12, 0.06), M.Metal, a.fil, "coin")
		crochet.Name = "Grappin" .. cote
	end
end

-------------------------------------------------------------- Les sangles : de très fins rubans de cuir plaqués sur la vraie forme du corps
local sonde = RaycastParams.new()
sonde.FilterType = Enum.RaycastFilterType.Include
-- Le point du corps touché en venant du dehors, dans le repère de la pièce. `n` : le côté d'où l'on vient.
local function surface(sur: BasePart, p: Vector3, n: Vector3): Vector3
	local monde = sur:FindFirstAncestorWhichIsA("WorldRoot")
	if monde then
		sonde.FilterDescendantsInstances = { sur }
		local de = sur.CFrame * (p + n * 0.6)
		local r = monde:Raycast(de, sur.CFrame:VectorToWorldSpace(-n) * (0.6 + sur.Size.Magnitude * 0.3), sonde)
		if r then
			return sur.CFrame:PointToObjectSpace(r.Position)
		end
	end
	return p
end
-- Relie des points { place, normale } par de petits rubans.
local function ruban(m: Instance, sur: BasePart, points: { { Vector3 } }, large: number, couleur: Color3, ferme: boolean?)
	local q: { Vector3 } = {}
	for i, x in points do
		q[i] = surface(sur, x[1], x[2].Unit)
	end
	local n = #q
	for i = 1, if ferme then n else n - 1 do
		local j = i % n + 1
		local a, b = q[i], q[j]
		local d = b - a
		if d.Magnitude > 0.02 then
			local dir = d.Unit
			local n0 = points[i][2].Unit + points[j][2].Unit
			local dehors = n0 - dir * n0:Dot(dir)
			dehors = if dehors.Magnitude > 0.01 then dehors.Unit else V(0, 0, 1)
			piece(m, sur, CFrame.fromMatrix((a + b) / 2 + dehors * 0.012, dir, dehors:Cross(dir), dehors), V(d.Magnitude + 0.02, large, 0.035), M.Leather, couleur)
		end
	end
end
-- Un tour complet autour de l'axe vertical, à la hauteur y (-0,5 à 0,5).
local function ceinture(m: Instance, sur: BasePart, y: number, large: number, couleur: Color3)
	local x, z, h = sur.Size.X / 2, sur.Size.Z / 2, sur.Size.Y * y
	local points: { { Vector3 } } = {}
	for i = 0, 3 do
		-- Quatre faces, trois points chacune : le ruban suit aussi bien un corps carré qu'un corps arrondi.
		local n = A(0, -i * PI / 2, 0) * V(0, 0, -1)
		local t = A(0, -i * PI / 2, 0) * V(1, 0, 0)
		local loin, long = if i % 2 == 0 then z else x, if i % 2 == 0 then x else z
		for j = -1, 1 do
			table.insert(points, { n * loin + t * (j * long * 0.8) + V(0, h, 0), n + t * (j * 0.5) })
		end
	end
	ruban(m, sur, points, large, couleur, true)
end

-- La place d'un boîtier contre la cuisse. s = 1 à droite, -1 à gauche. Le modèle fourni se pose au même endroit (client/Parures).
function Harnais.boitier(cuisse: BasePart, s: number): CFrame
	return CFrame.new(s * (cuisse.Size.X / 2 + 0.13), cuisse.Size.Y * 0.1, 0.16) * A(math.rad(14), 0, 0)
end

-- Équipe un personnage R15. `skin` : couleurs qui remplacent celles d'origine.
function Harnais.equiper(perso: Model, skin: { [string]: any }?): Model?
	local bas = perso:FindFirstChild("LowerTorso") :: BasePart?
	local haut = perso:FindFirstChild("UpperTorso") :: BasePart?
	if not bas or not haut then
		return nil -- vieux personnage R6 : le jeu marche, mais sans l'équipement visible
	end
	local ancien = perso:FindFirstChild("Equipement")
	if ancien then
		ancien:Destroy()
	end
	local a = Harnais.apparence(skin)
	local MLAME = a.matiere or M.Metal
	local m = Instance.new("Model")
	m.Name = "Equipement"
	m:SetAttribute("Lueur", a.lueur) -- couleur de la traînée des lames
	local p, h, e = bas.Size.Z, haut.Size.Y, haut.Size.Z
	-- Un soldat des menus n'est pas dans la map : on le pose un instant dans un petit monde à part, pour mesurer la forme de son corps.
	local parent, essai = perso.Parent, nil :: WorldModel?
	local touchables: { BasePart } = {}
	if not perso:FindFirstAncestorWhichIsA("WorldRoot") then
		local w = Instance.new("WorldModel")
		for _, q in perso:GetChildren() do
			if q:IsA("BasePart") and not q.CanQuery then
				q.CanQuery = true
				table.insert(touchables, q)
			end
		end
		perso.Parent = w
		essai = w
	end

	-------------------------------------------------------------- Harnais de cuir : très fin
	ceinture(m, bas, 0.2, 0.13, a.cuir)
	piece(m, bas, CFrame.new(surface(bas, V(0, bas.Size.Y * 0.2, -p / 2), V(0, 0, -1)) - V(0, 0, 0.03)), V(0.19, 0.16, 0.05), M.Metal, a.laiton)
	ceinture(m, haut, 0.1, 0.09, a.cuir)
	piece(m, haut, CFrame.new(surface(haut, V(0, h * 0.1, -e / 2), V(0, 0, -1)) - V(0, 0, 0.03)), V(0.12, 0.12, 0.05), M.Metal, a.laiton)
	for _, s in { -1, 1 } do
		-- Une bretelle : du ventre à l'épaule, puis en croix dans le dos.
		local x = s * haut.Size.X * 0.27
		ruban(m, haut, {
			{ V(x * 0.8, -h * 0.5, -e / 2), V(0, 0, -1) }, { V(x, h * 0.1, -e / 2), V(0, 0, -1) }, { V(x * 1.08, h * 0.4, -e / 2), V(0, 0.4, -1) }, { V(x * 1.08, h / 2, -e * 0.2), V(0, 1, -0.4) },
			{ V(x * 1.04, h / 2, e * 0.2), V(0, 1, 0.4) }, { V(x, h * 0.4, e / 2), V(0, 0.4, 1) }, { V(0, -h * 0.02, e / 2), V(0, 0, 1) }, { V(-x, -h * 0.48, e / 2), V(0, 0, 1) },
		}, 0.085, a.cuir)
		piece(m, haut, CFrame.new(surface(haut, V(x, h * 0.24, -e / 2), V(0, 0, -1)) - V(0, 0, 0.03)), V(0.11, 0.08, 0.04), M.Metal, a.clair)
	end
	for _, c in { "Left", "Right" } do
		local cuisse, tibia = perso:FindFirstChild(c .. "UpperLeg") :: BasePart?, perso:FindFirstChild(c .. "LowerLeg") :: BasePart?
		if cuisse then
			ceinture(m, cuisse, 0.05, 0.085, a.cuir)
		end
		if tibia then
			ceinture(m, tibia, 0.12, 0.07, a.cuir)
		end
	end

	-- Chaque pièce porte le nom de son groupe : un skin remplace un groupe entier (voir client/Parures).
	local function grouper(nom: string)
		for _, q in m:GetChildren() do
			if not q:GetAttribute("Groupe") then
				q:SetAttribute("Groupe", nom)
			end
		end
	end
	grouper("harnais")
	Harnais.mecanisme(m, bas, a)
	grouper("mecanisme")

	-------------------------------------------------------------- Boîtiers des lames, bonbonnes, tuyaux
	for _, s in { -1, 1 } do
		local cote = if s == 1 then "D" else "G"
		local cuisse = perso:FindFirstChild(if s == 1 then "RightUpperLeg" else "LeftUpperLeg") :: BasePart?
		if cuisse then
			local b = Harnais.boitier(cuisse, s)
			piece(m, cuisse, b, V(0.2, 0.32, 1.4), M.Metal, a.metal)
			for i = -1, 1, 2 do
				piece(m, cuisse, b * CFrame.new(0, 0, i * 0.45), V(0.23, 0.35, 0.08), M.Leather, a.cuir)
			end
			-- Les vraies paires de rechange dépassent du boîtier.
			for i = 1, 3 do
				local r = piece(m, cuisse, b * CFrame.new(-0.11 + i * 0.055, -0.02, 0.76), V(0.025, 0.17, 0.18), MLAME, a.lame2)
				r.Name = "Rechange" .. cote .. i
			end
			-- Bonbonne avec sa valve, reliée au dos par un tuyau
			local bonbonne = piece(m, cuisse, b * CFrame.new(0, 0.26, 0.05) * COUCHE, V(1, 0.2, 0.2), M.Metal, a.clair, "cyl")
			bonbonne.Name = "Bonbonne" .. cote
			local valve = piece(m, cuisse, b * CFrame.new(0, 0.26, -0.52) * COUCHE, V(0.14, 0.09, 0.09), M.Metal, a.laiton, "cyl")
			valve.Name = "ValveGaz" .. cote
			local gaz = piece(m, cuisse, b * CFrame.new(0, 0.26, 0.6), V(0.09, 0.09, 0.07), M.Metal, a.sombre)
			gaz.Name = "Gaz" .. cote
			attache(gaz, "Jet", A(math.rad(-90), 0, 0))
			local a0, a1 = attache(valve, "Tuyau"), attache(bas, "Tuyau" .. cote, CFrame.new(s * 0.26, 0.26, p / 2 + 0.16))
			local tuyau = Instance.new("Beam")
			tuyau.Name = "Tuyau"
			tuyau.Attachment0, tuyau.Attachment1 = a0, a1
			tuyau.Width0, tuyau.Width1 = 0.07, 0.07
			tuyau.Color = ColorSequence.new(rgb(46, 32, 24))
			tuyau.FaceCamera = true
			tuyau.Segments = 8
			tuyau.CurveSize0, tuyau.CurveSize1 = -0.3, 0.3
			tuyau.LightInfluence = 1
			tuyau.Parent = valve
			grouper("fourreau" .. cote)
		end

		-------------------------------------------------------------- Poignée à gâchettes et lame à segments
		local main = perso:FindFirstChild(if s == 1 then "RightHand" else "LeftHand") :: BasePart?
		if main then
			local g = Harnais.Prise
			local poignee = Instance.new("Model")
			poignee.Name = "Poignee" .. cote
			poignee.Parent = m
			piece(poignee, main, g, V(0.2, 0.78, 0.24), M.Leather, a.cuir)
			piece(poignee, main, g * CFrame.new(0, 0.5, 0), V(0.2, 0.26, 0.36), M.Metal, a.metal)
			piece(poignee, main, g * CFrame.new(0, 0.68, 0), V(0.12, 0.14, 0.3), M.Metal, a.sombre)
			for i = 0, 1 do -- deux gâchettes : câble et gaz
				local q = piece(poignee, main, g * CFrame.new(0, 0.2 - i * 0.22, -0.18) * A(0.3, 0, 0), V(0.06, 0.16, 0.05), M.Metal, a.clair)
				q.Name = "Gachette" .. (i + 1)
			end
			piece(poignee, main, g * CFrame.new(0, -0.42, -0.02), V(0.21, 0.1, 0.28), M.Metal, a.metal)
			local lame = Instance.new("Model")
			lame.Name = "Lame" .. cote
			lame.Parent = m
			Harnais.lame(lame, main, g, a)
			grouper("lames")
		end

		-------------------------------------------------------------- Lance sur l'avant-bras
		local av = perso:FindFirstChild(if s == 1 then "RightLowerArm" else "LeftLowerArm") :: BasePart?
		if av then
			local support = Instance.new("Model")
			support.Name = "Support" .. cote
			support.Parent = m
			for i = -1, 1, 2 do
				ceinture(support, av, i * 0.26, 0.1, a.cuir)
			end
			piece(support, av, CFrame.new(s * (av.Size.X / 2 + 0.1), 0, 0), V(0.12, av.Size.Y * 0.8, 0.26), M.Metal, a.sombre)
			local lance = Instance.new("Model")
			lance.Name = "Lance" .. cote
			lance.Parent = m
			-- Le bras pend le long de Y : la lance pointe vers la main.
			Harnais.lance(lance, av, CFrame.new(s * (av.Size.X / 2 + 0.34), -0.1, 0) * A(math.rad(-90), 0, 0), a)
		end
	end

	-------------------------------------------------------------- Bracelet gauche avec la petite valve du sérum
	local bras = perso:FindFirstChild("LeftLowerArm") :: BasePart?
	if bras then
		ceinture(m, bras, -0.12, 0.12, a.cuir)
		local valve = piece(m, bras, CFrame.new(surface(bras, V(0, -bras.Size.Y * 0.12, -bras.Size.Z / 2), V(0, 0, -1)) - V(0, 0, 0.05)) * COUCHE, V(0.08, 0.15, 0.15), M.Metal, a.laiton, "cyl")
		valve.Name = "Valve"
	end

	-- Au départ, les lances sont rangées : on tient les lames.
	for _, n in { "LanceG", "LanceD", "SupportG", "SupportD" } do
		local o = m:FindFirstChild(n)
		if o then
			for _, q in o:GetDescendants() do
				if q:IsA("BasePart") then
					q.Transparency = 1
				end
			end
		end
	end
	if essai then
		perso.Parent = parent
		essai:Destroy()
		for _, q in touchables do
			q.CanQuery = false
		end
	end
	m.Parent = perso
	return m
end

return Harnais
