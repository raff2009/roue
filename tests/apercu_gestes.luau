--!nocheck
-- Écrit des poses de titans dans un fichier, pour les regarder en image hors de Studio.
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local Charge = require("./charge")
local V3, CF = Charge.env.Vector3, Charge.env.CFrame
local Sq, An, Rigs = Charge.module("Commun/Squelette"), Charge.module("Commun/Animateur"), Charge.module("Commun/Rigs")
local sortie = {}
local function comp(c) return { c:GetComponents() } end
for _, demande in string.split(process.args[1], ";") do -- titan[/style]:geste:temps1,temps2 ou titan:marche@vitesse[@virage]:...
	local q = string.split(demande, ":")
	local nom = string.split(q[1], "/")
	local s = Sq.creer(54, Rigs[nom[1]])
	local mode = string.split(q[2], "@")
	local vit, tourne = tonumber(mode[2] or "0") * 54, tonumber(mode[3] or "0") -- vitesse en tailles par seconde
	local a = An.nouveau(s, 1, nom[2] or nom[1])
	local pos, lacet, dt = V3.new(0, 0, 0), 0, 1 / 120
	local marche = mode[1] == "marche"
	local function pas(v)
		lacet += tourne * dt
		local r = CF.new(pos) * CF.Angles(0, lacet, 0)
		pos += r.LookVector * v * dt
		r = CF.new(pos) * CF.Angles(0, lacet, 0)
		a:avancer(dt, { racine = r, vitesse = r.LookVector * v, cible = if mode[4] then pos + V3.new(30, 60, -60) else nil })
		return r
	end
	if not marche then local k = tourne; tourne = 0; for _ = 1, 60 do pas(0) end; tourne = k; if mode[1] ~= "repos" then a:jouer(mode[1]) end end
	local t, r = 0, CF.new(pos)
	for _, ts in string.split(q[3], ",") do
		local fin = tonumber(ts)
		while t < fin - 1e-6 do t += dt; r = pas(vit) end
		local r0 = {}; for i in s.os do r0[i] = CF.new(0, 0, 0) end
		local T, os = An.transformer(s, r, a.monde, r0, {}), {}
		for i in s.os do os[i] = comp(T[i]) end
		if not string.find(nom[1], "^ennemi_") then for _, f in An.fins(a, Rigs[nom[1]], {}) do table.insert(os, comp(f)) end end
		local b = r:PointToObjectSpace(a.monde[1].Position)
		table.insert(sortie, { titan = nom[1], nom = q[1] .. " " .. q[2] .. " " .. ts, os = os, bassin = { b.X / 54, b.Y / 54, b.Z / 54 } })
	end
end
fs.writeFile(process.args[2], serde.encode("json", sortie))
