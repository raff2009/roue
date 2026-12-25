--!strict
-- Un emplacement par son. Les « rbxasset:// » sont des remplaçants fournis par Roblox.
-- Pour mettre les sons du jeu (dossier assets/sons) : importe-les, puis glisse les objets Sound dans
-- ReplicatedStorage > Sons en gardant leur nom (« lame », « gaz »...). Ils remplacent ceux d'ici tout seuls.
type Son = { id: string, volume: number, vitesse: number?, boucle: boolean?, portee: number?, groupe: string? }
local S = "rbxasset://sounds/"
return {
	cable_part = { id = S .. "Rocket whoosh 01.wav", volume = 0.35, vitesse = 1.9 }, -- le grappin part
	cable_accroche = { id = S .. "snap.mp3", volume = 0.6, vitesse = 0.9 }, -- le grappin se plante
	cable_pierre = { id = S .. "collide.wav", volume = 0.4, vitesse = 1.8 }, -- le grappin mord la pierre
	cable_bois = { id = S .. "snap.mp3", volume = 0.6, vitesse = 0.7 }, -- le grappin entre dans le bois
	cable_chair = { id = S .. "hit.wav", volume = 0.5, vitesse = 0.7 }, -- le grappin se plante dans un titan
	cable_rate = { id = S .. "swoosh.wav", volume = 0.35, vitesse = 0.8 }, -- rien à portée, le câble revient
	cable_retour = { id = S .. "swoosh.wav", volume = 0.3, vitesse = 1.4 }, -- le câble revient
	decrochage_parfait = { id = S .. "electronicpingshort.wav", volume = 0.35, vitesse = 1.6 }, -- bonus de décrochage
	gaz = { id = S .. "action_falling.ogg", volume = 0.7, vitesse = 1.7, boucle = true }, -- souffle du gaz
	gaz_depart = { id = S .. "Rocket whoosh 01.wav", volume = 0.55, vitesse = 1.1 }, -- coup de gaz sec au départ
	gaz_plein = { id = S .. "action_falling.ogg", volume = 0.5, vitesse = 2.4 }, -- la bonbonne neuve souffle
	gaz_alerte = { id = S .. "electronicpingshort.wav", volume = 0.25, vitesse = 0.7 }, -- gaz sous 10 %
	valve = { id = S .. "switch.wav", volume = 0.6, vitesse = 0.7 }, -- valve qu'on tourne
	fourreau = { id = S .. "unsheath.wav", volume = 0.4, vitesse = 1.5 }, -- lame qui claque dans le fourreau
	vent = { id = S .. "action_falling.ogg", volume = 0.5, vitesse = 0.8, boucle = true }, -- vent de la vitesse
	saut = { id = S .. "action_jump.mp3", volume = 0.4 }, -- saut
	double_saut = { id = S .. "Rocket whoosh 01.wav", volume = 0.4, vitesse = 1.4 }, -- double saut et bond
	reception = { id = S .. "action_jump_land.mp3", volume = 0.6 }, -- atterrissage
	glissade = { id = S .. "action_get_up.mp3", volume = 0.5, vitesse = 0.8 }, -- glissade et roulade
	lame = { id = S .. "swordslash.wav", volume = 0.5 }, -- coup dans le vide
	lame_lourde = { id = S .. "swordslash.wav", volume = 0.75, vitesse = 0.72 }, -- coup chargé
	lame_prete = { id = S .. "electronicpingshort.wav", volume = 0.18, vitesse = 2.4 }, -- coup prêt
	lame_casse = { id = S .. "glassbreak.wav", volume = 0.9, vitesse = 1.35 }, -- la lame casse
	lame_tombe = { id = S .. "collide.wav", volume = 0.35, vitesse = 2.2, portee = 90 }, -- bout de lame au sol
	bonbonne_tombe = { id = S .. "collide.wav", volume = 0.5, vitesse = 0.9, portee = 110 }, -- bonbonne qui roule
	lance_part = { id = S .. "Rocket shot.wav", volume = 0.7, vitesse = 1.1, portee = 320 }, -- départ d'une lance
	lance_vol = { id = S .. "Rocket whoosh 01.wav", volume = 0.5, vitesse = 1, portee = 260 }, -- la lance file
	lance_plante = { id = S .. "collide.wav", volume = 0.8, vitesse = 0.9, portee = 320 }, -- la lance se plante
	lance_bip = { id = S .. "clickfast.wav", volume = 0.5, vitesse = 1.2, portee = 200 }, -- la mèche
	lance_explose = { id = S .. "impact_explosion_03.mp3", volume = 1, vitesse = 1, portee = 900 }, -- explosion
	lance_recharge = { id = S .. "unsheath.wav", volume = 0.6, vitesse = 0.7 }, -- lances neuves sur les bras
	lame_touche = { id = S .. "swordlunge.wav", volume = 0.7, vitesse = 0.85 }, -- coup réussi
	lame_rebond = { id = S .. "collide.wav", volume = 0.6, vitesse = 1.5 }, -- la lame rebondit
	lame_change = { id = S .. "unsheath.wav", volume = 0.6 }, -- nouvelles lames
	nuque_tranchee = { id = S .. "glassbreak.wav", volume = 0.9, vitesse = 0.75, portee = 500 }, -- nuque tranchée
	pas_titan = { id = S .. "bass.wav", volume = 0.9, vitesse = 0.55, portee = 380 }, -- pas d'un titan
	coup_titan = { id = S .. "collide.wav", volume = 1, vitesse = 0.45, portee = 420 }, -- impact d'un titan
	cri_titan = { id = S .. "bass.wav", volume = 1, vitesse = 0.3, portee = 600 }, -- grondement
	effondrement = { id = S .. "impact_explosion_03.mp3", volume = 0.8, vitesse = 0.7, portee = 500 }, -- un titan s'effondre
	maison_brisee = { id = S .. "impact_explosion_03.mp3", volume = 0.7, vitesse = 1, portee = 400 }, -- une maison s'écroule
	bois_brise = { id = S .. "collide.wav", volume = 0.7, vitesse = 0.7, portee = 220 }, -- un tonneau ou un étal écrasé
	tuile = { id = S .. "glassbreak.wav", volume = 0.3, vitesse = 0.7, portee = 90 }, -- une tuile se casse au sol
	pluie = { id = S .. "action_falling.ogg", volume = 0.35, vitesse = 2.6, boucle = true }, -- pluie continue
	vent_monde = { id = S .. "action_falling.ogg", volume = 0.28, vitesse = 0.5, boucle = true }, -- souffle du vent sur la map
	oiseaux_envol = { id = "", volume = 0.6, portee = 160 }, -- une volée d'oiseaux part
	cheval = { id = "", volume = 0.7, portee = 180 }, -- hennissement
	poule = { id = "", volume = 0.5, portee = 80 }, -- poule affolée
	cri_habitant = { id = "", volume = 0.7, portee = 160 }, -- un homme s'enfuit en criant
	cri_habitante = { id = "", volume = 0.7, portee = 160 }, -- une femme s'enfuit en criant
	caisse = { id = S .. "switch.wav", volume = 0.6 }, -- ravitaillement
	degats = { id = S .. "hit.wav", volume = 0.6, vitesse = 0.8 }, -- le joueur est touché
	cloche = { id = S .. "electronicpingshort.wav", volume = 0.8, vitesse = 0.35, portee = 600 }, -- cloche du clocher
	serum_souffle = { id = S .. "action_falling.ogg", volume = 0.4, vitesse = 0.5 }, -- respiration
	serum_declic = { id = S .. "switch.wav", volume = 0.8, vitesse = 0.8 }, -- seringue dans la valve
	serum_coeur = { id = S .. "bass.wav", volume = 0.8, vitesse = 0.8 }, -- battement
	serum_sceau = { id = S .. "glassbreak.wav", volume = 0.7, vitesse = 1.4 }, -- le sceau se brise
	serum_eclair = { id = S .. "impact_explosion_03.mp3", volume = 1, vitesse = 0.8, portee = 900 }, -- éclair
	serum_trouve = { id = S .. "victory.wav", volume = 0.9, vitesse = 0.7, groupe = "interface" }, -- un sérum trouvé en mission
	serum_gronde = { id = S .. "bass.wav", volume = 1, vitesse = 0.35, portee = 700 }, -- le titan s'assemble
	cristaux = { id = S .. "glassbreak.wav", volume = 0.5, vitesse = 1.9 }, -- cristaux du poing durci
	explosion = { id = S .. "impact_explosion_03.mp3", volume = 1, vitesse = 0.5, portee = 1200 }, -- grande explosion
	vapeur = { id = S .. "action_falling.ogg", volume = 0.6, vitesse = 2.2, portee = 300 }, -- vapeur d'un titan
	ui_survol = { id = S .. "clickfast.wav", volume = 0.15, vitesse = 1.5, groupe = "interface" }, -- survol d'un bouton
	ui_clic = { id = S .. "switch.wav", volume = 0.35, vitesse = 1.2, groupe = "interface" }, -- clic
	ui_refus = { id = S .. "switch.wav", volume = 0.3, vitesse = 0.6, groupe = "interface" }, -- bouton bloqué
	ui_compte = { id = S .. "clickfast.wav", volume = 0.12, vitesse = 2.2, groupe = "interface" }, -- un nombre qui défile
	ui_recompense = { id = S .. "electronicpingshort.wav", volume = 0.4, groupe = "interface" }, -- récompense dévoilée
	ui_etoile = { id = S .. "electronicpingshort.wav", volume = 0.5, groupe = "interface" }, -- une étoile s'allume
	ui_niveau = { id = S .. "victory.wav", volume = 0.35, vitesse = 1.5, groupe = "interface" }, -- niveau gagné
	ui_carte = { id = S .. "swoosh.wav", volume = 0.3, vitesse = 1.5, groupe = "interface" }, -- une carte arrive
	ui_victoire = { id = S .. "victory.wav", volume = 0.5, groupe = "interface" }, -- victoire
	musique_accueil = { id = "", volume = 0.5, boucle = true, groupe = "musique" }, -- à importer : assets/sons/musique_accueil.ogg
	musique_calme = { id = "", volume = 0.4, boucle = true, groupe = "musique" }, -- à importer : assets/sons/musique_calme.ogg
	musique_combat = { id = "", volume = 0.45, boucle = true, groupe = "musique" }, -- à importer : assets/sons/musique_combat.ogg
} :: { [string]: Son }
