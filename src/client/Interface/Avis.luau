--!strict
-- Dans Studio seulement : prévient si tes modèles 3D ne sont pas chargés, et dit quoi faire. Les joueurs ne le voient jamais.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Avis = {}

local ETAPES = {
	"Arrête l'essai (bouton Stop), puis ouvre <b>File &gt; Import</b>.",
	"Va dans le dossier <b>titans</b> du zip et prends les <b>4 fichiers</b> d'un coup. Ajoute les 5 du dossier <b>serums</b>.",
	"Clique sur <b>Import</b>. Laisse-les là où ils se posent : le jeu les range tout seul.",
	"Relance avec <b>F5</b>. Si tout est bon, enregistre avec <b>Ctrl + S</b> : c'est fait pour de bon.",
}

function Avis.demarrer()
	if not RunService:IsStudio() then
		return
	end
	local page, racine = Kit.page("Avis", 60, false)
	local p = Kit.panneau(racine, UDim2.fromScale(0.5, 0.5), D2(640, 404), { AnchorPoint = V2(0.5, 0.5), Name = "Avis", Active = true })
	p.BackgroundTransparency = 0.03
	Kit.texte(p, "TES TITANS NE SONT PAS ENCORE CHARGÉS", 26, { titre = true, pos = D2(26, 20), dim = D(1, -90, 0, 34) })
	local pourquoi = Kit.texte(p, "", 16, { couleur = C.TexteDoux, plis = true, y = "h", pos = D2(26, 58), dim = D(1, -52, 0, 44) })
	Kit.separation(p, 110)
	for i, texte in ETAPES do
		local y = 124 + (i - 1) * 50
		Kit.texte(p, tostring(i), 26, { titre = true, couleur = C.RougeClair, x = "c", pos = D2(22, y), dim = D2(30, 42) })
		Kit.texte(p, texte, 17, { riche = true, plis = true, pos = D2(64, y), dim = D(1, -90, 0, 42) })
	end
	local detail = Kit.texte(p, "", 13, { couleur = C.TexteDoux, coupe = true, pos = D(0, 26, 1, -46), dim = D(1, -220, 0, 30) })
	Kit.bouton(p, { nom = "Compris", texte = "COMPRIS", style = "rouge", taille = 18, pos = D(1, -20, 1, -18), ancre = V2(1, 1), dim = D2(150, 40), action = function()
		page.Enabled = false
	end })
	Contexte.sur("modeles", function(manquants: { string }, raison: string)
		if #manquants == 0 then
			return
		end
		local dossier = ReplicatedStorage:FindFirstChild("Modeles")
		pourquoi.Text = if dossier and dossier:GetAttribute("SansOs")
			then "Tu as importé tes fichiers d'origine : ils n'ont pas de squelette, donc ils ne peuvent pas bouger. Prends les mêmes titans dans le zip VERTIGE_a_importer."
			else "Roblox a refusé de les reconstruire tout seul, alors des mannequins les remplacent. Importe-les une fois et ce sont tes vrais modèles qui s'affichent."
		detail.Text = `Manque : {table.concat(manquants, ", ")}. Motif : {(string.gsub(raison, "^.-:%d+: ", ""))}`
		page.Enabled = true
	end)
end

return Avis
