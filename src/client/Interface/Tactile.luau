--!strict
-- Commandes à l'écran pour téléphone et tablette : un manche à gauche, les actions à droite,
-- et le reste de l'écran pour tourner la caméra.
local UserInputService = game:GetService("UserInputService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local CC = require(Vertige.Config.Camera)
local CF = require(Vertige.Config.Formes)
local H = require(Vertige.Config.HudConfig)
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local Entrees = require(script.Parent.Parent.Entrees)
local Camera = require(script.Parent.Parent.Camera)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Tactile = {}
local LIBRE = 0.18 -- un bouton qu'on ne touche pas laisse un peu voir le jeu

-- Place depuis le coin bas droit, taille, icône, couleur. Les plus utiles sont sous le pouce.
-- Les lames, les lances et la transformation se touchent directement sur leurs cases, au milieu en bas.
local BOUTONS: { { any } } = {
	{ "frapper", 84, 96, 100, "lames", C.Rouge }, { "espace", 192, 74, 78, "gaz", C.Violet }, { "cableD", 80, 212, 78, "bobine", C.Or }, { "cableG", 180, 176, 78, "bobine", C.Or },
	{ "recharger", 266, 166, 60, "actualiser", C.Bleu }, { "finir", 122, 304, 54, "sortir", C.Rouge }, { "bond", 52, 308, 58, "fleche", C.Vert }, { "ravitailler", 320, 250, 92, "reservoir", C.Vert },
	{ "saisir", 300, 62, 66, "bouclier", C.Bleu }, { "course", 44, 300, 54, "fleche", C.Vert }, -- en titan seulement : se protéger, courir
}
-- En titan, ses trois capacités prennent la place des câbles, dans l'ordre choisi dans l'inventaire (cases 2, 3 et 4).
local TITAN: { [string]: { any } } = { cableG = { 184, 178, 80, 1 }, cableD = { 84, 212, 80, 2 }, recharger = { 284, 148, 74, 3 } }

function Tactile.demarrer()
	if not UserInputService.TouchEnabled then
		return
	end
	local page, racine = Kit.page("Tactile", 4, false)
	local regard = Kit.neuf("TextButton", racine, { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Selectable = false, Name = "Regard" })
	local base = Kit.fond(racine, D(0, 118, 1, -118), D2(150, 150), H.Fond, 0.5, { AnchorPoint = V2(0.5, 0.5), Name = "Manche" })
	Kit.coins(base, 75)
	Kit.bord(base, H.Noir, 4, 0.2)
	local pouce = Kit.fond(base, UDim2.fromScale(0.5, 0.5), D2(66, 66), C.Texte, 0.15, { AnchorPoint = V2(0.5, 0.5) })
	Kit.coins(pouce, 33)
	Kit.bord(pouce, H.Noir, 4, 0.1)
	local manche: InputObject? = nil
	local vue: InputObject? = nil
	local dernier = Vector3.zero
	local origine = V2(0, 0)
	regard.InputBegan:Connect(function(i: InputObject)
		if i.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		if not manche and i.Position.X < regard.AbsoluteSize.X * 0.4 then
			-- Le manche vient sous le pouce, où qu'il se pose.
			manche = i
			origine = V2(i.Position.X, i.Position.Y)
			local a = regard.AbsolutePosition
			base.Position = D2((i.Position.X - a.X) / Kit.e, (i.Position.Y - a.Y) / Kit.e)
		elseif not vue then
			vue, dernier = i, i.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(i: InputObject)
		if i == manche then
			local d = V2(i.Position.X, i.Position.Y) - origine
			local r = 62 * Kit.e
			local n = if d.Magnitude > r then d.Unit * r else d
			pouce.Position = D(0.5, n.X / Kit.e, 0.5, n.Y / Kit.e)
			local v = n / r
			Entrees.tactile = if v.Magnitude > 0.16 then Vector3.new(v.X, 0, v.Y) else Vector3.zero
		elseif i == vue then
			local d = i.Position - dernier
			dernier = i.Position
			if not Contexte.bloque then
				Camera.tourner(V2(d.X, d.Y), CC.SensibiliteTactile)
			end
		end
	end)
	local function lacher(i: InputObject)
		if i == manche then
			manche = nil
			Entrees.tactile = Vector3.zero
			Kit.anime(pouce, { Position = UDim2.fromScale(0.5, 0.5) })
		elseif i == vue then
			vue = nil
		end
	end
	UserInputService.InputEnded:Connect(lacher)

	local vues: { [string]: any } = {}
	local habits: { [string]: any } = {} -- icône de soldat, icône de titan, voile et chiffre de la recharge
	for _, b in BOUTONS do
		local nom, taille = b[1], b[4]
		local o = Kit.neuf("TextButton", racine, { Text = "", AutoButtonColor = false, Position = D(1, -b[2], 1, -b[3]), AnchorPoint = V2(0.5, 0.5), Size = D2(taille, taille), BackgroundColor3 = b[6], BackgroundTransparency = LIBRE, Name = nom, ZIndex = 2, Selectable = false })
		Kit.coins(o, 100)
		local bord = Kit.bord(o, H.Noir, 4, 0.1)
		Kit.degrade(o, 90, ColorSequence.new(Kit.BLANC, Color3.new(0.66, 0.66, 0.74)))
		local zoom = Kit.neuf("UIScale", o, {})
		local ic = Kit.icone(o, b[5], taille * 0.66, C.Texte, nil, UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
		if nom == "bond" then
			ic.Rotation = 90
		elseif nom == "course" then
			ic.Rotation = -90
		elseif nom == "cableG" or nom == "cableD" then
			Kit.texte(o, if nom == "cableG" then "G" else "D", 19, { x = "c", pos = D(0.5, 0, 1, 4), ancre = V2(0.5, 1), dim = D2(24, 24) })
		end
		if TITAN[nom] then
			local voile = Kit.fond(o, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), H.Noir, 0.3, { AnchorPoint = V2(0.5, 0.5), Visible = false, ZIndex = 3 })
			Kit.coins(voile, 60)
			local chiffre = Kit.texte(o, "", 28, { x = "c", pos = UDim2.fromScale(0.5, 0.5), ancre = V2(0.5, 0.5), dim = D2(60, 34) })
			chiffre.ZIndex = 4
			habits[nom] = { o = o, soldat = ic, lettre = o:FindFirstChildOfClass("TextLabel"), titan = nil, voile = voile, chiffre = chiffre, bord = bord, place = b }
		end
		local doigt: InputObject? = nil
		o.InputBegan:Connect(function(i: InputObject)
			if i.UserInputType == Enum.UserInputType.Touch and not doigt then
				doigt = i
				o.BackgroundTransparency, zoom.Scale = 0, 0.9
				Entrees.appuyer(nom)
			end
		end)
		UserInputService.InputEnded:Connect(function(i: InputObject)
			if i == doigt then
				doigt = nil
				o.BackgroundTransparency, zoom.Scale = LIBRE, 1
				Entrees.relacher(nom)
			end
		end)
		-- Glisser depuis un bouton tourne aussi la caméra : on vise sans lever le doigt.
		local avant = Vector3.zero
		o.InputBegan:Connect(function(i: InputObject)
			avant = i.Position
		end)
		UserInputService.InputChanged:Connect(function(i: InputObject)
			if i == doigt then
				local d = i.Position - avant
				avant = i.Position
				if not Contexte.bloque then
					Camera.tourner(V2(d.X, d.Y), CC.SensibiliteTactile)
				end
			end
		end)
		vues[nom] = o
	end
	local function etat()
		page.Enabled = Contexte.ecran == "jeu" and UserInputService.PreferredInput == Enum.PreferredInput.Touch
	end
	Contexte.sur("ecran", etat)
	Contexte.sur("forme", function(oui: boolean)
		vues.bond.Visible = not oui
		vues.saisir.Visible, vues.course.Visible, vues.finir.Visible = oui, oui, oui
		local f = Contexte.forme
		for nom, h in habits do
			local x = TITAN[nom]
			local l, b = x[4], h.place
			local a = if oui then { x[1], x[2], x[3] } else { b[2], b[3], b[4] }
			h.o.Position, h.o.Size = D(1, -a[1], 1, -a[2]), D2(a[3], a[3])
			if h.titan then
				h.titan:Destroy()
				h.titan = nil
			end
			h.voile.Visible, h.chiffre.Text = false, ""
			if l then
				h.soldat.Visible = not oui
				if h.lettre then
					h.lettre.Visible = not oui
				end
				if oui and f then
					h.titan = Kit.icone(h.o, CF.Capacites[f.id][f.cases[l]].icone, x[3] * 0.58, C.Texte, nil, UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
				end
			end
		end
	end)
	-- La recharge de chaque capacité, écrite sur son bouton.
	Contexte.sur("image", function()
		local f = Contexte.forme
		if not f or not page.Enabled then
			return
		end
		local t = os.clock()
		for nom, h in habits do
			local l = f.cases[TITAN[nom][4]]
			if l then
				local reste = f.attentes[l] - t
				local cher = f.energie < CF.Capacites[f.id][l].cout
				h.voile.Visible = reste > 0.5 or cher
				h.chiffre.Text = if reste > 0.5 then tostring(math.ceil(reste)) else ""
				h.bord.Color = if reste > 0.5 or cher then H.Noir else H.Pret
			end
		end
	end)
	vues.saisir.Visible, vues.course.Visible, vues.finir.Visible = false, false, false
	-- Le gros bouton de ravitaillement n'apparaît que près d'une caisse.
	Contexte.sur("image", function()
		vues.ravitailler.Visible = (Contexte.ravitaillable or Contexte.immobile) and not Contexte.forme
	end)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(etat)
	etat()
end

return Tactile
