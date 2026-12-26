--!strict
-- L'onglet TITANS de l'inventaire. À gauche : les titans. Au milieu : les cinq touches de celui qu'on regarde, reliées par des flèches.
-- À droite : ce que fait la touche choisie, et les capacités qu'on peut y mettre.
-- 1 = se transformer et 5 = se détransformer sont les mêmes pour tous ; les cases 2, 3 et 4 se choisissent.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Noms = require(Vertige.Config.Noms)
local Formes = require(Vertige.Config.Formes)
local Butin = require(Vertige.Config.Boutique)
local Capacites = require(Vertige.Commun.Capacites)
local Reseau = require(Vertige.Commun.Reseau)
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local Images = require(script.Parent.Parent.Images)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Pouvoirs = {}

local TEXTE_UN = "Tu te mords la main, l'éclair tombe, et tu deviens ce titan. Il faut une jauge pleine : tranche des nuques pour la remplir."
local TEXTE_CINQ = "Ton titan s'accroupit, la vapeur sort de sa nuque, et tu sors. Tu gardes ta vie de soldat."

type Rang = { b: Kit.Bouton, icone: any, nom: TextLabel, sous: TextLabel }

function Pouvoirs.construire(parent: Frame): any
	local titan = "assaillant"
	local case = 2 -- la touche regardée, de 1 à 5
	local ouverte = false

	-- À gauche : un bouton par titan.
	local liste = Kit.defile(parent, D2(0, 0), D(0, 232, 1, 0))
	liste.Name = "Titans"
	Kit.marges(liste, 6, 6)
	local pile = Kit.liste(liste, "y", 10)
	local titans: { [string]: { b: Kit.Bouton, cadenas: any, etat: TextLabel } } = {}

	-- Au milieu : la chaîne des cinq touches.
	local milieu = Kit.carte(parent, D2(246, 4), D(1, -246 - 384, 1, -8), C.Fond, { rayon = 22, motif = true, props = { Name = "Chaine" } })
	local chaine = Kit.defile(milieu, D2(8, 8), D(1, -16, 1, -16))
	chaine.Name = "Cases"
	chaine.ZIndex = 2
	Kit.marges(chaine, 10, 4)
	Kit.liste(chaine, "y", 0, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
	local rangs: { Rang } = {}
	local fleches: { any } = {}

	-- À droite : la touche choisie en grand.
	local fiche = Kit.carte(parent, D(1, -4, 0, 4), D(0, 366, 1, -8), C.Fond, { rayon = 22, motif = true, props = { AnchorPoint = V2(1, 0), Name = "Fiche", ClipsDescendants = true } })
	local contenu = Kit.defile(fiche, D2(8, 8), D(1, -16, 1, -92))
	contenu.Name = "Contenu"
	contenu.ZIndex = 2
	Kit.liste(contenu, "y", 10, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
	Kit.marges(contenu, 4, 4)
	local equiper = Kit.bouton(fiche, { nom = "EquiperTitan", texte = "ÉQUIPER", style = "vert", taille = 22, rayon = 16, relief = 7, pos = D(0.5, 0, 1, -12), ancre = V2(0.5, 1), dim = D(1, -24, 0, 56), action = function()
		Reseau.Demande:FireServer("serum", titan)
	end })
	equiper.o.ZIndex = 3

	local peindre: () -> ()
	-- Met la capacité `lettre` dans la case regardée. Si elle était ailleurs, les deux échangent leur place.
	local function poser(lettre: string)
		local p = Contexte.profil
		if not p then
			return
		end
		local o = Capacites.ordre(titan, p.capacites[titan])
		local ici, la = case - 1, table.find(o, lettre)
		if o[ici] == lettre then
			return
		end
		if la then
			o[la] = o[ici]
		end
		o[ici] = lettre
		Reseau.Demande:FireServer("capacites", titan, table.concat(o))
	end

	-- La capacité rangée dans une case, ou nil pour les cases 1 et 5.
	local function lettreDe(n: number): string?
		local p = Contexte.profil
		return Capacites.ordre(titan, p and p.capacites[titan])[n - 1]
	end

	local function fichier()
		Kit.vider(contenu)
		local compact = Kit.compact
		local lettre = lettreDe(case)
		local k = if lettre then Formes.Capacites[titan][lettre] else nil
		local tete = Kit.cadre(contenu, nil, D(1, 0, 0, if compact then 62 else 96), { LayoutOrder = 1, Name = "Tete" })
		local h = if compact then 58 else 88
		local rond = Kit.fond(tete, D2(2, 2), D2(h, h), C.Contour, 0.2)
		Kit.coins(rond, 18)
		Kit.bord(rond, C.Or, 3.5, 0)
		if case == 1 then
			local im = Kit.neuf("ImageLabel", rond, { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
			Images.mettre(im, "portrait_" .. titan)
		else
			Kit.icone(rond, if k then k.icone else "sortir", h * 0.72, nil, nil, UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
		end
		local nom = if case == 1 then "SE TRANSFORMER" elseif case == 5 then "SE DÉTRANSFORMER" else Kit.maj(Noms.Titans[titan][lettre :: string])
		Kit.texte(tete, nom, if compact then 20 else 25, { plis = true, y = "c", pos = D2(h + 14, 0), dim = D(1, -h - 16, 0, h * 0.62) }).Name = "Titre"
		Kit.touche(tete, `Touche {case}`, { pos = D2(h + 14, h * 0.66), h = if compact then 22 else 28, taille = if compact then 15 else 18 })
		local texte = if case == 1 then TEXTE_UN elseif case == 5 then TEXTE_CINQ else Noms.Capacites[titan][lettre :: string]
		local note = Kit.texte(contenu, texte, if compact then 16 else 19, { plis = true, y = "h", ordre = 2, dim = D(1, 0, 0, 0) })
		note.AutomaticSize = Enum.AutomaticSize.Y
		if not k then
			local pareil = Kit.texte(contenu, "Cette touche est la même pour tous les titans.", if compact then 15 else 17, { plis = true, y = "h", ordre = 3, couleur = C.OrClair, dim = D(1, 0, 0, 0) })
			pareil.AutomaticSize = Enum.AutomaticSize.Y
			return
		end
		if not compact then -- (sur téléphone, le prix est déjà écrit dans la chaîne)
			local prix = Kit.cadre(contenu, nil, D(1, 0, 0, 34), { LayoutOrder = 3, Name = "Prix" })
			Kit.liste(prix, "x", 10)
			for i, x in { { "energie", `{k.cout} d'énergie` }, { "temps", `{k.attente} s d'attente` } } do
				local c = Kit.creux(prix, nil, D(0.5, -5, 1, 0), { LayoutOrder = i })
				Kit.icone(c, x[1], 26, nil, nil, D(0, 6, 0.5, 0), V2(0, 0.5))
				Kit.texte(c, x[2], 16, { pos = D2(36, 0), dim = D(1, -40, 1, 0), coupe = true })
			end
		end
		Kit.texte(contenu, `METTRE SUR LA TOUCHE {case}`, if compact then 16 else 18, { ordre = 4, x = "c", couleur = C.OrClair, dim = D(1, 0, 0, 26) })
		-- Les quatre capacités de ce titan : celle qui est déjà là est entourée, les autres disent où elles sont.
		local o = Capacites.ordre(titan, Contexte.profil and Contexte.profil.capacites[titan])
		local cases = Kit.cadre(contenu, nil, D(1, 0, 0, if compact then 112 else 146), { LayoutOrder = 5, Name = "Choix" })
		Kit.neuf("UIGridLayout", cases, { CellSize = D(0.5, -5, 0, if compact then 50 else 66), CellPadding = D2(10, 12), SortOrder = Enum.SortOrder.LayoutOrder })
		for i, l in Capacites.Lettres do
			local x = Formes.Capacites[titan][l]
			local ou = table.find(o, l)
			local t = if compact then 30 else 38
			local b = Kit.bouton(cases, { nom = "Mettre_" .. l, style = "sombre", rayon = 14, relief = 5, ordre = i, action = function()
				poser(l)
			end })
			Kit.icone(b.plaque, x.icone, t, nil, nil, D(0, 7, 0.5, 0), V2(0, 0.5))
			Kit.texte(b.plaque, Noms.Titans[titan][l], if compact then 13 else 16, { plis = true, y = "c", pos = D(0, t + 13, 0, 3), dim = D(1, -t - 17, 0.62, 0), z = 3 })
			Kit.texte(b.plaque, if ou then `Touche {ou + 1}` else "En réserve", if compact then 12 else 14, { couleur = if ou then C.TexteDoux else C.OrClair, pos = D(0, t + 13, 0.62, 0), dim = D(1, -t - 17, 0.32, 0), z = 3 })
			b.choisir(l == lettre)
		end
	end

	function peindre()
		local p = Contexte.profil
		if not p then
			return
		end
		for id, x in titans do
			local a = p.serums[id] ~= nil
			x.cadenas.Visible = not a
			x.etat.Text = if p.serum == id then "ÉQUIPÉ" elseif a then `{p.serums[id]} sérum{if p.serums[id] > 1 then "s" else ""}` else "À GAGNER"
			x.etat.TextColor3 = if p.serum == id then C.VertClair elseif a then C.OrClair else C.TexteDoux
			x.b.choisir(id == titan)
		end
		local o = Capacites.ordre(titan, p.capacites[titan])
		for i, r in rangs do
			r.b.choisir(i == case)
			local l = o[i - 1]
			if l then
				local k = Formes.Capacites[titan][l]
				Kit.vider(r.icone)
				Kit.icone(r.icone, k.icone, r.icone.Size.X.Offset * 0.78, nil, nil, UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
				r.nom.Text = Noms.Titans[titan][l]
				r.sous.Text = `{k.cout} d'énergie`
			elseif i == 1 then
				Kit.vider(r.icone)
				local im = Kit.neuf("ImageLabel", r.icone, { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
				Images.mettre(im, "portrait_" .. titan)
				r.sous.Text = Noms.Titans[titan].nom
			end
		end
		local a, porte = p.serums[titan] ~= nil, p.serum == titan
		equiper.activer(a and not porte)
		equiper.nommer(if porte then "TITAN ÉQUIPÉ" elseif a then "ÉQUIPER CE TITAN" else "À GAGNER EN MISSION")
		fichier()
	end

	for i, id in Formes.Ordre do
		local c = Butin.Couleurs[Formes.Formes[id].rarete]
		local b = Kit.bouton(liste, { nom = "Titan_" .. id, couleurs = { c:Lerp(C.Contour, 0.25), c:Lerp(Kit.BLANC, 0.15), c:Lerp(C.Contour, 0.6) }, rayon = 16, relief = 5, ordre = i, dim = D(1, -4, 0, 76), action = function()
			titan = id
			peindre()
		end })
		local im = Kit.neuf("ImageLabel", b.plaque, { Name = "Portrait", BackgroundTransparency = 1, Position = D(0, 6, 0.5, 0), AnchorPoint = V2(0, 0.5), Size = D2(64, 64), ZIndex = 3 })
		Images.mettre(im, "portrait_" .. id)
		-- « Titan Marteau d'armes » : le mot « Titan » est déjà le nom de l'onglet.
		local nom = Kit.texte(b.plaque, (string.gsub(Noms.Titans[id].nom, "^Titan ", "")), 20, { plis = true, y = "c", pos = D(0, 78, 0, 4), dim = D(1, -84, 0.6, 0), z = 3 })
		nom.Name = "Nom"
		local etat = Kit.texte(b.plaque, "", 15, { pos = D(0, 78, 0.6, 0), dim = D(1, -84, 0.32, 0), z = 3 })
		etat.Name = "Etat"
		titans[id] = { b = b, etat = etat, cadenas = Kit.icone(b.corps, "cadenas", 30, nil, nil, D(1, -2, 0, 0), V2(1, 0)) }
	end
	for i = 1, 5 do
		local fixe = i == 1 or i == 5
		local b = Kit.bouton(chaine, { nom = "Case" .. i, style = if fixe then "or_" else "bleu", rayon = 18, relief = 6, ordre = i * 2, dim = D(1, -16, 0, 70), action = function()
			case = i
			peindre()
		end })
		local icone = Kit.fond(b.plaque, D(0, 58, 0.5, 0), D2(54, 54), C.Contour, 0.45, { AnchorPoint = V2(0, 0.5), Name = "Icone", ZIndex = 3 })
		Kit.coins(icone, 13)
		local touche = Kit.touche(b.plaque, tostring(i), { pos = D(0, 12, 0.5, 0), ancre = V2(0, 0.5), h = 36, taille = 22, z = 3 })
		touche.Name = "Numero"
		local nom = Kit.texte(b.plaque, if i == 1 then "Se transformer" elseif i == 5 then "Se détransformer" else "", 23, { coupe = true, pos = D(0, 124, 0, 8), dim = D(1, -134, 0.5, 0), z = 3 })
		nom.Name = "Nom"
		local sous = Kit.texte(b.plaque, if i == 5 then "Accroupi, dans la vapeur" else "", 16, { coupe = true, couleur = Kit.BLANC, pos = D(0, 124, 0.52, 0), dim = D(1, -134, 0.34, 0), z = 3 })
		if i == 5 then
			Kit.icone(icone, "sortir", 42, nil, nil, UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
		end
		rangs[i] = { b = b, icone = icone, nom = nom, sous = sous }
		-- La flèche vers la case suivante.
		if i < 5 then
			local f = Kit.cadre(chaine, nil, D2(40, 26), { LayoutOrder = i * 2 + 1, Name = "Fleche" })
			local ic = Kit.icone(f, "fleche", 34, C.OrClair, 7, UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
			ic.Rotation = 90
			fleches[i] = f
		end
	end

	Kit.selonEcran(function()
		local compact = Kit.compact
		local g, d = if compact then 168 else 232, if compact then 288 else 366
		liste.Size = D(0, g, 1, 0)
		milieu.Position, milieu.Size = D2(g + 14, 4), D(1, -g - d - 32, 1, -8)
		fiche.Size = D(0, d, 1, -8)
		contenu.Size = D(1, -16, 1, if compact then -70 else -92)
		equiper.o.Size = D(1, -24, 0, if compact then 44 else 56)
		equiper.o.Position = D(0.5, 0, 1, if compact then -8 else -12)
		pile.Padding = UDim.new(0, if compact then 7 else 9)
		for _, x in titans do
			x.b.o.Size = D(1, -4, 0, if compact then 58 else 69)
			local place = if compact then 54 else 78
			local im = x.b.plaque:FindFirstChild("Portrait") :: any
			im.Size = if compact then D2(46, 46) else D2(58, 58)
			for _, n in { "Nom", "Etat" } do
				local t = x.b.plaque:FindFirstChild(n) :: any
				if t then
					t.Position, t.Size = D(0, place, t.Position.Y.Scale, t.Position.Y.Offset), D(1, -place - 6, t.Size.Y.Scale, 0)
				end
			end
			(x.b.plaque:FindFirstChild("Nom") :: any).TextSize = if compact then 16 else 20
		end
		for i, r in rangs do
			r.b.o.Size = D(1, -16, 0, if compact then 54 else 70)
			local t = if compact then 42 else 52
			r.icone.Size = D2(t, t)
			r.nom.TextSize, r.sous.TextSize = if compact then 18 else 23, if compact then 13 else 16
			r.nom.Position, r.sous.Position = D(0, 70 + t, 0, if compact then 4 else 8), D(0, 70 + t, 0.52, 0)
		end
		for _, f in fleches do
			f.Size = D2(40, if compact then 17 else 21)
		end
		peindre()
	end)
	Contexte.sur("profil", function()
		if ouverte then
			peindre()
		end
	end)
	return {
		ouvrir = function()
			ouverte = true
			local p = Contexte.profil
			-- On arrive sur le titan équipé.
			if p and p.serum and Formes.Capacites[p.serum] then
				titan = p.serum
			end
			peindre()
			Kit.cascade(liste)
		end,
		fermer = function()
			ouverte = false
		end,
		premier = function(): GuiObject?
			return titans[titan].b.o
		end,
		choisir = function(id: string, n: number)
			titan, case = id, n
			peindre()
		end,
	}
end

return Pouvoirs
