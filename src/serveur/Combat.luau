--!strict
-- Les coups de lames. Le client dit « j'ai touché », le serveur vérifie tout avant de compter.
local Vertige = game:GetService("ReplicatedStorage").Vertige
local C = require(Vertige.Config.Combat)
local CT = require(Vertige.Config.Titans)
local Formes = require(Vertige.Config.Formes)
local Maths = require(Vertige.Commun.Maths)
local Progression = require(Vertige.Commun.Progression)
local Reseau = require(Vertige.Commun.Reseau)
local Donnees = require(script.Parent.Donnees)
local Gardien = require(script.Parent.Gardien)
local Etat = require(script.Parent.Etat)
local Titans = require(script.Parent.Titans)
local Joueurs = require(script.Parent.Joueurs)
local Carte = require(script.Parent.Carte)
local Combat = {}

local ZONES: { [string]: number } = { nuque = 0.1, yeux = 0.09, jambeG = 0.16, jambeD = 0.16, brasG = 0.15, brasD = 0.15, corps = 0.3 }

-- Dégâts d'un coup selon la vitesse.
function Combat.degats(vitesse: number): number
	return math.clamp(C.DegatsBase * (vitesse / C.VitesseReference) ^ C.Exposant, C.DegatsMin, C.DegatsMax)
end

local function reponse(e: Etat.Joueur, t: any, zone: string, effet: string, degats: number, point: Vector3)
	Reseau.Combat:FireClient(e.joueur, "coup", t.id, zone, effet, math.round(degats), point)
	for j in Etat.joueurs do
		if j ~= e.joueur then
			Reseau.Combat:FireClient(j, "coupAllie", t.id, zone, effet, point, e.joueur.UserId)
		end
	end
end

-- Un titan meurt de la main d'un joueur.
function Combat.abattre(t: any, e: Etat.Joueur?, dir: Vector3?)
	if t.mort then
		return
	end
	if e then
		e.stats.nuques += 1
		local p = Donnees.de(e.joueur)
		if p then
			p.stats.titans += 1
		end
		Joueurs.gagnerJauge(e, 1)
		for j in t.aides do
			local a = Etat.joueurs[j]
			if a and a ~= e then
				a.stats.aides += 1
				Joueurs.gagnerJauge(a, Formes.JaugeAide)
			end
		end
	end
	Titans.tuer(t, e and e.joueur, dir)
end

-- Enlève de la vie. Renvoie vrai si le titan meurt.
function Combat.blesser(t: any, degats: number, e: Etat.Joueur?, mortel: boolean, dir: Vector3?): boolean
	local avant = t.vie
	t.vie = math.max(if mortel then 0 else 1, t.vie - degats)
	local fait = avant - t.vie
	if e then
		e.stats.degats += fait
		t.aides[e.joueur] = (t.aides[e.joueur] or 0) + fait
	end
	if t.vie <= 0 then
		Combat.abattre(t, e, dir)
		return true
	end
	return false
end

-- Le clic est enfoncé : le serveur retient l'heure, pour mesurer lui-même la charge.
function Combat.armer(e: Etat.Joueur)
	if e.vivant and not e.forme and e.arme == "lames" then
		e.charge = os.clock()
	end
end
function Combat.relacher(e: Etat.Joueur)
	if e.charge and e.charge > 0 then
		e.charge = -(os.clock() - e.charge) -- négatif : durée de la charge, prête à servir
	end
end
local function charge(e: Etat.Joueur): number
	local c = e.charge
	e.charge = nil
	return if c and c < 0 then math.clamp(-c / C.TempsCharge, 0, 1) else 0
end

function Combat.frapper(e: Etat.Joueur, d: any)
	local maintenant = os.clock()
	local r = e.racine
	if type(d) ~= "table" or not r or not Etat.actif(e) or e.pris or e.forme then
		return
	end
	if maintenant - e.dernierCoup < C.Delai * 0.8 or e.lame <= 0 or e.recharge > maintenant or e.arme ~= "lames" then
		return
	end
	local t = type(d.id) == "number" and Titans.liste[d.id]
	local zone = d.zone
	local ici = Gardien.vecteur(d.position)
	local v = Gardien.nombre(d.vitesse, 0, 260)
	if not t or t.mort or not ici or not v or type(zone) ~= "string" or not ZONES[zone] then
		return
	end
	-- 1. Le joueur est bien à peu près là où il dit être.
	local mesuree = Gardien.vitesse(e.joueur)
	if (ici - r.Position).Magnitude > 24 + math.max(mesuree, 60) * C.ToleranceReseau * 1.6 then
		return
	end
	-- 2. Il est assez près de la zone touchée.
	local point = Titans.point(t, zone)
	local marge = C.Portee + ZONES[zone] * t.taille + C.MargeServeur + t.vitesse * C.ToleranceReseau
	if (ici - point).Magnitude > marge then
		return
	end
	-- 3. Rien entre les deux.
	local obstacle = Carte.rayon(ici, point)
	if obstacle and (obstacle.Position - ici).Magnitude < (point - ici).Magnitude - 4 then
		return
	end
	e.dernierCoup = maintenant
	local degats = Combat.degats(math.min(v, mesuree * 1.45 + 25)) * (1 + C.BonusCharge * charge(e)) * (1 + Progression.famille(Donnees.de(e.joueur), "degats"))
	Combat.toucher(e, t, zone, degats, point, false)
