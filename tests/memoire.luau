--!nocheck
-- La réserve de Roblox : en jeu, un ordinateur n'a qu'environ 80 Mo pour les images et les modèles construits par le code.
-- On charge TOUS les titans, TOUS les ennemis, les habitants et les images des menus, et rien ne doit manquer.
-- lune run tests/memoire [normal | copie | fige | petit | sansfige] [mission]
--   normal : la copie réduite garde le squelette     copie : elle le perd aussi (le corps est découpé aux articulations)
--   fige   : la version figée garde le squelette     petit : un ordinateur plus faible, 45 Mo seulement
--   sansfige : Roblox refuse de figer quoi que ce soit
local Monde = require("./monde")
local Faux = Monde.Faux
local process = require("@lune/process")
local sorte = process.args[1] or "normal"
Faux.copieSansOs = sorte == "copie"
Faux.figeAvecOs = sorte == "fige"
Faux.sansFige = sorte == "sansfige"
if sorte == "petit" then Faux.budget = 45 end
local mission = process.args[2] -- « mission » : une vraie partie, avec sa map et ses vingt titans
Monde.monter({ if mission then "Quartiers" else "Essai" })
local bons, rates = 0, 0
local function ok(nom, c, d) if c then bons += 1 else rates += 1 end print((if c then "  ok   " else "  RATÉ ") .. nom .. (if d ~= nil then "  " .. tostring(d) else "")) end
local a = Faux.arriver("Alba", 1)
local dos = Monde.client(a, true)
local function M(n) return Faux.requerir(if string.find(n, "/") then dos.Interface[string.sub(n, 11)] else dos[n], "joueur1") end
Faux.avancer(0.5)
local Modeles, Ennemis, Images = M("Modeles"), M("Ennemis"), M("Images")
local Config = Faux.jeu:GetService("ReplicatedStorage").Vertige.Config
local ids = Faux.requerir(Config.Titans, "joueur1").Fournis
local function cote(f) local c = Faux.cote; Faux.cote = "joueur1"; f(); Faux.cote = c end
local function attendre(f, max) for _ = 1, max * 20 do if f() then return true end Faux.avancer(0.05) end return f() end

