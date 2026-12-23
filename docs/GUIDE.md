# VERTIGE — le guide pour l'ouvrir, le tester et le publier

Tu as reçu trois fichiers :

- **VERTIGE.rbxl** : le jeu complet. C'est lui que tu ouvres.
- **VERTIGE_a_importer.zip** : les sons, les musiques, tes modèles 3D préparés, l'icône et la vignette.
- **GUIDE.md** : cette page.

---

## 1. Ouvrir et essayer (5 minutes)

1. Lance **Roblox Studio** et connecte-toi.
2. **File > Open from File**, puis choisis `VERTIGE.rbxl`.
3. Appuie sur **F5** (bouton **Play**).
4. L'accueil s'affiche. Tes titans et tes sérums apparaissent en quelques secondes : ils sont déjà dans le fichier.
5. Clique sur **JOUER**, puis sur **Terrain d'entraînement** pour apprendre à voler.

Dans Studio, tous les sérums sont débloqués et la jauge est pleine, exprès pour tester. Une fois le jeu publié, il faut les gagner.

**Si quelque chose ne va pas** : ouvre **Window > Output**. Les messages du jeu commencent par `VERTIGE` et disent quoi faire. Copie-moi les lignes rouges si tu en as.

## 2. Les touches (clavier AZERTY)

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

## 3. Publier sur Roblox

1. **File > Publish**. Donne le nom, la description, puis l'icône et la vignette (`publication/icone.png` et `publication/vignette.png` dans le zip). Clique sur **Save**.
2. **File > Experience Settings > Security**, active :
   - **Allow Mesh / Image APIs** : obligatoire. Sans ça, dans le jeu publié, tes titans sont remplacés par des mannequins et les images du menu ne s'affichent pas.
   - **Enable Studio Access to API Services** : pour que la sauvegarde marche aussi dans Studio.
3. Clique sur **Save**, puis refais **File > Publish**.
4. Va sur roblox.com et lance ton jeu : pour l'instant toi seul peux y entrer. Fais une mission et vérifie que ton or est encore là après être sorti puis revenu.
5. Pour l'ouvrir aux autres : **File > Publish > Continue**. Roblox demande une vérification d'âge et pose une question sur le contenu du jeu. Réponds honnêtement : il y a des combats, mais ni sang ni blessure.

**Nombre de joueurs** : sur le [Creator Dashboard](https://create.roblox.com/dashboard/creations), ouvre ton jeu, puis **Places** > ta place, et mets au moins **8** joueurs par serveur (les raids se jouent à 8). Chaque partie se lance ensuite dans son propre serveur.

## 4. Mettre les vrais sons et les 3 musiques (10 minutes)

Au départ, le jeu utilise des bruits fournis avec Roblox et **aucune musique**. Les 36 bruitages et 3 musiques créés pour lui sont dans le zip, dossier `sons`.

1. Dézippe `VERTIGE_a_importer.zip`.
2. Dans Studio : **File > Import**. Va dans le dossier `sons`, sélectionne **tous** les fichiers (Ctrl + A), puis importe-les.
3. Attends que Roblox les valide (quelques minutes en général).
4. Dans l'**Explorer**, ouvre **ReplicatedStorage** et clique sur le dossier **Sons** pour le sélectionner.
5. Ouvre **Window > Asset Manager**, sélectionne tous les sons, clic droit, **Insert**.
6. Vérifie que chaque son garde son nom (`lame`, `gaz`, `musique_combat`…) et qu'il est bien **dans** le dossier `Sons`. Sinon, glisse-le dedans.

C'est tout : chaque son remplace le provisoire du même nom. Tu peux aussi mettre **ta** musique : il suffit qu'elle s'appelle `musique_accueil`, `musique_calme` ou `musique_combat`, et que tu aies le droit de l'utiliser.

## 5. Importer tes modèles 3D (conseillé, pas obligatoire)

Tes titans marchent déjà sans rien importer. Les importer rend le démarrage plus rapide, et ils marchent alors même sans l'option « Allow Mesh / Image APIs ».

1. **File > Import**, puis choisis les 4 fichiers du dossier `titans`. Garde les réglages proposés.
2. Glisse chaque titan de **Workspace** vers **ReplicatedStorage > Modeles**.
3. Vérifie les noms : `assaillant`, `feminin`, `cuirasse`, `colossal`.
4. Même chose avec les 5 fichiers du dossier `serums` : `serum_assaillant`, `serum_feminin`, `serum_cuirasse`, `serum_colossal`, `serum_bestial`.
5. Teste avec **F5**. Si les titans sont bien là, tu peux supprimer dans **ReplicatedStorage > Modeles > Integres** les dossiers qui commencent par `titan_` et `serum_` : le jeu devient plus léger à télécharger. Garde ceux qui commencent par `image_` (ce sont les images des menus).

Le jeu les prend en priorité. Leur taille à l'import n'a pas d'importance, il les met à la bonne échelle.

Prends bien les fichiers **du zip**, pas tes originaux : j'y ai ajouté le squelette qui permet aux titans de bouger.

## 6. Régler le jeu à ton goût

- **En jouant dans Studio, appuie sur P** : un panneau s'ouvre avec un curseur par réglage (vitesse, câbles, caméra, combat, transformation…). Tu vois l'effet tout de suite.
- Pour garder un réglage : arrête le jeu, ouvre **ReplicatedStorage > Vertige > Config**, puis le fichier du même nom, et recopie la valeur. Chaque ligne est expliquée en français.
- **Changer un nom** (le jeu, une map, un titan) : fichier `Config > Noms`.

## 7. Ce qu'il manque encore

| Quoi | Aujourd'hui | Ce qu'il faut |
|---|---|---|
| Modèle du Titan Bestial | son sérum se voit mais reste verrouillé | un GLB du titan, comme les quatre autres |
| Sons et musiques | bruits provisoires, pas de musique | les importer, étape 4 |
| Boutique, Quêtes, Passe de combat | « Bientôt disponible » | à décider pour une prochaine version |

## 8. À savoir avant de rendre le jeu public

- **Droits d'auteur.** Tes 4 titans et plusieurs étiquettes de sérums ressemblent beaucoup à une licence connue. Roblox peut refuser les modèles ou retirer le jeu si le propriétaire le demande. Tout le reste (nom, logo, maps, interface, sons, musiques, code) est original. Pour tester entre amis, le risque est faible ; pour un jeu public, le plus sûr est de changer ces modèles.
- **Un détail sur tes sérums** : celui du Colossal porte l'étiquette « ARMORED TITAN SERUM ». Elle est dessinée dans ton fichier, je n'y ai pas touché.
- **Ce qui a été testé, et comment** : le jeu entier tourne dans un simulateur de Roblox (vol, missions, 4 raids, 4 transformations, menus, sauvegarde), sans erreur. Mais **je n'ai pas accès à Studio** : la sensation de vol, la fluidité sur ton PC ou ton téléphone et le jeu à plusieurs restent à essayer par toi.
