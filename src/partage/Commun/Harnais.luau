--!strict
-- L'équipement tridimensionnel, d'après la photo fournie : deux longs boîtiers noirs sur les hanches
-- avec leur bonbonne argentée, deux tambours ajourés au bas du dos, des sangles à boucles,
-- deux lames segmentées avec poignée à gâchette, et un gantelet avec sa valve pour le sérum.
local Harnais = {}
local M = Enum.Material
local rgb = Color3.fromRGB
local V = Vector3.new
local A = CFrame.Angles
local NOIR, ACIER, ARGENT, CUIR, LAITON = rgb(30, 31, 34), rgb(112, 116, 122), rgb(196, 200, 206), rgb(82, 54, 38), rgb(150, 118, 70)
local LAME, LAME2 = rgb(214, 220, 228), rgb(170, 178, 188)

local function piece(m: Instance, sur: BasePart, cf: CFrame, t: Vector3, mat: Enum.Material, c: Color3, forme: string?): BasePart
	local p: BasePart
	if forme == "coin" then
		p = Instance.new("WedgePart")
	else
		local q = Instance.new("Part")
		if forme == "cyl" then
			q.Shape = Enum.PartType.Cylinder
		elseif forme == "boule" then
			q.Shape = Enum.PartType.Ball
		end
		p = q
	end
	p.Size = t
	p.Material = mat
	p.Color = c
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = t.Magnitude > 1.2
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CFrame = sur.CFrame * cf
	local w = Instance.new("Weld")
	w.Part0 = sur
	w.Part1 = p
	w.C0 = cf
	w.Parent = p
	p.Parent = m
	return p
end

