--!strict
-- Les joueurs en mission : apparition, équipement, dégâts, vies, ravitaillement.
local CollectionService = game:GetService("CollectionService")
local Vertige = game:GetService("ReplicatedStorage").Vertige
local C = require(Vertige.Config.Combat)
local Formes = require(Vertige.Config.Formes)
local Butin = require(Vertige.Config.Butin)
local General = require(Vertige.Config.General)
local Harnais = require(Vertige.Commun.Harnais)
local Progression = require(Vertige.Commun.Progression)
local Reseau = require(Vertige.Commun.Reseau)
local Donnees = require(script.Parent.Donnees)
local Gardien = require(script.Parent.Gardien)
local Etat = require(script.Parent.Etat)
local Carte = require(script.Parent.Carte)
local RunService = game:GetService("RunService")

local Joueurs = {}
Joueurs.surForme = function(_e: any, _degats: number) end -- rempli par Serums
Joueurs.surPerdu = function(_e: any) end -- rempli par Partie
Joueurs.infini = false -- vies sans limite à l'entraînement

function Joueurs.envoyerArmes(e: Etat.Joueur)
	Reseau.Combat:FireClient(e.joueur, "armes", e.lame, e.paires, e.jauge)
	if e.perso then
		e.perso:SetAttribute("LameCassee", e.lame <= 0)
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
	local ici = map.depart * CFrame.new(cote * 5, 3.4, math.floor(n / 3) * 5)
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
	humanoide.MaxHealth = C.VieJoueur
	humanoide.Health = C.VieJoueur
	humanoide.BreakJointsOnDeath = false
	humanoide.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	local profil = Donnees.de(j)
	local cape = profil and profil.equipe.cape and Butin.Objets[profil.equipe.cape]
	Harnais.equiper(perso, if cape and cape.couleur then cape.couleur else Color3.fromRGB(62, 62, 70))
	Gardien.libere(j, 3)
	perso:PivotTo(ici)
	e.perso, e.racine, e.humanoide = perso, racine, humanoide
	e.vivant = true
	e.pris, e.forme, e.enScene = nil, nil, false
	e.lame = C.SoliditeLame
	e.paires = C.Paires
	e.recharge = 0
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
		gaz = 1 + Progression.effet(profil and profil.equipe, "reservoir"),
		portee = 1 + Progression.effet(profil and profil.equipe, "bobine"),
		vies = e.vies, regard = select(2, map.depart:ToOrientation()),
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

-- Dégâts reçus. `dir` : sens du choc.
function Joueurs.blesser(e: Etat.Joueur, degats: number, dir: Vector3, source: string?)
	if not e.vivant or e.enScene or e.protege > os.clock() then
		return
	end
	if e.forme then
		Joueurs.surForme(e, degats)
		return
	end
	local hum = e.humanoide
	if not hum then
		return
	end
	e.dernierDegat = os.clock()
	Reseau.Combat:FireClient(e.joueur, "degats", degats, dir, source)
	hum:TakeDamage(degats)
end

function Joueurs.recharger(e: Etat.Joueur)
	local t = os.clock()
	if not e.vivant or e.forme or e.recharge > t or e.paires <= 0 or e.lame >= C.SoliditeLame then
		return
	end
	e.recharge = t + C.TempsRechange
	Reseau.Combat:FireClient(e.joueur, "recharge", C.TempsRechange)
	task.delay(C.TempsRechange, function()
		if e.vivant and e.paires > 0 then
			e.paires -= 1
			e.lame = C.SoliditeLame
			Joueurs.envoyerArmes(e)
		end
	end)
end

function Joueurs.ravitailler(e: Etat.Joueur)
	local t = os.clock()
	local r = e.racine
	if not e.vivant or not r or e.forme or e.caisse > t then
		return
	end
	for _, c in CollectionService:GetTagged("Ravitaillement") do
		if c:IsA("BasePart") and (c.Position - r.Position).Magnitude < C.RayonCaisse + 8 then
			e.caisse = t + C.DelaiCaisse
			e.lame = C.SoliditeLame
			e.paires = C.Paires
			Joueurs.envoyerArmes(e)
			Reseau.Combat:FireClient(e.joueur, "ravitaille")
			return
		end
	end
end

function Joueurs.gagnerJauge(e: Etat.Joueur, nuques: number)
	if e.forme then
		return
	end
	e.jauge = math.min(1, e.jauge + nuques / Formes.JaugeNuques)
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
