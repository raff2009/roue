# VERTIGE — Chasseurs de titans

Jeu Roblox de chasse aux titans : vol avec deux câbles, combat à la nuque, missions, raids et transformations.

- **Ouvrir, tester, publier** : [docs/GUIDE.md](docs/GUIDE.md)
- **Régler** : `src/partage/Config`, une ligne = un réglage, expliqué en français

## Contenu

| | |
|---|---|
| Maps | 5 maps et un terrain d'entraînement, construites par le code |
| Titans | 6, tous issus des modèles 3D fournis : Assaillant, Féminin, Cuirassé, Colossal, Bestial, Marteau d'armes |
| Skins | 5 titans, une paire de lames, un équipement ; un skin de plus = une ligne |
| Sérums | 6, gagnés en mission et en raid, jamais vendus |
| Menus | missions, raids, boutique et coffres, inventaire, familles, codes, pass, quêtes |
| Missions | Élimination et Défense, rangs C, B et A, 1 à 4 joueurs |
| Raids | un boss par titan, 3 phases, 1 à 8 joueurs |
| Interface | PC, manette et téléphone |

## Dossiers

| Dossier | Rôle |
|---|---|
| `src/partage` | réglages, maths, squelettes, animations, maps |
| `src/serveur` | règles du jeu : tout ce qui compte est décidé ici |
| `src/client` | vol, caméra, effets, sons, interface |
| `assets` | modèles 3D, sons, données rangées dans le jeu, icône et vignette |
| `outils` | fabrication du fichier de jeu, des sons, des images et des squelettes |
| `tests` | simulateur de Roblox et essais automatiques |

## Fabriquer et tester

Il faut [Rojo](https://rojo.space) et [Lune](https://lune-org.github.io/docs).

Fabriquer `VERTIGE.rbxl` :

```bash
lune run outils/fabriquer rojo
```

Lancer tous les essais :

```bash
bash tests/tout.sh lune
```

Après un changement de map ou de `Config/MapConfig`, refaire les paysages lointains (sinon le jeu garde les anciens) :

```bash
lune run outils/paysages
```

Remettre à jour `docs/ANIMATIONS.md` et `docs/SONS.md` :

```bash
lune run outils/tableaux
```

Refaire les bruitages :

```bash
python3 outils/sons/bruitages.py assets/sons
```

## Les images des menus (`outils/images`)

| Script | Ce qu'il fabrique |
|---|---|
| `icones.py`, `planches.py` | les icônes, puis leurs deux planches |
| `logo.py` | le logo |
| `blasons.py` | les blasons des familles et le motif des fonds |
| `vignettes.py` | l'image de chaque map et de chaque raid |
| `portraits.py` | les portraits des titans et de leurs skins |
| `publication.py` | l'icône et la vignette de la page Roblox (`assets/publication`) |

Les fichiers attendus (skins, cris, sons, logo du gaz) vont dans `A-IMPORTER` : voir [A-IMPORTER/LISEZ-MOI.md](A-IMPORTER/LISEZ-MOI.md).
