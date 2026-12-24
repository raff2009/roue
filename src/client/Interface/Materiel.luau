--!strict
-- Le bloc du matériel, en bas à droite : bonbonne et manomètre pour le gaz, une vraie lame qui se raye,
-- s'ébrèche et casse, les paires de rechange, les lances, et la jauge de ravitaillement.
-- Chaque état se lit aussi par sa forme et par un mot, jamais seulement par sa couleur.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local CC = require(Vertige.Config.Combat)
local CV = require(Vertige.Config.Vol)
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local Entrees = require(script.Parent.Parent.Entrees)
local Vol = require(script.Parent.Parent.Vol)
local Combat = require(script.Parent.Parent.Combat)
local Sons = require(script.Parent.Parent.Sons)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local rgb = Color3.fromRGB
local Materiel = {}
Materiel.LARGE, Materiel.HAUT = 316, 108

local ACIER, FER, CUIR, CUIVRE, OR = rgb(208, 215, 224), rgb(58, 61, 68), rgb(74, 48, 32), rgb(168, 116, 66), rgb(255, 212, 120)
local ORANGE, ROUGE = rgb(255, 160, 62), rgb(255, 78, 66)

local bloc: any
local corps: any -- ce qui tremble
local niveau: any
local texteGaz: any
local aiguille: any
local vapeurs: { { o: any, t: number } } = {}
local lame: any
local parts: { any } = {}
local rayures: { any } = {}
local breches: { any } = {}
local fissure: any
local texteLame: any
local etatLame: any
local rechanges: { any } = {}
local toucheR: any
local voletLames: any
local voletLances: any
local bras: { [string]: any } = {}
local texteLances: any
local vitesse: any
local eclat: any
local alerte: any
local texteAlerte: any
local iconeAlerte: any
local ravit: any
local barreRavit: any
local texteRavit: any
local toucheRavit: any

local function rivet(o: any, x: number, y: number, dx: number, dy: number)
	local r = Kit.fond(o, D(x, dx, y, dy), D2(5, 5), rgb(150, 154, 162), 0, { AnchorPoint = V2(0.5, 0.5), ZIndex = 3 })
	Kit.coins(r, 3)
	Kit.bord(r, Kit.NOIR, 1, 0.5)
end

-- Une petite lame dessinée : longue barre d'acier au bout coupé en biais.
local function petiteLame(parent: any, pos: UDim2, long: number, haut: number): any
	local f = Kit.cadre(parent, pos, D2(long, haut))
	local b = Kit.fond(f, nil, D(1, -haut * 0.6, 1, 0), ACIER, 0, { Name = "Fer" })
	Kit.degrade(b, 90, ColorSequence.new(rgb(255, 255, 255), rgb(128, 134, 144)))
	local p = Kit.fond(f, D(1, -haut * 0.62, 0, 0), D2(haut * 0.86, haut * 0.86), ACIER, 0, { Name = "Pointe", Rotation = 45, AnchorPoint = V2(0.5, 0) })
	p.ZIndex = 0
	return f
end

