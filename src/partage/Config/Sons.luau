--!strict
-- TOUS LES SONS DU JEU SONT ICI.
--
-- Il n'y a que 5 fichiers à importer dans Roblox (dossier assets/sons). Chacun contient des dizaines de sons rangés à la suite.
-- Après l'import, copie le numéro de chaque fichier et colle-le entre les guillemets juste en dessous. C'est tout.
-- Tant que c'est vide, le jeu joue sa version légère dans Studio, et des sons fournis par Roblox une fois publié.
local Sons = {}

Sons.Planches = {
	equipement = "", -- lames, gaz, câbles, lances, boutons des menus
	titans = "", -- pas, coups, cris, transformations
	decor = "", -- ville, forêt, rempart, pluie, animaux, cloches
	musique_lobby = "", -- accueil, lobby, scène du sérum
	musique_combat = "", -- mission, raids, victoire, défaite
} :: { [string]: string }

-- LE MIXAGE
Sons.Reglages = {
	MaxEnMemeTemps = 36, -- nombre de sons joués en même temps, au maximum
	MaxTelephone = 22, -- la même limite sur téléphone
	MaxParSon = 5, -- le même son ne se superpose jamais plus de fois que ça
	Varie = 0.05, -- la hauteur change un peu à chaque fois (0,05 = 5 %)
	VarieVolume = 0.1, -- le volume aussi
	BaisseMusique = 0.4, -- pendant un cri ou une transformation, la musique descend à 40 %
	BaisseDecor = 0.45, -- et le décor à 45 %
	VitesseDuSon = 1225, -- en studs par seconde : une explosion lointaine arrive en retard
	RetardMax = 1.5, -- jamais plus de retard que ça, en secondes
	Etouffe = 520, -- plus ce nombre est petit, plus les sons lointains deviennent sourds
	Volumes = { musique = 0.8, decor = 0.9, equipement = 1, titans = 1, interface = 0.9 }, -- équilibre de départ entre les catégories
	MonteeCombat = 1.6, -- secondes pour que la musique de combat arrive
	DescenteCombat = 5, -- secondes pour qu'elle reparte
	Fondu = 2.2, -- secondes entre deux musiques ou deux ambiances
	DistanceTension = 420, -- un titan plus près que ça : la tension monte
	DistanceCombat = 190, -- un titan plus près que ça : plein combat
	OiseauxSeTaisent = 260, -- un titan plus près que ça : les oiseaux se taisent
	Respiration = 110, -- distance à laquelle on entend respirer un titan
}

-- LES MUSIQUES : « couches » jouent ensemble et montent l'une après l'autre avec le danger ; « suite » s'enchaînent.
Sons.Musiques = {
	accueil = { couches = { "musique_accueil" } },
	lobby = { suite = { "musique_lobby_1", "musique_lobby_2", "musique_lobby_3" } },
	mission = { couches = { "musique_calme", "musique_tension", "musique_combat" } },
	lancement = { couches = { "musique_lancement" }, une = true },
	victoire = { couches = { "musique_victoire" }, une = true },
	defaite = { couches = { "musique_defaite" }, une = true },
	serum = { couches = { "musique_serum" }, une = true },
	raid_assaillant = { couches = { "musique_raid", "raid_assaillant" }, plein = true },
	raid_cuirasse = { couches = { "musique_raid", "raid_cuirasse" }, plein = true },
	raid_feminin = { couches = { "musique_raid", "raid_feminin" }, plein = true },
	raid_colossal = { couches = { "musique_raid", "raid_colossal" }, plein = true },
	raid_marteau = { couches = { "musique_raid", "raid_marteau" }, plein = true },
	raid_bestial = { couches = { "musique_raid", "raid_bestial" }, plein = true },
	raid_machoire = { couches = { "musique_raid", "raid_machoire" }, plein = true },
} :: { [string]: any }

