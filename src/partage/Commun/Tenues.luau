--!strict
-- L'apparence d'un joueur : sa tenue, sa cape, ses lames et son équipement tridimensionnel.
-- Tout part de ce qui est équipé dans son profil. Sert au vrai personnage, à l'accueil et aux aperçus de la boutique.
local Vertige = script.Parent.Parent
local Butin = require(Vertige.Config.Boutique)
local Harnais = require(script.Parent.Harnais)
local Tenues = {}
local M, rgb, V, CF, A = Enum.Material, Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local rad = math.rad
local COTES: { [string]: number } = { Left = -1, Right = 1 }
Tenues.CapeSimple = rgb(62, 62, 70) -- couleur de la cape de départ

local function poser(m: Instance, sur: BasePart, cf: CFrame, t: Vector3, mat: Enum.Material, c: Color3, coin: boolean?): BasePart
	local p: BasePart = if coin then Instance.new("WedgePart") else Instance.new("Part")
	p.Size, p.Material, p.Color = t, mat, c
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	p.CastShadow = t.Magnitude > 1.2
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CFrame = sur.CFrame * cf
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0 = sur, p, cf
	w.Parent = p
	p.Parent = m
	return p
end

-- Ce que chaque pièce ajoute. T : parties du corps par nom, l : couleurs de la tenue.
type Corps = { [string]: BasePart }
local PIECES: { [string]: (Instance, Corps, any, Enum.Material, Enum.Material) -> () } = {
	col = function(m, T, l, tissu)
		local h = T.UpperTorso
		local x, y, z = h.Size.X, h.Size.Y / 2, h.Size.Z
		for _, s in { -1, 1 } do
			poser(m, h, CF(s * 0.36, y + 0.1, -z * 0.42) * A(rad(-14), s * rad(28), s * rad(-10)), V(0.62, 0.4, 0.1), tissu, l.veste)
			poser(m, h, CF(s * 0.36, y + 0.3, -z * 0.46) * A(rad(-14), s * rad(28), s * rad(-10)), V(0.64, 0.06, 0.12), tissu, l.accent)
			poser(m, h, CF(s * 0.62, y + 0.12, 0.02) * A(0, 0, s * rad(-12)), V(0.1, 0.4, z * 0.8), tissu, l.veste)
		end
		poser(m, h, CF(0, y + 0.14, z * 0.44) * A(rad(10), 0, 0), V(x * 0.6, 0.46, 0.1), tissu, l.veste)
	end,
	epaulieres = function(m, T, l, _, dur)
		for c, s in COTES do
			local b = T[c .. "UpperArm"]
			if b then
				local x, y, z = b.Size.X, b.Size.Y / 2, b.Size.Z
				for i = 0, 2 do -- trois plaques qui se recouvrent
					poser(m, b, CF(s * (0.12 + i * 0.05), y - 0.02 - i * 0.24, 0) * A(0, 0, s * rad(-20 + i * 9)), V(x + 0.34 - i * 0.05, 0.16, z + 0.3 - i * 0.05), dur, if i == 1 then l.accent:Lerp(rgb(0, 0, 0), 0.25) else l.accent)
				end
				poser(m, b, CF(s * 0.14, y + 0.09, 0) * A(0, 0, s * rad(-20)), V(0.2, 0.06, z + 0.34), dur, l.accent:Lerp(rgb(255, 255, 255), 0.35))
			end
		end
	end,
	manteau = function(m, T, l, tissu)
		-- Les pans suivent les cuisses : le manteau s'ouvre quand on court.
		for c, s in COTES do
			local q = T[c .. "UpperLeg"]
			if q then
				local x, y, z = q.Size.X, q.Size.Y, q.Size.Z
				poser(m, q, CF(s * (x / 2 + 0.07), -y * 0.06, 0) * A(0, 0, s * rad(5)), V(0.09, y * 1.12, z + 0.24), tissu, l.veste)
				poser(m, q, CF(s * 0.12, -y * 0.06, z / 2 + 0.09) * A(rad(-6), 0, 0), V(x + 0.1, y * 1.16, 0.09), tissu, l.veste)
				poser(m, q, CF(s * (x * 0.3), -y * 0.02, -z / 2 - 0.08) * A(rad(4), 0, 0), V(x * 0.46, y * 1.04, 0.09), tissu, l.veste)
				poser(m, q, CF(s * (x / 2 + 0.09), -y * 0.6, 0) * A(0, 0, s * rad(5)), V(0.1, 0.1, z + 0.28), tissu, l.accent)
				poser(m, q, CF(s * 0.12, -y * 0.62, z / 2 + 0.15) * A(rad(-6), 0, 0), V(x + 0.12, 0.1, 0.1), tissu, l.accent)
				poser(m, q, CF(s * (x * 0.08), -y * 0.02, -z / 2 - 0.1) * A(rad(4), 0, 0), V(0.07, y * 1.04, 0.08), tissu, l.accent)
			end
		end
	end,
	plastron = function(m, T, l, _, dur)
		local h = T.UpperTorso
		local x, y, z = h.Size.X, h.Size.Y, h.Size.Z
		local c = if l.metal then l.accent else l.accent
		for _, s in { -1, 1 } do
			poser(m, h, CF(s * x * 0.21, y * 0.1, -z / 2 - 0.12) * A(0, s * rad(-13), 0), V(x * 0.44, y * 0.58, 0.14), dur, c)
			poser(m, h, CF(s * x * 0.17, -y * 0.33, -z / 2 - 0.09) * A(rad(6), s * rad(-8), 0), V(x * 0.34, y * 0.26, 0.12), dur, c:Lerp(rgb(0, 0, 0), 0.18))
			poser(m, h, CF(s * x * 0.38, y * 0.32, -z / 2 - 0.14), V(0.1, 0.1, 0.08), M.Metal, rgb(214, 180, 110))
		end
		poser(m, h, CF(0, y * 0.06, -z / 2 - 0.2), V(0.08, y * 0.66, 0.06), dur, c:Lerp(rgb(255, 255, 255), 0.3))
	end,
	brassard = function(m, T, l, tissu)
		local b = T.LeftUpperArm
		if b then
			poser(m, b, CF(0, -b.Size.Y * 0.1, 0), V(b.Size.X + 0.12, b.Size.Y * 0.32, b.Size.Z + 0.12), tissu, l.accent)
			poser(m, b, CF(0, -b.Size.Y * 0.1, 0), V(b.Size.X + 0.15, 0.06, b.Size.Z + 0.15), tissu, rgb(236, 230, 218))
		end
	end,
	capuche = function(m, T, l, tissu)
		local t = T.Head
		if t then
			local c, s2 = l.veste, 1.28
			poser(m, t, CF(0, 0.66, 0.06) * A(rad(6), 0, 0), V(s2, 0.14, 1.22), tissu, c)
			poser(m, t, CF(0, 0.6, -0.62) * A(rad(-24), 0, 0), V(s2, 0.12, 0.34), tissu, c)
			poser(m, t, CF(0, 0.04, 0.68) * A(rad(-6), 0, 0), V(s2, 1.3, 0.14), tissu, c)
			poser(m, t, CF(0, 0.5, 0.84) * A(rad(28), 0, 0), V(0.6, 0.5, 0.4), tissu, c, true)
			for _, s in { -1, 1 } do
				poser(m, t, CF(s * 0.68, 0.04, 0.06) * A(0, 0, s * rad(3)), V(0.12, 1.28, 1.24), tissu, c)
				poser(m, t, CF(s * 0.6, 0.02, -0.58) * A(0, s * rad(22), 0), V(0.08, 1.24, 0.14), tissu, l.accent)
				poser(m, t, CF(s * 0.46, -0.58, -0.3) * A(0, 0, s * rad(30)), V(0.12, 0.5, 0.86), tissu, c)
			end
			poser(m, t, CF(0, 0.62, -0.78) * A(rad(-24), 0, 0), V(s2 * 0.96, 0.06, 0.08), tissu, l.accent)
		end
	end,
	echarpe = function(m, T, l, tissu)
		local h = T.UpperTorso
		local y, z = h.Size.Y / 2, h.Size.Z
		local c = l.accent
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			poser(m, h, CF(math.sin(a) * 0.56, y + 0.1 + (i % 2) * 0.07, math.cos(a) * z * 0.5) * A(0, a, 0) * A(rad(8), 0, rad((i % 3 - 1) * 9)), V(0.56, 0.32, 0.2), tissu, if i % 2 == 0 then c else c:Lerp(rgb(0, 0, 0), 0.14))
		end
		poser(m, h, CF(0.34, y - 0.36, -z / 2 - 0.13) * A(rad(4), 0, rad(-7)), V(0.34, 0.86, 0.09), tissu, c)
		poser(m, h, CF(0.52, y - 0.52, z / 2 + 0.2) * A(rad(-14), 0, rad(9)), V(0.4, 1.25, 0.08), tissu, c:Lerp(rgb(0, 0, 0), 0.1))
	end,
	plumes = function(m, T, l, tissu)
		for c, s in COTES do
			local b = T[c .. "UpperArm"]
			if b then
				local y = b.Size.Y / 2
				for i = 0, 8 do
					local a = (i % 5 - 2) * 26
					local bas = if i > 4 then 0.22 else 0
					poser(m, b, CF(s * 0.14, y - bas, 0) * A(rad(a), 0, 0) * A(0, 0, s * rad(-52 - (i % 3) * 8)) * CF(0, 0.34, 0) * A(0, s * rad(90), 0), V(0.22, 0.86 - math.abs(a) * 0.004, 0.06), tissu, if i % 2 == 0 then l.veste else l.veste:Lerp(l.accent, 0.35), true)
				end
				poser(m, b, CF(s * 0.05, y - 0.05, 0), V(b.Size.X + 0.2, 0.16, b.Size.Z + 0.2), M.Leather, l.accent)
			end
		end
	end,
}

