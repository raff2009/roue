--!nocheck
-- accueil:<vues>:<attente>[:titan] — la scène de l'accueil, vue par la vraie caméra du menu.
return function(X)
	local Faux = X.Faux
	local _, vues, attente, options = table.unpack(X.mots)
	options = options or ""
	local D = X.M("Decor")
	local salue = false
	X.Contexte.ecran = "menu"
	if string.find(options, "tenue") then X.Contexte.profil.equipe = { tenue = "tenue_officier", cape = "cape_braise", skin_lames = "lames_or", skin_equipement = nil }; X.Contexte.dire("profil") end
	D.montrer(); X.Camera.libre = D.camera
	if string.find(options, "titan") then D.appeler() end
	X.grille, X.pasSol = 2, 1
	if vues == "arrivee" then
		-- accueil:arrivee:<instants>
		for _ = 1, 300 do X.pas(1 / 30); if D.pret then break end end
		print("ville prête", D.pret)
		D.arriver()
		local t0 = Faux.temps
		for _, q in string.split(attente, ",") do
			while Faux.temps < t0 + tonumber(q) do X.pas(1 / 30) end
			if tonumber(q) > 5.2 and not salue then salue = true; D.saluer() end
			X.image("arrivée " .. q)
		end
		return
	end
	for i, v in string.split(vues, ",") do
		D.regarder(v)
		local t0 = os.clock()
		for _ = 1, (tonumber(attente) or 6) * 20 do X.pas(1 / 20) end
		print(v, string.format("%.1f s", os.clock() - t0), #Faux.workspace:GetDescendants(), "détails", X.M("Details").occupe())
		local l = D.corps()
		for _, t in l do table.insert(X.Rendu.liste, { corps = t.c }); print("titan", t.c.modele, t.p) end
		for _, m in Faux.workspace.Accueil:GetChildren() do if m:FindFirstChild("HumanoidRootPart") then print("soldat", D.origine:PointToObjectSpace(m.HumanoidRootPart.Position)) end end
		X.image(v)
		for _ in l do table.remove(X.Rendu.liste) end
	end
end
