--!strict
-- Point de départ du jeu côté joueur : il branche tous les fichiers et passe d'un écran à l'autre.
-- On attend que tout le jeu soit arrivé avant de lire les modèles, les images et les sons.
if not game:IsLoaded() then
	game.Loaded:Wait()
end
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Reseau = require(Vertige.Commun.Reseau)
local Cartes = require(Vertige.Commun.Cartes)
local CV = require(Vertige.Config.Vol)
local Contexte = require(script.Parent.Contexte)
local Sons = require(script.Parent.Sons)
local SonsConfig = require(Vertige.Config.Sons)
local FormesConfig = require(Vertige.Config.Formes)
local Camera = require(script.Parent.Camera)
local Entrees = require(script.Parent.Entrees)
local Modeles = require(script.Parent.Modeles)
local RenduTitans = require(script.Parent.RenduTitans)
local Cables = require(script.Parent.Cables)
local Vol = require(script.Parent.Vol)
local Poses = require(script.Parent.Poses)
local Combat = require(script.Parent.Combat)
local Lances = require(script.Parent.Lances)
local Transformation = require(script.Parent.Transformation)
local Explosion = require(script.Parent.Explosion)
local Brulure = require(script.Parent.Brulure)
local Forme = require(script.Parent.Forme)
local Ciel = require(script.Parent.Ciel)
local Ambiance = require(script.Parent.Ambiance)
local Qualite = require(script.Parent.Qualite)
local Details = require(script.Parent.Details)
local Vegetation = require(script.Parent.Vegetation)
local Arbres = require(script.Parent.Arbres)
local Horizon = require(script.Parent.Horizon)
local Habitants = require(script.Parent.Habitants)
local Animaux = require(script.Parent.Animaux)
local Passage = require(script.Parent.Passage)
local FondSonore = require(script.Parent.FondSonore)
local Atelier = require(script.Parent.Atelier)
local Decor = require(script.Parent.Decor)
local Ennemis = require(script.Parent.Ennemis)
local Scenes = require(script.Parent.Scenes)
local Interface = require(script.Parent.Interface)
local Skins = require(script.Parent.Skins)
local Camouflages = require(script.Parent.Camouflages)
local Parures = require(script.Parent.Parures)

-- Interface de Roblox : on garde la discussion et la liste des joueurs, on cache le reste.
task.spawn(function()
	for _ = 1, 20 do
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
			StarterGui:SetCore("ResetButtonCallback", false)
		end)
		if ok then
			break
		end
		task.wait(0.5)
	end
end)

-- Les titans à garder prêts : le mien (avec son skin), et le titan de raid s'il y en a un.
local raid: string? = nil
local function utiles(): { string }
	local l: { string } = {}
	local p = Contexte.profil
	if raid then
		table.insert(l, raid)
	end
	if p and p.serum then
		table.insert(l, (Skins.modele(Contexte.joueur, p.serum)))
	end
	return l
end
local function preparerTitans()
	task.spawn(function()
		for _, id in utiles() do
			Modeles.preparer(id)
		end
	end)
end
-- Une partie commence : la place des titans qui ne servent pas est rendue à la map et aux titans ennemis.
local function alleger()
	local garde: { [string]: boolean } = {}
	for _, id in utiles() do
		garde[id] = true
	end
	while Atelier.fige and Modeles.liberer(garde) do
	end
	preparerTitans()
end

local function ecran(nom: string)
	if Contexte.ecran ~= nom then
		Contexte.ecran = nom
		Contexte.dire("ecran", nom)
	end
end

local function nettoyer()
	Scenes.vider()
	Entrees.toutRelacher()
	Forme.vider()
	Explosion.vider()
	RenduTitans.vider()
	Cables.vider()
	Contexte.pris, Contexte.enScene, Contexte.vivant = nil, false, false
	Contexte.perso, Contexte.racine, Contexte.humanoide = nil, nil, nil
	Camera.libre, Camera.suivi = nil, nil
end

-- Le personnage est prêt : on lui donne ses forces de vol.
local function venu(d: any)
	local perso = Contexte.joueur.Character or Contexte.joueur.CharacterAdded:Wait()
	local racine = perso:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	local humanoide = perso:WaitForChild("Humanoid", 10) :: Humanoid?
	if not racine or not humanoide or perso ~= Contexte.joueur.Character then
		return
	end
	Contexte.perso, Contexte.racine, Contexte.humanoide = perso, racine, humanoide
	Contexte.gazMax = CV.Gaz * (d.gaz or 1)
	Contexte.portee = d.portee or 1
	Contexte.vies = d.vies or 4
	Contexte.economie = d.economie or 1
	Contexte.immobile = false
	Contexte.pris, Contexte.enScene, Contexte.forme = nil, false, nil
	Vol.preparer(perso, racine, humanoide, Contexte.gazMax, d.regard or 0)
	Camera.placer(d.regard or 0, -0.16) -- un peu vers le bas : on voit toute la map
	Camera.libre, Camera.suivi = nil, nil
	Contexte.vivant = true
	Contexte.dire("vivant")
