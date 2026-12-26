--!strict
-- LE MUR INVISIBLE au bout de chaque map : un cercle, donc aucun coin et aucun trou, aussi haut qu'on veut (réglages : Config/MapConfig, partie 3).
-- Ce n'est pas une pièce : on retire seulement la vitesse qui irait dehors. On glisse le long, sans rebond ni dégât, et la caméra passe.
local C = require(script.Parent.Parent.Config.MapConfig)
local Mur = {}
local F = C.Mur.Freinage

-- Ralentit la vitesse vers le dehors en approchant du mur ; au mur, il n'en reste rien.
function Mur.vitesse(limite: number, p: Vector3, v: Vector3): Vector3
	local r = math.sqrt(p.X * p.X + p.Z * p.Z)
	if r < limite - F then
		return v
	end
	local n = Vector3.new(p.X / r, 0, p.Z / r)
	local vers = v:Dot(n)
	if vers <= 0 then
		return v
	end
	-- Plus on est près, plus la vitesse permise vers le dehors est petite ; tout contre le mur, elle est nulle.
	local reste = limite - r
	local permis = if reste <= 0 then 0 else math.min(vers, 14 + 200 * reste / F)
	return v - n * (vers - permis)
end
-- Ramène un point à l'intérieur. Le deuxième résultat dit s'il a fallu le retenir.
function Mur.point(limite: number, p: Vector3): (Vector3, boolean)
	local r = math.sqrt(p.X * p.X + p.Z * p.Z)
	if r <= limite then
		return p, false
	end
	return Vector3.new(p.X / r * limite, p.Y, p.Z / r * limite), true
end
function Mur.dehors(limite: number, p: Vector3): number
	return math.sqrt(p.X * p.X + p.Z * p.Z) - limite
end
return Mur
