-- Appels vers le serveur (RemoteFunctions). Chaque fonction renvoie une table
-- { ok, reason, profile, result, persisted }. Une erreur réseau donne ok = false, reason = "NetworkError".
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remotes = ReplicatedStorage:WaitForChild("Remotes")

local Api = {}

local function invoke(name, ...)
	local remote = remotes:FindFirstChild(name)
	if remote == nil then
		return { ok = false, reason = "NetworkError" }
	end
	local ok, response = pcall(remote.InvokeServer, remote, ...)
	if not ok or type(response) ~= "table" then
		warn(`[Api] {name} a échoué : {response}`)
		return { ok = false, reason = "NetworkError" }
	end
	return response
end

function Api.getProfile()
	return invoke("GetProfile")
end

function Api.buyWeapon(weaponId)
	return invoke("BuyWeapon", weaponId)
end

function Api.buyCrate(crateId)
	return invoke("BuyCrate", crateId)
end

function Api.openCrate(crateId)
	return invoke("OpenCrate", crateId)
end

function Api.selectSkin(weaponId, skinId)
	return invoke("SelectSkin", weaponId, skinId)
end

function Api.equipWeapon(weaponId)
	return invoke("EquipWeapon", weaponId)
end

return Api
