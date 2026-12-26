--!strict
-- Les groupes : créer, rejoindre avec un code ou depuis la liste, se dire prêt, lancer.
-- Sur Roblox, chaque partie a son propre serveur. Dans Studio, elle se joue sur place.
local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local Vertige = game:GetService("ReplicatedStorage").Vertige
local General = require(Vertige.Config.General)
local Reseau = require(Vertige.Commun.Reseau)
local Missions = require(Vertige.Config.Missions)
local Recompenses = require(Vertige.Config.Recompenses)
local Donnees = require(script.Parent.Donnees)
local Partie = require(script.Parent.Partie)
local Groupes = {}

type Groupe = { code: string, chef: Player, membres: { Player }, prets: { [Player]: boolean }, reglages: any, ouvert: boolean, max: number, parti: boolean }
local parCode: { [string]: Groupe } = {}
local parJoueur: { [Player]: Groupe } = {}
local LETTRES = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
local alea = Random.new()

local function enLigne(): boolean
	return General.ServeursReserves and not RunService:IsStudio() and game.PlaceId ~= 0
end

local carnet: MemoryStoreSortedMap? = nil -- groupes ouverts de tous les serveurs
local parties: MemoryStoreHashMap? = nil -- réglages des parties lancées
if enLigne() then
	pcall(function()
		carnet = MemoryStoreService:GetSortedMap("Vertige_Groupes")
		parties = MemoryStoreService:GetHashMap("Vertige_Parties")
	end)
end

local function fiche(g: Groupe): any
	local membres = {}
	for _, j in g.membres do
		table.insert(membres, { nom = j.DisplayName, id = j.UserId, pret = g.prets[j] == true, chef = j == g.chef, niveau = j:GetAttribute("Niveau") or 1 })
	end
	return { code = g.code, membres = membres, reglages = g.reglages, ouvert = g.ouvert, max = g.max, chef = g.chef.UserId }
end

