-- Point d'entrée serveur : charge les profils, puis branche les requêtes de la boutique.
local DataService = require(script.Parent.DataService)
local ShopService = require(script.Parent.ShopService)

DataService.init()
ShopService.init()
