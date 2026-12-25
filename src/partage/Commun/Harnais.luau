--!strict
-- L'équipement tridimensionnel, d'après la photo fournie : harnais de cuir, mécanisme au bas du dos
-- (hélice, deux bobines, deux lanceurs de câble), deux longs fourreaux de métal avec leur bonbonne,
-- lames fines à segments, poignées à gâchette, lances sur les avant-bras et gantelet du sérum.
-- Ce fichier pose les pièces ; client/Equipement les fait vivre (bobines, gâchettes, lames usées...).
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
	cuir = rgb(88, 57, 38), laiton = rgb(158, 122, 70), matiere = nil, lueur = nil,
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

-- Une lame à segments, le long de Y.
function Harnais.lame(lame: Instance, main: BasePart, g: CFrame, a: Apparence)
	local MLAME = a.matiere or M.Metal
	for i = 1, Harnais.Segments do
		local y = 0.98 + (i - 1) * 0.6
		local seg = piece(lame, main, g * CFrame.new(0, y, 0.02), V(0.055, 0.585, 0.28), MLAME, if i % 2 == 1 then a.lame else a.lame2)
		seg.Name = "Segment" .. i
		seg.Reflectance = 0.12
		local fil = piece(lame, main, g * CFrame.new(0, y, -0.16), V(0.022, 0.585, 0.1), MLAME, a.fil)
		fil.Name = "Fil" .. i
		fil.Reflectance = 0.2
		-- Traces d'usure, cachées au départ
		local ray = piece(lame, main, g * CFrame.new(0, y + 0.04, 0.02) * A(0.9 + i * 0.7, 0, 0), V(0.062, 0.34, 0.03), M.Metal, a.sombre)
		ray.Name = "Rayure" .. i
		ray.Transparency = 1
	end
	local bout = g * CFrame.new(0, 0.98 + Harnais.Segments * 0.6 - 0.06, -0.02)
	local pointe = piece(lame, main, bout, V(0.055, 0.48, 0.36), MLAME, a.fil, "coin")
	pointe.Name = "Bout"
	attache(pointe, "Base", CFrame.new(0, -Harnais.Segments * 0.6, 0))
	attache(pointe, "Pointe", CFrame.new(0, 0.24, 0))
	if a.lueur then
		local lum = Instance.new("PointLight")
		lum.Color, lum.Range, lum.Brightness, lum.Shadows = a.lueur, 7, 0.8, false
		lum.Parent = pointe
	end
end

