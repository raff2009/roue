-- Outils d'interface partagés : couleurs, création d'objets, boutons, messages temporaires.
-- Aucun état métier ici.
local Ui = {}

Ui.Colors = {
	panel = Color3.fromRGB(26, 21, 19),
	panelLight = Color3.fromRGB(40, 33, 29),
	cream = Color3.fromRGB(240, 232, 218),
	muted = Color3.fromRGB(168, 158, 144),
	gold = Color3.fromRGB(214, 168, 96),
	burgundy = Color3.fromRGB(104, 26, 34),
	okText = Color3.fromRGB(140, 210, 150),
	disabled = Color3.fromRGB(66, 60, 56),
	dark = Color3.fromRGB(14, 11, 10),
}

Ui.Font = Enum.Font.GothamMedium
Ui.FontBold = Enum.Font.GothamBold

local toastContainer = nil

-- Crée un objet, applique ses propriétés, puis le parente (en dernier).
function Ui.create(className, parent, props)
	local instance = Instance.new(className)
	if props ~= nil then
		for key, value in pairs(props) do
			instance[key] = value
		end
	end
	instance.Parent = parent
	return instance
end

function Ui.rgb(color)
	return Color3.new(color[1], color[2], color[3])
end

function Ui.corner(parent, radius)
	return Ui.create("UICorner", parent, { CornerRadius = UDim.new(0, radius or 8) })
end

function Ui.stroke(parent, color, thickness)
	return Ui.create("UIStroke", parent, {
		Color = color or Ui.Colors.gold,
		Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

function Ui.label(parent, text, props)
	local all = {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Font = Ui.Font,
		Text = text,
		TextColor3 = Ui.Colors.cream,
		TextSize = 16,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
	}
	for key, value in pairs(props or {}) do
		all[key] = value
	end
	return Ui.create("TextLabel", parent, all)
end

-- Bouton. Quand enabled est faux, le clic est ignoré et le bouton est grisé.
function Ui.button(parent, text, color, onActivated, enabled)
	local isEnabled = enabled ~= false
	local button = Ui.create("TextButton", parent, {
		AutoButtonColor = isEnabled,
		BackgroundColor3 = isEnabled and (color or Ui.Colors.burgundy) or Ui.Colors.disabled,
		BorderSizePixel = 0,
		Font = Ui.FontBold,
		Text = text,
		TextColor3 = isEnabled and Ui.Colors.cream or Ui.Colors.muted,
		TextSize = 16,
		Size = UDim2.new(1, 0, 0, 38),
	})
	Ui.corner(button, 8)
	button.Activated:Connect(function()
		if isEnabled then
			onActivated()
		end
	end)
	return button
end

function Ui.setToastContainer(frame)
	toastContainer = frame
end

-- Message qui disparaît seul après quelques secondes.
function Ui.toast(message)
	if toastContainer == nil then
		warn("[Ui] " .. message)
		return
	end
	local item = Ui.create("TextLabel", toastContainer, {
		BackgroundColor3 = Ui.Colors.dark,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		Font = Ui.Font,
		Text = message,
		TextColor3 = Ui.Colors.cream,
		TextSize = 16,
		TextWrapped = true,
		Size = UDim2.new(1, 0, 0, 36),
	})
	Ui.corner(item, 8)
	task.delay(2.6, function()
		if item.Parent ~= nil then
			item:Destroy()
		end
	end)
end

-- 1234567 -> "1 234 567"
function Ui.formatNumber(value)
	local text = tostring(math.floor(value))
	local grouped = text:reverse():gsub("(%d%d%d)", "%1 ")
	return (grouped:reverse():gsub("^%s+", ""))
end

return Ui
