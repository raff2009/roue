--!strict
-- Les joueurs en mission : apparition, équipement, dégâts, vies, ravitaillement.
local CollectionService = game:GetService("CollectionService")
local Vertige = game:GetService("ReplicatedStorage").Vertige
local C = require(Vertige.Config.Combat)
local CV = require(Vertige.Config.Vol)
local Formes = require(Vertige.Config.Formes)
local CE = require(Vertige.Config.Ennemis)
local General = require(Vertige.Config.General)
local Tenues = require(Vertige.Commun.Tenues)
local Progression = require(Vertige.Commun.Progression)
local Reseau = require(Vertige.Commun.Reseau)
local Donnees = require(script.Parent.Donnees)
local Gardien = require(script.Parent.Gardien)
local Etat = require(script.Parent.Etat)
local Carte = require(script.Parent.Carte)
local RunService = game:GetService("RunService")

local Joueurs = {}
Joueurs.surForme = function(_e: any, _degats: number, _dir: Vector3, _par: any) end -- rempli par Serums
Joueurs.surPerdu = function(_e: any) end -- rempli par Partie
Joueurs.infini = false -- vies sans limite à l'entraînement

function Joueurs.envoyerArmes(e: Etat.Joueur)
	Reseau.Combat:FireClient(e.joueur, "armes", { lame = e.lame, paires = e.paires, jauge = e.jauge, lances = e.lances, G = e.bras.G, D = e.bras.D, arme = e.arme })
	-- Tous les joueurs voient l'état des lames, les fourreaux et les lances sur les bras.
	local perso = e.perso
	if perso then
		perso:SetAttribute("Lame", if e.lame <= 0 then 3 elseif e.lame <= C.Ebrechee then 2 elseif e.lame <= C.Rayee then 1 else 0)
		perso:SetAttribute("Paires", e.paires)
		perso:SetAttribute("Arme", e.arme)
		perso:SetAttribute("LanceG", e.bras.G)
		perso:SetAttribute("LanceD", e.bras.D)
	end
end

-------------------------------------------------------------- Gaz : le serveur garde la vraie valeur
local function corrigerGaz(e: Etat.Joueur)
	e.gazDit = e.gaz
	e.gazEnvoi = os.clock()
	Reseau.Combat:FireClient(e.joueur, "gaz", e.gaz)
end
Joueurs.corrigerGaz = corrigerGaz
function Joueurs.depenser(e: Etat.Joueur, cout: number)
	e.gaz = math.max(0, e.gaz - cout * Etat.economie)
end
local COUTS: { [string]: number } = { saut = CV.GazDoubleSaut, bond = CV.GazBond, coup = CV.GazCoup }
-- Le client annonce ce qu'il fait ; le serveur compte lui-même ce que ça coûte.
function Joueurs.gaz(e: Etat.Joueur, quoi: any)
	if not e.vivant or type(quoi) ~= "string" then
		return
	end
	if quoi == "fin" then
		if e.boost then
			Joueurs.depenser(e, (os.clock() - e.boost) * CV.GazPoussee)
			e.boost = nil
		end
	elseif COUTS[quoi] then
		if e.gaz <= 0 then
			corrigerGaz(e) -- il croit en avoir encore : on le remet d'accord
			return
		end
		Joueurs.depenser(e, COUTS[quoi])
		if e.racine then
			Etat.faireBruit(e, e.racine.Position, CE.Perception.gaz, true)
		end
		if quoi == "coup" then
			e.boost = os.clock()
		end
	end
end

