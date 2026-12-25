--!strict
-- Les gestes de cri, calés sur la vraie durée du son (voir Config/Cris), et la fin de scène des titans qui ne crient pas.
-- Mêmes règles d'angles que Commun/Gestes. La bouche n'est pas ici : elle suit le son, dans Commun/Animateur.
local Cris = require(script.Parent.Parent.Config.Cris)
local Decoupe = require(script.Parent.Parent.Config.SonsDecoupe) :: any
local Mv = require(script.Parent.Parent.Config.Mouvements)
local GestesCris = {}
type Os = { [string]: { number } }
type Outils = { poing: (any, string) -> any, main: (any, string) -> any }

local function fusion(a: Os, b: Os): Os
	local r = table.clone(a)
	for n, v in b do
		r[n] = v
	end
	return r
end

-- Durée du cri rangé dans le jeu, pour ce titan. Zéro s'il ne crie pas.
function GestesCris.duree(id: string): number
	local c = Cris.de(id)
	local f = c.crie and Decoupe[c.son]
	return if f then (f[3][2] - f[3][1]) / c.vitesse else 0
end

-- Durée de l'arrivée d'un titan de raid : assez longue pour entendre tout son cri.
function GestesCris.arrivee(id: string): number
	local d = GestesCris.duree(id)
	return if d > 0 then Mv.Scenes.raidDebout + Cris.Inspire + d + 0.5 else Mv.Scenes.raid
end

