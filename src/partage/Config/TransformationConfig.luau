--!strict
-- TOUTE LA SCÈNE DE TRANSFORMATION. Les temps sont en secondes depuis le début de la scène, pour un éclair de 3 secondes ;
-- la durée réelle de l'éclair se règle plus bas, titan par titan (« orage »), et tout le reste se décale tout seul.
-- 0 : la caméra recule. 1 : il mord sa main. 2 : l'éclair tombe et la boule vivante grossit. 5 : elle explose, le titan est là.
-- Aucun sang ni blessure : une petite étincelle, c'est tout.
local Cris = require(script.Parent.Cris)
local Colossal = require(script.Parent.ColossalConfig)
local rgb = Color3.fromRGB
local T = {}

-- 1. LES TEMPS
T.Leve = 0.8 -- la caméra est placée, il commence à lever la main
T.Dents = 1.6 -- les dents se ferment : le bruit de morsure part à cet instant
T.Silence = 1.8 -- tout se fige et se tait
T.Eclair = 2 -- l'éclair frappe
T.Contracte = 4.85 -- la boule devient d'un coup toute petite et très brillante
T.Naissance = 5 -- elle explose : le titan est là, accroupi
T.Debout = 6.2 -- il est debout ; à partir d'ici, il crie ou se redresse en silence
T.FinCri = 8.6 -- fin de la scène pour les titans qui crient (le cri, lui, va jusqu'au bout du son)
T.FinMuet = 8.2 -- fin de la scène pour les autres, un peu plus courte
T.Retour = 1 -- secondes prises par la caméra pour revenir derrière lui
T.Memoire = 0.5 -- les touches appuyées dans cette dernière partie sont gardées
T.Vapeur = 2.6 -- la vapeur sort encore de son corps ce temps-là après la scène

-- 2. L'ÉCLAIR
T.Epaisseur = 7 -- largeur du tronc, en studs, pour un titan de 17 m
T.Hauteur = 900 -- hauteur d'où il tombe, en studs
T.Branches = 9 -- branches qui partent du tronc
T.Arcs = 5 -- petits arcs qui courent au sol
T.Rafale = 0.07 -- il change de forme à ce rythme, en secondes
T.Decharge = { 0.42, 0.75 } -- secondes entre deux grosses décharges : la boule se contracte, puis repousse

-- 3. LA BOULE VIVANTE
T.Boule = {
	depart = 3.4, -- rayon au début, en studs : elle entoure le joueur
	arrivee = 0.24, -- rayon à la fin, en part de la taille du titan
	battement = { 1.5, 4.6 }, -- battements par seconde, au début puis à la fin
	bat = 0.09, -- ampleur d'un battement
	tord = 0.13, -- déformation permanente : elle se tord et s'étire
	tourne = 1.5, -- vitesse de la couche d'énergie, en radians par seconde
	recul = 0.24, -- de combien elle se contracte quand l'éclair la frappe fort
	cache = 0.42, -- à cette part de sa croissance, on ne voit plus la silhouette à l'intérieur
	arcs = 9, -- arcs qu'elle renvoie vers l'éclair et autour d'elle
	petite = 0.14, -- taille de la boule contractée, juste avant l'explosion
}

-- 4. LA CAMÉRA (seulement pour celui qui se transforme)
-- { temps, angle autour de lui en radians (0 = dans son dos, 3,14 = en face, moins = de son côté gauche : la main ne cache pas son visage), distance, hauteur, hauteur regardée, champ }
-- Distance et hauteurs : d'abord en studs, puis en part de la taille du titan.
T.Camera = {
	{ 0, -0.45, 10, 0, 4.8, 0, 4.2, 0, 70 }, -- elle quitte la vue du jeu
	{ 0.8, -2.42, 7.4, 0, 2.2, 0, 4.1, 0, 56 }, -- devant lui, un peu plus bas et de côté
	{ 1.5, -2.66, 5.8, 0, 2.9, 0, 4.6, 0, 48 }, -- la main arrive à la bouche
	{ 1.66, -2.68, 4.9, 0, 3.3, 0, 4.75, 0, 42 }, -- la morsure : elle se rapproche
	{ 1.98, -2.7, 4.8, 0, 3.3, 0, 4.75, 0, 42 }, -- le silence
	{ 2.4, -2.6, 13, 0.24, 1, 0.02, 2, 0.1, 72 }, -- l'éclair : elle s'éloigne d'un coup
	{ 4.9, -2.76, 9, 1.02, 1, 0.06, 0, 0.3, 74 }, -- elle recule lentement devant la boule
	{ 5.4, -2.8, 5, 0.98, 1, 0.035, 0, 0.36, 72 }, -- la naissance
	{ 6.1, -2.9, 3, 0.84, 1, 0.03, 0, 0.58, 70 }, -- au ras du sol, il paraît immense
	{ 6.9, -3.0, 2, 0.78, 1, 0.035, 0, 0.62, 66 },
} :: { { number } }
T.CameraFin = { -0.12, 0, 1.6, 0, 0.8, 0, 0.75, 80 } -- derrière lui, comme en jeu
T.Tremble = { eclair = 1.1, boule = { 0.12, 0.6 }, naissance = 1.5 } -- force du tremblement : à l'impact, pendant la boule (début, fin), à l'explosion

-- 5. LA LUMIÈRE
T.Flash = 0.2 -- durée d'un flash : jamais plus, il n'y en a que deux dans la scène
T.Opacite = 0.75 -- force du flash
T.OpaciteReduite = 0.16 -- la même, avec l'option « Réduire les flashs et les tremblements »
T.CielSombre = 0.7 -- à quel point le ciel s'assombrit (0 à 1)
T.Portee = 900 -- distance à laquelle les autres joueurs voient le ciel changer, en studs

-- 6. LA NAISSANCE
T.Yeux = 0.12 -- secondes après l'explosion : ses yeux s'allument, avant qu'on voie son corps
T.Ombre = 1.05 -- secondes pendant lesquelles il n'est qu'une silhouette sombre
T.Reprise = 1.62 -- la naissance prend le geste « eveil » à cet instant : il commence à se relever 0,5 seconde après l'explosion
T.RepriseMuet = 0.3 -- la même chose pour le geste « dresser » des titans qui ne crient pas
T.RayonSouffle = 60 -- onde de choc : les titans proches reculent (dans tout le jeu, c'est le serveur qui compte)

-- 7. CHAQUE TITAN. orage : durée de l'éclair, en secondes ; eclair et coeur : couleurs ; boule et souffle : fois plus gros ; vapeur : quantité de fumée ; pose : le geste de naissance.
T.Titans = {
	assaillant = { orage = 4, eclair = rgb(255, 214, 92), coeur = rgb(255, 253, 238), boule = 1, souffle = 1, vapeur = 1, pose = "eveil" },
	feminin = { orage = 4, eclair = rgb(255, 222, 128), coeur = rgb(255, 254, 246), boule = 0.95, souffle = 0.95, vapeur = 0.9, pose = "eveil" },
	cuirasse = { orage = 4, eclair = rgb(255, 196, 78), coeur = rgb(255, 248, 226), boule = 1.05, souffle = 1.15, vapeur = 1.1, pose = "eveil" },
	colossal = { orage = 5, eclair = rgb(255, 150, 60), coeur = rgb(255, 244, 214), boule = 1.35, souffle = 2.4, vapeur = 2.4, pose = "eveil" },
	bestial = { orage = 4, eclair = rgb(255, 208, 84), coeur = rgb(255, 251, 232), boule = 1.05, souffle = 1.1, vapeur = 1.1, pose = "eveil" },
	marteau = { orage = 4, eclair = rgb(214, 232, 255), coeur = rgb(255, 255, 255), boule = 0.95, souffle = 0.95, vapeur = 0.8, pose = "eveil" },
} :: { [string]: { orage: number, eclair: Color3, coeur: Color3, boule: number, souffle: number, vapeur: number, pose: string } }

-- 8. SI TU N'AS PAS LA PLACE
T.Cherche = 180 -- il cherche une place libre jusqu'à cette distance, en studs
T.Refus = "Pas assez de place ici pour ton titan : va dans un endroit plus dégagé." -- message affiché sinon

-- 9. QUAND IL REDEVIENT HUMAIN
T.Fissures = 1.4 -- durée de l'effondrement du corps, en secondes
-- Touche 5, ou fin du temps : il s'accroupit, tête baissée, un écran de vapeur sort de sa nuque, et on sort à travers.
T.Sortie = {
	duree = 2.8, -- secondes entre l'appui et la sortie du joueur
	vapeur = 0.75, -- la vapeur commence à sortir de la nuque
	plein = 1.7, -- elle cache tout le haut du corps
	apres = 1.6, -- elle continue ce temps-là après la sortie
}

-- Tes sons se rangent dans Config/Sons (scene_eclair, scene_boule, scene_explosion) ; les cris dans Config/Cris.

-- 10. ZONE DE TEST (seulement dans Roblox Studio, pendant une partie)
T.ToucheRelancer = "K" -- rejoue la scène sur place, avec le titan du sérum équipé
T.ToucheRalenti = "L" -- la même, au ralenti
T.Ralenti = 0.25 -- vitesse du ralenti (1 = normal)

-- Secondes d'éclair en plus des 3 de base, pour ce titan.
function T.plus(id: string): number
	local r = T.Titans[id] or T.Titans.assaillant
	return math.max(0, r.orage - (T.Naissance - T.Eclair))
end
-- L'instant réel où ce titan naît.
function T.naissance(id: string): number
	return T.Naissance + T.plus(id)
end
-- Où en est la scène, `reel` secondes après son début : l'éclair est étiré, le reste garde sa vitesse.
function T.horloge(id: string, reel: number): number
	local plus = T.plus(id)
	local base = T.Contracte - T.Eclair
	if reel <= T.Eclair then
		return reel
	elseif reel >= T.Contracte + plus then
		return reel - plus
	end
	return T.Eclair + (reel - T.Eclair) * base / (base + plus)
end
-- Durée réelle de la scène de ce titan. explose : avec la grande explosion du Colossal.
function T.duree(id: string, explose: boolean?): number
	return T.plus(id) + if explose then T.Naissance + Colossal.dureeScene() elseif Cris.de(id).crie then T.FinCri else T.FinMuet
end

return T