end

-- Applique un coup vérifié. `lance` : l'explosion d'une lance, qui perce les armures.
function Combat.toucher(e: Etat.Joueur, t: any, zone: string, degats: number, point: Vector3, lance: boolean)
	local maintenant = os.clock()
	local effet, dur = "touche", false
	if t.boss then
		degats, effet, dur = t.boss.surCoup(t, zone, degats, e, lance)
	elseif zone == "nuque" then
		effet = "nuque"
	end
	if not lance then
		Joueurs.user(e, if dur then C.UsureDur elseif zone == "nuque" then C.UsureNuque else C.UsureCorps)
	end
	if effet == "rebond" then
		reponse(e, t, zone, effet, 0, point)
		return
	end
	e.stats.gros = math.max(e.stats.gros, degats)
	-- Le corps tombe dans le sens du coup : élan du soldat, ou souffle de l'explosion.
	local dir: Vector3? = nil
	if lance then
		dir = Titans.point(t, "corps") - point
	elseif e.racine then
		dir = e.racine.AssemblyLinearVelocity
	end
	if zone == "nuque" then
		if Combat.blesser(t, degats, e, true, dir) then
			effet = "mort"
		end
	elseif zone == "yeux" then
		t.aides[e.joueur] = t.aides[e.joueur] or 0
		if t.etat ~= "genoux" and t.etat ~= "aveugle" then
			Titans.aveugler(t, if t.boss then CT.TempsAveugle * 0.6 else CT.TempsAveugle)
			effet = "aveugle"
		end
	elseif zone == "jambeG" or zone == "jambeD" then
		local c = string.sub(zone, -1)
		t.aides[e.joueur] = t.aides[e.joueur] or 0
		t.jambes[c] += degats * C.MultiJambe
		if t.jambes[c] >= C.ResistanceJambe * (if t.boss then 2.4 else math.clamp(t.taille / 36, 0.5, 1.3)) and t.etat ~= "genoux" and not t.fixe then
			t.jambes.G, t.jambes.D = 0, 0
			Titans.agenouiller(t, if t.boss then CT.TempsGenoux * 0.6 else CT.TempsGenoux)
			effet = "genoux"
		end
	elseif zone == "brasG" or zone == "brasD" then
		local c = string.sub(zone, -1)
		t.bras[c] += degats
		if t.bras[c] >= C.ResistanceBras * (if t.boss then 2 else 1) and t.brasCoupe[c] < maintenant then
			t.bras[c] = 0
			t.brasCoupe[c] = maintenant + CT.TempsBras
			effet = "bras"
			Etat.diffuser(Reseau.Titan, "bras", t.id, c, CT.TempsBras)
			if t.pris and t.prisCote == c then
				local sauve = t.pris
				Titans.relacher(t, false)
				Reseau.Combat:FireClient(sauve.joueur, "sauve", e.joueur.DisplayName)
			end
		end
	else
		degats *= C.MultiCorps
		if t.boss then
			Combat.blesser(t, degats, e, false)
		end
	end
	-- Une explosion blesse tout le corps, même loin de la nuque.
	if lance and not t.boss and zone ~= "nuque" and Combat.blesser(t, degats * C.LanceCorps, e, false, dir) then
		effet = "mort"
	end
	if effet == "touche" or effet == "nuque" then
		Titans.flancher(t)
	end
	reponse(e, t, zone, effet, degats, point)
end

-- Clic pour se libérer d'une main.
function Combat.liberer(e: Etat.Joueur)
	local t = e.pris
	if not t then
		return
	end
	e.clics += 1
	if e.clics >= C.ClicsLiberation then
		Titans.relacher(t, false)
	end
end

function Combat.brancher()
	Titans.surToucher = function(e: any, degats: number, dir: Vector3, t: any)
		if e.pris then
			return
		end
		Joueurs.blesser(e, degats, dir, "titan", t)
	end
	Titans.surPrise = function(e: any, t: any)
		Gardien.libere(e.joueur, C.TempsPrise + 2)
		Reseau.Combat:FireClient(e.joueur, "pris", t.id, t.prisCote, C.ClicsLiberation, C.TempsPrise)
		Etat.diffuser(Reseau.Titan, "prise", t.id, e.joueur.UserId, t.prisCote)
	end
	Titans.surRelache = function(e: any, t: any, broye: boolean)
		Gardien.libere(e.joueur, 1.5)
		Etat.diffuser(Reseau.Titan, "prise", t.id, 0, t.prisCote, broye)
		Reseau.Combat:FireClient(e.joueur, "relache", broye, Titans.main(t))
		if broye then
			e.protege = 0
			Joueurs.blesser(e, if C.PriseElimine then 1e6 else C.DegatsPrise * t.degats, Maths.unite(Vector3.new(-math.sin(t.lacet), 0.4, -math.cos(t.lacet))), "prise")
		else
			e.protege = os.clock() + 1.2
		end
	end
end

return Combat