local COULEURS = {
	UpperTorso = "veste", LowerTorso = "pantalon", LeftUpperArm = "veste", RightUpperArm = "veste", LeftLowerArm = "veste", RightLowerArm = "veste", LeftHand = "gants", RightHand = "gants",
	LeftUpperLeg = "pantalon", RightUpperLeg = "pantalon", LeftLowerLeg = "bottes", RightLowerLeg = "bottes", LeftFoot = "bottes", RightFoot = "bottes",
}

-- Habille un personnage R15. Sans tenue équipée, le joueur garde ses propres vêtements.
function Tenues.habiller(perso: Model, id: string?)
	local ancienne = perso:FindFirstChild("Tenue")
	if ancienne then
		ancienne:Destroy()
	end
	local o = id and Butin.Objets[id]
	local l = o and o.look
	if not l or not perso:FindFirstChild("UpperTorso") then
		return
	end
	local capuche = table.find(l.pieces, "capuche") ~= nil
	for _, d in perso:GetChildren() do
		if d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic") or d:IsA("BodyColors") then
			d:Destroy()
		elseif d:IsA("Accessory") then
			local vetement = d:FindFirstChildWhichIsA("WrapLayer", true) ~= nil and d.AccessoryType ~= Enum.AccessoryType.Hair
			local tete = d.AccessoryType == Enum.AccessoryType.Hat or d.AccessoryType == Enum.AccessoryType.Hair
			if vetement or (capuche and tete) then
				d:Destroy()
			end
		end
	end
	local tissu, dur = M.Fabric, if l.metal then M.Metal else M.Leather
	local T: Corps = {}
	for _, p in perso:GetChildren() do
		if p:IsA("BasePart") then
			T[p.Name] = p
			local c = COULEURS[p.Name :: any]
			if c then
				if p:IsA("MeshPart") then
					p.TextureID = ""
					local s = p:FindFirstChildOfClass("SurfaceAppearance")
					if s then
						s:Destroy()
					end
				end
				p.Color = l[c]
				p.Material = if c == "bottes" or c == "gants" then M.Leather else tissu
			end
		end
	end
	local m = Instance.new("Model")
	m.Name = "Tenue"
	-- Détails communs : boutonnière, poches, revers des manches et haut des bottes.
	local h = T.UpperTorso
	local y, z = h.Size.Y, h.Size.Z
	poser(m, h, CF(0.04, -y * 0.02, -z / 2 - 0.03), V(0.2, y * 0.94, 0.05), tissu, l.veste:Lerp(rgb(0, 0, 0), 0.22))
	for i = 0, 3 do
		poser(m, h, CF(0.04, y * (0.34 - i * 0.22), -z / 2 - 0.07), V(0.09, 0.09, 0.05), M.Metal, l.accent)
	end
	for c, s in COTES do
		poser(m, h, CF(s * 0.74, y * 0.2, -z / 2 - 0.04), V(0.36, 0.34, 0.06), tissu, l.veste:Lerp(rgb(0, 0, 0), 0.14))
		poser(m, h, CF(s * 0.74, y * 0.34, -z / 2 - 0.06), V(0.4, 0.1, 0.07), tissu, l.accent)
		local av, ti = T[c .. "LowerArm"], T[c .. "LowerLeg"]
		if av then
			poser(m, av, CF(0, -av.Size.Y * 0.36, 0), V(av.Size.X + 0.07, av.Size.Y * 0.18, av.Size.Z + 0.07), tissu, l.accent)
		end
		if ti then
			poser(m, ti, CF(0, ti.Size.Y * 0.42, 0), V(ti.Size.X + 0.14, ti.Size.Y * 0.16, ti.Size.Z + 0.14), M.Leather, l.bottes:Lerp(l.accent, 0.3))
		end
	end
	for _, nom in l.pieces do
		local f = PIECES[nom]
		if f then
			f(m, T, l, tissu, dur)
		end
	end
	if l.lueur then
		local lum = Instance.new("PointLight")
		lum.Color, lum.Range, lum.Brightness, lum.Shadows = l.lueur, 9, 0.7, false
		lum.Parent = h
	end
	m.Parent = perso
end

-- Les couleurs de l'équipement : celles du skin d'équipement, puis celles du skin de lames.
function Tenues.couleurs(equipe: { [string]: string }?): { [string]: any }?
	local r: { [string]: any }? = nil
	for _, place in { "skin_equipement", "skin_lames" } do
		local id = equipe and equipe[place]
		local o = id and Butin.Objets[id]
		if o and o.look then
			local x: { [string]: any } = r or {}
			for cle, v in o.look :: { [string]: any } do
				x[cle] = v
			end
			r = x
		end
	end
	return r
end

-- Tout d'un coup : tenue, harnais, lames et cape.
function Tenues.equiper(perso: Model, equipe: { [string]: string }?): Model?
	local e: { [string]: string } = equipe or {}
	Tenues.habiller(perso, e.tenue)
	local cape = e.cape and Butin.Objets[e.cape]
	return Harnais.equiper(perso, if cape and cape.couleur then cape.couleur else Tenues.CapeSimple, Tenues.couleurs(e))
end

return Tenues
