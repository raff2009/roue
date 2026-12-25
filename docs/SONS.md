# Tous les sons de VERTIGE

Les sons sont **faits et réglés**. Dans Studio, tu les entends tout de suite, dans une version légère. Pour les entendre dans le jeu **publié**, il faut envoyer 5 fichiers sur ton compte : Roblox ne laisse personne le faire à ta place.

**Pour les écouter** : F5, touche **O**, onglet **SONS**. Chaque son a son bouton.

## Mettre les sons dans le jeu publié (10 minutes)

Demande-moi les 5 fichiers `.ogg` : ils ne peuvent pas être rangés dans `VERTIGE.rbxl`.

1. Dans Studio, ouvre **Fenêtre > Gestionnaire d'éléments** (Asset Manager), puis clique sur **Importer**.
2. Choisis les 5 fichiers et valide. Roblox les vérifie : quelques minutes en général.
3. Pour chacun : clic droit, **Copier l'ID de l'élément**.
4. Ouvre `ReplicatedStorage > Vertige > Config > Sons`. Tout en haut, dans `Sons.Planches`, colle chaque numéro entre les guillemets de la ligne du même nom.
5. Si un son reste muet une fois le jeu publié, c'est l'autorisation : sur le **Creator Dashboard**, ouvre **Creations > Development Items > Audio**, clique sur le son, puis **Permissions**, et ajoute ton jeu.

**Dans quel ordre, si tu ne fais pas tout d'un coup :**

| Ordre | Fichier | Ce qu'il apporte |
|---|---|---|
| 1 | `equipement.ogg` | lames, câbles, gaz, lances, menus : on les entend sans arrêt |
| 2 | `titans.ogg` | pas, coups, cris, transformations |
| 3 | `musique_combat.ogg` | missions, raids, victoire, défaite |
| 4 | `decor.ogg` | ville, vent, forêt, pluie, animaux, cloches |
| 5 | `musique_lobby.ogg` | accueil, lobby, scène du sérum |

## Remplacer un seul son par le tien

Importe ton fichier, copie son numéro, puis, dans `Config > Sons`, ajoute `id = "123456789"` dans la ligne du son. Pour plusieurs variantes tirées au hasard : `id = { "123", "456" }`. N'utilise que des sons faits par toi, libres de droits ou fournis par Roblox, jamais un extrait d'un animé ou d'un autre jeu.

Les colonnes « mots à chercher » servent pour la **Boîte à outils** de Roblox (onglet Audio). La dernière colonne se colle telle quelle dans un générateur de sons.

## L'équipement du soldat

