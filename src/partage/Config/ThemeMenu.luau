--!strict
-- Le style de tous les menus et de l'affichage en jeu : police, couleurs, tailles et icônes. Tout se change ici.
local T = {}

-------------------------------------------------------------- Police
T.Police = "rbxasset://fonts/families/FredokaOne.json" -- la même police partout, ronde et épaisse ; elle a tous les accents

-------------------------------------------------------------- Couleurs communes
T.Couleurs = {
	Contour = Color3.fromHex("160D22"), -- contour noir épais, autour de tout
	Noir = Color3.fromHex("160D22"), -- fond le plus sombre
	Fond = Color3.fromHex("2F6BF0"), -- fond d'une carte (change avec l'onglet ouvert)
	FondClair = Color3.fromHex("5B93FF"), -- fond d'une petite case (change avec l'onglet ouvert)
	Creux = Color3.fromHex("1A2F86"), -- fond d'une fenêtre, derrière les cartes (change avec l'onglet ouvert)
	Bord = Color3.fromHex("8FC0FF"), -- filet clair à l'intérieur des cartes (change avec l'onglet ouvert)
	Texte = Color3.fromHex("FFFFFF"), -- textes
	TexteDoux = Color3.fromHex("DDEBFF"), -- textes secondaires
	Papier = Color3.fromHex("FFF3CF"), -- papier clair
	Encre = Color3.fromHex("3A2140"), -- texte écrit sur le papier
	Or = Color3.fromHex("FFC928"), -- or
	OrClair = Color3.fromHex("FFE679"), -- reflet doré
	OrSombre = Color3.fromHex("D97F00"), -- or dans l'ombre
	Rouge = Color3.fromHex("FF3B4E"), -- rouge vif
	RougeClair = Color3.fromHex("FF7A86"), -- rouge éclairé
	RougeSombre = Color3.fromHex("B3122B"), -- rouge dans l'ombre
	Vert = Color3.fromHex("2FD046"), -- vert vif : lancer, équiper, récupérer
	VertClair = Color3.fromHex("8CFF8A"), -- vert éclairé
	Bon = Color3.fromHex("4BE35F"), -- succès
	Bleu = Color3.fromHex("2E9BFF"), -- bleu vif
	Cristal = Color3.fromHex("4FE3FF"), -- cristaux
	Violet = Color3.fromHex("9B4DFF"), -- violet vif
	Eteint = Color3.fromHex("7C88B4"), -- bouton qu'on ne peut pas utiliser
	EteintSombre = Color3.fromHex("4E5785"), -- dessous de ce bouton
	Survol = 0.1, -- durée d'une animation de survol, en secondes
	Ouverture = 0.22, -- durée d'ouverture d'une fenêtre, en secondes
}

-------------------------------------------------------------- Une couleur par onglet
-- cadre : bord de la fenêtre et bouton de l'accueil ; creux : fond derrière les cartes ; carte et clair : les cartes ; bord : filet clair.
local function teintes(cadre: string, creux: string, carte: string, clair: string, bord: string): { [string]: Color3 }
	return { cadre = Color3.fromHex(cadre), creux = Color3.fromHex(creux), carte = Color3.fromHex(carte), clair = Color3.fromHex(clair), bord = Color3.fromHex(bord) }
end
T.Onglets = {
	jouer = teintes("2FD046", "0E6B4A", "18A066", "35C77F", "9BFFB9"), -- JOUER : vert
	missions = teintes("2E9BFF", "173B9E", "2F6BF0", "5B93FF", "9CC8FF"), -- missions : bleu
	raids = teintes("FF3B4E", "7A1238", "C92750", "EE4E6B", "FFA3B0"), -- raids : rouge
	rejoindre = teintes("FF8A2B", "8A3412", "D9611E", "F58A3C", "FFCB94"), -- rejoindre : orange
	boutique = teintes("FFB81C", "9A4A08", "E07A12", "F59C2C", "FFE08A"), -- boutique : jaune
	inventaire = teintes("FF7A1A", "8C2F12", "D4551B", "F27A35", "FFC79A"), -- inventaire : orange
	quetes = teintes("22C7A0", "0B5E66", "14939A", "2FBDB9", "9DFBEA"), -- quêtes : turquoise
	passe = teintes("FF4FA0", "84206F", "C83A97", "EE66B4", "FFB6DD"), -- pass de combat : rose
	famille = teintes("E8283C", "6E1030", "B3203F", "DB4358", "FFB0A6"), -- famille : rouge et or
	code = teintes("9B4DFF", "3F1C94", "6B35D6", "8E5BF5", "CDB2FF"), -- code : violet
	parametres = teintes("3FB4FF", "184A8C", "2A78C9", "4C9FEA", "B2E0FF"), -- réglages : bleu ciel
	resultats = teintes("FFC928", "3A2288", "5A3FD0", "7D63F2", "C7B8FF"), -- résultats : violet et or
} :: { [string]: { [string]: Color3 } }

