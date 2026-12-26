--!strict
-- L'affichage en jeu : gaz, atouts et lames au milieu en bas (voir Barres et Atouts), vie, objectif, boss, alliés et viseur.
-- Le centre de l'écran reste libre : on ne regarde ici que des informations utiles tout de suite.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Noms = require(Vertige.Config.Noms)
local CC = require(Vertige.Config.Combat)
local CF = require(Vertige.Config.Formes)
local CR = require(Vertige.Config.Raids)
local CE = require(Vertige.Config.Ennemis)
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local Camera = require(script.Parent.Parent.Camera)
local Entrees = require(script.Parent.Parent.Entrees)
local Sons = require(script.Parent.Parent.Sons)
local Images = require(script.Parent.Parent.Images)
local Vol = require(script.Parent.Parent.Vol)
local Combat = require(script.Parent.Parent.Combat)
local Forme = require(script.Parent.Parent.Forme) :: any
local RenduTitans = require(script.Parent.Parent.RenduTitans) :: any
local MenuJeu = require(script.Parent.MenuJeu)
local Atouts = require(script.Parent.Atouts)
local Barres = require(script.Parent.Barres)
local Potions = require(script.Parent.Potions)
local CV = require(Vertige.Config.Vol)
local H = require(Vertige.Config.HudConfig)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Hud = {}

local page: ScreenGui
local racine: Frame
local BLANC = Color3.new(1, 1, 1)
local PRET, TENDU = BLANC, C.RougeClair
Hud.tactile = false

-- Un texte n'est réécrit que s'il a changé.
local function ecrire(l: any, texte: string)
	if l.Text ~= texte then
		l.Text = texte
	end
end
local function plaque(pos: UDim2, taille: UDim2, ancre: Vector2, nom: string): any
	local f = Kit.fond(racine, pos, taille, H.Fond, H.FondTransparence, { AnchorPoint = ancre, Name = nom })
	Kit.contour(f, H.Noir, H.Contour)
	return f
end

-------------------------------------------------------------- Vie et essais restants
local soldat: any -- tout ce qui disparaît quand on devient un titan
local vie: Kit.Barre
local texteVie: any
local essais: { any } = {}
local blocVie: any
local blocPotions: any -- potions actives et temps qui reste
local VIE = Color3.fromRGB(74, 230, 96)
local function construireVie()
	blocPotions = Potions.creer(racine, D(1, -16, 0, 64), V2(1, 0), true)
	blocVie = Kit.cadre(racine, D(0, 34, 1, -20), D2(236, 58), { AnchorPoint = V2(0, 1), Name = "Vie" })
	for i = 1, CC.Vies do
		essais[i] = Kit.icone(blocVie, "coeur", 24, nil, nil, D2(38 + (i - 1) * 27, 0))
	end
	vie = Kit.barre(blocVie, D2(14, 32), D(1, -14, 0, 26), VIE, { rayon = 2, fond = H.Fond, voile = H.FondTransparence, contour = 0.01 })
	Kit.contour(vie.o, H.Noir, H.Contour)
	texteVie = Kit.texte(vie.o, "100", 18, { x = "c", dim = UDim2.fromScale(1, 1), z = 4 })
	local ic = Kit.icone(blocVie, "coeur", 48, nil, nil, D(0, -16, 1, 4), V2(0, 1))
	ic.ZIndex = 5
end

-------------------------------------------------------------- La ligne du bas : gaz, atouts, lames
local ligne: any -- arrive depuis le bas au début de la mission
local echelle: UIScale
local blocGaz: any
local blocLames: any
local toile: any -- sert seulement au fondu
local vitesse: any
local ligneVisible = false
local function construireLigne()
	ligne = Kit.cadre(racine, D(0.5, 0, 1, -H.MargeBas), D2(640, 110), { AnchorPoint = V2(0.5, 1), Name = "Ligne", Visible = false })
	echelle = Kit.neuf("UIScale", ligne, {})
	Atouts.construire(ligne)
	local large = Atouts.largeur()
	blocGaz, blocLames = Barres.construire(ligne, racine)
	blocGaz.AnchorPoint, blocGaz.Position = V2(1, 1), D(0.5, -large / 2 - H.Ecart, 1, 0)
	blocLames.AnchorPoint, blocLames.Position = V2(0, 1), D(0.5, large / 2 + H.Ecart, 1, 0)
	toile = Kit.neuf("CanvasGroup", racine, { Name = "Fondu", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false })
	vitesse = Kit.texte(racine, "", 20, { x = "d", riche = true, pos = D(1, -20, 1, -14), ancre = V2(1, 1), dim = D2(160, 30) })
	vitesse.Name = "Vitesse"
