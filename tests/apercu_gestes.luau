--!nocheck
-- Écrit des poses de titans dans un fichier, pour les regarder en image hors de Studio.
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local Charge = require("./charge")
local V3, CF = Charge.env.Vector3, Charge.env.CFrame
local Sq, An, Rigs = Charge.module("Commun/Squelette"), Charge.module("Commun/Animateur"), Charge.module("Commun/Rigs")
local sortie = {}
for _, demande in string.split(process.args[1], ";") do -- titan:geste:temps1,temps2 ou titan:marche@vitesse:...
	local q = string.split(demande, ":")
	local s = Sq.creer(54, Rigs[q[1]])
	local mode = string.split(q[2], "@")
	local vit = tonumber(mode[2] or "0") * 54 -- vitesse demandée en tailles par seconde
	local a = An.nouveau(s)
	local z, dt = 0, 1 / 120
	local marche = mode[1] == "marche"
	if not marche then for _ = 1, 60 do a:avancer(dt, { racine = CF.new(0, 0, 0), vitesse = V3.new(0, 0, 0) }) end; a:jouer(mode[1]) end
	local t = 0
	for _, ts in string.split(q[3], ",") do
		local fin = tonumber(ts)
		while t < fin - 1e-6 do
			t += dt; z -= vit * dt
			a:avancer(dt, { racine = CF.new(0, 0, z), vitesse = V3.new(0, 0, -vit) })
		end
		local r0 = {}; for i in s.os do r0[i] = CF.new(0, 0, 0) end
		local T = An.transformer(s, CF.new(0, 0, z), a.monde, r0, {})
		local os = {}
		for i, o in s.os do local _, _, _, a1, a2, a3, b1, b2, b3, c1, c2, c3 = T[i]:GetComponents(); os[o.nom] = { a1, a2, a3, b1, b2, b3, c1, c2, c3 } end
		local b = a.monde[1].Position
		table.insert(sortie, { titan = q[1], nom = q[2] .. " " .. ts, os = os, bassin = { b.X / 54, b.Y / 54, (b.Z - z) / 54 } })
	end
end
fs.writeFile(process.args[2], serde.encode("json", sortie))
