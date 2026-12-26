--!strict
-- La barre de gaz (violette), la barre des lames (rouge, en carrés) et la jauge de ravitaillement.
-- Les valeurs viennent du jeu : ce fichier les montre et lisse le mouvement. Les réglages sont dans Config/HudConfig.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local CC = require(Vertige.Config.Combat)
local H = require(Vertige.Config.HudConfig)
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local Entrees = require(script.Parent.Parent.Entrees)
local Vol = require(script.Parent.Parent.Vol)
local Combat = require(script.Parent.Parent.Combat)
local Sons = require(script.Parent.Parent.Sons)
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local BLANC = Color3.new(1, 1, 1)
local Barres = {}
local LONG, HAUT = H.LargeurBarre, H.HauteurBarre
Barres.HAUT = HAUT + 32 -- la barre et la ligne écrite au-dessus
local ICONE = 22 -- place gardée pour l'icône, au bout de la barre

-------------------------------------------------------------- Le cadre commun aux deux barres
type Bloc = { o: any, corps: any, cadre: any, zone: any, icone: any, titre: any, valeur: any, mot: any, texteMot: any, touche: any, eclat: any, trait: UIStroke, fente: any, tremble: number, etatMot: string? }
local function creerBloc(parent: any, nom: string, titre: string, icone: string, droite: boolean): Bloc
	local o = Kit.cadre(parent, nil, D2(LONG, Barres.HAUT), { Name = nom })
	local corps = Kit.cadre(o, nil, nil, { Name = "Corps" })
	local cadre = Kit.fond(corps, D2(0, Barres.HAUT - HAUT), D2(LONG, HAUT), H.Fond, H.FondTransparence, { Name = "Cadre" })
	local trait = Kit.contour(cadre, H.Noir, H.Contour)
	local zone = Kit.cadre(cadre, D2(if droite then 3 else 3 + ICONE, 3), D(1, -6 - ICONE, 1, -6), { Name = "Zone", ClipsDescendants = true })
	local eclat = Kit.fond(cadre, nil, nil, BLANC, 1, { Name = "Eclat", ZIndex = 6 })
	local fente = Kit.neuf("Path2D", cadre, { Name = "Fente", Color3 = BLANC, Thickness = 3, Visible = false, ZIndex = 7 })
	fente:SetControlPoints({ Path2DControlPoint.new(D(0.44, 0, 0, -6)), Path2DControlPoint.new(D(0.47, 0, 0.3, 0)), Path2DControlPoint.new(D(0.44, 0, 0.55, 0)), Path2DControlPoint.new(D(0.5, 0, 0.75, 0)), Path2DControlPoint.new(D(0.47, 0, 1, 6)) })
	-- L'icône dépasse au bout de la barre ; le nom et la valeur sont écrits juste au-dessus.
	local ic = Kit.icone(corps, icone, 48, nil, nil, if droite then D(1, 20, 1, 6) else D(0, -20, 1, 6), V2(if droite then 1 else 0, 1))
	ic.ZIndex = 8
	local ligne = Kit.cadre(corps, D2(if droite then 0 else 32, 0), D2(LONG - 32, 26), { Name = "Ligne" })
	Kit.liste(ligne, "x", 8, { HorizontalAlignment = if droite then Enum.HorizontalAlignment.Right else Enum.HorizontalAlignment.Left })
	local t = Kit.texte(ligne, titre, 19, { auto = true, ordre = if droite then 2 else 1 })
	t.Name = "Titre"
	local v = Kit.texte(ligne, "", 22, { auto = true, ordre = if droite then 1 else 2 })
	v.Name = "Valeur"
	-- Message au-dessus : « PLUS DE GAZ », « LAMES CASSÉES ».
	local mot = Kit.fond(o, D(0.5, 0, 0, -8), D2(0, 32), H.Danger, 0, { Name = "Mot", AnchorPoint = V2(0.5, 1), AutomaticSize = Enum.AutomaticSize.X, Visible = false })
	Kit.contour(mot, H.Noir, H.Contour)
	Kit.marges(mot, 12, 0)
	Kit.liste(mot, "x", 8)
	local texte = Kit.texte(mot, "", 18, { auto = true, ordre = 1 })
	local touche = Kit.touche(mot, "R", { h = 24, taille = 15, ordre = 2 })
	touche.Visible = false
	return { o = o, corps = corps, cadre = cadre, zone = zone, icone = ic, titre = t, valeur = v, mot = mot, texteMot = texte, touche = touche, eclat = eclat, trait = trait, fente = fente, tremble = 0, etatMot = nil }
