--!strict
-- LES TITANS ENNEMIS DES MISSIONS : tout se règle ici.
-- (Les titans jouables et les boss des raids sont dans Config/Titans, Config/Formes et Config/Raids.)
local rgb = Color3.fromRGB
return {
	-- 1. Combien de titans, selon la difficulté. Ils sont tous là dès le début et aucun n'est remplacé.
	Rangs = {
		C = {
			types = { normal = 14, rapide = 3, quatre = 2, deviant = 1 }, -- 20 en tout
			vie = 1, -- multiplicateur de vie
			degats = 0.75, -- multiplicateur de dégâts
			vitesse = 0.94, -- multiplicateur de vitesse
			vue = 1, -- ils repèrent de plus ou moins loin
			reaction = 1, -- temps de réaction (plus petit = plus rapide)
			cadence = 1, -- fréquence des attaques
			anticipe = 0.15, -- il vise un peu devant un joueur qui bouge (0 = là où il est, 1 = là où il sera)
			ensemble = 1, -- titans qui attaquent le même joueur au même moment, au plus
		},
		B = { types = { normal = 20, rapide = 6, quatre = 5, deviant = 4 }, vie = 1.15, degats = 1, vitesse = 1, vue = 1.15, reaction = 0.85, cadence = 1.15, anticipe = 0.4, ensemble = 2 }, -- 35 en tout
		A = { types = { normal = 20, rapide = 11, quatre = 9, deviant = 10 }, vie = 1.35, degats = 1.3, vitesse = 1.06, vue = 1.4, reaction = 0.55, cadence = 1.45, anticipe = 0.65, ensemble = 3 }, -- 50 en tout
	} :: { [string]: any },
	OrdreTypes = { "normal", "rapide", "quatre", "deviant" }, -- ordre des types

	-- 2. Où ils sont placés au début
	Depart = 150, -- aucun titan à moins de cette distance du départ des joueurs, en studs
	Groupes = {
		seul = 0.5, -- part des titans qui sont seuls
		min = 2, max = 5, -- taille d'un groupe
		rayon = 30, -- un groupe tient dans ce rayon (plus un peu selon leur taille)
		ecart = 75, -- distance entre deux groupes
		zones = 5, -- la map est découpée en 5 × 5 zones, remplies à tour de rôle
	},
	ParImage = 2, -- titans créés à chaque image pendant le chargement

	-- 3. Ce qu'ils voient et entendent
	Perception = {
		angle = 78, -- demi-angle de vue, en degrés
		proche = 1.1, -- plus près que ça (en part de sa taille), il sent le joueur même dans son dos
		gaz = 105, -- distance à laquelle il entend un jet de gaz
		lance = 330, -- distance à laquelle il entend une explosion de lance
		fixe = 0.5, -- secondes à fixer sa cible avant de courir
		memoire = 4, -- secondes sans le voir avant de l'oublier
		perte = 1.5, -- il abandonne si le joueur est plus loin que sa vue multipliée par ça
		cherche = 7, -- secondes à le chercher là où il l'a vu pour la dernière fois
		zone = 170, -- quand il erre, il reste dans ce rayon autour de son point de départ
	},

	-- Entraînement : quelques titans calmes, remplacés quand ils tombent.
	Essai = { nombre = 4, delai = 4, vie = 0.8, degats = 0.4, vitesse = 0.8, vue = 0.9, reaction = 1.3, cadence = 0.7, anticipe = 0, ensemble = 1 }, -- delai : secondes entre deux arrivées

	-- 4. Trois tailles
	Tailles = {
		petit = { studs = 14, vie = 62, vitesse = 0.8 }, -- 4 m
		moyen = { studs = 29, vie = 96, vitesse = 1 }, -- 8 m : les vitesses des types sont données pour lui
		grand = { studs = 51, vie = 145, vitesse = 1.25 }, -- 17 m : ses pas sont plus longs
	} :: { [string]: { studs: number, vie: number, vitesse: number } },

	-- 5. Quatre types. calme et course : vitesse en studs par seconde. vie et degats : multiplicateurs.
	Types = {
		normal = {
			module = "Normal", -- son comportement : ServerScriptService > Vertige > Ennemis
			calme = 10, course = 25, rotation = 1.25, -- lent et lourd
			vie = 1, degats = 1, vue = 230, delai = 1.6, -- vue en studs, delai : secondes entre deux attaques
			tailles = { petit = 0.25, moyen = 0.45, grand = 0.3 }, -- part de chaque taille
			allures = { "normal" }, -- façon de marcher (Commun/Allures)
			attaques = { "balayage", "attraper", "attraper_deux", "coup_pied", "ecraser", "morsure" },
		},
		rapide = {
			module = "Rapide",
			calme = 16, course = 45, rotation = 0.85, -- il tourne mal
			vie = 0.7, degats = 1, vue = 270, delai = 1.3,
			tailles = { petit = 0.35, moyen = 0.5, grand = 0.15 },
			allures = { "rapide" },
			attaques = { "attraper", "balayage", "coup_pied", "morsure", "plonger" },
			glisse = 1.5, -- plus c'est petit, plus il glisse dans les virages
		},
		quatre = {
			module = "Quatre",
			calme = 14, course = 35, rotation = 2.6,
			vie = 1, degats = 1, vue = 250, delai = 1.4,
			tailles = { petit = 0.35, moyen = 0.65, grand = 0 }, -- il doit passer dans les ruelles
			allures = { "quatre" },
			attaques = { "morsure_basse", "griffe", "bond" },
			toit = 62, -- il grimpe sur les maisons moins hautes que ça, en studs
			grimpe = 5, -- secondes entre deux bonds sur un toit
		},
		deviant = {
			module = "Deviant",
			calme = 20, course = 38, courseMin = 20, courseMax = 55, rotation = 2.4, -- sa vitesse change avec son comportement
			vie = 1.6, degats = 1.4, vue = 320, delai = 1,
			tailles = { petit = 0.25, moyen = 0.45, grand = 0.3 },
			allures = { "deviant", "deviant_bras", "deviant_penche" },
			attaques = { "attraper", "attraper_deux", "balayage", "crochet", "coup_pied", "morsure", "bond" },
			comportements = { "ignore", "fige", "sauteur", "bizarre", "feinte" }, -- tirés au hasard
			change = { 9, 18 }, -- il change de comportement après un temps au hasard entre ces deux valeurs, en secondes
			saut = 6, -- secondes entre deux grands sauts
			toit = 90, -- hauteur maximale d'un toit sur lequel il saute
		},
	} :: { [string]: any },

	-- 6. Leurs attaques. min, max : distance de la cible, en part de la taille du titan. bas, haut : hauteur de la cible.
	-- face : angle maximal devant lui, en degrés. rayon : largeur du coup. poids : fréquence.
	Attaques = {
		attraper_deux = { geste = "attraper_deux", min = 0.15, max = 0.72, bas = 0.4, haut = 1.1, face = 32, rayon = 0.16, degats = 8, poids = 1.8, prise = true }, -- à deux mains
		plonger = { geste = "plonger", min = 0.9, max = 2.3, bas = -0.2, haut = 0.7, face = 16, rayon = 0.17, degats = 10, poids = 5, prise = true, avance = 1, vol = { 0.42, 1.05 }, hauteur = 0.12 }, -- il se jette en avant
		morsure_basse = { geste = "morsure", min = 0.05, max = 0.6, bas = -0.2, haut = 0.95, face = 45, rayon = 0.2, degats = 44, poids = 3 }, -- à quatre pattes, il mord
		griffe = { geste = "balayage", miroir = true, min = 0.1, max = 0.8, bas = -0.2, haut = 0.95, face = 75, rayon = 0.16, degats = 32, poids = 3 }, -- un revers de main
		bond = { geste = "saut", min = 0.9, max = 3.4, bas = -0.2, haut = 1.6, face = 35, rayon = 0.32, degats = 36, poids = 3.5, avance = 1 }, -- il bondit
	} :: { [string]: any },

	-- 7. Fluidité : le corps change selon la distance de la caméra, en studs (pour un titan moyen).
	Detail = {
		pres = 130, -- corps détaillé et visage animé
		moyen = 430, -- corps simplifié ; au-delà : silhouette légère
		marge = 0.12, -- évite de changer sans arrêt à la limite
		serveurPres = 260, -- le serveur réfléchit 20 fois par seconde pour les titans plus proches que ça d'un joueur
		serveurMoyen = 650, -- 10 fois par seconde jusqu'ici, 4 fois au-delà
	},

	-- 8. Les apparences : un corps, un visage, une coiffure, une peau et une couleur de cheveux sont tirés au hasard.
	-- Pour ajouter un corps, un visage ou une coiffure : regarde LISEZ_MOI, chapitre « Ajouter un titan ennemi ».
	Corps = { "maigre", "ventru", "trapu", "muscle", "elance", "longsbras", "grossetete", "voute" },
	Visages = { "sourire", "coin", "enerve", "beant", "vide", "triste", "surpris", "fourire", "endormi", "travers" },
	Reserve = 4, -- corps, visages et coiffures gardés prêts dès le début : ils se prêtent quand la mémoire de l'appareil est pleine
	Coiffures = { "chauve", "court", "milong", "long", "frise", "frange", "degarni", "ebouriffe" },
	Peaux = { rgb(255, 246, 238), rgb(250, 226, 206), rgb(236, 204, 178), rgb(214, 174, 144), rgb(186, 142, 112), rgb(234, 220, 210), rgb(248, 214, 202) }, -- teintes de peau
	Cheveux = { rgb(74, 52, 38), rgb(34, 28, 26), rgb(132, 92, 52), rgb(196, 158, 96), rgb(136, 62, 36), rgb(150, 142, 134) }, -- couleurs de cheveux
	Rythmes = 0.12, -- chaque titan bouge un peu plus vite ou plus lentement que les autres (12 % au plus)

	-- 9. À la fin de la mission
	Icone = 3, -- quand il reste ce nombre de titans ou moins, une icône montre où ils sont
}
