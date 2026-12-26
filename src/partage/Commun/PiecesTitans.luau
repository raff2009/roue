--!strict
-- Ce qui complète les titans jouables : os de la transformation, armes, et peaux de rechange.
-- Lu par le jeu (Pieces) et par l'INSTALLER. Taille des formes : celle des gabarits.
local rgb = Color3.fromRGB
return {
	Taille = 10,
	Formes = { "os_long", "os_double", "os_crane", "os_cage", "os_bassin", "os_main", "os_pied", "arme_manche", "arme_pommeau", "arme_tete", "arme_pic", "arme_poignee", "arme_garde", "arme_lame", "plaque_1", "plaque_2", "plaque_3", "plaque_4", "plaque_5", "croc", "main_mordue", "boule_vive1", "boule_vive2", "boule_filets", "nuage_1", "nuage_2", "nuage_3", "nuage_4", "champignon_tete", "champignon_pied", "collerette", "ciel_1", "ciel_2", "ciel_3", "ciel_4" },
	-- Les skins fournis avec le jeu (voir Config/Skins) : leurs morceaux et la couleur de chacun.
	Parures = {
		lame_gunblade = { poignee = rgb(52, 53, 56), bas = rgb(178, 181, 186), haut = rgb(178, 181, 186), reflet = 0.12 },
		equipement_odm = { dos = rgb(196, 198, 202), caisseG = rgb(186, 188, 193), caisseD = rgb(186, 188, 193), bonbonneG = rgb(208, 210, 214), bonbonneD = rgb(208, 210, 214), reflet = 0.1 },
	} :: { [string]: { [string]: any } },
	Peaux = { "assaillant_muscle", "feminin_muscle", "cuirasse_muscle", "colossal_muscle", "bestial_muscle", "marteau_muscle", "cuirasse_fissure", "cuirasse_brise", "assaillant_rage" },
	Lueurs = { assaillant_rage = "assaillant_lueur" } :: { [string]: string }, -- ce qui brille tout seul sur une peau
}
