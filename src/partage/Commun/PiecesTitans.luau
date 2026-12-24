--!strict
-- Ce qui complète les titans jouables : os de la transformation, armes, et peaux de rechange.
-- Lu par le jeu (Pieces) et par l'INSTALLER. Taille des formes : celle des gabarits.
return {
	Taille = 10,
	Formes = { "os_long", "os_double", "os_crane", "os_cage", "os_bassin", "os_main", "os_pied", "arme_epee", "arme_marteau", "croc" },
	Peaux = { "assaillant_muscle", "feminin_muscle", "cuirasse_muscle", "colossal_muscle", "bestial_muscle", "marteau_muscle", "cuirasse_fissure", "cuirasse_brise", "assaillant_rage" },
	Lueurs = { assaillant_rage = "assaillant_lueur" } :: { [string]: string }, -- ce qui brille tout seul sur une peau
}
