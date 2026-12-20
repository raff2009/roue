# Le Monde de Valmorne — Étape 1 : la carte

Jeu dark fantasy dans le navigateur (Vite + Three.js). Cette étape ne contient que le **monde** :
relief, rivière et pont, château, grand marché, village en ruines, grotte, cimetière, landes et
statues brisées. Pas encore de combat, d'ennemis ni de personnage.

## Lancer le projet

```bash
npm install
npm run dev        # serveur de développement (http://localhost:5173)
npm run build      # build de production dans dist/
npm run preview    # prévisualisation du build
```

## Contrôles (disposition AZERTY)

| Touche | Action |
| --- | --- |
| `Z` `Q` `S` `D` | avancer, à gauche, reculer, à droite (`W` `A` `S` `D` aussi acceptés) |
| Souris | regarder (clic dans la fenêtre pour capturer la souris) |
| `Maj` | accélérer |
| `Espace` / `E` | monter |
| `Ctrl` / `C` | descendre |
| `F3` | statistiques (FPS, appels de dessin, triangles) |
| `Échap` | libérer la souris |

Paramètres d'URL utiles pour les tests : `?debug` affiche les statistiques ;
`?pos=x,y,z&yaw=rad&pitch=rad` place la caméra au départ.

## Structure

```
index.html          interface (chargement, nom de zone, mini-carte, aide)
src/
  main.js           point d'entrée : rendu, chargement progressif, boucle
  layout.js         disposition du monde : zones, rivière, routes, panneaux
  noise.js          bruit de Simplex, fbm et bruit ridé (graine fixe)
  terrain.js        hauteur, couleurs par altitude et pente, chunks avec LOD, eau
  textures.js       textures procédurales (albédo, normales, enseignes, auvents)
  materials.js      catalogue des matériaux PBR partagés
  geom.js           constructeur de géométrie : fusion par matériau, tubes de grotte
  lights.js         pool fixe de 10 lumières ponctuelles (pas de recompilation)
  sky.js            ciel provisoire, brouillard, lune
  camera.js         caméra de vol libre
  ui.js             interface et mini-carte
  props.js          accessoires (tonneaux, tables, panneaux, bannières, torches…)
  houses.js         maisons à colombages, intérieurs
  castle.js         château de Valmorne
  market.js         Grand Marché : enceinte, places, étals, forge, taverne
  village.js        village de Cendrebois en ruines
  cave.js           Les Profondeurs de Morrhane : arche, galeries, salle, lac, cristaux
  wild.js           forêt morte, rochers, herbes, cimetière, statues, menhirs
  paths.js          routes, pont de pierre, panneaux de bois
```

## Notes techniques

- Les géométries statiques sont fusionnées par matériau (un maillage par matériau et par zone).
- Les arbres, rochers, herbes et tombes sont en `InstancedMesh`.
- Le terrain utilise deux niveaux de détail (proche : 2,5 m ; lointain : 8,3 m) et des jupes
  pour masquer les fissures entre niveaux.
- Toutes les textures sont générées au lancement : aucun fichier image ni modèle externe.

## Prochaine étape

Le ciel détaillé, la vie du monde (personnages, combat) et le gameplay viendront ensuite.
