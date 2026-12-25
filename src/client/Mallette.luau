--!strict
-- La scène 3D du sérum trouvé : une mallette de métal dans le noir, la vapeur, l'éclair,
-- le sérum qui monte en tournant et la silhouette du titan derrière. Construite chez le joueur, loin des maps.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Formes = require(Vertige.Config.Formes)
local Maths = require(Vertige.Commun.Maths)
local Contexte = require(script.Parent.Contexte)
local Corps = require(script.Parent.Corps) :: any
local Effets = require(script.Parent.Effets)
local Modeles = require(script.Parent.Modeles) :: any
local Sons = require(script.Parent.Sons)
local Mallette = {}
local V, CF, A, rgb, M, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, Enum.Material, math.rad
local ORIGINE = CF(-9000, 900, 9000) -- loin de tout
Mallette.origine = ORIGINE

local DISQUES = 14
-- Les moments de la scène, en secondes.
Mallette.TEMPS = { allumage = 0.5, vapeur = 1.1, ouvre = 2.6, ouvert = 4.6, eclair = 3.9, monte = 4.2, haut = 6.4, nom = 6 }
local T = Mallette.TEMPS

export type Scene = { corps: any, avancer: (number, number) -> (), camera: (number) -> (CFrame, number), detruire: () -> () }

