--!nocheck
-- pose:<nom dans Soldat>[:<skin de lames>[:<skin d'équipement>[:<distance>]]] : le soldat équipé dans une pose, vu sous quatre angles.
return function(X)
	local So = X.M("Soldat")
	local V3, CF = X.V3, X.CF

	local m
	X.Faux.env.task.spawn(function() m = So.equipe({ skin_lames = X.mots[3], skin_equipement = X.mots[4] }) end)
	X.Faux.avancer(4)
	So.poser(m, So[X.mots[2]] or So.POSE)
	m:PivotTo(CF.new(0, 500, 0)); m.Parent = X.W
	local d = tonumber(X.mots[5]) or 11
	X.grille, X.pasSol = 2, 1
	X.centre = V3.new(0, 9000, 0)
	for _, a in { 0, 60, 150, 250 } do
		local o = CF.Angles(0, math.rad(a), 0) * V3.new(0, 0.6, -d)
		X.Camera.libre = function() return CF.lookAt(V3.new(0, 500, 0) + o, V3.new(0, 500, 0)), 40 end
		X.pas(1 / 30)
		X.image("angle " .. a)
	end
end
