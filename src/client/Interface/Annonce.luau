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
			local b = Kit.carte(racine, D(0.5, 0, 0, -120), D2(math.min(660, Kit.large - 40), 92), C.Violet, { rayon = 22, contour = 5, motif = true, props = { AnchorPoint = V2(0.5, 0), Name = "Banniere", ClipsDescendants = true } })
			Kit.rayons(b, 300, C.OrClair, 0.45, D2(48, 46))
			Vignettes.serum(b, id, D2(6, 2), D2(88, 88)).ZIndex = 2
			Kit.texte(b, if qui == Contexte.joueur.UserId then "TU AS TROUVÉ UN SÉRUM !" else `{Kit.maj(nom)} A TROUVÉ UN SÉRUM !`, 27, { couleur = C.OrClair, pos = D2(104, 10), dim = D(1, -118, 0, 38), coupe = true, z = 2 })
			Kit.texte(b, `Celui du {Noms.Titans[id].nom}`, 21, { pos = D2(104, 48), dim = D(1, -118, 0, 30), coupe = true, z = 2 })
			page.Enabled = true
			Sons.jouer("ui_annonce")
			Kit.anime(b, { Position = D(0.5, 0, 0, 14) }, 0.45, Enum.EasingStyle.Back)
			task.wait(5)
			Kit.anime(b, { Position = D(0.5, 0, 0, -120) }, 0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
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
