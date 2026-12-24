--!nocheck
-- Vérifie qu'aucun geste n'enfonce un membre sous le sol. Utilisation : lune run tests/sol_gestes [geste,geste] [préfixe des corps]
local process = require("@lune/process")
local Charge = require("./charge")
local CF, V3 = Charge.env.CFrame, Charge.env.Vector3
local Sq, An, Rigs, Gestes = Charge.module("Commun/Squelette"), Charge.module("Commun/Animateur"), Charge.module("Commun/Rigs"), Charge.module("Commun/Gestes")
local liste = {}
if process.args[1] and process.args[1] ~= "tous" then liste = string.split(process.args[1], ",") else for n in Gestes.Liste do table.insert(liste, n) end end
table.sort(liste)
local prefixe = process.args[2] or "ennemi_"
local rates = 0
for _, geste in liste do
	local pire, ou = 0, ""
	for nom, rig in Rigs do
		if string.sub(nom, 1, #prefixe) ~= prefixe then continue end
		local s = Sq.creer(54, rig)
		local a = An.nouveau(s, 1, "normal")
		local r = CF.new(0, 0, 0)
		for _ = 1, 30 do a:avancer(1 / 60, { racine = r, vitesse = V3.zero }) end
		a:jouer(geste)
		local d = Gestes.Liste[geste].duree
		for i = 1, math.floor(math.min(d, 6) * 30) do
			a:avancer(1 / 30, { racine = r, vitesse = V3.zero })
			for k, o in s.os do
				local y = a.monde[k].Position.Y / 54
				if y < pire then pire = y; ou = string.format("%s %s à %.2f s", nom, o.nom, i / 30) end
			end
		end
	end
	if pire < -0.03 then rates += 1; print(string.format("%-16s %.3f %s", geste, pire, ou)) end
end
print(if rates == 0 then "Aucun membre sous le sol" else rates .. " gestes à corriger")
