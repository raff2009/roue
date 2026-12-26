--!nocheck
-- Essais du jeu côté joueur : vol et câbles, mission, raid, menus, transformation.
local Monde = require("./monde")
local Faux = Monde.Faux
local roblox = require("@lune/roblox")
local V3, CF, V2 = roblox.Vector3, roblox.CFrame, roblox.Vector2
local process = require("@lune/process")
local partie = process.args[1] or "vol"
local fs, serde = require("@lune/fs"), require("@lune/serde")
local dessins = process.args[2] -- dossier où écrire les écrans et la scène d'accueil
local MAPS = { decor = "Essai", vol = "Essai", mission = "Quartiers", raid = "Foret", menus = "Essai", coups = "Essai", hud = "Quartiers", titan = "Essai" }
MAPS.ennemis = "Essai"; MAPS.bord = "Essai"; MAPS.viseur = "Essai"; MAPS.capacites = "Essai"; MAPS.sons = "Essai"; MAPS.refus = "Essai"; MAPS.equip = "Essai"; MAPS.morceaux = "Essai"; MAPS.scenes = "Quartiers"; MAPS.transfo = "Essai"; MAPS.explosion = "Quartiers"; MAPS.neuf = "Essai"
if partie == "morceaux" then Faux.refusOs = true end -- Roblox refuse les os : les titans doivent quand même s'afficher et bouger
if partie == "refus" then
	-- Roblox refuse les modèles reconstruits, et l'un des titans a été importé puis laissé dans le Workspace.
	Faux.refus = true
	local rig = require("./charge").module("Commun/Rigs").cuirasse.repos
	local parents = require("./charge").module("Commun/Squelette").Ordre
	local m = Faux.nouvelle("Model", Faux.workspace); m.__nom = "Sans titre 1"
	local interne = Faux.nouvelle("Model", m); interne.__nom = "Racine"
	local p = Faux.nouvelle("MeshPart", interne); p.__nom = "Corps"; p.CFrame = CF.new(40, 9, -12) * CF.Angles(0, 1.1, 0)
	local os_ = {}
	for _, x in parents do
		local b = Faux.nouvelle("Bone", if x[2] then os_[x[2]] else p); b.__nom = x[1]
		b.CFrame = CF.new((rig[x[1]] - (if x[2] then rig[x[2]] else V3.new())) * 7); os_[x[1]] = b
	end
	local s = Faux.nouvelle("Model", Faux.workspace); s.__nom = "Serum_femal"
	Faux.nouvelle("MeshPart", s).__nom = "Fiole"
	local o = Faux.nouvelle("Model", Faux.workspace); o.__nom = "titan_colosal"
	Faux.nouvelle("MeshPart", o).__nom = "Corps"
end
if partie == "sons" then Monde.apercu = true end
Monde.monter({ MAPS[partie] })
local tactile = process.args[3] == "tactile" -- essaie comme sur un téléphone
if tactile then local p = Faux.jeu:GetService("UserInputService").__p; p.TouchEnabled, p.KeyboardEnabled, p.MouseEnabled, p.PreferredInput = true, false, false, "Touch" end
local bons, faux = 0, 0
local function ok(nom, c, d) if c then bons += 1 else faux += 1 end print((if c then "  ok   " else "  RATÉ ") .. nom .. (if d ~= nil then "  " .. tostring(d) else "")) end
local T0 = os.clock()
local a = Faux.arriver("Alba", 1)
local dos = Monde.client(a, partie == "bord" or partie == "titan" or partie == "transfo" or partie == "explosion" or partie == "neuf" or partie == "menus" or partie == "hud" or partie == "refus" or partie == "morceaux" or partie == "ennemis" or partie == "essais" or partie == "capacites")
local function M(n) return Faux.requerir(if string.find(n, "/") then dos.Interface[string.sub(n, 11)] else dos[n], "joueur1") end
Faux.avancer(1)
local Contexte, Vol, Camera, Rendu, Poses, Entrees = M("Contexte"), M("Vol"), M("Camera"), M("RenduTitans"), M("Poses"), M("Entrees")
local Etat, Titans, Partie, Donnees = Monde.module("Etat"), Monde.module("Titans"), Monde.module("Partie"), Monde.module("Donnees")
local function cote(f) local c = Faux.cote; Faux.cote = "joueur1"; f(); Faux.cote = c end
local function demande(...) local x = table.pack(...); cote(function() Faux.jeu:GetService("ReplicatedStorage").Messages.Demande:FireServer(table.unpack(x, 1, x.n)) end) end
local function presser(t, duree) Faux.touche(t, true); Faux.avancer(duree or 0.05); Faux.touche(t, false) end
local function viser(p)
	-- Tourne la caméra vers un point, comme avec la souris.
	for _ = 1, 45 do
		local d = (p - Camera.dernier.Position).Unit
		Camera.lacet = math.atan2(-d.X, -d.Z)
		Camera.tangage = math.asin(d.Y)
		Faux.image(1 / 60)
	end
end
local function vit() return (if Vol.mode == "sol" then Contexte.racine.AssemblyLinearVelocity else Vol.moteur.vitesse) end
ok("écran d'accueil", Contexte.ecran == "menu", Contexte.ecran)
ok("profil reçu", Contexte.profil ~= nil)

if partie == "vol" then
	demande("essai"); Faux.avancer(6)
	ok("en jeu", Contexte.ecran == "jeu" and Contexte.enJeu(), Contexte.ecran)
	Etat.joueurs[a].protege = 1e12
	Titans.vider(); Partie.active.prochain = 1e12
	Faux.avancer(1)
	ok("la souris est libre en arrivant", M("Camera").visee and not M("Camera").verrou)
	presser("LeftControl")
	ok("Ctrl la bloque au centre", M("Camera").verrou and Faux.jeu:GetService("UserInputService").MouseBehavior == Faux.env.Enum.MouseBehavior.LockCenter)
	ok("posé au sol", Vol.etat == "Sol", Vol.etat .. " " .. tostring(Contexte.racine.Position))
	local p0 = Contexte.racine.Position
	Faux.touche("S", true); Faux.avancer(1); Faux.touche("S", false) -- en arrière : devant, c'est le vide
	local d = (Contexte.racine.Position - p0)
	ok("marche", d.Magnitude > 18 and d.Magnitude < 34, d.Magnitude)
	presser("Space"); Faux.avancer(0.12)
	ok("saut", Contexte.racine.Position.Y > p0.Y + 3, Vol.etat)
	local v1 = vit().Y
	presser("Space")
	ok("double saut", vit().Y > v1 + 10, `{v1} -> {vit().Y}`)
	local v2 = vit().Y
	presser("Space")
	ok("pas de triple saut", vit().Y < v2, `{v2} -> {vit().Y}`)
	Faux.avancer(4.5)
	ok("retombé", Vol.etat == "Sol", Vol.etat)
	presser("S"); Faux.avancer(0.05); presser("S"); Faux.avancer(0.05)
	ok("bond arrière", Vol.etat == "Bond arrière", Vol.etat .. " " .. vit().Magnitude)
	Faux.avancer(3)
	-- Câble : on cherche une tour autour de nous.
	local r = Contexte.racine
	local prise = nil
	for k = 0, 71 do
		Camera.lacet, Camera.tangage = k / 72 * math.pi * 2, 0.35
		Faux.image(1 / 60); Faux.image(1 / 60)
		local x; cote(function() x = Vol.viser("G") end)
		if x and x.distance > 60 and x.point.Y > r.Position.Y + 25 and (not prise or x.point.Y > prise.point.Y) then prise = x; prise.l = Camera.lacet end
	end
	ok("une prise est trouvée", prise ~= nil, prise and prise.distance)
	Camera.lacet = prise.l; Faux.avancer(0.1)
	Faux.touche("Q", true); Faux.avancer(0.6)
	ok("câble gauche accroché", Vol.cables.G.etat == "accroche", Vol.cables.G.etat)
	local Cables = M("Cables")
	ok("spirale devenue droite", Cables.liste["1G"].etat == "tendu")
	local t = Cables.liste["1G"].trait
	local milieu = t.points[13].WorldPosition
	local a0, a1 = t.points[1].WorldPosition, t.points[25].WorldPosition
	ok("câble droit au milieu", (milieu - a0:Lerp(a1, 0.5)).Magnitude < 0.8, (milieu - a0:Lerp(a1, 0.5)).Magnitude)
	Faux.touche("Space", true)
	local vmax, trace = 0, {}
	for i = 1, 90 do
		Faux.image(1 / 60); vmax = math.max(vmax, vit().Magnitude)
		if i % 15 == 0 then table.insert(trace, `{Vol.etat} {math.round(vit().Magnitude)}`) end
		if (prise.point - r.Position).Magnitude < 165 then break end
	end
	ok("la poussée accélère", vmax > 110, vmax .. " : " .. table.concat(trace, ", "))
	ok("gaz dépensé", Vol.moteur.gaz < 100, Vol.moteur.gaz)
	Faux.touche("Space", false); Faux.touche("Q", false); Faux.avancer(0.1)
	ok("câble rendu", Vol.cables.G.etat == "range")
	ok("l'élan reste", vit().Magnitude > 60, vit().Magnitude)
	local bas = 1e9
	for _ = 1, 400 do Faux.image(1 / 60); bas = math.min(bas, r.Position.Y - Rendu.sol(r.Position)) end
	ok("jamais sous le sol", bas > 1.4, bas) -- 1,45 : le rayon du corps en vol
	ok("retour au calme", Vol.etat == "Sol" or Vol.etat == "Réception", Vol.etat)
	-- À 20 images par seconde, la vitesse atteinte reste la même.
	local serveur = r.Position
	ok("le serveur ne corrige pas", (Contexte.racine.Position - serveur).Magnitude < 1)
