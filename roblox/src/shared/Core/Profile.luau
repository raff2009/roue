-- Profil joueur : valeurs par défaut, réparation des données lues et copie profonde.
-- Module pur (aucune API Roblox). Les données du DataStore ne sont jamais utilisées telles quelles.
local Profile = {}

Profile.VERSION = 1
Profile.MAX_COINS = 1000000000

local function wholeNumber(value, fallback, maxValue)
	if type(value) ~= "number" or value ~= value or value < 0 then
		return fallback
	end
	local n = math.floor(value)
	if n > maxValue then
		n = maxValue
	end
	return n
end

local function deepCopy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, inner in pairs(value) do
		copy[key] = deepCopy(inner)
	end
	return copy
end

Profile.copy = deepCopy

-- Profil d'un nouveau joueur.
function Profile.new(catalog)
	local crates = {}
	for _, crateId in ipairs(catalog.CrateOrder) do
		crates[crateId] = 0
	end
	return {
		version = Profile.VERSION,
		revision = 0,
		coins = catalog.StartingCoins,
		weapons = {},
		skins = { standard = true },
		selectedSkin = {},
		equipped = "",
		crates = crates,
		stats = { opened = 0 },
	}
end

-- Reconstruit un profil valide à partir de données quelconques (absentes, corrompues, anciennes).
-- Tout identifiant inconnu du catalogue est supprimé.
function Profile.sanitize(raw, catalog)
	local fresh = Profile.new(catalog)
	if type(raw) ~= "table" then
		return fresh
	end

	fresh.revision = wholeNumber(raw.revision, 0, 1e12)
	fresh.coins = wholeNumber(raw.coins, catalog.StartingCoins, Profile.MAX_COINS)

	if type(raw.weapons) == "table" then
		for weaponId, owned in pairs(raw.weapons) do
			if owned == true and type(weaponId) == "string" and catalog.Weapons[weaponId] ~= nil then
				fresh.weapons[weaponId] = true
			end
		end
	end

	if type(raw.skins) == "table" then
		for skinId, owned in pairs(raw.skins) do
			if owned == true and type(skinId) == "string" and catalog.Skins[skinId] ~= nil then
				fresh.skins[skinId] = true
			end
		end
	end
	fresh.skins.standard = true

	if type(raw.selectedSkin) == "table" then
		for weaponId, skinId in pairs(raw.selectedSkin) do
			if type(weaponId) == "string" and type(skinId) == "string"
				and fresh.weapons[weaponId] and fresh.skins[skinId] then
				fresh.selectedSkin[weaponId] = skinId
			end
		end
	end

	if type(raw.equipped) == "string" and fresh.weapons[raw.equipped] then
		fresh.equipped = raw.equipped
	end

	if type(raw.crates) == "table" then
		for crateId in pairs(fresh.crates) do
			fresh.crates[crateId] = wholeNumber(raw.crates[crateId], 0, catalog.MaxCrates)
		end
	end

	if type(raw.stats) == "table" then
		fresh.stats.opened = wholeNumber(raw.stats.opened, 0, 1000000000)
	end

	return fresh
end

return Profile
