--!strict
-- Les briques de l'interface : couleurs, textes, boutons, icônes dessinées, panneaux à coins coupés.
-- Tout est mesuré sur un écran de 1280 x 720, puis agrandi ou réduit pour l'écran du joueur.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.Interface)
local Images = require(script.Parent.Parent.Images)
local Sons = require(script.Parent.Parent.Sons)
local Kit = {}
Kit.C = C
Kit.TITRE = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.SemiBold)
Kit.TITREFIN = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Regular)
Kit.CORPS = Font.new("rbxasset://fonts/families/SourceSansPro.json", Enum.FontWeight.SemiBold)
Kit.NOIR = Color3.new(0, 0, 0)
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local RAPIDE = TweenInfo.new(C.Survol, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local OUVRE = TweenInfo.new(C.Ouverture, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

export type Options = { [string]: any }

-- Crée un objet : Kit.neuf("Frame", parent, { propriétés }).
function Kit.neuf(classe: string, parent: Instance?, props: Options?): any
	local o: any = Instance.new(classe :: any)
	if o:IsA("GuiObject") then
		o.BorderSizePixel = 0
		o.BackgroundColor3 = C.Fond
	end
	for k, v in (props or {}) :: Options do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local neuf = Kit.neuf

function Kit.anime(o: Instance, buts: Options, duree: number?, style: Enum.EasingStyle?, sens: Enum.EasingDirection?): Tween
	local t = TweenService:Create(o, if duree then TweenInfo.new(duree, style or Enum.EasingStyle.Quad, sens or Enum.EasingDirection.Out) else RAPIDE, buts)
	t:Play()
	return t
end

-------------------------------------------------------------- Pages et tailles d'écran
Kit.e = 1 -- agrandissement
Kit.large, Kit.haut = 1280, 720 -- taille de l'écran, dans nos mesures
Kit.compact = false -- vrai sur un petit écran (téléphone)
local racines: { UIScale } = {}
local suiveurs: { () -> () } = {}
local function mesurer()
	local cam = workspace.CurrentCamera
	local t = if cam then cam.ViewportSize else V2(1280, 720)
	if t.X < 50 or t.Y < 50 then
		return
	end
	-- Les textes ne descendent jamais sous une taille lisible : un petit écran garde moins de place.
	Kit.e = math.clamp(math.min(t.X / 1280, t.Y / 720), 0.75, 3)
	Kit.large, Kit.haut = t.X / Kit.e, t.Y / Kit.e
	Kit.compact = Kit.haut < 620
	for i = #racines, 1, -1 do
		local s = racines[i]
		local cadre = s.Parent :: Frame?
		if cadre then
			s.Scale = Kit.e
			cadre.Size = UDim2.fromScale(1 / Kit.e, 1 / Kit.e)
		else
			table.remove(racines, i) -- cette page a été retirée
		end
	end
	for _, f in suiveurs do
		task.spawn(f)
	end
end
-- Appelle f tout de suite, puis à chaque changement de taille d'écran.
function Kit.selonEcran(f: () -> ())
	table.insert(suiveurs, f)
	f()
end
function Kit.demarrer()
	mesurer()
	local cam = workspace.CurrentCamera
	if cam then
		cam:GetPropertyChangedSignal("ViewportSize"):Connect(mesurer)
	end
end

-- Une page couvre tout l'écran. Elle survit aux réapparitions du personnage.
function Kit.page(nom: string, ordre: number, visible: boolean?): (ScreenGui, Frame)
	local joueur = Players.LocalPlayer :: Player
	local g = neuf("ScreenGui", joueur:WaitForChild("PlayerGui"), {
		Name = nom, DisplayOrder = ordre, ResetOnSpawn = false, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = visible ~= false,
	})
	local cadre = neuf("Frame", g, { Name = "Racine", BackgroundTransparency = 1, Size = UDim2.fromScale(1 / Kit.e, 1 / Kit.e) })
	table.insert(racines, neuf("UIScale", cadre, { Scale = Kit.e }))
	return g, cadre
end

-------------------------------------------------------------- Mise en forme
function Kit.coins(o: Instance, rayon: number?)
	neuf("UICorner", o, { CornerRadius = UDim.new(0, rayon or 6) })
end
function Kit.bord(o: Instance, couleur: Color3?, epaisseur: number?, transparence: number?): UIStroke
	return neuf("UIStroke", o, { Color = couleur or C.Bord, Thickness = epaisseur or 1, Transparency = transparence or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end
function Kit.marges(o: Instance, x: number, y: number?)
	local h, v = UDim.new(0, x), UDim.new(0, y or x)
	neuf("UIPadding", o, { PaddingLeft = h, PaddingRight = h, PaddingTop = v, PaddingBottom = v })
end
function Kit.liste(o: Instance, sens: string, ecart: number?, props: Options?): UIListLayout
	local p: Options = {
		FillDirection = if sens == "x" then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical, Padding = UDim.new(0, ecart or 0), SortOrder = Enum.SortOrder.LayoutOrder,
	}
	if sens == "x" then
		p.VerticalAlignment = Enum.VerticalAlignment.Center
	end
	for k, v in (props or {}) :: Options do
		p[k] = v
	end
	return neuf("UIListLayout", o, p)
end
function Kit.degrade(o: Instance, angle: number, couleurs: ColorSequence?, transparences: NumberSequence?): UIGradient
	local g: Options = { Rotation = angle }
	if couleurs then
		g.Color = couleurs
	end
	if transparences then
		g.Transparency = transparences
	end
	return neuf("UIGradient", o, g)
end
-- Dégradé de transparence simple, de a vers b.
function Kit.fondu(o: Instance, angle: number, a: number, b: number): UIGradient
	return Kit.degrade(o, angle, nil, NumberSequence.new(a, b))
end

function Kit.cadre(parent: Instance?, pos: UDim2?, taille: UDim2?, props: Options?): any
	local p: Options = { BackgroundTransparency = 1, Position = pos or D2(0, 0), Size = taille or UDim2.fromScale(1, 1) }
	for k, v in (props or {}) :: Options do
		p[k] = v
	end
	return neuf("Frame", parent, p)
end
function Kit.fond(parent: Instance?, pos: UDim2?, taille: UDim2?, couleur: Color3?, transparence: number?, props: Options?): any
	local o = Kit.cadre(parent, pos, taille, props)
	o.BackgroundColor3, o.BackgroundTransparency = couleur or C.Fond, transparence or 0
	return o
end

-- Texte. o : texte, taille, titre (police des titres), couleur, x / y (alignement : "g", "c", "d"), pos, dim, ancre…
local ALIGNX = { g = Enum.TextXAlignment.Left, c = Enum.TextXAlignment.Center, d = Enum.TextXAlignment.Right }
local ALIGNY = { h = Enum.TextYAlignment.Top, c = Enum.TextYAlignment.Center, b = Enum.TextYAlignment.Bottom }
function Kit.texte(parent: Instance?, texte: string, taille: number, o: Options?): any
	local x: Options = o or {}
	local l = neuf("TextLabel", parent, {
		BackgroundTransparency = 1, Text = texte, TextSize = taille, FontFace = if x.fin then Kit.TITREFIN elseif x.titre then Kit.TITRE else Kit.CORPS,
		TextColor3 = x.couleur or C.Texte, TextXAlignment = ALIGNX[x.x or "g"], TextYAlignment = ALIGNY[x.y or "c"], TextWrapped = x.plis == true,
		Position = x.pos or D2(0, 0), Size = x.dim or D(1, 0, 0, math.ceil(taille * 1.3)), AnchorPoint = x.ancre or V2(0, 0),
	})
	if x.auto then
		l.AutomaticSize = Enum.AutomaticSize.X
		l.Size = D2(0, math.ceil(taille * 1.3))
	end
	if x.haut then
		l.AutomaticSize = Enum.AutomaticSize.Y
	end
	if x.coupe then
		l.TextTruncate = Enum.TextTruncate.AtEnd
	end
	if x.ordre then
		l.LayoutOrder = x.ordre
	end
	if x.riche then
		l.RichText = true
	end
	if x.z then
		l.ZIndex = x.z
	end
	if x.contour then
		l.TextStrokeColor3 = Kit.NOIR
		l.TextStrokeTransparency = x.contour
	end
	return l
end

-- Largeur d'un texte, en points d'écran avant mise à l'échelle. `faire` la reçoit tout de suite (à peu près), puis exacte dès que la police est là.
-- Sert à la place de la largeur automatique de Roblox : celle-ci compte aussi les fonds et les halos, et le bouton s'étire sans fin.
local mesures: { [string]: number } = {}
function Kit.largeur(texte: string, taille: number, police: Font, faire: (number) -> ())
	local cle = `{police.Family}{police.Weight}{taille} {texte}`
	local deja = mesures[cle]
	faire(deja or math.ceil((utf8.len(texte) or #texte) * taille * 0.56))
	if deja then
		return
	end
	task.spawn(function()
		local p = Instance.new("GetTextBoundsParams")
		p.Text, p.Size, p.Font, p.Width = texte, taille, police, 4000
		local ok, t = pcall(function(): Vector2
			return TextService:GetTextBoundsAsync(p)
		end)
		if ok then
			mesures[cle] = math.ceil(t.X) + 1
			faire(mesures[cle])
		end
	end)
end

-------------------------------------------------------------- Dessins au trait
local ICONES: { [string]: any } = require(script.Parent.Icones) :: any
local function point(p: any): any
	return if p[3] then Path2DControlPoint.new(UDim2.fromScale(p[1], p[2]), UDim2.fromScale(p[3], p[4]), UDim2.fromScale(p[5], p[6])) else Path2DControlPoint.new(UDim2.fromScale(p[1], p[2]))
end
-- Dessine une icône carrée. Renvoie son cadre ; Kit.colorer change sa couleur.
function Kit.icone(parent: Instance?, nom: string, taille: number, couleur: Color3?, epaisseur: number?, pos: UDim2?, ancre: Vector2?): any
	local f = Kit.cadre(parent, pos, D2(taille, taille), { Name = "Icone", AnchorPoint = ancre or V2(0, 0) })
	local ep = epaisseur or math.max(1.4, taille * 0.062)
	for _, trait in ICONES[nom] do
		local t = neuf("Path2D", f, { Color3 = couleur or C.Texte, Thickness = ep * (trait.e or 1), Closed = trait.f == true })
		local pts = {}
		for _, p in ipairs(trait) do
			table.insert(pts, point(p))
		end
		t:SetControlPoints(pts)
	end
	return f
end
function Kit.colorer(icone: Instance, couleur: Color3)
	for _, t in icone:GetChildren() do
		if t:IsA("Path2D") then
			t.Color3 = couleur
		end
	end
end
-- Trait fermé à coins coupés, à l'intérieur d'un cadre.
function Kit.biseau(o: Instance, couleur: Color3, epaisseur: number, coupe: number, marge: number?): Path2D
	local m, c = marge or 0, (marge or 0) + coupe
	local t = neuf("Path2D", o, { Name = "Biseau", Color3 = couleur, Thickness = epaisseur, Closed = true })
	local pts = {}
	for _, p in { { 0, c, 0, m }, { 1, -c, 0, m }, { 1, -m, 0, c }, { 1, -m, 1, -c }, { 1, -c, 1, -m }, { 0, c, 1, -m }, { 0, m, 1, -c }, { 0, m, 0, c } } do
		table.insert(pts, Path2DControlPoint.new(D(p[1], p[2], p[3], p[4])))
	end
	t:SetControlPoints(pts)
	return t
end
function Kit.ligne(o: Instance, a: UDim2, b: UDim2, couleur: Color3, epaisseur: number): Path2D
	local t = neuf("Path2D", o, { Color3 = couleur, Thickness = epaisseur })
	t:SetControlPoints({ Path2DControlPoint.new(a), Path2DControlPoint.new(b) })
	return t
end

-- Matière posée sous le contenu : "metal", "cuir" ou "parchemin", répétée en carreaux.
function Kit.matiere(o: Instance, nom: string, transparence: number?, teinte: Color3?, rayon: number?, carreau: number?): ImageLabel
	local im = neuf("ImageLabel", o, {
		Name = "Matiere", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 0, ScaleType = Enum.ScaleType.Tile, TileSize = D2(carreau or 256, carreau or 256), ImageColor3 = teinte or Color3.new(1, 1, 1),
	})
	if rayon then
		Kit.coins(im, rayon)
	end
	Images.mettre(im, nom, function()
		im.ImageTransparency = transparence or 0
	end)
	return im
end
-- Quatre rivets de laiton dans les coins.
function Kit.rivets(o: Instance, marge: number?, taille: number?)
	local m, t = marge or 11, taille or 7
	for i = 0, 3 do
		local x, y = i % 2, i // 2
		local r = Kit.fond(o, D(x, if x == 0 then m else -m, y, if y == 0 then m else -m), D2(t, t), C.Or, 0, { AnchorPoint = V2(0.5, 0.5), Name = "Rivet" })
		Kit.coins(r, t)
		Kit.bord(r, C.Noir, 1, 0.35)
		Kit.degrade(r, 60, ColorSequence.new(Color3.new(1, 0.96, 0.86), Color3.new(0.42, 0.34, 0.26)))
	end
end
-- Panneau : plaque de métal usé, bord de laiton, filet doré et rivets.
function Kit.panneau(parent: Instance?, pos: UDim2, taille: UDim2, props: Options?): any
	local o = Kit.fond(parent, pos, taille, C.Fond, C.Transparence, props)
	Kit.coins(o, 8)
	Kit.matiere(o, "metal", 0.35, Color3.fromRGB(150, 146, 142), 8)
	local b = Kit.bord(o, C.Bord, 2, 0)
	Kit.degrade(b, 65, ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.new(1.0, 0.92, 0.76)), ColorSequenceKeypoint.new(0.35, Color3.new(0.5, 0.46, 0.4)), ColorSequenceKeypoint.new(0.7, Color3.new(0.9, 0.82, 0.66)), ColorSequenceKeypoint.new(1, Color3.new(0.4, 0.36, 0.32)) }))
	Kit.biseau(o, C.OrSombre, 1.2, 10, 6)
	if not (props and props.Name == "Petit") then
		Kit.rivets(o)
	end
	return o
end
-- Feuille de parchemin, pour les textes à lire.
function Kit.parchemin(parent: Instance?, pos: UDim2, taille: UDim2, props: Options?): any
	local o = Kit.fond(parent, pos, taille, C.Parchemin, 0, props)
	Kit.coins(o, 4)
	Kit.matiere(o, "parchemin", 0, nil, 4)
	Kit.bord(o, C.Encre, 1.4, 0.25)
	return o
end
function Kit.separation(parent: Instance?, y: number, props: Options?): any
	local o = Kit.fond(parent, D(0, 12, 0, y), D(1, -24, 0, 1), C.Bord, 0.55, props)
	return o
end

-------------------------------------------------------------- Boutons
local contourManette = neuf("Frame", nil, { BackgroundTransparency = 1, Size = D(1, 8, 1, 8), Position = D2(-4, -4) })
Kit.coins(contourManette, 9)
Kit.bord(contourManette, Color3.new(1, 1, 1), 2)

export type Bouton = { o: TextButton, label: TextLabel?, icone: Frame?, choisir: (boolean) -> (), activer: (boolean) -> (), nommer: (string) -> () }
-- Fond et bord de chaque style : au repos, survolé.
local STYLES: { [string]: { any } } = {
	rouge = { C.RougeSombre, C.Rouge, C.Or, C.OrClair, C.Rouge }, -- action importante
	or_ = { C.OrSombre, Color3.fromHex("A67C36"), C.Or, C.OrClair, C.Or }, -- acheter, récupérer
	vert = { Color3.fromHex("36422A"), C.Vert, C.VertClair, Color3.fromHex("D3E6A2"), C.VertClair }, -- équiper, confirmer
	sombre = { C.Cuir, C.CuirClair, C.Bord, C.Or, C.Or }, -- cuir : le bouton normal
	metal = { Color3.fromHex("2E2E31"), Color3.fromHex("45444A"), C.Bord, C.Or, C.Or }, -- plaque de métal
	vide = { C.Cuir, C.Cuir, C.Bord, C.Or, C.Or },
}
-- o : texte, icone, style ("rouge", "or_", "vert", "sombre", "metal", "vide"), taille (texte), pos, dim, ancre, ordre, auto (largeur), action
-- Au survol il grossit et s'éclaire ; au clic il s'enfonce.
function Kit.bouton(parent: Instance?, o: Options): Bouton
	local style = o.style or "sombre"
	local S = STYLES[style]
	local rayon = o.rayon or 6
	local b: TextButton = neuf("TextButton", parent, {
		Name = o.nom or "Bouton", Text = "", AutoButtonColor = false, Position = o.pos or D2(0, 0), Size = o.dim or D2(120, 44), AnchorPoint = o.ancre or V2(0, 0),
		BackgroundTransparency = 1, LayoutOrder = o.ordre or 0, SelectionImageObject = contourManette,
	})
	local plaque = Kit.fond(b, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), S[1], if style == "vide" then 1 else 0, { Name = "Plaque", AnchorPoint = V2(0.5, 0.5), ZIndex = 0 })
	Kit.coins(plaque, rayon)
	local zoom: UIScale = neuf("UIScale", plaque, {})
	local bord = Kit.bord(plaque, S[3], if style == "sombre" or style == "metal" or style == "vide" then 1.4 else 2, if style == "vide" then 1 else 0)
	local teinte = Kit.degrade(plaque, 90, ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0.52, 0.5, 0.5)))
	if style ~= "vide" then
		Kit.matiere(plaque, if style == "metal" then "metal" else "cuir", if style == "metal" then 0.45 else 0.62, if style == "sombre" or style == "metal" then Color3.fromRGB(190, 180, 170) else S[2], rayon, if style == "metal" then 256 else 128)
		-- Filet clair en haut : l'arête du cuir prend la lumière.
		Kit.fond(plaque, D2(rayon, 1), D(1, -2 * rayon, 0, 1), Color3.new(1, 1, 1), 0.78, { Name = "Arete" })
	end
	local h = Kit.cadre(plaque, D2(-3, -3), D(1, 6, 1, 6), { Name = "Halo", ZIndex = 0 })
	Kit.coins(h, rayon + 3)
	local halo = Kit.bord(h, S[5], 5, if style == "rouge" then 0.72 else 1)
	local rang = Kit.cadre(b, UDim2.fromScale(0.5, 0.5), nil, { Name = "Rang", AnchorPoint = V2(0.5, 0.5) })
	Kit.liste(rang, "x", 8, { HorizontalAlignment = if o.gauche then Enum.HorizontalAlignment.Left else Enum.HorizontalAlignment.Center })
	Kit.marges(rang, o.marge or 12, 0)
	local zoomRang: UIScale = neuf("UIScale", rang, {})
	-- « auto » : le bouton prend la largeur de son icône et de son texte.
	local ecrit = o.texte or ""
	local function ajuster()
		if o.auto then
			local mien = ecrit
			local autour = 2 * (o.marge or 12) + (if o.icone then (o.tailleIcone or 24) + 8 else 0)
			Kit.largeur(mien, o.taille or 17, Kit.TITRE, function(n: number)
				if mien == ecrit then
					b.Size = D2(n + autour, b.Size.Y.Offset)
				end
			end)
		end
	end
	ajuster()
	local gris = C.Texte
	local ic = if o.icone then Kit.icone(rang, o.icone, o.tailleIcone or 24, o.couleurIcone or gris) else nil
	local label: TextLabel? = if o.texte then Kit.texte(rang, o.texte, o.taille or 17, { titre = true, auto = true, couleur = gris, ordre = 2 }) else nil
	local actif, choisi, dessus, appuye = true, false, false, false
	local function peindre()
		local vif = (dessus or choisi) and actif
		Kit.anime(plaque, {
			BackgroundColor3 = if not actif then C.FondClair elseif dessus or choisi then S[2] else S[1], BackgroundTransparency = if style == "vide" and not vif then 1 else 0,
		})
		Kit.anime(bord, { Color = if not actif then C.Bord elseif vif then S[4] else S[3], Transparency = if not actif then 0.4 elseif style == "vide" and not vif then 1 else 0 })
		Kit.anime(halo, { Transparency = if not actif then 1 elseif dessus then 0.35 elseif choisi then 0.55 elseif style == "rouge" then 0.72 else 1 })
		local k = if appuye then 0.95 elseif dessus and actif then (o.grossir or 1.04) else 1
		Kit.anime(zoom, { Scale = k })
		Kit.anime(zoomRang, { Scale = k })
		if label then
			label.TextColor3 = if actif then gris else C.TexteDoux
			label.TextTransparency = if actif then 0 else 0.25
		end
	end
	local function survol(oui: boolean)
		dessus = oui
		if oui and actif then
			Sons.jouer("ui_survol")
		end
		if not oui then
			appuye = false
		end
		peindre()
	end
	b.MouseEnter:Connect(function()
		survol(true)
	end)
	b.MouseLeave:Connect(function()
		survol(false)
	end)
	b.SelectionGained:Connect(function()
		survol(true)
	end)
	b.SelectionLost:Connect(function()
		survol(false)
	end)
	b.MouseButton1Down:Connect(function()
		appuye = actif
		peindre()
	end)
	b.MouseButton1Up:Connect(function()
		appuye = false
		peindre()
	end)
	b.Activated:Connect(function()
		if not actif then
			Sons.jouer("ui_refus")
			return
		end
		Sons.jouer("ui_clic")
		teinte.Offset = V2(0, 0.35)
		Kit.anime(teinte, { Offset = V2(0, 0) }, 0.18)
		if o.action then
			o.action()
		end
	end)
	return {
		o = b, label = label, icone = ic,
		choisir = function(oui: boolean)
			if choisi ~= oui then
				choisi = oui
				peindre()
			end
		end,
		activer = function(oui: boolean)
			if actif ~= oui then
				actif = oui
				b.Selectable = oui
				peindre()
			end
		end,
		nommer = function(texte: string)
			if label then
				label.Text = texte
				ecrit = texte
				ajuster()
			end
		end,
	}
end

-- Pastille rouge en haut à droite : quelque chose à récupérer. mettre(0) la cache, mettre(true) sans nombre.
export type Pastille = { o: Frame, mettre: (number | boolean) -> () }
function Kit.pastille(parent: Instance, pos: UDim2?): Pastille
	local p = Kit.fond(parent, pos or D(1, 6, 0, -6), D2(22, 22), C.Rouge, 0, { AnchorPoint = V2(1, 0), Name = "Pastille", ZIndex = 5, Visible = false })
	Kit.coins(p, 11)
	Kit.bord(p, C.OrClair, 1.5, 0)
	local t = Kit.texte(p, "", 14, { titre = true, x = "c", dim = UDim2.fromScale(1, 1) })
	return {
		o = p,
		mettre = function(n: number | boolean)
			p.Visible = n == true or (type(n) == "number" and n > 0)
			t.Text = if type(n) == "number" then tostring(math.min(99, n)) else "!"
		end,
	}
end

-- Rangée d'onglets. liste : { { nom, texte, icone } }. Un filet d'or s'ouvre sous l'onglet choisi.
export type Onglets = { o: Frame, boutons: { [string]: Bouton }, choisir: (string) -> () }
function Kit.onglets(parent: Instance, pos: UDim2, dim: UDim2, liste: { { any } }, action: (string) -> (), taille: number?): Onglets
	local f = Kit.cadre(parent, pos, dim, { Name = "Onglets" })
	Kit.liste(f, "x", 6, { VerticalAlignment = Enum.VerticalAlignment.Top })
	local boutons: { [string]: Bouton } = {}
	local filets: { [string]: Frame } = {}
	for i, x in liste do
		local b = Kit.bouton(f, { nom = "Onglet_" .. x[1], texte = x[2], icone = x[3], taille = taille or 17, tailleIcone = 20, marge = 12, ordre = i, style = "metal", auto = true, dim = D2(0, 36), action = function()
			action(x[1])
		end })
		boutons[x[1]] = b
		local filet = Kit.fond(b.o:FindFirstChild("Plaque"), D(0.5, 0, 1, 3), D2(0, 3), C.Or, 0, { Name = "Filet", AnchorPoint = V2(0.5, 0) })
		Kit.coins(filet, 2)
		filets[x[1]] = filet
	end
	return {
		o = f, boutons = boutons,
		choisir = function(nom: string)
			for n, b in boutons do
				b.choisir(n == nom)
				Kit.anime(filets[n], { Size = if n == nom then D(1, -14, 0, 3) else D2(0, 3) }, 0.22, Enum.EasingStyle.Quint)
			end
		end,
	}
end

-- Fait défiler un nombre dans un texte.
function Kit.compter(label: TextLabel, de: number, a: number, duree: number, format: ((number) -> string)?, tic: string?)
	local f = format or Kit.nombre
	local cle = (label:GetAttribute("Compte") or 0) :: number + 1
	label:SetAttribute("Compte", cle)
	task.spawn(function()
		local t0, avant = os.clock(), nil
		while label.Parent and label:GetAttribute("Compte") == cle do
			local u = math.clamp((os.clock() - t0) / math.max(0.01, duree), 0, 1)
			local texte = f(math.floor(de + (a - de) * (1 - (1 - u) ^ 3) + 0.5))
			if texte ~= avant then
				avant = texte
				label.Text = texte
				if tic then
					Sons.jouer(tic, nil, 0.35)
				end
			end
			if u >= 1 then
				break
			end
			task.wait()
		end
	end)
end

-- Barre qui se remplit de gauche à droite (ou de bas en haut).
export type Barre = { o: Frame, plein: Frame, mettre: (number, boolean?) -> (), teinter: (Color3) -> () }
function Kit.barre(parent: Instance?, pos: UDim2, taille: UDim2, couleur: Color3, o: Options?): Barre
	local x: Options = o or {}
	local f = Kit.fond(parent, pos, taille, Kit.NOIR, 0.35, { AnchorPoint = x.ancre or V2(0, 0), Name = x.nom or "Barre", LayoutOrder = x.ordre or 0 })
	Kit.coins(f, x.rayon or 3)
	Kit.bord(f, C.Bord, 1, 0.35)
	local plein = Kit.fond(f, if x.debout then D(0, 2, 1, -2) else D2(2, 2), if x.debout then D(1, -4, 1, -4) else D(1, -4, 1, -4), couleur, 0, { AnchorPoint = if x.debout then V2(0, 1) else V2(0, 0) })
	Kit.coins(plein, math.max(1, (x.rayon or 3) - 1))
	Kit.degrade(plein, if x.debout then 0 else 90, ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0.68, 0.68, 0.68)))
	local avant = -1
	return {
		o = f, plein = plein,
		mettre = function(part: number, sec: boolean?)
			part = math.clamp(part, 0, 1)
			if math.abs(part - avant) < 0.002 then
				return
			end
			avant = part
			local t = if x.debout then D(1, -4, part, -4 * part) else D(part, -4 * part, 1, -4)
			plein.Visible = part > 0.004
			if sec then
				plein.Size = t
			else
				Kit.anime(plein, { Size = t }, 0.16)
			end
		end,
		teinter = function(c: Color3)
			plein.BackgroundColor3 = c
		end,
	}