-- LES SONS PROPRES À CHAQUE TITAN
Sons.Titans = {
	assaillant = { cri = "voix_assaillant", effort = "effort_assaillant", transfo = "transfo_assaillant", pas = "pas_titan", coup = "coup_titan", vide = "coup_air" },
	cuirasse = { cri = "voix_cuirasse", effort = "effort_cuirasse", transfo = "transfo_cuirasse", pas = "pas_metal", coup = "coup_titan", vide = "coup_air" },
	feminin = { cri = "voix_feminin", effort = "effort_feminin", transfo = "transfo_feminin", pas = "pas_titan", coup = "coup_sec", vide = "coup_pied" },
	colossal = { cri = "voix_colossal", effort = "effort_colossal", transfo = "transfo_colossal", pas = "pas_colosse", coup = "coup_titan", vide = "coup_air" },
	marteau = { cri = "voix_marteau", effort = "effort_marteau", transfo = "transfo_marteau", pas = "pas_titan", coup = "marteau_ecrase", vide = "marteau_lame" },
	bestial = { cri = "voix_bestial", effort = "effort_bestial", transfo = "transfo_bestial", pas = "pas_titan", coup = "coup_titan", vide = "lancer_bras" },
	machoire = { cri = "voix_machoire", effort = "effort_machoire", transfo = "transfo_machoire", pas = "pas_leger", coup = "griffes", vide = "coup_pied" },
} :: { [string]: { [string]: string } }

