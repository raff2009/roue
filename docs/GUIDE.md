# VERTIGE — le guide pour l'ouvrir, le tester et le publier

**Un seul fichier suffit : `VERTIGE.rbxl`.** Les maps, les menus, tes 4 titans et tes 5 sérums sont dedans.

---

## 1. Ouvrir et essayer (2 minutes)

1. Lance **Roblox Studio** et connecte-toi.
2. **Fichier > Open from File** (ouvrir depuis un fichier), puis choisis `VERTIGE.rbxl` sur ton ordinateur.
3. Appuie sur **F5** (bouton **Play**). L'accueil s'affiche, tes titans arrivent en quelques secondes.
4. Clique sur **JOUER**, puis sur **Terrain d'entraînement** pour apprendre à voler.

## 2. Enregistrer tes titans sur ton compte (une seule fois)

À faire **avant de publier**, ou tout de suite si l'accueil affiche « **TES TITANS NE SONT PAS ENCORE CHARGÉS** ». Roblox n'affiche un modèle dans un jeu publié que s'il est enregistré sur ton compte. Une ligne le fait pour toi :

1. Arrête l'essai avec **Stop**.
2. Ouvre **Fenêtre > Script > Barre de commande** (ou **Ctrl + 9**).
3. Colle cette ligne, puis clique sur **Exécuter** :

```lua
require(game.ServerStorage.INSTALLER)()
```

4. Suis l'avancement dans **Fenêtre > Sortie** : 20 étapes, jusqu'à « C'EST PRÊT ». Laisse Studio ouvert.
5. **Ctrl + S**, puis **F5**.

Si ça s'arrête en route, recolle la même ligne : elle reprend où elle en était. Si elle répond « Roblox refuse ici », ferme la fenêtre, rouvre `VERTIGE.rbxl` depuis ton ordinateur (**Fichier > Open from File**) et recommence.

**Si vraiment ça ne passe pas** : dans les paramètres de l'expérience (**Fichier > Experience Settings > Security**), active **Allow Mesh / Image APIs**. Tes titans s'affichent alors aussi dans le jeu publié.

Dans Studio, tous les sérums sont débloqués et la jauge est pleine, exprès pour tester. Une fois le jeu publié, il faut les gagner.

**Si quelque chose ne va pas** : ouvre **Fenêtre > Sortie**. Les messages du jeu commencent par `VERTIGE` et disent quoi faire. Copie-moi les lignes rouges si tu en as.

## 3. Les touches (clavier AZERTY)

| Touche | En soldat | En titan |
|---|---|---|
| Z Q S D | se diriger | se diriger |
| A (maintenir) | câble gauche | pouvoir 1 |
| E (maintenir) | câble droit | pouvoir 2 |
| Espace | saut, gaz en l'air, double saut | saut lourd |
| S deux fois vite | bond en arrière | |
| Clic gauche | frapper | frapper |
| Clic droit | | saisir |
| Maj | | courir |
| R | lames neuves | |
| F | sérum (maintenir = scène longue) | |
| Tab | menu | menu |
| P | réglages, seulement dans Studio | |

La manette et le téléphone marchent aussi : les boutons apparaissent tout seuls.

**Trois conseils pour voler**

- Accroche un câble en hauteur, laisse-toi balancer, lâche quand tu **remontes** : tu gagnes de la vitesse.
- Alterne gauche et droite sans toucher le sol.
- Vise la **nuque**. Les genoux font tomber le titan 8 secondes, les yeux l'aveuglent 5 secondes.

## 4. Publier sur Roblox

1. Fais d'abord l'étape 2 (la ligne à coller), puis **Fichier > Publish**. Donne le nom, la description, et si tu veux l'icône et la vignette (dossier `publication`, à me demander). Clique sur **Save**.
2. **Fichier > Experience Settings > Security**, active **Enable Studio Access to API Services** : la sauvegarde marche alors aussi dans Studio.
3. Clique sur **Save**, puis refais **Fichier > Publish**.
   Si un titan disparaît après la publication, ouvre **Fenêtre > Sortie** : clique sur le message d'autorisation du modèle et accepte. Roblox protège les modèles importés, il faut donner ton accord au jeu.
