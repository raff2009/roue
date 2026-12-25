--!strict
-- Où se passe la vie de la map : trajets des habitants, étals, conversations, rondes des gardes, places des animaux.
-- Ces places sont écrites dans la map (texte « Vie »). Ce fichier les lit, et dit aussi où sont les titans dangereux.
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local C = require(Vertige.Config.Monde)
local Contexte = require(script.Parent.Contexte)
local Brulure = require(script.Parent.Brulure)
local RenduTitans = require(script.Parent.RenduTitans)
local Vie = {}
local V = Vector3.new

-- Un carrefour : sa place et les carrefours voisins.
export type Noeud = { p: Vector3, v: { Noeud } }
-- Une place : { quoi, p, a = lacet ou deuxième point, pris = combien l'occupent, repos = heure à laquelle elle resservira }
export type Place = { quoi: string, p: Vector3, a: number, b: Vector3?, pris: number, repos: number }
Vie.noeuds = {} :: { Noeud }
Vie.places = {} :: { [string]: { Place } }
Vie.map = nil :: Instance?
Vie.numero = 0 -- change à chaque nouvelle map

local CHAMPS: { [string]: number } = { rue = 4, etal = 3, causerie = 2, garde = 6, cheval = 3, poule = 2, chat = 2, mouton = 2, oiseau = 3, forge = 2 }

local function lire(texte: string, hauteur: (number, number) -> number)
	Vie.noeuds, Vie.places = {}, {}
	local par: { [string]: Noeud } = {}
	local function noeud(x: number, z: number): Noeud
		local c = math.floor(x / 6 + 0.5) .. "," .. math.floor(z / 6 + 0.5)
		local deja = par[c]
		if deja then
			return deja
		end
		local n: Noeud = { p = V(x, hauteur(x, z), z), v = {} }
		par[c] = n
		table.insert(Vie.noeuds, n)
		return n
	end
	for _, ligne in string.split(texte, ";") do
		local quoi, reste = string.match(ligne, "^(%w+):(.+)$")
		local pas = quoi and CHAMPS[quoi]
		if quoi and pas and reste then
			local n: { number } = {}
			for _, x in string.split(reste, ",") do
				table.insert(n, tonumber(x) or 0)
			end
			local l: { Place } = {}
			local function place(p: Vector3, a: number, b: Vector3?)
				table.insert(l, { quoi = quoi, p = p, b = b, a = a, pris = 0, repos = 0 })
			end
			for i = 1, #n - pas + 1, pas do
				if quoi == "rue" then
					local a, b = noeud(n[i], n[i + 1]), noeud(n[i + 2], n[i + 3])
					if a ~= b and not table.find(a.v, b) then
						table.insert(a.v, b)
						table.insert(b.v, a)
					end
				elseif quoi == "garde" then
					place(V(n[i], n[i + 1], n[i + 2]), 0, V(n[i + 3], n[i + 4], n[i + 5]))
				elseif quoi == "oiseau" then
					place(V(n[i], math.max(n[i + 1], hauteur(n[i], n[i + 2])), n[i + 2]), 0)
				else
					place(V(n[i], hauteur(n[i], n[i + 1]), n[i + 1]), if pas == 3 then n[i + 2] else 0)
				end
			end
			if quoi ~= "rue" then
				Vie.places[quoi] = l
			end
		end
	end
end

-- Vrai si une map est là et que ses places sont lues.
function Vie.prete(): boolean
	local carte = Contexte.carte
	local map = if carte then workspace:FindFirstChild("Map") else nil
	if not map then
		if Vie.map then
			Vie.map = nil
			Vie.numero += 1
			Vie.noeuds, Vie.places = {}, {}
		end
		return false
	end
	if map ~= Vie.map then
		local t = map:FindFirstChild("Vie")
		if not t or not t:IsA("StringValue") then
			return false
		end
		Vie.map = map
		Vie.numero += 1
		lire(t.Value, carte.hauteur)
	end
	return true
end
function Vie.reglage(): any
	return C.Maps[Contexte.idMap] or C.Maps.essai
end

-- Les places d'une sorte à moins de `r` studs.
function Vie.autour(quoi: string, p: Vector3, r: number): { Place }
	local l: { Place } = {}
	for _, x in (Vie.places[quoi] or {}) :: { Place } do
		if (x.p - p).Magnitude < r then
			table.insert(l, x)
		end
	end
	return l
end

-- Autres choses dont on s'enfuit : la foudre d'une transformation, une explosion.
Vie.menaces = {} :: { [any]: { pos: Vector3, taille: number } }
-- Le titan le plus dangereux pour quelqu'un à cet endroit, et sa distance (comptée depuis son corps).
function Vie.danger(p: Vector3): (any, number)
	if Brulure.part(p.X, p.Z) then
		return { pos = Brulure.centre, taille = 0 }, 0 -- plus personne là où l'explosion a tout brûlé
	end
	local lui: any, d = nil, math.huge
	for _, t in RenduTitans.liste do
		if not t.mort then
			local e = (t.pos - p).Magnitude - t.taille * 0.4
			if e < d then
				lui, d = t, e
			end
		end
	end
	for _, t in Vie.menaces do
		local e = (t.pos - p).Magnitude - t.taille * 0.4
		if e < d then
			lui, d = t, e
		end
	end
	return lui, d
end

local filtre = RaycastParams.new()
filtre.FilterType = Enum.RaycastFilterType.Include
filtre.IgnoreWater = true
local numeroFiltre = -1
-- Le sol sous les pieds de quelqu'un, ponts et escaliers compris.
function Vie.sol(x: number, y: number, z: number): number
	if numeroFiltre ~= Vie.numero and Vie.map then
		numeroFiltre = Vie.numero
		filtre.FilterDescendantsInstances = { Vie.map, workspace.Terrain }
	end
	local r = workspace:Raycast(V(x, y + 5, z), V(0, -16, 0), filtre)
	return if r then r.Position.Y elseif Contexte.carte then Contexte.carte.hauteur(x, z) else y
end

return Vie
