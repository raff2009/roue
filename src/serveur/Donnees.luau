--!strict
-- Sauvegarde des joueurs. Une sauvegarde n'est ouverte que par un seul serveur à la fois,
-- pour ne jamais perdre ni doubler un objet.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Vertige = game:GetService("ReplicatedStorage").Vertige
local General = require(Vertige.Config.General)
local Butin = require(Vertige.Config.Boutique)
local Familles = require(Vertige.Config.Familles)
local Formes = require(Vertige.Config.Formes)
local Capacites = require(Vertige.Commun.Capacites)
local Progression = require(Vertige.Commun.Progression)
local Reseau = require(Vertige.Commun.Reseau)
local Missions = require(Vertige.Config.Missions)
local Recompenses = require(Vertige.Config.Recompenses)
local Pass = require(script.Parent.Pass)
local Quetes = require(script.Parent.Quetes)

local Donnees = {}
export type Profil = {
	version: number, or_: number, cristaux: number, xp: number, niveau: number,
	objets: { [string]: boolean }, equipe: { [string]: string },
	serums: { [string]: number }, serum: string?, pitie: number, -- sérums : combien de chaque
	scenes: { [string]: boolean }, options: { [string]: any }, stats: { [string]: number },
	potions: { [string]: number }, actives: { [string]: number }, -- potions en réserve, et secondes restantes des potions bues
	pass: { saison: number, xp: number, gratuits: { [string]: boolean }, premiums: { [string]: boolean } }, premiums: { [string]: boolean }, -- pass, et saisons Premium achetées
	quetes: { jour: number, semaine: number, progres: { [string]: number }, prises: { [string]: boolean } },
	achats: { string }, recues: { string }, nouveaux: { [string]: boolean }, -- achats en Robux et missions déjà donnés, objets pas encore regardés
	familles: { [string]: boolean }, famille: string?, -- familles gagnées, et celle qui est active
	codes: { [string]: boolean }, essais: { jour: number, n: number }, -- codes déjà utilisés, et codes faux du jour
	capacites: { [string]: string }, -- les trois capacités choisies pour chaque titan (voir Commun/Capacites)
	rangs: { [string]: string }, -- meilleur rang réussi sur chaque map et chaque raid
	cadeau: { jour: number, rang: number }, -- jour du dernier cadeau gratuit, et son numéro
	jour: number, sansSerum: number, -- jour de la dernière première victoire, missions B et A sans sérum
}

local profils: { [Player]: Profil } = {}
local ouverts: { [Player]: boolean } = {}
local magasin: DataStore? = nil
local memoire = false
do
	local ok, r = pcall(function()
		return DataStoreService:GetDataStore(General.CleSauvegarde)
	end)
	if ok then
		magasin = r
	end
end
local ICI = if game.JobId ~= "" then game.JobId else "studio"

local function neuf(): Profil
	return {
		version = 2, or_ = 0, cristaux = 0, xp = 0, niveau = 1,
		objets = { lames_fer = true }, equipe = { lames = "lames_fer" },
		serums = {}, serum = nil, pitie = 0, scenes = {},
		options = { volume = 0.8, musique = 0.7, sonDecor = 1, sonEquipement = 1, sonTitans = 1, sonInterface = 1, sousTitres = false, sensibilite = 1, flashs = false, secousses = true, inclinaison = true, ralentis = true, inverser = false, qualiteAuto = true, qualite = "haute" },
		stats = { titans = 0, missions = 0, missionsB = 0, missionsA = 0, raids = 0, plusGrosCoup = 0 },
		potions = {}, actives = { xp = 0, or_ = 0 }, pass = { saison = 0, xp = 0, gratuits = {}, premiums = {} }, premiums = {},
		quetes = { jour = 0, semaine = 0, progres = {}, prises = {} }, achats = {}, recues = {}, nouveaux = {}, familles = {}, famille = nil, capacites = {}, codes = {}, cadeau = { jour = 0, rang = 0 }, essais = { jour = 0, n = 0 }, rangs = {}, jour = 0, sansSerum = 0,
	}
end

