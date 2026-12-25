# VERTIGE : règles du projet

Jeu Roblox (Luau, Rojo) de chasse aux titans. Tout le code et les commentaires sont en français.

## Les cris des titans

- **Seulement deux titans crient : le Titan Assaillant et le Titan Bestial.**
- Tous les autres titans jouables et boss ne crient jamais : Colossal, Cuirassé, Féminin, Marteau d'armes, et tous ceux ajoutés plus tard. Ils n'ouvrent jamais la bouche en grand.
- La règle vaut pour la transformation, les raids et les capacités. Elle gagne sur tout autre texte qui dirait le contraire.
- Elle ne concerne pas les titans ennemis tués pendant les missions (normaux, déviants, rapides, à quatre pattes).
- Réglages : `src/partage/Config/Cris.luau`. Un titan absent de la liste ne crie pas.
- La bouche s'ouvre quand le son commence et se ferme quand il finit : la durée est lue dans le son, jamais devinée.

## Les sons et les modèles

- Ne jamais remplacer un son manquant par un autre. Un son à fournir reste vide dans `Config/Sons` (`Sons.AFournir`), et le jeu se tait à cet endroit.
- Ne jamais inventer un numéro (identifiant) de son, d'image ou d'animation.
- Les titans viennent des modèles fournis. Ne jamais les refaire, ni les remplacer par des formes simples.
- Le bas du corps de tous les titans est lisse, comme un mannequin. Aucun sang, aucune blessure.

## Le monde

- Aucun vent : rien ne bouge avec le vent, aucun bruit de vent. Ni pluie, ni orage.
- Chaque mission commence en plein jour, sous un ciel bleu.

## Le code

- Le serveur décide de tout : dégâts, récompenses, achats, codes, transformation. Le joueur n'envoie que des intentions, jamais un prix ni une récompense.
- Les chances affichées et les chances tirées par le serveur viennent de la même table.
- Les sérums ne se vendent jamais. Tout achat en Robux passe par un seul module et n'est donné qu'une fois.
- Les effets, les os et la caméra tournent chez le joueur. Tout nouveau modèle passe par `client/Atelier` (mémoire des modèles limitée à 80 Mo par Roblox).
- Tous les réglages sont dans `src/partage/Config`, avec un commentaire en français sur chaque ligne.
- Après une modification : `tests/tout.sh <lune>`.
