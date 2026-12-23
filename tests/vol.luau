--!nocheck
-- Tests du vol : les chiffres demandés dans les prompts, mesurés sur le vrai moteur.
local Charge = require("./charge")
local V3 = Charge.env.Vector3
local M = Charge.module("Commun/MoteurVol")
local C = table.clone(Charge.module("Config/Vol"))
C.LimiteBord = 1e9 -- couloir droit sans fin, sans le bord de map
local echecs = 0
local function verifie(nom, ok, detail)
	print((ok and "  OK   " or "  RATÉ ") .. nom .. " : " .. detail)
	if not ok then echecs += 1 end
end
-- Pilote automatique : enchaîne câble gauche, câble droit et gaz dans une rue de 60 studs de large.
-- Ses décisions tombent toutes les 1/30 s, pour être les mêmes à 30, 60 et 144 images par seconde.
local function pilote(ips, duree)
	local e = M.nouvelEtat(V3.new(0, 150, 0), C.Gaz)
	e.vitesse = V3.new(0, 0, -30)
	local cote, sol, vmax, minY, gaz = 1, false, 0, 999, false
	local decisions = math.floor(duree * 30)
	local parDecision = if ips == 144 then { 5, 5, 5, 5, 4 } else { ips // 30 }
	for k = 1, decisions do
		local cable = if cote == 1 then e.droite else e.gauche
		if cable.accroche and cable.point.Z > e.position.Z - 30 then
			M.decrocher(e, cable, C); cote = -cote
			cable = if cote == 1 then e.droite else e.gauche
		end
		if not cable.accroche and (e.position.Y < 130 or e.vitesse.Y < -20) then
			M.accrocher(e, cable, V3.new(cote * 34, 150, e.position.Z - 190), C)
		end
		gaz = cable.accroche and (e.vitesse.Magnitude < 150 or e.position.Y < 70)
		for _ = 1, parDecision[(k - 1) % #parDecision + 1] do
			M.avancer(e, { direction = V3.new(0, 0, -1), regard = V3.new(0, 0.1, -1).Unit, gaz = gaz }, 1 / ips, C)
			vmax = math.max(vmax, e.vitesse.Magnitude); minY = math.min(minY, e.position.Y)
			if e.position.Y < 3 then sol = true end
		end
		e.gaz = math.max(e.gaz, 20)
	end
	return e, vmax, sol, minY
end
print("Moteur de vol")
local ref = pilote(60, 12)
for _, ips in { 30, 144 } do
	local e = pilote(ips, 12)
	local ecart = (e.position - ref.position).Magnitude / (ref.position - V3.new(0, 150, 0)).Magnitude * 100
	verifie("même trajet à " .. ips .. " et 60 images/s", ecart < 5, string.format("%.2f %% d'écart à l'arrivée", ecart))
end
local e, vmax, sol, minY = pilote(60, 20)
verifie("20 s d'enchaînement sans toucher le sol", not sol, string.format("%.0f studs parcourus, point bas %.0f, pointe %.0f studs/s", (e.position - V3.new(0,150,0)).Magnitude, minY, vmax))
verifie("vitesse maximale respectée", vmax <= C.VitesseMaxBonus * 1.05, string.format("%.0f studs/s", vmax))
-- Décrochage à pleine vitesse
local d = M.nouvelEtat(V3.new(0, 100, 0), 100); d.vitesse = V3.new(0, 0, -200)
M.accrocher(d, d.gauche, V3.new(-30, 150, -80), C)
local av = d.vitesse.Magnitude; M.decrocher(d, d.gauche, C)
verifie("décrochage à pleine vitesse", math.abs(d.vitesse.Magnitude - av) / av < 0.02, string.format("%.2f %% de vitesse perdue", (av - d.vitesse.Magnitude) / av * 100))
-- Balancier : l'énergie se conserve à la traînée près
local b = M.nouvelEtat(V3.new(100, 200, 0), 100)
M.accrocher(b, b.gauche, V3.new(0, 200, 0), C)
local bas = 0
for _ = 1, 60 * 2 do M.avancer(b, { direction = V3.new(0,0,0), regard = V3.new(0,0,-1), gaz = false }, 1 / 60, C); if b.position.Y < 200 - bas then bas = 200 - b.position.Y end end
local theorie = 100
verifie("balancier : point bas à la longueur du câble", math.abs(bas - theorie) < 4, string.format("%.1f studs (câble de 100)", bas))
local p = M.nouvelEtat(V3.new(0, 100, 0), 100); p.vitesse = V3.new(0, 60, -90)
M.accrocher(p, p.gauche, V3.new(0, 150, -80), C); M.decrocher(p, p.gauche, C)
verifie("lâcher dans la montée donne 10 %", math.abs(p.vitesse.Magnitude / math.sqrt(60^2 + 90^2) - 1.1) < 0.001, string.format("%.0f %%", (p.vitesse.Magnitude / math.sqrt(60^2 + 90^2) - 1) * 100))
local g = M.nouvelEtat(V3.new(0, 100, 0), 100); M.accrocher(g, g.gauche, V3.new(0, 200, -300), C)
local tg = 0; while g.gaz > 0 and tg < 20 do M.avancer(g, { direction = V3.new(0,0,0), regard = V3.new(0,0,-1), gaz = true }, 1/60, C); tg += 1/60 end
verifie("réserve de gaz", math.abs(tg - 8.3) < 0.2, string.format("%.1f s de poussée", tg))
if echecs > 0 then error(echecs .. " test(s) raté(s)") end
