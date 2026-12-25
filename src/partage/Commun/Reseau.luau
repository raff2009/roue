--!strict
-- Tous les messages entre le serveur et les joueurs, au même endroit.
-- Le serveur crée les messages au démarrage, le client les attend.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Reseau = {}

local FIABLES = {
	"Profil", -- serveur -> joueur : or, niveau, objets, sérums
	"Demande", -- joueur -> serveur : menus, groupes, inventaire, options
	"Groupe", -- serveur -> joueur : son groupe et les groupes ouverts
	"Partie", -- serveur -> joueurs : début, objectif, vagues, boss, fin
	"Titan", -- serveur -> joueurs : naissance, geste, mort d'un titan
	"Action", -- joueur -> serveur : coups, recharge, sérum, pouvoirs
	"Combat", -- serveur -> joueur : résultat d'un coup, dégâts reçus, prise
	"Cable", -- joueur -> serveur -> autres joueurs : câbles visibles
	"Forme", -- serveur -> joueurs : transformation, coups et pouvoirs d'un joueur titan
	"Magasin", -- serveur -> joueur : achat fait, refus, argent qui manque, récompense prise
	"Reglage", -- panneau de réglage, dans Studio seulement
}
local RAPIDES = { "Etat" } -- serveur -> joueurs : positions des titans, sans garantie d'arrivée

local dossier: Folder
if RunService:IsServer() then
	dossier = Instance.new("Folder")
	dossier.Name = "Messages"
	for _, nom in FIABLES do
		local e = Instance.new("RemoteEvent")
		e.Name = nom
		e.Parent = dossier
	end
	for _, nom in RAPIDES do
		local e = Instance.new("UnreliableRemoteEvent")
		e.Name = nom
		e.Parent = dossier
	end
	dossier.Parent = ReplicatedStorage
else
	dossier = ReplicatedStorage:WaitForChild("Messages") :: Folder
end

local function fiable(nom: string): RemoteEvent
	return dossier:WaitForChild(nom) :: RemoteEvent
end
Reseau.Profil = fiable("Profil")
Reseau.Demande = fiable("Demande")
Reseau.Groupe = fiable("Groupe")
Reseau.Partie = fiable("Partie")
Reseau.Titan = fiable("Titan")
Reseau.Action = fiable("Action")
Reseau.Combat = fiable("Combat")
Reseau.Cable = fiable("Cable")
Reseau.Forme = fiable("Forme")
Reseau.Magasin = fiable("Magasin")
Reseau.Reglage = fiable("Reglage")
Reseau.Etat = dossier:WaitForChild("Etat") :: UnreliableRemoteEvent

return Reseau
