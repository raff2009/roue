--!strict
-- Le kit commun à tous les écrans : textes, boutons en relief, cartes, fenêtres, barres et grosses icônes.
-- Tout est mesuré sur un écran de 1280 x 720, puis agrandi ou réduit pour l'écran du joueur. Le style se règle dans Config/ThemeMenu.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local T = require(Vertige.Config.ThemeMenu)
local CASES = require(Vertige.Config.Icones)
local Contexte = require(script.Parent.Parent.Contexte)
local Images = require(script.Parent.Parent.Images)
local Sons = require(script.Parent.Parent.Sons)
local Kit = {}
local C = T.Couleurs
Kit.C, Kit.T = C, T
Kit.TITRE = Font.new(T.Police)
Kit.CORPS = Kit.TITRE
Kit.NOIR = Color3.new(0, 0, 0)
Kit.BLANC = Color3.new(1, 1, 1)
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
-- Vrai si le joueur veut peu de mouvements : option du jeu ou réglage de son appareil.
function Kit.calme(): boolean
	return GuiService.ReducedMotionEnabled or Contexte.options.flashs == true
end
-- Un mouvement qui recommence sans fin. Il s'arrête tout seul quand sa page disparaît (voir Kit.reposer).
local boucles: { { any } } = {}
function Kit.boucle(o: Instance, buts: Options, duree: number, style: Enum.EasingStyle?, retour: boolean?, attente: number?): Tween
	local t = TweenService:Create(o, TweenInfo.new(duree, style or Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1, retour == true, attente or 0), buts)
	for i = #boucles, 1, -1 do
		if not boucles[i][1].Parent then
			boucles[i][2]:Cancel()
			table.remove(boucles, i)
		end
	end
	table.insert(boucles, { o, t })
	if not Kit.calme() then
		t:Play()
	end
	return t
end
-- Met en pause les mouvements des pages cachées, et relance ceux des pages visibles. En mission, le menu ne coûte plus rien.
function Kit.reposer()
	for _, b in boucles do
		local g = (b[1] :: Instance):FindFirstAncestorOfClass("ScreenGui")
		if g and g.Enabled and not Kit.calme() then
			b[2]:Play()
		else
			b[2]:Pause()
		end
	end
end
-- Les cartes et les fenêtres prennent la couleur de l'onglet ouvert.
Kit.teinte = T.Onglets.missions
function Kit.teindre(nom: string)
	local t = T.Onglets[nom] or T.Onglets.missions
	Kit.teinte = t
	C.Fond, C.FondClair, C.Creux, C.Bord = t.carte, t.clair, t.creux, t.bord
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
-- Contour épais aux coins coupés en biais : le style de l'affichage en jeu.
function Kit.contour(o: Instance, couleur: Color3, epaisseur: number, transparence: number?, nom: string?): UIStroke
	return neuf("UIStroke", o, { Name = nom or "Biais", Color = couleur, Thickness = epaisseur, Transparency = transparence or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Bevel })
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

-- Texte blanc à contour noir. o : couleur, x / y (alignement : "g", "c", "d"), pos, dim, ancre, plis, auto, coupe, nu (sans contour)…
local ALIGNX = { g = Enum.TextXAlignment.Left, c = Enum.TextXAlignment.Center, d = Enum.TextXAlignment.Right }
local ALIGNY = { h = Enum.TextYAlignment.Top, c = Enum.TextYAlignment.Center, b = Enum.TextYAlignment.Bottom }
local function foncee(c: Color3): boolean
	return c.R * 0.3 + c.G * 0.59 + c.B * 0.11 < 0.3