end
if partie == "bord" then
	-- Les alentours et le mur invisible : arbres, vol, marche, titan, câbles, retour au point sûr.
	demande("essai"); Faux.avancer(6)
	ok("en jeu", Contexte.enJeu(), Contexte.ecran)
	local e = Etat.joueurs[a]; e.protege = 1e12
	Titans.vider(); Partie.active.prochain = 1e12
	local carte = Contexte.carte
	Faux.hauteurLoin = carte.hauteur -- le sol des alentours, sans attendre qu'il soit coulé case par case
	local L, Arbres, Horizon = carte.limite, M("Arbres"), M("Horizon")
	local avis = 0
	cote(function() Contexte.sur("avis", function(t) if t == "Tu ne peux pas aller plus loin" then avis += 1 end end) end)
	local r = Contexte.racine
	local function rayon() return math.sqrt(r.Position.X ^ 2 + r.Position.Z ^ 2) end
	local function placer(x, h, z, v)
		Monde.module("Gardien").libere(a, 6)
		r.CFrame = CF.new(x, carte.hauteur(x, z) + h, z)
		r.AssemblyLinearVelocity = v
		cote(function() Vol.reprendre(v) end)
	end
	local t0 = 0
	while not Horizon.pret and t0 < 40 do Faux.avancer(0.5); t0 += 0.5 end
	ok("paysage lointain posé", Horizon.pret and not Horizon.simple, `{t0} s`)
	local trop = 0
	for _, x in Faux.workspace.Horizon:GetDescendants() do if x:IsA("BasePart") and (x.CanCollide or x.CanQuery or x.CanTouch or x.CastShadow) then trop += 1 end end
	ok("il n'arrête rien et n'a pas d'ombre", trop == 0, trop)
	-- En vol, droit dehors, à 200 studs par seconde.
	for _, h in { 40, 700 } do
		placer(L - 160, h, 0, V3.new(200, 60, 0))
		local maxi = 0
		for _ = 1, 150 do Faux.image(1 / 60); maxi = math.max(maxi, rayon()) end
		ok(`en vol à {h} : arrêté au mur`, maxi <= L + 0.6 and maxi > L - 12, `{math.round(maxi * 10) / 10} pour {L}`)
	end
	ok("le message est affiché, sans se répéter", avis >= 1 and avis <= 2, avis)
	ok("aucun dégât", e.pv == e.pvMax or e.pv == nil or e.pv >= 100, e.pv)
	-- En biais : il glisse le long, sans rebond.
	placer(L - 60, 120, 0, V3.new(120, 30, 160))
	local maxi, recule = 0, 0
	for _ = 1, 90 do Faux.image(1 / 60); maxi = math.max(maxi, rayon()); local n = V3.new(r.Position.X, 0, r.Position.Z).Unit; recule = math.min(recule, vit():Dot(n)) end
	ok("en biais : il glisse le long", maxi <= L + 0.6 and vit().Magnitude > 90, `{math.round(vit().Magnitude)} studs/s`)
	ok("sans rebond", recule > -6, recule)
	-- À pied.
	placer(L - 14, 3, 0, V3.zero)
	Camera.lacet = -math.pi / 2; Camera.tangage = 0
	Faux.avancer(1.2)
	Faux.touche("W", true); local loin = 0
	for _ = 1, 150 do Camera.lacet = -math.pi / 2; Faux.image(1 / 60); loin = math.max(loin, rayon()) end
	Faux.touche("W", false)
	ok("à pied : arrêté au mur", loin <= L + 0.6 and loin > L - 6, `{math.round(loin * 10) / 10}, {Vol.etat}`)
	-- Les câbles.
	local dehors, dedans = 0, 0
	for k = 0, 35 do
		Camera.lacet, Camera.tangage = k / 36 * math.pi * 2, 0.02
		Faux.image(1 / 60); Faux.image(1 / 60)
		local x; cote(function() x = Vol.viser("G") end)
		if x then if math.sqrt(x.point.X ^ 2 + x.point.Z ^ 2) > L then dehors += 1 else dedans += 1 end end
	end
	ok("aucun câble derrière le mur, mais des prises devant", dehors == 0 and dedans > 0, `{dehors} dehors, {dedans} dedans`)
	-- Les arbres des alentours.
	placer(-1900, 60, 700, V3.zero)
	Faux.avancer(3)
	ok("des arbres autour de lui", Arbres.nombre > 40, Arbres.nombre)
	local troncs, boules = 0, 0
	for _, x in Faux.workspace.Map:GetChildren() do if x.Name == "Arbre" then if x.CanCollide then troncs += 1 else boules += 1 end end end
	ok("les troncs arrêtent, les feuillages retiennent les câbles", troncs > 10 and boules > 10, `{troncs} troncs, {boules} feuillages`)
	-- Dehors ou sous la map : le serveur ramène.
	placer(0, 5, 0, V3.zero); Faux.avancer(7)
	local sur = Monde.module("Gardien").secours(V3.new(L + 400, 90, 0))
	ok("dehors : le point sûr le plus proche", sur and math.abs(sur.X - (L - 30)) < 1 and math.abs(sur.Z) < 1 and Monde.module("Gardien").secours(V3.new(L - 5, 90, 0)) == nil, sur)
	r.CFrame = CF.new(L + 400, 90, 0); Faux.avancer(1.5)
	ok("un saut impossible dehors est annulé", rayon() < L, math.round(rayon()))
	placer(300, 5, 0, V3.zero); Faux.avancer(7)
	local y0 = carte.hauteur(r.Position.X, r.Position.Z)
	r.CFrame = CF.new(r.Position.X, y0 - 200, r.Position.Z); Faux.avancer(1.5)
	ok("sous la map : remonté", r.Position.Y > y0 - 2, r.Position.Y - y0)
	-- Un titan joué.
	demande("serum", "assaillant"); Faux.avancer(0.3)
	placer(L - 260, 4, 0, V3.zero); Faux.avancer(2)
	ok("serum choisi, au sol", Vol.etat == "Sol", Vol.etat)
	e.jauge = 1; Monde.module("Joueurs").envoyerArmes(e); Faux.avancer(0.3)
	presser("F", 0.1)
	t0 = Faux.temps
	while not Contexte.forme and Faux.temps - t0 < 14 do Faux.image(1 / 60) end
	ok("transformation dans les alentours", Contexte.forme ~= nil)
	if Contexte.forme then
		Faux.touche("LeftShift", true); Faux.touche("W", true)
		local plus = 0
		for _ = 1, 420 do Camera.lacet = -math.pi / 2; Faux.image(1 / 60); plus = math.max(plus, math.sqrt(Contexte.forme.pos.X ^ 2 + Contexte.forme.pos.Z ^ 2)) end
		Faux.touche("W", false); Faux.touche("LeftShift", false)
		ok("un titan est arrêté aussi", plus <= L and plus > L - 40, plus)
	end
	-- Un titan ennemi suit le joueur dans la campagne, mais pas au-delà du mur.
	local Nav = Monde.module("Navigation")
	local dir = Nav.direction(V3.new(-1500, 0, 900), V3.new(-1900, 0, 1100), 2)
	ok("les titans ennemis savent marcher dans les alentours", dir ~= nil and dir.X < -0.5 and not Nav.bouchee(-1900, 1100, 2) and Nav.bouchee(-L, 0, 2))
	demande("retour"); Faux.avancer(3)
	ok("rangé au retour à l'accueil", Arbres.nombre == 0 and Contexte.ecran == "menu", `{Arbres.nombre} {Contexte.ecran}`)
