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
	dossier("Sons", RS)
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
-- Le jeu côté joueur, avec les vrais modèles si « integres » est vrai.
function Monde.client(j, integres)
	local cote = j.__p.__cote
	local d = Faux.nouvelle("Folder", j:FindFirstChild("PlayerScripts")); d.__nom = "Vertige"
	Faux.dossier("src/client", d)
	if integres and not Monde.modeles:FindFirstChild("Integres") then
		local fs = require("@lune/fs")
		local I = Faux.nouvelle("Folder", Monde.modeles); I.__nom = "Integres"
		for _, n in fs.readDir("assets/integres") do
			local x = Faux.nouvelle("Folder", I); x.__nom = string.gsub(n, "%.txt$", "")
			local t = fs.readFile("assets/integres/" .. n)
			for i = 1, math.ceil(#t / 190000) do
				local m = Faux.nouvelle("ModuleScript", x); m.__nom = "P" .. i
				rawset(m, "__source", 'return "' .. string.sub(t, (i - 1) * 190000 + 1, i * 190000) .. '"')
			end
		end
	end
	Faux.lancerScripts(d, "LocalScript", cote)
	return d
end
function Monde.module(nom) -- "Titans" -> module du serveur
	return Faux.requerir(Monde.serveur[nom], "serveur")
end
function Monde.config(nom) return Faux.requerir(Monde.partage.Config[nom], "serveur") end
return Monde
