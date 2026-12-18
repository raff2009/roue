# Armurerie Premium — jeu Roblox

Fichier de lieu prêt à ouvrir dans Roblox Studio : `Armurerie.rbxlx`.
Il contient une carte extérieure en ruines (place circulaire, anneau de piliers, vallée, falaises, cascades,
dragons en os) avec la boutique au centre, les vitrines d'armes, les autels de coffres, l'éclairage, l'interface
de la boutique et tous les scripts Luau. C'est au pied de la boutique que les joueurs apparaissent.

> Important : ce projet a été construit et vérifié hors de Studio (voir « Ce qui a été vérifié »).
> La première ouverture dans Studio doit être suivie d'un test de jeu réel.

## 1. Ouvrir le jeu

1. Dans Roblox Studio : **Fichier → Ouvrir** et choisir `Armurerie.rbxlx`.
2. Publier le lieu une fois (**Fichier → Publier sur Roblox**) : les DataStores ne fonctionnent qu'avec un lieu publié.
3. Pour tester la sauvegarde en Studio : **Fichier → Paramètres de l'expérience → Sécurité → « Enable Studio Access to API Services »** (libellé anglais de Studio)
   (sans cela, le jeu fonctionne mais la progression n'est pas sauvegardée ; un avertissement s'affiche).
4. Lancer **Jouer** (un joueur) puis **Serveur et clients** (plusieurs joueurs) pour les tests d'achat.

Vérifier dans l'Explorateur :
- `Workspace > Map` : la place et l'anneau de ruines, la vallée, les falaises, les cascades, les dragons, les tours, et `Boutique` (colonnade, dôme doré, hall avec estrade et orbe, vitrines `WeaponSlot_<id>`, autels `CrateSlot_<id>`, apparitions `Spawn`).
- `ReplicatedStorage > Shared` (Catalog, Core/Profile, Core/Shop) et `Remotes` (6 RemoteFunction).
- `ServerScriptService > Server` (Main, DataService, ShopService).
- `StarterPlayer > StarterPlayerScripts > Client` (Main, ShopUI, Showroom, Inspect, Audio, etc.).
- `StarterGui > ArmurerieGui` (bouton Boutique, zone de messages, conteneur de la boutique).

## 2. Importer les 7 modèles 3D (indispensable pour voir les armes)

Les fichiers de la collection sont dans `assets/weapons/` (chaque `.mtl` doit rester à côté de son `.obj`).
Roblox ne peut pas importer ces maillages depuis un fichier `.rbxlx` : l'import se fait dans Studio.

| Fichier | Identifiant à donner au modèle importé |
|---|---|
| `01_Katana_Dragon.obj` | `sabre_dragon` |
| `02_Katana_Glacier.obj` | `sabre_glacier` |
| `03_Karambit_Arcane.obj` | `knife_arcane` |
| `04_Pistolet_Glace.obj` | `pistol_glacier` |
| `05_Prop_Lave.obj` | `mg_lava` (catégorie provisoire) |
| `06_Prop_Nature.obj` | `rifle_nature` (catégorie provisoire) |
| `07_Prop_Sniper_Dragon.obj` | `sniper_dragon` |

Pour chaque fichier :
1. **Importer** le `.obj` dans Studio (Importer un maillage / Import 3D), en gardant le `.mtl` dans le même dossier.
2. Mettre le modèle importé dans **`ReplicatedStorage > WeaponModels`**.
3. Le renommer avec l'identifiant du tableau ci-dessus (nom exact, sans espace).

Les modèles sont mis à l'échelle automatiquement (`fitLength` dans `src/shared/Catalog.luau`) et tournent dans leur vitrine.
Si un modèle est couché ou retourné, corriger `display.rotation` (en degrés) dans `Catalog.luau`, puis relancer le build.
Les couleurs du `.mtl` ne sont pas toujours reprises par Studio : les skins (Standard, Or, Braise, Glace, Arcane) colorent les armes par code.

Sans modèle importé, le socle reste vide et le jeu fonctionne quand même ; Studio affiche alors un avertissement dans la sortie.

## 3. Ce que fait le jeu

