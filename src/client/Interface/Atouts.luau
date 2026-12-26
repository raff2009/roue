--!strict
-- Les cases des atouts, au milieu en bas de l'écran. Soldat : 1 se transformer, 2 lames, 3 lances.
-- En titan, cinq cases : 1 son titan et le temps qui reste, 2 à 4 les capacités choisies dans l'inventaire, 5 se détransformer.
-- Les réglages sont dans Config/HudConfig.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local CF = require(Vertige.Config.Formes)
local H = require(Vertige.Config.HudConfig)
local Noms = require(Vertige.Config.Noms)
local Butin = require(Vertige.Config.Boutique)
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local Entrees = require(script.Parent.Parent.Entrees)
local Images = require(script.Parent.Parent.Images)
local Sons = require(script.Parent.Parent.Sons)
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local BLANC = Color3.new(1, 1, 1)
local Atouts = {}

-- État d'une case : « pret », « actif », « recharge », « bloque » ou « energie ».
type Case = {
	o: any, corps: any, zoom: UIScale, interieur: any, filet: UIStroke, image: any, voile: any, demis: { any }, grand: any, petit: any, cadenas: any, touche: any, nom: any,
	numero: number, lettre: string?, taille: number, action: string, etat: string, part: number, secoue: number, eclairs: { any }, pouls: number,
}
local function step(oui: number, non: number): NumberSequence
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, non), NumberSequenceKeypoint.new(0.499, non), NumberSequenceKeypoint.new(0.501, oui), NumberSequenceKeypoint.new(1, oui) })
end
local function creer(parent: any, nom: string, action: string, taille: number, texte: string): Case
	local o = Kit.neuf("TextButton", parent, { Name = nom, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = D2(taille, taille), AnchorPoint = V2(0.5, 1), Active = false, Selectable = false })
	local corps = Kit.cadre(o, UDim2.fromScale(0.5, 0.5), nil, { Name = "Corps", AnchorPoint = V2(0.5, 0.5) })
	local zoom = Kit.neuf("UIScale", corps, {})
	local fond = Kit.fond(corps, nil, nil, H.Fond, H.FondTransparence, { Name = "Fond" })
	Kit.contour(fond, H.Noir, H.Contour + 3)
	local interieur = Kit.fond(corps, nil, nil, H.EteintFond, 0, { Name = "Interieur", ZIndex = 2 })
	Kit.degrade(interieur, 90, ColorSequence.new(BLANC, Color3.new(0.72, 0.68, 0.8)))
	-- Une bande claire en biais, comme un reflet de métal.
	local bande = Kit.cadre(interieur, nil, nil, { Name = "Coupe", ClipsDescendants = true })
	Kit.fond(bande, UDim2.fromScale(0.3, 0.3), UDim2.fromScale(1.6, 0.34), BLANC, 0.84, { AnchorPoint = V2(0.5, 0.5), Rotation = -38 })
	local filet = Kit.contour(interieur, H.Eteint, 3)
	-- Le voile de recharge : deux moitiés qui se retirent en tournant.
	local voile = Kit.cadre(corps, nil, nil, { Name = "Voile", ZIndex = 4, Visible = false })
	local demis = {}
	for i = 0, 1 do
		local coupe = Kit.cadre(voile, UDim2.fromScale(0.5 * (1 - i), 0), UDim2.fromScale(0.5, 1), { ClipsDescendants = true, Name = if i == 0 then "Droite" else "Gauche" })
		local f = Kit.fond(coupe, UDim2.fromScale(i - 1, 0), UDim2.fromScale(2, 1), H.Noir, 0)
		demis[i + 1] = Kit.degrade(f, 0, nil, step(0.28, 1))
	end
	local grand = Kit.texte(corps, "", math.floor(taille * 0.34), { x = "c", dim = UDim2.fromScale(1, 1), z = 6 })
	local cadenas = Kit.icone(corps, "cadenas", taille * 0.46, nil, nil, UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
	cadenas.ZIndex, cadenas.Visible, cadenas.Name = 6, false, "Cadenas"
	local petit = Kit.texte(corps, "", 19, { x = "d", y = "b", pos = D(1, -4, 1, -1), ancre = V2(1, 1), dim = D2(taille, 24), z = 6 })
	local mot = Kit.texte(corps, texte, 13, { x = "c", pos = D(0.5, 0, 1, 1), ancre = V2(0.5, 0.5), dim = D2(taille + 44, 18), z = 7 })
	mot.Name = "Nom"
	local touche = Kit.touche(corps, "?", { pos = UDim2.fromScale(0.5, 0), ancre = V2(0.5, 0.5), h = 25, taille = 16, z = 7 })
	local eclairs = {}
	return { numero = 0, lettre = nil :: string?, o = o, corps = corps, zoom = zoom, interieur = interieur, filet = filet, image = nil, voile = voile, demis = demis, grand = grand, petit = petit, cadenas = cadenas, touche = touche, nom = mot, taille = taille, action = action, etat = "", part = -1, secoue = 0, eclairs = eclairs, pouls = 0 }
end
local function mettreImage(c: Case, faire: (any) -> any)
	if c.image then
		c.image:Destroy()
	end
	c.image = faire(c.corps)
	c.image.ZIndex = 3
end
-- Le voile qui tourne : `part` est ce qui reste à attendre, de 1 à 0.
local function tourner(c: Case, part: number)
	part = math.clamp(part, 0, 1)
	if math.abs(part - c.part) < 0.002 then
		return
	end
	c.part = part
	local a = 360 * (1 - part)
	c.demis[1].Rotation, c.demis[2].Rotation = math.clamp(a, 0, 180), math.clamp(a, 180, 360)
end
local COULEURS = { pret = H.Pret, actif = H.Actif, recharge = H.Eteint, energie = H.Eteint, bloque = H.Noir:Lerp(H.Eteint, 0.5) } :: { [string]: Color3 }
local FONDS = { pret = H.PretFond, actif = H.ActifFond } :: { [string]: Color3 }
local function etat(c: Case, nom: string, sansBruit: boolean?)
	if c.etat == nom then
		return
	end
	local avant = c.etat
	c.etat = nom
	local pret = nom == "pret" or nom == "actif"
	c.filet.Color = COULEURS[nom]
	c.interieur.BackgroundColor3 = FONDS[nom] or H.EteintFond
	c.voile.Visible = nom == "recharge"
	c.cadenas.Visible = nom == "bloque"
	if c.image then
		if c.image:IsA("ImageLabel") then
			c.image.ImageColor3 = if pret then BLANC elseif nom == "bloque" then Color3.fromRGB(58, 52, 84) else Color3.fromRGB(150, 146, 170)
		else
			Kit.colorer(c.image, if pret then BLANC else Color3.fromRGB(150, 146, 170))
		end
	end
	c.nom.TextColor3 = if pret then BLANC else Color3.fromRGB(196, 190, 220)
	for _, e in c.eclairs do
		e.Visible = false
	end
	if nom == "pret" and avant ~= "" and avant ~= "actif" and not sansBruit then
		Sons.jouer("atout_pret")
		c.zoom.Scale = 1.2
		Kit.anime(c.zoom, { Scale = 1 }, 0.28, Enum.EasingStyle.Back)
	end
end
-- La case s'enfonce un peu puis revient ; un refus la fait trembler.
local function enfoncer(c: Case)
	c.zoom.Scale = 0.86
	Kit.anime(c.zoom, { Scale = 1 }, 0.22, Enum.EasingStyle.Back)
end

-------------------------------------------------------------- Les cases du soldat
local rangee: any
local soldat: any
local titan: any
local cases: { [string]: Case } = {}
local cinq: { Case } = {} -- les cinq cases du titan
local largeur = 0
Atouts.tactile = false
-- Le modèle porté par ce titan : son skin, ou lui-même.
function Atouts.style(titan_: string): string
	local p = Contexte.profil
	local id = p and p.equipe and Butin.skinTitan(p.equipe, titan_)
	local o = id and Butin.Objets[id]
	return if o and o.modele then o.modele else titan_
end
-- L'icône de la case du milieu est le titan du joueur, avec son skin.
local portraitActuel = ""
local function portrait(serum: string?)
	local c = cases.titan
	local nom = if serum then "portrait_" .. Atouts.style(serum) else "titan"
	if nom == portraitActuel then
		return
	end
	portraitActuel = nom
	mettreImage(c, function(o: any): any
		if not serum then
			return Kit.icone(o, "titan", c.taille * 0.86, nil, nil, UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
		end
		local im = Kit.neuf("ImageLabel", o, { Name = "Portrait", BackgroundTransparency = 1, Size = D(1, -4, 1, -4), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = V2(0.5, 0.5) })
		Images.mettre(im, nom)
		return im
	end)
	c.etat = "" -- la nouvelle image prend la couleur de l'état
end
function Atouts.peindre()
	local a, p = Contexte.armes, Contexte.profil
	local serum = p and p.serum
	portrait(serum)
	if cases.titan then
		local c = cases.titan
		if not serum then
			etat(c, "bloque")
			c.grand.Text = ""
		else
			tourner(c, 1 - a.jauge)
			etat(c, if a.jauge >= 0.999 then "pret" else "recharge")
			-- La transformation se recharge en tranchant des nuques, pas avec le temps.
			c.grand.Text = if a.jauge >= 0.999 then "" else `{math.floor(a.jauge * CF.JaugeNuques + 0.01)}/{CF.JaugeNuques}`
			c.nom.Text = if a.jauge >= 0.999 then "TITAN" else "NUQUES"
		end
	end
	if cases.lames then
		etat(cases.lames, if a.arme ~= "lances" then "actif" elseif a.lame <= 0 and a.paires <= 0 then "bloque" else "pret", true)
		cases.lames.petit.Text = if a.paires > 0 then "x" .. a.paires else ""
	end
	if cases.lances then
		local n = a.lances + (if a.G then 1 else 0) + (if a.D then 1 else 0)
		etat(cases.lances, if n <= 0 then "bloque" elseif a.arme == "lances" then "actif" else "pret", true)
		cases.lances.petit.Text = if n > 0 then "x" .. n else ""
	end
end

-- Petits éclairs jaune doré autour de la transformation prête.
local hasard = Random.new()
local prochain = 0
local function eclairs(c: Case)
	if #c.eclairs == 0 then
		for i = 1, 8 do
			c.eclairs[i] = Kit.neuf("Path2D", c.corps, { Name = "Eclair", Color3 = if i <= 4 then H.Noir else H.Eclair, Thickness = if i <= 4 then 6 else 3, ZIndex = if i <= 4 then 4 else 5 })
		end
	end
	for i = 1, 4 do
		-- Un zigzag le long d'un côté, tiré au hasard.
		local cote = hasard:NextInteger(0, 3)
		local x = hasard:NextNumber(-0.02, 0.6)
		local pts = {}
		for k = 0, 4 do
			local u, v = x + k * 0.11, (if k % 2 == 0 then -0.05 else -0.17) + hasard:NextNumber(-0.04, 0.04)
			local px, py = u, v
			if cote == 1 then
				px, py = 1 - v, u
			elseif cote == 2 then
				px, py = 1 - u, 1 - v
			elseif cote == 3 then
				px, py = v, 1 - u
			end
			table.insert(pts, Path2DControlPoint.new(UDim2.fromScale(px, py)))
		end
		for _, e in { c.eclairs[i], c.eclairs[i + 4] } do
			e:SetControlPoints(pts)
			e.Visible = true
		end
	end
end

-------------------------------------------------------------- Les capacités du titan
local ACTIONS = { "", "cableG", "cableD", "recharger", "finir" }
-- Range les capacités de ce titan dans les cases 2, 3 et 4. `ordre` : leurs lettres (voir Commun/Capacites).
function Atouts.habiller(id: string, ordre: { string })
	mettreImage(cinq[1], function(o: any): any
		local im = Kit.neuf("ImageLabel", o, { Name = "Portrait", BackgroundTransparency = 1, Size = D(1, -4, 1, -4), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = V2(0.5, 0.5) })
		Images.mettre(im, "portrait_" .. Atouts.style(id))
		return im
	end)
	cinq[1].etat, cinq[5].etat = "", ""
	for i, l in ordre do
		local c = cinq[i + 1]
		c.lettre = l
		local k = CF.Capacites[id][l]
		mettreImage(c, function(o: any): any
			return Kit.icone(o, k.icone, c.taille * 0.6, BLANC, nil, UDim2.fromScale(0.5, 0.47), V2(0.5, 0.5))
		end)
		c.nom.Text = Kit.maj(Noms.Titans[id][l])
		c.petit.Text = tostring(k.cout)
		c.etat = ""
	end
end
local function avancerTitan()
	local f = Contexte.forme
	local t = os.clock()
	-- 1 : il est déjà en titan ; le chiffre est le temps qui lui reste.
	local un, dernier = cinq[1], cinq[5]
	etat(un, "actif")
	local secondes = tostring(math.max(0, math.ceil(f.fin - t)))
	if un.grand.Text ~= secondes then
		un.grand.Text = secondes
		un.grand.TextColor3 = if f.fin - t < 10 then H.Danger else BLANC
	end
	-- 5 : se détransformer. Impossible au milieu d'une capacité.
	etat(dernier, if f.sort then "actif" elseif f.charge and f.charge.nom ~= "Forger" then "energie" else "pret", true)
	for i = 2, 4 do
		local c = cinq[i]
		local l = c.lettre
		if not l then
			continue
		end
		local k = CF.Capacites[f.id][l]
		local reste = f.attentes[l] - t
		local enCours = (k.icone == "diamant" and (f.durci or 0) > t) or (f.arme ~= nil and f.armeLettre == l)
		local nouveau = if reste > 0.4 then "recharge" elseif enCours then "actif" elseif f.energie < k.cout then "energie" else "pret"
		etat(c, nouveau)
		if nouveau == "recharge" then
			tourner(c, reste / k.attente)
			local s = tostring(math.ceil(reste))
			if c.grand.Text ~= s then
				c.grand.Text = s
			end
		elseif c.grand.Text ~= "" then
			c.grand.Text = ""
		end
		c.petit.TextColor3 = if nouveau == "energie" then H.Danger else H.Actif
	end
end

-------------------------------------------------------------- Ensemble
function Atouts.construire(ligne: any): any
	rangee = Kit.cadre(ligne, D(0.5, 0, 1, 0), D2(100, 100), { Name = "Atouts", AnchorPoint = V2(0.5, 1) })
	soldat = Kit.cadre(rangee, nil, nil, { Name = "Soldat" })
	titan = Kit.cadre(rangee, nil, nil, { Name = "Capacites", Visible = false })
	-- La rangée s'adapte au nombre d'atouts et reste centrée.
	local total = -H.Ecart
	for _, x in H.Atouts do
		total += (if x.grande then H.CaseTitan else H.Case) + H.Ecart
	end
	largeur = total
	local x = -total / 2
	for i, a in H.Atouts do
		local taille = if a.grande then H.CaseTitan else H.Case
		local c = creer(soldat, "Atout_" .. a.id, a.action, taille, a.nom)
		c.numero = i
		c.o.Position = D(0.5, x + taille / 2, 1, 0)
		x += taille + H.Ecart
		cases[a.id] = c
		if a.id ~= "titan" then
			mettreImage(c, function(o: any): any
				return Kit.icone(o, a.icone, taille * 0.8, nil, nil, UDim2.fromScale(0.5, 0.52), V2(0.5, 0.5))
			end)
		end
		-- Sur téléphone, la case est aussi le bouton : grande assez pour le pouce.
		c.o.InputBegan:Connect(function(i: InputObject)
			if i.UserInputType == Enum.UserInputType.Touch and Atouts.tactile then
				Entrees.appuyer(a.action)
			end
		end)
		c.o.InputEnded:Connect(function(i: InputObject)
			if i.UserInputType == Enum.UserInputType.Touch and Atouts.tactile then
				Entrees.relacher(a.action)
			end
		end)
	end
	for i, action in ACTIONS do
		local c = creer(titan, "Capacite" .. i, action, H.CaseCapacite, if i == 1 then "TITAN" elseif i == 5 then "SE DÉTRANSFORMER" else "")
		c.numero = i
		c.o.Position = D(0.5, (i - 3) * (H.CaseCapacite + H.EcartCapacite), 1, 0)
		cinq[i] = c
	end
	mettreImage(cinq[5], function(o: any): any
		return Kit.icone(o, "sortir", H.CaseCapacite * 0.66, BLANC, nil, UDim2.fromScale(0.5, 0.47), V2(0.5, 0.5))
	end)
	Contexte.sur("appui", function(action: string)
		local ici: { [any]: Case } = if Contexte.forme then cinq :: any else cases
		for _, c in ici do
			if c.action == action and Contexte.enJeu() and not Contexte.bloque then
				enfoncer(c)
			end
		end
	end)
	-- Capacité demandée trop tôt, ou sans assez d'énergie : la case tremble.
	Contexte.sur("refus", function(l: string)
		for _, c in cinq do
			if c.lettre == l then
				c.secoue = 1
			end
		end
	end)
	return rangee
end
function Atouts.largeur(): number
	return largeur
end
-- Passe des atouts du soldat aux capacités du titan.
function Atouts.montrer(enTitan: boolean)
	soldat.Visible, titan.Visible = not enTitan, enTitan and not Atouts.tactile
end
local horloge = 0
function Atouts.avancer(dt: number)
	horloge += dt
	local enTitan = Contexte.forme ~= nil
	if enTitan then
		avancerTitan()
	else
		local c = cases.titan
		if c and c.etat == "pret" and not Kit.calme() then
			c.filet.Color = H.Pret:Lerp(BLANC, 0.5 + 0.5 * math.sin(horloge * 5))
			if horloge > prochain then
				prochain = horloge + H.Rythme
				eclairs(c)
			end
		end
	end
	local ici: { [any]: Case } = if enTitan then cinq :: any else cases
	for _, c in ici do
		if c.secoue > 0 then
			c.secoue = math.max(0, c.secoue - dt * 3.5)
			c.corps.Rotation = if Kit.calme() then 0 else math.sin(horloge * 60) * 6 * c.secoue
		end
	end
end
function Atouts.lettres(tactile: boolean)
	Atouts.tactile = tactile
	for _, l in { cases, cinq } :: { any } do
		for _, c: Case in l do
			c.touche.Lettre.Text = tostring(c.numero) -- les cases portent leur numéro : 1, 2, 3, 4, 5
			c.touche.Visible = not tactile
			c.o.Active = tactile
		end
	end
end
return Atouts
