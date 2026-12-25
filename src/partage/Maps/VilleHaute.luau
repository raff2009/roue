--!strict
-- MAP 4, la ville haute, en plein jour : maisons de pierre claire, avenues plantées d'arbres, place à fontaine, palais et opéra.
-- Autour : un grand parc et ses bassins à l'est, des vergers et des fermes au nord, les artisans, une forêt géante à l'ouest.
local Cite = require(script.Parent.Cite)
local Maths = require(script.Parent.Parent.Commun.Maths)
local V = Vector3.new
local rgb = Color3.fromRGB
local M = Enum.Material
return Cite.creer({
	id = "villehaute", nomModele = "VilleHaute", graine = 37, rayon = 1000, coeur = 500, mur = rgb(206, 196, 178), pave = Enum.Material.Pavement,
	canal = nil,
	rue = 66, mails = true, prof = 34, premiere = 92, arbres = 0.6, ruines = 0.008, vieille = "riche", vieuxMur = nil,
	rayons = { 40, 90, 140 }, rayons2 = { 15, 65, 115, 165 }, traverses = { -250, -110, 6 }, traverses2 = { -400, -520 },
	secteurs = { { -36, 36, "riche" }, { 36, 84, "parc" }, { 84, 124, "ville" }, { 124, 181, "champs" }, { -181, -126, "artisans" }, { -126, -104, "detruit" }, { -104, -66, "foret" }, { -66, -36, "riche" } } :: { { any } },
	bassins = { { 640, 440, 46, 30 }, { 780, 250, 26, 44 } },
	zones = { { -150, 150, -330, -150 }, { -78, 78, -150, 440 }, { 176, 330, -90, 50 }, { 640, 440, 84 }, { 780, 250, 70 }, { -430, 700, 96 } },
	plats = { { 0, -240, 150 }, { 0, 60, 120 }, { 254, -20, 90 }, { 640, 440, 62 }, { 780, 250, 56 }, { -430, 700, 90 } },
	apparitions = { V(-150, 0, -40), V(150, 0, -120), V(0, 0, 90), V(660, 0, 140), V(-660, 0, 180), V(150, 0, 700), V(-150, 0, 560), V(-560, 0, -420), V(660, 0, -440), V(400, 0, 640) },
	arrivees = { V(-600, 0, 260), V(600, 0, 260), V(-440, 0, 380), V(440, 0, 380), V(-680, 0, 60), V(680, 0, 60) },
	boss = V(0, 0, 60), reperes = { "Grande porte", "Vieille porte", "Palais", "Grande place", "Opéra", "Parc", "Église", "Forêt géante" },
	caisses = { V(-60, 0, -120), V(60, 0, 200), V(-240, 0, 20), V(240, 0, 80), V(600, 0, 500), V(-430, 0, 640), V(-680, 0, 40), V(640, 0, -160), V(420, 0, -500), V(-440, 0, -480), V(60, 0, 760) },
	ambiance = { heure = 12.6, latitude = 30, densite = 0.23, decalage = 0.2, brume = rgb(202, 216, 232), ciel = rgb(146, 162, 182), brillance = 3.2, teinte = rgb(255, 253, 247), contraste = 0.08, saturation = 0.13, voile = 1, exposition = 0.02, rayons = 0.06, nuages = 0.5 },
	couleurs = { Grass = rgb(104, 136, 62), LeafyGrass = rgb(92, 126, 58), Ground = rgb(150, 126, 94), Mud = rgb(112, 90, 66), Cobblestone = rgb(180, 172, 158), Pavement = rgb(192, 184, 170), Sand = rgb(212, 194, 156) },
	decor = function(k: any, _: any, o: any)
		local h, H = o.h, o.H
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
			k:drapeau(g, V(s * 62, 60, -262), 34, 16, 10, rgb(38, 52, 84))
		end
		for i = 0, 6 do -- dôme
			k:cyl(g, CFrame.new(0, 70 + i * 6, -272), 50 * math.cos(i / 7 * 1.45), 6.4, if i < 2 then M.Limestone else M.CorrodedMetal, if i < 2 then c else rgb(96, 128, 118))
		end
		k:bloc(g, CFrame.new(0, 124, -272), V(1.6, 24, 1.6), M.Metal, rgb(196, 168, 96))
		-- Grande place et avenue centrale
		k:modele(nil, CFrame.new(0, 0, -30), "fontaine", { k = 2.1 })
		k:modele(nil, CFrame.new(0, H(0, 190), 190), "fontaine", { k = 1.5 })
		for i = 0, 8 do
			for _, s in { -1, 1 } do
				local z = -120 + i * 52
				Cite.arbre(k, V(s * 34, H(s * 34, z), z), if i % 2 == 0 then "hetre" else "chene", Maths.tirer(h, 1, 1.15))
				if i % 2 == 0 then
					k:modele(nil, CFrame.new(s * 42, H(s * 42, z + 20), z + 20) * CFrame.Angles(0, s * math.pi / 2, 0), "banc")
				end
			end
		end
		for i = 0, 6 do -- colonnes de la place, bons points d'accroche
			for _, s in { -1, 1 } do
				local z = -130 + i * 70
				local p = V(s * 66, H(s * 66, z), z)
				local m = k:dossier("Colonne", nil)
				k:bloc(m, CFrame.new(p + V(0, 3, 0)), V(9, 6, 9), M.Limestone, c2, { tag = "Obstacle" })
				k:cyl(m, CFrame.new(p + V(0, 36, 0)), 5, 62, M.Marble, c)
				k:bloc(m, CFrame.new(p + V(0, 68, 0)), V(9, 4, 9), M.Limestone, c2)
				k:embleme(m, CFrame.new(p + V(0, 77, 0)), 13, rgb(196, 164, 92))
				k:bloc(m, CFrame.new(p + V(0, 14, -3.4)), V(1.6, 2.6, 1.6), M.Neon, rgb(255, 214, 150), { coll = false, ombre = false, tag = "Lampe" })
			end
		end
		k:noter("causerie", 24, 40, -22, 128, 26, -80, -18, 300)
		k:noter("rue", 52, -140, 52, 60, 52, 60, 52, 300, -52, -140, -52, 60, -52, 60, -52, 300)
		k:noter("oiseau", 20, 0, 90, -24, 0, -70)
		-- Opéra
		local w = k:dossier("Opera", nil, true)
		Cite.aile(k, w, CFrame.new(254, 0, -20) * CFrame.Angles(0, math.pi / 2, 0), 116, 78, 52, c, t, M.Slate)
		k:cyl(w, CFrame.new(208, 24, -20), 54, 54, M.Limestone, c2, { tag = "Obstacle" })
		for i = 0, 3 do
			k:cyl(w, CFrame.new(208, 53 + i * 4.4, -20), 56 * (1 - i * 0.26), 4.6, M.Slate, t)
		end
		for i = 0, 6 do
			local a = math.pi / 2 + (i + 0.5) / 7 * math.pi
			k:cyl(w, CFrame.new(208 + math.cos(a) * 30, 22, -20 + math.sin(a) * 30), 3.4, 46, M.Marble, c)
		end
		-- Place de l'église, dans la couronne ouest
		Cite.eglise(k, H, CFrame.new(-430, 0, 716) * CFrame.Angles(0, 0.55, 0), 1.1)
		Cite.marche(k, H, V(-376, 0, 630), 3, 2, 0.55)
		k:modele(nil, CFrame.new(-492, H(-492, 664), 664) * CFrame.Angles(0, -1, 0), "taverne", { t = 14, persistant = true })
		-- Les bassins du parc
		for _, e in { { 640, 440, 46, 30 }, { 780, 250, 26, 44 } } do
			local m = k:dossier("Bassin", nil)
			for _, s in { -1, 1 } do
				k:bloc(m, CFrame.new(e[1] + s * (e[3] + 1.5), -1.6, e[2]), V(3.6, 7, e[4] * 2 + 6.6), M.Limestone, c2)
				k:bloc(m, CFrame.new(e[1], -1.6, e[2] + s * (e[4] + 1.5)), V(e[3] * 2, 7, 3.6), M.Limestone, c2)
				for _, u in { -1, 1 } do
					local x, z = e[1] + s * (e[3] + 14), e[2] + u * (e[4] + 14)
					Cite.arbre(k, V(x, H(x, z) - 0.3, z), "saule", 1.4)
				end
			end
			k:noter("causerie", e[1] + e[3] + 10, e[2])
			k:noter("oiseau", e[1] - e[3] - 8, H(e[1] - e[3] - 8, e[2]), e[2])
		end
		k:pont(nil, V(640, 1.6, 405), V(640, 1.6, 475), 12, 2.4, c2)
		k:barque(CFrame.new(662, -1.2, 446) * CFrame.Angles(0, 0.8, 0))
		-- Grandes cheminées des artisans et colonnes du parc : des accroches au-dessus des toits
		for i, q in { { -520, -380 }, { -640, -470 }, { -420, -560 }, { 560, 330 }, { 700, 380 }, { 520, 520 }, { 820, 340 } } do
			local x, z = q[1], q[2]
			local y = H(x, z)
			local m = k:dossier("Repere", nil, true)
			if i < 4 then
				k:cyl(m, CFrame.new(x, y + 48, z), 9, 104, M.Brick, rgb(156, 104, 84), { tag = "Obstacle" })
				k:cyl(m, CFrame.new(x, y + 100, z), 6, 1.4, M.Slate, rgb(40, 36, 36), { coll = false, tag = "Fumee" })
			else
				k:bloc(m, CFrame.new(x, y + 3, z), V(11, 8, 11), M.Limestone, c2, { tag = "Obstacle" })
				k:cyl(m, CFrame.new(x, y + 40, z), 6, 68, M.Marble, c)
				k:bloc(m, CFrame.new(x, y + 75, z), V(11, 4, 11), M.Limestone, c2)
				k:embleme(m, CFrame.new(x, y + 85, z), 15, rgb(196, 164, 92))
			end
		end
	end,
})
