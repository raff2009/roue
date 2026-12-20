# ROYAUME D'ÉTERNOMBRE : plan du jeu

RPG dark fantasy 3D en monde ouvert, dans le navigateur (Vite + Three.js), construit étape par étape.
Ce fichier est la référence de toutes les étapes : on le relit avant chaque prompt.

Références : `references/map.png` (l'Atlas du Royaume) et `references/personnages.png` (la Galerie des Héros et Monstres, pas encore fournie).

---

## 0. Décisions et corrections de Raffael (prioritaires sur le reste)

- **Le Marché des Chuchotements est dans le Bois des Chuchotements.** Il n'est plus une zone à part. Il est au cœur du Bois, au centre-sud de la carte.
- **Le marché est plus petit et plus bondé** que dans le prompt 1 : environ 90 à 110 m d'allée au lieu de 150 m, des étals serrés les uns contre les autres, plus de PNJ dans l'allée et dans les recoins.
- **Le monde reste grand** : il doit rester une grosse carte, avec toutes les régions de l'Atlas.
- Le prototype de la session précédente (Grand Marché, château de Valmorne, village, grotte) est un test technique. Son contenu est à reprendre dans le Bois des Chuchotements, en sachant que le décor n'est pas celui du Royaume. Voir la section 10 pour les questions ouvertes.

---

## 1. Vision et piliers

- Dark fantasy qui fait sentir le froid, la boue et la fumée, pas seulement l'obscurité.
- Un monde à explorer : chaque région a son biome, sa lumière, ses sons et ses dangers.
- Un monde qui vit : marchands, promeneurs, gardes, habitants avec leurs trajets.
- Réalisme visuel au service de l'ambiance : PBR, éclairage soigné, brouillard, ombres douces.
- Fluidité : 60 images par seconde en navigation normale.

---

## 2. Le monde : ROYAUME D'ÉTERNOMBRE

### Échelle

- Le monde couvre **6 km × 4 km**, soit le ratio 3:2 de `references/map.png`. Décision de la section 0 : « faut qu'elle soit bien bien grande », pour que les 17 régions tiennent sans se toucher. La taille est la constante `WORLD` de `src/atlas/world.js`.
- Les régions sont à de vraies distances les unes des autres, reliées par des chemins et des ponts. Rien n'est collé.
- Repère de placement : fractions de la carte, x de 0 (ouest) à 1 (est), y de 0 (nord) à 1 (sud). Les valeurs ci-dessous sont des approximations à partir de l'Atlas.

### Les 17 régions

| Région | Position (x, y) | Biome et ambiance | Ciel (prompt 3) |
| --- | --- | --- | --- |
| Terres Gelées | 0,17 ; 0,07 | Neige, glace, forêts gelées au nord-ouest | blanc, neige |
| Citadelle des Glaces | 0,22 ; 0,18 | Forteresse bleutée sur les glaciers | blanc, neige |
| Monts du Néant | 0,50 ; 0,04 | Hautes montagnes sombres qui ferment le monde au nord | gris, lourd |
| Crête Infernale | 0,45 ; 0,14 | Roche noire, rivières de lave, fumée rouge | rouge et cendres |
| Désert Maudit | 0,70 ; 0,18 | Dunes, os géants, campement orc | sable, chaleur |
| Château des Ombres | 0,42 ; 0,35 | Château gothique noir sur une colline, visible de partout | nuit noire |
| Forêt Sombre | 0,20 ; 0,37 | Arbres très denses, lumière verte, tour du Sorcier | vert, brumeux |
| Marais Funèbres | 0,66 ; 0,42 | Eau stagnante, arbres morts, brume verte | vert brumeux |
| Ruines Ancestrales | 0,80 ; 0,36 | Colonnes brisées, temples effondrés | gris, poussière |
| Cité en Ruines | 0,20 ; 0,56 | Ruines urbaines, rues effondrées, squelettes | gris froid |
| Lac Maudit | 0,42 ; 0,60 | Lac sombre, tour sur une île | bleu nuit |
| Ville Maudite | 0,70 ; 0,55 | Ville entourée de murs, maisons à colombages, taverne, forge | nuit, fenêtres chaudes |
| Royaume Démoniaque | 0,90 ; 0,60 | Roche noire, lacs de lave, fumée rouge, forteresses | rouge sang |
| Plaine des Déchus | 0,25 ; 0,73 | Herbe sèche, terre rouge, épées plantées | ciel bas, couleur rouille |
| Bois des Chuchotements | 0,55 ; 0,72 | Forêt sombre, marché caché, lucioles, champignons lumineux | voûte d'arbres, lumière filtrée |
| Nécropole Oubliée | 0,75 ; 0,77 | Tombes, mausolées, statues | brume, cloches |
| Mer des Larmes | 0,40 ; 0,92 | Mer au sud avec des épaves et des créatures | noir et vent |

### Reliefs et éléments communs

- Terrain à vrai relief (bruit Simplex) : collines, vallées, falaises, rivières.
- Un fleuve traverse le monde, comme sur l'Atlas, avec des ponts de pierre.
- Un panneau de bois à chaque croisement, avec le nom des régions.
- Le nom de la région s'affiche à l'entrée, en police gothique.
- Mini-carte en haut à droite (prompt 2) et grande carte avec la touche M, dans le style de l'Atlas (légende, boussole, échelle).
- Grande carte (prompt 1, en place) : `src/atlas/` (géographie `world.js`, dessin `render.js`, touche M dans `overlay.js`, zoom `viewer.js`) et la page `atlas.html` (même dessin, export PNG). Le relief 3D du royaume n'est pas encore branché.

---

## 3. Le joueur et le départ

- Le joueur incarne le **Chevalier** de `personnages.png` (image non fournie pour l'instant : son apparence sera fixée à l'étape 4).
- Il commence dans le **Marché des Chuchotements**, dans une tente au fond de l'allée, sans souvenirs.
- Vue troisième personne, caméra fluide qui ne traverse pas les murs.

---

## 4. Le Marché des Chuchotements (zone de départ)

Dans le Bois des Chuchotements, au centre-sud. Zone sûre principale.

### Le lieu (révisé)
- Une allée de marché d'environ **90 à 110 m**, en terre battue et pavés usés, qui serpente entre des arbres immenses et tordus.
- Voûte de branches, mousse qui pend, racines géantes qui traversent le sol.
- De chaque côté : **environ 20 étals serrés** en bois, avec des toiles déchirées (rouge sombre, vert mousse, violet), caisses, tonneaux, sacs, cages.
- Lanternes accrochées aux branches et aux étals, bougies, braseros : lumière chaude orange contre la forêt bleu-vert.
- Lucioles vertes, brume au sol, champignons lumineux au pied des arbres.
- **Taverne « Le Gobelin Ivre »** construite autour d'un tronc géant : comptoir, tonneaux, tables, cheminée, chandelles. On peut entrer.
- **Tente** au fond du marché : le réveil du joueur.
- Au bout de l'allée : une petite place avec un feu de camp et un grand arbre à runes (point de sauvegarde).
- Recoins derrière les étals : une table de dés, deux silhouettes encapuchonnées qui chuchotent, un vieux sur une souche.
- Sortie du marché : un chemin de terre qui descend vers **Corbeval**, la petite ville voisine. La barrière a été retirée : la route est ouverte.
- Ambiance sonore : murmures de la foule, chuchotements dans les arbres, vent, braseros, marchands qui interpellent.
- **Forêt autour du marché** : chênes géants tordus aux racines à nu, pins sombres, bouleaux morts, troncs creux, arbres tombés, souches. Plusieurs couches de végétation (herbe qui ondule au vent, fougères, ronces, lierre, mousse), rochers couverts de mousse, menhir gravé de runes, cercle de pierres, champignons (dont lumineux), fleurs, toiles, nids, terriers, ossements, chariot abandonné, épée rouillée plantée dans une souche. Un ruisseau franchi sur des pas japonais, une petite cascade, des sentiers de terre qui partent de l'allée. Faune : oiseaux qui s'envolent à l'approche, corbeaux, papillons de nuit, lapins, un cerf au loin, lucioles la nuit. Brume et rayons de lumière. Le feuillage des grands arbres a deux niveaux de détail, et les répétitions sont instanciées.

### Les marchands (passe « stands pleins »)
Dix commerces nommés. Chaque enseigne est sculptée (titre et sous-titre), éclairée, lisible de loin. Chaque étal est rempli : comptoir, étagères, objets suspendus, sol et côtés.

1. **Morvax**, alchimiste-sorcier humain, « L'Alambic de Morvax : Potions & élixirs ». Étal ouest n° 1. Chaudron à vapeurs colorées, fioles sur étagères et en paniers, grimoires aux pages qui tournent, bocaux, hibou sur son perchoir.
2. **Brakkar**, forgeron humain à la barbe roussie (le design disait gobelin : voir section 10), « La Forge de Brakkar : Armes & améliorations ». Étal est n° 2. Armes et boucliers, enclume, étincelles. Il améliore l'arme équipée de +1 à +5 (or et lingots de fer ; pierres de forge au-delà de +3).
3. **Mère Odda**, vieille cuisinière humaine, « Cuisine de Mère Odda : Plats & pains ». Étal ouest n° 4. Personnage de la quête principale : elle n'est pas modifiée.
4. **Snik**, gobelin voleur, « Le Repaire de Snik : Objets rares & cartes ». Étal est n° 5. Cartes au trésor, clés, crochets, bombes, amulettes.
5. **Vashka**, marchande d'armures, « L'Étoffe de Vashka : Armures & capes ». Étal ouest n° 7. Armures sur mannequins, cotte de mailles, capes, bottes.
6. **Grubnik**, gobelin changeur d'or, « Le Coffre de Grubnik : Échange & or ». Étal est n° 8. Il achète gemmes, bijoux, crocs, peaux, os rares et trophées. « Vendre / Échanger » affiche le prix offert. « Négocier », une fois par visite : soit il monte son prix, soit il se vexe et le baisse. Trois échanges fixes, par exemple 3 crocs de loup contre une potion de soin.
7. **Gorga**, gobelin boucher, « La Boucherie de Gorga : Viandes & grillades ». Étal est n° 7. Viandes suspendues, guirlandes de saucisses, broche qui goutte, billot et hachoir.
8. **Sylva**, elfe archère, « L'Arc de Sylva : Arcs & flèches ». Étal est n° 0. Arcs, carquois, cible de paille.
9. **Orvel**, vieux mage aveugle, « La Rune d'Orvel : Runes & enchantements ». Étal ouest n° 9. Runes de feu, de glace et de foudre, appliquées à la lame de l'arme équipée.
10. **Hobb**, tenancier de la taverne, « Le Gobelin Ivre : Bière, hydromel & soupe ». Derrière le comptoir de la taverne, pas d'étal.

Les 11 autres étals sont tenus par des vendeurs anonymes (herbes et fioles, cuisine, ferraille, tissus) : décor et bavardage, sans boutique.

Chaque marchand a une animation de travail, une bulle de parole et sa propre réplique. Le dialogue propose « Acheter », « Vendre / Échanger », « Parler » (une réplique différente à chaque visite, une rumeur sur deux) et « Partir ».

### Objets (effets en jeu)
- **Potions (Morvax)** : soin rouge, 20 or, 50 % de vie. Grande soin rouge sombre, 55 or, 100 %. Invisibilité bleu pâle, 60 or, 30 s : les PNJ ne vous voient plus. Vision nocturne violette, 30 or, 2 min. Force orange, 40 or, dégâts ×1,5 pendant 60 s, aura orange. Faiblesse vert sombre, à lancer : dégâts ennemis réduits de moitié pendant 30 s. Vitesse vert clair, 35 or, 45 s. Peau de pierre grise, 55 or, dégâts reçus −40 % pendant 45 s. Feu rouge vif, à lancer. Chance dorée, 70 or, 5 min : coffres et ennemis donnent plus d'or. Fiole mystère noire, 12 or, effet bon ou mauvais au hasard.
- **Plats (Odda et Gorga)** : pain noir et fromage (5 or, +10). Ragoût de sanglier (15 or, +25, vie max +10 pendant 5 min). Brochette de champignons (10 or, vision légère). Petite brochette (6 or, +15). Saucisses grillées (12 or, +30). Côtes de sanglier (22 or, +30, endurance +20 % pendant 3 min). Gros jambon rôti (35 or, +20, vie max +20 pendant 5 min). Cuisse de bête géante (60 or, +60, force +20 % pendant 5 min).
- **Viande crue (Gorga, 3 or)** : mangée loin du feu, elle rend malade. Cuite au feu de camp, elle soigne de 20.
- **Boissons (Hobb)** : hydromel (8 or, endurance +20 %, vision floue), bière brune (4 or, +12), vin noir (14 or, chaleur pendant 3 min), soupe chaude (10 or, +35).
- **Armes (Brakkar)** : épée rouillée, épée longue, épée bâtarde, hache de guerre, masse, dague, lance ; boucliers en bois, en fer et à blason.
- **Armures (Vashka)** : armure de cuir, cotte de mailles, armure de plaques, cape à capuche, bottes.
- **Objets rares (Snik)** : carte au trésor (révèle un coffre caché dans la forêt), clé de coffre (usage unique), crochet de serrure (réussit une fois sur deux), bombe fumigène (combat), amulette du loup (vitesse +12 %), amulette de sang (1 point de vie par seconde).
- **Arcs (Sylva)** : arc court, arc long, carquois, flèches, flèches de feu, flèches empoisonnées.
- **Runes (Orvel)** : rune de feu, rune de glace, rune de foudre.
- **Or et trésors (Grubnik)** : rubis, saphir, émeraude, pierre de lune, bijou d'argent, couronne ébréchée, crocs et peaux de bêtes, os rare, sceau brisé, trophée d'ogre.

### Recoins et promeneurs
- PNJ promeneurs qui vont d'étal en étal, s'arrêtent, regardent, repartent, évitent le joueur.
- Groupes qui discutent dans les recoins : bulles de rumeurs en approchant (sorcier de la Forêt Sombre, vampire du lac, dragon).

---

## 5. Un personnage important par région

| Région | Personnage | Rôle |
| --- | --- | --- |
| Bois des Chuchotements | Marché (Morvax, Brakkar, Odda, Snik, Vashka, Grubnik, Gorga, Sylva, Orvel, Hobb), taverne ; **le Rôdeur** | Zone de départ ; le Rôdeur guide le joueur vers la Forêt Sombre |
| Corbeval (petite ville voisine) | **Borin**, tenancier du Sanglier Noir ; la silhouette encapuchonnée ; la serveuse, le barde, le chanteur et une vingtaine de clients | Taverne vivante, boutique de boissons, quête secondaire |
| Ville Maudite | Habitants, taverne, forge | Deuxième ville vivante |
| Forêt Sombre | **Le Sorcier**, dans sa tour au milieu des arbres | Donne la quête principale |
| Plaine des Déchus | Bandits | Adversaires, vol de la marchandise de Snik |
| Marais Funèbres | **L'Ogre** | Garde l'arc du Rôdeur |
| Désert Maudit | **Le chef Orc** et son campement | Duel pour une hache légendaire |
| Ruines Ancestrales | Cultistes | Rituel à arrêter |
| Cité en Ruines | Squelettes Guerriers | Ennemis, tonneau d'hydromel perdu |
| Nécropole Oubliée | **Le Nécromancien** | Fragment du Cœur |
| Lac Maudit | **Le Vampire**, dans la tour sur l'île | Fragment du Cœur |
| Citadelle des Glaces / Terres Gelées | **Le Géant** | Fragment du Cœur |
| Crête Infernale | **Le Dragon** | Garde la clé |
| Château des Ombres | **Le Roi déchu** et des Chevaliers morts-vivants | Révèle la malédiction |
| Royaume Démoniaque | **Le Démon** | Boss final |

---

## 6. Quêtes

### Quête principale : « Le Cœur d'Éternombre »
1. **Le réveil** : le joueur se réveille dans la tente au fond du Marché. Mère Odda lui donne à manger et 100 pièces d'or.
2. **La rumeur** : au marché, on parle d'un sorcier de la Forêt Sombre qui cherche un aventurier. Le Rôdeur propose de montrer le chemin.
3. **Le Sorcier** explique que le Cœur d'Éternombre a été brisé en 3 fragments et que le Démon veut les réunir.
4. **Les fragments** : chez le Nécromancien (Nécropole Oubliée), chez le Vampire (Lac Maudit), chez le Géant (Citadelle des Glaces).
5. **La clé** : le Sorcier reforme le Cœur, mais il faut une clé gardée par le Dragon (Crête Infernale).
6. **Le Roi déchu** (Château des Ombres) révèle qu'il a été maudit par le Démon.
7. **Combat final** contre le Démon dans le Royaume Démoniaque.

### Quêtes secondaires
- Le Rôdeur demande son arc, gardé par l'Ogre des Marais Funèbres.
- Snik, le gobelin voleur, a perdu sa marchandise face aux Bandits de la Plaine des Déchus.
- Le chef Orc propose un duel pour une hache légendaire.
- Arrêter le rituel des Cultistes dans les Ruines Ancestrales.
- Le tavernier a perdu un tonneau d'hydromel rare dans la Cité en Ruines.
- La silhouette encapuchonnée de la taverne de Corbeval demande trois crocs de loup. En échange, elle donne l'amulette de sang.

---

## 7. Systèmes

- **Déplacements** : ZQSD (disposition AZERTY) et souris ; Maj pour courir ; Espace pour sauter (à confirmer, voir section 10).
- **Interactions** : E à moins de 3 m d'un PNJ, d'un coffre ou de l'arbre à runes. On peut aussi cliquer un PNJ : la caméra se rapproche de lui et l'arrière-plan se floute. Dialogue en boîte parchemin à cadre de fer : médaillon avec le portrait du personnage (rendu 3D), nom, texte qui s'écrit lettre par lettre avec un bruit de plume (un clic le termine). Les choix réapparaissent après chaque réplique : « Montre-moi ta marchandise », « Je veux vendre », « Améliorer mon arme » (forgeron seulement), « Des rumeurs ? », « Qui es-tu ? », « Adieu » (Échap ou « Partir » ferme la boîte). Le message d'accueil change à chaque visite et selon l'or et l'ivresse. Point d'exclamation doré au-dessus des PNJ qui ont une quête.
- **Boutiques** : un grimoire qui s'ouvre (cuir, coins de fer, parchemin, bougies qui vacillent). Grille d'objets sur bois sombre, halo de couleur selon la rareté (commun gris, peu commun vert, rare bleu, épique violet, légendaire or). Fiche de l'objet : grande icône qui tourne, nom, rareté, description en italique, effets chiffrés, comparaison avec l'arme équipée (vert en plus, rouge en moins), prix avec pièce. En bas : quantité (− / +) et bouton « Acheter » (rouge et grisé si l'or manque). Onglets Acheter / Vendre / Améliorer. Articles et prix dans src/data/shops.json. Vente à environ 40 % du prix de référence ; Grubnik paie mieux et négocie une fois par visite. L'or affiché en haut diminue à chaque achat.
- **Inventaire** : I. Utiliser (potion, plat, carte), équiper, retirer. Barre d'objets rapides : touches 1 à 4.
- **Coffres** : couvercle qui se lève, pièces visibles à l'intérieur. Un verrou à runes marque un coffre fermé à clé : une clé l'ouvre à coup sûr (usage unique), un crochet une fois sur deux. Quatre coffres au marché, un caché dans la forêt : la carte au trésor le révèle, avec un rayon de lumière dorée. L'état des coffres est sauvegardé.
- **Journal de quêtes** : J. Objectifs en cours et terminés.
- **Cartes** : mini-carte en haut à droite, grande carte avec M (style Atlas). Marqueur de quête sur les deux, flèche à l'écran.
- **Combat** (étape 5) : clic gauche, combo de 3 coups ; clic droit maintenu, attaque lourde ; roulade d'esquive ; Maj + clic droit, parade au bouclier ; Tab, verrouillage de cible. Barres de vie (rouge) et d'endurance (verte). Hit-stop, secousse de caméra, étincelles.
- **Ennemis** : patrouille, repère (champ de vision), poursuit, attaque, recule quand blessé. Lâchent de l'or et parfois des objets. Aucun ennemi dans le Marché ni dans les villes.
- **Boss** : barre de vie en bas de l'écran avec le nom. Attaques à apprendre et esquiver. Ogre, Nécromancien (invoque), Vampire (téléportation), Géant (onde de choc), Dragon (souffle, vol), Roi déchu, Démon (deux phases).
- **Mort** : écran « VOUS ÊTES MORT » en rouge qui apparaît lentement, retour au dernier point de sauvegarde.
- **Sauvegarde** : feux de camp, arbres à runes et lit de l'étage du Sanglier Noir (« Dormir jusqu'à l'aube »), dans le localStorage.
- **Ivresse** (taverne de Corbeval) : jauge de 0 à 10 dans l'ATH. Paliers : Sobre (0), Joyeux (1–2), Pompette (3–4), Éméché (5–6), Bourré (7–8), Ivre mort (9–10). Elle baisse de 1 toutes les 30 secondes. À 10, l'écran s'éteint, le joueur se réveille dehors le lendemain matin, perd une partie de son or et reçoit « Gueule de bois » pendant 2 minutes. Les effets (flou, dérive, inversion des commandes à partir de 7, hoquets) sont en post-traitement et en son.

---

## 8. Ciel, lumière et atmosphère (étape 3)

- Skydome en GLSL. Lune immense et pâle avec cratères et halo. Planète rouge à anneaux, planète bleue plus petite, lune verdâtre lointaine, très lentes.
- Nébuleuse violette et bleue, étoiles qui scintillent, étoiles filantes, nuages qui défilent éclairés par en dessous.
- Cycle jour/nuit d'environ 10 minutes : aube dorée, jour gris, crépuscule rouge sang, nuit bleue.
- Rayons de lumière qui percent la voûte des arbres. Orages occasionnels.
- Brouillard plus épais la nuit et dans les vallées.
- Ciel par région (tableau section 2).
- Post-traitement : bloom, vignette, grain léger, étalonnage froid.

---

## 9. Technique et qualité

### Stack et modules
- Vite + Three.js, code en modules : `scene`, `world`, `market`, `npc`, `player`, `shop`, `inventory`, `dialogue`, `quests`, `combat`, `enemies`, `audio`, `ui`, `save`.
- Géométrie détaillée et matériaux PBR (bois usé, tissu, métal, verre). Aucun cube simple.
- Éclairage : lanternes avec ombres douces, bloom sur les fioles et le feu.

### Performances (objectif 60 FPS)
- `InstancedMesh` pour arbres, rochers, caisses, objets répétés.
- LOD sur le terrain et les modèles. Brouillard au loin.
- Ne charger en détail que les régions proches.
- Pool de lumières à budget fixe (pas de recompilation des shaders).
- Foule des PNJ : une instance par pièce et par archétype (`crowd.js`) ; un PNJ caché ou hors de portée ne coûte ni triangle ni appel.

### Personnages
- En attendant : deux archétypes procéduraux, d'après l'image de référence fournie. Le chevalier (plate sombre, heaume à fente de visière, tabard déchiré, gantelets) sert à tous les humains et elfes ; le gobelin (vert, maigre, voûté, grandes oreilles, nez crochu, pagne de cuir déchiré, pieds nus) sert à tous les gobelins. Les accessoires des marchands (bâton, hachoir, marteau, chope, plateau, luth, arc, sac, carquois, cape, tablier, capuche, haut-de-forme, dents en or, lunettes) sont repris sur ces modèles ; couvre-chefs et lunettes sont retirés pour les chevaliers.
- Étape 4 : modèles GLB avec animations (Tripo/Meshy + Mixamo). Un GLB par archétype suffira, à condition de garder les mêmes articulations (hanches, épaules, tête) pour que `pose()` l'anime.
- Emplacement prévu : `models/` avec des noms simples (ex. `models/sorcier.glb`). Confirmé à l'étape 4.

### Méthode de travail
- Chaque étape : captures d'écran de la zone concernée, vérification visuelle, corrections avant livraison.
- Un prompt à la fois, dans l'ordre. Chaque étape ne touche pas au reste sauf indication.

---

## 10. Questions ouvertes et incohérences

1. **Échelle** : la carte fait 3:2 et sa barre d'échelle indiquait 1000 km, alors que le prompt 2 demandait environ 3 km × 3 km. Tranché : 6 km × 4 km (décision de la section 0), barre d'échelle en km réels (1 km = 500 px sur la carte).
2. **Barre d'espace** : le prompt 1 la donne pour sauter, le prompt 5 pour la roulade en combat. Proposition : Espace saute hors combat, et roulade en combat. À valider.
3. **Ancien prototype** : tout ce que j'ai fait (Grand Marché, château de Valmorne, village, grotte) doit-il être repris dans le Bois des Chuchotements en remplacement du décor actuel, ou seulement le marché ? Dans le second cas, les autres zones sont retirées du Royaume.
4. **Apparence des PNJ** : l'image de référence (chevalier en plate, gobelin, quatre vues chacun) est arrivée, mais pas les fichiers 3D. Les deux archétypes en reprennent la silhouette et les couleurs : à valider à l'œil en jeu. Si les GLB ou FBX arrivent, ils remplaceront les archétypes.
5. **Légende de la carte** : capitale, cité, ruines, donjon, tour, lieu maudit, forêt, montagne, fleuve, frontière. Ces icônes serviront aux marqueurs de la grande carte.
6. **Prompt 1, passe « stands pleins » (décisions à valider)** : Grizzle devient Morvax (alchimiste-sorcier humain) ; Krok devient Brakkar, forgeron humain à la barbe roussie, alors que le design disait gobelin ; Bolg devient Grubnik (gobelin). Gorga (boucher), Sylva (elfe archère), Orvel (mage aveugle) et Hobb (tenancier) sont ajoutés. Mère Odda est gardée : elle porte la quête principale.
7. **Performances (à mesurer sur une vraie machine)** : les tests ont tourné sur SwiftShader, sans GPU, à environ 2 images par seconde : ce chiffre ne dit rien du 60 images par seconde. Mesure de la scène : environ 1 050 maillages, dont environ 590 pour les PNJ (regroupés en instances depuis la passe PNJ, point 10), environ 440 000 triangles, 12 lumières dont 10 ponctuelles.
8. **Mesure de cette passe** : appels de dessin réels (après le tri par le cadre de la caméra), six points de vue, avant → après. Scène : 4 979 → 4 844 appels (−3 %), triangles 1,76 M → 1,82 M (+4 %). Forêt seule : 25 à 169 appels → 46 à 104 selon le point de vue ; le sous-bois passe d'environ 1 120 cellules à 345 blocs de 32 m, et les toiles, rayons, taches de soleil et brume sont fusionnés. La porte de Corbeval, presque sans sous-bois, gagne 21 appels. Le gros reste ailleurs : au centre du marché, les PNJ font 274 appels, le marché 88 et la taverne 70. Les PNJ ont été regroupés depuis : voir le point 10. Le 60 images par seconde n'est pas vérifié (pas de GPU ici).
9. **Décisions prises dans cette passe (à valider)** : (a) la petite ville voisine s'appelle **Corbeval** ; (b) la barrière de sortie du marché est retirée ; (c) la quête de la silhouette (trois crocs de loup contre l'amulette de sang) est un choix provisoire ; (d) les portraits de dialogue sont des rendus 3D du personnage, pas des dessins ; (e) la police gothique est remplacée par une police à empattements, faute de police hors ligne ; (f) l'image de référence du marché (quatre vues) guide l'ambiance, elle n'est pas copiée ; (g) la caméra ne traverse plus les murs de la taverne, reste sous les poutres et pivote contre un mur ; (h) la forêt est volontairement sombre : à éclaircir si besoin.
10. **Mesure de la passe PNJ** (même méthode que le point 8, six points de vue) : 4 844 → 3 351 appels de dessin (−31 %). Forêt ouest 958 → 699, forêt profonde 866 → 810, allée du marché 1 077 → 787, centre du marché 896 → 677, porte de la ville 682 → 212, taverne 365 → 166. Appels de la forêt inchangés. Triangles : 1,82 M → 1,95 M (+7 %), à surveiller. Vérifié en jeu sur SwiftShader : clic sur un chevalier, un gobelin et Mère Odda, dialogues et portraits rendus. Le 60 images par seconde n'est pas vérifié (pas de GPU ici).
11. **Décisions de la passe PNJ (à valider)** : (a) tous les humains et elfes prennent le modèle du chevalier, tous les gobelins celui du gobelin ; (b) le tabard (ou le pagne) garde la couleur de tunique de chaque marchand, les passants tirent une teinte rouge-brun au sort ; (c) Mère Odda garde son ancien modèle (`classic: true` dans `data.js`), comme le prévoit la section 4 ; (d) le joueur garde son apparence (`makeCharacter`), il n'est pas passé au nouvel archétype ; (e) les portraits de dialogue des PNJ de foule sont rendus à partir de la même figurine.