end
local tourLigne = 0
-- La ligne monte depuis le bas ; elle disparaît en fondu.
local function montrerLigne(oui: boolean, neuf: boolean?)
	if oui == ligneVisible and not neuf then
		return
	end
	ligneVisible = oui
	tourLigne += 1
	local moi = tourLigne
	ligne.Parent = racine
	toile.Visible = false
	if oui then
		ligne.Visible = true
		if neuf then
			Barres.remplir()
		end
		if Kit.calme() then
			ligne.Position = D(0.5, 0, 1, -H.MargeBas)
		else
			ligne.Position = D(0.5, 0, 1, 130)
			Kit.anime(ligne, { Position = D(0.5, 0, 1, -H.MargeBas) }, H.Arrivee, Enum.EasingStyle.Back)
		end
	elseif ligne.Visible then
		toile.GroupTransparency, toile.Visible = 0, true
		ligne.Parent = toile
		Kit.anime(toile, { GroupTransparency = 1 }, H.Fondu)
		task.delay(H.Fondu, function()
			if moi == tourLigne then
				ligne.Visible, toile.Visible = false, false
				ligne.Parent = racine
			end
		end)
	end
end
local derniereVitesse = -1
local function ecrireVitesse()
	local r = Contexte.racine
	if r then
		local v = math.floor((if Vol.mode == "sol" then r.AssemblyLinearVelocity else Vol.moteur.vitesse).Magnitude + 0.5)
		if v ~= derniereVitesse then
			derniereVitesse = v
			vitesse.Text = `{v} <font size="14">KM/H</font>`
			vitesse.TextColor3 = BLANC:Lerp(C.Or, math.clamp((v - 110) / 90, 0, 1))
		end
	end
end

-------------------------------------------------------------- Objectif, temps, boss
local objectif: any
local texteObjectif: any
local sousObjectif: any
local compteur: any
local zoomCompteur: UIScale
local iconeObjectif: any
local zoomIcone: UIScale
local eclair: any
local tues = -1
local temps: any
local porte: Kit.Barre
local blocBoss: any
local vieBoss: Kit.Barre
local texteBoss: any
local textePhase: any
local pips: { any } = {}
local pauseFin = 0
local dernierEtat: any = nil
local function construireHaut()
	objectif = plaque(D(0.5, 0, 0, 14), D2(396, 56), V2(0.5, 0), "Objectif")
	eclair = Kit.fond(objectif, D2(0, 0), UDim2.fromScale(1, 1), C.OrClair, 1)
	iconeObjectif = Kit.icone(objectif, "crane", 58, nil, nil, D(0, 22, 0, 30), V2(0.5, 0.5))
	zoomIcone = Kit.neuf("UIScale", iconeObjectif, {})
	texteObjectif = Kit.texte(objectif, "", 19, { pos = D2(56, 5), dim = D2(190, 25), coupe = true })
	compteur = Kit.texte(objectif, "", 27, { x = "c", couleur = C.OrClair, pos = D2(276, 28), ancre = V2(0.5, 0.5), dim = D2(80, 34) })
	zoomCompteur = Kit.neuf("UIScale", compteur, {})
	sousObjectif = Kit.texte(objectif, "", 14, { couleur = C.TexteDoux, pos = D2(56, 30), dim = D2(200, 18), coupe = true })
	temps = Kit.texte(objectif, "0:00", 23, { x = "d", pos = D(1, -14, 0, 0), ancre = V2(1, 0), dim = D2(80, 56) })
	porte = Kit.barre(objectif, D2(8, 60), D(1, -16, 0, 14), C.Or, { rayon = 2 })
	porte.o.Visible = false

	blocBoss = Kit.cadre(racine, D(0.5, 0, 0, 12), D2(620, 62), { AnchorPoint = V2(0.5, 0), Name = "Boss", Visible = false })
	texteBoss = Kit.texte(blocBoss, "", 26, { pos = D2(58, 0), dim = D(1, -200, 0, 32), coupe = true })
	textePhase = Kit.texte(blocBoss, "PHASE 1", 20, { x = "d", couleur = C.OrClair, pos = UDim2.fromScale(1, 0), ancre = V2(1, 0), dim = D2(190, 32) })
	vieBoss = Kit.barre(blocBoss, D2(20, 34), D(1, -20, 0, 24), C.Rouge, { rayon = 2, fond = H.Fond, voile = H.FondTransparence, contour = 0.01 })
	Kit.contour(vieBoss.o, H.Noir, H.Contour)
	Kit.icone(blocBoss, "raids", 64, nil, nil, D2(-14, 0)).ZIndex = 5
	for i, part in CR.Phases do
		pips[i] = Kit.fond(vieBoss.o, D(part, 0, 0, -3), D(0, 2, 1, 6), BLANC, 0.1, { ZIndex = 4 })
	end