-- Complète une vieille sauvegarde avec les nouveaux champs, et enlève ce qui n'existe plus.
local function reparer(p: any): Profil
	local base: any = neuf()
	if type(p) ~= "table" then
		return base
	end
	for cle, valeur in base do
		if type(p[cle]) ~= type(valeur) then
			p[cle] = valeur
		elseif type(valeur) == "table" and (cle == "options" or cle == "stats" or cle == "actives" or cle == "pass" or cle == "quetes" or cle == "essais" or cle == "cadeau") then
			for k, v in valeur do
				if type(p[cle][k]) ~= type(v) then
					p[cle][k] = v
				end
			end
		end
	end
	-- Avant, un sérum était « oui » ou « non ». Maintenant on compte combien on en a.
	for id, n in p.serums do
		p.serums[id] = if n == true then 1 elseif type(n) == "number" and n >= 1 then n else nil
	end
	p.version = 2
	for id in p.objets do
		if not Butin.Objets[id] then
			p.objets[id] = nil
		end
	end
	for id in p.potions do
		if not Butin.Objets[id] then
			p.potions[id] = nil
		end
	end
	local portes: { [string]: string } = table.clone(p.equipe)
	for type_, id in portes do
		if not p.objets[id] then
			p.equipe[type_] = nil
		elseif Butin.place(id) ~= type_ then
			-- Ce skin se range ailleurs maintenant (par exemple réservé à un seul titan) : il reste équipé.
			p.equipe[type_] = nil
			p.equipe[Butin.place(id)] = p.equipe[Butin.place(id)] or id
		end
	end
	-- Un titan retiré du jeu : son sérum disparaît de la sauvegarde, sans erreur.
	for id in p.serums do
		if not Formes.Formes[id] then
			p.serums[id] = nil
		end
	end
	for id, choix in table.clone(p.capacites) do
		if not Capacites.valide(id, choix) then
			p.capacites[id] = nil
		end
	end
	for id in p.familles do
		if not Familles.Liste[id] then
			p.familles[id] = nil
		end
	end
	if type(p.famille) ~= "string" or not p.familles[p.famille] then
		p.famille = nil
	end
	for id in p.nouveaux do
		local serum, famille = string.match(id, "^serum_(.+)$"), string.match(id, "^famille_(.+)$")
		if not Butin.Objets[id] and not (serum and Formes.Formes[serum]) and not (famille and Familles.Liste[famille]) then
			p.nouveaux[id] = nil
		end
	end
	if not p.objets.lames_fer then
		p.objets.lames_fer = true
	end
	p.equipe.lames = p.equipe.lames or "lames_fer"
	if p.serum and not p.serums[p.serum] then
		p.serum = nil
	end
	return p
end

local function cle(j: Player): string
	return "j_" .. j.UserId
end

function Donnees.de(j: Player): Profil?
	return profils[j]
end

function Donnees.serumsLibres(): boolean
	return RunService:IsStudio() and General.SerumsLibresDansStudio
end

-- Le rang A s'ouvre après assez de missions de rang B.
function Donnees.rangA(p: Profil): boolean
	return p.stats.missionsB >= Recompenses.RangA or RunService:IsStudio() and Recompenses.RangALibreDansStudio
end

-- Une map peut demander un niveau (voir Config/Missions).
function Donnees.mapOuverte(p: Profil, id: string): boolean
	return p.niveau >= (Missions.Deblocage[id] or 1) or RunService:IsStudio() and Missions.MapsLibresDansStudio
end

