# VERTIGE : ouvrir, tester, régler et publier

**Un seul fichier suffit : `VERTIGE.rbxl`.** Les maps, les menus, tes titans, tes sérums, les réglages et ces explications sont dedans.

Trois autres textes sont rangés au même endroit, dans `ServerStorage` : `LISEZ_ANIMATIONS` (toutes les animations), `LISEZ_SONS` (tous les sons) et `LISEZ_MODELES` (les modèles qui manquent et quoi coller dans Meshy).

---

## 1. Ouvrir et essayer (2 minutes)

1. Lance **Roblox Studio** et connecte-toi.
2. **Fichier > Ouvrir à partir d'un fichier** (Open from File), puis choisis `VERTIGE.rbxl`.
3. Appuie sur **F5**. L'accueil s'affiche, tes titans arrivent en quelques secondes.
4. Clique sur **JOUER**, puis sur **Terrain d'entraînement** pour apprendre à voler.

Dans Studio, tous les sérums sont débloqués, la jauge est pleine, le rang A est ouvert et les achats en Robux sont offerts, exprès pour tester. Dans le jeu publié, il faut les gagner ou les payer.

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
| Z Q S D | se diriger, au sol et en vol | se diriger |
| A (maintenir) | câble gauche, droit vers le point visé | capacité 1 |
| E (maintenir) | câble droit, droit vers le même point | capacité 2 |
| Espace | saut, puis gaz si tu maintiens ; deux fois : double saut | saut lourd |
| S deux fois vite | saut en arrière | |
| Clic gauche | lames : maintenir pour charger, relâcher pour frapper ; lances : tirer | frapper (le coup change selon ta direction) |
| Clic droit | | se protéger |
| 1 et 2 | lames, lances | |
| R | changer de lames | capacité 3 |
| F | se ravitailler près d'une caisse (maintenir) ; sinon, sérum | redevenir humain (maintenir) |
| Maj | courir | courir |
| Tab | menu | menu |
| **P** (Studio) | tous les réglages, avec des curseurs | |
| **O** (Studio) | la salle de test : animations et sons | |

La manette et le téléphone marchent aussi : les boutons apparaissent tout seuls.

**Trois conseils pour voler** : accroche en hauteur, laisse-toi tirer, lâche quand tu **remontes**. Alterne gauche et droite. Vise la **nuque** : les chevilles font tomber le titan, les yeux l'aveuglent.

## 4. Les commandes de test (Studio seulement)

Lance une partie, ouvre le tchat et écris :

| Commande | Ce qu'elle fait |
|---|---|
| `/titan rapide` | un titan devant toi. Types : `normal`, `rapide`, `quatre`, `deviant` |
| `/titan deviant grand 3` | avec la taille (`petit`, `moyen`, `grand`) et le nombre |
| `/titan normal ventru sourire long` | avec le corps, le visage et la coiffure |
| `/serum colossal` | force un sérum et montre l'animation de la mallette |
| `/prochain feminin` | ta prochaine mission réussie donnera ce sérum |
| `/gagner` | termine la mission, gagnée |
| `/simuler` | tire un million de missions par rang et compte les sérums |
| `/riche` | 50 000 or et 5 000 cristaux |
| `/xp 5000` | de l'XP, pour essayer les niveaux et le pass |
| `/aide` | la liste |

## 5. Publier sur Roblox

1. Fais d'abord l'étape 2, puis **Fichier > Publier sur Roblox**. Donne un nom et une description.
2. **Fichier > Paramètres de l'expérience > Sécurité** : active l'accès de Studio aux **services d'API**. La sauvegarde marche alors aussi dans Studio.
3. Publie encore une fois.
4. Va sur roblox.com et lance ton jeu : pour l'instant, toi seul peux y entrer. Fais une mission, quitte, reviens, et vérifie que ton or est toujours là.
5. Pour l'ouvrir aux autres, Roblox demande une vérification d'âge et pose des questions sur le contenu. Réponds honnêtement : il y a des combats contre des géants, ni sang ni blessure.

