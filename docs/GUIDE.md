# VERTIGE : ouvrir, tester, régler et publier

**Un seul fichier suffit : `VERTIGE.rbxl`.** Les maps, les menus, tes titans, tes sérums, les réglages et ces explications sont dedans.

Trois autres textes sont rangés au même endroit, dans `ServerStorage` : `LISEZ_ANIMATIONS` (toutes les animations), `LISEZ_SONS` (tous les sons) et `LISEZ_MODELES` (les modèles, et comment ajouter les tiens).

---

## 1. Ouvrir et essayer (2 minutes)

1. Lance **Roblox Studio** et connecte-toi.
2. **Fichier > Ouvrir à partir d'un fichier** (Open from File), puis choisis `VERTIGE.rbxl`.
3. Appuie sur **F5**. L'accueil s'affiche, tes titans arrivent en quelques secondes.
4. Clique sur **JOUER**, puis **MISSIONS**, puis **S'ENTRAÎNER** tout en bas de la liste, pour apprendre à voler sans danger.

Dans Studio, tous les sérums sont débloqués, la jauge est pleine, le rang A et toutes les maps sont ouverts, et les achats en Robux sont offerts, exprès pour tester. Dans le jeu publié, il faut les gagner ou les payer.

## 2. Enregistrer tes modèles sur ton compte (une seule fois)

À faire **avant de publier**, ou tout de suite si l'accueil affiche « TES TITANS NE SONT PAS ENCORE CHARGÉS ». Roblox n'affiche un modèle dans un jeu publié que s'il est enregistré sur ton compte. Une ligne le fait pour toi, en 20 à 30 minutes :

1. Arrête l'essai avec **Stop**.
2. Ouvre **Fenêtre > Script > Barre de commande** (ou **Ctrl + 9**).
3. Colle cette ligne, puis clique sur **Exécuter** :

```lua
require(game.ServerStorage.INSTALLER)()
```

4. Suis l'avancement dans **Fenêtre > Sortie**, jusqu'à « C'EST PRÊT ». Laisse Studio ouvert.
5. **Ctrl + S**, puis **F5**.

Si ça s'arrête en route, recolle la même ligne : elle reprend où elle en était. Si elle répond « Roblox refuse ici », ferme la fenêtre, rouvre `VERTIGE.rbxl` depuis ton ordinateur et recommence.

**Si quelque chose ne va pas** : ouvre **Fenêtre > Sortie**. Les messages du jeu commencent par `VERTIGE` et disent quoi faire. Copie-moi les lignes rouges si tu en as.

## 3. Les touches (clavier AZERTY)

| Touche | En soldat | En titan |
|---|---|---|
| **Ctrl** | bloque la souris au centre pour viser ; encore Ctrl : elle est libre | pareil |
| Z Q S D | au sol : marcher. **En vol : Z monter, S descendre, Q à gauche, D à droite** | se diriger |
| **1** | **se transformer en titan** (jauge pleine) | |
| **2** | lames | capacité de la case 2 (ou A) |
| **3** | lances | capacité de la case 3 (ou E) |
| **4** | | capacité de la case 4 (ou R) |
| **5** | | **se détransformer** : le titan s'accroupit, la vapeur sort de sa nuque, tu sors |
| A (maintenir) | câble gauche : il te tire droit vers le petit carré du milieu | capacité de la case 2 |
| E (maintenir) | câble droit : pareil, vers le même point | capacité de la case 3 |
| Espace | saut normal ; **deux fois : double saut, très haut** | saut lourd |
| S deux fois vite | le plus grand saut | |
| Clic gauche | lames : maintenir pour charger, relâcher pour frapper ; lances : tirer | frapper **là où tu regardes** : le sol, le milieu ou le haut |
| Clic droit | | se protéger |
| R | changer de lames | capacité de la case 4 |
| F | se ravitailler près d'une caisse (maintenir) ; sinon, se transformer | se détransformer (maintenir) |
| Maj | courir | courir |
| Tab | menu | menu |
| **P** (Studio) | tous les réglages, avec des curseurs | |
| **O** (Studio) | la salle de test : animations et sons | |

**Choisir les capacités** : INVENTAIRE, onglet **TITANS**. Clique sur un titan, puis sur une case (2, 3 ou 4), puis sur la capacité à y mettre. Chaque titan en a quatre, tu en emportes trois.

Le petit carré du milieu change quand le point visé est accrochable. La manette et le téléphone marchent aussi : les boutons apparaissent tout seuls.

