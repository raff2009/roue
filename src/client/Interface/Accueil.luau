--!strict
-- L'accueil, posé sur la scène 3D : profil en haut à gauche, logo au centre, réglages à droite, les pages à gauche,
-- l'or et les cristaux en bas, et JOUER en grand en bas à droite. Chaque page a son propre fichier.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Noms = require(Vertige.Config.Noms)
local Mv = require(Vertige.Config.Mouvements)
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local Decor = require(script.Parent.Parent.Decor)
local Images = require(script.Parent.Parent.Images)
local Sons = require(script.Parent.Parent.Sons)
local Boutique = require(script.Parent.Boutique)
local Confirmer = require(script.Parent.Confirmer)
local Inventaire = require(script.Parent.Inventaire)
local Jouer = require(script.Parent.Jouer)
local Parametres = require(script.Parent.Parametres)
local Passe = require(script.Parent.Passe)
local Potions = require(script.Parent.Potions)
local Quetes = require(script.Parent.Quetes)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Accueil = {}

local page: ScreenGui
local racine: Frame
local ouvert: string? = nil
local fenetre: any
local titreFenetre: any
local contenus: { [string]: any } = {}
local boutons: { [string]: Kit.Bouton } = {}
local pastilles: { [string]: Kit.Pastille } = {}
local vues: { [string]: any } = {}
local NOMS = { jouer = "JOUER", inventaire = "INVENTAIRE", boutique = "BOUTIQUE", passe = "PASS DE COMBAT", quetes = "QUÊTES", parametres = "PARAMÈTRES", messages = "MESSAGES" }
local COLONNE = { "inventaire", "boutique", "passe", "quetes" }
-- Largeur de chaque page (sinon, tout l'écran). L'inventaire laisse la place au personnage.
local LARGEURS: { [string]: number } = { inventaire = 800, parametres = 1010, messages = 780 }

-- La hauteur prise en haut par les boutons de Roblox, dans nos mesures.
local function bandeau(): number
	return math.max(36, (GuiService.TopbarInset.Height + 4) / Kit.e)
end

-------------------------------------------------------------- Discussion de Roblox
local discute = false
local function discussion(oui: boolean, droite: boolean)
	discute = oui
	pcall(function()
		local f = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
		local b = TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
		if f and b then
			f.HorizontalAlignment = if droite then Enum.HorizontalAlignment.Right else Enum.HorizontalAlignment.Left
			f.Enabled, b.Enabled = oui, oui
		end
	end)
end

-------------------------------------------------------------- Messages
local MESSAGES = {
	{ "Bienvenue, soldat", "Commence par le terrain d'entraînement : maintiens un câble, relâche-le au bon moment, et enchaîne avec l'autre côté." },
	{ "La nuque, rien d'autre", "Un titan ne tombe que si tu tranches sa nuque. Plus tu arrives vite, plus la lame entre." },
	{ "Tes premiers sérums", "Les raids donnent le sérum de leur boss, et une mission de rang B ou A peut toujours surprendre. Un sérum ne s'achète jamais : il se mérite." },
	{ "Des récompenses chaque jour", "Les quêtes changent tous les jours et font avancer ton pass de combat. La première victoire du jour compte double." },
}
local lus = false
local function messages(parent: Frame): any
	local z = Kit.defile(parent, D2(0, 0), UDim2.fromScale(1, 1))
	Kit.liste(z, "y", 12)
	Kit.marges(z, 4, 4)
	for i, m in MESSAGES do
		local c = Kit.parchemin(z, D2(0, 0), D(1, -10, 0, 88), { LayoutOrder = i })
		Kit.icone(c, "messages", 32, C.RougeSombre, 2, D(0, 18, 0.5, 0), V2(0, 0.5))
		Kit.texte(c, m[1], 20, { titre = true, couleur = C.RougeSombre, pos = D2(68, 9), dim = D(1, -84, 0, 26) })
		Kit.texte(c, m[2], 16, { plis = true, y = "h", couleur = C.Encre, pos = D2(68, 36), dim = D(1, -84, 0, 46) })
	end
	return {}
end
local PAGES: { [string]: (Frame) -> any } = {
	jouer = Jouer.construire, inventaire = Inventaire.construire, boutique = Boutique.construire, passe = Passe.construire, quetes = Quetes.construire, parametres = Parametres.construire, messages = messages,
}

-------------------------------------------------------------- Mise en place selon l'écran et la page ouverte
local function glisser(o: GuiObject, pos: UDim2, dim: UDim2?, sec: boolean)
	o:SetAttribute("Place", pos) -- là où il doit finir, même si une entrée en scène commence
	if sec then
		o.Position = pos
		if dim then
			o.Size = dim
		end
	else
		Kit.anime(o, if dim then { Position = pos, Size = dim } else { Position = pos }, 0.28, Enum.EasingStyle.Quint)
	end
end
-- La place du logo, entre le profil et les boutons de droite.
local function placeLogo(): (UDim2, number)
	return D(0.5, if Kit.compact then 13 else 34, 0, if Kit.compact then 10 else 8), if Kit.compact then 0.62 else math.min(0.88, (Kit.large - 645) / 700)
end
local function disposer(sec: boolean?)
	local tout = sec ~= false
	local compact, W, H, haut = Kit.compact, Kit.large, Kit.haut, bandeau()
	local ouverte = ouvert ~= nil
	local plein = compact and ouverte -- sur un petit écran, une page prend toute la place
	vues.profil.Visible, vues.colonne.Visible, vues.droite.Visible = not plein, not plein, not plein
	vues.logo.Visible = not ouverte
	vues.serveur.Visible = not ouverte and not compact
	vues.bourse.Visible = not plein and ouvert ~= "boutique"
	vues.jouer.o.Visible = not ouverte or (ouvert == "inventaire" and not compact)
	vues.escouade.o.Visible = vues.groupe ~= nil and not ouverte
	vues.potions.Visible = not ouverte
	glisser(vues.profil, D2(16, haut), D2(if compact then 270 else 318, 78), tout)
	if not Accueil.intro then
		vues.logo.Position, vues.echelleLogo.Scale = placeLogo()
	end
	Kit.placer(vues.droite, D(1, -16, 0, haut))
	vues.potions.Position = D(1, -16, 0, haut + 66)
	-- La colonne de gauche : boutons larges à l'accueil, icônes seules quand une page est ouverte.
	local hb = if compact then 50 else 62
	local lb = if ouverte then 62 elseif compact then 200 else 248
	local yb = haut + (if compact then 88 else 104)
	glisser(vues.colonne, D2(16, yb), D2(lb, 4 * hb + 3 * 10), tout)
	for i, n in COLONNE do
		glisser(boutons[n].o, D2(0, (i - 1) * (hb + 10)), D2(lb, hb), tout)
		if boutons[n].label then
			(boutons[n].label :: TextLabel).Visible = not ouverte
		end
	end
	glisser(vues.bourse, if ouverte then D(0, 350, 0, haut + 14) else D(0, 16, 1, -16), nil, tout)
	vues.bourse.AnchorPoint = if ouverte then V2(0, 0) else V2(0, 1)
	vues.jouer.o.Size = if compact then D2(250, 80) else D2(336, 108)
	Kit.placer(vues.jouer.o, D(1, -18, 1, -18))
	Kit.placer(vues.escouade.o, D(1, -18, 1, if compact then -106 else -138))
	-- La fenêtre
	local y = if compact then haut + 4 else haut + 92
	local x = if compact then 12 else 92
	local l = if compact then W - 24 else math.min(W - x - 16, LARGEURS[ouvert or ""] or math.huge, if ouvert == "inventaire" then W - x - 388 else math.huge)
	Kit.placer(fenetre, D2(x, y))
	fenetre.Size = D2(l, H - y - (if compact then 10 else 16))
	Kit.anime(vues.voile, { BackgroundTransparency = if not ouverte then 1 elseif ouvert == "inventaire" and not compact then 0.8 else 0.35 }, 0.25)
	Decor.regarder(if compact or not ouverte then "accueil" elseif ouvert == "inventaire" then "inventaire" else "fenetre")
end

function Accueil.ouvrir(nom: string?)
	if ouvert == nom then
		return
	end
	local avant = ouvert and contenus[ouvert]
	ouvert = nom
	Contexte.pageOuverte = nom
	Contexte.dire("ouverte", nom)
	if avant then
		avant.zone.Visible = false
		if avant.vue.fermer then
			avant.vue.fermer()
		end
	end
	for n, b in boutons do
		b.choisir(n == nom)
	end
	fenetre.Visible = nom ~= nil
	disposer(false)
	if not nom then
		Sons.jouer("ui_ferme")
		Kit.viser(vues.jouer.o)
		return
	end
	local c = contenus[nom]
	if not c then
		local zone = Kit.cadre(fenetre, D2(18, 58), D(1, -36, 1, -74), { Name = nom })
		c = { zone = zone, vue = PAGES[nom](zone) }
		contenus[nom] = c
	end
	c.zone.Visible = true
	titreFenetre.Text = NOMS[nom]
	if nom == "messages" then
		lus = true
		pastilles.messages.mettre(0)
	end
	if c.vue.ouvrir then
		c.vue.ouvrir()
	end
	Sons.jouer("ui_onglet")
	Kit.entrer(fenetre, 0, 22)
	Kit.viser(c.vue.premier and c.vue.premier() or vues.fermer.o)
end
function Accueil.basculer(nom: string)
	Accueil.ouvrir(if ouvert == nom then nil else nom)
end

-------------------------------------------------------------- Profil : portrait, pseudo, niveau, XP
local function profil()
	local moi = Players.LocalPlayer :: Player
	local p = Kit.panneau(racine, D2(16, 36), D2(318, 78), { Name = "Petit" })
	p.Name = "Profil"
	vues.profil = p
	local rond = Kit.fond(p, D2(12, 9), D2(60, 60), C.Cuir, 0, { Name = "Portrait" })
	Kit.coins(rond, 30)
	Kit.bord(rond, C.Or, 2.4, 0)
	Kit.icone(rond, "blason", 38, C.OrSombre, 2, UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
	local tete = Kit.neuf("ImageLabel", rond, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	Kit.coins(tete, 30)
	task.spawn(function()
		local ok, url = pcall(function()
			return (Players:GetUserThumbnailAsync(math.max(1, moi.UserId), Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150))
		end)
		if ok then
			tete.Image = url
		end
	end)
	Kit.texte(p, moi.DisplayName, 21, { titre = true, coupe = true, pos = D2(84, 7), dim = D(1, -98, 0, 26) })
	local niveau = Kit.texte(p, "NIVEAU 1", 15, { titre = true, couleur = C.Or, pos = D2(84, 32), dim = D(0.5, -40, 0, 20) })
	local xp = Kit.texte(p, "", 13, { x = "d", couleur = C.TexteDoux, pos = D(1, -14, 0, 32), ancre = V2(1, 0), dim = D2(150, 20) })
	local barre = Kit.barre(p, D2(84, 55), D(1, -98, 0, 11), C.Or, { rayon = 4 })
	Contexte.sur("profil", function()
		local d = Contexte.profil
		niveau.Text = "NIVEAU " .. d.niveau
		barre.mettre(d.xp / math.max(1, d.demande))
		xp.Text = `{Kit.nombre(d.xp)} / {Kit.nombre(d.demande)}`
	end)
end

-------------------------------------------------------------- L'or et les cristaux
local function bourse()
	local b = Kit.cadre(racine, D(0, 16, 1, -16), D2(396, 50), { Name = "Bourse", AnchorPoint = V2(0, 1) })
	vues.bourse = b
	Kit.liste(b, "x", 10)
	local montants: { [string]: any } = {}
	for i, m in { { "or_", "or_", C.Or, "PlusOr" }, { "cristaux", "cristal", C.Cristal, "PlusCristaux" } } :: { { any } } do
		local f = Kit.panneau(b, D2(0, 0), D2(193, 50), { Name = "Petit", LayoutOrder = i })
		Kit.icone(f, m[2], 30, m[3], 2.1, D(0, 12, 0.5, 0), V2(0, 0.5))
		local t = Kit.texte(f, "0", 22, { titre = true, pos = D2(52, 0), dim = D(1, -96, 1, 0) })
		Kit.bouton(f, { nom = m[4], icone = "plus", style = "vert", tailleIcone = 17, marge = 2, rayon = 5, pos = D(1, -9, 0.5, 0), ancre = V2(1, 0.5), dim = D2(32, 32), action = function()
			-- Directement sur les packs de monnaie.
			Accueil.ouvrir("boutique")
			contenus.boutique.vue.montrer("monnaie")
		end })
		montants[m[1]] = t
	end
	local vu: { [string]: number } = {}
	Contexte.sur("profil", function()
		for cle, t in montants do
			local n = Contexte.profil[cle]
			if vu[cle] and vu[cle] ~= n and Contexte.ecran == "menu" then
				Kit.compter(t, vu[cle], n, 0.6)
			else
				t.Text = Kit.nombre(n)
			end
			vu[cle] = n
		end
	end)
end

-------------------------------------------------------------- Logo
local function logo()
	local g = Kit.cadre(racine, D(0.5, 0, 0, 8), D2(700, 164), { Name = "Logo", AnchorPoint = V2(0.5, 0) })
	vues.logo = g
	vues.echelleLogo = Kit.neuf("UIScale", g, {})
	-- Le nom en texte reste derrière tant que l'image n'est pas prête.
	local secours = Kit.texte(g, Noms.Jeu, 92, { titre = true, x = "c", pos = D2(0, 2), dim = D(1, 0, 0, 104), contour = 0.2 })
	secours.FontFace = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
	Kit.degrade(secours, 90, ColorSequence.new(Color3.fromRGB(255, 240, 210), Color3.fromRGB(196, 146, 84)))
	local im = Kit.neuf("ImageLabel", g, { Position = D(0.5, 0, 0, -8), AnchorPoint = V2(0.5, 0), Size = D2(640, 132), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit })
	Images.mettre(im, "logo", function()
		secours.Visible = false
	end)
	-- Sous-titre entre deux traits, puis l'emblème.
	local s = Kit.texte(g, string.gsub(Noms.SousTitre, "(.)([\128-\191]*)", "%1%2 ") :: any, 18, { fin = true, x = "c", auto = true, pos = D(0.5, 0, 0, 111), ancre = V2(0.5, 0), contour = 0.35 })
	s.Name = "SousTitre"
	for _, k in { -1, 1 } do
		local t = Kit.fond(g, D(0.5, k * 172, 0, 123), D2(76, 1), C.OrClair, 0.35, { AnchorPoint = V2(if k == 1 then 0 else 1, 0) })
		Kit.fondu(t, 0, if k == 1 then 0 else 1, if k == 1 then 1 else 0)
		local b = Kit.fond(g, D(0.5, k * 36, 0, 149), D2(96, 1), C.Or, 0.3, { AnchorPoint = V2(if k == 1 then 0 else 1, 0) })
		Kit.fondu(b, 0, if k == 1 then 0 else 1, if k == 1 then 1 else 0)
	end
	Kit.icone(g, "embleme", 30, C.OrClair, 1.6, D(0.5, 0, 0, 134), V2(0.5, 0))
end

-------------------------------------------------------------- Boutons
local function commandes()
	-- À gauche : les pages.
	local col = Kit.cadre(racine, D2(16, 140), D2(248, 280), { Name = "Colonne" })
	vues.colonne = col
	for _, n in COLONNE do
		boutons[n] = Kit.bouton(col, { nom = n, texte = NOMS[n], icone = n, couleurIcone = C.Or, gauche = true, taille = 20, tailleIcone = 32, marge = 15, dim = D2(248, 62), action = function()
			Accueil.basculer(n)
		end })
		pastilles[n] = Kit.pastille(boutons[n].o)
	end
	-- En haut à droite : amis, messages, discussion, paramètres.
	local r = Kit.cadre(racine, D(1, -16, 0, 36), D2(250, 54), { Name = "Droite", AnchorPoint = V2(1, 0) })
	Kit.liste(r, "x", 10, { HorizontalAlignment = Enum.HorizontalAlignment.Right })
	vues.droite = r
	local function carre(n: string, ordre: number, action: () -> ()): Kit.Bouton
		return Kit.bouton(r, { nom = n, icone = n, style = "metal", tailleIcone = 32, marge = 2, rayon = 9, ordre = ordre, dim = D2(54, 54), action = action })
	end
	carre("amis", 1, Jouer.inviter)
	boutons.messages = carre("messages", 2, function()
		Accueil.basculer("messages")
	end)
	pastilles.messages = Kit.pastille(boutons.messages.o)
	carre("discussion", 3, function()
		discussion(not discute, true)
	end)
	boutons.parametres = carre("parametres", 4, function()
		Accueil.basculer("parametres")
	end)
	-- En bas à droite : JOUER, le plus gros. Un reflet passe dessus de temps en temps.
	local j = Kit.bouton(racine, { nom = "jouer", texte = "JOUER", icone = "lames", couleurIcone = C.OrClair, style = "rouge", taille = 54, tailleIcone = 62, marge = 10, rayon = 10, grossir = 1.05, ancre = V2(1, 1), pos = D(1, -18, 1, -18), dim = D2(336, 108), action = function()
		Accueil.basculer("jouer")
	end })
	vues.jouer = j
	boutons.jouer = j
	local plaque = j.o:FindFirstChild("Plaque") :: Frame
	Kit.biseau(plaque, C.Or, 1.4, 12, 7)
	local coupe = Kit.cadre(plaque, D2(6, 6), D(1, -12, 1, -12), { ClipsDescendants = true, Name = "Reflet" })
	local reflet = Kit.fond(coupe, D(-0.4, 0, 0.5, 0), D(0, 46, 2, 0), Color3.new(1, 1, 1), 0, { AnchorPoint = V2(0.5, 0.5), Rotation = 22 })
	Kit.degrade(reflet, 0, nil, NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.76), NumberSequenceKeypoint.new(1, 1) }))
	task.spawn(function()
		while true do
			task.wait(4.5)
			if Contexte.ecran == "menu" and j.o.Visible then
				reflet.Position = D(-0.2, 0, 0.5, 0)
				Kit.anime(reflet, { Position = D(1.2, 0, 0.5, 0) }, 0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
			end
		end
	end)
	-- Dans un groupe : un rappel au-dessus de JOUER.
	vues.escouade = Kit.bouton(racine, { nom = "Escouade", texte = "", icone = "amis", style = "vert", taille = 17, tailleIcone = 24, ancre = V2(1, 1), pos = D(1, -18, 1, -138), dim = D2(250, 44), action = function()
		Accueil.ouvrir("jouer")
	end })
	vues.escouade.o.Visible = false
	vues.potions = Potions.creer(racine, D(1, -16, 0, 100), V2(1, 0), true)
	-- Au centre en bas : l'état du serveur, discret.
	local s = Kit.cadre(racine, D(0.5, 0, 1, -14), D2(330, 24), { Name = "Serveur", AnchorPoint = V2(0.5, 1) })
	vues.serveur = s
	Kit.liste(s, "x", 8, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
	local point = Kit.fond(s, nil, D2(9, 9), C.Bon, 0, { LayoutOrder = 1 })
	Kit.coins(point, 5)
	local etat = Kit.texte(s, "", 13, { titre = true, auto = true, ordre = 2, contour = 0.5 })
	task.spawn(function()
		while true do
			if Contexte.ecran == "menu" then
				local ping = 0
				pcall(function()
					ping = math.floor((Players.LocalPlayer :: Player):GetNetworkPing() * 1000 + 0.5)
				end)
				etat.Text = `{Noms.Region} • SERVEUR EN LIGNE • {ping} MS`
				point.BackgroundColor3 = if ping > 250 then C.Or else C.Bon
			end
			task.wait(2)
		end
	end)
end

-------------------------------------------------------------- Petits avis de l'accueil
local function avis()
	local b = Kit.panneau(racine, D(0.5, 0, 0, 150), D2(0, 46), { Name = "Petit", AnchorPoint = V2(0.5, 0), ZIndex = 20, Visible = false })
	local t = Kit.texte(b, "", 18, { titre = true, x = "c", dim = UDim2.fromScale(1, 1) })
	local tour = 0
	Contexte.sur("avis", function(texte: string)
		if Contexte.ecran ~= "menu" then
			return
		end
		tour += 1
		local moi = tour
		t.Text = texte
		Kit.largeur(texte, 18, Kit.TITRE, function(n: number)
			if moi == tour then
				b.Size = D2(n + 44, 46)
			end
		end)
		b.Visible = true
		Kit.placer(b, D(0.5, 0, 0, if ouvert then bandeau() + 18 else 176))
		Kit.entrer(b, 0, -16)
		task.wait(3.2)
		if moi == tour then
			b.Visible = false
		end
	end)
	Contexte.sur("groupe_erreur", function(texte: string)
		if Contexte.ecran == "menu" then
			Contexte.dire("avis", texte)
			Sons.jouer("ui_refus")
		end
	end)
end

-------------------------------------------------------------- L'arrivée : du noir au logo, puis les boutons un par un. Un clic la passe.
local vue = false -- l'intro ne se joue qu'une fois
Accueil.intro = false
local function entree(lent: boolean)
	local e = if lent then 0.11 else 0.04
	Kit.entrer(vues.profil, -60, 0, e)
	for i, n in COLONNE do
		Kit.entrer(boutons[n].o, -70, 0, e * (1 + i))
	end
	Kit.entrer(vues.bourse, 0, 50, e * 6)
	Kit.entrer(vues.droite, 60, 0, e * 7)
	Kit.entrer(vues.jouer.o, 80, 0, e * 8)
end
local function introduire()
	vue, Accueil.intro = true, true
	local g, r = Kit.page("Intro", 85, true)
	local noir = Kit.fond(r, D(-0.5, 0, -0.5, 0), UDim2.fromScale(2, 2), Color3.fromRGB(246, 228, 208), 0) -- le blanc des nuages
	local passer = false
	local zone = Kit.neuf("TextButton", r, { Name = "Passer", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = D(-0.5, 0, -0.5, 0), Size = UDim2.fromScale(2, 2), ZIndex = 5 })
	zone.Activated:Connect(function()
		passer = true
	end)
	local mot = Kit.texte(r, "Clique pour passer", 15, { x = "c", couleur = C.TexteDoux, pos = D(0.5, 0, 1, -28), ancre = V2(0.5, 1), dim = D2(300, 22) })
	mot.TextTransparency = 1
	local function attendre(s: number)
		local fin = os.clock() + s
		while os.clock() < fin and not passer do
			task.wait()
		end
	end
	for _, n in { "profil", "colonne", "bourse", "droite", "serveur" } do
		vues[n].Visible = false
	end
	vues.jouer.o.Visible = false
	-- On attend, dans les nuages, que la ville soit construite.
	local debut = os.clock()
	while not Decor.pret and os.clock() - debut < 5 and not passer do
		task.wait()
	end
	Decor.arriver()
	local depart = os.clock()
	local T = Mv.Scenes.arrivee
	local function jusque(s: number)
		attendre(depart + s - os.clock())
	end
	-- Le logo naît au centre de l'écran, puis monte à sa place.
	local _, echelle = placeLogo()
	vues.logo.Position = D(0.5, 0, 0.5, -90)
	vues.echelleLogo.Scale = echelle * 1.5
	vues.logo.Visible = false
	Kit.anime(noir, { BackgroundTransparency = 1 }, T * 0.34, Enum.EasingStyle.Sine)
	Kit.anime(mot, { TextTransparency = 0.2 }, 0.9)
	jusque(T * 0.14)
	vues.logo.Visible = true
	Sons.jouer("ui_annonce", nil, 0.9)
	local grandit = Kit.anime(vues.echelleLogo, { Scale = echelle * 1.32 }, 2.4, Enum.EasingStyle.Quint)
	jusque(T * 0.66)
	grandit:Cancel()
	local place: UDim2
	place, echelle = placeLogo() -- la fenêtre a pu changer de taille entre-temps
	mot.Visible = false
	if passer then
		Decor.passer()
		Kit.anime(noir, { BackgroundTransparency = 1 }, 0.3)
	end
	Kit.anime(vues.logo, { Position = place }, 0.7, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut)
	Kit.anime(vues.echelleLogo, { Scale = echelle }, 0.7, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut)
	jusque(T * 0.9)
	Decor.saluer() -- il t'accueille, le poing sur le cœur
	jusque(T)
	if passer then
		Decor.passer()
	end
	Accueil.intro = false
	if Contexte.ecran == "menu" then
		disposer(false)
		entree(not passer)
		Kit.viser(vues.jouer.o)
	end
	task.wait(0.8)
	g:Destroy()
end

function Accueil.demarrer()
	local g, r = Kit.page("Accueil", 10, false)
	page, racine = g, r
	vues.voile = Kit.fond(racine, D(-0.5, 0, -0.5, 0), UDim2.fromScale(2, 2), Kit.NOIR, 1, { Name = "Voile" })
	-- Ombres douces sur les bords : les textes restent lisibles sur le décor.
	Kit.fondu(Kit.fond(racine, D(-0.5, 0, 0, -40), D(2, 0, 0, 210), Kit.NOIR, 0, { Name = "OmbreHaut" }), 90, 0.4, 1)
	Kit.fondu(Kit.fond(racine, D(-0.5, 0, 1, 40), D(2, 0, 0, 200), Kit.NOIR, 0, { AnchorPoint = V2(0, 1), Name = "OmbreBas" }), 90, 1, 0.35)
	Kit.fondu(Kit.fond(racine, D(0, -40, -0.5, 0), D(0, 400, 2, 0), Kit.NOIR, 0, { Name = "OmbreGauche" }), 0, 0.45, 1)
	Confirmer.demarrer()
	Potions.demarrer()
	logo()
	profil()
	bourse()
	commandes()
	fenetre = Kit.panneau(racine, D2(92, 130), D2(800, 560), { Name = "Fenetre", Visible = false, Active = true, ZIndex = 4 })
	titreFenetre = Kit.texte(fenetre, "", 26, { titre = true, couleur = C.OrClair, pos = D2(26, 13), dim = D2(420, 36) })
	vues.fermer = Kit.bouton(fenetre, { nom = "Fermer", icone = "croix", style = "metal", tailleIcone = 20, marge = 2, pos = D(1, -17, 0, 13), ancre = V2(1, 0), dim = D2(38, 38), action = function()
		Accueil.ouvrir(nil)
	end })
	avis()
	Kit.selonEcran(function()
		disposer(true)
	end)
	Contexte.sur("jouer_titre", function(t: string)
		if ouvert == "jouer" then
			titreFenetre.Text = t
		end
	end)
	-- Une pastille rouge dès qu'une récompense attend.
	Contexte.sur("profil", function()
		local p = Contexte.profil
		local n = 0
		for _ in p.nouveaux do
			n += 1
		end
		pastilles.inventaire.mettre(n)
		pastilles.passe.mettre(Passe.aPrendre(p))
		pastilles.quetes.mettre(Quetes.aPrendre(p))
		pastilles.messages.mettre(if not lus and p.niveau <= 1 and p.stats.missions + p.stats.raids == 0 then #MESSAGES else 0)
	end)
	-- Depuis une autre page : « voir en boutique », « voir le pass ».
	Contexte.sur("boutique", function(id: string?)
		Accueil.ouvrir("boutique")
		if id then
			contenus.boutique.vue.aller(id)
		end
	end)
	Contexte.sur("page", function(nom: string)
		Accueil.ouvrir(nom)
	end)
	Contexte.sur("ecran", function(nom: string)
		page.Enabled = nom == "menu"
		if nom == "menu" then
			discussion(false, true)
			disposer(true)
			if not vue then
				introduire()
			elseif not Accueil.intro then
				if ouvert == "jouer" then
					Jouer.rafraichir()
				elseif not ouvert then
					entree(false)
				end
				Kit.viser(vues.jouer.o)
			end
		else
			discussion(true, false)
			if ouvert and not vues.groupe then
				Accueil.ouvrir(nil)
			end
		end
	end)
	-- Bouton « retour » de la manette ou touche Menu : d'abord les cartes, puis la page.
	Contexte.sur("appui", function(action: string)
		if Contexte.ecran == "menu" and action == "retour" and ouvert and not Confirmer.ouvert then
			if ouvert == "jouer" and Jouer.reculer() then
				return
			end
			Accueil.ouvrir(nil)
		end
	end)
	-- Un groupe rejoint ouvre tout de suite le salon.
	Contexte.sur("groupe_groupe", function(f: any)
		local nouveau = vues.groupe == nil
		vues.groupe = f
		vues.escouade.nommer(`TON ESCOUADE  {#f.membres}/{f.max}`)
		if Contexte.ecran == "menu" and nouveau then
			Accueil.ouvrir("jouer")
		end
	end)
	Contexte.sur("groupe_aucun", function()
		vues.groupe = nil
		vues.escouade.o.Visible = false
	end)
end

return Accueil
