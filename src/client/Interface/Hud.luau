--!strict
-- L'affichage en jeu : vie, matériel (gaz, lames, lances), sérum, objectif, boss, alliés et viseur.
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
local Sons = require(script.Parent.Parent.Sons)
local Entrees = require(script.Parent.Parent.Entrees)
local Vol = require(script.Parent.Parent.Vol)
local Combat = require(script.Parent.Parent.Combat)
local Forme = require(script.Parent.Parent.Forme) :: any
local RenduTitans = require(script.Parent.Parent.RenduTitans) :: any
local MenuJeu = require(script.Parent.MenuJeu)
local Materiel = require(script.Parent.Materiel)
local Potions = require(script.Parent.Potions)
local CV = require(Vertige.Config.Vol)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Hud = {}

local page: ScreenGui
local racine: Frame
local BLANC = Color3.new(1, 1, 1)
local LIBRE, PRET, TENDU = Color3.fromRGB(150, 153, 160), BLANC, C.RougeClair
Hud.tactile = false

-- Un texte n'est réécrit que s'il a changé.
local function ecrire(l: any, texte: string)
	if l.Text ~= texte then
		l.Text = texte
	end
end
local function plaque(pos: UDim2, taille: UDim2, ancre: Vector2, nom: string): any
	local f = Kit.fond(racine, pos, taille, C.Noir, 0.42, { AnchorPoint = ancre, Name = nom })
	Kit.coins(f, 8)
	Kit.bord(f, C.Bord, 1, 0.6)
	return f
end

-------------------------------------------------------------- Vie et essais restants
local soldat: any -- tout ce qui disparaît quand on devient un titan
local vie: Kit.Barre
local texteVie: any
local essais: { any } = {}
local blocVie: any
local blocPotions: any -- potions actives et temps qui reste
local function construireVie()
	blocPotions = Potions.creer(racine, D(1, -16, 0, 64), V2(1, 0), true)
	blocVie = plaque(D(0, 20, 1, -20), D2(262, 58), V2(0, 1), "Vie")
	Kit.icone(blocVie, "embleme", 34, C.Texte, 1.8, D(0, 11, 0.5, 0), V2(0, 0.5))
	vie = Kit.barre(blocVie, D2(56, 12), D(1, -70, 0, 14), Color3.fromRGB(226, 226, 226), { rayon = 4 })
	texteVie = Kit.texte(blocVie, "100", 16, { titre = true, x = "d", pos = D(1, -14, 0, 30), ancre = V2(1, 0), dim = D2(70, 20) })
	for i = 1, CC.Vies do
		local p = Kit.fond(blocVie, D2(56 + (i - 1) * 22, 35), D2(16, 9), C.Rouge, 0)
		Kit.coins(p, 2)
		essais[i] = p
	end
end

