--!nocheck
-- Essais du serveur seul : missions, boss, sérums, récompenses, sauvegarde.
local Monde = require("./monde")
local Faux = Monde.Faux
local roblox = require("@lune/roblox")
local V3 = roblox.Vector3
local process = require("@lune/process")
-- Une partie de l'essai par lancement, pour les faire tourner en même temps :
-- mission, defense, assaillant, feminin, cuirasse, colossal, serums
local partie = process.args[1] or "mission"
local MAPS = { mission = "Rempart", defense = "Quartiers", assaillant = "Quartiers", feminin = "Foret", cuirasse = "VilleHaute", colossal = "Rempart", serums = "Essai" }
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
	for _, n in { "Profil", "Groupe", "Partie", "Titan", "Combat", "Cable", "Forme", "Etat" } do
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
local garde = 0
while not Partie.active.finie and garde < 400 do
	garde += 1
	for _, x in table.clone(Titans.liste) do if not x.mort then Monde.module("Combat").abattre(x, if garde % 3 == 0 then eb else ea) end end
	Faux.avancer(0.5)
end
ok("mission gagnée", Partie.active.finie and dernier(a, "Partie", "fin")[3] == true, Partie.active.tues .. " titans, " .. math.floor(garde * 0.5) .. " s")
Faux.avancer(4)
local res = dernier(a, "Partie", "resultats")
ok("résultats reçus", res ~= nil and res[3].gain.or_ == 100 and #res[3].gain.lots == 1, res and (res[3].gain.or_ .. " or, lot " .. tostring(res[3].gain.lots[1].id)))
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
		local a1 = i / 60 * (if id == "colossal" then 0.25 else 0.9)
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
for _, id in { "assaillant", "feminin", "cuirasse", "colossal", "marteau", "bestial", "machoire" } do
	ea = Etat.joueurs[a]; ea.protege = 0
	de(a, "Demande", "serum", id); Faux.avancer(0.2)
	ea.jauge = 1
	poser(ea, V3.new(60, sol(60, -100) + 3, -100)); Faux.avancer(0.3)
	de(a, "Action", "serum", false, V3.new(0, 0, -1)); de(a, "Action", "serum", false, V3.new(0, 0, -1))
	Faux.avancer(2)
	local vies = ea.vies
	ok(id .. " : invulnérable pendant la scène", ea.forme == nil and ea.vivant and ea.vies == vies)
	Faux.avancer(Monde.config("Transformation").Duree - 1.5)
	ok("transformation " .. id, ea.forme ~= nil and ea.forme.id == id)
	local f = ea.forme
	if f then
		local forme, K = CF7.Formes[id], CF7.Capacites[id]
		local function cible(dist, vie) local x = Titans.creer({ modele = "colossal", type = "normal", taille = 36, vie = vie or 90000, marche = 1, course = 1, rotation = 1, position = ea.racine.Position + V3.new(0, 0, -forme.taille * dist), attaques = {}, fixe = true }); Faux.avancer(0.4); return x end
		ea.racine.CFrame = roblox.CFrame.new(ea.racine.Position); ea.racine.Anchored = true
		local x = cible(0.35)
		local v = x.vie
		for _, coup in forme.coups do de(a, "Action", "coupForme", coup, -0.2, false); Faux.avancer(1.6) end
		ok("coups " .. id, x.vie < v or x.mort, v .. " -> " .. x.vie)
		-- La garde arrête une partie des dégâts.
		de(a, "Action", "garde", true); Faux.avancer(0.4)
		ok("garde " .. id, f.garde == true or (f.garde ~= nil and f.garde ~= false), tostring(f.garde))
		de(a, "Action", "garde", false); Faux.avancer(0.3)
		-- Chaque capacité : part, coûte de l'énergie, a une recharge, et fait quelque chose.
		for _, t in { "A", "E", "R" } do
			if not ea.forme then break end
			Titans.vider(); Faux.avancer(0.3)
			x = cible(if id == "bestial" and t == "A" then 2 else 0.45)
			f.energie, f.attentes = 100, { A = 0, E = 0, R = 0 }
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
			local degats = not ({ ["assaillant A"] = 1, ["assaillant E"] = 1, ["cuirasse R"] = 1, ["feminin A"] = 1, ["marteau A"] = 1, ["marteau E"] = 1, ["bestial E"] = 1 })[id .. " " .. t]
			if degats then ok(id .. " " .. t .. " touche", x.vie < v0 or x.mort, v0 .. " -> " .. x.vie) end
			if id == "colossal" and t == "R" then ok("l'explosion met fin à la forme", ea.forme == nil and ea.vivant); break end
			f.energie = 5; f.attentes = { A = 0, E = 0, R = 0 }
			de(a, "Action", "pouvoir", t, x.pos, 1); Faux.avancer(0.1)
			if not ({ ["cuirasse A"] = 1 })[id .. " " .. t] then ok(id .. " " .. t .. " : refusé sans énergie", f.energie >= 5, f.energie) end
			Faux.avancer(1)
		end
		Titans.vider()
		if id == "assaillant" then Faux.avancer(5) end -- la fatigue après la rage
		if ea.forme then de(a, "Action", "finirForme"); Faux.avancer(2.5) end
		ok("fin de forme " .. id, ea.forme == nil and ea.vivant)
		ea.racine.Anchored = false
		Faux.avancer(1)
	end
end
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