end
local function dire(b: Bloc, texte: string?, touche: boolean?)
	if b.etatMot == texte then
		return
	end
	b.etatMot = texte
	b.mot.Visible = texte ~= nil
	if texte then
		b.texteMot.Text = texte
		b.touche.Visible = touche == true
		Kit.surgir(b.mot)
	end
end
local function eclairer(b: Bloc, couleur: Color3, force: number)
	b.eclat.BackgroundColor3 = couleur
	b.eclat.BackgroundTransparency = if Contexte.options.flashs then 0.75 else 1 - force
	Kit.anime(b.eclat, { BackgroundTransparency = 1 }, 0.35)
end

-------------------------------------------------------------- Gaz
local gaz: Bloc
local plein: any
local trace: any
local bouffees: { { o: any, t: number } } = {}
local montre, ombre = 0, 0 -- ce que la barre et la trace montrent, de 0 à 1
local attenteTrace = 0
local etaitFaible, etaitVide, remonte = false, false, false
local nombreEcrit = -1
local prochaine, horloge = 0, 0
local function construireGaz(parent: any)
	gaz = creerBloc(parent, "Gaz", "GAZ", "gaz", false)
	trace = Kit.fond(gaz.zone, nil, UDim2.fromScale(0, 1), H.Trace, 0, { Name = "Trace" })
	plein = Kit.fond(gaz.zone, nil, UDim2.fromScale(0, 1), H.GazClair, 0, { Name = "Plein", ZIndex = 2 })
	Kit.degrade(plein, 90, ColorSequence.new({ ColorSequenceKeypoint.new(0, BLANC), ColorSequenceKeypoint.new(0.42, Color3.new(H.Gaz.R / H.GazClair.R, H.Gaz.G / H.GazClair.G, 1)), ColorSequenceKeypoint.new(1, Color3.new(0.52, 0.2, 0.8)) }))
	-- Un reflet glisse dans le gaz.
	local reflet = Kit.fond(plein, nil, nil, BLANC, 0, { Name = "Reflet", ZIndex = 3 })
	local g = Kit.degrade(reflet, 12, nil, NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1) }))
	g.Offset = V2(-0.7, 0)
	Kit.boucle(g, { Offset = V2(0.7, 0) }, H.RefletGaz, Enum.EasingStyle.Sine)
	Kit.fond(plein, UDim2.fromScale(1, 0), D(0, 3, 1, 0), BLANC, 0.25, { Name = "Bout", AnchorPoint = V2(1, 0), ZIndex = 4 })
	for i = 1, 3 do -- repères à 25, 50 et 75 %
		Kit.fond(gaz.zone, UDim2.fromScale(i / 4, 0), D(0, 2, if i == 2 then 0.5 else 0.34, 0), H.Noir, 0.25, { ZIndex = 5 })
	end
	for i = 1, H.Bouffees do
		local v = Kit.fond(gaz.cadre, nil, D2(8, 8), H.Trace, 1, { Name = "Bouffee", AnchorPoint = V2(0.5, 0.5), ZIndex = 7 })
		Kit.coins(v, 12)
		bouffees[i] = { o = v, t = -1 }
	end
