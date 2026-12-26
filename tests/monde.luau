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
	if Monde.apercu then Monde.ranger("assets/apercu/", dossier("SonsApercu", SS), 180000) end
	-- Le sol des alentours est long à calculer : seuls les essais qui le regardent le demandent (Monde.solAutour).
	Faux.requerir(Monde.serveur.Carte, "serveur").solAutour = Monde.solAutour == true
	if not Faux.edition then Monde.demarrer() end
end
function Monde.demarrer()
	Faux.lancerScripts(Monde.serveur, "Script", "serveur")
	Faux.avancer(0.2)
end
-- Le jeu côté joueur, avec les vrais modèles si « integres » est vrai.
local function ranger(dossier, vers, taille)
	local fs = require("@lune/fs")
	for _, n in fs.readDir(dossier) do
		local x = Faux.nouvelle("Folder", vers); x.__nom = string.gsub(n, "%.txt$", "")
		local t = fs.readFile(dossier .. n)
		x:SetAttribute("Morceaux", math.ceil(#t / taille))
		for i = 1, math.ceil(#t / taille) do
			local m = Faux.nouvelle("ModuleScript", x); m.__nom = "P" .. i
			rawset(m, "__source", 'return "' .. string.sub(t, (i - 1) * taille + 1, i * taille) .. '"')
		end
	end
end
Monde.ranger = ranger
-- Comme dans le fichier ouvert dans Studio, essai arrêté.
function Monde.edition()
	local function dossier(n, p, c) local d = Faux.nouvelle(c or "Folder", p); d.__nom = n; return d end
	local SP = J:GetService("StarterPlayer")
	local SPS = SP:FindFirstChild("StarterPlayerScripts") or dossier("StarterPlayerScripts", SP)
	Faux.dossier("src/client", dossier("Vertige", SPS))
	ranger("assets/integres/", dossier("Integres", Monde.modeles), 180000)
	local i = dossier("INSTALLER", J:GetService("ServerStorage"), "ModuleScript")
	rawset(i, "__source", require("@lune/fs").readFile("src/installeur.luau"))
	ranger("assets/reserve/", dossier("Textures", i), 180000)
	return i
end
function Monde.client(j, integres)
	local cote = j.__p.__cote
	local d = Faux.nouvelle("Folder", j:FindFirstChild("PlayerScripts")); d.__nom = "Vertige"
	Faux.dossier("src/client", d)
	if integres and not Monde.modeles:FindFirstChild("Integres") then
		local I = Faux.nouvelle("Folder", Monde.modeles); I.__nom = "Integres"
		ranger("assets/integres/", I, 180000)
	end
	Faux.lancerScripts(d, "LocalScript", cote)
	return d
end
function Monde.module(nom) -- "Titans" -> module du serveur
	return Faux.requerir(Monde.serveur[nom], "serveur")
end
function Monde.config(nom) return Faux.requerir(Monde.partage.Config[nom], "serveur") end
function Monde.commun(nom) return Faux.requerir(Monde.partage.Commun[nom], "serveur") end
return Monde
