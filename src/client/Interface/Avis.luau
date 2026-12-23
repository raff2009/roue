--!strict
-- Dans Studio seulement : prévient si tes modèles 3D ne sont pas chargés, et dit quoi faire. Les joueurs ne le voient jamais.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Avis = {}

local LIGNE = "require(game.ServerStorage.INSTALLER)()"
local ETAPES = {
	"Copie la ligne rouge ci-dessous (clique dedans, Ctrl + A, Ctrl + C), puis arrête l'essai avec <b>Stop</b>.",
	"Ouvre la barre de commande : <b>Window &gt; Script &gt; Command Bar</b>.",
	"Colle la ligne et appuie sur <b>Entrée</b>. Attends « C'EST PRÊT » dans <b>Window &gt; Output</b>.",
	"Fais <b>Ctrl + S</b>, puis <b>F5</b>. C'est fait une fois pour toutes.",
}

function Avis.demarrer()
	if not RunService:IsStudio() then
		Contexte.sur("sansTitans", function()
			Contexte.dire("avis", "Les titans ne sont pas encore disponibles. Réessaie plus tard.")
		end)
		return
	end
	local page, racine = Kit.page("Avis", 60, false)
	local p = Kit.panneau(racine, UDim2.fromScale(0.5, 0.5), D2(640, 440), { AnchorPoint = V2(0.5, 0.5), Name = "Avis", Active = true })
	p.BackgroundTransparency = 0.03
	Kit.texte(p, "TES TITANS NE SONT PAS ENCORE CHARGÉS", 26, { titre = true, pos = D2(26, 20), dim = D(1, -90, 0, 34) })
	local pourquoi = Kit.texte(p, "", 16, { couleur = C.TexteDoux, plis = true, y = "h", pos = D2(26, 58), dim = D(1, -52, 0, 44) })
	Kit.separation(p, 110)
	for i, texte in ETAPES do
		local y = 118 + (i - 1) * 48
		Kit.texte(p, tostring(i), 26, { titre = true, couleur = C.RougeClair, x = "c", pos = D2(22, y), dim = D2(30, 42) })
		Kit.texte(p, texte, 17, { riche = true, plis = true, pos = D2(64, y), dim = D(1, -90, 0, 42) })
	end
	-- Une zone de texte, pour pouvoir copier la ligne.
	local zone = Kit.neuf("TextBox", p, { Text = LIGNE, ClearTextOnFocus = false, TextSize = 18, FontFace = Kit.CORPS, TextColor3 = C.RougeClair, BackgroundColor3 = Kit.NOIR, BackgroundTransparency = 0.2, Position = D2(26, 320), Size = D(1, -52, 0, 40) })
	zone.FocusLost:Connect(function()
		zone.Text = LIGNE
	end)
	Kit.coins(zone, 6)
	Kit.bord(zone, C.RougeSombre, 1.2, 0)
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
			then "Tu as importé tes fichiers d'origine : ils n'ont pas de squelette, donc ils ne peuvent pas bouger. Efface-les : les mêmes, avec leur squelette, sont déjà dans ce jeu."
			else "Tes modèles sont bien dans ce fichier, mais Roblox refuse de les afficher tant qu'ils ne sont pas enregistrés sur ton compte. Une ligne à coller suffit."
		detail.Text = `Manque : {table.concat(manquants, ", ")}. Motif : {(string.gsub(raison, "^.-:%d+: ", ""))}`
		page.Enabled = true
	end)
	Contexte.sur("sansTitans", function()
		page.Enabled = true
	end)
end

return Avis
