--!nocheck
-- Le sol se pose en deux temps : le centre avant le début, les alentours ensuite, sans trou et sans figer le serveur.
-- lune run tests/sol_alentours <Map>
local Monde = require("./monde"); local Faux = Monde.Faux
local nom = require("@lune/process").args[1] or "Rempart"
Monde.solAutour = true
Monde.monter({ nom })
local bons, rates = 0, 0
local function ok(n, c, d) if c then bons += 1 else rates += 1 end print((if c then "  ok   " else "  RATÉ ") .. n .. (if d ~= nil then "  " .. tostring(d) else "")) end
local Carte = Monde.module("Carte")
local map
local t0 = os.clock()
Faux.env.task.spawn(function() map = Carte.poser(string.lower(nom)) end)
while not map and os.clock() - t0 < 50 do Faux.avancer(0.1) end
local t1 = os.clock()
ok("le centre est posé avant le début", map ~= nil and Faux.solTerrain(0, 0) ~= nil, string.format("%.1f s", t1 - t0))
while not Carte.fini and os.clock() - t0 < 110 do Faux.avancer(0.1) end
ok("puis les alentours", Carte.fini, string.format("%.1f s de calcul", os.clock() - t1))
-- Le paysage lointain est-il calculé pour cette version de la map ? Sinon : lune run outils/paysages
do
	local fs, serde = require("@lune/fs"), require("@lune/serde")
	local signes = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	local octets, tampon, bits = {}, 0, 0
	for c in string.gmatch(fs.readFile(`assets/integres/paysage_{map.id}_donnees.txt`), "[%w%+/]") do
		tampon = tampon * 64 + (string.find(signes, c, 1, true) - 1); bits += 6
		if bits >= 8 then bits -= 8; local v = tampon // 2 ^ bits; tampon -= v * 2 ^ bits; table.insert(octets, string.char(v)) end
	end
	local b = buffer.fromstring(serde.decompress("zstd", table.concat(octets)))
	ok("le paysage lointain est à jour", buffer.readu32(b, 0) == Faux.requerir(Monde.partage.Commun.Paysage, "serveur").empreinte(map))
end
local trous, ecart, n, forts, ou = 0, 0, 0, 0, ""
for a = 0, 359, 3 do
	for r = 100, map.limite, 90 do
		local x, z = math.cos(math.rad(a)) * r, math.sin(math.rad(a)) * r
		local y = Faux.solTerrain(x, z)
		n += 1
		if not y then trous += 1 else
			local e = math.abs(y - map.hauteur(x, z))
			if e > ecart then ecart, ou = e, `en {math.round(x)} {math.round(z)} (rayon {math.round(r)}, bord {map.bord}) : {math.round(y)} au lieu de {math.round(map.hauteur(x, z))}` end
			if e > 5 then forts += 1 end
		end
	end
end
ok("aucun trou dans le sol", trous == 0, `{trous} sur {n}`)
-- Les berges des rivières sont adoucies : quelques écarts sont normaux.
ok("le sol suit le relief attendu", forts < n * 0.01 and ecart < 24, string.format("%d écarts, %.1f studs au pire %s", forts, ecart, ou))
print(`{bons} réussis, {rates} ratés`)
