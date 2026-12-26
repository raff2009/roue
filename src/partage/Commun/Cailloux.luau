--!strict
-- La pluie de cailloux du Titan Bestial : un seul tirage de hasard, donné par une graine.
-- Le serveur compte les dégâts et chaque joueur dessine : tout le monde voit les mêmes cailloux.
local C = require(script.Parent.Parent.Config.Formes)
local Maths = require(script.Parent.Maths)
local Cailloux = {}
Cailloux.Chute = 90 -- gravité des cailloux, en studs par seconde au carré
Cailloux.Duree = 5 -- un caillou qui ne touche rien disparaît au bout de ce temps, en secondes

-- La vitesse qu'il faut donner pour retomber pile sur la cible, même très loin : plus c'est loin, plus il vise haut.
local function lancee(depart: Vector3, vers: Vector3): Vector3
	local v = vers - depart
	local temps = math.max(0.3, v.Magnitude / C.Capacites.bestial.A.vitesse)
	return v / temps + Vector3.new(0, Cailloux.Chute * temps / 2, 0)
end

-- Vitesse de départ de chaque caillou. Le premier va droit au but, les autres s'écartent autour.
function Cailloux.eventail(depart: Vector3, vers: Vector3, graine: number): { Vector3 }
	local K = C.Capacites.bestial.A
	local h = Random.new(graine)
	local w = lancee(depart, vers)
	local base = CFrame.lookAt(Vector3.zero, Maths.unite(w))
	local liste = {}
	for i = 1, K.cailloux do
		local k = if i == 1 then 0 else 1
		local a, r = h:NextNumber(0, math.pi * 2), math.sqrt(h:NextNumber()) * K.ecart * k
		local force = 1 + h:NextNumber(-0.09, 0.07) * k
		liste[i] = (base * CFrame.Angles(math.rad(math.sin(a) * r * 0.5), math.rad(math.cos(a) * r), 0)).LookVector * w.Magnitude * force
	end
	return liste
end
-- Où serait un caillou lancé droit sur la cible, `t` secondes après : sert à dessiner la trajectoire quand on vise.
function Cailloux.place(depart: Vector3, vers: Vector3, t: number): Vector3
	return depart + lancee(depart, vers) * t - Vector3.new(0, Cailloux.Chute * t * t / 2, 0)
end

return Cailloux