local function publier(g: Groupe)
	local c = carnet
	if not c then
		return
	end
	task.spawn(function()
		pcall(function()
			if g.parti or #g.membres == 0 then
				c:RemoveAsync(g.code)
			else
				c:SetAsync(g.code, { code = g.code, job = game.JobId, nom = g.chef.DisplayName, n = #g.membres, max = g.max, reglages = g.reglages, ouvert = g.ouvert }, 120, os.time())
			end
		end)
	end)
end

local function prevenir(g: Groupe)
	local f = fiche(g)
	for _, j in g.membres do
		Reseau.Groupe:FireClient(j, "groupe", f)
	end
	publier(g)
end

local function erreur(j: Player, texte: string)
	Reseau.Groupe:FireClient(j, "erreur", texte)
end

-- Le rang A et certaines maps se méritent : chaque soldat du groupe doit les avoir débloqués.
-- Renvoie celui à qui il manque quelque chose, et la phrase à afficher.
local function pasPret(liste: { Player }, r: any): (Player?, string)
	if r.mode == "mission" then
		for _, j in liste do
			local p = Donnees.de(j)
			if not p or r.rang == "A" and not Donnees.rangA(p) then
				return j, `Réussis {Recompenses.RangA} missions de rang B pour débloquer le rang A.|{j.DisplayName} n'a pas encore débloqué le rang A.`
			elseif not Donnees.mapOuverte(p, r.id) then
				return j, `Atteins le niveau {Missions.Deblocage[r.id]} pour débloquer cette map.|{j.DisplayName} n'a pas encore débloqué cette map.`
			end
		end
	end
	return nil, ""
end
local function refuser(j: Player, qui: Player, pourquoi: string)
	erreur(j, string.split(pourquoi, "|")[if j == qui then 1 else 2])
end

local function maximum(r: any): number
	return if r.mode == "raid" then General.JoueursRaid else General.JoueursMission
end

function Groupes.quitter(j: Player, muet: boolean?)
	local g = parJoueur[j]
	if not g then
		return
	end
	parJoueur[j] = nil
	g.prets[j] = nil
	local i = table.find(g.membres, j)
	if i then
		table.remove(g.membres, i)
	end
	if not muet then
		Reseau.Groupe:FireClient(j, "aucun")
	end
	if #g.membres == 0 then
		parCode[g.code] = nil
		publier(g)
		return
	end
	if g.chef == j then
		g.chef = g.membres[1]
	end
	prevenir(g)
end

function Groupes.creer(j: Player, reglages: any, ouvert: any)
	local r = Partie.verifier(reglages)
	if not r then
		return
	end
	local qui, pourquoi = pasPret({ j }, r)
	if qui then
		refuser(j, qui, pourquoi)
		return
	end
	Groupes.quitter(j, true)
	local code
	repeat
		code = ""
		for _ = 1, 5 do
			local k = alea:NextInteger(1, #LETTRES)
			code ..= string.sub(LETTRES, k, k)
		end
	until not parCode[code]
	local g: Groupe = { code = code, chef = j, membres = { j }, prets = { [j] = true }, reglages = r, ouvert = ouvert ~= false, max = maximum(r), parti = false }
	parCode[code] = g
	parJoueur[j] = g
	prevenir(g)
end

function Groupes.rejoindre(j: Player, code: any)
	if type(code) ~= "string" or #code > 12 then
		return
	end
	local c = string.gsub(string.upper(code), "%s", "")
	local g = parCode[c]
	if g then
		local qui, pourquoi = pasPret({ j }, g.reglages)
		if g.parti then
			erreur(j, "Ce groupe est déjà parti.")
		elseif #g.membres >= g.max then
			erreur(j, "Ce groupe est complet.")
		elseif qui then
			refuser(j, qui, pourquoi)
		elseif parJoueur[j] ~= g then
			Groupes.quitter(j, true)
			parJoueur[j] = g
			table.insert(g.membres, j)
			prevenir(g)
		end
		return
	end
	-- Le groupe est peut-être sur un autre serveur : on y envoie le joueur.
	local carte = carnet
	if carte then
		local ok, f = pcall(function()
			return (carte:GetAsync(c))
		end)
		if ok and type(f) == "table" and f.job ~= game.JobId then
			if f.n >= f.max then
				erreur(j, "Ce groupe est complet.")
				return
			end
			erreur(j, "Groupe trouvé, on t'y emmène…")
			local o = Instance.new("TeleportOptions")
			o.ServerInstanceId = f.job
			o:SetTeleportData({ groupe = c })
			local parti = pcall(function()
				TeleportService:TeleportAsync(game.PlaceId, { j }, o)
			end)
			if not parti then
				erreur(j, "Impossible de rejoindre ce serveur. Réessaie.")
			end
			return
		end
	end
	erreur(j, "Aucun groupe avec ce code.")
end

function Groupes.pret(j: Player, v: any)
	local g = parJoueur[j]
	if g and not g.parti then
		g.prets[j] = v == true or g.chef == j
		prevenir(g)
	end
end

function Groupes.regler(j: Player, reglages: any, ouvert: any)
	local g = parJoueur[j]
	if not g or g.chef ~= j or g.parti then
		return
	end
	local r = Partie.verifier(reglages)
	if r then
		local qui, pourquoi = pasPret(g.membres, r)
		if qui then
			refuser(j, qui, pourquoi)
			r = nil
		end
	end
	if r and #g.membres <= maximum(r) then
		g.reglages = r
		g.max = maximum(r)
		for m in g.prets do
			g.prets[m] = m == g.chef
		end
	end
	if type(ouvert) == "boolean" then
		g.ouvert = ouvert
	end
	prevenir(g)
end

local function envoyer(g: Groupe): boolean
	local p = parties
	if not p then
		return false
	end
	local id = HttpService:GenerateGUID(false)
	local ok = pcall(function()
		(p :: MemoryStoreHashMap):SetAsync(id, { reglages = g.reglages, n = #g.membres }, 1800)
	end)
	if not ok then
		return false
	end
	local o = Instance.new("TeleportOptions")
	o.ReservedServerId = id -- un numéro neuf ouvre un serveur neuf
	o:SetTeleportData({ partie = id })
	for essai = 1, 3 do
		local parti = pcall(function()
			TeleportService:TeleportAsync(game.PlaceId, g.membres, o)
		end)
		if parti then
			return true
		end
		task.wait(essai * 1.5)
	end
	return false
end

function Groupes.lancer(j: Player)
	local g = parJoueur[j]
	if not g or g.chef ~= j or g.parti then
		return
	end
	for _, m in g.membres do
		if m ~= j and not g.prets[m] then
			erreur(j, "Tout le monde n'est pas prêt.")
			return
		end
	end
	local qui, pourquoi = pasPret(g.membres, g.reglages)
	if qui then
		refuser(j, qui, pourquoi)
		return
	end
	g.parti = true
	publier(g)
	for _, m in g.membres do
		Reseau.Groupe:FireClient(m, "depart", g.reglages, Partie.mapDe(g.reglages))
	end
	if enLigne() and envoyer(g) then
		-- Si personne n'est parti au bout d'un moment, on rend la main au groupe.
		task.delay(30, function()
			if #g.membres > 0 and parCode[g.code] == g then
				g.parti = false
				for _, m in g.membres do
					erreur(m, "Le départ a échoué. Réessaie.")
				end
				prevenir(g)
			end
		end)
		return
	end
	if Partie.active then
		g.parti = false
		for _, m in g.membres do
			erreur(m, "Une partie est déjà en cours sur ce serveur.")
		end
		prevenir(g)
		return
	end
	local joueurs = table.clone(g.membres)
	Partie.lancer(g.reglages, joueurs)
	-- Le groupe reste formé pour la partie suivante.
	g.parti = false
end

local cache: { any } = {}
local cacheT = -100
function Groupes.liste(j: Player)
	local r = {}
	for _, g in parCode do
		if g.ouvert and not g.parti then
			table.insert(r, { code = g.code, nom = g.chef.DisplayName, n = #g.membres, max = g.max, reglages = g.reglages })
		end
	end
	local c = carnet
	if c then
		if os.clock() - cacheT > 6 then
			cacheT = os.clock()
			pcall(function()
				cache = {}
				for _, x in c:GetRangeAsync(Enum.SortDirection.Descending, 30) do
					local f = x.value
					if f.ouvert and f.job ~= game.JobId and f.n < f.max then
						table.insert(cache, { code = f.code, nom = f.nom, n = f.n, max = f.max, reglages = f.reglages })
					end
				end
			end)
		end
		for _, f in cache do
			table.insert(r, f)
		end
	end
	Reseau.Groupe:FireClient(j, "liste", r)
end

-- Réglages d'une partie lancée depuis un autre serveur.
function Groupes.partieDemandee(id: any): any?
	local p = parties
	if type(id) ~= "string" or not p then
		return nil
	end
	for essai = 1, 4 do
		local ok, r = pcall(function()
			return (p :: MemoryStoreHashMap):GetAsync(id)
		end)
		if ok and r then
			return r
		end
		task.wait(essai)
	end
	return nil
end

function Groupes.rentrer(j: Player)
	local o = Instance.new("TeleportOptions")
	o.ForcePublicServer = true
	for essai = 1, 3 do
		if pcall(function()
			TeleportService:TeleportAsync(game.PlaceId, { j }, o)
		end) then
			return
		end
		task.wait(essai * 2)
	end
end

function Groupes.demarrer()
	Players.PlayerRemoving:Connect(function(j)
		Groupes.quitter(j, true)
	end)
	if carnet then
		task.spawn(function()
			while true do
				task.wait(50)
				for _, g in parCode do
					publier(g)
				end
			end
		end)
	end
end

return Groupes
