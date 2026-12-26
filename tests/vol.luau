--!nocheck
-- Tests du vol : les sensations demandées, mesurées sur le vrai moteur.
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
local RIEN = V3.new(0, 0, 0)
local AVANT = V3.new(0, 0.05, -1).Unit
local function entree(gaz, dir) return { direction = dir or RIEN, regard = AVANT, gaz = gaz or false } end
local function avance(e, duree, ent, ips, f)
	ips = ips or 60
	for k = 1, math.round(duree * ips) do
		M.avancer(e, ent, 1 / ips, C)
		if f and f(k / ips) then return k / ips end
	end
	return nil
end
-- Joueur automatique dans une rue de 60 studs : câble gauche, câble droit, deux câbles, un peu de gaz.
-- Ses décisions tombent toutes les 1/30 s, pour être les mêmes à 30, 60 et 144 images par seconde.
local function pilote(ips, duree)
	local e = M.nouvelEtat(V3.new(0, 120, 0), C.Gaz)
	e.vitesse = V3.new(0, 0, -30)
	local etape, vmax, minY, sol = 0, 0, 999, false
	local decisions = math.floor(duree * 30)
	local parDecision = if ips == 144 then { 5, 5, 5, 5, 4 } else { ips // 30 }
	for k = 1, decisions do
		for _, c in { e.gauche, e.droite } do
			if c.accroche and (c.fini or c.point.Z > e.position.Z - 12) then M.decrocher(e, c, C) end
		end
		if not e.gauche.accroche and not e.droite.accroche then
			etape += 1
			local z = e.position.Z - 170
			if etape % 3 ~= 2 then M.accrocher(e, e.gauche, V3.new(-32, 120, z), C) end
			if etape % 3 ~= 1 then M.accrocher(e, e.droite, V3.new(32, 120, z), C) end
			if etape % 3 == 1 then end
		end
		for _ = 1, parDecision[(k - 1) % #parDecision + 1] do
			M.avancer(e, entree(e.position.Y < 60, V3.new(0, 0, -1)), 1 / ips, C)
			vmax = math.max(vmax, e.vitesse.Magnitude); minY = math.min(minY, e.position.Y)
			if e.position.Y < 3 then sol = true end
		end
	end
	return e, vmax, sol, minY
end
print("Moteur de vol")
local ref = pilote(60, 12)
for _, ips in { 30, 144 } do
	local e = pilote(ips, 12)
	local ecart = (e.position - ref.position).Magnitude / (ref.position - V3.new(0, 120, 0)).Magnitude * 100
	verifie("même trajet à " .. ips .. " et 60 images/s", ecart < 5, string.format("%.2f %% d'écart à l'arrivée", ecart))
end
local e, vmax, sol, minY = pilote(60, 20)
verifie("20 s d'enchaînement sans toucher le sol", not sol, string.format("%.0f studs parcourus, point bas %.0f, pointe %.0f studs/s, gaz restant %.1f %%", (e.position - V3.new(0,120,0)).Magnitude, minY, vmax, e.gaz))
verifie("vitesse maximale respectée", vmax <= C.VitesseMaxBonus * 1.05, string.format("%.0f studs/s", vmax))
-- 1. Le câble gauche seul tire tout de suite, sans gaz, et le corps passe à droite du point.
local function seul(cote)
	local a = M.nouvelEtat(V3.new(0, 20, 0), 100)
	local cable = if cote < 0 then a.gauche else a.droite
	M.accrocher(a, cable, V3.new(cote * 20, 90, -150), C)
	local gaz = a.gaz
	local t60 = avance(a, 1, entree(), 60, function() return a.vitesse.Magnitude > 60 end)
	local passe, x = nil, 0
	avance(a, 3, entree(), 60, function() if a.position.Z < -150 and not passe then passe = true; x = a.position.X; return true end end)
	return t60, passe, x, a.gaz == gaz, a
end
for _, cote in { -1, 1 } do
	local t60, passe, x, sansGaz, a = seul(cote)
	local nom = if cote < 0 then "gauche" else "droit"
	verifie("câble " .. nom .. " : il tire tout de suite, sans gaz", t60 ~= nil and t60 < 0.55 and sansGaz, string.format("60 studs/s en %.2f s", t60 or 9))
	verifie("câble " .. nom .. " : on passe en arc, le point du bon côté", passe and (x - cote * 20) * cote < -3, string.format("%.0f studs à côté du point, %.0f studs/s", math.abs(x - cote * 20), a.vitesse.Magnitude))
end
-- 2. Jamais suspendu immobile : on garde le câble 8 secondes, la vitesse ne tombe jamais.
local s = M.nouvelEtat(V3.new(0, 20, 0), 100)
M.accrocher(s, s.gauche, V3.new(-20, 140, -120), C)
local lente, fini = 999, false
avance(s, 1, entree())
avance(s, 7, entree(), 60, function() if s.gauche.fini then fini = true; return true end; lente = math.min(lente, s.vitesse.Magnitude) end)
verifie("jamais suspendu immobile", fini or lente > 30, if fini then "le câble se décroche tout seul" else string.format("au plus lent %.0f studs/s en gardant le câble", lente))
-- 3. Deux câbles : tout droit entre les points, plus vite, et ils se décrochent après.
local d2 = M.nouvelEtat(V3.new(0, 20, 0), 100)
M.accrocher(d2, d2.gauche, V3.new(-30, 80, -220), C); M.accrocher(d2, d2.droite, V3.new(30, 80, -220), C)
local vd = 0
local tf = avance(d2, 4, entree(), 60, function() vd = math.max(vd, d2.vitesse.Magnitude); return d2.gauche.fini and d2.droite.fini end)
verifie("deux câbles : propulsé entre les deux points", tf ~= nil and math.abs(d2.position.X) < 2, string.format("au point en %.2f s, %.0f studs/s, %.1f stud de côté", tf or 9, vd, d2.position.X))
-- 4. Accélération progressive : pas de saut de vitesse d'une image à l'autre.
local p1 = M.nouvelEtat(V3.new(0, 20, 0), 100)
M.accrocher(p1, p1.gauche, V3.new(-20, 90, -150), C)
local saut, av1 = 0, p1.vitesse
avance(p1, 1, entree(), 60, function() saut = math.max(saut, (p1.vitesse - av1).Magnitude); av1 = p1.vitesse end)
verifie("accélération progressive", saut < 7, string.format("au plus %.1f studs/s gagnés par image", saut))
-- 5. Gaz avec et sans câble
local g0 = M.nouvelEtat(V3.new(0, 200, 0), 100)
M.coupDeGaz(g0, RIEN, AVANT, C); avance(g0, 1, entree(true))
verifie("le gaz marche sans câble", -g0.vitesse.Z > 120, string.format("%.0f studs/s vers l'avant après 1 s, gaz %.2f %%", -g0.vitesse.Z, g0.gaz))
verifie("coup de boost 0,25 % puis 0,5 % par seconde", math.abs(g0.gaz - 99.25) < 0.01, string.format("%.2f %%", 100 - g0.gaz))
local q = M.nouvelEtat(RIEN, 100); q.economie = M.economie(40, C)
M.depenser(q, 1)
verifie("40 titans : chaque action coûte deux fois moins", math.abs(q.gaz - 99.5) < 1e-6 and M.economie(12, C) == 1 and math.abs(M.economie(50, C) - 0.4) < 1e-6, "x0,5 à 40, x1 à 12, x0,4 à 50")
-- Mission entière : 15 câbles, 10 coups, 2 s de boost, 1 saut par titan
for _, n in { 20, 35, 50 } do
	local z = M.nouvelEtat(RIEN, 100); z.economie = M.economie(n, C)
	for _ = 1, n do
		for _ = 1, 15 do M.depenser(z, C.GazCable) end
		for _ = 1, 10 do M.depenser(z, C.GazCoup) end
		M.depenser(z, C.GazPoussee * 2); M.depenser(z, C.GazDoubleSaut)
	end
	verifie("une mission de " .. n .. " titans finit avec du gaz", math.abs(z.gaz - 11) < 1.5, string.format("%.1f %% restants", z.gaz))
end
-- 6. Sans gaz, les câbles tirent deux fois moins fort
local v1, v0 = M.nouvelEtat(V3.new(0, 20, 0), 100), M.nouvelEtat(V3.new(0, 20, 0), 0)
for _, z in { v1, v0 } do M.accrocher(z, z.droite, V3.new(20, 60, -200), C); avance(z, 0.5, entree(true)) end
verifie("à 0 % : câbles plus faibles, pas de boost", v0.vitesse.Magnitude < v1.vitesse.Magnitude * 0.6 and v0.gaz == 0, string.format("%.0f contre %.0f studs/s", v0.vitesse.Magnitude, v1.vitesse.Magnitude))
-- 7. Décrochage à pleine vitesse
local d = M.nouvelEtat(V3.new(0, 100, 0), 100); d.vitesse = V3.new(0, 0, -200)
M.accrocher(d, d.gauche, V3.new(-30, 150, -80), C)
local av = d.vitesse.Magnitude; M.decrocher(d, d.gauche, C)
verifie("décrochage à pleine vitesse", math.abs(d.vitesse.Magnitude - av) / av < 0.02, string.format("%.2f %% de vitesse perdue", (av - d.vitesse.Magnitude) / av * 100))
local p = M.nouvelEtat(V3.new(0, 100, 0), 100); p.vitesse = V3.new(0, 60, -90)
M.accrocher(p, p.gauche, V3.new(0, 150, -80), C); M.decrocher(p, p.gauche, C)
verifie("lâcher dans la montée donne 10 %", math.abs(p.vitesse.Magnitude / math.sqrt(60^2 + 90^2) - 1.1) < 0.001, string.format("%.0f %%", (p.vitesse.Magnitude / math.sqrt(60^2 + 90^2) - 1) * 100))
-- 8. Virer avec les touches garde la vitesse
local w = M.nouvelEtat(V3.new(0, 400, 0), 100); w.vitesse = V3.new(0, 0, -150)
avance(w, 0.8, entree(false, V3.new(1, 0, 0)))
local hz = math.sqrt(w.vitesse.X ^ 2 + w.vitesse.Z ^ 2)
verifie("virer avec les touches garde l'élan", hz > 145 and w.vitesse.X > 60, string.format("%.0f studs/s, dont %.0f de côté", hz, w.vitesse.X))
-- 9. Trois sauts : le normal reste bas, le double monte très haut, le grand saut monte encore plus et fait flotter.
local function saut(f)
	local z = M.nouvelEtat(V3.new(0, 0, 0), 100)
	f(z)
	local haut, t = 0, 0
	avance(z, 20, entree(), 60, function(x) t = x; haut = math.max(haut, z.position.Y); return z.position.Y <= 0 end)
	return haut, t
end
local h1 = saut(function(z) z.vitesse = V3.new(0, C.Saut, 0) end)
local h2, t2 = saut(function(z) z.vitesse = V3.new(0, C.Saut, 0); avance(z, 0.2, entree()); M.doubleSaut(z, RIEN, C) end)
local h3, t3 = saut(function(z) M.bond(z, AVANT, C) end)
verifie("saut normal, double saut, grand saut", h1 < 9 and h2 > 50 and h3 > h2 * 1.3 and t3 > t2 + 1, string.format("%.0f, %.0f et %.0f studs de haut ; en l'air %.1f s et %.1f s", h1, h2, h3, t2, t3))
if echecs > 0 then error(echecs .. " test(s) raté(s)") end