function Materiel.construire(parent: any): any
	bloc = Kit.cadre(parent, D(1, -20, 1, -20), D2(Materiel.LARGE, Materiel.HAUT), { AnchorPoint = V2(1, 1), Name = "Materiel" })
	corps = Kit.cadre(bloc, nil, nil, { Name = "Corps" })
	-- Plaque de métal usé, sangle de cuir cousue à gauche.
	local plaque = Kit.fond(corps, nil, nil, rgb(34, 36, 41), 0.12, { Name = "Plaque" })
	Kit.coins(plaque, 9)
	Kit.bord(plaque, FER, 2, 0)
	Kit.degrade(plaque, 78, ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 255, 255)), ColorSequenceKeypoint.new(0.45, rgb(178, 180, 188)), ColorSequenceKeypoint.new(0.5, rgb(214, 216, 222)), ColorSequenceKeypoint.new(1, rgb(128, 130, 138)) }))
	for i, x in { { 0.36, 0.1, 40, -18 }, { 0.62, 0.86, 26, -14 }, { 0.93, 0.3, 18, -30 } } do
		Kit.fond(plaque, UDim2.fromScale(x[1], x[2]), D2(x[3], 1), rgb(210, 214, 222), 0.72 + i * 0.03, { Rotation = x[4] })
	end
	local cuir = Kit.fond(corps, D2(0, 0), D(0, 92, 1, 0), CUIR, 0, { Name = "Cuir" })
	Kit.coins(cuir, 9)
	Kit.degrade(cuir, 0, ColorSequence.new(rgb(255, 255, 255), rgb(150, 140, 132)))
	Kit.bord(cuir, rgb(36, 24, 16), 1.5, 0)
	for i = 0, 8 do
		Kit.fond(cuir, D2(84, 9 + i * 10.6), D2(2, 6), rgb(202, 172, 128), 0.25)
	end
	rivet(corps, 1, 0, -9, 9)
	rivet(corps, 1, 1, -9, -9)

	-- Bonbonne : col de cuivre, verre gradué, niveau qui descend.
	local verre = Kit.fond(cuir, D2(11, 15), D2(26, 84), rgb(18, 20, 24), 0.1, { Name = "Bonbonne" })
	Kit.coins(verre, 9)
	Kit.bord(verre, rgb(170, 176, 186), 2, 0.05)
	local col = Kit.fond(cuir, D2(18, 6), D2(12, 10), CUIVRE, 0)
	Kit.coins(col, 2)
	local masque = Kit.cadre(verre, D2(2, 2), D(1, -4, 1, -4), { ClipsDescendants = true })
	niveau = Kit.fond(masque, UDim2.fromScale(0, 1), UDim2.fromScale(1, 1), rgb(224, 232, 242), 0, { AnchorPoint = V2(0, 1), Name = "Niveau" })
	Kit.coins(niveau, 7)
	Kit.degrade(niveau, 0, ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(150, 156, 168)), ColorSequenceKeypoint.new(0.35, rgb(255, 255, 255)), ColorSequenceKeypoint.new(1, rgb(130, 136, 148)) }))
	for k = 1, 3 do
		Kit.fond(verre, D(0, 3, k / 4, 0), D2(if k == 2 then 12 else 8, 2), rgb(20, 22, 26), 0.15, { ZIndex = 3 })
	end
	-- Manomètre : cadran et aiguille.
	local cadran = Kit.fond(cuir, D2(44, 15), D2(36, 36), rgb(232, 226, 210), 0, { Name = "Manometre" })
	Kit.coins(cadran, 18)
	Kit.bord(cadran, CUIVRE, 3, 0)
	for i = 0, 4 do
		local a = math.rad(-120 + i * 60)
		Kit.fond(cadran, D(0.5, math.sin(a) * 13, 0.5, -math.cos(a) * 13), D2(2, 5), if i == 0 then ROUGE else rgb(40, 38, 34), 0, { AnchorPoint = V2(0.5, 0.5), Rotation = math.deg(a) })
	end
	aiguille = Kit.cadre(cadran, UDim2.fromScale(0.5, 0.5), D2(2, 26), { AnchorPoint = V2(0.5, 0.5), Name = "Aiguille" })
	Kit.fond(aiguille, nil, UDim2.fromScale(1, 0.55), rgb(160, 24, 26), 0)
	local axe = Kit.fond(cadran, UDim2.fromScale(0.5, 0.5), D2(6, 6), rgb(40, 38, 34), 0, { AnchorPoint = V2(0.5, 0.5) })
	Kit.coins(axe, 3)
	texteGaz = Kit.texte(cuir, "100", 23, { titre = true, x = "c", pos = D2(38, 54), dim = D2(46, 26), contour = 0.45 })
	Kit.texte(cuir, "% GAZ", 12, { titre = true, x = "c", couleur = rgb(224, 204, 176), pos = D2(38, 78), dim = D2(46, 16) })
	for i = 1, 5 do
		local v = Kit.fond(corps, D2(24, 4), D2(9, 9), rgb(236, 240, 246), 1, { AnchorPoint = V2(0.5, 0.5), ZIndex = 4 })
		Kit.coins(v, 8)
		vapeurs[i] = { o = v, t = -1 }
	end

	-- La lame : sept segments. Elle s'use du bout vers la poignée.
	voletLames = Kit.cadre(corps, D2(104, 10), D(1, -116, 1, -20), { Name = "Lames" })
	lame = Kit.cadre(voletLames, D2(0, 4), D2(150, 22), { Name = "Lame" })
	Kit.fond(lame, D2(-3, -1), D2(8, 24), rgb(70, 52, 40), 0) -- la garde
	for i = 1, 7 do
		local s = Kit.fond(lame, D2(7 + (i - 1) * 19, 2), D2(18, 18), ACIER, 0, { Name = "Part" .. i })
		Kit.degrade(s, 90, ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 255, 255)), ColorSequenceKeypoint.new(0.62, rgb(160, 166, 176)), ColorSequenceKeypoint.new(0.64, rgb(232, 236, 242)), ColorSequenceKeypoint.new(1, rgb(196, 202, 212)) }))
		parts[i] = s
		rayures[i] = Kit.fond(s, D(0.2 + (i % 3) * 0.12, 0, 0.5, 0), D2(13, 1), rgb(52, 56, 64), 0, { AnchorPoint = V2(0, 0.5), Rotation = if i % 2 == 0 then -38 else 30, Visible = false, ZIndex = 3 })
		-- Un éclat manque sur le fil.
		breches[i] = Kit.fond(s, D(0.35 + (i % 2) * 0.35, 0, 1, 0), D2(6, 6), rgb(30, 32, 37), 0, { AnchorPoint = V2(0.5, 0.5), Rotation = 45, Visible = false, ZIndex = 3 })
	end
	local pointe = Kit.fond(lame, D2(139, 11), D2(12.6, 12.6), ACIER, 0, { Name = "Pointe", AnchorPoint = V2(0.5, 0.5), Rotation = 45, ZIndex = 0 })
	parts[8] = pointe
	fissure = Kit.neuf("Path2D", lame, { Color3 = ROUGE, Thickness = 2.4, Visible = false })
	fissure:SetControlPoints({ Path2DControlPoint.new(D2(60, -3)), Path2DControlPoint.new(D2(68, 5)), Path2DControlPoint.new(D2(61, 11)), Path2DControlPoint.new(D2(70, 18)), Path2DControlPoint.new(D2(64, 26)) })
	texteLame = Kit.texte(voletLames, "100", 24, { titre = true, x = "d", pos = D(1, 0, 0, 0), ancre = V2(1, 0), dim = D2(48, 28) })
	etatLame = Kit.texte(voletLames, "LAME NEUVE", 13, { titre = true, couleur = rgb(196, 200, 208), pos = D2(0, 31), dim = D(1, 0, 0, 17), coupe = true })
	for i = 1, CC.Paires do
		local r = Kit.cadre(voletLames, D2((i - 1) * 40, 56), D2(36, 26), { Name = "Rechange" .. i })
		petiteLame(r, D2(2, 3), 32, 6)
		petiteLame(r, D2(2, 14), 32, 6)
		rechanges[i] = r
	end
	toucheR = Kit.touche(voletLames, "R", { pos = D(1, 0, 1, 0), ancre = V2(1, 1), h = 24, taille = 14 })

	-- Les lances : une par bras, puis la réserve.
	voletLances = Kit.cadre(corps, D2(104, 10), D(1, -116, 1, -20), { Name = "Lances", Visible = false })
	for i, c in { "G", "D" } do
		local l = Kit.cadre(voletLances, D2(0, 4 + (i - 1) * 24), D2(140, 18), { Name = "Lance" .. c })
		Kit.fond(l, D2(0, 5), D2(96, 8), rgb(96, 100, 108), 0)
		Kit.fond(l, D2(30, 2), D2(36, 14), rgb(140, 34, 34), 0)
		Kit.fond(l, D2(96, 7), D2(28, 4), ACIER, 0)
		Kit.fond(l, D2(125, 4), D2(9, 9), ACIER, 0, { Rotation = 45 })
		bras[c] = l
	end
	texteLances = Kit.texte(voletLances, "", 15, { titre = true, pos = D2(0, 58), dim = D(1, -34, 0, 22), coupe = true })

	vitesse = Kit.texte(bloc, "0", 30, { titre = true, x = "d", pos = D(1, -46, 0, -6), ancre = V2(1, 1), dim = D2(90, 34), contour = 0.5 })
	Kit.texte(bloc, "KM/H", 13, { titre = true, couleur = rgb(206, 206, 210), pos = D(1, -40, 0, -10), ancre = V2(0, 1), dim = D2(44, 18), contour = 0.55 })
	eclat = Kit.fond(corps, nil, nil, OR, 1, { ZIndex = 6, Name = "Eclat" })
	Kit.coins(eclat, 9)

	-- Message d'alerte au-dessus du bloc, avec son icône.
	alerte = Kit.fond(bloc, D(0, 0, 0, -44), D2(212, 30), Kit.NOIR, 0.35, { AnchorPoint = V2(0, 0), Visible = false, Name = "Alerte" })
	Kit.coins(alerte, 6)
	iconeAlerte = Kit.icone(alerte, "alerte", 20, ORANGE, 2, D(0, 8, 0.5, 0), V2(0, 0.5))
	texteAlerte = Kit.texte(alerte, "", 14, { titre = true, pos = D2(34, 0), dim = D(1, -38, 1, 0), coupe = true })

	-- Ravitaillement : la touche, puis une jauge qui se remplit pendant qu'on la tient.
	ravit = Kit.fond(parent, UDim2.new(0.5, 0, 0.72, 0), D2(300, 46), Kit.NOIR, 0.4, { AnchorPoint = V2(0.5, 0.5), Visible = false, Name = "Ravitaillement" })
	Kit.coins(ravit, 8)
	Kit.bord(ravit, CUIVRE, 1.6, 0.1)
	toucheRavit = Kit.touche(ravit, "F", { pos = D(0, 12, 0.5, 0), ancre = V2(0, 0.5), h = 28, taille = 17 })
	texteRavit = Kit.texte(ravit, "MAINTENIR : SE RAVITAILLER", 15, { titre = true, pos = D2(52, 5), dim = D(1, -60, 0, 22), coupe = true })
	barreRavit = Kit.barre(ravit, D2(52, 29), D(1, -66, 0, 8), OR, { rayon = 3 })
	return bloc
