--!nocheck
-- Essai de l'installation en une ligne : dans Studio, essai arrêté, puis partie lancée alors que Roblox refuse la reconstruction.
local Monde = require("./monde")
local Faux = Monde.Faux
local process, fs = require("@lune/process"), require("@lune/fs")
local sorte = process.args[1] or "complet" -- "complet", "ancien" (vieux Studio), "sansos" (squelette perdu)
local bons, faux = 0, 0
local function ok(nom, c, d) if c then bons += 1 else faux += 1 end print((if c then "  ok   " else "  RATÉ ") .. nom .. (if d ~= nil then "  " .. tostring(d) else "")) end
local T0 = os.clock()
Faux.edition = true
Monde.monter({ "Essai" })
local boite = Monde.edition()
local lancer = Faux.requerir(boite, "serveur")
local fini
local function installer()
	fini = false
	Faux.env.task.spawn(function() lancer(); fini = true end)
	local t = Faux.temps
	while not fini and Faux.temps - t < 1500 do Faux.avancer(0.5) end
end
local dossier = Monde.modeles
Faux.ancien = sorte == "ancien"
Faux.sansOs = sorte == "sansos"
if sorte == "complet" then
	-- Une limite par minute, une coupure, puis une vraie panne : la deuxième tentative finit le travail.
	Faux.panne = function(nom, n)
		if n == 7 then return { Code = "RateLimited", Message = "limite", RetryAfter = 20 } end
		if n == 12 then return { Code = "UploadFailed", Message = "coupure", Retryable = true } end
		if n >= 20 and n <= 22 then return { Code = "UploadFailed", Message = "panne", Retryable = false } end
	end
	Faux.refus = true; installer(); Faux.refus = false
	ok("refus de Roblox : rien n'est envoyé", fini and #Faux.compte == 0)
end
installer()
if sorte == "complet" then
	ok("première tentative : incomplète, mais elle s'arrête proprement", fini and dossier:FindFirstChild("Integres") ~= nil)
	installer()
end
local nDecor = 0
for _, f in Faux.requerir(Monde.partage.Commun.PiecesDecor, "serveur") do nDecor += #f.couches + (if f.loin then 1 else 0) + (if f.braise then 1 else 0) end
for _, couches in Faux.requerir(Monde.partage.Commun.PiecesTitans, "serveur").Alentours do nDecor += #couches end
-- Formes et morceaux des skins ; puis 6 sérums, 11 titans et leurs images, 10 peaux, les images des menus, 9 habitants, 66 fichiers d'ennemis.
local PT = Faux.requerir(Monde.partage.Commun.PiecesTitans, "serveur")
local nFormes = #PT.Formes
for _, x in PT.Parures do for k in x do if k ~= "reflet" then nFormes += 1 end end end
local nImages = 0
for _, f in require("@lune/fs").readDir("assets/integres") do if string.sub(f, 1, 6) == "image_" then nImages += 1 end end
local vus, doubles = {}, 0
for _, x in Faux.compte do if vus[x.nom] then doubles += 1 end; vus[x.nom] = true end
ok("rien envoyé deux fois", doubles == 0, doubles)
if sorte == "sansos" then
	ok("squelette perdu : le titan n'est pas remplacé par un modèle raide", dossier:FindFirstChild("assaillant") == nil and dossier:FindFirstChild("Integres") ~= nil)
else
	ok("tout est enregistré", #Faux.compte == nFormes + 6 * 5 + 11 + 41 + 10 + nImages + 9 + 58 + 8 + nDecor, `{#Faux.compte} ({nDecor} de décor)`)
	for _, id in { "assaillant", "feminin", "cuirasse", "colossal", "bestial", "marteau" } do
		local m = dossier:FindFirstChild(id)
		local a = m and m.PrimaryPart:FindFirstChildOfClass("SurfaceAppearance")
		local n = 0; for _ in if a then a.__p.__cartes else {} do n += 1 end
		ok(id .. " : modèle, squelette et textures", m and m:FindFirstChild("tete", true) ~= nil and n == (if id == "colossal" then 1 else 4), n .. " textures")
	end
	local lourd = 0
	for _, x in dossier.Integres:GetChildren() do if string.sub(x.Name, 1, 8) ~= "paysage_" then lourd += 1 end end
	ok("copies de secours hors de ce que les joueurs téléchargent (seuls les paysages calculés restent)", lourd == 0 and Faux.jeu:GetService("ServerStorage"):FindFirstChild("Reserve") ~= nil)
	if process.args[2] then -- les images telles qu'envoyées, pour les comparer aux textures d'origine
		for _, x in Faux.compte do if x.px then
			local morceaux = {}
			for y = 0, 4095 do if x.px[y] then table.insert(morceaux, buffer.tostring(x.px[y])) end end
			fs.writeFile(process.args[2] .. "/" .. string.gsub(x.nom, "^VERTIGE ", "") .. ".rgba", table.concat(morceaux))
		end end
	end
	-- Même chose que chez le joueur : partie lancée, Roblox refuse toujours la reconstruction.
	Faux.edition, Faux.refus = false, true
	Monde.demarrer()
	local a = Faux.arriver("Alba", 1)
	local dos = Monde.client(a, false)
	Faux.avancer(6)
	local Modeles = Faux.requerir(dos.Modeles, "joueur1")
	for _, id in { "assaillant", "feminin", "cuirasse", "colossal", "bestial", "marteau" } do ok("en jeu : " .. id, Modeles.source(id) == "importé", Modeles.source(id)) end
	do
		local PT = Faux.requerir(dos.Pieces, "joueur1"); local c = Faux.cote; Faux.cote = "joueur1"
		local n = 0
		for _, nom in PT.Formes do local x = PT.creer(nom, require("@lune/roblox").Color3.new(1, 1, 1)); if x and x.taille.Magnitude > 0.01 then n += 1 end end
		for _, nom in PT.Peaux do if PT.peau(nom) then n += 1 end end
		ok("en jeu : os, armes et peaux", n == #PT.Formes + #PT.Peaux, n); Faux.cote = c
	end
	ok("en jeu : aucun avis", a.PlayerGui.Avis.Enabled == false)
	local c = Faux.cote; Faux.cote = "joueur1"
	for _, id in { "assaillant", "feminin", "cuirasse", "colossal", "bestial", "marteau" } do local p = Modeles.serum(id, 3); ok("en jeu : sérum " .. id, p.ClassName == "MeshPart" and math.abs(math.max(p.Size.X, p.Size.Y, p.Size.Z) - 3) < 0.01) end
	local im = 0
	for _, d in a.PlayerGui:GetDescendants() do if d:IsA("ImageLabel") and d:GetAttribute("Image") == "logo" and d.ImageTransparency == 0 then im += 1 end end
	ok("en jeu : le logo s'affiche sans permission", im == 1, im)
	Faux.cote = c
end
print(string.format("temps de calcul : %.1f s", os.clock() - T0))
local e = Faux.bilan()
print(string.format("%d réussis, %d ratés, %d erreurs", bons, faux, e))
process.exit(if faux + e > 0 then 1 else 0)
