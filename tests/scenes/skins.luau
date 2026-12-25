--!nocheck
-- Les skins de titan (Config/Skins), chacun avec les gestes de deux titans différents.
return function(X)
	local B = X.Monde.config("Boutique")
	local ids = {}
	for id, o in B.Objets do if o.type == "skin_titan" then table.insert(ids, id) end end
	table.sort(ids)
	for n, id in ids do
		local o = B.Objets[id]
		local style = ({ "assaillant", "bestial", "marteau", "feminin", "cuirasse" })[(n - 1) % 5 + 1]
		local r = X.CF.new(0, 3000, 0)
		X.M("Skins").preparer(o.modele, style)
		local corps = X.M("Corps").nouveau(o.modele, 50, 3, r, style)
		table.clear(X.Rendu.liste)
		for _ = 1, 90 do corps:avancer(1 / 60, r, X.V3.new(), { rythme = 1 }); X.Faux.image(1 / 60) end
		if not corps.v or corps.v.morceaux then error("skin non chargé : " .. id) end
		local vise = X.V3.new(0, 3000 + 50 * 0.62, 0)
		table.insert(X.Rendu.liste, { corps = corps })
		X.image(id, X.CF.lookAt(vise + X.CF.Angles(0, math.rad(22), 0) * X.V3.new(0, 4, -48), vise))
		table.clear(X.Rendu.liste)
	end
end
