--!strict
-- L'herbe en relief, les fleurs, les fougères, les roseaux, le blé et les potagers, autour de la caméra seulement.
-- Rien n'est rangé dans la map : tout est recalculé au même endroit à chaque passage, d'après le quartier et la matière du sol.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.Monde)
local Palettes = require(Vertige.Commun.Palettes)
local Maths = require(Vertige.Commun.Maths)
local Colossal = require(Vertige.Config.ColossalConfig)
local Brulure = require(script.Parent.Brulure)
local Contexte = require(script.Parent.Contexte)
local Reserve = require(script.Parent.Reserve)
local Vegetation = {}
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local M = Enum.Material

-- Chaque plante : ses formes { nom, couleur, matière }, sa taille mini et maxi.
type Plante = { formes: { { any } }, min: number, max: number }
local PLANTES: { [string]: Plante } = {
	herbe = { formes = { { "d_herbe_feuilles", nil, M.Grass } }, min = 0.7, max = 1.25 },
	hautes = { formes = { { "d_herbes_hautes_feuilles", nil, M.Grass } }, min = 0.6, max = 0.95 },
	fougere = { formes = { { "d_fougere_feuilles", nil, M.LeafyGrass } }, min = 0.9, max = 1.7 },
	roseau = { formes = { { "d_roseau_feuilles", rgb(126, 138, 74), M.Grass }, { "d_roseau_bois", rgb(106, 72, 44), M.Fabric } }, min = 0.8, max = 1.2 },
	ble = { formes = { { "d_ble_feuilles", rgb(216, 180, 94), M.Fabric } }, min = 0.95, max = 1.2 },
	fleurs = { formes = { { "d_fleurs_feuilles", nil, M.Grass }, { "d_fleurs_accent", "petale", M.SmoothPlastic }, { "d_fleurs_enduit", rgb(232, 194, 84), M.SmoothPlastic } }, min = 0.8, max = 1.15 },
	choux = { formes = { { "d_touffe_b_feuilles", rgb(112, 142, 84), M.LeafyGrass } }, min = 0.75, max = 1 },
}

-- Deux grilles : une serrée tout près, une plus large et plus clairsemée.
type Case = { x: number, z: number, d: { any }, pres: boolean, brule: boolean }
local GRILLES = { { pas = 14, part = 0.52, nombre = 8 }, { pas = 26, part = 1, nombre = 9 } }
local cases: { { [number]: Case } } = { {}, {} }

local function hasard(x: number, z: number, i: number): number
	local n = math.sin(x * 12.9898 + z * 78.233 + i * 37.719) * 43758.5453
	return n - math.floor(n)
end

-- Que pousse-t-il ici ? Une plante, ou rien.
local function choisir(carte: any, x: number, z: number, h: number, h2: number, serre: boolean): string?
	local matiere = carte.matiere(x, z, 0)
	local lieu = if carte.quartier then carte.quartier(x, z) else "campagne"
	if lieu == "champs" or lieu == "vignes" then
		if carte.champ and lieu == "champs" then
			local quoi, bord, u = carte.champ(x, z)
			if quoi == "ble" and bord > 4 and matiere == M.Ground then
				return "ble"
			elseif quoi == "potager" and serre and matiere == M.Ground and bord > 4 then
				return if (u % 12) > 1 and h < 0.8 then "choux" else nil
			end
		end
	end
	if matiere == M.Mud and (lieu == "marais" or lieu == "rive" or lieu == "campagne" or lieu == "champs") then
		return if h < 0.5 then "roseau" elseif h < 0.6 then "hautes" else nil
	elseif matiere == M.LeafyGrass or matiere == M.Grass then
		local foret = lieu == "foret" or lieu == "marais"
		local pre = Maths.onde(x, z, 44, 17)
		if foret then
			return if h < 0.34 then "fougere" elseif h < 0.72 then "herbe" elseif h < 0.8 then "hautes" elseif h < 0.84 then "fleurs" else nil
		elseif lieu == "parc" or lieu == "riche" then
			return if h < 0.12 + math.max(0, pre) * 0.3 then "fleurs" elseif h < 0.6 then "herbe" else nil
		elseif matiere == M.LeafyGrass then
			return if h < 0.3 + pre * 0.3 then "hautes" elseif h < 0.86 then "herbe" elseif h < 0.93 then "fleurs" else nil
		end
		-- Prairies : des taches de fleurs et des coins d'herbes hautes
		return if pre > 0.35 and h2 < 0.4 then "fleurs" elseif pre < -0.35 and h < 0.55 then "hautes" elseif h < 0.82 then "herbe" else nil
	end
	return nil
