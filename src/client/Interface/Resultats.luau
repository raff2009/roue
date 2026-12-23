--!strict
-- L'écran de résultats : temps, tableau de l'escouade, puis les récompenses dévoilées une par une.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Noms = require(Vertige.Config.Noms)
local Butin = require(Vertige.Config.Butin)
local Formes = require(Vertige.Config.Formes)
local Progression = require(Vertige.Commun.Progression)
local Reseau = require(Vertige.Commun.Reseau)
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local Sons = require(script.Parent.Parent.Sons)
local Images = require(script.Parent.Parent.Images)
local Inventaire = require(script.Parent.Inventaire)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Resultats = {}

local page: ScreenGui
local vues: { [string]: any } = {}
local tour = 0 -- change quand on quitte l'écran : arrête la révélation en cours
local presser = false

local function chiffre(parent: Instance, i: number, nom: string): any
	local f = Kit.cadre(parent, D((i - 1) / 3, 0, 0, 0), UDim2.fromScale(1 / 3, 1))
	Kit.texte(f, nom, 14, { titre = true, couleur = C.TexteDoux, pos = D2(0, 0), dim = D(1, 0, 0, 20) })
	return Kit.texte(f, "", 34, { titre = true, pos = D2(0, 18), dim = D(1, 0, 0, 42) })
end

local COLONNES: { { any } } = { { "nuques", "NUQUES" }, { "aides", "AIDES" }, { "gros", "PLUS GROS COUP" }, { "degats", "DÉGÂTS" }, { "morts", "CHUTES" } }
local function tableau(d: any)
	Kit.vider(vues.tableau)
	for i, j in d.tableau do
		local moi = j.id == d.moi
		local l = Kit.fond(vues.tableau, nil, D(1, -6, 0, 36), if moi then C.RougeSombre else C.FondClair, if moi then 0.35 else 0.4, { LayoutOrder = i })
		Kit.coins(l, 5)
		Kit.texte(l, j.nom, 16, { titre = true, pos = D2(12, 0), dim = D(0.34, -14, 1, 0), coupe = true })
		for k, c in COLONNES do
			Kit.texte(l, Kit.nombre(j[c[1]]), 16, { titre = true, x = "c", couleur = if moi then C.Texte else C.TexteDoux, pos = UDim2.fromScale(0.34 + (k - 1) * 0.132, 0), dim = UDim2.fromScale(0.132, 1) })
		end
	end
end

-- Une récompense : elle tombe en place, et plus elle est rare plus l'effet est fort.
local function carte(ordre: number, titre: string, sous: string, couleur: Color3, force: number, dessin: (any) -> ())
	local place = Kit.cadre(vues.lots, nil, D2(136, 178), { LayoutOrder = ordre })
	local c = Kit.fond(place, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), C.FondClair, 0, { AnchorPoint = V2(0.5, 0.5) })
	Kit.coins(c, 8)
	local bord = Kit.bord(c, couleur, 2, 0.1)
	local lueur = Kit.fond(c, nil, UDim2.fromScale(1, 0.7), couleur, 0)
	Kit.coins(lueur, 8)
	Kit.fondu(lueur, 90, 0.72 - 0.08 * force, 1)
	dessin(c)
	Kit.texte(c, titre, 16, { titre = true, x = "c", plis = true, pos = D(0, 6, 1, -70), dim = D(1, -12, 0, 40) })
	Kit.texte(c, sous, 13, { x = "c", couleur = couleur, pos = D(0, 4, 1, -28), dim = D(1, -8, 0, 20), coupe = true })
	local k = Kit.neuf("UIScale", c, { Scale = 1.35 + 0.12 * force })
	Kit.anime(k, { Scale = 1 }, 0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Sons.jouer("ui_recompense", nil, 0.6 + 0.12 * force, 0.8 + 0.16 * force)
	if force >= 2 then
		-- Une onde de la couleur de la rareté, deux pour les plus belles.
		for i = 1, if force >= 4 then 2 else 1 do
			local o = Kit.cadre(place, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), { AnchorPoint = V2(0.5, 0.5), ZIndex = 0 })
			Kit.coins(o, 10)
			local b = Kit.bord(o, couleur, 4, 1)
			task.delay(0.2 + (i - 1) * 0.16, function()
				b.Transparency = if Contexte.options.flashs then 0.6 else 0.15
				Kit.anime(o, { Size = UDim2.fromScale(1.35 + 0.1 * force, 1.35 + 0.1 * force) }, 0.55)
				Kit.anime(b, { Transparency = 1 }, 0.55)
			end)
		end
	end
	if force >= 4 then
		Sons.jouer("ui_victoire", nil, 0.7)
	end
	local _ = bord
end

