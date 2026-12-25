--!strict
-- Raids. Un nouveau raid = un modèle (Config/Titans), une ligne ici et un module dans Serveur/Boss.
local Colossal = require(script.Parent.ColossalConfig)
return {
	Ordre = { "assaillant", "feminin", "cuirasse", "colossal" }, -- ordre d'affichage
	Phases = { 0.70, 0.35 }, -- part de vie où commencent les phases 2 et 3
	SeuilRecompense = 0.05, -- part des dégâts à faire pour être récompensé
	Garantie = 12, -- raids gagnés sans sérum avant d'en recevoir un à coup sûr
	CristauxDoublon = 150, -- cristaux donnés si on a déjà le sérum
	VieParJoueur = 0.55, -- vie ajoutée au boss par joueur en plus
	TempsMax = 1200, -- durée maximale d'un raid, en secondes
	Rangs = {
		C = { vie = 1, degats = 0.8, or_ = 180, xp = 90, cristaux = 4, chances = { commun = 55, rare = 34, epique = 9, legendaire = 2, mythique = 0 } }, -- raid facile
		B = { vie = 1.9, degats = 1.1, or_ = 600, xp = 300, cristaux = 14, chances = { commun = 20, rare = 45, epique = 25, legendaire = 9, mythique = 1 } }, -- raid moyen
		A = { vie = 3.2, degats = 1.45, or_ = 2000, xp = 950, cristaux = 55, chances = { commun = 0, rare = 30, epique = 40, legendaire = 24, mythique = 6 } }, -- raid difficile
	} :: { [string]: any },
	Boss = {
		assaillant = { vie = 1500, taille = 54, map = "quartiers", vitesse = 22, course = 46, rotation = 2.4, delai = 0.9, rarete = "epique", serum = { C = 8, B = 20, A = 45 } }, -- 15 m, chances de sérum en %
		feminin = { vie = 1400, taille = 50, map = "foret", vitesse = 24, course = 52, rotation = 2.8, delai = 0.85, rarete = "epique", serum = { C = 8, B = 20, A = 45 } }, -- 14 m
		cuirasse = { vie = 1700, taille = 54, map = "villehaute", vitesse = 17, course = 34, rotation = 1.6, delai = 1.2, rarete = "legendaire", serum = { C = 4, B = 12, A = 30 } }, -- 15 m
		colossal = { vie = 2400, taille = Colossal.Taille, map = "rempart", vitesse = 9, course = 11, rotation = 0.5, delai = 2, rarete = "mythique", serum = { C = 2, B = 6, A = 18 } }, -- il dépasse le mur
	} :: { [string]: any },
	-- Attaques et particularités de chaque boss
	Assaillant = {
		combos = { { "direct", "direct", "crochet" }, { "crochet", "uppercut" }, { "direct", "crochet", "marteau" }, { "coup_pied", "direct" } }, -- suites de coups
		attaques = { "direct", "crochet", "uppercut", "coup_pied", "marteau", "saut", "attraper" }, -- coups isolés
		rage = 0.30, -- part de vie où il enrage
		rageVitesse = 1.3, -- multiplicateur de vitesse en rage
	},
	Cuirasse = {
		attaques = { "direct", "crochet", "marteau", "coup_pied", "ecraser" }, -- coups
		articulations = 2, -- articulations à casser pour ouvrir la nuque
		ouverture = 13, -- secondes pendant lesquelles la nuque reste ouverte
		delaiCharge = 13, -- secondes entre deux charges
		dureeCharge = 3, -- durée d'une charge
		vitesseCharge = 92, -- vitesse de la charge
		degatsCharge = 44, -- dégâts de la charge
	},
	Feminin = {
		attaques = { "coude", "genou", "pied_retourne", "balayage_jambe", "attraper", "saut" }, -- coups souples
		garde = 0.9, -- distance (part de sa taille) à laquelle elle protège sa nuque
		dureeGarde = 5, -- secondes de protection
		repit = 5, -- secondes avant de pouvoir protéger de nouveau
		durcir = 4, -- secondes durcie
		delaiDurcir = 20, -- secondes entre deux durcissements
		alerteCable = 0.85, -- secondes pour décrocher quand elle attrape un câble
		degatsCable = 30, -- dégâts si on n'a pas décroché
	},
	Colossal = {
		attaques = { "balayage", "marteau", "direct", "attraper" }, -- grands gestes lents
		delaiVapeur = 17, -- secondes entre deux jets de vapeur
		dureeVapeur = 3.4, -- durée du jet
		rayonVapeur = 150, -- taille du nuage
		degatsVapeur = 9, -- dégâts par seconde dans la vapeur
	},
}
