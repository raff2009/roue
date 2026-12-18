-- Boutique : construite dans ArmurerieGui > ShopRoot. Le client n'affiche que l'état renvoyé
-- par le serveur : il ne fixe ni les prix, ni la possession, ni les tirages de coffres.
-- Largeur < 760 px : mode étroit (catégories en bandeau, fiche par-dessus la grille).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Api = require(script.Parent.Api)
local Audio = require(script.Parent.Audio)
local Inspect = require(script.Parent.Inspect)
local Showroom = require(script.Parent.Showroom)
local Ui = require(script.Parent.Ui)

local C = Ui.Colors
local NARROW_WIDTH = 760
local CRATE_HEIGHT = 170
local OPEN_COLOR = Color3.fromRGB(58, 98, 70)

local REASONS = {
	UnknownWeapon = "Arme inconnue.",
	UnknownCrate = "Coffre inconnu.",
	UnknownSkin = "Skin inconnu.",
	AlreadyOwned = "Vous possédez déjà cette arme.",
	NotOwned = "Arme non possédée.",
	SkinNotOwned = "Skin non débloqué.",
	NotEnoughCoins = "Pièces insuffisantes.",
	NoCrate = "Aucun coffre de ce type.",
	LimitReached = "Limite de coffres atteinte.",
	RollFailed = "Tirage impossible, réessayez.",
	TooFast = "Patientez un instant.",
	NotReady = "Profil en cours de chargement.",
	BadRequest = "Requête invalide.",
	NetworkError = "Connexion au serveur impossible.",
}

local ShopUI = {}
local root = nil
local profile = nil
local w = {}
local category = Catalog.Categories[1].id
local selected = nil
local confirming = nil
local busy = false
local narrow = false

local render
local selectWeapon

