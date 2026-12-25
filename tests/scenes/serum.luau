--!nocheck
-- serum : la mallette, à plusieurs moments de la scène.
return function(X, id)
	local M = X.M("Mallette")
	id = id or "marteau"
	local s
	X.Faux.cote = "joueur1"
	local vide = X.Faux.env.Instance.new('Model'); vide.Name = 'Map'; vide.Parent = X.W -- rien de fixe : tout bouge
	s = M.creer(id)
	local t = 0
	table.clear(X.Rendu.liste)
	for _, q in { 1.8, 3.4, 4.0, 5.2, 7.4 } do
		while t < q do t += 1 / 60; s.avancer(t, 1 / 60); X.pas(1 / 60) end
		local cf, f = s.camera(t)
		X.W.CurrentCamera.CFrame, X.W.CurrentCamera.FieldOfView = cf, f
		X.Camera.dernier = cf
		table.insert(X.Rendu.liste, { corps = s.corps })
		X.image("s" .. math.floor(q * 10))
		table.clear(X.Rendu.liste)
	end
end
