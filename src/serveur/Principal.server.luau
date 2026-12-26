--!strict
-- Point de départ du serveur : arrivée des joueurs, et tri de tous les messages reçus.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Vertige = game:GetService("ReplicatedStorage"):WaitForChild("Vertige")
local Reseau = require(Vertige.Commun.Reseau)
local General = require(Vertige.Config.General)
local Formes = require(Vertige.Config.Formes)
local Capacites = require(Vertige.Commun.Capacites)
local Butin = require(Vertige.Config.Boutique)
local Vol = require(Vertige.Config.Vol)
local Serveur = script.Parent
local Donnees = require(Serveur.Donnees)
local Gardien = require(Serveur.Gardien)
local Etat = require(Serveur.Etat)
local Joueurs = require(Serveur.Joueurs)
local Combat = require(Serveur.Combat)
local Serums = require(Serveur.Serums)
local Partie = require(Serveur.Partie)
local Carte = require(Serveur.Carte)
local Navigation = require(Serveur.Navigation)
local Explosion = require(Serveur.Explosion)
local Lances = require(Serveur.Lances)
local Groupes = require(Serveur.Groupes)
local Magasin = require(Serveur.Magasin)
local Imports = require(Serveur.Imports)
local Commandes = require(Serveur.Commandes)

-- La version légère des sons ne sert que dans Studio, tant que les vrais fichiers ne sont pas importés.
local apercu = game:GetService("ServerStorage"):FindFirstChild("SonsApercu")
if apercu then
	if RunService:IsStudio() then
		apercu.Parent = game:GetService("ReplicatedStorage")
	else
		apercu:Destroy()
	end
end
Imports.ranger()
Donnees.demarrer()
Gardien.demarrer()
Magasin.demarrer()
Groupes.demarrer()

-- Ce serveur a-t-il été ouvert pour une seule partie ?
local serveurPartie = game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0 and not RunService:IsStudio()
local demandee: any = nil
local depart = false

local function partieReservee(j: Player)
	local donnees: any = j:GetJoinData().TeleportData
	if not demandee and type(donnees) == "table" then
		demandee = Groupes.partieDemandee(donnees.partie)
	end
	if not demandee then
		Groupes.rentrer(j)
		return
	end
	if depart then
		Partie.arriver(j)
		return
	end
	local debut = os.clock()
	while not depart and #Players:GetPlayers() < demandee.n and os.clock() - debut < 20 do
		task.wait(0.25)
	end
	if depart then
		Partie.arriver(j)
		return
	end
	depart = true
	local r = Partie.verifier(demandee.reglages)
	if r then
		Partie.lancer(r, Players:GetPlayers())
	end
end

local function arrivee(j: Player)
	j:SetAttribute("Niveau", 1)
	local p = Donnees.charger(j)
	if not p then
		return
	end
	Donnees.envoyer(j)
	task.spawn(Magasin.interdit, j)
	if serveurPartie then
		partieReservee(j)
		return
	end
	Reseau.Partie:FireClient(j, "menu")
	local donnees: any = j:GetJoinData().TeleportData
	if type(donnees) == "table" and type(donnees.groupe) == "string" then
		Groupes.rejoindre(j, donnees.groupe)
	end
end
Players.PlayerAdded:Connect(arrivee)
for _, j in Players:GetPlayers() do
	task.spawn(arrivee, j)
end
Players.PlayerRemoving:Connect(function(j)
	Partie.partir(j)
	Donnees.fermer(j)
end)