| Nom | À quoi il sert | Durée idéale | Boucle | Mots à chercher | Description pour un générateur |
|---|---|---|---|---|---|
| `lame_sortir` | sortir les lames | 2,6 s | non | sword unsheathe; blade draw metal | Two steel blades drawn quickly from metal scabbards, long bright scrape, short ringing tail, close and dry |
| `lame_ranger` | ranger les lames | 1,0 s | non | sword sheathe; blade holster click | Blade sliding back into a metal scabbard, short scrape ending with a mechanical latch click |
| `fourreau` | une lame claque dans le fourreau (2 variantes) | 0,5 s | non | metal latch; holster click | Small steel latch locking into a scabbard, tight and dry click |
| `lame_garde` | se mettre en position d'attaque | 0,6 s | non | leather creak; metal grip | Leather straps tightening with a tiny steel creak as a fighter takes a stance |
| `lame` | coup dans le vide (4 variantes) | 0,4 s | non | sword swing; blade whoosh | Fast sharp blade cutting through air, thin and crisp whoosh, no impact |
| `lame_lourde` | coup chargé dans le vide (2 variantes) | 0,9 s | non | heavy sword swing; big whoosh | Heavy charged blade swing, deep air rip with a metallic edge, powerful whoosh |
| `lame_tourbillon` | attaque tourbillon | 1,2 s | non | spinning blades; whirl whoosh | Two blades spinning around twice, circular whooshes that speed up then slow down |
| `lame_prete` | le coup chargé est prêt | 0,2 s | non | metal ping; charge ready | Very short bright metallic shimmer, a blade edge catching light, subtle ready cue |
| `lame_touche` | la lame touche un titan (4 variantes) | 0,4 s | non | sword hit; blade impact flesh | Blade hitting thick giant skin, heavy sharp impact with a puff of steam, no gore |
| `nuque_tranchee` | nuque tranchée (2 variantes) | 1,6 s | non | heavy slash finisher; epic sword impact | Huge clean finishing slash, deep low impact, steel resonance and a burst of steam, cinematic |
| `lame_rebond` | la lame rebondit sur une armure ou un mur (3 variantes) | 1,8 s | non | metal clang; sword parry | Blade bouncing off hard armor, bright metallic clang with sparks |
| `lame_casse` | la lame casse (2 variantes) | 0,9 s | non | metal snap; blade break | Steel blade snapping in two, dry crack followed by small shards falling |
| `lame_jeter` | jeter les lames usées | 2,5 s | non | metal release; spring eject | Spring mechanism ejecting a worn blade, quick metal slide |
| `lame_tombe` | un bout de lame tombe au sol (3 variantes) | 1,6 s | non | metal drop; blade on stone | Thin steel piece dropping and bouncing twice on stone |
| `lame_change` | nouvelles lames | 1,1 s | non | reload metal; blade swap | New blades locking into handles, slide, click, slide, click |
| `gaz_depart` | coup de boost (3 variantes) | 1,0 s | non | gas burst; air blast | Powerful compressed gas release, sharp start, full airy blast, fading tail |
| `gaz` | souffle du gaz, en continu | 3,0 s | oui | steam jet loop; gas thruster loop | Steady pressurized gas jet, smooth seamless loop, no clicks |
| `gaz_arret` | le gaz s'arrête (2 variantes) | 0,3 s | non | air leak stop; pneumatic release | Short air leak closing, gas valve shutting off |
| `gaz_faible` | le gaz crachote, presque vide | 2,4 s | oui | sputtering gas; weak air jet loop | Weak gas jet sputtering and choking, irregular bursts, loop |
| `gaz_vide` | clic à vide : plus de gaz (2 variantes) | 0,2 s | non | empty click; dry trigger | Dry empty trigger click with a tiny air hiss |
| `gaz_alerte` | gaz bientôt vide | 0,3 s | non | warning beep soft; low pressure alert | Two soft mechanical warning ticks, low pressure gauge alert |
| `valve` | valve qu'on tourne | 0,8 s | non | valve turn; metal squeak | Small metal valve being turned, squeaky and tight |
| `gaz_plein` | la bonbonne se remplit | 1,5 s | non | gas refill; tank filling | Gas tank filling under pressure, rising hiss that ends with a firm lock |
| `bonbonne_tombe` | une bonbonne vide roule au sol (2 variantes) | 1,8 s | non | metal canister roll; empty can drop | Empty metal canister dropping and rolling on stone |
| `caisse` | caisse de ravitaillement | 0,9 s | non | crate open; wooden chest latch | Wooden supply crate with metal latch opening |
| `cable_part` | le câble part (3 variantes) | 0,4 s | non | grappling hook fire; wire launch | Grappling hook launched, dry pop then a steel wire unspooling with a whistle |
| `cable_vol` | le câble file dans l'air | 1,2 s | oui | wire whizz; steel cable fly | Steel cable flying through the air, thin spinning whistle |
| `cable_accroche` | le grappin se plante dans du métal (2 variantes) | 2,1 s | non | metal hook impact; grapple latch | Metal hook biting into metal, solid clank |
| `cable_pierre` | le grappin mord la pierre (3 variantes) | 0,6 s | non | hook stone impact; rock hit | Metal hook biting into stone, hard hit with small falling chips |
| `cable_bois` | le grappin entre dans le bois (3 variantes) | 0,5 s | non | hook wood impact; wood thunk | Metal hook sinking into thick wood, dull thunk and small crack |
| `cable_tuile` | le grappin casse des tuiles (2 variantes) | 0,6 s | non | roof tile break; ceramic crack | Metal hook smashing roof tiles, ceramic crack and small pieces |
| `cable_chair` | le grappin se plante dans un titan (3 variantes) | 0,5 s | non | thick impact; heavy skin hit | Hook planting into thick giant skin, muffled thud with a puff of steam, no gore |
| `cable_tendu` | le câble se tend et vibre (2 variantes) | 1,3 s | non | cable tension; rope strain | Steel cable suddenly pulled tight, vibrating twang |
| `cable_moteur` | le moteur tire sur le câble, en continu | 2,0 s | oui | winch loop; small motor reel loop | Small mechanical winch reeling a steel cable, steady loop |
| `cable_retour` | le câble rentre dans la bobine (2 variantes) | 0,7 s | non | cable retract; zip reel | Steel cable reeling back quickly, ending with a click |
| `cable_rate` | rien à portée : le câble revient | 0,7 s | non | small whoosh; miss swing | Hook finding nothing, short air whoosh and a soft return |
| `decrochage_parfait` | décrochage au bon moment | 0,8 s | non | soft chime; perfect cue | Tiny clean metallic chime, perfect timing reward |
| `cape` | la cape claque au vent, en continu | 2,4 s | oui | cloth flap loop; flag flutter | Heavy cloth cape flapping in strong wind, loop |
| `saut` | saut (2 variantes) | 0,4 s | non | jump effort cloth; light foot push | Light boots pushing off the ground with cloth movement |
| `double_saut` | double saut au gaz (2 variantes) | 0,6 s | non | gas dash; air boost jump | Short gas burst pushing upward, airy and punchy |
| `reception` | atterrissage (3 variantes) | 0,5 s | non | boots landing; land on stone | Boots landing on stone, gear rattling lightly |
| `glissade` | glissade et roulade (2 variantes) | 0,9 s | non | slide on gravel; body roll | Boots sliding on gravel then a body roll with gear |
| `pas_pierre` | pas du soldat sur la pierre (4 variantes) | 0,4 s | non | footstep stone; boots cobblestone | Single leather boot step on cobblestone, dry |
| `pas_terre` | pas du soldat sur la terre ou l'herbe (4 variantes) | 0,4 s | non | footstep dirt; boots grass | Single leather boot step on dirt and grass, soft |
| `pas_bois` | pas du soldat sur le bois et les toits (4 variantes) | 0,4 s | non | footstep wood; boots plank | Single leather boot step on a wooden roof, hollow |
| `degats` | le soldat est touché (3 variantes) | 0,3 s | non | body hit; punch thud | Blunt body impact with leather and gear, short and heavy, no scream |
| `bois_brise` | un tonneau ou un étal se casse (3 variantes) | 0,7 s | non | wood crate break; barrel smash | Wooden barrel smashed into planks |
| `tuile` | une tuile se casse au sol (3 variantes) | 0,7 s | non | roof tile shatter; clay break | Clay roof tile shattering on the ground |
| `lance_part` | une lance part (2 variantes) | 1,6 s | non | rocket launch; missile fire | Shoulder spear rocket launched, sharp ignition then roaring jet |
| `lance_vol` | la lance file | 1,6 s | non | rocket fly by; missile whoosh loop | Small rocket flying past, hissing trail |
| `lance_plante` | la lance se plante (2 variantes) | 0,6 s | non | metal spear impact; harpoon hit | Heavy metal spear planting deep, solid thunk |
| `lance_meche` | le sifflement avant l'explosion | 1,0 s | non | fuse burning; hiss sparks | Short fuse hiss rising in pitch, tension before a blast |
| `lance_explose` | explosion d'une lance (3 variantes) | 2,8 s | non | explosion; bomb blast | Big outdoor explosion, tight punch, deep rumble and falling debris |
| `lance_recharge` | lances neuves sur les bras | 1,0 s | non | heavy reload; metal lock | Heavy metal launchers locked onto forearms, two clanks |

