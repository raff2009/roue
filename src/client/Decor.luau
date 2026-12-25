--!strict
-- La scène 3D de l'accueil : du haut du mur, la ville au coucher du soleil, et le joueur debout sur le bord avec sa tenue.
-- Un titan marche parfois au loin, des soldats passent avec leurs câbles, les oiseaux tournent, les cheminées fument.
-- Construite chez le joueur, loin des maps, et enlevée dès que la partie commence.
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local KitMap = require(Vertige.Maps.Kit) :: any
local Maths = require(Vertige.Commun.Maths)
local Tenues = require(Vertige.Commun.Tenues)
local Contexte = require(script.Parent.Contexte)
local Ambiance = require(script.Parent.Ambiance)
local Animaux = require(script.Parent.Animaux)
local Corps = require(script.Parent.Corps) :: any
local Effets = require(script.Parent.Effets)
local Modeles = require(script.Parent.Modeles)
local Soldat = require(script.Parent.Soldat)
local Sons = require(script.Parent.Sons)
local Mv = require(Vertige.Config.Mouvements)
local Decor = {}
Decor.pret = false -- vrai quand toute la ville est construite
local V, CF, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local M = Enum.Material
local rad, sin, cos = math.rad, math.sin, math.cos
-- La scène regarde vers l'ouest : le soleil se couche derrière la ville, un peu à gauche.
local ORIGINE = CF(9000, 260, 9000) * A(0, rad(79), 0)
Decor.origine = ORIGINE

local AMBIANCE = {
	heure = 17.52, latitude = 6, brillance = 2.7, exposition = 0.1, densite = 0.34, decalage = 0.28, brume = rgb(238, 178, 126), ciel = rgb(128, 88, 96), voile = 1.9,
	teinte = rgb(255, 238, 220), contraste = 0.12, saturation = 0.12, rayons = 0.2, nuages = 0.56, ambiant = rgb(168, 146, 142),
}
local SOL = -124 -- la rue, en bas du mur
-- Le mur fait le tour de la ville ; au fond, une brèche s'ouvre sur la plaine.
local GAUCHE = { V(-9, 0, 2), V(-60, 0, -6), V(-150, 0, -62), V(-236, 0, -160), V(-286, 0, -290), V(-280, 0, -430), V(-214, 0, -545), V(-128, 0, -612) }
local DROITE = { V(9, 0, 2), V(70, 0, -10), V(170, 0, -76), V(256, 0, -180), V(304, 0, -310), V(296, 0, -446), V(236, 0, -556), V(168, 0, -616) }
local PIERRE, PIERRE2, OMBRE = rgb(176, 160, 138), rgb(152, 136, 118), rgb(112, 100, 90)
local PLACE = V(2.95, -5.2, -14.6) -- où se tient le joueur
-- Les maisons utilisées et les toits, choisis au hasard.
local MAISONS = { "grand_pignon", "longue", "encorbellement", "boutique", "bourgeoise", "etroite", "deux_pignons", "tourelle", "hotel" }
-- Les soldats qui passent : leur route au-dessus des toits, puis leur tenue.
local ROUTES: { { Vector3 } } = {
	{ V(196, -30, -150), V(120, -62, -118), V(52, -36, -96), V(-16, -60, -88), V(-84, -30, -104), V(-150, -58, -132), V(-214, -36, -190) },
	{ V(-240, -44, -260), V(-160, -76, -236), V(-92, -46, -214), V(-24, -78, -206), V(48, -44, -214), V(118, -74, -232), V(196, -48, -262), V(262, -66, -300) },
	{ V(-120, -26, -84), V(-72, -58, -132), V(-30, -40, -196), V(24, -76, -250), V(66, -50, -316), V(96, -80, -390), V(130, -60, -460) },
	{ V(230, -52, -330), V(150, -78, -290), V(76, -44, -262), V(4, -72, -250), V(-70, -42, -262), V(-146, -74, -296), V(-232, -52, -350) },
}
local TENUES = { -- les uniformes des soldats qui passent
	{ veste = rgb(72, 88, 60), pantalon = rgb(196, 186, 160), bottes = rgb(58, 42, 34), gants = rgb(66, 52, 40), accent = rgb(168, 148, 98), pieces = { "col", "echarpe" } },
	{ veste = rgb(52, 62, 84), pantalon = rgb(88, 92, 104), bottes = rgb(34, 34, 40), gants = rgb(44, 46, 54), accent = rgb(186, 190, 198), pieces = { "col", "epaulieres" }, metal = true },
	{ veste = rgb(126, 88, 56), pantalon = rgb(214, 204, 182), bottes = rgb(70, 46, 34), gants = rgb(92, 62, 42), accent = rgb(196, 176, 138), pieces = { "col" } },
}
local TITANS = { "assaillant", "cuirasse", "bestial", "feminin" }

local function melange(a: number, b: number, k: number): number
	return a + (b - a) * k
end

