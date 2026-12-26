--!nocheck
-- Le monde vivant chez le joueur : détails du décor, herbe, habitants, animaux, passage d'un titan.
-- Utilisation : tests/vivant <map> (rempart, foret, quartiers, villehaute, chateau, essai)
local Monde = require("./monde")
local Faux = Monde.Faux
local roblox, process = require("@lune/roblox"), require("@lune/process")
local V3, CF = roblox.Vector3, Faux.env.CFrame
local id = process.args[1] or "rempart"
local NOMS = { rempart = "Rempart", foret = "Foret", quartiers = "Quartiers", villehaute = "VilleHaute", chateau = "Chateau", essai = "Essai" }
local bons, faux = 0, 0
local function ok(nom, c, d) if c then bons += 1 else faux += 1 end print((if c then "  ok   " else "  RATÉ ") .. nom .. (if d ~= nil then "  " .. tostring(d) else "")) end
Monde.monter({ NOMS[id] })
local a = Faux.arriver("Alba", 1)
local dos = Monde.client(a, true)
local function M(n) return Faux.requerir(dos[n], "joueur1") end
local function demande(...) local c = Faux.cote; Faux.cote = "joueur1"; Faux.jeu:GetService("ReplicatedStorage").Messages.Demande:FireServer(...); Faux.cote = c end
Faux.avancer(1)
if id == "essai" then demande("essai"); Faux.avancer(6) else
	demande("creer", { mode = "mission", objectif = "elimination", id = id, rang = "C" }, true); Faux.avancer(0.3); demande("lancer"); Faux.avancer(4)
	for _ = 1, 60 do if M("Contexte").ecran == "jeu" then break end Faux.avancer(0.5) end -- tous les titans sont prêts
	Faux.avancer(6) -- la scène de départ rend la caméra
end
local Contexte, Details, Vegetation, Habitants, Animaux, Vie, Reserve, Passage, Rendu = M("Contexte"), M("Details"), M("Vegetation"), M("Habitants"), M("Animaux"), M("Vie"), M("Reserve"), M("Passage"), M("RenduTitans")
local Titans, Partie, Etat = Monde.module("Titans"), Monde.module("Partie"), Monde.module("Etat")
Titans.vider(); Partie.active.prochain, Partie.active.verif = 1e12, 1e12
Etat.joueurs[a].protege = 1e12
Contexte.racine.Anchored = true
local cf = CF.new(0, 60, 0)
local function voir() return cf, 70 end
M("Camera").libre = voir
local couts = {}
for n, m in { Details = Details, Vegetation = Vegetation, Habitants = Habitants, Animaux = Animaux, Passage = Passage, Ambiance = M("Ambiance") } do
	local f = m.avancer
	couts[n] = { t = 0, n = 0, pire = 0 }
	m.avancer = function(...) local t = os.clock(); f(...); t = os.clock() - t; local c = couts[n]; c.t += t; c.n += 1; c.pire = math.max(c.pire, t) end