end
local function avancerGaz(dt: number)
	local p = math.clamp(Vol.moteur.gaz / math.max(1, Contexte.gazMax), 0, 1)
	if math.abs(p - montre) > 0.0005 then
		if p < montre - 0.02 and montre >= ombre - 0.01 then
			attenteTrace = H.AttenteTrace
		end
		local monte = p > montre
		montre += (p - montre) * (1 - math.exp(-(if monte then H.VitesseRecharge else H.VitesseBarre) * dt))
		if math.abs(p - montre) < 0.0015 then
			montre = p
		end
		if monte and p - montre > 0.1 then
			remonte = true
		end
		plein.Size = UDim2.fromScale(montre, 1)
		if remonte and montre > 0.985 then
			remonte = false
			eclairer(gaz, H.Trace, 0.9)
		end
	end
	-- La trace violet clair : ce qu'on vient de dépenser.
	if ombre > montre then
		attenteTrace -= dt
		if attenteTrace <= 0 then
			ombre = math.max(montre, ombre - H.VitesseTrace * dt)
			trace.Size = UDim2.fromScale(ombre, 1)
		end
	elseif ombre < montre then
		ombre = montre
		trace.Size = UDim2.fromScale(ombre, 1)
	end
	local n = math.max(0, math.ceil(p * 100 - 0.01))
	if n ~= nombreEcrit then
		nombreEcrit = n
		gaz.valeur.Text = `{n} %`
	end
	local faible, vide = n <= H.SeuilGaz, p <= 0.0005
	if faible ~= etaitFaible then
		etaitFaible = faible
		gaz.valeur.TextColor3 = if faible then H.Danger else BLANC
		if faible then
			Sons.jouer("gaz_alerte", nil, 1) -- une seule fois, en passant sous le seuil
		else
			gaz.trait.Color = H.Noir
			gaz.icone.Rotation = 0
		end
	end
	if faible and not Kit.calme() then
		local k = 0.5 + 0.5 * math.sin(horloge * 6)
		gaz.trait.Color = H.Noir:Lerp(H.GazClair, k * 0.85)
		gaz.icone.Rotation = math.sin(horloge * 38) * (3 + 3 * k)
	end
	if vide ~= etaitVide then
		etaitVide = vide
		dire(gaz, if vide then "PLUS DE GAZ" else nil)
		if vide then
			eclairer(gaz, H.Danger, 0.8)
		end
	end
	-- Petites bouffées au bout de la barre, tant qu'on pousse.
	if Vol.pousse and not Kit.calme() and horloge > prochaine then
		prochaine = horloge + 0.07
		for _, v in bouffees do
			if v.t < 0 then
				v.t = 0
				break
			end
		end
	end
	for i, v in bouffees do
		if v.t >= 0 then
			v.t += dt * 2.6
			local u = v.t
			local d = 7 + u * 15
			v.o.Position = D(0, 7 + ICONE + (LONG - 6 - ICONE) * montre + u * 20, 0.5, math.sin(i * 2.4) * 8 - u * 12)
			v.o.Size = D2(d, d)
			v.o.BackgroundTransparency = if u >= 1 then 1 else 0.25 + 0.75 * u
			if u >= 1 then
				v.t = -1
			end
		end
	end
end

-------------------------------------------------------------- Lames, en petits carrés
type Carre = { o: any, plein: any, fissure: any, tour: number }
local lames: Bloc
local carres: { Carre } = {}
local nombre = 0 -- carrés utilisés par la barre (10 pour les lames, 6 pour les lances)
local entiers = -1 -- carrés pleins montrés
local arme = ""
local cassee = false
type Morceau = { o: any, x: number, y: number, vx: number, vy: number, r: number, vr: number, t: number }
local morceaux: { Morceau } = {}
local couleurCarre, clairCarre = H.Lame, H.LameClair
local function disposerCarres(n: number)
	nombre = n
	local ecart = 3
	local l = (LONG - 6 - ICONE - ecart * (n - 1)) / n
	for i, c in carres do
		c.o.Visible = i <= n
		c.o.Position, c.o.Size = D2((i - 1) * (l + ecart), 0), D(0, l, 1, 0)
	end
end
local function construireLames(parent: any)
	lames = creerBloc(parent, "Lames", "LAMES", "lames", true)
	lames.zone.ClipsDescendants = false
	for i = 1, math.max(H.Carres, CC.Lances) do
		local o = Kit.fond(lames.zone, nil, nil, H.Vide, 0.15, { Name = "Carre" .. i })
		local p = Kit.fond(o, nil, nil, H.LameClair, 0, { Name = "Plein", Visible = false })
		Kit.degrade(p, 90, ColorSequence.new({ ColorSequenceKeypoint.new(0, BLANC), ColorSequenceKeypoint.new(0.34, BLANC), ColorSequenceKeypoint.new(0.38, Color3.new(1, 0.5, 0.52)), ColorSequenceKeypoint.new(1, Color3.new(0.8, 0.22, 0.3)) }))
		Kit.contour(p, H.Noir, 1.6)
		local f = Kit.neuf("Path2D", p, { Name = "Fissure", Color3 = H.Noir, Thickness = 2, Visible = false, ZIndex = 3 })
		f:SetControlPoints({ Path2DControlPoint.new(UDim2.fromScale(0.3, 0)), Path2DControlPoint.new(UDim2.fromScale(0.6, 0.34)), Path2DControlPoint.new(UDim2.fromScale(0.32, 0.58)), Path2DControlPoint.new(UDim2.fromScale(0.7, 1)) })
		carres[i] = { o = o, plein = p, fissure = f, tour = 0 }
	end
	for i = 1, H.MorceauxCasse + H.Morceaux do
		local o = Kit.fond(lames.cadre, nil, D2(8, 8), H.Lame, 0, { Name = "Morceau", AnchorPoint = V2(0.5, 0.5), Visible = false, ZIndex = 9 })
		Kit.contour(o, H.Noir, 1.6)
		morceaux[i] = { o = o, x = 0, y = 0, vx = 0, vy = 0, r = 0, vr = 0, t = -1 }
	end
	disposerCarres(H.Carres)
