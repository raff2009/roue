--!strict
-- Ce qu'on entend autour de soi : le fond de chaque zone, les petits bruits de la vie, les pas des soldats,
-- la respiration d'un titan tout proche. C'est aussi ici que la musique apprend si le danger approche.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local R = require(Vertige.Config.Sons).Reglages
local Monde = require(Vertige.Config.Monde)
local Maths = require(Vertige.Commun.Maths)
local Contexte = require(script.Parent.Contexte)
local Sons = require(script.Parent.Sons)
local Vie = require(script.Parent.Vie)
local Vent = require(script.Parent.Vent)
local Vol = require(script.Parent.Vol)
local Cables = require(script.Parent.Cables)
local FondSonore = {}
local V = Vector3.new

local SORTES = { "ville", "foret", "rempart", "riviere", "champs", "bataille" }
local fonds: { [string]: { boucle: any, part: number } } = {}
local vises: { [string]: number } = {}
FondSonore.zone = "" -- la zone dominante, pour les essais

-- Quartiers des trois villes : ce qu'on y entend.
local QUARTIERS: { [string]: string } = { campagne = "champs" }

-- Distance à l'eau la plus proche.
local function eau(carte: any, p: Vector3): number
	local d = math.huge
	for _, e in carte.eau or {} do
		local q = e.cf:PointToObjectSpace(p)
		local x, y, z = math.max(0, math.abs(q.X) - e.t.X / 2), math.max(0, math.abs(q.Y) - e.t.Y / 2), math.max(0, math.abs(q.Z) - e.t.Z / 2)
		d = math.min(d, math.sqrt(x * x + y * y + z * z))
	end
	return d
end

local danger, dernierCoup = 0, -99
local function ecouter(oeil: Vector3)
	table.clear(vises)
	if Contexte.ecran == "menu" then
		-- L'accueil : le vent en haut du mur, la ville tout en bas.
		vises.rempart, vises.ville = 0.7, 0.2
		danger = 0
		return
	end
	local carte = Contexte.carte
	if not carte or Contexte.ecran == "resultats" then
		danger = 0
		return
	end
	local reglage = (Monde.Maps[Contexte.idMap] or Monde.Maps.essai).sons
	local ici = reglage.base
	local pres = 1
	if carte.quartier then
		local q = carte.quartier(oeil.X, oeil.Z)
		ici = QUARTIERS[q] or "ville"
		pres = if q == "detruit" then 0.45 elseif q == "riche" then 0.8 else 1
	end
	for _, l in reglage.lieux do
		local d = math.sqrt((oeil.X - l.x) ^ 2 + (oeil.Z - l.z) ^ 2)
		if d < l.r then
			-- Au bord d'un lieu, les deux fonds se mélangent.
			local u = math.clamp((l.r - d) / 60, 0, 1)
			vises[l.fond] = math.max(vises[l.fond] or 0, u)
			pres = math.min(pres, 1 - u)
		end
	end
	vises[ici] = math.max(vises[ici] or 0, pres)
	-- En hauteur, la rue s'éloigne et le vent prend toute la place.
	local haut = Maths.plage(oeil.Y - carte.hauteur(oeil.X, oeil.Z), 40, 130)
	for k, v in vises do
		vises[k] = v * (1 - 0.75 * haut)
	end
	vises.rempart = math.max(vises.rempart or 0, haut)
	vises.riviere = math.max(vises.riviere or 0, 1 - Maths.plage(eau(carte, oeil), 25, 110))
	-- Un titan tout près : plus un oiseau, plus une voix.
	local _, d = Vie.danger(oeil)
	local calme = Maths.plage(d, R.OiseauxSeTaisent * 0.5, R.OiseauxSeTaisent)
	for _, k in { "foret", "champs", "ville" } do
		if vises[k] then
			vises[k] *= 0.2 + 0.8 * calme
		end
	end
	vises.bataille = if Contexte.fini then 0 else math.max(vises.bataille or 0, reglage.bataille)
	-- La musique suit le danger ; après un coup donné ou reçu, elle ne redescend pas tout de suite.
	danger = if d < R.DistanceCombat then 1 else 0.6 * (1 - Maths.plage(d, R.DistanceCombat, R.DistanceTension))
	if os.clock() - dernierCoup < 7 then
		danger = 1
	end
	if not Contexte.vivant then
		danger = math.min(danger, 0.5)
	end
