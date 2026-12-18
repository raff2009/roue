-- Vitrines : affiche le modèle importé de chaque arme sur son socle WeaponSlot_<id>,
-- le fait tourner et applique le skin choisi. Sans modèle importé, le socle reste vide
-- (un avertissement apparaît dans la sortie Studio seulement).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Model3D = require(script.Parent.Model3D)

local Showroom = {}

local SLOT_PREFIX = "WeaponSlot_"
local SPIN_SPEED = math.rad(18) -- radians par seconde
local ANIMATE_RADIUS = 90 -- seules les vitrines proches de la caméra tournent

local displays = {}

local function place(display, model)
	Model3D.fitLength(model, display.definition.display.fitLength)
	display.baseRotation = Model3D.rotationOf(display.definition.display)
	display.center = display.slot.Position + Vector3.new(0, display.slot.Size.Y / 2 + 1.2, 0)
	model:PivotTo(CFrame.new(display.center) * display.baseRotation)
end

local function spin(dt)
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local origin = camera.CFrame.Position
	for _, display in ipairs(displays) do
		local model = display.model
		if model ~= nil and (display.center - origin).Magnitude < ANIMATE_RADIUS then
			display.angle = display.angle + SPIN_SPEED * dt
			model:PivotTo(CFrame.new(display.center) * CFrame.Angles(0, display.angle, 0) * display.baseRotation)
		end
	end
end

function Showroom.init()
	local mapModel = Workspace:WaitForChild("Map")
	local models = ReplicatedStorage:WaitForChild("WeaponModels")

	for _, slot in ipairs(mapModel:GetDescendants()) do
		if slot:IsA("BasePart") and string.sub(slot.Name, 1, #SLOT_PREFIX) == SLOT_PREFIX then
			local id = string.sub(slot.Name, #SLOT_PREFIX + 1)
			local definition = Catalog.Weapons[id]
			local display = {
				id = id,
				slot = slot,
				definition = definition,
				model = nil,
				angle = 0,
				center = slot.Position,
				baseRotation = CFrame.identity,
			}
			local template = models:FindFirstChild(id)
			if definition ~= nil and template ~= nil then
				local model = template:Clone()
				model.Name = "Display_" .. id
				Model3D.makeStatic(model)
				model.Parent = Workspace
				place(display, model)
				display.model = model
			elseif definition ~= nil and RunService:IsStudio() then
				warn(`[Showroom] modèle manquant : ReplicatedStorage.WeaponModels.{id}`)
			end
			displays[#displays + 1] = display
		end
	end

	RunService.Heartbeat:Connect(spin)
end

-- Applique l'état du profil : skin choisi si l'arme est possédée, silhouette sombre sinon.
function Showroom.refresh(profile)
	for _, display in ipairs(displays) do
		local model = display.model
		if model ~= nil then
			local owned = profile.weapons[display.id] == true
			local skinId = profile.selectedSkin[display.id] or "standard"
			local skin = Catalog.Skins[skinId] or Catalog.Skins.standard
			Model3D.eachPart(model, function(part)
				if owned then
					part.Color = Color3.new(skin.color[1], skin.color[2], skin.color[3])
					part.Material = Enum.Material[skin.material]
				else
					part.Color = Color3.fromRGB(38, 38, 42)
					part.Material = Enum.Material.Metal
				end
			end)
		end
	end
end

return Showroom
