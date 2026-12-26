--!strict
-- Les skins de titan : quand un joueur en porte un, son titan prend un autre modèle 3D, avec les mêmes gestes et la même force.
-- Le skin est connu de tous par un attribut que le serveur pose sur le joueur (« Skin_assaillant », « Skin_colossal »…).
-- Le modèle du skin se charge pendant l'éclair de la transformation ; s'il ne peut pas se charger, le joueur garde son titan normal.
local Players = game:GetService("Players")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Butin = require(Vertige.Config.Boutique)
local Formes = require(Vertige.Config.Formes)
local Rigs = require(Vertige.Commun.Rigs) :: any
local Contexte = require(script.Parent.Contexte)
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
	if m and Modeles.source(m) ~= "manquant" then
		if not Rigs[m] then
			Rigs[m] = Rigs[normal]
		end
		return m, normal
	end
	return normal, normal
end

-- Dès que je mets un skin, son modèle se prépare. Ceux des autres joueurs se chargent quand ils se transforment.
function Skins.demarrer()
	local j = Players.LocalPlayer
	local function prevoir()
		for titan in Formes.Formes do
			local m = duSkin(j, titan)
			if m and Contexte.profil and Contexte.profil.serum == titan then
				task.spawn(Skins.preparer, m, titan)
			end
		end
	end
	j.AttributeChanged:Connect(function(nom: string)
		if string.sub(nom, 1, 5) == "Skin_" then
			prevoir()
		end
	end)
end

return Skins
