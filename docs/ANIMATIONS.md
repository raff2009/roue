# Toutes les animations de VERTIGE

Chaque animation existe déjà et marche dans le jeu. Ce tableau sert à les remplacer une par une si tu en trouves une plus belle.

**Pour les regarder** : dans Studio, lance le jeu (F5), puis appuie sur **O**. La salle de test montre chaque personnage et chaque geste, en vitesse normale, au ralenti ou image par image. Le trait rouge sur la barre de temps marque le moment où le coup touche.

## Le plus simple pour en changer une

Envoie-moi le fichier **FBX** téléchargé sur Meshy ou Mixamo et dis-moi quel geste il remplace. Je l'adapte au squelette du jeu et je te renvoie le fichier. Il n'y a rien à publier.

Pourquoi passer par moi : Roblox n'accepte une animation que si les os du fichier portent **exactement** les mêmes noms que ceux du personnage. Mixamo et Meshy en utilisent d'autres. Sans conversion, l'import donne une erreur ou un personnage immobile.

## Le faire toi-même dans l'Éditeur d'animation

1. **Le personnage.** Pour le soldat : onglet **Avatar**, bouton **Personnage**, choisis un personnage **R15**. Pour un titan : lance d'abord la ligne d'installation (guide, étape 2), puis fais glisser le titan depuis `ReplicatedStorage > Modeles` vers l'espace de travail.
2. **L'éditeur.** Onglet **Avatar**, bouton **Éditeur de clips** (Clip Editor). Clique sur le personnage, donne un nom à l'animation, puis **Créer**.
3. **Importer le FBX.** Clique sur les trois points **⋯** à côté du nom, puis **Importer > Depuis une animation FBX** (From FBX Animation), et choisis ton fichier. Tu peux aussi créer le geste à la main ici.
4. **Priorité.** Trois points **⋯ > Définir la priorité d'animation > Action**. Pour un geste marqué « boucle », active aussi le bouton de boucle.
5. **Publier.** Trois points **⋯ > Publier sur Roblox**. Dans **Créateur**, choisis **le même compte ou le même groupe que ton jeu** : sinon l'animation ne se joue pas une fois le jeu publié. Clique sur **Envoyer**.
6. **Copier le numéro.** Dans la **Boîte à outils**, onglet de tes créations, catégorie **Animations** : clic droit sur l'animation, puis **Copier l'ID de l'élément**.
7. **Coller le numéro.** Ouvre `ReplicatedStorage > Vertige > Config > Mouvements`.
   - Pour le soldat, dans `M.Importees`, colle le numéro entre les guillemets du bon nom : `recharge = "1234567890"`.
   - Pour un titan, dans `M.ImporteesTitans`, écris le geste dans la ligne du titan : `assaillant = { direct = "1234567890" }`. La ligne `tous` sert à tous les titans à la fois.
8. **Vérifier.** F5, touche **O**, choisis le personnage et le geste.

Le geste garde sa durée et ses dégâts : l'animation importée est étirée ou raccourcie pour que le coup touche au même moment. Si la ligne reste vide, le mouvement d'origine se joue.

**Ce qui ne se remplace pas par un numéro** : la marche, la course, le vol, les figures en l'air et les gestes des titans ennemis des missions. Ils sont calculés en direct pour poser les pieds sur le sol, suivre les câbles et regarder la cible. Pour ceux-là, envoie-moi le fichier.

**139 animations en tout** : 95 indispensables, 31 importantes, 13 bonus. Un geste de titan avec un côté existe aussi en miroir : ajoute `_g` au nom (`direct_g`).

## 1. Animations indispensables

