-- Point d'entrée client : profil, boutique, vitrines, audio et commandes.
-- E sur un socle (ProximityPrompt) ouvre la boutique ; F inspecte l'arme ; Échap ferme.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local gui = player:WaitForChild("PlayerGui"):WaitForChild("ArmurerieGui")

local Api = require(script.Parent.Api)
local Audio = require(script.Parent.Audio)
local Inspect = require(script.Parent.Inspect)
local Showroom = require(script.Parent.Showroom)
local ShopUI = require(script.Parent.ShopUI)
local Ui = require(script.Parent.Ui)

local toasts = gui:WaitForChild("Toasts")
Ui.create("UIListLayout", toasts, {
	Padding = UDim.new(0, 6),
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	SortOrder = Enum.SortOrder.LayoutOrder,
})
Ui.setToastContainer(toasts)

-- Le profil peut arriver après l'entrée du joueur : on réessaie avec un délai croissant.
local first = nil
for attempt = 1, 8 do
	local response = Api.getProfile()
	if response.ok and response.profile ~= nil then
		first = response
		break
	end
	task.wait(math.min(2 ^ attempt, 8))
end
if first == nil then
	Ui.toast("Impossible de charger votre profil. Reconnectez-vous.")
	return
end
if not first.persisted then
	Ui.toast("Sauvegarde indisponible : la progression ne sera pas conservée.")
end

Audio.init()
Showroom.init()
ShopUI.init(gui:WaitForChild("ShopRoot"), first.profile)
Audio.play("lobbyAmbience")

gui:WaitForChild("Hud"):WaitForChild("BoutonBoutique").Activated:Connect(function()
	ShopUI.open({})
end)

-- Chaque socle porte un ProximityPrompt : le nom du socle indique l'arme ou le coffre.
local mapModel = Workspace:WaitForChild("Map")
for _, prompt in ipairs(mapModel:GetDescendants()) do
	if prompt:IsA("ProximityPrompt") then
		local slotName = prompt.Parent.Name
		local weaponId = string.match(slotName, "^WeaponSlot_(.+)$")
		if weaponId ~= nil then
			prompt.Triggered:Connect(function()
				ShopUI.open({ weaponId = weaponId })
			end)
		elseif string.match(slotName, "^CrateSlot_") ~= nil then
			prompt.Triggered:Connect(function()
				ShopUI.open({})
			end)
		end
	end
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.F then
		if Inspect.isActive() then
			Inspect.close()
		else
			ShopUI.toggleInspect()
		end
	elseif input.KeyCode == Enum.KeyCode.Escape then
		if Inspect.isActive() then
			Inspect.close()
		elseif ShopUI.isOpen() then
			ShopUI.close()
		end
	end
end)
