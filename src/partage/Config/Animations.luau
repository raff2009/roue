--!strict
-- La liste de toutes les animations du jeu. Elle sert à la salle de test (touche O dans Studio) et au tableau docs/ANIMATIONS.md.
-- Chaque ligne : nom, groupe (1 = indispensable, 2 = importante, 3 = bonus), le geste, des mots-clés anglais pour chercher sur Meshy ou Mixamo.
-- Les durées et le moment où le coup touche sont lus dans Config/Mouvements (soldat) et Commun/Gestes (titans).
-- Les identifiants se collent dans Config/Mouvements : « Importees » pour le soldat, « ImporteesTitans » pour les titans.
local A = {}

export type Ligne = { nom: string, groupe: number, texte: string, mots: string, qui: string? }
local function liste(l: { { any } }): { Ligne }
	local r = {}
	for _, x in l do
		table.insert(r, { nom = x[1], groupe = x[2], texte = x[3], mots = x[4], qui = x[5] })
	end
	return r
end

-- Soldat : positions qui durent tant que l'action dure. Calculées en direct (pieds posés au sol, corps tourné vers les câbles).
A.Tenues = liste({
	{ "repos", 1, "Debout, poids sur une jambe, il respire. Les poignées pendent près des hanches.", "idle breathing sword" },
	{ "marche", 1, "Marche souple : talon, plante, pointe. Les hanches tournent, les bras balancent à l'opposé.", "walking" },
	{ "course", 1, "Course penchée en avant, genoux hauts, lames gardées en arrière.", "running" },
	{ "sprint", 1, "Course à fond, buste très penché, bras en arrière.", "sprint ninja run" },
	{ "chute", 1, "Vol libre : une jambe repliée, l'autre traîne, bras ouverts.", "falling idle" },
	{ "cableD", 1, "Un câble à droite : l'épaule droite s'ouvre vers le point, les jambes partent du côté opposé.", "swinging rope one side" },
	{ "cableG", 1, "Un câble à gauche : le miroir du précédent.", "swinging rope one side" },
	{ "duo", 1, "Deux câbles : corps gainé, bassin en avant, jambes serrées qui traînent.", "flying forward superhero" },
	{ "gaz", 1, "Poussée de gaz : genoux qui remontent, puis corps tendu comme une flèche.", "flying fast boost" },
	{ "mur", 2, "Accroché à un mur, pieds à plat contre la pierre, genoux fléchis, prêt à repartir.", "wall hang idle" },
	{ "glisse", 2, "Glisse au sol, un genou plié, une main qui frôle le sol.", "running slide" },
	{ "pris", 1, "Dans la main d'un titan : jambes qui battent, buste qui force pour sortir.", "struggling captured" },
	{ "mort", 2, "Le corps se relâche d'un coup et tombe.", "falling death" },
})

-- Soldat : coups de lames.
A.Coups = liste({
	{ "fauche", 1, "Les deux lames traversent à l'horizontale, de l'épaule à la hanche opposée. Les hanches partent avant les bras.", "dual sword horizontal slash" },
	{ "remontee", 1, "Diagonale qui monte, de la hanche opposée jusqu'au-dessus de l'épaule.", "dual sword upward slash" },
	{ "descente", 1, "Diagonale qui descend, du dessus de l'épaule jusqu'à la hanche opposée.", "dual sword downward slash" },
	{ "croix", 1, "Les lames s'ouvrent en haut, se croisent devant lui et finissent aux hanches.", "dual blades cross slash" },
	{ "marteau", 1, "En piqué : tout le corps se cambre, puis les deux lames tombent ensemble.", "jump attack sword overhead" },
	{ "tourbillon", 1, "Bras tendus, il tourne sur lui-même comme une toupie dans la direction du vol.", "sword spin attack" },
	{ "execution1", 1, "Nuque, version 1 : coupe croisée, puis les bras s'ouvrent en grand.", "dual blades finisher cross" },
	{ "execution2", 2, "Nuque, version 2 : deux tours sur lui-même, lames tendues.", "spinning sword finisher" },
	{ "execution3", 2, "Nuque, version 3 : il roule sur le côté, puis remonte en coupant.", "roll slash finisher" },
	{ "execution4", 2, "Nuque, version 4 : salto avant, puis les deux lames tombent.", "front flip slash" },
	{ "execution5", 2, "Nuque, version 5 : double coupe en rasant le dos, un aller, un retour.", "double slash combo" },
})