**Trois conseils pour voler** : accroche en hauteur, laisse-toi tirer, lâche quand tu **remontes**. Alterne gauche et droite. Vise la **nuque** : les chevilles font tomber le titan, les yeux l'aveuglent.

## 4. Tester vite (Studio seulement)

**Les touches de test**, pendant une partie :

| Touche | Ce qu'elle fait |
|---|---|
| **K**, **L** | rejoue la grande transformation sur place ; L au ralenti |
| **J** | la grande explosion du Colossal, devant toi |
| **N** | remet la map à neuf : maisons, arbres, sol, ciel |
| **U**, **I** | en titan : joue sa capacité (mains durcies, marteau, épée, lancer) ; I au ralenti |
| **0** | vide un quart du gaz |
| **6** | casse un carré de lame |
| **7** | casse la lame |
| **8** | recharge tout |
| **9** | met la transformation en recharge, puis la rend prête |
| **O** | la salle de test : toutes les animations et tous les sons |
| **P** | tous les réglages, avec des curseurs |

**Les commandes** : ouvre le tchat et écris :

| Commande | Ce qu'elle fait |
|---|---|
| `/titan rapide` | un titan devant toi. Types : `normal`, `rapide`, `quatre`, `deviant` |
| `/titan deviant grand 3` | avec la taille (`petit`, `moyen`, `grand`) et le nombre |
| `/titan normal ventru sourire long` | avec le corps, le visage et la coiffure |
| `/riche` | 100 000 pièces et 100 000 cristaux, pour ouvrir des coffres |
| `/famille ackerman` | donne une famille |
| `/serum colossal` | force un sérum et montre l'animation de la mallette |
| `/prochain feminin` | ta prochaine mission réussie donnera ce sérum |
| `/gagner` | termine la mission, gagnée |
| `/xp 5000` | de l'XP, pour essayer les niveaux et le pass |
| `/simuler` | tire un million de missions par rang et compte les sérums |
| `/aide` | la liste |

## 5. Publier sur Roblox

1. Fais d'abord l'étape 2, puis **Fichier > Publier sur Roblox**. Donne un nom et une description.
2. **Fichier > Paramètres de l'expérience > Sécurité** : active l'accès de Studio aux **services d'API**. La sauvegarde marche alors aussi dans Studio.
3. Publie encore une fois.
4. Va sur roblox.com et lance ton jeu : pour l'instant, toi seul peux y entrer. Fais une mission, quitte, reviens, et vérifie que ton or est toujours là.
5. Pour l'ouvrir aux autres, Roblox demande une vérification d'âge et pose des questions sur le contenu. Réponds honnêtement : il y a des combats contre des géants, ni sang ni blessure.

