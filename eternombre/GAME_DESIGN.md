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

- Le monde couvre environ **3 km × 2 km**, soit le ratio 3:2 de `references/map.png` (à valider, voir section 10).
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
- Sortie du marché : un chemin vers le reste du Bois, bloqué par une barrière pour l'instant.
- Ambiance sonore : murmures de la foule, chuchotements dans les arbres, vent, braseros, marchands qui interpellent.

### Les marchands
1. **Grizzle**, gobelin alchimiste : potions, fioles lumineuses, chaudron.
2. **Krok**, gobelin forgeron : armes et boucliers, enclume, étincelles.
3. **Mère Odda**, vieille cuisinière humaine : plats, marmite, pains, viandes sur la braise.
4. **Snik**, gobelin voleur : objets rares et louches, cartes, clés, capuche.
5. **Vashka**, marchande d'armures : armures, capes, bottes.
6. **Bolg**, gobelin changeur d'or : pierres précieuses et trophées contre de l'or.

Chaque marchand a une animation d'idle et interpelle le joueur : « Hé toi, l'étranger ! Approche ! »

### Objets (effets en jeu)
- **Potions (Grizzle)** : soin rouge, 20 or, 50 % de vie. Force orange, 40 or, dégâts ×1,5 pendant 60 s. Invisibilité bleu pâle, 60 or, semi-transparent pendant 30 s, PNJ qui ne le voient plus. Vitesse verte, 35 or, course plus rapide pendant 45 s. Vision nocturne violette, 30 or, deux minutes.
- **Plats (Mère Odda)** : ragoût de sanglier, 15 or, vie max +10 pendant 5 min. Pain noir et fromage, 5 or, petit soin. Brochette de champignons lumineux, 10 or, vision nocturne légère. Hydromel, 8 or, endurance +20 %, vision légèrement floue.
- **Armes (Krok)** : épée rouillée, épée longue, hache, dague, bouclier en bois, bouclier en fer.
- **Armures (Vashka)** : armure de cuir, cotte de mailles, cape à capuche, bottes.

### Recoins et promeneurs
- PNJ promeneurs qui vont d'étal en étal, s'arrêtent, regardent, repartent, évitent le joueur.
- Groupes qui discutent dans les recoins : bulles de rumeurs en approchant (sorcier de la Forêt Sombre, vampire du lac, dragon).

---

## 5. Un personnage important par région

| Région | Personnage | Rôle |
| --- | --- | --- |
| Bois des Chuchotements | Marché (Grizzle, Krok, Odda, Snik, Vashka, Bolg), cuisinière, forgeron, taverne ; **le Rôdeur** | Zone de départ ; le Rôdeur guide le joueur vers la Forêt Sombre |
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

---

## 7. Systèmes

- **Déplacements** : ZQSD (disposition AZERTY) et souris ; Maj pour courir ; Espace pour sauter (à confirmer, voir section 10).
- **Interactions** : E près d'un PNJ ou d'un objet. Dialogue en boîte style parchemin : nom, portrait, texte qui s'écrit lettre par lettre, choix (« Voir la marchandise », « Parler », « Partir »). Point d'exclamation doré au-dessus des PNJ qui ont une quête.
- **Boutiques** : icône, nom, prix, description, bouton acheter. L'or diminue.
- **Inventaire** : I. Barre d'objets rapides : touches 1 à 4.
- **Journal de quêtes** : J. Objectifs en cours et terminés.
- **Cartes** : mini-carte en haut à droite, grande carte avec M (style Atlas). Marqueur de quête sur les deux, flèche à l'écran.
- **Combat** (étape 5) : clic gauche, combo de 3 coups ; clic droit maintenu, attaque lourde ; roulade d'esquive ; Maj + clic droit, parade au bouclier ; Tab, verrouillage de cible. Barres de vie (rouge) et d'endurance (verte). Hit-stop, secousse de caméra, étincelles.
- **Ennemis** : patrouille, repère (champ de vision), poursuit, attaque, recule quand blessé. Lâchent de l'or et parfois des objets. Aucun ennemi dans le Marché ni dans les villes.
- **Boss** : barre de vie en bas de l'écran avec le nom. Attaques à apprendre et esquiver. Ogre, Nécromancien (invoque), Vampire (téléportation), Géant (onde de choc), Dragon (souffle, vol), Roi déchu, Démon (deux phases).
- **Mort** : écran « VOUS ÊTES MORT » en rouge qui apparaît lentement, retour au dernier point de sauvegarde.
- **Sauvegarde** : feux de camp et arbres à runes, dans le localStorage.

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

### Personnages
- Étape 4 : modèles GLB avec animations (Tripo/Meshy + Mixamo). En attendant, personnages provisoires corrects, pas de cubes.
- Emplacement prévu : `models/` avec des noms simples (ex. `models/sorcier.glb`). Confirmé à l'étape 4.

### Méthode de travail
- Chaque étape : captures d'écran de la zone concernée, vérification visuelle, corrections avant livraison.
- Un prompt à la fois, dans l'ordre. Chaque étape ne touche pas au reste sauf indication.

---

## 10. Questions ouvertes et incohérences

1. **Échelle** : la carte fait 3:2 et sa barre d'échelle indique 1000 km, alors que le prompt 2 demande environ 3 km × 3 km. Proposition : 3 km × 2 km (ratio de la carte). À valider.
2. **Barre d'espace** : le prompt 1 la donne pour sauter, le prompt 5 pour la roulade en combat. Proposition : Espace saute hors combat, et roulade en combat. À valider.
3. **Ancien prototype** : tout ce que j'ai fait (Grand Marché, château de Valmorne, village, grotte) doit-il être repris dans le Bois des Chuchotements en remplacement du décor actuel, ou seulement le marché ? Dans le second cas, les autres zones sont retirées du Royaume.
4. **personnages.png** : non fourni. L'apparence du Chevalier et des PNJ sera à confirmer.
5. **Légende de la carte** : capitale, cité, ruines, donjon, tour, lieu maudit, forêt, montagne, fleuve, frontière. Ces icônes serviront aux marqueurs de la grande carte.