-- Soldat : figures pendant le vol. Elles tournent tout le corps, elles se jouent par-dessus le reste.
A.Figures = liste({
	{ "vrille", 1, "Un tour sur lui-même, bras serrés, puis il s'ouvre.", "aerial twist" },
	{ "salto", 1, "Salto avant groupé, puis il s'ouvre pour freiner la rotation.", "front flip" },
	{ "saltoArriere", 2, "Salto arrière groupé.", "backflip" },
	{ "tonneau", 2, "Un tonneau sur le côté, jambes tendues.", "barrel roll aerial" },
	{ "bond", 1, "Grand saut vers le haut avec un tour complet, puis il flotte.", "backward dodge flip" },
	{ "double", 2, "Deuxième saut en l'air avec une demi-vrille.", "double jump" },
	{ "depart", 1, "Il fléchit, puis le gaz l'arrache du sol.", "jump take off" },
	{ "roulade", 1, "Arrivée rapide au sol : roulade par l'épaule.", "falling to roll" },
	{ "heros", 1, "Grosse arrivée : un genou à terre, une main au sol, les lames en arrière.", "superhero landing" },
	{ "appui", 2, "Deux pas sur un toit ou un mur avant de repartir.", "wall push off" },
	{ "projete", 1, "Il est projeté, le corps tourne, puis il se rattrape.", "knocked back flying" },
})

-- Soldat : gestes.
A.Gestes = liste({
	{ "degaine", 1, "Les poignées s'emboîtent sur les fourreaux, puis les lames sortent d'un coup sec.", "draw dual swords" },
	{ "rengaine", 2, "Un tour de poignet, les lames retrouvent leur fourreau, un petit déclic.", "sheathe dual swords" },
	{ "recharge", 1, "Il jette les lames usées, engage les poignées, sort les neuves, reprend la pose.", "reload swap weapon" },
	{ "ravitaillement", 1, "Accroupi : il dévisse les bonbonnes, emboîte les pleines, tourne la valve, recharge les lames.", "crouching repair kneeling" },
	{ "salut", 1, "Le poing droit part sur le côté, puis claque sur le cœur. Menton levé.", "military salute fist on chest" },
	{ "salutLame", 3, "L'ancien salut : la lame dressée devant le visage, puis abaissée.", "sword salute" },
	{ "lance", 1, "Un bras se tend vers la cible, la lance part, l'épaule encaisse le recul.", "one hand shooting recoil" },
	{ "rechargeLances", 2, "Il remet quatre lances sur les avant-bras, une main après l'autre.", "reload arm" },
	{ "armeLances", 2, "Il range les lames et verrouille les lances.", "equip weapon" },
	{ "armeLames", 2, "Il lâche les lances et reprend les lames.", "equip weapon" },
	{ "frappeMain", 1, "Attrapé : il frappe la main qui le tient.", "struggling punch" },
	{ "libere", 1, "Il se libère d'un grand coup de lame et s'éjecte.", "break free slash" },
	{ "genoux", 1, "Défaite : à genoux, tête basse, épaules qui montent et descendent.", "kneeling defeated idle" },
	{ "aTerre", 3, "Blessé, sur le dos, il s'appuie sur un coude. Prêt pour un futur système d'entraide.", "injured lying" },
	{ "aide", 3, "À genoux, il passe le bras de son coéquipier sur son épaule. Prêt pour un futur système d'entraide.", "help up revive" },
	{ "releve", 3, "Il se relève, une main au sol.", "getting up" },
	{ "regarde", 3, "Sur place, il regarde autour de lui.", "looking around" },
	{ "verifie", 3, "Sur place, il vérifie ses lames.", "weapon inspect" },
	{ "ajuste", 3, "Sur place, il remet sa sangle.", "adjusting clothes" },
})

