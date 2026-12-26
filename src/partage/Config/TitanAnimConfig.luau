--!strict
-- TOUS LES RÉGLAGES DE LA VIE DES TITANS : regard, bouche, respiration, marche, poussière, tremblement, et le caractère de chaque titan.
-- Change un nombre, relance le jeu : c'est tout. Les gestes d'attaque, eux, sont dans Commun/Gestes.
local V = Vector3.new
local C = {}

-- 1. LES YEUX : ils partent avant la tête
C.Yeux = {
	vitesse = 22, -- rapidité des yeux (plus grand = plus vif)
	cote = 24, -- angle maximal à gauche et à droite, en degrés ; après, c'est la tête qui tourne
	haut = 16, -- angle maximal vers le haut et vers le bas, en degrés
	clinMin = 3, -- secondes au minimum entre deux clignements
	clinMax = 8, -- secondes au maximum entre deux clignements
	clinDuree = 0.2, -- durée d'un clignement, en secondes
	ecarquille = 1.6, -- secondes pendant lesquelles ses yeux restent grands ouverts quand il repère une proie
	ouvre = 0.2, -- de combien les paupières s'ouvrent en plus à ce moment-là (0 = rien)
}

-- 2. LA TÊTE ET LE COU
C.Tete = {
	cote = 70, -- angle maximal de chaque côté, en degrés ; au-delà, c'est tout le corps qui tourne
	haut = 34, -- angle maximal vers le haut, en degrés
	bas = 43, -- angle maximal vers le bas, en degrés
	retard = 0.22, -- secondes entre le moment où les yeux trouvent la proie et celui où la tête tourne
	vitesse = 4.5, -- rapidité de la tête quand il suit une proie
	flane = 2, -- rapidité de la tête quand il se promène
	penche = 0.35, -- chance, à chaque regard, qu'il penche bizarrement la tête (0 = jamais, 1 = toujours)
	pencheMax = 26, -- inclinaison maximale de la tête, en degrés
	regardMin = 1.2, -- secondes au minimum avant de regarder ailleurs
	regardMax = 4.4, -- secondes au maximum avant de regarder ailleurs
}

-- 3. LA BOUCHE
C.Bouche = {
	repos = 0.05, -- ouverture au repos (0 = fermée, 1 = grande ouverte)
	souffle = 0.035, -- ouverture en plus à chaque respiration
	course = 0.26, -- ouverture en plus quand il court
	muette = 0.12, -- ouverture maximale d'un titan qui ne crie jamais (voir Config/Cris)
}

-- 4. LA RESPIRATION
C.Souffle = {
	vitesse = 1.35, -- rapidité au repos
	effort = 0.9, -- rapidité en plus quand il court
	recupere = 5, -- secondes pour reprendre son souffle après une course
	torse = 1.9, -- mouvement de la poitrine, en degrés
	epaules = 2.6, -- montée des épaules, en degrés
	essouffle = 0.8, -- amplitude en plus quand il est essoufflé
}

-- 5. LE POIDS DU CORPS
C.Poids = {
	balance = 0.013, -- au repos, le bassin passe d'une jambe à l'autre : déplacement, en part de sa taille
	bascule = 2.4, -- au repos, inclinaison du bassin vers la jambe qui porte, en degrés
	garde = { 2.8, 6.5 }, -- secondes passées sur la même jambe (au hasard entre les deux)
	ecrase = 0.011, -- à chaque pas, la jambe d'appui s'écrase : descente, en part de sa taille
	ecraseCourse = 0.012, -- descente en plus quand il court
	secousseTorse = 1.6, -- à chaque pas, petite secousse qui remonte dans le torse, en degrés
	secousseTete = 2.4, -- puis dans la tête, un peu après, en degrés
	epaules = 3, -- à chaque pas, les épaules sautent un peu, en degrés
}

-- LES HANCHES : à chaque pas, le bassin tourne et bascule (1 = la marche mesurée sur un humain)
C.Hanches = 1.35

-- 6. LES BRAS ET LES MAINS
C.Bras = {
	coudeMin = 8, -- un coude n'est jamais plus tendu que ça, en degrés
	doigts = { index = 24, majeur = 19, annulaire = 15, auriculaire = 11.5, pouce = 9 }, -- rapidité de chaque doigt : l'index part le premier, le pouce ferme la main
}

