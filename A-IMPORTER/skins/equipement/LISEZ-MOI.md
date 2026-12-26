# Skins de l'équipement tridimensionnel

Aujourd'hui : l'équipement d'acier clair.

**Dans Roblox Studio :**

1. Onglet **Accueil > Importer 3D**, choisis ton fichier (`.fbx`, `.glb` ou `.obj`), puis **Importer**.
2. Dans l'**Explorateur**, renomme le modèle en `equipement_dragon` et range-le dans `ReplicatedStorage > Modeles`.
3. Ouvre `ReplicatedStorage > Vertige > Config > Skins` et ajoute cette ligne :

```lua
{ id = "dragon", nom = "Dragon noir", categorie = "equipement", rarete = "legendaire", modele = "dragon", texte = "Une petite phrase." },
```

Raretés possibles : `commun`, `rare`, `epique`, `legendaire`, `mythique`. L'objet apparaît tout seul dans l'inventaire, les coffres et les récompenses.
