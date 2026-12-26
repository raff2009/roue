--!nocheck
-- Essai du gestionnaire de sons : choix de la source, mixage, limites, musiques, sous-titres, version légère.
return function(q)
	local Faux, M, ok, cote, V3 = q.Faux, q.M, q.ok, q.cote, q.V3
	local Sons, Apercu, Contexte = M("Sons"), M("SonsApercu"), M("Contexte")
	local V = Faux.jeu:GetService("ReplicatedStorage").Vertige
	local Config, Decoupe = Faux.requerir(V.Config.Sons, "joueur1"), Faux.requerir(V.Config.SonsDecoupe, "joueur1")
	local SS = Faux.jeu:GetService("SoundService")
	local function fais(f) cote(f) end
	local function vue() local c; cote(function() c = Faux.workspace.CurrentCamera.CFrame end) return c end
	local function oreille() return vue().Position end
	-- Tous les noms demandés par le jeu existent.
	local fs = require("@lune/fs")
	local manque, vus = {}, 0
	local function lire(d)
		for _, f in fs.readDir(d) do
			if fs.isDir(d .. f) then lire(d .. f .. "/") elseif string.find(f, "%.luau$") then
				local t = fs.readFile(d .. f)
				for _, motif in { 'Sons%.jouer%("([%w_]+)"', 'Sons%.boucle%("([%w_]+)"', 'Sons%.pendant%("([%w_]+)"', 'Sons%.cote%("([%w_]+)"', 'then "([%w_]+)" else "[%w_]+", [%w%.:]+[pP]os' } do
					for nom in string.gmatch(t, motif) do vus += 1; if not Config.Liste[nom] then table.insert(manque, f .. ":" .. nom) end end
				end
				for nom in string.gmatch(t, 'Sons%.musique%("([%w_]+)"[%),]') do vus += 1; if not Config.Musiques[nom] then table.insert(manque, f .. ":" .. nom) end end
			end
		end
	end
	lire("src/client/")
	for _, x in Config.Titans do for _, n in x do if not Config.Liste[n] then table.insert(manque, n) end end end
	for _, m in Config.Musiques do for _, n in m.couches or m.suite do if not Config.Liste[n] then table.insert(manque, n) end end end
	ok(`{vus} sons demandés par le jeu, tous dans la liste`, #manque == 0, table.concat(manque, " "))
	local sans = {}
	for n in Config.Liste do if not Decoupe[n] and not Config.AFournir[n] then table.insert(sans, n) end end
	ok("chaque son de la liste existe dans un fichier", #sans == 0, table.concat(sans, " "))

	-- 1. La version légère de Studio
	Faux.avancer(6)
	ok("version légère chargée", Apercu.possible and Apercu.prete("equipement") and Apercu.prete("musique_combat"))
	local sources = {}
	for n in Config.Liste do if Config.AFournir[n] then continue end; fais(function() sources[Sons.source(n)] = (sources[Sons.source(n)] or 0) + 1 end) end
	ok("tous les sons viennent de la version légère", next(sources) == "version Studio" and next(sources, "version Studio") == nil, Faux.serde and "" or sources["version Studio"])
	local ecrit = {}
	Faux.surEcoute = function(w, c) local n = buffer.len(c[1]) / 4; local x = ecrit[w]; if not x then x = {}; ecrit[w] = x end for i = 0, n - 1 do table.insert(x, buffer.readf32(c[1], i * 4)) end end
	ok("musique d'accueil", Sons.actuelle() == "accueil", Sons.actuelle())
	ok("la musique d'accueil est à fournir : silence, rien à sa place", not Sons.existe("musique_accueil") and not Sons.existe("ui_clic"))
	fais(function() M("Decor").cacher() end) -- le titan qui marche derrière le menu ferait des pas pendant l'essai
	fais(function() Sons.musique("lobby") end)
	Faux.avancer(3)
	local bruit = 0
	for _, x in ecrit do for _, v in x do bruit = math.max(bruit, math.abs(v)) end end
	ok("la musique s'entend vraiment, sans saturer", bruit > 0.05 and bruit <= 1, string.format("%.2f", bruit))
	local vrai = M("FondSonore").avancer; M("FondSonore").avancer = function() end
	Faux.avancer(1)
	-- Une prise isolée, écrite dans un fichier pour la comparer à l'original.
	fais(function() Sons.musique(nil) end); Faux.avancer(3)
	ecrit = {}
	local lui
	local lancer = Apercu.lancer
	Apercu.lancer = function(v, planche, place, ...) if place == Decoupe.serum_trouve[3][3] and planche == Decoupe.serum_trouve[1] then lui = v.noeud end return lancer(v, planche, place, ...) end
	fais(function()
		local d = Config.Reglages; d.Varie, d.VarieVolume = 0, 0
		Sons.jouer("serum_trouve", nil, 1 / Config.Liste.serum_trouve.volume)
	end)
	Faux.avancer(5.6)
	Apercu.lancer = lancer
	local sortie = ecrit[lui] or {}; local long = #sortie
	ok("un bruitage dure le bon temps", math.abs(long / 48000 - 5.14) < 0.4, string.format("%.2f s", long / 48000))
	if q.dessins and sortie then
		local b = buffer.create(#sortie * 4); for i, v in sortie do buffer.writef32(b, i * 4 - 4, v) end
		fs.writeFile(q.dessins .. "/essai.f32", buffer.tostring(b))
	end
	Faux.surEcoute = nil
	Config.Reglages.Varie, Config.Reglages.VarieVolume = 0.05, 0.1

	-- 2. Les fichiers importés
	for n in Config.Planches do Config.Planches[n] = tostring(1000 + #n) end
	Faux.sonsRefuses = { ["rbxassetid://" .. Config.Planches.decor] = true }
	fais(function() Faux.task.spawn(Sons.precharger) end)
	Faux.avancer(17)
	fais(function() Sons.recharger() end)
	local departs = {}
	Faux.surSon = function(s) table.insert(departs, { nom = s.Name, a = s.PlaybackRegion.Min, b = s.PlaybackRegion.Max, x = s.Asset, v = s.Volume, vit = s.PlaybackSpeed, quand = s.__p.__depart, boucle = s.Looping, l = s }) end
	fais(function() for _ = 1, 12 do Sons.jouer("lame"); Faux.image(1 / 60); Faux.avancer(0.6) end end)
	local suite, differents, vitesses = true, {}, {}
	for i, x in departs do differents[x.a] = true; vitesses[x.vit] = true; if i > 1 and departs[i - 1].a == x.a then suite = false end end
	local n1, n2 = 0, 0; for _ in differents do n1 += 1 end for _ in vitesses do n2 += 1 end
	ok("jamais deux fois de suite la même prise", #departs == 12 and suite and n1 == 4, `{#departs} coups, {n1} prises`)
	ok("la hauteur change un peu à chaque fois", n2 >= 10, n2)
	ok("le bon fichier est lu", departs[1] and departs[1].x == "rbxassetid://" .. Config.Planches.equipement, departs[1] and departs[1].x)
	fais(function() ok("fichier refusé : la version légère prend le relais", Sons.source("corbeau") == "version Studio", Sons.source("corbeau")) end)
	-- 3. Les limites
	departs = {}
	local ici = oreille()
	fais(function() for i = 1, 60 do Sons.jouer(({ "coup_titan", "coup_sec", "pas_titan", "plaque", "griffes", "vapeur", "grognement", "coup_air", "roche_broyee", "cristaux", "marteau_lame", "pluie_pierres" })[i % 12 + 1], ici + V3.new(20 + i, 0, 0)) end end)
	local avant = 0
	for _, d in SS:GetDescendants() do if d.ClassName == "AudioPlayer" and d.IsPlaying and not d.Looping then avant += 1 end end
	ok("jamais plus de sons que la limite", avant <= Config.Reglages.MaxEnMemeTemps, avant)
	-- La règle : seuls l'Assaillant et le Bestial crient.
	local muets = 0
	for _, id in { "feminin", "cuirasse", "colossal", "marteau", "un_titan_futur" } do
		local n = #departs
		local d; fais(function() d = Sons.crier(id, id, ici + V3.new(60, 0, 0)); Sons.titan(id, "cri", ici); Sons.titan(id, "effort", ici) end)
		if d == nil and #departs == n then muets += 1 end
	end
	ok("Colossal, Cuirassé, Féminin, Marteau et les titans futurs ne crient jamais", muets == 5, muets)
	local duree, encore; fais(function() duree = Sons.crier("bestial", "b", ici + V3.new(60, 0, 0)) end)
	ok("un cri passe toujours", departs[#departs].nom == "voix_bestial", departs[#departs].nom)
	local fb = Decoupe.voix_bestial[3]
	ok("sa durée est celle du vrai son, plus de 10 secondes", duree and math.abs(duree - (fb[2] - fb[1])) < 0.06 and duree > 10, duree)
	fais(function() encore = Sons.crier("bestial", "b", ici + V3.new(60, 0, 0)) end)
	ok("jamais deux cris à la fois pour le même titan", encore == nil)
	Faux.avancer(0.4)
	local function noeud(nom) for _, d in SS:GetDescendants() do if d.Name == nom then return d end end end
	ok("la musique baisse pendant le cri", noeud("Baisse musique").Volume < 0.6, noeud("Baisse musique").Volume)
	ok("le décor aussi", noeud("Baisse decor").Volume < 0.65, noeud("Baisse decor").Volume)
	local lecteur = departs[#departs].l
	fais(function() Sons.taire("b") end); Faux.avancer(0.5)
	ok("s'il meurt, son cri s'arrête proprement", not lecteur.IsPlaying)
	Faux.avancer(14)
	ok("puis tout remonte", noeud("Baisse musique").Volume == 1 and noeud("Baisse decor").Volume == 1)
	departs = {}
	fais(function() Sons.jouer("lame", ici + V3.new(4000, 0, 0)) end); Faux.avancer(0.2)
	ok("un son trop loin n'est pas joué", #departs == 0, #departs)
	fais(function() Sons.titan("colossal", "transfo", ici + V3.new(1225, 0, 0)) end); Faux.avancer(0.5)
	local tot = #departs; Faux.avancer(0.8)
	ok("une explosion lointaine arrive en retard", tot == 0 and #departs == 1, `{tot} puis {#departs}`)
	local filtre = 0
	for _, d in SS:GetDescendants() do if d.ClassName == "AudioFilter" and not d.Bypass then filtre = math.max(filtre, 1); if d.Frequency < 4000 then filtre = 2 end end end
	ok("et plus sourde", filtre == 2)
	Faux.avancer(12)
	-- 4. Boucles
	departs = {}
	local b; fais(function() b = Sons.boucle("gaz"); b.regler(1, 1) end); Faux.avancer(0.2)
	ok("un son continu démarre", #departs == 1 and departs[1].boucle and departs[1].l.IsPlaying)
	b.regler(0, 1); Faux.avancer(1)
	ok("il s'arrête quand on le met à zéro", not departs[1].l.IsPlaying)
	b.regler(1, 1); Faux.avancer(0.2); b.fermer(); Faux.avancer(0.2)
	ok("et quand on le ferme", not departs[#departs].l.IsPlaying)
	-- 5. Musiques
	departs = {}
	fais(function() Sons.danger(0); Sons.musique("mission") end); Faux.avancer(4)
	local m = {}; for _, x in departs do if string.find(x.nom, "musique") then m[x.nom] = x end end
	ok("les trois couches partent à la même heure exacte", m.musique_calme and m.musique_combat and m.musique_tension and m.musique_calme.quand == m.musique_combat.quand and m.musique_calme.quand == m.musique_tension.quand)
	ok("au calme, le combat se tait", m.musique_combat.l.Volume < 0.01 and m.musique_calme.l.Volume > 0.2, string.format("%.2f / %.2f", m.musique_calme.l.Volume, m.musique_combat.l.Volume))
	fais(function() Sons.danger(1) end); Faux.avancer(3)
	ok("un titan tout près : la musique de combat monte", m.musique_combat.l.Volume > 0.35, string.format("%.2f", m.musique_combat.l.Volume))
	fais(function() Sons.danger(0) end); Faux.avancer(7)
	ok("puis elle repart en douceur", m.musique_combat.l.Volume < 0.01)
	fais(function() Sons.musique("raid_colossal") end); Faux.avancer(4)
	local raid = {}; for _, x in departs do raid[x.nom] = x end
	ok("raid : la base et la couleur du titan", raid.musique_raid and raid.raid_colossal and raid.raid_colossal.l.Volume > 0.3)
	ok("l'ancienne musique est arrêtée", not m.musique_calme.l.IsPlaying or m.musique_calme.l.Name ~= "musique_calme")
	fais(function() Sons.musique("victoire", "lobby") end); Faux.avancer(26)
	ok("après la victoire, le lobby enchaîne", Sons.actuelle() == "lobby", Sons.actuelle())
	local avant1 = #departs; fais(function() for _ = 1, 1100 do Sons.avancer(0.1) end end) -- presque deux minutes de musique
	local suivant = false; for i = avant1 + 1, #departs do if departs[i].nom == "musique_lobby_2" then suivant = true end end
	ok("les morceaux du lobby se suivent", suivant)
	-- 6. Volumes et sous-titres
	Contexte.options.sonTitans = 0.5; Contexte.options.volume = 0.4; fais(function() Contexte.dire("options") end)
	ok("les curseurs règlent chaque catégorie", math.abs(noeud("Volume titans").Volume - 0.5) < 0.01 and math.abs(noeud("General").Volume - 0.4) < 0.01)
	local dits = {}; Contexte.sur("sousTitre", function(t) table.insert(dits, t) end)
	fais(function() Sons.crier("bestial", "s1", vue() * V3.new(-80, 0, -10)) end); Faux.avancer(0.2)
	ok("pas de sous-titre sans l'option", #dits == 0)
	Contexte.options.sousTitres = true
	fais(function() Sons.crier("bestial", "s2", vue() * V3.new(-80, 0, -10)) end); Faux.avancer(0.2)
	ok("sous-titre avec le bon côté", dits[1] == "Le Bestial rugit à gauche", dits[1])
	local nLect = 0; for _, d in SS:GetDescendants() do if d.ClassName == "AudioPlayer" then nLect += 1 end end
	ok("les objets sont réutilisés", nLect < 70, nLect)
	Faux.surSon = nil; M("FondSonore").avancer = vrai
	-- Un fichier de sons qui arrive très tard est attendu, jamais abandonné.
	local RS = Faux.jeu:GetService("ReplicatedStorage")
	local pret = nil
	fais(function() Faux.task.spawn(function() pret = Apercu.charger("retard") end) end)
	Faux.avancer(40)
	local attend = pret == nil
	local d = Faux.nouvelle("Folder"); d.Name = "retard"; d:SetAttribute("Morceaux", 1); d.Parent = RS.SonsApercu
	Faux.avancer(20)
	RS.SonsApercu.equipement:FindFirstChild("P1"):Clone().Parent = d
	Faux.avancer(1)
	ok("une version légère en retard de 60 secondes finit par arriver", attend and pret == true, tostring(pret))
	-- Un son importé et posé n'importe où est reconnu à son nom.
	local monde = require("./monde")
	for nom, id in { ["Titans.ogg"] = "rbxassetid://11", ["cri-assaillant"] = "rbxassetid://12", ["Autre chose"] = "rbxassetid://13" } do
		local x = Faux.nouvelle("Sound"); x.Name = nom; x.SoundId = id; x.Parent = Faux.workspace
	end
	monde.module("Imports").ranger()
	ok("un grand fichier importé est reconnu à son nom", RS:GetAttribute("Planche_titans") == "rbxassetid://11", RS:GetAttribute("Planche_titans"))
	ok("le cri de l'Assaillant importé prend sa place", RS:FindFirstChild("Sons") and RS.Sons:FindFirstChild("voix_assaillant") ~= nil)
	fais(function() Sons.recharger(); ok("et c'est lui qu'on entend", Sons.source("voix_assaillant") == "importé", Sons.source("voix_assaillant")) end)
	ok("un son inconnu ne bouge pas", Faux.workspace:FindFirstChild("Autre chose") ~= nil)
end