-- LES ÉPAULES ET LE POIDS DU CORPS DANS LES COUPS : l'épaule part avec le poing, le talon arrière pousse
C.Epaules = {
	avance = 36, -- l'épaule avance avec le bras tendu devant, en degrés
	croise = 16, -- en plus quand le bras passe devant le torse, en degrés
	recule = 24, -- elle recule quand le bras part en arrière, en degrés
	leve = 24, -- elle monte quand le bras se lève, en degrés
	talon = 34, -- le talon arrière se lève quand le bassin tourne dans un coup, en degrés
	fente = 0.07, -- le pied avant fait un pas pendant le coup, en part de la taille (deux fois et demie plus grand quand il frappe le sol)
	poids = 0.05, -- le bassin passe au-dessus du pied avant dans un coup, en part de la taille
}

-- 7. DEUX TITANS NE BOUGENT JAMAIS PAREIL : écart au hasard autour des réglages (0,12 = 12 % en plus ou en moins)
C.Variation = {
	bras = 0.2, -- ampleur des bras
	foulee = 0.07, -- longueur des pas
	roulis = 0.25, -- balancement
	penche = 1.6, -- buste plus ou moins penché, en degrés
	souffle = 0.15, -- rapidité de la respiration
	rythmeDeviant = 0.55, -- déviants : leurs bras changent d'ampleur sans arrêt
}

-- 8. LA POUSSIÈRE SOUS LES PAS : elle sort sous le pied, à l'instant où il touche le sol
C.Poussiere = {
	active = true, -- faux = plus de poussière
	directions = 8, -- nombre de bouffées autour du pied : elles forment l'anneau
	marche = 1, -- quantité en marchant
	course = 1.9, -- quantité en courant
	taille = 1.05, -- grosseur du nuage (il grandit aussi avec la taille du titan)
	tailleCourse = 1.35, -- grosseur en plus quand il court
	vitesse = 1, -- vitesse à laquelle l'anneau s'étale
	vie = { 1, 1.9 }, -- durée du nuage, en secondes (au hasard entre les deux)
	pale = 0.42, -- part de poussière claire mélangée à la couleur du sol (0 = la couleur exacte du sol)
	cailloux = 5, -- petits cailloux projetés par un pas de course
	trainee = 2, -- bouffées laissées derrière lui quand il court
	loin = 900, -- au-delà de cette distance de la caméra, en studs, plus de poussière
	simple = 380, -- au-delà de cette distance, deux fois moins de bouffées
	reserve = 18, -- nuages gardés en mémoire et réutilisés
}

-- 9. LE TREMBLEMENT DE LA CAMÉRA À CHAQUE PAS (léger, pour ne pas gêner la visée)
C.Tremblement = {
	base = 0.08, -- force pour un tout petit titan
	taille = 0.22, -- force en plus par tranche de 40 studs de hauteur
	course = 1.3, -- fois plus fort quand il court
	portee = 4, -- distance où on ne le sent plus, en tailles du titan
	maximum = 0.9, -- force maximale
}

-- 10. TES SONS DE PAS : colle leurs numéros Roblox ici. Vide = le pas déjà dans le jeu.
C.SonsDePas = {
	marche = "", -- ton son pour un pas de marche
	course = "", -- ton son pour un pas de course
}

-- 11. LE CARACTÈRE DE CHAQUE TITAN
export type Style = {
	bras: number, -- ampleur des bras (1 = humain)
	coude: number, -- coudes déjà pliés au repos, en degrés
	buste: number, -- rotation des épaules
	hanches: number, -- rotation et bascule du bassin
	roulis: number, -- balancement d'un côté à l'autre
	penche: number, -- penché en avant en marchant, en degrés
	pencheCourse: number, -- en plus quand il court
	foulee: number, -- longueur des pas
	large: number, -- écart des pieds en plus, en part de la taille
	leve: number, -- hauteur des pieds
	ouvert: number, -- pointes des pieds vers l'extérieur, en degrés
	bas: number, -- jambes fléchies en permanence, en part de la taille
	lourd: number, -- lenteur à changer d'allure (1 = normal, 2 = très lourd)
	doigts: number, -- doigts pliés au repos, en degrés
	course: { number }, -- vitesses, en tailles par seconde, où la marche devient course
	quatre: boolean?, -- à quatre pattes
	bizarre: number?, -- gestes désordonnés des déviants
	posture: { [string]: Vector3 }?, -- petite allure propre, en degrés
	tangue: number?, -- titube
	dandine: number?, -- la tête balance d'un côté à l'autre, en radians
}
local function style(o: any): Style
	local s: any = { bras = 1, coude = 14, buste = 1, hanches = 1, roulis = 1, penche = 3, pencheCourse = 0, foulee = 1, large = 0, leve = 1, ouvert = 7, bas = 0, lourd = 1, doigts = 20, course = { 0.55, 1.15 } }
	for k, v in o do
		s[k] = v
	end
	return s
