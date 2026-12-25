--!nocheck
-- portrait : chaque titan seul, de près, pour fabriquer les petites images des menus.
return function(X)
	local CF, V3 = X.CF, X.V3
	local Corps = X.M("Corps")
	local vues = {
		assaillant = { 0.8, 0.25, 24 }, feminin = { 0.9, 0.125, -24 }, cuirasse = { 0.8, 0.25, 22 }, colossal = { 0.82, 0.27, -20 },
		bestial = { 0.78, 0.3, 24 }, marteau = { 0.82, 0.24, -22 },
		samourai = { 0.82, 0.26, 24 }, metal = { 0.8, 0.25, -24 }, oni = { 0.8, 0.27, 22 }, seraphim = { 0.8, 0.3, -20 }, violet = { 0.8, 0.3, 22 },
	}
	for id, v in vues do
		local r = CF.new(0, 3000, 0)
		local c = Corps.nouveau(if X.Monde.config("Formes").Formes[id] then X.Monde.config("Formes").Formes[id].modele else id, 60, 3, r, if X.Monde.config("Formes").Formes[id] then nil else "assaillant")
		table.clear(X.Rendu.liste)
		for _ = 1, 90 do c:avancer(1 / 60, r, V3.new(0, 0, 0), { rythme = 1 }); X.Faux.image(1 / 60) end
		table.insert(X.Rendu.liste, { corps = c })
		local vise = V3.new(0, 3000 + 60 * v[1], 0)
		if v[4] then vise += V3.new(0, 0, -60 * v[4]) end
		local dir = CF.Angles(0, math.rad(v[3]), 0) * V3.new(0, 0.06, -1)
		X.image(id, CF.lookAt(vise + dir * (60 * v[2] / math.tan(math.rad(30)) * 1.0), vise))
		table.clear(X.Rendu.liste)
	end
end