function Joueurs.apparaitre(e: Etat.Joueur)
	local j = e.joueur
	local map = Carte.actuelle
	if not map or not j.Parent then
		return
	end
	-- Un groupe serré : le premier au centre devant, puis à droite, à gauche, et derrière.
	local n = (e.numero - 1) % 9
	local cote = if n % 3 == 0 then 0 elseif n % 3 == 1 then 1 else -1
	-- En raid, on part du vieux mur, plus près du boss.
	local depart: CFrame = if Etat.mode == "raid" and map.departRaid then map.departRaid else map.depart
	local ici = depart * CFrame.new(cote * 5, 3.4, math.floor(n / 3) * 5)
	pcall(function()
		j:RequestStreamAroundAsync(ici.Position, 6)
	end)
	j:LoadCharacterAsync()
	local perso = j.Character
	if not perso or Carte.actuelle ~= map then
		return
	end
	local racine = perso:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	local humanoide = perso:WaitForChild("Humanoid", 10) :: Humanoid?
	if not racine or not humanoide then
		return
	end
	local profil = Donnees.de(j)
	humanoide.MaxHealth = C.VieJoueur * (1 + Progression.famille(profil, "vie"))
	humanoide.Health = humanoide.MaxHealth
	humanoide.BreakJointsOnDeath = false
	humanoide.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	Tenues.equiper(perso, profil ~= nil and profil.equipe.skin_sac ~= nil)
	Gardien.libere(j, 3)
	perso:PivotTo(ici)
	e.perso, e.racine, e.humanoide = perso, racine, humanoide
	e.vivant = true
	e.pris, e.forme, e.enScene = nil, nil, false
	e.lame = C.SoliditeLame
	e.paires = C.Paires
	e.recharge = 0
	e.change += 1
	e.arme, e.lances, e.bras = "lames", C.Lances - 2, { G = true, D = true }
	e.charge, e.ravitaille, e.boost = nil, nil, nil
	local gaz = 1 + Progression.effet(profil and profil.equipe, "reservoir") + Progression.famille(profil, "gaz")
	e.gazMax = CV.Gaz * gaz
	e.gaz = e.gazMax
	e.protege = os.clock() + 3
	e.dernierDegat = 0
	if RunService:IsStudio() and General.JaugePleineDansStudio then
		e.jauge = 1
	end
	humanoide.Died:Connect(function()
		if e.humanoide == humanoide then
			Joueurs.mourir(e)
		end
	end)
	Reseau.Combat:FireClient(j, "vivant", {
		gaz = gaz,
		portee = 1 + Progression.effet(profil and profil.equipe, "bobine"),
		vies = e.vies, economie = Etat.economie, regard = select(2, depart:ToOrientation()),
	})
	Joueurs.envoyerArmes(e)
end

function Joueurs.mourir(e: Etat.Joueur)
	if not e.vivant then
		return
	end
	e.vivant = false
	e.stats.morts += 1
	if e.pris then
		e.pris.pris = nil
		e.pris = nil
	end
	if not Joueurs.infini then
		e.vies -= 1
	end
	Reseau.Combat:FireClient(e.joueur, "mort", e.vies, C.TempsRetour)
	if e.vies > 0 then
		local map = Carte.actuelle
		task.delay(C.TempsRetour, function()
			if Carte.actuelle == map and not e.vivant and Etat.joueurs[e.joueur] == e then
				Joueurs.apparaitre(e)
			end
		end)
	else
		Joueurs.surPerdu(e)
	end
end

-- Dégâts reçus. `dir` : sens du choc. `par` : le titan qui frappe.
function Joueurs.blesser(e: Etat.Joueur, degats: number, dir: Vector3, source: string?, par: any)
	if not e.vivant or e.enScene or e.protege > os.clock() then
		return
	end
	if e.forme then
		Joueurs.surForme(e, degats, dir, par)
		return
	end
	local hum = e.humanoide
	if not hum then
		return
	end
	e.dernierDegat = os.clock()
	Joueurs.arreterRavitaillement(e, "touché")
	Reseau.Combat:FireClient(e.joueur, "degats", degats, dir, source)
	hum:TakeDamage(degats)
end

-- Changer de lames. Une seule à la fois ; un coup reçu ou une transformation n'en fait perdre aucune.
-- Zone de test de l'affichage (dans Studio seulement) : vider le gaz, casser un carré, casser la lame, tout recharger, transformation en recharge.
function Joueurs.essayer(e: Etat.Joueur, quoi: string)
	if quoi == "gaz" then
		e.gaz = math.max(0, e.gaz - e.gazMax * 0.25)
		corrigerGaz(e)
	elseif quoi == "carre" or quoi == "lame" then
		e.lame = if quoi == "lame" then 0 else math.max(0, e.lame - C.SoliditeLame / 10)
	elseif quoi == "plein" then
		e.gaz, e.lame, e.paires, e.lances = e.gazMax, C.SoliditeLame, C.Paires, C.Lances - (if e.bras.G then 1 else 0) - (if e.bras.D then 1 else 0)
		e.jauge = 1
		corrigerGaz(e)
	elseif quoi == "atout" then
		e.jauge = if e.jauge >= 0.999 then 0.4 else 1
	end
	Joueurs.envoyerArmes(e)