local ICONES: { [string]: string } = { lames = "lames", reservoir = "reservoir", bobine = "bobine", cape = "cape" }
local function reveler(d: any)
	tour += 1
	local moi = tour
	presser = false
	local g = d.gain
	local function pause(s: number)
		local fin = os.clock() + (if presser then 0.06 else s)
		while os.clock() < fin and moi == tour and not presser do
			task.wait()
		end
		return moi == tour
	end
	Kit.vider(vues.lots)
	vues.vide.Visible = false
	vues.rejouer.activer(false)
	vues.passer.o.Visible = true
	-- Expérience : la barre se remplit et passe les niveaux un par un.
	local avant, apres = g.avant, g.apres
	local niveau, xp = avant.niveau, avant.xp
	vues.niveau.Text = "LVL " .. niveau
	vues.xp.mettre(xp / Progression.demande(niveau), true)
	vues.xpTexte.Text = `+{Kit.nombre(g.xp)} XP`
	if not pause(0.7) then
		return
	end
	local n = 0
	local function piece(icone: string, couleur: Color3, montant: number, nom: string): boolean
		if montant <= 0 then
			return true
		end
		n += 1
		carte(n, "+" .. Kit.nombre(montant), nom, couleur, 0, function(c: any)
			Kit.icone(c, icone, 62, couleur, 3, D(0.5, 0, 0, 24), V2(0.5, 0))
		end)
		return pause(0.4)
	end
	if not piece("or_", C.Or, g.or_, Noms.Or) or not piece("cristal", C.Cristal, g.cristaux, Noms.Cristaux) then
		return
	end
	while niveau < apres.niveau do
		vues.xp.mettre(1)
		if not pause(0.32) then
			return
		end
		niveau += 1
		vues.niveau.Text = "LVL " .. niveau
		vues.xp.mettre(0, true)
		Sons.jouer("ui_recompense", nil, 1, 1.5)
	end
	vues.xp.mettre(apres.xp / Progression.demande(niveau))
	if not pause(0.4) then
		return
	end
	-- Les objets, du plus simple au plus rare.
	local rang: { [string]: number } = {}
	for i, r in Butin.Raretes do
		rang[r] = i
	end
	local lots: { any } = table.clone(g.lots)
	table.sort(lots, function(a: any, b: any)
		return rang[a.rarete] < rang[b.rarete]
	end)
	for _, l: any in lots do
		local force = rang[l.rarete]
		-- Une seconde de silence avant une très belle pièce.
		if force >= 4 and not pause(0.7) then
			return
		end
		n += 1
		local couleur = Butin.Couleurs[l.rarete]
		if l.genre == "serum" then
			carte(n, "Sérum du " .. Noms.Titans[l.id].nom, if l.doublon then `Déjà à toi : +{l.cristaux} cristaux` else Noms.Raretes[l.rarete], couleur, math.max(4, force), function(c: any)
				Inventaire.fiole(c, l.id, D2(8, 6), D(1, -16, 0, 100))
			end)
		else
			local o = Butin.Objets[l.id]
			carte(n, o.nom, if l.doublon then `Déjà à toi : +{l.cristaux or Butin.PrixDoublon[l.rarete]} {if l.cristaux then "cristaux" else "or"}` else Noms.Raretes[l.rarete], couleur, force, function(c: any)
				Kit.icone(c, ICONES[o.type], 64, o.couleur or couleur, 3, D(0.5, 0, 0, 22), V2(0.5, 0))
			end)
		end
		if not pause(0.55 + 0.15 * force) then
			return
		end
	end
	if n == 0 then
		vues.vide.Visible = true
		vues.vide.Text = if g.merite == false then "Fais au moins 5 % des dégâts au boss pour être récompensé." else "Rien cette fois. Abats au moins un titan pour gagner quelque chose."
	end
	vues.rejouer.activer(true)
	vues.passer.o.Visible = false
	Kit.viser(vues.rejouer.o)
	local _ = Formes
end

