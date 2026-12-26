--!nocheck
-- Joue une vraie scène du jeu dans le faux Roblox et l'écrit image par image, pour la regarder hors de Studio.
-- lune run tests/scene <scène> <fichier.json> ; voir en bas pour les scènes.
local Monde = require("./monde")
local Faux = Monde.Faux
local roblox, fs, serde, process = require("@lune/roblox"), require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local V3, CF, V2, E = roblox.Vector3, Faux.env.CFrame, roblox.Vector2, roblox.Enum
local mots = string.split(process.args[1], ":")
local sortie = process.args[2]
local carte = process.args[3] or "Essai"
Monde.monter({ if mots[1] == "camouflages" then "Essai" else carte })
local a = Faux.arriver("Alba", 1)
local dos = Monde.client(a, true)
local function M(n) return Faux.requerir(if string.find(n, "/") then dos[string.split(n, "/")[1]][string.split(n, "/")[2]] else dos[n], "joueur1") end
Faux.avancer(1)
local X = { carte = carte, Faux = Faux, M = M, Monde = Monde, a = a, V3 = V3, CF = CF, V2 = V2, mots = mots, W = Faux.workspace }
X.Contexte, X.Camera, X.Rendu, X.Vol = M("Contexte"), M("Camera"), M("RenduTitans"), M("Vol")
X.Etat, X.Titans, X.Partie, X.Donnees = Monde.module("Etat"), Monde.module("Titans"), Monde.module("Partie"), Monde.module("Donnees")
function X.demande(...) local x = table.pack(...); local c = Faux.cote; Faux.cote = "joueur1"; Faux.jeu:GetService("ReplicatedStorage").Messages.Demande:FireServer(table.unpack(x, 1, x.n)); Faux.cote = c end
function X.presser(t, d) Faux.touche(t, true); Faux.avancer(d or 0.05); Faux.touche(t, false) end
local W = Faux.workspace
do -- les seringues gardent leur nom, pour être dessinées avec leur vraie forme
	local Mo = M("Modeles")
	local vrai = Mo.serum
	Mo.serum = function(id, l) local p = vrai(id, l); p:SetAttribute("Forme", "serum_" .. id); return p end
end
local nomPeau = {}
do
	local P = M("Pieces")
	local vrai = P.peau
	P.peau = function(n) local f = vrai(n); if f then nomPeau[f] = n end; return f end
end

-------------------------------------------------------------- Particules et traînées, simulées ici (le faux moteur ne les dessine pas)
local parts, trails = {}, {}
local hasard = { NextNumber = function(_, a, b) return if a then a + (b - a) * math.random() else math.random() end }
local function lancer(e, n)
	local p = e.Parent
	if not p or not e:IsDescendantOf(W) then return end
	local base, boite = nil, nil
	if p:IsA("Attachment") then base = p.WorldCFrame else base = p.CFrame; boite = p.Size end
	local d = e.EmissionDirection.Name
	local dir = ({ Top = V3.new(0, 1, 0), Bottom = V3.new(0, -1, 0), Front = V3.new(0, 0, -1), Back = V3.new(0, 0, 1), Left = V3.new(-1, 0, 0), Right = V3.new(1, 0, 0) })[d]
	for _ = 1, n do
		local o = if boite then base * V3.new((hasard:NextNumber() - 0.5) * boite.X, (hasard:NextNumber() - 0.5) * boite.Y, (hasard:NextNumber() - 0.5) * boite.Z) else base.Position
		local ax, ay = math.rad(e.SpreadAngle.X) * (hasard:NextNumber() * 2 - 1), math.rad(e.SpreadAngle.Y) * (hasard:NextNumber() * 2 - 1)
		local rot = if d == "Top" or d == "Bottom" then CF.Angles(ax, 0, ay) else CF.Angles(ax, ay, 0)
		local v = base:VectorToWorldSpace(rot * dir) * hasard:NextNumber(e.Speed.Min, math.max(e.Speed.Min, e.Speed.Max))
		table.insert(parts, { t = Faux.temps, p = o, v = v, a = e.Acceleration, f = e.Drag, vie = hasard:NextNumber(e.Lifetime.Min, e.Lifetime.Max), taille = e.Size, tr = e.Transparency, c = e.Color, l = e.LightEmission, e = e.Brightness, x = if string.find(e.Texture, "smoke") then "f" elseif string.find(e.Texture, "fire") then "x" else "s", r = hasard:NextNumber() * 6.28, coll = e.LockedToPart and p or nil })
	end
