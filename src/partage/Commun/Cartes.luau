--!strict
-- Donne la description d'une map à partir de son identifiant.
local Maps = script.Parent.Parent.Maps
local Cartes: { [string]: any } = {
	rempart = require(Maps.Rempart),
	foret = require(Maps.Foret),
	quartiers = require(Maps.Quartiers),
	villehaute = require(Maps.VilleHaute),
	chateau = require(Maps.Chateau),
	essai = require(Maps.Essai),
}
return Cartes
