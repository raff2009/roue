--!strict
-- L'écran principal, posé sur la scène 3D : le logo en haut, les six gros boutons à gauche, les pièces et les cristaux en bas,
-- le cadeau et les quêtes du jour à droite, et l'énorme bouton JOUER en bas à droite. Chaque page s'ouvre dans la même fenêtre et a son propre fichier.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Butin = require(Vertige.Config.Boutique)
local Noms = require(Vertige.Config.Noms)
local Mv = require(Vertige.Config.Mouvements)
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local Decor = require(script.Parent.Parent.Decor)
local Images = require(script.Parent.Parent.Images)
local Sons = require(script.Parent.Parent.Sons)
local Aide = require(script.Parent.Aide)
local Boutique = require(script.Parent.Boutique)
local Cadeaux = require(script.Parent.Cadeaux)
local Code = require(script.Parent.Code)
local Confirmer = require(script.Parent.Confirmer)
local Ouverture = require(script.Parent.Ouverture)
local Famille = require(script.Parent.Famille)
local Inventaire = require(script.Parent.Inventaire)
local Jouer = require(script.Parent.Jouer)
local Parametres = require(script.Parent.Parametres)
local Passe = require(script.Parent.Passe)
local Potions = require(script.Parent.Potions)
local Quetes = require(script.Parent.Quetes)
local C, T = Kit.C, Kit.T
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Accueil = {}

local page: ScreenGui
local racine: Frame
local ouvert: string? = nil
local fenetre: Kit.Fenetre
local habit = "jouer" -- l'habillage actuel de la fenêtre (voir FENETRES)
local contenus: { [string]: any } = {}
local boutons: { [string]: Kit.Bouton } = {}
local pastilles: { [string]: Kit.Pastille } = {}
local vues: { [string]: any } = {}

-- Les six boutons de gauche, dans l'ordre : nom, texte.
local COLONNE = { { "boutique", "BOUTIQUE" }, { "inventaire", "INVENTAIRE" }, { "quetes", "QUÊTES" }, { "passe", "PASS DE COMBAT" }, { "famille", "FAMILLE" }, { "code", "CODE" } }
-- L'habillage de la fenêtre pour chaque page : titre, icône, largeur et hauteur au plus (0 = toute la place). La couleur est dans Config/ThemeMenu (Onglets).
local FENETRES: { [string]: { any } } = {
	boutique = { "BOUTIQUE", "boutique", 0, 0 }, inventaire = { "INVENTAIRE", "inventaire", 0, 0 }, quetes = { "QUÊTES", "quetes", 1060, 640 }, passe = { "PASS DE COMBAT", "passe", 0, 640 },
	famille = { "FAMILLE", "famille", 0, 0 }, code = { "CODE", "code", 720, 480 }, parametres = { "RÉGLAGES", "parametres", 1060, 640 }, aide = { "AIDE", "livre", 860, 560 },
	cadeaux = { "CADEAU DU JOUR", "cadeau", 1120, 470 },
	jouer = { "JOUER", "jouer", 1120, 560 }, missions = { "MISSIONS", "missions", 0, 0 }, raids = { "RAIDS", "raids", 0, 0 }, rejoindre = { "REJOINDRE", "rejoindre", 1080, 600 }, salon = { "TON ESCOUADE", "rejoindre", 1080, 600 },
}
local PAGES: { [string]: (Frame) -> any } = {
	jouer = Jouer.construire, inventaire = Inventaire.construire, boutique = Boutique.construire, passe = Passe.construire, quetes = Quetes.construire,
	famille = Famille.construire, code = Code.construire, parametres = Parametres.construire, aide = Aide.construire,
	cadeaux = Cadeaux.construire,
}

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

-------------------------------------------------------------- Mise en place selon l'écran et la page ouverte
-- La place du logo, entre le profil et les réglages.
local function placeLogo(): (UDim2, number)
	return D(0.5, if Kit.compact then 6 else 20, 0, if Kit.compact then 2 else 6), if Kit.compact then 0.72 else math.min(1.12, (Kit.large - 560) / 700)
