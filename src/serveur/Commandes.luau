--!strict
-- Commandes de test, seulement dans Roblox Studio : elles n'existent pas dans le jeu publié.
-- Lance une partie, ouvre le tchat (touche /) et écris par exemple :
--   /titan rapide          un titan rapide devant toi
--   /titan deviant grand 3 trois grands déviants
--   /titan normal petit 1 ventru sourire long   corps, visage et coiffure choisis
--   /aide                  la liste des commandes
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")
local Players = game:GetService("Players")
local Vertige = game:GetService("ReplicatedStorage").Vertige
local CE = require(Vertige.Config.Ennemis)
local Maths = require(Vertige.Commun.Maths)
local Reseau = require(Vertige.Commun.Reseau)
local Etat = require(script.Parent.Etat)
local Navigation = require(script.Parent.Navigation)
local Placement = require(script.Parent.Placement)
local Partie = require(script.Parent.Partie)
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