local function clearChildren(frame)
	for _, child in ipairs(frame:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function categoryLabel(categoryId)
	for _, entry in ipairs(Catalog.Categories) do
		if entry.id == categoryId then
			return entry.label
		end
	end
	return categoryId
end

local function countInCategory(categoryId)
	local count = 0
	for _, id in ipairs(Catalog.WeaponOrder) do
		if Catalog.Weapons[id].category == categoryId then
			count += 1
		end
	end
	return count
end

-- Appel serveur : une seule requête à la fois ; le profil renvoyé remplace l'état local.
local function run(call, ...)
	if busy then
		return nil
	end
	busy = true
	local response = call(...)
	busy = false
	if response.profile ~= nil then
		profile = response.profile
		Showroom.refresh(profile)
	end
	if not response.ok then
		Ui.toast(REASONS[response.reason] or "Action refusée.")
	end
	render()
	return response
end

local function showResult(result)
	local skin = Catalog.Skins[result.skinId]
	local rarity = Catalog.Rarities[result.rarity]
	w.popupRarity.Text = rarity.label
	w.popupRarity.TextColor3 = Ui.rgb(rarity.color)
	w.popupSkin.Text = skin ~= nil and skin.name or "Skin"
	if result.refund > 0 then
		w.popupRefund.Text = "Doublon : +" .. Ui.formatNumber(result.refund) .. " pièces"
	else
		w.popupRefund.Text = "Nouveau skin ajouté à votre collection."
	end
	w.popup.Visible = true
	Audio.play("crateOpen")
	if result.rarity == "epic" or result.rarity == "legendary" then
		Audio.play("rareUnlock")
	end
end

local function onBuyWeapon(id)
	if confirming ~= id then
		confirming = id
		render()
		task.delay(3, function()
			if confirming == id then
				confirming = nil
				render()
			end
		end)
		return
	end
	confirming = nil
	local response = run(Api.buyWeapon, id)
	if response ~= nil and response.ok then
		Audio.play("purchase")
		Ui.toast(Catalog.Weapons[id].name .. " ajoutée à votre collection.")
	end
end

local function onBuyCrate(crateId)
	local response = run(Api.buyCrate, crateId)
	if response ~= nil and response.ok then
		Audio.play("purchase")
		Ui.toast(Catalog.Crates[crateId].name .. " acheté.")
	end
end

local function onOpenCrate(crateId)
	local response = run(Api.openCrate, crateId)
	if response ~= nil and response.ok and response.result ~= nil then
		showResult(response.result)
	end
end

local function weaponCard(parent, id, order)
	local def = Catalog.Weapons[id]
	local rarity = Catalog.Rarities[def.rarity]
	local owned = profile.weapons[id] == true
	local card = Ui.create("TextButton", parent, {
		Text = "",
		AutoButtonColor = true,
		BackgroundColor3 = C.panelLight,
		BorderSizePixel = 0,
		LayoutOrder = order,
	})
	Ui.corner(card, 10)
	if selected == id then
		Ui.stroke(card, C.gold, 2)
	end
	Ui.create("Frame", card, {
		Size = UDim2.new(1, 0, 0, 4),
		BackgroundColor3 = Ui.rgb(rarity.color),
		BorderSizePixel = 0,
	})
	Ui.label(card, def.name, {
		Position = UDim2.new(0, 10, 0, 14),
		Size = UDim2.new(1, -20, 0, 24),
		Font = Ui.FontBold,
		TextSize = 16,
	})
	Ui.label(card, rarity.label, {
		Position = UDim2.new(0, 10, 0, 40),
		Size = UDim2.new(1, -20, 0, 18),
		TextColor3 = Ui.rgb(rarity.color),
		TextSize = 13,
	})
	Ui.label(card, owned and "Possédée" or (Ui.formatNumber(def.price) .. " pièces"), {
		Position = UDim2.new(0, 10, 1, -28),
		Size = UDim2.new(1, -20, 0, 20),
		TextSize = 14,
		TextColor3 = owned and C.okText or C.gold,
	})
	card.Activated:Connect(function()
		selectWeapon(id)
	end)
	return card
end

local function renderCategories()
	clearChildren(w.categories)
	for index, entry in ipairs(Catalog.Categories) do
		local text = entry.label .. " (" .. countInCategory(entry.id) .. ")"
		local button = Ui.button(w.categories, text, entry.id == category and C.burgundy or C.panel, function()
			category = entry.id
			selected = nil
			confirming = nil
			render()
		end)
		button.LayoutOrder = index
		button.Size = narrow and UDim2.new(0, 150, 0, 34) or UDim2.new(1, 0, 0, 38)
	end
end

local function renderGrid()
	clearChildren(w.grid)
	local order = 0
	for _, id in ipairs(Catalog.WeaponOrder) do
		if Catalog.Weapons[id].category == category then
			order += 1
			weaponCard(w.grid, id, order)
		end
	end
	if order == 0 then
		Ui.label(w.grid, "Aucun article dans cette catégorie pour le moment.", {
			Size = UDim2.new(1, 0, 0, 40),
			TextColor3 = C.muted,
		})
	end
end

local function renderDetails()
	clearChildren(w.details)
	if selected == nil then
		Ui.label(w.details, "Sélectionnez une arme pour voir sa fiche.", {
			Size = UDim2.new(1, 0, 0, 44),
			TextColor3 = C.muted,
		})
		return
	end

	local id = selected
	local def = Catalog.Weapons[id]
	local rarity = Catalog.Rarities[def.rarity]
	local owned = profile.weapons[id] == true
	local equipped = profile.equipped == id
	local order = 0
	local function nextOrder()
		order += 1
		return order
	end

	if narrow then
		local back = Ui.button(w.details, "← Retour aux armes", C.panel, function()
			selected = nil
			confirming = nil
			render()
		end)
		back.LayoutOrder = nextOrder()
	end

	local title = Ui.label(w.details, def.name, {
		Size = UDim2.new(1, 0, 0, 30),
		Font = Ui.FontBold,
		TextSize = 24,
	})
	title.LayoutOrder = nextOrder()

	local meta = Ui.label(w.details, rarity.label .. "  ·  " .. categoryLabel(def.category), {
		Size = UDim2.new(1, 0, 0, 20),
		TextColor3 = Ui.rgb(rarity.color),
	})
	meta.LayoutOrder = nextOrder()

	local description = Ui.label(w.details, def.description, {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextColor3 = C.muted,
	})
	description.LayoutOrder = nextOrder()

	local status = Ui.label(w.details, owned and "Possédée" or ("Non possédée · " .. Ui.formatNumber(def.price) .. " pièces"), {
		Size = UDim2.new(1, 0, 0, 20),
		TextColor3 = owned and C.okText or C.gold,
	})
	status.LayoutOrder = nextOrder()

	if owned then
		local skinTitle = Ui.label(w.details, "Skin", {
			Size = UDim2.new(1, 0, 0, 20),
			Font = Ui.FontBold,
			TextColor3 = C.muted,
		})
		skinTitle.LayoutOrder = nextOrder()

		local row = Ui.create("Frame", w.details, {
			Size = UDim2.new(1, 0, 0, 124),
			BackgroundTransparency = 1,
		})
		row.LayoutOrder = nextOrder()
		Ui.create("UIGridLayout", row, {
			CellSize = UDim2.new(0.5, -6, 0, 36),
			CellPadding = UDim2.new(0, 8, 0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		})
		local current = profile.selectedSkin[id] or "standard"
		for index, skinId in ipairs(Catalog.SkinOrder) do
			local skin = Catalog.Skins[skinId]
			local unlocked = profile.skins[skinId] == true
			local button = Ui.button(row, skin.name, current == skinId and C.burgundy or C.panelLight, function()
				run(Api.selectSkin, id, skinId)
			end, unlocked)
			button.LayoutOrder = index
		end
	end

	local action
	if owned then
		if equipped then
			action = Ui.button(w.details, "Équipée", C.panelLight, function() end, false)
		else
			action = Ui.button(w.details, "Équiper", C.burgundy, function()
				run(Api.equipWeapon, id)
			end, true)
		end
	elseif confirming == id then
		action = Ui.button(w.details, "Confirmer l'achat · " .. Ui.formatNumber(def.price), C.burgundy, function()
			onBuyWeapon(id)
		end, true)
	elseif profile.coins < def.price then
		action = Ui.button(w.details, "Pièces insuffisantes", C.panelLight, function() end, false)
	else
		action = Ui.button(w.details, "Acheter · " .. Ui.formatNumber(def.price), C.burgundy, function()
			onBuyWeapon(id)
		end, true)
	end
	action.LayoutOrder = nextOrder()

	local inspect = Ui.button(w.details, "Inspecter (touche F)", C.panelLight, function()
		ShopUI.toggleInspect()
	end, true)
	inspect.LayoutOrder = nextOrder()
end

local function renderCrates()
	clearChildren(w.crates)
	for index, crateId in ipairs(Catalog.CrateOrder) do
		local crate = Catalog.Crates[crateId]
		local count = profile.crates[crateId] or 0
		local card = Ui.create("Frame", w.crates, {
			BackgroundColor3 = C.panelLight,
			BorderSizePixel = 0,
			Size = UDim2.new(0.5, -6, 1, 0),
			LayoutOrder = index,
		})
		Ui.corner(card, 10)
		Ui.label(card, crate.name, {
			Position = UDim2.new(0, 14, 0, 12),
			Size = UDim2.new(1, -28, 0, 26),
			Font = Ui.FontBold,
			TextSize = 18,
		})
		Ui.label(card, "Coffres possédés : " .. count, {
			Position = UDim2.new(0, 14, 0, 42),
			Size = UDim2.new(1, -28, 0, 20),
			TextColor3 = C.muted,
		})
		local row = Ui.create("Frame", card, {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 12, 1, -12),
			Size = UDim2.new(1, -24, 0, 38),
			BackgroundTransparency = 1,
		})
		Ui.create("UIListLayout", row, {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		})
		local buy = Ui.button(row, "Acheter · " .. Ui.formatNumber(crate.price), C.burgundy, function()
			onBuyCrate(crateId)
		end, profile.coins >= crate.price)
		buy.Size = UDim2.new(0.5, -5, 1, 0)
		buy.LayoutOrder = 1
		local open = Ui.button(row, "Ouvrir", OPEN_COLOR, function()
			onOpenCrate(crateId)
		end, count > 0)
		open.Size = UDim2.new(0.5, -5, 1, 0)
		open.LayoutOrder = 2
	end
end

local function layoutGrid()
	if w.grid == nil then
		return
	end
	local width = w.grid.AbsoluteSize.X
	if width < 50 then
		return
	end
	local columns = math.max(1, math.floor((width + 10) / 170))
	local cell = math.floor((width - 10 * (columns - 1) - 6) / columns)
	w.gridLayout.CellSize = UDim2.new(0, cell, 0, 124)
end

local function applyLayout()
	if w.panel == nil then
		return
	end
	narrow = w.panel.AbsoluteSize.X < NARROW_WIDTH
	if narrow then
		w.categories.Position = UDim2.new(0, 8, 0, 8)
		w.categories.Size = UDim2.new(1, -16, 0, 46)
		w.categories.AutomaticCanvasSize = Enum.AutomaticSize.X
		w.categoryLayout.FillDirection = Enum.FillDirection.Horizontal
		w.grid.Position = UDim2.new(0, 8, 0, 62)
		w.grid.Size = UDim2.new(1, -16, 1, -62)
		w.details.Position = UDim2.new(0, 0, 0, 0)
		w.details.Size = UDim2.new(1, 0, 1, 0)
		w.details.Visible = selected ~= nil
		w.grid.Visible = selected == nil
	else
		w.categories.Position = UDim2.new(0, 8, 0, 8)
		w.categories.Size = UDim2.new(0, 170, 1, -16)
		w.categories.AutomaticCanvasSize = Enum.AutomaticSize.Y
		w.categoryLayout.FillDirection = Enum.FillDirection.Vertical
		w.grid.Position = UDim2.new(0, 186, 0, 8)
		w.grid.Size = UDim2.new(1, -522, 1, -16)
		w.details.Position = UDim2.new(1, -328, 0, 8)
		w.details.Size = UDim2.new(0, 320, 1, -16)
		w.details.Visible = true
		w.grid.Visible = true
	end
	layoutGrid()
end

local function build(rootFrame)
	local panel = Ui.create("Frame", rootFrame, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0.94, 0, 0.9, 0),
		BackgroundColor3 = C.panel,
		BorderSizePixel = 0,
	})
	Ui.create("UISizeConstraint", panel, {
		MaxSize = Vector2.new(1180, 720),
		MinSize = Vector2.new(320, 420),
	})
	Ui.corner(panel, 14)
	Ui.stroke(panel, C.gold, 1.5)
	w.panel = panel

	local header = Ui.create("Frame", panel, {
		Size = UDim2.new(1, 0, 0, 56),
		BackgroundTransparency = 1,
	})
	Ui.label(header, "ARMURERIE PREMIUM", {
		Position = UDim2.new(0, 16, 0, 0),
		Size = UDim2.new(0.5, 0, 1, 0),
		Font = Ui.FontBold,
		TextSize = 22,
		TextColor3 = C.gold,
	})
	w.coins = Ui.label(header, "", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -130, 0.5, 0),
		Size = UDim2.new(0, 200, 0, 28),
		Font = Ui.FontBold,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	local close = Ui.button(header, "Fermer", C.burgundy, function()
		ShopUI.close()
	end, true)
	close.AnchorPoint = Vector2.new(1, 0.5)
	close.Position = UDim2.new(1, -12, 0.5, 0)
	close.Size = UDim2.new(0, 104, 0, 36)

	local body = Ui.create("Frame", panel, {
		Position = UDim2.new(0, 0, 0, 56),
		Size = UDim2.new(1, 0, 1, -56 - CRATE_HEIGHT),
		BackgroundTransparency = 1,
	})

	w.categories = Ui.create("ScrollingFrame", body, {
		BackgroundColor3 = C.panelLight,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		CanvasSize = UDim2.new(0, 0, 0, 0),
	})
	Ui.corner(w.categories, 10)
	w.categoryLayout = Ui.create("UIListLayout", w.categories, {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	Ui.create("UIPadding", w.categories, {
		PaddingTop = UDim.new(0, 6),
		PaddingLeft = UDim.new(0, 6),
		PaddingRight = UDim.new(0, 6),
		PaddingBottom = UDim.new(0, 6),
	})

	w.grid = Ui.create("ScrollingFrame", body, {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 5,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
	})
	w.gridLayout = Ui.create("UIGridLayout", w.grid, {
		CellSize = UDim2.new(0, 160, 0, 124),
		CellPadding = UDim2.new(0, 10, 0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})

	w.details = Ui.create("ScrollingFrame", body, {
		BackgroundColor3 = C.panelLight,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
	})
	Ui.corner(w.details, 10)
	Ui.create("UIListLayout", w.details, {
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	Ui.create("UIPadding", w.details, {
		PaddingTop = UDim.new(0, 12),
		PaddingLeft = UDim.new(0, 12),
		PaddingRight = UDim.new(0, 12),
		PaddingBottom = UDim.new(0, 12),
	})

	w.crates = Ui.create("Frame", panel, {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, CRATE_HEIGHT),
		BackgroundTransparency = 1,
	})
	Ui.create("UIPadding", w.crates, {
		PaddingTop = UDim.new(0, 8),
		PaddingLeft = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 8),
	})
	Ui.create("UIListLayout", w.crates, {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 12),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})

	-- Fenêtre de résultat d'ouverture de coffre.
	w.popup = Ui.create("Frame", panel, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, 340, 0, 250),
		BackgroundColor3 = C.dark,
		BorderSizePixel = 0,
		Visible = false,
	})
	Ui.corner(w.popup, 12)
	Ui.stroke(w.popup, C.gold, 2)
	Ui.label(w.popup, "Coffre ouvert", {
		Position = UDim2.new(0, 16, 0, 14),
		Size = UDim2.new(1, -32, 0, 28),
		Font = Ui.FontBold,
		TextSize = 22,
		TextColor3 = C.gold,
	})
	w.popupRarity = Ui.label(w.popup, "", {
		Position = UDim2.new(0, 16, 0, 56),
		Size = UDim2.new(1, -32, 0, 24),
		Font = Ui.FontBold,
		TextSize = 18,
	})
	w.popupSkin = Ui.label(w.popup, "", {
		Position = UDim2.new(0, 16, 0, 88),
		Size = UDim2.new(1, -32, 0, 30),
		Font = Ui.FontBold,
		TextSize = 24,
	})
	w.popupRefund = Ui.label(w.popup, "", {
		Position = UDim2.new(0, 16, 0, 128),
		Size = UDim2.new(1, -32, 0, 24),
		TextColor3 = C.muted,
	})
	local continueButton = Ui.button(w.popup, "Continuer", C.burgundy, function()
		w.popup.Visible = false
	end, true)
	continueButton.AnchorPoint = Vector2.new(0.5, 1)
	continueButton.Position = UDim2.new(0.5, 0, 1, -16)
	continueButton.Size = UDim2.new(1, -48, 0, 40)

	panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyLayout)
	w.grid:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutGrid)
