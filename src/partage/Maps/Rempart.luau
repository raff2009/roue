--!strict
-- MAP 1, la cité du rempart : ville à colombages, canal central, port, église au marché, caserne.
local Cite = require(script.Parent.Cite)
local Maths = require(script.Parent.Parent.Commun.Maths)
local V = Vector3.new
local rgb = Color3.fromRGB
local M = Enum.Material
return Cite.creer({
	id = "rempart", nomModele = "Rempart", graine = 11, rayon = 470,
	canal = 26, bassin = 46, ponts = { -236, -118, 0, 108 },
	rue = 42, prof = 25, premiere = 80, largeur = { 26, 36 }, etages = { 1, 3 }, style = "colombage",
	rayons = { 34, 66, 114, 146 }, traverses = { -270, -176, -60 }, arbres = 9,
	zones = { { -290, -150, -52, 70 }, { 176, 372, -226, -48 } }, -- place de l'église, caserne
	apparitions = { V(-60, 0, -200), V(166, 0, -240), V(-164, 0, -150), V(340, 0, 60), V(-300, 0, 120), V(170, 0, 90), V(-120, 0, 240), V(200, 0, 250), V(-390, 0, -120) },
	arrivees = { V(-160, 0, -296), V(160, 0, -296), V(-330, 0, -296), V(330, 0, -296), V(-62, 0, -290), V(62, 0, -290) },
	boss = V(-215, 0, 30), reperes = { "Grande porte", "Église", "Caserne", "Port" },
	caisses = { V(-196, 0, 58), V(270, 0, -130), V(62, 0, 214), V(-62, 0, -60) },
	ambiance = { heure = 16.6, latitude = 34, densite = 0.26, decalage = 0.2, brume = rgb(212, 206, 196), ciel = rgb(146, 142, 146), brillance = 3, teinte = rgb(255, 247, 234), contraste = 0.08, saturation = 0.12, voile = 1.4, exposition = 0.02, rayons = 0.08 },
	decor = function(k: any, _: any, o: any)
		-- Église et marché
		Cite.eglise(k, CFrame.new(-244, 0, -12) * CFrame.Angles(0, -math.pi / 2, 0), 158, rgb(58, 60, 70))
		Cite.marche(k, V(-182, 0, 6), 3, 6)
		for _, q in { { -168, 62 }, { -276, 62 }, { -168, -44 }, { -286, 40 } } do
			k:arbre(nil, V(q[1], 0, q[2]), Maths.tirer(o.h, 22, 30))
		end
		-- Caserne : quatre ailes autour d'une cour de terre battue
		local g = k:dossier("Caserne", nil, true)
		local c, t = rgb(214, 202, 178), rgb(168, 66, 48)
		Cite.aile(k, g, CFrame.new(274, 0, -208) * CFrame.Angles(0, math.pi, 0), 184, 26, 32, c, t, M.ClayRoofTiles)
		Cite.aile(k, g, CFrame.new(194, 0, -126) * CFrame.Angles(0, -math.pi / 2, 0), 116, 26, 28, c, t, M.ClayRoofTiles)
		Cite.aile(k, g, CFrame.new(354, 0, -126) * CFrame.Angles(0, math.pi / 2, 0), 116, 26, 28, c, t, M.ClayRoofTiles)
		Cite.aile(k, g, CFrame.new(228, 0, -64), 74, 24, 28, c, t, M.ClayRoofTiles)
		Cite.aile(k, g, CFrame.new(326, 0, -64), 68, 24, 28, c, t, M.ClayRoofTiles)
		k:bloc(g, CFrame.new(274, 0.15, -134), V(132, 0.9, 118), M.Sand, rgb(202, 176, 132), { nom = "Cour" })
		k:bloc(g, CFrame.new(274, 28, -208), V(26, 64, 28), M.Limestone, rgb(206, 194, 170), { tag = "Obstacle", nom = "Donjon" })
		for i = 0, 3 do
			k:bloc(g, CFrame.new(274, 62 + i * 5, -208), V(28 - i * 7.4, 5, 30 - i * 7.8), M.ClayRoofTiles, t)
		end
		-- Tour de guet et poteaux d'entraînement
		for _, s in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
			k:barre(g, V(232 + s[1] * 6, 0, -96 + s[2] * 6), V(232 + s[1] * 3.4, 40, -96 + s[2] * 3.4), 1.6, M.Wood, k.BOIS)
		end
		k:bloc(g, CFrame.new(232, 40, -96), V(13, 1.4, 13), M.WoodPlanks, rgb(140, 104, 72))
		k:bloc(g, CFrame.new(232, 50, -96), V(14, 1.4, 14), M.WoodPlanks, rgb(120, 84, 58))
		for _, s in { -1, 1 } do
			k:bloc(g, CFrame.new(232 + s * 5.6, 45, -96), V(1, 9, 1), M.Wood, k.BOIS)
		end
		for i = 0, 9 do
			local cf = CFrame.new(266 + (i % 5) * 14, 0, -150 + math.floor(i / 5) * 26)
			k:bloc(g, cf * CFrame.new(0, 4, 0), V(1.2, 8, 1.2), M.Wood, k.BOIS)
			k:bloc(g, cf * CFrame.new(0, 6, 0), V(6, 1, 1), M.Wood, k.BOIS)
		end
		-- Mâts et câbles au-dessus de l'avenue du canal : de bons points d'accroche
		for i, z in { -290, -206, -60, 54 } do
			for _, s in { -1, 1 } do
				k:bloc(nil, CFrame.new(s * 58, 34, z), V(3, 72, 3), M.Wood, k.BOIS, { tag = "Obstacle", nom = "Mat" })
				k:bloc(nil, CFrame.new(s * 58, 66, z), V(14, 2, 2), M.Wood, k.BOIS)
				k:banniere(nil, CFrame.new(s * 58, 64, z + 1.4) * CFrame.Angles(0, if i % 2 == 0 then math.pi else 0, 0), 9, 24)
			end
		end
	end,
})