end
Contexte.sur("combat_vivant", venu)

Contexte.sur("combat_mort", function(vies: number, retour: number)
	Contexte.vies = vies
	Contexte.pris = nil
	Vol.arreter()
	Contexte.vivant = false
	local r = Contexte.racine
	if r then
		for _, n in { "Apesanteur", "Orientation" } do
			local f = r:FindFirstChild(n)
			if f then
				f:Destroy()
			end
		end
	end
	Contexte.dire("mort", vies, retour)
	if vies <= 0 then
		-- Plus de vies : on suit un allié encore debout.
		task.spawn(function()
			while not Contexte.vivant and Contexte.ecran == "jeu" do
				local allie: BasePart? = nil
				for _, j in Players:GetPlayers() do
					local h = j.Character and j.Character:FindFirstChildOfClass("Humanoid")
					if j ~= Contexte.joueur and h and h.Health > 0 and j.Character and j.Character.PrimaryPart then
						allie = j.Character.PrimaryPart
						break
					end
				end
				Camera.suivi = allie
				task.wait(1)
			end
		end)
	end
end)

local function montrerResultats(d: any)
	Camera.visee = false
	Entrees.toutRelacher()
	Contexte.resultats = d
	ecran("resultats")
	if Sons.actuelle() ~= "victoire" and Sons.actuelle() ~= "defaite" then
		Sons.musique("lobby")
	end
end
local dejaJoue = false -- vrai après la première partie : l'accueil garde alors la musique du lobby
local ECRANS: { [string]: (...any) -> () } = {
	menu = function()
		nettoyer()
		Camera.visee = false
		Contexte.carte = nil
		Contexte.reglages = nil
		Horizon.cacher()
		Decor.montrer()
		Camera.libre = Decor.camera
		ecran("menu")
		Sons.musique(if dejaJoue then "lobby" else "accueil")
	end,
	chargement = function(reglages: any, idMap: string)
		nettoyer()
		Contexte.reglages = reglages
		local carte = Cartes[idMap]
		Contexte.carte = carte
		Contexte.idMap = idMap
		Camera.visee = false
		ecran("chargement")
		Decor.cacher()
		raid = if reglages and reglages.mode == "raid" and FormesConfig.Formes[reglages.id] then FormesConfig.Formes[reglages.id].modele else nil
		alleger()
		Horizon.montrer(idMap)
		Ciel.poser("bleu") -- chaque mission commence en plein jour, sous un ciel bleu
		-- La musique du lobby s'éteint, une tension monte pendant le voyage.
		dejaJoue = true
		Sons.danger(0)
		Sons.musique("lancement")
	end,
	debut = function(reglages: any, _idMap: string, t0: number, boss: any, tard: boolean?)
		Contexte.reglages = reglages
		Contexte.debut = t0
		Contexte.boss = boss
		Contexte.fini = false
		Camera.arriver() -- la souris est libre ; Ctrl la bloque au centre
		Ambiance.voiler(0.8)
		ecran("jeu")
		if boss then
			Sons.musique(nil) -- le silence, jusqu'à son cri
		end
		Scenes.debut(reglages, tard, function()
			if boss and not Contexte.fini then
				Sons.musique(if SonsConfig.Musiques["raid_" .. boss.id] then "raid_" .. boss.id else "mission") -- chaque titan de raid a la sienne
			end
		end)
		if boss then
			return
		elseif Sons.actuelle() == "lancement" and reglages.mode ~= "essai" then
			Sons.musique("lancement", "mission") -- le départ se termine, puis la mission enchaîne
		else
			Sons.musique("mission")
		end
	end,
	fin = function(victoire: boolean, raison: string)
		Contexte.fini = true
		Contexte.dire("fin", victoire, raison)
		Sons.musique(if victoire then "victoire" else "defaite", "lobby")
		if Contexte.reglages and Contexte.reglages.mode ~= "essai" then
			Scenes.fin(victoire)
		end
	end,
	resultats = function(d: any)
		-- La scène de fin va jusqu'au bout (ou jusqu'au clic), puis les récompenses arrivent.
		local partie = Contexte.debut
		Scenes.apres(function()
			if Contexte.debut == partie and Contexte.ecran == "jeu" then
				montrerResultats(d)
			end
		end)
	end,
}
Reseau.Partie.OnClientEvent:Connect(function(nom: string, ...)
	local f = ECRANS[nom]
	if f then
		f(...)
	else
		Contexte.dire("partie_" .. nom, ...)
	end
end)
Reseau.Profil.OnClientEvent:Connect(function(p: any)
	Contexte.profil = p
	for cle, v in p.options do
		if cle ~= "qualite" or p.options.qualiteAuto == false then -- en automatique, c'est l'ordinateur du joueur qui choisit
			Contexte.options[cle] = v
		end
	end
	if game:GetService("GuiService").ReducedMotionEnabled then
		Contexte.options.flashs = true -- il a demandé moins de mouvements dans Roblox : on réduit les flashs et les tremblements d'office
	end
	Contexte.dire("options")
	Contexte.dire("profil")
	if p.serum and not Modeles.occupe then
		preparerTitans() -- il vient peut-être de changer de sérum
	end
end)
Reseau.Groupe.OnClientEvent:Connect(function(nom: string, ...)
	Contexte.dire("groupe_" .. nom, ...)
end)

