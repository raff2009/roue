-- Tests des modules purs (catalogue, profil, règles de boutique), sans Roblox.
-- Lancer depuis la racine du dépôt :  lua5.4 roblox/tests/run_tests.lua
local here = (arg and arg[0] and arg[0]:match("^(.*)[/\\]")) or "."
local shared = here .. "/../src/shared/"

local function load(path)
	local chunk, err = loadfile(shared .. path)
	assert(chunk, err)
	return chunk()
end

local Catalog = load("Catalog.luau")
local Profile = load("Core/Profile.luau")
local Shop = load("Core/Shop.luau")

local passed, failed = 0, 0
local function check(name, condition)
	if condition then
		passed = passed + 1
	else
		failed = failed + 1
		print("ÉCHEC : " .. name)
	end
end

local function constant(value)
	return function()
		return value
	end
end

local NaN = 0 / 0

-- Catalogue : cohérence des références croisées.
do
	local categories = {}
	for _, entry in ipairs(Catalog.Categories) do
		categories[entry.id] = true
	end
	for id, weapon in pairs(Catalog.Weapons) do
		check("catégorie connue pour " .. id, categories[weapon.category] == true)
		check("rareté connue pour " .. id, Catalog.Rarities[weapon.rarity] ~= nil)
		check("prix positif pour " .. id, weapon.price > 0)
	end
	local inOrder = {}
	for _, id in ipairs(Catalog.WeaponOrder) do
		inOrder[id] = true
		check("WeaponOrder contient une arme connue : " .. id, Catalog.Weapons[id] ~= nil)
	end
	for id in pairs(Catalog.Weapons) do
		check("arme listée dans WeaponOrder : " .. id, inOrder[id] == true)
	end
	for skinId, skin in pairs(Catalog.Skins) do
		check("rareté connue pour le skin " .. skinId, Catalog.Rarities[skin.rarity] ~= nil)
	end
	for rarityId in pairs(Catalog.Rarities) do
		local hasSkin = false
		for _, skin in pairs(Catalog.Skins) do
			if skin.rarity == rarityId then
				hasSkin = true
			end
		end
		check("au moins un skin pour la rareté " .. rarityId, hasSkin)
	end
	for crateId, crate in pairs(Catalog.Crates) do
		local total = 0
		for _, weight in pairs(crate.odds) do
			total = total + weight
		end
		check("probabilités du coffre " .. crateId .. " = 100", total == 100)
	end
	check("skin standard présent", Catalog.Skins.standard ~= nil)
end

-- Profil : valeurs par défaut et réparation des données.
do
	local fresh = Profile.new(Catalog)
	check("nouveau profil : pièces de départ", fresh.coins == Catalog.StartingCoins)
	check("nouveau profil : skin standard possédé", fresh.skins.standard == true)
	check("nouveau profil : aucune arme", next(fresh.weapons) == nil)
	check("nouveau profil : coffres à zéro", fresh.crates.standard == 0 and fresh.crates.prestige == 0)

	local nilData = Profile.sanitize(nil, Catalog)
	check("données absentes : profil par défaut", nilData.coins == Catalog.StartingCoins)

	local garbage = Profile.sanitize({
		coins = -5,
		weapons = { fake = true, sabre_dragon = true, knife_arcane = "oui" },
		skins = { nope = true, gold = true },
		selectedSkin = { sabre_dragon = "gold", knife_arcane = "gold", fake = "gold" },
		equipped = "sabre_dragon",
		crates = { standard = 2.7, prestige = -3, unknown = 9 },
		stats = { opened = "beaucoup" },
	}, Catalog)
	check("pièces négatives remplacées", garbage.coins == Catalog.StartingCoins)
	check("arme inconnue supprimée", garbage.weapons.fake == nil)
	check("arme valide conservée", garbage.weapons.sabre_dragon == true)
	check("valeur non booléenne ignorée", garbage.weapons.knife_arcane == nil)
	check("skin inconnu supprimé", garbage.skins.nope == nil)
	check("skin possédé conservé", garbage.skins.gold == true)
	check("skin non possédé pas sélectionnable", garbage.selectedSkin.knife_arcane == nil)
	check("skin sur arme non possédée ignoré", garbage.selectedSkin.fake == nil)
	check("skin possédé conservé pour une arme possédée", garbage.selectedSkin.sabre_dragon == "gold")
	check("équipement valide conservé", garbage.equipped == "sabre_dragon")
	check("coffre fractionnaire arrondi", garbage.crates.standard == 2)
	check("coffre négatif remplacé par zéro", garbage.crates.prestige == 0)
	check("coffre inconnu supprimé", garbage.crates.unknown == nil)
	check("statistique invalide remplacée", garbage.stats.opened == 0)

	local nanCoins = Profile.sanitize({ coins = NaN }, Catalog)
	check("pièces NaN remplacées", nanCoins.coins == Catalog.StartingCoins)

	local original = { coins = 10, weapons = {}, skins = {}, selectedSkin = {}, crates = {}, stats = {} }
	local copy = Profile.copy(fresh)
	copy.coins = 1
	check("copie profonde indépendante", fresh.coins == Catalog.StartingCoins)
	check("copie d'une table imbriquée", Profile.copy(original).stats ~= original.stats)
end

