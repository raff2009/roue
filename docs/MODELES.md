# Les modèles 3D : ce qui manque, et quoi coller dans Meshy

**Il ne manque qu'un seul modèle : le Titan Mâchoire.** Tout le reste est dans le jeu. Les autres textes de cette page servent seulement si tu veux remplacer un modèle que j'ai fait par un plus beau.

## Comment me donner un modèle

Le plus simple : **envoie-moi le fichier dans la conversation** (`.fbx` ou `.glb`), et dis-moi ce que c'est. Je règle la taille, je l'attache au squelette du jeu, je fabrique les versions légères pour le téléphone et je te renvoie le jeu.

Pour un titan ou un ennemi, trois conditions :

1. **Debout, bras écartés à l'horizontale, jambes un peu ouvertes** (« T-pose »).
2. **Avec un squelette** : dans Meshy, après la génération, clique sur **Animate / Rig**, place les points, puis télécharge en **FBX**. Un modèle sans squelette peut quand même servir : je peux lui en mettre un, mais c'est moins propre.
3. **Un personnage à toi.** N'écris jamais le nom d'un personnage, d'un animé ou d'un autre jeu dans Meshy.

## 1. Le modèle qui manque

### Titan Mâchoire

Aujourd'hui, il emprunte le corps du Marteau d'armes : plus petit, plus foncé, à quatre pattes. Ses capacités, ses griffes et ses sons marchent déjà.

> Small agile humanoid giant, full body, T-pose, arms straight out to the sides, legs slightly apart. Lean fast body, long arms, short strong legs, no clothes details, smooth body with no genitals. Oversized hard bone jaw covering the lower face like an armored muzzle, thick interlocking teeth, sharp bone claws on hands and feet, light tan skin, visible tendons, short messy pale hair, small bright eyes. Original creature design, realistic style, game ready, clean topology, 4k textures, neutral light, no weapon, no base.

Une fois reçu, je le range sous le nom `machoire` : il remplace le provisoire partout (jeu, accueil, inventaire, salle de test).

## 2. Les squelettes : tout est vérifié

| Modèle | Squelette | État |
|---|---|---|
| Assaillant, Féminin, Cuirassé, Colossal, Bestial, Marteau d'armes | oui (tes fichiers) | corps, doigts, mâchoire, yeux et cheveux bougent |
| Mâchoire | — | modèle absent |
| 8 corps de titans ennemis | oui | corps, doigts et ventre bougent |
| 10 visages d'ennemis | oui | bouche, yeux, paupières et sourcils bougent |
| Habitants | oui | marche, course, peur |
| 7 sérums | pas besoin | ils ne se déforment pas |

Aucun modèle présent dans le jeu n'est sans squelette alors qu'il lui en faudrait un.

## 3. Les titans ennemis, si tu veux les tiens

Les huit corps, dix visages et sept coiffures du jeu sont faits par moi, à partir d'une base libre de droits (MakeHuman, CC0). Ils se mélangent au hasard : c'est pour cela que deux titans visibles ensemble ne se ressemblent pas. Pour en remplacer un, colle son texte dans Meshy.

À la fin de **chaque corps**, ajoute cette phrase :

> Full body, standing, T-pose, arms straight out to the sides, legs slightly apart, simple brown cloth around the waist, bald head, neutral expression, realistic human skin, original character, clean topology, game ready, no weapon, no base.

| Corps | Texte à coller |
|---|---|
| `maigre` | Very thin tall giant man, visible ribs, bony shoulders, long thin limbs. |
| `ventru` | Heavy giant man with a huge round belly, narrow shoulders, short legs. |
| `trapu` | Short stocky giant man, very wide torso, thick neck, massive arms. |
| `muscle` | Muscular giant man, broad chest, defined arms and legs, strong back. |
| `elance` | Tall slender giant, long legs, small torso, relaxed posture. |
| `longsbras` | Giant man with arms far too long reaching below the knees, large hands, sloping shoulders. |
| `grossetete` | Giant with a head twice too big for a small narrow body, thin neck. |
| `voute` | Hunched giant, bent upper back, head pushed forward, hanging arms. |

À la fin de **chaque visage**, ajoute :

> Head and neck only, bald, mouth slightly open with visible teeth, eyes open, symmetrical, realistic human skin, original character, clean topology, no shoulders, no base.

| Visage | Texte à coller |
|---|---|
| `sourire` | Giant human head with a huge frozen smile showing all the teeth, calm empty eyes. |
| `coin` | Giant human head with a crooked half smile on one side, one eyebrow raised. |
| `enerve` | Angry giant human head, frowning brows, clenched teeth. |
| `beant` | Giant human head with a very wide hanging open mouth. |
| `vide` | Giant human head with an empty stare, no emotion, loose jaw. |
| `triste` | Sad giant human head, drooping eyes and mouth corners. |
| `surpris` | Surprised giant human head, very round wide eyes, small open mouth. |
| `fourire` | Giant human head laughing hard, eyes almost closed, big open smile. |
| `endormi` | Sleepy giant human head, half closed heavy eyelids. |
| `travers` | Giant human head with an uneven face, eyes at different heights, twisted mouth. |

**Coiffures** (`court`, `milong`, `long`, `frise`, `frange`, `degarni`, `ebouriffe`) :

> Hair only, no head, [short neat hair / shoulder length hair / long straight hair / curly hair / straight bangs / balding hair with a bare top / messy spiky hair], single solid mesh, dark brown, clean topology, game ready.

## 4. L'équipement, si tu veux le tien

Le jeu a déjà tous ces modèles, dans tous leurs états.

| Pièce | Texte à coller dans Meshy |
|---|---|
| Lame neuve | Long thin rectangular steel blade divided into eight segments by fine diagonal lines, razor edge, polished steel, black grip with a small trigger, original design, isolated, game ready. |
| Lame rayée | Same long segmented steel blade, many fine scratches, duller metal, small nicks. |
| Lame ébréchée | Same long segmented steel blade, chipped edge with missing pieces, stained worn metal, one cracked segment. |
| Lame cassée | Same long segmented steel blade snapped in half, jagged broken end, only four segments left. |
| Bonbonne pleine | Small cylindrical compressed gas canister, brushed steel, brass valve, leather strap, green pressure mark, original design. |
| Bonbonne vide | Same small gas canister, dented and scratched, open valve, dusty metal. |
| Fourreaux et lanceur de câbles | Two long flat metal scabbards worn on the hips with a central grappling cable launcher on the lower back, steel, brass and leather, compact mechanical details, original design. |
| Lance explosive | Short metal spear launcher strapped on a forearm, cylindrical rocket spear with a pointed steel head and small fins, leather straps, original design. |
| Mallette à sérum | Small reinforced leather and brass case, open, velvet interior shaped for one syringe, old military style. |

## 5. Les images

Aucune image ne manque. Le logo, les cartes des maps, les portraits des titans, les textures de cuir, de métal et de parchemin et les icônes sont faits. Pour mettre les tiens, envoie-moi des PNG : logo 1024 × 256 à fond transparent, maps 1024 × 576, portraits 512 × 512.
