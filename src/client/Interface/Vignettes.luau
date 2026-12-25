--!strict
-- Les petites images des objets : chaque objet est fabriqué en 3D, vu de près. Aucune image à importer.
-- Un skin de titan montre le portrait du titan, teint à la couleur du skin.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Butin = require(Vertige.Config.Boutique)
local Noms = require(Vertige.Config.Noms)
local Harnais = require(Vertige.Commun.Harnais)
local Tenues = require(Vertige.Commun.Tenues)
local Kit = require(script.Parent.Kit)
local Images = require(script.Parent.Parent.Images)
local Modeles = require(script.Parent.Parent.Modeles) :: any
local Soldat = require(script.Parent.Parent.Soldat)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local V, CF, A, rgb, M, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, Enum.Material, math.rad
local Vignettes = {}

local function part(m: Instance, cf: CFrame, t: Vector3, mat: Enum.Material, c: Color3, forme: string?, tr: number?): BasePart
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
	p.Anchored, p.CanCollide, p.Size, p.CFrame, p.Material, p.Color, p.Transparency = true, false, t, cf, mat, c, tr or 0
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = m
	return p
end
local COUCHE = A(0, 0, math.pi / 2) -- cylindre debout

-- Ce qu'on montre : modèle, place de la caméra, point visé, angle de vue.
export type Scene = { m: Model, oeil: Vector3, vers: Vector3, angle: number }
local METAUX = { commun = rgb(120, 122, 126), rare = rgb(176, 136, 76), epique = rgb(96, 104, 140), legendaire = rgb(214, 172, 84), mythique = rgb(170, 60, 50) } :: { [string]: Color3 }
local FABRIQUES: { [string]: (string, any) -> Scene? } = {}

local function lames(o: any): Scene?
	local m = Instance.new("Model")
	local a = Harnais.apparence(o.look or { lame = METAUX[o.rarete]:Lerp(rgb(210, 216, 224), 0.55), lame2 = METAUX[o.rarete]:Lerp(rgb(160, 168, 178), 0.3), laiton = METAUX[o.rarete] })
	local pied = part(m, CFrame.identity, V(0.2, 0.2, 0.2), M.Metal, a.sombre, nil, 1)
	for _, s in { -1, 1 } do
		local g = CF(-s * 1.28, 0, s * 0.14) * A(0, 0, -s * 0.5) * A(0, rad(90 - s * 14), 0)
		local lame = Instance.new("Model")
		lame.Parent = m
		Harnais.lame(lame, pied, g, a)
		part(m, g, V(0.24, 0.94, 0.3), M.Leather, a.cuir)
		for i = -1, 1 do
			part(m, g * CF(0, i * 0.26, 0), V(0.28, 0.07, 0.34), M.Leather, a.sombre)
		end
		part(m, g * CF(0, 0.56, 0), V(0.32, 0.26, 0.66), M.Metal, a.laiton)
		part(m, g * CF(0, -0.54, 0), V(0.3, 0.16, 0.44), M.Metal, a.metal)
	end
	return { m = m, oeil = V(0, 2.6, -11.6), vers = V(0, 2.42, 0), angle = 30 }
end
FABRIQUES.lames = function(_, o)
	return lames(o)
end
FABRIQUES.skin_lames = FABRIQUES.lames
FABRIQUES.skin_equipement = function(_, o)
	local m = Instance.new("Model")
	local a = Harnais.apparence(o.look)
	local bas = part(m, CFrame.identity, V(2, 0.4, 1), M.SmoothPlastic, a.cuir, nil, 1)
	Harnais.mecanisme(m, bas, a)
	part(m, CF(0, 0.1, 0.36), V(2.7, 0.36, 0.2), M.Leather, a.cuir)
	for _, s in { -1, 1 } do -- les deux bonbonnes
		local b = CF(s * 1.75, -0.1, 0.5) * A(0, 0, s * 0.16)
		part(m, b * COUCHE, V(1.7, 0.62, 0.62), M.Metal, a.clair, "cyl")
		part(m, b * CF(0, 0.85, 0), V(0.61, 0.61, 0.61), M.Metal, a.clair, "boule")
		for _, y in { -0.55, 0.5 } do
			part(m, b * CF(0, y, 0) * COUCHE, V(0.14, 0.7, 0.7), M.Metal, a.sombre, "cyl")
		end
		part(m, b * CF(0, 1.2, 0) * COUCHE, V(0.3, 0.24, 0.24), M.Metal, a.laiton, "cyl")
	end
	return { m = m, oeil = V(2.2, 1.7, 7.4), vers = V(0, 0.1, 0.4), angle = 30 }
