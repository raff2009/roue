--!strict
-- Les potions actives : une petite fiole et le temps qui reste, à l'accueil comme en mission.
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local C = Kit.C
local D2 = UDim2.fromOffset
local Potions = {}

local vues: { { quoi: string, f: any, t: any } } = {}
local recu = 0 -- quand le dernier profil est arrivé
function Potions.creer(parent: Instance, pos: UDim2, ancre: Vector2, droite: boolean?): any
	local z = Kit.cadre(parent, pos, D2(0, 34), { AnchorPoint = ancre, AutomaticSize = Enum.AutomaticSize.X, Name = "Potions" })
	Kit.liste(z, "x", 8, if droite then { HorizontalAlignment = Enum.HorizontalAlignment.Right } else nil)
	for i, x in { { "xp", "XP x2", Color3.fromRGB(96, 190, 236) }, { "or_", "OR x2", C.Or } } :: { { any } } do
		local f = Kit.fond(z, nil, D2(0, 32), C.Noir, 0.25, { AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = i, Visible = false, Name = x[1] })
		Kit.coins(f, 7)
		Kit.bord(f, x[3], 1.4, 0.2)
		Kit.liste(f, "x", 6)
		Kit.marges(f, 9, 0)
		Kit.icone(f, "potion", 21, x[3], 1.8)
		Kit.texte(f, x[2], 14, { titre = true, auto = true, ordre = 2, couleur = x[3] })
		table.insert(vues, { quoi = x[1], f = f, t = Kit.texte(f, "", 15, { titre = true, auto = true, ordre = 3 }) })
	end
	return z
end
function Potions.demarrer()
	Contexte.sur("profil", function()
		recu = os.clock()
	end)
	task.spawn(function()
		while true do
			local p = Contexte.profil
			for _, v in vues do
				local s = p and p.actives[v.quoi] and p.actives[v.quoi] - (os.clock() - recu) or 0
				v.f.Visible = s > 0
				if s > 0 then
					v.t.Text = if s >= 3600 then string.format("%d:%02d:%02d", s // 3600, s % 3600 // 60, s % 60) else Kit.duree(s)
				end
			end
			task.wait(0.5)
		end
	end)
end

return Potions