end

local function reservePaires(n: number)
	for i, r in rechanges do
		local oui = i <= n
		for _, f in r:GetDescendants() do
			if f:IsA("Frame") and f.BackgroundTransparency < 1 then
				f.BackgroundColor3 = if oui then ACIER else rgb(62, 64, 70)
			end
		end
	end
end

local avantLame, avantPaires = -1, -1
-- Appelé quand le serveur donne l'état des armes.
function Materiel.peindre()
	local a = Contexte.armes
	local lances = a.arme == "lances"
	voletLames.Visible, voletLances.Visible = not lances, lances
	if lances then
		for _, c in { "G", "D" } do
			for _, f in bras[c]:GetChildren() do
				f.BackgroundTransparency = if a[c] then 0 else 0.78
			end
		end
		local n = a.lances + (if a.G then 1 else 0) + (if a.D then 1 else 0)
		texteLances.Text = if n == 0 then "PLUS DE LANCES" else `{n} / {CC.Lances} LANCES`
		texteLances.TextColor3 = if n == 0 then ROUGE elseif n <= 2 then ORANGE else C.Texte
		return
	end
	local l = math.clamp(a.lame, 0, CC.SoliditeLame)
	local p = l / CC.SoliditeLame * 100
	local cassee = l <= 0
	for i = 1, 8 do
		local s = parts[i]
		local plein = (i - 1) / 8 * 100 < p
		if cassee then
			s.BackgroundTransparency = if i <= 3 then 0 else 0.9
			s.BackgroundColor3 = if i <= 3 then rgb(150, 152, 158) else rgb(90, 92, 98)
		else
			s.BackgroundTransparency = if plein then 0 else 0.72
			s.BackgroundColor3 = if p > CC.Rayee then ACIER elseif p > CC.Ebrechee then rgb(214, 196, 168) else rgb(232, 140, 110)
		end
		if rayures[i] then
			rayures[i].Visible = p <= CC.Rayee and (plein or cassee)
			breches[i].Visible = p <= CC.Ebrechee and (plein or cassee) and i % 2 == 1
		end
	end
	fissure.Visible = cassee
	texteLame.Text = tostring(math.ceil(p))
	local mot = if cassee then "LAME CASSÉE" elseif p <= CC.Ebrechee then "LAME ÉBRÉCHÉE" elseif p <= CC.Rayee then "LAME RAYÉE" else "LAME EN BON ÉTAT"
	etatLame.Text = if cassee and a.paires <= 0 then "PLUS DE LAMES" else mot
	etatLame.TextColor3 = if cassee then ROUGE elseif p <= CC.Ebrechee then ORANGE else rgb(196, 200, 208)
	reservePaires(a.paires)
	-- Un coup porté : la lame lance un éclat bref. Casse : tout le bloc tremble.
	if avantLame > l and avantLame - l < 30 then
		lame.Position = D2(0, 1)
		Kit.anime(lame, { Position = D2(0, 4) }, 0.16)
	end
	if cassee and avantLame > 0 then
		Materiel.secouer(7)
	elseif avantPaires >= 0 and (l > avantLame or a.paires > avantPaires) and avantLame >= 0 then
		Materiel.dorer()
	end
	avantLame, avantPaires = l, a.paires