end
FABRIQUES.reservoir = function(id, o)
	local m = Instance.new("Model")
	local c = METAUX[o.rarete]
	local places: { number } = if id == "reservoir_double" then { -0.55, 0.55 } else { 0 }
	for _, s in places do
		local b = CF(s, 0, 0) * A(0, 0, if s == 0 then -0.3 else -0.12)
		part(m, b * COUCHE, V(2.6, 1.05, 1.05), M.Metal, c, "cyl")
		part(m, b * CF(0, 1.3, 0), V(1.04, 1.04, 1.04), M.Metal, c, "boule")
		part(m, b * CF(0, -1.3, 0), V(1.04, 1.04, 1.04), M.Metal, c, "boule")
		for _, y in { -0.8, 0.75 } do
			part(m, b * CF(0, y, 0) * COUCHE, V(0.2, 1.16, 1.16), M.Metal, rgb(48, 46, 48), "cyl")
		end
		part(m, b * CF(0, 1.98, 0) * COUCHE, V(0.42, 0.34, 0.34), M.Metal, rgb(206, 166, 96), "cyl")
		part(m, b * CF(0, 2.24, 0), V(0.8, 0.12, 0.16), M.Metal, rgb(206, 166, 96))
		part(m, b * CF(0, 0, -0.56) * A(rad(90), 0, 0) * COUCHE, V(0.1, 0.46, 0.46), M.Metal, rgb(232, 226, 210), "cyl") -- cadran
		part(m, b * CF(0.05, 0.06, -0.63) * A(0, 0, 0.7), V(0.05, 0.26, 0.04), M.Metal, rgb(170, 40, 30))
	end
	return { m = m, oeil = V(0, 0.9, -9.6), vers = V(0, 0.2, 0), angle = 32 }
end
FABRIQUES.bobine = function(_, o)
	local m = Instance.new("Model")
	local c = METAUX[o.rarete]
	local b = A(0, 0.6, 0) * A(0.25, 0, 0)
	for _, x in { -0.55, 0.55 } do
		part(m, b * CF(x, 0, 0), V(0.16, 2.3, 2.3), M.Metal, c, "cyl")
		part(m, b * CF(x * 1.22, 0, 0), V(0.08, 1.5, 1.5), M.Metal, rgb(48, 46, 48), "cyl")
		for i = 0, 4 do
			part(m, b * CF(x * 1.3, 0, 0) * A(i * math.pi * 0.4, 0, 0) * CF(0, 0.62, 0), V(0.06, 0.4, 0.14), M.Metal, rgb(206, 166, 96))
		end
	end
	local fil = if o.rarete == "commun" then rgb(196, 164, 116) else rgb(150, 156, 166)
	for i = 0, 6 do -- le câble enroulé
		part(m, b * CF(-0.42 + i * 0.14, 0, 0), V(0.13, 1.74 + (i % 2) * 0.08, 1.74 + (i % 2) * 0.08), if o.rarete == "commun" then M.Fabric else M.Metal, fil:Lerp(rgb(0, 0, 0), (i % 2) * 0.2), "cyl")
	end
	part(m, b * CF(0.1, -0.9, -1.2) * A(0.5, 0, 0), V(0.12, 0.12, 1.4), M.Metal, fil)
	part(m, b * CF(0.1, -1.24, -1.86) * A(0.5 - math.pi / 2, 0, 0), V(0.2, 0.6, 0.3), M.Metal, rgb(214, 220, 228), "coin")
	return { m = m, oeil = V(0, 0.4, -7.6), vers = V(0, -0.08, 0), angle = 30 }