| Nom | Personnage | Durée | Boucle | Le geste | Moments importants | Mots à chercher |
|---|---|---|---|---|---|---|
| `repos` | Soldat | 2 à 4 s | oui | Debout, poids sur une jambe, il respire. Les poignées pendent près des hanches. | — | idle breathing sword |
| `marche` | Soldat | 0,98 s la foulée | oui | Marche souple : talon, plante, pointe. Les hanches tournent, les bras balancent à l'opposé. | chaque pied au sol : son du pas | walking |
| `course` | Soldat | 0,54 s la foulée | oui | Course penchée en avant, genoux hauts, lames gardées en arrière. | chaque pied au sol : son du pas | running |
| `sprint` | Soldat | 0,43 s la foulée | oui | Course à fond, buste très penché, bras en arrière. | chaque pied au sol : son du pas | sprint ninja run |
| `chute` | Soldat | 2 à 4 s | oui | Vol libre : une jambe repliée, l'autre traîne, bras ouverts. | — | falling idle |
| `cableD` | Soldat | 2 à 4 s | oui | Un câble à droite : l'épaule droite s'ouvre vers le point, les jambes partent du côté opposé. | — | swinging rope one side |
| `cableG` | Soldat | 2 à 4 s | oui | Un câble à gauche : le miroir du précédent. | — | swinging rope one side |
| `duo` | Soldat | 2 à 4 s | oui | Deux câbles : corps gainé, bassin en avant, jambes serrées qui traînent. | — | flying forward superhero |
| `gaz` | Soldat | 2 à 4 s | oui | Poussée de gaz : genoux qui remontent, puis corps tendu comme une flèche. | — | flying fast boost |
| `pris` | Soldat | 2 à 4 s | oui | Dans la main d'un titan : jambes qui battent, buste qui force pour sortir. | — | struggling captured |
| `fauche` | Soldat | 0,52 s | non | Les deux lames traversent à l'horizontale, de l'épaule à la hanche opposée. Les hanches partent avant les bras. | touche à 0,22 s (clic court) ou 0,18 s (coup chargé) | dual sword horizontal slash |
| `remontee` | Soldat | 0,52 s | non | Diagonale qui monte, de la hanche opposée jusqu'au-dessus de l'épaule. | touche à 0,22 s (clic court) ou 0,18 s (coup chargé) | dual sword upward slash |
| `descente` | Soldat | 0,52 s | non | Diagonale qui descend, du dessus de l'épaule jusqu'à la hanche opposée. | touche à 0,22 s (clic court) ou 0,18 s (coup chargé) | dual sword downward slash |
| `croix` | Soldat | 0,52 s | non | Les lames s'ouvrent en haut, se croisent devant lui et finissent aux hanches. | touche à 0,22 s (clic court) ou 0,18 s (coup chargé) | dual blades cross slash |
| `marteau` | Soldat | 0,52 s | non | En piqué : tout le corps se cambre, puis les deux lames tombent ensemble. | touche à 0,22 s (clic court) ou 0,18 s (coup chargé) | jump attack sword overhead |
| `tourbillon` | Soldat | 0,52 s | non | Bras tendus, il tourne sur lui-même comme une toupie dans la direction du vol. | touche à 0,22 s (clic court) ou 0,18 s (coup chargé) | sword spin attack |
| `execution1` | Soldat | 0,95 s | non | Nuque, version 1 : coupe croisée, puis les bras s'ouvrent en grand. | la lame coupe : 0,00 à 0,22 s | dual blades finisher cross |
| `vrille` | Soldat | 0,55 s | non | Un tour sur lui-même, bras serrés, puis il s'ouvre. | — | aerial twist |
| `salto` | Soldat | 0,60 s | non | Salto avant groupé, puis il s'ouvre pour freiner la rotation. | — | front flip |
| `bond` | Soldat | 0,55 s | non | Grand saut vers le haut avec un tour complet, puis il flotte. | — | backward dodge flip |
| `depart` | Soldat | 0,28 s | non | Il fléchit, puis le gaz l'arrache du sol. | 0,06 s : le gaz pousse | jump take off |
| `roulade` | Soldat | 0,55 s | non | Arrivée rapide au sol : roulade par l'épaule. | 0,08 à 0,46 s : le tour | falling to roll |
| `heros` | Soldat | 0,80 s | non | Grosse arrivée : un genou à terre, une main au sol, les lames en arrière. | 0,07 s : le genou touche le sol | superhero landing |
| `projete` | Soldat | 0,75 s | non | Il est projeté, le corps tourne, puis il se rattrape. | — | knocked back flying |
| `degaine` | Soldat | 1,05 s | non | Les poignées s'emboîtent sur les fourreaux, puis les lames sortent d'un coup sec. | 0,34 s : les lames sortent | draw dual swords |
| `recharge` | Soldat | 1,20 s | non | Il jette les lames usées, engage les poignées, sort les neuves, reprend la pose. | 0,23 s : les lames usées partent ; 0,62 s : la poignée s'emboîte ; 0,82 s : les neuves sortent | reload swap weapon |
| `ravitaillement` | Soldat | 3,00 s | non | Accroupi : il dévisse les bonbonnes, emboîte les pleines, tourne la valve, recharge les lames. | 0,55 s : bonbonnes vides jetées ; 1,20 s : les pleines s'emboîtent ; 1,75 s : lames neuves | crouching repair kneeling |
| `salut` | Soldat | 2,10 s | non | Le poing droit part sur le côté, puis claque sur le cœur. Menton levé. | 0,30 s : le poing touche le cœur | military salute fist on chest |
| `lanceD` et `lanceG` | Soldat | 0,55 s | non | Un bras se tend vers la cible, la lance part, l'épaule encaisse le recul. | 0,13 s : la lance part | one hand shooting recoil |
| `frappeMain` | Soldat | 0,34 s | non | Attrapé : il frappe la main qui le tient. | 0,19 s : il frappe | struggling punch |
| `libere` | Soldat | 0,80 s | non | Il se libère d'un grand coup de lame et s'éjecte. | 0,10 à 0,38 s : la lame coupe | break free slash |
| `genoux` | Soldat | 3 s | oui | Défaite : à genoux, tête basse, épaules qui montent et descendent. | — | kneeling defeated idle |
| `repos` | Tous les titans | 3 à 5 s | oui | Debout, il respire lourdement, le poids passe d'une jambe à l'autre. | — | monster idle |
| `marche` | Tous les titans | 1,2 à 2,4 s la foulée | oui | Pas lents et lourds, chaque pied s'écrase, les épaules suivent les hanches. | chaque pied au sol : son, poussière, secousse | giant walk |
| `course` | Tous les titans | 0,6 à 1,4 s la foulée | oui | Course à pleine allure. Chaque titan a la sienne. | chaque pied au sol : son, poussière, secousse | monster run |
| `direct` | Assaillant, Cuirassé, Bestial, Marteau d'armes | 1,00 s | non | Coup de poing droit : le pied pousse, la hanche tourne, le bras part en dernier. | touche à 0,50 s | cross punch |
| `crochet` | Assaillant, Cuirassé, Bestial, Marteau d'armes, Titans ennemis | 1,00 s | non | Crochet large, le coude à hauteur d'épaule, tout le buste tourne. | touche à 0,50 s | hook punch |
| `uppercut` | Assaillant, Cuirassé | 1,00 s | non | Il fléchit, puis le poing remonte sous le menton en poussant sur les jambes. | touche à 0,50 s | uppercut |
| `marteau` | Assaillant, Cuirassé, Bestial | 1,27 s | non | Les deux mains jointes au-dessus de la tête, puis il s'écrase vers le bas. | touche à 0,67 s | overhead smash two hands |
| `sauvage` | Assaillant | 0,81 s | non | Rage : grand coup désordonné, tout le poids part avec le bras. | touche à 0,39 s | berserk swing |
| `low_kick` | Féminin | 0,65 s | non | Coup de pied bas et sec dans la jambe. | touche à 0,33 s | low kick |
| `circulaire` | Féminin | 0,98 s | non | Coup de pied circulaire haut, les hanches s'ouvrent. | touche à 0,44 s | roundhouse kick |
| `pied_retourne` | Féminin | 1,03 s | non | Il se retourne et le talon part en dernier. | touche à 0,48 s | spinning back kick |
| `coup_pied` | Marteau d'armes, Titans ennemis | 1,40 s | non | Coup de pied de face, comme dans un ballon. | touche à 0,80 s | front kick |
| `coup_pied_lourd` | Colossal | 2,60 s | non | Colossal : la jambe recule longtemps, puis traverse tout. Lent et dévastateur. | touche à 1,26 s | giant heavy kick |
| `balayage` | Colossal, Cuirassé, Titans ennemis | 1,70 s | non | Le bras rase le sol en grand arc. | touche à 0,95 s | arm sweep attack |
| `raser` | Colossal | 1,80 s | non | Le géant se penche, plie les genoux, et sa main rase le sol en grand arc. | touche à 1,00 s | giant ground sweep |
| `ecraser` | Colossal, Titans ennemis | 1,46 s | non | Le genou monte très haut, puis le pied s'écrase. | touche à 0,86 s | stomp |
| `grand_bras` | Bestial | 1,46 s | non | Bras très long lancé en fouet, le poing arrive en dernier. | touche à 0,76 s | long arm swipe |
| `morsure` | Titans ennemis | 1,48 s | non | La tête part en avant, la mâchoire claque. | touche à 0,78 s | bite attack |
| `durcir` | Cuirassé, Féminin | 1,20 s | non | Il cogne ses poings l'un contre l'autre : le cristal pousse, étincelles. | touche à 0,70 s | fists together power up |
| `mains_durcies` | Assaillant | 2,35 s | non | Il lève les mains et les regarde, doigts écartés ; elles tremblent, durcissent, puis les poings se ferment d'un coup. | touche à 1,60 s | looking at hands power up |
| `enrage` | Assaillant | 1,90 s | non | Il hurle vers le ciel, bras ouverts, puis se jette en avant. | touche à 0,85 s | rage roar |
| `charge` | Assaillant | 1,00 s | oui | Il court tête baissée à travers tout. | — | charge run |
| `epaule` | Cuirassé | 1,00 s | oui | Charge l'épaule en avant, l'autre bras en arrière. | — | shoulder charge |
| `saisir_titan` | Cuirassé | 1,20 s | non | Il attrape l'adversaire par la tête et le soulève. | touche à 0,60 s | grab head |
| `tenir_titan` | Cuirassé | 1,00 s | oui | Il le tient au-dessus du sol. | — | holding choke lift |
| `jeter_titan` | Cuirassé | 1,45 s | non | Un tour complet sur lui-même, puis il le projette. | touche à 0,75 s | throw spin |
| `circulaire_tour` | Féminin | 1,42 s | non | Coup de pied circulaire sur un tour complet, la jambe tendue. | touche à 0,62 s | spinning roundhouse kick |
| `projection` | Féminin | 1,55 s | non | Prise par-dessus l'épaule, l'adversaire s'écrase devant. | touche à 0,92 s | shoulder throw judo |
| `esquive` | Féminin | 0,50 s | non | Pas de côté très rapide, le buste se penche. | — | dodge |
| `vapeur` | Colossal | 1,00 s | oui | Bras écartés, tout le corps se contracte, la vapeur sort. | — | power release |
| `explosion` | Colossal | 4,00 s | non | Il se recroqueville, retient sa chaleur, puis s'ouvre d'un coup. | touche à 3,00 s | charging explosion |
| `forger` | Marteau d'armes | 4,70 s | non | Bras tendu sur le côté, main ouverte ; l'éclair danse dans la paume, l'arme s'y forme, puis son poids tire le bras. | touche à 3,80 s | summon weapon |
| `epee_droite` | Marteau d'armes | 0,78 s | non | Coup d'épée large, de droite à gauche. | touche à 0,38 s | great sword slash |
| `epee_revers` | Marteau d'armes | 0,76 s | non | Le retour, de gauche à droite. | touche à 0,36 s | great sword backslash |
| `epee_haut` | Marteau d'armes | 0,92 s | non | L'épée tombe de haut en bas. | touche à 0,46 s | great sword overhead |
| `epee_tour` | Marteau d'armes | 1,50 s | non | Tour complet, l'épée tendue. | touche à 0,62 s | great sword spin |
| `masse_large` | Marteau d'armes | 1,61 s | non | Le marteau géant part en arrière et balaie tout devant. | touche à 0,86 s | hammer swing |
| `masse_haut` | Marteau d'armes | 1,75 s | non | Le marteau monte lentement, puis s'écrase. | touche à 0,90 s | hammer overhead |
| `masse_saut` | Marteau d'armes | 2,30 s | non | Il saute, le marteau au-dessus de la tête, et retombe avec. | touche à 1,25 s | hammer jump attack |
| `rocher` | Bestial | 4,00 s | non | Une main arrache un rocher du sol, l'autre se pose dessus, elles le broient ; puis lancer de baseball complet. | touche à 3,05 s | baseball pitch |
| `plongeon` | Féminin | 1,00 s | oui | Il bondit, corps tendu vers la cible. | — | leap attack |
| `garde` | Assaillant, Colossal, Bestial, Marteau d'armes | 1,00 s | oui | Les deux avant-bras devant le visage. | — | boxing guard |
| `garde_nuque` | Titans de raid | 1,00 s | oui | Une main plaquée sur la nuque pour la protéger. | — | hand on neck |
| `touche` | Tous les titans | 0,60 s | non | Coup léger : l'épaule et la tête partent en arrière. | — | hit reaction light |
| `projete` | Tous les titans | 1,00 s | oui | Coup lourd : il est soulevé du sol, bras et jambes en avant. | — | knockback flying |
| `au_sol` | Tous les titans | 1,00 s | oui | Étalé au sol. | — | lying down |
| `releve` | Tous les titans | 1,50 s | non | Il se relève : une main, un genou, puis debout. | — | getting up |
| `reception` | Tous les titans | 0,71 s | non | Atterrissage lourd, genoux fléchis, une main près du sol. | touche à 0,26 s | hard landing |
| `saut_lourd` | Tous les titans | 1,00 s | oui | En l'air, genoux remontés, bras ouverts. | — | jump loop |
| `genoux` | Tous les titans | 1,00 s | oui | Il tombe à genoux, les bras pendent. | — | kneeling stunned |
| `crier_ciel` | Assaillant | 6,16 s | non | Le cri de l'Assaillant : le torse se gonfle, la tête part en arrière, poings serrés. Il dure exactement comme le son. | — | monster roar |
| `crier_devant` | Bestial | 12,04 s | non | Le rugissement du Bestial : penché, longs bras vers le sol, tête relevée. Il dure exactement comme le son. | — | gorilla roar |
| `dresser` | Féminin, Cuirassé, Colossal, Marteau d'armes | 2,70 s | non | Les titans qui ne crient pas : bouche fermée, ils se redressent, tournent la tête, puis font un premier pas très lourd. | touche à 2,12 s | heavy step |
| `eveil` | Tous les titans | 4,00 s | non | Transformation : accroupi dans la vapeur, il déplie son corps et se met debout. | — | rising from crouch |
| `accroupi` | Tous les titans | 1,00 s | oui | Le début de la transformation, en boule. | — | crouching idle |
| `sortir` | Tous les titans | 1,00 s | oui | Se détransformer : il pose un genou et un poing au sol, baisse la tête et offre sa nuque. | — | kneeling down exhausted |
| `repere` | Titans ennemis | 1,60 s | non | Il se fige, puis la tête tourne lentement vers sa proie. | touche à 0,60 s | alert look |
| `attraper` | Titans ennemis, Féminin | 1,82 s | non | La main s'ouvre et se referme sur le joueur, les doigts un par un. | touche à 0,92 s | grab reach |
| `tenir` | Titans ennemis | 1,00 s | oui | Il lève lentement le joueur vers son visage. | — | holding object to face |
| `saut` | Titans ennemis | 1,90 s | non | Il fléchit et bondit sur sa proie. | touche à 1,35 s | monster jump attack |
| `mort` | Tous les titans | 2,20 s | non | Il tombe à genoux, puis en avant. Le corps rebondit à peine, puis fume. | touche à 1,75 s | death falling forward |
| `mort_arriere` | Tous les titans | 2,20 s | non | Il part en arrière, bras ouverts. | touche à 1,50 s | death falling backward |
| `mort_cote` | Tous les titans | 2,20 s | non | Il s'écroule sur le côté. | touche à 1,60 s | death falling side |

