--!strict
-- Commandes de test, seulement dans Roblox Studio : elles n'existent pas dans le jeu publié.
-- Lance une partie, ouvre le tchat (touche /) et écris par exemple :
--   /titan rapide          un titan rapide devant toi
--   /titan deviant grand 3 trois grands déviants
--   /titan normal petit 1 ventru sourire long   corps, visage et coiffure choisis
--   /serum colossal        force un sérum et montre la mallette
--   /gagner                termine la mission, gagnée
--   /riche                 100 000 pièces et 100 000 cristaux pour essayer la boutique
--   /famille ackerman      donne une famille
--   /simuler               un million de missions tirées par rang
--   /aide                  la liste des commandes
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")
local Players = game:GetService("Players")
local Vertige = game:GetService("ReplicatedStorage").Vertige
local CE = require(Vertige.Config.Ennemis)
local Familles = require(Vertige.Config.Familles)
local Maths = require(Vertige.Commun.Maths)
local Reseau = require(Vertige.Commun.Reseau)
local Etat = require(script.Parent.Etat)
local Navigation = require(script.Parent.Navigation)
local Placement = require(script.Parent.Placement)
local Partie = require(script.Parent.Partie)
local Donnees = require(script.Parent.Donnees)
local Gains = require(script.Parent.Gains)
local Journal = require(script.Parent.Journal)
local Recompenses = require(script.Parent.Recompenses)
local Tirage = require(script.Parent.Tirage)
local Commandes = {}
local h = Maths.hasard(os.time() % 7919)

Commandes.liste = {} :: { [string]: { aide: string, faire: (Player, { string }) -> string } }

-- Retrouve un mot dans une liste, sans tenir compte des accents ni des majuscules.
local function simple(s: string): string
	local r = string.lower(s)
	for a, b in { ["é"] = "e", ["è"] = "e", ["ê"] = "e", ["à"] = "a", ["â"] = "a", ["î"] = "i", ["ï"] = "i", ["ô"] = "o", ["ç"] = "c", ["É"] = "e" } :: { [string]: string } do
		r = string.gsub(r, a, b)
	end
	return r
end
Commandes.simple = simple
local function mot(mots: { string }, liste: { string }): string?
	for _, m in mots do
		for _, x in liste do
			if simple(m) == simple(x) then
				return x
			end
		end
	end
	return nil
end