end

-- Un titan de moins : le compteur claque.
local function claquer()
	local calme = Kit.calme()
	zoomCompteur.Scale, zoomIcone.Scale = if calme then 1.15 else 2.1, if calme then 1.1 else 1.5
	compteur.Rotation = if calme then 0 else -9
	compteur.TextColor3 = BLANC
	Kit.anime(zoomCompteur, { Scale = 1 }, 0.26, Enum.EasingStyle.Back)
	Kit.anime(zoomIcone, { Scale = 1 }, 0.3, Enum.EasingStyle.Back)
	Kit.anime(compteur, { Rotation = 0, TextColor3 = C.OrClair }, 0.26)
	eclair.BackgroundTransparency = if Contexte.options.flashs then 0.8 else 0.45
	Kit.anime(eclair, { BackgroundTransparency = 1 }, 0.35)
	Sons.jouer("ui_etoile", nil, 0.5, 0.8)
end
local function ecrireObjectif()
	local r = Contexte.reglages
	if not r then
		return
	end
	local raid = r.mode == "raid"
	blocBoss.Visible, objectif.Visible = raid, not raid
	if raid then
		return
	end
	local e = dernierEtat
	local defense = r.objectif == "defense"
	porte.o.Visible = defense and r.mode == "mission"
	objectif.Size = D2(396, if porte.o.Visible then 82 else 56)
	if r.mode == "essai" then
		ecrire(texteObjectif, "ENTRAÎNEMENT")
		ecrire(sousObjectif, "Vole, tombe, recommence")
		ecrire(compteur, "")
	elseif e then
		local n = e.total - e.restants
		ecrire(compteur, `{n}/{e.total}`)
		if n > tues and tues >= 0 then
			claquer()
		end
		tues = n
		ecrire(texteObjectif, if defense and (e.vague or 0) > 0 then `ASSAUT {e.vague} / {e.vagues or 3}` elseif defense then "DÉFENDS LA PORTE" else "TITANS ÉLIMINÉS")
		if pauseFin <= os.clock() then
			ecrire(sousObjectif, if defense then "La porte ne doit pas tomber" elseif e.restants <= CE.Icone and e.restants > 0 then "Finis-les : suis les repères" else Noms.Objectifs.elimination.texte)
		end
	else
		ecrire(texteObjectif, Kit.maj(Noms.Objectifs[r.objectif].nom))
		ecrire(sousObjectif, Noms.Objectifs[r.objectif].texte)
		ecrire(compteur, "")
	end
end

-------------------------------------------------------------- Viseur : un tout petit carré, pour les deux câbles
local viseur: any
local carre: any
local etatCarre = -1
local function construireViseur()
	viseur = Kit.cadre(soldat, UDim2.fromScale(0.5, 0.5), D2(60, 60), { AnchorPoint = V2(0.5, 0.5), Name = "Viseur" })
	carre = Kit.fond(viseur, UDim2.fromScale(0.5, 0.5), D2(6, 6), Kit.NOIR, 1, { AnchorPoint = V2(0.5, 0.5), Name = "Carre" })
	Kit.coins(carre, 2)
	-- Un trait blanc cerné de noir : il se voit sur le ciel comme sur l'herbe.
	local ombre = Kit.fond(carre, UDim2.fromScale(0.5, 0.5), UDim2.new(1, 3, 1, 3), Kit.NOIR, 1, { AnchorPoint = V2(0.5, 0.5), Name = "Ombre" })
	Kit.coins(ombre, 3)
	Kit.bord(ombre, Kit.NOIR, 1, 0.55)
	Kit.bord(carre, BLANC, 1.4, 0.45)
	local point = Kit.fond(carre, UDim2.fromScale(0.5, 0.5), D2(2, 2), BLANC, 1, { AnchorPoint = V2(0.5, 0.5), Name = "Point" })
	Kit.coins(point, 1)