end
local hasard = Random.new()
local function eclater(c: Carre, combien: number, fort: boolean)
	local x, y = c.o.Position.X.Offset + 3 + c.o.Size.X.Offset / 2, HAUT / 2
	for _, m in morceaux do
		if m.t < 0 then
			combien -= 1
			m.t, m.x, m.y = 0, x + hasard:NextNumber(-5, 5), y + hasard:NextNumber(-5, 5)
			local f = if fort then 2 else 1
			m.vx, m.vy = hasard:NextNumber(-90, 90) * f, hasard:NextNumber(-230, -90) * f
			m.r, m.vr = hasard:NextNumber(0, 360), hasard:NextNumber(-600, 600)
			local d = hasard:NextNumber(5, 9) * (if fort then 1.25 else 1)
			m.o.Size, m.o.BackgroundColor3, m.o.Visible = D2(d, d), couleurCarre:Lerp(BLANC, hasard:NextNumber(0, 0.4)), true
			if combien <= 0 then
				break
			end
		end
	end
end
-- Un carré casse : il se fissure, devient blanc, puis éclate en morceaux.
local function casser(i: number, attente: number, fort: boolean)
	local c = carres[i]
	c.tour += 1
	local tour = c.tour
	task.delay(attente, function()
		if c.tour ~= tour then
			return
		end
		c.plein.BackgroundColor3 = BLANC
		c.fissure.Visible = true
		task.wait(H.Fissure)
		if c.tour ~= tour then
			return
		end
		c.plein.Visible, c.fissure.Visible = false, false
		eclater(c, if fort then H.MorceauxCasse else H.Morceaux, fort)
		Sons.jouer("carre_casse")
	end)
end
-- Un carré revient, avec un petit éclat de métal.
local function remplir(i: number, attente: number)
	local c = carres[i]
	c.tour += 1
	local tour = c.tour
	c.plein.Visible, c.fissure.Visible = false, false
	task.delay(attente, function()
		if c.tour == tour then
			c.plein.BackgroundColor3 = BLANC
			c.plein.Visible = true
			Kit.anime(c.plein, { BackgroundColor3 = clairCarre }, 0.22)
		end
	end)
end
-- Appelé quand le serveur donne l'état des armes. `neuf` : la barre se remplit depuis zéro (début de mission).
function Barres.peindre(neuf: boolean?)
	local a = Contexte.armes
	local lances = a.arme == "lances"
	if arme ~= a.arme or neuf then
		arme = a.arme
		couleurCarre, clairCarre = if lances then H.Lance else H.Lame, if lances then H.LanceClair else H.LameClair
		disposerCarres(if lances then CC.Lances else H.Carres)
		for i, c in carres do
			c.tour += 1
			c.plein.Visible, c.fissure.Visible = false, false
		end
		entiers = 0
		lames.titre.Text = if lances then "LANCES" else "LAMES"
		lames.icone:Destroy()
		lames.icone = Kit.icone(lames.corps, if lances then "lance" else "lames", 48, nil, nil, D(1, 20, 1, 6), V2(1, 1))
		lames.icone.ZIndex = 8
	end
	local n: number
	if lances then
		n = a.lances + (if a.G then 1 else 0) + (if a.D then 1 else 0)
		lames.valeur.Text = `{n}/{CC.Lances}`
	else
		n = math.ceil(math.clamp(a.lame / CC.SoliditeLame, 0, 1) * nombre - 1e-4)
		lames.valeur.Text = `x{a.paires}` -- paires de rechange
	end
	n = math.clamp(n, 0, nombre)
	local fini = n == 0
	if n < entiers then
		for i = entiers, n + 1, -1 do
			casser(i, (entiers - i) * 0.05, fini and i == 1)
		end
	elseif n > entiers then
		for i = entiers + 1, n do
			remplir(i, (i - entiers) * H.Retour)
		end
	end
	entiers = n
	local c = fini and not lances
	if c and not cassee and not neuf then
		-- La lame casse : le cadre se fend et toute la barre tremble.
		lames.tremble = H.Secousse
		eclairer(lames, BLANC, 0.85)
	end
	cassee = c
	lames.fente.Visible = c
	local rien = if lances then fini else c and a.paires <= 0
	dire(lames, if rien then (if lances then "PLUS DE LANCES" else "PLUS DE LAMES") elseif c then "LAMES CASSÉES" else nil, c and not rien and not Barres.tactile)
	lames.valeur.TextColor3 = if rien or (not lances and a.paires <= 0) then H.Danger else BLANC