function Resultats.demarrer()
	local racine: Frame
	page, racine = Kit.page("Resultats", 25, false)
	local im = Kit.neuf("ImageLabel", racine, { Position = D(-0.1, 0, -0.1, 0), Size = UDim2.fromScale(1.2, 1.2), BackgroundColor3 = C.Noir, ScaleType = Enum.ScaleType.Crop, ImageColor3 = Color3.fromRGB(120, 120, 124) })
	Kit.fond(racine, D(-0.5, 0, -0.5, 0), UDim2.fromScale(2, 2), Kit.NOIR, 0.35)
	local p = Kit.panneau(racine, UDim2.fromScale(0.5, 0.5), D2(980, 620), { AnchorPoint = V2(0.5, 0.5), Name = "Panneau" })
	p.BackgroundTransparency = 0.06
	vues.titre = Kit.texte(p, "VICTOIRE", 56, { titre = true, pos = D2(34, 16), dim = D2(460, 66) })
	vues.raison = Kit.texte(p, "", 18, { couleur = C.TexteDoux, pos = D2(36, 80), dim = D2(460, 24), coupe = true })
	local chiffres = Kit.cadre(p, D(1, -34, 0, 28), D2(430, 66), { AnchorPoint = V2(1, 0) })
	vues.temps, vues.tues, vues.gros = chiffre(chiffres, 1, "TEMPS"), chiffre(chiffres, 2, "TITANS ABATTUS"), chiffre(chiffres, 3, "PLUS GROS COUP")
	Kit.separation(p, 116)
	-- Tableau de l'escouade
	local tete = Kit.cadre(p, D2(34, 126), D(1, -74, 0, 20))
	Kit.texte(tete, "SOLDAT", 13, { titre = true, couleur = C.TexteDoux, pos = D2(12, 0), dim = D(0.34, 0, 1, 0) })
	for k, c in COLONNES do
		Kit.texte(tete, c[2], 13, { titre = true, x = "c", couleur = C.TexteDoux, pos = UDim2.fromScale(0.34 + (k - 1) * 0.132, 0), dim = UDim2.fromScale(0.132, 1) })
	end
	vues.tableau = Kit.defile(p, D2(34, 150), D(1, -68, 0, 122))
	Kit.liste(vues.tableau, "y", 5)
	Kit.separation(p, 284)
	-- Expérience
	vues.niveau = Kit.texte(p, "LVL 1", 24, { titre = true, couleur = C.RougeClair, pos = D2(34, 296), dim = D2(120, 32) })
	vues.xp = Kit.barre(p, D2(150, 304), D(1, -310, 0, 16), C.Rouge, { rayon = 4 })
	vues.xpTexte = Kit.texte(p, "", 18, { titre = true, x = "d", pos = D(1, -34, 0, 298), ancre = V2(1, 0), dim = D2(120, 28) })
	-- Récompenses
	vues.lots = Kit.defile(p, D2(24, 346), D(1, -48, 0, 196), "x")
	vues.lots.ClipsDescendants = false
	Kit.liste(vues.lots, "x", 14, { HorizontalAlignment = Enum.HorizontalAlignment.Left })
	Kit.marges(vues.lots, 10, 8)
	vues.vide = Kit.texte(p, "", 18, { x = "c", couleur = C.TexteDoux, pos = D2(34, 420), dim = D(1, -68, 0, 30) })
	vues.vide.Visible = false
	vues.accueil = Kit.bouton(p, { nom = "Accueil", texte = "ACCUEIL", icone = "porte", taille = 19, tailleIcone = 22, pos = D(0, 34, 1, -22), ancre = V2(0, 1), dim = D2(180, 48), action = function()
		Reseau.Demande:FireServer("retour")
	end })
	vues.passer = Kit.bouton(p, { nom = "Passer", texte = "TOUT VOIR", taille = 16, style = "vide", pos = D(0.5, 0, 1, -22), ancre = V2(0.5, 1), dim = D2(140, 48), action = function()
		presser = true
	end })
	vues.rejouer = Kit.bouton(p, { nom = "Rejouer", texte = "REJOUER", icone = "actualiser", style = "rouge", taille = 20, tailleIcone = 22, pos = D(1, -34, 1, -22), ancre = V2(1, 1), dim = D2(200, 48), action = function()
		Reseau.Demande:FireServer("rejouer")
	end })
	local taille = Kit.neuf("UIScale", p, {})
	Kit.selonEcran(function()
		taille.Scale = math.min(1, (Kit.haut - 24) / 620, (Kit.large - 24) / 980)
	end)
	Contexte.sur("ecran", function(nom: string)
		page.Enabled = nom == "resultats"
		tour += 1
		if nom ~= "resultats" then
			return
		end
		local d = Contexte.resultats
		Images.mettre(im, Contexte.idMap)
		vues.titre.Text = if d.victoire then "VICTOIRE" else "DÉFAITE"
		vues.titre.TextColor3 = if d.victoire then Color3.fromRGB(255, 220, 140) else C.RougeClair
		vues.raison.Text = d.raison
		vues.temps.Text = Kit.duree(d.temps)
		local miens = nil :: any
		for _, j in d.tableau do
			if j.id == d.moi then
				miens = j
			end
		end
		vues.tues.Text = tostring(miens and miens.nuques or 0)
		vues.gros.Text = Kit.nombre(miens and miens.gros or 0)
		tableau(d)
		Kit.entrer(p, 0, 30)
		reveler(d)
	end)
end

return Resultats
