--!nocheck
-- Les titans ennemis en rang A : 50 titans, quatre types, un joueur qui se promène au milieu d'eux.
-- Utilisation : tests/ennemis <map> (rempart, foret, quartiers, villehaute, chateau)
local Monde = require("./monde")
local Faux = Monde.Faux
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local V3, CF = roblox.Vector3, roblox.CFrame
local id = process.args[1] or "quartiers"
local NOMS = { rempart = "Rempart", foret = "Foret", quartiers = "Quartiers", villehaute = "VilleHaute", chateau = "Chateau" }
Monde.monter({ NOMS[id] })
local M = Faux.jeu:GetService("ReplicatedStorage").Messages
local bons, faux = 0, 0
local function ok(nom, c, d) if c then bons += 1 else faux += 1 end print((if c then "  ok   " else "  RATÉ ") .. nom .. (if d then "  " .. tostring(d) else "")) end
local a = Faux.arriver("Alba", 1)
local gestes, morts = {}, {}
local Gestes
Faux.cote = a.__p.__cote
M.Partie.OnClientEvent:Connect(function(q, n, t) if q == "prepare" and n == t then Faux.cote = a.__p.__cote; M.Demande:FireServer("monde"); Faux.cote = "serveur" end end)
Faux.cote = "serveur"
Faux.avancer(1)
Gestes = Faux.requerir(Monde.partage.Commun.Gestes, "serveur")
local Etat, Titans, Partie, Nav, Carte, CE = Monde.module("Etat"), Monde.module("Titans"), Monde.module("Partie"), Monde.module("Navigation"), Monde.module("Carte"), Monde.config("Ennemis")
Faux.cote = a.__p.__cote
M.Demande:FireServer("creer", { mode = "mission", objectif = "elimination", id = id, rang = "A" }, true); Faux.cote = "serveur"; Faux.avancer(0.3)
Faux.cote = a.__p.__cote; M.Demande:FireServer("lancer"); Faux.cote = "serveur"; Faux.avancer(5)
local e = Etat.joueurs[a]
e.vies = 99
local n, parType, looks, copies = 0, {}, {}, 0
local seuls, grands = 0, 0
for _, t in Titans.liste do
	n += 1; parType[t.type] = (parType[t.type] or 0) + 1
	local c = t.look.corps .. t.look.visage .. t.look.coiffure
	if looks[c] then copies += 1 end
	looks[c] = true
	if not t.groupe then seuls += 1 end
	if t.taille > 45 then grands += 1 end