end
local function regarder(p, dir) cf = CF.lookAt(p, p + dir); Contexte.racine.CFrame = CF.new(p - dir * 60) end
ok("la map est lue", Vie.prete() and #Vie.noeuds > 0, #Vie.noeuds .. " carrefours")
-- Un tour de la map à la vitesse des câbles : tout doit suivre, et ce qui est derrière doit repartir.
local R = (Contexte.carte.rayonJeu or 500) * 0.75
local plus, plusH, plusA, plusV = 0, 0, 0, 0
local total = 12 * 30
for i = 1, total do
	local ang = i / total * 6.283
	local p = V3.new(math.cos(ang) * R, 0, math.sin(ang) * R)
	p = V3.new(p.X, Rendu.sol(V3.new(p.X, 900, p.Z)) + 22, p.Z)
	regarder(p, V3.new(-math.sin(ang), -0.1, math.cos(ang)))
	Faux.image(1 / 30)
	plus = math.max(plus, Reserve.sorties - M("Arbres").massifs()); plusH = math.max(plusH, #Habitants.liste); plusA = math.max(plusA, #Animaux.liste); plusV = math.max(plusV, Vegetation.nombre())
end
ok("décor posé autour du joueur, jamais trop", plus > 60 and plus < 5200, plus .. " pièces au plus")
ok("herbe et plantes", plusV > 20, plusV .. " au plus")
ok("la caméra est restée à nous", M("Camera").libre == voir)
ok("habitants", plusH > 0 and plusH <= 40, plusH .. " au plus")
ok("animaux", plusA > 0 and plusA <= 64, plusA .. " au plus")
-- Quelqu'un se tient-il sous le sol, ou loin au-dessus ?
local mauvais = 0
for _, h in Habitants.liste do if not h.surMur and math.abs(h.pos.Y - Rendu.sol(h.pos + V3.new(0, 4, 0))) > 5 then mauvais += 1 end end
ok("personne sous le sol ni en l'air", mauvais <= 1, mauvais)
-- On se pose à un endroit vivant, puis un titan arrive.
local place = (Vie.places.causerie or {})[1] or { p = Vie.noeuds[1].p }
regarder(place.p + V3.new(0, 14, 34), V3.new(0, -0.3, -1).Unit)
for _ = 1, 5 * 30 do Faux.image(1 / 30) end
local avant = #Habitants.liste
ok("des gens près de la place", avant >= 3, avant)
local CE = Monde.config("Ennemis")
local q = place.p + V3.new(30, 0, 0)
Monde.module("Placement").un("normal", CE.Essai, V3.new(q.X, Monde.module("Navigation").sol(q.X, q.Z), q.Z), Partie.active.apparences, "grand")
local oiseaux = 0
for _ = 1, 45 do Faux.image(1 / 30) end
local fuient, bougent = 0, 0
for _, h in Habitants.liste do if h.etat == "fuit" then fuient += 1; if h.allure > 1.2 then bougent += 1 end end end
for _, b in Animaux.liste do if b.etat == "vole" or b.etat == "fuit" then oiseaux += 1 end end
ok("les habitants s'enfuient en courant", fuient >= 1 and bougent >= 1, fuient .. " fuient, " .. bougent .. " courent ; " .. oiseaux .. " bêtes aussi")
-- Ses pas : tuiles, objets écrasés.
local maison, objet
Details.autour(place.p, 260, function(x) if x.sorte == "maison" and x.niveau > 0 and not maison then maison = x end; if x.sorte == "objet" and x.niveau == 2 and x.haut < 12 and x.d ~= "puits" and not x.casse and not objet then objet = x end end)
if maison then
	local p = maison.cf.Position + V3.new(20, 0, 0); local n0 = 0
	for _ = 1, 24 do Contexte.dire("pas", p, 60) end
	for _, d in M("Effets").dossier:GetChildren() do if d:IsA("BasePart") and math.abs(d.Size.Y - 0.22 * d.Size.X / 1.3) < 0.01 then n0 += 1 end end
	ok("des tuiles tombent des toits", n0 > 0, n0)
end
if objet then
	Contexte.dire("pas", objet.cf.Position, 60)
	ok("un objet du décor est écrasé", objet.casse, objet.d)
end
for _ = 1, 9 * 30 do Faux.image(1 / 30) end
ok("les gens partis ne restent pas figés", #Habitants.liste <= 40)
-- Ni vent ni pluie : rien ne bouge tout seul dans le décor.
do
	local w = Faux.jeu:GetService("Workspace").GlobalWind
	local pluie = false
	for _, x in M("Effets").dossier:GetDescendants() do if x.__nom == "Pluie" or x.__nom == "Gouttes" then pluie = true end end
	local bouge, vus = 0, 0
	local avant = {}
	for _, p in Reserve.dossier:GetChildren() do avant[p] = p.CFrame end
	for _ = 1, 45 do Faux.image(1 / 30) end
	for p, c in avant do if p.__parent then vus += 1; if (p.CFrame.Position - c.Position).Magnitude > 0.01 then bouge += 1 end end end
	ok("aucun vent, aucune pluie", (not w or w.Magnitude == 0) and not pluie and bouge < vus * 0.1, bouge .. " pièces sur " .. vus)
end
-- Qualité automatique : elle baisse quand ça rame, remonte quand c'est fluide.
local Q = M("Qualite")
Contexte.options.qualiteAuto = true
for _ = 1, 22 * 40 do Q.avancer(1 / 22) end
local basse = Contexte.options.qualite
for _ = 1, 60 * 500 do Q.avancer(1 / 60) end
ok("qualité automatique", basse == "basse" and Contexte.options.qualite ~= "basse", basse .. " puis " .. Contexte.options.qualite)
-- Retour au menu : plus rien ne reste.
demande("quitter"); Faux.avancer(4)
if Faux.workspace:FindFirstChild("Map") then Monde.module("Carte").retirer(); Faux.avancer(3) end
ok("tout est rangé après la partie", #Habitants.liste == 0 and #Animaux.liste == 0 and Vegetation.nombre() == 0, #Habitants.liste .. " habitants, " .. Vegetation.nombre() .. " plantes, " .. Reserve.sorties .. " pièces")
local l = {}
for n, c in couts do table.insert(l, string.format("%s %.2f/%.1f", n, c.t / math.max(1, c.n) * 1000, c.pire * 1000)) end
table.sort(l)
print("  ms par image (moyenne/pire) : " .. table.concat(l, ", "))
local e = Faux.bilan()
print(string.format("%d réussis, %d ratés, %d erreurs", bons, faux, e))
process.exit(if faux + e > 0 then 1 else 0)
