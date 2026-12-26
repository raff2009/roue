--!nocheck
-- Essais du serveur seul : missions, boss, sérums, récompenses, sauvegarde.
local Monde = require("./monde")
local Faux = Monde.Faux
local roblox = require("@lune/roblox")
local V3 = roblox.Vector3
local process = require("@lune/process")
-- Une partie de l'essai par lancement, pour les faire tourner en même temps :
-- mission, defense, assaillant, feminin, cuirasse, colossal, serums, recompenses, boutique, simulation
local partie = process.args[1] or "mission"
local MAPS = { mission = "Rempart", defense = "Quartiers", assaillant = "Quartiers", feminin = "Foret", cuirasse = "VilleHaute", colossal = "Rempart", serums = "Essai", recompenses = "Rempart", boutique = "Rempart", coffres = "Rempart", simulation = "Essai" }
Monde.monter({ MAPS[partie] })
local RS = Faux.jeu:GetService("ReplicatedStorage")
local M = RS.Messages
local recu = {}
local function brancher(j)
	Faux.cote = j.__p.__cote
	recu[j] = {}
	-- Comme un vrai écran : il prévient quand il a fini de préparer les titans.
	M.Partie.OnClientEvent:Connect(function(quoi, fait, total)
		if quoi == "prepare" and fait == total then Faux.cote = j.__p.__cote; M.Demande:FireServer("monde"); Faux.cote = "serveur" end
	end)
	for _, n in { "Profil", "Groupe", "Partie", "Titan", "Combat", "Cable", "Forme", "Etat", "Magasin" } do
		M[n].OnClientEvent:Connect(function(...) table.insert(recu[j], { n, ... }) end)
	end
	Faux.cote = "serveur"
end
local function de(j, f, ...) Faux.cote = j.__p.__cote; M[f]:FireServer(...); Faux.cote = "serveur" end
local function dernier(j, canal, quoi) for i = #recu[j], 1, -1 do local x = recu[j][i]; if x[1] == canal and (quoi == nil or x[2] == quoi) then return x end end return nil end
local bons, faux = 0, 0
local function ok(nom, c, d) if c then bons += 1 else faux += 1 end print((if c then "  ok   " else "  RATÉ ") .. nom .. (if d then "  " .. tostring(d) else "")) end

local a, b = Faux.arriver("Alba", 1), Faux.arriver("Bruno", 2)
brancher(a); brancher(b)
Faux.avancer(1)
ok("profil reçu", dernier(a, "Profil") ~= nil)
ok("menu reçu", dernier(a, "Partie", "menu") ~= nil)
local Etat, Titans, Partie, Donnees = Monde.module("Etat"), Monde.module("Titans"), Monde.module("Partie"), Monde.module("Donnees")
local CC = Monde.config("Combat")
local Gardien = Monde.module("Gardien")
local sol = Monde.module("Navigation").sol
local ea, eb
local T0 = os.clock()
local function poser(e, p) Gardien.libere(e.joueur, 2); e.racine.CFrame = roblox.CFrame.new(p) end
-- vole vers la nuque à 150 studs/s
local function foncer(e, t, zone, vitesse)
	Gardien.libere(e.joueur, 0.1)
	e.racine.Anchored = true
	local dir = V3.new(math.sin(t.lacet + 0.6), 0.1, math.cos(t.lacet + 0.6)).Unit
	for i = 30, 0, -1 do
		local p = Titans.point(t, zone)
		e.racine.CFrame = roblox.CFrame.new(p + dir * (i * vitesse / 60 + 5))
		Faux.image(1 / 60)
	end
	de(e.joueur, "Action", "frapper", { id = t.id, zone = zone, vitesse = vitesse, position = e.racine.Position })
	Faux.avancer(0.3)
	e.racine.Anchored = false
end
local function lancer(r)
	de(a, "Demande", "creer", r, true); Faux.avancer(0.3)
	de(a, "Demande", "lancer"); Faux.avancer(5)
	ea = Etat.joueurs[a]
	ea.protege = 1e12