end

function Joueurs.recharger(e: Etat.Joueur)
	local t = os.clock()
	if not e.vivant or e.forme or e.enScene or e.pris or e.recharge > t or e.paires <= 0 or e.lame >= C.SoliditeLame or e.arme ~= "lames" then
		return
	end
	e.recharge = t + C.TempsRechange
	e.charge = nil
	e.change += 1
	local jeton = e.change
	Joueurs.arreterRavitaillement(e, "lames")
	Reseau.Combat:FireClient(e.joueur, "recharge", C.TempsRechange)
	for j in Etat.joueurs do
		if j ~= e.joueur then
			Reseau.Combat:FireClient(j, "gesteAllie", e.joueur.UserId, "recharge")
		end
	end
	-- Les lames neuves sortent des fourreaux aux deux tiers du geste.
	task.delay(C.TempsRechange * 0.68, function()
		if e.change == jeton and e.vivant and not e.forme and e.paires > 0 then
			e.paires -= 1
			e.lame = C.SoliditeLame
			Joueurs.envoyerArmes(e)
		end
	end)
end

-- Lames ou lances en main.
function Joueurs.armer(e: Etat.Joueur, arme: any)
	local t = os.clock()
	if (arme ~= "lames" and arme ~= "lances") or arme == e.arme or not e.vivant or e.forme or e.enScene or e.recharge > t then
		return
	end
	if arme == "lances" and e.lances <= 0 and not e.bras.G and not e.bras.D then
		Reseau.Combat:FireClient(e.joueur, "avis", "PLUS DE LANCES : va te ravitailler")
		return
	end
	e.arme = arme
	e.charge = nil
	e.recharge = t + C.TempsArme
	Joueurs.envoyerArmes(e)
end

-- Remet une lance sur chaque bras vide, tant qu'il en reste.
function Joueurs.rechargerLances(e: Etat.Joueur)
	local t = os.clock()
	if e.recharge > t or e.lances <= 0 or (e.bras.G and e.bras.D) or not e.vivant or e.forme then
		return
	end
	e.recharge = t + C.RechargeLances
	e.change += 1
	local jeton = e.change
	Reseau.Combat:FireClient(e.joueur, "rechargeLances", C.RechargeLances)
	task.delay(C.RechargeLances * 0.8, function()
		if e.change ~= jeton or not e.vivant or e.forme then
			return
		end
		for _, c in { "D", "G" } do
			if not (e.bras :: any)[c] and e.lances > 0 then
				(e.bras :: any)[c] = true
				e.lances -= 1
			end
		end
		Joueurs.envoyerArmes(e)
	end)
end

-- Une lame a frappé la pierre.
function Joueurs.mur(e: Etat.Joueur)
	local t = os.clock()
	if e.vivant and not e.forme and e.arme == "lames" and e.lame > 0 and t - e.dernierMur > C.Delai * 0.8 then
		e.dernierMur = t
		Joueurs.user(e, C.UsureMur)
	end
end
function Joueurs.user(e: Etat.Joueur, usure: number)
	local p = Donnees.de(e.joueur)
	e.lame = math.max(0, e.lame - usure / (1 + Progression.effet(p and p.equipe, "lames") + Progression.famille(p, "lames")))
	Joueurs.envoyerArmes(e)
end

-------------------------------------------------------------- Ravitaillement : F maintenu, étape par étape
function Joueurs.caisse(e: Etat.Joueur): BasePart?
	local r = e.racine
	if not r then
		return nil
	end
	for _, c in CollectionService:GetTagged("Ravitaillement") do
		if c:IsA("BasePart") and (c.Position - r.Position).Magnitude < C.RayonCaisse + 6 then
			return c
		end
	end
	return nil
end
function Joueurs.ravitailler(e: Etat.Joueur, oui: any)
	if oui ~= true then
		Joueurs.arreterRavitaillement(e, "lâché")
		return
	end
	if not e.vivant or e.forme or e.enScene or e.pris or e.ravitaille or not Joueurs.caisse(e) then
		return
	end
	e.ravitaille = { debut = os.clock(), etape = 0 }
	e.boost = nil
	Reseau.Combat:FireClient(e.joueur, "ravitaillement", true, C.TempsRavitaillement)
	for j in Etat.joueurs do
		if j ~= e.joueur then
			Reseau.Combat:FireClient(j, "gesteAllie", e.joueur.UserId, "ravitaille")
		end
	end
