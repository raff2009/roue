--!strict
-- Range tout seul les modèles que tu importes dans Studio (File > Import) : tu peux les laisser là où Studio les pose.
-- Titans : reconnus à leur nom de fichier, sinon à la forme de leur squelette. Sérums : « serum_ » suivi du nom.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local SoundService = game:GetService("SoundService")
local Vertige = ReplicatedStorage:WaitForChild("Vertige")
local Rigs = require(Vertige.Commun.Rigs) :: any
local Imports = {}
local TITANS = require(Vertige.Config.Titans).Fournis
local CS = require(Vertige.Config.Sons)
local SERUMS = { { "assaillant", "assaillant" }, { "femini", "feminin" }, { "femal", "feminin" }, { "cuirasse", "cuirasse" }, { "colos", "colossal" }, { "bestial", "bestial" }, { "marteau", "marteau" } }
local MESURES = { { "bassin", "buste" }, { "epauleG", "epauleD" }, { "epauleD", "coudeD" }, { "coudeD", "poignetD" }, { "hancheD", "genouD" }, { "genouD", "chevilleD" } }

local function simple(nom: string): string
	local t = string.lower(nom)
	for _, x in { { "é", "e" }, { "É", "e" }, { "è", "e" } } do
		t = string.gsub(t, x[1], x[2])
	end
	return t
end
local function os_(m: Instance, nom: string): Bone?
	local b = m:FindFirstChild(nom, true)
	return if b and b:IsA("Bone") then b else nil
end

-- Compare les longueurs du squelette à celles des titans fournis.
local function parForme(m: Instance): string?
	local tete, bassin = os_(m, "tete"), os_(m, "bassin")
	if not tete or not bassin then
		return nil
	end
	local unite = (tete.WorldPosition - bassin.WorldPosition).Magnitude
	local mieux, ecart = nil :: string?, math.huge
	for _, id in TITANS do
		local r = Rigs[id].repos
		local u, e = (r.tete - r.bassin).Magnitude, 0
		for _, paire in MESURES do
			local a, b = os_(m, paire[1]), os_(m, paire[2])
			if not a or not b then
				return nil
			end
			e += math.abs((a.WorldPosition - b.WorldPosition).Magnitude / math.max(unite, 1e-3) - (r[paire[1]] - r[paire[2]]).Magnitude / u)
		end
		if e < ecart then
			mieux, ecart = id, e
		end
	end
	return mieux
end

local function reconnaitre(x: Instance): string?
	if not (x:IsA("Model") or x:IsA("MeshPart")) then
		return nil
	end
	local nom = simple(x.Name)
	if string.find(nom, "serum") then
		for _, s in SERUMS do
			if string.find(nom, s[1]) and (x:IsA("MeshPart") or x:FindFirstChildWhichIsA("MeshPart", true)) then
				return "serum_" .. s[2]
			end
		end
		return nil
	end
	if not x:IsA("Model") or not os_(x, "bassin") then
		return nil
	end
	for id in Rigs do
		if string.sub(id, 1, 7) ~= "ennemi_" and string.find(nom, id) then
			return id
		end
	end
	return parForme(x)
end

-- Un son importé puis posé dans le jeu (Workspace, SoundService ou ReplicatedStorage) est reconnu à son nom :
-- un des 5 grands fichiers (« titans », « equipement »…), ou un son de la liste (« voix_assaillant », ou « cri-assaillant »).
local SURNOMS = { cri_assaillant = "voix_assaillant", cri_titan_assaillant = "voix_assaillant" }
local function rangerSons()
	local sons = ReplicatedStorage:FindFirstChild("Sons")
	for _, lieu in { workspace, SoundService, ReplicatedStorage } :: { Instance } do
		for _, x: any in lieu:GetChildren() do
			if x:IsA("Sound") or x:IsA("AudioPlayer") then
				local nom: string = string.gsub(string.gsub(simple(x.Name), "%.%w+$", ""), "[%s%-]+", "_")
				nom = SURNOMS[nom] or nom
				if CS.Planches[nom] then
					ReplicatedStorage:SetAttribute("Planche_" .. nom, if x:IsA("Sound") then x.SoundId else tostring(x.Asset))
					x.Parent = nil
				elseif CS.Liste[nom] then
					if not sons then
						sons = Instance.new("Folder")
						sons.Name = "Sons"
						sons.Parent = ReplicatedStorage
					end
					x.Name = nom
					x.Parent = sons
				end
			end
		end
	end
end

function Imports.ranger(): number
	rangerSons()
	local dossier = ReplicatedStorage:WaitForChild("Modeles")
	local n = 0
	for _, x in workspace:GetChildren() do
		-- Un titan importé sans squelette ne peut pas bouger : on le cache et l'accueil l'explique.
		if x:IsA("Model") and string.find(simple(x.Name), "titan") and not os_(x, "bassin") and x:FindFirstChildWhichIsA("MeshPart", true) then
			x.Parent = nil
			dossier:SetAttribute("SansOs", true)
		end
	end
	for _, lieu in { dossier, workspace, ReplicatedStorage, ServerStorage } :: { Instance } do
		for _, x in lieu:GetChildren() do
			local id = reconnaitre(x)
			if id then
				local deja = dossier:FindFirstChild(id)
				if deja and deja ~= x then
					x.Parent = nil -- un double : la partie garde le premier
				else
					x.Name = id
					x.Parent = dossier
					n += 1
				end
			end
		end
	end
	dossier:SetAttribute("Pret", true)
	return n
end

return Imports
