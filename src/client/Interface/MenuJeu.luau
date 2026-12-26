--!strict
-- Le menu pendant la partie : reprendre, réglages, quitter. La partie continue derrière.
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
local fenetre: Kit.Fenetre
local vues: { [string]: Frame } = {}
local premiers: { [string]: GuiObject } = {}
local ouvert = false
local actuel = "pause"

local TAILLES = { pause = { 460, 420 }, reglages = { 960, 600 }, quitter = { 560, 330 } } :: { [string]: { number } }
local function tailler()
	local t = TAILLES[actuel]
	fenetre.o.Size = D2(math.min(t[1], Kit.large - 60), math.min(t[2], Kit.haut - 76))
end
-- Une seule fenêtre, trois contenus : pause, reglages, quitter.
local function montrer(nom: string)
	actuel = nom
	local reglages = nom == "reglages"
	fenetre.habiller(if nom == "quitter" then "raids" else "parametres", if reglages then "RÉGLAGES" elseif nom == "quitter" then "QUITTER ?" else "PAUSE", if reglages then "parametres" elseif nom == "quitter" then "porte" else "temps")
	fenetre.retour.o.Visible = nom ~= "pause"
	tailler()
	for n, v in vues do
		v.Visible = n == nom
	end
	fenetre.ouvrir()
	Kit.viser(premiers[nom])
end
function MenuJeu.fermer()
	if ouvert then
		ouvert = false
		page.Enabled = false
		Contexte.bloque = false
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
	montrer("pause")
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
	Kit.teindre("parametres")
	local voile = Kit.fond(racine, D(-0.5, 0, -0.5, 0), UDim2.fromScale(2, 2), C.Contour, 0.4, { Active = true })
	voile.Name = "Voile"
	fenetre = Kit.fenetre(racine, "Pause", D(0.5, 0, 0.5, 20), D2(460, 420), MenuJeu.fermer, V2(0.5, 0.5))
	fenetre.retour.o.Activated:Connect(function()
		montrer("pause")
	end)
	for _, n in { "pause", "reglages", "quitter" } do
		vues[n] = Kit.cadre(fenetre.zone, nil, nil, { Name = "Vue_" .. n, Visible = false })
	end
	-- Pause : trois gros boutons.
	local v = vues.pause
	for i, x in {
		{ "Reprendre", "REPRENDRE", "jouer", "vert", MenuJeu.fermer },
		{ "Reglages", "RÉGLAGES", "parametres", "bleu", function()
			montrer("reglages")
		end },
		{ "Quitter", "QUITTER LA PARTIE", "porte", "rouge", function()
			montrer("quitter")
		end },
	} :: { { any } } do
		local b = Kit.bouton(v, { nom = x[1], texte = x[2], icone = x[3], style = x[4], taille = 27, tailleIcone = 56, rayon = 20, relief = 8, contour = 4.4, pos = D(0, 4, (i - 1) / 3.35, 4), dim = D(1, -8, 1 / 3.35, -14), action = x[5] })
		if i == 1 then
			premiers.pause = b.o
			premiers.reglages = fenetre.retour.o
		end
	end
	Kit.texte(v, "Les titans, eux, continuent.", 17, { x = "c", couleur = C.TexteDoux, pos = UDim2.fromScale(0, 1), ancre = V2(0, 1), dim = D(1, 0, 0, 26) })
	Parametres.construire(vues.reglages)
	-- Quitter : on prévient avant.
	local q = vues.quitter
	Kit.texte(q, "Tu perds les récompenses de cette partie. Ton escouade continue sans toi.", 22, { x = "c", plis = true, pos = D2(10, 4), dim = D(1, -20, 1, -90) })
	Kit.bouton(q, { nom = "Partir", texte = "QUITTER", style = "rouge", taille = 23, rayon = 18, pos = D(0, 4, 1, -4), ancre = V2(0, 1), dim = D(0.5, -12, 0, 66), action = function()
		MenuJeu.fermer()
		Reseau.Demande:FireServer("retour")
	end })
	premiers.quitter = Kit.bouton(q, { nom = "Rester", texte = "RESTER", style = "vert", taille = 25, rayon = 18, pos = D(1, -4, 1, -4), ancre = V2(1, 1), dim = D(0.5, -12, 0, 66), action = function()
		montrer("pause")
	end }).o
	Kit.teindre("missions")
	Kit.selonEcran(tailler)
	Contexte.sur("appui", function(action: string)
		if action == "menu" then
			MenuJeu.basculer()
		elseif action == "retour" and ouvert then
			if vues.pause.Visible then
				MenuJeu.fermer()
			else
				montrer("pause")
			end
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
