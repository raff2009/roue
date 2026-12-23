--!strict
-- Le menu pendant la partie : reprendre, paramètres, quitter. La partie continue derrière.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Reseau = require(Vertige.Commun.Reseau)
local Kit = require(script.Parent.Kit)
local Contexte = require(script.Parent.Parent.Contexte)
local Entrees = require(script.Parent.Parent.Entrees)
local Parametres = require(script.Parent.Parametres)
local C = Kit.C
local D2, D, V2 = UDim2.fromOffset, UDim2.new, Vector2.new
local MenuJeu = {}

local page: ScreenGui
local cote: any
local reglages: any
local confirme: any
local premier: GuiObject
local ouvert = false

function MenuJeu.fermer()
	if ouvert then
		ouvert = false
		page.Enabled = false
		Contexte.bloque = false
		reglages.Visible, confirme.Visible = false, false
		Kit.viser(nil)
	end
end
function MenuJeu.ouvrir()
	if ouvert or Contexte.ecran ~= "jeu" or Contexte.fini then
		return
	end
	ouvert = true
	page.Enabled = true
	Contexte.bloque = true
	Entrees.toutRelacher()
	Kit.entrer(cote, -40, 0)
	Kit.viser(premier)
end
function MenuJeu.basculer()
	if ouvert then
		MenuJeu.fermer()
	else
		MenuJeu.ouvrir()
	end
end

function MenuJeu.demarrer()
	local racine: Frame
	page, racine = Kit.page("MenuJeu", 20, false)
	local voile = Kit.fond(racine, D(-0.5, 0, -0.5, 0), UDim2.fromScale(2, 2), Kit.NOIR, 0.4, { Active = true })
	voile.Name = "Voile"
	cote = Kit.panneau(racine, D(0, 40, 0.5, 0), D2(290, 330), { AnchorPoint = V2(0, 0.5), Name = "Cote" })
	Kit.texte(cote, "PAUSE", 32, { titre = true, pos = D2(24, 16), dim = D(1, -48, 0, 40) })
	Kit.texte(cote, "Les titans, eux, continuent.", 15, { couleur = C.TexteDoux, pos = D2(24, 54), dim = D(1, -48, 0, 20) })
	premier = Kit.bouton(cote, { nom = "Reprendre", texte = "REPRENDRE", icone = "jouer", style = "rouge", taille = 20, gauche = true, marge = 16, pos = D2(22, 92), dim = D(1, -44, 0, 54), action = MenuJeu.fermer }).o
	Kit.bouton(cote, { nom = "Reglages", texte = "PARAMÈTRES", icone = "parametres", taille = 19, gauche = true, marge = 16, pos = D2(22, 158), dim = D(1, -44, 0, 50), action = function()
		reglages.Visible, confirme.Visible = not reglages.Visible, false
		if reglages.Visible then
			Kit.entrer(reglages, 0, 18)
		end
	end })
	Kit.bouton(cote, { nom = "Quitter", texte = "QUITTER LA PARTIE", icone = "porte", taille = 19, gauche = true, marge = 16, pos = D2(22, 220), dim = D(1, -44, 0, 50), action = function()
		reglages.Visible, confirme.Visible = false, true
		Kit.entrer(confirme, 0, 18)
	end })
	Kit.texte(cote, "Quitter fait perdre les récompenses de la partie.", 14, { plis = true, y = "h", couleur = C.TexteDoux, pos = D2(24, 280), dim = D(1, -48, 0, 40) })

	reglages = Kit.panneau(racine, D(0, 350, 0.5, 0), D(1, -390, 0, 470), { AnchorPoint = V2(0, 0.5), Name = "Reglages", Visible = false })
	local zone = Kit.cadre(reglages, D2(20, 18), D(1, -40, 1, -36))
	Parametres.construire(zone)
	Kit.selonEcran(function()
		reglages.Size = D(1, -390, 0, math.min(470, Kit.haut - 40))
	end)

	confirme = Kit.panneau(racine, D(0, 350, 0.5, 0), D2(400, 190), { AnchorPoint = V2(0, 0.5), Name = "Confirmer", Visible = false })
	Kit.texte(confirme, "Abandonner la partie ?", 24, { titre = true, pos = D2(24, 20), dim = D(1, -48, 0, 32) })
	Kit.texte(confirme, "Tu reviens à l'accueil sans récompense. Ton escouade continue sans toi.", 16, { plis = true, y = "h", couleur = C.TexteDoux, pos = D2(24, 56), dim = D(1, -48, 0, 44) })
	Kit.bouton(confirme, { nom = "Rester", texte = "RESTER", taille = 18, pos = D(0, 24, 1, -20), ancre = V2(0, 1), dim = D(0.5, -30, 0, 48), action = function()
		confirme.Visible = false
	end })
	Kit.bouton(confirme, { nom = "Partir", texte = "QUITTER", style = "rouge", taille = 18, pos = D(1, -24, 1, -20), ancre = V2(1, 1), dim = D(0.5, -30, 0, 48), action = function()
		MenuJeu.fermer()
		Reseau.Demande:FireServer("retour")
	end })
	Contexte.sur("appui", function(action: string)
		if action == "menu" then
			MenuJeu.basculer()
		elseif action == "retour" and ouvert then
			MenuJeu.fermer()
		end
	end)
	Contexte.sur("ecran", function(nom: string)
		if nom ~= "jeu" then
			MenuJeu.fermer()
		end
	end)
	Contexte.sur("fin", MenuJeu.fermer)
end

return MenuJeu
