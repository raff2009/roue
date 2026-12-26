--!nocheck
-- Écrit docs/ANIMATIONS.md et docs/SONS.md à partir des réglages du jeu : les tableaux disent toujours la vérité.
-- Usage, depuis la racine du projet : lune run outils/tableaux
local fs = require("@lune/fs")
local Charge = require("../tests/charge")
local A = Charge.module("Config/Animations")
local Mv = Charge.module("Config/Mouvements")
local Gestes = Charge.module("Commun/Gestes")
local CT = Charge.module("Config/Titans")
local Noms = Charge.module("Config/Noms")
local Sons = Charge.module("Config/Sons")
local Decoupe = Charge.module("Config/SonsDecoupe")

local function fr(x, n) return (string.gsub(string.format("%." .. (n or 2) .. "f", x), "%.", ",")) end
local GROUPES = { "indispensables", "importantes", "bonus" }

-------------------------------------------------------------- Animations
-- Ce qui se passe pendant les gestes du soldat (les instants sont ceux de Combat, Equipement et Lances).
local MOMENTS = {
	degaine = "0,34 s : les lames sortent", rengaine = "0,68 s : déclic du fourreau",
	recharge = "0,23 s : les lames usées partent ; 0,62 s : la poignée s'emboîte ; 0,82 s : les neuves sortent",
	ravitaillement = "0,55 s : bonbonnes vides jetées ; 1,20 s : les pleines s'emboîtent ; 1,75 s : lames neuves",
	salut = "0,30 s : le poing touche le cœur", lance = "0,13 s : la lance part", rechargeLances = "0,55 s : bras droit ; 1,02 s : bras gauche",
	frappeMain = "0,19 s : il frappe", libere = "0,10 à 0,38 s : la lame coupe", aide = "—", heros = "0,07 s : le genou touche le sol", depart = "0,06 s : le gaz pousse",
	roulade = "0,08 à 0,46 s : le tour", appui = "0,08 s : le pied pousse",
}
local lignes, compte = { {}, {}, {} }, { 0, 0, 0 }
local function ligne(groupe, nom, qui, duree, boucle, geste, moments, mots)
	compte[groupe] += 1
	table.insert(lignes[groupe], string.format("| `%s` | %s | %s | %s | %s | %s | %s |", nom, qui, duree, if boucle then "oui" else "non", geste, moments or "—", mots))
end
for _, x in A.Tenues do
	ligne(x.groupe, x.nom, "Soldat", if x.nom == "mort" then "0,8 s" elseif Mv.Marche[({ marche = "lent", course = "course", sprint = "sprint" })[x.nom]] then fr(Mv.Marche[({ marche = "lent", course = "course", sprint = "sprint" })[x.nom]]) .. " s la foulée" else "2 à 4 s", x.nom ~= "mort", x.texte, if x.nom == "marche" or x.nom == "course" or x.nom == "sprint" then "chaque pied au sol : son du pas" else nil, x.mots)
end
for _, x in A.Coups do
	local e = nil
	for _, v in Mv.Executions do if v.nom == x.nom then e = v end end
	if e then
		local l = {}
		for _, c in e.coupes do table.insert(l, fr(c[1]) .. " à " .. fr(c[2]) .. " s") end
		ligne(x.groupe, x.nom, "Soldat", fr(e.duree) .. " s", false, x.texte, "la lame coupe : " .. table.concat(l, ", puis "), x.mots)
	else
		local r, c = Mv.Durees.rapide, Mv.Durees.charge
		ligne(x.groupe, x.nom, "Soldat", fr(r.preparation + r.frappe + r.recuperation) .. " s", false, x.texte, string.format("touche à %s s (clic court) ou %s s (coup chargé)", fr(r.preparation + r.frappe), fr(c.preparation + c.frappe)), x.mots)
	end
end
for _, x in A.Figures do
	ligne(x.groupe, x.nom, "Soldat", fr(Mv.Figures[x.nom].duree) .. " s", false, x.texte, MOMENTS[x.nom], x.mots)
end
for _, x in A.Gestes do
	local d = Mv.Gestes[x.nom].duree
	ligne(x.groupe, if x.nom == "lance" then "lanceD` et `lanceG" else x.nom, "Soldat", if d >= 60 then "3 s" else fr(d) .. " s", d >= 60, x.texte, MOMENTS[x.nom], x.mots)
end
local COURT = { tous = "Tous les titans", ennemi = "Titans ennemis", raid = "Titans de raid", personne = "Prête, pas encore employée" }
local function qui(q)
	local l = {}
	for _, m in string.split(q, " ") do
		table.insert(l, COURT[m] or (string.gsub(Noms.Titans[m].nom, "^Titan ", "")))
	end
	return table.concat(l, ", ")