end
Faux.surEmit = lancer
local reste = {}
local emetteurs, tourEm = {}, 0
function X.pas(dt)
	Faux.image(dt)
	-- La map est grande : on ne refait la liste des effets que toutes les cinq images.
	tourEm -= 1
	if tourEm <= 0 then
		tourEm = 5; table.clear(emetteurs)
		for _, d in W:GetDescendants() do if d.ClassName == "ParticleEmitter" or d.ClassName == "Trail" then table.insert(emetteurs, d) end end
	end
	for _, d in emetteurs do
		if d.ClassName == "ParticleEmitter" and d.Enabled and d.Rate > 0 then
			local n = (reste[d] or 0) + d.Rate * dt; local k = math.floor(n); reste[d] = n - k
			if k > 0 then lancer(d, k) end
		elseif d.ClassName == "Trail" and d.Attachment0 and d.Attachment1 then
			local l = trails[d]; if not l then l = {}; trails[d] = l end
			if d.Enabled then table.insert(l, 1, { t = Faux.temps, a = d.Attachment0.WorldPosition, b = d.Attachment1.WorldPosition }) end
		end
	end
	for i = #parts, 1, -1 do if Faux.temps - parts[i].t > parts[i].vie then parts[i] = parts[#parts]; parts[#parts] = nil end end
end
function X.avancer(s) local f = Faux.temps + s; while Faux.temps < f - 1e-6 do X.pas(math.min(1 / 60, f - Faux.temps)) end end

