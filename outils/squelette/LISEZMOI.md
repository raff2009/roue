# Préparer un modèle de titan ou de sérum

Ces scripts Python ont servi à passer des 9 fichiers GLB d'origine aux modèles du jeu (`numpy`, `scipy`, `Pillow`, `zstandard`).
Ils se lancent depuis un dossier de travail qui les contient tous, avec les GLB réduits dans `../glb/`.

| Ordre | Script | Ce qu'il fait |
|---|---|---|
| 1 | `reduire.py source.glb sortie.glb 1024` | réduit les textures |
| 2 | `norm.py` | met les 4 titans à la même taille, face vers l'avant |
| 3 | `squelettes.py` | position mesurée de chaque articulation (à remplir à la main pour un nouveau titan) |
| 4 | `poids.py <nom>` | attache la peau aux os (calcul à l'intérieur du volume) |
| 5 | `lever.py` | relève l'Assaillant, accroupi dans son fichier d'origine |
| 6 | `export.py` | écrit `assets/titans/*.glb` et `src/partage/Commun/Rigs.luau` |
| 7 | `integre.py` | écrit `assets/integres/*.txt`, les modèles rangés dans le fichier de jeu |
| 8 | `textures.py modele.glb couleur.png mr.png normale.png` | remet dans les GLB à importer les textures d'origine |
| 9 | `reserve.py` | écrit `assets/reserve/*.txt`, les textures complètes relues par `src/installeur.luau` dans Studio |

`glb.py` lit et écrit les fichiers GLB, `pose.py` déforme la peau selon les os.

## Les mains, les pieds et les poings

Les mains et l'avant des pieds de tous les titans sont remplacés par une main et un pied très détaillés (MakeHuman, libre de droits CC0), à la taille, à la pose et aux couleurs de chaque titan. Le reste du corps est celui du modèle fourni.

| Ordre | Script | Ce qu'il fait |
|---|---|---|
| 1 | `mains.py dossier_modeles dossier_sortie [noms]` | coupe au poignet et au milieu du pied, coud la nouvelle main, reprend les couleurs, ajoute plis, jointures et ongles (réglages par titan : `T_`) |
| 1 bis | `plaques.py` (appelé par `mains.py`) | Titan Assaillant : enlève les blocs soudés aux avant-bras, refait la peau dessous. Ils ne reviennent que par sa capacité |
| 2 | `livrer.py dossier_sortie` | range les 11 modèles dans le jeu et écrit `Commun/Rigs.luau` |
| 3 | `couches.py dossier_sortie apercus peaux` | refait les peaux de muscles, de fissures et de rage |
| 4 | `doigts.py src/partage/Commun/Doigts.luau dossier_sortie` | mesure le dos de chaque doigt (plaques durcies) |
| 5 | `poings.py dossier_sortie src/partage/Commun/Poings.luau` | calcule le vrai poing : où le pouce se couche sur l'index et le majeur |

`mains.py` a besoin des données MakeHuman : variable `MAKEHUMAN`, dossier `data`.
