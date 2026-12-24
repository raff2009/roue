--!nocheck
-- Vérifie qu'aucun os d'un titan ne saute d'une image à l'autre : arrêt, marche, course, demi-tour, coups enchaînés.
local process = require("@lune/process")
local Charge = require("./charge")
local V3, CF = Charge.env.Vector3, Charge.env.CFrame
local Sq, An, Rigs = Charge.module("Commun/Squelette"), Charge.module("Commun/Animateur"), Charge.module("Commun/Rigs")
local H, dt, rates = 54, 1 / 60, 0
for _, id in { "assaillant", "feminin", "cuirasse", "colossal", "bestial", "marteau" } do
	local s = Sq.creer(H, Rigs[id]); local a = An.nouveau(s)
	local pos, lacet, allure = V3.new(0, 0, 0), 0, 0
	local prec, vit, pas, nomPas, coup, nomCoup, frappe, sol, glisse = {}, {}, 0, "", 0, "", 0, 0, 0
	local nomFrappe = ""
	local pieds = {}
	for n = 1, 1500 do
		-- Un titan n'arrête pas sa masse d'un coup : la vitesse change comme dans le jeu.
		local vise = if n < 120 then 0 elseif n < 420 then 0.36 elseif n < 720 then 1.1 elseif n < 800 then 0 else 0.45
		allure += math.clamp(vise - allure, -4 * dt, 2 * dt)
		local v = allure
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
				local j = math.abs(ang - (vit[i] or ang)); if n >= 1095 then if j > frappe then frappe, nomFrappe = j, o.nom .. ' ' .. n end elseif j > coup then coup, nomCoup = j, o.nom .. " image " .. n end
				vit[i] = ang
			end
			prec[i] = c
		end
		-- Pieds : posés, ils ne glissent pas ; le talon ou la pointe touche le sol, sans s'enfoncer ; la jambe atteint son empreinte.
		for _, c in { "D", "G" } do
			local p, ch, L = a.pieds[c], a.monde[s.index["cheville" .. c]], s.longueurs
			if not p.leve and n > 60 and n < 1080 then
				local ort = s.os[s.index["orteil" .. c]].decalage
				local bas = math.min((ch * V3.new(0, -L.pied, L.pied * 0.55)).Y, (ch * V3.new(0, ort.Y - math.max(0, L.pied + ort.Y), ort.Z)).Y)
				sol = math.max(sol, math.abs(bas) / H, (ch.Position - p.cheville).Magnitude / H)
				if pieds[c] then glisse = math.max(glisse, (p.pos - pieds[c]).Magnitude / H) end
				pieds[c] = p.pos
			else pieds[c] = nil end
		end
	end
	-- 12° par image : la cheville et l'avant-bras d'un coureur vont jusque-là ; au-delà, l'œil voit un saut.
	local bon = coup < 12 and frappe < 15 and sol < 0.03 and glisse < 0.005
	if not bon then rates += 1 end
	print(string.format("  %s %-11s plus grand pas %.1f° (%s), à-coup %.1f° (%s), en frappant %.1f° (%s), pied posé à %.1f %% du sol, glisse %.1f %%", if bon then "ok   " else "RATÉ ", id, pas, nomPas, coup, nomCoup, frappe, nomFrappe, sol * 100, glisse * 100))
end
print(string.format("%d réussis, %d ratés, 0 erreurs", 6 - rates, rates))
process.exit(rates)
