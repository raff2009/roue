--!strict
-- MAP 1, la cité du rempart, au coucher du soleil. Vieille ville à colombages, canal et port au centre ;
-- autour : champs et fermes à l'est, artisans et quartier pauvre au nord-est, forêt géante et quartier détruit à l'ouest.
local Cite = require(script.Parent.Cite)
local V = Vector3.new
local rgb = Color3.fromRGB
local M = Enum.Material
return Cite.creer({
	id = "rempart", nomModele = "Rempart", graine = 11, rayon = 940, coeur = 470,
	canal = 26, bassin = 46, ponts = { -236, -118, 0, 108 }, ponts2 = { -430, -560 },
	rue = 46, prof = 26, premiere = 80, arbres = 0.34, ruines = 0.02, vieille = "ville", vieuxMur = 0.22, portes0 = { -210, 210 },
	rayons = { 34, 66, 114, 146 }, rayons2 = { 20, 50, 130, 160 }, traverses = { -270, -176, -60 }, traverses2 = { -430, -540 },
	secteurs = { { -34, 34, "ville" }, { 34, 82, "champs" }, { 82, 116, "artisans" }, { 116, 181, "pauvre" }, { -181, -124, "foret" }, { -124, -84, "detruit" }, { -84, -34, "ville" } } :: { { any } },
	zones = { { -290, -150, -52, 70 }, { 176, 372, -226, -48 }, { -500, 640, 74 } }, -- place de l'église, caserne, grand marché
	plats = { { -240, 0, 90 }, { 274, -130, 110 }, { -500, 640, 70 } },
	apparitions = { V(-60, 0, -200), V(166, 0, -240), V(-560, 0, 200), V(640, 0, 200), V(-300, 0, 120), V(170, 0, 90), V(-120, 0, 640), V(300, 0, 620), V(-690, 0, -120), V(700, 0, -300) },
	arrivees = { V(-560, 0, 250), V(560, 0, 250), V(-430, 0, 330), V(430, 0, 330), V(-640, 0, 60), V(640, 0, 60) },
	boss = V(-215, 0, 30), reperes = { "Grande porte", "Vieille porte", "Église", "Caserne", "Port", "Forêt géante", "Grand marché" },
	caisses = { V(-196, 0, 58), V(270, 0, -30), V(62, 0, 214), V(-62, 0, -60), V(-500, 0, 640), V(620, 0, 330), V(640, 0, -200), V(-640, 0, -60), V(-560, 0, -470), V(60, 0, 720), V(330, 0, -470) },
	ambiance = { heure = 17.35, latitude = 34, densite = 0.27, decalage = 0.2, brume = rgb(236, 204, 168), ciel = rgb(168, 140, 130), brillance = 3, teinte = rgb(255, 243, 226), contraste = 0.09, saturation = 0.13, voile = 1.5, exposition = 0.06, rayons = 0.14, nuages = 0.58 },
	couleurs = { Grass = rgb(118, 126, 62), LeafyGrass = rgb(104, 118, 56), Ground = rgb(136, 108, 78), Mud = rgb(98, 76, 56), Cobblestone = rgb(158, 146, 128), Sand = rgb(188, 162, 120) },
	decor = function(k: any, _: any, o: any)
		local h, H = o.h, o.H
		-- Église, marché et taverne sur la place
		Cite.eglise(k, H, CFrame.new(-250, 0, 6) * CFrame.Angles(0, -math.pi / 2, 0), 0.92)
		Cite.marche(k, H, V(-172, 0, 34), 3, 4, math.pi / 2)
		k:modele(nil, CFrame.new(-196, 0, -36) * CFrame.Angles(0, math.pi, 0), "taverne", { t = 3, persistant = true })
		for _, q in { { -150, 66 }, { -276, 62 }, { -288, -46 }, { -152, -40 } } do
			Cite.arbre(k, V(q[1], H(q[1], q[2]), q[2]), "chene", 1.15)
		end
		Cite.caserne(k, H, CFrame.new(274, 0, -70) * CFrame.Angles(0, 0, 0))
		k:modele(nil, CFrame.new(198, 0, -200) * CFrame.Angles(0, -math.pi / 2, 0), "atelier", { t = 6 })
		k:modele(nil, CFrame.new(350, 0, -196) * CFrame.Angles(0, math.pi / 2, 0), "grange", { t = 6 })
		-- Grand marché de la couronne, autour d'une fontaine
		k:modele(nil, CFrame.new(-500, H(-500, 640), 640), "fontaine")
		Cite.marche(k, H, V(-500, 0, 676), 4, 2, 0.66)
		Cite.marche(k, H, V(-500, 0, 604), 4, 2, 0.66)
		k:modele(nil, CFrame.new(-560, H(-560, 640), 640) * CFrame.Angles(0, -math.pi / 2, 0), "maison_ouverte", { t = 2 })
		-- Mâts au-dessus de l'avenue du canal : de bons points d'accroche
		for i, z in { -290, -206, -60, 54 } do
			for _, s in { -1, 1 } do
				k:bloc(nil, CFrame.new(s * 58, 34, z), V(3, 72, 3), M.Wood, k.BOIS, { tag = "Obstacle", nom = "Mat" })
				k:bloc(nil, CFrame.new(s * 58, 66, z), V(14, 2, 2), M.Wood, k.BOIS)
				k:banniere(nil, CFrame.new(s * 58, 64, z + 1.4) * CFrame.Angles(0, if i % 2 == 0 then math.pi else 0, 0), 9, 24)
			end
		end
		-- Dans le quartier détruit, une grande tour brisée sert de repère
		local g = k:dossier("TourBrisee", nil, true)
		local x, z = -640, -230
		k:tour(g, CFrame.new(x, H(x, z), z), 30, 96, rgb(160, 148, 130), nil, true)
		k:bloc(g, CFrame.new(x + 26, H(x + 26, z) + 7, z + 8) * CFrame.Angles(0.4, 0.8, 0.3), V(20, 15, 17), M.Limestone, rgb(150, 138, 120), { tag = "Obstacle" })
		_ = h
	end,
})
