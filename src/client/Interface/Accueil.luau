--!strict
-- L'accueil, d'après la maquette : profil à gauche, logo en haut, rangée de boutons,
-- trois petits boutons en bas à gauche, bandeau du serveur en bas. Les écrans s'ouvrent sous la rangée.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")
local TextChatService = game:GetService("TextChatService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Noms = require(Vertige.Config.Noms)
local Butin = require(Vertige.Config.Boutique)
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local Decor = require(script.Parent.Parent.Decor)
local Images = require(script.Parent.Parent.Images)
local Jouer = require(script.Parent.Jouer)
local Inventaire = require(script.Parent.Inventaire)
local Parametres = require(script.Parent.Parametres)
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
local vues: { [string]: any } = {}
local NOMS = { jouer = "JOUER", boutique = "BOUTIQUE", passe = "PASS DE COMBAT", quetes = "QUÊTES", inventaire = "INVENTAIRE", parametres = "PARAMÈTRES", messages = "MESSAGES" }
local ORDRE = { "jouer", "boutique", "passe", "quetes", "inventaire", "parametres" }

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

-------------------------------------------------------------- Écrans sous la rangée
local MESSAGES = {
	{ "Bienvenue, soldat", "Commence par le terrain d'entraînement : maintiens un câble, relâche-le au bon moment, et enchaîne avec l'autre côté." },
	{ "La nuque, rien d'autre", "Un titan ne tombe que si tu tranches sa nuque. Plus tu arrives vite, plus la lame entre." },
	{ "Tes premiers sérums", "Chaque raid gagné peut donner le sérum de son boss. Un sérum ne s'achète jamais : il se mérite." },
}
local lus = false
local pastille: any
local function bientot(nom: string)
	return function(parent: Frame): any
		local f = Kit.cadre(parent, UDim2.fromScale(0.5, 0.46), D2(460, 190), { AnchorPoint = V2(0.5, 0.5) })
		Kit.icone(f, nom, 74, C.Rouge, 3.4, D(0.5, 0, 0, 0), V2(0.5, 0))
		Kit.texte(f, "BIENTÔT DISPONIBLE", 30, { titre = true, x = "c", pos = D2(0, 88) })
		Kit.texte(f, "Cette page arrive dans une prochaine mise à jour. Rien n'y sera vendu qui donne un avantage au combat.", 16, { x = "c", y = "h", plis = true, couleur = C.TexteDoux, pos = D2(0, 134), dim = D(1, 0, 0, 48) })
		return {}
	end
end
local function messages(parent: Frame): any
	local z = Kit.defile(parent, D2(0, 0), UDim2.fromScale(1, 1))
	Kit.liste(z, "y", 10)
	Kit.marges(z, 4, 4)
	for i, m in MESSAGES do
		local c = Kit.fond(z, nil, D(1, -8, 0, 76), C.FondClair, 0.1, { LayoutOrder = i })
		Kit.coins(c, 7)
		Kit.bord(c, C.Bord, 1, 0.5)
		Kit.icone(c, "messages", 30, C.Rouge, nil, D(0, 18, 0.5, 0), V2(0, 0.5))
		Kit.texte(c, m[1], 19, { titre = true, pos = D2(66, 9), dim = D(1, -80, 0, 24) })
		Kit.texte(c, m[2], 15, { plis = true, y = "h", couleur = C.TexteDoux, pos = D2(66, 34), dim = D(1, -80, 0, 38) })
	end
	return {}
end
local PAGES: { [string]: (Frame) -> any } = {
	jouer = Jouer.construire, inventaire = Inventaire.construire, parametres = Parametres.construire, boutique = bientot("boutique"), passe = bientot("passe"), quetes = bientot("quetes"), messages = messages,
}

local function disposer()
	local compact = Kit.compact
	local W, H, haut = Kit.large, Kit.haut, bandeau()
	local ouverte = ouvert ~= nil
	-- Sur un petit écran, une page ouverte prend toute la place.
	vues.profil.Visible = not (compact and ouverte)
	vues.logo.Visible = not (compact and ouverte)
	vues.rangee.Visible = not (compact and ouverte)
	vues.bas.Visible = not (compact and ouverte)
	vues.bandeau.Visible = not ouverte
	vues.silhouette.Visible = not compact
	vues.infos.Position = D2(0, if compact then 6 else 218)
	Kit.placer(vues.profil, D2(9, haut))
	vues.profil.Size = D2(222, if compact then 292 else math.min(500, H - haut - 104))
	if not compact then
		-- La silhouette cède un peu de place si l'écran est bas.
		vues.silhouette.Size = D(1, -12, 0, math.min(212, H - haut - 104 - 288))
		vues.infos.Position = D2(0, math.min(218, H - haut - 104 - 282))
	end
	local lk = if compact then 0.62 else 1
	vues.logo.Position = D(0.5, if compact then 60 else 0, 0, if compact then 4 else 6)
	vues.echelleLogo.Scale = lk
	Kit.placer(vues.rangee, D2(242, if compact then 116 else 172))
	Kit.placer(vues.bas, D(0, 18, 1, if compact then -14 else -26))
	Kit.placer(vues.bandeau, D(0.5, if compact then 60 else 3, 1, if compact then -14 else -18))
	Kit.placer(fenetre, if compact then D2(12, haut + 6) else D2(262, 236))
	fenetre.Size = if compact then D(1, -24, 1, -haut - 16) else D(1, -280, 1, -236 - 18)
	vues.voile.BackgroundTransparency = if ouverte then 0.35 else 1
	local _ = W
end

function Accueil.ouvrir(nom: string?)
	if ouvert == nom then
		return
	end
	local avant = ouvert and contenus[ouvert]
	if avant then
		avant.zone.Visible = false
		if avant.vue.fermer then
			avant.vue.fermer()
		end
	end
	ouvert = nom
	for n, b in boutons do
		b.choisir(n == nom)
	end
	fenetre.Visible = nom ~= nil
	disposer()
	if not nom then
		Kit.viser(boutons.jouer.o)
		return
	end
	local c = contenus[nom]
	if not c then
		local zone = Kit.cadre(fenetre, D2(16, 56), D(1, -32, 1, -70), { Name = nom })
		c = { zone = zone, vue = PAGES[nom](zone) }
		contenus[nom] = c
	end
	c.zone.Visible = true
	titreFenetre.Text = NOMS[nom]
	titreFenetre.Visible = nom ~= "jouer" -- ses onglets prennent cette place
	if nom == "messages" then
		lus = true
		pastille.Visible = false
	end
	if c.vue.ouvrir then
		c.vue.ouvrir()
	end
	Kit.entrer(fenetre, 0, 18)
	Kit.viser(c.vue.premier and c.vue.premier() or vues.fermer.o)
end
function Accueil.basculer(nom: string)
	Accueil.ouvrir(if ouvert == nom then nil else nom)
end

-------------------------------------------------------------- Profil
local function profil()
	local p = Kit.panneau(racine, D2(9, 36), D2(222, 500), { Name = "Profil" })
	vues.profil = p
	-- Silhouette du joueur : son avatar équipé, dans l'ombre, avec un filet de lumière rouge.
	local v = Kit.neuf("ViewportFrame", p, {
		Name = "Silhouette", Position = D2(6, 6), Size = D(1, -12, 0, 212), BackgroundTransparency = 1, Ambient = Color3.fromRGB(46, 47, 54), LightColor = Color3.fromRGB(196, 52, 44), LightDirection = Vector3.new(0.8, -0.45, -0.35),
	})
	v:SetAttribute("Vue", "profil")
	Kit.fondu(v, 90, 0, 0).Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0), NumberSequenceKeypoint.new(1, 1) })
	vues.silhouette = v
	local monde = Kit.neuf("WorldModel", v)
	local cam = Kit.neuf("Camera", v, { FieldOfView = 30 })
	v.CurrentCamera = cam
	local montre: string? = nil
	local function refaire()
		local cape = Contexte.profil and Contexte.profil.equipe.cape or ""
		if montre == cape then
			return
		end
		if montre then
			Decor.oublier()
		end
		montre = cape
		task.spawn(function()
			local s = Decor.soldat()
			if not s then
				return
			end
			monde:ClearAllChildren()
			Decor.debout(s)
			s:PivotTo(CFrame.Angles(0, math.rad(-18), 0))
			s.Parent = monde
			cam.CFrame = CFrame.lookAt(Vector3.new(0, 1.2, -9.6), Vector3.new(0, 0.85, 0))
		end)
	end
	Contexte.sur("profil", refaire)

	local q = Kit.cadre(p, D2(0, 218), D(1, 0, 0, 282), { Name = "Infos" })
	vues.infos = q
	Kit.texte(q, Players.LocalPlayer and (Players.LocalPlayer :: Player).DisplayName or "", 24, { titre = true, coupe = true, pos = D2(17, -6), dim = D(1, -34, 0, 30) })
	local niveau = Kit.texte(q, "LVL 1", 20, { titre = true, couleur = C.Rouge, pos = D2(17, 24), dim = D(1, -34, 0, 26) })
	local barre = Kit.barre(q, D2(17, 56), D(1, -34, 0, 14), C.Rouge)
	local xp = Kit.texte(q, "0 / 100 XP", 15, { x = "c", titre = true, pos = D2(17, 76), dim = D(1, -34, 0, 22) })
	Kit.separation(q, 104)
	local function monnaie(y: number, icone: string, couleur: Color3, nom: string): any
		Kit.icone(q, icone, 30, couleur, 2, D2(18, y))
		local t = Kit.texte(q, "0", 21, { titre = true, pos = D2(61, y + 1), dim = D(1, -120, 0, 28) })
		Kit.bouton(q, { nom = nom, icone = "plus", tailleIcone = 15, marge = 2, rayon = 5, pos = D(1, -17, 0, y + 1), ancre = V2(1, 0), dim = D2(28, 28), action = function()
			Accueil.ouvrir("boutique")
		end })
		return t
	end
	local cristaux = monnaie(114, "cristal", C.Cristal, "PlusCristaux")
	Kit.separation(q, 154)
	local or_ = monnaie(164, "or_", C.Or, "PlusOr")
	local escadron = Kit.bouton(q, { nom = "Escadron", texte = "ESCADRON D'ATTAQUE", icone = "embleme", style = "rouge", taille = 18, tailleIcone = 26, marge = 6, pos = D2(11, 214), dim = D(1, -22, 0, 50), action = function()
		Accueil.ouvrir("jouer")
		Jouer.onglet("rejoindre")
	end })
	escadron.o.BackgroundColor3 = Color3.fromRGB(24, 12, 14)
	Contexte.sur("profil", function()
		local d = Contexte.profil
		niveau.Text = "LVL " .. d.niveau
		barre.mettre(d.xp / math.max(1, d.demande))
		xp.Text = `{Kit.nombre(d.xp)} / {Kit.nombre(d.demande)} XP`
		cristaux.Text, or_.Text = Kit.nombre(d.cristaux), Kit.nombre(d.or_)
		pastille.Visible = not lus and d.niveau <= 1 and d.stats.missions + d.stats.raids == 0
	end)