end
FABRIQUES.cape = function(_, o)
	local m = Instance.new("Model")
	local c: Color3 = o.couleur
	for i = -3, 3 do -- les plis
		local x = i / 3
		part(m, CF(x * 1.02, -0.2, math.cos(i * 1.9) * 0.16) * A(rad(5), math.cos(i * 1.9) * 0.34, x * 0.13), V(0.46, 3.7 - math.abs(x) * 0.35, 0.12), M.Fabric, c:Lerp(if i % 2 == 0 then rgb(0, 0, 0) else rgb(255, 255, 255), if i % 2 == 0 then 0.18 else 0.05))
	end
	part(m, CF(0, 1.72, -0.02), V(1.7, 0.34, 0.6), M.Fabric, c:Lerp(rgb(0, 0, 0), 0.1))
	part(m, CF(0, 1.72, -0.36) * A(rad(90), 0, 0) * COUCHE, V(0.12, 0.34, 0.34), M.Metal, rgb(214, 172, 84), "cyl")
	local clair = rgb(226, 220, 208)
	for _, s in { -1, 1 } do -- l'emblème
		part(m, CF(s * 0.3, 0.5, -0.3) * A(0, 0, s * -0.5), V(0.66, 0.13, 0.05), M.Fabric, clair)
		part(m, CF(s * 0.26, 0.24, -0.3) * A(0, 0, s * -0.5), V(0.46, 0.11, 0.05), M.Fabric, clair)
	end
	part(m, CF(0, 0.16, -0.3), V(0.12, 0.84, 0.05), M.Fabric, clair)
	return { m = m, oeil = V(1.6, 0.6, -9.6), vers = V(0, -0.1, 0), angle = 28 }
end
FABRIQUES.potion = function(_, o)
	local m = Instance.new("Model")
	local k = if o.minutes >= 60 then 1.12 elseif o.minutes >= 30 then 1 else 0.86
	local c: Color3 = o.couleur
	local b = A(0, 0, -0.14)
	part(m, b * CF(0, -0.35 * k, 0), V(1, 1, 1) * 1.78 * k, M.Neon, c, "boule", 0.1)
	part(m, b * CF(0, -0.35 * k, 0), V(1, 1, 1) * 2 * k, M.Glass, c:Lerp(rgb(255, 255, 255), 0.6), "boule", 0.62)
	part(m, b * CF(0, 0.85 * k, 0) * COUCHE, V(0.95, 0.62, 0.62) * k, M.Glass, c:Lerp(rgb(255, 255, 255), 0.7), "cyl", 0.5)
	part(m, b * CF(0, 1.42 * k, 0) * COUCHE, V(0.42, 0.7, 0.7) * k, M.Wood, rgb(138, 96, 60), "cyl")
	part(m, b * CF(0, 0.62 * k, 0) * COUCHE, V(0.16, 0.8, 0.8) * k, M.Metal, rgb(206, 166, 96), "cyl")
	part(m, b * CF(0.42 * k, -0.1 * k, -0.78 * k) * A(0, -0.5, 0), V(0.62, 0.62, 0.06) * k, M.Fabric, rgb(228, 212, 176))
	return { m = m, oeil = V(0, 0.5, -8), vers = V(0, 0.1, 0), angle = 28 }
end
FABRIQUES.tenue = function(id, _)
	local m = Soldat.brut()
	if not m then
		return nil
	end
	Tenues.habiller(m, id)
	Soldat.poser(m, Soldat.REPOS)
	m:PivotTo(A(0, rad(-20), 0))
	return { m = m, oeil = V(0, 1.05, -8.4), vers = V(0, 0.55, 0), angle = 34 }
end

-- Fabrique la scène d'un objet (ou nil si son type n'a pas de modèle).
function Vignettes.scene(id: string): Scene?
	local o = Butin.Objets[id]
	local f = o and FABRIQUES[o.type]
	return if f then f(id, o) else nil
end

local function vue(parent: Instance, pos: UDim2, dim: UDim2, nom: string): (ViewportFrame, WorldModel, Camera)
	local v = Kit.neuf("ViewportFrame", parent, {
		Name = "Vue", Position = pos, Size = dim, BackgroundTransparency = 1, Ambient = rgb(150, 142, 136), LightColor = rgb(255, 236, 208), LightDirection = V(0.5, -0.8, 0.9),
	})
	v:SetAttribute("Vue", nom)
	local monde = Kit.neuf("WorldModel", v)
	local cam = Kit.neuf("Camera", v, { FieldOfView = 30 })
	v.CurrentCamera = cam
	return v, monde, cam
end
Vignettes.vue = vue

-- Fabrique les vues l'une après l'autre : ouvrir une page ne fige pas le jeu.
local attente: { () -> () } = {}
local occupe = false
local function plusTard(f: () -> ())
	table.insert(attente, f)
	if occupe then
		return
	end
	occupe = true
	task.spawn(function()
		while #attente > 0 do
			local g = table.remove(attente, 1) :: () -> ()
			pcall(g)
			task.wait()
		end
		occupe = false
	end)
end