-------------------------------------------------------------- Le matériel (gaz, lames, lances : voir Materiel) et le sérum
local blocMateriel: any
local echelle: any
local blocSerum: any
local jauge: Kit.Barre
local bordSerum: UIStroke
local iconeSerum: any
local toucheF: any
local texteSerum: any
local function construireLames()
	blocMateriel = Materiel.construire(soldat)
	echelle = Kit.neuf("UIScale", blocMateriel, { Scale = 1 })
	-- Le sérum : une fiole qui se remplit, puis pulse quand elle est prête.
	blocSerum = plaque(D(1, -348, 1, -20), D2(76, 76), V2(1, 1), "Serum")
	bordSerum = Kit.bord(blocSerum, C.Rouge, 2, 1)
	jauge = Kit.barre(blocSerum, D(0.5, 0, 1, -6), D2(62, 62), C.Rouge, { debout = true, rayon = 6, ancre = V2(0.5, 1) })
	jauge.o.BackgroundTransparency = 0.75
	jauge.plein.BackgroundTransparency = 0.35
	iconeSerum = Kit.icone(blocSerum, "serum", 40, C.Texte, 2, UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
	iconeSerum.ZIndex = 3
	toucheF = Kit.touche(blocSerum, "F", { pos = D(0.5, 0, 0, -11), ancre = V2(0.5, 0), h = 21, taille = 13 })
	toucheF.ZIndex = 4
	texteSerum = Kit.texte(blocSerum, "", 13, { titre = true, x = "c", pos = D(0.5, 0, 1, 1), ancre = V2(0.5, 0), dim = D2(120, 17), contour = 0.5 })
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
	objectif = plaque(D(0.5, 0, 0, 12), D2(372, 52), V2(0.5, 0), "Objectif")
	eclair = Kit.fond(objectif, D2(0, 0), UDim2.fromScale(1, 1), C.OrClair, 1)
	Kit.coins(eclair, 8)
	iconeObjectif = Kit.icone(objectif, "crane", 30, C.Rouge, 1.9, D(0, 29, 0, 26), V2(0.5, 0.5))
	zoomIcone = Kit.neuf("UIScale", iconeObjectif, {})
	texteObjectif = Kit.texte(objectif, "", 21, { titre = true, pos = D2(56, 5), dim = D(1, -140, 0, 25), coupe = true })
	compteur = Kit.texte(objectif, "", 24, { titre = true, x = "c", couleur = C.OrClair, pos = D2(218, 17), ancre = V2(0.5, 0.5), dim = D2(80, 30), contour = 0.6 })
	zoomCompteur = Kit.neuf("UIScale", compteur, {})
	sousObjectif = Kit.texte(objectif, "", 14, { couleur = Color3.fromRGB(190, 192, 198), pos = D2(56, 28), dim = D(1, -140, 0, 18), coupe = true })
	temps = Kit.texte(objectif, "0:00", 22, { titre = true, x = "d", pos = D(1, -16, 0, 0), ancre = V2(1, 0), dim = D2(80, 52) })
	porte = Kit.barre(objectif, D2(8, 56), D(1, -16, 0, 9), C.Or, { rayon = 3 })
	porte.o.Visible = false

	blocBoss = Kit.cadre(racine, D(0.5, 0, 0, 12), D2(620, 62), { AnchorPoint = V2(0.5, 0), Name = "Boss", Visible = false })
	texteBoss = Kit.texte(blocBoss, "", 24, { titre = true, dim = D(1, -200, 0, 30), contour = 0.45, coupe = true })
	textePhase = Kit.texte(blocBoss, "PHASE 1", 16, { titre = true, x = "d", couleur = C.RougeClair, pos = UDim2.fromScale(1, 0), ancre = V2(1, 0), dim = D2(190, 30), contour = 0.45 })
	vieBoss = Kit.barre(blocBoss, D2(0, 32), D(1, 0, 0, 16), C.Rouge, { rayon = 3 })
	for i, part in CR.Phases do
		pips[i] = Kit.fond(vieBoss.o, D(part, 0, 0, -3), D(0, 2, 1, 6), BLANC, 0.1, { ZIndex = 4 })
	end
end

-- Un titan de moins : le compteur claque.
local function claquer()
	local calme = game:GetService("GuiService").ReducedMotionEnabled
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
	objectif.Size = D2(372, if porte.o.Visible then 72 else 52)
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

-------------------------------------------------------------- Viseur : un point, et un crochet par câble
local viseur: any
local crochets: { [string]: { traits: { Frame }, lettre: any, etat: number } } = {}
local function construireViseur()
	viseur = Kit.cadre(soldat, UDim2.fromScale(0.5, 0.5), D2(150, 60), { AnchorPoint = V2(0.5, 0.5), Name = "Viseur" })
	local point = Kit.fond(viseur, UDim2.fromScale(0.5, 0.5), D2(5, 5), BLANC, 0.05, { AnchorPoint = V2(0.5, 0.5) })
	Kit.coins(point, 3)
	Kit.bord(point, Kit.NOIR, 1, 0.5)
	for _, cote in { "G", "D" } do
		local s = if cote == "G" then -1 else 1
		local traits = {}
		-- Un crochet en trois traits : la forme change aussi, pas seulement la couleur.
		for i, t in { { 38, 0, 3, 24 }, { 34, -11, 10, 3 }, { 34, 11, 10, 3 } } do
			traits[i] = Kit.fond(viseur, D(0.5, s * t[1], 0.5, t[2]), D2(t[3], t[4]), LIBRE, 0.35, { AnchorPoint = V2(0.5, 0.5) })
			Kit.bord(traits[i], Kit.NOIR, 1, 0.65)
		end
		local lettre = Kit.texte(viseur, "", 15, { titre = true, x = "c", pos = D(0.5, s * 60, 0.5, 0), ancre = V2(0.5, 0.5), dim = D2(26, 20), contour = 0.5 })
		lettre.TextTransparency = 0.25
		crochets[cote] = { traits = traits, lettre = lettre, etat = -1 }
	end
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
local function peindreCrochet(cote: string)
	local c = crochets[cote]
	local cable = Vol.cables[cote]
	local danger = (cable.danger or 0) > os.clock()
	local etat = if danger then 3 elseif cable.etat ~= "range" then 2 elseif Vol.repere[cote] then 1 else 0
	if etat == c.etat then
		return
	end
	c.etat = etat
	local couleur = if etat >= 2 then TENDU elseif etat == 1 then PRET else LIBRE
	local s = if cote == "G" then -1 else 1
	for i, t in c.traits do
		t.BackgroundColor3 = couleur
		t.BackgroundTransparency = if etat == 0 then 0.55 else 0
		-- Accroché : le crochet se referme sur le point.
		local x = (if i == 1 then 38 else 34) - (if etat == 2 then 10 elseif etat == 0 then -4 else 0)
		Kit.anime(t, { Position = D(0.5, s * x, 0.5, if i == 1 then 0 elseif i == 2 then -11 else 11) }, 0.09)
	end
	c.lettre.TextColor3 = couleur
end

-------------------------------------------------------------- Alliés
local blocAllies: any
local allies: { [Player]: { o: any, barre: Kit.Barre } } = {}
local function construireAllies()
	blocAllies = Kit.cadre(racine, D(0, 20, 1, -92), D2(190, 220), { AnchorPoint = V2(0, 1), Name = "Allies" })
	Kit.liste(blocAllies, "y", 4, { VerticalAlignment = Enum.VerticalAlignment.Bottom })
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
				local o = Kit.fond(blocAllies, nil, D2(180, 32), C.Noir, 0.55, { Name = j.Name })
				Kit.coins(o, 5)
				Kit.texte(o, j.DisplayName, 14, { titre = true, pos = D2(9, 2), dim = D(1, -18, 0, 18), coupe = true })
				a = { o = o, barre = Kit.barre(o, D2(9, 21), D(1, -18, 0, 6), Color3.fromRGB(214, 214, 214), { rayon = 2 }) }
				allies[j] = a
			end
			local h = j.Character and j.Character:FindFirstChildOfClass("Humanoid")
			local f = Forme.actives[j.UserId]
			a.barre.mettre(if f then f.vie elseif h then h.Health / math.max(1, h.MaxHealth) else 0)
			a.barre.teinter(if f then C.Or else Color3.fromRGB(214, 214, 214))
		end
	end
end

-------------------------------------------------------------- Repères dans le décor : derniers titans et caisses
local reperes: { any } = {}
local function repere(i: number): any
	local r = reperes[i]
	if not r then
		r = Kit.cadre(racine, nil, D2(90, 46), { AnchorPoint = V2(0.5, 0.5), Name = "Repere", ZIndex = 0 })
		r:SetAttribute("Sorte", "")
		reperes[i] = r
		local t = Kit.texte(r, "", 14, { titre = true, x = "c", pos = D2(0, 28), dim = D(1, 0, 0, 18), contour = 0.45 })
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
			Kit.icone(o, c.sorte, 26, if c.sorte == "crane" then C.RougeClair else C.Or, 2, D(0.5, 0, 0, 0), V2(0.5, 0))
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
type Case = { o: any, icone: any, voile: any, texte: any, nom: any, touche: any, cout: any, bord: UIStroke, etat: string?, secoue: number }
local cases: { [string]: Case } = {}
local LETTRES = { "A", "E", "R" }
local ACTIONS = { A = "cableG", E = "cableD", R = "recharger" } :: { [string]: string }
local BLEU = Color3.fromRGB(118, 190, 236)
local rythme: any
local cercle: any
local texteRythme: any
local function construireTitan()
	titan = Kit.cadre(racine, nil, nil, { Name = "Titan", Visible = false })
	local b = plaque(D(0.5, 0, 1, -20), D2(420, 76), V2(0.5, 1), "VieTitan")
	b.Parent = titan
	blocTitan = b
	texteTitan = Kit.texte(b, "", 19, { titre = true, pos = D2(16, 5), dim = D(1, -100, 0, 24), coupe = true })
	secondes = Kit.texte(b, "60", 22, { titre = true, x = "d", pos = D(1, -16, 0, 4), ancre = V2(1, 0), dim = D2(70, 26) })
	vieTitan = Kit.barre(b, D2(16, 33), D(1, -32, 0, 14), C.Or, { rayon = 3 })
	armureTitan = Kit.barre(b, D2(16, 33), D(1, -32, 0, 5), Color3.fromRGB(222, 226, 234), { rayon = 2 })
	armureTitan.o.ZIndex = 3
	energieTitan = Kit.barre(b, D2(16, 54), D(1, -32, 0, 9), BLEU, { rayon = 3 })
	-- Les trois capacités : icône, touche, coût en énergie, recharge.
	for i, l in LETTRES do
		local p = plaque(D(0.5, (i - 2) * 112, 1, -106), D2(104, 82), V2(0.5, 1), "Capacite" .. l)
		p.Parent = titan
		p.ClipsDescendants = true
		local bord = Kit.bord(p, C.Rouge, 1.8, 0)
		local nom = Kit.texte(p, "", 13, { x = "c", pos = D(0, 4, 1, -22), dim = D(1, -8, 0, 18), coupe = true })
		local voile = Kit.fond(p, UDim2.fromScale(0, 1), UDim2.fromScale(1, 0), Kit.NOIR, 0.35, { AnchorPoint = V2(0, 1), ZIndex = 3 })
		local texte = Kit.texte(p, "", 30, { titre = true, x = "c", pos = D2(0, 14), dim = D(1, 0, 0, 40), contour = 0.4 })
		texte.ZIndex = 4
		local touche = Kit.touche(p, l, { pos = D2(6, 6), h = 22, taille = 14 })
		local cout = Kit.texte(p, "", 14, { titre = true, x = "d", couleur = BLEU, pos = D(1, -8, 0, 6), ancre = V2(1, 0), dim = D2(30, 18) })
		cases[l] = { o = p, icone = nil, voile = voile, texte = texte, nom = nom, touche = touche, cout = cout, bord = bord, secoue = 0 }
	end
	rythme = Kit.cadre(titan, UDim2.fromScale(0.5, 0.58), D2(120, 120), { AnchorPoint = V2(0.5, 0.5), Visible = false, Name = "Rythme" })
	local but = Kit.cadre(rythme, UDim2.fromScale(0.5, 0.5), D2(52, 52), { AnchorPoint = V2(0.5, 0.5) })
	Kit.coins(but, 26)
	Kit.bord(but, BLANC, 3, 0)
	cercle = Kit.cadre(rythme, UDim2.fromScale(0.5, 0.5), D2(120, 120), { AnchorPoint = V2(0.5, 0.5) })
	Kit.neuf("UICorner", cercle, { CornerRadius = UDim.new(0.5, 0) })
	Kit.bord(cercle, C.RougeClair, 3, 0)
	texteRythme = Kit.texte(rythme, "", 18, { titre = true, x = "c", pos = D(0.5, 0, 1, 4), ancre = V2(0.5, 0), dim = D2(200, 24), contour = 0.45 })
end
-- Les cases prennent les icônes et les noms du titan qu'on vient de devenir.
local function habillerTitan(f: any)
	ecrire(texteTitan, Kit.maj(Noms.Titans[f.id].nom))
	for l, p in cases do
		local k = CF.Capacites[f.id][l]
		if p.icone then
			p.icone:Destroy()
		end
		p.icone = Kit.icone(p.o, k.icone, 36, BLANC, 2, D(0.5, 0, 0, 17), V2(0.5, 0))
		ecrire(p.nom, Noms.Titans[f.id][l])
		ecrire(p.cout, tostring(k.cout))
		p.etat = nil
	end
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
	for l, p in cases do
		local k = CF.Capacites[f.id][l]
		local attente = f.attentes[l] - t
		p.voile.Size = UDim2.fromScale(1, math.clamp(attente / k.attente, 0, 1))
		ecrire(p.texte, if attente <= 0.5 then "" else tostring(math.ceil(attente)))
		local etat = if attente > 0.5 then "attente" elseif f.energie < k.cout then "energie" else "pret"
		if p.etat ~= etat then
			p.etat = etat
			p.bord.Color = if etat == "pret" then C.Rouge else C.Bord
			p.nom.TextTransparency = if etat == "pret" then 0 else 0.4
			p.cout.TextColor3 = if etat == "energie" then C.RougeClair else BLEU
			if p.icone then
				Kit.colorer(p.icone, if etat == "pret" then BLANC else C.TexteDoux)
			end
		end
		if p.secoue > 0 then
			p.secoue = math.max(0, p.secoue - 0.06)
			p.o.Rotation = math.sin(t * 60) * 4 * p.secoue
		end
	end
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
local pulsation = 0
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
	if en and not enTitan then
		peindreCrochet("G")
		peindreCrochet("D")
		peindreCharge()
		Materiel.avancer(dt, Hud.tactile)
		-- Le sérum prêt pulse.
		if Contexte.armes.jauge >= 0.999 and Contexte.profil and Contexte.profil.serum then
			pulsation += dt
			local k = 0.5 + 0.5 * math.sin(pulsation * 4.4)
			bordSerum.Transparency = 0.1 + 0.6 * k
			jauge.plein.BackgroundTransparency = 0.1 + 0.35 * k
		end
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
			vie.teinter(if p < 0.35 then C.RougeClair else Color3.fromRGB(226, 226, 226))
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
	local a = Contexte.armes
	Materiel.peindre()
	local serum = Contexte.profil and Contexte.profil.serum
	blocSerum.Visible = serum ~= nil
	if serum then
		jauge.mettre(a.jauge)
		local pret = a.jauge >= 0.999
		jauge.teinter(CF.Formes[serum].couleur:Lerp(C.Rouge, 0.35))
		Kit.colorer(iconeSerum, if pret then BLANC else C.TexteDoux)
		toucheF.Visible = pret and not Hud.tactile
		ecrire(texteSerum, if pret then "PRÊT" else `{math.floor(a.jauge * CF.JaugeNuques + 0.01)}/{CF.JaugeNuques} nuques`)
		if not pret then
			bordSerum.Transparency = 1
			jauge.plein.BackgroundTransparency = 0.35
		end
	end
end

local function disposer()
	Hud.tactile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	if Hud.tactile then
		-- Sur téléphone, les coins du bas sont pour les pouces : on monte la vie et les lames.
		blocVie.AnchorPoint, blocVie.Position = V2(0, 0), D2(16, 82)
		blocPotions.AnchorPoint, blocPotions.Position = V2(0, 0), D2(290, 94)
		blocAllies.AnchorPoint, blocAllies.Position = V2(0, 0), D2(16, 146)
		blocMateriel.AnchorPoint, blocMateriel.Position = V2(1, 0), D(1, -66, 0, 44)
		echelle.Scale = 0.8
		blocSerum.AnchorPoint, blocSerum.Position = V2(1, 0), D(1, -332, 0, 44)
		blocBoss.Size = D2(460, 62)
		-- En titan : les capacités sont sur les boutons ronds, sous le pouce (voir Tactile).
		blocTitan.Size = D2(300, 76)
	else
		blocVie.AnchorPoint, blocVie.Position = V2(0, 1), D(0, 20, 1, -20)
		blocPotions.AnchorPoint, blocPotions.Position = V2(1, 0), D(1, -16, 0, 64)
		blocAllies.AnchorPoint, blocAllies.Position = V2(0, 1), D(0, 20, 1, -92)
		blocMateriel.AnchorPoint, blocMateriel.Position = V2(1, 1), D(1, -20, 1, -20)
		echelle.Scale = if Kit.compact then 0.86 else 1
		blocSerum.AnchorPoint, blocSerum.Position = V2(1, 1), D(1, -348, 1, -20)
		blocBoss.Size = D2(math.min(620, Kit.large - 420), 62)
		blocTitan.Size = D2(420, 76)
	end
	for _, p in cases do
		p.o.Visible = not Hud.tactile
	end
	Materiel.lettres(Hud.tactile)
end

local function lettres()
	for cote, a in { G = "cableG", D = "cableD" } :: { [string]: string } do
		crochets[cote].lettre.Text = Entrees.lettre(a)
	end
	for l, p in cases do
		p.touche.Lettre.Text = Entrees.lettre(ACTIONS[l])
	end
	toucheF.Lettre.Text = Entrees.lettre("serum")
	Materiel.lettres(Hud.tactile)
end

function Hud.demarrer()
	page, racine = Kit.page("Hud", 5, false)
	soldat = Kit.cadre(racine, nil, nil, { Name = "Soldat" })
	construireVie()
	construireLames()
	blocSerum.Parent = soldat
	construireHaut()
	construireViseur()
	construireCharge()
	construireAllies()
	construireTitan()
	Kit.selonEcran(disposer)
	lettres()
	-- Bouton du menu, en haut à droite.
	Kit.bouton(racine, { nom = "Menu", icone = "menu", tailleIcone = 22, marge = 2, pos = D(1, -16, 0, 12), ancre = V2(1, 0), dim = D2(42, 42), action = MenuJeu.basculer })

	Contexte.sur("image", avancer)
	Contexte.sur("armes", peindreArmes)
	Contexte.sur("boost", function()
		Materiel.secouer(4)
	end)
	Contexte.sur("plein", Materiel.dorer)
	Contexte.sur("profil", peindreArmes)
	Contexte.sur("vivant", function()
		for i, p in essais do
			p.BackgroundTransparency = if i <= Contexte.vies then 0 else 0.8
		end
		lettres()
		peindreArmes()
	end)
	Contexte.sur("mort", function(vies: number)
		for i, p in essais do
			p.BackgroundTransparency = if i <= vies then 0 else 0.8
		end
	end)
	Contexte.sur("ecran", function(nom: string)
		page.Enabled = nom == "jeu"
		if nom ~= "jeu" then
			return
		end
		dernierEtat, pauseFin, tues = nil, 0, -1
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
	-- Capacité demandée trop tôt, ou sans assez d'énergie : la case tremble.
	Contexte.sur("refus", function(l: string, raison: string)
		local p = cases[l]
		if p then
			p.secoue = 1
		end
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