end
local function disposer()
	local compact, W, H, haut = Kit.compact, Kit.large, Kit.haut, bandeau()
	local ouverte = ouvert ~= nil
	for _, n in { "profil", "colonne", "droite", "logo", "potions", "cadeau", "journal" } do
		vues[n].Visible = not ouverte
	end
	vues.jouer.o.Visible, vues.halo.Visible = not ouverte, not ouverte
	vues.escouade.o.Visible = vues.groupe ~= nil and not ouverte
	Kit.placer(vues.profil, D2(16, haut))
	vues.profil.Size = D2(if compact then 262 else 312, if compact then 70 else 80)
	if not Accueil.intro then
		vues.logo.Position, vues.echelleLogo.Scale = placeLogo()
	end
	Kit.placer(vues.droite, D(1, -16, 0, haut))
	vues.potions.Position = D(1, -26, 1, if compact then -200 else -238)
	-- À droite : le cadeau du jour, puis les quêtes du jour s'il reste de la place.
	Kit.placer(vues.cadeau, D(1, -18, 0, haut + (if compact then 84 else 92)))
	vues.cadeau.Size = if compact then D2(236, 70) else D2(290, 88)
	Kit.placer(vues.journal, D(1, -18, 0, haut + 194))
	vues.journal.Visible = not ouverte and not compact and H - haut - 194 - 214 > 250
	-- La colonne de gauche : deux boutons par ligne, trois lignes.
	local debut = haut + (if compact then 88 else 104)
	local fin = H - (if compact then 72 else 86)
	local cote = math.clamp((fin - debut - 2 * 16) / 3, 84, 132)
	Kit.placer(vues.colonne, D2(18, debut))
	vues.colonne.Size = D2(cote * 2 + 14, cote * 3 + 32)
	for i, x in COLONNE do
		local b = boutons[x[1]]
		Kit.placer(b.o, D2(((i - 1) % 2) * (cote + 14), ((i - 1) // 2) * (cote + 16)))
		b.o.Size = D2(cote, cote)
		b.icone.Size = D2(cote * 0.8, cote * 0.8)
		local label = b.label :: TextLabel
		label.TextSize = if compact then 17 else 19
	end
	-- La fenêtre : centrée, sous les boutons de Roblox sur un grand écran, presque plein écran sur un téléphone.
	local f = FENETRES[habit]
	local x0, y = if compact then 12 else 24, if compact then 38 else haut + 34
	local place = H - y - (if compact then 10 else 18)
	local l = math.min(W - 2 * x0 - 12, if f[3] > 0 and not compact then f[3] else 1500)
	local h = math.min(place, if f[4] > 0 and not compact then f[4] else 860)
	local x = (W - l) / 2
	Kit.placer(fenetre.o, D2(x, y + (place - h) * 0.4))
	fenetre.o.Size = D2(l, h)
	fenetre.decaler(math.max(0, GuiService.TopbarInset.Min.X / Kit.e - x - 20))
	-- Les pièces et les cristaux : en bas à gauche, ou au-dessus de la fenêtre.
	vues.bourse.AnchorPoint = if ouverte then V2(1, 0) else V2(0, 1)
	local droite = x + l - (if fenetre.retour.o.Visible then 134 else 62)
	Kit.placer(vues.bourse, if ouverte then D2(droite, y + (place - h) * 0.4 - (if compact then 32 else 42)) else D(0, 26, 1, -16))
	vues.bourse.Visible = not (ouverte and compact and l < 900)
	-- JOUER
	vues.jouer.o.Size = if compact then D2(306, 104) else D2(392, 136)
	Kit.placer(vues.jouer.o, D(1, -26, 1, -24))
	vues.halo.Position = if compact then D(1, -179, 1, -76) else D(1, -222, 1, -92)
	Kit.placer(vues.escouade.o, D(1, -26, 1, if compact then -142 else -178))
	Kit.anime(vues.voile, { BackgroundTransparency = if ouverte then 0.42 else 1 }, 0.2)
	Decor.regarder(if ouverte then "fenetre" else "accueil")
end

-- Change le titre, l'icône et la couleur de la fenêtre.
local function habiller(nom: string, retour: boolean?)
	habit = nom
	local f = FENETRES[nom]
	fenetre.habiller(if nom == "salon" then "rejoindre" elseif nom == "aide" then "parametres" elseif nom == "cadeaux" then "passe" else nom, f[1], f[2])
	fenetre.retour.o.Visible = retour == true
	disposer()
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
	fenetre.o.Visible = nom ~= nil
	if not nom then
		disposer()
		Sons.jouer("ui_ferme")
		Kit.viser(vues.jouer.o)
		return
	end
	-- Les cartes de la page prennent la couleur de son onglet.
	Kit.teindre(if nom == "aide" then "parametres" elseif nom == "cadeaux" then "passe" else nom)
	habiller(nom)
	local c = contenus[nom]
	if not c then
		local zone = Kit.cadre(fenetre.zone, nil, nil, { Name = nom })
		c = { zone = zone, vue = PAGES[nom](zone) }
		contenus[nom] = c
	end
	c.zone.Visible = true
	if c.vue.ouvrir then
		c.vue.ouvrir()
	end
	Sons.jouer("ui_onglet")
	fenetre.ouvrir()
	Kit.viser(c.vue.premier and c.vue.premier() or fenetre.fermer.o)
end
function Accueil.basculer(nom: string)
	Accueil.ouvrir(if ouvert == nom then nil else nom)
end

-------------------------------------------------------------- Profil : portrait, pseudo, niveau, XP
local function profil()
	local moi = Players.LocalPlayer :: Player
	local p = Kit.carte(racine, D2(16, 40), D2(312, 80), T.Boutons.sombre[1], { rayon = 20, contour = 4, motif = true, props = { Name = "Profil" } })
	vues.profil = p
	local rond = Kit.fond(p, D(0, 8, 0.5, 0), D2(62, 62), C.Creux, 0, { Name = "Portrait", AnchorPoint = V2(0, 0.5) })
	Kit.coins(rond, 31)
	Kit.bord(rond, C.Or, 4, 0)
	local tete = Kit.neuf("ImageLabel", rond, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	Kit.coins(tete, 31)
	task.spawn(function()
		local ok, url = pcall(function()
			return (Players:GetUserThumbnailAsync(math.max(1, moi.UserId), Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150))
		end)
		if ok then
			tete.Image = url
		end
	end)
	Kit.texte(p, moi.DisplayName, 22, { coupe = true, pos = D2(82, 8), dim = D(1, -96, 0, 28) })
	local barre = Kit.barre(p, D(0, 104, 1, -14), D(1, -120, 0, 22), C.Or, { rayon = 11, contour = 3, ancre = V2(0, 1) })
	local xp = Kit.texte(barre.o, "", 14, { x = "c", dim = UDim2.fromScale(1, 1), z = 3 })
	local rang = Kit.fond(p, D(0, 78, 1, -9), D2(38, 32), C.Or, 0, { Name = "Niveau", AnchorPoint = V2(0, 1), ZIndex = 4 })
	Kit.coins(rang, 12)
	Kit.bord(rang, C.Contour, 3, 0)
	local niveau = Kit.texte(rang, "1", 20, { x = "c", dim = UDim2.fromScale(1, 1) })
	Contexte.sur("profil", function()
		local d = Contexte.profil
		niveau.Text = tostring(d.niveau)
		barre.mettre(d.xp / math.max(1, d.demande))
		xp.Text = `{Kit.nombre(d.xp)} / {Kit.nombre(d.demande)}`
	end)
end

-------------------------------------------------------------- Les pièces et les cristaux
local function bourse()
	local b = Kit.cadre(racine, D(0, 26, 1, -16), D2(410, 50), { Name = "Bourse", AnchorPoint = V2(0, 1), ZIndex = 12 })
	vues.bourse = b
	Kit.liste(b, "x", 30, { HorizontalAlignment = Enum.HorizontalAlignment.Left })
	local montants: { [string]: any } = {}
	for i, m in { { "or_", "or_", C.OrSombre, "PlusOr" }, { "cristaux", "cristal", C.Bleu, "PlusCristaux" } } :: { { any } } do
		local f = Kit.carte(b, nil, D2(190, 48), m[3], { rayon = 24, contour = 4, props = { Name = if i == 1 then "Pieces" else "Cristaux", LayoutOrder = i } })
		Kit.icone(f, m[2], 62, nil, nil, D(0, -16, 0.5, 0), V2(0, 0.5)).ZIndex = 3
		local t = Kit.texte(f, "0", 25, { pos = D2(50, 0), dim = D(1, -98, 1, 0) })
		Kit.bouton(f, { nom = m[4], icone = "plus", style = "vert", tailleIcone = 26, marge = 0, rayon = 12, relief = 4, pos = D(1, -4, 0.5, 0), ancre = V2(1, 0.5), dim = D2(42, 40), action = function()
			-- Directement sur les packs de cette monnaie.
			Accueil.ouvrir("boutique")
			contenus.boutique.vue.montrer(if i == 1 then "or_" else "cristaux")
		end })
		montants[m[1]] = t
	end
	local vu: { [string]: number } = {}
	Contexte.sur("profil", function()
		for cle, t in montants do
			local n = Contexte.profil[cle]
			if vu[cle] and vu[cle] ~= n and Contexte.ecran == "menu" and not Kit.calme() then
				Kit.compter(t, vu[cle], n, 0.6)
				if n > vu[cle] then
					Kit.surgir(t)
				end
			else
				t.Text = Kit.nombre(n)
			end
			vu[cle] = n
		end
	end)
end

-------------------------------------------------------------- Logo
local function logo()
	local g = Kit.cadre(racine, D(0.5, 0, 0, 8), D2(480, 196), { Name = "Logo", AnchorPoint = V2(0.5, 0) })
	vues.logo = g
	vues.echelleLogo = Kit.neuf("UIScale", g, {})
	-- Le nom en texte reste derrière tant que l'image n'est pas prête.
	local secours = Kit.texte(g, Noms.Jeu, 92, { x = "c", couleur = C.Or, pos = D2(0, 16), dim = D(1, 0, 0, 110) })
	local im = Kit.neuf("ImageLabel", g, { Position = D(0.5, 0, 0, 0), AnchorPoint = V2(0.5, 0), Size = D2(480, 150), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit })
	Images.mettre(im, "logo", function()
		secours.Visible = false
	end)
	Kit.etiquette(g, Noms.SousTitre, C.Rouge, D(0.5, 0, 0, 158), V2(0.5, 0.5), 20, -1.5)
end

-------------------------------------------------------------- Boutons
local function commandes()
	-- À gauche : les pages, une couleur chacune.
	local col = Kit.cadre(racine, D2(18, 140), D2(260, 400), { Name = "Colonne" })
	vues.colonne = col
	for _, x in COLONNE do
		local n = x[1]
		local t = T.Onglets[n]
		boutons[n] = Kit.carre(col, { nom = n, texte = x[2], icone = n, couleurs = { t.cadre, t.cadre:Lerp(Kit.BLANC, 0.25), t.creux }, dim = D2(122, 122), action = function()
			Accueil.basculer(n)
		end })
		pastilles[n] = Kit.pastille(boutons[n].o)
	end
	-- En haut à droite : les réglages, et de petits boutons à côté.
	local r = Kit.cadre(racine, D(1, -16, 0, 40), D2(300, 72), { Name = "Droite", AnchorPoint = V2(1, 0) })
	Kit.liste(r, "x", 12, { HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Top })
	vues.droite = r
	local function petit(n: string, icone: string, ordre: number, style: string, cote: number, action: () -> ()): Kit.Bouton
		return Kit.bouton(r, { nom = n, icone = icone, style = style, tailleIcone = cote * 0.72, marge = 0, rayon = 16, ordre = ordre, dim = D2(cote, cote), action = action })
	end
	petit("discussion", "discussion", 1, "metal", 54, function()
		discussion(not discute, true)
	end)
	petit("inviter", "amis", 2, "vert", 54, Jouer.inviter)
	boutons.aide = petit("aide", "livre", 3, "violet", 54, function()
		Accueil.basculer("aide")
	end)
	boutons.parametres = petit("parametres", "parametres", 4, "bleu", 72, function()
		Accueil.basculer("parametres")
	end)
	-- En bas à droite : JOUER, le plus gros. Des rayons tournent derrière, et un reflet passe dessus.
	vues.halo = Kit.rayons(racine, 540, C.OrClair, 0.62, D(1, -222, 1, -92))
	local j = Kit.bouton(racine, { nom = "jouer", texte = "JOUER", icone = "jouer", style = "vert", taille = 72, tailleIcone = 92, marge = 10, rayon = 34, contour = 6, relief = 14, grossir = 1.04, ancre = V2(1, 1), pos = D(1, -26, 1, -24), dim = D2(392, 136), action = function()
		Accueil.basculer("jouer")
	end })
	Kit.motif(j.plaque, 0.84, nil, 32)
	Kit.reflet(j.plaque, 2.6, 34)
	vues.jouer, boutons.jouer = j, j
	Kit.selonEcran(function()
		local compact = Kit.compact;
		(j.label :: TextLabel).TextSize = if compact then 54 else 72
		j.icone.Size = if compact then D2(70, 70) else D2(92, 92)
	end)
	-- Dans un groupe : un rappel au-dessus de JOUER.
	vues.escouade = Kit.bouton(racine, { nom = "Escouade", texte = "", icone = "rejoindre", style = "orange", taille = 20, tailleIcone = 34, ancre = V2(1, 1), pos = D(1, -26, 1, -178), dim = D2(290, 50), action = function()
		Accueil.ouvrir("jouer")
	end })
	vues.escouade.o.Visible = false
	vues.potions = Potions.creer(racine, D(1, -26, 1, -238), V2(1, 1), true)
end

-------------------------------------------------------------- À droite : le cadeau du jour et les quêtes du jour
local function jour()
	local b = Kit.bouton(racine, { nom = "cadeau", style = "rose", rayon = 20, relief = 7, contour = 4, grossir = 1.04, pos = D(1, -18, 0, 130), ancre = V2(1, 0), dim = D2(290, 88), action = function()
		Accueil.basculer("cadeaux")
	end })
	vues.cadeau = b.o
	Kit.motif(b.plaque, 0.86, nil, 18)
	local rayons = Kit.rayons(b.plaque, 150, C.OrClair, 0.35, D(0, 44, 0.5, 0))
	b.plaque.ClipsDescendants = true
	local paquet = Kit.icone(b.corps, "cadeau", 86, nil, nil, D(0, 44, 0.5, -8), V2(0.5, 0.5))
	paquet.ZIndex = 5
	Kit.flotter(paquet, 3)
	local titre = Kit.texte(b.plaque, "CADEAU DU JOUR", 20, { pos = D(0, 90, 0.5, -28), dim = D(1, -96, 0, 26), coupe = true, z = 3 })
	Kit.selonEcran(function()
		titre.TextSize = if Kit.compact then 16 else 20
	end)
	local etat = Kit.texte(b.plaque, "", 24, { pos = D(0, 90, 0.5, -2), dim = D(1, -96, 0, 30), couleur = C.OrClair, coupe = true, z = 3 })
	local pastille = Kit.pastille(b.o)

	local j = Kit.bouton(racine, { nom = "journal", couleurs = { T.Boutons.sombre[1], T.Boutons.sombre[2], T.Boutons.sombre[3] }, rayon = 20, relief = 6, contour = 4, grossir = 1.02, pos = D(1, -18, 0, 230), ancre = V2(1, 0), dim = D2(290, 214), action = function()
		Accueil.basculer("quetes")
	end })
	vues.journal = j.o
	Kit.motif(j.plaque, 0.9, nil, 18)
	Kit.icone(j.plaque, "quetes", 36, nil, nil, D2(10, 6)).ZIndex = 3
	Kit.texte(j.plaque, "QUÊTES DU JOUR", 20, { pos = D2(52, 9), dim = D(1, -60, 0, 28), z = 3 })
	local lignes: { any } = {}
	for i = 1, Butin.Quetes.ParJour do
		local l = Kit.cadre(j.plaque, D2(10, 44 + (i - 1) * 53), D(1, -20, 0, 48), { Name = "Quete" .. i, ZIndex = 3 })
		local case = Kit.fond(l, D2(0, 3), D2(42, 42), C.Vert, 0, { Name = "Case" })
		Kit.coins(case, 11)
		Kit.bord(case, C.Contour, 2.6, 0)
		local texte = Kit.texte(l, "", 15, { pos = D2(52, 1), dim = D(1, -52, 0, 20), coupe = true })
		local barre = Kit.barre(l, D2(52, 23), D(1, -52, 0, 21), C.Vert, { rayon = 9, contour = 2.6 })
		lignes[i] = { l = l, case = case, texte = texte, barre = barre, compte = Kit.texte(barre.o, "", 14, { x = "c", dim = UDim2.fromScale(1, 1), z = 4 }), id = "" }
	end
	local function peindre()
		local p = Contexte.profil
		if not p then
			return
		end
		local attente = Cadeaux.attente(p)
		etat.Text = if attente <= 0 then "PRENDS-LE !" else "dans " .. Passe.reste(attente)
		rayons.Visible = attente <= 0
		pastille.mettre(attente <= 0)
		local i = 0
		for _, q in Butin.quetes(os.time()) do
			if q.genre == "jour" and lignes[i + 1] then
				i += 1
				local x = lignes[i]
				local sorte: { any } = Quetes.SORTES[q.compte] or { "cible", C.Bleu } :: { any }
				if x.id ~= q.id then
					x.id = q.id
					Kit.vider(x.case)
					x.case.BackgroundColor3 = sorte[2]
					Kit.icone(x.case, sorte[1], 40, nil, nil, UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
					x.texte.Text = string.gsub(q.texte, "{n}", tostring(q.but))
				end
				local n = math.min(q.but, p.quetes.progres[q.id] or 0)
				x.barre.mettre(n / q.but)
				x.barre.teinter(if n >= q.but and not p.quetes.prises[q.id] then C.Or else C.Vert)
				x.compte.Text = if p.quetes.prises[q.id] then "FAIT" elseif n >= q.but then "À RÉCUPÉRER" else `{n} / {q.but}`
			end
		end
		for k = i + 1, #lignes do
			lignes[k].l.Visible = false
		end
	end
	Contexte.sur("profil", peindre)
	task.spawn(function() -- le temps qui reste avance tout seul
		while true do
			task.wait(20)
			if Contexte.ecran == "menu" then
				peindre()
			end
		end
	end)
end

-------------------------------------------------------------- Petits avis de l'accueil
local function avis()
	local b = Kit.carte(racine, D(0.5, 0, 0, 150), D2(0, 54), T.Boutons.sombre[1], { rayon = 20, contour = 4, props = { Name = "Petit", AnchorPoint = V2(0.5, 0), ZIndex = 20, Visible = false } })
	local t = Kit.texte(b, "", 21, { x = "c", dim = UDim2.fromScale(1, 1) })
	local tour = 0
	Contexte.sur("avis", function(texte: string)
		if Contexte.ecran ~= "menu" then
			return
		end
		tour += 1
		local moi = tour
		t.Text = texte
		Kit.largeur(texte, 21, Kit.TITRE, function(n: number)
			if moi == tour then
				b.Size = D2(n + 52, 54)
			end
		end)
		b.Visible = true
		Kit.placer(b, D(0.5, 0, 0, if ouvert then bandeau() + 34 else (if Kit.compact then 150 else 214)))
		Kit.surgir(b)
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

-------------------------------------------------------------- L'arrivée : du ciel au logo, puis les boutons un par un. Un clic la passe.
local vue = false -- l'intro ne se joue qu'une fois
Accueil.intro = false
local function entree(lent: boolean)
	local e = if lent then 0.07 else 0.025
	Kit.entrer(vues.profil, -60, 0, e)
	for i, x in COLONNE do
		Kit.surgir(boutons[x[1]].corps, e * (1 + i))
	end
	Kit.entrer(vues.bourse, 0, 60, e * 5)
	Kit.entrer(vues.droite, 60, 0, e * 6)
	Kit.entrer(vues.cadeau, 80, 0, e * 7)
	Kit.entrer(vues.journal, 80, 0, e * 8)
	Kit.surgir(vues.jouer.corps, e * 8)
end
local function introduire()
	vue, Accueil.intro = true, true
	local g, r = Kit.page("Intro", 85, true)
	local blanc = Kit.fond(r, D(-0.5, 0, -0.5, 0), UDim2.fromScale(2, 2), Color3.fromRGB(206, 234, 255), 0) -- le blanc des nuages
	local passer = false
	local zone = Kit.neuf("TextButton", r, { Name = "Passer", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = D(-0.5, 0, -0.5, 0), Size = UDim2.fromScale(2, 2), ZIndex = 5 })
	zone.Activated:Connect(function()
		passer = true
	end)
	local mot = Kit.texte(r, "Clique pour passer", 20, { x = "c", pos = D(0.5, 0, 1, -28), ancre = V2(0.5, 1), dim = D2(340, 28) })
	Kit.effacer(mot, 1)
	local function attendre(s: number)
		local fin = os.clock() + s
		while os.clock() < fin and not passer and Contexte.ecran == "menu" do
			task.wait()
		end
	end
	for _, n in { "profil", "colonne", "bourse", "droite", "halo", "cadeau", "journal" } do
		vues[n].Visible = false
	end
	vues.jouer.o.Visible = false
	-- On attend, dans les nuages, que la ville soit construite.
	local debut = os.clock()
	while not Decor.pret and os.clock() - debut < 5 and not passer and Contexte.ecran == "menu" do
		task.wait()
	end
	Decor.arriver()
	local depart = os.clock()
	local duree = Mv.Scenes.arrivee
	local function jusque(s: number)
		attendre(depart + s - os.clock())
	end
	-- Le logo naît au centre de l'écran, puis monte à sa place.
	local _, echelle = placeLogo()
	vues.logo.Position = D(0.5, 0, 0.5, -90)
	vues.echelleLogo.Scale = echelle * 1.5
	vues.logo.Visible = false
	Kit.anime(blanc, { BackgroundTransparency = 1 }, duree * 0.34, Enum.EasingStyle.Sine)
	Kit.effacer(mot, 0, 0.9)
	jusque(duree * 0.14)
	vues.logo.Visible = true
	Sons.jouer("ui_annonce", nil, 0.9)
	local grandit = Kit.anime(vues.echelleLogo, { Scale = echelle * 1.32 }, 2.4, Enum.EasingStyle.Quint)
	jusque(duree * 0.66)
	grandit:Cancel()
	local place: UDim2
	place, echelle = placeLogo() -- la fenêtre a pu changer de taille entre-temps
	mot.Visible = false
	if passer then
		Decor.passer()
		Kit.anime(blanc, { BackgroundTransparency = 1 }, 0.3)
	end
	Kit.anime(vues.logo, { Position = place }, 0.7, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut)
	Kit.anime(vues.echelleLogo, { Scale = echelle }, 0.7, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut)
	jusque(duree * 0.9)
	Decor.saluer() -- il t'accueille, le poing sur le cœur
	jusque(duree)
	if passer then
		Decor.passer()
	end
	Accueil.intro = false
	if Contexte.ecran == "menu" then
		disposer()
		vues.logo.Position, vues.echelleLogo.Scale = placeLogo()
		entree(not passer)
		Kit.viser(vues.jouer.o)
	end
	task.wait(0.8)
	g:Destroy()
end

function Accueil.demarrer()
	local g, r = Kit.page("Accueil", 10, false)
	page, racine = g, r
	-- Ombres douces en haut et en bas : le décor reste vif, les textes restent lisibles.
	Kit.fondu(Kit.fond(racine, D(-0.5, 0, 1, 40), D(2, 0, 0, 190), C.Contour, 0, { AnchorPoint = V2(0, 1), Name = "OmbreBas" }), 90, 1, 0.55)
	Confirmer.demarrer()
	Ouverture.demarrer()
	Potions.demarrer()
	logo()
	profil()
	commandes()
	jour()
	vues.voile = Kit.fond(racine, D(-0.5, 0, -0.5, 0), UDim2.fromScale(2, 2), C.Contour, 1, { Name = "Voile", ZIndex = 9 })
	bourse()
	fenetre = Kit.fenetre(racine, "Fenetre", D2(92, 130), D2(800, 560), function()
		Accueil.ouvrir(nil)
	end)
	fenetre.o.Visible, fenetre.o.ZIndex = false, 10
	fenetre.retour.o.Activated:Connect(function()
		if ouvert == "jouer" then
			Jouer.reculer()
		end
	end)
	avis()
	Kit.selonEcran(disposer)
	-- La page JOUER change d'habit : choix, missions, raids, rejoindre, salon.
	Contexte.sur("fenetre", function(nom: string, retour: boolean)
		if ouvert == "jouer" then
			local change = habit ~= nom
			habiller(nom, retour)
			if change then
				fenetre.ouvrir()
			end
		end
	end)
	-- Une pastille rouge dès qu'une récompense attend.
	Contexte.sur("profil", function()
		local p = Contexte.profil
		local objets, familles = 0, 0
		for id in p.nouveaux do
			if string.find(id, "^famille_") then
				familles += 1
			else
				objets += 1
			end
		end
		pastilles.inventaire.mettre(objets)
		pastilles.famille.mettre(familles)
		pastilles.passe.mettre(Passe.aPrendre(p))
		pastilles.quetes.mettre(Quetes.aPrendre(p))
	end)
	-- Depuis une autre page : « voir en boutique », « voir le pass ».
	Contexte.sur("boutique", function(quoi: string?)
		Accueil.ouvrir("boutique")
		if quoi then
			contenus.boutique.vue.montrer(quoi)
		end
	end)
	Contexte.sur("page", function(nom: string, partie: string?) -- partie : "missions" ou "raids", pour la page JOUER
		Accueil.ouvrir(nom)
		if nom == "jouer" and partie then
			Jouer.onglet(partie)
		end
	end)
	Contexte.sur("ecran", function(nom: string)
		page.Enabled = nom == "menu"
		task.defer(Kit.reposer) -- en mission, plus rien ne bouge dans le menu caché
		if nom == "menu" then
			discussion(false, true)
			disposer()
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
	-- Bouton « retour » de la manette ou touche Menu : d'abord les choix, puis la page.
	Contexte.sur("appui", function(action: string)
		if Contexte.ecran == "menu" and action == "retour" and ouvert and not Confirmer.ouvert and not Ouverture.enCours then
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