function Mallette.creer(id: string): Scene
	local f = Formes.Formes[id]
	local couleur: Color3 = f.couleur
	local m = Instance.new("Model")
	m.Name = "Mallette"
	local function part(cf: CFrame, t: Vector3, mat: Enum.Material, c: Color3, o: any?): BasePart
		local x: any = o or {}
		local p: BasePart
		if x.coin then
			p = Instance.new("WedgePart")
		else
			local q = Instance.new("Part")
			if x.cyl then
				q.Shape = Enum.PartType.Cylinder
			end
			p = q
		end
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Size, p.CFrame, p.Material, p.Color, p.Transparency, p.Reflectance = t, ORIGINE * cf, mat, c, x.a or 0, x.r or 0
		p.CastShadow = x.ombre ~= false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = x.dans or m
		return p
	end
	local ACIER, SOMBRE, LAITON, NUIT = rgb(96, 98, 104), rgb(44, 44, 49), rgb(170, 128, 64), rgb(5, 5, 8)
	-- La pièce : un sol de pierre mouillée et du noir tout autour.
	part(CF(0, -4, -90), V(420, 2, 260), M.Slate, rgb(30, 29, 33), { r = 0.12 })
	for _, x in { { CF(0, 60, -220), V(420, 220, 2) }, { CF(-200, 60, -70), V(2, 220, 300) }, { CF(200, 60, -70), V(2, 220, 300) }, { CF(0, 160, -70), V(420, 2, 300) }, { CF(0, 60, 80), V(420, 220, 2) } } :: { { any } } do
		part(x[1], x[2], M.Neon, NUIT, { ombre = false })
	end
	-- La lueur derrière le titan : des disques de lumière très légers, l'un sur l'autre.
	local lueurs: { BasePart } = {}
	for i = 1, DISQUES do
		local r = 26 + (i / DISQUES) ^ 1.25 * 190
		table.insert(lueurs, part(CF(0, 24, -212 + i * 0.9) * A(0, math.pi / 2, 0), V(0.4, r, r), M.Neon, couleur, { cyl = true, a = 1, ombre = false }))
	end
	-- Le socle
	part(CF(0, -1.95, 0), V(5.4, 2.1, 3.8), M.Slate, rgb(52, 50, 54))
	part(CF(0, -0.98, 0), V(6, 0.34, 4.4), M.Slate, rgb(66, 63, 66))
	part(CF(0, -2.9, 0), V(6.2, 0.5, 4.6), M.Slate, rgb(44, 42, 46))

	-- La mallette : le fond, puis le couvercle qui tourne sur sa charnière, au fond.
	local L, P, H = 3.7, 2.3, 0.62
	local base = CF(0, -0.8, 0)
	local function coque(poser: (CFrame, Vector3, Enum.Material, Color3, any?) -> BasePart, sens: number)
		local y = sens * (H / 2)
		poser(CF(0, y + sens * (H / 2 - 0.06), 0), V(L, 0.12, P), M.DiamondPlate, ACIER) -- la grande plaque
		for _, s in { -1, 1 } do
			poser(CF(s * (L / 2 - 0.06), y, 0), V(0.12, H, P), M.Metal, ACIER)
			poser(CF(0, y, s * (P / 2 - 0.06)), V(L, H, 0.12), M.Metal, ACIER)
			for _, z in { -1, 1 } do -- coins renforcés
				poser(CF(s * (L / 2 - 0.16), y, z * (P / 2 - 0.16)), V(0.42, H + 0.08, 0.42), M.Metal, SOMBRE)
				poser(CF(s * (L / 2 - 0.16), y + sens * (H / 2 + 0.04), z * (P / 2 - 0.16)) * A(0, 0, rad(90)), V(0.08, 0.16, 0.16), M.Metal, LAITON, { cyl = true })
			end
			for _, z in { -1, 1 } do -- bandes de renfort
				poser(CF(s * 0.95, y, z * (P / 2 - 0.02)), V(0.26, H + 0.04, 0.1), M.Metal, SOMBRE)
			end
			poser(CF(s * 0.95, y + sens * (H / 2), 0), V(0.26, 0.08, P + 0.04), M.Metal, SOMBRE)
		end
	end
	coque(function(cf, t, mat, c, o)
		return part(base * CF(0, H, 0) * cf, t, mat, c, o)
	end, -1)
	-- L'intérieur : mousse sombre et creux lumineux.
	part(base * CF(0, 0.34, 0), V(L - 0.24, 0.3, P - 0.24), M.Fabric, rgb(26, 22, 26))
	local creux = part(base * CF(0, 0.5, 0), V(2.6, 0.04, 0.62), M.Neon, couleur, { ombre = false })
	local couvercle: { { p: BasePart, cf: CFrame } } = {}
	local charniere = base * CF(0, H, -P / 2)
	local function sur(cf: CFrame, t: Vector3, mat: Enum.Material, c: Color3, o: any?): BasePart
		local p = part(CFrame.identity, t, mat, c, o)
		table.insert(couvercle, { p = p, cf = CF(0, 0, P / 2) * cf })
		return p
	end
	coque(sur, 1)
	sur(CF(0, 0.1, 0), V(L - 0.24, 0.1, P - 0.24), M.Fabric, rgb(30, 24, 28))
	for _, s in { -1, 1 } do -- fermoirs
		sur(CF(s * 0.95, 0.02, P / 2 + 0.05), V(0.34, 0.34, 0.12), M.Metal, LAITON)
	end
	sur(CF(0, 0.1, P / 2 + 0.2), V(1.1, 0.14, 0.14), M.Leather, rgb(60, 40, 26)) -- poignée
	for _, s in { -1, 1 } do
		sur(CF(s * 0.52, 0.1, P / 2 + 0.1), V(0.12, 0.14, 0.3), M.Metal, LAITON)
	end
	for _, a in { 45, -45 } do -- un losange de laiton sur le dessus
		for _, s in { -1, 1 } do
			sur(CF(0, H + 0.02, 0) * A(0, rad(a), 0) * CF(0, 0, s * 0.3), V(0.68, 0.05, 0.09), M.Metal, LAITON)
		end
	end

	-- Lumières
	local function lampe(cf: CFrame, c: Color3, portee: number): PointLight
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = c, portee, 0, false
		l.Parent = part(cf, V(0.2, 0.2, 0.2), M.SmoothPlastic, NUIT, { a = 1, ombre = false })
		return l
	end
	local haute = lampe(CF(1.6, 5.2, 3.4), rgb(214, 224, 255), 14)
	local dedans = lampe(CF(0, 0.5, 0.2), couleur, 13)
	local devant = lampe(CF(1.3, 2.6, 3.2), rgb(255, 246, 232), 7)
	local arriere = lampe(CF(0, 12, -34), couleur:Lerp(rgb(255, 255, 255), 0.4), 60)

	-- Le sérum et son halo
	local fiole: BasePart = Modeles.serum(id, 2.5)
	fiole.Transparency = 1
	-- Le liquide luit : la seringue garde ses couleurs, avec un éclat à la couleur du titan.
	local eclat = Instance.new("Highlight")
	eclat.FillColor, eclat.OutlineColor = couleur, couleur:Lerp(rgb(255, 255, 255), 0.4)
	eclat.FillTransparency, eclat.OutlineTransparency, eclat.DepthMode = 1, 1, Enum.HighlightDepthMode.Occluded
	eclat.Parent = fiole
	fiole.Parent = m
	local halo = Effets.emetteur("cristal", 0.35, part(CF(0, 1, 0), V(1, 2, 1), M.SmoothPlastic, NUIT, { a = 1, ombre = false }))
	halo.Color = ColorSequence.new(couleur:Lerp(rgb(255, 255, 255), 0.4), couleur)
	halo.Acceleration, halo.Speed, halo.Lifetime = V(0, 1.4, 0), NumberRange.new(0.4, 1.4), NumberRange.new(0.8, 1.6)
	-- La vapeur sort par la fente, puis déborde.
	local fente = part(base * CF(0, H, P / 2 + 0.1), V(L - 0.6, 0.1, 0.1), M.SmoothPlastic, NUIT, { a = 1, ombre = false })
	local jets = Effets.emetteur("vapeur", 0.16, fente)
	jets.EmissionDirection = Enum.NormalId.Back
	jets.Acceleration, jets.Speed = V(0, 1.6, 0), NumberRange.new(1, 2.4)
	local nappe = Effets.emetteur("vapeur", 0.34, part(base * CF(0, 0.7, 0), V(L - 0.6, 0.1, P - 0.6), M.SmoothPlastic, NUIT, { a = 1, ombre = false }))
	nappe.Acceleration, nappe.Speed = V(0, -0.9, 0.8), NumberRange.new(1.2, 2.6)
	local brume = Effets.emetteur("vapeur", 2.6, part(CF(0, 0, -46), V(90, 1, 20), M.SmoothPlastic, NUIT, { a = 1, ombre = false }))
	brume.Color, brume.Acceleration, brume.Lifetime = ColorSequence.new(rgb(70, 72, 86)), V(0, 0.6, 0), NumberRange.new(5, 8)

	-- La silhouette du titan : son vrai modèle, tout noir, éclairé par derrière.
	local taille = if f.quadrupede then 74 else math.clamp(f.taille, 42, 70)
	local loin = math.min(140, taille * (if f.quadrupede then 1.25 else 1.95)) -- à quatre pattes, il se tient plus près
	local pied = ORIGINE * CF(0, -3, -loin) * A(0, math.pi, 0)
	local corps = Corps.nouveau(f.modele or "marteau", taille, 5, pied)
	corps:teinter(rgb(10, 9, 12))
	local contour = Instance.new("Highlight")
	contour.FillColor, contour.FillTransparency, contour.OutlineColor, contour.OutlineTransparency = rgb(4, 4, 6), 0, couleur, 1
	contour.DepthMode = Enum.HighlightDepthMode.Occluded
	-- Une brume éclairée par derrière adoucit la lueur.
	local contre = Effets.emetteur("vapeur", 5, part(CF(0, 26, -loin - 14), V(110, 46, 1), M.SmoothPlastic, NUIT, { a = 1, ombre = false }))
	contre.Color, contre.LightEmission, contre.LightInfluence = ColorSequence.new(couleur:Lerp(rgb(20, 20, 26), 0.55)), 0.7, 0
	contre.Lifetime, contre.Speed, contre.Acceleration = NumberRange.new(3, 5), NumberRange.new(0.5, 2), V(0, 0.4, 0)
	m.Parent = workspace

	local fait: { [string]: boolean } = {}
	local function une(nom: string, t: number, quand: number, action: () -> ())
		if t >= quand and not fait[nom] then
			fait[nom] = true
			action()
		end
	end
	local coup = 0 -- l'éclat de l'éclair, qui retombe
	local reduit = Contexte.options.flashs == true
	local function frapper(x: number, force: number)
		coup = force * (if reduit then 0.35 else 1)
		Sons.jouer("serum_eclair", nil, force, 0.9 + math.random() * 0.2)
		Effets.eclair((ORIGINE * CF(x, -3, -160)).Position, (ORIGINE * CF(x * 0.5, 150, -170)).Position, couleur:Lerp(rgb(255, 255, 255), 0.3), 1.2, if reduit then 0.7 else 0.42)
	end
	local battement = 0.35
	return {
		corps = corps,
		avancer = function(t: number, dt: number)
			-- Le cœur bat, de plus en plus vite jusqu'à l'ouverture.
			if t >= battement and t < T.haut then
				battement = t + math.max(0.52, 1 - t * 0.09)
				Sons.jouer("serum_coeur", nil, 0.7 + t * 0.07, 0.7)
				task.delay(0.17, Sons.jouer, "serum_coeur", nil, 0.45 + t * 0.06, 0.62)
			end
			une("vapeur", t, T.vapeur, function()
				jets.Enabled, jets.Rate = true, 26
				brume.Enabled, brume.Rate = true, 5
				Sons.jouer("serum_souffle", nil, 0.7, 1.3)
			end)
			une("declic", t, T.ouvre - 0.12, function()
				Sons.jouer("serum_declic", nil, 1, 0.6)
			end)
			une("ouvre", t, T.ouvre + 0.1, function()
				nappe.Enabled, nappe.Rate = true, 20
				jets.Rate = 6
				Sons.jouer("vapeur", nil, 0.5, 1.2)
			end)
			une("eclair", t, T.eclair, function()
				frapper(44, 1)
			end)
			une("eclair2", t, T.eclair + 0.22, function()
				if not reduit then
					frapper(-52, 0.7)
				end
			end)
			une("monte", t, T.monte, function()
				halo.Enabled, halo.Rate = true, 16
				contre.Enabled, contre.Rate = true, 9
				Sons.jouer("serum_gronde", nil, 0.8, 0.8)
			end)
			une("nom", t, T.nom, function()
				frapper(-30, 0.8)
			end)
			coup = math.max(0, coup - dt * 2.6)
			local allume = Maths.doux(Maths.borne01((t - T.allumage) / 1.2))
			local ouvert = Maths.doux(Maths.borne01((t - T.ouvre) / (T.ouvert - T.ouvre)))
			local monte = Maths.doux(Maths.borne01((t - T.monte) / (T.haut - T.monte)))
			for _, x in couvercle do
				x.p.CFrame = ORIGINE * charniere * A(-rad(112) * ouvert, 0, 0) * x.cf
			end
			creux.Transparency = 1 - ouvert
			haute.Brightness = 2.4 * allume + coup * 2
			dedans.Brightness = ouvert * (2.6 + math.sin(t * 5) * 0.35)
			devant.Brightness = 2.6 * monte
			eclat.FillTransparency, eclat.OutlineTransparency = 1 - (0.2 + 0.08 * math.sin(t * 4)) * monte, 1 - 0.7 * monte
			arriere.Brightness = 5 * coup + 0.8 * monte
			-- Le fond s'éclaire derrière le titan : c'est ce qui dessine sa silhouette.
			local ciel = math.min(1, 0.4 * monte + coup * 0.8)
			for _, p in lueurs do
				p.Transparency, p.Color = 1 - 0.09 * ciel - 0.08 * coup, couleur:Lerp(rgb(255, 250, 244), 0.25 + coup * 0.5)
			end
			contour.OutlineTransparency = 1 - math.min(0.85, monte * 0.7 + coup)
			if not contour.Parent and corps.v then
				contour.Parent = corps.v.modele
			end
			corps:avancer(dt, pied, Vector3.zero, { cible = (ORIGINE * CF(0, 1, 0)).Position, rythme = 0.5 })
			fiole.Transparency = if t < T.ouvre then 1 else 0
			-- Couché dans la mousse, il se redresse en montant, puis tourne sur lui-même.
			local debout = Maths.doux(Maths.borne01((t - T.monte) / 1))
			fiole.CFrame = ORIGINE * CF(0, -0.28 + 1.95 * monte + math.sin(t * 1.6) * 0.05 * monte, 0.1) * A(0, t * 1.5 * monte, 0) * A(0, 0, rad(90) * (1 - debout) + rad(9) * debout)
		end,
		camera = function(t: number): (CFrame, number)
			local proche = Maths.doux(Maths.borne01(t / T.ouvre))
			local leve = Maths.doux(Maths.borne01((t - T.monte) / 2.2))
			local oeil = V(math.sin(t * 0.35) * 0.35, 2.5 - 0.5 * proche - 0.9 * leve, 9.4 - 2.6 * proche + 1 * leve)
			local vers = V(0, -0.35 + 1.95 * leve, 0)
			return ORIGINE * CFrame.lookAt(oeil, vers) * CF(0, 0, -coup * 0.12), 44 + 4 * leve
		end,
		detruire = function()
			corps:detruire()
			m:Destroy()
		end,
	}
end

return Mallette