end

local filtre = RaycastParams.new()
filtre.FilterType = Enum.RaycastFilterType.Include
filtre.IgnoreWater = false

local function semer(carte: any, g: number, i: number, j: number, densite: number): Case
	local G = GRILLES[g]
	local c: Case = { x = (i + 0.5) * G.pas, z = (j + 0.5) * G.pas, d = {}, pres = false, brule = false }
	local feu = Brulure.part(c.x, c.z)
	c.brule = feu ~= nil
	local sol: Color3 = (carte.couleurs and carte.couleurs.Grass) or rgb(106, 127, 63)
	local n = G.nombre
	local serre = g == 1
	for q = 1, n do
		local h, h2, h3 = hasard(i, j, q * 3 + g), hasard(i, j, q * 5 + 100 + g), hasard(i, j, q * 7 + 200 + g)
		local x, z = (i + hasard(i, j, q + 300)) * G.pas, (j + hasard(i, j, q + 400)) * G.pas
		local quoi = choisir(carte, x, z, h, h3, serre)
		local noir = 0
		if feu then
			-- Après l'explosion : plus rien au centre, puis une herbe rare et noircie.
			noir = 0.94 - 0.4 * math.max(0, (feu - 0.7) / 0.3)
			if feu < Colossal.Marque * 1.15 or hasard(i, j, q + 500) > 0.18 + 0.5 * feu then
				quoi = nil
			end
		end
		if quoi and h2 < densite * (if quoi == "ble" then 1.6 else 1) then
			local plante = PLANTES[quoi]
			local y = carte.hauteur(x, z)
			-- Pas d'herbe dans une maison, sous un pavé ou dans l'eau.
			local r = workspace:Raycast(V(x, y + 26, z), V(0, -34, 0), filtre)
			local libre = r ~= nil and r.Instance == workspace.Terrain and (r.Material ~= M.Water or (quoi == "roseau" and math.abs(r.Position.Y - y) < 3)) and math.abs(r.Position.Y - y) < 5
			if libre then
				y = if (r :: RaycastResult).Material == M.Water then y else (r :: RaycastResult).Position.Y
				local k = plante.min + (plante.max - plante.min) * h3
				-- Les brins sont debout : ils prennent moins de lumière que le sol, on les éclaircit un peu.
				local s = sol:Lerp(rgb(170, 176, 96), h * 0.22):Lerp(rgb(60, 92, 44), h3 * 0.18)
				local ton = Color3.new(math.min(1, s.R * 1.28 + 0.03), math.min(1, s.G * 1.28 + 0.03), math.min(1, s.B * 1.2 + 0.01))
				local base = CF(x, y - 0.1, z) * A(0, h2 * 40, 0)
				for _, f in plante.formes do
					local couleur: Color3 = if f[2] == "petale" then Palettes.Petales[1 + math.floor(h3 * 4.99)] elseif f[2] then f[2] else ton
					local p = Reserve.prendre(f[1], couleur:Lerp(Colossal.Bois, noir), f[3], base, V(k, k * (1 - 0.35 * noir), k))
					if p then
						table.insert(c.d, p)
					end
				end
			end
		end
	end
	return c
end
local function faucher(c: Case)
	for _, p in c.d do
		Reserve.rendre(p)
	end
	table.clear(c.d)
end
function Vegetation.vider()
	for _, g in cases do
		for _, c in g do
			faucher(c)
		end
		table.clear(g)
	end
