--!nocheck
-- paysage:<x,y,z,lacet,tangage;…> : le grand paysage d'une map (centre, alentours, décor lointain), avec le vrai sol près de la caméra.
local function Instance_dossier(Faux) local d = Faux.env.Instance.new("Folder"); d.Name = "SilhouettesVues"; d.Parent = Faux.workspace; return d end
return function(X)
	local Faux, CF, V3 = X.Faux, X.CF, X.V3
	local C, M = X.Contexte, X.M
	X.demande("creer", { mode = "mission", objectif = "elimination", id = string.lower(X.carte), rang = "C" }); Faux.avancer(0.4)
	if X.carte == "Essai" then X.demande("essai") else X.demande("lancer") end
	Faux.avancer(9)
	X.Partie.active.prochain = 1e12; X.Titans.vider()
	local e = X.Etat.joueurs[X.a]; e.protege = 1e12
	local H = M("Horizon")
	local t0 = 0
	while not H.pret and t0 < 90 do Faux.avancer(0.5); t0 += 0.5 end
	local Paysage = Faux.requerir(X.Monde.partage.Commun.Paysage, "joueur1")
	local carte = C.carte
	local p = Paysage.lire(M("Images").lire("paysage_" .. carte.id .. "_donnees"), carte)
	local tuiles = 0
	for _ in (Faux.workspace:FindFirstChild("Horizon") or Faux.workspace):GetChildren() do tuiles += 1 end
	warn = warn or print
	print(string.format('horizon en %.1f s', os.clock()))
	print("horizon", H.pret, H.simple, tuiles)
	X.voirLoin()
	local function b64(b)
		local S = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
		local s, r = buffer.tostring(b), {}
		for i = 1, #s, 3 do
			local x, y, z = string.byte(s, i, i + 2)
			local n = x * 65536 + (y or 0) * 256 + (z or 0)
			for k = 3, 0, -1 do local q = n // 64 ^ k % 64; table.insert(r, if (k == 0 and not z) or (k == 1 and not y) then "=" else string.sub(S, q + 1, q + 1)) end
		end
		return table.concat(r)
	end
	local function image(b)
		local c = buffer.readu16(b, 0)
		local o = buffer.create(c * c * 4)
		for i = 0, c * c - 1 do
			local q = 4 + buffer.readu8(b, 772 + i) * 3
			buffer.writeu8(o, i * 4, buffer.readu8(b, q)); buffer.writeu8(o, i * 4 + 1, buffer.readu8(b, q + 1)); buffer.writeu8(o, i * 4 + 2, buffer.readu8(b, q + 2)); buffer.writeu8(o, i * 4 + 3, 255)
		end
		return b64(o), c
	end
	local i1, c1 = image(p.imagePres); local i2, c2 = image(p.imageLoin)
	X.loins = {
		{ n = p.nPres, pas = p.pasPres, h = p.pres, x0 = -4096, z0 = -4096, rx = 4096, img = i1, cote = c1 },
		{ n = p.nLoin, pas = p.pasLoin, h = p.loin, x0 = -p.demi, z0 = -p.demi, rx = p.demi, trou = 4096, img = i2, cote = c2 },
	}
	X.lointain = true
	X.solParImage = true
	for _, v in string.split(table.concat(X.mots, ":", 2), ";") do
		local q = string.split(v, ",")
		for i = 1, 6 do q[i] = tonumber(q[i] or "0") end
		local y = math.max(carte.hauteur(q[1], q[3]), -5) + q[2]
		local cam = CF.new(q[1], y, q[3]) * CF.Angles(0, math.rad(q[4]), 0) * CF.Angles(math.rad(q[5]), 0, 0)
		if C.racine then C.racine.CFrame = CF.new(q[1], y, q[3]) end
		X.Etat.joueurs[X.a].libre = true
		local cote = Faux.cote
		Faux.cote = "joueur1"
		-- On laisse les arbres et l'herbe se poser autour de cet endroit.
		for _ = 1, 40 do
			Faux.workspace.CurrentCamera.CFrame = cam
			M("Arbres").avancer(0.03); M("Horizon").avancer(0.3); M("Vegetation").avancer(0.03); M("Details").avancer(0.03)
		end
		Faux.cote = cote
		local H0 = Faux.workspace:FindFirstChild("Horizon")
		for _, x in if H0 then H0:GetDescendants() else {} do if x:IsA("BasePart") then x.LocalTransparencyModifier = 1 end end
		-- Le joueur n'est pas dans l'image.
		for _, x in X.a.Character and X.a.Character:GetDescendants() or {} do if x:IsA("BasePart") then x.LocalTransparencyModifier = 1 end end
		-- Les silhouettes de la ville, là où les vraies maisons ne sont plus chargées.
		local d = Instance_dossier(Faux)
		for _, f in p.formes do
			local cx, cz = (math.floor(f.cf.X / 512) + 0.5) * 512, (math.floor(f.cf.Z / 512) + 0.5) * 512
			local dx, dz = math.max(0, math.abs(cam.X - cx) - 256), math.max(0, math.abs(cam.Z - cz) - 256)
			if dx * dx + dz * dz > 1050 ^ 2 then
				local a = Faux.env.Instance.new(if f.sorte == 1 then "WedgePart" elseif f.sorte == 2 then "CornerWedgePart" else "Part")
				a.Anchored = true
				a.Size, a.CFrame, a.Color = f.t, f.cf, f.c
				if f.sorte == 3 then a.Shape = Faux.env.Enum.PartType.Ball; a.Size = f.t elseif f.sorte == 4 then a.Shape = Faux.env.Enum.PartType.Cylinder end
				if f.sorte == 3 then local m = Faux.env.Instance.new("SpecialMesh"); m.Parent = a end
				a.Parent = d
			end
		end
		X.grille, X.pasSol, X.centre = 150, 22, V3.new(q[1], y, q[3])
		X.image(v .. " arbres " .. M("Arbres").nombre, cam)
		d:Destroy()
	end
end