end

-- Zone qui défile.
function Kit.defile(parent: Instance?, pos: UDim2, taille: UDim2, sens: string?): ScrollingFrame
	local x = sens == "x"
	return neuf("ScrollingFrame", parent, {
		Position = pos, Size = taille, BackgroundTransparency = 1, CanvasSize = D2(0, 0), AutomaticCanvasSize = if x then Enum.AutomaticSize.X else Enum.AutomaticSize.Y,
		ScrollBarThickness = 4, ScrollBarImageColor3 = C.Rouge, ScrollingDirection = if x then Enum.ScrollingDirection.X else Enum.ScrollingDirection.Y, ClipsDescendants = true, Selectable = false,
	})
end

function Kit.touche(parent: Instance?, texte: string, o: Options?): any
	local x: Options = o or {}
	local f = Kit.fond(parent, x.pos, D2(0, x.h or 24), C.Noir, 0.2, { AutomaticSize = Enum.AutomaticSize.X, AnchorPoint = x.ancre or V2(0, 0), LayoutOrder = x.ordre or 0, Name = "Touche" })
	Kit.coins(f, 5)
	Kit.bord(f, C.TexteDoux, 1.2, 0.2)
	neuf("UISizeConstraint", f, { MinSize = V2(x.h or 24, x.h or 24) })
	Kit.marges(f, 7, 0)
	local l = Kit.texte(f, texte, x.taille or 15, { titre = true, x = "c", dim = UDim2.fromScale(0, 1) })
	l.AutomaticSize = Enum.AutomaticSize.X
	l.Name = "Lettre"
	return f
