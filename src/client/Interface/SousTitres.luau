--!strict
-- Les sous-titres des sons importants : « Un titan crie, à gauche ». À activer dans les paramètres.
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local SousTitres = {}
local DUREE = 2.6 -- secondes à l'écran

function SousTitres.demarrer()
	local _, racine = Kit.page("SousTitres", 58, true)
	local zone = Kit.cadre(racine, D(0.5, 0, 1, -150), D2(520, 96), { AnchorPoint = V2(0.5, 1), Name = "Zone" })
	local l = Kit.liste(zone, "y", 4)
	l.VerticalAlignment = Enum.VerticalAlignment.Bottom
	l.HorizontalAlignment = Enum.HorizontalAlignment.Center
	local n = 0
	local lignes: { GuiObject } = {}
	Contexte.sur("sousTitre", function(texte: string)
		n += 1
		-- Trois lignes au plus : la plus vieille s'en va.
		if #lignes >= 3 then
			(table.remove(lignes, 1) :: GuiObject):Destroy()
		end
		local f = Kit.fond(zone, nil, D2(0, 28), Kit.NOIR, 0.4, { LayoutOrder = n, AutomaticSize = Enum.AutomaticSize.X, Name = "Ligne" })
		Kit.coins(f, 4)
		Kit.marges(f, 12, 0)
		local t = Kit.texte(f, texte, 16, { x = "c", dim = UDim2.fromScale(0, 1) })
		t.AutomaticSize = Enum.AutomaticSize.X
		table.insert(lignes, f)
		task.delay(DUREE, function()
			local i = table.find(lignes, f)
			if i then
				table.remove(lignes, i)
				Kit.anime(f, { BackgroundTransparency = 1 }, 0.3)
				Kit.anime(t, { TextTransparency = 1 }, 0.3)
				task.delay(0.35, f.Destroy, f)
			end
		end)
	end)
end

return SousTitres
