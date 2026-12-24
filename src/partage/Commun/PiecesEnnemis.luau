--!strict
-- Les os que porte chaque pièce des titans ennemis, dans l'ordre de leurs fichiers.
local Squelette = require(script.Parent.Squelette)
local RigsEnnemis = require(script.Parent.RigsEnnemis) :: any
local C = require(script.Parent.Parent.Config.Ennemis)
local Pieces = {}
export type Os = { nom: string, parent: string?, place: Vector3 }
local PARENTS: { [string]: string } = { tete = "cou", machoire = "tete", oeilG = "tete", oeilD = "tete", paupieres = "tete", sourcils = "tete" }
local TETE = { "cou", "tete", "machoire", "oeilG", "oeilD", "paupieres", "sourcils" }

-- nom : « corps_maigre_pres », « tete_sourire_loin », « cheveux_court_pres ». nil : la pièce n'a pas d'os.
function Pieces.os(nom: string): { Os }?
	local q = string.split(nom, "_")
	local liste: { Os } = {}
	if q[1] == "corps" then
		local r = RigsEnnemis.Corps[q[2]]
		for _, paire in Squelette.Ordre do
			local n = paire[1] :: string
			local court = string.sub(n, 1, -2)
			-- De loin, les mains n'ont pas de doigts.
			if q[3] == "pres" or (court ~= "doigts" and court ~= "phalange" and court ~= "pouce") then
				table.insert(liste, { nom = n, parent = paire[2], place = r.repos[n] })
			end
		end
		if q[3] == "pres" then
			table.insert(liste, { nom = "ventre", parent = "colonne", place = r.ventre })
		end
		return liste
	elseif q[1] == "tete" and q[3] == "pres" then
		for _, n in TETE do
			table.insert(liste, { nom = n, parent = PARENTS[n], place = RigsEnnemis.Visages[q[2]].os[n] })
		end
		return liste
	end
	return nil
end

-- Toutes les pièces du jeu, pour l'installation.
function Pieces.toutes(): { string }
	local liste = {}
	for _, c in C.Corps do
		for _, n in { "pres", "moyen", "loin" } do
			table.insert(liste, `corps_{c}_{n}`)
		end
	end
	for _, n in { "pres", "loin" } do
		for _, v in C.Visages do
			table.insert(liste, `tete_{v}_{n}`)
		end
		for _, h in C.Coiffures do
			if h ~= "chauve" then
				table.insert(liste, `cheveux_{h}_{n}`)
			end
		end
	end
	return liste
end

return Pieces