end

local tremble = 0
function Materiel.secouer(n: number)
	tremble = math.max(tremble, n)
end
-- Flash doré : quelque chose vient d'être rechargé.
function Materiel.dorer()
	eclat.BackgroundColor3 = OR
	eclat.BackgroundTransparency = 0.35
	Kit.anime(eclat, { BackgroundTransparency = 1 }, 0.4)
end

local function dire(texte: string?, couleur: Color3?)
	alerte.Visible = texte ~= nil
	if texte and texteAlerte.Text ~= texte then
		texteAlerte.Text = texte
	end
	if couleur and texteAlerte.TextColor3 ~= couleur then
		texteAlerte.TextColor3 = couleur
		Kit.colorer(iconeAlerte, couleur)
	end
end

local avantGaz, prochainBip, prochaineVapeur, horloge = 100, 0, 0, 0
local dernierNombre, derniereVitesse = -1, -1
function Materiel.avancer(dt: number, tactile: boolean)
	local a = Contexte.armes
	local t = os.clock()
	horloge += dt
	local p = math.clamp(Vol.moteur.gaz / math.max(1, Contexte.gazMax), 0, 1) * 100
	niveau.Size = UDim2.fromScale(1, p / 100)
	aiguille.Rotation = -120 + 240 * p / 100 + (if Vol.pousse then math.sin(horloge * 60) * 5 else 0)
	local n = math.ceil(p)
	if n ~= dernierNombre then
		dernierNombre = n
		texteGaz.Text = tostring(n)
	end
	-- 25 % : orange. 10 % : rouge qui respire doucement, un petit son et un mot.
	local urgence, faible = p <= CV.UrgenceGaz, p <= CV.AlerteGaz
	local pouls = 0.5 + 0.5 * math.sin(horloge * 5)
	local couleur = if urgence then rgb(150, 30, 28):Lerp(ROUGE, pouls) elseif faible then ORANGE else rgb(224, 232, 242)
	niveau.BackgroundColor3 = couleur
	texteGaz.TextColor3 = if urgence then ROUGE elseif faible then ORANGE else C.Texte
	if urgence and t > prochainBip then
		prochainBip = t + 9
		Sons.jouer("gaz_alerte", nil, 1)
	elseif p > CV.AlerteGaz then
		prochainBip = 0
	end
	if p > avantGaz + 20 then
		Materiel.dorer()
	end
	avantGaz = p
	local cassee = a.arme ~= "lances" and a.lame <= 0
	if p <= 0.05 then
		dire("PLUS DE GAZ", ROUGE)
	elseif urgence then
		dire("Gaz faible, va te ravitailler", ROUGE)
	elseif cassee and a.paires <= 0 then
		dire("PLUS DE LAMES : va te ravitailler", ROUGE)
	elseif cassee then
		dire(if tactile then "LAME CASSÉE : change-la" else `LAME CASSÉE : appuie sur {Entrees.lettre("recharger")}`, ROUGE)
	elseif faible then
		dire("Gaz bientôt vide", ORANGE)
	else
		dire(nil)
	end
	-- Vibration du boost et vapeur qui sort du col.
	if Vol.pousse then
		tremble = math.max(tremble, 1.3)
		if t > prochaineVapeur then
			prochaineVapeur = t + 0.09
			for _, v in vapeurs do
				if v.t < 0 then
					v.t = 0
					break
				end
			end
		end
	end
	for i, v in vapeurs do
		if v.t >= 0 then
			v.t += dt * 2.2
			local u = v.t
			v.o.Position = D2(24 + math.sin(i * 7 + u * 3) * 9, 3 - u * 26)
			v.o.Size = D2(8 + u * 16, 8 + u * 16)
			v.o.BackgroundTransparency = 0.55 + 0.45 * u
			if u >= 1 then
				v.t = -1
				v.o.BackgroundTransparency = 1
			end
		end
	end
	if tremble > 0.05 then
		tremble *= math.exp(-9 * dt)
		corps.Position = D2(math.sin(horloge * 83) * tremble, math.cos(horloge * 71) * tremble)
	elseif corps.Position.X.Offset ~= 0 then
		corps.Position = D2(0, 0)
	end
	local r = Contexte.racine
	if r then
		local v = math.floor((if Vol.mode == "sol" then r.AssemblyLinearVelocity else Vol.moteur.vitesse).Magnitude + 0.5)
		if v ~= derniereVitesse then
			derniereVitesse = v
			vitesse.Text = tostring(v)
			vitesse.TextColor3 = C.Texte:Lerp(OR, math.clamp((v - 110) / 90, 0, 1))
		end
	end
	-- Ravitaillement
	local en = Combat.ravitaille
	local pres = Combat.caisse ~= nil and Vol.mode == "sol" and Combat.besoin()
	ravit.Visible = (en ~= nil or pres) and not Contexte.pris
	if en then
		local u = math.clamp((t - en.debut) / en.duree, 0, 1)
		barreRavit.mettre(u, true)
		local mot = if u < 0.45 then "BONBONNES DE GAZ" elseif u < 0.6 then "LAMES EN MAIN" elseif u < 0.9 then "FOURREAUX" else "LANCES"
		if texteRavit.Text ~= mot then
			texteRavit.Text = mot
		end
	elseif pres then
		barreRavit.mettre(0, true)
		local mot = if tactile then "MAINTENIR LE BOUTON : SE RAVITAILLER" else "MAINTENIR : SE RAVITAILLER"
		if texteRavit.Text ~= mot then
			texteRavit.Text = mot
		end
	end
end

function Materiel.lettres(tactile: boolean)
	toucheR.Lettre.Text = Entrees.lettre("recharger")
	toucheRavit.Lettre.Text = Entrees.lettre("ravitailler")
	toucheR.Visible, toucheRavit.Visible = not tactile, not tactile
	texteRavit.Position = D2(if tactile then 14 else 52, 5)
	barreRavit.o.Position = D2(if tactile then 14 else 52, 29)
end

return Materiel