Reseau.Magasin.OnClientEvent:Connect(function(nom: string, ...)
	Contexte.dire("magasin_" .. nom, ...)
end)

Details.demarrer()
Ambiance.demarrer()
Ciel.demarrer()
Brulure.demarrer()
Entrees.souris = function(): boolean
	return Camera.verrou
end
Entrees.demarrer(Camera.tourner)
RenduTitans.demarrer()
Cables.demarrer()
Poses.demarrer()
Vol.demarrer()
Combat.demarrer()
Lances.demarrer()
Skins.demarrer()
Camouflages.demarrer()
Parures.demarrer()
Transformation.demarrer()
Forme.demarrer()
Scenes.demarrer()
Interface.demarrer()
Camera.demarrer()

-- Chaque étape tourne à part : si l'une échoue, les autres continuent et l'erreur s'affiche dans Output.
-- Les noms se retrouvent dans le MicroProfiler (Ctrl+F6) pour voir ce qui coûte du temps.
local function etape(nom: string, f: (number) -> (), dt: number)
	debug.profilebegin("VERTIGE " .. nom)
	task.spawn(f, dt)
	debug.profileend()
end
-- Avant la physique : les forces et les poses. Avant l'image : les titans, la caméra, puis les câbles.
RunService.PreSimulation:Connect(function(dt: number)
	dt = math.min(dt, 0.1)
	etape("Combat", Combat.avancer, dt)
	etape("Vol", Vol.avancer, dt)
	etape("Transformation", Transformation.avancer, dt)
	etape("Explosion", Explosion.avancer, dt)
	etape("Ciel", Ciel.avancer, dt)
	etape("Brulure", Brulure.avancer, dt)
	etape("Forme simulation", Forme.simuler, dt)
	etape("Poses", Poses.avancer, dt)
end)
RunService:BindToRenderStep("VertigeTitans", Enum.RenderPriority.Camera.Value - 5, function(dt: number)
	dt = math.min(dt, 0.1)
	etape("Titans", RenduTitans.avancer, dt)
	etape("Forme", Forme.avancer, dt)
	etape("Scenes", Scenes.avancer, dt)
end)
RunService:BindToRenderStep("VertigeCables", Enum.RenderPriority.Camera.Value + 5, function(dt: number)
	etape("Qualite", Qualite.avancer, dt)
	etape("Cables", Cables.avancer, dt)
	etape("Ambiance", Ambiance.avancer, dt)
	etape("Details", Details.avancer, dt)
	etape("Vegetation", Vegetation.avancer, dt)
	etape("Arbres", Arbres.avancer, dt)
	etape("Horizon", Horizon.avancer, dt)
	etape("Habitants", Habitants.avancer, dt)
	etape("Animaux", Animaux.avancer, dt)
	etape("Passage", Passage.avancer, dt)
	etape("Fond sonore", FondSonore.avancer, dt)
	etape("Decor", Decor.avancer, dt)
	etape("Sons", Sons.avancer, dt)
end)

task.spawn(Sons.precharger)
task.spawn(function()
	local fin = os.clock() + 6
	while not Contexte.profil and os.clock() < fin do
		task.wait(0.05)
	end
	local ids = utiles()
	Modeles.precharger(if #ids > 0 then ids else { "assaillant" }, function(i: number, n: number)
		if i == 1 and not Atelier.fige then
			Ennemis.reserver() -- Roblox refuse de figer : la mémoire va se remplir, on garde vite de quoi montrer les titans ennemis
		end
		Contexte.dire("chargeModeles", i, n)
	end)
end)
if Contexte.ecran == "menu" then
	Decor.montrer()
	Camera.libre = Decor.camera
	Contexte.dire("ecran", "menu")
	Sons.musique("accueil")
end
-- Dès qu'on ouvre un onglet, la musique du lobby prend le relais.
Contexte.sur("ouverte", function(nom: string?)
	if nom and Contexte.ecran == "menu" and Sons.actuelle() == "accueil" then
		Sons.musique("lobby")
	end
end)
Reseau.Demande:FireServer("profil")
