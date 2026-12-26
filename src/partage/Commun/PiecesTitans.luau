--!strict
-- Ce qui complète les titans jouables : os de la transformation, armes, et peaux de rechange.
-- Lu par le jeu (Pieces) et par l'INSTALLER. Taille des formes : celle des gabarits.
local rgb = Color3.fromRGB
return {
	Taille = 10,
	-- Les arbres des alentours (outils/decor/alentours.py) : chacun en plusieurs couches de couleur.
	Alentours = {
		al_rond = { "tronc", "feuilles", "clair" }, al_haut = { "tronc", "feuilles", "clair" }, al_large = { "tronc", "feuilles", "clair" },
		al_sapin = { "tronc", "feuilles", "clair" }, al_geant = { "tronc", "feuilles", "clair" },
		al_massif = { "feuilles", "clair" }, al_massif_b = { "feuilles", "clair" },
	} :: { [string]: { string } },
	Formes = { "os_long", "os_double", "os_crane", "os_cage", "os_bassin", "os_main", "os_pied", "arme_manche", "arme_pommeau", "arme_tete", "arme_pic", "arme_poignee", "arme_garde", "arme_lame", "plaque_1", "plaque_2", "plaque_3", "plaque_4", "plaque_5", "croc", "main_mordue", "boule_vive1", "boule_vive2", "boule_filets", "nuage_1", "nuage_2", "nuage_3", "nuage_4", "champignon_tete", "champignon_pied", "collerette", "ciel_1", "ciel_2", "ciel_3", "ciel_4", "ciel_5" },
	-- Les lames et l'équipement de tous les soldats : leurs morceaux et la couleur de chacun. Le motif des lames vient de Config/Camouflages.
	Parures = {
		lame_soldat = { monture = rgb(142, 146, 154), crosse = rgb(96, 58, 34), bas = rgb(196, 202, 210), haut = rgb(196, 202, 210), reflet = 0.1 },
		equipement_odm = { dos = rgb(136, 140, 148), caisseG = rgb(152, 156, 164), caisseD = rgb(152, 156, 164), bonbonneG = rgb(172, 128, 70), bonbonneD = rgb(172, 128, 70), reflet = 0.08 },
	} :: { [string]: { [string]: any } },
	Peaux = { "assaillant_muscle", "feminin_muscle", "cuirasse_muscle", "colossal_muscle", "bestial_muscle", "marteau_muscle", "cuirasse_fissure", "cuirasse_brise", "assaillant_rage" },
	Lueurs = { assaillant_rage = "assaillant_lueur" } :: { [string]: string }, -- ce qui brille tout seul sur une peau
}