end
-- Souris libre : un petit rappel sous le viseur dit comment la bloquer au centre.
local rappel: any
local texteRappel: any
local function peindreSouris(bloquee: boolean)
	if not rappel then
		rappel = Kit.fond(racine, UDim2.new(0.5, 0, 0.5, 64), D2(340, 34), H.Fond, H.FondTransparence, { AnchorPoint = V2(0.5, 0.5), Name = "Souris", Visible = false })
		Kit.coins(rappel, 8)
		texteRappel = Kit.texte(rappel, "", 17, { x = "c", riche = true, dim = UDim2.fromScale(1, 1) })
	end
	rappel.Visible = not bloquee
	ecrire(texteRappel, `<b>{Entrees.lettre("souris")}</b> : bloquer la souris au centre`)
end
-- Coup qui se prépare : un anneau se referme autour du point ; la nuque visée est encadrée.
local anneau: any
local marque: any
local function construireCharge()
	anneau = Kit.cadre(viseur, UDim2.fromScale(0.5, 0.5), D2(60, 60), { AnchorPoint = V2(0.5, 0.5), Visible = false, Name = "Charge" })
	Kit.neuf("UICorner", anneau, { CornerRadius = UDim.new(0.5, 0) })
	Kit.bord(anneau, BLANC, 2, 0.15)
	marque = Kit.cadre(racine, nil, D2(34, 34), { AnchorPoint = V2(0.5, 0.5), Visible = false, Name = "Cible", Rotation = 45, ZIndex = 0 })
	for i = 0, 3 do
		local x, y = i % 2, i // 2
		Kit.fond(marque, UDim2.fromScale(x, y), D2(12, 3), C.RougeClair, 0, { AnchorPoint = V2(x, y) })
		Kit.fond(marque, UDim2.fromScale(x, y), D2(3, 12), C.RougeClair, 0, { AnchorPoint = V2(x, y) })
	end
end
local function peindreCharge()
	local c = Combat.charge
	local t = Combat.cible
	anneau.Visible = c > 0.01
	if c > 0.01 then
		local d = 58 - 38 * c
		anneau.Size = D2(d, d)
		anneau.UIStroke.Color = if c >= 1 then C.Or else BLANC
		anneau.UIStroke.Thickness = if c >= 1 then 3 else 2
	end
	local cam = workspace.CurrentCamera
	local vu = false
	if t and cam and not t.mort then
		local q = cam:WorldToViewportPoint(t.corps:point("nuque"))
		if q.Z > 0 then
			vu = true
			marque.Position = UDim2.fromScale(q.X / cam.ViewportSize.X, q.Y / cam.ViewportSize.Y)
			local d = 46 - 18 * c
			marque.Size = D2(d, d)
		end
	end
	marque.Visible = vu
end
-- Rien à accrocher : petit et discret. Accrochable : un peu plus grand, net, avec un point au milieu. Câble tendu : il se resserre, en couleur.
local function peindreCarre()
	local t = os.clock()
	local g, d = Vol.cables.G, Vol.cables.D
	local danger = (g.danger or 0) > t or (d.danger or 0) > t
	local etat = if danger then 3 elseif g.etat == "accroche" or d.etat == "accroche" then 2 elseif Vol.repere then 1 else 0
	if etat == etatCarre then
		return
	end
	etatCarre = etat
	local couleur = if etat >= 2 then TENDU else PRET
	local cote = if etat == 0 then 6 elseif etat == 1 then 9 else 7
	Kit.anime(carre, { Size = D2(cote, cote) }, 0.08)
	carre.UIStroke.Color = couleur
	carre.UIStroke.Transparency = if etat == 0 then 0.45 else 0
	carre.Point.BackgroundColor3 = couleur
	carre.Point.BackgroundTransparency = if etat == 0 then 1 else 0
