--!strict
-- Commandes à l'écran pour téléphone et tablette : un manche à gauche, les actions à droite,
-- et le reste de l'écran pour tourner la caméra.
local UserInputService = game:GetService("UserInputService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local CC = require(Vertige.Config.Camera)
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local Entrees = require(script.Parent.Parent.Entrees)
local Camera = require(script.Parent.Parent.Camera)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Tactile = {}

-- Place depuis le coin bas droit, taille, icône. Les plus utiles sont sous le pouce.
local BOUTONS: { { any } } = {
	{ "frapper", 104, 104, 96, "lames" }, { "espace", 214, 76, 76, "reservoir" }, { "cableD", 92, 214, 74, "bobine" }, { "cableG", 184, 184, 74, "bobine" },
	{ "recharger", 300, 62, 56, "actualiser" }, { "serum", 288, 142, 60, "serum" }, { "bond", 44, 300, 52, "fleche" }, { "arme", 120, 300, 52, "lance" }, { "ravitailler", 392, 104, 84, "reservoir" },
	{ "saisir", 300, 62, 56, "cible" }, { "course", 44, 300, 52, "fleche" }, -- en titan seulement : saisir, courir
}

function Tactile.demarrer()
	if not UserInputService.TouchEnabled then
		return
	end
	local page, racine = Kit.page("Tactile", 4, false)
	local regard = Kit.neuf("TextButton", racine, { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Selectable = false, Name = "Regard" })
	local base = Kit.fond(racine, D(0, 118, 1, -118), D2(150, 150), C.Noir, 0.6, { AnchorPoint = V2(0.5, 0.5), Name = "Manche" })
	Kit.coins(base, 75)
	Kit.bord(base, C.Texte, 2, 0.6)
	local pouce = Kit.fond(base, UDim2.fromScale(0.5, 0.5), D2(62, 62), C.Texte, 0.35, { AnchorPoint = V2(0.5, 0.5) })
	Kit.coins(pouce, 31)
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
	for _, b in BOUTONS do
		local nom, taille = b[1], b[4]
		local o = Kit.neuf("TextButton", racine, { Text = "", AutoButtonColor = false, Position = D(1, -b[2], 1, -b[3]), AnchorPoint = V2(0.5, 0.5), Size = D2(taille, taille), BackgroundColor3 = C.Noir, BackgroundTransparency = 0.45, Name = nom, ZIndex = 2, Selectable = false })
		Kit.coins(o, taille / 2)
		local bord = Kit.bord(o, if nom == "frapper" then C.RougeClair else C.Texte, 2, 0.45)
		local ic = Kit.icone(o, b[5], taille * 0.5, C.Texte, nil, UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
		if nom == "bond" then
			ic.Rotation = 90
		elseif nom == "course" then
			ic.Rotation = -90
		elseif nom == "cableG" or nom == "cableD" then
			Kit.texte(o, if nom == "cableG" then "G" else "D", 15, { titre = true, x = "c", pos = D(0.5, 0, 1, -3), ancre = V2(0.5, 1), dim = D2(20, 18), contour = 0.5 })
		end
		local doigt: InputObject? = nil
		o.InputBegan:Connect(function(i: InputObject)
			if i.UserInputType == Enum.UserInputType.Touch and not doigt then
				doigt = i
				o.BackgroundTransparency, bord.Transparency = 0.15, 0
				-- Un seul bouton pour passer des lames aux lances et revenir.
				Entrees.appuyer(if nom ~= "arme" then nom elseif Contexte.armes.arme == "lances" then "lames" else "lances")
			end
		end)
		UserInputService.InputEnded:Connect(function(i: InputObject)
			if i == doigt then
				doigt = nil
				o.BackgroundTransparency, bord.Transparency = 0.45, 0.45
				if nom == "arme" then
					Entrees.relacher("lames")
					Entrees.relacher("lances")
				else
					Entrees.relacher(nom)
				end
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
		local p = Contexte.profil
		vues.serum.Visible = p ~= nil and p.serum ~= nil
	end
	Contexte.sur("ecran", etat)
	Contexte.sur("profil", etat)
	Contexte.sur("forme", function(oui: boolean)
		vues.recharger.Visible, vues.bond.Visible, vues.arme.Visible = not oui, not oui, not oui
		vues.saisir.Visible, vues.course.Visible = oui, oui
	end)
	vues.saisir.Visible, vues.course.Visible = false, false
	-- Le gros bouton de ravitaillement n'apparaît que près d'une caisse.
	Contexte.sur("image", function()
		vues.ravitailler.Visible = (Contexte.ravitaillable or Contexte.immobile) and not Contexte.forme
	end)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(etat)
	etat()
end

return Tactile