-- Achats, équipement et skins.
do
	local profile = Profile.new(Catalog)
	profile.coins = 5000

	local ok, reason = Shop.buyWeapon(profile, Catalog, "sabre_dragon")
	check("achat d'une arme", ok and reason == "Bought")
	check("prix débité", profile.coins == 5000 - Catalog.Weapons.sabre_dragon.price)
	check("arme ajoutée", profile.weapons.sabre_dragon == true)

	ok, reason = Shop.buyWeapon(profile, Catalog, "sabre_dragon")
	check("pas de double achat", not ok and reason == "AlreadyOwned")

	ok, reason = Shop.buyWeapon(profile, Catalog, "sniper_dragon")
	check("pièces insuffisantes refusées", not ok and reason == "NotEnoughCoins")

	ok, reason = Shop.buyWeapon(profile, Catalog, "arme_inexistante")
	check("arme inconnue refusée", not ok and reason == "UnknownWeapon")

	ok, reason = Shop.buyWeapon(profile, Catalog, { "table" })
	check("identifiant non textuel refusé", not ok and reason == "BadRequest")

	ok, reason = Shop.equipWeapon(profile, Catalog, "knife_arcane")
	check("équiper une arme non possédée refusé", not ok and reason == "NotOwned")

	ok = Shop.equipWeapon(profile, Catalog, "sabre_dragon")
	check("équiper une arme possédée", ok and profile.equipped == "sabre_dragon")

	ok = Shop.equipWeapon(profile, Catalog, "")
	check("déséquiper", ok and profile.equipped == "")

	ok, reason = Shop.selectSkin(profile, Catalog, "sabre_dragon", "gold")
	check("skin non débloqué refusé", not ok and reason == "SkinNotOwned")

	profile.skins.gold = true
	ok = Shop.selectSkin(profile, Catalog, "sabre_dragon", "gold")
	check("skin débloqué sélectionnable", ok and profile.selectedSkin.sabre_dragon == "gold")

	ok, reason = Shop.selectSkin(profile, Catalog, "knife_arcane", "gold")
	check("skin sur arme non possédée refusé", not ok and reason == "NotOwned")
end

-- Coffres : achat, tirage, doublon.
do
	local profile = Profile.new(Catalog)
	profile.coins = 1000
	local result

	local ok, reason = Shop.buyCrate(profile, Catalog, "standard")
	check("achat d'un coffre", ok and reason == "Bought" and profile.crates.standard == 1)
	check("coût du coffre débité", profile.coins == 1000 - Catalog.Crates.standard.price)

	ok, reason = Shop.buyCrate(profile, Catalog, "prestige")
	check("coffre trop cher refusé", not ok and reason == "NotEnoughCoins")

	ok, reason = Shop.openCrate(profile, Catalog, "prestige", constant(0))
	check("ouverture sans coffre refusée", not ok and reason == "NoCrate")

	-- random = 0 : première rareté (commun), premier skin de la rareté (standard, déjà possédé).
	local coinsBefore = profile.coins
	ok, reason, result = Shop.openCrate(profile, Catalog, "standard", constant(0))
	check("ouverture réussie", ok and reason == "Opened")
	check("tirage commun", result.rarity == "common" and result.skinId == "standard")
	check("doublon remboursé", result.refund == Catalog.DuplicateRefund.common)
	check("pièces du remboursement ajoutées", profile.coins == coinsBefore + Catalog.DuplicateRefund.common)
	check("coffre décompté", profile.crates.standard == 0)

	-- random proche de 1 : rareté la plus rare (légendaire), skin Arcane, nouveau.
	profile.crates.standard = 1
	ok, reason, result = Shop.openCrate(profile, Catalog, "standard", constant(0.9999))
	check("tirage légendaire", result.rarity == "legendary" and result.skinId == "arcane")
	check("nouveau skin ajouté", profile.skins.arcane == true and result.refund == 0)

	-- Prestige, valeur médiane : rareté rare (plage 10..55), skin Or.
	profile.crates.prestige = 1
	ok, reason, result = Shop.openCrate(profile, Catalog, "prestige", constant(0.5))
	check("prestige : tirage rare", result.rarity == "rare" and result.skinId == "gold")

	-- Un coffre inconnu ne doit rien changer.
	local snapshot = Profile.copy(profile)
	ok, reason = Shop.openCrate(profile, Catalog, "inconnu", constant(0))
	check("coffre inconnu refusé", not ok and reason == "UnknownCrate")
	check(
		"coffre inconnu : profil inchangé",
		profile.coins == snapshot.coins and profile.crates.standard == snapshot.crates.standard
	)

	-- Répartition sur de nombreux tirages (standard : 1 % de légendaire attendu).
	math.randomseed(42)
	local legendary, samples = 0, 20000
	for _ = 1, samples do
		local _, rarity = Shop.rollSkin(Catalog, Catalog.Crates.standard.odds, math.random)
		if rarity == "legendary" then
			legendary = legendary + 1
		end
	end
	local share = legendary / samples
	check("répartition légendaire proche de 1 % (" .. share .. ")", share > 0.005 and share < 0.015)
end

print(string.format("%d test(s) réussi(s), %d échec(s)", passed, failed))
os.exit(failed == 0 and 0 or 1)