if mission then
	local function demande(...) local x = table.pack(...); cote(function() Faux.jeu:GetService("ReplicatedStorage").Messages.Demande:FireServer(table.unpack(x, 1, x.n)) end) end
	local Contexte, Rendu = M("Contexte"), M("RenduTitans")
	local pret
	local t = 0
	while t < 60 and (t < 1 or Modeles.occupe) do Faux.avancer(0.05); t += 0.05 end
	print(string.format("       les titans utiles prêts en %.1f s", t))
	demande("creer", { mode = "mission", objectif = "elimination", id = "quartiers", rang = "C" }, true); Faux.avancer(0.4)
	demande("lancer")
	t = 0
	while t < 60 and not (Contexte.ecran == "jeu" and Contexte.enJeu()) do Faux.avancer(0.05); t += 0.05; if Ennemis.enAttente() > 0 then pret = t end end
	ok("la mission commence", Contexte.enJeu(), string.format("après %.1f s, titans ennemis prêts en %.1f s", t, pret or 0))
	Monde.module("Etat").joueurs[a].protege = 1e12
	Faux.avancer(4)
	local n, vus, decoupes, sans = 0, 0, 0, {}
	for id, t in Rendu.liste do
		n += 1
		local v = t.corps.v
		local entier = v and ((v.corps and v.corps.Transparency < 1) or (v.morceaux and #v.morceaux > 10)) and v.tete and v.modele.Parent ~= nil and v.modele:IsDescendantOf(Faux.workspace)
		if entier then vus += 1; if v.morceaux then decoupes += 1 end else table.insert(sans, `{id} ({t.look and t.look.corps})`) end
	end
	ok("tous les titans de la mission sont visibles", n >= 15 and vus == n, `{vus} sur {n}, dont {decoupes} découpés  {table.concat(sans, ", ")}`)
	ok("aucun avertissement à l'écran", a.PlayerGui.Avis.Enabled == false)
	local vides = Faux.vides({ Faux.workspace, a.PlayerGui })
	ok("rien d'affiché n'est vide", #vides == 0, #vides .. " " .. table.concat(vides, ", ", 1, math.min(4, #vides)))
	print(string.format("       %.1f Mo gardés sur %d, %.1f au plus haut", Faux.occupe, Faux.budget, Faux.pointe))
	local e = Faux.bilan()
	print(string.format("%d réussis, %d ratés, %d erreurs", bons, rates, e))
	process.exit(if rates + e > 0 then 1 else 0)
end

-- Tout le monde en même temps, comme au lancement du jeu.
local C = Faux.requerir(Config.Ennemis, "joueur1")
local Pieces = Faux.requerir(Faux.jeu:GetService("ReplicatedStorage").Vertige.Commun.PiecesEnnemis, "joueur1")
local par = { corps = {}, tete = {}, cheveux = {} }
for _, nom in Pieces.toutes() do
	local s, x = string.match(nom, "^(%a+)_(%w+)_")
	if not table.find(par[s], x) then table.insert(par[s], x) end
end
local looks = {}
for i = 1, math.max(#par.corps, #par.tete, #par.cheveux) do
	local function k(l) return l[(i - 1) % #l + 1] end
	table.insert(looks, { corps = k(par.corps), visage = k(par.tete), coiffure = k(par.cheveux), peau = 1, cheveux = 1 })
end
local images = {}
cote(function()
	for _, l in looks do Ennemis.prevoir(l) end
	for _, d in Faux.jeu:GetService("ReplicatedStorage").Modeles.Integres:GetChildren() do
		local n = string.match(d.Name, "^image_(.+)$")
		if n then local i = Faux.nouvelle("ImageLabel", a.PlayerGui); images[n] = i; Images.mettre(i, n) end
	end
end)
local charges = attendre(function() return not Modeles.occupe and Ennemis.enAttente() == 0 end, 240)
ok("tout est chargé", charges)
-- Chaque titan à son tour, comme quand on se transforme : il se charge, on le montre, on le range. Puis on recommence.
local pire = 0
for tour = 1, 2 do
	for _, id in ids do
		local v
		local t0 = Faux.temps
		cote(function() Faux.env.task.spawn(function() v = Modeles.creer(id, 51); v.modele.Parent = Faux.workspace end) end)
		attendre(function() return v ~= nil end, 30)
		pire = math.max(pire, Faux.temps - t0)
		local s = Modeles.source(id)
		ok("titan " .. id .. (if tour == 2 then " une deuxième fois" else ""), v ~= nil and s == "intégré" or ((sorte == "copie" or sorte == "sansfige" or sorte == "petit") and s == "morceaux"), s)
		Faux.avancer(0.2)
		if v then v.modele:Destroy() end
	end
end
ok("un titan se charge pendant l'éclair de sa transformation", pire < 4, string.format("%.1f s au pire", pire))
ok("les titans qui ne servent pas rendent leur place", Modeles.gardes() <= Faux.requerir(Config.Titans, "joueur1").Gardes, Modeles.gardes() .. " gardés")
local entiers, decoupes, manque = 0, 0, {}
for _, l in looks do
	for n = 1, 3 do
		local v
		cote(function() Faux.env.task.spawn(function() v = Ennemis.creer(l, 30, n); v.modele.Parent = Faux.workspace end) end)
		attendre(function() return v ~= nil end, 30) -- une pièce rangée se recharge
		if v.corps then entiers += 1 elseif v.morceaux and #v.morceaux > 10 then decoupes += 1 else table.insert(manque, "corps_" .. l.corps .. n) end
		if not v.tete then table.insert(manque, "tete_" .. l.visage .. n) end
		if l.coiffure ~= "chauve" and not v.cheveux then table.insert(manque, "cheveux_" .. l.coiffure .. n) end
	end
end
ok("tous les titans ennemis ont un corps, une tête et des cheveux", #manque == 0, #manque .. " " .. table.concat(manque, ", ", 1, math.min(6, #manque)))
print(`       corps d'un seul tenant : {entiers}, découpés aux articulations : {decoupes}`)
if sorte ~= "copie" then ok("le plus souvent d'un seul tenant", entiers > decoupes) end
attendre(function() for _, i in images do if not i:GetAttribute("Image") or i.ImageTransparency ~= 0 then return false end end return true end, 20)
local sans = {}
for n, i in images do if i.ImageTransparency ~= 0 then table.insert(sans, n) end end
ok("toutes les images des menus", #sans == 0, table.concat(sans, ", "))
Faux.avancer(1)
local vides = Faux.vides({ Faux.workspace, a.PlayerGui })
ok("rien d'affiché n'est vide", #vides == 0, #vides .. " " .. table.concat(vides, ", ", 1, math.min(4, #vides)))
attendre(function() return Faux.occupe + 9.5 <= Faux.budget end, 20) -- un modèle du décor peut être en train de se construire
ok("il reste de la place", Faux.occupe + 9.5 <= Faux.budget, string.format("%.1f Mo gardés sur %d, %.1f au plus haut, %d refus", Faux.occupe, Faux.budget, Faux.pointe, Faux.pleins))
local e = Faux.bilan()
print(string.format("%d réussis, %d ratés, %d erreurs", bons, rates, e))
process.exit(if rates + e > 0 then 1 else 0)
