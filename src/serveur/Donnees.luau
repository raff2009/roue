--!strict
-- Sauvegarde des joueurs. Une sauvegarde n'est ouverte que par un seul serveur à la fois,
-- pour ne jamais perdre ni doubler un objet.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Vertige = game:GetService("ReplicatedStorage").Vertige
local General = require(Vertige.Config.General)
local Butin = require(Vertige.Config.Butin)
local Formes = require(Vertige.Config.Formes)
local Progression = require(Vertige.Commun.Progression)
local Reseau = require(Vertige.Commun.Reseau)

local Donnees = {}
export type Profil = {
	version: number, or_: number, cristaux: number, xp: number, niveau: number,
	objets: { [string]: boolean }, equipe: { [string]: string },
	serums: { [string]: boolean }, serum: string?, pitie: number,
	scenes: { [string]: boolean }, options: { [string]: any }, stats: { [string]: number },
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
		version = 1, or_ = 0, cristaux = 0, xp = 0, niveau = 1,
		objets = { lames_fer = true, cape_suie = true }, equipe = { lames = "lames_fer", cape = "cape_suie" },
		serums = {}, serum = nil, pitie = 0, scenes = {},
		options = { volume = 0.8, musique = 0.6, sensibilite = 1, flashs = false, secousses = true, inclinaison = true, ralentis = true, inverser = false, qualiteAuto = true, qualite = "haute" },
		stats = { titans = 0, missions = 0, raids = 0, plusGrosCoup = 0 },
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
		elseif type(valeur) == "table" and (cle == "options" or cle == "stats") then
			for k, v in valeur do
				if type(p[cle][k]) ~= type(v) then
					p[cle][k] = v
				end
			end
		end
	end
	for id in p.objets do
		if not Butin.Objets[id] then
			p.objets[id] = nil
		end
	end
	for type_, id in p.equipe do
		if not p.objets[id] then
			p.equipe[type_] = nil
		end
	end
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
				serums[id] = true
			end
		end
	end
	Reseau.Profil:FireClient(j, {
		or_ = p.or_, cristaux = p.cristaux, xp = p.xp, niveau = p.niveau, demande = Progression.demande(p.niveau),
		objets = p.objets, equipe = p.equipe, serums = serums, serum = p.serum, scenes = p.scenes,
		options = p.options, stats = p.stats, pitie = p.pitie, memoire = memoire,
	})
	j:SetAttribute("Niveau", p.niveau)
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

function Donnees.sauver(j: Player, fermer: boolean?): boolean
	local p = profils[j]
	if not p then
		return false
	end
	if not ouverts[j] or not magasin then
		return true
	end
	for essai = 1, 3 do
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