## 2. Animations importantes

| Nom | Personnage | Durée | Boucle | Le geste | Moments importants | Mots à chercher |
|---|---|---|---|---|---|---|
| `mur` | Soldat | 2 à 4 s | oui | Accroché à un mur, pieds à plat contre la pierre, genoux fléchis, prêt à repartir. | — | wall hang idle |
| `glisse` | Soldat | 2 à 4 s | oui | Glisse au sol, un genou plié, une main qui frôle le sol. | — | running slide |
| `mort` | Soldat | 0,8 s | non | Le corps se relâche d'un coup et tombe. | — | falling death |
| `execution2` | Soldat | 1,00 s | non | Nuque, version 2 : deux tours sur lui-même, lames tendues. | la lame coupe : 0,00 à 0,50 s | spinning sword finisher |
| `execution3` | Soldat | 1,05 s | non | Nuque, version 3 : il roule sur le côté, puis remonte en coupant. | la lame coupe : 0,00 à 0,08 s, puis 0,32 à 0,56 s | roll slash finisher |
| `execution4` | Soldat | 1,05 s | non | Nuque, version 4 : salto avant, puis les deux lames tombent. | la lame coupe : 0,00 à 0,08 s, puis 0,34 à 0,58 s | front flip slash |
| `execution5` | Soldat | 1,00 s | non | Nuque, version 5 : double coupe en rasant le dos, un aller, un retour. | la lame coupe : 0,00 à 0,16 s, puis 0,20 à 0,42 s | double slash combo |
| `saltoArriere` | Soldat | 0,60 s | non | Salto arrière groupé. | — | backflip |
| `tonneau` | Soldat | 0,62 s | non | Un tonneau sur le côté, jambes tendues. | — | barrel roll aerial |
| `double` | Soldat | 0,45 s | non | Deuxième saut en l'air avec une demi-vrille. | — | double jump |
| `appui` | Soldat | 0,42 s | non | Deux pas sur un toit ou un mur avant de repartir. | 0,08 s : le pied pousse | wall push off |
| `rengaine` | Soldat | 1,25 s | non | Un tour de poignet, les lames retrouvent leur fourreau, un petit déclic. | 0,68 s : déclic du fourreau | sheathe dual swords |
| `rechargeLances` | Soldat | 1,50 s | non | Il remet quatre lances sur les avant-bras, une main après l'autre. | 0,55 s : bras droit ; 1,02 s : bras gauche | reload arm |
| `armeLances` | Soldat | 0,55 s | non | Il range les lames et verrouille les lances. | — | equip weapon |
| `armeLames` | Soldat | 0,55 s | non | Il lâche les lances et reprend les lames. | — | equip weapon |
| `coude` | Assaillant, Féminin, Cuirassé, Marteau d'armes | 0,75 s | non | Coup de coude à courte distance. | touche à 0,35 s | elbow strike |
| `genou` | Féminin, Assaillant, Cuirassé | 0,80 s | non | Coup de genou, les bras tirent l'adversaire vers lui. | touche à 0,38 s | knee strike |
| `balayage_jambe` | Féminin | 1,12 s | non | Accroupi, la jambe rase le sol et fait un demi-cercle. | touche à 0,52 s | leg sweep |
| `epuise` | Assaillant | 1,00 s | oui | Après la rage : penché, mains sur les genoux, il souffle. | — | exhausted breathing |
| `parade` | Marteau d'armes | 1,00 s | oui | L'arme en travers devant lui. | — | sword block |
| `grimper` | Bestial | 1,00 s | oui | Il monte au mur, une main puis l'autre. | — | climbing wall |
| `garde_legere` | Féminin | 1,00 s | oui | Garde de boxeuse, une main ouverte devant. | — | martial arts idle |
| `garde_armure` | Cuirassé | 1,00 s | oui | Bras croisés devant la poitrine, tête rentrée. | — | cross arm block |
| `saisi` | Tous les titans | 1,00 s | oui | Tenu par la tête, il se débat. | — | choked struggling |
| `aveugle` | Titans ennemis, Titans de raid | 1,00 s | oui | Yeux touchés : une main sur le visage, l'autre fouille devant. | — | blinded holding face |
| `defier` | Titans de raid | 2,20 s | non | Un boss change de phase : il se ramasse, puis se redresse d'un coup, bouche fermée. | touche à 0,85 s | power up |
| `attraper_deux` | Titans ennemis | 1,90 s | non | Il lance les deux mains en avant. | touche à 0,95 s | two hand grab |
| `broyer` | Titans ennemis | 1,19 s | non | La main serre plus fort. | touche à 0,59 s | crush hand |
| `plonger` | Titans ennemis | 3,10 s | non | Il se jette à plat ventre, bras tendus. | touche à 0,95 s | dive tackle |
| `fixer` | Titans ennemis | 0,80 s | non | Il fixe, la tête penchée. | — | creepy stare |
| `mort_toit` | Titans ennemis | 2,20 s | non | Une maison devant lui : il s'affale sur le toit, les bras pendent. | touche à 1,20 s | death collapse over |