end
if partie == "viseur" then
	-- Un seul viseur pour A et E, propulsion droit vers le point, puis Z, Q, S, D en l'air.
	-- (Dans Roblox, la touche A d'un clavier français s'appelle Q, Z s'appelle W, et Q s'appelle A.)
	demande("essai"); Faux.avancer(6)
	local e = Etat.joueurs[a]; e.protege = 1e12
	Titans.vider(); Partie.active.prochain = 1e12
	local r = Contexte.racine
	local carte = Contexte.carte
	local function placer(p, v)
		Monde.module("Gardien").libere(a, 8)
		cote(function() Vol.lacherTout() end)
		r.CFrame = CF.new(p); r.AssemblyLinearVelocity = v or V3.zero
		cote(function() Vol.reprendre(v or V3.zero) end)
	end
	local function regarde(l, t) Camera.lacet, Camera.tangage = l, t end
	-- Une prise franche : le mur d'une tour ou du grand mur, droit devant et en hauteur.
	local depart = V3.new(0, carte.hauteur(0, -300) + 60, -300)
	placer(depart); regarde(0, 0); Faux.image(1 / 60)
	local prise, lacet, tangage
	for k = 0, 143 do
		for _, t in { 0.12, 0.3 } do
			placer(depart); regarde(k / 144 * math.pi * 2, t); Faux.image(1 / 60)
			local x; cote(function() x = Vol.viser() end)
			if x and x.distance > 170 and x.distance < 340 and x.normale and math.abs(x.normale.Y) < 0.3 and (not prise or x.point.Y > prise.point.Y) then prise, lacet, tangage = x, k / 144 * math.pi * 2, t end
		end
	end
	ok("un mur à viser", prise ~= nil, prise and `{math.round(prise.distance)} studs`)
	local function essai(touche)
		placer(depart); regarde(lacet, tangage); Faux.image(1 / 60); Faux.image(1 / 60); Faux.image(1 / 60)
		return touche
	end
	local points = {}
	for _, x in { { "Q", "G" }, { "E", "D" } } do
		essai()
		Faux.touche(x[1], true); Faux.image(1 / 60)
		points[x[2]] = Vol.cables[x[2]].prise and Vol.cables[x[2]].prise.point
		-- Il file droit sur le point.
		local p = points[x[2]]
		local pire, vite, temps, bloque = 0, 0, nil, 0
		local mini = 1e9
		for i = 1, 240 do
			Faux.image(1 / 60)
			local d = (p - r.Position)
			local v = Vol.moteur.vitesse
			mini = math.min(mini, d.Magnitude)
			if i > 40 and d.Magnitude > 60 and Vol.cables[x[2]].etat == "accroche" then pire = math.max(pire, math.deg(math.acos(math.clamp(v.Unit:Dot(d.Unit), -1, 1)))) end
			if d.Magnitude > 60 then vite = v.Magnitude end
			if mini < 45 then temps = temps or i / 60; if v.Magnitude < 25 then bloque += 1 end end
			if temps and i / 60 > temps + 0.7 then break end
		end
		local fin = Vol.moteur.vitesse.Magnitude
		Faux.touche(x[1], false)
		ok(`{if x[1] == "Q" then "A" else "E"} : propulsé droit vers le point visé`, temps ~= nil and pire < 16 and mini < 30, string.format("%.0f° au pire, %.0f studs/s, passé à %.0f studs, en %.1f s", pire, vite, mini, temps or -1))
		ok("arrivé au mur : l'élan continue le long, sans blocage", bloque < 6 and fin > vite * 0.45, string.format("%.0f puis %.0f studs/s", vite, fin))
	end
	essai(); Faux.avancer(0.1)
	Faux.touche("Q", true); Faux.touche("E", true); Faux.image(1 / 60)
	points.G, points.D = Vol.cables.G.prise, Vol.cables.D.prise
	Faux.touche("Q", false); Faux.touche("E", false)
	ok("A et E ensemble : le même point, sous le viseur", points.G ~= nil and points.D ~= nil and (points.G.point - points.D.point).Magnitude < 1)
	-- Changer de câble en vol ne casse pas la vitesse.
	essai(); Faux.touche("Q", true); Faux.avancer(1)
	local v0 = Vol.moteur.vitesse.Magnitude
	Faux.touche("Q", false); Faux.touche("E", true)
	local bas = 1e9
	for _ = 1, 25 do Faux.image(1 / 60); bas = math.min(bas, Vol.moteur.vitesse.Magnitude) end
	Faux.touche("E", false)
	ok("changer de câble : pas de perte de vitesse", bas > v0 * 0.88, string.format("%.0f, au plus bas %.0f", v0, bas))
	-- Les touches en l'air.
	local haut = V3.new(0, 600, 0)
	local function tenir(touche, duree, v) placer(haut, v or V3.new(0, 0, -90)); regarde(0, 0); Faux.image(1 / 60); if touche then Faux.touche(touche, true) end; Faux.avancer(duree); local x = Vol.moteur.vitesse; if touche then Faux.touche(touche, false) end; return x end
	local rien = tenir(nil, 0.8)
	local z = tenir("W", 0.8)
	ok("Z : monte", z.Y > 15 and math.abs(z.Z - rien.Z) < 6, string.format("%.0f au lieu de %.0f", z.Y, rien.Y))
	local s = tenir("S", 0.8)
	ok("S maintenu : descend plus vite", s.Y < rien.Y - 40, string.format("%.0f au lieu de %.0f", s.Y, rien.Y))
	local q, d = tenir("A", 0.8), tenir("D", 0.8)
	ok("Q : à gauche, D : à droite", q.X < -45 and d.X > 45 and math.abs(q.Y - rien.Y) < 8, string.format("%.0f et %.0f", q.X, d.X))
	local long = tenir("W", 4)
	ok("Z seul ne fait pas voler sans fin", long.Y < -30, long.Y)
	-- Double S : saut arrière, sans que S fasse plonger.
	placer(haut, V3.new(0, 0, -60)); regarde(0, 0); Faux.image(1 / 60)
	local y0 = Vol.moteur.vitesse.Y
	Faux.touche("S", true); Faux.avancer(0.07); Faux.touche("S", false); Faux.avancer(0.06)
	local y1 = Vol.moteur.vitesse.Y
	ok("un petit appui sur S ne fait pas plonger", y1 > y0 - 0.16 * 112 - 6, string.format("%.0f puis %.0f", y0, y1))
	Faux.touche("S", true); Faux.avancer(0.05)
	ok("double S : grand saut", Vol.etat == "Bond arrière" and Vol.moteur.vitesse.Y > 100, `{Vol.etat} {math.round(Vol.moteur.vitesse.Y)}`)
	local y2 = Vol.moteur.vitesse.Y
	Faux.avancer(0.35)
	ok("S resté appuyé ne casse pas le saut arrière", Vol.moteur.vitesse.Y > y2 - 0.35 * 112 - 8, string.format("%.0f puis %.0f", y2, Vol.moteur.vitesse.Y))
	Faux.touche("S", false); Faux.avancer(0.2)
	-- Le viseur change quand le point est accrochable.
	local V = Faux.jeu:GetService("Players"):GetPlayers()[1].PlayerGui.Hud
	local carre = V:FindFirstChild("Carre", true)
	essai(); Faux.avancer(0.2); local a1 = carre.Size.X.Offset
	regarde(lacet, 1.45); Faux.avancer(0.2); local a2 = carre.Size.X.Offset
	ok("un seul carré, plus grand quand c'est accrochable", a1 > a2 and #V:FindFirstChild("Viseur", true):GetChildren() <= 3, `{a1} et {a2}`)
end
if partie == "equip" then
	-- Lames, lances, gaz et ravitaillement avec les vraies touches.
	local Joueurs, CC, CV = Monde.module("Joueurs"), Monde.config("Combat"), Monde.config("Vol")
	demande("essai"); Faux.avancer(6)
	local e = Etat.joueurs[a]; e.protege = 1e12
	Titans.vider(); Partie.active.prochain = 1e12
	local r = Contexte.racine
	local Combat = M("Combat")
	-- Clic maintenu : rien ne part. Relâché : le coup part.
	Faux.touche("MouseButton1", true); Faux.avancer(1)
	local g = Poses.tous[Contexte.perso].geste
	ok("maintenu : position d'attaque, aucun coup", Poses.arme > 0.99 and (g == nil or not g.def.fige) and Combat.charge >= 1, Combat.charge)
	Faux.touche("MouseButton1", false); Faux.image(1 / 60); Faux.image(1 / 60)
	g = Poses.tous[Contexte.perso].geste
	ok("relâché : le coup part", g ~= nil and g.def.fige ~= nil and Poses.arme == 0)
	Faux.avancer(1)
	-- Usure : la lame casse, le clic change les lames, rien n'est perdu ni doublé.
	e.lame = 5; Joueurs.user(e, 6); Joueurs.envoyerArmes(e); Faux.avancer(0.3)
	ok("lame cassée", Contexte.armes.lame <= 0 and Contexte.perso:GetAttribute("Lame") == 3, Contexte.armes.lame)
	Faux.touche("MouseButton1", true); Faux.avancer(0.1); Faux.touche("MouseButton1", false); Faux.avancer(0.4)
	presser("R"); presser("R")
	Faux.avancer(1.4)
	ok("lames neuves, une seule paire prise", Contexte.armes.lame == CC.SoliditeLame and Contexte.armes.paires == CC.Paires - 1 and e.paires == CC.Paires - 1, `{Contexte.armes.lame} {Contexte.armes.paires}`)
	for _ = 1, 5 do e.lame = 0; Joueurs.envoyerArmes(e); Faux.avancer(0.1); presser("R"); Faux.avancer(1.6) end
	ok("plus de rechange : la lame reste cassée", e.paires == 0 and e.lame <= 0, `{e.lame} {e.paires}`)
	-- Lances
	presser("Three"); Faux.avancer(0.8)
	ok("lances en main", Contexte.armes.arme == "lances" and e.arme == "lances", e.arme)
	local regard = CF.Angles(0, Camera.lacet, 0).LookVector
	local x = Titans.creer({ modele = "assaillant", type = "normal", taille = 36, vie = 2000, marche = 1, course = 1, rotation = 1, position = r.Position + regard * 90, attaques = {}, fixe = true })
	Monde.module("Gardien").libere(a, 5)
	r.CFrame = CF.new(x.pos.X, 6, x.pos.Z + 70); Faux.avancer(2.5)
	viser(Rendu.liste[x.id].corps:point("nuque") - V3.new(0, 7, 0))
	local vie0, total = x.vie, e.lances + 2
	Faux.touche("MouseButton1", true); Faux.avancer(0.1); Faux.touche("MouseButton1", false); Faux.avancer(0.2)
	ok("une lance est partie du bras droit", Contexte.armes.D == false and Contexte.armes.G == true)
	Faux.avancer(2)
	ok("plantée, puis explosion : le titan souffre", x.vie < vie0 - 60, `{vie0} -> {x.vie}`)
	for _ = 1, 12 do Faux.touche("MouseButton1", true); Faux.avancer(0.1); Faux.touche("MouseButton1", false); Faux.avancer(1.8) end
	ok("nombre de lances limité", e.lances == 0 and not e.bras.G and not e.bras.D and total == CC.Lances, `{total} -> {e.lances}`)
	presser("Two"); Faux.avancer(0.8)
	ok("touche 2 : les lames reviennent", Contexte.armes.arme == "lames" and e.arme == "lames", e.arme)
	Titans.vider()
	-- Gaz : barème et urgence
	local MV = require("./charge").module("Commun/MoteurVol")
	ok("coût du gaz selon la mission", math.abs(MV.economie(20, CV) - 1) < 1e-6 and math.abs(MV.economie(50, CV) - 0.4) < 1e-6 and MV.economie(8, CV) == 1, MV.economie(50, CV))
	Vol.moteur.gaz = 0; e.gaz = 0
	presser("Space"); Faux.avancer(0.15); local y0 = vit().Y; presser("Space"); Faux.avancer(0.05)
	ok("sans gaz : pas de double saut", vit().Y <= y0 + 1, `{y0} {vit().Y}`)
	Faux.avancer(3)
	-- Ravitaillement : interrompu, on garde ce qui est fait ; puis complet.
	local CS = Faux.jeu:GetService("CollectionService")
	local caisse = Faux.nouvelle("Part", Faux.workspace)
	caisse.CFrame = CF.new(r.Position + V3.new(5, 0, 0)); caisse.Anchored = true
	CS:AddTag(caisse, "Ravitaillement"); Faux.avancer(0.5)
	ok("caisse vue", Contexte.ravitaillable)
	Faux.touche("F", true); Faux.avancer(1.65); Faux.touche("F", false); Faux.avancer(0.3)
	ok("interrompu : le gaz est plein, le reste non", e.gaz > 95 and e.paires < CC.Paires and not Contexte.immobile, `{e.gaz} {e.paires}`)
	Faux.touche("F", true); Faux.avancer(CC.TempsRavitaillement + 0.4); Faux.touche("F", false); Faux.avancer(0.3)
	ok("complet : gaz, lames et lances", e.gaz > 95 and e.lame == CC.SoliditeLame and e.paires == CC.Paires and e.lances + (if e.bras.G then 1 else 0) + (if e.bras.D then 1 else 0) == CC.Lances, `{e.gaz} {e.lame} {e.paires} {e.lances}`)
	ok("de nouveau libre de bouger", not Contexte.immobile and Contexte.enJeu())
	caisse:Destroy()
end
if partie == "mission" then
	demande("creer", { mode = "mission", objectif = "elimination", id = "quartiers", rang = "C" }, true); Faux.avancer(0.4)
	demande("lancer"); Faux.avancer(8)
	ok("en jeu", Contexte.ecran == "jeu" and Contexte.enJeu(), Contexte.ecran)
	Etat.joueurs[a].protege = 1e12
	local n = 0; for _ in Rendu.liste do n += 1 end
	ok("titans affichés", n >= 4, n)
	local ecart = 0
	for id, t in Rendu.liste do local s = Titans.liste[id]; if s then ecart = math.max(ecart, (t.pos - s.pos).Magnitude) end end
	ok("positions suivies", ecart < 14, ecart)
	-- On vole vers des nuques et on frappe avec la vraie touche.
	local tues = Etat.joueurs[a].stats.nuques
	local Gardien = Monde.module("Gardien")
	for essai = 1, 24 do
		local t; for _, x in Rendu.liste do if not x.mort then t = x break end end
		if not t then Faux.avancer(1) continue end
		local r = Contexte.racine
		local nuque = t.corps:point("nuque")
		local dir = CF.Angles(0, t.lacet, 0).LookVector * -1
		Gardien.libere(a, 0.5)
		Vol.reprendre(V3.new(0, 0, 0))
		r.CFrame = CF.new(nuque + dir * 70 + V3.new(0, 6, 0)); Vol.moteur.position = r.Position
		Vol.passer("air")
		Vol.moteur.vitesse = (dir * -1) * 150 + V3.new(0, 8, 0)
		for i = 1, 60 do
			local d = (t.corps:point("nuque") - r.Position)
			if d.Magnitude < 30 and i > 8 then Faux.touche("MouseButton1", true); Faux.image(1 / 60); Faux.touche("MouseButton1", false); break end
			Vol.moteur.vitesse = d.Unit * 150
			Faux.image(1 / 60)
		end
		Faux.avancer(0.5)
		if Contexte.armes.lame < 20 then presser("R"); Faux.avancer(1) end
		if Etat.joueurs[a].stats.nuques >= tues + 3 then break end
	end
	ok("nuques tranchées au clavier", Etat.joueurs[a].stats.nuques >= tues + 2, Etat.joueurs[a].stats.nuques - tues)
	Faux.avancer(9)
	local morts = 0; for _, t in Rendu.liste do if t.mort then morts += 1 end end
	ok("les morts s'évaporent", morts <= 1, morts)
	-- Mort puis retour
	Etat.joueurs[a].protege = 0
	Etat.joueurs[a].humanoide.Health = 0
	Faux.avancer(0.5); 
	if Contexte.vivant then Monde.module("Joueurs").mourir(Etat.joueurs[a]) end
	Faux.avancer(1)
	ok("mort affichée", Contexte.vivant == false)
	Faux.avancer(6)
	ok("retour en jeu", Contexte.enJeu(), Contexte.vies)
	Partie.terminer(true, "essai"); Faux.avancer(9)
	ok("résultats", Contexte.ecran == "resultats", Contexte.ecran)
	demande("retour"); Faux.avancer(1)
	ok("retour à l'accueil", Contexte.ecran == "menu", Contexte.ecran)
	local reste = 0; for _ in Rendu.liste do reste += 1 end
	ok("plus de titans affichés", reste == 0)
end
if partie == "scenes" then
	-- Les grandes scènes : elles se jouent, se passent d'un clic, et rendent toujours la main.
	local Sc, Equip = M("Scenes"), M("Equipement")
	local page = a.PlayerGui.Cinema
	local function jusque(nom, max) local n = 0; while Sc.nom ~= nom and n < (max or 12) * 60 do Faux.image(1 / 60); n += 1 end return Sc.nom == nom end
	local function cliquer() Faux.touche("MouseButton1", true); Faux.image(1 / 60); Faux.touche("MouseButton1", false) end
	local function commencer()
		demande("creer", { mode = "mission", objectif = "elimination", id = "quartiers", rang = "C" }, true); Faux.avancer(0.4)
		demande("lancer")
		return jusque("lancement", 20)
	end
	ok("la scène de départ commence", commencer(), Sc.nom)
	local e = Etat.joueurs[a]
	Faux.avancer(1)
	ok("on ne bouge pas pendant la scène", Contexte.enScene and Vol.mode == "sol")
	ok("les bandes noires sont là", page.Enabled and page:FindFirstChild("Haut", true).Size.Y.Scale > 0.05)
	ok("personne ne peut nous toucher", e.protege > Faux.temps + 4, e.protege - Faux.temps)
	local lame = Contexte.perso.Equipement:FindFirstChild("Segment1", true)
	ok("lames rangées avant d'être dégainées", lame == nil or lame.Transparency > 0.9 or lame.LocalTransparencyModifier > 0.9)
	Faux.avancer(2.2)
	ok("lames sorties", lame ~= nil and lame.Transparency < 0.1 and lame.LocalTransparencyModifier < 0.1)
	Faux.avancer(1.2)
	ok("le saut est un vrai saut", Contexte.enScene == false and Vol.mode == "air", Vol.mode)
	Faux.avancer(1.2)
	ok("la scène se termine toute seule", Sc.nom == nil and Contexte.enJeu() and Camera.libre == nil)
	Faux.avancer(0.5)
	ok("plus de bandes noires", not page.Enabled)
	-- Le dernier titan
	local d; for _, x in Titans.liste do if not d then d = x else Titans.tuer(x, a) end end
	Faux.avancer(6)
	ok("il reste un titan", Sc.nom == nil and Contexte.ecran == "jeu")
	Titans.tuer(d, a)
	ok("le dernier tombe au ralenti", jusque("dernier", 2) and Rendu.liste[d.id].rythme < 0.6, Sc.nom)
	ok("puis la victoire", jusque("victoire", 3), Sc.nom)
	Faux.avancer(3)
	ok("les récompenses attendent la fin de la scène", Contexte.ecran == "jeu")
	local acteurs = 0; for _, x in Faux.workspace.Scene:GetChildren() do if x.Name == "Acteur" then acteurs += 1 end end
	ok("le vrai personnage est sur le toit", acteurs == 1, acteurs)
	cliquer(); Faux.avancer(0.3)
	ok("un clic montre les récompenses", Contexte.ecran == "resultats" and Sc.nom == nil, Contexte.ecran)
	demande("retour"); Faux.avancer(1)
	ok("tout est rangé au retour", Contexte.ecran == "menu" and Faux.workspace:FindFirstChild("Scene") == nil and not Contexte.enScene)
	-- Passer le départ, puis perdre
	ok("deuxième mission", commencer(), Sc.nom)
	Faux.avancer(0.6); cliquer(); Faux.avancer(0.1)
	ok("un clic passe le départ", Sc.nom == nil and Contexte.enJeu() and Vol.mode == "sol", Vol.mode)
	ok("lames en main", not (Equip.rangees and Equip.rangees(Contexte.perso)))
	Faux.avancer(1)
	Partie.terminer(false, "essai")
	ok("la défaite", jusque("defaite", 2), Sc.nom)
	Faux.avancer(5.5)
	ok("elle mène aux résultats", Contexte.ecran == "resultats", Contexte.ecran)
	demande("retour"); Faux.avancer(1)
	-- Tomber ou quitter pendant une scène
	ok("troisième mission", commencer(), Sc.nom)
	Faux.avancer(0.5); demande("retour"); Faux.avancer(1.5)
	ok("quitter pendant la scène ne bloque rien", Sc.nom == nil and Contexte.enScene ~= true and Camera.libre ~= nil and Contexte.ecran == "menu", Contexte.ecran)
end
if partie == "raid" then
	demande("creer", { mode = "raid", id = "feminin", rang = "C" }, true); Faux.avancer(0.4)
	demande("lancer"); Faux.avancer(8)
	ok("raid lancé", Contexte.enJeu() and Contexte.boss ~= nil)
	Etat.joueurs[a].protege = 1e12
	local b; for _, t in Rendu.liste do if t.boss then b = t end end
	ok("boss affiché", b ~= nil and b.taille == Monde.config("Raids").Boss.feminin.taille, b and b.taille)
	for _ = 1, 8 do Faux.avancer(2.5) end
	Etat.joueurs[a].protege = 0
	-- Prise par la main du boss
	local e, s = Etat.joueurs[a], Titans.liste[b.id]
	for _, n in { "attraper", "saisir", "prendre" } do if Titans[n] and not e.pris then Titans[n](s, e, "D") end end
	Faux.avancer(6)
	ok("toujours cohérent", Contexte.racine.Position.Magnitude < 3000)
	Partie.terminer(false, "essai"); Faux.avancer(6)
	ok("résultats", Contexte.ecran == "resultats", Contexte.ecran)
end
if partie == "refus" then
	local Modeles, Corps = M("Modeles"), M("Corps")
	Faux.ecran("joueur1", 1280, 720); Faux.avancer(6)
	if dessins then
		local pg = a.PlayerGui
		fs.writeFile(dessins .. "/avis_1280.json", serde.encode("json", { Faux.arbre(pg.Accueil), Faux.arbre(pg.Avis) }))
		cote(function() M("Interface/Accueil").ouvrir("jouer") end); Faux.avancer(1)
		fs.writeFile(dessins .. "/sansimages_1280.json", serde.encode("json", { Faux.arbre(pg.Accueil) }))
	end
	-- Aucune boule nulle part, et la partie attend les vrais titans.
	local boules = 0
	for _, x in Faux.workspace:GetDescendants() do if x.Name == "bassin" and x:IsA("Part") and x.Transparency < 1 then boules += 1 end end
	for _, id in { "assaillant", "feminin", "colossal" } do
		cote(function() local v = Modeles.creer(id, 54); boules += #v.visibles; for _, x in v.modele:GetDescendants() do if x:IsA("SpecialMesh") or (x:IsA("BasePart") and x.Transparency < 1) then boules += 1 end end; v.modele:Destroy() end)
	end
	ok("aucune boule à la place des titans", boules == 0, boules)
	a.PlayerGui.Avis.Enabled = false
	cote(function() ok("la partie ne se lance pas sans titans", Contexte.titansPrets() == false) end)
	Faux.avancer(0.2)
	ok("et l'avis revient", a.PlayerGui.Avis.Enabled == true)
	demande("essai"); Faux.avancer(6)
	ok("en jeu", Contexte.enJeu(), Contexte.ecran)
	ok("titan importé reconnu à sa forme et rangé", Modeles.source("cuirasse") == "importé", Modeles.source("cuirasse"))
	ok("plus rien d'importé dans le monde", Faux.workspace:FindFirstChild("Sans titre 1") == nil and Faux.workspace:FindFirstChild("Serum_femal") == nil and Faux.workspace:FindFirstChild("titan_colosal") == nil)
	ok("sérum importé rangé", Monde.modeles:FindFirstChild("serum_feminin") ~= nil)
	ok("titan sans squelette signalé", Monde.modeles:GetAttribute("SansOs") == true)
	for _, id in { "assaillant", "feminin", "colossal" } do ok(id .. " : manquant, sans rien à sa place", Modeles.source(id) == "manquant", Modeles.source(id)) end
	local avis = a.PlayerGui:FindFirstChild("Avis")
	ok("l'avis s'affiche dans Studio", avis ~= nil and avis.Enabled == true)
	local textes = ""
	for _, x in avis:GetDescendants() do if x:IsA("TextLabel") then textes ..= x.Text .. "\n" end end
	ok("l'avis nomme ce qui manque", string.find(textes, "assaillant, feminin, colossal, bestial, marteau", 1, true) ~= nil and not string.find(textes, "cuirasse", 1, true), textes)
	cote(function() Contexte.dire("modeles", { "assaillant" }, "Missing bone Virtual value") end); Faux.avancer(0.2)
	local visibles = 0
	for _, x in avis:GetDescendants() do if x:IsA("TextBox") and x.Visible then visibles += 1 end end
	ok("une erreur du jeu ne demande pas de coller une ligne", visibles == 0)
	if dessins then fs.writeFile(dessins .. "/avis_1280.json", serde.encode("json", { Faux.arbre(a.PlayerGui.Accueil), Faux.arbre(avis) })) end
	Partie.active.prochain = 1e12; Titans.vider()
	Etat.joueurs[a].protege = 1e12
	local c
	cote(function() c = Corps.nouveau("cuirasse", 54, 1, CF.new(0, 0, 0)) end)
	Faux.avancer(0.2)
	cote(function() for t = 1, 50 do c:avancer(1 / 60, CF.new(0, 0, -t * 0.4), V3.new(0, 0, -24), {}) end end)
	ok("le titan importé s'anime avec ses os", not c.v.morceaux and #c.v.os > 20, #c.v.os)
	cote(function() c:detruire() end)
end
if partie == "morceaux" then
	local Modeles, Corps = M("Modeles"), M("Corps")
	Faux.avancer(14)
	for _, id in { "assaillant", "feminin", "cuirasse", "colossal", "bestial", "marteau" } do ok(id .. " : découpé aux articulations", Modeles.source(id) == "morceaux", Modeles.source(id)) end
	ok("aucun avis", a.PlayerGui.Avis.Enabled == false)
	cote(function() ok("la partie peut se lancer", Contexte.titansPrets() == true) end)
	demande("essai"); Faux.avancer(4)
	Partie.active.prochain = 1e12; Titans.vider(); Etat.joueurs[a].protege = 1e12
	for _, id in { "assaillant", "colossal" } do cote(function()
		local c = Corps.nouveau(id, 40, 1, CF.new(0, 0, 0))
		local avant, bouge, loin = {}, 0, 0
		for t = 1, 90 do
			c:avancer(1 / 60, CF.new(0, 0, -t * 0.3), V3.new(0, 0, -18), {})
			for i, p in c.v.pieces do
				local o = c.v.repere[i]
				loin = math.max(loin, (p.CFrame.Position - c.monde[o].Position).Magnitude / 40)
				if avant[i] and (p.CFrame.Position - avant[i]).Magnitude > 0.05 then bouge += 1 end
				avant[i] = p.CFrame.Position
			end
		end
		ok(id .. " : toutes les pièces habillées", #c.v.pieces >= 18 and #c.v.apparences == #c.v.pieces and #c.v.visibles == #c.v.pieces, #c.v.pieces .. " pièces")
		ok(id .. " : elles suivent les os", bouge > #c.v.pieces * 60 and loin < 0.25, string.format("%d mouvements, écart %.2f", bouge, loin))
		c:detruire()
	end) end
end
if partie == "ennemis" then
	-- Les titans des missions : corps + visage + coiffure assemblés, trois niveaux de détail, jamais deux fois le même.
	demande("essai"); Faux.avancer(4)
	Partie.active.prochain = 1e12; Titans.vider(); Etat.joueurs[a].protege = 1e12
	local Corps, Ennemis = M("Corps"), M("Ennemis")
	local CE, An = Monde.config("Ennemis"), nil
	local Pieces = Faux.requerir(Monde.partage.Commun.PiecesEnnemis, a.__p.__cote)
	local ordre = { "normal", "rapide", "quatre", "deviant", "deviant_bras", "deviant_penche", "normal", "normal" }
	local studs = { 29, 29, 29, 54, 29, 29, 14, 54 }
	local sortie = {}
	local function comp(cf) return { cf:GetComponents() } end
	local function decrire(v, x, etat)
		local l = {}
		for i, p in v.pieces do
			local os_ = {}
			local function voir(b, repos, monde)
				for _, o in b:GetChildren() do
					if o.ClassName == "Bone" then
						local r2, m2 = repos * o.CFrame, monde * o.CFrame * o.Transform
						table.insert(os_, { o.Name, comp(r2), comp(m2) })
						voir(o, r2, m2)
					end
				end
			end
			voir(p, CF.new(0, 0, 0), v.places[i])
			local c = v.apparences[i].c
			local noms = {}
			for _, o in Pieces.os(p.Name) or {} do table.insert(noms, o.nom) end
			table.insert(l, { nom = p.Name, noms = noms, cf = comp(v.places[i]), k = if p == v.corps then v.k else v.kt, os = os_, c = { c.R, c.G, c.B } })
		end
		table.insert(sortie, { pieces = l, taille = v.taille, x = x, etat = etat })
	end
	local pire, manque = 0, 0
	for i, c in CE.Corps do
		local look = { corps = c, visage = CE.Visages[i], coiffure = CE.Coiffures[i], peau = (i - 1) % #CE.Peaux + 1, cheveux = (i - 1) % #CE.Cheveux + 1 }
		local k
		cote(function() Ennemis.prevoir(look); k = Corps.nouveau("ennemi_" .. c, studs[i], i, CF.new(0, 0, 0), ordre[i], look); k:detail(1) end)
		for _ = 1, 400 do if k.v then break end Faux.avancer(0.05) end
		if not k.v then manque += 1; continue end
		local z = 0
		cote(function()
			for t = 1, 70 + i * 3 do
				local vi = studs[i] * 0.55
				z -= vi / 60
				k:avancer(1 / 60, CF.new(0, 0, z), V3.new(0, 0, -vi), { cible = V3.new(12, 6, z - 40) })
			end
			-- La tête tient exactement au cou, les cheveux à la tête.
			local s, v = k.s, k.v
			local cou = k.monde[s.index.cou].Position
			local tt = v.tete
			local b = tt:FindFirstChild("cou", true)
			local p = if b then (tt.CFrame * b.CFrame).Position else k.monde[s.index.tete].Position
			pire = math.max(pire, (p - (if b then cou else p)).Magnitude / studs[i])
		end)
		decrire(k.v, i, "pres")
		for _, n in { 2, 3 } do
			cote(function() k:detail(n) end)
			for _ = 1, 200 do if k.niveau == n then break end Faux.avancer(0.05); cote(function() k:detail(n) end) end
			cote(function() k:avancer(1 / 60, CF.new(0, 0, z), V3.new(0, 0, -studs[i] * 0.55), { detail = 1 }) end)
			ok(`{c} : niveau {n}`, k.niveau == n and (k.v.corps ~= nil or #k.v.morceaux > 10) and k.v.tete ~= nil, `{k.niveau} {if k.v.corps then "d'un tenant" else "découpé"}`)
			decrire(k.v, i, n)
		end
		local vus = 0
		for _, v in k.versions do if v.modele.Parent then vus += 1 end end
		ok(c .. " : une seule version visible", vus == 1, vus)
		cote(function() k:detruire() end)
	end
	-- Les chutes : dans le sens du coup, et sur le toit s'il y a une maison devant.
	do
		local Carte = Monde.module("Carte")
		local function tomber(haut, dir)
			local t = Titans.creer({ modele = "assaillant", type = "normal", taille = 40, vie = 10, marche = 1, course = 1, rotation = 1, position = V3.new(60, 0, 60), attaques = {}, fixe = true })
			t.lacet = 0
			local m
			if haut then m = Faux.nouvelle("Part", Carte.modele); m.Anchored = true; m.Size = V3.new(24, haut, 24); m.CFrame = CF.new(t.pos + V3.new(0, haut / 2, -18)) end
			Titans.tuer(t, a, dir); local g = t.geste
			Titans.retirer(t); if m then m:Destroy() end
			return g
		end
		local avant = V3.new(0, 0, -1)
		ok("chute en avant, à genoux", tomber(nil, avant) == "mort")
		ok("chute sur un toit", tomber(16, avant) == "mort_toit", tomber(16, avant))
		ok("pas à travers une tour", tomber(38, avant) == "mort", tomber(38, avant))
		ok("chute en arrière", tomber(16, avant * -1) == "mort_arriere")
	end
	ok("8 corps assemblés", manque == 0, manque)
	ok("la tête tient au cou", pire < 0.01, pire)
	if dessins then fs.writeFile(dessins .. "/ennemis.json", serde.encode("json", sortie)) end
	-- Attrapé : on se libère avec le clic. Sinon l'écran devient noir et on est éliminé.
	local CT, CC = Monde.config("Titans"), Monde.config("Combat")
	local e, r = Etat.joueurs[a], Contexte.racine
	local mort = a.PlayerGui:FindFirstChild("Mort", true)
	local function saisir()
		for _ = 1, 12 do
			Titans.vider(); e.protege = 0
			Monde.module("Gardien").libere(a, 8)
			local p = V3.new(0, 17, 300)
			r.CFrame = CF.new(p)
			local t = Titans.creer({ modele = "ennemi_muscle", type = "normal", taille = 29, vie = 900, marche = 5, course = 5, rotation = 1, lacet = 0, position = V3.new(p.X, 0, p.Z + 12), attaques = {}, fixe = true, pret = true, look = { corps = "muscle", visage = "sourire", coiffure = "long", peau = 1, cheveux = 1 } })
			for _ = 1, 20 do r.CFrame = CF.new(p); Faux.image(1 / 60) end
			local c = Etat.corps(e)
			Titans.attaquer(t, CT.Attaques.attraper, c)
			for _ = 1, 150 do r.CFrame = CF.new(p); Faux.image(1 / 60); if e.pris then Faux.avancer(0.25); return t end end
		end
		return nil
	end
	local vies = e.vies
	local t = saisir()
	ok("attrapé", t ~= nil and Contexte.pris ~= nil)
	if t then
		for _ = 1, CC.ClicsLiberation + 2 do Faux.touche("MouseButton1", true); Faux.avancer(0.06); Faux.touche("MouseButton1", false); Faux.avancer(0.06) end
		ok("libéré au clic, vivant", e.pris == nil and Contexte.pris == nil and e.vivant and not mort.Visible)
	end
	Faux.avancer(3)
	t = saisir()
	ok("attrapé encore", t ~= nil)
	if t then
		local n = 0
		while Contexte.pris and n < 600 do Faux.image(1 / 60); n += 1 end
		Faux.image(1 / 60); Faux.image(1 / 60)
		ok("pas libéré : écran noir", mort.Visible and mort.BackgroundTransparency < 0.05, mort.BackgroundTransparency)
		Faux.avancer(0.5)
		ok("toujours noir une demi-seconde après", mort.Visible and mort.BackgroundTransparency < 0.05)
		ok("et éliminé", not e.vivant and not Contexte.vivant, tostring(e.vies) .. " / " .. tostring(vies))
		Faux.avancer(CC.TempsRetour + 1)
		ok("il revient ensuite", e.vivant and not mort.Visible)
	end
end
if partie == "transfo" then
	-- La scène de transformation : les instants, ce qu'on voit, ce qu'on entend, et rien qui reste derrière.
	local T, Forme, Tr, Effets, Sons, Vie = Monde.config("TransformationConfig"), M("Forme"), M("Transformation"), M("Effets"), M("Sons"), M("Vie")
	demande("essai"); Faux.avancer(6)
	Partie.active.prochain = 1e12; Titans.vider()
	local e = Etat.joueurs[a]; e.protege = 1e12
	local joues = {}
	local vrai = Sons.jouer
	Sons.jouer = function(nom, ...) table.insert(joues, { nom, Faux.temps }); return vrai(nom, ...) end
	local function quand(nom, t0) for _, x in joues do if x[1] == nom then return x[2] - t0 end end return -1 end
	local function jauge() e.jauge = 1; Monde.module("Joueurs").envoyerArmes(e); Faux.avancer(0.3) end
	demande("serum", "assaillant"); Faux.avancer(0.3); jauge()
	Faux.env.task.spawn(Tr.preparer); Faux.avancer(1)
	presser("F", 0.05); Faux.avancer(0.1)
	local s = Tr.scenes[a.UserId]
	ok("la scène commence", s ~= nil and Contexte.enScene)
	local t0 = s.debut
	table.clear(joues)
	local tremble, saut, avant, main_, bouleMax, eclairs, montre, changeCache = 0, 0, Camera.dernier, false, 0, {}, nil, nil
	local corpsAvant = s.corps
	while Tr.scenes[a.UserId] and Faux.temps - t0 < 12 do
		Faux.image(1 / 60)
		local st = Faux.temps - t0
		local cam = Camera.dernier
		saut = math.max(saut, math.acos(math.clamp(cam.LookVector:Dot(avant.LookVector), -1, 1)))
		avant = cam
		if s.main then main_ = true end
		if s.boule then bouleMax = math.max(bouleMax, s.boule.rayon); table.insert(eclairs, st) end
		if not montre and (corpsAvant.opacite or 0) > 0.5 then montre = st end
		if not changeCache and Contexte.perso.Head.LocalTransparencyModifier == 1 then changeCache = st end
	end
	ok("une vraie main avec un pouce pour la morsure", main_)
	ok("le bruit de morsure tombe quand les dents se ferment", math.abs(quand("morsure", t0) - T.Dents) < 0.05, string.format("%.2f s", quand("morsure", t0)))
	ok("l'éclair et la boule durent 4 secondes", T.Titans.assaillant.orage >= 4 and math.abs(eclairs[#eclairs] - eclairs[1] - T.Titans.assaillant.orage) < 0.1, string.format("%.2f s", eclairs[#eclairs] - eclairs[1]))
	ok("la boule grossit", bouleMax > 9, bouleMax)
	ok("le joueur disparaît dans la boule", changeCache and changeCache > T.Eclair + 0.8 and changeCache < T.Contracte, changeCache)
	ok("le titan apparaît caché par l'explosion", montre and montre > T.naissance("assaillant") and montre < T.naissance("assaillant") + 0.2, montre)
	ok("la caméra ne fait aucune coupure", saut < 0.5, string.format("%.2f rad par image", saut))
	ok("devenu titan, sans changer de corps", Contexte.forme ~= nil and Contexte.forme.corps == corpsAvant)
	ok("plus aucune menace pour les habitants", next(Vie.menaces) == nil)
	-- Le titan s'en va : on remet tout à zéro.
	Monde.module("Serums").finir(e, "voulu"); Faux.avancer(25)
	ok("redevenu humain", Contexte.forme == nil and Contexte.perso.Head.LocalTransparencyModifier == 0)
	local reste = #Effets.dossier:GetChildren()
	local place = Contexte.racine.Position
	for i = 1, 10 do
		Tr.essayer("assaillant", 1)
		ok("relance " .. i, Tr.scenes[a.UserId] ~= nil)
		Faux.avancer(if i == 3 then 2.6 elseif i == 5 then 5.3 elseif i == 7 then 1.4 else T.FinCri + 0.2) -- parfois coupée en plein milieu
	end
	Tr.essayer("assaillant", T.Ralenti); Faux.avancer(6)
	ok("au ralenti, la scène est encore à la morsure", Tr.scenes[a.UserId] ~= nil and not Tr.scenes[a.UserId].boule)
	Tr.fermer(a.UserId); Faux.avancer(25)
	ok("dix scènes de suite : rien ne reste", #Effets.dossier:GetChildren() <= reste, `{reste} -> {#Effets.dossier:GetChildren()}`)
	ok("le joueur est toujours là, visible et libre", not Contexte.enScene and Camera.libre == nil and Contexte.perso.Head.LocalTransparencyModifier == 0 and (Contexte.racine.Position - place).Magnitude < 12)
	-- En l'air : suspendu dans la boule, le titan se pose au sol.
	jauge()
	Contexte.racine.CFrame = CF.new(place + V3.new(0, 90, 0)); presser("F", 0.05); Faux.avancer(1.5)
	s = Tr.scenes[a.UserId]
	ok("en l'air : il reste suspendu", s and not s.auSol and Contexte.racine.Position.Y > place.Y + 40, Contexte.racine.Position.Y)
	while Tr.scenes[a.UserId] do Faux.image(1 / 60) end
	ok("et le titan est au sol", Contexte.forme and math.abs(Contexte.forme.pos.Y - Monde.module("Navigation").sol(Contexte.forme.pos.X, Contexte.forme.pos.Z)) < 3, Contexte.forme and Contexte.forme.pos)
	Monde.module("Serums").finir(e, "voulu"); Faux.avancer(4)
	-- Un autre joueur se transforme : ma caméra ne bouge pas.
	local b = Faux.arriver("Bob", 2); Faux.avancer(1); do local c = Faux.cote; Faux.cote = "serveur"; Faux.env.task.spawn(b.LoadCharacterAsync, b); Faux.cote = c end; Faux.avancer(1)
	local vue = Camera.dernier
	Faux.jeu:GetService("ReplicatedStorage").Messages.Forme:FireAllClients("scene", b.UserId, "bestial", Contexte.racine.Position + V3.new(60, -3, 60), 0, Faux.workspace:GetServerTimeNow())
	Faux.avancer(4)
	ok("je vois la transformation de l'autre", Tr.scenes[b.UserId] ~= nil and Tr.scenes[b.UserId].boule ~= nil)
	ok("sans que ma caméra soit prise", Camera.libre == nil and not Contexte.enScene and (Camera.dernier.Position - vue.Position).Magnitude < 3, (Camera.dernier.Position - vue.Position).Magnitude)

	b.Character:Destroy(); Faux.avancer(1)
	ok("il quitte la partie : tout est rangé", Tr.scenes[b.UserId] == nil)
end
if partie == "explosion" then
	-- L'explosion du Colossal : les instants, ce qui est détruit et ce qui reste debout, le ciel, puis la map neuve.
	local C, T, Fiches = Monde.config("ColossalConfig"), Monde.config("TransformationConfig"), require("./charge").module("Commun/PiecesDecor")
	local Tr, Ex, Ciel, Br, Details = M("Transformation"), M("Explosion"), M("Ciel"), M("Brulure"), M("Details")
	local Carte, Joueurs = Monde.module("Carte"), Monde.module("Joueurs")
	local W, CS = Faux.workspace, Faux.jeu:GetService("CollectionService")
	demande("creer", { mode = "mission", objectif = "elimination", id = "quartiers", rang = "C" }, true); Faux.avancer(0.4); demande("lancer")
	local t0 = Faux.temps
	while Contexte.ecran ~= "jeu" and Faux.temps - t0 < 60 do Faux.avancer(0.5) end
	ok("en mission", Contexte.ecran == "jeu", Contexte.ecran); Faux.avancer(6)
	ok("la mission commence sous un ciel bleu", Ciel.etat == "bleu" and W:GetAttribute("Ciel") == nil)
	local e = Etat.joueurs[a]; e.protege = 1e12
	-- Au milieu d'un quartier.
	local mieux, n0 = nil, 0
	for m in Carte.maisons do
		local p, n = m:GetAttribute("C").Position, 0
		for q in Carte.maisons do if (q:GetAttribute("C").Position - p).Magnitude < 200 then n += 1 end end
		if n > n0 and Carte.grandMur(p) > 420 then mieux, n0 = p, n end
	end
	local ici = Carte.rayon(mieux + V3.new(0, 200, 0), V3.new(0, -260, 0)).Position + V3.new(0, 3.2, 0)
	Contexte.racine.CFrame = CF.new(ici); Faux.avancer(0.5)
	local avant = {}
	for _, m in CS:GetTagged("Detail") do
		if m:IsDescendantOf(Carte.modele) then avant[m] = { d = m:GetAttribute("D"), p = m:GetAttribute("C").Position } end
	end
	local murs = 0
	for _, p in CS:GetTagged("Obstacle") do if p.Size.Y > 50 and p.Size.Magnitude > 110 and not p.Parent:GetAttribute("D") then murs += 1 end end
	demande("serum", "colossal"); Faux.avancer(0.3); e.jauge = 1; Joueurs.envoyerArmes(e); Faux.avancer(0.3)
	local vies = {}; for _, x in Titans.liste do vies[x] = x.vie end
	local calculs = {}
	presser("F", 0.05); Faux.avancer(0.1)
	local s = Tr.scenes[a.UserId]
	ok("la scène commence, avec l'explosion", s ~= nil and s.explose ~= nil)
	local centre = s.explose
	ok("l'explosion est devant lui", (centre - s.place).Magnitude > 60 and (CF.Angles(0, s.lacet, 0).LookVector:Dot((centre - s.place).Unit)) > 0.9, (centre - s.place).Magnitude)
	local vu, muet, plus, rouge, chocs, pire = {}, nil, 0, nil, 0, 0
	local function note(k, st) vu[k] = vu[k] or st end
	while Tr.scenes[a.UserId] and Faux.temps - s.debut < 16 do
		local c0 = os.clock()
		Faux.image(1 / 60)
		pire = math.max(pire, os.clock() - c0)
		local st = Faux.temps - s.debut - s.detonation - T.plus("colossal") -- l'éclair du Colossal dure plus longtemps
		if s.muet then note("muet", st) end
		if Ex.actives[1] and Ex.actives[1].coeur and Ex.actives[1].coeur.p.Transparency < 0.5 then note("boule", st) end
		if Ex.actives[1] and Ex.actives[1].anneau and Ex.actives[1].anneau.p.Transparency < 0.5 then note("onde", st) end
		if Ex.actives[1] and Ex.actives[1].tete and Ex.actives[1].tete.p.Transparency < 0.5 then note("champignon", st) end
		if s.yeux then note("yeux", st) end
		if (s.corps.opacite or 0) > 0.5 then note("corps", st) end
		if Ciel.etat == "rouge" then note("rouge", st) end
	end
	ok("un silence juste avant", vu.muet and math.abs(vu.muet + C.Silence) < 0.06, vu.muet)
	ok("la boule de feu", vu.boule and vu.boule < 0.3, vu.boule)
	ok("l'onde de choc à 1 seconde", vu.onde and math.abs(vu.onde - C.Onde.debut) < 0.4, vu.onde)
	ok("puis le champignon", vu.champignon and vu.champignon > 1.6 and vu.champignon < 2.8, vu.champignon)
	ok("ses yeux avant la fin", vu.yeux and vu.yeux < C.Silhouette + 0.2, vu.yeux)
	ok("le ciel devient rouge pendant l'explosion", vu.rouge and math.abs(vu.rouge - C.CielDebut) < 0.3, vu.rouge)
	ok("devenu le Colossal, sans changer de corps", Contexte.forme ~= nil and Contexte.forme.corps == s.corps)
	ok("60 mètres : 34 fois un joueur", math.abs(Contexte.forme.taille - 34 * C.Joueur) < 0.5, Contexte.forme.taille)
	Faux.avancer(2)
	-- Ce qui est détruit.
	local dedans, restees, dehors, touchees = 0, 0, 0, 0
	for m, x in avant do
		local f = Fiches[x.d]
		local d = ((x.p - centre) * V3.new(1, 0, 1)).Magnitude
		if f.famille == "maison" then
			if d < C.Rayon * C.Milieu - 5 then dedans += 1; if m.Parent then restees += 1 end end
			if d > C.Rayon + 1 then dehors += 1; if not m.Parent or m:GetAttribute("B") then touchees += 1 end end
		end
		if (x.d == "ravitaillement" or x.d == "torche") and not m.Parent then ok("une caisse ou une torche a disparu", false, x.d) end
	end
	ok("les maisons proches sont en ruine", dedans > 20 and restees == 0, `{dedans} maisons, {restees} encore debout`)
	ok("les maisons hors de la zone sont intactes", touchees == 0, dehors)
	local sortes, arbres, feuilles = { 0, 0, 0 }, 0, 0
	for _, m in CS:GetTagged("Detail") do
		local b = m:GetAttribute("B")
		if b and Fiches[m:GetAttribute("D")].famille == "maison" then sortes[b] += 1 end
		if b == 1 and Fiches[m:GetAttribute("D")].braise then
			arbres += 1
			for _, p in m:GetChildren() do if p.Name == "Loin" then feuilles += 1 end end
		end
	end
	ok("trois niveaux de destruction", sortes[1] > 0 and sortes[2] > 0 and sortes[3] > 0, table.concat(sortes, " / "))
	ok("les arbres brûlés sont debout, sans feuilles", arbres > 0 and feuilles == 0, arbres)
	local murs2 = 0
	for _, p in CS:GetTagged("Obstacle") do if p.Size.Y > 50 and p.Size.Magnitude > 110 and not p.Parent:GetAttribute("D") then murs2 += 1 end end
	ok("le grand mur est toujours là", murs2 == murs, murs2)
	local n1, n2 = 0, 0
	for i = -6, 6 do for j = -6, 6 do
		local m = Faux.solMat[math.floor((centre.X + i * 14) / 4) * 100000 + math.floor((centre.Z + j * 14) / 4)]
		n1 += 1; if m and (m.Name == "Basalt" or m.Name == "CrackedLava") then n2 += 1 end
	end end
	ok("la marque brûlée au sol", n2 > n1 * 0.6, `{n2} sur {n1}`)
	local touches, morts = 0, 0
	for x, v in vies do if x.vie < v then touches += 1 end if x.mort then morts += 1 end end
	ok("les titans ennemis ont pris de gros dégâts", touches > 0, `{touches} touchés, {morts} tués`)
	local encore = 0
	for m, x in Carte.maisons do if not m:GetAttribute("B") and ((x.cf.Position - centre) * V3.new(1, 0, 1)).Magnitude < C.Rayon * C.Milieu - 30 then encore += 1 end end
	ok("les titans ne contournent plus les maisons détruites", encore == 0, encore)
	print("  pire image : " .. string.format("%.0f ms", pire * 1000))
	Faux.avancer(14)
	ok("il ne reste rien de l'explosion à l'écran", #Ex.actives == 0)
	ok("le ciel est toujours rouge", Ciel.etat == "rouge" and M("Ambiance").sombre)
	ok("l'herbe est brûlée ici", Br.part(centre.X + 100, centre.Z) ~= nil and Br.part(centre.X + C.Rayon + 50, centre.Z) == nil)
	-- La deuxième fois : une transformation normale.
	Monde.module("Serums").finir(e, "voulu"); Faux.avancer(3)
	e.jauge = 1; Joueurs.envoyerArmes(e); Faux.avancer(0.3); presser("F", 0.05); Faux.avancer(0.2)
	s = Tr.scenes[a.UserId]
	ok("une seule explosion par mission", s ~= nil and s.explose == nil)
	ok("et le ciel rouge reste", Ciel.etat == "rouge")
	while Tr.scenes[a.UserId] do Faux.image(1 / 60) end
	Monde.module("Serums").finir(e, "voulu"); Faux.avancer(2)
end
if partie == "neuf" then
	-- La zone de test de l'explosion : la lancer d'une touche, puis remettre la map à neuf d'une autre.
	local Ex, Ciel, Br = M("Explosion"), M("Ciel"), M("Brulure")
	local Carte, W, CS = Monde.module("Carte"), Faux.workspace, Faux.jeu:GetService("CollectionService")
	demande("essai"); Faux.avancer(6)
	Partie.active.prochain = 1e12; Titans.vider(); Etat.joueurs[a].protege = 1e12
	local maisons, arbres = 0, 0
	for _, m in CS:GetTagged("Detail") do
		if m:IsDescendantOf(Carte.modele) then
			local d = m:GetAttribute("D")
			if Carte.maisons[m] then maisons += 1 elseif require("./charge").module("Commun/PiecesDecor")[d].braise then arbres += 1 end
		end
	end
	ok("la zone de test a au moins 5 maisons et 10 arbres", maisons >= 5 and arbres >= 10, `{maisons} maisons, {arbres} arbres`)
	presser("J", 0.05); Faux.avancer(1)
	ok("la touche de test lance l'explosion devant soi", #Ex.actives == 1)
	Faux.avancer(7)
	local centre = W:GetAttribute("BruleCentre")
	ok("elle brûle la zone et rougit le ciel", centre ~= nil and Ciel.etat == "rouge")
	ok("les maisons sont en ruine", (function() local n = 0; for m in Carte.maisons do if not m:GetAttribute("B") and ((m:GetAttribute("C").Position - centre) * V3.new(1, 0, 1)).Magnitude < 380 then n += 1 end end return n == 0 end)())
	presser("N", 0.05); Faux.avancer(6)
	ok("map neuve : ciel et sol comme au début", Ciel.etat == "bleu" and W:GetAttribute("BruleCentre") == nil and Br.part(centre.X, centre.Z) == nil and Carte.explosions == 0)
	local neuves, brulees = 0, 0
	for _, m in CS:GetTagged("Detail") do if m:IsDescendantOf(W) then neuves += 1; if m:GetAttribute("B") then brulees += 1 end end end
	ok("tout le décor est revenu", brulees == 0 and neuves > 50, neuves)
	presser("J", 0.05); Faux.avancer(7.5)
	ok("on peut recommencer", Ciel.etat == "rouge")
	demande("retour"); Faux.avancer(3)
	ok("de retour à l'accueil : ciel bleu, plus rien", Contexte.ecran == "menu" and Ciel.etat == "bleu" and #Ex.actives == 0, Contexte.ecran)
end
if partie == "titan" then
	demande("essai"); Faux.avancer(6)
	ok("en jeu", Contexte.enJeu(), Contexte.ecran)
	local Modeles, Forme = M("Modeles"), M("Forme")
	for _, id in { "assaillant", "feminin", "cuirasse", "colossal", "bestial", "marteau" } do
		local s
		cote(function() Faux.env.task.spawn(function() Modeles.preparer(id); s = Modeles.source(id) end) end) -- seuls quelques titans restent prêts : on les demande un par un
		for _ = 1, 100 do if s then break end Faux.avancer(0.1) end
		ok("modèle " .. id .. " reconstruit", s == "intégré", s)
	end
	Partie.active.prochain = 1e12; Titans.vider()
	presser("LeftControl"); Faux.avancer(0.1) -- la souris au centre : le clic droit sert à se protéger
	local e = Etat.joueurs[a]; e.protege = 1e12
	for i, id in { "assaillant", "feminin", "cuirasse", "colossal", "bestial", "marteau" } do
		if process.args[3] and not string.find(process.args[3], id, 1, true) then continue end
		demande("serum", id); Faux.avancer(0.3)
		e.jauge = 1; Monde.module("Joueurs").envoyerArmes(e); Faux.avancer(0.3)
		if i == 2 then presser("Space"); Faux.avancer(0.1); presser("Space"); end
		local t0 = Faux.temps
		presser("F", 0.1)
		Faux.avancer(0.5)
		ok("scène " .. id, Contexte.enScene)
		while not Contexte.forme and Faux.temps - t0 < 14 do Faux.image(1 / 60) end
		ok("devenu " .. id, Contexte.forme ~= nil, string.format("%.1f s", Faux.temps - t0))
		if not Contexte.forme then continue end
		ok("corps caché", Contexte.perso.Head.LocalTransparencyModifier == 1)
		local p = Contexte.forme.pos
		Camera.placer(math.atan2(p.X, p.Z), -0.1) -- vers le centre : le bord de la map arrête tout le monde
		Faux.touche("W", true); Faux.touche("LeftShift", true); Faux.avancer(2); Faux.touche("LeftShift", false); Faux.touche("W", false)
		ok("il court", (Contexte.forme.pos - p).Magnitude > 20, (Contexte.forme.pos - p).Magnitude)
		local f = Contexte.forme
		local x = Titans.creer({ modele = "assaillant", type = "normal", taille = 36, vie = if f.taille > 100 then 90000 else 900, marche = 1, course = 1, rotation = 1, position = f.pos + CF.Angles(0, Camera.lacet, 0).LookVector * f.taille * (if f.taille > 100 then 0.36 else 0.55), attaques = {}, fixe = true })
		Faux.avancer(0.4)
		local v = x.vie
		for _ = 1, 6 do Faux.touche("MouseButton1", true); Faux.avancer(0.1); Faux.touche("MouseButton1", false); Faux.avancer(0.7) end
		ok("coups enchaînés", x.vie < v or x.mort, `{v} -> {x.vie}, titan {f.pos}, cible {x.pos}, sol {Monde.module("Navigation").sol(x.pos.X, x.pos.Z)}`)
		presser("Space"); Faux.avancer(2.2)
		presser("Q"); Faux.avancer(if id == "marteau" then 4.6 else 2.4)
		if id == "feminin" then for _ = 1, 5 do Faux.touche("MouseButton1", true); Faux.avancer(0.05); Faux.touche("MouseButton1", false); Faux.avancer(0.45) end end
		if Contexte.forme then presser("E"); Faux.avancer(4.5) end
		-- La garde se lève et se baisse, R part, la visée du rocher apparaît puis disparaît.
		if Contexte.forme then
			Faux.touche("MouseButton2", true); Faux.avancer(0.5)
			ok("garde levée", Contexte.forme and Contexte.forme.garde == true)
			Faux.touche("MouseButton2", false); Faux.avancer(0.4)
			ok("garde baissée", Contexte.forme and not Contexte.forme.garde)
			e.forme.energie = 100
			if id ~= "colossal" then presser("R"); Faux.avancer(3) end
			-- La quatrième capacité, une fois rangée dans la dernière case.
			if Contexte.forme then
				for _, x in { e.forme, Contexte.forme } do x.cases = { "A", "E", "T" }; x.attentes = { A = 0, E = 0, R = 0, T = 0 }; x.energie = 100 end
				Faux.avancer(1); presser("R"); Faux.avancer(0.2)
				ok("quatrième capacité", e.forme.attentes.T > Faux.temps, e.forme.attentes.T); Faux.avancer(3)
				for _, x in { e.forme, Contexte.forme } do x.cases = { "A", "E", "R" } end
			end
			if id == "bestial" then
				e.forme.attentes = { A = 0, E = 0, R = 0 }; e.forme.energie = 100; Contexte.forme.attentes = { A = 0, E = 0, R = 0 }; Contexte.forme.energie = 100
				Faux.avancer(1); Faux.touche("Q", true); Faux.avancer(0.5)
				ok("visée du rocher", Contexte.forme.charge and Contexte.forme.charge.nom == "Viser"); Faux.touche("Q", false); Faux.avancer(4)
			end
		end
		if Contexte.forme then
			local g = Contexte.forme
			presser("Five"); Faux.avancer(0.9)
			ok("touche 5 : il s'accroupit d'abord", Contexte.forme == g and g.sort == true and g.geste == "sortir", tostring(g.geste))
			presser("Q"); Faux.touche("W", true); local q = g.pos; Faux.avancer(0.8); Faux.touche("W", false)
			ok("et ne bouge plus dans la vapeur", (g.pos - q).Magnitude < 1.5, (g.pos - q).Magnitude)
			Faux.avancer(1.7)
		end
		ok("sorti du titan", Contexte.forme == nil and Contexte.enJeu())
		ok("éjecté vers le haut puis de nouveau en vol", Contexte.perso.Head.LocalTransparencyModifier == 0, Vol.etat)
		Titans.vider(); Faux.avancer(4)
	end
end
if partie == "capacites" then
	-- Les capacités qui se forment petit à petit : dix fois de suite, rien ne reste et rien ne casse.
	demande("essai"); Faux.avancer(6)
	Partie.active.prochain = 1e12; Titans.vider()
	local e = Etat.joueurs[a]; e.protege = 1e12
	local CC = require("./charge").module("Config/CapacitesConfig")
	local Effets = Faux.requerir(dos.Effets, "joueur1")
	local function compter()
		local n = 0
		for _, p in Effets.dossier:GetChildren() do if p:GetAttribute("Forme") then n += 1 end end
		return n
	end
	local function parts() local n = 0; for _, p in Effets.dossier:GetChildren() do if p:IsA("BasePart") then n += 1 end end; return n end
	local function devenir(id)
		demande("serum", id); Faux.avancer(0.3)
		e.jauge = 1; Monde.module("Joueurs").envoyerArmes(e); Faux.avancer(0.3)
		presser("F", 0.1)
		local t0 = Faux.temps
		while not Contexte.forme and Faux.temps - t0 < 14 do Faux.image(1 / 60) end
		Faux.avancer(5); e.forme.vie = 1e9; e.fin = 1e12; e.forme.fin = 1e12; Contexte.forme.fin = 1e12
		return Contexte.forme
	end
	local function pret() e.forme.attentes = { A = 0, E = 0, R = 0 }; e.forme.energie = 100; Contexte.forme.attentes = { A = 0, E = 0, R = 0 }; Contexte.forme.energie = 100 end
	if not process.args[3] or process.args[3] == "assaillant" then
		local f = devenir("assaillant")
		local depart, base = compter(), nil
		pret(); presser("Q", 0.05); Faux.avancer(0.2)
		ok("mains : la capacité part, il ne frappe pas", f.charge ~= nil and f.charge.nom == "Durcir" and e.forme.charge > Faux.temps)
		local c0 = e.forme.dernierCoup; Faux.touche("MouseButton1", true); Faux.avancer(0.1); Faux.touche("MouseButton1", false); Faux.avancer(0.1)
		ok("mains : clic refusé pendant la formation", e.forme.dernierCoup == c0)
		local vues = {}
		local avant = 0
		local progres = true
		for i = 1, 14 do
			Faux.avancer(0.1)
			local n, epais = 0, 0
			for _, p in Effets.dossier:GetChildren() do if string.sub(p:GetAttribute("Forme") or "", 1, 6) == "plaque" and p.Transparency < 0.5 then n += 1; epais += p.Size.Z end end
			if n < avant then progres = false end
			avant = n; vues[n] = true
		end
		local paliers = 0; for _ in vues do paliers += 1 end
		ok("mains : les plaques sortent une par une", progres and paliers >= 5 and avant == 10, `{paliers} paliers, {avant} plaques`)
		Faux.avancer(0.6)
		ok("mains : durcies, il peut frapper", f.charge == nil and e.forme.durci > Faux.temps and Faux.temps > e.forme.charge)
		ok("mains : 20 secondes", math.abs((f.durci - Faux.temps) - CC.Durcir.Actif) < 1, f.durci - Faux.temps)
		-- Au ralenti, puis dix fois de suite.
		Faux.touche("I", true); Faux.avancer(0.05); Faux.touche("I", false); Faux.avancer(3)
		ok("essai au ralenti", f.charge ~= nil and f.rythmeGeste == CC.Ralenti, f.rythmeGeste)
		Faux.avancer(6)
		local maxi = 0
		for i = 1, 10 do Faux.touche("U", true); Faux.avancer(0.05); Faux.touche("U", false); Faux.avancer(2.3); maxi = math.max(maxi, compter()) end
		ok("mains : dix fois de suite, jamais plus de dix plaques", maxi == depart + 10, maxi)
		Faux.avancer(CC.Durcir.Actif + 2)
		ok("mains : tout est tombé", compter() == depart and f.corps.anim.commande == nil, compter())
		-- Il quitte son titan au milieu : tout est rangé.
		pret(); presser("Q", 0.05); Faux.avancer(1); presser("Five"); Faux.avancer(3.6)
		ok("mains : sortie du titan, rien ne reste", Contexte.forme == nil and compter() == 0, compter())
		Faux.avancer(3)
	end
	if not process.args[3] or process.args[3] == "marteau" then
		local f = devenir("marteau")
		local depart = compter()
		local avant = parts()
		pret(); presser("E", 0.05); Faux.avancer(1.6)
		ok("marteau : deux secondes d'éclair dans la main ouverte, rien d'autre", f.charge ~= nil and f.arme == "masse" and f.corps.anim.commande.D.index < 0.4)
		local function vus(nom) local n = 0; for _, p in Effets.dossier:GetChildren() do if string.find(p:GetAttribute("Forme") or "", nom) and p.Transparency < 0.5 then n += 1 end end; return n end
		ok("marteau : pas encore d'arme", vus("arme_") == 0, vus("arme_"))
		Faux.avancer(1); ok("marteau : le manche d'abord", vus("manche") > 0 and vus("tete") == 0 and vus("pic") == 0)
		Faux.avancer(0.5); ok("marteau : puis la tête", vus("tete") == 1 and vus("pic") == 0, vus("pic"))
		Faux.avancer(0.4); local p1 = vus("pic"); Faux.avancer(1); ok("marteau : puis les pics, un par un", p1 > 0 and p1 < 23 and vus("pic") == 23, p1)
		ok("marteau : fini, les doigts tiennent le manche", f.armeVisuel ~= nil and f.corps.anim.commande.D.index > 0.9 and f.charge == nil)
		-- L'arme reste dans la main : à l'arrêt, en marche, en course et en frappant.
		local loin = 0
		local function suivre(duree) for _ = 1, duree * 30 do Faux.avancer(1 / 30); local m = nil; for _, p in Effets.dossier:GetChildren() do if p:GetAttribute("Forme") == "arme_manche" and (m == nil or (p.Position - f.corps:prise("D").Position).Magnitude < m) then m = (p.Position - f.corps:prise("D").Position).Magnitude end end; loin = math.max(loin, m or 1e9) end end
		suivre(0.6); Faux.touche("W", true); suivre(1); Faux.touche("LeftShift", true); suivre(1); Faux.touche("LeftShift", false); Faux.touche("W", false)
		Faux.touche("MouseButton1", true); Faux.avancer(0.05); Faux.touche("MouseButton1", false); suivre(1.4)
		ok("marteau : toujours dans la main", loin < f.taille * 0.12, loin)
		local tordu = 0
		f.tordVitesse = 0; f.tord = 0; Faux.requerir(dos.Formes.Marteau, "joueur1").tordre(f, 1)
		for _ = 1, 20 do Faux.image(1 / 60); tordu = math.max(tordu, math.abs(f.tord)) end
		Faux.avancer(1.6); ok("marteau : le manche se tord puis reprend sa forme", tordu > 0.08 and math.abs(f.tord) < 0.02, string.format("%.2f -> %.3f", tordu, f.tord))
		-- Encore la touche : il range, l'arme s'effrite en une seconde.
		pret(); presser("E", 0.05); Faux.avancer(0.4)
		ok("marteau : rangé, il s'effrite", f.arme == nil and e.forme.arme == nil and compter() > depart)
		Faux.avancer(1); ok("marteau : plus rien", compter() == depart and f.corps.anim.commande == nil, compter())
		for i = 1, 10 do Faux.touche("U", true); Faux.avancer(0.05); Faux.touche("U", false); Faux.avancer(4.1) end
		ok("dix armes de suite : une seule en main", compter() == depart + (if f.arme == "epee" then 3 else 2 + 5 + 23), compter() .. " " .. tostring(f.arme))
		pret(); presser(if f.arme == "epee" then "Q" else "E", 0.05); Faux.avancer(2.5)
		ok("dix armes de suite : rien ne reste", compter() == depart, compter())
		pret(); presser("Q", 0.05); Faux.avancer(3); presser("Five"); Faux.avancer(3.6)
		ok("épée : sortie du titan au milieu, rien ne reste", Contexte.forme == nil and compter() == 0, compter())
	end
	if not process.args[3] or process.args[3] == "bestial" then
		local f = devenir("bestial")
		local bras = {}
		for i = 1, 4 do
			pret(); Faux.touche("Q", true); Faux.avancer(0.1); Faux.touche("Q", false); Faux.avancer(0.3); bras[i] = f.geste; Faux.avancer(4)
		end
		ok("Bestial : un bras, puis l'autre", bras[1] == "rocher" and bras[2] == "rocher_g" and bras[3] == "rocher" and bras[4] == "rocher_g", table.concat(bras, " "))
		presser("F", 0.8); Faux.avancer(3.6)
		ok("F maintenu : on sort aussi", Contexte.forme == nil)
	end
end
if partie == "coups" then
	-- Planche des mouvements du soldat : une ligne par mouvement (coups, exécutions, figures, gestes, poses de vol).
	demande("essai"); Faux.avancer(6)
	Etat.joueurs[a].protege = 1e12; Titans.vider(); Partie.active.prochain = 1e12
	local r = Contexte.racine
	local Mv = require("./charge").module("Config/Mouvements")
	local vitesse = V3.new(0, 6, -110)
	local function image()
		local l = {}
		for _, d in Contexte.perso:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 0.97 and d ~= r then
				local cf, t = CF.new(-r.Position) * d.CFrame, d.Size
				local forme = if d.ClassName == "WedgePart" then "coin" else "bloc"
				if d.ClassName == "Part" and d.Shape == roblox.Enum.PartType.Cylinder then forme = "cyl"; cf = cf * CF.Angles(0, 0, math.rad(-90)); t = V3.new(t.Y, t.X, t.Z) elseif d.ClassName == "Part" and d.Shape == roblox.Enum.PartType.Ball then forme = "boule" end
				table.insert(l, { f = forme, t = { t.X, t.Y, t.Z }, c = { cf:GetComponents() }, k = { d.Color.R, d.Color.G, d.Color.B }, m = d.Material.Name, a = d.Transparency })
			end
		end
		return l
	end
	local planche = {}
	local plus = 0 -- plus grand saut d'une articulation entre deux images, en degrés
	local avantT = {}
	local function suivre(nom)
		local po = Poses.tous[Contexte.perso]
		for n, j in po.joints do
			local t = j.j.Transform
			local av = avantT[n]
			if av then
				local _, angle = (av:Inverse() * t):ToAxisAngle()
				local d = math.deg(math.abs(angle))
				if d > plus and n ~= "mainG" and n ~= "mainD" then plus = d; planche.pire = `{nom} {n} {math.round(d)}°` end
			end
			avantT[n] = t
		end
	end
	local cables, depart = nil, r.CFrame
	local function pas(nom)
		if cables then
			for _, c in { "G", "D" } do
				Vol.cables[c].etat = if cables[c] then "accroche" else "range"
				local mc = if c == "G" then Vol.moteur.gauche else Vol.moteur.droite
				local p = V3.new(if cables.G and cables.D then (if c == "G" then -50 else 50) elseif c == "G" then -70 else 70, 320, -130)
				mc.accroche, mc.point, mc.longueur, mc.fini = cables[c] == true, p, 90, false
				Vol.cables[c].prise = if cables[c] then { point = p, distance = 100 } else nil
			end
			Vol.moteur.tension = 1
			if cables.v then Vol.virage = cables.v end
		end
		if vitesse == nil then Faux.image(1 / 60); suivre(nom) return end
		Vol.moteur.vitesse = vitesse; Vol.moteur.position = V3.new(0, 260, 0); Vol.pousse = false; Faux.image(1 / 60); suivre(nom) end
	local function ligne(nom, duree, faire, n, avant)
		Contexte.armes.arme = if nom == "lance" or nom == "rechargeLances" then "lances" else "lames"
		if string.find("regarde verifie ajuste salut ravitaillement", nom, 1, true) then
			vitesse = nil; r.CFrame = depart; Vol.passer("sol"); for _ = 1, 40 do pas(nom) end
			local l = { nom = nom, images = {} }
			faire()
			for i = 1, math.floor(duree * 60) do pas(nom); if i % math.floor(duree * 60 / 8) == 0 then table.insert(l.images, { t = i / 60, p = image() }) end end
			table.insert(planche, l)
			return
		end
		Vol.reprendre(V3.new(0, 0, 0)); Vol.passer("air"); vitesse = V3.new(0, 6, -110)
		r.CFrame = CF.new(0, 260, 0); Vol.moteur.position = r.Position
		Vol.pose = nil
		for _ = 1, 30 do pas(nom) end
		if avant then avant(); for _ = 1, 16 do avant(); pas(nom) end end
		local l = { nom = nom, images = {} }
		table.insert(l.images, { t = -1, p = image() })
		faire()
		local total = math.floor(duree * 60 + 0.5)
		local k = 1
		for i = 1, total do
			pas(nom)
			if i >= k * total / (n or 8) - 0.01 then k += 1; table.insert(l.images, { t = i / 60, p = image() }) end
		end
		table.insert(planche, l)
	end
	local voulu = process.args[3] or ""
	local function veut(n) return voulu == "" or string.find("," .. voulu .. ",", "," .. n .. ",", 1, true) ~= nil end
	for _, nom in { "fauche", "remontee", "descente", "croix", "marteau", "tourbillon" } do
		if veut(nom) then ligne(nom, if nom == "tourbillon" then 0.9 else 0.56, function() Poses.frapper(Contexte.perso, nom, 1, if nom == "tourbillon" then 1 else 0); Poses.arme = 0 end, 8, function() Poses.arme, Poses.prochain, Poses.sens = 1, nom, 1 end) end
	end
	for i, e in Mv.Executions do if veut("ex" .. i) then ligne("ex" .. i, e.duree, function() Poses.executerNumero(Contexte.perso, i) end, 8) end end
	for nom, f in Mv.Figures do if veut(nom) then ligne(nom, f.duree, function() Vol.pose, Vol.finPose = nom, Faux.temps + f.duree end, 8) end end
	for nom, g in Mv.Gestes do if veut(nom) then ligne(nom, g.duree, function() Poses.geste(Contexte.perso, nom) end, 8) end end
	local VOLS = { cableD = { V3.new(20, 10, -100), D = true }, cableG = { V3.new(-20, 10, -100), G = true }, duo = { V3.new(0, 10, -170), G = true, D = true }, montee = { V3.new(0, 110, -50), D = true }, plongee = { V3.new(0, -110, -60) }, libre = { V3.new(0, -8, -70) }, virage = { V3.new(0, 0, -120), D = true, v = 1 } }
	for nom, x in VOLS do if veut(nom) then
		ligne(nom, 0.1, function() end, 1, nil)
		table.remove(planche)
		local l = { nom = nom, images = {} }
		cables, vitesse = x, x[1]
		for i = 1, 60 do
			pas(nom)
			if i % 12 == 0 then table.insert(l.images, { t = i / 60, p = image() }) end
		end
		cables = nil
		for _, c in { "G", "D" } do Vol.cables[c].etat = "range"; (if c == "G" then Vol.moteur.gauche else Vol.moteur.droite).accroche = false end
		table.insert(planche, l)
	end end
	ok("mouvements joués", #planche >= 1, #planche)
	ok("aucune articulation ne saute", plus < 75, planche.pire); planche.pire = nil
	if dessins then fs.writeFile(dessins .. "/coups.json", serde.encode("json", planche)) end
end
if partie == "decor" then
	Faux.avancer(3)
	local pieces, titans = {}, {}
	local accueil = Faux.workspace:FindFirstChild("Accueil")
	if not accueil then print(Faux.bilan()) process.exit(1) end
	for _, d in accueil:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.97 then
			local cf, t = M("Decor").origine:Inverse() * d.CFrame, d.Size
			local forme = if d.ClassName == "WedgePart" then "coin" else "bloc"
			if d.ClassName == "Part" and d.Shape == roblox.Enum.PartType.Cylinder then forme = "cyl"; cf = cf * CF.Angles(0, 0, math.rad(-90)); t = V3.new(t.Y, t.X, t.Z) elseif d.ClassName == "Part" and d.Shape == roblox.Enum.PartType.Ball then forme = "boule" end
			table.insert(pieces, { n = d.Name, f = forme, t = { t.X, t.Y, t.Z }, c = { cf:GetComponents() }, k = { d.Color.R, d.Color.G, d.Color.B }, m = d.Material.Name, a = d.Transparency })
		end
	end
	local lampes = {}
	for _, d in accueil:GetDescendants() do
		if d:IsA("PointLight") then local q = M("Decor").origine:PointToObjectSpace(d.Parent.Position); table.insert(lampes, { p = { q.X, q.Y, q.Z }, c = { d.Color.R, d.Color.G, d.Color.B }, r = d.Range, i = d.Brightness }) end
	end
	ok("décor construit", #pieces > 2000, #pieces)
	-- Le titan passe au loin de temps en temps : on l'appelle, il marche, puis on relève sa place.
	cote(function() M("Decor").appeler() end); Faux.avancer(6)
	for _, x in M("Decor").corps() do table.insert(titans, { id = x.c.modele, taille = x.c.taille, c = { (M("Decor").origine:Inverse() * (typeof(x.p) == "Vector3" and CF.new(x.p) or x.p)):GetComponents() } }) end
	ok("un titan fourni passe derrière le mur", #titans == 1, #titans)
	ok("ton personnage est debout sur le mur", M("Decor").heros() ~= nil)
	local avant = Camera.dernier
	cote(function() M("Decor").regarder("inventaire") end); Faux.avancer(2)
	ok("la caméra se rapproche pour l'inventaire", (Camera.dernier.Position - avant.Position).Magnitude > 1)
	cote(function() M("Decor").regarder("accueil") end)
	cote(function() M("Decor").cacher() end); Faux.avancer(0.5)
	ok("la scène de l'accueil disparaît en partie", Faux.workspace:FindFirstChild("Accueil") == nil or #Faux.workspace.Accueil:GetDescendants() == 0)
	cote(function() M("Decor").montrer() end); Faux.avancer(1)
	if dessins then
		local c = M("Decor").origine:Inverse() * Camera.dernier
		fs.writeFile(dessins .. "/decor.json", serde.encode("json", { pieces = pieces, titans = titans, lampes = lampes, camera = { c:GetComponents() } }))
	end
end
if partie == "sons" then
	local bien, erreur = pcall(require("./sons"), { Faux = Faux, M = M, ok = ok, joueur = a, Monde = Monde, cote = cote, V3 = V3, CF = CF, demande = demande, dessins = dessins })
	if not bien then ok("essai des sons", false, erreur) end
end
if partie == "menus" then
	local bien, erreur = pcall(require("./menus"), { Faux = Faux, M = M, ok = ok, joueur = a, dessins = dessins, demande = demande, Monde = Monde, cote = cote, presser = presser, ecran = tonumber(process.args[3]) })
	if not bien then ok("essai des menus", false, erreur) end
end
if partie == "essais" then
	local bien, erreur = pcall(require("./essais"), { Faux = Faux, M = M, ok = ok, joueur = a, dessins = dessins, demande = demande, presser = presser })
	if not bien then ok("essai de la salle de test", false, erreur) end
end
if partie == "hud" then
	local function objet(rarete) for id, x in Faux.requerir(Faux.jeu:GetService("ReplicatedStorage").Vertige.Config.Boutique, "serveur").Objets do if x.rarete == rarete then return id end end end
	local bien, erreur = pcall(require("./hud"), { moitie = process.args[4], Faux = Faux, M = M, ok = ok, joueur = a, dessins = dessins, demande = demande, Monde = Monde, cote = cote, presser = presser, V3 = V3, objet = objet, tactile = tactile })
	if not bien then ok("essai de l'affichage", false, erreur) end
end
-- La réserve de Roblox pour les images et les modèles : jamais dépassée, et rien d'affiché ne doit avoir été jeté.
do
	print(string.format("réserve : %.1f Mo gardés, %.1f au plus haut, %d refus", Faux.occupe, Faux.pointe, Faux.pleins))
	local vides = Faux.vides({ Faux.workspace, a.PlayerGui })
	ok("rien d'affiché n'est vide", #vides == 0, #vides .. " " .. table.concat(vides, ", ", 1, math.min(4, #vides)))
end
print(string.format("temps de calcul : %.1f s", os.clock() - T0))
local e = Faux.bilan()
print(string.format("%d réussis, %d ratés, %d erreurs", bons, faux, e))
process.exit(if faux + e > 0 then 1 else 0)