**Nombre de joueurs** : sur le [tableau de bord](https://create.roblox.com/dashboard/creations), ouvre ton jeu, puis sa place, et mets au moins **8** joueurs par serveur (les raids se jouent à 8). Chaque partie se lance ensuite dans son propre serveur.

**Les sons** : le jeu publié a besoin de 5 fichiers à importer sur ton compte. Tout est expliqué dans `LISEZ_SONS`.

## 6. Les achats en Robux

Le jeu doit être publié. Sur le tableau de bord, ouvre ton jeu, puis **Monetization > Developer Products > Create developer product**. Crée un produit par ligne, avec le même prix. Ensuite, survole le produit, clique sur **⋯ > Copy Asset ID**, et colle le numéro dans `ReplicatedStorage > Vertige > Config > Boutique`, à la place du `0` de `produit = 0`.

| Produit | Contenu | Prix en Robux | Ligne dans `Boutique` |
|---|---|---|---|
| Bourse d'or | 500 or | 49 | `or_1` |
| Sacoche d'or | 1 600 or | 129 | `or_2` |
| Coffret d'or | 4 200 or | 299 | `or_3` |
| Coffre d'or | 10 000 or | 649 | `or_4` |
| Trésor du mur | 30 000 or | 1 599 | `or_5` |
| Éclats de cristal | 40 cristaux | 49 | `cristaux_1` |
| Poignée de cristaux | 125 cristaux | 129 | `cristaux_2` |
| Grappe de cristaux | 330 cristaux | 299 | `cristaux_3` |
| Géode | 820 cristaux | 649 | `cristaux_4` |
| Filon de cristal | 2 500 cristaux | 1 599 | `cristaux_5` |
| Corbeau de guerre | tenue | 399 | `tenue_corbeau` |
| Lames rubis | apparence des lames | 249 | `lame_rubis` |
| Pass premium, Saison des Braises | le pass de cette saison | 449 | `C.Saisons`, numéro 1 |

Les saisons 2 et 3 sont déjà écrites : crée leur produit avant avril et août 2027. **Les sérums et leur chance ne sont jamais vendus.** Tant qu'un numéro vaut 0, le bouton le dit au joueur et rien n'est débité.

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

**Le monde** (`Config > Monde`) : `Vent.force` pour tout le vent ; dans `Maps`, les nombres `vent`, `herbe`, `habitants`, `animaux` et `pluie` de chaque map (0 = aucun, 1 = normal, 2 = le double), et `ambiance` pour l'heure, la brume et les couleurs.

**Les titans ennemis** (`Config > Ennemis`) : nombre par rang, vitesse, vue, dégâts. **Les titans jouables** : `Config > Formes`. **Les noms** : `Config > Noms`.

## 8. Les récompenses et les sérums

Tout est dans `Config > Recompenses`. Une chance s'écrit entre 0 et 1 : `0.05` = 5 %, `0.001` = 0,1 %.

| Rang | Or | XP | Cristaux | Potion | Objet | Mythique | Sérum |
|---|---|---|---|---|---|---|---|
| C | 100 | 50 | 5 % de chance d'en gagner 5 | 3 % | 5 % commun | non | **0** |
| B | 250 | 120 | 15 % : 10 | 6 % | 4 % rare | non | **0,1 %** |
| A | 600 | 300 | 30 % : 20 | 10 % | 2 % épique | 0,5 % | **0,3 %** |

Deux étoiles donnent +25 % d'or et d'XP, trois étoiles +50 %, la première victoire du jour double. Les chances ne bougent jamais.

**Ce qui a changé** : avant, une victoire donnait toujours un objet, avec 350 or en rang B et 1 200 en rang A. Les montants suivent maintenant ton tableau, et les objets sont vraiment rares.

- **Changer une chance** : change le nombre de la ligne. `serum = 0.002` en rang B double la chance.
- **Ajouter une récompense** : copie une ligne `skin = { chance = 0.04, rarete = "rare" }` dans un autre rang et change la rareté.
- **Ajouter un sérum** : mets son modèle dans `ReplicatedStorage > Modeles` avec le nom `serum_` suivi du titan, par exemple `serum_machoire`. Il entre tout seul dans le tirage, à part égale avec les autres. Le titan lui-même doit exister dans `Config > Formes` : ceux des 7 titans sont déjà prêts.

**Simulation de 1 000 000 de missions** (commande `/simuler`), partagée entre les 7 sérums :

| Rang | Attendu | Obtenu |
|---|---|---|
| C | 0 | 0 |
| B | environ 1 000 | 1 005 |
| A | environ 3 000 | 2 989 |

Si un joueur quitte pendant l'animation, il ne perd rien : le sérum est enregistré **avant** que la mallette s'ouvre.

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

**Accueil et boutique** (10 min) : ouvre chaque onglet, achète un objet (`/riche` avant), équipe-le, bois une potion, récupère une récompense du pass et une quête, quitte, reviens : tout est encore là.

**Le vol** (10 min, terrain d'entraînement) : câble gauche seul, câble droit seul, les deux, puis le gaz. Traverse la map sans toucher le sol. Charge un coup, vole, relâche sur une nuque. Passe aux lances, tire au sol puis en plein vol.

**Gaz et lames** : une mission de chaque rang à ton rythme, il doit rester du gaz. Descends sous 10 % : alerte et icône de ravitaillement. Casse une lame. Change de lames au sol, puis en vol. Vide tes 3 paires, puis ravitaille-toi.

**Les titans ennemis** : 20, 35 puis 50 titans selon le rang, tous là dès le début, aucun ne revient. Approche-toi : il court vers toi dès qu'il te voit. Repère les quatre types. Essaie la nuque, les chevilles, les yeux. Laisse-toi attraper et libère-toi.

**Les maps** : traverse chacune d'un bout à l'autre avec les câbles, regarde le vent, les habitants, les oiseaux.

**Tes titans** : transforme-toi avec chacun, essaie les trois capacités, la garde, la course, puis laisse le temps s'écouler. Sur le terrain d'entraînement, deux joueurs transformés peuvent se battre.

**Les récompenses** : `/gagner` dans chaque rang, vérifie les gains. `/prochain colossal`, gagne, quitte pendant l'animation, reviens : le sérum est dans l'inventaire.

**Les animations** (touche **O**, puis en jeu) : saute du mur et enchaîne des figures, tranche cinq nuques (cinq exécutions différentes), fais-toi attraper et libère-toi, finis une mission.

**À deux** : dans Studio, onglet **Test**, choisis **Serveur local** et **2 joueurs**. Recommence le vol, un combat et une transformation.

**Sur téléphone** : publie, puis ouvre le jeu dans l'application Roblox avec ton compte.

## 13. Ce qui manque encore

| Quoi | Aujourd'hui | Ce qu'il faut |
|---|---|---|
| Titan Mâchoire | il emprunte le corps du Marteau d'armes | son modèle 3D (`LISEZ_MODELES`) |
| Sons dans le jeu publié | bruits de secours fournis par Roblox | importer 5 fichiers (`LISEZ_SONS`) |
| Achats en Robux | offerts dans Studio, bloqués dans le jeu publié | créer les 13 produits, étape 6 |
| Relever un coéquipier à terre | les animations sont prêtes, le système n'existe pas | à décider ensemble |

## 14. À savoir avant de rendre le jeu public

- **Droits d'auteur.** Tes titans et plusieurs étiquettes de sérums ressemblent beaucoup à une licence connue. Roblox peut refuser les modèles ou retirer le jeu si le propriétaire le demande. Le reste (nom, logo, maps, menus, ennemis, musiques, code) est original ou libre de droits. Pour tester entre amis, le risque est faible ; pour un jeu public, le plus sûr est de changer ces modèles.
- **Ce qui a été testé, et comment.** Le jeu entier tourne dans un simulateur de Roblox que j'ai écrit : vol, missions, raids, transformations, menus, achats, sauvegarde. Mais **je n'ai pas accès à Studio** : la sensation de vol, la fluidité sur ton appareil et le jeu à plusieurs restent à essayer par toi. Je ne peux pas non plus écouter les sons.
