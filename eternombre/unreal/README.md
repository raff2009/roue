# Royaume d'Éternombre : dossier Unreal Engine

Ce dossier contient la géographie du royaume pour Unreal Engine 5. Il couvre le prompt 1 (la grande carte et le Marché des Chuchotements) et le prompt 2 (le monde des 17 régions et la mini-carte). Le ciel, le brouillard et l'ambiance (prompt 3) ne sont pas dedans.

## Ce qu'il y a dans le dossier

| Fichier | Pour quoi faire |
| --- | --- |
| `relief_1324.png` | Le relief, en PNG 16 bits, niveaux de gris, 1324 × 1324 px. |
| `relief_1324.r16` | Le même relief, en format brut 16 bits (little-endian), 1324 × 1324. C'est le format de hauteur que Unreal lit par défaut : à prendre si le PNG n'apparaît pas dans la fenêtre d'import. |
| `couleur_1324.png` | Les couleurs du royaume, cadrées comme le relief. Sert de texture au matériau du paysage. |
| `mini-carte_600x400.png` | Le royaume seul, en couleurs, pour la mini-carte en haut à droite (prompt 2). |
| `regions.json` | Les 17 régions : nom, position, couleur, symbole de la légende. |
| `lieux.json` | Marché des Chuchotements, Corbeval, château, volcan, lac, mares de lave. |
| `routes.json` | Les deux fleuves (avec leur altitude) et les dix routes, en points. |
| `meta.json` | Les réglages utilisés, pour vérifier ou pour un script. |

## 1. Importer le relief

1. Crée un projet Unreal Engine 5 (modèle « Blank » ou « Third Person »).
2. Ouvre le mode Paysage (Landscape) dans la barre des modes, puis lance l'import depuis un fichier (Import from File, dans l'onglet Manage ou Gérer selon la version).
3. Fichier de hauteur : `relief_1324.r16` (ou `relief_1324.png`). La fenêtre n'affiche que les fichiers `.r16` par défaut : pour voir le PNG, choisis « Tous les fichiers » dans la liste en bas à droite.
4. Règle les champs ainsi :
   - Section Size : 63 × 63
   - Sections Per Component : 1 × 1
   - Number of Components : 21 × 21
   - Résolution affichée : 1324 × 1324 (si elle ne correspond pas, le fichier ne passe pas)
   - Scale : X 600, Y 600, Z 500
5. Valide. Le relief apparaît.

Vérifie que le relief n'est pas retourné : les Monts du Néant (neige, au nord) doivent être à l'opposé de la mer (au sud). Si ce n'est pas le cas, dis-le : le sens de l'image se change dans l'export en quelques secondes.

## 2. Mettre les couleurs

1. Importe `couleur_1324.png` dans le projet (glisser-déposer dans le Content Browser).
2. Crée un matériau (Material). Branche la texture sur Base Color. Entre la texture et son entrée UV, mets un nœud Landscape Coordinates (coordonnées du paysage), pour que la carte couvre tout le paysage une seule fois.
3. Dans les réglages du matériau, coche « Used with Landscape ». Puis assigne-le au paysage (champ Landscape Material dans les détails du paysage).

## 3. La mer

Le relief ne contient pas la surface de l'eau. La mer est au fond, à -26 m, et le bord du royaume descend doucement vers elle. Ajoute un plan d'eau (Water Plane, plugin Water) et règle sa hauteur à l'œil.

## 4. Placer les lieux et les régions

Position dans le paysage, sans rotation (colonne = X, ligne = Y) :

- X = (x + 3969) × 100
- Y = (z + 3969) × 100
- Z = altitude × 100

x et z sont en mètres, tels qu'écrits dans `regions.json` et `lieux.json` ; x vers l'est, z vers le sud, origine au centre du royaume. L'altitude est en mètres.

Exemple : le Marché des Chuchotements (x 330, z 992) est à X = 429 900 et Y = 496 100 (en cm).

## 5. La mini-carte (prompt 2)

`mini-carte_600x400.png` s'affiche comme une image dans l'interface, en haut à droite. Pour placer un point (un marqueur du joueur, par exemple) : u = (x + 3000) / 6000 et v = (z + 2000) / 4000. Sur l'image, le point est à (u × 600, v × 400) pixels.

## Limites de cette première version

- Le relief fait 6 m par pixel : les fleuves sont fins, les détails de roche sont adoucis.
- Les couleurs viennent du code, pas d'une peinture. Il n'y a ni herbe, ni boue, ni arbres, ni texture de sol.
- Pas de ciel, pas de brouillard, pas d'éclairage propre au royaume (prompt 3, non fait).
- Pas de noms ni de symboles dans les images : les noms sont dans les fichiers JSON.
- Les fichiers ont été vérifiés (format, dimensions, coordonnées), mais le dossier n'a pas été ouvert dans Unreal Engine : les noms de menus peuvent changer selon la version.

## Régénérer

Si la géographie change (`src/atlas/world.js`), relance l'export depuis le dossier `eternombre` du dépôt :

```bash
node tools/export-unreal.mjs
```
