--!strict
-- LES CODES. Ce fichier reste sur le serveur : aucun joueur ne peut le lire, même en trichant.
--
-- POUR AJOUTER UN CODE : copie une ligne, change les 6 chiffres et la récompense. Garde les guillemets autour du code.
--   pieces, cristaux, xp : combien en donner (facultatifs)
--   objet  : une potion ou un skin, par son nom de code (voir Config/Boutique et Config/Skins)
--   famille : une famille, par son nom de code (voir Config/Familles)
--   fin    : (facultatif) dernier jour où il marche, { année, mois, jour }, heure de Londres. Sans date, il marche toujours
-- Un code ne marche qu'une fois par joueur. Un code retiré d'ici ne marche plus pour personne.
-- N'écris jamais de sérum ici : les sérums se gagnent seulement en jouant.
local CODES: { [string]: any } = {
	["202700"] = { pieces = 500, cristaux = 20, fin = { 2027, 12, 31 } }, -- le code de bienvenue : change-le avant de publier
	["151515"] = { objet = "potion_xp_15", fin = { 2027, 12, 31 } }, -- une potion d'expérience
	["606060"] = { pieces = 1000, fin = { 2026, 12, 1 } }, -- un exemple de code déjà fini : il répond « expiré »
}
local ESSAIS = 5 -- codes faux permis avant la pause
local PAUSE = 300 -- secondes de pause ensuite
local PAR_JOUR = 20 -- codes faux permis par jour, tous serveurs confondus

-------------------------------------------------------------- Ne rien changer en dessous
local Vertige = game:GetService("ReplicatedStorage").Vertige
local Boutique = require(Vertige.Config.Boutique)
local Familles = require(Vertige.Config.Familles)
local Gains = require(script.Parent.Gains)
local Codes = {}

for code, c in CODES do
	if not string.match(code, "^%d%d%d%d%d%d$") then
		warn(`VERTIGE : le code « {code} » n'a pas 6 chiffres, il ne marchera pas (serveur/Codes).`)
	end
	if c.objet and not Boutique.Objets[c.objet] or c.famille and not Familles.Liste[c.famille] then
		warn(`VERTIGE : le code « {code} » donne une chose qui n'existe pas (serveur/Codes).`)
	end
end

local faux: { [Player]: { n: number, fin: number } } = {}
game:GetService("Players").PlayerRemoving:Connect(function(j)
	faux[j] = nil
end)

-- Essaie un code. Renvoie la réponse (« bon », « faux », « deja », « expire », « pause »), et les lots, ou les secondes de pause.
function Codes.essayer(j: Player, p: any, code: any): (string, any)
	local maintenant = os.time()
	local f: any = faux[j] or { n = 0, fin = 0 }
	faux[j] = f
	if maintenant < f.fin then
		return "pause", f.fin - maintenant
	end
	local jour = math.floor(maintenant / 86400)
	if p.essais.jour ~= jour then
		p.essais.jour, p.essais.n = jour, 0
	end
	if p.essais.n >= PAR_JOUR then
		return "pause", (jour + 1) * 86400 - maintenant
	end
	local propre = if type(code) == "string" and #code == 6 and string.match(code, "^%d+$") then code else nil
	local c = propre and CODES[propre]
	if not propre or not c then
		f.n += 1
		p.essais.n += 1
		if f.n >= ESSAIS then
			f.n, f.fin = 0, maintenant + PAUSE
		end
		return "faux", nil
	elseif p.codes[propre] then
		return "deja", nil
	elseif c.fin and maintenant >= DateTime.fromUniversalTime(c.fin[1], c.fin[2], c.fin[3]).UnixTimestamp + 86400 then
		return "expire", nil
	end
	p.codes[propre] = true
	f.n = 0
	local lots = {}
	if c.pieces then
		p.or_ += c.pieces
		table.insert(lots, { genre = "or_", nombre = c.pieces, rarete = "commun" })
	end
	if c.cristaux then
		p.cristaux += c.cristaux
		table.insert(lots, { genre = "cristaux", nombre = c.cristaux, rarete = "rare" })
	end
	if c.xp then
		Gains.xp(p, c.xp)
		table.insert(lots, { genre = "xp", nombre = c.xp, rarete = "commun" })
	end
	if c.objet and Boutique.Objets[c.objet] then
		table.insert(lots, Gains.objet(p, c.objet))
	end
	if c.famille and Familles.Liste[c.famille] then
		table.insert(lots, Gains.famille(p, c.famille))
	end
	return "bon", lots
end

return Codes