-- Titans. « qui » : ceux qui s'en servent. Les gestes avec un côté ont leur miroir tout seul : ajoute _g au nom (direct_g).
A.TitansTenues = liste({
	{ "repos", 1, "Debout, il respire lourdement, le poids passe d'une jambe à l'autre.", "monster idle", "tous" },
	{ "marche", 1, "Pas lents et lourds, chaque pied s'écrase, les épaules suivent les hanches.", "giant walk", "tous" },
	{ "course", 1, "Course à pleine allure. Chaque titan a la sienne.", "monster run", "tous" },
})
A.Titans = liste({
	-- Coups
	{ "direct", 1, "Coup de poing droit : le pied pousse, la hanche tourne, le bras part en dernier.", "cross punch", "assaillant cuirasse bestial marteau" },
	{ "crochet", 1, "Crochet large, le coude à hauteur d'épaule, tout le buste tourne.", "hook punch", "assaillant cuirasse bestial marteau ennemi" },
	{ "uppercut", 1, "Il fléchit, puis le poing remonte sous le menton en poussant sur les jambes.", "uppercut", "assaillant cuirasse" },
	{ "marteau", 1, "Les deux mains jointes au-dessus de la tête, puis il s'écrase vers le bas.", "overhead smash two hands", "assaillant cuirasse bestial" },
	{ "sauvage", 1, "Rage : grand coup désordonné, tout le poids part avec le bras.", "berserk swing", "assaillant" },
	{ "coude", 2, "Coup de coude à courte distance.", "elbow strike", "assaillant feminin cuirasse marteau" },
	{ "genou", 2, "Coup de genou, les bras tirent l'adversaire vers lui.", "knee strike", "feminin assaillant cuirasse" },
	{ "low_kick", 1, "Coup de pied bas et sec dans la jambe.", "low kick", "feminin" },
	{ "circulaire", 1, "Coup de pied circulaire haut, les hanches s'ouvrent.", "roundhouse kick", "feminin" },
	{ "pied_retourne", 1, "Il se retourne et le talon part en dernier.", "spinning back kick", "feminin" },
	{ "balayage_jambe", 2, "Accroupi, la jambe rase le sol et fait un demi-cercle.", "leg sweep", "feminin" },
	{ "coup_pied", 1, "Coup de pied de face, comme dans un ballon.", "front kick", "marteau ennemi" },
	{ "coup_pied_lourd", 1, "Colossal : la jambe recule longtemps, puis traverse tout. Lent et dévastateur.", "giant heavy kick", "colossal" },
	{ "balayage", 1, "Le bras rase le sol en grand arc.", "arm sweep attack", "colossal cuirasse ennemi" },
	{ "raser", 1, "Le géant se penche, plie les genoux, et sa main rase le sol en grand arc.", "giant ground sweep", "colossal" },
	{ "ecraser", 1, "Le genou monte très haut, puis le pied s'écrase.", "stomp", "colossal ennemi" },
	{ "grand_bras", 1, "Bras très long lancé en fouet, le poing arrive en dernier.", "long arm swipe", "bestial" },
	{ "morsure", 1, "La tête part en avant, la mâchoire claque.", "bite attack", "ennemi" },
	-- Capacités
	{ "durcir", 1, "Il cogne ses poings l'un contre l'autre : le cristal pousse, étincelles.", "fists together power up", "cuirasse feminin" },
	{ "mains_durcies", 1, "Il lève les mains et les regarde, doigts écartés ; elles tremblent, durcissent, puis les poings se ferment d'un coup.", "looking at hands power up", "assaillant" },
	{ "enrage", 1, "Il hurle vers le ciel, bras ouverts, puis se jette en avant.", "rage roar", "assaillant" },
	{ "epuise", 2, "Après la rage : penché, mains sur les genoux, il souffle.", "exhausted breathing", "assaillant" },
	{ "charge", 1, "Il court tête baissée à travers tout.", "charge run", "assaillant" },
	{ "epaule", 1, "Charge l'épaule en avant, l'autre bras en arrière.", "shoulder charge", "cuirasse" },
	{ "saisir_titan", 1, "Il attrape l'adversaire par la tête et le soulève.", "grab head", "cuirasse" },
	{ "tenir_titan", 1, "Il le tient au-dessus du sol.", "holding choke lift", "cuirasse" },
	{ "jeter_titan", 1, "Un tour complet sur lui-même, puis il le projette.", "throw spin", "cuirasse" },
	{ "circulaire_tour", 1, "Coup de pied circulaire sur un tour complet, la jambe tendue.", "spinning roundhouse kick", "feminin" },
	{ "projection", 1, "Prise par-dessus l'épaule, l'adversaire s'écrase devant.", "shoulder throw judo", "feminin" },
	{ "esquive", 1, "Pas de côté très rapide, le buste se penche.", "dodge", "feminin" },
	{ "vapeur", 1, "Bras écartés, tout le corps se contracte, la vapeur sort.", "power release", "colossal" },
	{ "explosion", 1, "Il se recroqueville, retient sa chaleur, puis s'ouvre d'un coup.", "charging explosion", "colossal" },
	{ "forger", 1, "Bras tendu sur le côté, main ouverte ; l'éclair danse dans la paume, l'arme s'y forme, puis son poids tire le bras.", "summon weapon", "marteau" },
	{ "epee_droite", 1, "Coup d'épée large, de droite à gauche.", "great sword slash", "marteau" },
	{ "epee_revers", 1, "Le retour, de gauche à droite.", "great sword backslash", "marteau" },
	{ "epee_haut", 1, "L'épée tombe de haut en bas.", "great sword overhead", "marteau" },
	{ "epee_tour", 1, "Tour complet, l'épée tendue.", "great sword spin", "marteau" },
	{ "masse_large", 1, "Le marteau géant part en arrière et balaie tout devant.", "hammer swing", "marteau" },
	{ "masse_haut", 1, "Le marteau monte lentement, puis s'écrase.", "hammer overhead", "marteau" },
	{ "masse_saut", 1, "Il saute, le marteau au-dessus de la tête, et retombe avec.", "hammer jump attack", "marteau" },
	{ "parade", 2, "L'arme en travers devant lui.", "sword block", "marteau" },
	{ "rocher", 1, "Une main arrache un rocher du sol, l'autre se pose dessus, elles le broient ; puis lancer de baseball complet.", "baseball pitch", "bestial" },
	{ "grimper", 2, "Il monte au mur, une main puis l'autre.", "climbing wall", "bestial" },
	{ "plongeon", 1, "Il bondit, corps tendu vers la cible.", "leap attack", "feminin" },
	-- Garde et coups reçus
	{ "garde", 1, "Les deux avant-bras devant le visage.", "boxing guard", "assaillant colossal bestial marteau" },
	{ "garde_legere", 2, "Garde de boxeuse, une main ouverte devant.", "martial arts idle", "feminin" },
	{ "garde_armure", 2, "Bras croisés devant la poitrine, tête rentrée.", "cross arm block", "cuirasse" },
	{ "garde_nuque", 1, "Une main plaquée sur la nuque pour la protéger.", "hand on neck", "raid" },
	{ "touche", 1, "Coup léger : l'épaule et la tête partent en arrière.", "hit reaction light", "tous" },
	{ "projete", 1, "Coup lourd : il est soulevé du sol, bras et jambes en avant.", "knockback flying", "tous" },
	{ "au_sol", 1, "Étalé au sol.", "lying down", "tous" },
	{ "releve", 1, "Il se relève : une main, un genou, puis debout.", "getting up", "tous" },
	{ "saisi", 2, "Tenu par la tête, il se débat.", "choked struggling", "tous" },
	{ "reception", 1, "Atterrissage lourd, genoux fléchis, une main près du sol.", "hard landing", "tous" },
	{ "saut_lourd", 1, "En l'air, genoux remontés, bras ouverts.", "jump loop", "tous" },
	{ "genoux", 1, "Il tombe à genoux, les bras pendent.", "kneeling stunned", "tous" },
	{ "aveugle", 2, "Yeux touchés : une main sur le visage, l'autre fouille devant.", "blinded holding face", "ennemi raid" },
	{ "crier_ciel", 1, "Le cri de l'Assaillant : le torse se gonfle, la tête part en arrière, poings serrés. Il dure exactement comme le son.", "monster roar", "assaillant" },
	{ "crier_devant", 1, "Le rugissement du Bestial : penché, longs bras vers le sol, tête relevée. Il dure exactement comme le son.", "gorilla roar", "bestial" },
	{ "dresser", 1, "Les titans qui ne crient pas : bouche fermée, ils se redressent, tournent la tête, puis font un premier pas très lourd.", "heavy step", "feminin cuirasse colossal marteau" },
	{ "defier", 2, "Un boss change de phase : il se ramasse, puis se redresse d'un coup, bouche fermée.", "power up", "raid" },
	{ "eveil", 1, "Transformation : accroupi dans la vapeur, il déplie son corps et se met debout.", "rising from crouch", "tous" },
	{ "accroupi", 1, "Le début de la transformation, en boule.", "crouching idle", "tous" },
	{ "sortir", 1, "Se détransformer : il pose un genou et un poing au sol, baisse la tête et offre sa nuque.", "kneeling down exhausted", "tous" },
	-- Titans ennemis
	{ "repere", 1, "Il se fige, puis la tête tourne lentement vers sa proie.", "alert look", "ennemi" },
	{ "attraper", 1, "La main s'ouvre et se referme sur le joueur, les doigts un par un.", "grab reach", "ennemi feminin" },
	{ "attraper_deux", 2, "Il lance les deux mains en avant.", "two hand grab", "ennemi" },
	{ "tenir", 1, "Il lève lentement le joueur vers son visage.", "holding object to face", "ennemi" },
	{ "broyer", 2, "La main serre plus fort.", "crush hand", "ennemi" },
	{ "plonger", 2, "Il se jette à plat ventre, bras tendus.", "dive tackle", "ennemi" },
	{ "saut", 1, "Il fléchit et bondit sur sa proie.", "monster jump attack", "ennemi" },
	{ "fixer", 2, "Il fixe, la tête penchée.", "creepy stare", "ennemi" },
	{ "pencher", 3, "La tête s'incline trop loin sur le côté.", "head tilt creepy", "ennemi" },
	{ "voler", 3, "Il chasse les soldats qui lui tournent autour.", "swatting flies", "ennemi" },
	-- Chutes : le jeu choisit selon le sens du coup
	{ "mort", 1, "Il tombe à genoux, puis en avant. Le corps rebondit à peine, puis fume.", "death falling forward", "tous" },
	{ "mort_arriere", 1, "Il part en arrière, bras ouverts.", "death falling backward", "tous" },
	{ "mort_cote", 1, "Il s'écroule sur le côté.", "death falling side", "tous" },
	{ "mort_toit", 2, "Une maison devant lui : il s'affale sur le toit, les bras pendent.", "death collapse over", "ennemi" },
	{ "naitre", 3, "Il sort du sol ou de la brume et se redresse.", "zombie rising", "ennemi" },
	-- Prêtes, pas encore employées
	{ "lancer", 3, "Lancer court d'un objet.", "throw object", "personne" },
	{ "arracher", 3, "Il arrache quelque chose et tire.", "ripping", "personne" },
	{ "jet", 3, "Corps lancé en l'air.", "thrown", "personne" },
})

return A