-------------------------------------------------------------- Écriture
local function valeur(seq, u, melange)
	local k = seq.Keypoints
	for i = 1, #k - 1 do if u <= k[i + 1].Time then local q = (u - k[i].Time) / math.max(1e-6, k[i + 1].Time - k[i].Time); return melange(k[i].Value, k[i + 1].Value, q) end end
	return k[#k].Value
end
local function num(x, y, u) return x + (y - x) * u end
local function coul(x, y, u) return x:Lerp(y, u) end
local function vec(v) return { v.X, v.Y, v.Z } end
local function rvb(c) return { c.R, c.G, c.B } end
local X_loin = false -- vrai pour les grands paysages : on dessine jusqu'à l'horizon
function X.voirLoin() X_loin = true end
local function piece(d, liste, cam)
	if d.Transparency > 0.985 or d.LocalTransparencyModifier > 0.95 then return end
	local cf, t, f = d.CFrame, d.Size, "bloc"
	if cam and (cf.Position - cam).Magnitude - t.Magnitude / 2 > (if X_loin then 9000 else 1500) then return end
	local forme = d:GetAttribute("Forme")
	if forme then f = "objet_" .. forme
	elseif d.ClassName == "WedgePart" then f = "coin"
	elseif d.ClassName == "CornerWedgePart" then f = "cornier"
	elseif d.ClassName == "Part" and d.Shape == E.PartType.Cylinder then f = "cyl"; cf = cf * CF.Angles(0, 0, math.rad(-90)); t = V3.new(t.Y, t.X, t.Z)
	elseif d.ClassName == "Part" and (d.Shape == E.PartType.Ball or d:FindFirstChildOfClass("SpecialMesh")) then f = "boule" end
	table.insert(liste, { f = f, t = vec(t), c = { cf:GetComponents() }, k = rvb(d.Color), m = d.Material.Name, a = 1 - (1 - d.Transparency) * (1 - d.LocalTransparencyModifier), r = d.Reflectance, q = d:GetAttribute("Camouflage") })
end
local images, decor = {}, nil
local ecrire
function X.image(nom, vue) local c = Faux.cote; Faux.cote = "joueur1"; ecrire(nom, vue); Faux.cote = c end
local function Instance_vide() return { GetDescendants = function() return {} end } end
function ecrire(nom, vue)
	local cam = vue or X.Camera.dernier
	if not decor then
		decor = {}
		for _, d in (if X.sansDecor then Instance_vide() else W:FindFirstChild("Map") or Instance_vide()):GetDescendants() do if d:IsA("BasePart") and d.ClassName ~= "Terrain" and not X_loin and not (vue and X.centre and (d.Position - X.centre).Magnitude < 150) then piece(d, decor, cam.Position) end end
	end
	local o = { nom = nom, cam = { cam:GetComponents() }, fov = if vue then 60 else W.CurrentCamera.FieldOfView, pieces = {}, corps = {}, parts = {}, rubans = {} }
	local Map = W:FindFirstChild("Map")
	for _, d in W:GetDescendants() do
		if X.sansDecor and d:IsA("BasePart") and not d:IsDescendantOf(X.M("Effets").dossier) then continue end -- « vide » : rien que le titan et ses effets
		if d:IsA("BasePart") and d.ClassName ~= "Terrain" and not (Map and d:IsDescendantOf(Map) and not (X_loin and (d.Position - cam.Position).Magnitude < 1536 and d.Transparency < 1)) then
			if d.ClassName ~= "MeshPart" or d:GetAttribute("Forme") or not d:FindFirstChildWhichIsA("Bone", true) then piece(d, o.pieces, cam.Position) end
		elseif d.ClassName == "Beam" and d.Enabled and d.Attachment0 and d.Attachment1 then
			local A, B = d.Attachment0.WorldCFrame, d.Attachment1.WorldCFrame
			local p0, p3 = A.Position, B.Position
			local p1, p2 = p0 + A.RightVector * d.CurveSize0, p3 - B.RightVector * d.CurveSize1
			local r, n = {}, d.Segments
			for i = 0, n do
				local u = i / n; local w = 1 - u
				local q = p0 * w ^ 3 + p1 * 3 * w * w * u + p2 * 3 * w * u * u + p3 * u ^ 3
				local c = valeur(d.Color, u, coul)
				table.insert(r, { q.X, q.Y, q.Z, num(d.Width0, d.Width1, u), c.R, c.G, c.B, 1 - valeur(d.Transparency, u, num), d.LightEmission })
			end
			table.insert(o.rubans, r)
		end
	end
	for d, l in trails do
		if d.Parent == nil then trails[d] = nil; continue end
		local r = {}
		for _, x in l do
			local u = (Faux.temps - x.t) / d.Lifetime
			if u > 1 then break end
			local c = valeur(d.Color, u, coul)
			table.insert(r, { x.a.X, x.a.Y, x.a.Z, x.b.X, x.b.Y, x.b.Z, c.R, c.G, c.B, 1 - valeur(d.Transparency, u, num), d.LightEmission })
		end
		if #r > 1 then table.insert(o.rubans, r) end
	end
	for _, q in parts do
		local t = Faux.temps - q.t; local u = t / q.vie
		if u < 1 then
			local g = if q.f > 0 then (1 - 2 ^ (-q.f * t)) / (q.f * 0.6931) else t
			local p = q.p + q.v * g + q.a * (t * t / 2) / (1 + q.f * t * 0.35)
			local c = valeur(q.c, u, coul)
			table.insert(o.parts, { p.X, p.Y, p.Z, valeur(q.taille, u, num), c.R * math.min(2, q.e), c.G * math.min(2, q.e), c.B * math.min(2, q.e), 1 - valeur(q.tr, u, num), q.l, q.x, q.r })
		end
	end
	local L = Faux.jeu:GetService("Lighting")
	local teintes = {}
	for _, d in L:GetChildren() do if d.ClassName == "ColorCorrectionEffect" and d.Enabled then table.insert(teintes, { t = if d.TintColor == roblox.Color3.new() then { 1, 1, 1 } else rvb(d.TintColor), b = d.Brightness, c = d.Contrast, s = d.Saturation }) end end
	local at = L:FindFirstChildOfClass("Atmosphere")
	o.lumiere = { ambiant = rvb(L.OutdoorAmbient), force = L.Brightness, heure = L.ClockTime, soleil = vec(L:GetSunDirection() or V3.new(-0.5, 0.6, 0.55)), teintes = teintes, expo = L.ExposureCompensation, brume = at and { c = rvb(at.Color), d = at.Density, f = rvb(at.Decay) } or nil }
	o.lampes = {}
	for _, d in W:GetDescendants() do if d.ClassName == "PointLight" and d.Enabled and d.Brightness > 0.05 and d.Parent:IsA("BasePart") and (d.Parent.Position - cam.Position).Magnitude < 400 and #o.lampes < 14 then table.insert(o.lampes, { p = vec(d.Parent.Position), c = rvb(d.Color), i = d.Brightness, r = d.Range }) end end
	-- Corps skinnés : titans, titans jouables, ennemis (corps de base seulement).
	local function corps(c, halo)
		local v = c.v
		if c.look and (c.opacite or 1) > 0.02 then
			-- Un ennemi : son corps est simplifié (un volume par membre), assez pour juger un cadrage.
			local gros = { buste = 0.17, bassin = 0.14, tete = 0.12 }
			for i, x in c.s.os do
				local q = c.monde[i].Position
				local p1 = if x.parent > 0 then c.monde[x.parent].Position else q
				local d = q - p1
				local e = c.taille * (gros[x.nom] or 0.055)
				local long = math.max(d.Magnitude + e * 0.6, e)
				local m = (p1 + q) / 2
				local cf = if d.Magnitude > 0.05 then CF.lookAt(m, q) else CF.new(q)
				table.insert(o.pieces, { f = "bloc", t = { e, e, long }, c = { cf:GetComponents() }, k = { 0.78, 0.58, 0.48 }, m = "SmoothPlastic", a = 1 - (c.opacite or 1), r = 0 })
			end
		end
		if not v or c.look or (c.opacite or 1) < 0.02 or #v.os == 0 then return end
		local p = v.pieces[1]
		local base = CF.new(c.monde[1].Position) * (p.CFrame * v.appuis[1]:Inverse()).Rotation -- le bassin
		local os_ = {}
		for _, b in v.os do table.insert(os_, { b.Transform:GetComponents() }) end
		for _, b in v.fins do table.insert(os_, { b.Transform:GetComponents() }) end
		local h = v.modele:FindFirstChildWhichIsA("Highlight", true)
		table.insert(o.corps, { titan = c.modele, taille = c.taille, base = { base:GetComponents() }, os = os_, a = c.opacite or 1, peau = c.peau and nomPeau[c.peau] or nil, halo = h and { c = rvb(h.FillColor), a = 1 - h.FillTransparency } or nil })
	end
	for _, t in X.Rendu.liste do corps(t.corps) end
	for _, f in M("Forme").actives or {} do corps(f.corps) end
	do local e = M("Interface/Essais").montre(); if e then corps(e) end end -- la salle de test
	for _, s in M("Transformation").scenes or {} do if s.corps then corps(s.corps) end end
	-- Les habitants : même calcul, avec leur propre squelette.
	local R = Faux.requerir(Monde.partage.Commun.RigsHabitants, "joueur1")
	for _, h in M("Habitants").liste do
		local os_ = {}
		for _, nom in R.Os do table.insert(os_, { (h.angles[nom] or CF.identity):GetComponents() }) end
		local base = CF.new(h.pos) * CF.Angles(0, h.lacet, 0) * CF.new(R.Rigs[h.sorte].bassin * 5.4)
		table.insert(o.corps, { titan = "hab_" .. h.sorte, taille = 5.4, base = { base:GetComponents() }, os = os_, a = 1 - (h.visibles[1] and h.visibles[1].Transparency or 0), peau = "hab_" .. (h.palette or 1) })
	end
	-- Le sol, en grille autour de la caméra.
	if not X.sol then
		local n, pas = X.grille or 90, X.pasSol or 14
		local c = X.centre or cam.Position
		local h, k = {}, {}
		for z = 0, n - 1 do for x = 0, n - 1 do
			local q = V3.new(c.X + (x - (n - 1) / 2) * pas, c.Y, c.Z + (z - (n - 1) / 2) * pas)
			local y = X.Rendu.sol(q)
			local c1 = { 0.42, 0.40, 0.32 }
			local carte = X.Contexte.carte
			if carte and carte.matiere then
				local pente = math.max(math.abs(carte.hauteur(q.X + 4, q.Z) - y), math.abs(carte.hauteur(q.X, q.Z + 4) - y)) / 4
				local nom = carte.matiere(q.X, q.Z, pente).Name
				local brule = X.solParImage and Faux.solMat and Faux.solMat[math.floor(q.X / 4) * 100000 + math.floor(q.Z / 4)]
				if brule then nom = brule.Name end
				local t = (X.solParImage and Faux.couleursSol and Faux.couleursSol[nom]) or (carte.couleurs and carte.couleurs[nom]) or (nom == "CrackedLava" and Faux.env.Color3.fromRGB(150, 62, 30)) or nil
				c1 = if t then rvb(t) else ({ Grass = { 0.44, 0.5, 0.24 }, LeafyGrass = { 0.36, 0.44, 0.2 }, Rock = { 0.5, 0.46, 0.42 }, Ground = { 0.52, 0.42, 0.3 }, Mud = { 0.36, 0.28, 0.2 }, Sand = { 0.76, 0.66, 0.48 }, Cobblestone = { 0.6, 0.55, 0.48 }, Pavement = { 0.68, 0.65, 0.6 }, Limestone = { 0.7, 0.66, 0.56 } })[nom] or c1
			end
			table.insert(h, y); for _, v in c1 do table.insert(k, v) end
		end end
		X.sol = { n = n, pas = pas, h = h, k = k, x = c.X, z = c.Z }
	end
	o.lointain = X.lointain
	if X.solParImage then
		o.sol = X.sol; X.sol = nil
		table.move(decor, 1, #decor, #o.pieces + 1, o.pieces); decor = nil
	end
	table.insert(images, o)
end
function X.vue(f, lacet, tangage, dist, haut)
	-- Vue libre autour d'un titan : lacet 0 = devant lui, 180 = dans son dos.
	local H = f.taille
	local c = f.pos + V3.new(0, H * (haut or 0.5), 0)
	local dir = CF.Angles(0, f.lacet + math.rad(lacet), 0) * CF.Angles(math.rad(tangage), 0, 0)
	return CF.lookAt(c + (dir * V3.new(0, 0, -H * dist)), c)
end
require("./scenes/" .. mots[1])(X, table.unpack(mots, 2))
fs.writeFile(sortie, serde.encode("json", { images = images, decor = decor or {}, sol = X.sol, loins = X.loins }))
print(#images .. " images")
local e = Faux.bilan()
process.exit(if e > 0 then 1 else 0)
