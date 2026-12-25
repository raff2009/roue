--!strict
-- L'état du joueur, partagé par tous les fichiers du client, et de petits signaux internes.
local Players = game:GetService("Players")
local Qualites = require(game:GetService("ReplicatedStorage"):WaitForChild("Vertige").Config.Monde).Qualites
local Contexte = {}

Contexte.joueur = Players.LocalPlayer :: Player
Contexte.ecran = "menu" -- "menu", "chargement", "jeu" ou "resultats"
Contexte.pageOuverte = nil :: string? -- la page ouverte à l'accueil
Contexte.profil = nil :: any -- dernier profil reçu du serveur
Contexte.options = { volume = 0.8, musique = 0.7, sonDecor = 1, sonEquipement = 1, sonTitans = 1, sonInterface = 1, sousTitres = false, sensibilite = 1, flashs = false, secousses = true, inclinaison = true, ralentis = true, inverser = false, qualiteAuto = true, qualite = "haute" } :: { [string]: any }
Contexte.reglages = nil :: any -- réglages de la partie en cours
Contexte.carte = nil :: any -- description de la map
Contexte.idMap = "" -- identifiant de la map
Contexte.boss = nil :: any -- { id, taille } pendant un raid
Contexte.fini = false -- la partie est terminée
Contexte.resultats = nil :: any -- derniers résultats reçus
Contexte.debut = 0 -- heure serveur du début de la partie
Contexte.armes = { lame = 100, paires = 3, jauge = 0, lances = 4, G = true, D = true, arme = "lames" } :: any
Contexte.economie = 1 -- coût du gaz dans cette mission (0,5 = deux fois moins cher)
Contexte.immobile = false -- pendant un ravitaillement ou une scène : les touches ne bougent plus le soldat
Contexte.ravitaillable = false -- posé près d'une caisse, avec quelque chose à recharger
Contexte.vies = 4
Contexte.gazMax = 100
Contexte.portee = 1
Contexte.perso = nil :: Model?
Contexte.racine = nil :: BasePart?
Contexte.humanoide = nil :: Humanoid?
Contexte.vivant = false
Contexte.pris = nil :: any -- { id, cote, clics, reste, fin } quand un titan nous tient
Contexte.enScene = false -- pendant la transformation
Contexte.cinema = false -- le dernier titan tombe au ralenti : l'affichage se cache, mais on garde la main
Contexte.forme = nil :: any -- { id, fin, vie, p1, p2 } quand on est en titan
Contexte.sansTitans = false -- vrai si Roblox a refusé tes modèles : la partie ne se lance pas sans eux
Contexte.bloque = false -- vrai quand un menu est ouvert en jeu

local ecoutes: { [string]: { (...any) -> () } } = {}
function Contexte.sur(nom: string, f: (...any) -> ())
	ecoutes[nom] = ecoutes[nom] or {}
	table.insert(ecoutes[nom], f)
end
function Contexte.dire(nom: string, ...: any)
	local liste = ecoutes[nom]
	if not liste then
		return
	end
	for _, f in liste do
		task.spawn(f, ...)
	end
end

-- Ce qui s'affiche selon la qualité d'image choisie (Config/Monde, Qualites).
function Contexte.qualite(): { [string]: number }
	return Qualites[Contexte.options.qualite] or Qualites.haute
end

function Contexte.enJeu(): boolean
	return Contexte.ecran == "jeu" and Contexte.vivant and Contexte.racine ~= nil and (Contexte.racine :: BasePart).Parent ~= nil
end

-- À appeler avant de lancer une partie : faux, avec une explication à l'écran, si les titans ne sont pas chargés.
function Contexte.titansPrets(): boolean
	if Contexte.sansTitans then
		Contexte.dire("sansTitans")
		return false
	end
	return true
end

-- Force des secousses et des flashs selon les options.
function Contexte.confort(): number
	return if Contexte.options.secousses == false or Contexte.options.flashs == true then 0.15 else 1
end

return Contexte
