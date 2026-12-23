--!strict
-- TERRAIN d'entraînement : un mur de départ, une rue, des arbres, des poteaux
-- d'accroche en boucle et des mannequins. C'est ici qu'on règle le vol.
local Maths = require(script.Parent.Parent.Commun.Maths)
local V = Vector3.new
local rgb = Color3.fromRGB
local M = Enum.Material

local Map = {
	id = "essai", taille = 1500, graine = 5,
	depart = CFrame.new(0, 165.4, 389), departRaid = CFrame.new(0, 165.4, 389),
	apparitions = { V(-60, 0, -60), V(60, 0, -200), V(0, 0, -340), V(-240, 0, -120), V(240, 0, -120) },
	arrivees = { V(-60, 0, -60), V(60, 0, -200), V(0, 0, -340) },
	objectif = V(0, 0, 300), porte = V(0, 0, 400), boss = V(0, 0, -200), rayonJeu = 620,
	reperes = { "Mur de départ", "Grand mât", "Moulin d'essai" },
	ambiance = { heure = 16.4, latitude = 30, densite = 0.28, decalage = 0.15, brume = rgb(214, 206, 190), ciel = rgb(150, 144, 140), brillance = 2.8, teinte = rgb(255, 248, 236), contraste = 0.06, saturation = 0.1, voile = 1.2, exposition = 0 },
	eau = {} :: { any }, terrain = true,
}

function Map.hauteur(x: number, z: number): number
	local r = math.sqrt(x * x + z * z)
	return Maths.onde(x, z, 160, 4) * 16 * Maths.doux((math.abs(x) - 70) / 120) + math.max(0, r - 520) * 0.5
end

function Map.matiere(x: number, z: number, pente: number): Enum.Material
	if math.abs(x) < 26 and math.abs(z) < 430 then
		return M.Cobblestone
	end
	return if pente > 0.7 then M.Rock else M.Grass
end

function Map.construire(Kit: any): Model
	local k = Kit.nouveau("Essai", Map.graine)
	local h = k.h
	local P = Kit.PIERRES
	local H = Map.hauteur
	local m = k:dossier("Mur", nil, true)
	k:bloc(m, CFrame.new(0, 70, 440), V(760, 184, 40), M.Limestone, P[1], { tag = "Obstacle" })
	k:bloc(m, CFrame.new(0, 163, 440), V(768, 4, 48), M.Limestone, P[3])
	for x = -360, 360, 60 do
		k:bloc(m, CFrame.new(x, 66, 416), V(16, 176, 14), M.Limestone, P[2])
		k:bloc(m, CFrame.new(x + 30, 168, 462.2), V(14, 8, 4), M.Limestone, P[2])
	end
	k:bloc(m, CFrame.new(0, 163.4, 403), V(18, 3, 38), M.WoodPlanks, rgb(160, 120, 80))
	for _, s in { -1, 1 } do
		k:banniere(m, CFrame.new(s * 34, 158, 408), 16, 44)
	end
	for i = 0, 8 do -- la rue
		for _, s in { -1, 1 } do
			k:maison(nil, CFrame.new(s * 46, 0, 330 - i * 72) * CFrame.Angles(0, s * math.pi / 2 * -1 + (if s == 1 then math.pi else math.pi), 0), Maths.tirer(h, 26, 34), 24, 1 + (i + (if s == 1 then 1 else 0)) % 3)
		end
	end
	for i = 0, 6 do -- portiques au-dessus de la rue
		local z = 294 - i * 100
		for _, s in { -1, 1 } do
			k:bloc(nil, CFrame.new(s * 27, 45, z), V(4, 100, 4), M.Wood, Kit.BOIS, { tag = "Obstacle" })
		end
		k:bloc(nil, CFrame.new(0, 96, z), V(62, 5, 5), M.Wood, rgb(128, 90, 60))
	end
	for i = 0, 21 do -- boucle de grands poteaux
		local a = i / 22 * math.pi * 2
		local x, z = math.cos(a) * 330, math.sin(a) * 330 - 30
		if math.abs(x) > 70 and z < 390 then
			local ht = if i % 2 == 0 then 150 else 105
			local t = k:dossier("Poteau", nil, true)
			k:cyl(t, CFrame.new(x, H(x, z) + ht / 2 - 5, z), 12, ht + 10, M.Wood, rgb(140, 96, 62), { tag = "Obstacle" })
			k:cyl(t, CFrame.new(x, H(x, z) + ht, z), 22, 3, M.WoodPlanks, rgb(162, 120, 80))
			for q = 1, 3 do
				k:cyl(t, CFrame.new(x, H(x, z) + ht * q / 4, z), 13.4, 2, M.CorrodedMetal, rgb(199, 131, 74), Kit.NU)
			end
		end
	end
	for _ = 1, 46 do
		local x, z = Maths.tirer(h, -480, 480), Maths.tirer(h, -460, 380)
		if math.abs(x) > 96 then
			k:arbre(nil, V(x, H(x, z), z), Maths.tirer(h, 44, 90))
		end
	end
	k:moulin(nil, CFrame.new(-210, H(-210, 120), 120) * CFrame.Angles(0, -0.8, 0), 100, 56)
	local g = k:dossier("GrandMat", nil, true)
	k:cyl(g, CFrame.new(0, 110, -420), 18, 236, M.Wood, rgb(128, 86, 56), { tag = "Obstacle" })
	k:cyl(g, CFrame.new(0, 150, -420), 46, 4, M.WoodPlanks, rgb(162, 120, 80))
	k:cyl(g, CFrame.new(0, 210, -420), 34, 4, M.WoodPlanks, rgb(162, 120, 80))
	k:banniere(g, CFrame.new(0, 206, -410) * CFrame.Angles(0, math.pi, 0), 16, 44)
	k:caisse(nil, V(20, 165, 444))
	k:caisse(nil, V(0, 152, -406))
	k:caisse(nil, V(-8, 0, 40))
	return k.racine
end

return Map