-- Envoie au joueur ce qu'il a besoin d'afficher.
function Donnees.envoyer(j: Player)
	local p = profils[j]
	if not p then
		return
	end
	local serums = table.clone(p.serums)
	if Donnees.serumsLibres() then
		for id, f in Formes.Formes do
			if f.modele then
				serums[id] = serums[id] or 0 -- prêté : il n'est pas vraiment à lui
			end
		end
	end
	Pass.actuel(p)
	Quetes.actuelles(p)
	Reseau.Profil:FireClient(j, {
		or_ = p.or_, cristaux = p.cristaux, xp = p.xp, niveau = p.niveau, demande = Progression.demande(p.niveau),
		objets = p.objets, equipe = p.equipe, serums = serums, serum = p.serum, scenes = p.scenes,
		options = p.options, stats = p.stats, pitie = p.pitie, memoire = memoire,
		potions = p.potions, actives = p.actives, pass = p.pass, premiums = p.premiums, quetes = p.quetes, nouveaux = p.nouveaux,
		familles = p.familles, famille = p.famille, capacites = p.capacites, rangs = p.rangs, cadeau = p.cadeau, sansCoffre = j:GetAttribute("SansCoffre") == true,
		premiereFaite = p.jour >= math.floor(os.time() / 86400), rangA = Donnees.rangA(p), mapsLibres = RunService:IsStudio() and Missions.MapsLibresDansStudio,
	})
	j:SetAttribute("Niveau", p.niveau)
	-- Tout le monde voit le skin de titan équipé, au moment de la transformation.
	for id in Formes.Formes do
		j:SetAttribute("Skin_" .. id, Butin.skinTitan(p.equipe, id))
	end
	-- Et ses lames, son équipement et son sac (voir client/Parures).
	for _, s in { "lames", "equipement", "sac" } do
		j:SetAttribute("Skin_" .. s, p.equipe["skin_" .. s])
	end
end

function Donnees.charger(j: Player): Profil?
	local resultat: any = nil
	local bloque = false
	if magasin and not memoire then
		for essai = 1, 6 do
			bloque = false
			local ok, erreur = pcall(function()
				(magasin :: DataStore):UpdateAsync(cle(j), function(ancien: any)
					ancien = ancien or { profil = neuf() }
					local s = ancien.session
					if s and s.serveur ~= ICI and os.time() - s.temps < General.BailSession then
						bloque = true
						return nil
					end
					ancien.session = { serveur = ICI, temps = os.time() }
					resultat = ancien.profil
					return ancien
				end)
			end)
			if ok and not bloque then
				break
			end
			resultat = nil
			if not ok and RunService:IsStudio() then
				warn("VERTIGE : la sauvegarde est coupée dans Studio. Active-la dans File > Experience Settings > Security > Enable Studio Access to API Services. (" .. tostring(erreur) .. ")")
				memoire = true
				break
			end
			if not j:IsDescendantOf(Players) then
				return nil
			end
			task.wait(2 + essai * 2)
		end
	end
	if resultat == nil and magasin and not memoire then
		j:Kick("Ta sauvegarde est encore ouverte sur un autre serveur. Reviens dans une minute, rien n'est perdu.")
		return nil
	end
	if not j:IsDescendantOf(Players) then
		return nil
	end
	local p = reparer(resultat)
	profils[j] = p
	ouverts[j] = magasin ~= nil and not memoire
	return p
end

-- La sauvegarde de ce joueur est-elle vraiment ouverte ? (dans Studio sans accès aux sauvegardes, non)
function Donnees.ouverte(j: Player): boolean
	return ouverts[j] == true
end

function Donnees.sauver(j: Player, fermer: boolean?, essais: number?): boolean
	local p = profils[j]
	if not p then
		return false
	end
	if not ouverts[j] or not magasin then
		return true
	end
	for essai = 1, essais or 3 do
		local perdu = false
		local ok = pcall(function()
			(magasin :: DataStore):UpdateAsync(cle(j), function(ancien: any)
				local s = ancien and ancien.session
				if s and s.serveur ~= ICI then
					perdu = true
					return nil -- un autre serveur a repris la main : on n'écrase rien
				end
				return { profil = p, session = if fermer then nil else { serveur = ICI, temps = os.time() } }
			end)
		end)
		if ok then
			if perdu then
				ouverts[j] = false
			end
			return not perdu
		end
		task.wait(essai)
	end
	return false
end

function Donnees.fermer(j: Player)
	Donnees.sauver(j, true)
	profils[j] = nil
	ouverts[j] = nil
end

function Donnees.demarrer()
	task.spawn(function()
		while true do
			task.wait(General.SauvegardeToutes)
			for j in profils do
				task.spawn(Donnees.sauver, j)
			end
		end
	end)
	game:BindToClose(function()
		local reste = 0
		for j in table.clone(profils) do
			reste += 1
			task.spawn(function()
				Donnees.sauver(j, true)
				reste -= 1
			end)
		end
		local debut = os.clock()
		while reste > 0 and os.clock() - debut < 25 do
			task.wait(0.1)
		end
	end)
end

return Donnees
