--!nocheck
-- cables[:<part du trajet>] : deux câbles qui partent d'un soldat, vus dans le dos du joueur puis de côté, avec la flamme du tir.
return function(X)
	local So, Cables = X.M("Soldat"), X.M("Cables")
	local V3, CF = X.V3, X.CF
	X.Faux.cote = "joueur1"
	local m
	X.Faux.env.task.spawn(function() m = So.equipe({}) end)
	X.Faux.avancer(4)
	So.poser(m, So.VOL or So.HEROS)
	m:PivotTo(CF.new(0, 500, 0)); m.Parent = X.W
	X.grille, X.pasSol = 2, 1
	X.centre = V3.new(0, 9000, 0)
	local part = tonumber(X.mots[2]) or 0.4
	for k, vue in { { V3.new(3, 3, 16), V3.new(0, 6, -60), 70 }, { V3.new(40, 8, -22), V3.new(0, 6, -26), 60 }, { V3.new(5, 1, 6), V3.new(0, 0, -2), 50 } } do
		Cables.vider()
		local g, d = V3.new(-60, 560, -330), V3.new(70, 540, -330)
		X.Camera.libre = function() return CF.lookAt(V3.new(0, 500, 0) + vue[1], V3.new(0, 500, 0) + vue[2]), vue[3] end
		X.pas(1 / 60)
		Cables.lancer("1G", Cables.hanche(m, "G"), function() return g end, false)
		Cables.lancer("1D", Cables.hanche(m, "D"), function() return d end, false)
		local dt = 340 / 1900 * (if k == 3 then 0.12 else part)
		for _ = 1, 4 do X.pas(dt / 4) end
		X.image("câbles " .. k)
	end
end
