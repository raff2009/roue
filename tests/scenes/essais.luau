--!nocheck
-- essais:<perso>:<animation>:<instants>[:<lacet>] — la salle de test vue par sa caméra. Autant d'instants que d'images.
return function(X)
	local E = X.M("Interface/Essais")
	local pg = X.a.PlayerGui
	local page = pg:FindFirstChild("Essais")
	local function cliquer(n) X.Faux.cliquer(page:FindFirstChild(n, true), "joueur1") end
	X.presser("O"); X.avancer(0.2)
	cliquer("Perso_" .. X.mots[2]); X.avancer(1.5)
	cliquer("Anim_" .. X.mots[3])
	X.centre = X.V3.new(0, 6000, 0)
	local t = 0
	for _, s in string.split(X.mots[4], ",") do
		local b = tonumber(s); X.avancer(b - t); t = b
		X.image(X.mots[2] .. " " .. X.mots[3] .. " " .. s)
	end
end