end

-------------------------------------------------------------- Logo
local function logo()
	local g = Kit.cadre(racine, D(0.5, 0, 0, 6), D2(700, 164), { Name = "Logo", AnchorPoint = V2(0.5, 0) })
	vues.logo = g
	vues.echelleLogo = Kit.neuf("UIScale", g, {})
	-- Le nom en texte reste derrière tant que l'image n'est pas prête.
	local secours = Kit.texte(g, Noms.Jeu, 92, { titre = true, x = "c", pos = D2(0, 2), dim = D(1, 0, 0, 104), contour = 0.2 })
	secours.FontFace = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
	Kit.degrade(secours, 90, ColorSequence.new(Color3.fromRGB(240, 236, 228), Color3.fromRGB(150, 146, 142)))
	local im = Kit.neuf("ImageLabel", g, { Position = D(0.5, 0, 0, -8), AnchorPoint = V2(0.5, 0), Size = D2(640, 132), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit })
	Images.mettre(im, "logo", function()
		secours.Visible = false
	end)
	-- Sous-titre entre deux traits, puis l'emblème.
	local s = Kit.texte(g, string.gsub(Noms.SousTitre, "(.)([\128-\191]*)", "%1%2 ") :: any, 18, { fin = true, x = "c", auto = true, pos = D(0.5, 0, 0, 111), ancre = V2(0.5, 0), couleur = Color3.fromRGB(222, 218, 212), contour = 0.35 })
	s.Name = "SousTitre"
	for _, k in { -1, 1 } do
		local t = Kit.fond(g, D(0.5, k * 172, 0, 123), D2(76, 1), C.Texte, 0.35, { AnchorPoint = V2(if k == 1 then 0 else 1, 0) })
		Kit.fondu(t, 0, if k == 1 then 0 else 1, if k == 1 then 1 else 0)
		local b = Kit.fond(g, D(0.5, k * 36, 0, 149), D2(96, 1), C.TexteDoux, 0.3, { AnchorPoint = V2(if k == 1 then 0 else 1, 0) })
		Kit.fondu(b, 0, if k == 1 then 0 else 1, if k == 1 then 1 else 0)
	end
	Kit.icone(g, "embleme", 30, Color3.fromRGB(226, 224, 220), 1.6, D(0.5, 0, 0, 134), V2(0.5, 0))
