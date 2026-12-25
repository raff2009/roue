--!strict
-- La bannière qui prévient tout le serveur : « Untel a trouvé le sérum du Titan… ». Visible sur tous les écrans.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Noms = require(Vertige.Config.Noms)
local Kit = require(script.Parent.Kit)
local Mythique = require(script.Parent.Mythique)
local Serum = require(script.Parent.Serum)
local Vignettes = require(script.Parent.Vignettes)
local Contexte = require(script.Parent.Parent.Contexte)
local Sons = require(script.Parent.Parent.Sons)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Annonce = {}

function Annonce.demarrer()
	local page, racine = Kit.page("Annonce", 80, false)
	local attente: { { any } } = {}
	local occupe = false
	local function montrer()
		occupe = true
		while #attente > 0 do
			while Serum.enCours or Mythique.enCours do -- jamais par-dessus la scène du sérum
				task.wait(0.3)
			end
			local a = table.remove(attente, 1) :: { any }
			local nom: string, id: string, qui: number = a[1], a[2], a[3]
			local b = Kit.parchemin(racine, D(0.5, 0, 0, -110), D2(math.min(620, Kit.large - 40), 84), { AnchorPoint = V2(0.5, 0), Name = "Banniere" })
			Kit.bord(b, C.Or, 2, 0)
			Vignettes.serum(b, id, D2(8, 2), D2(80, 80))
			Kit.texte(b, if qui == Contexte.joueur.UserId then "TU AS TROUVÉ UN SÉRUM !" else `{Kit.maj(nom)} A TROUVÉ UN SÉRUM !`, 23, { titre = true, couleur = C.RougeSombre, pos = D2(98, 12), dim = D(1, -110, 0, 30), coupe = true })
			Kit.texte(b, `Celui du {Noms.Titans[id].nom}`, 18, { couleur = C.Encre, pos = D2(98, 43), dim = D(1, -110, 0, 26), coupe = true })
			page.Enabled = true
			Sons.jouer("ui_annonce")
			Kit.anime(b, { Position = D(0.5, 0, 0, 14) }, 0.45, Enum.EasingStyle.Back)
			task.wait(5)
			Kit.anime(b, { Position = D(0.5, 0, 0, -110) }, 0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.wait(0.4)
			b:Destroy()
		end
		page.Enabled, occupe = false, false
	end
	Contexte.sur("partie_annonce", function(nom: string, id: string, qui: number)
		table.insert(attente, { nom, id, qui } :: { any })
		if not occupe then
			montrer()
		end
	end)
end

return Annonce
