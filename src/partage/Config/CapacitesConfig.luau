--!strict
-- LES CAPACITÉS QUI SE FORMENT PETIT À PETIT : les mains durcies de l'Assaillant, les armes du Marteau d'armes, le lancer du Bestial.
-- Rien n'apparaît d'un coup : le corps bouge, puis l'éclair, puis la matière, morceau par morceau. Aucun cri.
-- Les temps sont en secondes depuis l'appui sur la touche. L'éclair prend la couleur de l'éclair de transformation (Config/TransformationConfig).
local rgb = Color3.fromRGB
local C = {}

-- 1. TITAN ASSAILLANT : DURCIR LES MAINS
C.Durcir = {
	Leve = 0.3, -- ses deux mains sont levées devant lui, doigts écartés
	Pousse = { 0.36, 1.58 }, -- les plaques poussent entre ces deux instants, un doigt après l'autre
	ParDoigt = 0.42, -- temps mis par une plaque pour sortir de la peau
	Poings = 1.6, -- il ferme les poings d'un coup sec
	Fin = 2, -- les mains sont durcies : il peut frapper
	Actif = 20, -- secondes pendant lesquelles elles restent dures
	Effrite = 1, -- secondes pour se fissurer, s'effriter et tomber
	Attente = 30, -- secondes avant de pouvoir recommencer, comptées depuis l'appui
	Cout = 30, -- énergie dépensée
	Force = 2.4, -- ses poings font ce nombre de fois plus de dégâts
	ContreBoss = 0.3, -- part des dégâts qui passe à travers l'armure d'un boss
	Marche = 0.35, -- vitesse de marche pendant la formation (1 = normale)
	Largeur = 0.96, -- largeur d'une plaque, en part de la largeur du doigt
	Longueur = 0.94, -- longueur, en part du premier morceau du doigt
	Epaisseur = 0.3, -- épaisseur, en part de la largeur : fine
	Couleur = rgb(150, 178, 190), -- couleur des plaques
	Vive = rgb(226, 246, 255), -- couleur pendant qu'elles poussent
	Reflet = 0.14, -- brillance
	Arcs = 3, -- petits éclairs sur chaque main
	EpaisseurArc = 0.0022, -- leur largeur, en part de la taille du titan
	Etincelles = 9, -- étincelles quand les poings se ferment
	Eclats = 5, -- petits éclats qui tombent à ce moment-là, par main
	EtincellesCoup = 22, -- étincelles quand un poing durci touche
}

-- 2. TITAN MARTEAU D'ARMES : FAIRE APPARAÎTRE SON ARME
C.Arme = {
	Ouvre = 0.3, -- le bras est tendu sur le côté, la main est ouverte
	Eclair = 2.3, -- l'éclair est resté 2 secondes dans la paume : la matière commence à couler
	Fin = 3.8, -- l'arme est finie, il peut frapper
	Poids = 0.9, -- petit mouvement après la formation, qui montre le poids de l'arme
	Effrite = 1, -- secondes pour tomber en poussière blanche (quand il change d'arme ou qu'il la range)
	Attente = 6, -- secondes avant de pouvoir recommencer
	Cout = 15, -- énergie dépensée
	Marche = 0.35, -- vitesse de marche pendant la formation (1 = normale)
	Doigts = { 2.42, 3.5 }, -- les doigts se referment un par un sur le manche entre ces deux instants
	-- Chaque morceau : début et fin de sa formation.
	Morceaux = {
		masse = { manche = { 2.3, 2.95 }, pommeau = { 2.8, 3 }, tete = { 2.85, 3.35 }, pics = { 3.25, 3.76 } },
		epee = { poignee = { 2.3, 2.7 }, garde = { 2.62, 3 }, lame = { 2.92, 3.76 } },
	},
	Couleur = rgb(238, 238, 244), -- blanc de l'arme finie
	Arcs = 5, -- éclairs dans la paume
	EpaisseurArc = 0.0028, -- leur largeur, en part de la taille du titan
	Eclats = 16, -- éclats blancs quand elle est finie
	Masse = { longueur = 0.52, prise = 0.28, finesse = 0.9, tete = 1.1 }, -- longueur : de la main à la tête, en part de la taille. prise : où la main tient le manche (0 = en bas). finesse : largeur du manche. tete : grosseur de la tête
	Epee = { longueur = 0.56, prise = 0.105, finesse = 1.05, tete = 1 }, -- la même chose pour l'épée (longueur : de la main à la pointe)
	Serre = 0.94, -- à quel point les doigts se ferment sur le manche (1 = poing fermé)
	-- Le manche du marteau se tord à l'impact, puis reprend sa forme.
	Souple = { raideur = 27, amorti = 0.17, gain = 0.011, max = 0.42 }, -- raideur : vitesse des vibrations. amorti : plus grand, elles s'arrêtent plus vite. gain et max : à quel point il se tord
}

-- 3. TITAN BESTIAL : LANCER LES PIERRES COMME UN LANCEUR DE BASEBALL
C.Lancer = {
	Alterne = true, -- un lancer du bras droit, le suivant du bras gauche
	Attente = 9, -- secondes avant de pouvoir recommencer
	Cout = 30, -- énergie dépensée
	Degats = 210, -- dégâts d'une pierre sur un titan
	Pierres = 42, -- nombre de pierres
	Vitesse = 640, -- vitesse des pierres, en studs par seconde
	Portee = 2400, -- jusqu'où elles vont, en studs (800 mètres : d'un bout à l'autre de la map)
	Ecart = 6, -- à quel point la pluie s'élargit, en degrés
}

-- 4. POUR TOUTES
C.Camera = 0.1 -- la caméra se rapproche à peine pendant la formation (0 = pas du tout, 1 = collée)
C.Sons = { eclair = "eclair_main", durci = "durcissement", arme = "arme_formee" } -- tes sons (Config/Sons, « à fournir ») ; vide : silence

-- 5. ZONE DE TEST (dans Studio, map « Essai », transformé en Assaillant ou en Marteau d'armes)
C.ToucheLancer = "U" -- joue la capacité (épée et marteau à tour de rôle)
C.ToucheRalenti = "I" -- la même chose au ralenti
C.Ralenti = 0.25 -- vitesse du ralenti

return C
