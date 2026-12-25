--!strict
-- Les skins de titan : quand un joueur en porte un, son titan prend un autre modèle 3D, avec les mêmes gestes et la même force.
-- Le skin est connu de tous par un attribut que le serveur pose sur le joueur (« Skin_assaillant », « Skin_colossal »…).
-- Si le modèle du skin n'est pas prêt, le joueur garde son titan normal : jamais d'écran vide, jamais d'attente.
local Players = game:GetService("Players")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Butin = require(Vertige.Config.Boutique)
local Formes = require(Vertige.Config.Formes)
local Rigs = require(Vertige.Commun.Rigs) :: any
local Modeles = require(script.Parent.Modeles)
local Skins = {}

local function duSkin(joueur: Player?, titan: string): string?
	local id = joueur and joueur:GetAttribute("Skin_" .. titan)
	local o = if type(id) == "string" then Butin.Objets[id] else nil
	return if o then o.modele else nil
end

-- Prépare un modèle de skin. Peut attendre. Un modèle ajouté à la main n'a pas de mesures : il prend celles du titan normal.
function Skins.preparer(modele: string, titan: string?)
	if not Rigs[modele] then
		Rigs[modele] = Rigs[Formes.Formes[titan or "assaillant"].modele]
	end
	Modeles.preparer(modele)
end

-- Le modèle à montrer pour ce titan, puis le style de ses gestes (toujours celui du titan).
function Skins.modele(joueur: Player?, titan: string): (string, string)
	local normal = Formes.Formes[titan].modele
	local m = duSkin(joueur, titan)
	if m and Modeles.pret(m) and Modeles.source(m) ~= "manquant" then
		return m, normal
	end
	return normal, normal
end

-- Dès qu'un joueur porte un skin, on prépare son modèle, un à la fois.
local vus: { [string]: boolean } = {}
local file: { { any } } = {}
local travaille = false
local function prevoir(j: Player)
	for titan in Formes.Formes do
		local m = duSkin(j, titan)
		if m and not vus[m] then
			vus[m] = true
			table.insert(file, { m, titan })
		end
	end
	if travaille then
		return
	end
	travaille = true
	task.spawn(function()
		while #file > 0 do
			local x = table.remove(file, 1) :: { any }
			Skins.preparer(x[1], x[2])
			task.wait(0.2)
		end
		travaille = false
	end)
end
function Skins.demarrer()
	local function suivre(j: Player)
		j.AttributeChanged:Connect(function(nom: string)
			if string.sub(nom, 1, 5) == "Skin_" then
				prevoir(j)
			end
		end)
		prevoir(j)
	end
	Players.PlayerAdded:Connect(suivre)
	for _, j in Players:GetPlayers() do
		suivre(j)
	end
end

return Skins
