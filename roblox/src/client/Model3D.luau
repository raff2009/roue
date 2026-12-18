-- Outils pour les modèles importés (Model ou MeshPart) : taille, échelle, parties, orientation.
local Model3D = {}

-- Appelle callback pour chaque BasePart de root (root compris s'il est lui-même une partie).
function Model3D.eachPart(root, callback)
	if root:IsA("BasePart") then
		callback(root)
	end
	for _, descendant in ipairs(root:GetDescendants()) do
		if descendant:IsA("BasePart") then
			callback(descendant)
		end
	end
end

function Model3D.sizeOf(instance)
	if instance:IsA("Model") then
		local _, size = instance:GetBoundingBox()
		return size
	end
	return instance.Size
end

-- Met le modèle à une longueur donnée pour sa plus grande dimension.
function Model3D.fitLength(instance, length)
	local size = Model3D.sizeOf(instance)
	local longest = math.max(size.X, size.Y, size.Z)
	if longest <= 0 then
		return
	end
	local factor = length / longest
	if instance:IsA("Model") then
		instance:ScaleTo(instance:GetScale() * factor)
	else
		instance.Size = instance.Size * factor
	end
end

-- Les modèles d'affichage ne doivent ni tomber ni gêner les joueurs.
function Model3D.makeStatic(root)
	Model3D.eachPart(root, function(part)
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
	end)
end

-- Correction d'orientation définie dans Catalog (display.rotation, en degrés).
function Model3D.rotationOf(display)
	local r = display.rotation or { 0, 0, 0 }
	return CFrame.Angles(math.rad(r[1]), math.rad(r[2]), math.rad(r[3]))
end

return Model3D