-- Image d'un sérum : sa fiole, en 3D.
function Vignettes.serum(parent: Instance, id: string, pos: UDim2, dim: UDim2): ViewportFrame
	local v, monde, cam = vue(parent, pos, dim, "serum_" .. id)
	cam.FieldOfView, cam.CFrame = 26, CFrame.lookAt(V(0, 0, 10.4), Vector3.zero)
	plusTard(function()
		local p = Modeles.serum(id, 4)
		p.CFrame = A(0, 0, rad(-14))
		p.Parent = monde
	end)
	return v
end

-- Image d'un objet du catalogue.
function Vignettes.objet(parent: Instance, id: string, pos: UDim2, dim: UDim2): GuiObject
	local o = Butin.Objets[id]
	if o.type == "skin_titan" then
		local f = Kit.cadre(parent, pos, dim, { Name = "Vue" })
		local halo = Kit.fond(f, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.86, 0.86), o.look.lueur, 0.55, { AnchorPoint = V2(0.5, 0.5), ZIndex = 0 })
		Kit.coins(halo, 200)
		Kit.degrade(halo, 90, nil, NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) }))
		local im = Kit.neuf("ImageLabel", f, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ImageColor3 = (o.look.teinte :: Color3):Lerp(Color3.new(1, 1, 1), 0.15) })
		Images.mettre(im, "portrait_" .. o.titan)
		return f
	end
	local v, monde, cam = vue(parent, pos, dim, "objet_" .. id)
	plusTard(function()
		local s = Vignettes.scene(id)
		if s and v.Parent then
			cam.FieldOfView, cam.CFrame = s.angle, CFrame.lookAt(s.oeil, s.vers)
			s.m.Parent = monde
		elseif s then
			s.m:Destroy()
		end
	end)
	return v
end

-- Un tas de pièces ou de cristaux, plus gros pour un pack plus gros.
local RANGPACK: { [string]: number } = {}
for _, p in Butin.Packs do
	RANGPACK[p.id] = tonumber(string.match(p.id, "%d+$")) or 1
end
function Vignettes.pack(parent: Instance, pack: any, pos: UDim2, dim: UDim2): ViewportFrame
	local v, monde, cam = vue(parent, pos, dim, "pack_" .. pack.id)
	local n = RANGPACK[pack.id]
	plusTard(function()
		local m = Instance.new("Model")
		local h = Random.new(n * 7 + 1)
		local large = 0.9 + n * 0.32
		if pack.or_ then
			local piles = 1 + n * 3
			for i = 1, piles do
				local a, r = i * 2.4, large * math.sqrt((i - 1) / piles)
				local haut = math.max(1, math.floor((2 + n * 1.6) * (1 - r / (large * 1.5)) + h:NextNumber() * 2))
				for j = 1, haut do
					part(m, CF(math.cos(a) * r + h:NextNumber(-0.04, 0.04), j * 0.13, math.sin(a) * r + h:NextNumber(-0.04, 0.04)) * COUCHE, V(0.11, 0.62, 0.62), M.Metal, rgb(236, 184, 78):Lerp(rgb(170, 116, 40), (j % 2) * 0.4), "cyl")
				end
			end
			for i = 1, n * 2 do -- pièces tombées
				local a = h:NextNumber() * 6.28
				part(m, CF(math.cos(a) * large * 1.25, 0.12, math.sin(a) * large * 1.25) * A(h:NextNumber(-0.3, 0.3), 0, 0) * COUCHE, V(0.11, 0.62, 0.62), M.Metal, rgb(236, 184, 78), "cyl")
			end
		else
			for i = 1, 3 + n * 4 do
				local a, r = i * 2.4, large * math.sqrt((i - 1) / (3 + n * 4))
				local haut = (0.9 + n * 0.34) * (1.15 - r / (large * 1.4)) * h:NextNumber(0.8, 1.2)
				local cf = CF(math.cos(a) * r, 0, math.sin(a) * r) * A(math.sin(a) * r * 0.42, a, -math.cos(a) * r * 0.42)
				local c = rgb(150, 112, 255):Lerp(rgb(214, 190, 255), h:NextNumber() * 0.6)
				part(m, cf * CF(0, haut / 2, 0), V(0.34, haut, 0.34), M.Glass, c, nil, 0.12)
				part(m, cf * CF(0, haut / 2, 0) * A(0, rad(45), 0), V(0.34, haut * 0.96, 0.34), M.Neon, c, nil, 0.45)
				for k = 0, 1 do
					part(m, cf * CF(0, haut + 0.14, if k == 0 then -0.085 else 0.085) * A(0, k * math.pi, 0), V(0.34, 0.28, 0.17), M.Glass, c:Lerp(rgb(255, 255, 255), 0.3), "coin", 0.1)
				end
			end
		end
		local d = 5.4 + n * 1.25
		cam.FieldOfView, cam.CFrame = 30, CFrame.lookAt(V(0, d * 0.42 + 0.4, -d), V(0, 0.42 + n * 0.1, 0))
		m.Parent = monde
	end)
	return v
