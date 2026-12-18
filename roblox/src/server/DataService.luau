-- Profils joueurs dans un DataStore (serveur uniquement).
-- Règles suivies : clé par UserId, pcall autour de chaque appel, aucune écriture si le chargement
-- a échoué, UpdateAsync avec contrôle de révision (un serveur ayant une version plus ancienne
-- n'écrase pas une version plus récente), sauvegarde à la sortie, périodique et à la fermeture.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Profile = require(ReplicatedStorage.Shared.Core.Profile)

local store = DataStoreService:GetDataStore("ArmurerieProfile")

local LOAD_ATTEMPTS = 3
local AUTOSAVE_INTERVAL = 90
local CLOSE_BUDGET = 25 -- Roblox accorde 30 s au total pour BindToClose

local DataService = {}
local entries = {} -- [Player] = { key, data, persisted, baseRevision, dirty, saving }
local pendingLoads = {} -- [Player] = true pendant le chargement
local departed = {} -- [Player] = true si le joueur est parti pendant le chargement

local function keyFor(player)
	return "Player_" .. player.UserId
end

local function loadStored(key)
	for attempt = 1, LOAD_ATTEMPTS do
		local ok, result = pcall(function()
			return store:GetAsync(key)
		end)
		if ok then
			return true, result
		end
		warn(`[DataService] lecture de {key} échouée ({attempt}/{LOAD_ATTEMPTS}) : {result}`)
		task.wait(2 ^ attempt)
	end
	return false, nil
end

-- Écrit le profil. La copie est prise avant le premier yield.
local function save(entry)
	if not entry.persisted then
		return false
	end
	while entry.saving do
		task.wait(0.1)
	end
	local key = entry.key
	local base = entry.baseRevision
	local nextRevision = base + 1
	local snapshot = Profile.copy(entry.data)
	snapshot.revision = nextRevision
	entry.dirty = false
	entry.saving = true

	local outcome = "failed"
	local ok, err = pcall(function()
		store:UpdateAsync(key, function(old)
			if type(old) == "table" and type(old.revision) == "number" and old.revision ~= base then
				outcome = "conflict"
				return nil -- annule l'écriture
			end
			outcome = "written"
			return snapshot
		end)
	end)
	entry.saving = false

	if ok and outcome == "written" then
		entry.baseRevision = nextRevision
		entry.data.revision = nextRevision
		return true
	end
	entry.dirty = true
	if outcome == "conflict" then
		entry.persisted = false
		warn(`[DataService] {key} a été modifié par un autre serveur : sauvegarde annulée`)
	else
		warn(`[DataService] écriture de {key} échouée : {err}`)
	end
	return false
end

local function onPlayerAdded(player)
	pendingLoads[player] = true
	local key = keyFor(player)
	local ok, stored = loadStored(key)
	pendingLoads[player] = nil
	if departed[player] then
		departed[player] = nil
		return
	end

	local entry
	if ok then
		-- stored == nil : nouveau joueur, profil par défaut (il sera créé à la première sauvegarde).
		local data = Profile.sanitize(stored, Catalog)
		entry = {
			key = key,
			data = data,
			persisted = true,
			baseRevision = data.revision,
			dirty = false,
			saving = false,
		}
	else
		-- Chargement impossible : on joue, mais rien n'est jamais écrit, pour ne pas écraser de vraies données.
		warn(`[DataService] {key} joue sans sauvegarde : chargement impossible`)
		entry = {
			key = key,
			data = Profile.new(Catalog),
			persisted = false,
			baseRevision = 0,
			dirty = false,
			saving = false,
		}
	end
	entries[player] = entry
	player:SetAttribute("ProfilePersisted", entry.persisted)
end

local function onPlayerRemoving(player)
	if pendingLoads[player] then
		departed[player] = true
	end
	local entry = entries[player]
	if entry ~= nil then
		save(entry)
		entries[player] = nil
	end
end

local function autosaveLoop()
	while true do
		task.wait(AUTOSAVE_INTERVAL)
		for _, entry in pairs(entries) do
			if entry.dirty and entry.persisted and not entry.saving then
				task.spawn(save, entry)
			end
		end
	end
end

local function onClose()
	local pending = 0
	for _, entry in pairs(entries) do
		pending += 1
		task.spawn(function()
			save(entry)
			pending -= 1
		end)
	end
	local deadline = os.clock() + CLOSE_BUDGET
	while pending > 0 and os.clock() < deadline do
		task.wait()
	end
end

-- Profil du joueur, ou nil si le chargement n'est pas terminé.
function DataService.getProfile(player)
	local entry = entries[player]
	if entry == nil then
		return nil
	end
	return entry.data
end

function DataService.isPersisted(player)
	local entry = entries[player]
	return entry ~= nil and entry.persisted == true
end

function DataService.markDirty(player)
	local entry = entries[player]
	if entry ~= nil then
		entry.dirty = true
	end
end

function DataService.init()
	Players.PlayerAdded:Connect(function(player)
		task.spawn(onPlayerAdded, player)
	end)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(onPlayerAdded, player)
	end
	task.spawn(autosaveLoop)
	game:BindToClose(onClose)
end

return DataService