end
function Joueurs.arreterRavitaillement(e: Etat.Joueur, _raison: string)
	if e.ravitaille then
		e.ravitaille = nil
		Reseau.Combat:FireClient(e.joueur, "ravitaillement", false, 0)
	end
end
-- Le gaz d'abord, puis les lames neuves, puis chaque paire, puis les lances. Ce qui est fait est gardé.
local ETAPES: { { any } } = {
	{ 0.45, function(e: Etat.Joueur)
		e.gaz = e.gazMax
		corrigerGaz(e)
	end }, { 0.58, function(e: Etat.Joueur)
		e.lame = C.SoliditeLame
	end },
	{ 0.68, function(e: Etat.Joueur)
		e.paires = math.max(e.paires, 1)
	end }, { 0.78, function(e: Etat.Joueur)
		e.paires = math.max(e.paires, 2)
	end }, { 0.88, function(e: Etat.Joueur)
		e.paires = C.Paires
	end }, { 1, function(e: Etat.Joueur)
		e.bras = { G = true, D = true }
		e.lances = math.max(0, C.Lances - 2)
	end },
}
local function avancerRavitaillement(e: Etat.Joueur)
	local q = e.ravitaille
	local r = e.racine
	if not q or not r then
		return
	end
	if r.AssemblyLinearVelocity.Magnitude > C.BougeRavitaillement or not Joueurs.caisse(e) then
		Joueurs.arreterRavitaillement(e, "bouge")
		return
	end
	local u = (os.clock() - q.debut) / C.TempsRavitaillement
	while q.etape < #ETAPES and u >= ETAPES[q.etape + 1][1] do
		q.etape += 1
		ETAPES[q.etape][2](e)
		Joueurs.envoyerArmes(e)
		Reseau.Combat:FireClient(e.joueur, "ravitaille", q.etape)
	end
	if q.etape >= #ETAPES then
		Joueurs.arreterRavitaillement(e, "fini")
	end
end

function Joueurs.gagnerJauge(e: Etat.Joueur, nuques: number)
	if e.forme then
		return
	end
	e.jauge = math.min(1, e.jauge + nuques * (1 + Progression.famille(Donnees.de(e.joueur), "jauge")) / Formes.JaugeNuques)
	Joueurs.envoyerArmes(e)
end

local reste = 0
function Joueurs.avancer(dt: number)
	reste += dt
	if reste < 0.25 then
		return
	end
	local pas = reste
	reste = 0
	for j, e in Etat.joueurs do
		local r, hum = e.racine, e.humanoide
		if e.vivant and r and hum and r.Parent then
			Gardien.surveiller(j, r)
			local t = os.clock()
			if e.boost then
				Joueurs.depenser(e, (t - e.boost) * CV.GazPoussee)
				e.boost = t
			end
			if t - e.gazEnvoi > 2 and math.abs(e.gaz - e.gazDit) > 0.01 then
				corrigerGaz(e)
			end
			avancerRavitaillement(e)
			-- Actif : il s'est déplacé, il se bat, il est en titan ou il est tenu.
			local ici = r.Position
			if not e.repere or (ici - e.repere).Magnitude > 3 or t - e.dernierCoup < 6 or e.forme or e.pris then
				e.actif += pas
				e.repere = ici
			end
			if os.clock() - e.dernierDegat > C.DelaiRegeneration and hum.Health > 0 and hum.Health < hum.MaxHealth then
				hum.Health = math.min(hum.MaxHealth, hum.Health + C.Regeneration * pas)
			end
			-- Tombé hors de la map : on le remet en haut.
			if r.Position.Y < -140 then
				Gardien.libere(j, 2)
				r.CFrame = Carte.actuelle.depart * CFrame.new(0, 4, 0)
				Reseau.Combat:FireClient(j, "correction", r.Position)
			end
		end
	end
end

function Joueurs.retirer(e: Etat.Joueur)
	e.vivant = false
	if e.pris then
		e.pris.pris = nil
		e.pris = nil
	end
	local perso = e.perso
	e.perso, e.racine, e.humanoide, e.forme = nil, nil, nil, nil
	if perso then
		perso:Destroy()
	end
end

return Joueurs
