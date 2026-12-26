--!strict
-- LES CAMOUFLAGES DE LAMES. Chacun est VIVANT : le motif bouge tout seul sur la lame, avec ses petites particules et sa traînée.
-- Le motif est calculé par le jeu : aucune image à importer. Ils se gagnent dans les coffres et se portent dans l'inventaire (voir Config/Skins).
--
--   motif     : metal, feu, lave, eau, eclair, verdure, givre, taches, damas, bulles, petales, or, galaxie, aurore ou ombre
--   couleurs  : de la plus sombre à la plus claire. Change-les pour faire une variante (exemple : le feu bleu)
--   trainee   : couleur de la trace laissée par la lame quand tu frappes
--   effet     : (facultatif) petites particules le long de la lame : flamme, braise, etincelle, goutte, feuille, flocon, bulle, petale, etoile ou fumee
--   lueur     : (facultatif) lumière autour de la lame, de 0 à 1
--   vitesse   : vitesse du motif (1 = normale)
local h = Color3.fromHex
return {
	Images = 20, -- nombre d'images de l'animation (plus il y en a, plus c'est fluide, et plus c'est long à préparer)
	Cadence = 13, -- images par seconde
	Largeur = 24, -- points en travers de la lame
	Hauteur = 320, -- points le long de la lame
	Distance = 120, -- au-delà, en studs, le motif s'arrête de bouger (ça ne se voit plus)

	Liste = {
		-- Couleurs simples
		acier = { motif = "metal", couleurs = { h("8D96A2"), h("E9F0F8") }, trainee = h("F0F6FF"), vitesse = 0.6 }, -- la lame de départ
		rouge = { motif = "metal", couleurs = { h("7A0D18"), h("FF5A5F") }, trainee = h("FF8A8A"), vitesse = 0.6 },
		bleu = { motif = "metal", couleurs = { h("0B2C7A"), h("5AA2FF") }, trainee = h("9CC8FF"), vitesse = 0.6 },
		noir = { motif = "metal", couleurs = { h("111318"), h("5C6470") }, trainee = h("AEB6C4"), vitesse = 0.6 },
		bronze = { motif = "metal", couleurs = { h("5A3418"), h("E2A664") }, trainee = h("FFD9A8"), vitesse = 0.6 },
		-- Motifs
		militaire = { motif = "taches", couleurs = { h("26301D"), h("4B5A31"), h("7C7A4A"), h("A89C72") }, trainee = h("C9D2A0"), vitesse = 0.5 },
		verdure = { motif = "verdure", couleurs = { h("12310F"), h("2F7A24"), h("7CCB45"), h("F4F08A") }, trainee = h("B8F58A"), effet = "feuille", vitesse = 0.6 },
		damas = { motif = "damas", couleurs = { h("2B2F36"), h("767F8C"), h("E3EAF2") }, trainee = h("F0F6FF"), vitesse = 0.5 },
		eau = { motif = "eau", couleurs = { h("04356B"), h("1286C9"), h("8CF1FF"), h("FFFFFF") }, trainee = h("9BE9FF"), effet = "goutte", vitesse = 0.8 },
		givre = { motif = "givre", couleurs = { h("2C6FA8"), h("9FDDF6"), h("FFFFFF") }, trainee = h("DFF7FF"), effet = "flocon", lueur = 0.3, vitesse = 0.6 },
		poison = { motif = "bulles", couleurs = { h("0C3A12"), h("35B02A"), h("C8FF4A") }, trainee = h("BEFF5A"), effet = "bulle", lueur = 0.4, vitesse = 0.7 },
		cerisier = { motif = "petales", couleurs = { h("3A1430"), h("8E3465"), h("FF9CC8"), h("FFE6F1") }, trainee = h("FFC2DD"), effet = "petale", vitesse = 0.7 },
		eclair = { motif = "eclair", couleurs = { h("070B2A"), h("2446D8"), h("7FD0FF"), h("FFFFFF") }, trainee = h("9AD4FF"), effet = "etincelle", lueur = 0.8, vitesse = 1 },
		feu = { motif = "feu", couleurs = { h("2A0400"), h("C22400"), h("FF8A12"), h("FFF3B0") }, trainee = h("FFB054"), effet = "flamme", lueur = 0.9, vitesse = 1.2 },
		feu_bleu = { motif = "feu", couleurs = { h("02062A"), h("0B3BD6"), h("35B8FF"), h("EAFCFF") }, trainee = h("7CCBFF"), effet = "flamme", lueur = 0.9, vitesse = 1.2 },
		lave = { motif = "lave", couleurs = { h("140A08"), h("3A1C14"), h("FF4A0A"), h("FFE27A") }, trainee = h("FF8A3C"), effet = "braise", lueur = 0.8, vitesse = 0.6 },
		or_vivant = { motif = "or", couleurs = { h("6B3E06"), h("E0A21C"), h("FFF2A8") }, trainee = h("FFE07A"), effet = "etincelle", lueur = 0.5, vitesse = 0.7 },
		galaxie = { motif = "galaxie", couleurs = { h("06021C"), h("4A1A9E"), h("E055D6"), h("FFFFFF") }, trainee = h("C79BFF"), effet = "etoile", lueur = 0.7, vitesse = 0.6 },
		aurore = { motif = "aurore", couleurs = { h("FFFFFF") }, trainee = h("FFFFFF"), effet = "etoile", lueur = 0.7, vitesse = 0.8 }, -- toutes les couleurs de l'arc-en-ciel
		ombre = { motif = "ombre", couleurs = { h("020104"), h("1B0A33"), h("8A35FF"), h("E3B8FF") }, trainee = h("9A5CFF"), effet = "fumee", lueur = 0.5, vitesse = 0.9 },
	} :: { [string]: any },
}
