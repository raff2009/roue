# Skins de titans

Aujourd'hui : Titan de métal, Samouraï, Oni et les deux Séraphins.

**Dans Roblox Studio :**

1. Onglet **Accueil > Importer 3D**, choisis ton fichier (`.fbx`, `.glb` ou `.obj`), puis **Importer**.
2. Dans l'**Explorateur**, renomme le modèle en `dragon` et range-le dans `ReplicatedStorage > Modeles`.
3. Ouvre `ReplicatedStorage > Vertige > Config > Skins` et ajoute cette ligne :

```lua
{ id = "dragon", nom = "Dragon noir", categorie = "titan", rarete = "legendaire", modele = "dragon", titan = "colossal", texte = "Une petite phrase." },
```

Raretés possibles : `commun`, `rare`, `epique`, `legendaire`, `mythique`. L'objet apparaît tout seul dans l'inventaire, les coffres et les récompenses.

`titan` réserve le skin à un seul titan : `assaillant`, `feminin`, `cuirasse`, `colossal`, `bestial` ou `marteau`. Enlève ce morceau pour que tous puissent le porter. Le modèle doit avoir un squelette.