end

render = function()
	if root == nil or profile == nil then
		return
	end
	w.coins.Text = Ui.formatNumber(profile.coins) .. " pièces"
	renderCategories()
	renderGrid()
	renderDetails()
	renderCrates()
	applyLayout()
end

selectWeapon = function(id)
	selected = id
	confirming = nil
	category = Catalog.Weapons[id].category
	render()
end

function ShopUI.init(rootFrame, initialProfile)
	root = rootFrame
	profile = initialProfile
	build(rootFrame)
	Showroom.refresh(profile)
	render()
end

-- options.weaponId : ouvre directement la fiche de cette arme (ProximityPrompt d'une vitrine).
function ShopUI.open(options)
	if root == nil then
		return
	end
	root.Visible = true
	if options ~= nil and options.weaponId ~= nil and Catalog.Weapons[options.weaponId] ~= nil then
		selectWeapon(options.weaponId)
	else
		render()
	end
end

function ShopUI.close()
	if root ~= nil then
		root.Visible = false
	end
	confirming = nil
end

function ShopUI.isOpen()
	return root ~= nil and root.Visible
end

-- Inspection (F) : ouvre l'arme sélectionnée, ou l'arme équipée ; F à nouveau ferme.
function ShopUI.toggleInspect()
	if Inspect.isActive() then
		Inspect.close()
		return
	end
	local target = selected
	if target == nil and profile ~= nil and profile.equipped ~= "" then
		target = profile.equipped
	end
	if target == nil then
		Ui.toast("Sélectionnez une arme pour l'inspecter.")
		return
	end
	if not Inspect.open(target) then
		Ui.toast("Aucun modèle importé pour cette arme.")
	end
end

return ShopUI