-- LA LISTE
--   cat : la catégorie (equipement, titans, decor, interface, musique)      volume : de 0 à 1
--   portee : distance en studs où le son s'éteint ; 0 = dans les oreilles, sans distance
--   secours : son fourni par Roblox, joué tant que rien n'est importé ; allure : sa vitesse
--   prio : 2 passe devant les autres ; 3 = cri ou transformation, tout le reste baisse
--   loin : s'entend très loin, plus sourd et en retard      sous : le texte des sous-titres
--   id : pour remplacer UN seul son par le tien, ajoute id = "123456789" (ou id = { "123", "456" } pour plusieurs variantes)
export type Son = { cat: string, volume: number, portee: number, secours: string?, allure: number?, prio: number?, loin: boolean?, sous: string?, id: any? }
Sons.Liste = {
	-- L'ÉQUIPEMENT DU SOLDAT
	lame_sortir = { cat = "equipement", volume = 0.75, portee = 90, secours = "unsheath.wav", allure = 0.8 }, -- sortir les lames
	lame_ranger = { cat = "equipement", volume = 0.6, portee = 80, secours = "unsheath.wav", allure = 1.2 }, -- ranger les lames
	fourreau = { cat = "equipement", volume = 0.5, portee = 70, secours = "unsheath.wav", allure = 1.5 }, -- une lame claque dans le fourreau
	lame_garde = { cat = "equipement", volume = 0.35, portee = 50 }, -- se mettre en position d'attaque
	lame = { cat = "equipement", volume = 0.55, portee = 120, secours = "swordslash.wav" }, -- coup dans le vide
	lame_lourde = { cat = "equipement", volume = 0.7, portee = 140, secours = "swordslash.wav", allure = 0.72 }, -- coup chargé dans le vide
	lame_tourbillon = { cat = "equipement", volume = 0.65, portee = 140, secours = "swordslash.wav", allure = 0.9 }, -- attaque tourbillon
	lame_prete = { cat = "equipement", volume = 0.3, portee = 30, secours = "electronicpingshort.wav", allure = 2.4 }, -- le coup chargé est prêt
	lame_touche = { cat = "equipement", volume = 0.85, portee = 200, secours = "swordlunge.wav", allure = 0.85 }, -- la lame touche un titan
	nuque_tranchee = { cat = "equipement", volume = 1, portee = 520, secours = "glassbreak.wav", allure = 0.75, prio = 2 }, -- nuque tranchée
	lame_rebond = { cat = "equipement", volume = 0.6, portee = 180, secours = "collide.wav", allure = 1.5 }, -- la lame rebondit sur une armure ou un mur
	lame_casse = { cat = "equipement", volume = 0.8, portee = 140, secours = "glassbreak.wav", allure = 1.35 }, -- la lame casse
	lame_jeter = { cat = "equipement", volume = 0.6, portee = 90, secours = "unsheath.wav", allure = 1.1 }, -- jeter les lames usées
	lame_tombe = { cat = "equipement", volume = 0.4, portee = 90, secours = "collide.wav", allure = 2.2 }, -- un bout de lame tombe au sol
	lame_change = { cat = "equipement", volume = 0.6, portee = 80, secours = "unsheath.wav" }, -- nouvelles lames
	gaz_depart = { cat = "equipement", volume = 0.8, portee = 170, secours = "Rocket whoosh 01.wav", allure = 1.1 }, -- coup de boost
	gaz = { cat = "equipement", volume = 0.55, portee = 130, secours = "action_falling.ogg", allure = 1.7 }, -- souffle du gaz, en continu
	gaz_arret = { cat = "equipement", volume = 0.4, portee = 80 }, -- le gaz s'arrête
	gaz_faible = { cat = "equipement", volume = 0.55, portee = 110, secours = "action_falling.ogg", allure = 2.6 }, -- le gaz crachote, presque vide
	gaz_vide = { cat = "equipement", volume = 0.55, portee = 60, secours = "clickfast.wav", allure = 0.8 }, -- clic à vide : plus de gaz
	gaz_alerte = { cat = "equipement", volume = 0.45, portee = 40, secours = "electronicpingshort.wav", allure = 0.7 }, -- gaz bientôt vide
	valve = { cat = "equipement", volume = 0.55, portee = 80, secours = "switch.wav", allure = 0.7 }, -- valve qu'on tourne
	gaz_plein = { cat = "equipement", volume = 0.65, portee = 100, secours = "action_falling.ogg", allure = 2.4 }, -- la bonbonne se remplit
	bonbonne_tombe = { cat = "equipement", volume = 0.6, portee = 110, secours = "collide.wav", allure = 0.9 }, -- une bonbonne vide roule au sol
	caisse = { cat = "equipement", volume = 0.6, portee = 90, secours = "switch.wav" }, -- caisse de ravitaillement
	cable_part = { cat = "equipement", volume = 0.6, portee = 150, secours = "Rocket whoosh 01.wav", allure = 1.9 }, -- le câble part
	cable_vol = { cat = "equipement", volume = 0.3, portee = 90 }, -- le câble file dans l'air
	cable_accroche = { cat = "equipement", volume = 0.55, portee = 130, secours = "snap.mp3", allure = 0.9 }, -- le grappin se plante dans du métal
	cable_pierre = { cat = "equipement", volume = 0.6, portee = 150, secours = "collide.wav", allure = 1.8 }, -- le grappin mord la pierre
	cable_bois = { cat = "equipement", volume = 0.6, portee = 140, secours = "snap.mp3", allure = 0.7 }, -- le grappin entre dans le bois
	cable_tuile = { cat = "equipement", volume = 0.6, portee = 150, secours = "glassbreak.wav", allure = 1.2 }, -- le grappin casse des tuiles
	cable_chair = { cat = "equipement", volume = 0.65, portee = 170, secours = "hit.wav", allure = 0.7 }, -- le grappin se plante dans un titan
	cable_tendu = { cat = "equipement", volume = 0.35, portee = 90 }, -- le câble se tend et vibre
	cable_moteur = { cat = "equipement", volume = 0.28, portee = 70 }, -- le moteur tire sur le câble, en continu
	cable_retour = { cat = "equipement", volume = 0.45, portee = 100, secours = "swoosh.wav", allure = 1.4 }, -- le câble rentre dans la bobine
	cable_rate = { cat = "equipement", volume = 0.4, portee = 80, secours = "swoosh.wav", allure = 0.8 }, -- rien à portée : le câble revient
	decrochage_parfait = { cat = "equipement", volume = 0.4, portee = 30, secours = "electronicpingshort.wav", allure = 1.6 }, -- décrochage au bon moment
	vent = { cat = "decor", volume = 0.6, portee = 0, secours = "action_falling.ogg", allure = 0.8 }, -- le vent dans les oreilles, en continu
	cape = { cat = "equipement", volume = 0.35, portee = 60 }, -- la cape claque au vent, en continu
	saut = { cat = "equipement", volume = 0.4, portee = 60, secours = "action_jump.mp3" }, -- saut
	double_saut = { cat = "equipement", volume = 0.65, portee = 130, secours = "Rocket whoosh 01.wav", allure = 1.4 }, -- double saut au gaz
	reception = { cat = "equipement", volume = 0.55, portee = 90, secours = "action_jump_land.mp3" }, -- atterrissage
	glissade = { cat = "equipement", volume = 0.5, portee = 90, secours = "action_get_up.mp3", allure = 0.8 }, -- glissade et roulade
	pas_pierre = { cat = "equipement", volume = 0.3, portee = 60 }, -- pas du soldat sur la pierre
	pas_terre = { cat = "equipement", volume = 0.3, portee = 60 }, -- pas du soldat sur la terre ou l'herbe
	pas_bois = { cat = "equipement", volume = 0.3, portee = 60 }, -- pas du soldat sur le bois et les toits
	degats = { cat = "equipement", volume = 0.75, portee = 90, secours = "hit.wav", allure = 0.8 }, -- le soldat est touché
	bois_brise = { cat = "equipement", volume = 0.6, portee = 200, secours = "collide.wav", allure = 0.7 }, -- un tonneau ou un étal se casse
	tuile = { cat = "equipement", volume = 0.4, portee = 90, secours = "glassbreak.wav", allure = 0.7 }, -- une tuile se casse au sol
	lance_part = { cat = "equipement", volume = 0.85, portee = 420, secours = "Rocket shot.wav", allure = 1.1 }, -- une lance part
	lance_vol = { cat = "equipement", volume = 0.55, portee = 260, secours = "Rocket whoosh 01.wav" }, -- la lance file
	lance_plante = { cat = "equipement", volume = 0.8, portee = 320, secours = "collide.wav", allure = 0.9 }, -- la lance se plante
	lance_meche = { cat = "equipement", volume = 0.6, portee = 240, secours = "clickfast.wav", allure = 1.2 }, -- le sifflement avant l'explosion
	lance_explose = { cat = "equipement", volume = 1, portee = 1400, secours = "impact_explosion_03.mp3", prio = 2, loin = true, sous = "Explosion" }, -- explosion d'une lance
	lance_recharge = { cat = "equipement", volume = 0.6, portee = 90, secours = "unsheath.wav", allure = 0.7 }, -- lances neuves sur les bras
	-- LES TITANS
	pas_titan = { cat = "titans", volume = 0.85, portee = 420, secours = "bass.wav", allure = 0.55 }, -- pas d'un titan
	pas_metal = { cat = "titans", volume = 0.85, portee = 460, secours = "bass.wav", allure = 0.6 }, -- pas du Cuirassé
	pas_colosse = { cat = "titans", volume = 1, portee = 1500, secours = "bass.wav", allure = 0.35, loin = true, sous = "Des pas énormes" }, -- pas du Colossal
	pas_leger = { cat = "titans", volume = 0.6, portee = 240, secours = "bass.wav", allure = 0.9 }, -- pas de la Mâchoire
	coup_titan = { cat = "titans", volume = 0.95, portee = 460, secours = "collide.wav", allure = 0.45 }, -- gros coup d'un titan
	coup_sec = { cat = "titans", volume = 0.8, portee = 360, secours = "collide.wav", allure = 0.7 }, -- coup sec et rapide
	coup_air = { cat = "titans", volume = 0.6, portee = 260, secours = "swoosh.wav", allure = 0.5 }, -- un bras fend l'air
	coup_pied = { cat = "titans", volume = 0.65, portee = 280, secours = "swoosh.wav", allure = 0.7 }, -- un coup de pied fend l'air
	grognement = { cat = "titans", volume = 0.7, portee = 320, secours = "bass.wav", allure = 0.5 }, -- un titan est touché
	respiration_titan = { cat = "titans", volume = 0.5, portee = 120 }, -- respiration, quand on est tout près
	effondrement = { cat = "titans", volume = 0.95, portee = 900, secours = "impact_explosion_03.mp3", allure = 0.7, prio = 2, loin = true, sous = "Un titan tombe" }, -- un titan s'effondre
	evaporation = { cat = "titans", volume = 0.6, portee = 320, secours = "action_falling.ogg", allure = 1.8 }, -- un corps s'évapore
	vapeur = { cat = "titans", volume = 0.6, portee = 320, secours = "action_falling.ogg", allure = 2.2 }, -- jet de vapeur
	vapeur_pression = { cat = "titans", volume = 0.7, portee = 460, secours = "action_falling.ogg", allure = 1.6 }, -- vapeur sous pression, en continu
	morsure = { cat = "titans", volume = 0.7, portee = 70, secours = "snap.mp3", allure = 0.8 }, -- la morsure avant la transformation
	cristaux = { cat = "titans", volume = 0.75, portee = 380, secours = "glassbreak.wav", allure = 1.9 }, -- des cristaux poussent
	cristal_fissure = { cat = "titans", volume = 0.7, portee = 340, secours = "glassbreak.wav", allure = 1.2 }, -- le cristal se fissure
	coeur_rage = { cat = "titans", volume = 0.6, portee = 240, secours = "bass.wav", allure = 0.8 }, -- le cœur du mode enragé, en continu
	charge_train = { cat = "titans", volume = 0.85, portee = 700, secours = "bass.wav", allure = 0.7 }, -- la charge du Cuirassé, en continu
	plaque = { cat = "titans", volume = 0.85, portee = 420, secours = "collide.wav", allure = 0.6 }, -- une plaque d'armure se fend
	maison_brisee = { cat = "titans", volume = 0.95, portee = 800, secours = "impact_explosion_03.mp3", loin = true, sous = "Une maison s'écroule" }, -- une maison s'écroule
	explosion = { cat = "titans", volume = 1, portee = 2600, secours = "impact_explosion_03.mp3", allure = 0.5, prio = 3, loin = true, sous = "Une énorme explosion" }, -- grande explosion
	marteau_creation = { cat = "titans", volume = 0.8, portee = 420, secours = "glassbreak.wav", allure = 0.9 }, -- le Marteau d'armes crée une arme
	marteau_lame = { cat = "titans", volume = 0.8, portee = 380, secours = "swordslash.wav", allure = 0.5 }, -- son épée tranche
	marteau_ecrase = { cat = "titans", volume = 0.95, portee = 560, secours = "collide.wav", allure = 0.4 }, -- son marteau écrase
	roche_broyee = { cat = "titans", volume = 0.8, portee = 420, secours = "collide.wav", allure = 0.6 }, -- le Bestial broie un rocher
	lancer_bras = { cat = "titans", volume = 0.75, portee = 380, secours = "swoosh.wav", allure = 0.45 }, -- l'élan de son bras
	pierre_siffle = { cat = "titans", volume = 0.7, portee = 260, secours = "Rocket whoosh 01.wav", allure = 1.3 }, -- une pierre siffle
	pluie_pierres = { cat = "titans", volume = 0.9, portee = 480, secours = "collide.wav", allure = 0.7 }, -- la pluie de pierres frappe
	griffes = { cat = "titans", volume = 0.8, portee = 360, secours = "swordslash.wav", allure = 0.7 }, -- griffes sur la pierre
	machoire_claque = { cat = "titans", volume = 0.85, portee = 340, secours = "snap.mp3", allure = 0.6 }, -- la mâchoire claque
	machoire_broie = { cat = "titans", volume = 0.9, portee = 360, secours = "glassbreak.wav", allure = 0.6 }, -- la mâchoire broie
	onde_sonore = { cat = "titans", volume = 0.95, portee = 900, secours = "bass.wav", allure = 0.3, loin = true }, -- l'onde du hurlement
	voix_assaillant = { cat = "titans", volume = 1, portee = 1500, secours = "bass.wav", allure = 0.32, prio = 3, loin = true, sous = "L'Assaillant rugit" }, -- cri de l'Assaillant
	voix_cuirasse = { cat = "titans", volume = 1, portee = 1300, secours = "bass.wav", allure = 0.26, prio = 3, loin = true, sous = "Le Cuirassé gronde" }, -- cri du Cuirassé
	voix_feminin = { cat = "titans", volume = 1, portee = 1700, secours = "bass.wav", allure = 0.6, prio = 3, loin = true, sous = "Le Féminin crie" }, -- cri du Féminin
	voix_colossal = { cat = "titans", volume = 1, portee = 2600, secours = "bass.wav", allure = 0.2, prio = 3, loin = true, sous = "Le Colossal souffle" }, -- cri du Colossal
	voix_marteau = { cat = "titans", volume = 1, portee = 1300, secours = "bass.wav", allure = 0.4, prio = 3, loin = true, sous = "Le Marteau d'armes crie" }, -- cri du Marteau d'armes
	voix_bestial = { cat = "titans", volume = 1, portee = 1800, secours = "bass.wav", allure = 0.3, prio = 3, loin = true, sous = "Le Bestial hurle" }, -- cri du Bestial
	voix_machoire = { cat = "titans", volume = 1, portee = 1000, secours = "bass.wav", allure = 0.7, prio = 3, loin = true, sous = "La Mâchoire feule" }, -- cri de la Mâchoire
	effort_assaillant = { cat = "titans", volume = 0.8, portee = 360 }, -- sa voix quand il frappe : assaillant
	effort_cuirasse = { cat = "titans", volume = 0.8, portee = 360 }, -- sa voix quand il frappe : cuirasse
	effort_feminin = { cat = "titans", volume = 0.8, portee = 360 }, -- sa voix quand il frappe : feminin
	effort_colossal = { cat = "titans", volume = 0.8, portee = 360 }, -- sa voix quand il frappe : colossal
	effort_marteau = { cat = "titans", volume = 0.8, portee = 360 }, -- sa voix quand il frappe : marteau
	effort_bestial = { cat = "titans", volume = 0.8, portee = 360 }, -- sa voix quand il frappe : bestial
	effort_machoire = { cat = "titans", volume = 0.8, portee = 360 }, -- sa voix quand il frappe : machoire
	ennemi_1 = { cat = "titans", volume = 0.7, portee = 300, secours = "bass.wav", allure = 0.55 }, -- voix de titan ordinaire n° 1
	ennemi_2 = { cat = "titans", volume = 0.7, portee = 300, secours = "bass.wav", allure = 0.65 }, -- voix de titan ordinaire n° 2
	ennemi_3 = { cat = "titans", volume = 0.7, portee = 300, secours = "bass.wav", allure = 0.5 }, -- voix de titan ordinaire n° 3
	ennemi_4 = { cat = "titans", volume = 0.7, portee = 300, secours = "bass.wav", allure = 0.7 }, -- voix de titan ordinaire n° 4
	ennemi_deviant = { cat = "titans", volume = 0.7, portee = 300, secours = "bass.wav", allure = 0.8 }, -- voix d'un titan imprévisible
	ennemi_cri_1 = { cat = "titans", volume = 0.9, portee = 700, secours = "bass.wav", allure = 0.4, prio = 2, sous = "Un titan crie" }, -- un titan ordinaire t'a vu (voix n° 1)
	ennemi_cri_2 = { cat = "titans", volume = 0.9, portee = 700, secours = "bass.wav", allure = 0.48, prio = 2, sous = "Un titan crie" }, -- un titan ordinaire t'a vu (voix n° 2)
	ennemi_cri_3 = { cat = "titans", volume = 0.9, portee = 700, secours = "bass.wav", allure = 0.35, prio = 2, sous = "Un titan crie" }, -- un titan ordinaire t'a vu (voix n° 3)
	ennemi_cri_4 = { cat = "titans", volume = 0.9, portee = 700, secours = "bass.wav", allure = 0.52, prio = 2, sous = "Un titan crie" }, -- un titan ordinaire t'a vu (voix n° 4)
	ennemi_mort = { cat = "titans", volume = 0.85, portee = 500, secours = "bass.wav", allure = 0.3 }, -- dernier souffle d'un titan
	serum_eclair = { cat = "titans", volume = 1, portee = 1400, secours = "impact_explosion_03.mp3", allure = 0.8, prio = 2, loin = true }, -- éclair
	transfo_assaillant = { cat = "titans", volume = 1, portee = 2200, secours = "impact_explosion_03.mp3", allure = 0.75, prio = 3, loin = true, sous = "Quelqu'un se transforme" }, -- transformation : assaillant
	transfo_cuirasse = { cat = "titans", volume = 1, portee = 2200, secours = "impact_explosion_03.mp3", allure = 0.65, prio = 3, loin = true, sous = "Quelqu'un se transforme" }, -- transformation : cuirasse
	transfo_feminin = { cat = "titans", volume = 1, portee = 2000, secours = "impact_explosion_03.mp3", allure = 1.1, prio = 3, loin = true, sous = "Quelqu'un se transforme" }, -- transformation : feminin
	transfo_colossal = { cat = "titans", volume = 1, portee = 4000, secours = "impact_explosion_03.mp3", allure = 0.45, prio = 3, loin = true, sous = "Quelqu'un se transforme" }, -- transformation : colossal
	transfo_marteau = { cat = "titans", volume = 1, portee = 2000, secours = "impact_explosion_03.mp3", prio = 3, loin = true, sous = "Quelqu'un se transforme" }, -- transformation : marteau
	transfo_bestial = { cat = "titans", volume = 1, portee = 2200, secours = "impact_explosion_03.mp3", allure = 0.6, prio = 3, loin = true, sous = "Quelqu'un se transforme" }, -- transformation : bestial
	transfo_machoire = { cat = "titans", volume = 1, portee = 1600, secours = "impact_explosion_03.mp3", allure = 1.4, prio = 3, loin = true, sous = "Quelqu'un se transforme" }, -- transformation : machoire
	serum_gronde = { cat = "titans", volume = 0.85, portee = 900, secours = "bass.wav", allure = 0.35, prio = 2, loin = true }, -- le corps du titan se forme
	-- LE DÉCOR
	ville = { cat = "decor", volume = 0.42, portee = 0 }, -- fond de la ville, en continu
	foret = { cat = "decor", volume = 0.42, portee = 0 }, -- fond de la forêt, en continu
	rempart = { cat = "decor", volume = 0.45, portee = 0, secours = "action_falling.ogg", allure = 0.6 }, -- fond en haut du mur, en continu
	riviere = { cat = "decor", volume = 0.4, portee = 0 }, -- fond près de l'eau, en continu
	champs = { cat = "decor", volume = 0.4, portee = 0 }, -- fond des champs, en continu
	bataille = { cat = "decor", volume = 0.3, portee = 0 }, -- la bataille au loin, en continu
	pluie = { cat = "decor", volume = 0.55, portee = 0, secours = "action_falling.ogg", allure = 2.6 }, -- la pluie, en continu
	vent_monde = { cat = "decor", volume = 0.4, portee = 0, secours = "action_falling.ogg", allure = 0.5 }, -- le vent qui souffle sur la map, en continu
	feu = { cat = "decor", volume = 0.5, portee = 90 }, -- un feu, en continu
	cloche = { cat = "decor", volume = 0.6, portee = 900, secours = "electronicpingshort.wav", allure = 0.35 }, -- la cloche du clocher
	cloche_alerte = { cat = "decor", volume = 0.7, portee = 1200, secours = "electronicpingshort.wav", allure = 0.5, loin = true, sous = "La cloche d'alerte sonne" }, -- la cloche d'alerte
	tonnerre_loin = { cat = "decor", volume = 0.55, portee = 0 }, -- tonnerre au loin, pendant l'orage
	oiseaux_envol = { cat = "decor", volume = 0.6, portee = 170 }, -- une volée d'oiseaux part
	corbeau = { cat = "decor", volume = 0.35, portee = 220 }, -- un corbeau
	poule = { cat = "decor", volume = 0.45, portee = 90 }, -- une poule affolée
	coq = { cat = "decor", volume = 0.35, portee = 300 }, -- un coq au loin
	cheval = { cat = "decor", volume = 0.6, portee = 200 }, -- un cheval hennit
	charrette = { cat = "decor", volume = 0.5, portee = 140 }, -- une charrette passe
	volet = { cat = "decor", volume = 0.4, portee = 110 }, -- un volet grince et claque
	enseigne = { cat = "decor", volume = 0.3, portee = 90 }, -- une enseigne grince
	drapeau = { cat = "decor", volume = 0.4, portee = 110 }, -- un drapeau claque
	cri_habitant = { cat = "decor", volume = 0.6, portee = 190, sous = "Un habitant crie" }, -- un homme s'enfuit
	cri_habitante = { cat = "decor", volume = 0.6, portee = 190, sous = "Une habitante crie" }, -- une femme s'enfuit
	forge = { cat = "decor", volume = 0.45, portee = 130 }, -- le marteau du forgeron
	canon = { cat = "decor", volume = 0.5, portee = 1600, loin = true }, -- un canon sur le rempart
	plouf = { cat = "decor", volume = 0.6, portee = 120 }, -- quelqu'un tombe à l'eau
	-- L'INTERFACE
	ui_survol = { cat = "interface", volume = 0.16, portee = 0, secours = "clickfast.wav", allure = 1.5 }, -- survol d'un bouton
	ui_clic = { cat = "interface", volume = 0.4, portee = 0, secours = "switch.wav", allure = 1.2 }, -- clic
	ui_onglet = { cat = "interface", volume = 0.45, portee = 0, secours = "swoosh.wav", allure = 1.6 }, -- ouvrir un onglet
	ui_ouvre = { cat = "interface", volume = 0.45, portee = 0, secours = "swoosh.wav", allure = 1.2 }, -- ouvrir une fenêtre
	ui_ferme = { cat = "interface", volume = 0.35, portee = 0, secours = "swoosh.wav" }, -- fermer une fenêtre
	ui_refus = { cat = "interface", volume = 0.4, portee = 0, secours = "switch.wav", allure = 0.6 }, -- bouton bloqué
	ui_compte = { cat = "interface", volume = 0.14, portee = 0, secours = "clickfast.wav", allure = 2.2 }, -- un nombre qui défile
	ui_carte = { cat = "interface", volume = 0.4, portee = 0, secours = "swoosh.wav", allure = 1.5 }, -- une carte arrive
	ui_retourne = { cat = "interface", volume = 0.55, portee = 0, secours = "switch.wav", allure = 0.9 }, -- une carte se retourne
	ui_achat = { cat = "interface", volume = 0.6, portee = 0, secours = "electronicpingshort.wav", allure = 0.9 }, -- achat réussi
	ui_equiper = { cat = "interface", volume = 0.55, portee = 0, secours = "unsheath.wav", allure = 1.3 }, -- objet équipé
	ui_recompense = { cat = "interface", volume = 0.55, portee = 0, secours = "electronicpingshort.wav" }, -- récompense
	ui_etoile = { cat = "interface", volume = 0.6, portee = 0, secours = "electronicpingshort.wav", allure = 1.2 }, -- une étoile s'allume
	ui_niveau = { cat = "interface", volume = 0.65, portee = 0, secours = "victory.wav", allure = 1.5 }, -- niveau gagné
	ui_message = { cat = "interface", volume = 0.4, portee = 0, secours = "clickfast.wav", allure = 0.8 }, -- un message arrive
	ui_double = { cat = "interface", volume = 0.7, portee = 0, secours = "bass.wav", allure = 1.2 }, -- double élimination, coup parfait
	ui_annonce = { cat = "interface", volume = 0.65, portee = 0, secours = "bass.wav", allure = 0.7 }, -- grande annonce
	serum_souffle = { cat = "interface", volume = 0.7, portee = 60, secours = "action_falling.ogg", allure = 0.5 }, -- respiration avant l'injection
	serum_declic = { cat = "interface", volume = 0.75, portee = 60, secours = "switch.wav", allure = 0.8 }, -- seringue enclenchée
	serum_coeur = { cat = "interface", volume = 0.8, portee = 60, secours = "bass.wav", allure = 0.8 }, -- battement de cœur
	serum_sceau = { cat = "interface", volume = 0.7, portee = 60, secours = "glassbreak.wav", allure = 1.4 }, -- le verre se brise
	serum_montee = { cat = "interface", volume = 0.6, portee = 0 }, -- l'énergie du sérum monte
	serum_trouve = { cat = "interface", volume = 0.85, portee = 0, secours = "victory.wav", allure = 0.7 }, -- un sérum trouvé en mission
	-- LES MUSIQUES
	musique_accueil = { cat = "musique", volume = 0.55, portee = 0 }, -- écran d'accueil : piano et cordes
	musique_lobby_1 = { cat = "musique", volume = 0.5, portee = 0 }, -- lobby, premier morceau
	musique_lobby_2 = { cat = "musique", volume = 0.5, portee = 0 }, -- lobby, deuxième morceau
	musique_lobby_3 = { cat = "musique", volume = 0.5, portee = 0 }, -- lobby, troisième morceau
	musique_lancement = { cat = "musique", volume = 0.75, portee = 0 }, -- départ en mission
	musique_calme = { cat = "musique", volume = 0.45, portee = 0 }, -- mission : exploration
	musique_tension = { cat = "musique", volume = 0.4, portee = 0 }, -- mission : un titan approche
	musique_combat = { cat = "musique", volume = 0.55, portee = 0 }, -- mission : combat
	musique_raid = { cat = "musique", volume = 0.5, portee = 0 }, -- raid : la base
	raid_assaillant = { cat = "musique", volume = 0.55, portee = 0 }, -- raid : la couleur du titan (assaillant)
	raid_cuirasse = { cat = "musique", volume = 0.55, portee = 0 }, -- raid : la couleur du titan (cuirasse)
	raid_feminin = { cat = "musique", volume = 0.55, portee = 0 }, -- raid : la couleur du titan (feminin)
	raid_colossal = { cat = "musique", volume = 0.55, portee = 0 }, -- raid : la couleur du titan (colossal)
	raid_marteau = { cat = "musique", volume = 0.55, portee = 0 }, -- raid : la couleur du titan (marteau)
	raid_bestial = { cat = "musique", volume = 0.55, portee = 0 }, -- raid : la couleur du titan (bestial)
	raid_machoire = { cat = "musique", volume = 0.55, portee = 0 }, -- raid : la couleur du titan (machoire)
	musique_victoire = { cat = "musique", volume = 0.8, portee = 0, secours = "victory.wav" }, -- victoire
	musique_defaite = { cat = "musique", volume = 0.75, portee = 0 }, -- défaite
	musique_serum = { cat = "musique", volume = 0.8, portee = 0 }, -- scène d'un sérum gagné
} :: { [string]: Son }

return Sons