- **Boutique au centre de la carte**, là où l'on apparaît : catégories, grille, fiche (rareté, description, skins), achat avec confirmation, équipement, skins.
- **Vitrines** : chaque arme tourne lentement sur son socle ; le skin choisi se voit ; une arme non possédée apparaît sombre.
- **E sur un socle** ouvre la fiche de l'arme ; **F** inspecte l'arme sélectionnée (ou l'arme équipée) devant la caméra ; **Échap** ferme.
- **Coffres** : Standard (600 pièces) et Prestige (1 800 pièces). Un coffre donne un skin selon une table de rareté ; un doublon est remboursé en pièces.
- **Sécurité** : toute décision (prix, possession, tirage) est prise par le serveur. Les requêtes sont limitées en débit et chaque valeur est vérifiée.
- **Sauvegarde** : DataStore `ArmurerieProfile`, clé par UserId, sauvegarde à la sortie, toutes les 90 s et à la fermeture du serveur.
  Un chargement échoué n'écrit jamais rien (le joueur joue sans sauvegarde et est prévenu).
  Une version plus récente écrite par un autre serveur n'est pas écrasée (contrôle de révision).
- **Éclairage et effets** : technologie Future, atmosphère, bloom, rayons de soleil, correction colorimétrique ; lumières de vitrine, lustres, braseros et cristaux ; feu, cascades, brume et poussière dorée en particules.

## 4. Ce qui n'est pas fait (à savoir avant de publier)

- **Pas de mode PvP ni de cartes PvP** : le document « PVP » était vide.
- **Pas de Premium** : le document « premium » était vide.
- **Camouflage et coffre_rareté** : les documents étaient vides. Les coffres et les skins sont donc des données provisoires
  (`src/shared/Catalog.luau`) ; leur contenu réel reste à définir.
- **Audio** : aucun identifiant de son n'a été inventé. Renseigner `soundId` dans `src/client/AudioSlots.luau` avec des sons dont vous avez les droits.
  Les groupes (Musique, Ambiance, Effets, Interface) et les volumes sont en place.
- **Animations d'inspection** : présentation générique (rotation devant la caméra). Les gestes par catégorie demandent des animations R15 importées.
- **Modèles** : les 7 armes de la collection sont utilisées ; les catégories « Prop Lave » et « Prop Nature » sont des hypothèses à confirmer.
  Le pistolet à pompe, prévu dans le cahier des charges, n'a pas de modèle : son emplacement est réservé.
- **Manette** : la navigation au gamepad n'est pas configurée dans la boutique (clavier et tactile fonctionnent).
- **Équilibrage** : prix, pourcentages de coffres et pièces de départ (2 500) sont provisoires.
- **Carte** : elle est construite avec des pièces primitives (blocs, cylindres, sphères) et des particules, pas avec les modèles Blender. Le rendu reste donc en deçà de l'image de référence. Pour aller plus loin, exporter la carte depuis Blender (OBJ ou FBX) et l'importer dans Studio.

## 5. Ce qui a été vérifié (et ce qui ne l'a pas été)

Vérifié :
- `lua5.4 roblox/tests/run_tests.lua` : **97 tests réussis, 0 échec** (catalogue cohérent, achats, équipement, skins, coffres, réparation des données, répartition des tirages).
- `stylua --check src tests` : formatage Luau propre.
- Le constructeur Rust (`tools/rbxbuild`) écrit le `.rbxlx`, le relit sans erreur (`verify`), et le XML est bien formé.
  Les 15 scripts sont écrits en `<ProtectedString name="Source">`, la balise que Studio utilise.
- Aperçu de dessus de la carte et de la boutique généré depuis la même spécification : une approximation, pas un rendu Roblox.

Non vérifié (aucune exécution dans Studio depuis cet environnement) :
- L'ouverture du fichier dans Studio, le chargement des scripts et les éventuels avertissements.
- Le comportement en jeu : achats, rotation des vitrines, inspection, prompts E, interface sur téléphone.
- La sauvegarde DataStore (nécessite un lieu publié et l'accès API Studio activé).
- Le rendu réel (réalisme) : l'éclairage et les matériaux sont posés, mais leur effet doit être jugé dans Studio.
- Les particules utilisent les textures intégrées de Roblox (`sparkles_main`, `smoke_main`, `fire_main`) : à vérifier à l'écran.

## 6. Architecture

```
roblox/
  Armurerie.rbxlx          lieu généré (ne pas éditer à la main : régénérer)
  assets/weapons/          OBJ/MTL de la collection (à importer dans Studio)
  src/
    shared/                -> ReplicatedStorage/Shared   (partagé serveur + client)
      Catalog.luau           armes, skins, coffres, rarités (données)
      Core/Profile.luau      profil par défaut, réparation des données, copie
      Core/Shop.luau         règles d'achat, équipement, tirage de coffres
    server/                -> ServerScriptService/Server
      Main.server.luau       démarrage
      DataService.luau       DataStore : chargement, sauvegarde, révision
      ShopService.luau       RemoteFunctions : validation, débit limité
    client/                -> StarterPlayerScripts/Client
      Main.client.luau       démarrage, E / F / Échap
      ShopUI.luau            boutique (mode large et étroit)
      Showroom.luau          vitrines animées
      Inspect.luau           inspection (F)
      Api.luau               appels serveur
      Ui.luau, Model3D.luau  outils d'interface et de modèles
      Audio.luau, AudioSlots.luau   audio (emplacements vides)
  tests/run_tests.lua      tests des modules purs (Lua 5.4)
  tools/
    build_place.py         génère le lieu : carte, interface, éclairage, remotes et scripts
    map_world.py           carte extérieure : place, ruines, vallée, falaises, cascades, dragons, tours
    map_boutique.py        boutique : colonnade, dôme, hall, vitrines, autels, apparitions
    place_kit.py           outils communs (pièces, anneaux, particules, panneaux)
    rbxbuild/              constructeur .rbxlx en Rust (crates rbx_*)
  stylua.toml
```

Les modules `Catalog`, `Core/Profile` et `Core/Shop` ne font appel à aucune API Roblox :
c'est ce qui permet de les tester hors de Studio.

## 7. Régénérer le lieu

Depuis la racine du dépôt :

```bash
cd roblox/tools/rbxbuild && cargo build --release && cd -
python3 roblox/tools/build_place.py
lua5.4 roblox/tests/run_tests.lua
```

Modifier les scripts dans `src/`, puis relancer le build : `build_place.py` réintègre tout le dossier `src/` dans le lieu.
Ne pas modifier directement le `.rbxlx` dans un éditeur de texte.
