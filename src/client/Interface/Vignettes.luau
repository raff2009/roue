--!strict
-- Les petites images des objets : chaque objet est fabriqué en 3D, vu de près. Aucune image à importer.
-- Un skin de titan montre son portrait.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Butin = require(Vertige.Config.Boutique)
local Noms = require(Vertige.Config.Noms)
local Harnais = require(Vertige.Commun.Harnais)
local Kit = require(script.Parent.Kit)
local Images = require(script.Parent.Parent.Images)
local Modeles = require(script.Parent.Parent.Modeles) :: any
local Parures = require(script.Parent.Parent.Parures)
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
	local a = Harnais.apparence({ lame = METAUX[o.rarete]:Lerp(rgb(210, 216, 224), 0.55), lame2 = METAUX[o.rarete]:Lerp(rgb(160, 168, 178), 0.3), laiton = METAUX[o.rarete] })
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
local VUES: { [string]: { any } } = { skin_lames = { V(0, 2.6, -11.6), V(0, 2.1, 0), 30 }, skin_equipement = { V(-3.4, 2.6, -7.2), V(0, 0, 0), 32 }, skin_sac = { V(2, 1, 6.4), V(0, 0, 0), 30 } }
for sorte, v in VUES do
	FABRIQUES[sorte] = function(_, o)
		local m = Parures.exposer(o)
		return if m then { m = m, oeil = v[1], vers = v[2], angle = v[3] } else nil
	end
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
		local halo = Kit.fond(f, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.86, 0.86), METAUX[o.rarete], 0.55, { AnchorPoint = V2(0.5, 0.5), ZIndex = 0 })
		Kit.coins(halo, 200)
		Kit.degrade(halo, 90, nil, NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) }))
		local im = Kit.neuf("ImageLabel", f, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit })
		Images.mettre(im, "portrait_" .. o.modele)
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

-- Un pack de pièces ou de cristaux : une pile de plus en plus grosse (icônes pack1 à pack4 et packc1 à packc4 de Config/ThemeMenu).
local RANGPACK: { [string]: number } = {}
do
	local n = { or_ = 0, cristaux = 0 }
	for _, p in Butin.Packs do
		local m = if p.or_ then "or_" else "cristaux"
		n[m] += 1
		RANGPACK[p.id] = n[m]
	end
end
function Vignettes.pack(parent: Instance, pack: any, pos: UDim2, dim: UDim2): Frame
	local n = RANGPACK[pack.id] or 1
	local f = Kit.cadre(parent, pos, dim, { Name = "Vue" })
	local im = Kit.icone(f, (if pack.or_ then "pack" else "packc") .. math.clamp(math.ceil((n + 1) / 2), 1, 4), 40, nil, nil, UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
	local part_ = 0.62 + math.min(n, 7) * 0.055 -- un plus gros pack, une plus grosse image
	im.Size = UDim2.fromScale(part_, part_)
	return f
end

-- Une case de l'inventaire : image, nom, rareté, puis nombre, prix ou état.
export type Tuile = { o: TextButton, choisir: (boolean) -> (), etat: (string?, string?, Color3?) -> (), nombre: (number?) -> (), nouveau: (boolean) -> (), voiler: (boolean) -> () }
function Vignettes.tuile(parent: Instance, id: string, o: { ordre: number?, serum: boolean?, nom: string?, rarete: string?, action: () -> () }): Tuile
	local objet = if o.serum then nil else Butin.Objets[id]
	local rarete: string = o.rarete or objet.rarete
	local couleur = Butin.Couleurs[rarete]
	local b = Kit.bouton(parent, { nom = id, couleurs = { couleur, couleur:Lerp(Kit.BLANC, 0.2), couleur:Lerp(C.Contour, 0.45) }, rayon = 16, relief = 5, ordre = o.ordre or 0, dim = UDim2.fromScale(1, 1), grossir = 1.04, action = o.action })
	local p = b.plaque
	Kit.motif(p, 0.88, nil, 16)
	if rarete == "mythique" then
		p.ClipsDescendants = true
		Kit.rayons(p, 230, C.OrClair, 0.45, UDim2.fromScale(0.5, 0.4))
	end
	local image: GuiObject = if o.serum then Vignettes.serum(p, id, D2(6, 4), D(1, -12, 1, -54)) else Vignettes.objet(p, id, D2(6, 4), D(1, -12, 1, -54))
	image.ZIndex = 2
	Kit.texte(p, o.nom or objet.nom, 17, { x = "c", pos = D(0, 4, 1, -28), ancre = V2(0, 1), dim = D(1, -8, 0, 22), coupe = true, z = 3 }).Name = "Nom"
	local rang = Kit.fond(p, D(0, 5, 1, -5), D(1, -10, 0, 24), C.Contour, 0.35, { Name = "Rang", AnchorPoint = V2(0, 1), ZIndex = 3 })
	Kit.coins(rang, 9)
	Kit.liste(rang, "x", 4, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
	local compte = Kit.fond(b.corps, D(1, -7, 0, 7), D2(0, 26), C.Contour, 0.1, { AnchorPoint = V2(1, 0), AutomaticSize = Enum.AutomaticSize.X, Name = "Compte", ZIndex = 4, Visible = false })
	Kit.coins(compte, 9)
	Kit.marges(compte, 8, 0)
	local n = Kit.texte(compte, "", 19, { auto = true, dim = D2(0, 26) })
	n.Size = D2(0, 26)
	local pastille = Kit.pastille(b.corps, D(0, 10, 0, 6))
	local voile = Kit.fond(p, nil, UDim2.fromScale(1, 1), C.Contour, 0.45, { Name = "Voile", ZIndex = 2, Visible = false })
	Kit.coins(voile, 16)
	local cadenas = Kit.icone(b.corps, "cadenas", 40, nil, nil, D(1, -2, 0, -2), V2(1, 0))
	cadenas.ZIndex, cadenas.Visible = 5, false
	local function etat(texte: string?, icone: string?, c: Color3?)
		for _, e in rang:GetChildren() do
			if e:IsA("GuiObject") then
				e:Destroy()
			end
		end
		if icone then
			Kit.icone(rang, icone, 22, c or C.TexteDoux, 2.4)
		end
		Kit.texte(rang, texte or Noms.Raretes[rarete], 15, { auto = true, couleur = c or couleur:Lerp(Kit.BLANC, 0.6), ordre = 2 })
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
			voile.Visible, cadenas.Visible = oui, oui
		end,
	}
end

return Vignettes
