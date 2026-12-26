--!strict
-- Les cinq cases du titan, en bas de l'écran : 1 = se transformer, 2 à 4 = ses capacités, 5 = se détransformer.
-- Chaque titan a quatre capacités (Config/Formes) ; le joueur en choisit trois dans l'inventaire, onglet TITANS.
local C = require(script.Parent.Parent.Config.Formes)
local Capacites = {}
Capacites.Lettres = { "A", "E", "R", "T" } -- le nom de chaque capacité dans les réglages
Capacites.Choix = 3 -- nombre de cases à remplir

-- Un choix s'écrit en trois lettres différentes, dans l'ordre des cases : « AER ».
function Capacites.valide(titan: any, choix: any): boolean
	if type(titan) ~= "string" or type(choix) ~= "string" or #choix ~= Capacites.Choix or not C.Capacites[titan] then
		return false
	end
	local vues: { [string]: boolean } = {}
	for i = 1, #choix do
		local l = string.sub(choix, i, i)
		if vues[l] or not table.find(Capacites.Lettres, l) or not C.Capacites[titan][l] then
			return false
		end
		vues[l] = true
	end
	return true
end

-- Les trois capacités dans l'ordre des cases. Sans choix, ou si le choix ne va plus : les trois premières.
function Capacites.ordre(titan: string, choix: any): { string }
	local s: string = if Capacites.valide(titan, choix) then choix else "AER"
	return { string.sub(s, 1, 1), string.sub(s, 2, 2), string.sub(s, 3, 3) }
end

-- Celle qui n'est dans aucune case.
function Capacites.reserve(titan: string, choix: any): string?
	local o = Capacites.ordre(titan, choix)
	for _, l in Capacites.Lettres do
		if C.Capacites[titan][l] and not table.find(o, l) then
			return l
		end
	end
	return nil
end

return Capacites
