--!nocheck
-- Monte tout le jeu dans le faux Roblox : scripts, maps, serveur.
local Faux = require("./faux")
local Monde = { Faux = Faux }
local J = Faux.jeu
function Monde.monter(maps, client)
	local RS, SSS, SS = J:GetService("ReplicatedStorage"), J:GetService("ServerScriptService"), J:GetService("ServerStorage")
	local function dossier(n, p) local d = Faux.nouvelle("Folder", p); d.__nom = n; return d end
	Monde.partage = dossier("Vertige", RS)
	Faux.dossier("src/partage", Monde.partage)
	Monde.modeles = dossier("Modeles", RS)
	Monde.serveur = dossier("Vertige", SSS)
	Faux.dossier("src/serveur", Monde.serveur)
	local M = dossier("Maps", SS)
	local Kit = Faux.requerir(Monde.partage.Maps.Kit, "serveur")
	for _, n in maps do
		local map = Faux.requerir(Monde.partage.Maps[n], "serveur")
		local m = map.construire(Kit)
		m.Parent = M
	end
	Faux.lancerScripts(Monde.serveur, "Script", "serveur")
	Faux.avancer(0.2)
end
function Monde.module(nom) -- "Titans" -> module du serveur
	return Faux.requerir(Monde.serveur[nom], "serveur")
end
function Monde.config(nom) return Faux.requerir(Monde.partage.Config[nom], "serveur") end
return Monde
