--!nocheck
-- Prépare le paysage lointain de chaque map : hauteurs, couleurs et silhouettes, vus de loin.
-- Écrit assets/integres/paysage_<id>_donnees.txt, relu par client/Horizon. À relancer après un changement de map ou de Config/MapConfig (parties 3 à 5).
-- Utilisation : lune run outils/paysages [Map…]
local fs, process, serde = require("@lune/fs"), require("@lune/process"), require("@lune/serde")
local Charge = require("../tests/charge")
local Kit = Charge.module("Maps/Kit")
local Paysage = Charge.module("Commun/Paysage")
local noms = process.args
if #noms == 0 then noms = { "Rempart", "Foret", "Quartiers", "VilleHaute", "Chateau", "Essai" } end

local SIGNES = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local function base64(s)
	local r = {}
	for i = 1, #s, 3 do
		local a, b, c = string.byte(s, i, i + 2)
		local n = a * 65536 + (b or 0) * 256 + (c or 0)
		for k = 3, 0, -1 do
			local q = n // 64 ^ k % 64
			table.insert(r, if (k == 0 and not c) or (k == 1 and not b) then "=" else string.sub(SIGNES, q + 1, q + 1))
		end
	end
	return table.concat(r)
end
for _, nom in noms do
	local t0 = os.clock()
	local Map = Charge.module("Maps/" .. nom)
	-- Les silhouettes : les gros volumes de la map (maisons, murs, tours, grands arbres).
	local formes = {}
	for _, d in Map.construire(Kit):GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.5 then
			local t = d.Size
			local l = { t.X, t.Y, t.Z }
			table.sort(l)
			local boule = d:FindFirstChildOfClass("SpecialMesh") ~= nil
			local toit = d.ClassName ~= "Part"
			if l[3] >= (if boule then 34 else 18) and l[2] >= (if boule then 20 elseif toit then 7 else 9) and l[1] >= 1.5 then
				local sorte = if boule then 3 elseif d.ClassName == "WedgePart" then 1 elseif d.ClassName == "CornerWedgePart" then 2 else 0
				local cf = d.CFrame
				local ok, rond = pcall(function() return d.Shape == Charge.env.Enum.PartType.Cylinder end)
				if ok and rond then
					sorte = 4
				end
				table.insert(formes, { sorte = sorte, cf = cf, t = t, c = d.Color })
			end
		end
	end
	local b = Paysage.fabriquer(Map, formes)
	local z = serde.compress("zstd", buffer.tostring(b))
	local texte = base64(z)
	fs.writeFile(`assets/integres/paysage_{Map.id}_donnees.txt`, texte)
	print(string.format("%-12s %.1f s, %d silhouettes, %d Ko", nom, os.clock() - t0, #formes, #texte // 1000))
end
