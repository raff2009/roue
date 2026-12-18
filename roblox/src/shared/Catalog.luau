-- Catalogue de la boutique : rarités, catégories, armes, skins et coffres.
-- Valeurs PROVISOIRES : prix, pourcentages et textes sont à équilibrer.
-- Module pur (aucune API Roblox) : utilisable côté serveur, côté client et dans les tests.
local Catalog = {}

Catalog.StartingCoins = 2500
Catalog.MaxCrates = 999

Catalog.Rarities = {
	common = { label = "Commun", rank = 1, color = { 0.78, 0.78, 0.78 } },
	rare = { label = "Rare", rank = 2, color = { 0.30, 0.60, 1.00 } },
	epic = { label = "Épique", rank = 3, color = { 0.72, 0.38, 1.00 } },
	legendary = { label = "Légendaire", rank = 4, color = { 1.00, 0.74, 0.22 } },
}

-- Pièces remboursées quand un skin déjà possédé sort d'un coffre.
Catalog.DuplicateRefund = { common = 60, rare = 180, epic = 450, legendary = 1200 }

Catalog.Categories = {
	{ id = "knife", label = "Couteaux" },
	{ id = "sabre", label = "Sabres" },
	{ id = "pistol", label = "Pistolets" },
	{ id = "sniper", label = "Snipers" },
	{ id = "rifle", label = "Fusils" },
	{ id = "machinegun", label = "Mitrailleuses" },
	{ id = "shotgun", label = "Fusils à pompe" },
}

-- L'identifiant d'une arme doit correspondre :
--   * au socle WeaponSlot_<id> de la boutique (créé par tools/map_boutique.py) ;
--   * au modèle importé dans ReplicatedStorage/WeaponModels/<id>.
Catalog.WeaponOrder = {
	"knife_arcane",
	"sabre_dragon",
	"sabre_glacier",
	"pistol_glacier",
	"sniper_dragon",
	"mg_lava",
	"rifle_nature",
}

-- display.fitLength : longueur (studs) de la plus grande dimension du modèle dans la vitrine.
-- display.rotation  : correction d'orientation en degrés (X, Y, Z) si l'import est couché ou retourné.
Catalog.Weapons = {
	knife_arcane = {
		name = "Karambit Arcane",
		category = "knife",
		rarity = "legendary",
		price = 4500,
		description = "Karambit à lame courbe, motif arcanique.",
		display = { fitLength = 2.4, rotation = { 0, 0, 0 } },
	},
	sabre_dragon = {
		name = "Katana Dragon",
		category = "sabre",
		rarity = "epic",
		price = 3200,
		description = "Katana stylisé, motif dragon.",
		display = { fitLength = 3.0, rotation = { 0, 0, 0 } },
	},
	sabre_glacier = {
		name = "Katana Glacier",
		category = "sabre",
		rarity = "rare",
		price = 2200,
		description = "Katana stylisé, motif glace.",
		display = { fitLength = 3.0, rotation = { 0, 0, 0 } },
	},
	pistol_glacier = {
		name = "Pistolet Glace",
		category = "pistol",
		rarity = "rare",
		price = 1500,
		description = "Pistolet stylisé, finition glace.",
		display = { fitLength = 1.6, rotation = { 0, 0, 0 } },
	},
	sniper_dragon = {
		name = "Sniper Dragon",
		category = "sniper",
		rarity = "epic",
		price = 3000,
		description = "Sniper stylisé, tête de dragon.",
		display = { fitLength = 3.0, rotation = { 0, 0, 0 } },
	},
	mg_lava = {
		name = "Prop Lave",
		category = "machinegun",
		rarity = "common",
		price = 900,
		description = "Modèle « Prop Lave » de la collection 3D. Catégorie à confirmer.",
		display = { fitLength = 2.8, rotation = { 0, 0, 0 } },
	},
	rifle_nature = {
		name = "Prop Nature",
		category = "rifle",
		rarity = "common",
		price = 1100,
		description = "Modèle « Prop Nature » de la collection 3D. Catégorie à confirmer.",
		display = { fitLength = 2.8, rotation = { 0, 0, 0 } },
	},
}

-- Skins applicables à n'importe quelle arme. « standard » est possédé dès le départ.
-- material : nom d'un Enum.Material valide.
Catalog.SkinOrder = { "standard", "gold", "ember", "glacier", "arcane" }

Catalog.Skins = {
	standard = { name = "Standard", rarity = "common", color = { 0.55, 0.57, 0.60 }, material = "Metal" },
	gold = { name = "Or", rarity = "rare", color = { 0.83, 0.62, 0.28 }, material = "Metal" },
	ember = { name = "Braise", rarity = "epic", color = { 0.55, 0.14, 0.05 }, material = "Basalt" },
	glacier = { name = "Glace", rarity = "epic", color = { 0.72, 0.88, 1.00 }, material = "Ice" },
	arcane = { name = "Arcane", rarity = "legendary", color = { 0.42, 0.18, 0.72 }, material = "Neon" },
}

-- Coffres. odds = pourcentages par rareté (total 100). Le skin est tiré ensuite au hasard
-- parmi les skins de la rareté obtenue. Le tirage est fait par le serveur uniquement.
Catalog.CrateOrder = { "standard", "prestige" }

Catalog.Crates = {
	standard = {
		name = "Coffre Standard",
		price = 600,
		odds = { common = 70, rare = 25, epic = 4, legendary = 1 },
	},
	prestige = {
		name = "Coffre Prestige",
		price = 1800,
		odds = { common = 10, rare = 45, epic = 35, legendary = 10 },
	},
}

return Catalog
