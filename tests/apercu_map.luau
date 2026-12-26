--!nocheck
-- Vue de dessus d'une map et de ses alentours. Utilisation : lune run tests/apercu_map <Map> <fichier.bin> <demi-largeur> <points par côté>
local fs, process = require("@lune/fs"), require("@lune/process")
local Charge = require("./charge")
local Map = Charge.module("Maps/" .. process.args[1])
local demi, N = tonumber(process.args[3] or 4200), tonumber(process.args[4] or 700)
local t0 = os.clock()
local b = buffer.create(N * N * 5)
local pas = demi * 2 / N
for j = 0, N - 1 do
	for i = 0, N - 1 do
		local x, z = (i + 0.5) * pas - demi, (j + 0.5) * pas - demi
		local r, v, w = Map.couleur(x, z)
		local h = Map.hauteur(x, z)
		local q = (j * N + i) * 5
		buffer.writeu8(b, q, math.clamp(r * 255, 0, 255)); buffer.writeu8(b, q + 1, math.clamp(v * 255, 0, 255)); buffer.writeu8(b, q + 2, math.clamp(w * 255, 0, 255))
		buffer.writei16(b, q + 3, math.clamp(h * 10, -32000, 32000))
	end
end
fs.writeFile(process.args[2], b)
local n, geants = 0, 0
for i = -70, 70 do for j = -70, 70 do for _, a in require("./charge").module("Maps/Alentours").arbres(Map, i, j) do n += 1; if a.sorte == "geant" then geants += 1 end end end end
print(process.args[1], string.format("%.1f s, limite %d, taille %d, %d arbres dont %d géants, eau %d", os.clock() - t0, Map.limite, Map.taille, n, geants, #Map.eau))
