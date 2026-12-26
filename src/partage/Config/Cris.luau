--!strict
-- LES CRIS DES TITANS. La règle : SEULEMENT DEUX TITANS CRIENT, l'Assaillant et le Bestial.
-- Colossal, Cuirassé, Féminin, Marteau d'armes et tous les titans ajoutés plus tard ne crient jamais, et n'ouvrent jamais la bouche en grand.
-- La règle vaut pour la transformation, les raids et les capacités. Elle ne touche pas les titans ennemis des missions.
export type Cri = { crie: boolean, son: string, id: string, volume: number, vitesse: number, distance: number, trouble: number, geste: string, sousTitre: string }
local C = {}

-- Ce que reçoit un titan qui n'est pas dans la liste : il ne crie pas.
C.Defaut = { crie = false, son = "", id = "", volume = 0, vitesse = 1, distance = 0, trouble = 0, geste = "", sousTitre = "" } :: Cri

C.Titans = {
	assaillant = {
		crie = true, -- il crie
		son = "voix_assaillant", -- nom du son dans le jeu
		id = "", -- colle ici le numéro Roblox de ton fichier « cri-assaillant » (vide = le cri rangé dans le fichier « titans »)
		volume = 1, -- force du cri, de 0 à 1
		vitesse = 1, -- vitesse de lecture (1 = normale ; plus petit = plus grave et plus long)
		distance = 1500, -- distance où on ne l'entend plus, en studs
		trouble = 0.45, -- de 0 à 1 : tout ce qui l'entoure devient flou et poussiéreux pendant le cri
		geste = "crier_ciel", -- torse gonflé, bras écartés, poings serrés, tête rejetée vers le ciel
		sousTitre = "L'Assaillant hurle",
	},
	bestial = {
		crie = true, -- il crie
		son = "voix_bestial", -- nom du son dans le jeu : c'est ton fichier « cri-bestial »
		id = "", -- colle ici le numéro Roblox de ton fichier « cri-bestial » (vide = le cri rangé dans le fichier « titans »)
		volume = 1, -- force du cri, de 0 à 1
		vitesse = 1, -- vitesse de lecture
		distance = 1800, -- distance où on ne l'entend plus, en studs
		trouble = 1, -- de 0 à 1 : pendant tout le cri, on ne voit presque plus ce qui l'entoure (flou et poussière)
		geste = "crier_devant", -- penché, longs bras presque au sol, puis il relève la tête et rugit droit devant
		sousTitre = "Le Bestial rugit",
	},
	feminin = C.Defaut, -- ne crie jamais
	cuirasse = C.Defaut, -- ne crie jamais
	colossal = C.Defaut, -- ne crie jamais
	marteau = C.Defaut, -- ne crie jamais
} :: { [string]: Cri }

-- Façons de bouger des titans ennemis des missions : la règle ne les concerne pas, ils gardent leur voix et leur bouche.
C.Ennemis = { normal = true, rapide = true, quatre = true, deviant = true, deviant_bras = true, deviant_penche = true } :: { [string]: boolean }

C.Inspire = 0.4 -- secondes d'inspiration avant le cri : le torse se gonfle, bouche fermée
C.Ouvre = 0.12 -- secondes pour ouvrir la bouche, à partir du début du son
C.Ferme = 0.35 -- secondes pour la refermer, juste avant la fin du son
C.TrembleTete = 1.6 -- tremblement de la tête pendant le cri, en degrés
C.TrembleMachoire = 5 -- tremblement de la mâchoire pendant le cri, en degrés
C.Souffle = 1 -- force du souffle qui repousse la poussière et la vapeur devant sa bouche (0 = aucun)
C.Zone = 4.5 -- rayon de la zone troublée autour de lui, en fois sa taille
C.Camera = 0.9 -- tremblement de la caméra, plus fort de près que de loin (0 = aucun)

function C.de(id: string): Cri
	return C.Titans[id] or C.Defaut
end
return C