-- Équipe un personnage R15. `cape` : couleur de la cape.
function Harnais.equiper(perso: Model, cape: Color3?): Model?
	local bas = perso:FindFirstChild("LowerTorso") :: BasePart?
	local haut = perso:FindFirstChild("UpperTorso") :: BasePart?
	if not bas or not haut then
		return nil -- vieux personnage R6 : le jeu marche, mais sans l'équipement visible
	end
	local ancien = perso:FindFirstChild("Equipement")
	if ancien then
		ancien:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = "Equipement"
	local l, p, h = bas.Size.X, bas.Size.Z, haut.Size.Y
	-- Ceinture et sangles
	piece(m, bas, CFrame.new(0, 0.1, 0), V(l + 0.14, 0.34, p + 0.14), M.Leather, CUIR)
	piece(m, bas, CFrame.new(0, 0.1, -p / 2 - 0.1), V(0.5, 0.42, 0.1), M.Metal, ARGENT)
	piece(m, bas, CFrame.new(0, 0.1, -p / 2 - 0.13), V(0.3, 0.22, 0.1), M.Leather, CUIR)
	for _, s in { -1, 1 } do
		piece(m, haut, CFrame.new(s * 0.52, 0, 0), V(0.2, h + 0.1, haut.Size.Z + 0.12), M.Leather, CUIR)
		piece(m, haut, CFrame.new(s * 0.52, h * 0.16, -haut.Size.Z / 2 - 0.08), V(0.28, 0.2, 0.08), M.Metal, ARGENT)
		piece(m, haut, CFrame.new(0, h * 0.02, haut.Size.Z / 2 + 0.05) * A(0, 0, s * 0.7), V(0.18, h * 1.05, 0.08), M.Leather, CUIR)
	end
	piece(m, haut, CFrame.new(0, h * 0.12, 0), V(haut.Size.X + 0.1, 0.2, haut.Size.Z + 0.1), M.Leather, CUIR)

	-- Mécanisme central au bas du dos : turbine à trois ailettes et deux tambours ajourés
	local dos = CFrame.new(0, 0.12, p / 2 + 0.42)
	piece(m, bas, dos, V(0.95, 0.8, 0.5), M.Metal, NOIR)
	piece(m, bas, dos * CFrame.new(0, 0, 0.3) * A(0, math.pi / 2, 0), V(0.3, 0.7, 0.7), M.Metal, ACIER, "cyl")
	local turbine = piece(m, bas, dos * CFrame.new(0, 0, 0.5) * A(0, math.pi / 2, 0), V(0.12, 0.24, 0.24), M.Metal, ARGENT, "cyl")
	turbine.Name = "Turbine"
	for i = 0, 2 do
		piece(m, bas, dos * CFrame.new(0, 0, 0.48) * A(0, 0, i * math.pi * 2 / 3) * CFrame.new(0, 0.18, 0) * A(0, 0.5, 0), V(0.12, 0.3, 0.05), M.Metal, ARGENT)
	end
	for _, s in { -1, 1 } do
		local t = dos * CFrame.new(s * 0.86, -0.04, 0.06) * A(0, s * 0.35, 0)
		piece(m, bas, t * A(0, math.pi / 2, 0), V(0.42, 0.92, 0.92), M.Metal, NOIR, "cyl")
		piece(m, bas, t * CFrame.new(0, 0, 0.2) * A(0, math.pi / 2, 0), V(0.1, 0.98, 0.98), M.Metal, ACIER, "cyl")
		piece(m, bas, t * CFrame.new(0, 0, 0.26) * A(0, math.pi / 2, 0), V(0.08, 0.72, 0.72), M.DiamondPlate, NOIR, "cyl")
		piece(m, bas, t * CFrame.new(0, 0, 0.3) * A(0, math.pi / 2, 0), V(0.1, 0.22, 0.22), M.Metal, ARGENT, "cyl")
		for i = 0, 5 do
			piece(m, bas, t * CFrame.new(0, 0, 0.29) * A(0, 0, i * math.pi / 3) * CFrame.new(0, 0.24, 0), V(0.1, 0.2, 0.06), M.Metal, ACIER)
		end
		-- Sortie du câble : le grappin part d'ici
		local bec = piece(m, bas, t * CFrame.new(s * 0.16, -0.1, -0.52) * A(math.pi / 2, 0, 0), V(0.22, 0.4, 0.22), M.Metal, ARGENT)
		bec.Name = if s == 1 then "BecD" else "BecG"
		local att = Instance.new("Attachment")
		att.Name = "Cable"
		att.Parent = bec
	end

	-- Longs boîtiers sur les cuisses, bonbonne argentée au-dessus, fourreaux des lames de rechange
	for _, s in { -1, 1 } do
		local cuisse = perso:FindFirstChild(if s == 1 then "RightUpperLeg" else "LeftUpperLeg") :: BasePart?
		if cuisse then
			local x = cuisse.Size.X / 2 + 0.3
			local b = CFrame.new(s * x, 0.1, 0.35) * A(math.rad(14), 0, 0)
			piece(m, cuisse, b, V(0.5, 0.78, 3.5), M.Metal, NOIR)
			piece(m, cuisse, b * CFrame.new(0, 0, -1.8) * A(0, math.pi, 0), V(0.46, 0.7, 0.4), M.Metal, NOIR, "coin")
			piece(m, cuisse, b * CFrame.new(s * 0.27, 0, 0), V(0.06, 0.5, 3), M.DiamondPlate, ACIER)
			for i = -1, 1 do
				piece(m, cuisse, b * CFrame.new(0, 0, i * 1.1), V(0.6, 0.88, 0.16), M.Metal, ACIER)
			end
			piece(m, cuisse, b * CFrame.new(0, 0.62, 0.15) * A(0, math.pi / 2, 0), V(2.7, 0.52, 0.52), M.Metal, ARGENT, "cyl")
			piece(m, cuisse, b * CFrame.new(0, 0.62, 1.5), V(0.5, 0.5, 0.5), M.Metal, ARGENT, "boule")
			piece(m, cuisse, b * CFrame.new(0, 0.62, -1.28) * A(0, math.pi / 2, 0), V(0.4, 0.24, 0.24), M.Metal, LAITON, "cyl")
			for i = 0, 3 do -- lames de rechange dans leur fourreau
				piece(m, cuisse, b * CFrame.new(-0.16 + i * 0.105, -0.12, 1.86), V(0.04, 0.34, 0.5), M.Metal, LAME2)
			end
			local gaz = piece(m, cuisse, b * CFrame.new(0, 0.62, 1.78), V(0.2, 0.2, 0.12), M.Metal, NOIR)
			gaz.Name = if s == 1 then "GazD" else "GazG"
			local att = Instance.new("Attachment")
			att.Name = "Jet"
			att.Orientation = Vector3.new(0, 180, 0)
			att.Parent = gaz
			piece(m, cuisse, CFrame.new(0, 0.1, 0), V(cuisse.Size.X + 0.12, 0.22, cuisse.Size.Z + 0.12), M.Leather, CUIR)
		end
		-- Poignée à gâchette et longue lame segmentée
		local main = perso:FindFirstChild(if s == 1 then "RightHand" else "LeftHand") :: BasePart?
		if main then
			local g = CFrame.new(0, -0.12, -0.1) * A(math.rad(-90), 0, 0)
			piece(m, main, g, V(0.24, 0.9, 0.3), M.Leather, NOIR)
			piece(m, main, g * CFrame.new(0, 0.52, 0), V(0.34, 0.24, 0.62), M.Metal, ACIER)
			piece(m, main, g * CFrame.new(0, 0.1, -0.3) * A(0.3, 0, 0), V(0.1, 0.46, 0.08), M.Metal, ARGENT)
			piece(m, main, g * CFrame.new(0, -0.5, 0), V(0.3, 0.18, 0.42), M.Metal, ACIER)
			local lame = Instance.new("Model")
			lame.Name = if s == 1 then "LameD" else "LameG"
			lame.Parent = m
			for i = 0, 6 do
				piece(lame, main, g * CFrame.new(0, 0.95 + i * 0.62, 0), V(0.06, 0.6, 0.36), M.Metal, if i % 2 == 0 then LAME else LAME2)
				piece(lame, main, g * CFrame.new(0, 0.95 + i * 0.62, -0.2), V(0.02, 0.6, 0.08), M.Metal, LAME)
			end
			local pointe = piece(lame, main, g * CFrame.new(0, 5.4, 0) * A(0, 0, 0), V(0.06, 0.5, 0.36), M.Metal, LAME, "coin")
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Name, a1.Name = "Base", "Pointe"
			a0.Position = Vector3.new(0, -4.2, 0)
			a0.Parent, a1.Parent = pointe, pointe
		end
	end

	-- Gantelet gauche avec la valve du sérum
	local bras = perso:FindFirstChild("LeftLowerArm") :: BasePart?
	if bras then
		piece(m, bras, CFrame.new(0, 0, 0), V(bras.Size.X + 0.16, bras.Size.Y * 0.74, bras.Size.Z + 0.16), M.Leather, NOIR)
		piece(m, bras, CFrame.new(0, 0.06, -bras.Size.Z / 2 - 0.12), V(0.42, 0.56, 0.12), M.Metal, ACIER)
		local valve = piece(m, bras, CFrame.new(0, 0.06, -bras.Size.Z / 2 - 0.24) * A(0, math.pi / 2, 0), V(0.18, 0.3, 0.3), M.Metal, LAITON, "cyl")
		valve.Name = "Valve"
		for i = -1, 1, 2 do
			piece(m, bras, CFrame.new(0, i * bras.Size.Y * 0.28, 0), V(bras.Size.X + 0.2, 0.1, bras.Size.Z + 0.2), M.Metal, ACIER)
		end
	end

	-- Cape en trois pans : le vent les agite côté client
	if cape then
		local avant: BasePart = haut
		local cfa = CFrame.new(0, h * 0.44, haut.Size.Z / 2 + 0.12)
		for i = 1, 4 do
			local t = V(haut.Size.X * (0.86 + i * 0.09), 0.92, 0.07)
			local q = Instance.new("Part")
			q.Name = "Cape" .. i
			q.Size = t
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
		piece(m, haut, CFrame.new(0, h * 0.46, 0), V(haut.Size.X + 0.24, 0.24, haut.Size.Z + 0.3), M.Fabric, cape)
	end
	m.Parent = perso
	return m
end

return Harnais
