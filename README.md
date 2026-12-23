# VERTIGE — Chasseurs de titans

Jeu Roblox de chasse aux titans : vol avec deux câbles, combat à la nuque, missions, raids et transformations.

- **Ouvrir, tester, publier** : [docs/GUIDE.md](docs/GUIDE.md)
- **Régler** : `src/partage/Config`, une ligne = un réglage, expliqué en français

## Contenu

| | |
|---|---|
| Maps | 5 maps et un terrain d'entraînement, construites par le code |
| Titans | 4, tous issus des modèles 3D fournis : Assaillant, Féminin, Cuirassé, Colossal |
| Sérums | 5, gagnés en raid, jamais vendus (le Bestial attend son modèle de titan) |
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

Refaire les bruitages :

```bash
python3 outils/sons/bruitages.py assets/sons
```