-- Fabrique un cri qui dure `duree` secondes, après l'inspiration.
function GestesCris.fabriquer(nom: string, duree: number, o: Outils): any
	local function poings(x: Os): Os
		return o.poing(o.poing(x, "D"), "G")
	end
	local function mains(x: Os): Os
		return o.main(o.main(x, "D"), "G")
	end
	local I = Cris.Inspire
	local D = math.max(0.6, duree)
	local cles
	if nom == "crier_ciel" then
		-- L'Assaillant : le torse se gonfle, les bras s'écartent un peu, poings serrés, la tête part en arrière. Tout est tendu.
		local CIEL: Os = poings({
			bassin = { 5, 0, 0 }, colonne = { 10, 0, 0 }, buste = { 15, 0, 0 }, cou = { 14, 0, 0 }, tete = { 20, 0, 0 },
			epauleG = { -16, 0, -34 }, epauleD = { -16, 0, 34 }, coudeG = { 34, 0, 0 }, coudeD = { 34, 0, 0 },
		})
		cles = {
			{ t = I, f = "doux", bas = 0.035, os = poings({
				bassin = { -4, 0, 0 }, colonne = { -6, 0, 0 }, buste = { 4, 0, 0 }, cou = { -10, 0, 0 }, tete = { -12, 0, 0 },
				epauleG = { 8, 0, -20 }, epauleD = { 8, 0, 20 }, coudeG = { 52, 0, 0 }, coudeD = { 52, 0, 0 },
			}) },
			{ t = I + 0.24, f = "accelere", bas = 0.03, os = CIEL },
			{ t = I + D * 0.5, f = "doux", bas = 0.036, os = fusion(CIEL, { buste = { 17, 0, 0 }, tete = { 23, 0, 0 }, epauleG = { -20, 0, -40 }, epauleD = { -20, 0, 40 }, coudeG = { 40, 0, 0 }, coudeD = { 40, 0, 0 } }) },
			{ t = I + D - 0.25, f = "doux", bas = 0.03, os = CIEL },
			{ t = I + D + 0.15, f = "doux", bas = 0.03, os = poings({ colonne = { -4, 0, 0 }, buste = { -6, 0, 0 }, cou = { -4, 0, 0 }, tete = { -6, 0, 0 }, epauleG = { 0, 0, -20 }, epauleD = { 0, 0, 20 }, coudeG = { 36, 0, 0 }, coudeD = { 36, 0, 0 } }) },
			{ t = I + D + 0.8, f = "doux", bas = 0, os = {} },
		}
	else
		-- Le Bestial : penché, ses longs bras presque au sol, puis il relève la tête et rugit droit devant. Ça part du ventre.
		local DEVANT: Os = mains({
			bassin = { -20, 0, 0 }, colonne = { -14, 0, 0 }, buste = { -12, 0, 0 }, cou = { 22, 0, 0 }, tete = { 24, 0, 0 },
			epauleG = { 40, 0, -26 }, epauleD = { 40, 0, 26 }, coudeG = { 20, 0, 0 }, coudeD = { 20, 0, 0 },
		})
		cles = {
			{ t = I, f = "doux", bas = 0.05, os = mains({
				bassin = { -24, 0, 0 }, colonne = { -20, 0, 0 }, buste = { -18, 0, 0 }, cou = { -6, 0, 0 }, tete = { -12, 0, 0 },
				epauleG = { 50, 0, -20 }, epauleD = { 50, 0, 20 }, coudeG = { 34, 0, 0 }, coudeD = { 34, 0, 0 },
			}) },
			{ t = I + 0.26, f = "accelere", bas = 0.045, os = DEVANT },
			{ t = I + D * 0.35, f = "doux", bas = 0.055, os = fusion(DEVANT, { buste = { -14, 4, 0 }, cou = { 24, 0, 0 }, epauleG = { 36, 0, -32 }, epauleD = { 36, 0, 32 } }) },
			{ t = I + D * 0.7, f = "doux", bas = 0.05, os = fusion(DEVANT, { buste = { -13, -4, 0 }, cou = { 23, 0, 0 } }) },
			{ t = I + D - 0.2, f = "doux", bas = 0.045, os = DEVANT },
			{ t = I + D + 0.9, f = "doux", bas = 0, os = {} },
		}
	end
	return { duree = cles[#cles].t, cles = cles, impacts = {}, main = "tete", debout = true, cri = I }
end

-- Ajoute les cris et les deux gestes muets à la bibliothèque.
function GestesCris.ajouter(L: { [string]: any }, o: Outils)
	local function mains(x: Os): Os
		return o.main(o.main(x, "D"), "G")
	end
	for id, c in Cris.Titans do
		if c.crie then
			L[c.geste] = GestesCris.fabriquer(c.geste, GestesCris.duree(id), o)
		end
	end
	-- Fin de transformation sans cri : bouche fermée, il se redresse, tourne la tête, regarde devant lui, puis fait un premier pas très lourd.
	L.dresser = {
		duree = 2.7, impacts = { 2.12 }, main = "chevilleD", jambe = "D", debout = true,
		cles = {
			{ t = 0.5, f = "doux", bas = 0.015, os = mains({ colonne = { -5, 0, 0 }, buste = { -7, 0, 0 }, cou = { -6, 0, 0 }, tete = { -8, 0, 0 }, epauleG = { 6, 0, -12 }, epauleD = { 6, 0, 12 }, coudeG = { 22, 0, 0 }, coudeD = { 22, 0, 0 } }) },
			{ t = 1.05, f = "doux", bas = -0.004, os = mains({ colonne = { 3, 4, 0 }, buste = { 5, 8, 0 }, cou = { 2, 16, 0 }, tete = { 0, 18, 3 }, epauleG = { -8, 0, -16 }, epauleD = { -8, 0, 16 }, coudeG = { 24, 0, 0 }, coudeD = { 24, 0, 0 } }) },
			{ t = 1.55, f = "doux", bas = 0, os = mains({ colonne = { 0, 0, 0 }, buste = { 2, 0, 0 }, cou = { 0, 0, 0 }, tete = { 2, 0, 0 }, epauleG = { -4, 0, -13 }, epauleD = { -4, 0, 13 }, coudeG = { 22, 0, 0 }, coudeD = { 22, 0, 0 } }) },
			{ t = 1.9, f = "doux", bas = -0.004, os = mains({
				bassin = { 0, 6, 3 }, colonne = { -2, -4, 0 }, buste = { -3, -7, 0 }, cou = { 2, 2, 0 }, epauleG = { 16, 0, -12 }, epauleD = { -16, 0, 14 }, coudeG = { 30, 0, 0 }, coudeD = { 20, 0, 0 },
				hancheD = { 48, 0, 3 }, genouD = { -58, 0, 0 }, chevilleD = { 14, 0, 0 },
			}) },
			{ t = 2.12, f = "accelere", bas = 0.035, os = mains({
				bassin = { -4, 8, 0 }, colonne = { -6, -5, 0 }, buste = { -8, -9, 0 }, cou = { 8, 4, 0 }, tete = { 4, 0, 0 }, epauleG = { 20, 0, -14 }, epauleD = { -18, 0, 16 }, coudeG = { 34, 0, 0 }, coudeD = { 26, 0, 0 },
				hancheD = { 26, 0, 2 }, genouD = { -26, 0, 0 }, chevilleD = { 4, 0, 0 },
			}) },
			{ t = 2.7, f = "doux", bas = 0, os = {} },
		},
	}
	-- Un boss qui ne crie pas change de phase : il se ramasse, puis se redresse d'un coup, bouche fermée. Le souffle vient de tout son corps.
	L.defier = {
		duree = 2.2, impacts = { 0.85 }, main = "buste",
		cles = {
			{ t = 0.55, f = "doux", bas = 0.055, os = o.poing(o.poing({ bassin = { -8, 0, 0 }, colonne = { -12, 0, 0 }, buste = { -14, 0, 0 }, cou = { -8, 0, 0 }, tete = { -8, 0, 0 }, epauleG = { 34, 0, 4 }, epauleD = { 34, 0, -4 }, coudeG = { 82, 0, 0 }, coudeD = { 82, 0, 0 } }, "D"), "G") },
			{ t = 0.85, f = "accelere", bas = -0.006, os = o.poing(o.poing({ bassin = { 3, 0, 0 }, colonne = { 6, 0, 0 }, buste = { 11, 0, 0 }, cou = { -6, 0, 0 }, tete = { -8, 0, 0 }, epauleG = { -20, 0, -40 }, epauleD = { -20, 0, 40 }, coudeG = { 34, 0, 0 }, coudeD = { 34, 0, 0 } }, "D"), "G") },
			{ t = 1.6, f = "freine", bas = -0.004, os = o.poing(o.poing({ bassin = { 2, 0, 0 }, colonne = { 5, 0, 0 }, buste = { 9, 0, 0 }, cou = { -6, 0, 0 }, tete = { -10, 0, 0 }, epauleG = { -16, 0, -34 }, epauleD = { -16, 0, 34 }, coudeG = { 38, 0, 0 }, coudeD = { 38, 0, 0 } }, "D"), "G") },
			{ t = 2.2, f = "doux", bas = 0, os = {} },
		},
	}
end

return GestesCris