end

-------------------------------------------------------------- Les petits bruits, tirés au hasard autour de nous
local function autour(oeil: Vector3, mini: number, maxi: number, y: number?): Vector3
	local a, d = math.random() * math.pi * 2, mini + math.random() * (maxi - mini)
	return V(oeil.X + math.cos(a) * d, y or oeil.Y, oeil.Z + math.sin(a) * d)
end
local function place(quoi: string, oeil: Vector3, r: number): Vector3?
	local l = Vie.autour(quoi, oeil, r)
	return if #l > 0 then l[math.random(1, #l)].p else nil
end
local prochain, tonnerre = 4, 12
local function petitBruit(oeil: Vector3)
	if Contexte.ecran == "menu" then
		Sons.jouer(if math.random() < 0.7 then "drapeau" else "corbeau", autour(oeil, 25, 80, oeil.Y + 10), 0.8)
		return
	end
	local carte = Contexte.carte
	if not carte or Contexte.ecran ~= "jeu" then
		return
	end
	local _, d = Vie.danger(oeil)
	local calme = d > R.OiseauxSeTaisent
	local sol = carte.hauteur(oeil.X, oeil.Z)
	local x = math.random()
	if (vises.ville or 0) > 0.35 then
		local forge = place("forge", oeil, 120)
		if x < 0.2 and forge and calme then
			Sons.jouer("forge", forge)
		elseif x < 0.45 then
			Sons.jouer("volet", autour(oeil, 20, 70, sol + 14))
		elseif x < 0.62 then
			Sons.jouer("enseigne", autour(oeil, 15, 55, sol + 12))
		elseif x < 0.76 and calme then
			Sons.jouer("charrette", autour(oeil, 40, 100, sol + 2))
		elseif x < 0.88 and calme then
			local p = place(if math.random() < 0.5 then "cheval" else "poule", oeil, 90)
			if p then
				Sons.jouer(if x < 0.82 then "cheval" else "poule", p, 0.7)
			end
		else
			Sons.jouer("drapeau", autour(oeil, 20, 70, sol + 26))
		end
	elseif (vises.champs or 0) > 0.35 and calme then
		if x < 0.55 then
			Sons.jouer("corbeau", autour(oeil, 40, 140, sol + 20))
		elseif x < 0.75 then
			Sons.jouer("coq", autour(oeil, 120, 240, sol + 4))
		else
			Sons.jouer("cheval", autour(oeil, 60, 160, sol + 3), 0.6)
		end
	elseif (vises.foret or 0) > 0.35 and calme then
		Sons.jouer(if x < 0.7 then "corbeau" else "oiseaux_envol", autour(oeil, 40, 120, sol + 30), 0.8)
	elseif (vises.rempart or 0) > 0.5 then
		if x < 0.75 then
			Sons.jouer("drapeau", autour(oeil, 15, 70, oeil.Y))
		elseif Contexte.idMap ~= "essai" and not Contexte.fini then
			Sons.jouer("canon", autour(oeil, 500, 1100, oeil.Y))
		end
	end
end

