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
