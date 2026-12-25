--!strict
-- Les bandes noires des grandes scènes, et « Clique pour passer ».
local UserInputService = game:GetService("UserInputService")
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Cinema = {}

function Cinema.demarrer()
	local page, racine = Kit.page("Cinema", 35, false)
	page.ScreenInsets = Enum.ScreenInsets.None -- couvre vraiment tout l'écran
	local haut = Kit.fond(racine, D(0, 0, 0, -2), UDim2.fromScale(1, 0), Kit.NOIR, 0, { Name = "Haut" })
	local bas = Kit.fond(racine, D(0, 0, 1, 2), UDim2.fromScale(1, 0), Kit.NOIR, 0, { Name = "Bas", AnchorPoint = V2(0, 1) })
	local mot = Kit.texte(racine, "", 15, { x = "d", couleur = C.TexteDoux, pos = D(1, -34, 1, -16), ancre = V2(1, 1), dim = D2(320, 22), contour = 0.6 })
	local tour = 0
	Contexte.sur("scene", function(nom: string?, passable: boolean?)
		tour += 1
		local moi = tour
		if nom then
			page.Enabled = true
			mot.TextTransparency = 1
			mot.Text = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "Touche l'écran pour passer" else "Clique pour passer"
			for _, b in { haut, bas } do
				Kit.anime(b, { Size = UDim2.fromScale(1, 0.1) }, 0.35, Enum.EasingStyle.Quint)
			end
			if passable then
				task.wait(0.7)
				if tour == moi then
					Kit.anime(mot, { TextTransparency = 0.25 }, 0.4)
				end
			end
			return
		end
		mot.TextTransparency = 1
		task.wait() -- une autre scène suit peut-être tout de suite
		if tour ~= moi then
			return
		end
		for _, b in { haut, bas } do
			Kit.anime(b, { Size = UDim2.fromScale(1, 0) }, 0.3, Enum.EasingStyle.Quad)
		end
		task.wait(0.32)
		if tour == moi then
			page.Enabled = false
		end
	end)
end

return Cinema
