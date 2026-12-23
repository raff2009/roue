--!strict
-- MAP 3, les bas-quartiers : rues serrées, toits de toutes les tailles, grande église au centre,
-- linge tendu et passerelles entre les maisons.
local Cite = require(script.Parent.Cite)
local Maths = require(script.Parent.Parent.Commun.Maths)
local V = Vector3.new
local rgb = Color3.fromRGB
local M = Enum.Material
return Cite.creer({
	id = "quartiers", nomModele = "Quartiers", graine = 23, rayon = 420, mur = rgb(176, 166, 150),
	canal = 18, bassin = 30, ponts = { -250, -170, -80, 20, 110 },
	rue = 32, prof = 23, premiere = 68, largeur = { 20, 32 }, etages = { 1, 4 }, style = "serre",
	rayons = { 26, 52, 78, 104, 130, 156 }, traverses = { -280, -200, -120, -30 }, arbres = 4,
	zones = { { 92, 206, -92, 66 } },
	apparitions = { V(-52, 0, -230), V(140, 0, -200), V(-150, 0, -110), V(230, 0, 40), V(-240, 0, 120), V(130, 0, 160), V(-110, 0, 220), V(170, 0, 240), V(-330, 0, -60) },
	arrivees = { V(-130, 0, -300), V(130, 0, -300), V(-290, 0, -300), V(290, 0, -300), V(-50, 0, -296), V(50, 0, -296) },
	boss = V(150, 0, 48), reperes = { "Grande porte", "Église", "Vieux canal" },
	caisses = { V(104, 0, 56), V(-48, 0, 150), V(-190, 0, -120), V(48, 0, -210) },
	ambiance = { heure = 9.3, latitude = 40, densite = 0.36, decalage = 0.12, brume = rgb(186, 190, 198), ciel = rgb(122, 126, 138), brillance = 2.5, teinte = rgb(240, 244, 255), contraste = 0.1, saturation = 0, voile = 1, exposition = 0.04, rayons = 0.05 },
	decor = function(k: any, _: any, o: any)
		local h = o.h
		Cite.eglise(k, CFrame.new(158, 0, -46), 190, rgb(66, 70, 82))
		Cite.fontaine(k, V(120, 0, 34), 20)
		Cite.marche(k, V(172, 0, 36), 4, 2)
		-- Linge et passerelles au-dessus des ruelles
		for i = 1, 30 do
			local r = 68 + 23 * 1.5 + 16 + (i % 4) * (32 + 47.5)
			if r < 380 then
				local p, n = o.pointU(r, o.longueurU(r) * ((i * 0.618) % 1))
				if math.abs(p.X) > 66 and not (p.X > 80 and p.X < 218 and p.Z > -104 and p.Z < 78) then
					local y = Maths.tirer(h, 24, 38)
					if i % 5 == 0 then
						local a, b = p - n * 18 + V(0, y, 0), p + n * 18 + V(0, y + 2, 0)
						k:bloc(nil, CFrame.lookAt((a + b) / 2, b), V(6, 1, 36), M.WoodPlanks, rgb(130, 98, 68))
						for _, s in { -1, 1 } do
							k:bloc(nil, CFrame.lookAt((a + b) / 2, b) * CFrame.new(s * 2.8, 3, 0), V(0.5, 0.5, 36), M.Wood, k.BOIS)
						end
					else
						k:linge(nil, p - n * 17 + V(0, y, 0), p + n * 17 + V(0, y - 2, 0))
					end
				end
			end
		end
		-- Hautes cheminées d'ateliers : elles dépassent des toits et servent d'accroches
		for _, q in { { -120, -160 }, { -214, 40 }, { 262, -150 }, { -80, 270 }, { 250, 180 }, { -320, 130 }, { 330, 20 } } do
			local g = k:dossier("Atelier", nil)
			k:cyl(g, CFrame.new(q[1], 44, q[2]), 9, 96, M.Brick, rgb(140, 84, 66), { tag = "Obstacle" })
			k:cyl(g, CFrame.new(q[1], 92, q[2]), 11.5, 5, M.Brick, rgb(120, 72, 58))
			k:cyl(g, CFrame.new(q[1], 95, q[2]), 6, 1, M.Slate, rgb(40, 36, 36), { coll = false, tag = "Fumee" })
		end
	end,
})