end

-------------------------------------------------------------- Ouvertures et manette
local suivis: { [Instance]: { Tween } } = {}
-- Fait entrer un panneau : il glisse un peu et devient net. Aucun mouvement si l'option système le demande.
function Kit.entrer(o: GuiObject, dx: number, dy: number, attente: number?)
	local fin = o:GetAttribute("Place") :: UDim2? or o.Position
	o:SetAttribute("Place", fin)
	local avant = suivis[o]
	if avant then
		avant[1]:Cancel()
	end
	if GuiService.ReducedMotionEnabled then
		o.Position = fin
		return
	end
	o.Position = fin + D2(dx, dy)
	local t = TweenService:Create(o, TweenInfo.new(0.34, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0, false, attente or 0), { Position = fin })
	suivis[o] = { t }
	t:Play()
end
-- À appeler quand un panneau change de place pour de bon.
function Kit.placer(o: GuiObject, place: UDim2)
	o:SetAttribute("Place", place)
	o.Position = place
end
Kit.OUVRE = OUVRE

function Kit.manette(): boolean
	local p = UserInputService.PreferredInput
	return p == Enum.PreferredInput.Gamepad or p == Enum.PreferredInput.MicroGamepad
end
-- À la manette, un écran ouvert choisit toujours un premier bouton.
function Kit.viser(o: GuiObject?)
	task.defer(function()
		if o and Kit.manette() then
			GuiService.SelectedObject = o
		elseif not o then
			GuiService.SelectedObject = nil
		end
	end)