end
if partie == "mission" then
-- Groupe et code
de(a, "Demande", "creer", { mode = "mission", objectif = "elimination", id = "rempart", rang = "C" }, true)
Faux.avancer(0.3)
local g = dernier(a, "Groupe", "groupe")
ok("groupe créé", g ~= nil, g and g[3].code)
de(b, "Demande", "rejoindre", string.lower(g[3].code))
Faux.avancer(0.3)
ok("ami rejoint avec le code", #dernier(a, "Groupe", "groupe")[3].membres == 2)
de(a, "Demande", "lancer"); Faux.avancer(0.3)
ok("impossible de lancer si pas prêt", dernier(a, "Groupe", "erreur") ~= nil)
de(b, "Demande", "pret", true); Faux.avancer(0.3)
de(a, "Demande", "lancer")
Faux.avancer(6)
ok("mission lancée", dernier(b, "Partie", "debut") ~= nil)
if not dernier(b, "Partie", "debut") then Faux.bilan() process.exit(1) end
ea, eb = Etat.joueurs[a], Etat.joueurs[b]
ok("personnages debout", ea.vivant and eb.vivant, ea.racine.Position)
ok("équipement posé", ea.perso:FindFirstChild("Equipement") ~= nil, #ea.perso.Equipement:GetDescendants() .. " objets")
-- Tous là dès la première seconde, tous différents, loin du départ
local CE = Monde.config("Ennemis")
local n0, parType, looks, copies, pres = 0, {}, {}, 0, 1e9
local depart = Partie.active.map.depart.Position
for _, t in Titans.liste do
	n0 += 1
	parType[t.type] = (parType[t.type] or 0) + 1
	local cle = t.look.corps .. t.look.visage .. t.look.coiffure
	if looks[cle] then copies += 1 end
	looks[cle] = true
	pres = math.min(pres, math.sqrt((t.origine.X - depart.X) ^ 2 + (t.origine.Z - depart.Z) ^ 2))
end
ok("20 titans présents dès le début", n0 == 20, n0)
ok("14 normaux, 3 rapides, 2 quatre pattes, 1 déviant", parType.normal == 14 and parType.rapide == 3 and parType.quatre == 2 and parType.deviant == 1)
ok("deux titans ne se ressemblent jamais", copies == 0)
ok("aucun à moins de 150 studs du départ", pres >= 150, math.floor(pres))
ok("20 et 35 et 50 au total", Monde.config("Missions").Rangs.C.titans == 20 and Monde.config("Missions").Rangs.B.titans == 35 and Monde.config("Missions").Rangs.A.titans == 50)
-- Personne en vue : ils errent, et les joueurs sont trop loin pour être repérés
poser(ea, V3.new(0, 900, 0)); poser(eb, V3.new(0, 900, 0)); ea.racine.Anchored = true; eb.racine.Anchored = true
ea.vivant = false; eb.vivant = false
local bouge = {}
for _, t in Titans.liste do bouge[t.id] = t.pos end
Faux.avancer(14)
local n, vus, tot = 0, 0, 0
for _, t in Titans.liste do
	tot += 1
	if (t.pos - bouge[t.id]).Magnitude > 8 then n += 1 end
	if t.cible then vus += 1 end
end
ok("sans joueur en vue, ils se promènent", n >= 12 and vus == 0, n .. " ont bougé, " .. vus .. " ont une cible")
ok("aucun titan de plus en cours de mission", tot == 20, tot)
ea.vivant = true; eb.vivant = true
-- Un joueur devant un titan : il le fixe puis court vers lui
local seul, p0
local Nav = Monde.module("Navigation")
for _, t in Titans.liste do
	local face = roblox.CFrame.Angles(0, t.lacet, 0):VectorToWorldSpace(V3.new(0, 0, -1))
	local p = t.pos + face * 70
	if t.type == "normal" and t.etat == "libre" and not t.attaque and Nav.libre(t.pos, p, 2) then seul, p0 = t, p break end
end
poser(ea, V3.new(p0.X, sol(p0.X, p0.Z) + 3, p0.Z))
local vuEn, courtEn
for i = 1, 40 do
	Faux.avancer(0.1)
	if not vuEn and seul.cible == ea then vuEn = i / 10 end
	if not courtEn and seul.vitesse > seul.marche * 1.4 then courtEn = i / 10 end
end
ok("il repère le joueur devant lui", vuEn ~= nil, vuEn)
ok("puis il court vers lui", courtEn ~= nil and courtEn - vuEn >= 0.3, courtEn)
poser(ea, V3.new(60, sol(60, -100) + 3, -100)); poser(eb, V3.new(-60, sol(-60, 60) + 3, 60))
local function touche() return dernier(a, "Combat", "degats") or dernier(b, "Combat", "degats") or dernier(a, "Combat", "pris") or dernier(b, "Combat", "pris") end
for _ = 1, 60 do if not touche() then Faux.avancer(1) end end
ok("un joueur a pris des coups ou a été attrapé", touche())
-- Combat : triche refusée, vrai coup accepté
local function vivant() for _, t in Titans.liste do if not t.mort then return t end end end
ea.protege, eb.protege = os.clock() + 1e9, 1e12
ea.protege = 1e12
local t = vivant()
poser(ea, V3.new(400, 60, 400)); Faux.avancer(2.5)
local v0 = t.vie
de(a, "Action", "frapper", { id = t.id, zone = "nuque", vitesse = 200, position = Titans.point(t, "nuque") })
Faux.avancer(0.3)
ok("coup à distance refusé", t.vie == v0)
foncer(ea, t, "jambeG", 150)
ok("jambe tranchée : à genoux", t.etat == "genoux", t.etat .. " " .. t.taille)
foncer(ea, t, "yeux", 120)
t = nil
for _, x in Titans.liste do if not x.mort and x.etat ~= "genoux" then t = x end end
foncer(ea, t, "yeux", 120)
ok("yeux touchés : aveugle", t.etat == "aveugle", t.etat)
local avant = Partie.active.tues
for _ = 1, 3 do if not t.mort then foncer(ea, t, "nuque", 170) end end
ok("nuque tranchée : mort", t.mort and Partie.active.tues == avant + 1, dernier(a, "Combat", "coup")[6])
ok("jauge de sérum gagnée", ea.jauge > 0, ea.jauge)
ok("lames usées", ea.lame < 100, ea.lame)
de(a, "Action", "recharger"); Faux.avancer(1)
ok("lames changées", ea.lame == 100 and ea.paires == CC.Paires - 1)
-- Fin de mission
ea.actif, eb.actif = 1e6, 1e6
local garde = 0
while not Partie.active.finie and garde < 400 do
	garde += 1
	for _, x in table.clone(Titans.liste) do if not x.mort then Monde.module("Combat").abattre(x, if garde % 3 == 0 then eb else ea) end end
	Faux.avancer(0.5)
end
ok("mission gagnée", Partie.active.finie and dernier(a, "Partie", "fin")[3] == true, Partie.active.tues .. " titans, " .. math.floor(garde * 0.5) .. " s")
Faux.avancer(4)
local res = dernier(a, "Partie", "resultats")
ok("résultats reçus", res ~= nil and res[3].gain.or_ >= 200 and res[3].gain.etoiles ~= nil, res and (res[3].gain.or_ .. " or, " .. res[3].gain.etoiles.nombre .. " étoiles, " .. #res[3].gain.lots .. " lots"))
ok("or sauvegardé", Faux.disque[Monde.config("General").CleSauvegarde]["j_1"].profil.or_ >= 100)
de(a, "Demande", "retour"); de(b, "Demande", "retour"); Faux.avancer(1)
ok("retour au menu et map rangée", Partie.active == nil and Faux.workspace:FindFirstChild("Map") == nil)
end

-- Défense
if partie == "defense" then
lancer({ mode = "mission", objectif = "defense", id = "quartiers", rang = "B" })
poser(ea, Partie.active.map.depart.Position + V3.new(0, 4, 0))
local g2 = 0
while not Partie.active.finie and g2 < 300 do g2 += 1; Faux.avancer(1) end
ok("défense perdue si on ne fait rien", Partie.active.finie and dernier(a, "Partie", "fin")[3] == false, dernier(a, "Partie", "fin")[4] .. " en " .. math.floor(Partie.active.fin - Partie.active.debut) .. " s")
Faux.avancer(4)
de(a, "Demande", "rejouer"); Faux.avancer(8)
ea = Etat.joueurs[a]; ea.protege = 1e12
g2 = 0
while not Partie.active.finie and g2 < 300 do
	g2 += 1; Faux.avancer(0.5)
	for _, x in table.clone(Titans.liste) do if not x.mort then Monde.module("Combat").abattre(x, ea) end end
end
ok("défense gagnée", dernier(a, "Partie", "fin")[3] == true, Partie.active.tues .. " titans")
Faux.avancer(4); de(a, "Demande", "retour"); Faux.avancer(1)

end

-- Raids
if Monde.config("Raids").Boss[partie] then
	local id = partie
	lancer({ mode = "raid", id = id, rang = "C" })
	local p = Partie.active
	local boss = p.boss
	ok("raid " .. id .. " : boss présent", boss ~= nil and not boss.mort, boss.taille .. " studs, " .. boss.vie .. " vie")
	local gestes = {}
	Faux.latence = 0
	ea.protege = 0
	local degats = 0
	local h = ea.humanoide
	ea.racine.Anchored = true
	for i = 1, 60 * 45 do
		-- tourne autour du boss
		local a1 = i / 60 * (if id == "colossal" then 0.25 else 0.7)
		local y = boss.taille * (0.25 + 0.6 * (0.5 + 0.5 * math.sin(i / 60 * 0.5)))
		if ea.vivant and not ea.pris then
			ea.racine.CFrame = roblox.CFrame.new(boss.pos + V3.new(math.cos(a1) * boss.taille * 0.5, y, math.sin(a1) * boss.taille * 0.5))
			ea.racine.__p.AssemblyLinearVelocity = V3.new(80, 0, 0)
		end
		ea.vies = 4
		if i == 120 then de(a, "Cable", "G", "accroche", boss.pos + V3.new(0, 30, 0), boss.id, 3) end
		Faux.image(1 / 60)
		if h.Health < 100 then degats += 100 - h.Health; h.Health = 100 end
		if boss.geste then gestes[boss.geste] = true end
		if i == 60 * 15 then boss.vie = boss.vieMax * 0.6 elseif i == 60 * 28 then boss.vie = boss.vieMax * 0.28 end
	end
	local l = {}
	for k in gestes do table.insert(l, k) end
	table.sort(l)
	ok("raid " .. id .. " : phase 3 atteinte", boss.boss.phase == 3)
	ok("raid " .. id .. " : il frappe", degats > 0 or dernier(a, "Combat", "pris"), math.floor(degats) .. " dégâts — " .. table.concat(l, ", "))
	-- coup final par le vrai chemin
	ea.protege = 1e12
	if id == "cuirasse" then
		boss.boss.annuler()
		foncer(ea, boss, "nuque", 180)
		ok("cuirassé : la lame rebondit", dernier(a, "Combat", "coup")[5] == "rebond")
		for _, z in { "jambeG", "jambeD" } do for _ = 1, 3 do ea.lame = 100; foncer(ea, boss, z, 190) end end
		ok("cuirassé : armure ouverte", dernier(a, "Titan", "boss") and boss.etat == "genoux", boss.etat)
	end
	local essais = 0
	while not boss.mort and essais < 60 do essais += 1; ea.lame = 100; ea.vies = 4; if boss.vie > 200 then boss.vie = 200; ea.stats.degats = 9999 end; foncer(ea, boss, "nuque", 190) end
	ok("raid " .. id .. " gagné", boss.mort and p.finie, essais .. " coups")
	Faux.avancer(4)
	ok("raid " .. id .. " : récompenses", dernier(a, "Partie", "resultats")[3].gain.merite == true)
	de(a, "Demande", "retour"); Faux.avancer(1)
end

-- Sérums : toutes les formes
if partie == "serums" then
de(a, "Demande", "essai"); Faux.avancer(5)
local CF7 = Monde.config("Formes")
do -- Le choix des capacités : trois différentes, connues, pour un titan connu. Tout le reste est refusé.
	local p = Monde.module("Donnees").de(a)
	de(a, "Demande", "capacites", "bestial", "TEA"); Faux.avancer(0.3)
	ok("choix de capacités gardé", p.capacites.bestial == "TEA", p.capacites.bestial)
	for _, x in { "TTT", "AEX", "AE", "AERT", 5, {}, "aer" } do de(a, "Demande", "capacites", "bestial", x); Faux.avancer(0.3) end
	de(a, "Demande", "capacites", "dragon", "AER"); de(a, "Demande", "capacites", nil, nil); Faux.avancer(0.3)
	ok("choix faux refusés", p.capacites.bestial == "TEA" and p.capacites.dragon == nil)
	de(a, "Demande", "capacites", "bestial", "AER"); Faux.avancer(0.3)
end
for _, id in { "assaillant", "feminin", "cuirasse", "colossal", "marteau", "bestial" } do
	ea = Etat.joueurs[a]; ea.protege = 0
	de(a, "Demande", "serum", id); Faux.avancer(0.2)
	ea.jauge = 1
	poser(ea, V3.new(60, sol(60, -100) + 3, -100)); Faux.avancer(0.3)
	de(a, "Action", "serum", V3.new(0, 0, -1)); de(a, "Action", "serum", V3.new(0, 0, -1))
	Faux.avancer(2)
	local vies = ea.vies
	ok(id .. " : invulnérable pendant la scène", ea.forme == nil and ea.vivant and ea.vies == vies)
	Faux.avancer(Monde.config("TransformationConfig").duree(id, id == "colossal") - 1.5)
	ok("transformation " .. id, ea.forme ~= nil and ea.forme.id == id)
	local f = ea.forme
	if f then
		local forme, K = CF7.Formes[id], CF7.Capacites[id]
		local function cible(dist, vie) local x = Titans.creer({ modele = "colossal", type = "normal", taille = 36, vie = vie or 90000, marche = 1, course = 1, rotation = 1, position = ea.racine.Position + V3.new(0, 0, -forme.taille * dist), attaques = {}, fixe = true }); Faux.avancer(0.4); return x end
		ea.racine.CFrame = roblox.CFrame.new(ea.racine.Position); ea.racine.Anchored = true
		local x = cible(0.35)
		local v = x.vie
		for _, coup in (if id == "colossal" then forme.sol else forme.coups) do de(a, "Action", "coupForme", coup, if id == "colossal" then -1 else -0.2, false); Faux.avancer(math.max(1.6, 1.4 / forme.rythme)) end
		ok("coups " .. id, x.vie < v or x.mort, v .. " -> " .. x.vie)
		-- La garde arrête une partie des dégâts.
		de(a, "Action", "garde", true); Faux.avancer(0.4)
		ok("garde " .. id, f.garde == true or (f.garde ~= nil and f.garde ~= false), tostring(f.garde))
		de(a, "Action", "garde", false); Faux.avancer(0.3)
		-- Chaque capacité : part, coûte de l'énergie, a une recharge, et fait quelque chose.
		f.energie, f.attentes = 100, { A = 0, E = 0, R = 0, T = 0 }
		de(a, "Action", "pouvoir", "T", x.pos, 1); Faux.avancer(0.1)
		ok(id .. " : une capacité qui n'est dans aucune case est refusée", f.energie >= 99.9 and f.attentes.T == 0, f.energie)
		for _, t in (if id == "colossal" then { "A", "E", "T", "R" } else { "A", "T", "E", "R" }) do
			f.cases = if t == "T" then { "A", "E", "T" } else { "A", "E", "R" }
			if not ea.forme then break end
			Titans.vider(); Faux.avancer(0.3)
			x = cible(if id == "bestial" and t == "A" then 2 else 0.45)
			f.energie, f.attentes = 100, { A = 0, E = 0, R = 0, T = 0 }
			if id == "marteau" and t == "R" then f.arme = f.arme or "epee" end
			local v0, e0 = x.vie, f.energie
			de(a, "Action", "pouvoir", t, x.pos + V3.new(0, x.taille * 0.6, 0), 1); Faux.avancer(0.1)
			ok(id .. " " .. t .. " (" .. K[t].nom .. ") part et coûte", f.energie < e0 - K[t].cout * 0.5, e0 .. " -> " .. math.floor(f.energie))
			local e1 = f.energie
			f.energie = 100
			if not (id == "cuirasse" and t == "A") then
				de(a, "Action", "pouvoir", t, x.pos, 1); Faux.avancer(0.1)
				ok(id .. " " .. t .. " : recharge respectée", f.energie >= 99, f.energie .. " / " .. e1)
			end
			Faux.avancer(1.4)
			if id == "cuirasse" and t == "A" then de(a, "Action", "pouvoir", "A", ea.racine.Position + V3.new(0, 0, -300), 1) end
			Faux.avancer(3.6)
			local degats = not ({ ["assaillant A"] = 1, ["assaillant E"] = 1, ["cuirasse R"] = 1, ["feminin E"] = 1, ["marteau A"] = 1, ["marteau E"] = 1, ["bestial E"] = 1 })[id .. " " .. t]
			if degats then ok(id .. " " .. t .. " touche", x.vie < v0 or x.mort, v0 .. " -> " .. x.vie) end
			if id == "colossal" and t == "R" then ok("l'explosion met fin à la forme", ea.forme == nil and ea.vivant); break end
			f.energie = 5; f.attentes = { A = 0, E = 0, R = 0, T = 0 }
			de(a, "Action", "pouvoir", t, x.pos, 1); Faux.avancer(0.1)
			if not ({ ["cuirasse A"] = 1 })[id .. " " .. t] then ok(id .. " " .. t .. " : refusé sans énergie", f.energie >= 5, f.energie) end
			Faux.avancer(1)
		end
		Titans.vider()
		if id == "assaillant" then Faux.avancer(5) end -- la fatigue après la rage
		if ea.forme then de(a, "Action", "finirForme"); Faux.avancer(1)
			ok("sortie " .. id .. " : accroupi, pas encore dehors", ea.forme ~= nil and ea.forme.sort == true)
			de(a, "Action", "pouvoir", "A", ea.racine.Position, 1); de(a, "Action", "finirForme"); Faux.avancer(2.4) end
		ok("fin de forme " .. id, ea.forme == nil and ea.vivant)
		ea.racine.Anchored = false
		Faux.avancer(1)
	end
end
end
-- Tire n missions par rang et compte les sérums. « tests/serveur simulation B » : un million pour un seul rang.
local function simuler(n, seul)
	local Tirage = Monde.module("Tirage")
	local alea = Faux.env.Random.new(4242)
	for _, x in { { "C", 0 }, { "B", 0.001 }, { "A", 0.003 } } do if not seul or seul == x[1] then
		local total, par
		Faux.env.task.spawn(function() total, par = Tirage.simuler(x[1], n, alea, Tirage.serums()) end)
		while not total do Faux.avancer(0.05) end
		local l, mini, maxi = {}, 1e9, 0
		for _, id in Tirage.serums() do table.insert(l, id .. " " .. par[id]); mini = math.min(mini, par[id]); maxi = math.max(maxi, par[id]) end
		local prevu = n * x[2]
		ok("simulation rang " .. x[1] .. " : " .. n .. " missions", math.abs(total - prevu) <= 4 * math.sqrt(prevu) and maxi - mini <= 8 * math.sqrt(prevu / 7 + 1), total .. " sérums (" .. table.concat(l, ", ") .. ")")
	end end
end
if partie == "simulation" then
	for _, id in Monde.config("Formes").Ordre do Faux.nouvelle("MeshPart", Monde.modeles).__nom = "serum_" .. id end
	simuler(1000000, process.args[2])
end
-- Récompenses, boutique, pass, quêtes
if partie == "recompenses" then
	local alea = Faux.env.Random.new(4242)
	local Tirage, Recompenses, Magasin, Boutique, CR = Monde.module("Tirage"), Monde.module("Recompenses"), Monde.module("Magasin"), Monde.config("Boutique"), Monde.config("Recompenses")
	local function serum(id) local d = Monde.modeles:FindFirstChild("serum_" .. id) or Faux.nouvelle("MeshPart", Monde.modeles); d.__nom = "serum_" .. id; return d end
	ok("aucun modèle de sérum : aucun tirage", #Tirage.serums() == 0)
	for _, id in { "assaillant", "feminin", "cuirasse", "colossal", "bestial" } do serum(id) end
	ok("sérum sans modèle ignoré", #Tirage.serums() == 5 and not table.find(Tirage.serums(), "marteau"))
	serum("marteau")
	ok("modèle ajouté : il entre dans le tirage", #Tirage.serums() == 6)
	simuler(20000)
	-- Chaque ligne du tableau
	for rang, r in CR.Rangs do
		local c, p2, s, k = 0, 0, 0, {}
		for _ = 1, 40000 do local q = Tirage.mission(rang, alea, {}, 0); c += if q.cristaux > 0 then 1 else 0; p2 += if q.potion then 1 else 0; s += if q.materiel then 1 else 0; if q.skin then local x = Boutique.Objets[q.skin].rarete; k[x] = (k[x] or 0) + 1 end end
		local function pres(k, chance) return math.abs(k / 40000 - chance) < 0.006 end
		local bon, dit = true, ""
		for _, x in Boutique.Raretes do bon = bon and pres(k[x] or 0, r.skins[x] or 0) and (r.skins[x] ~= nil or k[x] == nil); dit ..= string.format(", skin %s %.2f %%", x, (k[x] or 0) / 400) end
		ok("chances du rang " .. rang, bon and pres(c, r.cristaux.chance) and pres(p2, r.potion) and pres(s, r.materiel.chance), string.format("cristaux %.1f %%, potion %.1f %%, matériel %.1f %%", c / 400, p2 / 400, s / 400) .. dit)
	end
	for id, o in Boutique.Objets do if o.exclusif and (table.find(Tirage.objets(o.rarete), id)) then ok("objet exclusif jamais tiré", false, id) end end
	-- Une vraie mission, gagnée
	local pa = Donnees.de(a)
	ok("sauvegarde neuve", pa.version == 2 and next(pa.serums) == nil and pa.or_ == 0)
	local function mission(rang, victoire, avant)
		lancer({ mode = "mission", objectif = "elimination", id = "rempart", rang = rang })
		ea.actif = 1e6
		if avant then avant() end
		pa.famille = nil -- sans bonus de famille : les comptes sont exacts
		Partie.terminer(victoire ~= false, "essai")
	end
	mission("C", true, function() ea.stats.nuques = 20 end)
	ok("payé tout de suite, avant l'animation", pa.or_ > 0, pa.or_ .. " or")
	Faux.avancer(4)
	local g3 = dernier(a, "Partie", "resultats")[3].gain
	ok("3 étoiles : temps, titans, aucune chute", g3.etoiles.nombre == 3 and g3.bonus.etoiles == 1.5)
	ok("première victoire du jour doublée", g3.bonus.jour == 2 and g3.or_ == 300 and g3.xp == 150, g3.or_ .. " or, " .. g3.xp .. " XP")
	ok("rang C : jamais de sérum", g3.serum == nil)
	local or1 = pa.or_
	ok("jamais payé deux fois la même mission", Recompenses.donner(ea, Partie.active.reglages, true, 1, nil, { id = Partie.active.id, temps = 10, total = 20, joueurs = 1 }) == nil and pa.or_ == or1)
	de(a, "Demande", "retour"); Faux.avancer(1)
	-- Une chute, plus lent : moins d'étoiles
	mission("C", true, function() ea.stats.nuques = 0; ea.stats.morts = 2 end); Faux.avancer(4)
	g3 = dernier(a, "Partie", "resultats")[3].gain
	ok("1 étoile : pas de bonus", g3.etoiles.nombre == 1 and g3.or_ == 100 and g3.bonus.jour == nil, g3.or_)
	de(a, "Demande", "retour"); Faux.avancer(1)
	-- Rang A fermé (hors Studio)
	CR.RangALibreDansStudio = false
	de(a, "Demande", "creer", { mode = "mission", objectif = "elimination", id = "rempart", rang = "A" }, true); Faux.avancer(0.3)
	ok("rang A fermé au début", dernier(a, "Groupe", "erreur") ~= nil and string.find(dernier(a, "Groupe", "erreur")[3], "10 missions") ~= nil, dernier(a, "Groupe", "erreur")[3])
	de(a, "Demande", "creer", { mode = "mission", objectif = "elimination", id = "rempart", rang = "C" }, true); Faux.avancer(0.3)
	de(a, "Demande", "regler", { mode = "mission", objectif = "elimination", id = "rempart", rang = "A" }); Faux.avancer(0.3)
	ok("rang A refusé aussi dans le salon", dernier(a, "Groupe", "groupe")[3].reglages.rang == "C")
	pa.stats.missionsB = 10
	de(a, "Demande", "regler", { mode = "mission", objectif = "elimination", id = "rempart", rang = "A" }); Faux.avancer(0.3)
	ok("rang A ouvert après 10 missions B", dernier(a, "Groupe", "groupe")[3].reglages.rang == "A")
	de(a, "Demande", "quitter"); Faux.avancer(0.3)
	-- Sérum : sauvegardé tout de suite, noté, annoncé, jamais perdu
	local disque = Faux.disque[Monde.config("General").CleSauvegarde]
	Recompenses.force[a] = "bestial"
	Faux.pannes = 2
	mission("B", true); Faux.avancer(12)
	ok("sérum enregistré malgré deux pannes", disque["j_1"].profil and disque["j_1"].profil.serums.bestial == 1 or disque["j_1"].serums and disque["j_1"].serums.bestial == 1)
	ok("sérum dans l'inventaire", pa.serums.bestial == 1)
	Faux.avancer(3 + Monde.config("Mouvements").Scenes.victoire) -- l'annonce attend la scène de victoire et la mallette
	ok("annoncé à tout le serveur", dernier(b, "Partie", "annonce") ~= nil and dernier(b, "Partie", "annonce")[4] == "bestial")
	local jr = Faux.disque["Vertige_Journal_Serums"]["j_1"]
	ok("noté dans le journal", jr and #jr == 1 and jr[1].titan == "bestial" and jr[1].rang == "B" and jr[1].date > 0)
	Recompenses.force[a] = "bestial"
	de(a, "Demande", "retour"); Faux.avancer(1)
	mission("B", true); Faux.avancer(5)
	ok("doublon : la quantité augmente", pa.serums.bestial == 2, pa.serums.bestial)
	de(a, "Demande", "retour"); Faux.avancer(1)
	-- Immobile, puis défaite
	lancer({ mode = "mission", objectif = "elimination", id = "rempart", rang = "C" })
	ea.racine.Anchored = true; Faux.avancer(40); ea.actif = 1; or1 = pa.or_
	Partie.terminer(true, "essai"); Faux.avancer(4)
	ok("joueur inactif : rien", dernier(a, "Partie", "resultats")[3].gain.refus == "inactif" and pa.or_ == or1)
	de(a, "Demande", "retour"); Faux.avancer(1)
	mission("C", false, function() Partie.active.tues = 10 end); Faux.avancer(4)
	g3 = dernier(a, "Partie", "resultats")[3].gain
	ok("défaite : une petite part", g3.or_ > 0 and g3.or_ < 60 and g3.etoiles == nil and #g3.lots == 0, g3.or_)
	de(a, "Demande", "retour"); Faux.avancer(1)
	-- Partir juste après la victoire : rien n'est perdu
	Recompenses.force[a] = "marteau"
	mission("B", true); Faux.avancer(0.5)
	de(a, "Demande", "retour"); Faux.avancer(1)
	ok("parti pendant l'animation : sérum gardé", pa.serums.marteau == 1)

end
if partie == "boutique" then
	local Recompenses, Magasin, Boutique = Monde.module("Recompenses"), Monde.module("Magasin"), Monde.config("Boutique")
	local pa, or1, g3 = Donnees.de(a), 0, nil
	local function mission(rang, victoire, avant)
		lancer({ mode = "mission", objectif = "elimination", id = "rempart", rang = rang })
		ea.actif = 1e6
		if avant then avant() end
		pa.famille = nil
		Partie.terminer(victoire ~= false, "essai")
	end
	-- Boutique
	pa.or_, pa.cristaux, pa.potions = 400, 0, {}
	de(a, "Demande", "acheter", "potion_or_15"); Faux.avancer(0.3)
	ok("achat en or", pa.potions.potion_or_15 == 1 and pa.or_ == 100, pa.or_)
	de(a, "Demande", "acheter", "potion_or_15"); Faux.avancer(0.3)
	ok("pas assez d'or", pa.potions.potion_or_15 == 1 and dernier(a, "Magasin", "manque")[3] == "or_" and dernier(a, "Magasin", "manque")[4] == 200)
	de(a, "Demande", "acheter", "lames_vertige"); de(a, "Demande", "acheter", "oni"); de(a, "Demande", "acheter", "nimporte"); Faux.avancer(0.3)
	ok("objets hors vente refusés", not pa.objets.lames_vertige and not pa.objets.oni and pa.or_ == 100)
	-- Skins : un seul par catégorie, connu de tous
	de(a, "Demande", "equiper", "oni"); Faux.avancer(0.3)
	ok("skin non possédé refusé", pa.equipe.skin_assaillant == nil)
	pa.objets.oni, pa.objets.metal, pa.objets.camo_feu, pa.objets.odm_or = true, true, true, true
	for _, id in { "oni", "camo_feu", "odm_or", "metal" } do de(a, "Demande", "equiper", id); Faux.avancer(0.3) end
	ok("skins équipés", pa.equipe.skin_assaillant == "metal" and pa.equipe.skin_titan == nil and pa.equipe.skin_lames == "camo_feu" and pa.equipe.skin_equipement == "odm_or")
	ok("skins connus de tous", a:GetAttribute("Skin_assaillant") == "metal" and a:GetAttribute("Skin_bestial") == nil and a:GetAttribute("Skin_colossal") == nil and a:GetAttribute("Skin_lames") == "camo_feu" and a:GetAttribute("Skin_equipement") == "odm_or" and a:GetAttribute("Skin_sac") == nil)
	de(a, "Demande", "equiper", "metal"); Faux.avancer(0.3)
	ok("skin retiré", pa.equipe.skin_assaillant == nil and a:GetAttribute("Skin_assaillant") == nil)
	-- Potions
	pa.potions = { potion_or_15 = 2 }
	de(a, "Demande", "utiliser", "potion_or_15"); Faux.avancer(0.2); de(a, "Demande", "utiliser", "potion_or_15"); Faux.avancer(0.2)
	ok("durées additionnées", pa.actives.or_ > 1790 and pa.actives.or_ <= 1800 and pa.potions.potion_or_15 == nil, pa.actives.or_)
	pa.jour = 1e9
	mission("C", true, function() ea.stats.morts = 3; ea.stats.nuques = 0 end); Faux.avancer(4)
	g3 = dernier(a, "Partie", "resultats")[3].gain
	ok("potion : or doublé, pas l'XP", g3.or_ == 200 and g3.xp == 50, g3.or_ .. " / " .. g3.xp)
	de(a, "Demande", "retour"); Faux.avancer(1)
	-- Robux
	local GPD = Faux.env.Enum.ProductPurchaseDecision
	local recu1 = { PlayerId = 1, ProductId = 111, PurchaseId = "achat-1" }
	-- Le produit doit être connu au démarrage : on l'ajoute comme le ferait Config.
	Magasin.connaitre("or_500", 111)
	or1 = pa.or_
	local r1, r2
	Faux.env.task.spawn(function() r1 = Magasin.recu(recu1) end); Faux.avancer(1)
	Faux.env.task.spawn(function() r2 = Magasin.recu(recu1) end); Faux.avancer(1)
	ok("achat donné une seule fois", pa.or_ == or1 + 500 and r1 == GPD.PurchaseGranted and r2 == GPD.PurchaseGranted, pa.or_ - or1)
	Faux.pannes = 50
	local r3; Faux.env.task.spawn(function() r3 = Magasin.recu({ PlayerId = 1, ProductId = 111, PurchaseId = "achat-2" }) end); Faux.avancer(40)
	ok("sauvegarde en panne : Roblox rappellera", r3 == GPD.NotProcessedYet)
	Faux.pannes = 0
	Faux.env.task.spawn(function() r3 = Magasin.recu({ PlayerId = 1, ProductId = 111, PurchaseId = "achat-2" }) end); Faux.avancer(1)
	ok("puis donné, une seule fois", r3 == GPD.PurchaseGranted and pa.or_ == or1 + 1000, pa.or_ - or1)
	ok("produit inconnu ou joueur absent", Magasin.recu({ PlayerId = 1, ProductId = 5, PurchaseId = "x" }) == GPD.NotProcessedYet and Magasin.recu({ PlayerId = 99, ProductId = 111, PurchaseId = "y" }) == GPD.NotProcessedYet)
	-- Pass
	pa.pass.xp = 320 * 4 + 10; pa.pass.gratuits, pa.pass.premiums = {}, {}
	de(a, "Demande", "pass", 5, true); de(a, "Demande", "pass", 6, false); de(a, "Demande", "pass", 1.5, false); Faux.avancer(0.3)
	ok("premium et niveaux trop hauts refusés", next(pa.pass.premiums) == nil and next(pa.pass.gratuits) == nil)
	or1 = pa.or_; de(a, "Demande", "pass", 1, false); Faux.avancer(0.2); de(a, "Demande", "pass", 1, false); Faux.avancer(0.2)
	ok("un niveau pris une seule fois", pa.or_ == or1 + 100)
	de(a, "Demande", "essayerProduit", "pass_1"); Faux.avancer(0.3)
	ok("premium acheté", pa.premiums["1"] == true)
	de(a, "Demande", "pass", nil); Faux.avancer(0.3)
	ok("tout récupérer, rétroactif", pa.pass.premiums["1"] and pa.pass.gratuits["5"])
	ok("une case vide (« Bientôt ») reste à prendre", pa.pass.premiums["5"] == nil)
	pa.pass.xp = 1e6
	ok("niveau maximum 50", Monde.module("Pass").niveau(pa) == 50)
	-- Quêtes
	local liste = Boutique.quetes(os.time())
	ok("6 quêtes différentes", #liste == 6)
	local q = liste[1]; Monde.module("Quetes").actuelles(pa); pa.quetes.prises = {}; pa.quetes.progres = { [q.id] = q.but - 1 }
	or1 = pa.or_; de(a, "Demande", "quete", q.id); Faux.avancer(0.2)
	ok("quête pas finie : rien", pa.or_ == or1)
	Monde.module("Quetes").compter(pa, { [q.compte] = 3 })
	de(a, "Demande", "quete", q.id); Faux.avancer(0.2); de(a, "Demande", "quete", q.id); Faux.avancer(0.2)
	ok("quête finie : payée une fois", pa.or_ == or1 + q.or_, q.texte)
	-- Raid inchangé
	-- Entre deux saisons : le pass attend, rien ne casse
	Faux.date = 2e9; de(a, "Demande", "pass", nil); Faux.avancer(0.3); Faux.date = nil
	-- Ancienne sauvegarde
	Faux.partir(b); Faux.avancer(2)
	local cle = Monde.config("General").CleSauvegarde
	Faux.disque[cle]["j_2"] = { profil = { version = 1, or_ = 777, cristaux = 3, niveau = 4, xp = 10, objets = { cape_suie = true, titan_braises = true, lames_bleuies = true }, equipe = { cape = "cape_suie", skin_assaillant = "titan_braises", lames = "lames_bleuies" }, serums = { feminin = true, machoire = 2 }, serum = "feminin", pitie = 6, scenes = {}, options = { volume = 0.4 }, stats = { titans = 9, missions = 2, raids = 1, plusGrosCoup = 88 } } }
	b = Faux.arriver("Bruno", 2); brancher(b); Faux.avancer(2)
	local pb = Donnees.de(b)
	ok("anciens skins et Titan Mâchoire retirés sans rien casser", pb.objets.cape_suie == nil and pb.objets.titan_braises == nil and pb.equipe.cape == nil and pb.equipe.skin_assaillant == nil and pb.serums.machoire == nil and pb.objets.lames_bleuies == true)
	ok("ancienne sauvegarde gardée", pb.or_ == 777 and pb.niveau == 4 and pb.serums.feminin == 1 and pb.equipe.lames == "lames_bleuies" and pb.options.volume == 0.4 and pb.pitie == 6 and pb.stats.missionsB == 0 and pb.pass.saison == 1)
end
if partie == "coffres" then
	local Boutique, Coffres, Familles, CR, Missions = Monde.config("Boutique"), Monde.config("Coffres"), Monde.config("Familles"), Monde.config("Recompenses"), Monde.config("Missions")
	local Chances, Magasin, Gains, Progression, Codes = Monde.commun("Chances"), Monde.module("Magasin"), Monde.module("Gains"), Monde.commun("Progression"), Monde.module("Codes")
	local alea, pa = Faux.env.Random.new(77), Donnees.de(a)
	-- Les coffres : total de 100 %, et le hasard suit la liste affichée
	for _, id in Coffres.Ordre do
		local l, total = Chances.coffre(id), 0
		for _, x in Chances.detail(l) do total += x.chance end
		ok(id .. " : le total des chances fait 100 %", math.abs(total - 1) < 1e-9, total * 100)
		local vus, n, rien = {}, 60000, 0
		for _ = 1, n do local r = Chances.tirer(l, alea); if #r ~= 1 then rien += 1 else local k = r[1].id or r[1].ligne; vus[k] = (vus[k] or 0) + 1 end end
		local bon, dit = true, ""
		for _, x in Chances.detail(l) do local k = x.id or x.ligne; local v = (vus[k] or 0) / n; bon = bon and math.abs(v - x.chance) < 0.007; dit ..= string.format("%s %s (%.2f %%)  ", x.id or x.ligne.nombre .. " " .. x.ligne.genre, Chances.ecrire(x.chance), v * 100) end
		ok(id .. " : toujours un lot, tiré comme affiché", bon and rien == 0, dit)
	end
	ok("pourcentages lisibles", Chances.ecrire(0.12) == "12 %" and Chances.ecrire(0.001) == "0,1 %" and Chances.ecrire(1) == "100 %" and Chances.ecrire(0.045) == "4,5 %" and Chances.ecrire(0.0005) == "0,05 %", Chances.ecrire(0.045))
	-- Ouvrir : le serveur prend le prix et donne le lot
	pa.cristaux, pa.or_ = 999, 0
	de(a, "Demande", "coffre", "coffre1"); Faux.avancer(0.3)
	ok("pas assez de cristaux", pa.cristaux == 999 and dernier(a, "Magasin", "manque")[3] == "cristaux" and dernier(a, "Magasin", "manque")[4] == 1)
	pa.cristaux = 6000
	de(a, "Demande", "coffre", "coffre1", { prix = 1, lot = "violet" }); Faux.avancer(0.3)
	local r = dernier(a, "Magasin", "coffre")
	ok("coffre ouvert, prix pris une fois", pa.cristaux == 5000 and r[3] == "coffre1" and r[4].genre ~= nil and (r[4].genre == "or_" and pa.or_ == r[4].nombre or pa.objets[r[4].id] == true), r[4].id or r[4].nombre)
	for _, s in Monde.config("Skins") do pa.objets[s.id] = true end
	pa.cristaux = 5000 * 12; local avant = pa.or_; local juste = true
	for _ = 1, 12 do
		avant = pa.or_; de(a, "Demande", "coffre", "coffre2"); Faux.avancer(0.4)
		local x = dernier(a, "Magasin", "coffre")[4]
		juste = juste and pa.or_ - avant == (x.doublon or x.nombre) and (x.genre == "or_" or x.doublon == Coffres.Doublon[x.rarete])
	end
	ok("déjà possédé : les pièces promises à la place", juste and pa.cristaux == 0)
	de(a, "Demande", "coffre", "nimporte"); de(a, "Demande", "coffre", {}); de(a, "Demande", "direct", "oni"); Faux.avancer(0.3)
	-- Pays où les tirages payés sont interdits
	Faux.police = true
	local c = Faux.arriver("Chloé", 3); brancher(c); Faux.avancer(1)
	local pc = Donnees.de(c); pc.cristaux = 13000
	de(c, "Demande", "coffre", "coffre1"); Faux.avancer(0.3)
	ok("tirage interdit : coffre bloqué, rien de pris", pc.cristaux == 13000 and dernier(c, "Magasin", "refus") ~= nil and c:GetAttribute("SansCoffre") == true and dernier(c, "Profil")[2].sansCoffre == true)
	de(c, "Demande", "direct", "oni"); Faux.avancer(0.3)
	ok("achat direct du skin à la place", pc.objets.oni == true and pc.cristaux == 13000 - Coffres.PrixDirect.legendaire, pc.cristaux)
	pa.cristaux = 99999; pa.objets.oni = nil
	de(a, "Demande", "direct", "oni"); Faux.avancer(0.3)
	ok("achat direct réservé aux joueurs concernés", pa.objets.oni == nil and pa.cristaux == 99999)
	-- Le coffre à pièces, et ceux qui ne donnent qu'une sorte de skins
	Faux.police = nil
	local e = Faux.arriver("Eve", 5); brancher(e); Faux.avancer(1)
	local pe = Donnees.de(e); pe.or_, pe.cristaux = 1499, 0
	de(e, "Demande", "coffre", "coffre3"); Faux.avancer(0.3)
	ok("coffre de la Recrue : pas assez de pièces", pe.or_ == 1499 and dernier(e, "Magasin", "manque")[3] == "or_")
	local sortes, purs = {}, true
	for _ = 1, 40 do
		pe.or_ = 1500; pe.objets = {}
		local c0, o0 = pe.cristaux, pe.potions
		de(e, "Demande", "coffre", "coffre3"); Faux.avancer(0.4)
		local x = dernier(e, "Magasin", "coffre")[4]
		sortes[x.genre] = true
		purs = purs and pe.or_ == 0 and (x.genre ~= "cristaux" or pe.cristaux == c0 + 100) and (x.genre ~= "potion" or pe.potions[x.id] > 0) and (x.genre ~= "objet" or pe.objets[x.id])
	end
	ok("il coûte 1 500 pièces et donne une potion, un skin ou des cristaux", purs and sortes.potion and sortes.objet, table.concat((function() local l = {}; for k in sortes do table.insert(l, k) end return l end)(), " "))
	for id, sorte in { coffre4 = "lames", coffre5 = "equipement" } do
		local bon = true
		for _, x in Chances.detail(Chances.coffre(id)) do bon = bon and x.id ~= nil and Boutique.Objets[x.id].categorie == sorte end
		ok(id .. " : seulement des skins de cette sorte", bon)
	end
	local haut = true
	for _, x in Chances.detail(Chances.coffre("coffre6")) do local r2 = Boutique.Objets[x.id].rarete; haut = haut and (r2 == "legendaire" or r2 == "mythique") end
	ok("coffre de la Légende : toujours légendaire ou mythique", haut)
	-- Les offres du jour : un vrai prix fixe, jamais un skin qui n'est pas dans la liste
	local offres = Boutique.offres(os.time())
	local memes = Boutique.offres(os.time())
	local distincts, vusO = true, {}
	for i, x in offres do distincts = distincts and not vusO[x.id] and memes[i].id == x.id; vusO[x.id] = true end
	ok("six offres différentes, les mêmes pour tous", #offres == 6 and distincts, #offres)
	local jours = {}
	for k = 0, 29 do for _, x in Boutique.offres(os.time() + k * 86400) do jours[x.id] = true end end
	local nj = 0; for _ in jours do nj += 1 end
	ok("elles changent chaque jour", nj >= 25, nj)
	pe.objets = {}; pe.cristaux = 50000
	local prix = math.floor(Coffres.PrixDirect[Boutique.Objets[offres[1].id].rarete] * (1 - Boutique.Offres.remise) + 0.5)
	de(e, "Demande", "direct", offres[1].id); Faux.avancer(0.3)
	ok("offre achetée au prix écrit", pe.objets[offres[1].id] == true and pe.cristaux == 50000 - prix and Chances.direct(offres[1].id, os.time()) == prix, 50000 - pe.cristaux)
	de(e, "Demande", "direct", offres[1].id); Faux.avancer(0.3)
	ok("jamais payée deux fois", pe.cristaux == 50000 - prix)
	local hors; for _, s in Monde.config("Skins") do if not vusO[s.id] then hors = s.id end end
	de(e, "Demande", "direct", hors); Faux.avancer(0.3)
	ok("un skin hors des offres ne s'achète pas", pe.objets[hors] == nil and pe.cristaux == 50000 - prix)
	-- Le cadeau du jour : un seul par jour, les sept à la suite
	pe.or_, pe.cristaux, pe.potions = 0, 0, {}
	de(e, "Demande", "cadeau"); de(e, "Demande", "cadeau", 7); Faux.avancer(0.3)
	ok("un seul cadeau par jour", pe.or_ == 200 and pe.cristaux == 0 and pe.cadeau.rang == 1, pe.or_)
	local reel = os.time()
	for k = 1, 7 do Faux.date = reel + k * 86400 * (if k == 3 then 1 else 1); de(e, "Demande", "cadeau"); Faux.avancer(0.3) end
	ok("sept jours, sept cadeaux, puis on recommence", pe.cadeau.rang == 1 and pe.or_ == 200 + 500 + 200 and pe.cristaux == 145 and pe.potions.potion_xp_15 == 1 and pe.potions.potion_or_30 == 1, `{pe.or_} {pe.cristaux}`)
	Faux.date = nil
	-- Le bug du Bestial : un skin réservé à l'Assaillant ne va jamais sur un autre titan, même dans une vieille sauvegarde
	ok("skin de l'Assaillant : jamais sur le Bestial", Boutique.skinTitan({ skin_titan = "metal", skin_assaillant = "oni" }, "bestial") == nil and Boutique.skinTitan({ skin_titan = "metal" }, "assaillant") == "metal" and Boutique.skinTitan({ skin_bestial = "oni" }, "bestial") == nil)
	Faux.police = "panne"
	local d = Faux.arriver("Dan", 4); brancher(d); Faux.avancer(1); Donnees.de(d).cristaux = 5000
	de(d, "Demande", "coffre", "coffre1"); Faux.avancer(0.3)
	ok("Roblox ne répond pas : on ne vend pas", Donnees.de(d).cristaux == 5000)
	Faux.police = nil
	-- Codes
	pa.or_, pa.cristaux = 0, 0
	local function code(x) de(a, "Demande", "code", x); Faux.avancer(0.3); return dernier(a, "Magasin", "code") end
	r = code("202700"); ok("code bon", r[3] == "bon" and pa.or_ == 500 and pa.cristaux == 20 and #r[4] == 2)
	r = code("202700"); ok("code déjà utilisé", r[3] == "deja" and pa.or_ == 500)
	r = code("606060"); ok("code expiré", r[3] == "expire" and pa.or_ == 500)
	r = code("12345"); ok("code trop court", r[3] == "faux")
	code(202700); code("12a456"); code("000000"); r = code("999999"); ok("codes faux", r[3] == "faux")
	r = code("151515"); ok("trop d'essais : une pause", r[3] == "pause" and r[4] > 290 and not pa.potions.potion_xp_15, r[4])
	Faux.date = os.time() + 301; r = code("151515"); ok("après la pause, un vrai code marche", r[3] == "bon" and pa.potions.potion_xp_15 == 1)
	for i = 1, 40 do Faux.date += 400; r = code(string.format("%06d", i)) end
	ok("20 codes faux par jour, pas un de plus", r[3] == "pause" and pa.essais.n == 20, pa.essais.n)
	Faux.date += 86400 * 2; r = code("000001"); ok("le lendemain, on peut réessayer", r[3] == "faux" and pa.essais.n == 1)
	Faux.date = nil
	local fuite = false
	for _, x in Faux.jeu:GetService("ReplicatedStorage"):GetDescendants() do if x.Name == "Codes" then fuite = true end end
	ok("les codes ne sont pas dans la partie visible du jeu", not fuite)
	-- Familles
	pa.familles, pa.famille = {}, nil
	de(a, "Demande", "famille", "ackerman"); Faux.avancer(0.2); ok("famille non gagnée refusée", pa.famille == nil)
	Gains.famille(pa, "dubosc"); ok("la première famille est active toute seule", pa.famille == "dubosc")
	Gains.famille(pa, "ackerman"); de(a, "Demande", "famille", "ackerman"); Faux.avancer(0.2); ok("changer de famille", pa.famille == "ackerman")
	avant = pa.or_; r = Gains.famille(pa, "ackerman"); ok("famille en double : des pièces", r.doublon == 5000 and pa.or_ == avant + 5000)
	local fort, grandes, petites = 0, 0, 0
	for _, id in Familles.Ordre do local f, t = Familles.Liste[id], 0; for k, v in f.bonus do t += v; ok("bonus connu", Familles.Bonus[k] ~= nil or k) end; if f.grande then grandes += 1 else petites += 1; fort = math.max(fort, t) end end
	local toutes = 0; for _ in Familles.Liste do toutes += 1 end
	ok("4 grandes et 6 petites familles", grandes == 4 and petites == 6 and toutes == #Familles.Ordre)
	local function chance(rang, id) for _, x in Chances.detail(Chances.mission(rang)) do if x.id == id then return x.chance end end return 0 end
	local rare = true; for _, id in Familles.Ordre do if id ~= "ackerman" and chance("A", id) <= chance("A", "ackerman") then rare = false end end
	ok("Ackerman : la plus rare, seulement en rang A", rare and chance("C", "ackerman") == 0 and chance("A", "ackerman") > 0, chance("A", "ackerman"))
	lancer({ mode = "mission", objectif = "elimination", id = "rempart", rang = "C" })
	ok("bonus Ackerman : vie et gaz", math.abs(ea.humanoide.MaxHealth - 110) < 1e-3 and math.abs(ea.gazMax / Monde.config("Vol").Gaz - 1.12) < 1e-3, ea.humanoide.MaxHealth .. " de vie, " .. ea.gazMax .. " de gaz")
	pa.famille = "dubosc"; pa.jour = 1e9; ea.actif = 1e6; ea.stats.morts, ea.stats.nuques = 3, 0; Partie.terminer(true, "essai"); Faux.avancer(4)
	ok("bonus Dubosc : 5 % de pièces", dernier(a, "Partie", "resultats")[3].gain.or_ == 105, dernier(a, "Partie", "resultats")[3].gain.or_)
	ok("meilleur rang retenu", pa.rangs.rempart == "C")
	de(a, "Demande", "retour"); Faux.avancer(1)
	-- Maps à débloquer
	Missions.MapsLibresDansStudio = false; pa.niveau = 1
	de(a, "Demande", "creer", { mode = "mission", objectif = "elimination", id = "chateau", rang = "C" }, true); Faux.avancer(0.3)
	ok("map fermée au début", dernier(a, "Groupe", "erreur") ~= nil and string.find(dernier(a, "Groupe", "erreur")[3], "niveau 5") ~= nil, dernier(a, "Groupe", "erreur") and dernier(a, "Groupe", "erreur")[3])
	pa.niveau = 5
	de(a, "Demande", "creer", { mode = "mission", objectif = "elimination", id = "chateau", rang = "C" }, true); Faux.avancer(0.3)
	ok("map ouverte au niveau 5", dernier(a, "Groupe", "groupe")[3].reglages.id == "chateau")
	-- Tout tient dans la sauvegarde
	Faux.partir(a); Faux.avancer(2)
	local dis = Faux.disque[Monde.config("General").CleSauvegarde]["j_1"].profil
	ok("codes et familles sauvegardés", dis.codes["202700"] == true and dis.familles.ackerman == true and dis.famille == "dubosc" and dis.rangs.rempart == "C")
	a = Faux.arriver("Ana", 1); brancher(a); Faux.avancer(2); pa = Donnees.de(a)
	ok("et relus au retour", pa.codes["202700"] == true and pa.famille == "dubosc")
end
-- Messages idiots : rien ne doit casser
for _ = 1, 3 do
	for _, canal in { "Demande", "Action", "Cable", "Reglage" } do
		for _, x in { { 1 }, { "frapper" }, { "frapper", { id = 0 / 0, zone = {}, vitesse = "a" } }, { "creer", { mode = "mission", id = "x" } }, { "coupForme", 3, 0 / 0 }, { "pouvoir", 1 }, { "pouvoir", "A", 0 / 0 }, { "pouvoir", "Z" }, { "garde", "x" }, { "coupForme", "explosion" }, { "G", "accroche", "x" }, { "option", "volume", 1 / 0 }, { "rejoindre", 5 }, { "serum", {}, 5 }, { "direction", 3 } } do
			de(a, canal, table.unpack(x))
		end
		Faux.avancer(0.5)
	end
end
-- Départ d'un joueur : sauvegarde fermée
Faux.partir(a); Faux.partir(b); Faux.avancer(2)
ok("sauvegarde fermée au départ", Faux.disque[Monde.config("General").CleSauvegarde]["j_1"].session == nil)
print(string.format("temps de calcul : %.1f s", os.clock() - T0))
local e = Faux.bilan()
print(string.format("%d réussis, %d ratés, %d erreurs", bons, faux, e))
process.exit(if faux + e > 0 then 1 else 0)