end

-------------------------------------------------------------- Alliés
local blocAllies: any
local allies: { [Player]: { o: any, barre: Kit.Barre } } = {}
local function construireAllies()
	blocAllies = Kit.cadre(racine, D(0, 20, 1, -92), D2(190, 220), { AnchorPoint = V2(0, 1), Name = "Allies" })
	Kit.liste(blocAllies, "y", 6, { VerticalAlignment = Enum.VerticalAlignment.Bottom })
end
local function suivreAllies()
	for j, a in allies do
		if not j.Parent then
			a.o:Destroy()
			allies[j] = nil
		end
	end
	for _, j in Players:GetPlayers() do
		if j ~= Contexte.joueur then
			local a = allies[j]
			if not a then
				local o = Kit.cadre(blocAllies, nil, D2(180, 40), { Name = j.Name })
				Kit.texte(o, j.DisplayName, 16, { pos = D2(4, 0), dim = D(1, -8, 0, 21), coupe = true })
				a = { o = o, barre = Kit.barre(o, D2(2, 23), D(1, -4, 0, 11), VIE, { rayon = 2 }) }
				allies[j] = a
			end
			local h = j.Character and j.Character:FindFirstChildOfClass("Humanoid")
			local f = Forme.actives[j.UserId]
			a.barre.mettre(if f then f.vie elseif h then h.Health / math.max(1, h.MaxHealth) else 0)
			a.barre.teinter(if f then C.Or else VIE)
		end
	end
end

-------------------------------------------------------------- Repères dans le décor : derniers titans et caisses
local reperes: { any } = {}
local function repere(i: number): any
	local r = reperes[i]
	if not r then
		r = Kit.cadre(racine, nil, D2(90, 56), { AnchorPoint = V2(0.5, 0.5), Name = "Repere", ZIndex = 0 })
		r:SetAttribute("Sorte", "")
		reperes[i] = r
		local t = Kit.texte(r, "", 16, { x = "c", pos = D2(0, 36), dim = D(1, 0, 0, 20) })
		t.Name = "Distance"
	end
	return r
end
local function placerReperes()
	local cam = workspace.CurrentCamera
	local r = Contexte.racine
	local cibles: { { p: Vector3, sorte: string } } = {}
	if cam and r and Contexte.enJeu() and not Contexte.enScene then
		local reste = dernierEtat and dernierEtat.restants or 99
		if Contexte.reglages.mode == "mission" and reste <= CE.Icone then
			for _, t in RenduTitans.liste do
				if not t.mort then
					table.insert(cibles, { p = t.pos + Vector3.new(0, t.taille * 1.08, 0), sorte = "crane" })
				end
			end
		end
		-- Gaz faible ou plus de lames : le point de ravitaillement le plus proche est montré.
		local a = Contexte.armes
		local besoin = Vol.moteur.gaz <= Contexte.gazMax * CV.UrgenceGaz / 100 or (a.paires <= 0 and a.lame <= 0) or (a.arme == "lances" and a.lances <= 0 and not a.G and not a.D)
		if besoin and not Contexte.forme and not Combat.caisse then
			local mieux, d = nil :: Vector3?, 1e9
			for _, c in CollectionService:GetTagged("Ravitaillement") do
				local p = if c:IsA("BasePart") then c.Position elseif c:IsA("Model") then c:GetPivot().Position else nil
				if p and (p - r.Position).Magnitude < d then
					mieux, d = p, (p - r.Position).Magnitude
				end
			end
			if mieux then
				table.insert(cibles, { p = mieux + Vector3.new(0, 6, 0), sorte = "reservoir" })
			end
		end
	end
	for i, c in cibles do
		local o = repere(i)
		if o:GetAttribute("Sorte") ~= c.sorte then
			o:SetAttribute("Sorte", c.sorte)
			local vieille = o:FindFirstChild("Icone")
			if vieille then
				vieille:Destroy()
			end
			Kit.icone(o, c.sorte, 36, nil, nil, D(0.5, 0, 0, 0), V2(0.5, 0))
		end
		-- Hors de l'écran, le repère glisse le long du bord.
		local q = (cam :: Camera):WorldToViewportPoint(c.p)
		local t = (cam :: Camera).ViewportSize
		local x, y = q.X / t.X, q.Y / t.Y
		if q.Z < 0 then
			x, y = 1 - x, 0.86
		end
		local bx, by = math.clamp(x, 0.06, 0.94), math.clamp(y, 0.16, 0.8)
		if q.Z < 0 and bx > 0.06 and bx < 0.94 then
			bx = if x > 0.5 then 0.94 else 0.06
		end
		o.Position = UDim2.fromScale(bx, by)
		o.Visible = true
		ecrire(o:FindFirstChild("Distance"), `{math.floor((c.p - (r :: BasePart).Position).Magnitude * 0.28 + 0.5)} m`)
	end
	for i = #cibles + 1, #reperes do
		reperes[i].Visible = false
	end
