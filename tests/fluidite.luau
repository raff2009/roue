--!nocheck
-- Vérifie qu'aucun os d'un titan ne saute d'une image à l'autre : arrêt, marche, course, demi-tour, coups enchaînés.
local process = require("@lune/process")
local Charge = require("./charge")
local V3, CF = Charge.env.Vector3, Charge.env.CFrame
local Sq, An, Rigs = Charge.module("Commun/Squelette"), Charge.module("Commun/Animateur"), Charge.module("Commun/Rigs")
local H, dt, rates = 54, 1 / 60, 0
for _, id in { "assaillant", "feminin", "cuirasse", "colossal" } do
	local s = Sq.creer(H, Rigs[id]); local a = An.nouveau(s)
	local pos, lacet = V3.new(0, 0, 0), 0
	local prec, vit, pas, nomPas, coup, nomCoup, frappe, sol, glisse = {}, {}, 0, "", 0, "", 0, 0, 0
	local pieds = {}
	for n = 1, 1500 do
		local v = if n < 120 then 0 elseif n < 420 then 0.36 elseif n < 720 then 1.1 elseif n < 800 then 0 else 0.45
		if n > 850 and n < 1000 then lacet += 1.2 * dt end
		if n == 1100 then a:jouer("balayage") elseif n == 1300 then a:jouer("direct") end
		local r = CF.new(pos) * CF.Angles(0, lacet, 0)
		local vv = r.LookVector * (v * H)
		pos += vv * dt; r = CF.new(pos) * CF.Angles(0, lacet, 0)
		a:avancer(dt, { racine = r, vitesse = vv })
		for i, o in s.os do
			local c = a.monde[i]
			if prec[i] and n > 60 then
				local _, ang = (prec[i]:Inverse() * c):ToAxisAngle(); ang = math.deg(math.abs(ang))
				if ang > pas and n < 1095 then pas, nomPas = ang, o.nom .. " image " .. n end
				local j = math.abs(ang - (vit[i] or ang)); if n >= 1095 then frappe = math.max(frappe, j) elseif j > coup then coup, nomCoup = j, o.nom .. " image " .. n end
				vit[i] = ang
			end
			prec[i] = c
		end
		-- Pieds : posés, ils ne glissent pas et touchent le sol ; et l'un des deux avance toujours.
		for _, c in { "D", "G" } do
			local p, ch = a.pieds[c], a.monde[s.index["cheville" .. c]].Position
			if not p.leve and n > 60 and n < 1080 then
				sol = math.max(sol, math.abs(ch.Y - s.longueurs.pied) / H)
				if pieds[c] then glisse = math.max(glisse, (V3.new(ch.X, 0, ch.Z) - pieds[c]).Magnitude / H) end
				pieds[c] = V3.new(ch.X, 0, ch.Z)
			else pieds[c] = nil end
		end
	end
	local bon = coup < 8 and frappe < 15 and sol < 0.03 and glisse < 0.02
	if not bon then rates += 1 end
	print(string.format("  %s %-11s plus grand pas %.1f° (%s), à-coup %.1f° (%s), en frappant %.1f°, pied posé à %.1f %% du sol, glisse %.1f %%", if bon then "ok   " else "RATÉ ", id, pas, nomPas, coup, nomCoup, frappe, sol * 100, glisse * 100))
end
print(string.format("%d réussis, %d ratés, 0 erreurs", 4 - rates, rates))
process.exit(rates)