end

local pretes = false
local function preparer(): boolean
	if pretes then
		return true
	end
	local ok = true
	for _, p in PLANTES do
		for _, f in p.formes do
			if not Reserve.absente(f[1]) and not Reserve.prete(f[1]) then
				ok = false
			end
		end
	end
	pretes = ok
	return ok
end

local carteActuelle: any = nil
local densiteActuelle = 0
local tour = 0
local numero = 0
local complet: { number } = { 0, 0 } -- case où se trouvait la caméra quand tout était semé autour d'elle
function Vegetation.avancer(_dt: number)
	local cam = workspace.CurrentCamera
	local carte = Contexte.carte
	local q = Contexte.qualite()
	local reglage = C.Maps[Contexte.idMap]
	local densite = if carte then q.densite * ((reglage and reglage.herbe) or 1) else 0
	if carte ~= carteActuelle or densite ~= densiteActuelle then
		Vegetation.vider()
		complet[1], complet[2] = 0, 0
		carteActuelle, densiteActuelle = carte, densite
		filtre.FilterDescendantsInstances = { workspace.Terrain, workspace:FindFirstChild("Map") :: any }
	end
	if not carte or not cam or densite <= 0 or not carte.matiere or not workspace:FindFirstChild("Map") then
		if next(cases[1]) or next(cases[2]) then
			Vegetation.vider()
		end
		return
	elseif not preparer() then
		return
	end
	local oeil = cam.CFrame.Position
	local haut = oeil.Y - carte.hauteur(oeil.X, oeil.Z)
	local fin = os.clock() + (if Contexte.ecran == "jeu" then 0.0014 else 0.006)
	tour = tour % #GRILLES + 1
	local G = GRILLES[tour]
	local grille = cases[tour]
	if numero ~= Brulure.numero and not Brulure.centre then
		numero = Brulure.numero
		Vegetation.vider()
		complet[1], complet[2] = 0, 0
	elseif Brulure.avance() or numero ~= Brulure.numero then
		-- L'onde de choc avance : l'herbe qu'elle touche est refaite, noircie.
		for c, x in grille do
			if not x.brule and Brulure.part(x.x, x.z) then
				faucher(x)
				grille[c] = nil
				complet[tour] = 0
			end
		end
		if not Brulure.avance() then
			numero = Brulure.numero
		end
	end
	-- En hauteur, l'herbe au sol ne se voit plus : on en pose moins loin.
	local portee: number = q.herbe * G.part
	local vue = math.sqrt(math.max(0, (portee * 1.25) ^ 2 - math.max(0, haut - 8) ^ 2))
	local r = math.min(portee, vue)
	local ci, cj = math.floor(oeil.X / G.pas), math.floor(oeil.Z / G.pas)
	-- Le joueur n'a pas changé de case : rien à refaire.
	local ici = ci * 100000 + cj + math.floor(r / 12) * 0.01 + 0.001
	if complet[tour] == ici then
		return
	end
	for c, x in grille do
		local d = math.max(math.abs(x.x - oeil.X), math.abs(x.z - oeil.Z))
		if d > r + G.pas * 1.5 then
			faucher(x)
			grille[c] = nil
		end
	end
	if r < G.pas then
		return
	end
	local n = math.ceil(r / G.pas)
	-- En spirale : le plus près d'abord.
	for a = 0, n do
		for i = -a, a do
			for j = -a, a do
				if math.max(math.abs(i), math.abs(j)) == a and (i * i + j * j) * G.pas * G.pas <= r * r then
					local c = (ci + i) * 100000 + cj + j
					if not grille[c] then
						grille[c] = semer(carte, tour, ci + i, cj + j, math.min(1, densite))
						if os.clock() > fin then
							return
						end
					end
				end
			end
		end
	end
	complet[tour] = ici
end
-- Nombre de plantes posées en ce moment.
function Vegetation.nombre(): number
	local n = 0
	for _, g in cases do
		for _, c in g do
			n += #c.d
		end
	end
	return n
end

return Vegetation
