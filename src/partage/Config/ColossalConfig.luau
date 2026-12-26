--!strict
-- TOUT CE QUI EST PROPRE AU TITAN COLOSSAL : sa taille, son explosion, les ruines, le ciel rouge, les arbres brûlés.
-- Distances en studs, temps en secondes. Les temps de l'explosion se comptent depuis la détonation.
local rgb = Color3.fromRGB
local C = {}

-- 1. SA TAILLE : 60 mètres, 34 fois un joueur, partout dans le jeu (raid et titan jouable).
C.Joueur = 5.3 -- taille d'un joueur debout, mesurée dans le jeu
C.Fois = 34 -- combien de fois plus grand qu'un joueur
C.Taille = C.Joueur * C.Fois -- sa taille en studs (180)

-- 2. QUAND L'EXPLOSION SE LANCE
C.ParMission = 1 -- nombre d'explosions par mission ; ensuite, la transformation est normale
C.EnRaid = false -- mets true pour qu'elle se lance aussi quand le boss Colossal arrive en raid
C.Devant = 130 -- l'explosion éclate devant lui, à cette distance
C.MarcheMur = 60 -- place qu'il lui faut autour, loin du grand mur et des limites (les maisons ne gênent pas : elles sont détruites)
C.Cherche = 260 -- il cherche une place libre jusqu'à cette distance
C.Ecroule = 230 -- les fois suivantes, sans explosion : les maisons s'écroulent quand même jusqu'à cette distance
C.Refus = "Le grand mur est trop près : éloigne-toi pour devenir le Titan Colossal." -- message affiché sinon

-- 3. LES CINQ SECONDES
C.Silence = 0.3 -- silence total entre la boule qui se contracte et la détonation
C.Duree = 5 -- durée de l'explosion
C.Flash = 0.16 -- durée de l'écran presque blanc (jamais plus de 0,2 seconde)
C.Orange = 0.5 -- la lumière est passée du blanc à l'orange à cet instant
C.Boule = { debut = 0.12, fin = 2, rayon = 165 } -- la boule de feu : quand elle gonfle, et son rayon à la fin
C.Onde = { debut = 1, fin = 3.5, hauteur = 46 } -- l'onde de choc : quand elle part, quand elle atteint le bord de la zone, sa hauteur
C.Champignon = { debut = 1.7, fin = 5, hauteur = 430, largeur = 175 } -- le champignon : il monte jusqu'à cette hauteur, plus haut que le titan
C.Silhouette = 4 -- la silhouette du Colossal se dessine dans la fumée
C.Fumee = 14 -- le champignon s'efface complètement après ce temps-là
C.Fin = 1.4 -- la caméra revient derrière lui en ce temps-là, après l'explosion

-- 4. LES DÉGÂTS (comptés par le serveur)
C.Rayon = 520 -- rayon de la zone détruite : de quoi raser un quartier entier
C.Pres = 0.4 -- jusqu'à cette part du rayon : il ne reste que des gravats et des bouts de murs
C.Milieu = 0.76 -- jusqu'à celle-ci : maisons éventrées, sans toit ; au-delà, toits troués et vitres cassées
C.Degats = 900 -- dégâts reçus par les titans ennemis près du centre
C.DegatsBord = 260 -- et par ceux du bord de la zone
C.Pousse = 150 -- force du souffle sur les alliés : ils sont repoussés, jamais blessés
C.ParTour = 14 -- maisons et arbres remplacés au maximum à chaque passage (dix passages par seconde), pour ne jamais ralentir le jeu

-- 5. LE SOL ET LES RUINES
C.Marque = 0.2 -- part du rayon où le sol porte la grande marque brûlée
C.SolBrule = rgb(33, 29, 28) -- couleur de la marque du centre
C.HerbeBrulee = rgb(66, 58, 50) -- couleur de l'herbe noircie
C.Bois = rgb(34, 30, 29) -- couleur des troncs brûlés
C.Braise = rgb(255, 118, 40) -- couleur des braises dans l'écorce
C.ArbreFeu = { 10, 20 } -- un arbre brûle entre ces deux durées, puis il ne reste que de la fumée
C.RuineFeu = 90 -- les petits feux des ruines durent ce temps-là
C.Feux = { basse = 5, moyenne = 10, haute = 18 } :: { [string]: number } -- nombre de feux visibles en même temps, selon la qualité
C.Debris = { basse = 8, moyenne = 16, haute = 26 } :: { [string]: number } -- nombre de gros débris qui volent

-- 6. LE CIEL ENTIÈREMENT ROUGE, jusqu'à la fin de la mission, pour tous les joueurs
C.CielDebut = 0.6 -- il commence à rougir ce temps-là après la détonation
C.CielEn = 1.6 -- il est tout rouge en ce temps-là
C.Cendres = { basse = 26, moyenne = 60, haute = 100 } :: { [string]: number } -- cendres et braises qui tombent, tout droit, par seconde

-- 7. LE BRUIT (ton fichier « bombe-atomique » : numéro à mettre dans Config/Sons, ligne bombe_atomique)
C.VitesseSon = 1000 -- plus un joueur est loin, plus il l'entend tard : studs parcourus par seconde
C.VolumeMax = 0.85 -- volume maximal, pour ne pas faire mal aux oreilles
C.Baisse = 6 -- les autres sons baissent, puis reviennent en ce temps-là

-- 8. LA CAMÉRA de celui qui se transforme, pendant l'explosion
-- { temps, angle (0 = dans son dos, 3,14 = en face), distance, hauteur, hauteur regardée, part du regard vers l'explosion (0 à 1), champ }
C.Camera = {
	{ 0, 1.72, 330, 180, 60, 0.5, 74 }, -- le silence, puis le flash
	{ 0.6, 1.7, 460, 240, 90, 0.52, 74 }, -- elle est loin et haute : on voit le titan et l'explosion
	{ 2.4, 1.62, 600, 270, 170, 0.55, 74 }, -- l'onde de choc rase la ville
	{ 3.7, 1.72, 540, 190, 190, 0.4, 74 }, -- le champignon s'ouvre
	{ 5, 2, 300, 60, 100, 0, 68 }, -- la fumée s'écarte : on le voit en entier
} :: { { number } }

-- 9. ZONE DE TEST (seulement dans Roblox Studio, pendant une partie)
C.ToucheExplosion = "J" -- fait éclater l'explosion devant toi
C.ToucheNeuf = "N" -- remet la map à neuf

-- Rayon atteint par l'onde de choc, `t` secondes après la détonation.
function C.front(t: number): number
	local u = math.clamp((t - C.Onde.debut) / (C.Onde.fin - C.Onde.debut), 0, 1)
	return C.Rayon * (1 - (1 - u) ^ 1.5)
end
-- Durée de la scène de transformation avec l'explosion, à partir de la contraction de la boule.
function C.dureeScene(): number
	return C.Silence + C.Duree + C.Fin
end
return C
