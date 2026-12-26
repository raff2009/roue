--!strict
-- LES RÉCOMPENSES DES MISSIONS. Toutes les chances sont ici, et nulle part ailleurs.
-- Une chance s'écrit entre 0 et 1 : 0.05 = 5 %, 0.001 = 0,1 % (1 fois sur 1000), 0 = jamais.
-- Les récompenses des raids sont dans Config/Raids.
return {
	Rangs = {
		C = { -- facile : les premières missions
			or_ = 100, -- or gagné à chaque victoire
			xp = 50, -- XP gagnée à chaque victoire
			cristaux = { chance = 0.05, nombre = 5 }, -- 5 % de chance de gagner 5 cristaux
			potion = 0.03, -- 3 % de chance de gagner une potion de 15 minutes
			materiel = { chance = 0.05, rarete = "commun" }, -- 5 % de chance de gagner une pièce de matériel commune
			skins = {}, -- SKINS : aucun en rang C
			familles = { commun = 0.04, rare = 0.01 }, -- FAMILLES : 4 % commune, 1 % rare (voir Config/Familles)
			serum = 0, -- SÉRUM : impossible en rang C
		},
		B = { -- moyen
			or_ = 250, -- or
			xp = 120, -- XP
			cristaux = { chance = 0.15, nombre = 10 }, -- 15 % de chance de gagner 10 cristaux
			potion = 0.06, -- 6 % de chance de gagner une potion
			materiel = { chance = 0.04, rarete = "rare" }, -- 4 % de chance de gagner une pièce de matériel rare
			skins = { epique = 0.03 }, -- SKINS : 3 % de chance d'un skin épique
			familles = { commun = 0.04, rare = 0.04, epique = 0.01, legendaire = 0.002 }, -- FAMILLES : 4 % commune, 4 % rare, 1 % épique, 0,2 % légendaire
			serum = 0.001, -- SÉRUM : 0,1 %, une fois sur 1000
		},
		A = { -- très difficile
			or_ = 600, -- or
			xp = 300, -- XP
			cristaux = { chance = 0.30, nombre = 20 }, -- 30 % de chance de gagner 20 cristaux
			potion = 0.10, -- 10 % de chance de gagner une potion
			materiel = { chance = 0.02, rarete = "epique" }, -- 2 % de chance de gagner une pièce de matériel épique
			skins = { epique = 0.05, legendaire = 0.02, mythique = 0.005 }, -- SKINS : 5 % épique, 2 % légendaire, 0,5 % mythique
			familles = { commun = 0.02, rare = 0.05, epique = 0.03, legendaire = 0.01, mythique = 0.002 }, -- FAMILLES : 2 % commune, 5 % rare, 3 % épique, 1 % légendaire, 0,2 % mythique (Ackerman)
			serum = 0.003, -- SÉRUM : 0,3 %, environ une fois sur 333
		},
		-- Un rang plus dur un jour ? Copie la ligne A, donne-lui une chance de sérum plus haute, et ajoute le rang
		-- dans Config/Ennemis (ses titans), Config/Noms (son nom) et Config/Missions (Ordre).
	} :: { [string]: any },
	-- BIENTÔT : des récompenses annoncées en silhouette, sans aucune chance écrite, tant que leur modèle n'est pas dans le jeu.
	-- Efface une ligne le jour où tes skins sont prêts (et donne leur chance plus haut, dans « skins »).
	Bientot = {
		{ nom = "Skins rares", icone = "equipement", rangs = { C = true } }, -- skins communs et rares : aucun modèle pour l'instant
		{ nom = "Sacs à dos", icone = "sac", rangs = { B = true, A = true } }, -- sacs à dos : aucun modèle pour l'instant
	} :: { any },
	Potions = { "potion_xp_15", "potion_or_15" }, -- potions que l'on peut gagner en mission (une au hasard)

	-- GARANTIE : un sérum offert après trop de missions B ou A sans en gagner. Éteinte. Mets active = true pour l'allumer.
	Garantie = { active = false, missions = 600 }, -- nombre de missions sans sérum avant d'en recevoir un

	-- ÉTOILES : une au départ. Trois objectifs : le temps, les titans abattus, ne pas tomber. 2 réussis = 2 étoiles, 3 réussis = 3 étoiles.
	Etoiles = {
		bonus = { 1, 1.25, 1.5 }, -- or et XP multipliés avec 1, 2 et 3 étoiles
		temps = { C = 480, B = 780, A = 1080 } :: { [string]: number }, -- secondes à ne pas dépasser
		titans = 0.5, -- part des titans à abattre toi-même (1 = ta part exacte de l'équipe, 0.5 = la moitié de ta part)
		chutes = 0, -- nombre de fois où tu peux tomber
	},
	PremiereVictoire = 2, -- or et XP de la première victoire du jour (2 = doublés)
	Defaite = 0.35, -- part de l'or et de l'XP gardée si la mission est perdue, selon les titans déjà abattus (0 = rien)
	Activite = 0.2, -- part de la mission où il faut bouger ou se battre. En dessous, aucune récompense
	RangA = 10, -- missions de rang B à réussir pour débloquer le rang A
	RangALibreDansStudio = true, -- dans Studio, le rang A est ouvert pour tester
}