end
for _, x in A.TitansTenues do
	ligne(x.groupe, x.nom, qui(x.qui), if x.nom == "repos" then "3 à 5 s" elseif x.nom == "marche" then "1,2 à 2,4 s la foulée" else "0,6 à 1,4 s la foulée", true, x.texte, if x.nom ~= "repos" then "chaque pied au sol : son, poussière, secousse" else nil, x.mots)
end
for _, x in A.Titans do
	local g = assert(Gestes.Liste[x.nom], x.nom)
	local l = {}
	for _, i in g.impacts or {} do table.insert(l, fr(i) .. " s") end
	ligne(x.groupe, x.nom, qui(x.qui), fr(g.duree) .. " s", g.tenu == true and #l == 0, x.texte, if #l > 0 then "touche à " .. table.concat(l, ", ") else nil, x.mots)
end
local d = {}
local function p(s) table.insert(d, s) end
p([[# Toutes les animations de VERTIGE

Chaque animation existe déjà et marche dans le jeu. Ce tableau sert à les remplacer une par une si tu en trouves une plus belle.

**Pour les regarder** : dans Studio, lance le jeu (F5), puis appuie sur **O**. La salle de test montre chaque personnage et chaque geste, en vitesse normale, au ralenti ou image par image. Le trait rouge sur la barre de temps marque le moment où le coup touche.

## Le plus simple pour en changer une

Envoie-moi le fichier **FBX** téléchargé sur Meshy ou Mixamo et dis-moi quel geste il remplace. Je l'adapte au squelette du jeu et je te renvoie le fichier. Il n'y a rien à publier.

Pourquoi passer par moi : Roblox n'accepte une animation que si les os du fichier portent **exactement** les mêmes noms que ceux du personnage. Mixamo et Meshy en utilisent d'autres. Sans conversion, l'import donne une erreur ou un personnage immobile.

## Le faire toi-même dans l'Éditeur d'animation

1. **Le personnage.** Pour le soldat : onglet **Avatar**, bouton **Personnage**, choisis un personnage **R15**. Pour un titan : lance d'abord la ligne d'installation (guide, étape 2), puis fais glisser le titan depuis `ReplicatedStorage > Modeles` vers l'espace de travail.
2. **L'éditeur.** Onglet **Avatar**, bouton **Éditeur de clips** (Clip Editor). Clique sur le personnage, donne un nom à l'animation, puis **Créer**.
3. **Importer le FBX.** Clique sur les trois points **⋯** à côté du nom, puis **Importer > Depuis une animation FBX** (From FBX Animation), et choisis ton fichier. Tu peux aussi créer le geste à la main ici.
4. **Priorité.** Trois points **⋯ > Définir la priorité d'animation > Action**. Pour un geste marqué « boucle », active aussi le bouton de boucle.
5. **Publier.** Trois points **⋯ > Publier sur Roblox**. Dans **Créateur**, choisis **le même compte ou le même groupe que ton jeu** : sinon l'animation ne se joue pas une fois le jeu publié. Clique sur **Envoyer**.
6. **Copier le numéro.** Dans la **Boîte à outils**, onglet de tes créations, catégorie **Animations** : clic droit sur l'animation, puis **Copier l'ID de l'élément**.
7. **Coller le numéro.** Ouvre `ReplicatedStorage > Vertige > Config > Mouvements`.
   - Pour le soldat, dans `M.Importees`, colle le numéro entre les guillemets du bon nom : `recharge = "1234567890"`.
   - Pour un titan, dans `M.ImporteesTitans`, écris le geste dans la ligne du titan : `assaillant = { direct = "1234567890" }`. La ligne `tous` sert à tous les titans à la fois.
8. **Vérifier.** F5, touche **O**, choisis le personnage et le geste.

Le geste garde sa durée et ses dégâts : l'animation importée est étirée ou raccourcie pour que le coup touche au même moment. Si la ligne reste vide, le mouvement d'origine se joue.

**Ce qui ne se remplace pas par un numéro** : la marche, la course, le vol, les figures en l'air et les gestes des titans ennemis des missions. Ils sont calculés en direct pour poser les pieds sur le sol, suivre les câbles et regarder la cible. Pour ceux-là, envoie-moi le fichier.
]])
p(string.format("**%d animations en tout** : %d indispensables, %d importantes, %d bonus. Un geste de titan avec un côté existe aussi en miroir : ajoute `_g` au nom (`direct_g`).\n", compte[1] + compte[2] + compte[3], compte[1], compte[2], compte[3]))
for i = 1, 3 do
	p(string.format("## %d. Animations %s\n", i, GROUPES[i]))
	p("| Nom | Personnage | Durée | Boucle | Le geste | Moments importants | Mots à chercher |\n|---|---|---|---|---|---|---|")
	p(table.concat(lignes[i], "\n") .. "\n")
end
p([[## Ce que les moments déclenchent

« Touche » est l'instant où les dégâts, le son, la poussière et la petite secousse partent ensemble. Si tu crées tes gestes dans l'Éditeur d'animation, tu peux aussi poser un événement nommé `son` avec le nom d'un son du jeu dans sa case : le code sait le lire (`Sons.marqueurs`).

Les gestes `aTerre`, `aide` et `releve` du soldat sont prêts, mais **le jeu n'a pas encore de système pour relever un coéquipier** : on les voit seulement dans la salle de test.
]])
fs.writeFile("docs/ANIMATIONS.md", table.concat(d, "\n"))

-------------------------------------------------------------- Sons
local textes = {}
for _, l in string.split(fs.readFile("outils/sons/textes.txt"), "\n") do
	local q = string.split(l, "|")
	if #q == 3 then textes[q[1]] = { q[2], q[3] } end
end
local source = fs.readFile("src/partage/Config/Sons.luau")
local ordre, role, cat = {}, {}, {}
local dedans, afaire = false, {}
for _, l in string.split(source, "\n") do
	if string.find(l, "^Sons.Liste") then dedans = true end
	if string.find(l, "^Sons.AFournir") then dedans = false end
	-- Les sons à fournir : le nom du fichier est entre « », dans le commentaire de la ligne.
	local x, quoi = string.match(l, '^\t([%w_]+) = {.-id = "" }, %-%- (.+)$')
	if x then
		local fichier, sert = string.match(quoi, "^« (.-) » : (.+)$")
		if fichier then table.insert(afaire, string.format("| `%s` | %s | `%s` |", fichier, sert, x)) end
	end
	local n, c = string.match(l, '^\t([%w_]+) = { cat = "(%w+)"')
	if dedans and n then
		table.insert(ordre, n); cat[n] = c
		role[n] = string.match(l, "%-%- (.+)$") or ""
	end
end
local TITRES = { { "equipement", "L'équipement du soldat" }, { "titans", "Les titans" }, { "musique", "Les musiques" }, { "decor", "Le décor" }, { "interface", "Les menus" } }
d = {}
p([[# Tous les sons de VERTIGE

Les sons sont **faits et réglés**. Dans Studio, tu les entends tout de suite, dans une version légère. Pour les entendre dans le jeu **publié**, il faut envoyer 5 fichiers sur ton compte : Roblox ne laisse personne le faire à ta place.

**Pour les écouter** : F5, touche **O**, onglet **SONS**. Chaque son a son bouton.

## Mettre les sons dans le jeu publié (10 minutes)

Demande-moi les 5 fichiers `.ogg` : ils ne peuvent pas être rangés dans `VERTIGE.rbxl`.

1. Dans Studio, ouvre **Fenêtre > Gestionnaire d'éléments** (Asset Manager), puis clique sur **Importer**.
2. Choisis les 5 fichiers et valide. Roblox les vérifie : quelques minutes en général.
3. Pour chacun : clic droit, **Insérer**. Le son apparaît dans le jeu, avec le même nom que le fichier. Laisse-le là où il est : le jeu le reconnaît tout seul.
4. Fais **Ctrl + S**, puis publie.
5. Si un son reste muet une fois le jeu publié, c'est l'autorisation : sur le **Creator Dashboard**, ouvre **Creations > Development Items > Audio**, clique sur le son, puis **Permissions**, et ajoute ton jeu.

(Autre façon : copie le numéro de chaque son et colle-le dans `ReplicatedStorage > Vertige > Config > Sons`, tout en haut, sur la ligne du même nom.)

**Tu entends des bruits bizarres dans Studio ?** Ce sont les bruits de base de Roblox. Ça arrive si ta partie est ouverte à plusieurs (« Team Create ») : Studio interdit alors la version légère. Importe les 5 fichiers comme au-dessus, et les vrais sons reviennent.

**Dans quel ordre, si tu ne fais pas tout d'un coup :**

| Ordre | Fichier | Ce qu'il apporte |
|---|---|---|
| 1 | `equipement.ogg` | lames, câbles, gaz, lances, menus : on les entend sans arrêt |
| 2 | `titans.ogg` | pas, coups, cris, transformations |
| 3 | `musique_combat.ogg` | missions, raids, victoire, défaite |
| 4 | `decor.ogg` | ville, forêt, animaux, cloches |
| 5 | `musique_lobby.ogg` | accueil, lobby, scène du sérum |

## Remplacer un seul son par le tien

Le plus simple : importe ton fichier, insère-le dans le jeu et donne-lui le nom du son (première colonne des tableaux plus bas). Sinon, copie son numéro, puis, dans `Config > Sons`, ajoute `id = "123456789"` dans la ligne du son. Pour plusieurs variantes tirées au hasard : `id = { "123", "456" }`. N'utilise que des sons faits par toi, libres de droits ou fournis par Roblox, jamais un extrait d'un animé ou d'un autre jeu.

Les colonnes « mots à chercher » servent pour la **Boîte à outils** de Roblox (onglet Audio). La dernière colonne se colle telle quelle dans un générateur de sons.
]])
p([[## Les sons que tu dois encore fournir

Leur place est prête. Tant qu'un son n'est pas là, **le jeu se tait à cet endroit** : je n'en mets jamais un autre à la place, et je n'invente jamais de numéro.

Pour en ajouter un : importe ton fichier dans Roblox, copie son numéro, puis colle-le entre les guillemets de `id = ""`, sur sa ligne, tout en bas de `Config > Sons` (partie `Sons.AFournir`).

| Ton fichier | À quoi il sert | Ligne |
|---|---|---|]])
p(table.concat(afaire, "\n"))
p([[| `cri-assaillant` | le cri de l'Assaillant (en attendant, il garde le cri qu'il avait) | `Config > Cris`, `assaillant` |
| tes pas de titan | un pas par pied posé (en attendant, les pas du jeu) | `Config > TitanAnimConfig`, `SonsDePas` |

Le cri du Bestial est ton fichier : il est déjà dans le jeu, tenu plus longtemps (de 6 à 11 secondes).
]])
for _, t in TITRES do
	p(string.format("## %s\n", t[2]))
	p("| Nom | À quoi il sert | Durée idéale | Boucle | Mots à chercher | Description pour un générateur |\n|---|---|---|---|---|---|")
	for _, n in ordre do
		if cat[n] == t[1] then
			local q = assert(Decoupe[n], n)
			local x = q[3]
			local s = x[2] - x[1]
			local v = #q - 2
			p(string.format("| `%s` | %s%s | %s | %s | %s | %s |", n, role[n], if v > 1 then string.format(" (%d variantes)", v) else "", if s >= 10 then string.format("%d s", math.floor(s + 0.5)) else fr(s, 1) .. " s", if q[2] then "oui" else "non", textes[n][1], textes[n][2]))
		end
	end
	p("")