end
C.Styles = {
	-- Titans jouables et boss
	assaillant = style({ bras = 1.1, coude = 32, buste = 1.2, penche = 6, pencheCourse = 6, doigts = 60, posture = { colonne = V(-4, 0, 0), buste = V(-5, 0, 0), cou = V(7, 0, 0), epauleG = V(4, 0, -5), epauleD = V(4, 0, 5) } }), -- combattant : buste en avant, poings serrés
	cuirasse = style({ bras = 0.7, coude = 22, buste = 0.7, hanches = 0.7, roulis = 1.35, large = 0.018, lourd = 1.6, foulee = 0.9, doigts = 44, posture = { colonne = V(-4, 0, 0), buste = V(-5, 0, 0), cou = V(6, 0, 0), epauleG = V(6, 0, -11), epauleD = V(6, 0, 11) } }), -- massif, épaules en avant
	feminin = style({ bras = 1.05, coude = 14, buste = 0.9, hanches = 1.1, roulis = 0.7, penche = 1, foulee = 1.08, lourd = 0.75, doigts = 18, posture = { cou = V(-2, 0, 0) } }), -- athlète : fluide et précis
	colossal = style({ bras = 0.75, coude = 14, buste = 0.8, roulis = 1.9, penche = 5, foulee = 0.85, large = 0.012, leve = 0.9, lourd = 2.6, course = { 0.9, 1.9 }, posture = { colonne = V(-4, 0, 0), buste = V(-4, 0, 0), cou = V(6, 0, 0), epauleG = V(0, 0, -7), epauleD = V(0, 0, 7) } }), -- extrêmement lent, chaque geste est énorme
	marteau = style({ bras = 0.6, coude = 18, buste = 0.7, hanches = 0.9, roulis = 0.5, penche = 0, foulee = 1.05, lourd = 0.9, doigts = 40, posture = { buste = V(3, 0, 0), cou = V(-3, 0, 0) } }), -- droit, élégant
	bestial = style({ bras = 0.72, coude = 20, buste = 1.3, roulis = 1.7, penche = 9, pencheCourse = 10, large = 0.03, bas = 0.018, lourd = 1.35, foulee = 0.8, doigts = 34, posture = { colonne = V(-6, 0, 0), buste = V(-7, 0, 0), cou = V(10, 0, 0), epauleG = V(12, 0, -5), epauleD = V(12, 0, 5) } }), -- voûté : ses longs bras pendent devant lui et se balancent lourdement
	-- Titans ennemis des missions
	normal = style({ bras = 0.6, coude = 13, buste = 0.85, roulis = 1.7, penche = 5, pencheCourse = 6, foulee = 0.86, large = 0.006, leve = 0.85, lourd = 1.8, doigts = 16, course = { 0.55, 1 }, dandine = 0.15 }), -- lent et mou, bras ballants
	rapide = style({ bras = 1.35, coude = 24, buste = 1.3, hanches = 1.15, penche = 11, pencheCourse = 11, foulee = 0.84, leve = 1.1, lourd = 0.7, course = { 0.6, 1.1 }, doigts = 10, dandine = 0.05 }), -- penché en avant, foulées courtes et nerveuses
	quatre = style({ quatre = true, coude = 30, doigts = 16, lourd = 0.7, course = { 0.7, 1.4 } }), -- vraie démarche à quatre appuis, le dos ondule
	deviant = style({ bras = 1.5, coude = 12, buste = 1.6, hanches = 1.4, roulis = 1.8, penche = -4, pencheCourse = -8, foulee = 1.05, leve = 1.5, lourd = 0.8, bizarre = 1, doigts = 6, dandine = 0.12 }), -- imprévisible : les bras partent dans tous les sens
	deviant_bras = style({ bras = 0.3, coude = 10, buste = 0.6, hanches = 1.3, penche = 14, pencheCourse = 12, foulee = 1.1, leve = 1.3, lourd = 0.7, bizarre = 0.4, doigts = 6, course = { 0.5, 1 }, posture = { epauleG = V(-66, 0, -16), epauleD = V(-66, 0, 16), cou = V(14, 0, 0), tete = V(10, 0, 0) } }), -- court les bras en arrière
	deviant_penche = style({ bras = 0.8, coude = 20, buste = 0.7, hanches = 1.8, roulis = 2.2, penche = 6, foulee = 0.95, leve = 1.7, lourd = 0.7, bizarre = 0.7, doigts = 20, tangue = 0.8, course = { 0.5, 1 }, posture = { bassin = V(0, 0, 4), colonne = V(-4, 0, 14), buste = V(-6, 8, 18), cou = V(6, -4, -22), tete = V(4, 0, -16), epauleG = V(20, 0, -20), coudeG = V(70, 0, 0) } }), -- court le corps tordu sur le côté
} :: { [string]: Style }

return C
