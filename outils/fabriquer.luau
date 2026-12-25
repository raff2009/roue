--!nocheck
-- Fabrique VERTIGE.rbxl : assemble les scripts (Rojo) et range les maps dans le fichier de jeu.
-- Utilisation : lune run outils/fabriquer <rojo> [dossier d'aperçu]
local fs, process, serde = require("@lune/fs"), require("@lune/process"), require("@lune/serde")
local roblox = require("@lune/roblox")
local Charge = require("../tests/charge")
local E = Charge.env
local rojo = process.args[1] or "rojo"
local apercu = process.args[2]
if not apercu then
	local r = process.exec(rojo, { "build", "default.project.json", "-o", "_base.rbxl" })
	if not r.ok then error(r.stderr) end
end
local Kit = Charge.module("Maps/Kit")
local Palettes, PiecesDecor = Charge.module("Commun/Palettes"), Charge.module("Commun/PiecesDecor")
local jeu = if apercu then nil else roblox.deserializePlace(fs.readFile("_base.rbxl"))
for _, nom in { "Rempart", "Foret", "Quartiers", "VilleHaute", "Chateau", "Essai" } do
	local Map = Charge.module("Maps/" .. nom)
	local modele = Map.construire(Kit)
	local n = 0
	local pieces = {}
	local details, tons, rang = {}, {}, {}
	if apercu then
		for _, d in modele:GetDescendants() do
			local D = d:GetAttribute("D")
			if D then
				local t = d:GetAttribute("T") or 1
				local s = d:GetAttribute("S")
				local fiche = PiecesDecor[D]
				local cle = D .. "|" .. t
				if not tons[cle] then
					local x = {}
					for _, q in fiche.couches do local c = Palettes.ton(fiche, q, t, Map.mur); x[q] = { c.R, c.G, c.B } end
					if fiche.touffes then local c = Palettes.ton(fiche, "feuilles", t, Map.mur); x.feuillage = { c.R, c.G, c.B } end
					tons[cle] = x
				end
				table.insert(details, { d = D, t = t, c = { (d:GetAttribute("C") :: any):GetComponents() }, e = d:GetAttribute("E") or 1, s = if s then { s.X, s.Y, s.Z } else nil, n = d:GetAttribute("N") })
				rang[d] = #details
			end
		end
	end
	for _, d in modele:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
			if apercu then
				local forme = "bloc"
				local t, cf = d.Size, d.CFrame
				if d.ClassName == "WedgePart" then forme = "coin"
				elseif d.ClassName == "CornerWedgePart" then forme = "cornier"
				elseif d:FindFirstChildOfClass("SpecialMesh") then forme = "boule"
				elseif pcall(function() return d.Shape end) and d.Shape == E.Enum.PartType.Cylinder then
					forme = "cyl"; cf = cf * E.CFrame.Angles(0, 0, math.rad(-90)); t = E.Vector3.new(t.Y, t.X, t.Z)
				end
				table.insert(pieces, { f = forme, t = { t.X, t.Y, t.Z }, c = { cf:GetComponents() }, k = { d.Color.R, d.Color.G, d.Color.B }, m = d.Material.Name, a = d.Transparency, l = if d.Name == "Loin" then rang[d.Parent] else nil })
			end
		end
	end
	print(string.format("%-12s %5d pièces", nom, n))
	if apercu then
		for _, e in Map.eau do
			table.insert(pieces, { f = "bloc", t = { e.t.X, e.t.Y, e.t.Z }, c = { e.cf:GetComponents() }, k = { 0.2, 0.46, 0.52 }, m = "Water", a = 0.25 })
		end
		local sol
		if Map.terrain then
			local pas = 8
			local N = math.floor(Map.taille / pas) + 1
			local hs, ks = {}, {}
			local T = { Grass = { 0.44, 0.5, 0.24 }, LeafyGrass = { 0.36, 0.44, 0.2 }, Rock = { 0.5, 0.46, 0.42 }, Ground = { 0.52, 0.42, 0.3 }, Mud = { 0.36, 0.28, 0.2 }, Sand = { 0.76, 0.66, 0.48 }, Cobblestone = { 0.6, 0.55, 0.48 }, Pavement = { 0.68, 0.65, 0.6 }, Limestone = { 0.7, 0.66, 0.56 } }
			for j = 0, N - 1 do for i = 0, N - 1 do
				local x, z = (i - (N - 1) / 2) * pas, (j - (N - 1) / 2) * pas
				local y = Map.hauteur(x, z)
				table.insert(hs, math.floor(y * 100) / 100)
				local pente = math.max(math.abs(Map.hauteur(x + 4, z) - y), math.abs(Map.hauteur(x, z + 4) - y)) / 4
				local m = Map.matiere(x, z, pente).Name
				local q = Map.couleurs and Map.couleurs[m]
				for _, c in if q then { q.R, q.G, q.B } else T[m] do table.insert(ks, math.floor(c * 1000) / 1000) end
			end end
			sol = { n = N, pas = pas, h = hs, k = ks }
		end
		fs.writeFile(apercu .. "/map_" .. nom .. ".json", serde.encode("json", { pieces = pieces, sol = sol, details = details, tons = tons }))
	else
		modele.Parent = jeu:GetService("ServerStorage").Maps
	end
end
if not apercu then
	-- Les modèles et images fournis, déjà réduits : rangés en morceaux de texte que le jeu relit au démarrage.
	local base = jeu:GetService("ReplicatedStorage").Modeles
	local integres = roblox.Instance.new("Folder"); integres.Name = "Integres"; integres.Parent = base
	local octets = 0
	local textures = roblox.Instance.new("Folder"); textures.Name = "Textures"; textures.Parent = jeu:GetService("ServerStorage").INSTALLER
	local apercuSons = roblox.Instance.new("Folder"); apercuSons.Name = "SonsApercu"; apercuSons.Parent = jeu:GetService("ServerStorage")
	for nom, fichier in { LISEZ_MOI = "GUIDE", LISEZ_ANIMATIONS = "ANIMATIONS", LISEZ_SONS = "SONS", LISEZ_MODELES = "MODELES" } do
		local guide = roblox.Instance.new("ModuleScript"); guide.Name = nom
		guide.Source = "--[==[\n" .. fs.readFile("docs/" .. fichier .. ".md") .. "\n]==]\nreturn nil\n"; guide.Parent = jeu:GetService("ServerStorage")
	end
	for _, lieu in { { "assets/integres/", integres }, { "assets/reserve/", textures }, { "assets/apercu/", apercuSons } } do for _, f in fs.readDir(lieu[1]) do
		local nom = string.match(f, "^(.+)%.txt$")
		if not nom then continue end
		local texte = fs.readFile(lieu[1] .. f)
		texte = string.gsub(texte, "%s+$", "")
		octets += #texte
		local d = roblox.Instance.new("Folder"); d.Name = nom; d.Parent = lieu[2]
		d:SetAttribute("Morceaux", math.ceil(#texte / 180000))
		for i = 1, math.ceil(#texte / 180000) do
			local m = roblox.Instance.new("ModuleScript"); m.Name = "P" .. i
			m.Source = 'return "' .. string.sub(texte, (i - 1) * 180000 + 1, i * 180000) .. '"'
			m.Parent = d
		end
	end end
	print(string.format("modèles, images et sons : %.1f Mo", octets / 1e6))
	fs.writeFile("VERTIGE.rbxl", roblox.serializePlace(jeu))
	fs.removeFile("_base.rbxl")
	print("VERTIGE.rbxl écrit")
end