-- Le mécanisme au bas du dos : hélice, bobines et lanceurs. Sert aussi aux images de la boutique.
function Harnais.mecanisme(m: Instance, bas: BasePart, a: Apparence)
	local l, p = bas.Size.X, bas.Size.Z
	local dos = CFrame.new(0, 0.12, p / 2 + 0.4)
	piece(m, bas, dos, V(0.95, 0.78, 0.48), M.Metal, a.sombre)
	piece(m, bas, dos * CFrame.new(0, 0.43, 0), V(0.7, 0.1, 0.36), M.Metal, a.metal)
	for i = 0, 3 do -- vis
		piece(m, bas, dos * CFrame.new((if i % 2 == 0 then -1 else 1) * 0.4, (if i < 2 then -1 else 1) * 0.31, 0.25), V(0.08, 0.08, 0.05), M.Metal, a.clair)
	end
	piece(m, bas, dos * CFrame.new(0, 0, 0.29) * COUCHE, V(0.26, 0.72, 0.72), M.Metal, a.metal, "cyl")
	local turbine = piece(m, bas, dos * CFrame.new(0, 0, 0.46) * COUCHE, V(0.14, 0.2, 0.2), M.Metal, a.clair, "cyl")
	turbine.Name = "Turbine"
	for i = 0, 3 do
		piece(m, turbine, A(i * PI / 2, 0, 0) * CFrame.new(0, 0.2, 0) * A(0, 0.6, 0), V(0.05, 0.26, 0.13), M.Metal, a.clair)
	end
	for _, s in { -1, 1 } do
		local cote = if s == 1 then "D" else "G"
		local t = dos * CFrame.new(s * 0.84, -0.04, 0.04) * A(0, s * 0.35, 0)
		piece(m, bas, t * COUCHE, V(0.4, 0.94, 0.94), M.Metal, a.sombre, "cyl")
		piece(m, bas, t * CFrame.new(0, 0, 0.2) * COUCHE, V(0.08, 1, 1), M.Metal, a.metal, "cyl")
		-- La bobine tourne quand le câble file ou s'enroule.
		local bobine = piece(m, bas, t * CFrame.new(0, 0, 0.26) * COUCHE, V(0.1, 0.74, 0.74), M.Metal, a.sombre, "cyl")
		bobine.Name = "Bobine" .. cote
		piece(m, bobine, CFrame.new(-0.05, 0, 0), V(0.1, 0.24, 0.24), M.Metal, a.laiton, "cyl")
		for i = 0, 4 do
			piece(m, bobine, A(i * PI * 0.4, 0, 0) * CFrame.new(-0.05, 0.24, 0), V(0.05, 0.24, 0.07), M.Metal, a.clair)
		end
		-- Lanceur de câble, sur la hanche
		local x = s * (l / 2 + 0.16)
		piece(m, bas, CFrame.new(x, 0.06, -0.02), V(0.26, 0.36, 0.7), M.Metal, a.sombre)
		local bec = piece(m, bas, CFrame.new(x, 0.08, -0.5) * COUCHE, V(0.42, 0.24, 0.24), M.Metal, a.clair, "cyl")
		bec.Name = "Bec" .. cote
		attache(bec, "Cable", CFrame.new(-0.24, 0, 0))
		local crochet = piece(m, bas, CFrame.new(x, 0.08, -0.78) * A(-PI / 2, 0, 0), V(0.1, 0.22, 0.1), M.Metal, a.fil, "coin")
		crochet.Name = "Grappin" .. cote
	end
end

