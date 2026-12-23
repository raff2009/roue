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
local jeu = if apercu then nil else roblox.deserializePlace(fs.readFile("_base.rbxl"))
for _, nom in { "Rempart", "Foret", "Quartiers", "VilleHaute", "Chateau", "Essai" } do
	local Map = Charge.module("Maps/" .. nom)
	local modele = Map.construire(Kit)
	local n = 0
	local pieces = {}
	for _, d in modele:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
			if apercu then
				local forme = "bloc"
				local t, cf = d.Size, d.CFrame
				if d.ClassName == "WedgePart" then forme = "coin"
				elseif d:FindFirstChildOfClass("SpecialMesh") then forme = "boule"
				elseif pcall(function() return d.Shape end) and d.Shape == E.Enum.PartType.Cylinder then
					forme = "cyl"; cf = cf * E.CFrame.Angles(0, 0, math.rad(-90)); t = E.Vector3.new(t.Y, t.X, t.Z)
				end
				table.insert(pieces, { f = forme, t = { t.X, t.Y, t.Z }, c = { cf:GetComponents() }, k = { d.Color.R, d.Color.G, d.Color.B }, m = d.Material.Name, a = d.Transparency })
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
			local N, pas = 211, 8
			local hs, ks = {}, {}
			local T = { Grass = { 0.5, 0.52, 0.24 }, LeafyGrass = { 0.36, 0.44, 0.2 }, Rock = { 0.5, 0.46, 0.42 }, Ground = { 0.6, 0.48, 0.34 }, Pebble = { 0.5, 0.48, 0.44 }, Sand = { 0.76, 0.66, 0.48 }, Cobblestone = { 0.6, 0.55, 0.48 }, Pavement = { 0.68, 0.65, 0.6 } }
			for j = 0, N - 1 do for i = 0, N - 1 do
				local x, z = (i - (N - 1) / 2) * pas, (j - (N - 1) / 2) * pas
				local y = Map.hauteur(x, z)
				table.insert(hs, y)
				local pente = math.max(math.abs(Map.hauteur(x + 4, z) - y), math.abs(Map.hauteur(x, z + 4) - y)) / 4
				for _, c in T[Map.matiere(x, z, pente).Name] do table.insert(ks, c) end
			end end
			sol = { n = N, pas = pas, h = hs, k = ks }
		end
		fs.writeFile(apercu .. "/map_" .. nom .. ".json", serde.encode("json", { pieces = pieces, sol = sol }))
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
	local guide = roblox.Instance.new("ModuleScript"); guide.Name = "LISEZ_MOI"
	guide.Source = "--[==[\n" .. fs.readFile("docs/GUIDE.md") .. "\n]==]\nreturn nil\n"; guide.Parent = jeu:GetService("ServerStorage")
	for _, lieu in { { "assets/integres/", integres }, { "assets/reserve/", textures } } do for _, f in fs.readDir(lieu[1]) do
		local nom = string.match(f, "^(.+)%.txt$")
		if not nom then continue end
		local texte = fs.readFile(lieu[1] .. f)
		texte = string.gsub(texte, "%s+$", "")
		octets += #texte
		local d = roblox.Instance.new("Folder"); d.Name = nom; d.Parent = lieu[2]
		for i = 1, math.ceil(#texte / 180000) do
			local m = roblox.Instance.new("ModuleScript"); m.Name = "P" .. i
			m.Source = 'return "' .. string.sub(texte, (i - 1) * 180000 + 1, i * 180000) .. '"'
			m.Parent = d
		end
	end end
	print(string.format("modèles et images : %.1f Mo", octets / 1e6))
	fs.writeFile("VERTIGE.rbxl", roblox.serializePlace(jeu))
	fs.removeFile("_base.rbxl")
	print("VERTIGE.rbxl écrit")
end