end

-------------------------------------------------------------- Rangée de boutons et bas de l'écran
local function rangee()
	local r = Kit.cadre(racine, D2(242, 172), D2(762, 50), { Name = "Rangee" })
	Kit.liste(r, "x", 6)
	vues.rangee = r
	local largeurs = { jouer = 130, boutique = 116, passe = 147, quetes = 107, inventaire = 119, parametres = 123 }
	for i, n in ORDRE do
		local rouge = n == "jouer"
		boutons[n] = Kit.bouton(r, { nom = n, texte = NOMS[n], icone = n, style = if rouge then "rouge" else "sombre", taille = if rouge then 25 else 17, tailleIcone = if rouge then 32 else 27, marge = 4, ordre = i, dim = D2(largeurs[n], 50), action = function()
			Accueil.basculer(n)
		end })
	end
end
local function bas()
	local r = Kit.cadre(racine, D(0, 18, 1, -26), D2(232, 64), { Name = "Bas", AnchorPoint = V2(0, 1) })
	Kit.liste(r, "x", 13)
	vues.bas = r
	local function carre(n: string, ordre: number, action: () -> ()): Kit.Bouton
		local b = Kit.bouton(r, { nom = n, icone = n, tailleIcone = 42, marge = 2, rayon = 11, ordre = ordre, dim = D2(69, 64), action = action })
		return b
	end
	carre("amis", 1, function()
		local ok = pcall(function()
			SocialService:PromptGameInvite(Players.LocalPlayer :: Player)
		end)
		if not ok then
			Contexte.dire("avis", "Les invitations marchent une fois le jeu publié.")
		end
	end)
	local m = carre("messages", 2, function()
		Accueil.basculer("messages")
	end)
	pastille = Kit.fond(m.o, D(1, 5, 0, -5), D2(22, 22), C.Rouge, 0, { AnchorPoint = V2(1, 0), Name = "Pastille", ZIndex = 3, Visible = false })
	Kit.coins(pastille, 11)
	Kit.texte(pastille, tostring(#MESSAGES), 14, { titre = true, x = "c", dim = UDim2.fromScale(1, 1) })
	carre("discussion", 3, function()
		discussion(not discute, true)
	end)

	local b = Kit.panneau(racine, D(0.5, 3, 1, -18), D2(436, 74), { Name = "Bandeau", AnchorPoint = V2(0.5, 1) })
	vues.bandeau = b
	Kit.icone(b, "blason", 58, C.Rouge, 2.6, D2(12, 8))
	local nom = Kit.texte(b, "", 25, { titre = true, couleur = Color3.fromRGB(206, 206, 208), pos = D2(94, 9), dim = D(1, -106, 0, 32), coupe = true })
	local point = Kit.fond(b, D2(83, 51), D2(10, 10), C.Bon, 0)
	Kit.coins(point, 5)
	local etat = Kit.texte(b, "", 15, { titre = true, couleur = C.TexteDoux, pos = D2(102, 44), dim = D(1, -112, 0, 24) })
	nom.Text = Kit.maj(Noms.Maps.rempart.nom)
	task.spawn(function()
		while true do
			if Contexte.ecran == "menu" then
				local ping = 0
				pcall(function()
					ping = math.floor((Players.LocalPlayer :: Player):GetNetworkPing() * 1000 + 0.5)
				end)
				etat.Text = `RÉGION : {Noms.Region} • SERVEUR : EN LIGNE • {ping} MS`
				point.BackgroundColor3 = if ping > 250 then C.Or else C.Bon
			end
			task.wait(2)
		end
	end)
end

function Accueil.demarrer()
	local g, r = Kit.page("Accueil", 10, false)
	page, racine = g, r
	vues.voile = Kit.fond(racine, D(-0.5, 0, -0.5, 0), UDim2.fromScale(2, 2), Kit.NOIR, 1, { Name = "Voile" })
	-- Ombres douces en haut et en bas : les textes restent lisibles sur le décor.
	Kit.fondu(Kit.fond(racine, D(-0.5, 0, 0, -40), D(2, 0, 0, 240), Kit.NOIR, 0, { Name = "OmbreHaut" }), 90, 0.25, 1)
	Kit.fondu(Kit.fond(racine, D(-0.5, 0, 1, 40), D(2, 0, 0, 200), Kit.NOIR, 0, { AnchorPoint = V2(0, 1), Name = "OmbreBas" }), 90, 1, 0.35)
	bas()
	profil()
	logo()
	rangee()
	fenetre = Kit.panneau(racine, D2(242, 236), D(1, -262, 1, -254), { Name = "Fenetre", Visible = false, Active = true })
	fenetre.BackgroundTransparency = 0.05
	titreFenetre = Kit.texte(fenetre, "", 24, { titre = true, pos = D2(20, 12), dim = D2(300, 34) })
	vues.titre = titreFenetre
	vues.fermer = Kit.bouton(fenetre, { nom = "Fermer", icone = "croix", tailleIcone = 20, marge = 2, pos = D(1, -14, 0, 12), ancre = V2(1, 0), dim = D2(36, 36), action = function()
		Accueil.ouvrir(nil)
	end })
	Kit.selonEcran(disposer)
	Contexte.sur("ecran", function(nom: string)
		page.Enabled = nom == "menu"
		if nom == "menu" then
			discussion(false, true)
			if ouvert == "jouer" then
				Jouer.rafraichir()
			end
			Kit.entrer(vues.profil, -40, 0)
			Kit.entrer(vues.rangee, 0, -20, 0.05)
			Kit.entrer(vues.bas, 0, 30, 0.1)
			Kit.entrer(vues.bandeau, 0, 30, 0.1)
			Kit.viser(boutons.jouer.o)
		else
			discussion(true, false)
		end
	end)
	-- Bouton « retour » de la manette : ferme la page ouverte.
	Contexte.sur("appui", function(action: string)
		if Contexte.ecran == "menu" and action == "retour" and ouvert then
			Accueil.ouvrir(nil)
		end
	end)
	-- Un groupe rejoint ouvre tout de suite le salon.
	Contexte.sur("groupe_groupe", function()
		if Contexte.ecran == "menu" then
			Accueil.ouvrir("jouer")
		end
	end)
	local _ = Butin
end

return Accueil