-------------------------------------------------------------- Boutons : couleur au repos, au survol, et dessous (l'épaisseur du bouton)
local function bouton(repos: string, survol: string, dessous: string): { Color3 }
	return { Color3.fromHex(repos), Color3.fromHex(survol), Color3.fromHex(dessous) }
end
T.Boutons = {
	vert = bouton("2FD046", "5BEB6B", "12862B"), -- lancer, équiper, récupérer
	rouge = bouton("FF3B4E", "FF6473", "B3122B"), -- fermer, quitter
	or_ = bouton("FFB81C", "FFD152", "C77400"), -- acheter
	bleu = bouton("2E9BFF", "62B8FF", "1560C4"), -- action simple
	violet = bouton("9B4DFF", "B77CFF", "5E1FC0"), -- code, options
	rose = bouton("FF4FA0", "FF7DBA", "B81F6C"), -- pass de combat
	orange = bouton("FF7A1A", "FF9A4D", "B84A00"), -- inventaire
	turquoise = bouton("22C7A0", "4FE3C0", "0C8468"), -- quêtes
	sombre = bouton("4D5BE8", "7480FF", "2B359E"), -- bouton normal
	metal = bouton("6D78C9", "8E98E6", "3F4890"), -- bouton discret
	rangC = bouton("2FD046", "5BEB6B", "12862B"), -- difficulté C : vert
	rangB = bouton("2E9BFF", "62B8FF", "1560C4"), -- difficulté B : bleu
	rangA = bouton("FF3B4E", "FF6473", "C77400"), -- difficulté A : rouge et doré
} :: { [string]: { Color3 } }

-------------------------------------------------------------- Formes et tailles (mesurées sur un écran de 1280 x 720)
T.Rayon = 14 -- arrondi des boutons et des cartes
T.RayonFenetre = 26 -- arrondi des fenêtres
T.Contour = 3 -- épaisseur du contour noir
T.ContourFenetre = 5 -- épaisseur du contour noir des fenêtres
T.Relief = 6 -- hauteur du bord foncé sous un bouton
T.ContourTexte = 0.075 -- contour noir des textes : part de la taille du texte
T.Motif = 0.9 -- transparence des petits motifs dans les fonds (1 = invisibles)

-------------------------------------------------------------- Mouvements des menus
T.Grossir = 1.05 -- un bouton survolé grossit un peu
T.Cascade = 0.028 -- écart entre deux cartes qui arrivent, en secondes
T.TourRayons = 16 -- les rayons de lumière font un tour en tant de secondes
T.Flotte = 5 -- les belles récompenses montent et descendent de tant de points

-------------------------------------------------------------- Icônes
-- Chaque nom utilisé par les menus, et l'icône en relief qui le dessine (voir Config/Icones pour la liste).
-- Pour mettre ta propre image, écris son numéro Roblox à la place : boutique = "rbxassetid://123456".
T.Icones = {
	or_ = "piece", -- pièces
	cristal = "cristal", -- cristaux
	xp = "xp", -- expérience
	gaz = "gaz", -- gaz : icône provisoire, à remplacer par ton logo 3D (A-IMPORTER/logo-gaz)
	lames = "lames", -- lames
	lame = "lame_seule", -- une lame
	lance = "lances", -- lances à tête explosive
	boutique = "boutique", -- onglet Boutique
	inventaire = "inventaire", -- onglet Inventaire
	quetes = "quetes", -- onglet Quêtes
	passe = "passe", -- onglet Pass de combat
	famille = "famille", -- onglet Famille
	blason = "famille", -- blason
	code = "code", -- onglet Code
	parametres = "reglages", -- Réglages
	jouer = "jouer", -- bouton JOUER
	missions = "missions", -- choix Missions
	raids = "raids", -- choix Raids
	rejoindre = "rejoindre", -- choix Rejoindre
	amis = "amis", -- inviter un ami
	embleme = "bouclier", -- emblème du jeu
	croix = "croix", -- fermer
	valide = "valide", -- fait, réussi
	fleche = "fleche", -- suivant
	plus = "plus", -- ajouter
	cadenas = "cadenas", -- verrouillé
	alerte = "alerte", -- attention
	info = "info", -- explication
	messages = "info", -- messages
	etoile = "etoile_or", -- étoile
	couronne = "couronne", -- pass premium, rang A
	trophee = "trophee", -- victoire
	cible = "cible", -- objectif
	crane = "crane", -- titans tués
	porte = "porte", -- défendre une porte, sortir
	temps = "temps", -- durée
	eclair = "eclair", -- transformation
	coeur = "coeur", -- vie
	cadeau = "cadeau", -- récompense
	vide = "cadre", -- rien pour l'instant
	coffre1 = "coffre1", -- coffre à 1 000 cristaux
	coffre2 = "coffre2", -- coffre à 5 000 cristaux
	titan = "skin_titan", -- skins de titans
	equipement = "equipement", -- skins d'équipement tridimensionnel
	sac = "sac", -- skins de sacs à dos
	reservoir = "reservoir", -- amélioration du gaz
	bobine = "bobine", -- amélioration des câbles
	potion = "potion_or", -- potion
	potion_or = "potion_or", -- potion de pièces
	potion_xp = "potion_xp", -- potion d'expérience
	serum = "serum_assaillant", -- sérum
	serum_assaillant = "serum_assaillant", -- sérum de l'Assaillant
	serum_feminin = "serum_feminin", -- sérum du Féminin
	serum_cuirasse = "serum_cuirasse", -- sérum du Cuirassé
	serum_colossal = "serum_colossal", -- sérum du Colossal
	serum_bestial = "serum_bestial", -- sérum du Bestial
	serum_marteau = "serum_marteau", -- sérum du Marteau d'armes
	musique = "musique", -- volume de la musique
	son = "son", -- volume des effets
	souris = "souris", -- sensibilité
	livre = "livre", -- aide
	pack1 = "piece", -- pack de pièces, du plus petit au plus gros
	pack2 = "pieces", -- pack de pièces
	pack3 = "pieces_sac", -- pack de pièces
	pack4 = "pieces_coffre", -- pack de pièces
	packc1 = "cristal", -- pack de cristaux, du plus petit au plus gros
	packc2 = "cristaux", -- pack de cristaux
	packc3 = "cristaux_grappe", -- pack de cristaux
	packc4 = "cristaux_coffre", -- pack de cristaux
} :: { [string]: string }

return T