Commandes.liste.titan = {
	aide = "/titan type taille nombre — types : normal, rapide, quatre, deviant — tailles : petit, moyen, grand",
	faire = function(j: Player, mots: { string }): string
		local e = Etat.joueurs[j]
		if not Partie.active or not e or not e.racine then
			return "Lance d'abord une partie (l'entraînement suffit)."
		end
		local type_ = mot(mots, CE.OrdreTypes) or "normal"
		local taille = mot(mots, { "petit", "moyen", "grand" })
		local n = 1
		for _, m in mots do
			local x = tonumber(m)
			if x then
				n = math.clamp(math.floor(x), 1, 20)
			end
		end
		local rang = Partie.active.reglages.rang
		local r = e.racine
		local devant = r.Position + Maths.unite(Maths.plat(r.CFrame.LookVector), Vector3.new(0, 0, -1)) * 110
		for i = 1, n do
			local a = i * 2.4
			local p = Navigation.pointLibre(devant + Vector3.new(math.cos(a), 0, math.sin(a)) * 18 * math.sqrt(i - 1), if taille == "petit" or type_ == "quatre" then 1 else 2)
			local t = Placement.un(type_, CE.Rangs[rang] or CE.Essai, p, Partie.active.apparences, taille, mot(mots, CE.Corps), mot(mots, CE.Visages), mot(mots, CE.Coiffures))
			t.lacet = Maths.tirer(h, -math.pi, math.pi)
			Partie.compter(1)
		end
		return `{n} titan(s) « {type_} » en place.`
	end,
}
-- Force un sérum et montre la scène de la mallette, comme à la fin d'une mission.
Commandes.liste.serum = {
	aide = "/serum titan — force un sérum et montre la mallette (assaillant, feminin, cuirasse, colossal, bestial, marteau)",
	faire = function(j: Player, mots: { string }): string
		local dispo = Tirage.serums()
		local id = mot(mots, dispo) or dispo[1]
		local p = Donnees.de(j)
		if not id or not p then
			return "Aucun modèle de sérum dans le jeu."
		end
		local lot = Gains.serum(p, id)
		Journal.noter(j, id, "test", { id = "test", rang = "test" }, "commande")
		task.spawn(Donnees.sauver, j, false, 6)
		Donnees.envoyer(j)
		Reseau.Magasin:FireClient(j, "serum", lot)
		return `Sérum « {id} » donné. Tu en as {lot.nombre}.`
	end,
}
-- Le prochain tirage réussi de ce joueur donnera ce sérum : pour voir le vrai écran de fin de mission.
Commandes.liste.prochain = {
	aide = "/prochain titan — ta prochaine mission réussie donnera ce sérum",
	faire = function(j: Player, mots: { string }): string
		local id = mot(mots, Tirage.serums()) or Tirage.serums()[1]
		Recompenses.force[j] = id
		return `Ta prochaine mission réussie donnera le sérum « {id} ».`
	end,
}
-- Un million de missions tirées pour chaque rang.
Commandes.liste.simuler = {
	aide = "/simuler — tire 1 000 000 de missions par rang et compte les sérums (une minute environ)",
	faire = function(j: Player): string
		task.spawn(function()
			local alea, dispo = Random.new(), Tirage.serums()
			for _, rang in { "C", "B", "A" } do
				local n, par = Tirage.simuler(rang, 1000000, alea, dispo)
				local l = {}
				for _, id in dispo do
					table.insert(l, `{id} {par[id]}`)
				end
				local r = `Rang {rang} : {n} sérums sur 1 000 000 de missions ({table.concat(l, ", ")})`
				print("VERTIGE : " .. r)
				Reseau.Partie:FireClient(j, "test", r)
			end
		end)
		return "Simulation lancée, regarde la fenêtre Sortie."
	end,
}
-- De quoi essayer la boutique et les coffres.
Commandes.liste.riche = {
	aide = "/riche — 100 000 pièces et 100 000 cristaux, pour essayer la boutique et les coffres",
	faire = function(j: Player): string
		local p = Donnees.de(j)
		if p then
			p.or_ += 100000
			p.cristaux += 100000
			Donnees.envoyer(j)
		end
		return "Te voilà riche."
	end,
}
Commandes.liste.famille = {
	aide = "/famille nom — donne une famille (ackerman, valmorg, eisenhart, rochefer, halvard, tessier, kestrel, brandt, lorme, dubosc)",
	faire = function(j: Player, mots: { string }): string
		local p = Donnees.de(j)
		local id = mot(mots, Familles.Ordre) or Familles.Ordre[1]
		if p then
			local lot = Gains.famille(p, id)
			p.famille = id
			Donnees.envoyer(j)
			Reseau.Magasin:FireClient(j, "gain", { lot })
		end
		return `Famille « {Familles.Liste[id].nom} » donnée.`
	end,
}
-- Termine la mission tout de suite, gagnée.
Commandes.liste.gagner = {
	aide = "/gagner — termine la mission en cours, gagnée",
	faire = function(j: Player): string
		if not Partie.active or Partie.active.reglages.mode == "essai" then
			return "Lance d'abord une mission."
		end
		local e = Etat.joueurs[j]
		if e then
			e.actif = 1e6
		end
		Partie.terminer(true, "Commande de test")
		return "Mission gagnée."
	end,
}
-- De quoi tout essayer dans la boutique.
Commandes.liste.riche = {
	aide = "/riche — 50 000 or et 5 000 cristaux pour essayer la boutique",
	faire = function(j: Player): string
		local p = Donnees.de(j)
		if p then
			p.or_ += 50000
			p.cristaux += 5000
			Donnees.envoyer(j)
		end
		return "Or et cristaux ajoutés."
	end,
}
Commandes.liste.xp = {
	aide = "/xp nombre — ajoute de l'XP, pour essayer les niveaux et le pass",
	faire = function(j: Player, mots: { string }): string
		local p = Donnees.de(j)
		local n = math.clamp(tonumber(mots[1]) or 1000, 1, 100000)
		if p then
			Gains.xp(p, math.floor(n))
			Donnees.envoyer(j)
		end
		return `{n} XP ajoutés.`
	end,
}
Commandes.liste.aide = {
	aide = "/aide — cette liste",
	faire = function(): string
		local l = {}
		for _, c in Commandes.liste do
			table.insert(l, c.aide)
		end
		table.sort(l)
		return table.concat(l, "\n")
	end,
}

-- Exécute une ligne, par exemple « /titan rapide grand ».
function Commandes.executer(j: Player, ligne: string): string?
	if not RunService:IsStudio() then
		return nil
	end
	local mots = string.split((string.gsub(ligne, "%s+", " ")), " ")
	local nom = simple((string.gsub(table.remove(mots, 1) or "", "^/", "")))
	local c = Commandes.liste[nom]
	return if c then c.faire(j, mots) else nil
end

function Commandes.demarrer()
	if not RunService:IsStudio() then
		return
	end
	for nom in Commandes.liste do
		local c = Instance.new("TextChatCommand")
		c.Name = "Vertige_" .. nom
		c.PrimaryAlias = "/" .. nom
		c.Parent = TextChatService
		c.Triggered:Connect(function(source: TextSource, texte: string)
			local j = Players:GetPlayerByUserId(source.UserId)
			local r = j and Commandes.executer(j, texte)
			if j and r then
				print("VERTIGE : " .. r)
				Reseau.Partie:FireClient(j, "test", r)
			end
		end)
	end
end

return Commandes
