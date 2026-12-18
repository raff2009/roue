-- Requêtes de la boutique (RemoteFunctions dans ReplicatedStorage/Remotes).
-- Le client envoie un identifiant ; prix, possession et tirages sont décidés ici, sur le serveur.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Shop = require(ReplicatedStorage.Shared.Core.Shop)
local DataService = require(script.Parent.DataService)

local rng = Random.new()
local function nextNumber()
	return rng:NextNumber()
end

local MIN_INTERVAL = 0.25 -- secondes minimum entre deux appels du même type pour un joueur

local ShopService = {}
local lastCall = {} -- [Player] = { [remoteName] = os.clock() }

local function allowed(player, name)
	local now = os.clock()
	local calls = lastCall[player]
	if calls == nil then
		calls = {}
		lastCall[player] = calls
	end
	local last = calls[name]
	if last ~= nil and now - last < MIN_INTERVAL then
		return false
	end
	calls[name] = now
	return true
end

local function reply(player, ok, reason, result)
	return {
		ok = ok,
		reason = reason,
		result = result,
		profile = DataService.getProfile(player),
		persisted = DataService.isPersisted(player),
	}
end

-- Enveloppe commune : limitation de débit, profil chargé, puis action métier.
local function handle(name, action)
	return function(player, ...)
		if not allowed(player, name) then
			return reply(player, false, "TooFast")
		end
		local profile = DataService.getProfile(player)
		if profile == nil then
			return reply(player, false, "NotReady")
		end
		local ok, reason, result = action(profile, ...)
		if ok then
			DataService.markDirty(player)
		end
		return reply(player, ok, reason, result)
	end
end

function ShopService.init()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")

	local function bind(remoteName, handler)
		remotes:WaitForChild(remoteName).OnServerInvoke = handler
	end

	bind("GetProfile", function(player)
		local ready = DataService.getProfile(player) ~= nil
		return reply(player, ready, ready and "Ok" or "NotReady")
	end)

	bind("BuyWeapon", handle("BuyWeapon", function(profile, weaponId)
		return Shop.buyWeapon(profile, Catalog, weaponId)
	end))

	bind("BuyCrate", handle("BuyCrate", function(profile, crateId)
		return Shop.buyCrate(profile, Catalog, crateId)
	end))

	bind("OpenCrate", handle("OpenCrate", function(profile, crateId)
		return Shop.openCrate(profile, Catalog, crateId, nextNumber)
	end))

	bind("SelectSkin", handle("SelectSkin", function(profile, weaponId, skinId)
		return Shop.selectSkin(profile, Catalog, weaponId, skinId)
	end))

	bind("EquipWeapon", handle("EquipWeapon", function(profile, weaponId)
		return Shop.equipWeapon(profile, Catalog, weaponId)
	end))

	Players.PlayerRemoving:Connect(function(player)
		lastCall[player] = nil
	end)
end

return ShopService