## Les titans

| Nom | À quoi il sert | Durée idéale | Boucle | Mots à chercher | Description pour un générateur |
|---|---|---|---|---|---|
| `pas_titan` | pas d'un titan (4 variantes) | 1,4 s | non | giant footstep; huge stomp | Giant barefoot step on earth, deep ground thump with dust |
| `pas_metal` | pas du Cuirassé (3 variantes) | 1,5 s | non | armored giant step; metal stomp | Giant armored footstep, deep thump with clattering plates |
| `pas_colosse` | pas du Colossal (2 variantes) | 3,6 s | non | colossal footstep; earthquake step | Enormous footstep like a small earthquake, very low rumble |
| `pas_leger` | pas de la Mâchoire (3 variantes) | 0,8 s | non | big beast step; claw footstep | Quick heavy beast step with claws on stone |
| `coup_titan` | gros coup d'un titan (4 variantes) | 1,9 s | non | giant punch impact; heavy body hit | Giant fist hitting a giant body, massive low impact |
| `coup_sec` | coup sec et rapide (3 variantes) | 1,0 s | non | heavy kick impact; sharp thud | Fast hard kick landing on a giant leg, sharp and dense |
| `coup_air` | un bras fend l'air (3 variantes) | 1,2 s | non | big whoosh; giant arm swing | Huge arm swinging through air, slow deep whoosh |
| `coup_pied` | un coup de pied fend l'air (2 variantes) | 0,8 s | non | heavy kick whoosh; leg swing | Fast giant kick cutting the air |
| `grognement` | un titan est touché (4 variantes) | 1,2 s | non | monster grunt; creature hurt | Giant creature hurt grunt, deep and short |
| `respiration_titan` | respiration, quand on est tout près | 4,4 s | oui | monster breathing; giant breath loop | Giant creature breathing slowly, warm and low, loop |
| `effondrement` | un titan s'effondre (2 variantes) | 4,1 s | non | giant fall; building collapse thud | Giant body collapsing on the ground, huge thud, dust and debris |
| `evaporation` | un corps s'évapore | 3,4 s | non | steam hiss long; evaporate | Large body dissolving in steam, long soft hiss |
| `vapeur` | jet de vapeur (2 variantes) | 1,7 s | non | steam burst; steam vent | Strong burst of hot steam |
| `vapeur_pression` | vapeur sous pression, en continu | 3,0 s | oui | steam pressure loop; boiler steam loop | Massive high pressure steam, roaring loop |
| `morsure` | la morsure avant la transformation | 0,2 s | non | bite snap; quick crunch | Short dry bite snap, stylized, no blood sound |
| `cristaux` | des cristaux poussent (3 variantes) | 1,4 s | non | crystal grow; ice forming | Crystals growing fast, glassy crackle rising |
| `cristal_fissure` | le cristal se fissure (2 variantes) | 1,3 s | non | crystal crack; ice crack | Large crystal cracking, sharp and glassy |
| `coeur_rage` | le cœur du mode enragé, en continu | 1,2 s | oui | fast heartbeat loop; low pulse | Huge fast heartbeat with low rumble, loop |
| `charge_train` | la charge du Cuirassé, en continu | 1,2 s | oui | heavy charge loop; stampede rumble | Unstoppable armored giant running like a train, rumbling loop |
| `plaque` | une plaque d'armure se fend (3 variantes) | 1,4 s | non | armor plate break; metal crack | Thick armor plate cracking and falling |
| `maison_brisee` | une maison s'écroule (3 variantes) | 2,4 s | non | house collapse; building destruction | Timber house smashed, beams breaking, tiles and bricks falling |
| `explosion` | grande explosion (2 variantes) | 5,3 s | non | huge explosion; nuclear blast | Gigantic explosion, blinding crack, shockwave and long rumble |
| `marteau_creation` | le Marteau d'armes crée une arme (2 variantes) | 2,3 s | non | crystal weapon form; magic forge | Giant weapon forming from white crystal, rising crackle then a solid lock |
| `marteau_lame` | son épée tranche (2 variantes) | 1,5 s | non | giant sword swing; heavy blade slash | Giant crystal sword slashing, wide cutting whoosh |
| `marteau_ecrase` | son marteau écrase (2 variantes) | 2,7 s | non | giant hammer slam; ground smash | Giant war hammer slamming the ground, massive crack |
| `roche_broyee` | le Bestial broie un rocher (2 variantes) | 2,1 s | non | rock crush; boulder crumble | Boulder crushed in a giant hand, grinding stones |
| `lancer_bras` | l'élan de son bras | 1,4 s | non | giant throw whoosh; heavy throw | Very long arm whipping a throw, deep whoosh |
| `pierre_siffle` | une pierre siffle (3 variantes) | 1,1 s | non | rock whistle; projectile fly by | Stone flying past at high speed, whistling |
| `pluie_pierres` | la pluie de pierres frappe | 2,7 s | non | rocks falling; debris rain | Dozens of stones hitting ground and walls |
| `griffes` | griffes sur la pierre (3 variantes) | 1,6 s | non | claw scratch stone; claw swipe | Large claws scraping stone, quick and harsh |
| `machoire_claque` | la mâchoire claque (2 variantes) | 0,5 s | non | jaw snap; monster bite | Giant jaw snapping shut, hard clack |
| `machoire_broie` | la mâchoire broie (2 variantes) | 1,7 s | non | heavy crunch; jaw crush crystal | Giant jaw crushing hard crystal, strong crunch |
| `onde_sonore` | l'onde du hurlement | 2,4 s | non | sonic wave; bass shockwave | Shockwave from a roar, low expanding wave |
| `voix_assaillant` | cri de l'Assaillant (2 variantes) | 5,0 s | non | monster roar rage; furious beast roar | Furious young giant roar, raw and rising, original creature voice |
| `voix_cuirasse` | cri du Cuirassé (2 variantes) | 4,0 s | non | deep monster growl; armored beast roar | Low heavy armored giant roar, closed mouth rumble, metallic tone |
| `voix_feminin` | cri du Féminin (2 variantes) | 4,8 s | non | creature scream high; monster shriek | Powerful high creature shriek, long and piercing |
| `voix_colossal` | cri du Colossal (2 variantes) | 7,4 s | non | giant steam roar; colossal groan | Colossal low groan mixed with steam, very slow |
| `voix_marteau` | cri du Marteau d'armes (2 variantes) | 4,0 s | non | eerie monster scream; ethereal creature | Elegant eerie creature cry, hollow and cold |
| `voix_bestial` | cri du Bestial (2 variantes) | 5,2 s | non | ape roar; gorilla howl giant | Giant ape-like roar, chesty and long |
| `voix_machoire` | cri de la Mâchoire (2 variantes) | 1,9 s | non | big cat snarl; feral screech | Small fierce beast screech, fast and raspy |
| `effort_assaillant` | sa voix quand il frappe : assaillant (2 variantes) | 0,5 s | non | monster attack grunt; beast effort | Short furious effort grunt of a giant fighter |
| `effort_cuirasse` | sa voix quand il frappe : cuirasse (2 variantes) | 0,6 s | non | deep effort grunt; heavy monster | Short low effort grunt of a heavy giant |
| `effort_feminin` | sa voix quand il frappe : feminin (2 variantes) | 0,5 s | non | creature effort high; sharp exhale | Short sharp effort of an agile giant |
| `effort_colossal` | sa voix quand il frappe : colossal (2 variantes) | 1,2 s | non | giant slow groan; huge effort | Slow enormous effort groan |
| `effort_marteau` | sa voix quand il frappe : marteau (2 variantes) | 0,5 s | non | eerie effort; ghostly grunt | Short hollow effort, cold tone |
| `effort_bestial` | sa voix quand il frappe : bestial (2 variantes) | 0,6 s | non | ape grunt; gorilla effort | Short ape-like effort grunt |
| `effort_machoire` | sa voix quand il frappe : machoire (2 variantes) | 0,4 s | non | snarl short; feral bark | Short feral snarl |
| `ennemi_1` | voix de titan ordinaire n° 1 (2 variantes) | 2,3 s | non | zombie moan deep; monster idle | Vacant giant moan, deep and slow, variation one |
| `ennemi_2` | voix de titan ordinaire n° 2 (2 variantes) | 2,1 s | non | zombie groan; creature murmur | Vacant giant groan, breathy, variation two |
| `ennemi_3` | voix de titan ordinaire n° 3 (2 variantes) | 2,0 s | non | monster low moan; giant hum | Vacant giant hum, very low, variation three |
| `ennemi_4` | voix de titan ordinaire n° 4 (2 variantes) | 2,0 s | non | creature gurgle; odd moan | Vacant giant odd moan, variation four |
| `ennemi_deviant` | voix d'un titan imprévisible (2 variantes) | 2,0 s | non | creepy laugh creature; weird monster | Unsettling creature chuckle, unstable pitch |
| `ennemi_cri_1` | un titan ordinaire t'a vu (voix n° 1) | 3,3 s | non | monster scream alert; zombie roar | Giant spotting its prey, sudden roar, variation one |
| `ennemi_cri_2` | un titan ordinaire t'a vu (voix n° 2) | 3,4 s | non | creature yell; monster alert | Giant spotting its prey, hoarse yell, variation two |
| `ennemi_cri_3` | un titan ordinaire t'a vu (voix n° 3) | 7,7 s | non | deep roar alert; giant yell | Giant spotting its prey, very deep roar, variation three |
| `ennemi_cri_4` | un titan ordinaire t'a vu (voix n° 4) | 2,6 s | non | creature howl; raspy scream | Giant spotting its prey, raspy howl, variation four |
| `ennemi_mort` | dernier souffle d'un titan (2 variantes) | 3,8 s | non | monster death; creature last breath | Giant creature last breath, long falling groan |
| `serum_eclair` | éclair (3 variantes) | 1,7 s | non | lightning strike; thunder crack | Lightning bolt striking very close, violent crack and rolling thunder |
| `transfo_assaillant` | transformation : assaillant | 3,8 s | non | lightning explosion roar; transformation | Lightning strike, body forming, raging burst, cinematic |
| `transfo_cuirasse` | transformation : cuirasse | 5,1 s | non | metal lightning explosion; armor forming | Lightning strike with heavy plates locking together, cinematic |
| `transfo_feminin` | transformation : feminin | 2,9 s | non | crystal lightning; sharp explosion | Bright lightning strike with crystal shimmer, cinematic |
| `transfo_colossal` | transformation : colossal | 9,7 s | non | nuclear explosion; giant blast rumble | Catastrophic blast, long earth-shaking rumble, steam |
| `transfo_marteau` | transformation : marteau | 4,1 s | non | crystal explosion; magic impact | Lightning strike followed by white crystal erupting from the ground |
| `transfo_bestial` | transformation : bestial | 6,0 s | non | thunder explosion beast; heavy blast | Lightning strike, deep chest growl rising inside the smoke |
| `transfo_machoire` | transformation : machoire | 1,4 s | non | quick lightning blast; feral burst | Fast sharp lightning burst with a feral snarl |
| `serum_gronde` | le corps du titan se forme | 3,2 s | non | deep rumble; earth tremor | Deep growing rumble as a giant body forms |

