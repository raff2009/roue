--!strict
-- MAP 4, la ville haute : grandes maisons de pierre claire, larges avenues plantées d'arbres,
-- place à fontaine et grand palais à colonnes.
local Cite = require(script.Parent.Cite)
local Maths = require(script.Parent.Parent.Commun.Maths)
local V = Vector3.new
local rgb = Color3.fromRGB
local M = Enum.Material
return Cite.creer({
	id = "villehaute", nomModele = "VilleHaute", graine = 37, rayon = 500, mur = rgb(206, 196, 178), pave = Enum.Material.Pavement,
	canal = nil,
	rue = 78, prof = 34, premiere = 92, largeur = { 34, 48 }, etages = { 2, 4 }, style = "riche",
	rayons = { 40, 90, 140 }, traverses = { -250, -110, 6 }, arbres = 16,
	zones = { { -150, 150, -330, -150 }, { -78, 78, -150, 330 }, { 176, 330, -90, 50 } },
	apparitions = { V(-150, 0, -40), V(150, 0, -120), V(0, 0, 90), V(330, 0, 70), V(-330, 0, 90), V(150, 0, 250), V(-150, 0, 260), V(-280, 0, -210), V(330, 0, -220) },
	arrivees = { V(-240, 0, -296), V(240, 0, -296), V(-400, 0, -290), V(400, 0, -290), V(-170, 0, -170), V(170, 0, -170) },
	boss = V(0, 0, 60), reperes = { "Grande porte", "Palais", "Grande place", "Opéra" },
	caisses = { V(-60, 0, -120), V(60, 0, 200), V(-240, 0, 20), V(240, 0, 80) },
	ambiance = { heure = 11.2, latitude = 30, densite = 0.24, decalage = 0.2, brume = rgb(206, 216, 228), ciel = rgb(150, 160, 174), brillance = 3.1, teinte = rgb(255, 252, 244), contraste = 0.08, saturation = 0.1, voile = 1.2, exposition = 0, rayons = 0.06 },
	decor = function(k: any, _: any, o: any)
		local h = o.h
		local c, c2, t = rgb(230, 224, 210), rgb(214, 204, 186), rgb(72, 84, 102)
		-- Palais
		local g = k:dossier("Palais", nil, true)
		Cite.aile(k, g, CFrame.new(0, 0, -272), 190, 44, 56, c, t, M.Slate)
		Cite.aile(k, g, CFrame.new(-116, 0, -232) * CFrame.Angles(0, math.pi / 2, 0), 110, 36, 48, c, t, M.Slate)
		Cite.aile(k, g, CFrame.new(116, 0, -232) * CFrame.Angles(0, -math.pi / 2, 0), 110, 36, 48, c, t, M.Slate)
		k:bloc(g, CFrame.new(0, 3, -240), V(70, 8, 30), M.Limestone, c2, { tag = "Obstacle", nom = "Perron" })
		for i = 0, 3 do
			k:bloc(g, CFrame.new(0, 5.4 - i * 1.8, -224 + i * 3.4), V(64, 1.8, 3.6), M.Limestone, c2)
		end
		for i = 0, 7 do
			k:cyl(g, CFrame.new(-28 + i * 8, 27, -230), 4, 40, M.Marble, c)
		end
		k:bloc(g, CFrame.new(0, 49, -240), V(68, 5, 27.6), M.Limestone, c2)
		for _, s in { -1, 1 } do
			k:coin(g, CFrame.new(s * 17, 57, -240) * CFrame.Angles(0, -s * math.pi / 2, 0), V(28, 12, 34), M.Limestone, c)
		end
		for i = 0, 6 do -- dôme
			k:cyl(g, CFrame.new(0, 70 + i * 6, -272), 50 * math.cos(i / 7 * 1.45), 6.4, if i < 2 then M.Limestone else M.CorrodedMetal, if i < 2 then c else rgb(96, 128, 118))
		end
		k:bloc(g, CFrame.new(0, 124, -272), V(1.6, 24, 1.6), M.Metal, rgb(196, 168, 96))
		-- Grande place et avenue centrale
		Cite.fontaine(k, V(0, 0, -30), 44)
		Cite.fontaine(k, V(0, 0, 190), 30)
		for i = 0, 8 do
			for _, s in { -1, 1 } do
				k:arbre(nil, V(s * 34, 0, -120 + i * 52), Maths.tirer(h, 26, 32), rgb(94, 126, 58))
			end
		end
		for i = 0, 6 do -- colonnes de la place, bons points d'accroche
			for _, s in { -1, 1 } do
				local p = V(s * 66, 0, -130 + i * 70)
				local m = k:dossier("Colonne", nil)
				k:bloc(m, CFrame.new(p + V(0, 3, 0)), V(9, 6, 9), M.Limestone, c2, { tag = "Obstacle" })
				k:cyl(m, CFrame.new(p + V(0, 36, 0)), 5, 62, M.Marble, c)
				k:bloc(m, CFrame.new(p + V(0, 68, 0)), V(9, 4, 9), M.Limestone, c2)
				k:embleme(m, CFrame.new(p + V(0, 77, 0)), 13, rgb(196, 164, 92))
				k:bloc(m, CFrame.new(p + V(0, 14, -3.4)), V(1.6, 2.6, 1.6), M.Neon, rgb(255, 214, 150), { coll = false, ombre = false, tag = "Lampe" })
			end
		end
		-- Opéra
		local w = k:dossier("Opera", nil, true)
		Cite.aile(k, w, CFrame.new(254, 0, -20) * CFrame.Angles(0, math.pi / 2, 0), 116, 78, 52, c, t, M.Slate)
		k:cyl(w, CFrame.new(208, 24, -20), 54, 54, M.Limestone, c2, { tag = "Obstacle" })
		for i = 0, 3 do
			k:cyl(w, CFrame.new(208, 53 + i * 4.4, -20), 56 * (1 - i * 0.26), 4.6, M.Slate, t)
		end
		-- Lampadaires des avenues
		for i = 1, 34 do
			local r = 92 + 34 * 1.5 + 39 + (i % 3) * 149
			if r < 470 then
				local p = o.pointU(r + (if i % 2 == 0 then 30 else -30), o.longueurU(r) * ((i * 0.618) % 1))
				if math.abs(p.X) > 90 and p.Z > -290 then
					k:cyl(nil, CFrame.new(p + V(0, 7, 0)), 0.9, 15, M.Metal, rgb(52, 52, 56))
					k:bloc(nil, CFrame.new(p + V(0, 15.4, 0)), V(2, 2.8, 2), M.Neon, rgb(255, 222, 164), { coll = false, ombre = false, tag = "Lampe" })
				end
			end
		end
	end,
})
