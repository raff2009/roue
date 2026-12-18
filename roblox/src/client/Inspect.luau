-- Inspection (touche F) : présente l'arme devant la caméra et la fait tourner.
-- F ou Échap ferme. Présentation générique : les animations propres à chaque catégorie
-- (sabre, couteau, pistolet...) restent à faire avec des animations R15 importées.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Catalog = require(ReplicatedStorage.Shared.Catalog)
local Model3D = require(script.Parent.Model3D)

local Inspect = {}

local SPIN_SPEED = math.rad(40)
local DISTANCE = 3.4 -- studs devant la caméra
local HEIGHT = -0.35
local INSPECT_SCALE = 0.8 -- l'arme paraît plus petite que dans la vitrine

local active = nil -- { model, connection }

function Inspect.isActive()
	return active ~= nil
end

function Inspect.close()
	if active == nil then
		return
	end
	active.connection:Disconnect()
	active.model:Destroy()
	active = nil
end

-- Renvoie true si l'inspection a démarré (le modèle doit être importé dans WeaponModels).
function Inspect.open(weaponId)
	Inspect.close()
	local definition = Catalog.Weapons[weaponId]
	local models = ReplicatedStorage:FindFirstChild("WeaponModels")
	local template = models and models:FindFirstChild(weaponId)
	if definition == nil or template == nil then
		return false
	end

	local model = template:Clone()
	model.Name = "Inspection"
	Model3D.makeStatic(model)
	model.Parent = Workspace
	Model3D.fitLength(model, definition.display.fitLength * INSPECT_SCALE)
	local baseRotation = Model3D.rotationOf(definition.display)

	local angle = 0
	local connection = RunService.PreRender:Connect(function(dt)
		local camera = Workspace.CurrentCamera
		if camera == nil then
			return
		end
		angle += dt * SPIN_SPEED
		local anchor = camera.CFrame * CFrame.new(0, HEIGHT, -DISTANCE)
		model:PivotTo(anchor * CFrame.Angles(0, angle, 0) * baseRotation)
	end)

	active = { model = model, connection = connection }
	return true
end

function Inspect.toggle(weaponId)
	if active ~= nil then
		Inspect.close()
		return false
	end
	return Inspect.open(weaponId)
end

return Inspect