end

function Kit.vider(o: Instance)
	for _, e in o:GetChildren() do
		if e:IsA("GuiObject") then
			e:Destroy()
		end
	end
end
-- Met en capitales, accents compris (string.upper ne connaît que A à Z).
local GRANDS = { ["é"] = "É", ["è"] = "È", ["ê"] = "Ê", ["ë"] = "Ë", ["à"] = "À", ["â"] = "Â", ["î"] = "Î", ["ï"] = "Ï", ["ô"] = "Ô", ["ù"] = "Ù", ["û"] = "Û", ["ç"] = "Ç" }
function Kit.maj(texte: string): string
	return (string.gsub(string.upper(texte), "[\195][\128-\191]", GRANDS))
end
-- 12500 -> « 12 500 »
function Kit.nombre(n: number): string
	local s = tostring(math.floor(n + 0.5))
	while true do
		local r, k = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1 %2")
		s = r
		if k == 0 then
			return s
		end
	end
end
function Kit.duree(s: number): string
	s = math.max(0, math.floor(s))
	return string.format("%d:%02d", s // 60, s % 60)
end
function Kit.pourcent(n: number): string
	return if n == math.floor(n) then `{n} %` else string.gsub(string.format("%.1f %%", n), "%.", ",") :: any
end

return Kit