## Les musiques

| Nom | À quoi il sert | Durée idéale | Boucle | Mots à chercher | Description pour un générateur |
|---|---|---|---|---|---|
| `musique_accueil` | écran d'accueil : piano et cordes | 87 s | oui | epic piano strings; emotional orchestral | Original slow piano and strings theme, melancholic then hopeful, loop |
| `musique_lobby_1` | lobby, premier morceau | 53 s | oui | calm orchestral loop; medieval lobby | Original calm strings and acoustic guitar, warm, loop |
| `musique_lobby_2` | lobby, deuxième morceau | 44 s | oui | soft military drums; calm strategy | Original light military drums with low strings, loop |
| `musique_lobby_3` | lobby, troisième morceau | 56 s | oui | evening strings; peaceful tavern | Original peaceful evening melody, flute and strings, loop |
| `musique_lancement` | départ en mission | 14 s | non | short epic intro; brass rise | Original short brass and drums rise, departure for battle |
| `musique_calme` | mission : exploration | 37 s | oui | exploration orchestral loop; suspense calm | Original quiet exploration strings, layer one, loop |
| `musique_tension` | mission : un titan approche | 37 s | oui | tension strings loop; danger near | Original tense ostinato strings, layer two, same tempo, loop |
| `musique_combat` | mission : combat | 37 s | oui | epic battle loop; orchestral drums choir | Original fast epic drums, brass and wordless choir, layer three, same tempo, loop |
| `musique_raid` | raid : la base | 29 s | oui | boss battle loop; heavy orchestral | Original heavy boss battle base, drums and low brass, loop |
| `raid_assaillant` | raid : la couleur du titan (assaillant) | 29 s | oui | aggressive strings; rage theme | Original aggressive strings layer for a furious boss, loop |
| `raid_cuirasse` | raid : la couleur du titan (cuirasse) | 29 s | oui | metal percussion; heavy brass | Original metallic percussion and heavy brass layer, loop |
| `raid_feminin` | raid : la couleur du titan (feminin) | 29 s | oui | fast violin; agile battle | Original fast violins layer for an agile boss, loop |
| `raid_colossal` | raid : la couleur du titan (colossal) | 29 s | oui | slow choir; giant theme | Original slow deep choir layer for a gigantic boss, loop |
| `raid_marteau` | raid : la couleur du titan (marteau) | 29 s | oui | eerie bells battle; crystal choir | Original eerie bells and choir layer, loop |
| `raid_bestial` | raid : la couleur du titan (bestial) | 29 s | oui | tribal drums; beast theme | Original tribal drums layer, loop |
| `raid_machoire` | raid : la couleur du titan (machoire) | 29 s | oui | fast percussion; feral theme | Original fast nervous percussion layer, loop |
| `musique_victoire` | victoire | 21 s | non | victory fanfare; triumphant orchestral | Original short triumphant fanfare |
| `musique_defaite` | défaite | 23 s | non | defeat theme; sad strings | Original short sad strings, defeat |
| `musique_serum` | scène d'un sérum gagné | 10 s | non | magical reveal; choir and strings | Original solemn choir and strings for a legendary discovery |