## 3. Animations bonus

| Nom | Personnage | Durée | Boucle | Le geste | Moments importants | Mots à chercher |
|---|---|---|---|---|---|---|
| `salutLame` | Soldat | 2,00 s | non | L'ancien salut : la lame dressée devant le visage, puis abaissée. | — | sword salute |
| `aTerre` | Soldat | 3 s | oui | Blessé, sur le dos, il s'appuie sur un coude. Prêt pour un futur système d'entraide. | — | injured lying |
| `aide` | Soldat | 2,40 s | non | À genoux, il passe le bras de son coéquipier sur son épaule. Prêt pour un futur système d'entraide. | — | help up revive |
| `releve` | Soldat | 1,50 s | non | Il se relève, une main au sol. | — | getting up |
| `regarde` | Soldat | 3,00 s | non | Sur place, il regarde autour de lui. | — | looking around |
| `verifie` | Soldat | 2,60 s | non | Sur place, il vérifie ses lames. | — | weapon inspect |
| `ajuste` | Soldat | 2,40 s | non | Sur place, il remet sa sangle. | — | adjusting clothes |
| `pencher` | Titans ennemis | 2,80 s | non | La tête s'incline trop loin sur le côté. | — | head tilt creepy |
| `voler` | Titans ennemis | 1,00 s | oui | Il chasse les soldats qui lui tournent autour. | — | swatting flies |
| `naitre` | Titans ennemis | 2,00 s | non | Il sort du sol ou de la brume et se redresse. | touche à 1,40 s | zombie rising |
| `lancer` | Prête, pas encore employée | 1,26 s | non | Lancer court d'un objet. | touche à 0,66 s | throw object |
| `arracher` | Prête, pas encore employée | 1,50 s | non | Il arrache quelque chose et tire. | touche à 0,60 s | ripping |
| `jet` | Prête, pas encore employée | 1,00 s | oui | Corps lancé en l'air. | — | thrown |

## Ce que les moments déclenchent

« Touche » est l'instant où les dégâts, le son, la poussière et la petite secousse partent ensemble. Si tu crées tes gestes dans l'Éditeur d'animation, tu peux aussi poser un événement nommé `son` avec le nom d'un son du jeu dans sa case : le code sait le lire (`Sons.marqueurs`).

Les gestes `aTerre`, `aide` et `releve` du soldat sont prêts, mais **le jeu n'a pas encore de système pour relever un coéquipier** : on les voit seulement dans la salle de test.