end
local function avancerLames(dt: number)
	-- Dernier carré : il pulse en rouge vif pour prévenir.
	if entiers == 1 then
		local c = carres[1]
		if not c.fissure.Visible then
			c.plein.BackgroundColor3 = if Kit.calme() then clairCarre else clairCarre:Lerp(BLANC, 0.5 + 0.5 * math.sin(horloge * 10))
		end
	end
	for _, m in morceaux do
		if m.t >= 0 then
			m.t += dt
			m.vy += H.Chute * dt
			m.x += m.vx * dt
			m.y += m.vy * dt
			m.r += m.vr * dt
			m.o.Position, m.o.Rotation = D2(m.x, m.y), m.r
			if m.t > 0.7 then
				m.t = -1
				m.o.Visible = false
			end
		end
	end
	if lames.tremble > 0.05 then
		lames.tremble = if Kit.calme() then 0 else lames.tremble * math.exp(-8 * dt)
		lames.corps.Position = D2(math.sin(horloge * 83) * lames.tremble, math.cos(horloge * 71) * lames.tremble)
	elseif lames.corps.Position.X.Offset ~= 0 then
		lames.corps.Position = D2(0, 0)
	end
end

-------------------------------------------------------------- Ravitaillement : la touche, puis une jauge qui se remplit pendant qu'on la tient
local ravit: any
local barreRavit: any
local texteRavit: any
local toucheRavit: any
local function construireRavit(parent: any)
	ravit = Kit.fond(parent, UDim2.fromScale(0.5, 0.7), D2(340, 60), H.Fond, H.FondTransparence, { AnchorPoint = V2(0.5, 0.5), Visible = false, Name = "Ravitaillement" })
	Kit.contour(ravit, H.Noir, H.Contour)
	toucheRavit = Kit.touche(ravit, "F", { pos = D(0, 14, 0.5, 0), ancre = V2(0, 0.5), h = 36, taille = 21 })
	texteRavit = Kit.texte(ravit, "MAINTENIR : RAVITAILLER", 18, { pos = D2(64, 6), dim = D(1, -72, 0, 24), coupe = true })
	barreRavit = Kit.barre(ravit, D2(64, 35), D(1, -80, 0, 14), H.GazClair, { rayon = 2 })
end
local function ecrireRavit(mot: string)
	if texteRavit.Text ~= mot then
		texteRavit.Text = mot
	end
end
local function avancerRavit()
	local en = Combat.ravitaille
	local pres = Combat.caisse ~= nil and Vol.mode == "sol" and Combat.besoin()
	local oui = (en ~= nil or pres) and not Contexte.pris
	if ravit.Visible ~= oui then
		ravit.Visible = oui
	end
	if en then
		local u = math.clamp((os.clock() - en.debut) / en.duree, 0, 1)
		barreRavit.mettre(u, true)
		ecrireRavit(if u < 0.45 then "BONBONNES DE GAZ" elseif u < 0.6 then "LAMES EN MAIN" elseif u < 0.9 then "FOURREAUX" else "LANCES")
	elseif pres then
		barreRavit.mettre(0, true)
		ecrireRavit(if Barres.tactile then "MAINTENIR LE BOUTON" else "MAINTENIR : RAVITAILLER")
	end
end

-------------------------------------------------------------- Ensemble
Barres.tactile = false
function Barres.construire(ligne: any, page: any): (any, any)
	construireGaz(ligne)
	construireLames(ligne)
	construireRavit(page)
	return gaz.o, lames.o
end
-- Début de mission : tout repart de zéro et se remplit.
function Barres.remplir()
	montre, ombre, attenteTrace, remonte = 0, 0, 0, true
	plein.Size, trace.Size = UDim2.fromScale(0, 1), UDim2.fromScale(0, 1)
	Barres.peindre(true)
end
function Barres.dorer()
	eclairer(lames, BLANC, 0.6)
end
function Barres.avancer(dt: number)
	horloge += dt
	avancerGaz(dt)
	avancerLames(dt)
	avancerRavit()
end
function Barres.lettres(tactile: boolean)
	Barres.tactile = tactile
	lames.touche.Lettre.Text = Entrees.lettre("recharger")
	toucheRavit.Lettre.Text = Entrees.lettre("ravitailler")
	toucheRavit.Visible = not tactile
	local x = if tactile then 18 else 64
	texteRavit.Position, texteRavit.Size = D2(x, 6), D(1, -x - 10, 0, 24)
	barreRavit.o.Position, barreRavit.o.Size = D2(x, 35), D(1, -x - 16, 0, 14)
end
return Barres