## Le décor

| Nom | À quoi il sert | Durée idéale | Boucle | Mots à chercher | Description pour un générateur |
|---|---|---|---|---|---|
| `vent` | le vent dans les oreilles, en continu | 7,0 s | oui | wind rush loop; fast air loop | Fast wind rushing past the ears while flying, seamless loop |
| `ville` | fond de la ville, en continu | 18 s | oui | medieval town ambience loop; village square | Quiet old town ambience, distant voices, footsteps, loop |
| `foret` | fond de la forêt, en continu | 18 s | oui | forest ambience loop; birds wind trees | Giant forest ambience, wind in high leaves, birds, loop |
| `rempart` | fond en haut du mur, en continu | 15 s | oui | high wind loop; wall wind | Strong wind on top of a high stone wall, loop |
| `riviere` | fond près de l'eau, en continu | 9,0 s | oui | river stream loop; water flow | Calm river flowing along stone banks, loop |
| `champs` | fond des champs, en continu | 16 s | oui | countryside ambience loop; crickets field | Open fields ambience, light wind, insects, loop |
| `bataille` | la bataille au loin, en continu | 20 s | oui | distant battle loop; far cannons | Far away battle, muffled cannons and rumbles, loop |
| `pluie` | la pluie, en continu | 7,0 s | oui | rain loop; steady rain roof | Steady rain on roofs and cobblestones, loop |
| `vent_monde` | le vent qui souffle sur la map, en continu | 12 s | oui | wind ambience loop; breeze | Soft wind over rooftops, loop |
| `feu` | un feu, en continu | 5,0 s | oui | fire crackle loop; campfire | Small fire crackling, loop |
| `cloche` | la cloche du clocher (2 variantes) | 6,0 s | non | church bell; bell tower single | Single church bell strike from a tower, long tail |
| `cloche_alerte` | la cloche d'alerte | 4,2 s | non | alarm bell; urgent bell ringing | Urgent alarm bell ringing fast |
| `tonnerre_loin` | tonnerre au loin, pendant l'orage (2 variantes) | 4,4 s | non | distant thunder; far storm | Thunder rolling far away |
| `oiseaux_envol` | une volée d'oiseaux part (2 variantes) | 1,9 s | non | birds take off; pigeons flapping | Flock of birds suddenly taking off, wings |
| `corbeau` | un corbeau (2 variantes) | 1,7 s | non | crow caw; raven | Single crow cawing |
| `poule` | une poule affolée (2 variantes) | 0,7 s | non | chicken panic; hen cluck | Startled hen clucking |
| `coq` | un coq au loin | 3,8 s | non | rooster crow; morning rooster | Rooster crowing far away |
| `cheval` | un cheval hennit (2 variantes) | 2,0 s | non | horse neigh; horse whinny | Horse neighing nervously |
| `charrette` | une charrette passe | 3,2 s | non | wooden cart; wagon wheels | Wooden cart rolling on cobblestones |
| `volet` | un volet grince et claque (3 variantes) | 1,1 s | non | wood shutter creak; window bang | Wooden shutter creaking then banging in the wind |
| `enseigne` | une enseigne grince (2 variantes) | 1,7 s | non | metal sign creak; hanging sign | Hanging metal sign squeaking in the wind |
| `drapeau` | un drapeau claque (2 variantes) | 1,0 s | non | flag flap; cloth wind | Large flag snapping in the wind |
| `cri_habitant` | un homme s'enfuit (3 variantes) | 1,1 s | non | man scream scared; crowd panic man | Frightened man shouting while running away, distant |
| `cri_habitante` | une femme s'enfuit (3 variantes) | 1,1 s | non | woman scream scared; crowd panic woman | Frightened woman shouting while running away, distant |
| `forge` | le marteau du forgeron (3 variantes) | 1,0 s | non | blacksmith hammer; anvil hit | Blacksmith hammer on an anvil |
| `canon` | un canon sur le rempart (2 variantes) | 3,5 s | non | cannon shot; old cannon fire | Old cannon firing from a wall, heavy boom |
| `plouf` | quelqu'un tombe à l'eau (2 variantes) | 0,7 s | non | water splash; body splash | Person falling into water, medium splash |