local monde: any = nil
local kit: any = nil
local toits: { Vector3 } = {} -- où les câbles s'accrochent
local heros: any = nil -- le joueur : { m, pans, corps, cle }
local coureurs: { any } = {}
local oiseaux: { any } = {}
local titan: any = nil
local prochainTitan = 0

-------------------------------------------------------------- Le mur
local function bord(k: any, g: Instance, points: { Vector3 }, sens: number)
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local d = b - a
		local L = d.Magnitude
		-- X : le long du mur, Z : son épaisseur, vers l'extérieur de la ville.
		local base = ORIGINE * CFrame.fromMatrix((a + b) / 2, d.Unit, V(0, 1, 0)) * CF(0, 0, sens * -11)
		k:bloc(g, base * CF(0, SOL / 2 - 4, 0), V(L + 9, -SOL - 2, 22), M.Limestone, PIERRE)
		k:bloc(g, base * CF(0, -6.2, 0), V(L + 10, 2, 25), M.Limestone, PIERRE2)
		k:bloc(g, base * CF(0, -34, 0), V(L + 9, 2.4, 23.4), M.Limestone, PIERRE2)
		k:bloc(g, base * CF(0, SOL + 10, 0), V(L + 9, 20, 27), M.Limestone, OMBRE)
		if i > 1 then
			local n = math.floor(L / 11)
			for j = 0, n - 1 do -- créneaux des deux côtés
				for _, z in { -10.6, 10.6 } do
					k:bloc(g, base * CF(-L / 2 + (j + 0.5) * L / n, -3, z), V(6, 4.6, 2.4), M.Limestone, if j % 3 == 0 then PIERRE2 else PIERRE)
				end
			end
			for j = 0, math.floor(L / 30) do -- contreforts côté ville
				k:bloc(g, base * CF(-L / 2 + j * 30 + 6, SOL / 2 - 6, sens * 12), V(5, -SOL - 12, 4), M.Limestone, PIERRE2)
			end
			-- Une tour à chaque angle, avec son drapeau.
			local t = ORIGINE * CF(a) * CF(0, 0, -4)
			k:cyl(g, t * CF(0, SOL / 2 + 6, 0), 34, -SOL + 12, M.Limestone, PIERRE)
			k:cyl(g, t * CF(0, 13, 0), 38, 3, M.Limestone, PIERRE2)
			for j = 0, 9 do
				local an = j / 10 * math.pi * 2
				k:bloc(g, t * A(0, an, 0) * CF(0, 16.6, -17.4), V(6, 5, 2.4), M.Limestone, PIERRE)
			end
			if i % 2 == 0 then
				k:drapeau(g, (t * CF(0, 14, 0)).Position, 26, 15, 8, rgb(134, 32, 34))
			end
		end
	end
	-- Le bout du mur, écroulé.
	local f = points[#points]
	for j = 1, 9 do
		local h = 96 - j * 9
		k:bloc(g, ORIGINE * CF(f + V(sens * (j * 6), 0, sin(j * 2.3) * 7 - 8)) * CF(0, SOL + h / 2, 0) * A(sin(j) * 0.12, j * 0.5, cos(j * 1.7) * 0.14), V(11, h, 18), M.Limestone, if j % 2 == 0 then PIERRE2 else OMBRE)
	end
	for j = 1, 8 do
		local t = 9 + (j * 5) % 8
		k:bloc(g, ORIGINE * CF(f + V(sens * (22 + j * 8), SOL + 3, sin(j * 4.1) * 26)) * A(j, j * 2, j * 3), V(t, t * 0.8, t * 1.2), M.Limestone, OMBRE)
	end
end
-- Le bord du mur où se tient le joueur : un balcon de guet qui dépasse au-dessus du vide.
local function balcon(k: any)
	local g = k:dossier("Balcon", nil, true)
	local function b(x: number, y: number, z: number, l: number, h: number, p: number, c: Color3, m: Enum.Material?)
		return k:bloc(g, ORIGINE * CF(x, y, z), V(l, h, p), m or M.Limestone, c)
	end
	b(0, -6.2, 0, 40, 2, 18, PIERRE2)
	b(4.6, -5.9, -14, 11.8, 1.4, 11, PIERRE)
	b(4.6, -7.3, -13.2, 10, 1.6, 9.6, PIERRE2)
	b(4.6, -9.2, -12.2, 7.6, 2.4, 7.6, OMBRE)
	b(4.6, -11.8, -11.2, 5, 3, 5.4, OMBRE)
	for _, x in { -1, 10.2 } do -- petit rebord, de chaque côté
		b(x, -4.95, -14, 0.7, 0.6, 11, PIERRE2)
	end
	b(4.6, -4.95, -19.3, 11.8, 0.6, 0.7, PIERRE2)
	b(10.2, -3.9, -19.2, 1.7, 2.8, 1.7, PIERRE)
	b(10.2, -2.3, -19.2, 2.1, 0.5, 2.1, PIERRE2)
	for _, x in { -19, -13.4, 12.4, 18 } do
		b(x, -4.2, -7.6, 3.8, 2.8, 2, PIERRE)
		b(x, -2.7, -7.6, 4.2, 0.4, 2.4, PIERRE2)
	end
	-- Un peu de vie de soldat : tonneau, caisse, étendard, torche.
	k:modele(g, ORIGINE * CF(10.8, -5.2, -5.4) * A(0, 0.6, 0), "tonneau", { persistant = true })
	k:modele(g, ORIGINE * CF(13.6, -5.2, -4.4) * A(0, 0.2, 0), "caisse", { persistant = true })
	local pied = ORIGINE * CF(10.2, -2, -19.2)
	k:cyl(g, pied * CF(0, 6.4, 0), 0.34, 13, M.Wood, rgb(86, 60, 42))
	k:boule(g, pied * CF(0, 13.1, 0), V(0.7, 0.9, 0.7), M.Metal, rgb(214, 168, 82))
	k:cyl(g, pied * CF(1.8, 12.4, 0) * A(0, 0, math.rad(90)), 0.2, 4, M.Wood, rgb(86, 60, 42))
	k:bloc(g, pied * CF(2, 8.6, 0), V(3, 7.4, 0.12), M.Fabric, rgb(126, 26, 30), { coll = false, ombre = true, nom = "Drapeau" })
end

-------------------------------------------------------------- La ville
local function dansLesMurs(x: number, z: number, marge: number): boolean
	for _, x2 in { { GAUCHE, 1 }, { DROITE, -1 } } :: { { any } } do
		local pts: { Vector3 }, s: number = x2[1], x2[2]
		for i = 1, #pts - 1 do
			local a, b = pts[i], pts[i + 1]
			local u = math.clamp(((x - a.X) * (b.X - a.X) + (z - a.Z) * (b.Z - a.Z)) / ((b.X - a.X) ^ 2 + (b.Z - a.Z) ^ 2), 0, 1)
			local p = a:Lerp(b, u)
			if Vector2.new(x - p.X, z - p.Z).Magnitude < marge then
				return false
			end
			if z <= a.Z and z >= b.Z and (x - p.X) * s < 0 then
				return false
			end
		end
	end
	return z > -575
end
local function riviere(x: number): number -- la rivière traverse la ville de gauche à droite
	return -352 + sin(x * 0.013) * 34 - x * 0.12
end
local function ville(k: any, pause: () -> boolean): boolean
	local h = k.h
	local function t(): number
		return Maths.tirer(h)
	end
	local g = k:dossier("Ville", nil, true)
	k:bloc(g, ORIGINE * CF(0, SOL - 4, -300), V(660, 8, 660), M.Cobblestone, rgb(150, 130, 108))
	-- Dehors : la plaine et les collines.
	k:bloc(g, ORIGINE * CF(0, SOL - 8, -1500), V(3600, 8, 2300), M.LeafyGrass, rgb(112, 118, 62))
	for i = 0, 15 do
		local x = (i - 7.5) * 210 + sin(i * 7.7) * 60
		k:boule(g, ORIGINE * CF(x, SOL - 12, -1130 - (i * 137) % 620), V(460 + (i * 61) % 260, 90 + (i * 47) % 130, 300), M.LeafyGrass, if i % 2 == 0 then rgb(104, 106, 62) else rgb(122, 116, 70), { coll = false, ombre = false })
	end
	for i = 0, 8 do -- les montagnes, noyées dans la brume
		k:coin(g, ORIGINE * CF((i - 4) * 420, SOL + 90 + (i * 53) % 90, -2300) * A(0, i * 1.3, 0), V(520, 330 + (i * 91) % 170, 420), M.Slate, rgb(120, 104, 108), { coll = false, ombre = false })
	end
	-- L'eau, ses quais et ses ponts.
	for i = -8, 7 do
		local x1, x2 = i * 36, (i + 1) * 36
		local a, b = V(x1, SOL, riviere(x1)), V(x2, SOL, riviere(x2))
		local d = b - a
		local base = ORIGINE * CFrame.fromMatrix((a + b) / 2, d.Unit, V(0, 1, 0))
		k:bloc(g, base * CF(0, 0.5, 0), V(d.Magnitude + 3, 1, 30), M.SmoothPlastic, rgb(196, 142, 104), { coll = false, ombre = false, reflet = 0.35 })
		for _, z in { -16, 16 } do
			k:bloc(g, base * CF(0, 1.2, z), V(d.Magnitude + 4, 3.4, 2.6), M.Limestone, PIERRE2)
		end
	end
	for _, x in { -150, -30, 104 } do
		local z = riviere(x)
		local a, b = ORIGINE * V(x, SOL + 1, z + 22), ORIGINE * V(x, SOL + 1, z - 22)
		k:pont(g, a, b, 16, 2.4, PIERRE)
	end
	if not pause() then
		return false
	end
	-- L'église, repère de la ville.
	local eglise = V(-96, SOL, -318)
	k:modele(g, ORIGINE * CF(eglise) * A(0, math.pi + 0.35, 0), "eglise", { t = 19, k = 0.86, persistant = true })
	local place = V(58, SOL, -262)
	k:modele(g, ORIGINE * CF(place), "fontaine", { k = 1.4, persistant = true })
	table.insert(toits, eglise + V(0, 96, 0))
	-- Les maisons, en rangées un peu de travers.
	local basse = Contexte.options.qualite == "basse"
	local fumees = 0
	local n = 0
	for r = 0, 11 do
		local z0 = -86 - r * 41
		for c = -7, 7 do
			local x = c * 42 + (if r % 2 == 0 then 0 else 19) + (t() - 0.5) * 9
			local z = z0 + (t() - 0.5) * 8 - math.abs(c) * 3
			local vers = math.abs(x) / math.max(30, -z)
			if dansLesMurs(x, z, 34) and vers < 1.05 and math.abs(x - 14) > 11 -- la grande rue
				and math.abs(z - riviere(x)) > 33 and (V(x, SOL, z) - eglise).Magnitude > 62 and (V(x, SOL, z) - place).Magnitude > 44
				and not (basse and (r + c) % 3 == 0) then
				local nom = MAISONS[math.floor(t() * #MAISONS) + 1]
				local tourne = if x < 14 then rad(-90) else rad(90)
				if r % 3 == 1 then
					tourne = if t() < 0.5 then 0 else math.pi
				end
				local cf = ORIGINE * CF(x, SOL, z) * A(0, tourne + (t() - 0.5) * 0.24, 0)
				k:modele(g, cf, nom, { t = math.floor(t() * 18) + 1, k = 0.94 + t() * 0.2, persistant = true })
				table.insert(toits, V(x, SOL + 42, z))
				n += 1
				if n % 7 == 3 and fumees < (if basse then 4 else 9) then
					fumees += 1
					local p = k:bloc(g, ORIGINE * CF(x + 4, SOL + 50, z), V(2, 1, 2), M.SmoothPlastic, OMBRE, { a = 1, coll = false, ombre = false })
					local e = Effets.emetteur("fumeeNoire", 1.5, p)
					e.Color = ColorSequence.new(rgb(204, 184, 170), rgb(236, 214, 196))
					e.Rate, e.Enabled, e.Lifetime = 1.8, true, NumberRange.new(9, 14)
					e:Emit(4)
				end
				if n % 14 == 0 and not pause() then
					return false
				end
			end
		end
	end
	for i = 0, 11 do -- des arbres le long des quais
		local x = -230 + i * 42
		local z = riviere(x) + (if i % 2 == 0 then 27 else -27)
		if dansLesMurs(x, z, 30) then
			k:modele(g, ORIGINE * CF(x, SOL, z) * A(0, i, 0), if i % 3 == 0 then "peuplier" else "hetre", { k = 1.1, persistant = true })
		end
	end
	return pause()
end

-------------------------------------------------------------- Le joueur, debout sur le mur
local function cleTenue(): string
	local e = Contexte.profil and Contexte.profil.equipe or {}
	local l = {}
	for place, id in e do
		table.insert(l, place .. "=" .. tostring(id))
	end
	table.sort(l)
	return table.concat(l, ";")
end
local habille = 0
local function vetir()
	local moi, cle = monde, cleTenue()
	if not moi or (heros and heros.cle == cle) then
		return
	end
	habille += 1
	local tour = habille
	task.spawn(function()
		local m = Soldat.equipe()
		if not m or monde ~= moi or tour ~= habille then
			if m then
				m:Destroy()
			end
			return
		end
		Soldat.poser(m, Soldat.HEROS)
		local change = heros ~= nil
		if heros then
			heros.m:Destroy()
		end
		local joints: { [string]: Motor6D } = {}
		for _, j in m:GetDescendants() do
			if j:IsA("Motor6D") then
				joints[j.Name] = j
			end
		end
		local h = m:FindFirstChildOfClass("Humanoid")
		local r = m:FindFirstChild("HumanoidRootPart") :: BasePart
		heros = { m = m, pans = Soldat.pans(m), joints = joints, cle = cle, haut = (if h then h.HipHeight else 2) + r.Size.Y / 2, tour = if heros then heros.tour else 0.5 }
		m:PivotTo(ORIGINE * CF(PLACE + V(0, heros.haut, 0)) * A(0, math.pi + heros.tour, 0))
		m.Parent = kit.racine
		if change and Contexte.ecran == "menu" then
			-- Un objet équipé se voit tout de suite : petit éclat sur le personnage.
			local p = (ORIGINE * CF(PLACE + V(0, 3, 0))).Position
			Effets.souffle("eclat", p, 8, 0.35)
			Effets.souffle("vapeur", p, 4, 0.3)
		end
	end)
end
Contexte.sur("profil", vetir)

-------------------------------------------------------------- Les soldats qui passent
local function catmull(p: { Vector3 }, u: number): Vector3
	local i = math.clamp(math.floor(u), 0, #p - 2)
	local f = u - i
	local a, b, c, d = p[math.max(1, i)], p[i + 1], p[i + 2], p[math.min(#p, i + 3)]
	return (b * 2 + (c - a) * f + (a * 2 - b * 5 + c * 4 - d) * f * f + (b * 3 - a - c * 3 + d) * f * f * f) * 0.5
end
local function recruter(moi: any)
	local n = if Contexte.options.qualite == "basse" then 1 elseif Contexte.options.qualite == "moyenne" then 2 else 3
	for i = 1, n do
		local m = Soldat.brut()
		if not m or monde ~= moi then
			return
		end
		Tenues.habiller(m, TENUES[i])
		Tenues.equiper(m)
		Soldat.poser(m, Soldat.VOL)
		local cables = {}
		local eq = m:FindFirstChild("Equipement")
		for _, bec in { "BecG", "BecD" } do
			local p = eq and eq:FindFirstChild(bec, true)
			local a = p and p:FindFirstChild("Cable")
			if a and a:IsA("Attachment") then
				local fin = Instance.new("Attachment")
				local b = Instance.new("Beam")
				b.Attachment0, b.Attachment1, b.Width0, b.Width1 = a, fin, 0.22, 0.22
				b.FaceCamera, b.LightInfluence, b.Segments = true, 1, 1
				b.Color = ColorSequence.new(rgb(30, 26, 26))
				fin.Parent, b.Parent = kit.ancre, kit.ancre
				table.insert(cables, { b = b, fin = fin, fil = 0 })
			end
		end
		local gaz = nil
		local jet = eq and eq:FindFirstChild("GazD", true)
		if jet then
			gaz = Effets.emetteur("gaz", 1.4, jet)
			gaz.Rate, gaz.EmissionDirection = 26, Enum.NormalId.Back
		end
		m:PivotTo(ORIGINE * CF(0, -400, 0))
		m.Parent = kit.racine
		table.insert(coureurs, { m = m, pans = Soldat.pans(m), cables = cables, gaz = gaz, depart = os.clock() + 3 + i * 5, phase = i * 2.1, route = nil, u = 0 })
		task.wait()
	end
end
local function courir(s: any, dt: number, t: number)
	if not s.route then
		if t < s.depart then
			return
		end
		s.route = ROUTES[math.random(#ROUTES)]
		s.u, s.accroche = 0, -1
		if s.gaz then
			s.gaz.Enabled = true
		end
	end
	local r = s.route
	s.u += dt * (0.62 + 0.24 * sin(s.u * math.pi * 2 - 0.6)) -- il accélère dans le creux de chaque balancé
	if s.u >= #r - 1 then
		s.route, s.depart = nil, t + 5 + math.random() * 9
		s.m:PivotTo(ORIGINE * CF(0, -400, 0))
		if s.gaz then
			s.gaz.Enabled = false
		end
		for _, c in s.cables do
			c.b.Enabled = false
		end
		return
	end
	local p, q = catmull(r, s.u), catmull(r, math.min(#r - 1.001, s.u + 0.06))
	local suite = catmull(r, math.min(#r - 1.001, s.u + 0.3))
	local dir = Maths.unite(q - p, V(0, 0, -1))
	local virage = dir:Cross(Maths.unite(suite - p, dir)).Y
	s.m:PivotTo(ORIGINE * CFrame.lookAt(p, p + dir) * A(0, 0, math.clamp(virage * 3, -0.9, 0.9)))
	Soldat.cape(s.pans, t, 0.62, s.phase)
	-- Un nouveau point d'accroche à chaque balancé : le toit le mieux placé devant lui.
	local i = math.floor(s.u + 0.35)
	if i ~= s.accroche then
		s.accroche = i
		local but = p + dir * 58 + V(0, 16, 0)
		for k, c in s.cables do
			local cote = dir:Cross(V(0, 1, 0)) * (if k == 1 then -26 else 26)
			local mieux, d = but + cote, math.huge
			for _, x in toits do
				local e = (x - but - cote).Magnitude
				if e < d then
					mieux, d = x, e
				end
			end
			c.but, c.fil = mieux, 0
			c.b.Enabled = true
		end
	end
	for _, c in s.cables do
		c.fil = math.min(1, c.fil + dt * 5)
		c.fin.WorldPosition = ORIGINE * (p:Lerp(c.but, c.fil))
	end
end

-------------------------------------------------------------- Le titan au loin
local function lacher(moi: any)
	local nom = TITANS[math.random(#TITANS)]
	Modeles.preparer(nom)
	if monde ~= moi or titan then
		return
	end
	local sens = if math.random() < 0.5 then 1 else -1
	local taille = if nom == "bestial" then 118 else 108
	local depart = V(-250 * sens, SOL - 4, -705)
	local racine = ORIGINE * CF(depart) * A(0, -sens * rad(90), 0)
	local c = Corps.nouveau(nom, taille, 5, racine)
	c:teinter(rgb(226, 188, 160))
	titan = { c = c, p = depart, sens = sens, vitesse = 17 }
	c.surPas = function()
		if titan and math.abs(titan.p.X) < 190 then
			-- Le sol tremble jusqu'ici, un tout petit peu.
			titan.choc = 1
			Sons.jouer("pas_titan", (ORIGINE * CF(titan.p * 0.2)).Position, 0.35, 0.6)
			Effets.souffle("poussiere", (ORIGINE * CF(titan.p)).Position, 3, 3.4)
		end
	end
end
local choc = 0
local function marcher(dt: number, t: number)
	if not titan then
		if t > prochainTitan then
			prochainTitan = math.huge
			task.spawn(lacher, monde)
		end
		return
	end
	titan.p += V(titan.sens * titan.vitesse * dt, 0, 0)
	if titan.choc then
		choc, titan.choc = 1, nil
	end
	if titan.p.X * titan.sens > 260 then
		titan.c:detruire()
		titan, prochainTitan = nil, t + 22 + math.random() * 20
		return
	end
	local racine = ORIGINE * CF(titan.p) * A(0, -titan.sens * rad(90), 0)
	titan.c:avancer(dt, racine, ORIGINE:VectorToWorldSpace(V(titan.sens * titan.vitesse, 0, 0)), { rythme = 0.5, cible = ORIGINE * V(0, 0, 0) })
end

-------------------------------------------------------------- Monter et démonter
function Decor.montrer()
	if monde then
		return
	end
	local k = KitMap.nouveau("Accueil", 23)
	kit, monde = k, k.racine
	local moi = monde
	toits = {}
	Ambiance.appliquer(AMBIANCE, false)
	-- Selon le soleil réel de Roblox, la scène se tourne toujours face à lui.
	local s = Lighting:GetSunDirection()
	if typeof(s) == "Vector3" and Maths.plat(s).Magnitude > 0.2 then
		ORIGINE = CF(9000, 260, 9000) * A(0, math.atan2(-s.X, -s.Z) - rad(11), 0)
		Decor.origine = ORIGINE
	end
	local ancre = k:bloc(nil, ORIGINE * CF(0, -300, 0), V(1, 1, 1), M.SmoothPlastic, OMBRE, { a = 1, coll = false, ombre = false })
	k.ancre = ancre
	balcon(k)
	local g = k:dossier("Mur", nil, true)
	bord(k, g, GAUCHE, 1)
	bord(k, g, DROITE, -1)
	for _, p in GAUCHE do
		table.insert(toits, p + V(0, -2, 0))
	end
	for _, p in DROITE do
		table.insert(toits, p + V(0, -2, 0))
	end
	k.racine.Parent = workspace
	Decor.pret = false
	-- Une lumière douce de face : le joueur ne reste pas dans l'ombre du soleil couchant.
	local l1 = k:bloc(nil, ORIGINE * CF(PLACE + V(-4, 6, 8)), V(1, 1, 1), M.SmoothPlastic, OMBRE, { a = 1, coll = false, ombre = false })
	local lampe = Instance.new("PointLight")
	lampe.Color, lampe.Range, lampe.Brightness, lampe.Shadows = rgb(255, 214, 176), 17, 1.5, false
	lampe.Parent = l1
	-- De la poussière dorée passe dans la lumière.
	local vent = k:bloc(nil, ORIGINE * CF(4, -2, -26), V(46, 16, 30), M.SmoothPlastic, OMBRE, { a = 1, coll = false, ombre = false })
	local grains = Effets.emetteur("braise", 0.55, vent)
	grains.Color = ColorSequence.new(rgb(255, 222, 164))
	grains.Rate, grains.Enabled, grains.Lifetime = if Contexte.options.qualite == "basse" then 5 else 14, true, NumberRange.new(4, 8)
	grains.Speed, grains.Acceleration = NumberRange.new(0.6, 2), ORIGINE:VectorToWorldSpace(V(0.9, 0.1, 0.2))
	vetir()
	prochainTitan = os.clock() + 5
	task.spawn(function()
		local fait = ville(k, function(): boolean
			task.wait()
			return monde == moi
		end)
		if fait then
			Decor.pret = true
			recruter(moi)
		end
	end)
end

function Decor.corps(): { any }
	return if titan then { titan } else {}
end
function Decor.heros(): Model?
	return heros and heros.m
end
-- Pour les essais : fait venir le titan tout de suite.
function Decor.appeler()
	prochainTitan = 0
end

function Decor.cacher()
	if not monde then
		return
	end
	if titan then
		titan.c:detruire()
	end
	for _, o in oiseaux do
		o.o:rendre()
	end
	local m = monde
	titan, heros, coureurs, oiseaux, toits = nil, nil, {}, {}, {}
	monde, kit = nil, nil
	m:Destroy()
end

-------------------------------------------------------------- Caméra : elle respire, suit un peu la souris, et laisse la place aux fenêtres
-- oeil : place de la caméra par rapport au joueur. x : où il apparaît, de -1 (à gauche) à 1 (à droite). tourne : vers où il regarde.
local VUES: { [string]: any } = {
	accueil = { oeil = V(-2.95, 5.2, 14.6), x = 0.25, bas = rad(-8.5), champ = 50, tourne = 0.62 },
	inventaire = { oeil = V(-1.6, 4.1, 14.6), x = 0.7, bas = rad(-8), champ = 40, tourne = 0.16 },
	fenetre = { oeil = V(-6, 6.6, 15.6), x = 0.62, bas = rad(-9), champ = 50, tourne = 0.62 },
}
local vue = "accueil"
local ici = { oeil = V(-2.95, 7.4, 24), x = 0.1, bas = rad(-3), champ = 56 }
function Decor.regarder(nom: string)
	vue = nom
end
-- L'entrée dans le jeu : la caméra sort des nuages, passe au-dessus du mur, découvre la ville, puis descend jusqu'au joueur.
local DUREE = Mv.Scenes.arrivee
local ARRIVEE: { { any } } = {
	{ 0, V(-46, 82, 128), V(18, 40, -200), 62 },
	{ DUREE * 0.3, V(-36, 62, 82), V(14, 8, -220), 62 },
	{ DUREE * 0.58, V(-18, 33, 42), V(10, -28, -230), 60 },
	{ DUREE, V(-5, 9, 20), V(4, -4, -60), 56 },
}
local arrivee = nil :: number?
function Decor.arriver()
	arrivee = os.clock()
	ici = { oeil = V(-2.95, 9.5, 27), x = 0.05, bas = rad(-2), champ = 58 }
	if not monde then
		return
	end
	-- De vrais nuages à traverser.
	local bancs: { { any } } = { { V(-44, 70, 96), V(90, 26, 60), 30 }, { V(-20, 44, 74), V(120, 10, 40), 18 }, { V(56, 56, 50), V(60, 20, 50), 12 } }
	for i, n in bancs do
		local b = kit:bloc(nil, ORIGINE * CF(n[1]), n[2], M.SmoothPlastic, OMBRE, { a = 1, coll = false, ombre = false })
		local e = Effets.emetteur("vapeur", 5, b)
		e.Color, e.LightEmission = ColorSequence.new(rgb(255, 236, 214), rgb(248, 214, 190)), 0.1
		e.Speed, e.Acceleration, e.Lifetime = NumberRange.new(0.5, 2), V(1, 0.2, 0), NumberRange.new(5, 9)
		e:Emit(if Contexte.options.qualite == "basse" then n[3] // 2 else n[3])
		e.Rate, e.Enabled = if i == 1 then 5 else 2, true
		task.delay(DUREE * 0.7, function()
			e.Enabled = false
		end)
		task.delay(DUREE + 9, function()
			b:Destroy()
		end)
	end
end
-- Un clic : la caméra va tout de suite au joueur.
function Decor.passer()
	arrivee = nil
end
function Decor.arrive(): boolean
	return arrivee == nil
end
-- Le joueur salue, le poing sur le cœur.
local salut = -1e9
function Decor.saluer()
	salut = os.clock()
end
local decalage = Vector2.zero
function Decor.camera(dt: number, _cf: CFrame, _f: number): (CFrame, number)
	local t = os.clock()
	local cam = workspace.CurrentCamera
	local taille = if cam then cam.ViewportSize else Vector2.new(1280, 720)
	local but = Vector2.zero
	if Contexte.ecran == "menu" and UserInputService.MouseEnabled then
		local s = UserInputService:GetMouseLocation()
		but = Vector2.new(math.clamp(s.X / math.max(1, taille.X), 0, 1) - 0.5, math.clamp(s.Y / math.max(1, taille.Y), 0, 1) - 0.5)
	end
	decalage = decalage:Lerp(but, 1 - math.exp(-2.5 * dt))
	local v = VUES[vue] or VUES.accueil
	local k = Maths.lissage(3.2, dt)
	ici.oeil, ici.x, ici.bas, ici.champ = ici.oeil:Lerp(v.oeil, k), melange(ici.x, v.x, k), melange(ici.bas, v.bas, k), melange(ici.champ, v.champ, k)
	local lent = V(sin(t * 0.11) * 0.7 + decalage.X * 0.9, sin(t * 0.17) * 0.22 - decalage.Y * 0.5, sin(t * 0.07) * 0.5)
	local oeil = PLACE + ici.oeil + lent
	-- Le joueur garde sa place à l'écran, sur un téléphone comme sur un grand écran.
	local alpha = math.atan2(PLACE.X - oeil.X, oeil.Z - PLACE.Z)
	local beta = math.atan(ici.x * math.tan(rad(ici.champ / 2)) * taille.X / math.max(1, taille.Y))
	choc = math.max(0, choc - dt * 2.4)
	local secousse = choc * choc * Contexte.confort() * 0.0042
	local vue = ORIGINE * CF(oeil) * A(0, beta - alpha - decalage.X * 0.02, 0) * A(ici.bas - decalage.Y * 0.015 + sin(t * 47) * secousse, 0, sin(t * 39) * secousse * 0.6)
	if arrivee then
		local a = t - arrivee
		if a >= DUREE then
			arrivee = nil
		else
			-- Une seule courbe, du ciel jusqu'à la vue de l'accueil.
			local i = 1
			while i < #ARRIVEE - 1 and a > ARRIVEE[i + 1][1] do
				i += 1
			end
			local p, q = ARRIVEE[i], ARRIVEE[i + 1]
			local avant, apres = ARRIVEE[math.max(1, i - 1)], ARRIVEE[math.min(#ARRIVEE, i + 2)]
			local h = q[1] - p[1]
			local u = (a - p[1]) / h
			local u2, u3 = u * u, u * u * u
			local function courbe(n: number): any
				return p[n] * (2 * u3 - 3 * u2 + 1) + (q[n] - avant[n]) / (q[1] - avant[1]) * h * (u3 - 2 * u2 + u) + q[n] * (3 * u2 - 2 * u3) + (apres[n] - p[n]) / (apres[1] - p[1]) * h * (u3 - u2)
			end
			local o, r = ORIGINE * (courbe(2) :: Vector3), ORIGINE * (courbe(3) :: Vector3)
			local rejoint = Maths.doux(Maths.plage(a, DUREE * 0.5, DUREE))
			return CFrame.lookAt(o, r):Lerp(vue, rejoint), melange(courbe(4), ici.champ, rejoint)
		end
	end
	return vue, ici.champ
end

function Decor.avancer(dt: number)
	if not monde then
		return
	end
	local t = os.clock()
	marcher(dt, t)
	if heros then
		local tourne = (VUES[vue] or VUES.accueil).tourne
		heros.tour = melange(heros.tour, tourne, Maths.lissage(3.5, dt))
		heros.m:PivotTo(ORIGINE * CF(PLACE + V(0, heros.haut, 0)) * A(0, math.pi + heros.tour, 0))
		Soldat.cape(heros.pans, t, 0.5)
		-- Il respire, bouge un peu les épaules et tourne la tête.
		local j = heros.joints
		local souffle = sin(t * 1.5)
		for nom, a in { Waist = A(rad(0.9) * souffle, rad(2) * sin(t * 0.31), 0), Neck = A(rad(-0.8) * souffle, rad(7) * sin(t * 0.23 + 1), 0), RightShoulder = A(rad(1.4) * souffle, 0, rad(0.8) * souffle), LeftShoulder = A(rad(1.4) * souffle, 0, rad(-0.8) * souffle) } do
			if j[nom] then
				j[nom].Transform = a
			end
		end
		-- Le salut : le bras part, le poing claque sur le cœur, tient, puis revient.
		local s = t - salut
		if s < 2.2 then
			local k = Maths.doux(Maths.plage(s, 0.1, 0.34)) * (1 - Maths.doux(Maths.plage(s, 1.6, 2.1)))
			local coup = 1 + 0.06 * math.exp(-(s - 0.34) * 9) * (if s > 0.34 then 1 else 0)
			local gestes: { [string]: Vector3 } = { Waist = V(7, 4, 0), Neck = V(6, -3, 0), RightShoulder = V(33, 70, 12), RightElbow = V(97 * coup, 0, 0), RightWrist = V(0, 0, 0), LeftShoulder = V(-8, 0, -6), LeftElbow = V(0, 0, 0) }
			for nom, b in gestes do
				if j[nom] then
					local pose = Soldat.HEROS[nom] or { 0, 0, 0 }
					local but = A(rad(pose[1]), rad(pose[2]), rad(pose[3])):Inverse() * A(rad(b.X), rad(b.Y), rad(b.Z))
					j[nom].Transform = (j[nom].Transform :: CFrame):Lerp(but, k)
				end
			end
		end
	end
	for _, s in coureurs do
		courir(s, dt, t)
	end
	-- Quelques oiseaux tournent au-dessus des toits.
	local voulus = if Contexte.options.qualite == "basse" then 3 else 8
	if #oiseaux < voulus then
		local o = Animaux.volant()
		if o then
			local i = #oiseaux + 1
			table.insert(oiseaux, { o = o, r = 34 + (i * 37) % 46, h = -14 + (i * 23) % 30, w = 0.2 + (i % 3) * 0.05, a = i * 0.85 + (if i > 4 then 3 else 0), c = if i > 4 then V(-80, 6, -230) else V(84, 8, -200) })
		end
	end
	for _, o in oiseaux do
		local a = o.a + t * o.w
		local p = o.c + V(cos(a) * o.r, o.h + sin(t * 0.5 + o.a) * 4, sin(a) * o.r * 0.7)
		local dir = V(-sin(a), 0, cos(a) * 0.7)
		o.o:poser(ORIGINE * CFrame.lookAt(p, p + dir) * A(0, 0, 0.28), t * 7 + o.a * 5, 0.5 + 0.5 * sin(t * 0.7 + o.a * 3))
	end
end

return Decor