4. Va sur roblox.com et lance ton jeu : pour l'instant toi seul peux y entrer. Fais une mission et vérifie que ton or est encore là après être sorti puis revenu.
5. Pour l'ouvrir aux autres : **Fichier > Publish > Continue**. Roblox demande une vérification d'âge et pose une question sur le contenu du jeu. Réponds honnêtement : il y a des combats, mais ni sang ni blessure.

**Nombre de joueurs** : sur le [Creator Dashboard](https://create.roblox.com/dashboard/creations), ouvre ton jeu, puis **Places** > ta place, et mets au moins **8** joueurs par serveur (les raids se jouent à 8). Chaque partie se lance ensuite dans son propre serveur.

## 5. Mettre les vrais sons et les 3 musiques (10 minutes)

Au départ, le jeu utilise des bruits fournis avec Roblox et **aucune musique**. Les 36 bruitages et 3 musiques créés pour lui sont prêts : demande-moi le dossier `sons`. Ils ne peuvent pas être dans `VERTIGE.rbxl` : Roblox oblige à envoyer chaque son sur ton compte à la main.

1. Dans Studio : **Fichier > Import**. Va dans le dossier `sons`, sélectionne **tous** les fichiers (Ctrl + A), puis importe-les.
2. Attends que Roblox les valide (quelques minutes en général).
3. Dans l'**Explorer**, ouvre **ReplicatedStorage** et clique sur le dossier **Sons** pour le sélectionner.
4. Ouvre **Fenêtre > Asset Manager**, sélectionne tous les sons, clic droit, **Insert**.
5. Vérifie que chaque son garde son nom (`lame`, `gaz`, `musique_combat`…) et qu'il est bien **dans** le dossier `Sons`. Sinon, glisse-le dedans.

C'est tout : chaque son remplace le provisoire du même nom. Tu peux aussi mettre **ta** musique : il suffit qu'elle s'appelle `musique_accueil`, `musique_calme` ou `musique_combat`, et que tu aies le droit de l'utiliser.

## 6. Régler le jeu à ton goût

- **En jouant dans Studio, appuie sur P** : un panneau s'ouvre avec un curseur par réglage (vitesse, câbles, caméra, combat, transformation…). Tu vois l'effet tout de suite.
- Pour garder un réglage : arrête le jeu, ouvre **ReplicatedStorage > Vertige > Config**, puis le fichier du même nom, et recopie la valeur. Chaque ligne est expliquée en français.
- **Changer un nom** (le jeu, une map, un titan) : fichier `Config > Noms`.

## 7. Ce qu'il manque encore

| Quoi | Aujourd'hui | Ce qu'il faut |
|---|---|---|
| Modèle du Titan Bestial | son sérum se voit mais reste verrouillé | un GLB du titan, comme les quatre autres |
| Sons et musiques | bruits provisoires, pas de musique | les importer, étape 5 |
| Boutique, Quêtes, Passe de combat | « Bientôt disponible » | à décider pour une prochaine version |

## 8. À savoir avant de rendre le jeu public

- **Droits d'auteur.** Tes 4 titans et plusieurs étiquettes de sérums ressemblent beaucoup à une licence connue. Roblox peut refuser les modèles ou retirer le jeu si le propriétaire le demande. Tout le reste (nom, logo, maps, interface, sons, musiques, code) est original. Pour tester entre amis, le risque est faible ; pour un jeu public, le plus sûr est de changer ces modèles.
- **Un détail sur tes sérums** : celui du Colossal porte l'étiquette « ARMORED TITAN SERUM ». Elle est dessinée dans ton fichier, je n'y ai pas touché.
- **Ce qui a été testé, et comment** : le jeu entier tourne dans un simulateur de Roblox (vol, missions, 4 raids, 4 transformations, menus, sauvegarde), sans erreur. Mais **je n'ai pas accès à Studio** : la sensation de vol, la fluidité sur ton PC ou ton téléphone et le jeu à plusieurs restent à essayer par toi.