## Les menus

| Nom | À quoi il sert | Durée idéale | Boucle | Mots à chercher | Description pour un générateur |
|---|---|---|---|---|---|
| `ui_survol` | survol d'un bouton | 0,1 s | non | soft tick; ui hover | Very soft leather tick, menu hover |
| `ui_clic` | clic (2 variantes) | 0,1 s | non | ui click leather; button press | Short solid leather and metal click |
| `ui_onglet` | ouvrir un onglet | 0,2 s | non | paper slide; page turn ui | Parchment page sliding |
| `ui_ouvre` | ouvrir une fenêtre | 0,3 s | non | ui open; book open | Old book opening softly |
| `ui_ferme` | fermer une fenêtre | 0,2 s | non | ui close; book close | Old book closing softly |
| `ui_refus` | bouton bloqué | 0,2 s | non | ui error soft; locked | Dull locked latch, refusal |
| `ui_compte` | un nombre qui défile | 0,1 s | non | counter tick; coin tick | Tiny tick for numbers counting up |
| `ui_carte` | une carte arrive (2 variantes) | 0,3 s | non | card slide; card deal | Thick card sliding on a table |
| `ui_retourne` | une carte se retourne | 0,3 s | non | card flip; card turn | Thick card flipping over |
| `ui_achat` | achat réussi | 0,7 s | non | coins purchase; cash register old | Handful of coins dropped, purchase confirmed |
| `ui_equiper` | objet équipé | 1,7 s | non | equip gear; armor equip | Leather and metal gear being strapped on |
| `ui_recompense` | récompense | 1,1 s | non | reward chime; coin reward | Warm reward chime with coins |
| `ui_etoile` | une étoile s'allume | 1,4 s | non | star ding; achievement tick | Bright bell ding with a light sparkle |
| `ui_niveau` | niveau gagné | 1,7 s | non | level up; fanfare short | Short heroic brass level up |
| `ui_message` | un message arrive | 0,2 s | non | notification soft; letter arrive | Soft paper and bell notification |
| `ui_double` | double élimination, coup parfait | 1,0 s | non | impact hit ui; drum accent | Deep drum accent with metallic shine |
| `ui_annonce` | grande annonce | 2,1 s | non | cinematic boom; big drum hit | Large cinematic drum hit for a title |
| `serum_souffle` | respiration avant l'injection | 1,5 s | non | breath in; tense breathing | Tense human breath before an important act |
| `serum_declic` | seringue enclenchée | 0,4 s | non | syringe click; glass metal click | Glass and metal device clicking into place |
| `serum_coeur` | battement de cœur | 0,7 s | non | heartbeat single; heart thump | Single deep heartbeat |
| `serum_sceau` | le verre se brise | 1,0 s | non | glass break small; vial crack | Small glass seal cracking |
| `serum_montee` | l'énergie du sérum monte | 4,2 s | non | energy riser; charge up | Energy rising, electric shimmer building up |
| `serum_trouve` | un sérum trouvé en mission | 5,1 s | non | legendary reward; epic reveal | Very rare item reveal, choir swell and bright impact |