-- Équipe un personnage R15. `cape` : couleur de la cape. `skin` : couleurs qui remplacent celles d'origine.
function Harnais.equiper(perso: Model, cape: Color3?, skin: { [string]: any }?): Model?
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
	local l, p, h, e = bas.Size.X, bas.Size.Z, haut.Size.Y, haut.Size.Z

	-------------------------------------------------------------- Harnais de cuir
	piece(m, bas, CFrame.new(0, 0.1, 0), V(l + 0.14, 0.34, p + 0.14), M.Leather, a.cuir)
	piece(m, bas, CFrame.new(0, 0.1, -p / 2 - 0.1), V(0.5, 0.42, 0.1), M.Metal, a.clair)
	piece(m, bas, CFrame.new(0, 0.1, -p / 2 - 0.13), V(0.3, 0.22, 0.1), M.Leather, a.cuir)
	for _, s in { -1, 1 } do
		piece(m, bas, CFrame.new(s * l * 0.33, 0.12, -p / 2 - 0.09), V(0.26, 0.3, 0.08), M.Leather, a.cuir) -- sacoche
		piece(m, bas, CFrame.new(s * l * 0.33, 0.12, -p / 2 - 0.14), V(0.07, 0.07, 0.06), M.Metal, a.laiton)
		piece(m, haut, CFrame.new(s * 0.52, 0, 0), V(0.2, h + 0.1, e + 0.12), M.Leather, a.cuir)
		piece(m, haut, CFrame.new(s * 0.52, h * 0.16, -e / 2 - 0.08), V(0.28, 0.2, 0.08), M.Metal, a.clair)
		piece(m, haut, CFrame.new(s * 0.52, -h * 0.2, -e / 2 - 0.08), V(0.1, 0.1, 0.06), M.Metal, a.laiton)
		piece(m, haut, CFrame.new(0, h * 0.02, e / 2 + 0.05) * A(0, 0, s * 0.7), V(0.18, h * 1.05, 0.08), M.Leather, a.cuir)
	end
	piece(m, haut, CFrame.new(0, h * 0.12, 0), V(haut.Size.X + 0.1, 0.2, e + 0.1), M.Leather, a.cuir)
	piece(m, haut, CFrame.new(0, h * 0.12, -e / 2 - 0.08), V(0.26, 0.26, 0.08), M.Metal, a.laiton)
	for _, c in { "Left", "Right" } do
		local function jambe(nom: string): BasePart?
			return perso:FindFirstChild(c .. nom) :: BasePart?
		end
		local cu, ti, pi_ = jambe("UpperLeg"), jambe("LowerLeg"), jambe("Foot")
		if cu then
			for _, y in { 0.26, -0.28 } do
				piece(m, cu, CFrame.new(0, cu.Size.Y * y, 0), V(cu.Size.X + 0.1, 0.17, cu.Size.Z + 0.1), M.Leather, a.cuir)
			end
			piece(m, cu, CFrame.new(0, cu.Size.Y * 0.26, -cu.Size.Z / 2 - 0.07), V(0.24, 0.2, 0.06), M.Metal, a.clair)
			piece(m, cu, CFrame.new(0, 0, -cu.Size.Z / 2 - 0.05), V(0.14, cu.Size.Y * 0.56, 0.06), M.Leather, a.cuir)
		end
		if ti then
			piece(m, ti, CFrame.new(0, ti.Size.Y * 0.18, 0), V(ti.Size.X + 0.1, 0.16, ti.Size.Z + 0.1), M.Leather, a.cuir)
		end
		if pi_ then
			piece(m, pi_, CFrame.new(0, 0.02, 0.04), V(pi_.Size.X + 0.1, pi_.Size.Y + 0.06, 0.24), M.Leather, a.cuir)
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

	-------------------------------------------------------------- Fourreaux, bonbonnes, tuyaux
	for _, s in { -1, 1 } do
		local cote = if s == 1 then "D" else "G"
		local cuisse = perso:FindFirstChild(if s == 1 then "RightUpperLeg" else "LeftUpperLeg") :: BasePart?
		if cuisse then
			local x = cuisse.Size.X / 2 + 0.32
			local b = CFrame.new(s * x, 0.08, 0.42) * A(math.rad(13), 0, 0)
			piece(m, cuisse, b, V(0.46, 0.74, 3.3), M.Metal, a.metal)
			piece(m, cuisse, b * CFrame.new(0, 0, -1.72) * A(0, PI, 0), V(0.42, 0.66, 0.4), M.Metal, a.sombre, "coin")
			piece(m, cuisse, b * CFrame.new(s * 0.25, 0, 0), V(0.05, 0.44, 2.9), M.CorrodedMetal, a.metal)
			piece(m, cuisse, b * CFrame.new(s * 0.27, -0.12, 0.5), V(0.05, 0.05, 1.5), M.Metal, a.clair) -- rayures d'usage
			for i = -1, 1 do
				piece(m, cuisse, b * CFrame.new(0, 0, i * 1.1), V(0.54, 0.84, 0.15), M.Metal, a.sombre)
				piece(m, cuisse, b * CFrame.new(s * 0.29, 0.24, i * 1.1), V(0.05, 0.09, 0.09), M.Metal, a.laiton)
			end
			piece(m, cuisse, b * CFrame.new(0, 0, 1.67), V(0.42, 0.68, 0.06), M.Metal, a.sombre)
			-- Les vraies paires de rechange dépassent du fourreau.
			for i = 1, 3 do
				local r = piece(m, cuisse, b * CFrame.new(-0.22 + i * 0.11, -0.04, 1.9), V(0.045, 0.32, 0.46), MLAME, a.lame2)
				r.Name = "Rechange" .. cote .. i
			end
			-- Bonbonne avec sa valve, reliée au dos par un tuyau
			local bonbonne = piece(m, cuisse, b * CFrame.new(0, 0.6, 0.1) * COUCHE, V(2.3, 0.5, 0.5), M.Metal, a.clair, "cyl")
			bonbonne.Name = "Bonbonne" .. cote
			piece(m, cuisse, b * CFrame.new(0, 0.6, 1.25), V(0.49, 0.49, 0.49), M.Metal, a.clair, "boule")
			for _, z in { -0.7, 0.75 } do
				piece(m, cuisse, b * CFrame.new(0, 0.58, z) * COUCHE, V(0.12, 0.56, 0.56), M.Metal, a.sombre, "cyl")
			end
			local valve = piece(m, cuisse, b * CFrame.new(0, 0.6, -1.16) * COUCHE, V(0.34, 0.22, 0.22), M.Metal, a.laiton, "cyl")
			valve.Name = "ValveGaz" .. cote
			piece(m, cuisse, b * CFrame.new(0, 0.6, -1.3), V(0.3, 0.09, 0.09), M.Metal, a.laiton)
			local gaz = piece(m, cuisse, b * CFrame.new(0, 0.6, 1.56), V(0.2, 0.2, 0.14), M.Metal, a.sombre)
			gaz.Name = "Gaz" .. cote
			attache(gaz, "Jet", A(math.rad(-90), 0, 0))
			local a0, a1 = attache(valve, "Tuyau"), attache(bas, "Tuyau" .. cote, CFrame.new(s * 0.45, 0.42, p / 2 + 0.35))
			local tuyau = Instance.new("Beam")
			tuyau.Name = "Tuyau"
			tuyau.Attachment0, tuyau.Attachment1 = a0, a1
			tuyau.Width0, tuyau.Width1 = 0.15, 0.15
			tuyau.Color = ColorSequence.new(rgb(30, 28, 28))
			tuyau.FaceCamera = true
			tuyau.Segments = 8
			tuyau.CurveSize0, tuyau.CurveSize1 = -0.5, 0.5
			tuyau.LightInfluence = 1
			tuyau.Parent = valve
			-- La lance rangée contre le fourreau, quand on tient les lames
			local rangee = Instance.new("Model")
			rangee.Name = "Rangee" .. cote
			rangee.Parent = m
			local bb = b * CFrame.new(s * 0.42, -0.2, 0.2)
			piece(rangee, cuisse, bb * COUCHE, V(2.5, 0.3, 0.3), M.Metal, a.metal, "cyl")
			piece(rangee, cuisse, bb * CFrame.new(0, 0, -1.4) * COUCHE, V(0.5, 0.4, 0.4), M.Metal, a.sombre, "cyl")
			piece(rangee, cuisse, bb * CFrame.new(0, 0, -2.1) * COUCHE, V(1, 0.13, 0.13), M.Metal, a.clair, "cyl")
			piece(rangee, cuisse, bb * CFrame.new(0, 0, 1.3) * COUCHE, V(0.36, 0.38, 0.38), M.Metal, a.sombre, "cyl")
			rangee:SetAttribute("Groupe", "lances")
			grouper("fourreau" .. cote)
		end

		-------------------------------------------------------------- Poignée à gâchettes et lame à segments
		local main = perso:FindFirstChild(if s == 1 then "RightHand" else "LeftHand") :: BasePart?
		if main then
			local g = Harnais.Prise
			local poignee = Instance.new("Model")
			poignee.Name = "Poignee" .. cote
			poignee.Parent = m
			piece(poignee, main, g, V(0.22, 0.9, 0.28), M.Leather, a.sombre)
			for i = -1, 1 do
				piece(poignee, main, g * CFrame.new(0, i * 0.22, 0), V(0.25, 0.05, 0.31), M.Leather, a.cuir)
			end
			piece(poignee, main, g * CFrame.new(0, 0.5, 0), V(0.3, 0.22, 0.58), M.Metal, a.metal)
			piece(poignee, main, g * CFrame.new(0, 0.64, 0), V(0.18, 0.14, 0.44), M.Metal, a.sombre)
			for i = 0, 1 do -- deux gâchettes : câble et gaz
				local q = piece(poignee, main, g * CFrame.new(0, 0.2 - i * 0.3, -0.25) * A(0.3, 0, 0), V(0.09, 0.24, 0.07), M.Metal, a.clair)
				q.Name = "Gachette" .. (i + 1)
			end
			piece(poignee, main, g * CFrame.new(0, 0, -0.38), V(0.06, 0.86, 0.05), M.Metal, a.metal) -- arceau
			piece(poignee, main, g * CFrame.new(0, -0.5, -0.06), V(0.26, 0.16, 0.46), M.Metal, a.metal)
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
				piece(support, av, CFrame.new(0, i * av.Size.Y * 0.26, 0), V(av.Size.X + 0.12, 0.15, av.Size.Z + 0.12), M.Leather, a.cuir)
			end
			piece(support, av, CFrame.new(s * (av.Size.X / 2 + 0.1), 0, 0), V(0.14, av.Size.Y * 0.9, 0.34), M.Metal, a.sombre)
			local lance = Instance.new("Model")
			lance.Name = "Lance" .. cote
			lance.Parent = m
			-- Le bras pend le long de Y : la lance pointe vers la main.
			Harnais.lance(lance, av, CFrame.new(s * (av.Size.X / 2 + 0.34), -0.1, 0) * A(math.rad(-90), 0, 0), a)
		end
	end

	-------------------------------------------------------------- Gantelet gauche avec la valve du sérum
	local bras = perso:FindFirstChild("LeftLowerArm") :: BasePart?
	if bras then
		piece(m, bras, CFrame.new(0, 0, 0), V(bras.Size.X + 0.08, bras.Size.Y * 0.74, bras.Size.Z + 0.08), M.Leather, a.sombre)
		piece(m, bras, CFrame.new(0, 0.06, -bras.Size.Z / 2 - 0.1), V(0.42, 0.56, 0.12), M.Metal, a.metal)
		local valve = piece(m, bras, CFrame.new(0, 0.06, -bras.Size.Z / 2 - 0.22) * COUCHE, V(0.18, 0.3, 0.3), M.Metal, a.laiton, "cyl")
		valve.Name = "Valve"
	end

	-------------------------------------------------------------- Cape en quatre pans : client/Poses la fait bouger avec la vitesse
	if cape then
		local avant: BasePart = haut
		local cfa = CFrame.new(0, h * 0.44, e / 2 + 0.12)
		for i = 1, 4 do
			local q = Instance.new("Part")
			q.Name = "Cape" .. i
			q.Size = V(haut.Size.X * (0.86 + i * 0.09), 0.92, 0.07)
			q.Material = M.Fabric
			q.Color = cape:Lerp(rgb(0, 0, 0), (i - 1) * 0.05)
			q.CanCollide, q.CanQuery, q.CanTouch, q.Massless = false, false, false, true
			local j = Instance.new("Motor6D")
			j.Name = "Pan"
			j.Part0, j.Part1 = avant, q
			j.C0 = cfa
			j.C1 = CFrame.new(0, 0.46, 0)
			j.Parent = q
			q.CFrame = avant.CFrame * cfa * j.C1:Inverse()
			q.Parent = m
			if i == 1 then -- emblème du jeu dans le dos
				for _, s in { -1, 1 } do
					piece(m, q, CFrame.new(s * 0.2, -0.12, 0.05) * A(0, 0, s * 0.42), V(0.46, 0.1, 0.03), M.Fabric, rgb(222, 218, 210))
					piece(m, q, CFrame.new(s * 0.48, -0.08, 0.05) * A(0, 0, s * -0.7), V(0.26, 0.07, 0.03), M.Fabric, rgb(222, 218, 210))
				end
				piece(m, q, CFrame.new(0, -0.28, 0.05), V(0.08, 0.5, 0.03), M.Fabric, rgb(222, 218, 210))
			end
			avant = q
			cfa = CFrame.new(0, -0.44, 0)
		end
		piece(m, haut, CFrame.new(0, h * 0.46, 0), V(haut.Size.X + 0.24, 0.24, e + 0.3), M.Fabric, cape)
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
	m.Parent = perso
	return m
end

return Harnais