-------------------------------------------------------------- Les pas des soldats
local marcheurs: { [Player]: { reste: number, avant: Vector3 } } = {}
local PAS: { [string]: string } = { bois = "pas_bois", terre = "pas_terre", metal = "pas_bois" }
local function pas(oeil: Vector3)
	for _, j in Players:GetPlayers() do
		local perso = j.Character
		local r = perso and perso.PrimaryPart
		local h = perso and perso:FindFirstChildOfClass("Humanoid")
		if not r or not h or h.Health <= 0 then
			marcheurs[j] = nil
			continue
		end
		local x = marcheurs[j]
		if not x then
			x = { reste = 0, avant = r.Position }
			marcheurs[j] = x
		end
		local v = Maths.plat(r.Position - x.avant).Magnitude
		x.avant = r.Position
		local moi = j == Contexte.joueur
		local auSol = if moi then Vol.mode == "sol" and Contexte.forme == nil and not Contexte.enScene else h.FloorMaterial ~= Enum.Material.Air
		if not auSol or v > 8 or (r.Position - oeil).Magnitude > 70 then
			x.reste = 0
			continue
		end
		local allure = Maths.plat(r.AssemblyLinearVelocity).Magnitude
		x.reste += v
		-- La foulée s'allonge avec la vitesse.
		if x.reste > 5.6 + allure * 0.09 and allure > 3 then
			x.reste = 0
			local m = h.FloorMaterial
			Sons.jouer(PAS[Cables.matiere(m)] or "pas_pierre", r.Position - V(0, 3, 0), (if moi then 0.75 else 1) * math.clamp(0.5 + allure / 60, 0.5, 1.2))
		end
	end
end
Players.PlayerRemoving:Connect(function(j: Player)
	marcheurs[j] = nil
end)

-------------------------------------------------------------- Le titan qui respire, le feu tout proche
local souffle: any, souffleur: any = nil, nil
local feu: any, foyer: BasePart? = nil, nil
local function choisir(oeil: Vector3)
	local t, d = Vie.danger(oeil)
	souffleur = if t and d < R.Respiration * math.max(1, t.taille / 50) then t else nil
	foyer = nil
	local mieux = 70
	for _, tag in { "Foyer", "Torche" } do
		for _, i in CollectionService:GetTagged(tag) do
			if i:IsA("BasePart") and i:IsDescendantOf(workspace) then
				local e = (i.Position - oeil).Magnitude
				if e < mieux and (tag == "Foyer" or i:FindFirstChildOfClass("PointLight")) then
					mieux, foyer = e, i
				end
			end
		end
	end
end

local pause = 0
function FondSonore.avancer(dt: number)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local oeil = cam.CFrame.Position
	pause -= dt
	if pause <= 0 then
		pause = 0.3
		ecouter(oeil)
		choisir(oeil)
		Sons.danger(danger)
	end
	-- Les fonds arrivent et repartent en deux ou trois secondes, jamais d'un coup.
	local fort = 0
	for _, k in SORTES do
		local f = fonds[k]
		if not f then
			f = { boucle = Sons.boucle(k), part = 0 }
			fonds[k] = f
		end
		f.part += math.clamp((vises[k] or 0) - f.part, -dt / R.Fondu, dt / R.Fondu)
		f.boucle.regler(f.part, 1)
		if f.part > fort then
			fort, FondSonore.zone = f.part, k
		end
	end
	if not souffle then
		souffle = Sons.boucle("respiration_titan", function(): Vector3?
			return if souffleur and souffleur.corps then souffleur.corps:os("tete").Position else nil
		end)
		feu = Sons.boucle("feu", function(): Vector3?
			return if foyer then foyer.Position else nil
		end)
	end
	local s = souffleur
	souffle.regler(if s and not s.mort then 1 else 0, if s then math.clamp(math.sqrt(40 / s.taille), 0.55, 1.3) else 1)
	feu.regler(if foyer then 1 else 0, 1)
	prochain -= dt
	if prochain <= 0 then
		prochain = 3 + math.random() * 6
		petitBruit(oeil)
	end
	if Vent.pluie and Contexte.ecran == "jeu" then
		tonnerre -= dt
		if tonnerre <= 0 then
			tonnerre = 16 + math.random() * 26
			Sons.jouer("tonnerre_loin", nil, 0.6 + math.random() * 0.4)
		end
	end
	pas(oeil)
end

for _, nom in { "nuque", "degats", "combat_coup", "titanMort" } do
	Contexte.sur(nom, function()
		dernierCoup = os.clock()
	end)
end
return FondSonore