## D'où viennent les sons

- **Bruitages** : assemblés à partir de sons **libres de droits (CC0)** : 80 CC0 Creature SFX 1 et 2, CC0 RPG SFX, Kenney (Impact, RPG Audio, Interface), 100 CC0 SFX 1 et 2, bois et métal, boucles de vent, d'eau et de feu, Organic Wooshes, Kitchen Knives (recueil « CC0 Public Domain Sounds » de lavenderdotpet), et les extraits CC0 du recueil ESC-50. CC0 veut dire : utilisables partout, même dans un jeu payant, sans avoir à citer l'auteur.
- **Musiques** : composées pour ce jeu et jouées par les instruments **VSCO 2 Community Edition** (CC0).
- **Tes fichiers** : neuf de tes douze sons sont dans le mélange. Je n'ai **pas** utilisé `BrainrotLanded`, `LuckLanded` et `LaRobloxCombinasion` : leur nom indique qu'ils viennent d'un autre jeu, et Roblox pourrait retirer le tien.

**À savoir** : je ne peux pas écouter les sons. Je les ai contrôlés par des mesures (volume, longueur, boucles sans coupure, notes justes). Écoute-les dans la salle de test et dis-moi lesquels te gênent.

## Le test à suivre, avec un casque

1. **Accueil** : la musique arrive en douceur, le vent souffle, les boutons cliquent sans agacer.
2. **Lancement d'une mission** : la musique change sans trou.
3. **Câbles** : tire sur la pierre, le bois, les tuiles, puis un titan. Quatre bruits différents, et le câble gauche s'entend à gauche.
4. **Gaz** : maintiens Espace. Le souffle est continu et monte avec la vitesse. Vide la bonbonne : il crachote, puis un clic.
5. **Lames** : coup dans le vide, sur un corps, sur la nuque, sur un mur.
6. **Lances** : tire au loin. L'explosion arrive un peu en retard, et plus sourde.
7. **Transformations** : essaie chaque titan (salle de test ou sérum). Chacun a sa voix, et la musique baisse pendant le cri.
8. **À plusieurs** : quatre joueurs et vingt titans. On doit toujours entendre le titan le plus proche.
9. **Téléphone** : même mission, sans casque. Les sons graves doivent rester lisibles.
