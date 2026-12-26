--!strict
-- Dans Studio seulement : prévient si tes modèles 3D ne sont pas chargés, et dit quoi faire. Les joueurs ne le voient jamais.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local Modeles = require(script.Parent.Parent.Modeles)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local Avis = {}

local LIGNE = "require(game.ServerStorage.INSTALLER)()"
local ETAPES = {
	"Copie la ligne tout en bas (clique dedans, Ctrl + A, Ctrl + C), puis arrête l'essai avec <b>Stop</b>.",
	"Ouvre <b>Fenêtre &gt; Script &gt; Barre de commande</b> (ou <b>Ctrl + 9</b>).",
	"Colle la ligne et clique sur <b>Exécuter</b>. Attends « C'EST PRÊT » dans <b>Fenêtre &gt; Sortie</b>.",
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
	Kit.teindre("parametres")
	local f: Kit.Fenetre
	f = Kit.fenetre(racine, "Avis", D(0.5, 0, 0.5, 18), D2(760, 560), function()
		page.Enabled = false
	end, V2(0.5, 0.5))
	f.habiller("parametres", "À FAIRE UNE FOIS", "alerte")
	local p = f.zone
	local titre = Kit.texte(p, "TES TITANS NE SONT PAS ENCORE CHARGÉS", 26, { couleur = C.OrClair, pos = D2(4, 0), dim = D(1, -8, 0, 34) })
	local pourquoi = Kit.texte(p, "", 18, { plis = true, y = "h", pos = D2(4, 36), dim = D(1, -8, 0, 66) })
	local etapes: { GuiObject } = {}
	for i, texte in ETAPES do
		local l = Kit.carte(p, D2(2, 106 + (i - 1) * 62), D(1, -4, 0, 54), C.Fond, { rayon = 16, contour = 3.6 })
		local numero = Kit.fond(l, D(0, 8, 0.5, 0), D2(38, 38), C.Or, 0, { AnchorPoint = V2(0, 0.5) })
		Kit.coins(numero, 19)
		Kit.bord(numero, C.Contour, 3, 0)
		Kit.texte(numero, tostring(i), 23, { x = "c", dim = UDim2.fromScale(1, 1) })
		Kit.texte(l, texte, 18, { riche = true, plis = true, pos = D2(58, 0), dim = D(1, -68, 1, 0) })
		table.insert(etapes, l)
	end
	-- Une zone de texte, pour pouvoir copier la ligne.
	local zone = Kit.neuf("TextBox", p, { Text = LIGNE, ClearTextOnFocus = false, TextSize = 21, FontFace = Kit.CORPS, TextColor3 = C.OrClair, BackgroundColor3 = C.Contour, Position = D(0, 4, 1, -2), AnchorPoint = V2(0, 1), Size = D(1, -200, 0, 56), Name = "Ligne" })
	zone.FocusLost:Connect(function()
		zone.Text = LIGNE
	end)
	Kit.coins(zone, 14)
	Kit.bord(zone, C.Rouge, 3.6, 0)
	table.insert(etapes, zone)
	local erreur = Kit.texte(p, "", 20, { couleur = C.OrClair, plis = true, y = "h", pos = D2(4, 124), dim = D(1, -8, 0, 200) })
	local detail = Kit.texte(p, "", 15, { couleur = C.TexteDoux, coupe = true, pos = D(0, 4, 1, -62), ancre = V2(0, 1), dim = D(1, -8, 0, 20) })
	Kit.bouton(p, { nom = "Compris", texte = "COMPRIS", style = "vert", taille = 24, rayon = 18, relief = 8, pos = D(1, -2, 1, 0), ancre = V2(1, 1), dim = D2(182, 62), action = function()
		page.Enabled = false
	end })
	Kit.teindre("missions")
	Kit.selonEcran(function()
		f.o.Size = D2(math.min(760, Kit.large - 60), math.min(560, Kit.haut - 60))
	end)
	Contexte.sur("modeles", function(manquants: { string }, raison: string)
		if #manquants == 0 then
			return
		end
		-- Seul un refus d'autorisation se règle avec la ligne à coller. Toute autre erreur vient du jeu.
		local compte = Modeles.refuse(raison)
		local dossier = ReplicatedStorage:FindFirstChild("Modeles")
		pourquoi.Text = if dossier and dossier:GetAttribute("SansOs")
			then "Tu as importé tes fichiers d'origine : ils n'ont pas de squelette, donc ils ne peuvent pas bouger. Efface-les : les mêmes, avec leur squelette, sont déjà dans ce jeu."
			elseif not compte then "C'est une erreur du jeu, pas la tienne. Rien à coller : envoie une capture de ce message pour qu'elle soit corrigée."
			else "Tes modèles sont bien dans ce fichier, mais Roblox refuse de les afficher tant qu'ils ne sont pas enregistrés sur ton compte. Une ligne à coller suffit."
		detail.Text = `Manque : {table.concat(manquants, ", ")}. Motif : {(string.gsub(raison, "^.-:%d+: ", ""))}`
		titre.Text = if compte then "TES TITANS NE SONT PAS ENCORE CHARGÉS" else "UN TITAN N'A PAS PU SE CHARGER"
		erreur.Text = if compte then "" else raison
		for _, x in etapes do
			x.Visible = compte
		end
		page.Enabled = true
	end)
	Contexte.sur("sansTitans", function()
		page.Enabled = true
	end)
end

return Avis