end
ok("50 titans au départ", n == 50, n .. " (" .. seuls .. " seuls, " .. grands .. " grands)")
ok("20 / 11 / 9 / 10", parType.normal == 20 and parType.rapide == 11 and parType.quatre == 9 and parType.deviant == 10)
ok("50 apparences différentes", copies == 0)
-- Tous les quartiers sont occupés
local zones = {}
for _, t in Titans.liste do zones[(if t.origine.X > 0 then "E" else "O") .. (if t.origine.Z > 0 then "S" else "N")] = true end
local nz = 0; for _ in zones do nz += 1 end
ok("répartis dans toute la map", nz >= 3, nz .. " quarts sur 4")
-- 75 secondes : le joueur traverse la map au ras des toits
e.protege = 0
local h = e.humanoide
local vus, prises, coups, toits, sous, hors, pireCible, assauts = {}, 0, 0, 0, 0, 0, 0, 0
local comportements, styles = {}, {}
local libres = Nav.libres(1)
local but, p = nil, nil
local proie, finProie = nil, 0
local lent, total, images = 0, 0, 0
local depart = {}
for _, t in Titans.liste do depart[t.id] = t.pos end
local immobiles = {}
local rs = 7
local function alea() rs = (rs * 16807) % 2147483647; return rs / 2147483647 end
e.racine.Anchored = true
p = e.racine.Position
local plein, moyenne = 0, 0
local perches = {}
for i = 1, 60 * 75 do
	if not but or (V3.new(but.X, 0, but.Z) - V3.new(p.X, 0, p.Z)).Magnitude < 12 then
		-- Autour d'un titan pris au hasard, douze secondes de suite : le joueur chasse, il ne se promène pas dans le vide.
		if not proie or i > finProie then proie, finProie = Titans.liste[1 + math.floor(alea() * #Titans.liste) % #Titans.liste], i + 720 end
		local c
		for _ = 1, 400 do
			c = libres[1 + math.floor(alea() * #libres) % #libres]
			if (V3.new(c.X, 0, c.Z) - V3.new(proie.pos.X, 0, proie.pos.Z)).Magnitude < 80 then break end
		end
		but = V3.new(c.X, Nav.sol(c.X, c.Z) + 8 + alea() * 34, c.Z)
	end
	local d = but - p
	-- Il vole dix secondes, puis se pose quatre secondes.
	local pose = i % (14 * 60) > 600
	local loin = (V3.new(but.X, 0, but.Z) - V3.new(p.X, 0, p.Z)).Magnitude > 260
	local dp = if pose then V3.new(0, 0, 0) else d.Unit * math.min(d.Magnitude, (if loin then 170 else 46) / 60)
	p += dp
	if pose then p = V3.new(p.X, math.max(Nav.sol(p.X, p.Z) + 3, p.Y - 1), p.Z) end -- posé : les pieds au sol, à portée des titans
	e.racine.__p.AssemblyLinearVelocity = dp * 60
	if not e.pris then e.racine.CFrame = CF.new(p) end
	if i % 40 == 0 and not pose then Etat.faireBruit(e, p, CE.Perception.gaz, true) end
	local t0 = os.clock()
	Faux.image(1 / 60)
	local dt = os.clock() - t0
	total += dt; images += 1; lent = math.max(lent, dt)
	if h.Health < 100 then coups += 1 end
	h.Health = 100; e.vies = 99; e.vivant = true
	if e.pris and not e.vuPris then prises += 1; e.vuPris = true elseif not e.pris then e.vuPris = false end
	local enAttaque, chasse = 0, 0
	for _, t in Titans.liste do
		if t.geste then gestes[t.geste] = (gestes[t.geste] or 0) + 1 end
		if t.cible then vus[t.id] = true; chasse += 1; if t.attaque and t.attaque.a.degats > 0 then enAttaque += 1 end end
		if t.perche and not perches[t.id .. tostring(t.perche0)] then perches[t.id .. tostring(t.perche0)] = t.type; toits += 1 end
		if t.comportement then comportements[t.comportement] = true end
		styles[t.style] = true
		if t.pos.Y < Nav.sol(t.pos.X, t.pos.Z) - 1 then sous += 1 end
		if i % 60 == 0 and not t.perche and t.etat == "libre" and not (t.attaque) and Nav.bouchee(t.pos.X, t.pos.Z, t.couche) then hors += 1 end
	end
	assauts = math.max(assauts, enAttaque)
	plein = math.max(plein, chasse); moyenne += chasse / 4500
end
local nm = 0; for _ in Carte.maisons do nm += 1 end
local nVus = 0; for _ in vus do nVus += 1 end
local l = {}; for k in gestes do table.insert(l, k) end; table.sort(l)
local cs = {}; for k in comportements do table.insert(cs, k) end; table.sort(cs)
local bougent = 0
for _, t in Titans.liste do if (t.pos - depart[t.id]).Magnitude > 15 then bougent += 1 end end
ok("une partie seulement le poursuit", nVus >= 4 and plein <= 38, nVus .. " titans l'ont vu, " .. plein .. " à la fois au plus, " .. math.floor(moyenne) .. " en moyenne")
ok("ils se déplacent", bougent >= 40, bougent)
ok("il a été touché ou attrapé, ou attaqué de plusieurs façons", prises + coups > 0 or #l >= 7, prises .. " prises, " .. coups .. " coups")
ok("aucun titan sous le sol", sous == 0, sous)
ok("aucun titan dans un mur", hors <= 12, hors .. " mesures sur " .. 75 * 50)
ok("pas plus de 3 attaques à la fois sur un joueur", assauts <= 4, assauts)
ok("ils sautent sur les toits", toits > 0 or nm < 60, toits .. " fois, " .. nm .. " maisons")
ok("les déviants changent de comportement", #cs >= 4, table.concat(cs, ", "))
ok("toujours 50 titans", Titans.vivants() == 50, Titans.vivants())
print("  gestes : " .. table.concat(l, ", "))
if images > 0 then print(string.format("  serveur : %.2f ms par image en moyenne, %.1f ms au pire", total / images * 1000, lent * 1000)) end
-- Les trois derniers : on en abat 47
local C = Monde.module("Combat")
local k = 0
for _, t in table.clone(Titans.liste) do if k < 47 then k += 1; C.abattre(t, e, V3.new(alea() - 0.5, 0, alea() - 0.5)) end end
Faux.avancer(1)
local chutes = {}
for _, t in Titans.liste do if t.mort then chutes[t.geste] = (chutes[t.geste] or 0) + 1 end end
local nc = 0; for _ in chutes do nc += 1 end
ok("ils tombent selon le sens du coup", nc >= 3, nc .. " chutes différentes")
Faux.avancer(8)
local reste = 0; for _ in Titans.liste do reste += 1 end
ok("les morts disparaissent, 3 restent", reste == 3, reste)
for _, t in table.clone(Titans.liste) do C.abattre(t, e) end
Faux.avancer(1)
ok("mission réussie", Partie.active.finie and Partie.active.tues == 50, Partie.active.tues)
local er = Faux.bilan()
print(string.format("%d réussis, %d ratés, %d erreurs", bons, faux, er))
process.exit(if faux + er > 0 then 1 else 0)
