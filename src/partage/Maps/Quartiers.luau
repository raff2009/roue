--!strict
-- MAP 3, les bas-quartiers sous la pluie : ruelles serrées, toits de toutes les tailles, grande église au centre,
-- linge tendu et passerelles. Autour : ateliers aux hautes cheminées, quartier détruit, champs détrempés, forêt.
local Cite = require(script.Parent.Cite)
local Maths = require(script.Parent.Parent.Commun.Maths)
local V = Vector3.new
local rgb = Color3.fromRGB
local M = Enum.Material
return Cite.creer({
	id = "quartiers", nomModele = "Quartiers", graine = 23, rayon = 840, coeur = 420, mur = rgb(172, 164, 152),
	canal = 18, bassin = 30, ponts = { -250, -170, -80, 20, 110 }, ponts2 = { -400, -480, -580 },
	rue = 36, prof = 26, premiere = 68, arbres = 0.14, ruines = 0.05, vieille = "pauvre", vieuxMur = 0.4, portes0 = { -190, 190 },
	rayons = { 26, 52, 78, 104, 130, 156 }, rayons2 = { 13, 39, 65, 117, 143, 168 }, traverses = { -280, -200, -120, -30 }, traverses2 = { -410, -500, -580 },
	secteurs = { { -42, 40, "pauvre" }, { 40, 88, "artisans" }, { 88, 126, "detruit" }, { 126, 181, "champs" }, { -181, -132, "pauvre" }, { -132, -88, "foret" }, { -88, -42, "ville" } } :: { { any } },
	zones = { { 84, 236, -100, 74 }, { 470, 420, 66 } },
	plats = { { 158, -10, 84 }, { 470, 420, 60 } },
	apparitions = { V(-52, 0, -230), V(140, 0, -200), V(-150, 0, -110), V(560, 0, 140), V(-540, 0, 220), V(130, 0, 160), V(-110, 0, 560), V(270, 0, 560), V(-630, 0, -160), V(620, 0, -260) },
	arrivees = { V(-500, 0, 220), V(500, 0, 220), V(-390, 0, 300), V(390, 0, 300), V(-570, 0, 40), V(570, 0, 40) },
	boss = V(150, 0, 48), reperes = { "Grande porte", "Vieille porte", "Église", "Vieux canal", "Ateliers", "Forêt" },
	caisses = { V(104, 0, 56), V(-48, 0, 150), V(-190, 0, -120), V(48, 0, -210), V(470, 0, 420), V(-520, 0, 360), V(-560, 0, -220), V(560, 0, -180), V(330, 0, -500), V(50, 0, 640), V(-300, 0, -480) },
	ambiance = { heure = 10.2, latitude = 40, densite = 0.37, decalage = 0.1, brume = rgb(166, 176, 188), ciel = rgb(112, 120, 134), brillance = 2, teinte = rgb(232, 240, 255), contraste = 0.09, saturation = -0.03, voile = 1.4, exposition = 0.14, rayons = 0.02, nuages = 0.92, pluie = 1 },
	couleurs = { Grass = rgb(92, 112, 62), LeafyGrass = rgb(82, 102, 58), Ground = rgb(104, 86, 68), Mud = rgb(80, 66, 54), Cobblestone = rgb(126, 124, 122), Sand = rgb(150, 136, 110) },
	decor = function(k: any, _: any, o: any)
		local h, H = o.h, o.H
		Cite.eglise(k, H, CFrame.new(158, 0, -44) * CFrame.Angles(0, math.pi, 0))
		k:modele(nil, CFrame.new(124, 0, 40), "fontaine")
		Cite.marche(k, H, V(190, 0, 44), 4, 2)
		k:modele(nil, CFrame.new(214, 0, -66) * CFrame.Angles(0, math.pi / 2, 0), "taverne", { t = 5, persistant = true })
		k:modele(nil, CFrame.new(104, 0, -74) * CFrame.Angles(0, -math.pi / 2, 0), "maison_ouverte", { t = 9 })
		-- Linge et passerelles au-dessus des ruelles
		for i = 1, 74 do
			local r = 68 + 26 * 1.5 + 19.5 + (i % 8) * (36 + 53.5)
			if r < 790 and math.abs(r - 420) > 40 then
				local p, n = o.pointU(r, o.longueurU(r) * ((i * 0.618) % 1))
				local g = o.quartier(p.X, p.Z)
				if math.abs(p.X) > 76 and o.libre(p.X, p.Z, 20) and (g == "pauvre" or g == "ville" or g == "artisans") and p.Z > -500 then
					local y = H(p.X, p.Z) + Maths.tirer(h, 24, 38)
					if i % 5 == 0 then
						local a, b = p - n * 20 + V(0, y, 0), p + n * 20 + V(0, y + 2, 0)
						k:bloc(nil, CFrame.lookAt((a + b) / 2, b), V(6, 1, 40), M.WoodPlanks, rgb(130, 98, 68), { nom = "Passerelle" })
						for _, s in { -1, 1 } do
							k:bloc(nil, CFrame.lookAt((a + b) / 2, b) * CFrame.new(s * 2.8, 3, 0), V(0.5, 0.5, 40), M.Wood, k.BOIS)
						end
					else
						k:linge(nil, p - n * 19 + V(0, y, 0), p + n * 19 + V(0, y - 2, 0))
					end
				end
			end
		end
		-- Hautes cheminées d'ateliers : elles dépassent des toits et servent d'accroches
		for i, q in { { -120, -160 }, { -214, 40 }, { 262, -150 }, { -80, 270 }, { 250, 180 }, { -320, 130 }, { 330, 20 }, { 520, 300 }, { 600, 200 }, { 560, 470 }, { 420, 560 }, { 640, 60 }, { -420, 460 }, { 160, 600 }, { -220, 640 }, { -420, -480 } } do
			local x, z = q[1], q[2]
			local y = H(x, z)
			local haut = 96 + (i * 17) % 34
			local g = k:dossier("Atelier", nil, i % 2 == 0)
			k:cyl(g, CFrame.new(x, y + haut / 2 - 4, z), 9, haut, M.Brick, rgb(140, 84, 66), { tag = "Obstacle" })
			k:cyl(g, CFrame.new(x, y + haut - 4, z), 11.5, 5, M.Brick, rgb(120, 72, 58))
			k:cyl(g, CFrame.new(x, y + haut * 0.5, z), 9.8, 1.6, M.Metal, rgb(70, 62, 58), k.NU)
			k:cyl(g, CFrame.new(x, y + haut - 1, z), 6, 1, M.Slate, rgb(40, 36, 36), { coll = false, tag = "Fumee" })
		end
		-- La forge, au cœur des ateliers
		Cite.marche(k, H, V(470, 0, 440), 3, 2, 0.8)
		k:modele(nil, CFrame.new(452, H(452, 396), 396) * CFrame.Angles(0, 0.8, 0), "atelier", { t = 5 })
		k:noter("forge", 452, 396)
		-- Flaques
		for _ = 1, 150 do
			local x, z = Maths.tirer(h, -760, 760), Maths.tirer(h, -600, 760)
			local g = o.quartier(x, z)
			if o.libre(x, z, 0) and (g == "pauvre" or g == "ville" or g == "artisans" or g == "detruit") and math.sqrt(x * x + math.max(0, z) ^ 2) < 780 and math.abs(x) > 40 then
				local y = H(x, z)
				if math.abs(H(x + 5, z) - y) < 0.35 and math.abs(H(x, z + 5) - y) < 0.35 then
					k:cyl(nil, CFrame.new(x, y + 0.12, z), Maths.tirer(h, 5, 13), 0.12, M.Glass, rgb(96, 106, 118), { coll = false, ombre = false, a = 0.35, reflet = 0.25, nom = "Flaque" })
				end
			end
		end
	end,
})
