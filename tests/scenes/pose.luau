--!nocheck
-- pose:<nom dans Soldat>[:skins] — le soldat équipé dans une pose, vu sous quatre angles. skins : avec les lames et l'équipement de Config/Skins.
return function(X)
	local So = X.M("Soldat")
	local V3, CF = X.V3, X.CF

	local m = So.equipe()
	So.poser(m, So[X.mots[2]] or So.POSE)
	m:PivotTo(CF.new(0, 500, 0)); m.Parent = X.W
	if X.mots[3] == "skins" then
		X.Faux.env.task.spawn(function() X.M("Parures").poser(m, { skin_lames = "gunblade", skin_equipement = "odm" }) end)
		X.Faux.avancer(4)
	end
	X.grille, X.pasSol = 2, 1
	X.centre = V3.new(0, 9000, 0)
	for _, a in { 0, 60, 150, 250 } do
		local o = CF.Angles(0, math.rad(a), 0) * V3.new(0, 0.6, -11)
		X.Camera.libre = function() return CF.lookAt(V3.new(0, 500, 0) + o, V3.new(0, 500, 0)), 40 end
		X.pas(1 / 30)
		X.image("angle " .. a)
	end
end
