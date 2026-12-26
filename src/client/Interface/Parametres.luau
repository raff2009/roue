--!strict
-- Les réglages, en trois onglets : le son, le confort (souris, flashs, image) et la liste des touches.
local UserInputService = game:GetService("UserInputService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Reseau = require(Vertige.Commun.Reseau)
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local Entrees = require(script.Parent.Parent.Entrees)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Parametres = {}

-- Curseur : une grosse bille sur un rail. valeur : de `min` à `max`. `change(valeur, fini)` est appelé pendant puis à la fin du geste.
-- icone : dessine une grande ligne sur une carte ; sans icône, une petite ligne simple (le panneau de Studio).
function Parametres.curseur(parent: Instance, o: { nom: string, ordre: number, min: number, max: number, valeur: number, haut: number?, icone: string?, dire: (number) -> string, change: (number, boolean) -> () }): (number) -> ()
	local gros = o.icone ~= nil
	local h = o.haut or 40
	local l: any = if gros then Kit.carte(parent, nil, D(1, -12, 0, h), C.Fond, { rayon = 17, contour = 3.6, props = { LayoutOrder = o.ordre, Name = o.nom } }) else Kit.cadre(parent, nil, D(1, -8, 0, h), { LayoutOrder = o.ordre, Name = o.nom })
	if gros then
		Kit.icone(l, o.icone :: string, h - 12, nil, nil, D(0, 10, 0.5, 0), V2(0, 0.5))
	end
	local debut = if gros then h + 8 else 0
	Kit.texte(l, o.nom, if gros then 22 else 16, { pos = D2(debut, 0), dim = D(0.42, -debut - 6, 1, 0), coupe = true })
	local valeur = Kit.texte(l, "", if gros then 24 else 16, { x = "d", pos = D(1, if gros then -16 else 0, 0, 0), ancre = V2(1, 0), dim = D(0, if gros then 78 else 58, 1, 0) })
	local rail = Kit.neuf("TextButton", l, { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = D(0.42, if gros then 12 else 0, 0, 0), Size = D(0.58, if gros then -124 else -70, 1, 0), Name = "Rail" })
	local ligne = Kit.fond(rail, UDim2.fromScale(0, 0.5), D(1, 0, 0, if gros then 20 else 10), C.Creux, 0, { AnchorPoint = V2(0, 0.5) })
	Kit.coins(ligne, 10)
	Kit.bord(ligne, C.Contour, if gros then 3.4 else 2, 0)
	local plein = Kit.fond(ligne, nil, UDim2.fromScale(0, 1), C.Vert, 0)
	Kit.coins(plein, 10)
	Kit.degrade(plein, 90, ColorSequence.new(Kit.BLANC, Color3.new(0.8, 0.84, 0.8)))
	local cote = if gros then 38 else 20
	local bille = Kit.fond(ligne, UDim2.fromScale(0, 0.5), D2(cote, cote), Kit.BLANC, 0, { AnchorPoint = V2(0.5, 0.5), ZIndex = 3 })
	Kit.coins(bille, 20)
	Kit.bord(bille, C.Contour, if gros then 3.4 else 2, 0)
	local v = o.valeur
	local function peindre()
		local p = math.clamp((v - o.min) / (o.max - o.min), 0, 1)
		plein.Size, bille.Position = UDim2.fromScale(p, 1), UDim2.fromScale(p, 0.5)
		valeur.Text = o.dire(v)
	end
	local function mettre(x: number, fini: boolean)
		v = math.clamp(x, o.min, o.max)
		peindre()
		o.change(v, fini)
	end
	local tient: InputObject? = nil
	local function viser(i: InputObject)
		mettre(o.min + (o.max - o.min) * math.clamp((i.Position.X - ligne.AbsolutePosition.X) / math.max(1, ligne.AbsoluteSize.X), 0, 1), false)
	end
	rail.InputBegan:Connect(function(i: InputObject)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			tient = i
			viser(i)
		elseif i.KeyCode == Enum.KeyCode.DPadLeft or i.KeyCode == Enum.KeyCode.DPadRight then
			-- À la manette : gauche et droite changent la valeur.
			mettre(v + (o.max - o.min) * 0.05 * (if i.KeyCode == Enum.KeyCode.DPadRight then 1 else -1), true)
		end
	end)
	UserInputService.InputChanged:Connect(function(i: InputObject)
		if tient and (i == tient or i.UserInputType == Enum.UserInputType.MouseMovement) then
			viser(i)
		end
	end)
	UserInputService.InputEnded:Connect(function(i: InputObject)
		if tient and (i == tient or i.UserInputType == Enum.UserInputType.MouseButton1) then
			tient = nil
			mettre(v, true)
		end
	end)
	peindre()
	return function(x: number)
		if not tient then
			v = x
			peindre()
		end
	end
end

-- Interrupteur : une grande ligne, et un gros bouton rond qui glisse. Vert = oui.
local function interrupteur(parent: Instance, icone: string, nom: string, aide: string, ordre: number, change: (boolean) -> ()): (boolean) -> ()
	local b = Kit.bouton(parent, { nom = nom, couleurs = { C.Fond, C.FondClair, C.Fond:Lerp(C.Contour, 0.45) }, rayon = 17, relief = 5, contour = 3.6, grossir = 1.01, dim = D(1, -12, 0, 72), ordre = ordre })
	local l = b.plaque
	Kit.icone(l, icone, 56, nil, nil, D(0, 10, 0.5, 0), V2(0, 0.5)).ZIndex = 2
	Kit.texte(l, nom, 22, { pos = D2(78, 7), dim = D(1, -190, 0, 29), coupe = true, z = 2 })
	Kit.texte(l, aide, 16, { couleur = C.TexteDoux, pos = D2(78, 36), dim = D(1, -190, 0, 22), coupe = true, z = 2 })
	local f = Kit.fond(l, D(1, -16, 0.5, 0), D2(84, 42), C.Eteint, 0, { AnchorPoint = V2(1, 0.5), Name = "Bascule", ZIndex = 2 })
	Kit.coins(f, 21)
	Kit.bord(f, C.Contour, 3.6, 0)
	local bille = Kit.fond(f, D(0, 5, 0.5, 0), D2(32, 32), Kit.BLANC, 0, { AnchorPoint = V2(0, 0.5) })
	Kit.coins(bille, 16)
	Kit.bord(bille, C.Contour, 3, 0)
	local etat = false
	local function mettre(v: boolean)
		etat = v
		Kit.anime(bille, { Position = D(0, if v then 47 else 5, 0.5, 0) })
		Kit.anime(f, { BackgroundColor3 = if v then C.Vert else C.Eteint })
	end
	b.o.Activated:Connect(function()
		mettre(not etat)
		change(etat)
	end)
	return mettre
end

local TOUCHES: { { any } } = {
	{ "Se déplacer", { "avant", "gauche", "arriere", "droite" } }, { "Courir", { "course" } }, { "Bloquer ou libérer la souris", { "souris" } }, { "Câble gauche, vers le viseur (maintenir)", { "cableG" } }, { "Câble droit, vers le viseur (maintenir)", { "cableD" } },
	{ "Se diriger en vol", { "avant", "gauche", "arriere", "droite" } }, { "Sauter, puis gaz (maintenir)", { "espace" } }, { "Double saut, très haut", { "espace", "espace" } }, { "Grand saut : le plus haut, on flotte", { "bond", "bond" } },
	{ "Prendre les lames", { "lames" } }, { "Prendre les lances", { "lances" } }, { "Lames : maintenir, puis relâcher", { "clicG" } }, { "Lances : tirer", { "clicG" } }, { "Recharger", { "recharger" } },
	{ "Se ravitailler (maintenir)", { "ravitailler" } }, { "Se transformer en titan", { "serum" } }, { "Menu", { "menu" } },
	{ "En titan : frapper", { "clicG" } }, { "En titan : se protéger (maintenir)", { "clicD" } }, { "En titan : ses trois capacités", { "case2", "case3", "case4" } },
	{ "En titan : courir", { "course" } }, { "En titan : se détransformer", { "finir" } },
}
local FIXES = { clicG = "Clic gauche", clicD = "Clic droit", case2 = "2", case3 = "3", case4 = "4" }

-- « Effets sonores » règle ces quatre sortes de sons d'un coup.
local EFFETS = { "sonDecor", "sonEquipement", "sonTitans", "sonInterface" }

-- Sert à l'accueil et dans le menu de la partie.
function Parametres.construire(parent: Frame): any
	local maj: { [string]: (any) -> () } = {}
	local function envoyer(cle: string, v: any)
		Contexte.options[cle] = v
		Contexte.dire("options")
		Reseau.Demande:FireServer("option", cle, v)
	end
	local pages: { [string]: ScrollingFrame } = {}
	local onglets: Kit.Onglets
	local function montrer(nom: string)
		onglets.choisir(nom)
		for n, z in pages do
			z.Visible = n == nom
		end
	end
	onglets = Kit.onglets(parent, D2(4, 0), D(1, -8, 0, 46), { { "son", "SON", "son", "sombre" }, { "confort", "CONFORT", "souris", "sombre" }, { "touches", "TOUCHES", "livre", "sombre" } }, montrer, 18)
	for _, n in { "son", "confort", "touches" } do
		local z = Kit.defile(parent, D2(0, 56), D(1, 0, 1, -56))
		z.Name = "Page_" .. n
		Kit.liste(z, "y", if n == "touches" then 6 else 9)
		Kit.marges(z, 5, 5)
		pages[n] = z
	end
	local function pourcent(v: number): string
		return `{math.floor(v * 100 + 0.5)} %`
	end
	local function curseur(z: Instance, cles: { string }, nom: string, icone: string, ordre: number, min: number, max: number, dire: (number) -> string)
		maj[cles[1]] = Parametres.curseur(z, { nom = nom, icone = icone, haut = 64, ordre = ordre, min = min, max = max, valeur = Contexte.options[cles[1]], dire = dire, change = function(v: number, fini: boolean)
			v = math.floor(v * 100 + 0.5) / 100
			for _, cle in cles do
				Contexte.options[cle] = v
			end
			Contexte.dire("options")
			if fini then
				for _, cle in cles do
					envoyer(cle, v)
				end
			end
		end }) :: any
	end
	-- Le son : trois gros réglages, puis le détail des effets.
	curseur(pages.son, { "volume" }, "Volume général", "son", 1, 0, 1, pourcent)
	curseur(pages.son, { "musique" }, "Musique", "musique", 2, 0, 1, pourcent)
	local relireEffets: (number) -> ()
	relireEffets = Parametres.curseur(pages.son, { nom = "Effets sonores", icone = "eclair", haut = 64, ordre = 3, min = 0, max = 1, valeur = 1, dire = pourcent, change = function(v: number, fini: boolean)
		v = math.floor(v * 100 + 0.5) / 100
		for _, cle in EFFETS do
			Contexte.options[cle] = v
		end
		Contexte.dire("options")
		if fini then
			for _, cle in EFFETS do
				envoyer(cle, v)
			end
		end
	end })
	Kit.texte(pages.son, "EN DÉTAIL", 22, { dim = D(1, -12, 0, 34), ordre = 4 })
	for i, x in { { "sonTitans", "Titans", "crane" }, { "sonEquipement", "Équipement", "equipement" }, { "sonDecor", "Décor", "missions" }, { "sonInterface", "Menus", "info" } } do
		curseur(pages.son, { x[1] }, x[2], x[3], 4 + i, 0, 1, pourcent)
	end
	-- Le confort.
	curseur(pages.confort, { "sensibilite" }, "Sensibilité de la souris", "souris", 1, 0.2, 3, function(v: number): string
		return (string.gsub(string.format("%.2f", v), "%.", ","))
	end)
	for i, x in {
		{ "flashs", "eclair", "Réduire les flashs et les tremblements", "Moins d'éclairs, la caméra bouge moins" },
		{ "inverser", "actualiser", "Inverser la caméra", "Monter la souris fait descendre la vue" },
		{ "sousTitres", "messages", "Sous-titres des sons", "Écrit les cris et les explosions, et de quel côté" },
	} do
		maj[x[1]] = interrupteur(pages.confort, x[2], x[3], x[4], 1 + i, function(v: boolean)
			envoyer(x[1], v)
		end)
	end
	-- La qualité d'image : quatre boutons.
	local q = Kit.carte(pages.confort, nil, D(1, -12, 0, 72), C.Fond, { rayon = 17, contour = 3.6, props = { LayoutOrder = 10, Name = "Qualite" } })
	Kit.icone(q, "etoile", 54, nil, nil, D(0, 10, 0.5, 0), V2(0, 0.5))
	Kit.texte(q, "Qualité d'image", 22, { pos = D2(78, 0), dim = D(0.34, -78, 1, 0), coupe = true })
	local boutons: { [string]: Kit.Bouton } = {}
	for i, x in { { "auto", "AUTO" }, { "basse", "BASSE" }, { "moyenne", "MOYENNE" }, { "haute", "HAUTE" } } do
		boutons[x[1]] = Kit.bouton(q, { nom = x[1], texte = x[2], taille = 17, marge = 2, rayon = 13, relief = 5, pos = D(0.34 + (i - 1) * 0.163, 0, 0.5, 1), ancre = V2(0, 0.5), dim = D(0.163, -9, 0, 48), action = function()
			envoyer("qualiteAuto", x[1] == "auto")
			if x[1] ~= "auto" then
				envoyer("qualite", x[1])
			end
			for n, b in boutons do
				b.choisir(n == x[1])
			end
		end })
	end
	maj.qualite = function(v: any)
		local choix = if Contexte.options.qualiteAuto ~= false then "auto" else v
		for n, b in boutons do
			b.choisir(n == choix)
		end
	end
	-- Les touches.
	for i, t in TOUCHES do
		local l = Kit.fond(pages.touches, nil, D(1, -12, 0, 40), if i % 2 == 0 then C.Fond else C.Fond:Lerp(C.Creux, 0.45), 0, { LayoutOrder = i, Name = "Ligne" })
		Kit.coins(l, 12)
		Kit.bord(l, C.Contour, 2.6, 0)
		Kit.texte(l, t[1], 19, { pos = D2(14, 0), dim = D(1, -210, 1, 0), coupe = true })
		local r = Kit.cadre(l, D(1, -8, 0, 0), UDim2.fromScale(0, 1), { AnchorPoint = V2(1, 0), AutomaticSize = Enum.AutomaticSize.X })
		Kit.liste(r, "x", 5)
		for k, a in t[2] do
			local lettre = FIXES[a] or Entrees.lettre(a)
			Kit.touche(r, if lettre == "" then "—" else lettre, { ordre = k, h = 28 })
		end
	end
	local function relire()
		for cle, f in maj do
			f(Contexte.options[cle])
		end
		local plus = 0
		for _, cle in EFFETS do
			plus = math.max(plus, Contexte.options[cle])
		end
		relireEffets(plus)
	end
	Contexte.sur("options", relire)
	relire()
	montrer("son")
	return {
		premier = function(): GuiObject?
			return onglets.boutons.son.o
		end,
	}
end

return Parametres
