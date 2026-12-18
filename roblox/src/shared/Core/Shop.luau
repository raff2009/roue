-- Règles de la boutique : achat, équipement, skins et ouverture de coffres.
-- Module pur : le serveur applique ces fonctions au profil ; le client n'affiche que le résultat.
-- Chaque fonction renvoie (ok, raison, résultat). La raison est une clé stable, traduite côté client.
local Shop = {}

local function isId(value)
	return type(value) == "string" and #value > 0 and #value <= 64
end

local function sortedRarities(catalog)
	local list = {}
	for rarityId in pairs(catalog.Rarities) do
		list[#list + 1] = rarityId
	end
	table.sort(list, function(a, b)
		return catalog.Rarities[a].rank < catalog.Rarities[b].rank
	end)
	return list
end

-- Tire une clé selon des poids entiers. random() renvoie un nombre dans [0, 1).
function Shop.pickWeighted(weights, order, random)
	local total = 0
	for _, key in ipairs(order) do
		total = total + (weights[key] or 0)
	end
	if total <= 0 then
		return nil
	end
	local target = random() * total
	local accumulated = 0
	local last = nil
	for _, key in ipairs(order) do
		local weight = weights[key] or 0
		if weight > 0 then
			accumulated = accumulated + weight
			last = key
			if target < accumulated then
				return key
			end
		end
	end
	return last
end

-- Renvoie skinId, rareté (les deux valent nil si le tirage est impossible).
function Shop.rollSkin(catalog, odds, random)
	local rarity = Shop.pickWeighted(odds, sortedRarities(catalog), random)
	if rarity == nil then
		return nil, nil
	end
	local pool = {}
	for _, skinId in ipairs(catalog.SkinOrder) do
		if catalog.Skins[skinId].rarity == rarity then
			pool[#pool + 1] = skinId
		end
	end
	if #pool == 0 then
		return nil, rarity
	end
	local index = math.floor(random() * #pool) + 1
	if index > #pool then
		index = #pool
	end
	return pool[index], rarity
end

function Shop.buyWeapon(profile, catalog, weaponId)
	if not isId(weaponId) then
		return false, "BadRequest"
	end
	local weapon = catalog.Weapons[weaponId]
	if weapon == nil then
		return false, "UnknownWeapon"
	end
	if profile.weapons[weaponId] then
		return false, "AlreadyOwned"
	end
	if profile.coins < weapon.price then
		return false, "NotEnoughCoins"
	end
	profile.coins = profile.coins - weapon.price
	profile.weapons[weaponId] = true
	profile.selectedSkin[weaponId] = "standard"
	return true, "Bought"
end

function Shop.buyCrate(profile, catalog, crateId)
	if not isId(crateId) then
		return false, "BadRequest"
	end
	local crate = catalog.Crates[crateId]
	if crate == nil then
		return false, "UnknownCrate"
	end
	local count = profile.crates[crateId] or 0
	if count >= catalog.MaxCrates then
		return false, "LimitReached"
	end
	if profile.coins < crate.price then
		return false, "NotEnoughCoins"
	end
	profile.coins = profile.coins - crate.price
	profile.crates[crateId] = count + 1
	return true, "Bought"
end

function Shop.openCrate(profile, catalog, crateId, random)
	if not isId(crateId) then
		return false, "BadRequest"
	end
	local crate = catalog.Crates[crateId]
	if crate == nil then
		return false, "UnknownCrate"
	end
	local count = profile.crates[crateId] or 0
	if count <= 0 then
		return false, "NoCrate"
	end
	local skinId, rarity = Shop.rollSkin(catalog, crate.odds, random)
	if skinId == nil then
		return false, "RollFailed"
	end
	profile.crates[crateId] = count - 1
	profile.stats.opened = (profile.stats.opened or 0) + 1
	local refund = 0
	if profile.skins[skinId] then
		refund = catalog.DuplicateRefund[rarity] or 0
		profile.coins = profile.coins + refund
	else
		profile.skins[skinId] = true
	end
	return true, "Opened", { skinId = skinId, rarity = rarity, refund = refund }
end

function Shop.equipWeapon(profile, catalog, weaponId)
	if weaponId == "" then
		profile.equipped = ""
		return true, "Unequipped"
	end
	if not isId(weaponId) then
		return false, "BadRequest"
	end
	if not profile.weapons[weaponId] then
		return false, "NotOwned"
	end
	profile.equipped = weaponId
	return true, "Equipped"
end

function Shop.selectSkin(profile, catalog, weaponId, skinId)
	if not isId(weaponId) or not isId(skinId) then
		return false, "BadRequest"
	end
	if catalog.Weapons[weaponId] == nil then
		return false, "UnknownWeapon"
	end
	if not profile.weapons[weaponId] then
		return false, "NotOwned"
	end
	if catalog.Skins[skinId] == nil then
		return false, "UnknownSkin"
	end
	if not profile.skins[skinId] then
		return false, "SkinNotOwned"
	end
	profile.selectedSkin[weaponId] = skinId
	return true, "SkinSelected"
end

return Shop
