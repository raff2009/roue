--!nocheck
-- acteurs:marche:<vitesse> | acteurs:geste:<nom> | acteurs:figure:<nom> — un soldat, image par image, vu de côté (ou :face).
return function(X)
	local So, Po = X.M("Soldat"), X.M("Poses")
	local V3, CF = X.V3, X.CF
	local sorte, quoi, vue = X.mots[2], X.mots[3], X.mots[4]
	local m = So.equipe()
	local ici = CF.new(0, 500, 0)
	if X.mots[5] ~= "vrai" and vue ~= "vrai" then
		-- Membres amincis et colorés : on lit mieux le geste. Droite en rouge, gauche en bleu.
		local Co = X.Faux.env.Color3
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				if d.Parent == m and d.Name ~= "HumanoidRootPart" then
					local droite, gauche = string.find(d.Name, "Right"), string.find(d.Name, "Left")
					d.Color = if droite then Co.fromRGB(216, 80, 62) elseif gauche then Co.fromRGB(70, 128, 216) else Co.fromRGB(74, 120, 84)
					d.Material = X.Faux.env.Enum.Material.Neon
					if droite or gauche then d.Size = V3.new(d.Size.X * 0.42, d.Size.Y, d.Size.Z * (if string.find(d.Name, "Foot") then 1 else 0.42)) elseif d.Name ~= "Head" then d.Size *= V3.new(0.7, 1, 0.6) end
				elseif d.Parent ~= m then
					local lame = d:FindFirstAncestor("LameD") or d:FindFirstAncestor("LameG")
					if lame then d.Color = Co.fromRGB(245, 245, 250); d.Material = X.Faux.env.Enum.Material.Neon else d:SetAttribute("Cache", true); d.LocalTransparencyModifier = 1 end
				end
			end
		end
	end
	m:PivotTo(ici); m.Parent = X.W
	m.HumanoidRootPart.Transparency = 1
	local p = Po.jouerActeur(m, if sorte == "figure" then "air" else "sol")
	X.centre = V3.new(0, 9000, 0); X.grille, X.pasSol = 2, 1
	-- Un repère au sol
	local s = X.Faux.nouvelle("Part"); s.Size = V3.new(14, 0.1, 6); s.CFrame = CF.new(0, 500 - p.auSol - 0.05, 0); s.Anchored = true; s.Color = X.Faux.env.Color3.fromRGB(120, 112, 100); local map = X.W:FindFirstChild("Map") or X.Faux.nouvelle("Folder"); map.Name = "Map"; map.Parent = X.W; s.Parent = map
	local a = if vue == "face" then 180 elseif vue == "dos" then 20 elseif vue == "trois" then 145 else 90
	local o = CF.Angles(0, math.rad(a), 0) * V3.new(0, 0.3, 11)
	X.Camera.libre = function() return CF.lookAt(ici.Position + o, ici.Position), 34 end
	local v = tonumber(quoi)
	if sorte == "marche" then
		p.acteur.entree.vitesse = V3.new(0, 0, -v)
		X.avancer(1.2)
		local Mv = X.Faux.requerir(X.Faux.jeu:GetService("ReplicatedStorage").Vertige.Config.Mouvements, "joueur1")
		local f0 = p.foulee
		local avant = p.foulee
		for i = 0, 7 do
			while (p.foulee - f0) % 1 < i / 8 - 0.02 or (i > 0 and (p.foulee - f0) % 1 > 0.98) do X.pas(1 / 120) end
			X.image(string.format("%s %.2f", quoi, p.foulee))
		end
	else
		local M = X.Faux.requerir(X.Faux.jeu:GetService("ReplicatedStorage").Vertige.Config.Mouvements, "joueur1")
		local d = if sorte == "figure" then M.Figures[quoi] else M.Gestes[quoi]
		X.avancer(0.4)
		if sorte == "figure" then Po.figureActeur(p, quoi) else Po.geste(m, quoi) end
		local fin = math.min(d.duree, 2.4)
		local t = 0
		for i = 1, 8 do local b = fin * i / 8; X.avancer(b - t); t = b; X.image(string.format("%s %.2f", quoi, t)) end
	end
	print("  joints", p.joints.piedG ~= nil, "jambe", p.jambe, "auSol", p.auSol)
end