end
function Kit.texte(parent: Instance?, texte: string, taille: number, o: Options?): any
	local x: Options = o or {}
	local couleur: Color3 = x.couleur or C.Texte
	local l = neuf("TextLabel", parent, {
		BackgroundTransparency = 1, Text = texte, TextSize = taille, FontFace = Kit.TITRE,
		TextColor3 = couleur, TextXAlignment = ALIGNX[x.x or "g"], TextYAlignment = ALIGNY[x.y or "c"], TextWrapped = x.plis == true,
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
	if not x.nu and not foncee(couleur) then
		neuf("UIStroke", l, { Name = "Contour", Color = x.encre or C.Contour, Thickness = math.max(1.4, taille * T.ContourTexte + 0.5) })
	end
	return l
end
-- Rend un texte plus ou moins transparent, avec son contour.
function Kit.effacer(l: any, t: number, duree: number?)
	local c = l:FindFirstChild("Contour")
	if duree then
		Kit.anime(l, { TextTransparency = t }, duree)
		if c then
			Kit.anime(c, { Transparency = t }, duree)
		end
	else
		l.TextTransparency = t
		if c then
			c.Transparency = t
		end
	end
end

-- Largeur d'un texte, en points d'écran avant mise à l'échelle. `faire` la reçoit tout de suite (à peu près), puis exacte dès que la police est là.
-- Sert à la place de la largeur automatique de Roblox : celle-ci compte aussi les fonds et les halos, et le bouton s'étire sans fin.
local mesures: { [string]: number } = {}
function Kit.largeur(texte: string, taille: number, police: Font, faire: (number) -> ())
	local cle = `{police.Family}{police.Weight}{taille} {texte}`
	local deja = mesures[cle]
	faire(deja or math.ceil((utf8.len(texte) or #texte) * taille * 0.5))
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

-------------------------------------------------------------- Images et icônes
-- Une image du jeu (dossier assets/integres), étirée ou coupée pour remplir la place.
function Kit.image(parent: Instance?, nom: string, pos: UDim2?, dim: UDim2?, props: Options?): any
	local p: Options = { BackgroundTransparency = 1, Position = pos or D2(0, 0), Size = dim or UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Crop }
	for k, v in (props or {}) :: Options do
		p[k] = v
	end
	local im = neuf("ImageLabel", parent, p)
	Images.mettre(im, nom)
	return im
end
local TRAITS: { [string]: any } = require(script.Parent.Icones) :: any
local function point(p: any): any
	return if p[3] then Path2DControlPoint.new(UDim2.fromScale(p[1], p[2]), UDim2.fromScale(p[3], p[4]), UDim2.fromScale(p[5], p[6])) else Path2DControlPoint.new(UDim2.fromScale(p[1], p[2]))
end
-- Une icône dessinée au trait, avec son contour noir.
local function dessiner(f: Instance, nom: string, taille: number, couleur: Color3?, epaisseur: number?)
	local ep = epaisseur or math.max(1.6, taille * 0.075)
	if not TRAITS[nom] then
		warn("VERTIGE : l'icône « " .. nom .. " » n'existe pas (voir Config/ThemeMenu).")
		return
	end
	for passe = 1, 2 do
		for _, trait in TRAITS[nom] do
			local e = ep * (trait.e or 1)
			local t = neuf("Path2D", f, { Name = if passe == 1 then "Ombre" else "Trait", Color3 = if passe == 1 then C.Contour else couleur or C.Texte, Thickness = if passe == 1 then e + math.max(2.4, taille * 0.1) else e, Closed = trait.f == true, ZIndex = passe })
			local pts = {}
			for _, p in ipairs(trait) do
				table.insert(pts, point(p))
			end
			t:SetControlPoints(pts)
		end
	end
end
-- Pose une icône carrée. Les grosses icônes en relief viennent de Config/ThemeMenu ; les autres sont dessinées au trait, dans la couleur demandée.
function Kit.icone(parent: Instance?, nom: string, taille: number, couleur: Color3?, epaisseur: number?, pos: UDim2?, ancre: Vector2?): any
	local voulue = T.Icones[nom] or nom
	local case = CASES[voulue]
	if not case and not string.find(voulue, "rbxasset", 1, true) then
		local f = Kit.cadre(parent, pos, D2(taille, taille), { Name = "Icone", AnchorPoint = ancre or V2(0, 0) })
		dessiner(f, nom, taille, couleur, epaisseur)
		return f
	end
	local im = neuf("ImageLabel", parent, { Name = "Icone", BackgroundTransparency = 1, Position = pos or D2(0, 0), Size = D2(taille, taille), AnchorPoint = ancre or V2(0, 0), ScaleType = Enum.ScaleType.Fit })
	if not case then
		im.Image = voulue
		return im
	end
	local planche = "icones" .. case[1]
	im:SetAttribute("Case", voulue)
	Images.mettre(im, planche, function()
		local e = Images.echelle(planche)
		im.ImageRectOffset, im.ImageRectSize = V2(case[2], case[3]) * e, V2(128, 128) * e
	end, function()
		if TRAITS[nom] then
			dessiner(im, nom, taille, couleur, epaisseur)
		end
	end)
	return im
end
-- Change la couleur d'une icône au trait. Une icône en relief garde ses couleurs.
function Kit.colorer(icone: Instance, couleur: Color3)
	for _, t in icone:GetChildren() do
		if t:IsA("Path2D") and t.Name ~= "Ombre" then
			t.Color3 = couleur
		end
	end
end
-- Assombrit une icône (pas disponible) ou la remet en couleur.
function Kit.eteindre(icone: any, oui: boolean)
	if icone:IsA("ImageLabel") then
		icone.ImageColor3 = if oui then Color3.fromRGB(92, 92, 128) else Kit.BLANC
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

-- Petits motifs répétés dans un fond.
function Kit.motif(o: Instance, transparence: number?, teinte: Color3?, rayon: number?, carreau: number?): ImageLabel
	local im = neuf("ImageLabel", o, {
		Name = "Motif", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 0, ScaleType = Enum.ScaleType.Tile, TileSize = D2(carreau or 128, carreau or 128), ImageColor3 = teinte or Kit.BLANC,
	})
	if rayon then
		Kit.coins(im, rayon)
	end
	Images.mettre(im, "motif", function()
		im.ImageTransparency = transparence or T.Motif
	end)
	return im
end
-- Rayons de lumière qui tournent derrière une belle récompense.
function Kit.rayons(o: Instance, taille: number, couleur: Color3?, transparence: number?, pos: UDim2?): ImageLabel
	local im = neuf("ImageLabel", o, { Name = "Rayons", BackgroundTransparency = 1, AnchorPoint = V2(0.5, 0.5), Position = pos or UDim2.fromScale(0.5, 0.5), Size = D2(taille, taille), ZIndex = 0, ImageColor3 = couleur or C.OrClair })
	Images.mettre(im, "rayons", function()
		im.ImageTransparency = transparence or 0.35
	end)
	Kit.boucle(im, { Rotation = 360 }, T.TourRayons)
	return im
end
-- Un reflet blanc qui passe de temps en temps sur une carte ou un bouton.
function Kit.reflet(o: Instance, attente: number?, rayon: number?): Frame
	local m = (rayon or T.Rayon) * 0.3
	local coupe = Kit.cadre(o, D2(m, m), D(1, -2 * m, 1, -2 * m), { Name = "Reflet", ClipsDescendants = true, ZIndex = 3 })
	local r = Kit.fond(coupe, D(-0.3, 0, 0.5, 0), D(0.16, 0, 2.4, 0), Kit.BLANC, 0.55, { AnchorPoint = V2(0.5, 0.5), Rotation = 22 })
	Kit.boucle(r, { Position = D(1.3, 0, 0.5, 0) }, 0.8, Enum.EasingStyle.Sine, false, attente or 3.4)
	return r
end
function Kit.flotter(o: GuiObject, points: number?, attente: number?)
	Kit.boucle(o, { Position = o.Position - D2(0, points or T.Flotte) }, 1.3, Enum.EasingStyle.Sine, true, attente)
end
-- Carte en relief : couleur vive, contour noir épais, filet clair à l'intérieur.
-- o : rayon, contour (épaisseur), plat (sans filet), motif, props (propriétés du cadre).
function Kit.carte(parent: Instance?, pos: UDim2?, taille: UDim2?, couleur: Color3?, o: Options?): any
	local x: Options = o or {}
	local rayon = x.rayon or T.Rayon
	local f = Kit.fond(parent, pos, taille, couleur or C.Fond, 0, x.props)
	Kit.coins(f, rayon)
	Kit.bord(f, C.Contour, x.contour or T.Contour, 0)
	Kit.degrade(f, 90, ColorSequence.new(Kit.BLANC, Color3.new(0.8, 0.8, 0.86)))
	if not x.plat then
		local filet = Kit.cadre(f, D2(2, 2), D(1, -4, 1, -4), { Name = "Filet", ZIndex = 0 })
		Kit.coins(filet, math.max(2, rayon - 2))
		neuf("UIStroke", filet, { Color = Kit.BLANC, Thickness = 2, Transparency = 0.72, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	end
	if x.motif then
		Kit.motif(f, nil, nil, rayon)
	end
	return f
end
-- Carte de la couleur de l'onglet ouvert.
function Kit.panneau(parent: Instance?, pos: UDim2?, taille: UDim2?, props: Options?): any
	return Kit.carte(parent, pos, taille, C.Fond, { props = props })
end
-- Creux sombre dans une carte, pour poser des cases ou un nombre.
function Kit.creux(parent: Instance?, pos: UDim2?, taille: UDim2?, props: Options?): any
	local f = Kit.fond(parent, pos, taille, C.Creux, 0, props)
	Kit.coins(f, 10)
	Kit.bord(f, C.Contour, 2.4, 0)
	return f
end
-- Feuille claire, pour les textes à lire.
function Kit.parchemin(parent: Instance?, pos: UDim2?, taille: UDim2?, props: Options?): any
	return Kit.carte(parent, pos, taille, C.Papier, { props = props, plat = true })
end
-- Petite étiquette penchée : « NOUVEAU », « GARANTI »…
function Kit.etiquette(parent: Instance?, texte: string, couleur: Color3, pos: UDim2, ancre: Vector2?, taille: number?, angle: number?): any
	local n = taille or 14
	local f = Kit.fond(parent, pos, D2(0, math.ceil(n * 1.55)), couleur, 0, { Name = "Etiquette", AutomaticSize = Enum.AutomaticSize.X, AnchorPoint = ancre or V2(0.5, 0.5), Rotation = angle or 0, ZIndex = 6 })
	Kit.coins(f, 8)
	Kit.bord(f, C.Contour, 2.4, 0)
	Kit.marges(f, 9, 0)
	Kit.texte(f, texte, n, { auto = true, x = "c", dim = D2(0, 0) }).Size = UDim2.fromScale(0, 1)
	return f
end
-- Joli message quand il n'y a encore rien à montrer.
function Kit.rien(parent: Instance?, icone: string, titre: string, texte: string): any
	local f = Kit.cadre(parent, UDim2.fromScale(0.5, 0.5), D2(520, 250), { Name = "Rien", AnchorPoint = V2(0.5, 0.5) })
	Kit.rayons(f, 300, C.Bord, 0.7, D(0.5, 0, 0, 82))
	local i = Kit.icone(f, icone, 128, nil, nil, D(0.5, 0, 0, 16), V2(0.5, 0))
	Kit.flotter(i)
	Kit.texte(f, titre, 28, { x = "c", pos = D2(0, 156), dim = D(1, 0, 0, 34) })
	Kit.texte(f, texte, 18, { x = "c", plis = true, y = "h", couleur = C.TexteDoux, pos = D2(0, 194), dim = D(1, 0, 0, 52) })
	return f
end
function Kit.separation(parent: Instance?, y: number, props: Options?): any
	local o = Kit.fond(parent, D(0, 12, 0, y), D(1, -24, 0, 4), C.Creux, 0, props)
	Kit.coins(o, 2)
	return o
end

-------------------------------------------------------------- Boutons
local contourManette = neuf("Frame", nil, { BackgroundTransparency = 1, Size = D(1, 14, 1, 14), Position = D2(-7, -7) })
Kit.coins(contourManette, T.Rayon + 6)
Kit.bord(contourManette, Kit.BLANC, 4)

export type Bouton = {
	o: TextButton, plaque: Frame, corps: Frame, label: TextLabel?, icone: any,
	choisir: (boolean) -> (), activer: (boolean) -> (), nommer: (string) -> (), teindre: (string) -> (), colorer: (Color3, Color3?, Color3?) -> (),
}
local BLANCHEUR = ColorSequence.new(Kit.BLANC, Color3.new(0.84, 0.84, 0.9))
-- Bouton en relief : bord foncé dessous, il grossit au survol et s'enfonce au clic. Choisi, il a un gros contour doré.
-- o : texte, icone, tailleIcone, style (Config/ThemeMenu, Boutons), couleurs, taille (texte), pos, dim, ancre, ordre, auto (largeur),
--     gauche, debout (icône au-dessus du texte), relief, rayon, grossir, fixe (ne dit rien au survol), action.
function Kit.bouton(parent: Instance?, o: Options): Bouton
	local S: { Color3 } = o.couleurs or T.Boutons[o.style or "sombre"]
	local rayon, relief = o.rayon or T.Rayon, o.relief or T.Relief
	local b: TextButton = neuf("TextButton", parent, {
		Name = o.nom or "Bouton", Text = "", AutoButtonColor = false, Position = o.pos or D2(0, 0), Size = o.dim or D2(120, 48), AnchorPoint = o.ancre or V2(0, 0),
		BackgroundTransparency = 1, LayoutOrder = o.ordre or 0, SelectionImageObject = contourManette,
	})
	local corps = Kit.cadre(b, UDim2.fromScale(0.5, 0.5), nil, { Name = "Corps", AnchorPoint = V2(0.5, 0.5) })
	local zoom: UIScale = neuf("UIScale", corps, {})
	local socle = Kit.fond(corps, nil, nil, S[3], 0, { Name = "Socle" })
	Kit.coins(socle, rayon)
	local bord = Kit.bord(socle, C.Contour, o.contour or T.Contour, 0)
	local plaque = Kit.fond(corps, D2(0, 0), D(1, 0, 1, -relief), S[1], 0, { Name = "Plaque", ZIndex = 2 })
	Kit.coins(plaque, rayon)
	local teinte = Kit.degrade(plaque, 90, BLANCHEUR)
	local brillant = Kit.fond(plaque, D2(4, 3), D(1, -8, 0.42, 0), Kit.BLANC, 0.76, { Name = "Brillant", ZIndex = 0 })
	Kit.coins(brillant, math.max(3, rayon - 4))
	local rang = Kit.cadre(plaque, nil, nil, { Name = "Rang", ZIndex = 2 })
	local ecart = o.ecart or (if o.debout then 0 else 8)
	Kit.liste(rang, if o.debout then "y" else "x", ecart, {
		HorizontalAlignment = if o.gauche then Enum.HorizontalAlignment.Left else Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center,
	})
	if not o.debout then
		Kit.marges(rang, o.marge or 14, 0)
	end
	-- « auto » : le bouton prend la largeur de son icône et de son texte.
	local ecrit = o.texte or ""
	local tailleTexte = o.taille or 20
	local function ajuster()
		if o.auto then
			local mien = ecrit
			local autour = 2 * (o.marge or 14) + (if o.icone then (o.tailleIcone or 30) + ecart else 0)
			Kit.largeur(mien, tailleTexte, Kit.TITRE, function(n: number)
				if mien == ecrit then
					b.Size = D2(n + 4 + autour, b.Size.Y.Offset)
				end
			end)
		end
	end
	ajuster()
	local ic = if o.icone then Kit.icone(rang, o.icone, o.tailleIcone or 30, o.couleurIcone or Kit.BLANC) else nil
	local label: TextLabel? = if o.texte then Kit.texte(rang, o.texte, tailleTexte, { auto = true, ordre = 2, x = "c" }) else nil
	local actif, choisi, dessus, appuye = true, false, false, false
	local function peindre()
		local vif = dessus and actif
		Kit.anime(plaque, { BackgroundColor3 = if not actif then C.Eteint elseif vif then S[2] else S[1], Position = D2(0, if appuye then relief - 1 else 0) }, if appuye then 0.05 else nil)
		socle.BackgroundColor3 = if actif then S[3] else C.EteintSombre
		bord.Color = if choisi then C.Or else C.Contour
		bord.Thickness = (o.contour or T.Contour) + (if choisi then 2 else 0)
		Kit.anime(zoom, { Scale = if appuye then 0.98 elseif vif then o.grossir or T.Grossir else 1 })
		if ic then
			Kit.eteindre(ic, not actif)
		end
		if label then
			label.TextColor3 = if actif then C.Texte else Color3.fromRGB(214, 220, 240)
		end
	end
	local function survol(oui: boolean)
		dessus = oui
		if oui and actif and not o.fixe then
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
	local moi: Bouton
	moi = {
		o = b, plaque = plaque, corps = corps, label = label, icone = ic,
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
		teindre = function(style: string)
			S = T.Boutons[style]
			peindre()
		end,
		colorer = function(repos: Color3, survole: Color3?, dessous: Color3?)
			S = { repos, survole or repos:Lerp(Kit.BLANC, 0.2), dessous or repos:Lerp(C.Contour, 0.42) }
			peindre()
		end,
	}
	return moi
end

-- Gros bouton carré : une icône qui dépasse en haut, et son nom en bas.
-- o : nom, texte, icone, tailleIcone, couleurs, pos, dim, ordre, taille (texte), action.
function Kit.carre(parent: Instance?, o: Options): Bouton
	local b = Kit.bouton(parent, { nom = o.nom, couleurs = o.couleurs, style = o.style, pos = o.pos, dim = o.dim, ancre = o.ancre, ordre = o.ordre, rayon = o.rayon or 20, contour = 4, relief = 8, grossir = 1.07, action = o.action })
	Kit.motif(b.plaque, 0.86, nil, 18)
	local t = o.tailleIcone or 88
	local ic = Kit.icone(b.plaque, o.icone, t, nil, nil, D(0.5, 0, 0, -12), V2(0.5, 0))
	ic.ZIndex = 3
	local l = Kit.texte(b.plaque, o.texte, o.taille or 19, { x = "c", y = "b", plis = true, pos = D(0.5, 0, 1, -6), ancre = V2(0.5, 1), dim = D(1, -2, 0, 48), z = 4 })
	l.LineHeight = 0.86
	b.icone, b.label = ic, l
	return b
end

-- Pastille rouge en haut à droite : quelque chose à récupérer. mettre(0) la cache, mettre(true) sans nombre.
export type Pastille = { o: Frame, mettre: (number | boolean) -> () }
function Kit.pastille(parent: Instance, pos: UDim2?): Pastille
	local p = Kit.fond(parent, pos or D(1, 8, 0, -8), D2(28, 28), C.Rouge, 0, { AnchorPoint = V2(1, 0), Name = "Pastille", ZIndex = 8, Visible = false })
	Kit.coins(p, 14)
	Kit.bord(p, C.Contour, 3, 0)
	local zoom = neuf("UIScale", p, {})
	Kit.boucle(zoom, { Scale = 1.16 }, 0.55, Enum.EasingStyle.Sine, true)
	local t = Kit.texte(p, "", 17, { x = "c", dim = UDim2.fromScale(1, 1) })
	return {
		o = p,
		mettre = function(n: number | boolean)
			p.Visible = n == true or (type(n) == "number" and n > 0)
			t.Text = if type(n) == "number" then tostring(math.min(99, n)) else "!"
		end,
	}
end

-- Rangée d'onglets. liste : { { nom, texte, icone, style? } }. L'onglet choisi a un gros contour doré.
export type Onglets = { o: Frame, boutons: { [string]: Bouton }, choisir: (string) -> () }
function Kit.onglets(parent: Instance, pos: UDim2, dim: UDim2, liste: { { any } }, action: (string) -> (), taille: number?, large: number?): Onglets
	local f = Kit.cadre(parent, pos, dim, { Name = "Onglets" })
	Kit.liste(f, "x", 10, { VerticalAlignment = Enum.VerticalAlignment.Center })
	local boutons: { [string]: Bouton } = {}
	for i, x in liste do
		boutons[x[1]] = Kit.bouton(f, { nom = "Onglet_" .. x[1], texte = x[2], icone = x[3], taille = taille or 19, tailleIcone = 34, marge = 12, ordre = i, style = x[4] or "sombre", auto = large == nil, dim = D2(large or 0, 50), action = function()
			action(x[1])
		end })
	end
	return {
		o = f, boutons = boutons,
		choisir = function(nom: string)
			for n, b in boutons do
				b.choisir(n == nom)
			end
		end,
	}
end

-------------------------------------------------------------- Fenêtres
export type Fenetre = { o: Frame, zone: Frame, titre: TextLabel, fermer: Bouton, retour: Bouton, habiller: (string, string, string) -> (), decaler: (number) -> (), ouvrir: () -> () }
-- Une fenêtre : le titre et l'icône dépassent en haut, un gros X rouge dépasse à droite. Elle s'ouvre avec un petit rebond.
-- « retour » est un bouton bleu à côté du X, caché au départ. « decaler » pousse le titre vers la droite (les boutons de Roblox sont en haut à gauche).
function Kit.fenetre(parent: Instance?, nom: string, pos: UDim2, dim: UDim2, fermer: () -> (), ancre: Vector2?): Fenetre
	local o = Kit.fond(parent, pos, dim, Kit.teinte.cadre, 0, { Name = nom, AnchorPoint = ancre or V2(0, 0), Active = true })
	Kit.coins(o, T.RayonFenetre)
	Kit.bord(o, C.Contour, T.ContourFenetre, 0)
	Kit.degrade(o, 90, ColorSequence.new(Kit.BLANC, Color3.new(0.78, 0.78, 0.84)))
	local filet = Kit.cadre(o, D2(3, 3), D(1, -6, 1, -6), { Name = "Filet", ZIndex = 0 })
	Kit.coins(filet, T.RayonFenetre - 3)
	neuf("UIStroke", filet, { Color = Kit.BLANC, Thickness = 3, Transparency = 0.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	local fond = Kit.fond(o, D2(12, 34), D(1, -24, 1, -46), C.Creux, 0, { Name = "Fond", ZIndex = 0 })
	Kit.coins(fond, T.RayonFenetre - 8)
	Kit.bord(fond, C.Contour, 3, 0)
	Kit.motif(fond, nil, nil, T.RayonFenetre - 8)
	local zoom = neuf("UIScale", o, {})
	local zone = Kit.cadre(o, D2(26, 54), D(1, -52, 1, -78), { Name = "Zone", ZIndex = 2 })
	-- Le bandeau du titre.
	local bandeau = Kit.fond(o, D2(58, -26), D2(0, 58), Kit.teinte.cadre, 0, { Name = "Bandeau", AutomaticSize = Enum.AutomaticSize.X, ZIndex = 4 })
	Kit.coins(bandeau, 18)
	Kit.bord(bandeau, C.Contour, T.ContourFenetre - 1, 0)
	Kit.degrade(bandeau, 90, ColorSequence.new(Kit.BLANC, Color3.new(0.82, 0.82, 0.88)))
	neuf("UIPadding", bandeau, { PaddingLeft = UDim.new(0, 60), PaddingRight = UDim.new(0, 26) })
	local titre = Kit.texte(bandeau, "", 34, { auto = true, dim = D2(0, 0) })
	titre.Size = UDim2.fromScale(0, 1)
	local place = Kit.cadre(o, D2(22, -46), D2(90, 90), { Name = "Embleme", ZIndex = 5 })
	local x = Kit.bouton(o, { nom = "Fermer", icone = "croix", style = "rouge", tailleIcone = 30, marge = 0, rayon = 16, contour = 4, pos = D(1, 18, 0, -20), ancre = V2(1, 0), dim = D2(62, 60), action = fermer })
	x.o.ZIndex = 6
	local retour = Kit.bouton(o, { nom = "Retour", icone = "retour", style = "bleu", tailleIcone = 28, marge = 0, rayon = 16, contour = 4, pos = D(1, -54, 0, -20), ancre = V2(1, 0), dim = D2(62, 60) })
	retour.o.ZIndex, retour.o.Visible = 6, false
	local moi: Fenetre
	moi = {
		o = o, zone = zone, titre = titre, fermer = x, retour = retour,
		decaler = function(points: number)
			bandeau.Position, place.Position = D2(58 + points, -26), D2(22 + points, -46)
		end,
		habiller = function(onglet: string, texte: string, icone: string)
			local t = T.Onglets[onglet] or T.Onglets.missions
			o.BackgroundColor3, bandeau.BackgroundColor3, fond.BackgroundColor3 = t.cadre, t.cadre, t.creux
			titre.Text = texte
			Kit.vider(place)
			Kit.icone(place, icone, 90)
		end,
		ouvrir = function()
			if not Kit.calme() then
				zoom.Scale = 0.86
				Kit.anime(zoom, { Scale = 1 }, C.Ouverture, Enum.EasingStyle.Back)
			end
		end,
	}
	return moi
end
-- Fait surgir un objet : il grossit d'un coup avec un petit rebond.
function Kit.surgir(o: Instance, attente: number?)
	if Kit.calme() then
		return
	end
	local z = o:FindFirstChild("Surgit") or neuf("UIScale", o, { Name = "Surgit" })
	z.Scale = 0.6
	TweenService:Create(z, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, attente or 0), { Scale = 1 }):Play()
end
-- Les cartes d'une liste arrivent l'une après l'autre, très vite.
function Kit.cascade(liste: Instance)
	if Kit.calme() then
		return
	end
	local l = {}
	for _, e in liste:GetChildren() do
		if e:IsA("GuiObject") and e.Visible then
			table.insert(l, e)
		end
	end
	table.sort(l, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	for i, e in l do
		if i <= 24 then
			Kit.surgir(e, i * T.Cascade)
		end
	end
end
-- Pluie de confettis dans un cadre.
local CONFETTIS = { C.Rouge, C.Or, C.Vert, C.Bleu, C.Violet, Color3.fromHex("FF4FA0"), C.Cristal }
function Kit.confettis(o: GuiObject, nombre: number?)
	if Kit.calme() then
		return
	end
	local h = Random.new()
	for i = 1, nombre or 46 do
		local x = h:NextNumber(0.05, 0.95)
		local p = Kit.fond(o, D(x, 0, -0.08, 0), D2(h:NextInteger(8, 14), h:NextInteger(10, 20)), CONFETTIS[i % #CONFETTIS + 1], 0, { Rotation = h:NextInteger(0, 180), ZIndex = 30 })
		Kit.coins(p, 3)
		Kit.bord(p, C.Contour, 1.6, 0)
		local t = TweenService:Create(p, TweenInfo.new(h:NextNumber(1.1, 2), Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, h:NextNumber(0, 0.35)), { Position = D(x + h:NextNumber(-0.12, 0.12), 0, 1.15, 0), Rotation = h:NextInteger(400, 900) })
		t.Completed:Connect(function()
			p:Destroy()
		end)
		t:Play()
	end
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

-- Grosse barre qui se remplit de gauche à droite (ou de bas en haut).
export type Barre = { o: Frame, plein: Frame, mettre: (number, boolean?) -> (), teinter: (Color3) -> () }
function Kit.barre(parent: Instance?, pos: UDim2, taille: UDim2, couleur: Color3, o: Options?): Barre
	local x: Options = o or {}
	local rayon = x.rayon or 7
	local f = Kit.fond(parent, pos, taille, x.fond or C.Contour, x.voile or 0.1, { AnchorPoint = x.ancre or V2(0, 0), Name = x.nom or "Barre", LayoutOrder = x.ordre or 0 })
	Kit.coins(f, rayon)
	Kit.bord(f, C.Contour, x.contour or 2.4, 0)
	local plein = Kit.fond(f, if x.debout then D(0, 2, 1, -2) else D2(2, 2), D(1, -4, 1, -4), couleur, 0, { Name = "Plein", AnchorPoint = if x.debout then V2(0, 1) else V2(0, 0) })
	Kit.coins(plein, math.max(1, rayon - 2))
	Kit.degrade(plein, if x.debout then 0 else 90, ColorSequence.new({ ColorSequenceKeypoint.new(0, Kit.BLANC), ColorSequenceKeypoint.new(0.45, Kit.BLANC), ColorSequenceKeypoint.new(0.5, Color3.new(0.82, 0.82, 0.86)), ColorSequenceKeypoint.new(1, Color3.new(0.74, 0.74, 0.8)) }))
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
		ScrollBarThickness = 8, ScrollBarImageColor3 = C.Bord, ScrollingDirection = if x then Enum.ScrollingDirection.X else Enum.ScrollingDirection.Y, ClipsDescendants = true, Selectable = false,
	})
end

-- La touche à appuyer, dessinée comme une vraie touche de clavier.
function Kit.touche(parent: Instance?, texte: string, o: Options?): any
	local x: Options = o or {}
	local h = x.h or 26
	local f = Kit.fond(parent, x.pos, D2(0, h), Kit.BLANC, 0, { AutomaticSize = Enum.AutomaticSize.X, AnchorPoint = x.ancre or V2(0, 0), LayoutOrder = x.ordre or 0, Name = "Touche", ZIndex = x.z or 1 })
	Kit.coins(f, 7)
	Kit.bord(f, C.Contour, 2.4, 0)
	Kit.degrade(f, 90, ColorSequence.new({ ColorSequenceKeypoint.new(0, Kit.BLANC), ColorSequenceKeypoint.new(0.8, Color3.new(0.94, 0.95, 1)), ColorSequenceKeypoint.new(0.82, Color3.new(0.66, 0.7, 0.84)), ColorSequenceKeypoint.new(1, Color3.new(0.66, 0.7, 0.84)) }))
	neuf("UISizeConstraint", f, { MinSize = V2(h, h) })
	Kit.marges(f, 7, 0)
	local l = Kit.texte(f, texte, x.taille or 16, { x = "c", couleur = C.Contour, dim = UDim2.fromScale(0, 0.9) })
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
	if Kit.calme() then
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