end

-- Une case du catalogue : image, nom, rareté, puis nombre, prix ou état.
export type Tuile = { o: TextButton, choisir: (boolean) -> (), etat: (string?, string?, Color3?) -> (), nombre: (number?) -> (), nouveau: (boolean) -> (), voiler: (boolean) -> () }
function Vignettes.tuile(parent: Instance, id: string, o: { ordre: number?, serum: boolean?, nom: string?, rarete: string?, action: () -> () }): Tuile
	local objet = if o.serum then nil else Butin.Objets[id]
	local rarete: string = o.rarete or objet.rarete
	local couleur = Butin.Couleurs[rarete]
	local b = Kit.bouton(parent, { nom = id, style = "metal", rayon = 7, ordre = o.ordre or 0, dim = UDim2.fromScale(1, 1), grossir = 1.03, action = o.action })
	local f = Kit.fond(b.o, D2(4, 4), D(1, -8, 1, -8), couleur, 0, { Name = "Fond", ZIndex = 1 })
	Kit.coins(f, 5)
	Kit.degrade(f, 90, ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.new(0.2, 0.2, 0.21)), ColorSequenceKeypoint.new(0.55, Color3.new(0.3, 0.3, 0.32)), ColorSequenceKeypoint.new(1, Color3.new(0.62, 0.62, 0.64)) }))
	Kit.bord(f, couleur, 1.3, 0.25)
	local image: GuiObject = if o.serum then Vignettes.serum(b.o, id, D2(8, 6), D(1, -16, 1, -56)) else Vignettes.objet(b.o, id, D2(8, 6), D(1, -16, 1, -56))
	image.ZIndex = 2
	local bas = Kit.fond(b.o, D(0, 4, 1, -4), D(1, -8, 0, 48), C.Noir, 0.22, { AnchorPoint = V2(0, 1), Name = "Bas", ZIndex = 3 })
	Kit.coins(bas, 5)
	Kit.fond(bas, D2(0, 0), D(1, 0, 0, 2), couleur, 0)
	Kit.texte(bas, o.nom or objet.nom, 14, { titre = true, x = "c", pos = D2(4, 4), dim = D(1, -8, 0, 20), coupe = true }).Name = "Nom"
	local rang = Kit.cadre(bas, D2(4, 24), D(1, -8, 0, 20), { Name = "Rang" })
	Kit.liste(rang, "x", 5, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
	local compte = Kit.fond(b.o, D(1, -9, 0, 9), D2(0, 22), C.Noir, 0.2, { AnchorPoint = V2(1, 0), AutomaticSize = Enum.AutomaticSize.X, Name = "Compte", ZIndex = 4, Visible = false })
	Kit.coins(compte, 5)
	Kit.marges(compte, 7, 0)
	local n = Kit.texte(compte, "", 15, { titre = true, auto = true, dim = D2(0, 22) })
	n.Size = D2(0, 22)
	local pastille = Kit.pastille(b.o, D(0, 24, 0, -5))
	local voile = Kit.fond(b.o, D2(4, 4), D(1, -8, 1, -8), C.Noir, 0.45, { Name = "Voile", ZIndex = 3, Visible = false })
	Kit.coins(voile, 5)
	Kit.icone(voile, "cadenas", 34, C.TexteDoux, 2.2, D(0.5, 0, 0.36, 0), V2(0.5, 0.5))
	local function etat(texte: string?, icone: string?, c: Color3?)
		for _, e in rang:GetChildren() do
			if e:IsA("GuiObject") then
				e:Destroy()
			end
		end
		if icone then
			Kit.icone(rang, icone, 16, c or C.TexteDoux, 1.6)
		end
		Kit.texte(rang, texte or Noms.Raretes[rarete], 14, { titre = icone ~= nil, auto = true, couleur = c or couleur, ordre = 2 })
	end
	etat()
	return {
		o = b.o, choisir = b.choisir, etat = etat,
		nombre = function(x: number?)
			compte.Visible = x ~= nil
			n.Text = if x then "x" .. x else ""
		end,
		nouveau = function(oui: boolean)
			pastille.mettre(oui)
		end,
		voiler = function(oui: boolean)
			voile.Visible = oui
		end,
	}
end

return Vignettes