-- Demandes des menus
local OPTIONS: { [string]: any } = {
	volume = "part", musique = "part", sonDecor = "part", sonEquipement = "part", sonTitans = "part", sonInterface = "part", sousTitres = "oui",
	sensibilite = { 0.2, 3 }, flashs = "oui", secousses = "oui", inclinaison = "oui", ralentis = "oui", inverser = "oui", qualiteAuto = "oui", qualite = { haute = true, moyenne = true, basse = true },
}
local DEMANDES: { [string]: (Player, ...any) -> () } = {
	profil = function(j)
		Donnees.envoyer(j)
	end,
	equiper = function(j, id)
		local p = Donnees.de(j)
		if p and type(id) == "string" and p.objets[id] and Butin.Objets[id] then
			local place = Butin.place(id)
			p.equipe[place] = if p.equipe[place] == id and place ~= "lames" then nil :: any else id
			p.nouveaux[id] = nil :: any
			Donnees.envoyer(j)
		end
	end,
	serum = function(j, id)
		local p = Donnees.de(j)
		if p and type(id) == "string" and Formes.Formes[id] and Formes.Formes[id].modele and (p.serums[id] or Donnees.serumsLibres()) then
			p.serum = id
			Donnees.envoyer(j)
		end
	end,
	-- Les trois capacités rangées dans les cases 2, 3 et 4 de ce titan.
	capacites = function(j, id, choix)
		local p = Donnees.de(j)
		if p and Capacites.valide(id, choix) then
			p.capacites[id] = choix
			Donnees.envoyer(j)
		end
	end,
	acheter = Magasin.acheter,
	utiliser = Magasin.utiliser,
	essayerProduit = Magasin.essayer,
	pass = Magasin.pass,
	quete = Magasin.quete,
	vu = Magasin.vu,
	famille = Magasin.famille,
	code = Magasin.code,
	coffre = Magasin.coffre,
	direct = Magasin.direct,
	cadeau = Magasin.cadeau,
	option = function(j, cle, valeur)
		local p = Donnees.de(j)
		local regle = type(cle) == "string" and OPTIONS[cle]
		if not p or not regle then
			return
		end
		local v: any = nil
		if regle == "part" then
			v = Gardien.nombre(valeur, 0, 1)
		elseif regle == "oui" then
			v = if type(valeur) == "boolean" then valeur else nil
		elseif cle == "qualite" then
			v = if type(valeur) == "string" and regle[valeur] then valeur else nil
		else
			v = Gardien.nombre(valeur, regle[1], regle[2])
		end
		if v ~= nil then
			p.options[cle] = v
		end
	end,
	creer = Groupes.creer,
	regler = Groupes.regler,
	rejoindre = Groupes.rejoindre,
	pret = Groupes.pret,
	lancer = Groupes.lancer,
	liste = Groupes.liste,
	quitterGroupe = function(j)
		Groupes.quitter(j)
	end,
	monde = function(j) -- son écran a fini de préparer les titans
		local e = Etat.joueurs[j]
		if e then
			e.monde = true
		end
	end,
	essai = function(j)
		if Partie.active then
			Reseau.Groupe:FireClient(j, "erreur", "Une partie est déjà en cours sur ce serveur.")
			return
		end
		Partie.lancer({ mode = "essai", objectif = "entrainement", id = "essai", rang = "C" }, { j })
	end,
	rejouer = function(j)
		if Etat.joueurs[j] and Partie.active and Partie.active.finie then
			Partie.rejouer()
		end
	end,
	suivante = function(j)
		if Etat.joueurs[j] and Partie.active and Partie.active.finie then
			Partie.rejouer(true)
		end
	end,
	retour = function(j)
		if serveurPartie then
			Groupes.rentrer(j)
			return
		end
		Partie.partir(j)
		Reseau.Partie:FireClient(j, "menu")
	end,
}
Reseau.Demande.OnServerEvent:Connect(function(j: Player, nom: any, ...: any)
	if not Gardien.permet(j, "Demande") or type(nom) ~= "string" or not Donnees.de(j) then
		return
	end
	local f = DEMANDES[nom]
	if f then
		f(j, ...)
	end
end)

-- Actions en jeu
local ACTIONS: { [string]: (Etat.Joueur, ...any) -> () } = {
	armer = Combat.armer,
	relacher = Combat.relacher,
	frapper = Combat.frapper,
	mur = Joueurs.mur,
	arme = Joueurs.armer,
	lance = Lances.tirer,
	gaz = Joueurs.gaz,
	liberer = Combat.liberer,
	recharger = Joueurs.recharger,
	ravitailler = Joueurs.ravitailler,
	serum = function(e, regard)
		Serums.demander(e, Gardien.vecteur(regard))
	end,
	finirForme = function(e)
		Serums.vouloirSortir(e)
	end,
	coupForme = Serums.coup,
	garde = Serums.garde,
	pouvoir = Serums.pouvoir,
	direction = Serums.direction,
}
Reseau.Action.OnServerEvent:Connect(function(j: Player, nom: any, ...: any)
	if not Gardien.permet(j, "Action") or type(nom) ~= "string" then
		return
	end
	local e = Etat.joueurs[j]
	local f = ACTIONS[nom]
	if e and f then
		f(e, ...)
	end
end)

