--!strict
-- Les paramètres : son, souris, confort, qualité d'image, et la liste des commandes.
local UserInputService = game:GetService("UserInputService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Reseau = require(Vertige.Commun.Reseau)
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local Entrees = require(script.Parent.Parent.Entrees)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Parametres = {}

-- Curseur. valeur : de `min` à `max`. `change(valeur, fini)` est appelé pendant puis à la fin du geste.
function Parametres.curseur(parent: Instance, o: { nom: string, ordre: number, min: number, max: number, valeur: number, haut: number?, dire: (number) -> string, change: (number, boolean) -> () }): (number) -> ()
	local l = Kit.cadre(parent, nil, D(1, -8, 0, o.haut or 40), { LayoutOrder = o.ordre, Name = o.nom })
	Kit.texte(l, o.nom, 16, { dim = D(0.46, 0, 1, 0), coupe = true })
	local valeur = Kit.texte(l, "", 16, { titre = true, x = "d", pos = UDim2.fromScale(1, 0), ancre = V2(1, 0), dim = D(0, 58, 1, 0) })
	local rail = Kit.neuf("TextButton", l, { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = UDim2.fromScale(0.46, 0), Size = D(0.54, -70, 1, 0), Name = "Rail" })
	local ligne = Kit.fond(rail, UDim2.fromScale(0, 0.5), D(1, 0, 0, 6), Color3.fromRGB(46, 49, 56), 0, { AnchorPoint = V2(0, 0.5) })
	Kit.coins(ligne, 3)
	local plein = Kit.fond(ligne, nil, UDim2.fromScale(0, 1), C.Rouge, 0)
	Kit.coins(plein, 3)
	local bille = Kit.fond(ligne, UDim2.fromScale(0, 0.5), D2(18, 18), C.Texte, 0, { AnchorPoint = V2(0.5, 0.5) })
	Kit.coins(bille, 9)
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

local function interrupteur(parent: Instance, nom: string, aide: string, ordre: number, change: (boolean) -> ()): (boolean) -> ()
	local l = Kit.neuf("TextButton", parent, { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = D(1, -8, 0, 46), LayoutOrder = ordre, Name = nom })
	Kit.texte(l, nom, 16, { pos = D2(0, 3), dim = D(1, -70, 0, 21) })
	Kit.texte(l, aide, 13, { couleur = C.TexteDoux, pos = D2(0, 23), dim = D(1, -70, 0, 18), coupe = true })
	local f = Kit.fond(l, D(1, 0, 0.5, 0), D2(52, 26), C.FondClair, 0, { AnchorPoint = V2(1, 0.5) })
	Kit.coins(f, 13)
	local b = Kit.bord(f, C.Bord, 1.2, 0.2)
	local bille = Kit.fond(f, D2(4, 4), D2(18, 18), C.TexteDoux, 0)
	Kit.coins(bille, 9)
	local etat = false
	local function mettre(v: boolean)
		etat = v
		Kit.anime(bille, { Position = D2(if v then 30 else 4, 4), BackgroundColor3 = if v then C.Texte else C.TexteDoux })
		Kit.anime(f, { BackgroundColor3 = if v then C.Rouge else C.FondClair })
		b.Color = if v then C.RougeClair else C.Bord
	end
	l.Activated:Connect(function()
		mettre(not etat)
		change(etat)
	end)
	return mettre
end

local TOUCHES: { { any } } = {
	{ "Se déplacer", { "avant", "gauche", "arriere", "droite" } }, { "Courir", { "course" } }, { "Câble gauche, vers le viseur (maintenir)", { "cableG" } }, { "Câble droit, vers le viseur (maintenir)", { "cableD" } },
	{ "Se diriger en vol", { "avant", "gauche", "arriere", "droite" } }, { "Sauter, puis gaz (maintenir)", { "espace" } }, { "Double saut", { "espace", "espace" } }, { "Saut arrière", { "bond", "bond" } },
	{ "Prendre les lames", { "lames" } }, { "Prendre les lances", { "lances" } }, { "Lames : maintenir, puis relâcher", { "clicG" } }, { "Lances : tirer", { "clicG" } }, { "Recharger", { "recharger" } },
	{ "Se ravitailler (maintenir)", { "ravitailler" } }, { "Se transformer en titan", { "serum" } }, { "Menu", { "menu" } },
	{ "En titan : frapper", { "clicG" } }, { "En titan : se protéger (maintenir)", { "clicD" } }, { "En titan : capacités", { "cableG", "cableD", "recharger" } },
	{ "En titan : courir", { "course" } }, { "En titan : redevenir humain (maintenir)", { "serum" } },
}
local FIXES = { clicG = "Clic gauche", clicD = "Clic droit" }

-- compacte : version affichée pendant la partie.
function Parametres.construire(parent: Frame): any
	local g = Kit.defile(parent, D2(0, 0), D(0.5, -14, 1, 0))
	Kit.liste(g, "y", 2)
	local maj: { [string]: (any) -> () } = {}
	local premier: GuiObject? = nil
	local function envoyer(cle: string, v: any)
		Contexte.options[cle] = v
		Contexte.dire("options")
		Reseau.Demande:FireServer("option", cle, v)
	end
	for i, x in { { "volume", "Volume général", 0, 1 }, { "musique", "Musique", 0, 1 }, { "sonDecor", "Décor", 0, 1 }, { "sonEquipement", "Équipement", 0, 1 }, { "sonTitans", "Titans", 0, 1 }, { "sonInterface", "Interface", 0, 1 },
		{ "sensibilite", "Sensibilité de la souris", 0.2, 3 } } :: { { any } } do
		local cle, min, max = x[1], x[3], x[4]
		maj[cle] = Parametres.curseur(g, { nom = x[2], ordre = i, min = min, max = max, valeur = Contexte.options[cle], dire = function(v: number): string
			return if max == 1 then `{math.floor(v * 100 + 0.5)} %` else string.gsub(string.format("%.2f", v), "%.", ",") :: any
		end, change = function(v: number, fini: boolean)
			v = math.floor(v * 100 + 0.5) / 100
			Contexte.options[cle] = v
			Contexte.dire("options")
			if fini then
				envoyer(cle, v)
			end
		end }) :: any
	end
	for i, x in { { "sousTitres", "Sous-titres des sons", "Écrit les cris et les explosions, et de quel côté ils viennent" }, { "inverser", "Inverser la caméra", "Monter la souris fait descendre la vue" }, { "flashs", "Réduire les flashs et les tremblements", "Éclairs adoucis, caméra presque immobile" }, { "secousses", "Secousses de caméra", "Coupe-les si elles te donnent mal au cœur" }, { "inclinaison", "Caméra qui penche", "Elle s'incline dans les virages" }, { "ralentis", "Ralentis", "Court ralenti sur une nuque tranchée" } } do
		maj[x[1]] = interrupteur(g, x[2], x[3], 20 + i, function(v: boolean)
			envoyer(x[1], v)
		end)
	end
	local q = Kit.cadre(g, nil, D(1, -8, 0, 48), { LayoutOrder = 40 })
	Kit.texte(q, "Qualité d'image", 16, { dim = D(0.36, 0, 1, 0) })
	local boutons: { [string]: Kit.Bouton } = {}
	for i, x in { { "auto", "AUTO" }, { "basse", "BASSE" }, { "moyenne", "MOYENNE" }, { "haute", "HAUTE" } } do
		boutons[x[1]] = Kit.bouton(q, { nom = x[1], texte = x[2], taille = 14, marge = 2, pos = D(0.36 + (i - 1) * 0.16, 4, 0.5, 0), ancre = V2(0, 0.5), dim = D(0.16, -4, 0, 34), action = function()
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
	premier = boutons.haute.o

	local d = Kit.cadre(parent, D(0.5, 14, 0, 0), D(0.5, -14, 1, 0))
	Kit.fond(parent, D(0.5, 0, 0, 0), D(0, 1, 1, 0), C.Bord, 0.5)
	Kit.texte(d, "COMMANDES", 13, { titre = true, couleur = C.TexteDoux, dim = D(1, 0, 0, 18) })
	local z = Kit.defile(d, D2(0, 24), D(1, 0, 1, -24))
	Kit.liste(z, "y", 5)
	Kit.marges(z, 1, 2)
	for i, t in TOUCHES do
		local l = Kit.cadre(z, nil, D(1, -8, 0, 27), { LayoutOrder = i })
		Kit.texte(l, t[1], 15, { dim = D(1, -150, 1, 0), coupe = true })
		local r = Kit.cadre(l, UDim2.fromScale(1, 0), UDim2.fromScale(0, 1), { AnchorPoint = V2(1, 0), AutomaticSize = Enum.AutomaticSize.X })
		Kit.liste(r, "x", 4)
		for k, a in t[2] do
			local lettre = FIXES[a] or Entrees.lettre(a)
			Kit.touche(r, if lettre == "" then "—" else lettre, { ordre = k, h = 26 })
		end
	end
	local function relire()
		for cle, f in maj do
			f(Contexte.options[cle])
		end
	end
	Contexte.sur("options", relire)
	relire()
	return { premier = function()
		return premier
	end }
end

return Parametres