end
p([[## D'où viennent les sons

- **Bruitages** : assemblés à partir de sons **libres de droits (CC0)** : 80 CC0 Creature SFX 1 et 2, CC0 RPG SFX, Kenney (Impact, RPG Audio, Interface), 100 CC0 SFX 1 et 2, bois et métal, boucles de vent, d'eau et de feu, Organic Wooshes, Kitchen Knives (recueil « CC0 Public Domain Sounds » de lavenderdotpet), et les extraits CC0 du recueil ESC-50. CC0 veut dire : utilisables partout, même dans un jeu payant, sans avoir à citer l'auteur.
- **Musiques** : composées pour ce jeu et jouées par les instruments **VSCO 2 Community Edition** (CC0).
- **Tes fichiers** : neuf de tes douze sons sont dans le mélange. Je n'ai **pas** utilisé `BrainrotLanded`, `LuckLanded` et `LaRobloxCombinasion` : leur nom indique qu'ils viennent d'un autre jeu, et Roblox pourrait retirer le tien.

**À savoir** : je ne peux pas écouter les sons. Je les ai contrôlés par des mesures (volume, longueur, boucles sans coupure, notes justes). Écoute-les dans la salle de test et dis-moi lesquels te gênent.

## Le test à suivre, avec un casque

1. **Accueil** : la musique du menu arrive en douceur. La musique de l'arrivée et les clics restent muets tant que tu ne les as pas fournis.
2. **Lancement d'une mission** : la musique change sans trou.
3. **Câbles** : tire sur la pierre, le bois, les tuiles, puis un titan. Quatre bruits différents, et le câble gauche s'entend à gauche.
4. **Gaz** : maintiens Espace. Le souffle est continu et monte avec la vitesse. Vide la bonbonne : il crachote, puis un clic.
5. **Lames** : coup dans le vide, sur un corps, sur la nuque, sur un mur.
6. **Lances** : tire au loin. L'explosion arrive un peu en retard, et plus sourde.
7. **Transformations** : essaie chaque titan (salle de test ou sérum). Seuls l'Assaillant et le Bestial crient, et la musique baisse pendant leur cri.
8. **À plusieurs** : quatre joueurs et vingt titans. On doit toujours entendre le titan le plus proche.
9. **Téléphone** : même mission, sans casque. Les sons graves doivent rester lisibles.
]])
fs.writeFile("docs/SONS.md", table.concat(d, "\n"))
print("animations :", compte[1], compte[2], compte[3], "sons :", #ordre)