**Nombre de joueurs** : sur le [tableau de bord](https://create.roblox.com/dashboard/creations), ouvre ton jeu, puis sa place, et mets au moins **8** joueurs par serveur (les raids se jouent à 8). Chaque partie se lance ensuite dans son propre serveur.

**Si Roblox répond que le jeu est trop gros** (la limite est 100 Mo) : garde une copie de `VERTIGE.rbxl` sur ton ordinateur, puis, **après l'étape 2 seulement**, supprime `Reserve` et `INSTALLER` dans `ServerStorage` et publie. Le jeu n'en a plus besoin.

**L'image du jeu** : l'icône (512 x 512) et la grande image (1920 x 1080) de ta page Roblox sont prêtes. Demande-les-moi : elles ne peuvent pas être rangées dans `VERTIGE.rbxl`.

**Les sons** : le jeu publié a besoin de 5 fichiers à importer sur ton compte. Tout est expliqué dans `LISEZ_SONS`.

## 6. Les achats en Robux

Voici les prix validés. Tu peux les changer quand tu veux, dans `Config > Boutique` et sur Roblox. Le jeu doit d'abord être publié. Ensuite, pour chaque ligne :

1. Va sur le [tableau de bord](https://create.roblox.com/dashboard/creations) et ouvre ton jeu.
2. **Monetization > Developer Products > Create developer product**.
3. Écris le nom, mets le même prix que dans le tableau, puis enregistre.
4. Survole le produit, clique sur **⋯ > Copy Asset ID**.
5. Dans Studio, ouvre `ReplicatedStorage > Vertige > Config > Boutique` et colle le numéro à la place du `0` de `produit = 0`, sur la bonne ligne.
6. Publie encore une fois.

| Produit | Prix en Robux | Ligne dans `Boutique` |
|---|---|---|
| 10 cristaux | 5 | `cristaux_10` |
| 100 cristaux | 39 | `cristaux_100` |
| 500 cristaux | 169 | `cristaux_500` |
| 1 000 cristaux | 299 | `cristaux_1000` |
| 2 500 cristaux | 699 | `cristaux_2500` |
| 5 000 cristaux | 1 299 | `cristaux_5000` |
| 10 000 cristaux | 2 399 | `cristaux_10000` |
| 10 pièces | 5 | `or_10` |
| 100 pièces | 9 | `or_100` |
| 500 pièces | 25 | `or_500` |
| 1 000 pièces | 45 | `or_1000` |
| 2 500 pièces | 99 | `or_2500` |
| 5 000 pièces | 179 | `or_5000` |
| 10 000 pièces | 329 | `or_10000` |
| Pass premium, Saison des Braises | 449 | `C.Saisons`, numéro 1 |

Les saisons 2 et 3 sont déjà écrites : crée leur produit avant avril et août 2027. **Les sérums et leur chance ne sont jamais vendus.** Un achat n'est donné qu'une fois, même si le joueur quitte pendant le paiement. Tant qu'un numéro vaut 0, le bouton le dit au joueur et rien n'est débité.

### Les coffres

Il y en a six. Tout est dans `Config > Coffres` : le serveur tire dans la liste que le joueur voit avant d'acheter.

| Coffre | Prix | Mythique | Légendaire | Épique | Rare | Le reste |
|---|---|---|---|---|---|---|
| de la Recrue | 1 500 **pièces** | | | 2 % | 14 % | skin commun 20 %, 100 cristaux 6 %, potion 58 % |
| du Soldat | 1 000 cristaux | 1 % | 6 % | 18 % | | 3 500 pièces 30 %, 1 500 pièces 45 % |
| des Lames (camouflages) | 1 500 cristaux | 3 % | 15 % | 36 % | 46 % | |
| de l'Éclaireur (équipements) | 1 500 cristaux | 3 % | 15 % | 36 % | 46 % | |
| du Titan | 5 000 cristaux | 8 % | 30 % | 42 % | | 20 000 pièces 20 % |
| de la Légende | 9 000 cristaux | 22 % | 78 % | | | |

- **Déjà le skin ?** Le joueur reçoit des pièces à la place. Le nombre est écrit avant l'achat.
- **Fermer les coffres** : `Ouverts = false`. Ils restent visibles, avec « Bientôt ».
- **Règle de Roblox** : certains pays interdisent les tirages payés. Le jeu le vérifie tout seul, et ces joueurs achètent le skin directement.

### Les offres du jour et le cadeau du jour

- **Offres du jour** (boutique) : six skins à prix fixe, les mêmes pour tout le monde, renouvelés chaque jour. Le premier est à -30 %. Réglage : `C.Offres` dans `Config > Boutique`.
- **Cadeau du jour** (accueil) : un cadeau gratuit par jour, sept à la suite, puis on recommence. Un jour manqué ne fait rien perdre. Réglage : `C.Cadeaux` dans `Config > Boutique`.

## 7. Régler le jeu

**En jouant dans Studio, appuie sur P** : un curseur par réglage, l'effet est immédiat. Pour garder une valeur, arrête le jeu et recopie-la dans `ReplicatedStorage > Vertige > Config`. Chaque ligne est expliquée en français.

**Le vol** (`Config > Vol`), les 5 réglages qui comptent le plus :

| Réglage | Valeur | Si c'est trop lent | Si c'est trop rapide ou trop flottant |
|---|---|---|---|
| `VitesseTraction` | 135 | 155 | 115 |
| `Traction` | 260 | 310 : les câbles arrachent plus vite | 220 |
| `Guidage` | 1,6 | | 2,2 : tu vas plus droit vers le point |
| `Allegement` | 0,62 | | 0,45 : tu retombes plus vite |
| `Poussee` (gaz) | 175 | 210 | 145 |

**Le gaz** (`Config > Vol`) : s'il part trop vite, baisse `GazPoussee` (0,5 % par seconde de boost), puis `GazCoup` (0,25 % par départ). La dépense s'adapte toute seule au nombre de titans grâce à `TitansReference`.

**Les lames** (`Config > Combat`) : si elles cassent trop souvent, baisse `UsureCorps` (6 % par coup), puis `UsureNuque` (4 %), ou monte `Paires` (3 paires de rechange).

**Le ciel et les alentours** (`Config > MapConfig`) : la lumière, les nuages, les arbres, la distance du mur invisible. C'est toujours la journée, sans vent ni pluie. **La vie des maps** (`Config > Monde`, partie `Maps`) : `herbe`, `habitants`, `animaux` (0 = aucun, 1 = normal, 2 = le double).

**Les cris** (`Config > Cris`) : seulement l'Assaillant et le Bestial. **L'explosion du Colossal** : `Config > ColossalConfig`. **La grande transformation** : `Config > TransformationConfig`. **Les menus** (couleurs, police) : `Config > ThemeMenu`. **Le bas de l'écran** (gaz, lames, atouts) : `Config > HudConfig`.

**Les titans ennemis** (`Config > Ennemis`) : nombre par rang, vitesse, vue, dégâts. **Les titans jouables** : `Config > Formes`. **Les noms** : `Config > Noms`.

## 8. Les récompenses, les familles, les codes et tes skins

Tout est dans `Config > Recompenses`. Une chance s'écrit entre 0 et 1 : `0.05` = 5 %, `0.001` = 0,1 %.

| Rang | Pièces | XP | Cristaux | Potion | Matériel | Skins | Sérum |
|---|---|---|---|---|---|---|---|
| C | 100 | 50 | 5 % : 5 | 3 % | 5 % commun | non | **0** |
| B | 250 | 120 | 15 % : 10 | 6 % | 4 % rare | 3 % épique | **0,1 %** |
| A | 600 | 300 | 30 % : 20 | 10 % | 2 % épique | 5 % épique, 2 % légendaire, 0,5 % mythique | **0,3 %** |

Deux étoiles donnent +25 % de pièces et d'XP, trois étoiles +50 %, la première victoire du jour double. Les chances ne bougent jamais. Les cartes de l'écran MISSIONS lisent ce même tableau.

**Les maps à débloquer** : Ville-Haute au niveau 3, Château en Ruine au niveau 5 (`Config > Missions`, `Deblocage`). Le rang A s'ouvre après 10 missions de rang B.

**Simulation de 1 000 000 de missions**, partagée entre les 6 sérums :

| Rang | Attendu | Obtenu |
|---|---|---|
| C | 0 | 0 |
| B | environ 1 000 | 949 |
| A | environ 3 000 | 3 063 |

Si un joueur quitte pendant l'animation, il ne perd rien : le sérum est enregistré **avant** que la mallette s'ouvre.

### Les familles

On les gagne en mission. Une seule est active à la fois. Bonus et noms : `Config > Familles`. Chances : ligne `familles` de chaque rang, dans `Config > Recompenses`.

| Famille | Rareté | Bonus |
|---|---|---|
| **Ackerman** | mythique | +20 % de dégâts, +12 % de gaz, +10 % de vie |
| **Valmorg** | légendaire | transformation 25 % plus rapide à recharger, +12 % de vie |
| **Eisenhart** | épique | +20 % de solidité des lames, +8 % de dégâts |
| **Rochefer** | épique | +15 % de gaz, +10 % d'XP |
| Halvard | rare | +5 % de dégâts |
| Tessier | rare | +8 % de solidité des lames |
| Kestrel | rare | +6 % de gaz |
| Brandt | commune | +5 % de vie |
| Lorme | commune | +5 % d'XP |
| Dubosc | commune | +5 % de pièces |

| Chance d'en gagner une | Commune | Rare | Épique | Légendaire | Mythique (Ackerman) |
|---|---|---|---|---|---|
| Rang C | 4 % | 1 % | | | |
| Rang B | 4 % | 4 % | 1 % | 0,2 % | |
| Rang A | 2 % | 5 % | 3 % | 1 % | 0,2 % |

### Les codes à 6 chiffres

Ils sont dans `ServerScriptService > Vertige > Codes`, que les joueurs ne peuvent pas lire. Trois exemples pour essayer : `202700` (500 pièces et 20 cristaux), `151515` (une potion d'XP), `606060` (déjà expiré). **Change-les avant de publier.** Pour en ajouter un, copie une ligne :

```lua
["482913"] = { pieces = 2000, cristaux = 50, fin = { 2027, 6, 30 } },
```

Un code marche une fois par joueur. Après 5 codes faux, il faut attendre 5 minutes.

### Ajouter un skin (une ligne)

1. **Le modèle** : dans Studio, **Accueil > Importer 3D**, choisis ton fichier, puis range le résultat dans `ReplicatedStorage > Modeles` avec ce nom :

| Skin de… | Nom du modèle |
|---|---|
| titan (avec un squelette) | `dragon` |
| lames | `lame_dragon` |
| équipement tridimensionnel | `equipement_dragon` |
| sac à dos | `sac_dragon` |

2. **La ligne** : dans `Config > Skins`, copie une ligne et change-la :

```lua
{ id = "dragon", nom = "Dragon noir", categorie = "lames", rarete = "legendaire", modele = "dragon", texte = "Une petite phrase." },
```

Il apparaît tout seul dans l'inventaire, les coffres et les récompenses. Le plus simple reste de **m'envoyer le fichier** : je règle la taille, la place dans la main et la version légère pour le téléphone. Pour le pass, écris `{ objet = "dragon" }` dans une case vide `{}` de `Config > Boutique`.

## 9. Les maps : ancienne taille, nouvelle taille

Chaque zone de jeu a 4 fois plus de surface (deux fois plus large).

| Map | Avant (rayon) | Maintenant | Ce qui a été ajouté |
|---|---|---|---|
| Cité du Rempart | 470 studs | 940 | champs et fermes, artisans, quartier pauvre, forêt géante, quartier détruit, canal et port |
| Forêt Géante | 620 | 1 240 | torrent, lac, hameau de bûcherons, marais noyé, vieux fort, ravin |
| Bas-Quartiers | 420 | 840 | ateliers à hautes cheminées, quartier détruit, champs détrempés, forêt, passerelles et linge tendu |
| Ville-Haute | 500 | 1 000 | avenues d'arbres, palais, opéra, grand parc et bassins, vergers, artisans, forêt géante |
| Château en Ruine | 620 | 1 240 | bourg, abbaye et vignes, champ de bataille, forêt noire, camp de l'armée, moulin |
| Terrain d'entraînement | 620 | 1 240 | village, forêt géante, ruines, champs, poteaux d'accroche en boucle |

## 10. Ajouter un titan ennemi

**Un nouveau type, avec les corps du jeu** (facile) :

1. Dans `Config > Ennemis`, partie `Types`, copie le bloc du type le plus proche, par exemple `rapide = { … },`, et donne-lui un nouveau nom, par exemple `coureur`.
2. Change sa vitesse, sa vie, sa vue. `module` dit quel comportement il utilise : garde celui que tu as copié.
3. Ajoute son nom dans `OrdreTypes`, puis son nombre dans chaque rang (`C`, `B`, `A`).
4. F5, puis `/titan coureur`.

**Un nouveau comportement** : dans `ServerScriptService > Vertige > Ennemis`, copie `Rapide`, renomme la copie, change le code et mets son nom dans `module`.

**Un nouveau corps, visage ou coiffure** : envoie-moi le fichier 3D. Il faut le squelette du jeu, trois versions selon la distance et ses mesures ; je fais les trois. Si tu veux le faire toi-même : range les pièces dans `ReplicatedStorage > Modeles > Ennemis` avec les noms `corps_x_pres`, `corps_x_moyen` et `corps_x_loin` (pour un visage : `tete_x_pres` et `tete_x_loin` ; pour une coiffure : `cheveux_x_pres` et `cheveux_x_loin`), copie dans `Commun > RigsEnnemis` les mesures du corps ou du visage le plus proche sous le nom `x`, puis ajoute `"x"` dans la liste `Corps`, `Visages` ou `Coiffures` de `Config > Ennemis`.

## 11. Où est quoi

Tu n'as **aucun script à placer** : tout est déjà à sa place dans `VERTIGE.rbxl`.

| Endroit | Ce qu'il y a | Type |
|---|---|---|
| `ReplicatedStorage > Vertige > Config` | tous les réglages | ModuleScript |
| `ReplicatedStorage > Vertige > Commun` | squelettes, gestes, calculs partagés | ModuleScript |
| `ReplicatedStorage > Vertige > Maps` | la description de chaque map | ModuleScript |
| `ReplicatedStorage > Modeles` | tes titans, tes sérums, les pièces | modèles |
| `ServerScriptService > Vertige` | missions, titans, dégâts, sauvegarde, boutique | 1 Script (`Principal`) et ses ModuleScript |
| `StarterPlayer > StarterPlayerScripts > Vertige` | vol, caméra, poses, effets, sons, menus | 1 LocalScript (`Principal`) et ses ModuleScript |
| `ServerStorage` | maps rangées, `INSTALLER`, ces textes | |

## 12. Le test à suivre

Coche au fur et à mesure et note ce qui te gêne : tu peux me l'écrire tel quel.

**Accueil et boutique** (10 min) : ouvre chaque onglet, prends le cadeau du jour, ouvre chaque coffre (`/riche` avant), achète une offre du jour, équipe un skin, entre le code `202700`, bois une potion, récupère une récompense du pass et une quête, quitte, reviens : tout est encore là.

**Le vol** (10 min, terrain d'entraînement) : câble gauche seul, câble droit seul, les deux, puis le gaz. Traverse la map sans toucher le sol. Charge un coup, vole, relâche sur une nuque. Passe aux lances, tire au sol puis en plein vol.

**Gaz et lames** : une mission de chaque rang à ton rythme, il doit rester du gaz. Descends sous 10 % : alerte et icône de ravitaillement. Casse une lame : les carrés rouges disparaissent un par un. Change de lames au sol, puis en vol. Vide tes 3 paires, puis ravitaille-toi.

**Les titans ennemis** : 20, 35 puis 50 titans selon le rang, tous là dès le début, aucun ne revient. Approche-toi : il court vers toi dès qu'il te voit. Repère les quatre types. Essaie la nuque, les chevilles, les yeux. Laisse-toi attraper et libère-toi.

**Les maps** : traverse chacune d'un bout à l'autre avec les câbles, regarde le ciel bleu, les montagnes au loin, les habitants, les oiseaux. Sors de la ville : la campagne continue, puis un mur invisible t'arrête en douceur.

**Tes titans** : transforme-toi avec chacun (l'éclair, puis la boule d'énergie), essaie les capacités, frappe au sol, au milieu et en haut, la garde, la course, puis laisse le temps s'écouler. Avec le Colossal, attends l'explosion : maisons détruites, arbres brûlés, ciel rouge. Seuls l'Assaillant et le Bestial crient. Sur le terrain d'entraînement, deux joueurs transformés peuvent se battre.

**Les récompenses** : `/gagner` dans chaque rang, vérifie les gains. `/prochain colossal`, gagne, quitte pendant l'animation, reviens : le sérum est dans l'inventaire.

**Les animations** (touche **O**, puis en jeu) : saute du mur et enchaîne des figures, tranche cinq nuques (cinq exécutions différentes), fais-toi attraper et libère-toi, finis une mission.

**À deux** : dans Studio, onglet **Test**, choisis **Serveur local** et **2 joueurs**. Recommence le vol, un combat et une transformation.

**Sur téléphone** : publie, puis ouvre le jeu dans l'application Roblox avec ton compte.

## 13. Ce qui manque encore

| Quoi | Aujourd'hui | Ce qu'il faut |
|---|---|---|
| Cri de l'Assaillant | il garde le cri qu'il avait | ton fichier `cri-assaillant` |
| Sons de la transformation, « bombe atomique », clics des menus, musique d'arrivée… | silence à ces endroits | tes fichiers : la liste est dans `LISEZ_SONS`. La page que tu m'as envoyée pour la transformation ne contenait aucun son |
| Logo du gaz en 3D | un logo dessiné par moi | ton fichier `logo-gaz` |
| Skins de sacs à dos | catégorie vide, « Bientôt » | tes modèles |
| Sons dans le jeu publié | bruits de secours fournis par Roblox | importer 5 fichiers (`LISEZ_SONS`) |
| Achats en Robux | offerts dans Studio, bloqués dans le jeu publié | créer les 15 produits, étape 6 |
| Relever un coéquipier à terre | les animations sont prêtes, le système n'existe pas | à décider ensemble |

## 14. À savoir avant de rendre le jeu public

- **Droits d'auteur.** Tes titans, plusieurs étiquettes de sérums et le nom de famille « Ackerman » ressemblent beaucoup à une licence connue. Roblox peut refuser les modèles ou retirer le jeu si le propriétaire le demande. Le reste (nom, logo, maps, menus, ennemis, musiques, code) est original ou libre de droits. Pour tester entre amis, le risque est faible ; pour un jeu public, le plus sûr est de changer ces modèles et ce nom (`Config > Familles`, une ligne).
- **Ce qui a été testé, et comment.** Le jeu entier tourne dans un simulateur de Roblox que j'ai écrit : vol, missions, raids, transformations, menus, achats, sauvegarde. Mais **je n'ai pas accès à Studio** : la sensation de vol, la fluidité sur ton appareil et le jeu à plusieurs restent à essayer par toi. Je ne peux pas non plus écouter les sons.