-- Câbles : le serveur vérifie, retient, puis prévient les autres joueurs.
Reseau.Cable.OnServerEvent:Connect(function(j: Player, cote: any, quoi: any, point: any, titan: any, os_: any)
	if not Gardien.permet(j, "Cable") then
		return
	end
	local e = Etat.joueurs[j]
	if not e or not e.racine or (cote ~= "G" and cote ~= "D") or (quoi ~= "lance" and quoi ~= "accroche" and quoi ~= "lache") then
		return
	end
	local p: Vector3? = nil
	if quoi ~= "lache" then
		p = Gardien.vecteur(point)
		local limite = if type(titan) == "number" and quoi == "accroche" then 400 else Vol.Portee * 1.3 + 60
		if not p or (quoi == "lance" and (p - e.racine.Position).Magnitude > limite) or (quoi == "accroche" and type(titan) ~= "number" and (p - e.racine.Position).Magnitude > limite) then
			return
		end
	end
	if quoi == "lance" and e.vivant then
		Joueurs.depenser(e, Vol.GazCable)
	end
	local id = if type(titan) == "number" then titan else nil
	local n = if type(os_) == "number" and os_ >= 1 and os_ <= 25 then os_ else nil
	e.cables[cote] = if quoi == "accroche" then { titan = id, debut = os.clock() } else nil :: any
	for autre in Etat.joueurs do
		if autre ~= j then
			Reseau.Cable:FireClient(autre, j.UserId, cote, quoi, p, id, n)
		end
	end
end)

-- Panneau de réglage : dans Studio seulement.
if RunService:IsStudio() then
	Reseau.Reglage.OnServerEvent:Connect(function(j: Player, module: any, cle: any, valeur: any)
		if not Gardien.permet(j, "Reglage") or type(module) ~= "string" or type(cle) ~= "string" or type(valeur) ~= "number" or valeur ~= valeur then
			return
		end
		if module == "Test" then
			-- Zone de test de l'explosion : la lancer devant soi (la valeur est la direction), ou remettre la map à neuf.
			local e = Etat.joueurs[j]
			local r = e and e.racine
			if cle == "explosion" and r and Carte.actuelle then
				local q = r.Position + CFrame.Angles(0, valeur, 0) * Vector3.new(0, 0, -240)
				Explosion.seule(Vector3.new(q.X, Navigation.sol(q.X, q.Z), q.Z))
			elseif cle == "capacite" and e then
				Serums.essayer(e, valeur) -- la capacité qui se forme, à vitesse normale ou au ralenti
			elseif cle == "neuf" then
				Partie.neuve()
			elseif e and Etat.actif(e) and not e.forme then
				Joueurs.essayer(e, cle) -- vider le gaz, casser un carré ou la lame, tout recharger
			end
			return
		end
		local m = Vertige.Config:FindFirstChild(module)
		if m and m:IsA("ModuleScript") then
			-- « Pouvoirs.Jet.duree » descend dans les sous-tables ; seul un nombre existant se change.
			local c = require(m) :: any
			local chemin = string.split(cle, ".")
			for i = 1, #chemin - 1 do
				c = if type(c) == "table" then c[chemin[i]] else nil
			end
			local fin = chemin[#chemin]
			if type(c) == "table" and type(c[fin]) == "number" and not table.isfrozen(c) then
				c[fin] = valeur
			end
		end
	end)
end
print("VERTIGE : serveur prêt" .. (if General.ServeursReserves and not RunService:IsStudio() then "" else " (mode test, parties sur place)"))

Commandes.demarrer()