end

-------------------------------------------------------------- En titan
local titan: any
local blocTitan: any
local vieTitan: Kit.Barre
local armureTitan: Kit.Barre
local energieTitan: Kit.Barre
local texteTitan: any
local secondes: any
local tete: any
local BLEU = H.Actif
local rythme: any
local cercle: any
local texteRythme: any
local function construireTitan()
	titan = Kit.cadre(racine, nil, nil, { Name = "Titan", Visible = false })
	-- En bas à gauche : son portrait, sa vie, son énergie et le temps qui reste.
	blocTitan = Kit.cadre(titan, D(0, 20, 1, -20), D2(330, 92), { AnchorPoint = V2(0, 1), Name = "VieTitan" })
	local cadre = Kit.fond(blocTitan, UDim2.fromScale(0, 1), D2(84, 84), H.Fond, H.FondTransparence, { AnchorPoint = V2(0, 1), Name = "Portrait" })
	Kit.contour(cadre, H.Noir, H.Contour + 2)
	tete = Kit.neuf("ImageLabel", cadre, { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
	texteTitan = Kit.texte(blocTitan, "", 20, { pos = D2(96, 2), dim = D(1, -160, 0, 26), coupe = true })
	secondes = Kit.texte(blocTitan, "60", 26, { x = "d", couleur = C.OrClair, pos = D(1, -2, 0, 0), ancre = V2(1, 0), dim = D2(70, 28) })
	local o = { rayon = 2, fond = H.Fond, voile = H.FondTransparence, contour = 0.01 }
	vieTitan = Kit.barre(blocTitan, D2(96, 34), D(1, -98, 0, 26), C.Or, o)
	Kit.contour(vieTitan.o, H.Noir, H.Contour)
	armureTitan = Kit.barre(blocTitan, D2(96, 34), D(1, -98, 0, 9), Color3.fromRGB(222, 226, 234), o)
	armureTitan.o.ZIndex = 3
	energieTitan = Kit.barre(blocTitan, D2(96, 72), D(1, -98, 0, 16), BLEU, o)
	Kit.contour(energieTitan.o, H.Noir, H.Contour)
	rythme = Kit.cadre(titan, UDim2.fromScale(0.5, 0.58), D2(120, 120), { AnchorPoint = V2(0.5, 0.5), Visible = false, Name = "Rythme" })
	local but = Kit.cadre(rythme, UDim2.fromScale(0.5, 0.5), D2(52, 52), { AnchorPoint = V2(0.5, 0.5) })
	Kit.coins(but, 26)
	Kit.bord(but, BLANC, 3, 0)
	cercle = Kit.cadre(rythme, UDim2.fromScale(0.5, 0.5), D2(120, 120), { AnchorPoint = V2(0.5, 0.5) })
	Kit.neuf("UICorner", cercle, { CornerRadius = UDim.new(0.5, 0) })
	Kit.bord(cercle, C.RougeClair, 3, 0)
	texteRythme = Kit.texte(rythme, "", 24, { titre = true, x = "c", pos = D(0.5, 0, 1, 4), ancre = V2(0.5, 0), dim = D2(260, 30) })
end
-- Le portrait, le nom et les cases prennent la forme du titan qu'on vient de devenir.
local function habillerTitan(f: any)
	ecrire(texteTitan, Kit.maj(Noms.Titans[f.id].nom))
	Images.mettre(tete, "portrait_" .. Atouts.style(f.id))
	Atouts.habiller(f.id, f.cases)
	local a = f.armure ~= nil
	armureTitan.o.Visible = a
	if a then
		armureTitan.mettre(1, true)
	end
	energieTitan.mettre(1, true)
	vieTitan.mettre(1, true)
end
local basse = false
local function avancerTitan()
	local f = Contexte.forme
	if not f then
		return
	end
	local t = os.clock()
	local reste = math.max(0, f.fin - t)
	vieTitan.mettre(f.vie)
	vieTitan.teinter(if f.vie < 0.3 then C.RougeClair else C.Or)
	if f.armure then
		armureTitan.mettre(f.armure)
	end
	energieTitan.mettre(f.energie / CF.Energie, true)
	local peu = f.energie < 15
	if peu ~= basse then
		basse = peu
		energieTitan.teinter(if peu then C.RougeClair else BLEU)
	end
	ecrire(secondes, tostring(math.ceil(reste)))
	secondes.TextColor3 = if reste < 10 then C.RougeClair else BLANC
	local s = Forme.serie
	rythme.Visible = s ~= nil
	if s then
		-- Le grand cercle se referme : frapper quand il touche le petit.
		local k = math.clamp((s.prochain - t) / 0.6, -0.2, 1)
		cercle.Size = D2(52 + 68 * k, 52 + 68 * k)
	end
end

-------------------------------------------------------------- Mise à jour
local lent, moyen = 0, 0
local enTitanAvant = false
local function avancer(dt: number)
	if Contexte.ecran ~= "jeu" then
		return
	end
	local en = Contexte.enJeu()
	local enTitan = Contexte.forme ~= nil
	local cache = Contexte.enScene or Contexte.cinema
	soldat.Visible = en and not enTitan and not cache
	blocVie.Visible, blocAllies.Visible = not enTitan and not cache, not cache
	titan.Visible = enTitan and not cache
	viseur.Visible = Contexte.pris == nil
	if rappel then
		rappel.Visible = Camera.visee and not Camera.verrou and not cache and not Contexte.bloque and Contexte.vivant
	end
	if enTitan ~= enTitanAvant then
		enTitanAvant = enTitan
		blocGaz.Visible, blocLames.Visible = not enTitan, not enTitan
		Atouts.montrer(enTitan)
	end
	montrerLigne(not cache and (en or enTitan))
	vitesse.Visible = soldat.Visible and not Hud.tactile
	Barres.avancer(dt)
	Atouts.avancer(dt)
	if en and not enTitan then
		peindreCarre()
		peindreCharge()
		ecrireVitesse()
	end
	avancerTitan()
	placerReperes()
	moyen -= dt
	if moyen <= 0 then
		moyen = 0.08
		local h = Contexte.humanoide
		if h then
			local p = h.Health / math.max(1, h.MaxHealth)
			vie.mettre(p)
			vie.teinter(if p < 0.35 then C.Rouge else VIE)
			ecrire(texteVie, tostring(math.max(0, math.ceil(h.Health))))
		end
	end
	lent -= dt
	if lent <= 0 then
		lent = 0.4
		if Contexte.debut > 0 and not Contexte.fini then
			ecrire(temps, Kit.duree(workspace:GetServerTimeNow() - Contexte.debut))
		end
		if pauseFin > os.clock() then
			ecrire(sousObjectif, `Prochain assaut dans {math.ceil(pauseFin - os.clock())} s`)
		elseif pauseFin > 0 then
			pauseFin = 0
			ecrireObjectif()
		end
		suivreAllies()
	end
end

local function peindreArmes()
	Barres.peindre()
	Atouts.peindre()
end

local function lettres()
	Barres.lettres(Hud.tactile)
	Atouts.lettres(Hud.tactile)
end
local function disposer()
	Hud.tactile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	if Hud.tactile then
		-- Sur téléphone, les coins du bas sont pour les pouces : la vie monte en haut à gauche.
		blocVie.AnchorPoint, blocVie.Position = V2(0, 0), D2(30, 76)
		blocPotions.AnchorPoint, blocPotions.Position = V2(1, 0), D(1, -16, 0, 64)
		blocAllies.AnchorPoint, blocAllies.Position = V2(0, 0), D2(16, 146)
		blocTitan.AnchorPoint, blocTitan.Position = V2(0, 0), D2(16, 70)
		blocBoss.Size = D2(460, 62)
		echelle.Scale = H.EchelleTactile
	else
		blocVie.AnchorPoint, blocVie.Position = V2(0, 1), D(0, 34, 1, -20)
		blocPotions.AnchorPoint, blocPotions.Position = V2(1, 0), D(1, -16, 0, 64)
		blocAllies.AnchorPoint, blocAllies.Position = V2(0, 1), D(0, 20, 1, -92)
		blocTitan.AnchorPoint, blocTitan.Position = V2(0, 1), D(0, 20, 1, -20)
		blocBoss.Size = D2(math.min(620, Kit.large - 420), 62)
		echelle.Scale = 1
	end
	lettres()
end

function Hud.demarrer()
	page, racine = Kit.page("Hud", 5, false)
	soldat = Kit.cadre(racine, nil, nil, { Name = "Soldat" })
	construireVie()
	construireLigne()
	construireHaut()
	construireViseur()
	construireCharge()
	construireAllies()
	construireTitan()
	Kit.selonEcran(disposer)
	-- Bouton du menu, en haut à droite.
	Kit.bouton(racine, { nom = "Menu", icone = "menu", style = "sombre", tailleIcone = 26, marge = 2, pos = D(1, -18, 0, 12), ancre = V2(1, 0), dim = D2(48, 48), action = MenuJeu.basculer })

	Contexte.sur("image", avancer)
	Contexte.sur("souris", peindreSouris)
	Contexte.sur("armes", peindreArmes)
	Contexte.sur("plein", Barres.dorer)
	Contexte.sur("profil", peindreArmes)
	Contexte.sur("vivant", function()
		for i, p in essais do
			Kit.eteindre(p, i > Contexte.vies)
		end
		lettres()
		peindreArmes()
	end)
	Contexte.sur("mort", function(vies: number)
		for i, p in essais do
			Kit.eteindre(p, i > vies)
		end
	end)
	Contexte.sur("ecran", function(nom: string)
		page.Enabled = nom == "jeu"
		if nom ~= "jeu" then
			return
		end
		dernierEtat, pauseFin, tues = nil, 0, -1
		enTitanAvant = false
		blocGaz.Visible, blocLames.Visible = true, true
		Atouts.montrer(false)
		Atouts.peindre()
		montrerLigne(true, true)
		if Contexte.boss then
			ecrire(texteBoss, Kit.maj(Noms.Titans[Contexte.reglages.id].nom))
			ecrire(textePhase, "PHASE 1")
			vieBoss.mettre(1, true)
		end
		for _, p in pips do
			p.Visible = true
		end
		ecrireObjectif()
	end)
	Contexte.sur("partie_etat", function(e: any)
		dernierEtat = e
		if e.porte then
			porte.mettre(e.porte)
		end
		ecrireObjectif()
	end)
	Contexte.sur("partie_porte", function(part: number)
		porte.mettre(part)
		porte.teinter(if part < 0.35 then C.RougeClair else C.Or)
	end)
	Contexte.sur("partie_pause", function(s: number)
		pauseFin = os.clock() + s
	end)
	Contexte.sur("partie_boss", function(part: number, phase: number)
		vieBoss.mettre(part)
		ecrire(textePhase, "PHASE " .. phase)
		for i, p in pips do
			p.Visible = phase <= i
		end
	end)
	Contexte.sur("forme", function(oui: boolean)
		local f = Contexte.forme
		if oui and f then
			habillerTitan(f)
			Kit.entrer(titan, 0, 40)
		end
	end)
	Contexte.sur("refus", function(_: string, raison: string)
		if raison == "energie" then
			Contexte.dire("avis", "PAS ASSEZ D'ÉNERGIE")
		end
	end)
	Contexte.sur("rythme", function(bon: boolean, n: number, final: boolean)
		ecrire(texteRythme, if n == 0 then "FRAPPE EN RYTHME" elseif final then "PARFAIT !" elseif bon then `{n} — BIEN` else "RATÉ")
		texteRythme.TextColor3 = if bon then BLANC else C.RougeClair
	end)
end

return Hud
